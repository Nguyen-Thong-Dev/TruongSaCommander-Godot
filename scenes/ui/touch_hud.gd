extends CanvasLayer
class_name TouchHUD

## Mobile-first Landscape HUD with iPhone Safe-Area awareness, left Virtual Joystick,
## right-half swipe camera look, 24h clock/weather controls, and live FPS + Metal/Vulkan readout.

signal move_changed(move_vec: Vector2)
signal look_dragged(delta_px: Vector2)
signal camera_toggle_pressed
signal jump_pressed
signal reset_pier_pressed
signal time_advance_pressed
signal weather_cycle_pressed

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

@onready var _safe_root: Control = $SafeRoot
@onready var _joystick_overlay: Control = $JoystickOverlay
@onready var _lbl_stats: Label = $SafeRoot/TopLeftPanel/Margin/VBox/LblStats
@onready var _lbl_coords: Label = $SafeRoot/TopLeftPanel/Margin/VBox/LblCoords
@onready var _btn_camera: Button = $SafeRoot/TopRightBar/BtnCamera
@onready var _btn_time: Button = $SafeRoot/TopRightBar/BtnTime
@onready var _btn_weather: Button = $SafeRoot/TopRightBar/BtnWeather
@onready var _btn_reset: Button = $SafeRoot/TopRightBar/BtnReset
@onready var _btn_jump: Button = $SafeRoot/BtnJump


func _ready() -> void:
	_driver_label = _detect_graphics_driver()
	_btn_camera.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_btn_time.pressed.connect(func() -> void: time_advance_pressed.emit())
	_btn_weather.pressed.connect(func() -> void: weather_cycle_pressed.emit())
	_btn_reset.pressed.connect(func() -> void: reset_pier_pressed.emit())
	_btn_jump.button_down.connect(func() -> void: jump_pressed.emit())
	_joystick_overlay.draw.connect(_draw_virtual_joystick)

	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_update_stats_text()


func bind_player(player: Node3D) -> void:
	_player_ref = player


func set_camera_mode_label(is_tpp: bool) -> void:
	if _btn_camera != null:
		_btn_camera.text = "TPP" if is_tpp else "FPP"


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
	var safe := DisplayServer.get_display_safe_area()

	var inset_left := safe_padding
	var inset_top := safe_padding
	var inset_right := safe_padding
	var inset_bottom := safe_padding

	if win_size.x > 0.0 and win_size.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
		var sx := vp_size.x / win_size.x
		var sy := vp_size.y / win_size.y
		inset_left += clampf(float(safe.position.x) * sx, 0.0, vp_size.x * 0.22)
		inset_top += clampf(float(safe.position.y) * sy, 0.0, vp_size.y * 0.22)
		inset_right += clampf((win_size.x - float(safe.end.x)) * sx, 0.0, vp_size.x * 0.22)
		inset_bottom += clampf((win_size.y - float(safe.end.y)) * sy, 0.0, vp_size.y * 0.22)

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
	if _player_ref != null:
		var p := _player_ref.global_position
		_lbl_coords.text = "%s · X: %.1f  Z: %.1f" % [_get_zone_label_vi(p.x, p.z), p.x, p.z]


func _get_zone_label_vi(x: float, z: float) -> String:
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
	for ctrl in [_btn_camera, _btn_time, _btn_weather, _btn_reset, _btn_jump]:
		if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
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
