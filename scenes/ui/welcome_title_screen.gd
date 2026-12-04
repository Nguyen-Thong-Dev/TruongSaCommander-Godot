extends CanvasLayer
class_name WelcomeTitleScreen

## Wave 6 Prestigious Naval Welcome / Title Screen (Release v4.0.0)
## Floats cleanly over the live 3D 06:45 golden sunrise view from the Commander's wooden sea-view porch
## looking out at SSN-189 Bach Dang — respects iOS Landscape Safe-Area & >= 48pt touch targets!

signal new_game_requested()
signal continue_game_requested()

var is_open: bool = true

var _root: Control = null
var _safe_container: Control = null
var _card: PanelContainer = null
var _btn_continue: Button = null
var _lbl_save_info: Label = null
var _fade_tween: Tween = null


func _ready() -> void:
	layer = 40
	_build_ui()
	_refresh_save_button()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "WelcomeRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Subtle left-side atmospheric vignette gradient feel via lightweight semi-transparent scrim (0 blur cost!)
	var scrim := ColorRect.new()
	scrim.name = "LeftScrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.045, 0.095, 0.24)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scrim)

	_safe_container = Control.new()
	_safe_container.name = "SafeAreaHost"
	_safe_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_container.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_safe_container)

	# Glassmorphic Naval Command Card anchored left-center so right 60% shows live 3D sunrise + SSN-189!
	_card = PanelContainer.new()
	_card.name = "TitleCard"
	_card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_card.offset_left = 34.0
	_card.offset_top = -228.0
	_card.offset_right = 468.0
	_card.offset_bottom = 228.0
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.032, 0.075, 0.148, 0.84)
	card_style.border_color = Color(0.95, 0.78, 0.28, 0.78)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(18)
	card_style.content_margin_left = 26
	card_style.content_margin_right = 26
	card_style.content_margin_top = 22
	card_style.content_margin_bottom = 20
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	card_style.shadow_size = 18
	_card.add_theme_stylebox_override("panel", card_style)
	_safe_container.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_card.add_child(vbox)

	# Top Naval Crest Chip
	var crest := UIIcons.make_icon_label("star", "HẢI QUÂN NHÂN DÂN VIỆT NAM · TRƯỜNG SA", 12, Color(1.0, 0.84, 0.32), Color(1.0, 0.84, 0.32), 15)
	vbox.add_child(crest)

	# Main Title
	var title := Label.new()
	title.text = "TRƯỜNG SA:\nCHỈ HUY TRƯỞNG"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	vbox.add_child(title)

	# Subtitle + Release Version Badge
	var sub := Label.new()
	sub.text = "v6.0.1 — Hạm Đội & Thế Giới Sống: Buồng Lái 360°, EC-225 & Tháp ATC 4 Tầng"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.72, 0.88, 1.0))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(sub)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var loc := UIIcons.make_icon_label("sun", "06:45 Bình Minh · Hiên Gỗ Hướng Biển · Nhà Riêng Thủ Trưởng", 13, Color(1.0, 0.90, 0.65), Color(1.0, 0.86, 0.40), 16)
	var loc_lbl := loc.get_child(1) as Label
	if loc_lbl != null:
		loc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(loc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	# Continue Button (shown prominently first whenever a Save exists!)
	_btn_continue = _make_action_button("Tiếp Tục Hải Trình", Color(0.10, 0.44, 0.72, 0.96), Color(0.45, 0.85, 1.0), "load", Color.WHITE)
	_btn_continue.pressed.connect(_on_continue_pressed)
	vbox.add_child(_btn_continue)

	_lbl_save_info = Label.new()
	_lbl_save_info.add_theme_font_size_override("font_size", 12)
	_lbl_save_info.add_theme_color_override("font_color", Color(0.76, 0.92, 0.82))
	_lbl_save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_save_info)

	# New Game Button
	var btn_new := _make_action_button("Bắt Đầu Hải Trình Mới", Color(0.84, 0.60, 0.12, 0.98), Color(1.0, 0.90, 0.48), "play", Color(0.05, 0.08, 0.14))
	btn_new.add_theme_color_override("font_color", Color(0.05, 0.08, 0.14))
	btn_new.add_theme_color_override("font_hover_color", Color(0.03, 0.05, 0.10))
	btn_new.pressed.connect(_on_new_game_pressed)
	vbox.add_child(btn_new)

	# Footer badge
	var footer := Label.new()
	footer.text = "v6.0.0 · 5 Cấp Sóng Biển · GPS Tự Hành · CSB 8002, Kilo 636 & 3 Mini-Game"
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.62, 0.74, 0.86, 0.88))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(footer)

	# Subtle live caption badge at bottom-right highlighting the live 3D Kilo 636 & CSB 8002 vista
	var vista_pill := PanelContainer.new()
	vista_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	vista_pill.offset_left = -430.0
	vista_pill.offset_top = -54.0
	vista_pill.offset_right = -24.0
	vista_pill.offset_bottom = -16.0
	var pill_s := StyleBoxFlat.new()
	pill_s.bg_color = Color(0.03, 0.07, 0.14, 0.68)
	pill_s.border_color = Color(0.45, 0.78, 1.0, 0.50)
	pill_s.set_border_width_all(1)
	pill_s.set_corner_radius_all(16)
	pill_s.content_margin_left = 14
	pill_s.content_margin_right = 14
	vista_pill.add_theme_stylebox_override("panel", pill_s)
	_safe_container.add_child(vista_pill)

	var vista_row := UIIcons.make_icon_label("anchor", "Tàu Ngầm Kilo 636 HQ-182 & CSB 8002 · Quân Cảng Trường Sa", 12, Color(0.86, 0.94, 1.0), Color(0.45, 0.88, 1.0), 16)
	vista_pill.add_child(vista_row)


