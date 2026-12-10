extends CanvasLayer
class_name SubmarineHUD

## V6.0 Wave 1 — Modern Naval Glass Bridge HUD for Tàu Ngầm Kilo 636 · HQ-182 Hà Nội
## Strictly visible ONLY when Commander directly pilots Kilo 636 · HQ-182 Hà Nội!
## Features:
## - HeadingTapeControl (top-center compass + GPS), EOTThrottleSlider (left FLANK..ASTERN),
##   Bottom-Right RudderHelmControl (-35..+35 deg multi-touch slider + PORT / GIỮA 0 deg / STBD + HEEL)
## - Crisp Active Sonar PPI (Island, DK1, HQ-561, CSB 8002, Blue Whale, Abyss Wreck)
## - Compact Depth Scale + 5 Depth Presets (0m Nổi / -14m Tiềm Vọng / -45m Tuần Tra / -120m Sâu / -250m Rãnh Biển)
## - Tactical Weapons & Sensors bar (100% vector UIIcons, zero emojis, <14% footprint)

signal submarine_action_pressed(action_id: String)
signal throttle_selected(throttle_norm: float)
signal rudder_changed(rudder_norm: float)
signal depth_preset_selected(depth_m: float)
signal handover_to_xo_pressed
signal open_nautical_chart_pressed
signal exit_submarine_pressed
signal enter_interior_walk_pressed

const COL_UKC_NORMAL := Color(0.38, 0.96, 0.90)
const COL_UKC_CAUTION := Color(1.0, 0.86, 0.28)
const COL_UKC_DANGER := Color(1.0, 0.34, 0.30)


class SubSonarPPI extends Control:
	const RING_FRACS: PackedFloat32Array = [0.33, 0.66, 1.0]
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

	var sub_pos: Vector2 = Vector2(133.5, 58.0)
	var sub_heading_deg: float = 180.0
	var sweep_ang: float = 0.0
	var _contacts: Array[Dictionary] = [
		{"p": Vector2(0.0, -240.0), "col": Color(0.32, 0.96, 0.52), "rad": 4.0, "lbl": "TS", "ring": false},
		{"p": Vector2(1555.0, 1315.0), "col": Color(1.0, 0.84, 0.24), "rad": 3.4, "lbl": "DK1", "ring": false},
		{"p": Vector2(220.0, 2620.0), "col": Color(1.0, 0.62, 0.20), "rad": 3.6, "lbl": "ĐH-TS", "ring": false},
		{"p": Vector2(550.0, 2710.0), "col": Color(1.0, 0.80, 0.30), "rad": 3.2, "lbl": "FSO-01", "ring": false},
		{"p": Vector2(650.0, 420.0), "col": Color(0.45, 0.88, 1.0), "rad": 3.0, "lbl": "", "ring": false},
		{"p": Vector2(2260.0, -2500.0), "col": Color(0.95, 0.44, 0.95), "rad": 3.4, "lbl": "250m", "ring": false},
		{"p": Vector2(433.0, 65.0), "col": Color(0.42, 0.96, 0.56), "rad": 3.8, "lbl": "HQ-179", "ring": true},
		{"p": Vector2(-66.0, 760.0), "col": Color(1.0, 0.78, 0.42), "rad": 3.2, "lbl": "571", "ring": true},
		{"p": Vector2(236.5, 58.0), "col": Color(1.0, 0.56, 0.22), "rad": 3.6, "lbl": "8002", "ring": true},
		{"p": Vector2(391.5, 72.0), "col": Color(0.98, 0.84, 0.44), "rad": 3.0, "lbl": "PSV-09", "ring": true},
	]
	var _hex_scratch: PackedVector2Array = PackedVector2Array()
	var _gps_arrow: PackedVector2Array = PackedVector2Array()
	var _psv_node: Node3D = null
	var _psv_lookup_accum: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hex_scratch.resize(6)
		_gps_arrow.resize(3)

	func _exit_tree() -> void:
		_psv_node = null

	func refresh_contacts(dt: float) -> void:
		var snap := IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
		var hq179_v: Variant = snap.get("hq179_pos", Vector2(433.0, 65.0))
		_contacts[6]["p"] = hq179_v as Vector2 if hq179_v is Vector2 else Vector2(433.0, 65.0)
		var hq561_v: Variant = snap.get("hq561_pos", Vector2(-66.0, 760.0))
		_contacts[7]["p"] = hq561_v as Vector2 if hq561_v is Vector2 else Vector2(-66.0, 760.0)
		var csb_pos_v: Variant = snap.get("csb8002_pos", Vector2(236.5, 58.0))
		_contacts[8]["p"] = csb_pos_v as Vector2 if csb_pos_v is Vector2 else Vector2(236.5, 58.0)
		if _psv_node == null or not is_instance_valid(_psv_node):
			_psv_lookup_accum += dt
			if _psv_lookup_accum >= 1.0:
				_psv_lookup_accum = 0.0
				var tree := get_tree()
				if tree != null:
					_psv_node = tree.get_first_node_in_group("psv_supply_vessel") as Node3D
		if _psv_node != null and is_instance_valid(_psv_node):
			_contacts[9]["p"] = Vector2(_psv_node.global_position.x, _psv_node.global_position.z)
		else:
			_contacts[9]["p"] = Vector2(391.5, 72.0)
		if GameState != null:
			_contacts[4]["p"] = Vector2(GameState.whale_world_pos.x, GameState.whale_world_pos.z)

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5 - 3.0
		var c := size * 0.5
		if r < 14.0:
			return
		var range_m := 3000.0
		var sc := r / range_m

		draw_circle(c, r, Color(0.01, 0.08, 0.11, 0.88))
		for k: float in RING_FRACS:
			draw_arc(c, r * k, 0.0, TAU, 36, Color(0.14, 0.80, 0.62, 0.34), 1.0, true)
		draw_line(c - Vector2(r, 0.0), c + Vector2(r, 0.0), Color(0.14, 0.80, 0.62, 0.24), 1.0)
		draw_line(c - Vector2(0.0, r), c + Vector2(0.0, r), Color(0.14, 0.80, 0.62, 0.24), 1.0)

		# Rotating active sonar sweep beam
		var sw := Vector2(cos(sweep_ang), sin(sweep_ang)) * r
		draw_line(c, c + sw, Color(0.32, 1.0, 0.74, 0.90), 2.0, true)

		var font := ThemeDB.fallback_font

		# Nearest 6 satellite islands within 3000m sonar range (cached green hexagons, 0 heap allocs!)
		var sat_max_r := r - 5.0
		var sat_max_r_sq := sat_max_r * sat_max_r
		for si: int in range(SAT_ISLAND_POS.size()):
			var off_s := (SAT_ISLAND_POS[si] - sub_pos) * sc
			if off_s.length_squared() <= sat_max_r_sq:
				var pt_s := c + off_s
				for vi: int in range(6):
					_hex_scratch[vi] = pt_s + HEX_UNIT[vi] * 4.0
				draw_colored_polygon(_hex_scratch, Color(0.20, 0.80, 0.48, 0.84))
				draw_polyline(_hex_scratch, Color(0.68, 0.96, 0.78, 0.82), 1.0, true)
				draw_line(_hex_scratch[5], _hex_scratch[0], Color(0.68, 0.96, 0.78, 0.82), 1.0, true)
				if font != null:
					var slx := clampf(pt_s.x + 4.5 if pt_s.x <= c.x + 12.0 else pt_s.x - 24.0, 5.0, maxf(5.0, size.x - 26.0))
					var sly := clampf(pt_s.y + 3.5, 11.0, maxf(11.0, size.y - 5.0))
					draw_string(font, Vector2(slx, sly), SAT_ISLAND_LABELS[si], HORIZONTAL_ALIGNMENT_LEFT, 26.0, 9, Color(0.54, 0.96, 0.70, 0.92))

		for ct: Dictionary in _contacts:
			var wp: Vector2 = ct["p"]
			var off := (wp - sub_pos) * sc
			if off.length() <= r - 4.0:
				var pt := c + off
				draw_circle(pt, float(ct["rad"]), ct["col"])
				var lbl := str(ct["lbl"])
				if not lbl.is_empty():
					if bool(ct["ring"]):
						draw_arc(pt, float(ct["rad"]) + 1.6, 0.0, TAU, 16, Color(1.0, 0.92, 0.78, 0.82), 1.0, true)
					if font != null:
						var max_lbl_w := minf(44.0, maxf(30.0, size.x * 0.42))
						var lx := clampf(pt.x + 4.5 if pt.x <= c.x + 8.0 else pt.x - max_lbl_w * 0.72, 5.0, maxf(5.0, size.x - max_lbl_w - 3.0))
						var ly := clampf(pt.y + 3.5, 11.0, maxf(11.0, size.y - 5.0))
						draw_string(font, Vector2(lx, ly), lbl, HORIZONTAL_ALIGNMENT_LEFT, max_lbl_w, 9, ct["col"])

		# Yellow GPS Pin (edge-clamped with directional arrow if beyond 3000m sonar range!)
		if GameState != null and GameState.gps_active:
			var g_xz := Vector2(GameState.gps_target.x, GameState.gps_target.z)
			var g_off := (g_xz - sub_pos) * sc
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

		# Own-ship heading vector & center dot
		var h_rad := deg_to_rad(sub_heading_deg)
		var h_dir := Vector2(sin(h_rad), -cos(h_rad))
		draw_line(c, c + h_dir * 12.0, Color(0.42, 1.0, 0.86, 0.95), 1.8, true)
		draw_circle(c, 3.2, Color(0.96, 1.0, 0.98))
		draw_arc(c, r, 0.0, TAU, 44, Color(0.22, 0.92, 0.78, 0.86), 1.8, true)


