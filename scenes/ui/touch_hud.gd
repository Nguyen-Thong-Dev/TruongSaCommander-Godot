extends CanvasLayer
class_name TouchHUD

## Mobile-first Landscape HUD (Wave 3) with iPhone Safe-Area awareness, left Virtual Joystick,
## right-half swipe camera look, contextual [E] Interact button, dynamic Vehicle Action Bar,
## compact Commander Orders ("Lệnh") popup, auto-fading Toast banner, live FPS + Stamina +
## Interior location telemetry, and centered Interactive Modals (Sleep, Outfits, Commander Ops,
## Trophy Diary & Radar Scan).

signal move_changed(move_vec: Vector2)
signal look_dragged(delta_px: Vector2)
signal camera_toggle_pressed
signal jump_pressed
signal salute_pressed
signal reset_pier_pressed
signal time_advance_pressed
signal weather_cycle_pressed
signal interact_pressed
signal vehicle_action_pressed(action_id: String)
signal commander_order_pressed(order_id: String)
signal orders_menu_opened
signal modal_closed(modal_id: String)

const HINT_ON_FOOT := "Trái: Di chuyển  |  Phải: Xoay Camera  |  PC: WASD · E Nói chuyện/Vào nhà/Xe · F Chào · V FPP/TPP · T +2h"
const HINT_IN_VEHICLE := "Trái: Lái / Điều hướng  |  Phải: Xoay Camera  |  PC: WASD · E Xuống xe · V góc nhìn · T +2h"
const HINT_IN_INTERIOR := "Trái: Di chuyển trong phòng  |  Phải: Xoay Camera  |  PC: WASD · E Tương tác/Trò chuyện · F Chào · V góc nhìn"

const SLEEP_CHOICES: Array[Dictionary] = [
	{"label": "05:30 · Chào cờ sáng", "hour": 5.5, "toast": "Thức dậy lúc 05:30 đón bình minh & nghi lễ Chào cờ sáng Trường Sa! (⚡ Thể lực 100%)"},
	{"label": "08:15 · Đón tàu HQ-561", "hour": 8.25, "toast": "Thức dậy lúc 08:15 chuẩn bị ra Cảng Đất Liền đón tàu HQ-561! (⚡ Thể lực 100%)"},
	{"label": "13:50 · Diễn tập S-400", "hour": 13.8334, "toast": "Thức dậy lúc 13:50 sẵn sàng theo dõi diễn tập S-400 & Bastion-P 14:00! (⚡ Thể lực 100%)"},
	{"label": "16:30 · Thể thao chiều", "hour": 16.5, "toast": "Thức dậy lúc 16:30 rèn luyện thể thao chiều cùng cán bộ chiến sĩ! (⚡ Thể lực 100%)"},
	{"label": "19:00 · Hoa Bàng Vuông đêm", "hour": 19.0, "toast": "Thức dậy lúc 19:00 ngắm Hoa Bàng Vuông bung nở rực rỡ & Hải đăng quay sáng! (⚡ Thể lực 100%)"},
]

const OUTFIT_DESCRIPTIONS: PackedStringArray = [
	"Quân phục lễ nghi trắng tinh khôi, mũ kê-pi & cầu vai vàng Hải Quân (ceremonial_white)",
	"Quân phục Kaki công tác gọn gàng trực chỉ huy & đi kiểm tra đảo (tactical_khaki)",
	"Quân phục dã chiến rằn ri HQĐB Lữ đoàn 147 & mũ sắt tác chiến (marine_camo)",
	"Áo phông kẻ sọc Hải quân + quần short năng động đi dạo biển & chạy bộ (casual_island)",
]

@export var joystick_radius: float = 68.0
@export var joystick_deadzone: float = 0.08
@export var safe_padding: float = 12.0

var _joystick_touch_id: int = -1
var _look_touch_id: int = -1
var _joystick_origin: Vector2 = Vector2.ZERO
var _joystick_knob: Vector2 = Vector2.ZERO
var _joystick_default_center: Vector2 = Vector2(128.0, 560.0)
var _current_move: Vector2 = Vector2.ZERO

var _driver_label: String = "MOBILE"
var _stats_timer: float = 0.0
var _player_ref: Node3D = null
var _active_vehicle: Node = null
var _player_is_tpp: bool = false

