extends CanvasLayer
class_name VehicleHUD

## V9.0.0 — Modern Naval Glass HUD for CommanderJeep (UAZ-469), KamAZ-65224, CQBoat (CQ-01), CSBRhibCano (CSB 8002-01), HQ179Boat & HelicopterEC225
## - Digital speedometer card (100% Metric KM/H + Gear P/R/N/D for Jeep/Truck; KM/H for CQ-01/RHIB/HQ-179-01; KM/H + ALT m for EC-225)
## - Top-Center HeadingTapeControl (scrolling compass + GPS target arrow)
## - Adaptive action buttons (Đèn / Còi / Tài Xế Hùng / Thủy Thủ Lái / Cẩu Lên Tàu / Chạy GPS / Neo Cảng, 100% UIIcons)
## - Dedicated multi-touch Left/Right Steer buttons + Steering Wheel Indicator (Bottom-Left) &
##   PHANH / LÙI + GA pedals (Bottom-Right) for Jeep, CQ-01 & RHIB; hidden completely for EC-225!

signal exit_vehicle_pressed
signal vehicle_action_pressed(action_id: String)
signal camera_toggle_pressed
signal tablet_requested(tab_idx: int)
signal photo_mode_requested
signal chauffeur_switch_requested

const COL_UKC_NORMAL := Color(0.38, 0.96, 0.90)
const COL_UKC_CAUTION := Color(1.0, 0.86, 0.28)
const COL_UKC_DANGER := Color(1.0, 0.34, 0.30)