class DepthRulerBar extends Control:
	var current_depth: float = 0.0
	var target_depth: float = 0.0
	var max_depth: float = 260.0

	func _init() -> void:
		custom_minimum_size = Vector2(132.0, 28.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_depths(cur_d: float, tgt_d: float) -> void:
		if absf(cur_d - current_depth) >= 0.25 or absf(tgt_d - target_depth) >= 0.25:
			current_depth = cur_d
			target_depth = tgt_d
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0.0, 0.0, w, h), TacticalHUDWidgets.GLASS_BG, true)
		draw_rect(Rect2(0.0, 0.0, w, h), TacticalHUDWidgets.BORDER_TEAL, false, 1.0)

		# Horizontal depth bar on bottom half
		var bx := 6.0
		var bw := w - 12.0
		var by := h - 7.0
		draw_rect(Rect2(bx, by, bw, 4.0), Color(0.02, 0.05, 0.09, 0.92), true)
		var c_frac := clampf(current_depth / max_depth, 0.0, 1.0)
		var t_frac := clampf(target_depth / max_depth, 0.0, 1.0)
		var bar_col := Color(0.32, 0.94, 0.86) if current_depth < 140.0 else Color(0.86, 0.56, 1.0)
		draw_rect(Rect2(bx, by, bw * c_frac, 4.0), bar_col, true)
		var tx := bx + bw * t_frac
		draw_line(Vector2(tx, by - 2.0), Vector2(tx, by + 5.0), Color(1.0, 0.86, 0.34, 0.96), 2.0)

		if font != null:
			var txt := "SÂU -%.0fm -> -%.0fm" % [current_depth, target_depth]
			draw_string(font, Vector2(6.0, 15.0), txt, HORIZONTAL_ALIGNMENT_CENTER, w - 12.0, 12, Color(0.68, 0.98, 0.90))


