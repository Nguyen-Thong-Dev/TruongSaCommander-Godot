extends CanvasLayer
class_name SubmarineHUD

## Dedicated Tàu Ngầm Kilo 636 · HQ-182 Hà Nội Bridge HUD (`SubmarineHUD.tscn`):
## Strictly visible ONLY when Commander directly pilots Kilo 636 · HQ-182 Hà Nội!
## Features:
## - Throttle Ladder (Cần ga), Rudder gauge (Bánh lái), Depth Preset & Step Controls (Độ sâu 0..360m)
## - Live Active Sonar PPI (128x128) detecting Island, DK1, HQ-561, CSB 8002, Blue Whale Song & Abyss Wreck!
## - Tactical Weapons & Sensors: Sonar Ping, Periscope, Klub-S, Torpedo, Deep-Sea Floodlight
## - Prominent `Giao Thuyền Phó` button handing control to AI XO on patrol + `Hải Đồ`!

signal submarine_action_pressed(action_id: String)
signal throttle_selected(throttle_norm: float)
signal depth_preset_selected(depth_m: float)
signal handover_to_xo_pressed
signal open_nautical_chart_pressed
signal exit_submarine_pressed


class SubSonarPPI extends Control:
	var sub_pos: Vector2 = Vector2(68.0, 16.5)
	var sub_yaw: float = 0.0
	var sweep_ang: float = 0.0

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5 - 3.0
		var c := size * 0.5
		var range_m := 2600.0
		var sc := r / range_m

		draw_circle(c, r, Color(0.01, 0.09, 0.11, 0.88))
		for k in [0.33, 0.66, 1.0]:
			draw_arc(c, r * k, 0.0, TAU, 36, Color(0.14, 0.78, 0.56, 0.34), 1.0, true)
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0.14, 0.78, 0.56, 0.25), 1.0)
		draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0.14, 0.78, 0.56, 0.25), 1.0)

		# Rotating sweep beam
		var sw := Vector2(cos(sweep_ang), sin(sweep_ang)) * r
		draw_line(c, c + sw, Color(0.32, 1.0, 0.72, 0.90), 2.0, true)

		# Contacts: Truong Sa Island, DK1/15, Blue Whale, Abyssal Wreck, HQ-561 & CSB 8002
		var snap := IslandCommandManager.get_fleet_snapshot()
		var csb_pos_v: Variant = snap.get("csb8002_pos", Vector2(236.5, 58.0))
		var csb_pos: Vector2 = csb_pos_v as Vector2 if csb_pos_v is Vector2 else Vector2(236.5, 58.0)
		var contacts := [
			{"p": Vector2(0.0, -240.0), "col": Color(0.32, 0.96, 0.52), "rad": 4.2, "lbl": ""}, # Island
			{"p": Vector2(1555.0, 1315.0), "col": Color(1.0, 0.84, 0.24), "rad": 3.5, "lbl": ""}, # DK1
			{"p": Vector2(GameState.whale_world_pos.x, GameState.whale_world_pos.z), "col": Color(0.45, 0.88, 1.0), "rad": 3.2, "lbl": ""}, # Whale
			{"p": Vector2(2260.0, -2500.0), "col": Color(0.95, 0.42, 0.95), "rad": 3.5, "lbl": ""}, # Abyss Wreck
			{"p": snap.get("hq561_pos", Vector2(-66.0, 760.0)), "col": Color(1.0, 0.78, 0.42), "rad": 3.0, "lbl": ""}, # HQ-561
			{"p": csb_pos, "col": Color(1.0, 0.56, 0.22), "rad": 3.6, "lbl": "CSB 8002"}, # CSB 8002 · DN-2000
		]
		var font := ThemeDB.fallback_font
		for ct in contacts:
			var wp: Vector2 = ct["p"]
			var off := (wp - sub_pos) * sc
			if off.length() <= r - 4.0:
				var pt := c + off
				draw_circle(pt, float(ct["rad"]), ct["col"])
				var lbl := str(ct.get("lbl", ""))
				if not lbl.is_empty():
					draw_arc(pt, float(ct["rad"]) + 1.8, 0.0, TAU, 16, Color(1.0, 0.92, 0.78, 0.88), 1.1, true)
					if font != null:
						var lx := clampf(pt.x + 5.0 if pt.x <= c.x + 12.0 else pt.x - 46.0, 6.0, size.x - 46.0)
						var ly := clampf(pt.y + 3.0, 11.0, size.y - 6.0)
						draw_string(font, Vector2(lx, ly), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.88, 0.62, 0.96))

		# Center submarine marker
		draw_circle(c, 3.5, Color(0.96, 1.0, 0.98))
		draw_arc(c, r, 0.0, TAU, 44, Color(0.22, 0.92, 0.76, 0.88), 2.0, true)


var _sub_ref: SSN189Submarine = null
var _safe_root: Control = null
var _lbl_bridge: Label = null
var _lbl_rudder: Label = null
var _sonar_ppi: SubSonarPPI = null
var _update_timer: float = 0.0