class SteerAngleIndicator extends Control:
	var steer_norm: float = 0.0    # -1.0 = full left, 0.0 = center, +1.0 = full right
	var max_deg: float = 29.0
	var title_prefix: String = "VÔ-LĂNG"
	var accent_color: Color = Color(0.38, 0.90, 1.0)
	var _last_drawn: float = -999.0

	func _init() -> void:
		custom_minimum_size = Vector2(184.0, 30.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_steer_norm(val: float, max_angle_deg: float = 29.0, prefix: String = "VÔ-LĂNG") -> void:
		var clamped := clampf(val, -1.0, 1.0)
		if absf(clamped - _last_drawn) >= 0.015 or title_prefix != prefix or absf(max_deg - max_angle_deg) > 0.5:
			steer_norm = clamped
			max_deg = max_angle_deg
			title_prefix = prefix
			_last_drawn = clamped
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 60.0 or h < 16.0:
			return
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0.0, 0.0, w, h), TacticalHUDWidgets.GLASS_BG, true)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(accent_color.r, accent_color.g, accent_color.b, 0.65), false, 1.0)

		var deg_i := int(round(absf(steer_norm) * max_deg))
		var lbl := "%s 0°" % title_prefix
		var col := Color(0.92, 0.98, 1.0)
		if steer_norm < -0.04:
			lbl = "TRÁI %02d°" % deg_i
			col = Color(0.42, 0.96, 1.0)
		elif steer_norm > 0.04:
			lbl = "PHẢI %02d°" % deg_i
			col = Color(0.38, 0.98, 0.72)

		if font != null:
			draw_string(font, Vector2(0.0, 14.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, w, 12, col)

		var bar_l := 10.0
		var bar_w := w - 20.0
		var bar_cx := bar_l + bar_w * 0.5
		var bar_y := h - 8.5
		draw_rect(Rect2(bar_l, bar_y, bar_w, 5.0), Color(0.01, 0.04, 0.08, 0.92), true)
		var fill_x := bar_cx + steer_norm * (bar_w * 0.5)
		if absf(fill_x - bar_cx) > 1.0:
			draw_rect(Rect2(minf(bar_cx, fill_x), bar_y + 0.5, absf(fill_x - bar_cx), 4.0), col, true)
		draw_line(Vector2(bar_cx, bar_y - 1.5), Vector2(bar_cx, bar_y + 6.5), Color(0.96, 0.99, 1.0, 0.85), 1.4)
		draw_circle(Vector2(fill_x, bar_y + 2.5), 3.0, col)


var _active_vehicle: Node = null
var _vehicle_kind: String = "jeep" # "jeep" | "truck" | "cq" | "rhib" | "hq179_boat" | "heli"
var _safe_root: Control = null
var _speed_card: PanelContainer = null
var _marine_depth_pill: PanelContainer = null
var _lbl_depth: Label = null
var _lbl_ukc: Label = null
var _last_ukc_tier: int = -1
var _cargo_status_pill: PanelContainer = null
var _ico_cargo_status: TextureRect = null
var _lbl_cargo_status: Label = null
var _last_cargo_tier: int = -1

var _ico_vehicle: TextureRect = null
var _lbl_speed_num: Label = null
var _lbl_speed_unit: Label = null
var _lbl_badge: Label = null
var _lbl_subinfo: Label = null
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null
var _top_right_bar: HBoxContainer = null
var _btn_tablet: Button = null
var _btn_photo: Button = null
var _btn_cam: Button = null
var _btn_exit: Button = null
var _is_compact_w: bool = false
var _is_super_compact: bool = false
var _action_bar: VBoxContainer = null
var _action_row_top: HBoxContainer = null
var _action_row_bot: HBoxContainer = null
var _action_buttons: Array[Button] = []
var _steer_hb: HBoxContainer = null

var _steer_cluster: VBoxContainer = null
var _steer_indicator: SteerAngleIndicator = null
var _btn_steer_left: Button = null
var _btn_steer_right: Button = null
var _steer_left_held: bool = false
var _steer_right_held: bool = false
var _steer_left_mouse_held: bool = false
var _steer_right_mouse_held: bool = false
var _steer_left_touch_id: int = -1
var _steer_right_touch_id: int = -1

var _pedal_bar: HBoxContainer = null
var _btn_brake_pedal: Button = null
var _btn_gas_pedal: Button = null
var _gas_held: bool = false
var _brake_held: bool = false
var _gas_mouse_held: bool = false
var _brake_mouse_held: bool = false
var _gas_touch_id: int = -1
var _brake_touch_id: int = -1
var _btn_gps_auto: Button = null
var _btn_dock_port: Button = null
var _btn_return_mothership: Button = null
var _btn_hoist: Button = null
var _btn_sar_hoist: Button = null
var _btn_cargo_op: Button = null
var _btn_chauffeur_switch: Button = null
var _heli_alt_bar: VBoxContainer = null
var _btn_heli_alt_up: Button = null
var _btn_heli_alt_down: Button = null
var _heli_alt_up_held: bool = false
var _heli_alt_down_held: bool = false
var _heli_alt_up_touch_id: int = -1
var _heli_alt_down_touch_id: int = -1
var _last_heli_manual_state: int = -1
var _update_timer: float = 0.0

var _style_glass: StyleBoxFlat = null
var _style_badge: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active_cyan: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_sar_orange: StyleBoxFlat = null
var _style_exit: StyleBoxFlat = null
var _style_steer: StyleBoxFlat = null
var _style_steer_active: StyleBoxFlat = null
var _style_pedal_gas: StyleBoxFlat = null
var _style_pedal_brake: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null
var _style_depth_normal: StyleBoxFlat = null
var _style_depth_caution: StyleBoxFlat = null
var _style_depth_danger: StyleBoxFlat = null
var _last_hoist_state: int = -1
var _last_sar_hoist_state: int = -1


func _ready() -> void:
	layer = 12
	visible = false
	_init_styles()
	_build_ui()
	visibility_changed.connect(_on_visibility_changed)
	get_viewport().size_changed.connect(_apply_safe_area)
	if GameState != null and not GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _exit_tree() -> void:
	_clear_all_touch_holds()
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.disconnect(_apply_safe_area)
	_active_vehicle = null
	_btn_sar_hoist = null
	_style_sar_orange = null
	_heli_alt_bar = null
	_btn_heli_alt_up = null
	_btn_heli_alt_down = null


func _init_styles() -> void:
	_style_glass = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 14, 12.0, 6.0, 1
	)
	_style_badge = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.24, 0.36, 0.92), TacticalHUDWidgets.BORDER_BRASS, 8, 8.0, 3.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 11, 10.0, 6.0, 1
	)
	_style_active_cyan = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.48, 0.92), Color(0.46, 0.95, 1.0, 0.96), 11, 10.0, 6.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.20, 0.14, 0.04, 0.92), TacticalHUDWidgets.BORDER_BRASS, 11, 10.0, 6.0, 1
	)
	_style_sar_orange = TacticalHUDWidgets.make_glass_style(
		Color(0.38, 0.15, 0.04, 0.94), Color(1.0, 0.62, 0.20, 0.98), 11, 10.0, 6.0, 2
	)
	_style_exit = TacticalHUDWidgets.make_glass_style(
		Color(0.32, 0.10, 0.12, 0.90), TacticalHUDWidgets.BORDER_DANGER, 11, 10.0, 6.0, 1
	)
	_style_steer = TacticalHUDWidgets.make_glass_style(
		Color(0.04, 0.14, 0.24, 0.88), Color(0.38, 0.90, 1.0, 0.86), 14, 6.0, 6.0, 1
	)
	_style_steer_active = TacticalHUDWidgets.make_glass_style(
		Color(0.10, 0.36, 0.52, 0.96), Color(0.84, 0.98, 1.0, 0.98), 14, 6.0, 6.0, 2
	)
	_style_pedal_gas = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.28, 0.22, 0.88), Color(0.36, 0.96, 0.68, 0.90), 14, 6.0, 6.0, 1
	)
	_style_pedal_brake = TacticalHUDWidgets.make_glass_style(
		Color(0.34, 0.10, 0.12, 0.88), Color(1.0, 0.52, 0.44, 0.90), 14, 6.0, 6.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.14, 0.42, 0.58, 0.96), Color(0.86, 0.98, 1.0, 0.98), 11, 10.0, 6.0, 1
	)
	_style_depth_normal = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 10, 9.0, 3.0, 1
	)
	_style_depth_caution = TacticalHUDWidgets.make_glass_style(
		Color(0.14, 0.12, 0.04, 0.88), TacticalHUDWidgets.BORDER_BRASS, 10, 9.0, 3.0, 1
	)
	_style_depth_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.22, 0.06, 0.07, 0.90), TacticalHUDWidgets.BORDER_DANGER, 10, 9.0, 3.0, 1
	)


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Digital Speedometer & Gear/Altitude Card
	_speed_card = PanelContainer.new()
	_speed_card.name = "SpeedometerCard"
	_speed_card.add_theme_stylebox_override("panel", _style_glass)
	_speed_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_speed_card)

	var sc_hb := HBoxContainer.new()
	sc_hb.add_theme_constant_override("separation", 9)
	sc_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_card.add_child(sc_hb)

	_ico_vehicle = UIIcons.make_icon_rect("jeep", 22, Color(0.76, 0.96, 0.42))
	sc_hb.add_child(_ico_vehicle)

	var num_box := HBoxContainer.new()
	num_box.add_theme_constant_override("separation", 4)
	num_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_hb.add_child(num_box)

	_lbl_speed_num = Label.new()
	_lbl_speed_num.add_theme_font_size_override("font_size", 24)
	_lbl_speed_num.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	_lbl_speed_num.text = "00"
	_lbl_speed_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_box.add_child(_lbl_speed_num)

	_lbl_speed_unit = Label.new()
	_lbl_speed_unit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_lbl_speed_unit.add_theme_font_size_override("font_size", 12)
	_lbl_speed_unit.add_theme_color_override("font_color", Color(0.56, 0.88, 0.98))
	_lbl_speed_unit.text = "KM/H"
	_lbl_speed_unit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_box.add_child(_lbl_speed_unit)

	var badge_p := PanelContainer.new()
	badge_p.add_theme_stylebox_override("panel", _style_badge)
	badge_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_hb.add_child(badge_p)

	_lbl_badge = Label.new()
	_lbl_badge.add_theme_font_size_override("font_size", 13)
	_lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_lbl_badge.text = "P"
	_lbl_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_p.add_child(_lbl_badge)

	_lbl_subinfo = Label.new()
	_lbl_subinfo.add_theme_font_size_override("font_size", 13)
	_lbl_subinfo.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
	_lbl_subinfo.text = "UAZ-469"
	_lbl_subinfo.clip_text = true
	_lbl_subinfo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_subinfo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_hb.add_child(_lbl_subinfo)

	# 1B. Top-Left Marine Depth & UKC Pill (strictly visible ONLY for marine vessels "cq" / "rhib", hidden for Jeep & EC-225!)
	_marine_depth_pill = PanelContainer.new()
	_marine_depth_pill.name = "MarineDepthUKCPill"
	_marine_depth_pill.add_theme_stylebox_override("panel", _style_depth_normal)
	_marine_depth_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marine_depth_pill.visible = false
	_safe_root.add_child(_marine_depth_pill)

	var du_hb := HBoxContainer.new()
	du_hb.add_theme_constant_override("separation", 8)
	du_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	du_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marine_depth_pill.add_child(du_hb)

	_lbl_depth = Label.new()
	_lbl_depth.name = "MarineDepthLabel"
	_lbl_depth.add_theme_font_size_override("font_size", 12)
	_lbl_depth.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_depth.text = "ĐỘ SÂU 12m"
	_lbl_depth.clip_text = true
	_lbl_depth.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_depth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	du_hb.add_child(_lbl_depth)

	_lbl_ukc = Label.new()
	_lbl_ukc.name = "MarineUKCLabel"
	_lbl_ukc.add_theme_font_size_override("font_size", 12)
	_lbl_ukc.add_theme_color_override("font_color", COL_UKC_NORMAL)
	_lbl_ukc.text = "UKC 11.2m"
	_lbl_ukc.clip_text = true
	_lbl_ukc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_ukc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_ukc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	du_hb.add_child(_lbl_ukc)

	# 1C. Top-Left Truck Cargo Status Chip (strictly visible ONLY for "truck" KamAZ-65224!)
	_cargo_status_pill = PanelContainer.new()
	_cargo_status_pill.name = "TruckCargoStatusPill"
	_cargo_status_pill.add_theme_stylebox_override("panel", _style_depth_normal)
	_cargo_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cargo_status_pill.visible = false
	_safe_root.add_child(_cargo_status_pill)

	var cg_hb := HBoxContainer.new()
	cg_hb.add_theme_constant_override("separation", 6)
	cg_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	cg_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cargo_status_pill.add_child(cg_hb)

	_ico_cargo_status = UIIcons.make_icon_rect("warehouse", 14, Color(0.86, 0.94, 0.48))
	_ico_cargo_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cg_hb.add_child(_ico_cargo_status)

	_lbl_cargo_status = Label.new()
	_lbl_cargo_status.name = "TruckCargoStatusLabel"
	_lbl_cargo_status.add_theme_font_size_override("font_size", 12)
	_lbl_cargo_status.add_theme_color_override("font_color", Color(0.84, 0.95, 1.0))
	_lbl_cargo_status.text = "THÙNG HÀNG: TRỐNG"
	_lbl_cargo_status.clip_text = true
	_lbl_cargo_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cargo_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_cargo_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_hb.add_child(_lbl_cargo_status)

	# 2. Top-Center Scrolling Heading Tape (HDG + GPS bearing, 296x44)
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HeadingTape"
	_heading_tape.accent_color = Color(0.38, 0.90, 1.0)
	_heading_tape.anchor_left = 0.5
	_heading_tape.anchor_right = 0.5
	_heading_tape.offset_left = -148.0
	_heading_tape.offset_top = 0.0
	_heading_tape.offset_right = 148.0
	_heading_tape.offset_bottom = 44.0
	_safe_root.add_child(_heading_tape)

	# 3. Top-Right Ergonomic Controls (50pt height)
	_top_right_bar = HBoxContainer.new()
	_top_right_bar.name = "TopRightBar"
	_top_right_bar.anchor_left = 1.0
	_top_right_bar.anchor_right = 1.0
	_top_right_bar.offset_left = -362.0
	_top_right_bar.offset_bottom = 52.0
	_top_right_bar.alignment = BoxContainer.ALIGNMENT_END
	_top_right_bar.add_theme_constant_override("separation", 6)
	_top_right_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_right_bar)

	_btn_tablet = _make_btn("Tablet", Vector2(96, 50), _style_btn, Color(0.95, 0.99, 1.0), "tablet", Color(0.45, 0.92, 1.0))
	_btn_tablet.pressed.connect(func() -> void: tablet_requested.emit(0))
	_top_right_bar.add_child(_btn_tablet)

	_btn_photo = _make_btn("", Vector2(52, 50), _style_btn, Color(0.95, 0.99, 1.0), "camera", Color.WHITE)
	_btn_photo.pressed.connect(func() -> void: photo_mode_requested.emit())
	_top_right_bar.add_child(_btn_photo)

	_btn_cam = _make_btn("Camera", Vector2(96, 50), _style_btn, Color(0.95, 0.99, 1.0), "eye", Color.WHITE)
	_btn_cam.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_top_right_bar.add_child(_btn_cam)

	_btn_exit = _make_btn("Xuống", Vector2(94, 50), _style_exit, Color(1.0, 0.94, 0.92), "exit", Color(1.0, 0.82, 0.78))
	_btn_exit.pressed.connect(func() -> void: exit_vehicle_pressed.emit())
	_top_right_bar.add_child(_btn_exit)

	# 4. Bottom-Center Adaptive Action Strip (1-row desktop / auto 2-row compact so 0px overlap with Steer & Pedals!)
	_action_bar = VBoxContainer.new()
	_action_bar.name = "BottomActionBar"
	_action_bar.anchor_left = 0.0
	_action_bar.anchor_top = 1.0
	_action_bar.anchor_right = 1.0
	_action_bar.anchor_bottom = 1.0
	_action_bar.offset_left = 192.0
	_action_bar.offset_top = -108.0
	_action_bar.offset_right = -204.0
	_action_bar.offset_bottom = -6.0
	_action_bar.alignment = BoxContainer.ALIGNMENT_END
	_action_bar.add_theme_constant_override("separation", 4)
	_action_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_action_bar)

	_action_row_top = HBoxContainer.new()
	_action_row_top.name = "ActionRowTop"
	_action_row_top.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row_top.add_theme_constant_override("separation", 5)
	_action_row_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_row_top.visible = false
	_action_bar.add_child(_action_row_top)

	_action_row_bot = HBoxContainer.new()
	_action_row_bot.name = "ActionRowBottom"
	_action_row_bot.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row_bot.add_theme_constant_override("separation", 6)
	_action_row_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_bar.add_child(_action_row_bot)

	# 5. Bottom-Left Dedicated Multi-Touch Steering Cluster (SteerAngleIndicator + TRÁI / PHẢI 88x74pt)
	_steer_cluster = VBoxContainer.new()
	_steer_cluster.name = "TouchSteerCluster"
	_steer_cluster.anchor_left = 0.0
	_steer_cluster.anchor_top = 1.0
	_steer_cluster.anchor_right = 0.0
	_steer_cluster.anchor_bottom = 1.0
	_steer_cluster.offset_left = 0.0
	_steer_cluster.offset_top = -114.0
	_steer_cluster.offset_right = 184.0
	_steer_cluster.offset_bottom = -6.0
	_steer_cluster.add_theme_constant_override("separation", 4)
	_steer_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_steer_cluster)

	_steer_indicator = SteerAngleIndicator.new()
	_steer_indicator.name = "SteerAngleIndicator"
	_steer_cluster.add_child(_steer_indicator)

	_steer_hb = HBoxContainer.new()
	_steer_hb.name = "SteerButtonsRow"
	_steer_hb.add_theme_constant_override("separation", 8)
	_steer_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_steer_cluster.add_child(_steer_hb)

	_btn_steer_left = _make_tactile_control_btn("TRÁI", Vector2(88, 74), _style_steer, Color(0.92, 0.99, 1.0), "arrow_left", Color(0.45, 0.95, 1.0), 14)
	_btn_steer_left.name = "SteerLeftBtn"
	_steer_hb.add_child(_btn_steer_left)

	_btn_steer_right = _make_tactile_control_btn("PHẢI", Vector2(88, 74), _style_steer, Color(0.92, 0.99, 1.0), "arrow_right", Color(0.45, 0.95, 1.0), 14)
	_btn_steer_right.name = "SteerRightBtn"
	_steer_hb.add_child(_btn_steer_right)

	# 6. Bottom-Right Multi-Touch Pedals (PHANH / LÙI + GA 94x74pt, shown ONLY for Jeep & CQ-01!)
	_pedal_bar = HBoxContainer.new()
	_pedal_bar.name = "TouchPedalBar"
	_pedal_bar.anchor_left = 1.0
	_pedal_bar.anchor_top = 1.0
	_pedal_bar.anchor_right = 1.0
	_pedal_bar.anchor_bottom = 1.0
	_pedal_bar.offset_left = -196.0
	_pedal_bar.offset_top = -80.0
	_pedal_bar.offset_right = 0.0
	_pedal_bar.offset_bottom = -6.0
	_pedal_bar.alignment = BoxContainer.ALIGNMENT_END
	_pedal_bar.add_theme_constant_override("separation", 8)
	_pedal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_pedal_bar)

	_btn_brake_pedal = _make_tactile_control_btn("PHANH / LÙI", Vector2(94, 74), _style_pedal_brake, Color(1.0, 0.93, 0.90), "arrow_down", Color(1.0, 0.72, 0.66), 13)
	_btn_brake_pedal.name = "BrakePedalBtn"
	_pedal_bar.add_child(_btn_brake_pedal)

	_btn_gas_pedal = _make_tactile_control_btn("GA", Vector2(94, 74), _style_pedal_gas, Color(0.92, 1.0, 0.96), "arrow_up", Color(0.46, 0.98, 0.74), 14)
	_btn_gas_pedal.name = "GasPedalBtn"
	_pedal_bar.add_child(_btn_gas_pedal)

	# 7. Right-Edge Helicopter Manual-Flight Altitude Controls (LÊN / XUỐNG, shown ONLY during EC-225 MANUAL_FLIGHT!)
	_heli_alt_bar = VBoxContainer.new()
	_heli_alt_bar.name = "HeliAltitudeBar"
	_heli_alt_bar.anchor_left = 1.0
	_heli_alt_bar.anchor_top = 1.0
	_heli_alt_bar.anchor_right = 1.0
	_heli_alt_bar.anchor_bottom = 1.0
	_heli_alt_bar.offset_left = -82.0
	_heli_alt_bar.offset_top = -232.0
	_heli_alt_bar.offset_right = -4.0
	_heli_alt_bar.offset_bottom = -114.0
	_heli_alt_bar.alignment = BoxContainer.ALIGNMENT_END
	_heli_alt_bar.add_theme_constant_override("separation", 6)
	_heli_alt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heli_alt_bar.visible = false
	_safe_root.add_child(_heli_alt_bar)

	_btn_heli_alt_up = _make_tactile_control_btn("LÊN", Vector2(76, 54), _style_pedal_gas, Color(0.92, 1.0, 0.96), "arrow_up", Color(0.46, 0.98, 0.74), 12)
	_btn_heli_alt_up.name = "HeliAltUpBtn"
	_btn_heli_alt_up.button_down.connect(_on_heli_alt_up_down)
	_btn_heli_alt_up.button_up.connect(_on_heli_alt_up_up)
	_btn_heli_alt_up.tree_exited.connect(_clear_heli_alt_holds)
	_heli_alt_bar.add_child(_btn_heli_alt_up)

	_btn_heli_alt_down = _make_tactile_control_btn("XUỐNG", Vector2(76, 54), _style_gold, Color(1.0, 0.96, 0.86), "arrow_down", Color(1.0, 0.82, 0.40), 12)
	_btn_heli_alt_down.name = "HeliAltDownBtn"
	_btn_heli_alt_down.button_down.connect(_on_heli_alt_down_down)
	_btn_heli_alt_down.button_up.connect(_on_heli_alt_down_up)
	_btn_heli_alt_down.tree_exited.connect(_clear_heli_alt_holds)
	_heli_alt_bar.add_child(_btn_heli_alt_down)