var _sub_ref: SSN189Submarine = null
var _safe_root: Control = null
var _top_pill: PanelContainer = null
var _lbl_speed: Label = null
var _lbl_power: Label = null
var _depth_ukc_row: HBoxContainer = null
var _lbl_depth: Label = null
var _lbl_ukc: Label = null
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null
var _eot_slider: TacticalHUDWidgets.EOTThrottleSlider = null
var _rudder_helm: TacticalHUDWidgets.RudderHelmControl = null
var _sonar_ppi: SubSonarPPI = null
var _depth_ruler: DepthRulerBar = null
var _shallow_row: HBoxContainer = null
var _deep_row: HBoxContainer = null
var _depth_preset_btns: Array[Dictionary] = []
var _btn_walk_interior: Button = null
var _btn_periscope: Button = null
var _btn_floodlight: Button = null
var _btn_gps_auto: Button = null
var _btn_dock_port: Button = null
var _btn_xo: Button = null
var _btn_chart: Button = null
var _btn_exit: Button = null
var _top_right_bar: HBoxContainer = null
var _right_stack: VBoxContainer = null
var _bot_bar: HBoxContainer = null
var _tac_btns: Array[Dictionary] = []
var _was_autopilot_active: bool = false
var _is_compact_w: bool = false
var _is_ultra_narrow: bool = false
var _is_super_compact: bool = false
var _last_ukc_tier: int = -1
var _update_timer: float = 0.0
var _sonar_redraw_accum: float = 0.0

var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active_teal: StyleBoxFlat = null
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
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.disconnect(_apply_safe_area)
	_sub_ref = null