var _toast_time_left: float = 0.0
var _toast_fade_dur: float = 0.8
var _dynamic_action_buttons: Array[Button] = []
var _action_style_normal: StyleBoxFlat = null
var _action_style_pressed: StyleBoxFlat = null
var _modal_btn_normal: StyleBoxFlat = null
var _modal_btn_active: StyleBoxFlat = null
var _modal_card_style: StyleBoxFlat = null
var _active_modal_id: String = ""

@onready var _safe_root: Control = $SafeRoot
@onready var _joystick_overlay: Control = $JoystickOverlay
@onready var _lbl_stats: Label = $SafeRoot/TopLeftPanel/Margin/VBox/LblStats
@onready var _lbl_coords: Label = $SafeRoot/TopLeftPanel/Margin/VBox/LblCoords
@onready var _btn_orders: Button = $SafeRoot/TopRightBar/BtnOrders
@onready var _btn_camera: Button = $SafeRoot/TopRightBar/BtnCamera
@onready var _btn_time: Button = $SafeRoot/TopRightBar/BtnTime
@onready var _btn_weather: Button = $SafeRoot/TopRightBar/BtnWeather
@onready var _btn_reset: Button = $SafeRoot/TopRightBar/BtnReset
@onready var _orders_panel: PanelContainer = $SafeRoot/OrdersPanel
@onready var _btn_cmd_ssn: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdSSN
@onready var _btn_cmd_hq377: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdHQ377
@onready var _btn_cmd_alert: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdAlert
@onready var _btn_cmd_tp_jeep: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdTpJeep
@onready var _btn_cmd_tp_heli: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdTpHeli
@onready var _btn_cmd_tp_home: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdTpHome
@onready var _btn_cmd_tp_office: Button = $SafeRoot/OrdersPanel/Margin/VBox/BtnCmdTpOffice
@onready var _toast_panel: PanelContainer = $SafeRoot/ToastPanel
@onready var _lbl_toast: Label = $SafeRoot/ToastPanel/LblToast
@onready var _btn_interact: Button = $SafeRoot/BtnInteract
@onready var _vehicle_action_bar: HBoxContainer = $SafeRoot/VehicleActionBar
@onready var _btn_jump: Button = $SafeRoot/BtnJump
@onready var _btn_salute: Button = $SafeRoot/BtnSalute
@onready var _lbl_hint: Label = $SafeRoot/LblHint
@onready var _modal_dimmer: ColorRect = $SafeRoot/ModalDimmer
@onready var _modal_panel: PanelContainer = $SafeRoot/ModalPanel
@onready var _lbl_modal_title: Label = $SafeRoot/ModalPanel/Margin/VBox/Header/LblModalTitle
@onready var _btn_modal_close: Button = $SafeRoot/ModalPanel/Margin/VBox/Header/BtnModalClose
@onready var _lbl_modal_subtitle: Label = $SafeRoot/ModalPanel/Margin/VBox/LblModalSubtitle
@onready var _modal_body_vbox: VBoxContainer = $SafeRoot/ModalPanel/Margin/VBox/Scroll/ModalBodyVBox


func _ready() -> void:
	_driver_label = _detect_graphics_driver()
	_init_dynamic_action_styles()

	_btn_orders.pressed.connect(_on_toggle_orders_menu)
	_btn_camera.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_btn_time.pressed.connect(func() -> void: time_advance_pressed.emit())
	_btn_weather.pressed.connect(func() -> void: weather_cycle_pressed.emit())
	_btn_reset.pressed.connect(func() -> void: reset_pier_pressed.emit())
	_btn_jump.button_down.connect(func() -> void: jump_pressed.emit())
	if _btn_salute != null:
		_btn_salute.pressed.connect(func() -> void: salute_pressed.emit())
	_btn_interact.pressed.connect(func() -> void: interact_pressed.emit())

	_btn_cmd_ssn.pressed.connect(func() -> void: _issue_commander_order("cmd_ssn_patrol"))
	_btn_cmd_hq377.pressed.connect(func() -> void: _issue_commander_order("cmd_hq377_dk1"))
	_btn_cmd_alert.pressed.connect(func() -> void: _issue_commander_order("cmd_alert"))
	_btn_cmd_tp_jeep.pressed.connect(func() -> void: _issue_commander_order("cmd_tp_jeep"))
	_btn_cmd_tp_heli.pressed.connect(func() -> void: _issue_commander_order("cmd_tp_heli"))
	_btn_cmd_tp_home.pressed.connect(func() -> void: _issue_commander_order("cmd_tp_home"))
	_btn_cmd_tp_office.pressed.connect(func() -> void: _issue_commander_order("cmd_tp_office"))
	_btn_modal_close.pressed.connect(close_modal)

	_joystick_overlay.draw.connect(_draw_virtual_joystick)

	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_update_stats_text()