func _make_tactile_control_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color, icon_id: String, icon_tint: Color, font_size: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.text = lbl
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_pressed)
	if not icon_id.is_empty():
		b.icon = UIIcons.get_icon(icon_id, icon_tint)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 22)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return b


func _on_visibility_changed() -> void:
	if not visible:
		_clear_all_touch_holds()


func _clear_all_touch_holds() -> void:
	_steer_left_held = false
	_steer_right_held = false
	_steer_left_mouse_held = false
	_steer_right_mouse_held = false
	_steer_left_touch_id = -1
	_steer_right_touch_id = -1
	_gas_held = false
	_brake_held = false
	_gas_mouse_held = false
	_brake_mouse_held = false
	_gas_touch_id = -1
	_brake_touch_id = -1
	_set_steer_state(false, false)
	_set_pedal_state(false, false)
	_clear_heli_alt_holds()


func _on_heli_alt_up_down() -> void:
	_heli_alt_up_held = true
	_sync_heli_alt_input()


func _on_heli_alt_up_up() -> void:
	_heli_alt_up_held = false
	_sync_heli_alt_input()


func _on_heli_alt_down_down() -> void:
	_heli_alt_down_held = true
	_sync_heli_alt_input()


func _on_heli_alt_down_up() -> void:
	_heli_alt_down_held = false
	_sync_heli_alt_input()


func _clear_heli_alt_holds() -> void:
	_heli_alt_up_held = false
	_heli_alt_down_held = false
	_heli_alt_up_touch_id = -1
	_heli_alt_down_touch_id = -1
	_sync_heli_alt_input()


func _sync_heli_alt_input() -> void:
	var up_on := _heli_alt_up_held or (_heli_alt_up_touch_id != -1)
	var dn_on := _heli_alt_down_held or (_heli_alt_down_touch_id != -1)
	if _btn_heli_alt_up != null and is_instance_valid(_btn_heli_alt_up):
		_btn_heli_alt_up.modulate = Color(1.18, 1.25, 1.18, 1.0) if up_on else Color.WHITE
	if _btn_heli_alt_down != null and is_instance_valid(_btn_heli_alt_down):
		_btn_heli_alt_down.modulate = Color(1.22, 1.16, 1.05, 1.0) if dn_on else Color.WHITE
	var val := (1.0 if up_on else 0.0) - (1.0 if dn_on else 0.0)
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("set_manual_altitude_input"):
		_active_vehicle.call("set_manual_altitude_input", val)


func _input(event: InputEvent) -> void:
	if not visible or _active_vehicle == null:
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		if _steer_left_held or _steer_right_held or _gas_held or _brake_held or _heli_alt_up_held or _heli_alt_down_held or _heli_alt_up_touch_id != -1 or _heli_alt_down_touch_id != -1:
			_clear_all_touch_holds()
		return
	if _vehicle_kind == "heli":
		var alt_vis := _heli_alt_bar != null and _heli_alt_bar.is_visible_in_tree()
		if not alt_vis:
			return
		if event is InputEventScreenTouch:
			var ht := event as InputEventScreenTouch
			if ht.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if ht.pressed:
				if _btn_heli_alt_up != null and _btn_heli_alt_up.get_global_rect().has_point(ht.position) and _heli_alt_up_touch_id == -1:
					_heli_alt_up_touch_id = ht.index
					_sync_heli_alt_input()
					get_viewport().set_input_as_handled()
					return
				if _btn_heli_alt_down != null and _btn_heli_alt_down.get_global_rect().has_point(ht.position) and _heli_alt_down_touch_id == -1:
					_heli_alt_down_touch_id = ht.index
					_sync_heli_alt_input()
					get_viewport().set_input_as_handled()
					return
			else:
				if ht.index == _heli_alt_up_touch_id:
					_heli_alt_up_touch_id = -1
					_sync_heli_alt_input()
					return
				if ht.index == _heli_alt_down_touch_id:
					_heli_alt_down_touch_id = -1
					_sync_heli_alt_input()
					return
		elif event is InputEventScreenDrag:
			var hd := event as InputEventScreenDrag
			if hd.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if hd.index == _heli_alt_up_touch_id:
				if _btn_heli_alt_down != null and _btn_heli_alt_down.get_global_rect().has_point(hd.position) and _heli_alt_down_touch_id == -1:
					_heli_alt_up_touch_id = -1
					_heli_alt_down_touch_id = hd.index
					_sync_heli_alt_input()
				elif not _heli_alt_bar.get_global_rect().grow(44.0).has_point(hd.position):
					_heli_alt_up_touch_id = -1
					_sync_heli_alt_input()
				get_viewport().set_input_as_handled()
				return
			if hd.index == _heli_alt_down_touch_id:
				if _btn_heli_alt_up != null and _btn_heli_alt_up.get_global_rect().has_point(hd.position) and _heli_alt_up_touch_id == -1:
					_heli_alt_down_touch_id = -1
					_heli_alt_up_touch_id = hd.index
					_sync_heli_alt_input()
				elif not _heli_alt_bar.get_global_rect().grow(44.0).has_point(hd.position):
					_heli_alt_down_touch_id = -1
					_sync_heli_alt_input()
				get_viewport().set_input_as_handled()
				return
		return
	var steer_vis := _steer_cluster != null and _steer_cluster.is_visible_in_tree()
	var pedal_vis := _pedal_bar != null and _pedal_bar.is_visible_in_tree()
	if not steer_vis and not pedal_vis:
		return

	# 1. Real iOS Multi-Touch (InputEventScreenTouch + InputEventScreenDrag tracked strictly by event.index!)
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if touch.pressed:
			if steer_vis and _btn_steer_left != null and _btn_steer_left.get_global_rect().has_point(touch.position) and _steer_left_touch_id == -1:
				_steer_left_touch_id = touch.index
				_sync_steer_state()
				get_viewport().set_input_as_handled()
				return
			if steer_vis and _btn_steer_right != null and _btn_steer_right.get_global_rect().has_point(touch.position) and _steer_right_touch_id == -1:
				_steer_right_touch_id = touch.index
				_sync_steer_state()
				get_viewport().set_input_as_handled()
				return
			if pedal_vis and _btn_gas_pedal != null and _btn_gas_pedal.get_global_rect().has_point(touch.position) and _gas_touch_id == -1:
				_gas_touch_id = touch.index
				_sync_pedal_state()
				get_viewport().set_input_as_handled()
				return
			if pedal_vis and _btn_brake_pedal != null and _btn_brake_pedal.get_global_rect().has_point(touch.position) and _brake_touch_id == -1:
				_brake_touch_id = touch.index
				_sync_pedal_state()
				get_viewport().set_input_as_handled()
				return
		else:
			if touch.index == _steer_left_touch_id:
				_steer_left_touch_id = -1
				_sync_steer_state()
				return
			if touch.index == _steer_right_touch_id:
				_steer_right_touch_id = -1
				_sync_steer_state()
				return
			if touch.index == _gas_touch_id:
				_gas_touch_id = -1
				_sync_pedal_state()
				return
			if touch.index == _brake_touch_id:
				_brake_touch_id = -1
				_sync_pedal_state()
				return
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.device == InputEvent.DEVICE_ID_EMULATION:
			return
		# Seamless thumb sliding between TRÁI <-> PHẢI without losing finger tracking!
		if drag.index == _steer_left_touch_id:
			if _btn_steer_right != null and _btn_steer_right.get_global_rect().has_point(drag.position) and _steer_right_touch_id == -1:
				_steer_left_touch_id = -1
				_steer_right_touch_id = drag.index
				_sync_steer_state()
			elif _steer_cluster != null and not _steer_cluster.get_global_rect().grow(44.0).has_point(drag.position):
				_steer_left_touch_id = -1
				_sync_steer_state()
			get_viewport().set_input_as_handled()
			return
		if drag.index == _steer_right_touch_id:
			if _btn_steer_left != null and _btn_steer_left.get_global_rect().has_point(drag.position) and _steer_left_touch_id == -1:
				_steer_right_touch_id = -1
				_steer_left_touch_id = drag.index
				_sync_steer_state()
			elif _steer_cluster != null and not _steer_cluster.get_global_rect().grow(44.0).has_point(drag.position):
				_steer_right_touch_id = -1
				_sync_steer_state()
			get_viewport().set_input_as_handled()
			return
		# Seamless thumb sliding between GA <-> PHANH / LÙI!
		if drag.index == _gas_touch_id:
			if _btn_brake_pedal != null and _btn_brake_pedal.get_global_rect().has_point(drag.position) and _brake_touch_id == -1:
				_gas_touch_id = -1
				_brake_touch_id = drag.index
				_sync_pedal_state()
			elif _pedal_bar != null and not _pedal_bar.get_global_rect().grow(44.0).has_point(drag.position):
				_gas_touch_id = -1
				_sync_pedal_state()
			get_viewport().set_input_as_handled()
			return
		if drag.index == _brake_touch_id:
			if _btn_gas_pedal != null and _btn_gas_pedal.get_global_rect().has_point(drag.position) and _gas_touch_id == -1:
				_brake_touch_id = -1
				_gas_touch_id = drag.index
				_sync_pedal_state()
			elif _pedal_bar != null and not _pedal_bar.get_global_rect().grow(44.0).has_point(drag.position):
				_brake_touch_id = -1
				_sync_pedal_state()
			get_viewport().set_input_as_handled()
			return
	# 2. Desktop / --iphone-test Mouse Fallback (zero reliance on single-touch BaseButton.button_down!)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if steer_vis and _btn_steer_left != null and _btn_steer_left.get_global_rect().has_point(mb.position):
				_steer_left_mouse_held = true
				_sync_steer_state()
				get_viewport().set_input_as_handled()
				return
			if steer_vis and _btn_steer_right != null and _btn_steer_right.get_global_rect().has_point(mb.position):
				_steer_right_mouse_held = true
				_sync_steer_state()
				get_viewport().set_input_as_handled()
				return
			if pedal_vis and _btn_gas_pedal != null and _btn_gas_pedal.get_global_rect().has_point(mb.position):
				_gas_mouse_held = true
				_sync_pedal_state()
				get_viewport().set_input_as_handled()
				return
			if pedal_vis and _btn_brake_pedal != null and _btn_brake_pedal.get_global_rect().has_point(mb.position):
				_brake_mouse_held = true
				_sync_pedal_state()
				get_viewport().set_input_as_handled()
				return
		else:
			var changed_steer := _steer_left_mouse_held or _steer_right_mouse_held
			var changed_pedal := _gas_mouse_held or _brake_mouse_held
			_steer_left_mouse_held = false
			_steer_right_mouse_held = false
			_gas_mouse_held = false
			_brake_mouse_held = false
			if changed_steer:
				_sync_steer_state()
			if changed_pedal:
				_sync_pedal_state()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			if _steer_left_mouse_held or _steer_right_mouse_held:
				_steer_left_mouse_held = false
				_steer_right_mouse_held = false
				_sync_steer_state()
			if _gas_mouse_held or _brake_mouse_held:
				_gas_mouse_held = false
				_brake_mouse_held = false
				_sync_pedal_state()