func _init_styles() -> void:
	_style_glass = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_TEAL, 14, 12.0, 6.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_TEAL, 11, 8.0, 5.0, 1
	)
	_style_active_teal = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.36, 0.92), Color(0.36, 0.98, 0.86, 0.96), 11, 8.0, 5.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.18, 0.14, 0.04, 0.92), TacticalHUDWidgets.BORDER_BRASS, 11, 9.0, 5.0, 1
	)
	_style_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.32, 0.09, 0.11, 0.90), TacticalHUDWidgets.BORDER_DANGER, 11, 9.0, 5.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.12, 0.44, 0.42, 0.96), Color(0.84, 1.0, 0.96, 0.98), 11, 8.0, 5.0, 1
	)


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Compact Bridge Status Pill
	_top_pill = PanelContainer.new()
	_top_pill.name = "BridgeTelemetryPill"
	_top_pill.add_theme_stylebox_override("panel", _style_glass)
	_top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_pill)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_pill.add_child(top_hb)
	top_hb.add_child(UIIcons.make_icon_rect("submarine", 20, Color(0.42, 0.98, 0.86)))

	var sp_vb := VBoxContainer.new()
	sp_vb.add_theme_constant_override("separation", 1)
	sp_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(sp_vb)

	_lbl_speed = Label.new()
	_lbl_speed.add_theme_font_size_override("font_size", 14)
	_lbl_speed.add_theme_color_override("font_color", Color(0.56, 0.99, 0.90))
	_lbl_speed.text = "Kilo 636 HQ-182 · 0.0 KM/H"
	_lbl_speed.clip_text = true
	_lbl_speed.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_speed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_speed)

	_lbl_power = Label.new()
	_lbl_power.add_theme_font_size_override("font_size", 12)
	_lbl_power.add_theme_color_override("font_color", Color(0.74, 0.92, 0.96))
	_lbl_power.text = "Nổi 0m · Diesel-Điện 18%"
	_lbl_power.clip_text = true
	_lbl_power.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_power.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_power.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_power)

	_depth_ukc_row = HBoxContainer.new()
	_depth_ukc_row.name = "DepthUKCRow"
	_depth_ukc_row.add_theme_constant_override("separation", 6)
	_depth_ukc_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_depth_ukc_row)

	_lbl_depth = Label.new()
	_lbl_depth.name = "DepthLabel"
	_lbl_depth.add_theme_font_size_override("font_size", 11)
	_lbl_depth.add_theme_color_override("font_color", Color(0.72, 0.92, 0.98))
	_lbl_depth.text = "ĐỘ SÂU 15m"
	_lbl_depth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_ukc_row.add_child(_lbl_depth)

	_lbl_ukc = Label.new()
	_lbl_ukc.name = "UKCLabel"
	_lbl_ukc.add_theme_font_size_override("font_size", 11)
	_lbl_ukc.add_theme_color_override("font_color", COL_UKC_NORMAL)
	_lbl_ukc.text = "UKC 9.0m"
	_lbl_ukc.clip_text = true
	_lbl_ukc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_ukc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_ukc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_ukc_row.add_child(_lbl_ukc)

	# 2. Top-Center Scrolling Compass HeadingTapeControl (296x44)
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HeadingTape"
	_heading_tape.accent_color = Color(0.28, 0.94, 0.80)
	_heading_tape.anchor_left = 0.5
	_heading_tape.anchor_right = 0.5
	_heading_tape.offset_left = -148.0
	_heading_tape.offset_top = 0.0
	_heading_tape.offset_right = 148.0
	_heading_tape.offset_bottom = 44.0
	_safe_root.add_child(_heading_tape)

	# 3. Top-Right: `Giao Thuyền Phó`, `Hải Đồ`, `Rời Cầu` (50pt height)
	_top_right_bar = HBoxContainer.new()
	_top_right_bar.name = "TopRightBar"
	_top_right_bar.anchor_left = 1.0
	_top_right_bar.anchor_right = 1.0
	_top_right_bar.offset_left = -384.0
	_top_right_bar.offset_bottom = 52.0
	_top_right_bar.alignment = BoxContainer.ALIGNMENT_END
	_top_right_bar.add_theme_constant_override("separation", 6)
	_top_right_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_right_bar)

	_btn_xo = _make_btn("Giao Thuyền Phó", Vector2(156, 50), _style_gold, Color(1.0, 0.94, 0.58), "island", Color(1.0, 0.88, 0.42), 13)
	_btn_xo.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		handover_to_xo_pressed.emit()
	)
	_top_right_bar.add_child(_btn_xo)

	_btn_chart = _make_btn("Hải Đồ", Vector2(98, 50), _style_btn, Color(0.92, 0.99, 0.98), "map", Color(0.42, 0.94, 1.0), 13)
	_btn_chart.pressed.connect(func() -> void: open_nautical_chart_pressed.emit())
	_top_right_bar.add_child(_btn_chart)

	_btn_exit = _make_btn("Rời Cầu", Vector2(96, 50), _style_danger, Color(1.0, 0.92, 0.90), "exit", Color(1.0, 0.80, 0.76), 13)
	_btn_exit.pressed.connect(func() -> void: exit_submarine_pressed.emit())
	_top_right_bar.add_child(_btn_exit)

	# 4. Left EOT Throttle Slider (96x244, FLANK +100%..ASTERN -50%)
	_eot_slider = TacticalHUDWidgets.EOTThrottleSlider.new()
	_eot_slider.name = "EOTThrottleSlider"
	_eot_slider.accent_color = Color(0.28, 0.94, 0.80)
	_eot_slider.anchor_top = 0.5
	_eot_slider.anchor_bottom = 0.5
	_eot_slider.offset_left = 0.0
	_eot_slider.offset_top = -122.0
	_eot_slider.offset_right = 96.0
	_eot_slider.offset_bottom = 122.0
	_eot_slider.throttle_changed.connect(func(v: float) -> void: throttle_selected.emit(v))
	_safe_root.add_child(_eot_slider)

	# 5. Right Column: Active Sonar PPI (108x108) + Depth Presets (64x48) + GPS Auto / Auto-Dock
	_right_stack = VBoxContainer.new()
	_right_stack.name = "RightSonarAndDepth"
	_right_stack.anchor_left = 1.0
	_right_stack.anchor_right = 1.0
	_right_stack.offset_left = -248.0
	_right_stack.offset_top = 56.0
	_right_stack.offset_right = 0.0
	_right_stack.offset_bottom = 276.0
	_right_stack.add_theme_constant_override("separation", 5)
	_right_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_right_stack)

	var top_sonar_hb := HBoxContainer.new()
	top_sonar_hb.add_theme_constant_override("separation", 6)
	top_sonar_hb.alignment = BoxContainer.ALIGNMENT_END
	top_sonar_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(top_sonar_hb)

	var shallow_vb := VBoxContainer.new()
	shallow_vb.add_theme_constant_override("separation", 5)
	shallow_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_sonar_hb.add_child(shallow_vb)

	_depth_ruler = DepthRulerBar.new()
	_depth_ruler.name = "DepthRulerBar"
	shallow_vb.add_child(_depth_ruler)

	_shallow_row = HBoxContainer.new()
	_shallow_row.add_theme_constant_override("separation", 4)
	_shallow_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shallow_vb.add_child(_shallow_row)

	_depth_preset_btns.clear()
	for dp in [
		["0m", 0.0, "arrow_up", Color(0.42, 0.94, 0.86)],
		["-14m", 14.0, "periscope", Color(0.42, 0.94, 0.86)],
	]:
		var dm: float = float(dp[1])
		var bd := _make_btn(str(dp[0]), Vector2(64, 48), _style_btn, Color(0.92, 0.99, 0.98), str(dp[2]), dp[3], 12)
		bd.pressed.connect(func() -> void: depth_preset_selected.emit(dm))
		_shallow_row.add_child(bd)
		_depth_preset_btns.append({"btn": bd, "depth": dm, "row": 0, "lbl": str(dp[0]), "icon": str(dp[2]), "tint": dp[3]})

	_sonar_ppi = SubSonarPPI.new()
	_sonar_ppi.name = "ActiveSonarPPI"
	_sonar_ppi.custom_minimum_size = Vector2(108.0, 108.0)
	top_sonar_hb.add_child(_sonar_ppi)

	_deep_row = HBoxContainer.new()
	_deep_row.add_theme_constant_override("separation", 5)
	_deep_row.alignment = BoxContainer.ALIGNMENT_END
	_deep_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(_deep_row)

	for dp in [
		["-45m", 45.0, "depth", Color(0.92, 0.99, 0.98), Color(0.42, 0.94, 0.86)],
		["-120m", 120.0, "depth", Color(0.92, 0.99, 0.98), Color(0.42, 0.94, 0.86)],
		["-250m", 250.0, "arrow_down", Color(0.92, 0.90, 1.0), Color(0.84, 0.56, 1.0)],
	]:
		var dm: float = float(dp[1])
		var bd := _make_btn(str(dp[0]), Vector2(78, 48), _style_btn, dp[3], str(dp[2]), dp[4], 12)
		bd.pressed.connect(func() -> void: depth_preset_selected.emit(dm))
		_deep_row.add_child(bd)
		_depth_preset_btns.append({"btn": bd, "depth": dm, "row": 1, "lbl": str(dp[0]), "icon": str(dp[2]), "tint": dp[4]})

	# Separate GPS Autopilot & One-Tap Auto-Dock buttons
	var nav_row := HBoxContainer.new()
	nav_row.name = "GPSAndDockRow"
	nav_row.add_theme_constant_override("separation", 5)
	nav_row.alignment = BoxContainer.ALIGNMENT_END
	nav_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(nav_row)

	_btn_gps_auto = _make_btn("Chạy GPS", Vector2(118, 48), _style_btn, Color(0.92, 0.99, 0.98), "gps", Color(1.0, 0.90, 0.42), 12)
	_btn_gps_auto.name = "GPSAutopilotBtn"
	_btn_gps_auto.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		submarine_action_pressed.emit("gps_auto")
	)
	nav_row.add_child(_btn_gps_auto)

	_btn_dock_port = _make_btn("Neo Cảng", Vector2(118, 48), _style_btn, Color(0.92, 0.99, 0.98), "anchor", Color(0.45, 0.96, 0.88), 12)
	_btn_dock_port.name = "AutoDockPortBtn"
	_btn_dock_port.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		submarine_action_pressed.emit("return_berth")
	)
	nav_row.add_child(_btn_dock_port)

	# 6. Bottom-Right Multi-Touch Rudder Helm Control (240x102)
	_rudder_helm = TacticalHUDWidgets.RudderHelmControl.new()
	_rudder_helm.name = "RudderHelmControl"
	_rudder_helm.max_rudder_deg = 35.0
	_rudder_helm.accent_color = Color(0.28, 0.94, 0.80)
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

	# 7. Bottom-Center Tactical Weapons & Sensors Bar (50pt buttons, clear between EOT Slider & RudderHelmControl!)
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
	_bot_bar.add_theme_constant_override("separation", 5)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_bot_bar)

	_tac_btns.clear()
	var tac := [
		["Vào Khoang", "Khoang", "interior_walk", _style_active_teal, "walk", Color(0.56, 0.98, 0.90), 112.0, 96.0, 80.0],
		["Tiềm Vọng", "T.Vọng", "periscope", _style_btn, "periscope", Color(0.45, 0.92, 1.0), 104.0, 84.0, 68.0],
		["Sonar", "Sonar", "sonar_ping", _style_btn, "sonar", Color(0.42, 0.96, 0.86), 84.0, 74.0, 62.0],
		["Klub-S", "Klub-S", "vls", _style_danger, "missile", Color(1.0, 0.78, 0.72), 88.0, 78.0, 66.0],
		["Ngư Lôi", "N.Lôi", "torpedo", _style_danger, "torpedo", Color(1.0, 0.78, 0.72), 94.0, 76.0, 64.0],
		["Đèn Biển", "Đèn", "floodlight", _style_gold, "light", Color(1.0, 0.90, 0.45), 96.0, 68.0, 58.0],
	]
	for item in tac:
		var aid: String = str(item[2])
		var b := _make_btn(str(item[0]), Vector2(float(item[6]), 50), item[3], Color(0.92, 0.99, 0.98), str(item[4]), item[5], 12)
		if aid == "interior_walk":
			b.name = "BtnEnterSubInterior"
			b.pressed.connect(func() -> void: enter_interior_walk_pressed.emit())
			_btn_walk_interior = b
		else:
			b.pressed.connect(func() -> void: submarine_action_pressed.emit(aid))
		_bot_bar.add_child(b)
		_tac_btns.append({
			"btn": b,
			"lbl_std": str(item[0]),
			"lbl_un": str(item[1]),
			"w_std": float(item[6]),
			"w_cmp": float(item[7]),
			"w_un": float(item[8]),
			"icon": str(item[4]),
			"tint": item[5],
		})
		if aid == "periscope":
			_btn_periscope = b
		elif aid == "floodlight":
			_btn_floodlight = b