func _init_dynamic_action_styles() -> void:
	_action_style_normal = StyleBoxFlat.new()
	_action_style_normal.bg_color = Color(0.04, 0.14, 0.25, 0.84)
	_action_style_normal.border_width_left = 1
	_action_style_normal.border_width_top = 1
	_action_style_normal.border_width_right = 1
	_action_style_normal.border_width_bottom = 1
	_action_style_normal.border_color = Color(0.32, 0.84, 0.98, 0.78)
	_action_style_normal.corner_radius_top_left = 9
	_action_style_normal.corner_radius_top_right = 9
	_action_style_normal.corner_radius_bottom_right = 9
	_action_style_normal.corner_radius_bottom_left = 9
	_action_style_normal.content_margin_left = 9.0
	_action_style_normal.content_margin_top = 6.0
	_action_style_normal.content_margin_right = 9.0
	_action_style_normal.content_margin_bottom = 6.0

	_action_style_pressed = _action_style_normal.duplicate() as StyleBoxFlat
	_action_style_pressed.bg_color = Color(0.14, 0.42, 0.58, 0.95)
	_action_style_pressed.border_color = Color(0.82, 0.98, 1.0, 0.98)

	_modal_btn_normal = StyleBoxFlat.new()
	_modal_btn_normal.bg_color = Color(0.06, 0.17, 0.30, 0.90)
	_modal_btn_normal.border_width_left = 1
	_modal_btn_normal.border_width_top = 1
	_modal_btn_normal.border_width_right = 1
	_modal_btn_normal.border_width_bottom = 1
	_modal_btn_normal.border_color = Color(0.34, 0.82, 0.96, 0.72)
	_modal_btn_normal.corner_radius_top_left = 9
	_modal_btn_normal.corner_radius_top_right = 9
	_modal_btn_normal.corner_radius_bottom_right = 9
	_modal_btn_normal.corner_radius_bottom_left = 9
	_modal_btn_normal.content_margin_left = 12.0
	_modal_btn_normal.content_margin_top = 8.0
	_modal_btn_normal.content_margin_right = 12.0
	_modal_btn_normal.content_margin_bottom = 8.0

	_modal_btn_active = _modal_btn_normal.duplicate() as StyleBoxFlat
	_modal_btn_active.bg_color = Color(0.10, 0.32, 0.24, 0.94)
	_modal_btn_active.border_color = Color(0.45, 0.98, 0.68, 0.95)

	_modal_card_style = StyleBoxFlat.new()
	_modal_card_style.bg_color = Color(0.05, 0.13, 0.22, 0.88)
	_modal_card_style.border_width_left = 1
	_modal_card_style.border_width_top = 1
	_modal_card_style.border_width_right = 1
	_modal_card_style.border_width_bottom = 1
	_modal_card_style.border_color = Color(0.85, 0.72, 0.30, 0.52)
	_modal_card_style.corner_radius_top_left = 8
	_modal_card_style.corner_radius_top_right = 8
	_modal_card_style.corner_radius_bottom_right = 8
	_modal_card_style.corner_radius_bottom_left = 8
	_modal_card_style.content_margin_left = 11.0
	_modal_card_style.content_margin_top = 8.0
	_modal_card_style.content_margin_right = 11.0
	_modal_card_style.content_margin_bottom = 8.0


func bind_player(player: Node3D) -> void:
	_player_ref = player


func set_active_vehicle(vehicle: Node) -> void:
	_active_vehicle = vehicle
	var piloting := (_active_vehicle != null)
	if _btn_jump != null:
		_btn_jump.visible = not piloting
	if _btn_salute != null:
		_btn_salute.visible = not piloting
	if _lbl_hint != null:
		_lbl_hint.text = HINT_IN_VEHICLE if piloting else HINT_ON_FOOT
	if _orders_panel != null and piloting:
		_orders_panel.visible = false
	if _btn_camera != null:
		_btn_camera.text = "Cam" if piloting else ("TPP" if _player_is_tpp else "FPP")
	_update_stats_text()


func set_camera_mode_label(is_tpp: bool) -> void:
	_player_is_tpp = is_tpp
	if _btn_camera != null and _active_vehicle == null:
		_btn_camera.text = "TPP" if is_tpp else "FPP"


