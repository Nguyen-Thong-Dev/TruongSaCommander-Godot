extends CanvasLayer
class_name TouchHUD

## Mobile-first Landscape HUD (Wave 2) with iPhone Safe-Area awareness, left Virtual Joystick,
## right-half swipe camera look, contextual [E] Interact button, dynamic Vehicle Action Bar,
## compact Commander Orders ("Lệnh") popup, auto-fading Toast banner, and live FPS + Vehicle telemetry.

signal move_changed(move_vec: Vector2)
signal look_dragged(delta_px: Vector2)
signal camera_toggle_pressed
signal jump_pressed
signal reset_pier_pressed
signal time_advance_pressed
signal weather_cycle_pressed
signal interact_pressed
signal vehicle_action_pressed(action_id: String)
signal commander_order_pressed(order_id: String)
signal orders_menu_opened

const HINT_ON_FOOT := "Trái: Di chuyển  |  Phải: Xoay Camera  |  PC: WASD · E Lên xe/Tương tác · V góc nhìn · T +2h · G thời tiết"
const HINT_IN_VEHICLE := "Trái: Lái / Điều hướng  |  Phải: Xoay Camera  |  PC: WASD · E Xuống xe · V góc nhìn · T +2h"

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
@onready var _toast_panel: PanelContainer = $SafeRoot/ToastPanel
@onready var _lbl_toast: Label = $SafeRoot/ToastPanel/LblToast
@onready var _btn_interact: Button = $SafeRoot/BtnInteract
@onready var _vehicle_action_bar: HBoxContainer = $SafeRoot/VehicleActionBar
@onready var _btn_jump: Button = $SafeRoot/BtnJump
@onready var _lbl_hint: Label = $SafeRoot/LblHint


func _ready() -> void:
	_driver_label = _detect_graphics_driver()
	_init_dynamic_action_styles()

	_btn_orders.pressed.connect(_on_toggle_orders_menu)
	_btn_camera.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_btn_time.pressed.connect(func() -> void: time_advance_pressed.emit())
	_btn_weather.pressed.connect(func() -> void: weather_cycle_pressed.emit())
	_btn_reset.pressed.connect(func() -> void: reset_pier_pressed.emit())
	_btn_jump.button_down.connect(func() -> void: jump_pressed.emit())
	_btn_interact.pressed.connect(func() -> void: interact_pressed.emit())

	_btn_cmd_ssn.pressed.connect(func() -> void: _issue_commander_order("cmd_ssn_patrol"))
	_btn_cmd_hq377.pressed.connect(func() -> void: _issue_commander_order("cmd_hq377_dk1"))
	_btn_cmd_alert.pressed.connect(func() -> void: _issue_commander_order("cmd_alert"))
	_btn_cmd_tp_jeep.pressed.connect(func() -> void: _issue_commander_order("cmd_tp_jeep"))
	_btn_cmd_tp_heli.pressed.connect(func() -> void: _issue_commander_order("cmd_tp_heli"))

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


func bind_player(player: Node3D) -> void:
	_player_ref = player


func set_active_vehicle(vehicle: Node) -> void:
	_active_vehicle = vehicle
	var piloting := (_active_vehicle != null)
	if _btn_jump != null:
		_btn_jump.visible = not piloting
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
	_lbl_stats.text = "%d FPS  |  %s  |  %s · %s" % [
		fps,
		_driver_label,
		GameState.get_time_string(),
		GameState.get_weather_label_vi()
	]
	if _btn_weather != null:
		_btn_weather.text = GameState.get_weather_label_vi()

	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.has_method("get_hud_telemetry"):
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
		return "Khu Đất Nhà Đảo Trưởng"
	return "Trung Tâm Đảo Trường Sa Lớn"


func _is_point_over_ui_button(pos: Vector2) -> bool:
	for ctrl in [_btn_orders, _btn_camera, _btn_time, _btn_weather, _btn_reset, _btn_jump, _btn_interact]:
		if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
			return true
	if _orders_panel != null and _orders_panel.visible and _orders_panel.get_global_rect().has_point(pos):
		return true
	if _vehicle_action_bar != null and _vehicle_action_bar.visible:
		for btn in _dynamic_action_buttons:
			if btn != null and is_instance_valid(btn) and btn.visible and btn.get_global_rect().has_point(pos):
				return true
	return false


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