func _reset_manual_helm_and_eot() -> void:
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(false)
	if _eot_slider != null:
		_eot_slider.reset_throttle_neutral()


func _on_rudder_helm_changed(val: float) -> void:
	rudder_changed.emit(val)
	if _sub_ref != null and is_instance_valid(_sub_ref) and _sub_ref.has_method("set_touch_rudder"):
		_sub_ref.call("set_touch_rudder", val)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.92, 0.99, 0.98), icon_id: String = "", icon_tint: Color = Color.WHITE, font_size: int = 12) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, font_size)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null or btn.get_theme_stylebox("normal") == style:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


func show_for_submarine(sub: SSN189Submarine) -> void:
	_sub_ref = sub
	_last_ukc_tier = -1
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	visible = (sub != null)
	if visible:
		_refresh_bridge()


func hide_hud() -> void:
	_last_ukc_tier = -1
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	if _sub_ref != null and is_instance_valid(_sub_ref) and _sub_ref.has_method("set_touch_rudder"):
		_sub_ref.call("set_touch_rudder", 0.0)
	_sub_ref = null
	visible = false


func _process(delta: float) -> void:
	if not visible or _sub_ref == null or not is_instance_valid(_sub_ref):
		return
	if _sonar_ppi != null and _sonar_ppi.visible:
		_sonar_redraw_accum += delta
		if _sonar_redraw_accum >= 0.066:
			_sonar_ppi.sweep_ang = fposmod(_sonar_ppi.sweep_ang + _sonar_redraw_accum * 1.65, TAU)
			_sonar_ppi.sub_pos = GameState.sub_pos if GameState != null else Vector2(_sub_ref.global_position.x, _sub_ref.global_position.z)
			_sonar_redraw_accum = 0.0
			_sonar_ppi.queue_redraw()
	_update_timer += delta
	if _update_timer >= 0.10:
		var dt_u := _update_timer
		_update_timer = 0.0
		if _sonar_ppi != null and _sonar_ppi.visible:
			_sonar_ppi.refresh_contacts(dt_u)
		_refresh_bridge()