func set_interact_prompt(prompt_text: String, show_button: bool) -> void:
	if _btn_interact == null:
		return
	_btn_interact.visible = show_button and not prompt_text.is_empty()
	if _btn_interact.visible:
		_btn_interact.text = prompt_text


func set_vehicle_actions(actions: Array[Dictionary]) -> void:
	clear_vehicle_actions()
	if _vehicle_action_bar == null or actions.is_empty():
		return
	for item in actions:
		var action_id: String = str(item.get("id", ""))
		var label_txt: String = str(item.get("label", action_id))
		if action_id.is_empty():
			continue
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = label_txt
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
		btn.add_theme_stylebox_override("normal", _action_style_normal)
		btn.add_theme_stylebox_override("hover", _action_style_normal)
		btn.add_theme_stylebox_override("pressed", _action_style_pressed)
		btn.pressed.connect(_on_vehicle_action_btn_pressed.bind(action_id))
		_vehicle_action_bar.add_child(btn)
		_dynamic_action_buttons.append(btn)
	_vehicle_action_bar.visible = not _dynamic_action_buttons.is_empty()


func clear_vehicle_actions() -> void:
	for btn in _dynamic_action_buttons:
		if btn != null and is_instance_valid(btn):
			btn.queue_free()
	_dynamic_action_buttons.clear()
	if _vehicle_action_bar != null:
		_vehicle_action_bar.visible = false


func set_commander_order_labels(ssn_active: bool, hq377_active: bool) -> void:
	if _btn_cmd_ssn != null:
		_btn_cmd_ssn.text = "SSN-189: Thu hồi về bến" if ssn_active else "SSN-189: Xuất kích tuần tra"
	if _btn_cmd_hq377 != null:
		_btn_cmd_hq377.text = "HQ-377: Rút về Xưởng Đông" if hq377_active else "HQ-377: Tuần tra DK1/15"


func show_toast(msg: String, duration: float = 4.0) -> void:
	if _toast_panel == null or _lbl_toast == null or msg.is_empty():
		return
	_lbl_toast.text = msg
	_toast_time_left = maxf(duration, 1.5)
	_toast_panel.modulate.a = 1.0
	_toast_panel.visible = true


func set_interior_mode(inside: bool) -> void:
	if _lbl_hint != null and _active_vehicle == null:
		_lbl_hint.text = HINT_IN_INTERIOR if inside else HINT_ON_FOOT
	if _orders_panel != null:
		_orders_panel.visible = false
	close_modal()
	_update_stats_text()


func is_modal_open() -> bool:
	return _modal_panel != null and _modal_panel.visible


func close_modal() -> void:
	if _modal_panel == null:
		return
	var prev_id := _active_modal_id
	_active_modal_id = ""
	_modal_panel.visible = false
	if _modal_dimmer != null:
		_modal_dimmer.visible = false
	_clear_modal_body()
	if not prev_id.is_empty():
		modal_closed.emit(prev_id)


func open_modal(modal_id: String, context: Dictionary = {}) -> void:
	if _modal_panel == null or _modal_body_vbox == null or modal_id.is_empty():
		return

	# Cancel any active touch drags immediately when opening a modal
	_joystick_touch_id = -1
	_look_touch_id = -1
	_joystick_origin = _joystick_default_center
	_joystick_knob = _joystick_default_center
	_set_move_vec(Vector2.ZERO)
	if _joystick_overlay != null:
		_joystick_overlay.queue_redraw()
	if _orders_panel != null:
		_orders_panel.visible = false

	_clear_modal_body()
	_active_modal_id = modal_id

	match modal_id:
		"sleep_picker":
			_populate_sleep_picker_modal()
		"outfit_picker":
			_populate_outfit_picker_modal()
		"commander_ops":
			_populate_commander_ops_modal(context)
		"trophy_diary":
			_populate_trophy_diary_modal()
		"radar_scan":
			_populate_radar_scan_modal(context)
		_:
			return

	if _modal_dimmer != null:
		_modal_dimmer.visible = true
	_modal_panel.visible = true


func _clear_modal_body() -> void:
	if _modal_body_vbox == null:
		return
	for child in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(child)
		child.queue_free()