var _style_bridge: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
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
	_style_bridge = StyleBoxFlat.new()
	_style_bridge.bg_color = Color(0.02, 0.09, 0.15, 0.86)
	_style_bridge.border_width_left = 1
	_style_bridge.border_width_top = 1
	_style_bridge.border_width_right = 1
	_style_bridge.border_width_bottom = 1
	_style_bridge.border_color = Color(0.24, 0.88, 0.78, 0.76)
	_style_bridge.corner_radius_top_left = 16
	_style_bridge.corner_radius_top_right = 16
	_style_bridge.corner_radius_bottom_right = 16
	_style_bridge.corner_radius_bottom_left = 16
	_style_bridge.content_margin_left = 14.0
	_style_bridge.content_margin_top = 7.0
	_style_bridge.content_margin_right = 14.0
	_style_bridge.content_margin_bottom = 7.0

	_style_btn = _style_bridge.duplicate() as StyleBoxFlat
	_style_btn.corner_radius_top_left = 12
	_style_btn.corner_radius_top_right = 12
	_style_btn.corner_radius_bottom_right = 12
	_style_btn.corner_radius_bottom_left = 12
	_style_btn.content_margin_left = 9.0
	_style_btn.content_margin_right = 9.0

	_style_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_gold.bg_color = Color(0.18, 0.14, 0.04, 0.90)
	_style_gold.border_color = Color(0.98, 0.82, 0.30, 0.95)

	_style_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_danger.bg_color = Color(0.32, 0.09, 0.11, 0.88)
	_style_danger.border_color = Color(1.0, 0.50, 0.42, 0.92)

	_style_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_pressed.bg_color = Color(0.12, 0.44, 0.42, 0.96)


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Bridge Telemetry Pill
	var top_p := PanelContainer.new()
	top_p.add_theme_stylebox_override("panel", _style_bridge)
	top_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_p)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 7)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_p.add_child(top_hb)
	top_hb.add_child(UIIcons.make_icon_rect("submarine", 18, Color(0.45, 0.98, 0.88)))

	_lbl_bridge = Label.new()
	_lbl_bridge.add_theme_font_size_override("font_size", 13)
	_lbl_bridge.add_theme_color_override("font_color", Color(0.54, 0.98, 0.88))
	_lbl_bridge.text = "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội · 0.0 kt · Sâu 0m · HDG 270° · Diesel-Điện 18%"
	top_hb.add_child(_lbl_bridge)

	# 2. Top-Right: `Giao Thuyền Phó`, `Hải Đồ`, `Rời Cầu`
	var tr := HBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -410.0
	tr.offset_bottom = 48.0
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 6)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(tr)

	var b_xo := _make_btn("Giao Thuyền Phó", Vector2(158, 44), _style_gold, Color(1.0, 0.94, 0.58), "island", Color(1.0, 0.88, 0.42))
	b_xo.pressed.connect(func() -> void: handover_to_xo_pressed.emit())
	tr.add_child(b_xo)

	var b_chart := _make_btn("Hải Đồ", Vector2(96, 44), _style_btn, Color(0.92, 0.99, 0.98), "map", Color(0.42, 0.94, 1.0))
	b_chart.pressed.connect(func() -> void: open_nautical_chart_pressed.emit())
	tr.add_child(b_chart)

	var b_exit := _make_btn("Rời Cầu", Vector2(92, 44), _style_danger, Color(1.0, 0.92, 0.90), "exit", Color(1.0, 0.80, 0.76))
	b_exit.pressed.connect(func() -> void: exit_submarine_pressed.emit())
	tr.add_child(b_exit)

	# 3. Left Vertical Throttle Ladder (Cần Ga) + Rudder Indicator (shifted up to leave room for mobile touch joystick)
	var left_vb := VBoxContainer.new()
	left_vb.anchor_top = 0.5
	left_vb.anchor_bottom = 0.5
	left_vb.offset_top = -176.0
	left_vb.offset_right = 104.0
	left_vb.offset_bottom = 38.0
	left_vb.add_theme_constant_override("separation", 6)
	left_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(left_vb)

	for th in [["Toàn", 1.0, "arrow_up"], ["Tiến", 0.55, "arrow_up"], ["Dừng", 0.0, "pause"], ["Lùi", -0.6, "arrow_down"]]:
		var val: float = float(th[1])
		var bt := _make_btn(str(th[0]), Vector2(96, 44), _style_btn, Color(0.92, 0.99, 0.98), str(th[2]), Color(0.42, 0.94, 0.86))
		bt.pressed.connect(func() -> void: throttle_selected.emit(val))
		left_vb.add_child(bt)

	var rud_p := PanelContainer.new()
	rud_p.add_theme_stylebox_override("panel", _style_bridge)
	rud_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vb.add_child(rud_p)
	_lbl_rudder = Label.new()
	_lbl_rudder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rudder.add_theme_font_size_override("font_size", 11)
	_lbl_rudder.text = "Lái: 0°"
	rud_p.add_child(_lbl_rudder)

	# 4. Right Column: Circular Active Sonar PPI + Depth Ladder (Độ Sâu)
	var right_vb := VBoxContainer.new()
	right_vb.anchor_left = 1.0
	right_vb.anchor_right = 1.0
	right_vb.offset_left = -132.0
	right_vb.offset_top = 56.0
	right_vb.offset_bottom = 410.0
	right_vb.add_theme_constant_override("separation", 6)
	right_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(right_vb)

	_sonar_ppi = SubSonarPPI.new()
	_sonar_ppi.name = "ActiveSonarPPI"
	_sonar_ppi.custom_minimum_size = Vector2(126, 126)
	right_vb.add_child(_sonar_ppi)

	for dp in [["Nổi 0m", 0.0, "arrow_up"], ["-25m", 25.0, "depth"], ["-182m Cổ", 182.0, "depth"], ["Lặn +20m", -1.0, "arrow_down"]]:
		var dm: float = float(dp[1])
		var bd := _make_btn(str(dp[0]), Vector2(124, 44), _style_btn, Color(0.92, 0.99, 0.98), str(dp[2]), Color(0.42, 0.94, 0.86))
		if dm >= 0.0:
			bd.pressed.connect(func() -> void: depth_preset_selected.emit(dm))
		else:
			bd.pressed.connect(func() -> void: submarine_action_pressed.emit("depth_down"))
		right_vb.add_child(bd)

	# 5. Bottom-Center Tactical Weapons & Sensors Bar (Sonar, Periscope, VLS, Torpedo, Floodlight)
	var bot_hb := HBoxContainer.new()
	bot_hb.anchor_left = 0.5
	bot_hb.anchor_top = 1.0
	bot_hb.anchor_right = 0.5
	bot_hb.anchor_bottom = 1.0
	bot_hb.offset_left = -320.0
	bot_hb.offset_top = -62.0
	bot_hb.offset_right = 320.0
	bot_hb.offset_bottom = -10.0
	bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_hb.add_theme_constant_override("separation", 8)
	bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(bot_hb)

	var tac := [
		["Sonar", "sonar_ping", _style_btn, "sonar", Color(0.42, 0.96, 0.86)],
		["Tiềm Vọng", "periscope", _style_btn, "periscope", Color(0.45, 0.92, 1.0)],
		["Klub-S", "vls", _style_danger, "missile", Color(1.0, 0.78, 0.72)],
		["Ngư Lôi", "torpedo", _style_danger, "torpedo", Color(1.0, 0.78, 0.72)],
		["Đèn Pha", "floodlight", _style_gold, "light", Color(1.0, 0.90, 0.45)],
	]
	for item in tac:
		var aid: String = str(item[1])
		var b := _make_btn(str(item[0]), Vector2(114, 46), item[2], Color(0.92, 0.99, 0.98), str(item[3]), item[4])
		b.pressed.connect(func() -> void: submarine_action_pressed.emit(aid))
		bot_hb.add_child(b)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.92, 0.99, 0.98), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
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
		UIIcons.apply_button_icon(b, icon_id, 17, icon_tint)
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


