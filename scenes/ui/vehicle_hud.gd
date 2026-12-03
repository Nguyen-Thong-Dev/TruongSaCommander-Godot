extends CanvasLayer
class_name VehicleHUD

## Wave 5 Clean Vehicle HUD (`VehicleHUD.tscn`):
## Strictly shown ONLY when driving CommanderJeep, sailing CQBoat, or flying HelicopterEC225.
## 100% Landscape Safe-Area compliant, >= 44x44pt touch buttons, zero submarine clutter!

signal exit_vehicle_pressed
signal vehicle_action_pressed(action_id: String)
signal camera_toggle_pressed
signal tablet_requested(tab_idx: int)
signal photo_mode_requested

var _active_vehicle: Node = null
var _safe_root: Control = null
var _lbl_telemetry: Label = null
var _action_bar: HBoxContainer = null
var _action_buttons: Array[Button] = []
var _update_timer: float = 0.0

var _style_pill: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_exit: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null


func _ready() -> void:
	layer = 12
	visible = false
	_init_styles()
	_build_ui()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _init_styles() -> void:
	_style_pill = StyleBoxFlat.new()
	_style_pill.bg_color = Color(0.03, 0.10, 0.19, 0.80)
	_style_pill.border_width_left = 1
	_style_pill.border_width_top = 1
	_style_pill.border_width_right = 1
	_style_pill.border_width_bottom = 1
	_style_pill.border_color = Color(0.32, 0.84, 0.98, 0.65)
	_style_pill.corner_radius_top_left = 20
	_style_pill.corner_radius_top_right = 20
	_style_pill.corner_radius_bottom_right = 20
	_style_pill.corner_radius_bottom_left = 20
	_style_pill.content_margin_left = 16.0
	_style_pill.content_margin_top = 8.0
	_style_pill.content_margin_right = 16.0
	_style_pill.content_margin_bottom = 8.0

	_style_btn = _style_pill.duplicate() as StyleBoxFlat
	_style_btn.corner_radius_top_left = 14
	_style_btn.corner_radius_top_right = 14
	_style_btn.corner_radius_bottom_right = 14
	_style_btn.corner_radius_bottom_left = 14
	_style_btn.content_margin_left = 12.0
	_style_btn.content_margin_right = 12.0

	_style_exit = _style_btn.duplicate() as StyleBoxFlat
	_style_exit.bg_color = Color(0.32, 0.10, 0.12, 0.88)
	_style_exit.border_color = Color(1.0, 0.56, 0.48, 0.88)

	_style_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_pressed.bg_color = Color(0.14, 0.42, 0.58, 0.95)


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# Top-Left Vehicle Telemetry Pill
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _style_pill)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(pill)

	_lbl_telemetry = Label.new()
	_lbl_telemetry.add_theme_font_size_override("font_size", 14)
	_lbl_telemetry.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	_lbl_telemetry.text = "Phương tiện · Sẵn sàng"
	pill.add_child(_lbl_telemetry)

	# Top-Right Compact Controls (44x44+ pt)
	var tr := HBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -330.0
	tr.offset_bottom = 48.0
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 6)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(tr)

	var b_tab := _make_btn("Tablet", Vector2(92, 44), _style_btn, Color(0.95, 0.99, 1.0), "tablet", Color(0.45, 0.92, 1.0))
	b_tab.pressed.connect(func() -> void: tablet_requested.emit(0))
	tr.add_child(b_tab)

	var b_cam_ph := _make_btn("", Vector2(46, 44), _style_btn, Color(0.95, 0.99, 1.0), "camera", Color.WHITE)
	b_cam_ph.pressed.connect(func() -> void: photo_mode_requested.emit())
	tr.add_child(b_cam_ph)

	var b_cam := _make_btn("Cam", Vector2(78, 44), _style_btn, Color(0.95, 0.99, 1.0), "eye", Color.WHITE)
	b_cam.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	tr.add_child(b_cam)

	var b_exit := _make_btn("Xuống [E]", Vector2(102, 44), _style_exit, Color(1.0, 0.94, 0.92), "exit", Color(1.0, 0.82, 0.78))
	b_exit.pressed.connect(func() -> void: exit_vehicle_pressed.emit())
	tr.add_child(b_exit)

	# Bottom-Center Action Strip (Horn/Lights/Tour/DK1)
	_action_bar = HBoxContainer.new()
	_action_bar.anchor_left = 0.5
	_action_bar.anchor_top = 1.0
	_action_bar.anchor_right = 0.5
	_action_bar.anchor_bottom = 1.0
	_action_bar.offset_left = -320.0
	_action_bar.offset_top = -62.0
	_action_bar.offset_right = 320.0
	_action_bar.offset_bottom = -10.0
	_action_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_bar.add_theme_constant_override("separation", 8)
	_action_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_action_bar)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = lbl
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_pressed)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 18 if not lbl.is_empty() else 20, icon_tint)
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


func show_for_vehicle(vehicle: Node, actions: Array[Dictionary]) -> void:
	_active_vehicle = vehicle
	visible = (vehicle != null)
	set_actions(actions)
	_refresh_telemetry()


func hide_hud() -> void:
	_active_vehicle = null
	visible = false
	set_actions([])


func set_actions(actions: Array[Dictionary]) -> void:
	for b in _action_buttons:
		if is_instance_valid(b):
			b.queue_free()
	_action_buttons.clear()
	if _action_bar == null:
		return
	for a in actions:
		var aid: String = str(a.get("id", ""))
		if aid.is_empty() or aid == "cam":
			continue
		var ico := _action_id_to_icon(aid)
		var btn := _make_btn(str(a.get("label", aid)), Vector2(108, 46), _style_btn, Color(0.95, 0.99, 1.0), ico, Color(0.68, 0.94, 1.0))
		btn.pressed.connect(func() -> void: vehicle_action_pressed.emit(aid))
		_action_bar.add_child(btn)
		_action_buttons.append(btn)


func _action_id_to_icon(aid: String) -> String:
	match aid:
		"horn":
			return "horn"
		"lights", "beacon":
			return "light"
		"dock":
			return "anchor"
		"heli_tour_island":
			return "helicopter"
		"heli_fly_dk1":
			return "dk1"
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
	if _update_timer >= 0.15:
		_update_timer = 0.0
		_refresh_telemetry()


func _refresh_telemetry() -> void:
	if _lbl_telemetry == null or _active_vehicle == null or not is_instance_valid(_active_vehicle):
		return
	if _active_vehicle.has_method("get_hud_telemetry"):
		_lbl_telemetry.text = str(_active_vehicle.call("get_hud_telemetry"))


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