func _add_modal_button(label_text: String, callback: Callable, highlighted: bool = false, font_color: Color = Color(0.94, 0.98, 1.0)) -> Button:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", font_color)
	var norm_style := _modal_btn_active if highlighted else _modal_btn_normal
	btn.add_theme_stylebox_override("normal", norm_style)
	btn.add_theme_stylebox_override("hover", norm_style)
	btn.add_theme_stylebox_override("pressed", _action_style_pressed)
	btn.pressed.connect(callback)
	_modal_body_vbox.add_child(btn)
	return btn


func _add_modal_card(category: String, title: String, detail: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _modal_card_style)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "[%s]  %s" % [category.to_upper(), title]
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.98, 0.86, 0.38))
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hdr)

	var body := Label.new()
	body.text = detail
	body.add_theme_font_size_override("font_size", 12)
	body.add_theme_color_override("font_color", Color(0.86, 0.94, 0.98))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(body)

	_modal_body_vbox.add_child(card)


func _populate_sleep_picker_modal() -> void:
	_lbl_modal_title.text = "NGHỈ NGƠI · CHỌN GIỜ THỨC DẬY"
	_lbl_modal_subtitle.text = "Giờ đảo hiện tại: %s  |  Thể lực: ⚡ %d%%  ·  Nghỉ ngơi sẽ hồi phục 100%% Thể lực." % [
		GameState.get_time_string(),
		int(round(GameState.stamina)),
	]
	for choice in SLEEP_CHOICES:
		var lbl: String = str(choice["label"])
		var hr: float = float(choice["hour"])
		var msg: String = str(choice["toast"])
		_add_modal_button(lbl, func() -> void:
			GameState.set_time_hours(hr)
			GameState.set_stamina(100.0)
			close_modal()
			show_toast(msg)
			_update_stats_text()
		)


func _populate_outfit_picker_modal() -> void:
	_lbl_modal_title.text = "TỦ 4 TRANG PHỤC ĐẢO TRƯỞNG"
	_lbl_modal_subtitle.text = "Đang mặc: %s  ·  Chuyển góc nhìn TPP [V] để quan sát quân phục mới." % GameState.get_outfit_name()
	for i in range(GameState.OUTFIT_NAMES.size()):
		var is_cur := (i == GameState.current_outfit)
		var prefix := "✓  " if is_cur else "     "
		var desc := OUTFIT_DESCRIPTIONS[i] if i < OUTFIT_DESCRIPTIONS.size() else ""
		var label_txt := "%s%s — %s" % [prefix, GameState.OUTFIT_NAMES[i], desc]
		var idx := i
		_add_modal_button(
			label_txt,
			func() -> void:
				var chosen := GameState.set_outfit(idx)
				close_modal()
				show_toast("Đã thay trang phục: %s!" % chosen)
				_update_stats_text(),
			is_cur,
			Color(0.74, 1.0, 0.84) if is_cur else Color(0.94, 0.98, 1.0)
		)


func _populate_commander_ops_modal(context: Dictionary) -> void:
	var ssn_on := bool(context.get("ssn_patrol", false))
	var hq377_on := bool(context.get("hq377_patrol", false))
	var alert_on := bool(context.get("combat_alert", false))
	var radar_left := GameState.radar_long_scan_timer

	_lbl_modal_title.text = "TRUNG TÂM ĐIỀU HÀNH CHỈ HUY TRƯỜNG SA"
	_lbl_modal_subtitle.text = (
		"Giờ đảo: %s (Ngày %d) · Thời tiết: %s · Sóng %.2fm\n"
		+ "SSN-189: %s  |  TT-400TP HQ-377: %s  |  SSCĐ: %s%s"
	) % [
		GameState.get_time_string(),
		GameState.day_count,
		GameState.get_weather_label_vi(),
		GameState.wave_height,
		"Đang tuần tra AI" if ssn_on else "Neo Quân Cảng",
		"Đang tuần tra DK1/15" if hq377_on else "Neo Xưởng Đông",
		"BÁO ĐỘNG 90°" if alert_on else "Trực ban cấp 1",
		("  |  Radar tầm xa: %ds" % int(ceil(radar_left))) if radar_left > 0.0 else "",
	]

	var ssn_lbl := "SSN-189: Thu hồi về Quân Cảng" if ssn_on else "SSN-189 Tuần tra AI"
	_add_modal_button(ssn_lbl, func() -> void:
		close_modal()
		commander_order_pressed.emit("cmd_ssn_patrol")
	)

	var hq_lbl := "TT-400TP HQ-377: Rút về Xưởng Đông" if hq377_on else "TT-400TP Xuất kích DK1"
	_add_modal_button(hq_lbl, func() -> void:
		close_modal()
		commander_order_pressed.emit("cmd_hq377_dk1")
	)

	_add_modal_button("Báo động S-400/Bastion 90°", func() -> void:
		close_modal()
		commander_order_pressed.emit("cmd_alert")
	, alert_on, Color(1.0, 0.78, 0.68))

	_add_modal_button("Quét Radar Tầm Xa", func() -> void:
		close_modal()
		commander_order_pressed.emit("cmd_radar_scan")
	, radar_left > 0.0, Color(0.58, 0.96, 1.0))