func show_for_submarine(sub: SSN189Submarine) -> void:
	_sub_ref = sub
	visible = (sub != null)
	_refresh_bridge()


func hide_hud() -> void:
	_sub_ref = null
	visible = false


func _process(delta: float) -> void:
	if not visible or _sub_ref == null or not is_instance_valid(_sub_ref):
		return
	if _sonar_ppi != null:
		_sonar_ppi.sweep_ang = fposmod(_sonar_ppi.sweep_ang + delta * 1.65, TAU)
		_sonar_ppi.sub_pos = GameState.sub_pos
		_sonar_ppi.queue_redraw()
	_update_timer += delta
	if _update_timer >= 0.15:
		_update_timer = 0.0
		_refresh_bridge()


func _refresh_bridge() -> void:
	if _sub_ref == null or not is_instance_valid(_sub_ref):
		return
	var tel := _sub_ref.get_sub_telemetry_dict()
	if _lbl_bridge != null:
		var depth_val := float(tel["depth"])
		var pwr_label := "Ắc Quy" if depth_val > 12.0 else "Diesel-Điện"
		_lbl_bridge.text = "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội · %.1f kt · Sâu %.0fm (→%.0fm) · HDG %03d° · %s %d%% · Đèn: %s" % [
			float(tel["knots"]),
			depth_val,
			float(tel["target_depth"]),
			int(tel["heading"]),
			pwr_label,
			int(round(float(tel["pwr_pct"]))),
			"BẬT" if bool(tel["floodlight_on"]) else "TẮT",
		]
	if _lbl_rudder != null:
		var r_deg := int(round(float(tel["rudder"]) * 35.0))
		_lbl_rudder.text = "Bánh lái: %+d°" % r_deg


func _apply_safe_area() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0 or _safe_root == null:
		return
	var pad := 12.0
	var il := pad; var it := pad; var ir := pad; var ib := pad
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