func _refresh_bridge() -> void:
	if _sub_ref == null or not is_instance_valid(_sub_ref):
		return
	var tel := _sub_ref.get_sub_telemetry_dict()
	var depth_val := float(tel.get("depth", 0.0))
	var tgt_depth := float(tel.get("target_depth", 0.0))
	var kmh := float(tel.get("speed_kmh", absf(float(tel.get("speed_mps", 0.0))) * GameState.MPS_TO_KMH))
	var hdg := float(tel.get("heading", 270.0))
	var pwr_pct := int(round(float(tel.get("pwr_pct", 18.0))))
	var rud := float(tel.get("rudder", 0.0))
	var heel_deg := float(tel.get("heel_deg", 0.0))
	var drift_deg := float(tel.get("drift_deg", 0.0))
	var thr_val := float(tel.get("throttle", 0.0))
	var flood_on := bool(tel.get("floodlight_on", false))
	var cam_mode := int(tel.get("cam_mode", 0))
	var ap_active := bool(tel.get("autopilot_active", false))
	var ap_mode := str(tel.get("autopilot_mode", ""))
	var water_depth_m := float(tel.get("water_depth_m", 18.0))
	var ukc_m := float(tel.get("ukc_m", maxf(0.0, water_depth_m - (6.0 + depth_val))))

	if _lbl_speed != null:
		var ap_tag := " · TỰ LÁI" if ap_active else ""
		if _is_super_compact:
			_lbl_speed.text = "HQ-182 · %.1f KM/H" % kmh
		elif _is_ultra_narrow:
			_lbl_speed.text = "Kilo · %.1f KM/H" % kmh
		else:
			_lbl_speed.text = "Kilo 636 HQ-182 · %.1f KM/H%s" % [kmh, ap_tag]
	if _lbl_power != null:
		var pwr_label := "Ắc Quy" if depth_val > 12.0 else ("Diesel" if _is_ultra_narrow else "Diesel-Điện")
		var state_lbl := "Nổi" if depth_val < 2.0 else ("T.Vọng" if (_is_ultra_narrow and depth_val <= 18.0) else ("Tiềm vọng" if depth_val <= 18.0 else "Lặn sâu"))
		_lbl_power.text = "%s -%.0fm · %s %d%%" % [state_lbl, depth_val, pwr_label, pwr_pct]
	_update_depth_ukc_labels(water_depth_m, ukc_m)

	if _heading_tape != null:
		_heading_tape.set_heading_and_gps(hdg, _sub_ref.global_position)
	if _sonar_ppi != null:
		_sonar_ppi.sub_heading_deg = hdg
	if _eot_slider != null:
		_eot_slider.set_throttle_value(thr_val)
	if ap_active and not _was_autopilot_active:
		if _rudder_helm != null:
			_rudder_helm.reset_rudder(false)
	_was_autopilot_active = ap_active
	if _rudder_helm != null:
		_rudder_helm.set_actual_rudder(rud, heel_deg, drift_deg)
	if _depth_ruler != null:
		_depth_ruler.set_depths(depth_val, tgt_depth)

	for dp_entry in _depth_preset_btns:
		var b: Button = dp_entry["btn"]
		var d: float = float(dp_entry["depth"])
		_set_btn_style(b, _style_active_teal if absf(tgt_depth - d) <= 4.0 else _style_btn)

	if _btn_periscope != null:
		_set_btn_style(_btn_periscope, _style_active_teal if cam_mode == 1 else _style_btn)
	if _btn_floodlight != null:
		_set_btn_style(_btn_floodlight, _style_gold if flood_on else _style_btn)
	if _btn_gps_auto != null:
		var gps_running := ap_active and ap_mode == "gps"
		var gps_pinned := GameState != null and bool(GameState.gps_active)
		_btn_gps_auto.text = "Dừng GPS" if gps_running else "Chạy GPS"
		_set_btn_style(_btn_gps_auto, _style_gold if gps_running else (_style_active_teal if gps_pinned else _style_btn))
	if _btn_dock_port != null:
		var dock_running := ap_active and ap_mode == "return"
		_btn_dock_port.text = "Hủy Neo" if dock_running else "Neo Cảng"
		_set_btn_style(_btn_dock_port, _style_gold if dock_running else _style_btn)


func _update_depth_ukc_labels(water_depth_m: float, ukc_m: float) -> void:
	if _lbl_depth != null:
		var d_prefix := "SÂU " if _is_ultra_narrow else "ĐỘ SÂU "
		_lbl_depth.text = ("%s%.1fm" % [d_prefix, water_depth_m]) if water_depth_m < 10.0 else ("%s%.0fm" % [d_prefix, water_depth_m])
	if _lbl_ukc != null:
		_lbl_ukc.text = ("UKC %.1fm" % ukc_m) if ukc_m < 100.0 else ("UKC %.0fm" % ukc_m)
		var tier := 2 if ukc_m < 2.0 else (1 if ukc_m < 6.0 else 0)
		if tier != _last_ukc_tier:
			_last_ukc_tier = tier
			var col := COL_UKC_DANGER if tier == 2 else (COL_UKC_CAUTION if tier == 1 else COL_UKC_NORMAL)
			_lbl_ukc.add_theme_color_override("font_color", col)