func _populate_trophy_diary_modal() -> void:
	_lbl_modal_title.text = "TỦ KỶ VẬT & NHẬT KÝ ĐẢO TRƯỞNG"
	_lbl_modal_subtitle.text = "Bộ sưu tập kỷ vật hải quân, thư đất liền & nhật ký hải trình quần đảo Trường Sa (%d mục)." % GameState.trophies_log.size()
	for entry in GameState.trophies_log:
		_add_modal_card(
			str(entry.get("category", "Kỷ vật")),
			str(entry.get("title", "")),
			str(entry.get("detail", ""))
		)


func _populate_radar_scan_modal(context: Dictionary) -> void:
	var radar_left := GameState.radar_long_scan_timer
	var ssn_on := bool(context.get("ssn_patrol", false))
	var hq377_on := bool(context.get("hq377_patrol", false))
	_lbl_modal_title.text = "RADAR TẦM XA 360° · QUẦN ĐẢO TRƯỜNG SA"
	_lbl_modal_subtitle.text = "Trạng thái quét tầm xa: %s  |  Giờ đảo: %s · %s" % [
		("ĐANG KHÓA MỤC TIÊU (%ds)" % int(ceil(radar_left))) if radar_left > 0.0 else "TRỰC BAN 24/7",
		GameState.get_time_string(),
		GameState.get_weather_label_vi(),
	]
	_add_modal_card(
		"Hải Quân",
		"SSN-189 Bạch Đằng & Xuồng CQ-01",
		"SSN-189 tại X=%.1f, Z=%.1f (%s)  ·  Xuồng CQ-01 tại X=%.1f, Z=%.1f." % [
			GameState.sub_pos.x, GameState.sub_pos.y,
			"Tuần tra ngoài khơi" if ssn_on else "Neo Quân Cảng",
			GameState.aux_pos.x, GameState.aux_pos.y,
		]
	)
	_add_modal_card(
		"Biên Đội & Nhà Giàn",
		"HQ-015 · TT-400TP HQ-377 · HQ-561 · DK1/15",
		"TT-400TP HQ-377: %s  ·  Nhà Giàn DK1/15 hướng Đông Nam (1555, 1315) tín hiệu liên lạc ổn định." % [
			"Đang tuần tra tuyến DK1/15" if hq377_on else "Trực chiến tại Xưởng Đông",
		]
	)
	_add_modal_button("Phát xung Quét Radar Tầm Xa (+45s)", func() -> void:
		close_modal()
		commander_order_pressed.emit("cmd_radar_scan")
	, true, Color(0.58, 0.98, 1.0))


func _on_toggle_orders_menu() -> void:
	if _orders_panel == null:
		return
	var next_vis := not _orders_panel.visible
	_orders_panel.visible = next_vis
	if next_vis:
		orders_menu_opened.emit()


func _issue_commander_order(order_id: String) -> void:
	if _orders_panel != null:
		_orders_panel.visible = false
	commander_order_pressed.emit(order_id)


func _on_vehicle_action_btn_pressed(action_id: String) -> void:
	vehicle_action_pressed.emit(action_id)


func _detect_graphics_driver() -> String:
	var raw_driver := RenderingServer.get_current_rendering_driver_name().to_lower()
	var method := RenderingServer.get_current_rendering_method().to_lower()
	var pretty_driver := "Unknown"
	if raw_driver.contains("metal"):
		pretty_driver = "Metal"
	elif raw_driver.contains("vulkan"):
		pretty_driver = "Vulkan"
	elif raw_driver.contains("d3d12"):
		pretty_driver = "D3D12"
	elif raw_driver.contains("opengl") or raw_driver.contains("gles"):
		pretty_driver = "OpenGL"
	elif raw_driver.contains("dummy") or raw_driver.is_empty():
		pretty_driver = "Headless"
	else:
		pretty_driver = raw_driver.capitalize()

	if method == "mobile":
		return "%s · Mobile" % pretty_driver
	return "%s · %s" % [pretty_driver, method]