func _sync_steer_state() -> void:
	_set_steer_state(
		_steer_left_mouse_held or (_steer_left_touch_id != -1),
		_steer_right_mouse_held or (_steer_right_touch_id != -1)
	)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null or btn.get_theme_stylebox("normal") == style:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


func _set_steer_state(left_on: bool, right_on: bool) -> void:
	_steer_left_held = left_on
	_steer_right_held = right_on
	if _btn_steer_left != null:
		var st_l := _style_steer_active if _steer_left_held else _style_steer
		_set_btn_style(_btn_steer_left, st_l)
		_btn_steer_left.modulate = Color(1.16, 1.24, 1.28, 1.0) if _steer_left_held else Color.WHITE
	if _btn_steer_right != null:
		var st_r := _style_steer_active if _steer_right_held else _style_steer
		_set_btn_style(_btn_steer_right, st_r)
		_btn_steer_right.modulate = Color(1.16, 1.24, 1.28, 1.0) if _steer_right_held else Color.WHITE
	# Raw direction: -1.0 = Left, +1.0 = Right.
	# VehicleBody3D ("jeep" & "truck") expects +1.0 Left / -1.0 Right; boats expect -1.0 Left / +1.0 Right!
	var raw_dir := (-1.0 if _steer_left_held else 0.0) + (1.0 if _steer_right_held else 0.0)
	var vehicle_steer := -raw_dir if (_vehicle_kind == "jeep" or _vehicle_kind == "truck") else raw_dir
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("set_touch_steer"):
		_active_vehicle.call("set_touch_steer", vehicle_steer)


func _sync_pedal_state() -> void:
	_set_pedal_state(_gas_mouse_held or (_gas_touch_id != -1), _brake_mouse_held or (_brake_touch_id != -1))


func _set_pedal_state(gas_on: bool, brake_on: bool) -> void:
	_gas_held = gas_on
	_brake_held = brake_on
	if _btn_gas_pedal != null:
		_btn_gas_pedal.modulate = Color(1.18, 1.25, 1.18, 1.0) if _gas_held else Color.WHITE
	if _btn_brake_pedal != null:
		_btn_brake_pedal.modulate = Color(1.25, 1.12, 1.12, 1.0) if _brake_held else Color.WHITE
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("set_touch_pedal"):
		_active_vehicle.call("set_touch_pedal", 1.0 if _gas_held else 0.0, 1.0 if _brake_held else 0.0)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, 13)


func show_for_vehicle(vehicle: Node, actions: Array[Dictionary]) -> void:
	_active_vehicle = vehicle
	_detect_vehicle_kind()
	_clear_all_touch_holds()
	visible = (vehicle != null)
	set_actions(actions)
	_refresh_telemetry()


func hide_hud() -> void:
	_clear_all_touch_holds()
	_active_vehicle = null
	_last_ukc_tier = -1
	_last_cargo_tier = -1
	_last_sar_hoist_state = -1
	_last_heli_manual_state = -1
	if _marine_depth_pill != null:
		_marine_depth_pill.visible = false
	if _cargo_status_pill != null:
		_cargo_status_pill.visible = false
	if _heli_alt_bar != null:
		_heli_alt_bar.visible = false
	visible = false
	set_actions([])


func _detect_vehicle_kind() -> void:
	_vehicle_kind = "jeep"
	if _active_vehicle != null and _active_vehicle.has_method("get_vehicle_hud_kind"):
		_vehicle_kind = str(_active_vehicle.call("get_vehicle_hud_kind"))
	elif _active_vehicle is KamAZ65224:
		_vehicle_kind = "truck"
	elif _active_vehicle is CQBoat:
		_vehicle_kind = "cq"
	elif _active_vehicle is HQ179Boat:
		_vehicle_kind = "hq179_boat"
	elif _active_vehicle is HelicopterEC225:
		_vehicle_kind = "heli"
	if _ico_vehicle != null:
		match _vehicle_kind:
			"truck":
				UIIcons.set_icon_rect(_ico_vehicle, "truck", Color(0.86, 0.94, 0.44))
			"cq":
				UIIcons.set_icon_rect(_ico_vehicle, "boat", Color(0.38, 0.96, 0.72))
			"rhib":
				UIIcons.set_icon_rect(_ico_vehicle, "boat", Color(1.0, 0.56, 0.24))
			"hq179_boat":
				UIIcons.set_icon_rect(_ico_vehicle, "boat", Color(0.42, 0.92, 1.0))
			"heli":
				UIIcons.set_icon_rect(_ico_vehicle, "helicopter", Color(1.0, 0.80, 0.34))
			_:
				UIIcons.set_icon_rect(_ico_vehicle, "jeep", Color(0.76, 0.96, 0.42))
	var show_drive_ctrls := (_vehicle_kind == "jeep" or _vehicle_kind == "truck" or _vehicle_kind == "cq" or _vehicle_kind == "rhib" or _vehicle_kind == "hq179_boat")
	var is_marine := (_vehicle_kind == "cq" or _vehicle_kind == "rhib" or _vehicle_kind == "hq179_boat")
	var is_truck := (_vehicle_kind == "truck")
	if _steer_cluster != null:
		_steer_cluster.visible = show_drive_ctrls
	if _pedal_bar != null:
		_pedal_bar.visible = show_drive_ctrls
	if _marine_depth_pill != null:
		_marine_depth_pill.visible = is_marine
	if _cargo_status_pill != null:
		_cargo_status_pill.visible = is_truck
	_last_ukc_tier = -1
	_last_cargo_tier = -1
	_last_heli_manual_state = -1
	_sync_heli_altitude_controls(false)
	_apply_responsive_layout()