func _make_action_button(label: String, bg: Color, border: Color, icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(320.0, 50.0)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", Color.WHITE)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(btn, icon_id, 20, icon_tint)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = bg.lightened(0.12)
	var st_p := st.duplicate() as StyleBoxFlat
	st_p.bg_color = bg.darkened(0.12)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_p)
	btn.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return btn


func _refresh_save_button() -> void:
	var has_save := SaveManager != null and SaveManager.has_save_file()
	_btn_continue.visible = has_save
	_lbl_save_info.visible = has_save
	if has_save:
		var summary := SaveManager.get_save_summary()
		_lbl_save_info.text = summary if not summary.is_empty() else "Đã tìm thấy bản lưu gần nhất"


func _apply_safe_area() -> void:
	if _safe_container == null:
		return
	var win_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var vp_size := get_viewport().get_visible_rect().size
	if win_size.x <= 0 or win_size.y <= 0 or vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var sx := vp_size.x / float(win_size.x)
	var sy := vp_size.y / float(win_size.y)
	var pad_l := maxf(float(safe.position.x) * sx, 0.0)
	var pad_t := maxf(float(safe.position.y) * sy, 0.0)
	var pad_r := maxf(float(win_size.x - (safe.position.x + safe.size.x)) * sx, 0.0)
	var pad_b := maxf(float(win_size.y - (safe.position.y + safe.size.y)) * sy, 0.0)
	_safe_container.offset_left = pad_l
	_safe_container.offset_top = pad_t
	_safe_container.offset_right = -pad_r
	_safe_container.offset_bottom = -pad_b


func _on_new_game_pressed() -> void:
	if not is_open:
		return
	_dismiss_smooth()
	new_game_requested.emit()


func _on_continue_pressed() -> void:
	if not is_open:
		return
	_dismiss_smooth()
	continue_game_requested.emit()


func _dismiss_smooth() -> void:
	is_open = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_fade_tween.finished.connect(func() -> void:
		visible = false
	)


func dismiss_immediate() -> void:
	is_open = false
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	visible = false
	if _root != null:
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.modulate.a = 0.0