func _apply_safe_area() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var win := get_window()
	var win_size := Vector2(win.size) if win != null else vp_size
	var inset_left := safe_padding
	var inset_top := safe_padding
	var inset_right := safe_padding
	var inset_bottom := safe_padding

	if OS.has_feature("mobile"):
		var screen_size := Vector2(DisplayServer.screen_get_size())
		var ref_size := screen_size if (screen_size.x > 0.0 and screen_size.y > 0.0) else win_size
		var safe := DisplayServer.get_display_safe_area()
		if ref_size.x > 0.0 and ref_size.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_size.x / ref_size.x
			var sy := vp_size.y / ref_size.y
			inset_left += clampf(float(safe.position.x) * sx, 0.0, vp_size.x * 0.22)
			inset_top += clampf(float(safe.position.y) * sy, 0.0, vp_size.y * 0.22)
			inset_right += clampf((ref_size.x - float(safe.end.x)) * sx, 0.0, vp_size.x * 0.22)
			inset_bottom += clampf((ref_size.y - float(safe.end.y)) * sy, 0.0, vp_size.y * 0.22)

	_safe_root.offset_left = inset_left
	_safe_root.offset_top = inset_top
	_safe_root.offset_right = -inset_right
	_safe_root.offset_bottom = -inset_bottom

	_joystick_default_center = Vector2(
		inset_left + joystick_radius + 32.0,
		vp_size.y - inset_bottom - joystick_radius - 26.0
	)
	if _joystick_touch_id == -1:
		_joystick_origin = _joystick_default_center
		_joystick_knob = _joystick_default_center
	_joystick_overlay.queue_redraw()


func _process(delta: float) -> void:
	_stats_timer += delta
	if _stats_timer >= 0.25:
		_stats_timer = 0.0
		_update_stats_text()

	if _toast_time_left > 0.0:
		_toast_time_left = maxf(0.0, _toast_time_left - delta)
		if _toast_time_left <= 0.0:
			_toast_panel.visible = false
			_toast_panel.modulate.a = 1.0
		elif _toast_time_left < _toast_fade_dur:
			_toast_panel.modulate.a = clampf(_toast_time_left / _toast_fade_dur, 0.0, 1.0)


func _update_stats_text() -> void:
	var fps := Engine.get_frames_per_second()
	var stam := int(round(GameState.stamina))
	var buff_tag := (" · ★ %ds" % int(ceil(GameState.buff_timer))) if GameState.buff_timer > 0.0 else ""
	_lbl_stats.text = "%d FPS  |  %s  |  %s · %s  |  ⚡ %d%%%s" % [
		fps,
		_driver_label,
		GameState.get_time_string(),
		GameState.get_weather_label_vi(),
		stam,
		buff_tag,
	]
	if _btn_weather != null:
		_btn_weather.text = GameState.get_weather_label_vi()

	if InteriorManager.is_inside_interior:
		var extra := GameState.active_buff if GameState.buff_timer > 0.0 else GameState.get_outfit_name()
		_lbl_coords.text = "🏠 %s  |  %s" % [InteriorManager.current_building_name, extra]
	elif _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("get_hud_telemetry"):
		_lbl_coords.text = str(_active_vehicle.call("get_hud_telemetry"))
	elif _player_ref != null and is_instance_valid(_player_ref):
		var p := _player_ref.global_position
		_lbl_coords.text = "%s · X: %.1f  Z: %.1f" % [_get_zone_label_vi(p.x, p.z), p.x, p.z]