func set_actions(actions: Array[Dictionary]) -> void:
	for b in _action_buttons:
		if is_instance_valid(b):
			if b.get_parent() != null:
				b.get_parent().remove_child(b)
			b.queue_free()
	_action_buttons.clear()
	_btn_gps_auto = null
	_btn_dock_port = null
	_btn_return_mothership = null
	_btn_hoist = null
	_btn_sar_hoist = null
	_btn_cargo_op = null
	_btn_chauffeur_switch = null
	_last_sar_hoist_state = -1
	if _action_row_bot == null:
		return
	var is_ship_boat := (_vehicle_kind == "rhib" or _vehicle_kind == "hq179_boat")
	var drive_mode := (_vehicle_kind == "jeep" or _vehicle_kind == "truck" or _vehicle_kind == "cq" or is_ship_boat)
	for a in actions:
		var aid: String = str(a.get("id", ""))
		if aid.is_empty() or aid == "cam":
			continue
		var ico := _action_id_to_icon(aid)
		var st := _style_sar_orange if aid == "heli_fly_sar_target" else (_style_gold if (aid == "heli_fly_dk1" or aid == "heli_fly_oil_rig" or aid == "heli_fly_mobile_deck" or aid == "hoist" or aid == "cargo_op") else _style_btn)
		var min_w := 96.0 if drive_mode else 108.0
		var ico_tint := Color(0.68, 0.94, 1.0)
		if aid == "gps_auto":
			min_w = 98.0 if is_ship_boat else 104.0
			ico_tint = Color(1.0, 0.90, 0.42)
		elif aid == "dock":
			min_w = 104.0
			ico_tint = Color(0.56, 0.94, 1.0)
		elif aid == "return_mothership":
			min_w = 108.0
			ico_tint = Color(0.56, 0.94, 1.0)
		elif aid == "hoist":
			min_w = 108.0
			ico_tint = Color(1.0, 0.90, 0.42)
		elif aid == "cargo_op":
			min_w = 116.0
			ico_tint = Color(1.0, 0.90, 0.42)
		elif aid == "heli_fly_dk1" or aid == "heli_fly_oil_rig" or aid == "heli_fly_mobile_deck":
			ico_tint = Color(1.0, 0.90, 0.42)
		elif aid == "heli_fly_sar_target":
			min_w = 114.0
			ico_tint = Color(1.0, 0.78, 0.36)
		elif aid == "beacon" and (_vehicle_kind == "cq" or is_ship_boat):
			min_w = 84.0
		var full_lbl := str(a.get("label", aid))
		var btn := _make_btn(full_lbl, Vector2(min_w, 50), st, Color(0.95, 0.99, 1.0), ico, ico_tint)
		btn.clip_text = true
		btn.set_meta("base_min_w", min_w)
		btn.set_meta("action_id", aid)
		btn.set_meta("full_label", full_lbl)
		if aid == "gps_auto":
			btn.name = "GPSAutopilotBtn"
			_btn_gps_auto = btn
		elif aid == "dock":
			btn.name = "AutoDockPortBtn"
			_btn_dock_port = btn
		elif aid == "return_mothership":
			btn.name = "ReturnMothershipBtn"
			_btn_return_mothership = btn
		elif aid == "hoist":
			btn.name = "HoistRhibBtn"
			_btn_hoist = btn
		elif aid == "cargo_op":
			btn.name = "CargoOpBtn"
			_btn_cargo_op = btn
		btn.pressed.connect(func() -> void:
			vehicle_action_pressed.emit(aid)
			if vehicle_action_pressed.get_connections().is_empty() and _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("trigger_action"):
				_active_vehicle.call("trigger_action", aid)
			if aid == "return_mothership" or aid == "gps_auto" or aid == "dock" or aid == "heli_manual_fly" or aid == "heli_fly_sar_target":
				_refresh_telemetry()
		)
		_action_row_bot.add_child(btn)
		_action_buttons.append(btn)

	# Ensure contextual gold "Xếp Hàng" / "Dỡ Hàng" button exists for KamAZ-65224 truck!
	if _vehicle_kind == "truck" and _btn_cargo_op == null and _active_vehicle != null:
		var b_cargo := _make_btn("Xếp Hàng", Vector2(116, 50), _style_gold, Color(1.0, 0.95, 0.68), "warehouse", Color(1.0, 0.90, 0.42))
		b_cargo.name = "CargoOpBtn"
		b_cargo.clip_text = true
		b_cargo.visible = false
		b_cargo.disabled = true
		b_cargo.set_meta("base_min_w", 116.0)
		b_cargo.set_meta("action_id", "cargo_op")
		b_cargo.set_meta("full_label", "Xếp Hàng")
		b_cargo.pressed.connect(func() -> void: vehicle_action_pressed.emit("cargo_op"))
		_action_row_bot.add_child(b_cargo)
		_action_buttons.append(b_cargo)
		_btn_cargo_op = b_cargo

	# Ensure "Về Tàu Mẹ" (return_mothership) button always renders in manual mode for BOTH rhib & hq179_boat!
	var in_chauffeur := (_active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("is_chauffeur_mode") and bool(_active_vehicle.call("is_chauffeur_mode")))
	if is_ship_boat and not in_chauffeur and _btn_return_mothership == null and _active_vehicle != null:
		var b_rth := _make_btn("Về Tàu Mẹ", Vector2(108, 50), _style_btn, Color(0.95, 0.99, 1.0), "anchor", Color(0.56, 0.94, 1.0))
		b_rth.name = "ReturnMothershipBtn"
		b_rth.clip_text = true
		b_rth.set_meta("base_min_w", 108.0)
		b_rth.set_meta("action_id", "return_mothership")
		b_rth.set_meta("full_label", "Về Tàu Mẹ")
		b_rth.pressed.connect(func() -> void:
			vehicle_action_pressed.emit("return_mothership")
			if vehicle_action_pressed.get_connections().is_empty() and _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("trigger_action"):
				_active_vehicle.call("trigger_action", "return_mothership")
			_refresh_telemetry()
		)
		_action_row_bot.add_child(b_rth)
		_action_buttons.append(b_rth)
		_btn_return_mothership = b_rth

	# Ensure contextual hoist/recover button exists for BOTH rhib & hq179_boat even if custom actions omitted it
	if is_ship_boat and _btn_hoist == null and _active_vehicle != null and _active_vehicle.has_method("can_hoist_now"):
		var hoist_lbl := "Thu Về Tàu" if _vehicle_kind == "hq179_boat" else "Cẩu Lên Tàu"
		var b_hoist := _make_btn(hoist_lbl, Vector2(108, 50), _style_gold, Color(1.0, 0.95, 0.68), "ship" if _vehicle_kind == "hq179_boat" else "csb", Color(1.0, 0.90, 0.42))
		b_hoist.name = "HoistRhibBtn"
		b_hoist.clip_text = true
		b_hoist.set_meta("base_min_w", 108.0)
		b_hoist.set_meta("action_id", "hoist")
		b_hoist.set_meta("full_label", hoist_lbl)
		b_hoist.pressed.connect(func() -> void: vehicle_action_pressed.emit("hoist"))
		_action_row_bot.add_child(b_hoist)
		_action_buttons.append(b_hoist)
		_btn_hoist = b_hoist

	# Quick gold Chauffeur / Coxswain handover button for Jeep ("Tài Xế Hùng") & ship boats ("Thủy Thủ Lái")!
	if _vehicle_kind == "jeep" and _active_vehicle != null:
		var b_chauf := _make_btn("Tài Xế Hùng", Vector2(124, 50), _style_gold, Color(1.0, 0.95, 0.68), "soldier", Color(1.0, 0.88, 0.42))
		b_chauf.name = "ChauffeurSwitchBtn"
		b_chauf.clip_text = true
		b_chauf.set_meta("base_min_w", 124.0)
		b_chauf.set_meta("action_id", "chauffeur_jeep")
		b_chauf.set_meta("full_label", "Tài Xế Hùng")
		b_chauf.pressed.connect(func() -> void: chauffeur_switch_requested.emit())
		_action_row_bot.add_child(b_chauf)
		_action_buttons.append(b_chauf)
		_btn_chauffeur_switch = b_chauf
	elif is_ship_boat and _active_vehicle != null:
		var b_cox := _make_btn("Thủy Thủ Lái", Vector2(118, 50), _style_gold, Color(1.0, 0.95, 0.68), "soldier", Color(1.0, 0.88, 0.42))
		b_cox.name = "CoxswainSwitchBtn"
		b_cox.clip_text = true
		b_cox.set_meta("base_min_w", 118.0)
		b_cox.set_meta("action_id", "chauffeur_rhib")
		b_cox.set_meta("full_label", "Thủy Thủ Lái")
		b_cox.pressed.connect(func() -> void: chauffeur_switch_requested.emit())
		_action_row_bot.add_child(b_cox)
		_action_buttons.append(b_cox)
		_btn_chauffeur_switch = b_cox

	# V11.0.0 Contextual Maritime SAR Hoist button for EC-225 (visible ONLY when can_trigger_manual_sar_hoist() == true!)
	if _vehicle_kind == "heli" and _active_vehicle != null and _active_vehicle.has_method("can_trigger_manual_sar_hoist"):
		var b_sar := _make_btn("[H] HẠ CÁP CỨU HỘ", Vector2(148, 50), _style_sar_orange, Color(1.0, 0.96, 0.88), "anchor", Color(1.0, 0.78, 0.36))
		b_sar.name = "SarHoistBtn"
		b_sar.clip_text = true
		b_sar.visible = false
		b_sar.disabled = true
		b_sar.set_meta("base_min_w", 148.0)
		b_sar.set_meta("action_id", "sar_hoist")
		b_sar.set_meta("full_label", "[H] HẠ CÁP CỨU HỘ")
		b_sar.pressed.connect(func() -> void:
			vehicle_action_pressed.emit("sar_hoist")
			if vehicle_action_pressed.get_connections().is_empty() and _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("trigger_action"):
				_active_vehicle.call("trigger_action", "sar_hoist")
			_refresh_telemetry()
		)
		_action_row_bot.add_child(b_sar)
		_action_buttons.append(b_sar)
		_btn_sar_hoist = b_sar

	_sync_rhib_hoist_button(false)
	_sync_sar_hoist_button(false)
	_sync_heli_altitude_controls(false)
	_sync_return_mothership_button()
	if _vehicle_kind == "truck" and _active_vehicle is Node3D and is_instance_valid(_active_vehicle):
		_sync_truck_logistics_ui((_active_vehicle as Node3D).global_position, false)
	_apply_responsive_layout()


func _sync_truck_logistics_ui(vpos: Vector3, relayout_on_change: bool = true) -> void:
	if _vehicle_kind != "truck":
		return
	var can_load := false
	var can_unload := false
	var btn_lbl := ""
	var mission_dict: Dictionary = {}
	if IslandCommandManager != null and IslandCommandManager.has_method("check_truck_logistics_zone"):
		var z_v: Variant = IslandCommandManager.call("check_truck_logistics_zone", vpos)
		if z_v is Dictionary:
			var zd := z_v as Dictionary
			can_load = bool(zd.get("can_load", false))
			can_unload = bool(zd.get("can_unload", false))
			btn_lbl = str(zd.get("button_label", ""))
			var m_v: Variant = zd.get("mission", {})
			if m_v is Dictionary:
				mission_dict = m_v as Dictionary

	var is_loaded := false
	var cargo_lbl := ""
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle.has_method("is_cargo_loaded"):
			is_loaded = bool(_active_vehicle.call("is_cargo_loaded"))
		if _active_vehicle.has_method("get_cargo_label"):
			cargo_lbl = str(_active_vehicle.call("get_cargo_label"))

	var show_cargo_btn := can_load or can_unload
	if _btn_cargo_op != null and is_instance_valid(_btn_cargo_op):
		var resolved_lbl := btn_lbl
		if resolved_lbl.is_empty():
			resolved_lbl = "Xếp Hàng" if can_load else ("Dỡ Hàng" if can_unload else "Xếp Hàng")
		var vis_changed := (_btn_cargo_op.visible != show_cargo_btn)
		_btn_cargo_op.visible = show_cargo_btn
		_btn_cargo_op.disabled = not show_cargo_btn
		_btn_cargo_op.set_meta("full_label", resolved_lbl)
		if _btn_cargo_op.text != resolved_lbl:
			_btn_cargo_op.text = resolved_lbl
		if vis_changed:
			var cst := _style_gold if show_cargo_btn else _style_btn
			_set_btn_style(_btn_cargo_op, cst)
			if relayout_on_change:
				_apply_responsive_layout()

	if _cargo_status_pill != null and _lbl_cargo_status != null:
		_cargo_status_pill.visible = true
		var mission_cargo := str(mission_dict.get("cargo_label", ""))
		var chip_text := "THÙNG HÀNG: TRỐNG"
		var tier := 0 # 0 = idle empty, 1 = carrying/active, 2 = in load/unload zone!
		if can_load:
			tier = 2
			chip_text = "SẴN SÀNG XẾP: %s" % (mission_cargo if not mission_cargo.is_empty() else "Hàng Hậu Cần")
		elif can_unload:
			tier = 2
			var drop_lbl := cargo_lbl if not cargo_lbl.is_empty() else (mission_cargo if not mission_cargo.is_empty() else "Hàng Hậu Cần")
			chip_text = "SẴN SÀNG DỠ: %s" % drop_lbl
		elif is_loaded:
			tier = 1
			var shown := cargo_lbl if not cargo_lbl.is_empty() else (mission_cargo if not mission_cargo.is_empty() else "Hàng Hậu Cần")
			chip_text = "ĐANG CHỞ: %s" % shown
		elif not mission_dict.is_empty():
			tier = 1
			var p_name := str(mission_dict.get("pickup_name", ""))
			chip_text = ("ĐI LẤY HÀNG: %s" % p_name) if not p_name.is_empty() else "LỆNH VẬN TẢI: ĐI NHẬN HÀNG"
		if _lbl_cargo_status.text != chip_text:
			_lbl_cargo_status.text = chip_text
		if tier != _last_cargo_tier:
			_last_cargo_tier = tier
			var col := Color(1.0, 0.90, 0.42) if tier == 2 else (Color(0.56, 0.96, 0.78) if tier == 1 else Color(0.76, 0.90, 0.98))
			_lbl_cargo_status.add_theme_color_override("font_color", col)
			var st := _style_depth_caution if tier == 2 else _style_depth_normal
			if st != null:
				_cargo_status_pill.add_theme_stylebox_override("panel", st)
			if _ico_cargo_status != null:
				UIIcons.set_icon_rect(_ico_cargo_status, "warehouse", col)