func _apply_safe_area() -> void:
	var vp := get_viewport()
	var base_pad := 6.0 if (vp != null and vp.get_visible_rect().size.y < 360.0) else 12.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, base_pad)
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if _safe_root == null or get_viewport() == null:
		return
	var vp_sz := get_viewport().get_visible_rect().size
	var safe_w := maxf(vp_sz.x - _safe_root.offset_left + _safe_root.offset_right, 320.0)
	var safe_h := maxf(vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom, 240.0)
	var compact_w := safe_w < 1080.0
	var compact_h := safe_h < 460.0
	var ultra_narrow := safe_w < 860.0
	var is_super_compact := safe_w < 680.0
	var is_ultra_short := safe_h < 320.0
	_is_compact_w = compact_w
	_is_ultra_narrow = ultra_narrow
	_is_super_compact = is_super_compact

	var pad_h := 3.5 if is_super_compact else (5.5 if compact_w else 8.0)
	for sb in [_style_btn, _style_active_teal, _style_gold, _style_danger, _style_pressed]:
		if sb != null:
			sb.content_margin_left = pad_h
			sb.content_margin_right = pad_h
	if _style_glass != null:
		var g_pad_h := 7.0 if is_super_compact else (9.0 if ultra_narrow else 12.0)
		var g_pad_v := 4.0 if compact_h else 6.0
		_style_glass.content_margin_left = g_pad_h
		_style_glass.content_margin_right = g_pad_h
		_style_glass.content_margin_top = g_pad_v
		_style_glass.content_margin_bottom = g_pad_v

	if _lbl_speed != null:
		_lbl_speed.add_theme_font_size_override("font_size", 12 if is_super_compact else (13 if compact_w else 14))
	if _lbl_power != null:
		_lbl_power.add_theme_font_size_override("font_size", 11 if compact_h else 12)
	var du_fs := 11 if (compact_w or compact_h) else 12
	if _depth_ukc_row != null:
		_depth_ukc_row.add_theme_constant_override("separation", 4 if compact_w else 6)
	if _lbl_depth != null:
		_lbl_depth.add_theme_font_size_override("font_size", du_fs)
	if _lbl_ukc != null:
		_lbl_ukc.add_theme_font_size_override("font_size", du_fs)

	var pill_max_w := 170.0 if is_super_compact else (194.0 if ultra_narrow else (232.0 if compact_w else 274.0))
	var pill_min_h := _top_pill.get_combined_minimum_size().y if _top_pill != null else 64.0
	var pill_h := maxf(64.0 if (is_ultra_short or compact_h) else 68.0, pill_min_h)
	if _top_pill != null:
		_top_pill.custom_minimum_size = Vector2(pill_max_w, pill_h)
		_top_pill.offset_left = 0.0
		_top_pill.offset_top = 0.0
		_top_pill.offset_right = pill_max_w
		_top_pill.offset_bottom = pill_h

	var btn_fs := 12 if compact_w else 13
	var ico_sz := 14 if is_super_compact else (16 if compact_w else 18)
	var top_btn_h := 46.0 if is_ultra_short else (48.0 if compact_h else 50.0)
	var tr_sep := 3 if is_super_compact else (4 if compact_w else 6)
	var w_xo := 66.0 if is_super_compact else (86.0 if ultra_narrow else (100.0 if compact_w else 156.0))
	var w_ch := 58.0 if is_super_compact else (78.0 if ultra_narrow else (82.0 if compact_w else 98.0))
	var w_ex := 58.0 if is_super_compact else (68.0 if ultra_narrow else (86.0 if compact_w else 96.0))
	var tr_total_w := w_xo + w_ch + w_ex + float(tr_sep * 2) + 4.0

	if _top_right_bar != null:
		_top_right_bar.add_theme_constant_override("separation", tr_sep)
		_top_right_bar.offset_left = -tr_total_w
		_top_right_bar.offset_bottom = top_btn_h + 2.0
	if _btn_xo != null:
		_btn_xo.text = "XO" if is_super_compact else ("Giao XO" if ultra_narrow else ("Giao Phó" if compact_w else "Giao Thuyền Phó"))
		_btn_xo.custom_minimum_size = Vector2(w_xo, top_btn_h)
		_btn_xo.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_xo, "island", ico_sz, Color(1.0, 0.88, 0.42))
	if _btn_chart != null:
		_btn_chart.text = "Đồ" if is_super_compact else "Hải Đồ"
		_btn_chart.custom_minimum_size = Vector2(w_ch, top_btn_h)
		_btn_chart.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_chart, "map", ico_sz, Color(0.42, 0.94, 1.0))
	if _btn_exit != null:
		_btn_exit.text = "Rời" if ultra_narrow else "Rời Cầu"
		_btn_exit.custom_minimum_size = Vector2(w_ex, top_btn_h)
		_btn_exit.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_exit, "exit", ico_sz, Color(1.0, 0.80, 0.76))

	# Dynamically clamp HeadingTape inside [pill_max_w + 6, tr_left - 6] -> strictly 0px overlap at 1.30x!
	if _heading_tape != null:
		var want_tape_w := 178.0 if is_super_compact else (204.0 if ultra_narrow else (236.0 if compact_w else 296.0))
		var tape_h := 38.0 if is_ultra_short else (40.0 if ultra_narrow else (42.0 if compact_w else 44.0))
		var tr_left := safe_w - tr_total_w
		var avail_mid := maxf(tr_left - pill_max_w - 12.0, 96.0)
		var tape_w := minf(want_tape_w, avail_mid)
		var ideal_l := (safe_w - tape_w) * 0.5
		var clamped_l := clampf(ideal_l, pill_max_w + 6.0, maxf(pill_max_w + 6.0, tr_left - tape_w - 6.0))
		_heading_tape.anchor_left = 0.0
		_heading_tape.anchor_right = 0.0
		_heading_tape.custom_minimum_size = Vector2(tape_w, tape_h)
		_heading_tape.offset_left = clamped_l
		_heading_tape.offset_right = clamped_l + tape_w
		_heading_tape.offset_top = 0.0
		_heading_tape.offset_bottom = tape_h

	# Left EOT Throttle Slider guaranteed strictly below _top_pill -> 0px vertical overlap!
	var eot_w := 74.0 if is_super_compact else (82.0 if ultra_narrow else (88.0 if compact_w else 96.0))
	if _eot_slider != null:
		var min_eot_top := pill_h + (4.0 if is_ultra_short else 6.0)
		var avail_eot_h := maxf(safe_h - min_eot_top - 4.0, 128.0)
		var eot_h := minf(204.0 if compact_h else 244.0, avail_eot_h)
		var ideal_top := (safe_h - eot_h) * 0.5
		var final_top := maxf(ideal_top, min_eot_top)
		var final_bot := minf(final_top + eot_h, safe_h - 2.0)
		_eot_slider.set_compact_size(eot_w, maxf(final_bot - final_top, 120.0))
		_eot_slider.anchor_top = 0.0
		_eot_slider.anchor_bottom = 0.0
		_eot_slider.offset_left = 0.0
		_eot_slider.offset_right = eot_w
		_eot_slider.offset_top = final_top
		_eot_slider.offset_bottom = final_bot

	var helm_w := 184.0 if is_super_compact else (200.0 if ultra_narrow else (220.0 if compact_w else 240.0))
	var helm_h := 96.0 if compact_h else 102.0
	var bot_m := 2.0 if is_ultra_short else 4.0
	if _rudder_helm != null:
		_rudder_helm.set_compact_size(helm_w, helm_h)
		_rudder_helm.offset_left = -helm_w
		_rudder_helm.offset_top = -(helm_h + bot_m)
		_rudder_helm.offset_bottom = -bot_m

	# Right Column: pack depth buttons into 1 row when vertical budget is tight (iPhone 1.30x) so 0px overlap with RudderHelm!
	var rs_top := top_btn_h + (3.0 if is_ultra_short else 6.0)
	var helm_top_y := safe_h - (helm_h + bot_m)
	var avail_rs_h := maxf(helm_top_y - rs_top - 4.0, 96.0)
	var pack_depth_1row := avail_rs_h < 158.0
	var show_sonar := not pack_depth_1row

	if _sonar_ppi != null:
		_sonar_ppi.visible = show_sonar
		if show_sonar:
			var ssz := clampf(floorf(avail_rs_h - 102.0), 76.0, 108.0) if compact_h else 108.0
			_sonar_ppi.custom_minimum_size = Vector2(ssz, ssz)
	if _shallow_row != null:
		_shallow_row.visible = not pack_depth_1row
	if _deep_row != null:
		_deep_row.add_theme_constant_override("separation", 3 if pack_depth_1row else (4 if compact_w else 5))

	var tight_rs := pack_depth_1row and avail_rs_h < 126.0
	var depth_btn_h := 38.0 if tight_rs else (44.0 if pack_depth_1row else (46.0 if compact_h else 48.0))
	var insert_idx := 0
	for dp_entry in _depth_preset_btns:
		var bd: Button = dp_entry["btn"]
		var row_i: int = int(dp_entry.get("row", 1))
		if bd != null:
			var target_row := _deep_row if (pack_depth_1row or row_i == 1) else _shallow_row
			if target_row != null and bd.get_parent() != target_row:
				bd.reparent(target_row, false)
			if pack_depth_1row and target_row == _deep_row:
				_deep_row.move_child(bd, insert_idx)
				insert_idx += 1
			var bw := 42.0 if pack_depth_1row else ((60.0 if compact_w else 64.0) if row_i == 0 else (72.0 if compact_w else 78.0))
			bd.custom_minimum_size = Vector2(bw, depth_btn_h)
			bd.add_theme_font_size_override("font_size", 11 if pack_depth_1row else 12)
			if pack_depth_1row:
				bd.icon = null
			else:
				UIIcons.apply_button_icon(bd, str(dp_entry["icon"]), 14 if compact_w else 16, dp_entry["tint"])

	if _depth_ruler != null:
		_depth_ruler.custom_minimum_size = Vector2(180.0 if pack_depth_1row else (124.0 if compact_w else 132.0), 20.0 if tight_rs else (22.0 if pack_depth_1row else (26.0 if compact_h else 28.0)))
	var nav_btn_h := 38.0 if tight_rs else (44.0 if pack_depth_1row else (46.0 if compact_h else 48.0))
	var nav_btn_w := 98.0 if pack_depth_1row else (110.0 if compact_w else 118.0)
	if _btn_gps_auto != null:
		_btn_gps_auto.custom_minimum_size = Vector2(nav_btn_w, nav_btn_h)
		_btn_gps_auto.add_theme_font_size_override("font_size", 11 if pack_depth_1row else 12)
	if _btn_dock_port != null:
		_btn_dock_port.custom_minimum_size = Vector2(nav_btn_w, nav_btn_h)
		_btn_dock_port.add_theme_font_size_override("font_size", 11 if pack_depth_1row else 12)

	if _right_stack != null:
		var rs_sep := 2 if tight_rs else (3 if pack_depth_1row else (4 if compact_h else 5))
		_right_stack.offset_top = rs_top
		_right_stack.offset_left = -228.0 if pack_depth_1row else (-236.0 if compact_w else -248.0)
		_right_stack.offset_bottom = minf(rs_top + (102.0 if tight_rs else (118.0 if pack_depth_1row else (250.0 if compact_h else 276.0))), helm_top_y - 2.0)
		_right_stack.add_theme_constant_override("separation", rs_sep)

	# Bottom-Center Tactical Bar strictly clamped between EOT Slider & RudderHelmControl -> 0px overlap!
	var bot_l := eot_w + 4.0
	var bot_r := helm_w + 4.0
	var bot_sep := 2 if is_super_compact else (3 if compact_w else 5)
	var avail_bot_w := maxf(safe_w - bot_l - bot_r, 180.0)
	var max_each := floorf((avail_bot_w - float(bot_sep * maxi(_tac_btns.size() - 1, 0))) / float(maxi(_tac_btns.size(), 1)))
	var bot_btn_h := 46.0 if is_ultra_short else (48.0 if compact_h else 50.0)
	if _bot_bar != null:
		_bot_bar.add_theme_constant_override("separation", bot_sep)
		_bot_bar.offset_left = bot_l
		_bot_bar.offset_right = -bot_r
		_bot_bar.offset_top = -(bot_btn_h + bot_m)
		_bot_bar.offset_bottom = -bot_m
	for tb in _tac_btns:
		var b: Button = tb["btn"]
		if b != null:
			var icon_only := max_each < 56.0
			b.text = "" if icon_only else (str(tb["lbl_un"]) if compact_w else str(tb["lbl_std"]))
			var want_w := float(tb["w_un"]) if ultra_narrow else (float(tb["w_cmp"]) if compact_w else float(tb["w_std"]))
			var bw := clampf(minf(want_w, max_each), 44.0, maxf(max_each, 44.0))
			b.custom_minimum_size = Vector2(bw, bot_btn_h)
			b.clip_text = true
			b.add_theme_font_size_override("font_size", 11 if is_super_compact else 12)
			UIIcons.apply_button_icon(b, str(tb["icon"]), 18 if icon_only else (14 if ultra_narrow else (15 if compact_w else 17)), tb["tint"])