func _get_zone_label_vi(x: float, z: float) -> String:
	var dx_dk1 := x - 1555.0
	var dz_dk1 := z - 1315.0
	if dx_dk1 * dx_dk1 + dz_dk1 * dz_dk1 < 95.0 * 95.0:
		return "Nhà Giàn DK1/15"
	if x >= 146.0 and x <= 250.0 and z >= -248.0 and z <= -148.0:
		return "Căn Cứ HQĐB Lữ đoàn 147"
	if x >= -240.0 and x <= -195.0 and z >= -305.0 and z <= -265.0:
		return "Trận Địa S-400 Tây Bắc"
	if x >= 192.0 and x <= 235.0 and z >= -305.0 and z <= -265.0:
		return "Trận Địa S-400 Đông Bắc"
	if x >= 150.0 and x <= 188.0 and z >= -146.0 and z <= -112.0:
		return "Trận Địa Bastion-P Đông Nam"
	var dx_hp := x - 128.0
	var dz_hp := z + 266.0
	if dx_hp * dx_hp + dz_hp * dz_hp < 22.0 * 22.0:
		return "Sân Đỗ Trực Thăng EC-225"
	if z > -24.0 and x >= 6.0 and x <= 130.0:
		return "Quân Cảng Chính"
	if z > -24.0 and x > 130.0:
		return "Xưởng Bảo Dưỡng Đông"
	if z > -60.0 and x < -14.0 and x > -120.0:
		return "Cảng Đất Liền"
	if z > -142.0 and x <= -140.0:
		return "Âu Tàu Ngư Dân"
	if z < -248.0 and x > -190.0 and x < 190.0:
		return "Sân Bay 09/27 · Đường Chạy Bộ"
	if x < -65.0 and z <= -142.0:
		return "Thị Trấn Trường Sa"
	if OceanPhysics.is_inside_chief_house_reserve(x, z, 2.0):
		return "Nhà Ở Riêng Đảo Trưởng"
	return "Trung Tâm Đảo Trường Sa Lớn"


func _is_point_over_ui_button(pos: Vector2) -> bool:
	if _modal_panel != null and _modal_panel.visible:
		return true
	for ctrl in [_btn_orders, _btn_camera, _btn_time, _btn_weather, _btn_reset, _btn_jump, _btn_salute, _btn_interact]:
		if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
			return true
	if _orders_panel != null and _orders_panel.visible and _orders_panel.get_global_rect().has_point(pos):
		return true
	if _vehicle_action_bar != null and _vehicle_action_bar.visible:
		for btn in _dynamic_action_buttons:
			if btn != null and is_instance_valid(btn) and btn.visible and btn.get_global_rect().has_point(pos):
				return true
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and is_modal_open():
			close_modal()
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	var vp_size := get_viewport().get_visible_rect().size
	var split_x := vp_size.x * 0.46

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _is_point_over_ui_button(touch.position):
				return
			if touch.position.x < split_x and _joystick_touch_id == -1:
				_joystick_touch_id = touch.index
				_joystick_origin = Vector2(
					clampf(touch.position.x, joystick_radius + 16.0, split_x - 20.0),
					clampf(touch.position.y, joystick_radius + 80.0, vp_size.y - joystick_radius - 16.0)
				)
				_joystick_knob = _joystick_origin
				_set_move_vec(Vector2.ZERO)
				_joystick_overlay.queue_redraw()
			elif touch.position.x >= split_x and _look_touch_id == -1:
				_look_touch_id = touch.index
		else:
			if touch.index == _joystick_touch_id:
				_joystick_touch_id = -1
				_joystick_origin = _joystick_default_center
				_joystick_knob = _joystick_default_center
				_set_move_vec(Vector2.ZERO)
				_joystick_overlay.queue_redraw()
			elif touch.index == _look_touch_id:
				_look_touch_id = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joystick_touch_id:
			var offset := drag.position - _joystick_origin
			var clamped := offset.limit_length(joystick_radius)
			_joystick_knob = _joystick_origin + clamped
			var normalized := clamped / joystick_radius
			if normalized.length() < joystick_deadzone:
				normalized = Vector2.ZERO
			_set_move_vec(normalized)
			_joystick_overlay.queue_redraw()
		elif drag.index == _look_touch_id:
			look_dragged.emit(drag.relative)


func _set_move_vec(vec: Vector2) -> void:
	_current_move = vec
	move_changed.emit(_current_move)


func _draw_virtual_joystick() -> void:
	var active := _joystick_touch_id != -1
	var ring_fill := Color(0.05, 0.14, 0.24, 0.42 if active else 0.24)
	var ring_border := Color(0.28, 0.84, 0.96, 0.85 if active else 0.48)
	var knob_fill := Color(0.32, 0.88, 0.98, 0.88 if active else 0.52)

	_joystick_overlay.draw_circle(_joystick_origin, joystick_radius, ring_fill)
	_joystick_overlay.draw_arc(_joystick_origin, joystick_radius, 0.0, TAU, 40, ring_border, 2.5, true)
	_joystick_overlay.draw_circle(_joystick_knob, joystick_radius * 0.38, knob_fill)
	_joystick_overlay.draw_arc(_joystick_knob, joystick_radius * 0.38, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.85), 1.8, true)