func _sync_rhib_hoist_button(relayout_on_change: bool = true) -> void:
	if _btn_hoist == null or not is_instance_valid(_btn_hoist):
		return
	var can_hoist := false
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("can_hoist_now"):
		can_hoist = bool(_active_vehicle.call("can_hoist_now"))
	var h_state := 1 if can_hoist else 0
	var vis_changed := (_btn_hoist.visible != can_hoist)
	if not vis_changed and _last_hoist_state == h_state:
		return
	_last_hoist_state = h_state
	_btn_hoist.visible = can_hoist
	_btn_hoist.disabled = not can_hoist
	_set_btn_style(_btn_hoist, _style_gold if can_hoist else _style_btn)
	if vis_changed and relayout_on_change:
		_apply_responsive_layout()


func _sync_sar_hoist_button(relayout_on_change: bool = true) -> void:
	if _btn_sar_hoist == null or not is_instance_valid(_btn_sar_hoist):
		return
	var can_sar := false
	if _vehicle_kind == "heli" and _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("can_trigger_manual_sar_hoist"):
		can_sar = bool(_active_vehicle.call("can_trigger_manual_sar_hoist"))
	var s_state := 1 if can_sar else 0
	var vis_changed := (_btn_sar_hoist.visible != can_sar)
	var want_txt := "HẠ CÁP SAR" if _is_super_compact else "[H] HẠ CÁP CỨU HỘ"
	if _btn_sar_hoist.text != want_txt:
		_btn_sar_hoist.text = want_txt
	if not vis_changed and _last_sar_hoist_state == s_state:
		return
	_last_sar_hoist_state = s_state
	_btn_sar_hoist.visible = can_sar
	_btn_sar_hoist.disabled = not can_sar
	_set_btn_style(_btn_sar_hoist, _style_sar_orange if can_sar else _style_btn)
	if vis_changed and relayout_on_change:
		_apply_responsive_layout()


func _sync_heli_altitude_controls(relayout_on_change: bool = true) -> void:
	if _heli_alt_bar == null or not is_instance_valid(_heli_alt_bar):
		return
	var show_alt := (
		_vehicle_kind == "heli"
		and _active_vehicle != null
		and is_instance_valid(_active_vehicle)
		and _active_vehicle.has_method("set_manual_altitude_input")
		and _active_vehicle.has_method("is_manual_flight_active")
		and bool(_active_vehicle.call("is_manual_flight_active"))
	)
	var st_i := 1 if show_alt else 0
	var vis_changed := (_heli_alt_bar.visible != show_alt)
	if not vis_changed and _last_heli_manual_state == st_i:
		return
	_last_heli_manual_state = st_i
	_heli_alt_bar.visible = show_alt
	if not show_alt:
		_clear_heli_alt_holds()
	if vis_changed and relayout_on_change:
		_apply_responsive_layout()


func _sync_return_mothership_button() -> void:
	if _btn_return_mothership == null or not is_instance_valid(_btn_return_mothership):
		return
	var is_rth := false
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle.has_method("is_rth_active"):
			is_rth = bool(_active_vehicle.call("is_rth_active"))
		else:
			is_rth = bool(_active_vehicle.get("_rth_autopilot"))
	var r_txt := ("Hủy" if _is_super_compact else "Hủy Về") if is_rth else ("Tàu Mẹ" if _is_super_compact else "Về Tàu Mẹ")
	if _btn_return_mothership.text != r_txt:
		_btn_return_mothership.text = r_txt
	_set_btn_style(_btn_return_mothership, _style_gold if is_rth else _style_btn)


func _action_id_to_icon(aid: String) -> String:
	match aid:
		"horn":
			return "horn"
		"lights", "beacon":
			return "light"
		"dock", "return_berth", "return_mothership":
			return "anchor"
		"hoist":
			return "csb"
		"cargo_op":
			return "warehouse"
		"gps_auto", "autopilot_gps":
			return "gps"
		"heli_tour_island", "heli_manual_fly", "heli_fly_sar_target":
			return "helicopter"
		"heli_fly_dk1":
			return "dk1"
		"heli_fly_oil_rig":
			return "fuel"
		"heli_fly_mobile_deck":
			return "csb"
		"sar_hoist":
			return "anchor"
		"skip_flight":
			return "fast_forward"
		"sonar_ping":
			return "sonar"
		_:
			return "helm"


func _process(delta: float) -> void:
	if not visible or _active_vehicle == null:
		return
	_update_timer += delta
	if _update_timer >= 0.08:
		_update_timer = 0.0
		_refresh_telemetry()


func _refresh_telemetry() -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		return
	var vpos := (_active_vehicle as Node3D).global_position if _active_vehicle is Node3D else Vector3.ZERO
	var hdg_deg := 0.0

	if _vehicle_kind == "jeep" and _active_vehicle is RigidBody3D:
		var rb := _active_vehicle as RigidBody3D
		var fwd := rb.global_transform.basis.z
		var fwd_mps := rb.linear_velocity.dot(fwd)
		var kmh := absf(fwd_mps) * GameState.MPS_TO_KMH
		hdg_deg = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
		var gear := "P"
		if kmh < 0.8:
			gear = "P" if _brake_held else "N"
		elif fwd_mps < -0.5:
			gear = "R"
		else:
			gear = "D"
		if _lbl_speed_num != null:
			_lbl_speed_num.text = "%02d" % int(round(kmh))
		if _lbl_speed_unit != null:
			_lbl_speed_unit.text = "KM/H"
		if _lbl_badge != null:
			_lbl_badge.text = gear
		if _lbl_subinfo != null:
			_lbl_subinfo.text = "UAZ-469"
		if _steer_indicator != null:
			var jeep_steer_rad := float(_active_vehicle.get("_steer_current"))
			_steer_indicator.set_steer_norm(-jeep_steer_rad / CommanderJeep.MAX_STEER_RAD, 29.0, "VÔ-LĂNG")
	elif _vehicle_kind == "truck" and _active_vehicle is RigidBody3D:
		var rb := _active_vehicle as RigidBody3D
		var fwd := rb.global_transform.basis.z
		var fwd_mps := rb.linear_velocity.dot(fwd)
		var kmh := absf(fwd_mps) * GameState.MPS_TO_KMH
		hdg_deg = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
		var gear_v: Variant = _active_vehicle.get("_gear_label")
		var gear := str(gear_v) if (gear_v is String and not str(gear_v).is_empty()) else "P"
		if gear.is_empty():
			if kmh < 0.8:
				gear = "P" if _brake_held else "N"
			elif fwd_mps < -0.5:
				gear = "R"
			else:
				gear = "D"
		if _lbl_speed_num != null:
			_lbl_speed_num.text = "%02d" % int(round(kmh))
		if _lbl_speed_unit != null:
			_lbl_speed_unit.text = "KM/H"
		if _lbl_badge != null:
			_lbl_badge.text = gear
		if _lbl_subinfo != null:
			_lbl_subinfo.text = "KamAZ-65224 6x6"
		if _steer_indicator != null:
			var truck_steer_rad := float(_active_vehicle.get("_steer_current"))
			_steer_indicator.set_steer_norm(-truck_steer_rad / KamAZ65224.MAX_STEER_RAD, 30.0, "VÔ-LĂNG")
		_sync_truck_logistics_ui(vpos, true)
	elif _vehicle_kind == "cq":
		var spd_mps: float = absf(float(_active_vehicle.get("_speed_mps")))
		var kmh := spd_mps * GameState.MPS_TO_KMH
		var yaw_v: float = float(_active_vehicle.get("_yaw"))
		var fwd2 := Vector2(-sin(yaw_v), -cos(yaw_v))
		hdg_deg = fposmod(rad_to_deg(atan2(fwd2.x, -fwd2.y)), 360.0)
		var is_dock := bool(_active_vehicle.get("_auto_docking"))
		var is_gps := bool(_active_vehicle.get("_gps_autopilot"))
		if _lbl_speed_num != null:
			_lbl_speed_num.text = "%.1f" % kmh
		if _lbl_speed_unit != null:
			_lbl_speed_unit.text = "KM/H"
		if _lbl_badge != null:
			_lbl_badge.text = "GPS" if is_gps else ("NEO" if is_dock else "RIB")
		if _lbl_subinfo != null:
			_lbl_subinfo.text = "Xuồng CQ-01"
		if _steer_indicator != null:
			var cq_steer := float(_active_vehicle.get("_steer_angle"))
			_steer_indicator.set_steer_norm(cq_steer, 28.0, "BÁNH LÁI")
		if _btn_gps_auto != null and is_instance_valid(_btn_gps_auto):
			var gps_pinned := GameState != null and bool(GameState.gps_active)
			var g_txt := ("Dừng" if _is_super_compact else "Dừng GPS") if is_gps else ("GPS" if _is_super_compact else "Chạy GPS")
			if _btn_gps_auto.text != g_txt:
				_btn_gps_auto.text = g_txt
			var gst := _style_gold if is_gps else (_style_active_cyan if gps_pinned else _style_btn)
			_set_btn_style(_btn_gps_auto, gst)
		if _btn_dock_port != null and is_instance_valid(_btn_dock_port):
			var d_txt := ("Neo..." if _is_super_compact else "Đang Neo") if is_dock else ("Neo" if _is_super_compact else "Neo Cảng")
			if _btn_dock_port.text != d_txt:
				_btn_dock_port.text = d_txt
			var dst := _style_gold if is_dock else _style_btn
			_set_btn_style(_btn_dock_port, dst)
		_refresh_marine_depth_ukc(0.8, vpos)
	elif _vehicle_kind == "rhib":
		var spd_mps: float = absf(float(_active_vehicle.get("_speed_mps")))
		var kmh := spd_mps * GameState.MPS_TO_KMH
		var yaw_v: float = float(_active_vehicle.get("_yaw"))
		var fwd2 := Vector2(-sin(yaw_v), -cos(yaw_v))
		hdg_deg = fposmod(rad_to_deg(atan2(fwd2.x, -fwd2.y)), 360.0)
		var is_gps := bool(_active_vehicle.get("_gps_autopilot"))
		var is_rth := bool(_active_vehicle.call("is_rth_active")) if _active_vehicle.has_method("is_rth_active") else bool(_active_vehicle.get("_rth_autopilot"))
		var can_hoist := bool(_active_vehicle.call("can_hoist_now")) if _active_vehicle.has_method("can_hoist_now") else false
		if _lbl_speed_num != null:
			_lbl_speed_num.text = "%.1f" % kmh
		if _lbl_speed_unit != null:
			_lbl_speed_unit.text = "KM/H"
		if _lbl_badge != null:
			_lbl_badge.text = "VỀ TÀU" if is_rth else ("GPS" if is_gps else ("CẨU" if can_hoist else "RHIB"))
		if _lbl_subinfo != null:
			var raw_cs: Variant = _active_vehicle.get("rhib_callsign")
			var callsign := str(raw_cs).strip_edges() if raw_cs != null else ""
			if callsign.is_empty() or callsign == "<null>":
				callsign = "CSB 8002-01"
			_lbl_subinfo.text = callsign
		if _steer_indicator != null:
			var rhib_steer := float(_active_vehicle.get("_steer_angle"))
			_steer_indicator.set_steer_norm(rhib_steer, 28.0, "BÁNH LÁI")
		if _btn_gps_auto != null and is_instance_valid(_btn_gps_auto):
			var gps_pinned := GameState != null and bool(GameState.gps_active)
			var g_txt := ("Dừng" if _is_super_compact else "Dừng GPS") if is_gps else ("GPS" if _is_super_compact else "Chạy GPS")
			if _btn_gps_auto.text != g_txt:
				_btn_gps_auto.text = g_txt
			var gst := _style_gold if is_gps else (_style_active_cyan if gps_pinned else _style_btn)
			_set_btn_style(_btn_gps_auto, gst)
		_sync_return_mothership_button()
		_sync_rhib_hoist_button(true)
		_refresh_marine_depth_ukc(0.7, vpos)
	elif _vehicle_kind == "hq179_boat":
		var spd_mps: float = absf(float(_active_vehicle.get("_speed_mps")))
		var kmh := spd_mps * GameState.MPS_TO_KMH
		var yaw_v: float = float(_active_vehicle.get("_yaw"))
		var fwd2 := Vector2(-sin(yaw_v), -cos(yaw_v))
		hdg_deg = fposmod(rad_to_deg(atan2(fwd2.x, -fwd2.y)), 360.0)
		var is_gps := bool(_active_vehicle.get("_gps_autopilot"))
		var is_rth := bool(_active_vehicle.call("is_rth_active")) if _active_vehicle.has_method("is_rth_active") else bool(_active_vehicle.get("_rth_autopilot"))
		if _lbl_speed_num != null:
			_lbl_speed_num.text = "%.1f" % kmh
		if _lbl_speed_unit != null:
			_lbl_speed_unit.text = "KM/H"
		if _lbl_badge != null:
			_lbl_badge.text = "VỀ TÀU" if is_rth else ("GPS" if is_gps else "XUỒNG")
		if _lbl_subinfo != null:
			_lbl_subinfo.text = "HQ-179-01"
		if _steer_indicator != null:
			var boat_steer := float(_active_vehicle.get("_steer_angle"))
			_steer_indicator.set_steer_norm(boat_steer, 28.0, "BÁNH LÁI")
		if _btn_gps_auto != null and is_instance_valid(_btn_gps_auto):
			var gps_pinned := GameState != null and bool(GameState.gps_active)
			var g_txt := ("Dừng" if _is_super_compact else "Dừng GPS") if is_gps else ("GPS" if _is_super_compact else "Chạy GPS")
			if _btn_gps_auto.text != g_txt:
				_btn_gps_auto.text = g_txt
			var gst := _style_gold if is_gps else (_style_active_cyan if gps_pinned else _style_btn)
			_set_btn_style(_btn_gps_auto, gst)
		_sync_return_mothership_button()
		_sync_rhib_hoist_button(true)
		_refresh_marine_depth_ukc(0.75, vpos)
	elif _vehicle_kind == "heli":
		var spd_mps: float = float(_active_vehicle.get("_cur_speed_mps"))
		var kmh := int(round(spd_mps * GameState.MPS_TO_KMH))
		var alt_f := float(_active_vehicle.call("get_altitude_agl_m")) if _active_vehicle.has_method("get_altitude_agl_m") else maxf(vpos.y - 2.66, 0.0)
		var alt_m := int(round(maxf(alt_f, 0.0)))
		var yaw_v: float = float(_active_vehicle.get("_cur_yaw"))
		var fwd2 := Vector2(-sin(yaw_v), -cos(yaw_v))
		hdg_deg = fposmod(rad_to_deg(atan2(fwd2.x, -fwd2.y)), 360.0)
		if _lbl_speed_num != null:
			_lbl_speed_num.text = "%d" % kmh
		if _lbl_speed_unit != null:
			_lbl_speed_unit.text = "KM/H"
		if _lbl_badge != null:
			_lbl_badge.text = "ALT %dm" % alt_m
		if _lbl_subinfo != null:
			_lbl_subinfo.text = str(_active_vehicle.call("get_status_label")) if _active_vehicle.has_method("get_status_label") else "EC-225"
		_sync_sar_hoist_button(true)
		_sync_heli_altitude_controls(true)

	if _heading_tape != null:
		_heading_tape.set_heading_and_gps(hdg_deg, vpos)


func _refresh_marine_depth_ukc(fallback_draft: float, vpos: Vector3) -> void:
	if _marine_depth_pill == null or not _marine_depth_pill.visible:
		return
	var water_depth_m: float = 12.0
	var ukc_m: float = maxf(0.0, water_depth_m - fallback_draft)
	var got_tel := false
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("get_vessel_telemetry_dict"):
		var tel_v: Variant = _active_vehicle.call("get_vessel_telemetry_dict")
		if tel_v is Dictionary:
			var td := tel_v as Dictionary
			if td.has("water_depth_m") and td.has("ukc_m"):
				water_depth_m = float(td["water_depth_m"])
				ukc_m = float(td["ukc_m"])
				got_tel = true
	if not got_tel and OceanPhysics != null:
		if OceanPhysics.has_method("sample_seabed_depth"):
			water_depth_m = float(OceanPhysics.sample_seabed_depth(vpos.x, vpos.z))
		if OceanPhysics.has_method("sample_under_keel_clearance"):
			ukc_m = float(OceanPhysics.sample_under_keel_clearance(vpos.x, vpos.z, fallback_draft))
		else:
			ukc_m = maxf(0.0, water_depth_m - fallback_draft)
	if _lbl_depth != null:
		var d_prefix := "SÂU " if _is_super_compact else "ĐỘ SÂU "
		_lbl_depth.text = ("%s%.1fm" % [d_prefix, water_depth_m]) if water_depth_m < 10.0 else ("%s%.0fm" % [d_prefix, water_depth_m])
	if _lbl_ukc != null:
		_lbl_ukc.text = ("UKC %.1fm" % ukc_m) if ukc_m < 100.0 else ("UKC %.0fm" % ukc_m)
		var tier := 2 if ukc_m < 2.0 else (1 if ukc_m < 6.0 else 0)
		if tier != _last_ukc_tier:
			_last_ukc_tier = tier
			var col := COL_UKC_DANGER if tier == 2 else (COL_UKC_CAUTION if tier == 1 else COL_UKC_NORMAL)
			_lbl_ukc.add_theme_color_override("font_color", col)
			var st := _style_depth_danger if tier == 2 else (_style_depth_caution if tier == 1 else _style_depth_normal)
			if st != null:
				_marine_depth_pill.add_theme_stylebox_override("panel", st)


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
	_is_compact_w = safe_w < 1060.0
	var ultra_narrow := safe_w < 860.0
	_is_super_compact = safe_w < 680.0
	var is_short_h := safe_h < 340.0

	var pad_h := 4.0 if _is_super_compact else (6.0 if _is_compact_w else 10.0)
	for sb in [_style_btn, _style_active_cyan, _style_gold, _style_sar_orange, _style_exit, _style_pressed]:
		if sb != null:
			sb.content_margin_left = pad_h
			sb.content_margin_right = pad_h

	if _lbl_speed_num != null:
		_lbl_speed_num.add_theme_font_size_override("font_size", 18 if _is_super_compact else (20 if _is_compact_w else 24))
	if _lbl_subinfo != null:
		_lbl_subinfo.visible = not _is_super_compact
		_lbl_subinfo.add_theme_font_size_override("font_size", 12 if _is_compact_w else 13)

	var btn_fs := 12 if _is_compact_w else 13
	var ico_sz := 15 if _is_super_compact else (16 if _is_compact_w else 18)
	var top_h := 48.0 if is_short_h else 50.0
	var tr_sep := 3 if _is_super_compact else (4 if _is_compact_w else 6)
	var w_tab := 48.0 if ultra_narrow else (82.0 if _is_compact_w else 96.0)
	var w_pho := 48.0 if _is_compact_w else 52.0
	var w_cam := 58.0 if _is_super_compact else (72.0 if ultra_narrow else (78.0 if _is_compact_w else 96.0))
	var w_ext := 62.0 if _is_super_compact else (76.0 if ultra_narrow else (84.0 if _is_compact_w else 94.0))
	var tr_total_w := w_tab + w_pho + w_cam + w_ext + float(tr_sep * 3) + 2.0

	if _top_right_bar != null:
		_top_right_bar.add_theme_constant_override("separation", tr_sep)
		_top_right_bar.offset_left = -tr_total_w
		_top_right_bar.offset_bottom = top_h + 2.0
	if _btn_tablet != null:
		_btn_tablet.text = "" if ultra_narrow else "Tablet"
		_btn_tablet.custom_minimum_size = Vector2(w_tab, top_h)
		_btn_tablet.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_tablet, "tablet", 20 if ultra_narrow else ico_sz, Color(0.45, 0.92, 1.0))
	if _btn_photo != null:
		_btn_photo.custom_minimum_size = Vector2(w_pho, top_h)
	if _btn_cam != null:
		_btn_cam.text = "Cam" if _is_compact_w else "Camera"
		_btn_cam.custom_minimum_size = Vector2(w_cam, top_h)
		_btn_cam.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_cam, "eye", ico_sz, Color.WHITE)
	if _btn_exit != null:
		_btn_exit.text = "Rời" if _is_super_compact else "Xuống"
		_btn_exit.custom_minimum_size = Vector2(w_ext, top_h)
		_btn_exit.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_exit, "exit", ico_sz, Color(1.0, 0.82, 0.78))

	# Cap SpeedometerCard cleanly & center HeadingTape inside exact open gap [speed_right + 6, tr_left - 6]!
	var tr_left := safe_w - tr_total_w
	var speed_right := 162.0 if _is_super_compact else (226.0 if ultra_narrow else 268.0)
	if _speed_card != null:
		var sc_min_w := _speed_card.get_combined_minimum_size().x
		var max_speed_w := maxf(tr_left - 116.0, 138.0)
		speed_right = clampf(maxf(sc_min_w, 148.0 if _is_super_compact else 206.0), 138.0, max_speed_w)
		_speed_card.offset_left = 0.0
		_speed_card.offset_right = speed_right

	if _marine_depth_pill != null:
		var is_marine := (_vehicle_kind == "cq" or _vehicle_kind == "rhib" or _vehicle_kind == "hq179_boat")
		_marine_depth_pill.visible = is_marine
		var du_fs := 11 if _is_super_compact else 12
		if _lbl_depth != null:
			_lbl_depth.add_theme_font_size_override("font_size", du_fs)
		if _lbl_ukc != null:
			_lbl_ukc.add_theme_font_size_override("font_size", du_fs)
		var sc_h := maxf(_speed_card.get_combined_minimum_size().y, 42.0 if is_short_h else 46.0) if _speed_card != null else 46.0
		var du_top := sc_h + (4.0 if is_short_h else 6.0)
		var du_h := 24.0 if is_short_h else 28.0
		var du_w := 148.0 if _is_super_compact else (178.0 if ultra_narrow else 198.0)
		_marine_depth_pill.offset_left = 0.0
		_marine_depth_pill.offset_top = du_top
		_marine_depth_pill.offset_right = du_w
		_marine_depth_pill.offset_bottom = du_top + du_h

	if _cargo_status_pill != null:
		var is_truck := (_vehicle_kind == "truck")
		_cargo_status_pill.visible = is_truck
		var cg_fs := 11 if _is_super_compact else 12
		if _lbl_cargo_status != null:
			_lbl_cargo_status.add_theme_font_size_override("font_size", cg_fs)
		var sc_h_t := maxf(_speed_card.get_combined_minimum_size().y, 42.0 if is_short_h else 46.0) if _speed_card != null else 46.0
		var cg_top := sc_h_t + (4.0 if is_short_h else 6.0)
		var cg_h := 24.0 if is_short_h else 28.0
		var cg_w := 172.0 if _is_super_compact else (220.0 if ultra_narrow else 258.0)
		_cargo_status_pill.offset_left = 0.0
		_cargo_status_pill.offset_top = cg_top
		_cargo_status_pill.offset_right = cg_w
		_cargo_status_pill.offset_bottom = cg_top + cg_h

	if _heading_tape != null:
		var want_tape_w := 178.0 if _is_super_compact else (206.0 if ultra_narrow else (238.0 if _is_compact_w else 296.0))
		var tape_h := 40.0 if ultra_narrow else (42.0 if _is_compact_w else 44.0)
		var avail_mid := maxf(tr_left - speed_right - 12.0, 92.0)
		var tape_w := minf(want_tape_w, avail_mid)
		var gap_cx := (speed_right + tr_left) * 0.5
		var clamped_l := clampf(gap_cx - tape_w * 0.5, speed_right + 6.0, maxf(speed_right + 6.0, tr_left - tape_w - 6.0))
		_heading_tape.anchor_left = 0.0
		_heading_tape.anchor_right = 0.0
		_heading_tape.custom_minimum_size = Vector2(tape_w, tape_h)
		_heading_tape.offset_left = clamped_l
		_heading_tape.offset_right = clamped_l + tape_w
		_heading_tape.offset_top = 0.0
		_heading_tape.offset_bottom = tape_h

	# Compact Steer & Pedal clusters on small iPhone viewports so center Action Bar always has comfortable room
	var show_drive_ctrls := (_vehicle_kind == "jeep" or _vehicle_kind == "truck" or _vehicle_kind == "cq" or _vehicle_kind == "rhib" or _vehicle_kind == "hq179_boat")
	var steer_btn_w := 74.0 if _is_super_compact else (82.0 if ultra_narrow else 88.0)
	var steer_btn_h := 66.0 if is_short_h else 74.0
	var steer_sep := 4 if _is_super_compact else 8
	var steer_cluster_w := steer_btn_w * 2.0 + float(steer_sep)
	var steer_ind_h := 28.0 if is_short_h else 30.0
	var bot_m := 4.0 if is_short_h else 6.0

	if _steer_indicator != null:
		_steer_indicator.custom_minimum_size = Vector2(steer_cluster_w, steer_ind_h)
	if _steer_hb != null:
		_steer_hb.add_theme_constant_override("separation", steer_sep)
	if _btn_steer_left != null:
		_btn_steer_left.custom_minimum_size = Vector2(steer_btn_w, steer_btn_h)
		_btn_steer_left.add_theme_font_size_override("font_size", 12 if _is_super_compact else 14)
	if _btn_steer_right != null:
		_btn_steer_right.custom_minimum_size = Vector2(steer_btn_w, steer_btn_h)
		_btn_steer_right.add_theme_font_size_override("font_size", 12 if _is_super_compact else 14)
	if _steer_cluster != null:
		_steer_cluster.offset_left = 0.0
		_steer_cluster.offset_right = steer_cluster_w
		_steer_cluster.offset_bottom = -bot_m
		_steer_cluster.offset_top = -(steer_ind_h + 4.0 + steer_btn_h + bot_m)

	var pedal_btn_w := 78.0 if _is_super_compact else (86.0 if ultra_narrow else 94.0)
	var pedal_btn_h := 66.0 if is_short_h else 74.0
	var pedal_sep := 4 if _is_super_compact else 8
	var pedal_bar_w := pedal_btn_w * 2.0 + float(pedal_sep)
	if _pedal_bar != null:
		_pedal_bar.add_theme_constant_override("separation", pedal_sep)
		_pedal_bar.offset_left = -pedal_bar_w
		_pedal_bar.offset_right = 0.0
		_pedal_bar.offset_bottom = -bot_m
		_pedal_bar.offset_top = -(pedal_btn_h + bot_m)
	if _btn_brake_pedal != null:
		_btn_brake_pedal.text = "PHANH" if _is_super_compact else "PHANH / LÙI"
		_btn_brake_pedal.custom_minimum_size = Vector2(pedal_btn_w, pedal_btn_h)
		_btn_brake_pedal.add_theme_font_size_override("font_size", 12 if _is_super_compact else 13)
	if _btn_gas_pedal != null:
		_btn_gas_pedal.custom_minimum_size = Vector2(pedal_btn_w, pedal_btn_h)
		_btn_gas_pedal.add_theme_font_size_override("font_size", 13 if _is_super_compact else 14)

	# Adaptive 1-row / 2-row BottomActionBar strictly inside [steer_cluster_w + 6, safe_w - pedal_bar_w - 6] -> 0px overlap!
	if _action_bar != null and _action_row_top != null and _action_row_bot != null:
		var act_left := (steer_cluster_w + 6.0) if show_drive_ctrls else 12.0
		var act_right := (pedal_bar_w + 6.0) if show_drive_ctrls else 12.0
		var avail_act_w := maxf(safe_w - act_left - act_right, 160.0)
		var act_sep := 4 if _is_compact_w else 6
		var act_h := 48.0 if is_short_h else 50.0
		_action_bar.offset_left = act_left
		_action_bar.offset_right = -act_right
		_action_bar.offset_bottom = -bot_m
		_action_row_top.add_theme_constant_override("separation", act_sep)
		_action_row_bot.add_theme_constant_override("separation", act_sep)

		var vis_btns: Array[Button] = []
		var total_1row_w := 0.0
		for b in _action_buttons:
			if not is_instance_valid(b):
				continue
			b.add_theme_font_size_override("font_size", 12 if _is_compact_w else 13)
			var aid := str(b.get_meta("action_id", ""))
			var full_lbl := str(b.get_meta("full_label", b.text))
			if _is_super_compact:
				match aid:
					"hoist":
						b.text = "Cẩu Tàu"
					"sar_hoist":
						b.text = "HẠ CÁP SAR"
					"chauffeur_jeep":
						b.text = "Tài Xế"
					"chauffeur_rhib":
						b.text = "Thủy Thủ"
					"beacon", "lights":
						b.text = "Đèn"
					"horn":
						b.text = "Còi"
			else:
				if aid in ["hoist", "sar_hoist", "chauffeur_jeep", "chauffeur_rhib", "beacon", "lights", "horn"]:
					b.text = full_lbl
			if b.visible:
				vis_btns.append(b)
				var base_w := float(b.get_meta("base_min_w", b.custom_minimum_size.x))
				var want_w := maxf(base_w - 8.0, 84.0) if _is_compact_w else base_w
				total_1row_w += want_w
		if vis_btns.size() > 1:
			total_1row_w += float(act_sep * (vis_btns.size() - 1))

		var use_two_rows := (vis_btns.size() >= 3) and (total_1row_w > avail_act_w)
		_action_row_top.visible = use_two_rows
		var top_count := int(ceil(float(vis_btns.size()) * 0.5)) if use_two_rows else 0
		var max_cols := maxi(top_count, vis_btns.size() - top_count) if use_two_rows else maxi(vis_btns.size(), 1)
		var max_btn_w := floorf((avail_act_w - float(act_sep * maxi(max_cols - 1, 0))) / float(max_cols))

		var vis_idx := 0
		for b in _action_buttons:
			if not is_instance_valid(b):
				continue
			var base_w := float(b.get_meta("base_min_w", b.custom_minimum_size.x))
			var want_w := maxf(base_w - 8.0, 84.0) if _is_compact_w else base_w
			b.custom_minimum_size = Vector2(clampf(want_w, 84.0, maxf(max_btn_w, 84.0)), act_h)
			if b.visible:
				var target_row := _action_row_top if (use_two_rows and vis_idx < top_count) else _action_row_bot
				if b.get_parent() != target_row:
					b.reparent(target_row, false)
				vis_idx += 1
			elif b.get_parent() != _action_row_bot:
				b.reparent(_action_row_bot, false)

		_action_bar.offset_top = -(act_h * 2.0 + 4.0 + bot_m) if use_two_rows else -(act_h + bot_m)
		_sync_return_mothership_button()

	if _heli_alt_bar != null:
		var alt_w := 66.0 if _is_super_compact else (72.0 if _is_compact_w else 78.0)
		var alt_h := 46.0 if (_is_super_compact or is_short_h) else 54.0
		var alt_sep := 4 if (_is_super_compact or is_short_h) else 6
		var alt_total_h := alt_h * 2.0 + float(alt_sep)
		var act_top_from_bot := -_action_bar.offset_top if _action_bar != null else (54.0 + bot_m)
		var max_bot_from_bot := maxf(safe_h - (top_h + 10.0) - alt_total_h, 0.0)
		var alt_bot_from_bot := minf(act_top_from_bot + 8.0, max_bot_from_bot)
		_heli_alt_bar.add_theme_constant_override("separation", alt_sep)
		_heli_alt_bar.offset_right = -4.0
		_heli_alt_bar.offset_left = -(alt_w + 4.0)
		_heli_alt_bar.offset_bottom = -alt_bot_from_bot
		_heli_alt_bar.offset_top = -(alt_bot_from_bot + alt_total_h)
		var alt_fs := 11 if _is_super_compact else 12
		var alt_ico_w := 16 if (_is_super_compact or is_short_h) else 20
		if _btn_heli_alt_up != null:
			_btn_heli_alt_up.custom_minimum_size = Vector2(alt_w, alt_h)
			_btn_heli_alt_up.add_theme_font_size_override("font_size", alt_fs)
			_btn_heli_alt_up.add_theme_constant_override("icon_max_width", alt_ico_w)
		if _btn_heli_alt_down != null:
			_btn_heli_alt_down.custom_minimum_size = Vector2(alt_w, alt_h)
			_btn_heli_alt_down.add_theme_font_size_override("font_size", alt_fs)
			_btn_heli_alt_down.add_theme_constant_override("icon_max_width", alt_ico_w)
