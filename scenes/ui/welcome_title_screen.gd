extends CanvasLayer
class_name WelcomeTitleScreen

## V6.0.2 Wave 3 — AAA Naval Main Menu (`WelcomeTitleScreen.tscn`)
## Floats cleanly over the live 3D 06:45 golden sunrise harbor vista (TitleScenicCamera):
## - 4 ergonomic buttons (>= 50-54pt touch targets, zero Unicode emoji):
##   1. Tiếp Tục Hải Trình (shown with save summary when save exists)
##   2. Bắt Đầu Hải Trình Mới (with confirmation dialog when save exists!)
##   3. Cài Đặt (modal hosting shared SettingsPanelView in "main_menu" mode + live Joystick Customizer!)
##   4. Hướng Dẫn & Điều Khiển (modal guide for Touch/PC & Kilo 636 / CSB 8002 FPP walk mode)
## - Strict iOS Landscape Safe-Area via TacticalHUDWidgets.apply_ios_safe_area()
## - Height clamped to safe_h - 24px with scroll fallback so 1.15x & 1.30x UI scale never clip!

signal new_game_requested()
signal continue_game_requested()
signal joystick_customizer_requested()
signal play_cinematic_intro_requested(source: String)

var is_open: bool = true

var _root: Control = null
var _safe_container: Control = null
var _card: PanelContainer = null
var _card_scroll: ScrollContainer = null
var _vista_pill: PanelContainer = null
var _btn_continue: Button = null
var _lbl_save_info: Label = null
var _ico_vista: TextureRect = null
var _lbl_vista_info: Label = null
var _btn_new_game: Button = null
var _btn_cinematic: Button = null
var _btn_settings: Button = null
var _btn_guide: Button = null
var _lbl_footer: Label = null

# In-Menu Sub-Modals (Settings, Guide, New-Game Confirmation)
var _modal_dimmer: ColorRect = null
var _modal_safe_container: Control = null
var _settings_modal: PanelContainer = null
var _settings_view: SettingsPanelView = null
var _guide_modal: PanelContainer = null
var _guide_scroll: ScrollContainer = null
var _confirm_modal: PanelContainer = null

var _fade_tween: Tween = null
var _paused_for_customizer: bool = false
var _paused_for_cinematic: bool = false


func _ready() -> void:
	layer = 40
	_build_ui()
	_refresh_save_button()
	_refresh_vista_subtitle()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	if GameState != null:
		if not GameState.settings_changed.is_connected(_apply_safe_area):
			GameState.settings_changed.connect(_apply_safe_area)
		if not GameState.weather_changed.is_connected(_on_weather_changed):
			GameState.weather_changed.connect(_on_weather_changed)
		if GameState.has_signal("calendar_date_changed") and not GameState.is_connected("calendar_date_changed", _on_calendar_date_changed):
			GameState.connect("calendar_date_changed", _on_calendar_date_changed)
	_apply_safe_area()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null:
		if GameState.settings_changed.is_connected(_apply_safe_area):
			GameState.settings_changed.disconnect(_apply_safe_area)
		if GameState.weather_changed.is_connected(_on_weather_changed):
			GameState.weather_changed.disconnect(_on_weather_changed)
		if GameState.has_signal("calendar_date_changed") and GameState.is_connected("calendar_date_changed", _on_calendar_date_changed):
			GameState.disconnect("calendar_date_changed", _on_calendar_date_changed)


func _on_weather_changed(_w: String) -> void:
	_refresh_vista_subtitle()


func _on_calendar_date_changed(_date_dict: Dictionary) -> void:
	_refresh_vista_subtitle()


func _refresh_vista_subtitle() -> void:
	if _lbl_vista_info == null or GameState == null:
		return
	var tod := GameState.time_of_day
	var phase_vi := "Ban Đêm"
	if tod >= 5.0 and tod < 8.5:
		phase_vi = "Bình Minh"
	elif tod >= 8.5 and tod < 16.5:
		phase_vi = "Ban Ngày"
	elif tod >= 16.5 and tod < 18.75:
		phase_vi = "Hoàng Hôn"
	var cal_short: String = GameState.get_short_calendar_string() if GameState.has_method("get_short_calendar_string") else ("Ngày %d" % GameState.day_count)
	_lbl_vista_info.text = "%s · %s (%s) · %s · Quân Cảng Trường Sa" % [
		GameState.get_time_string(),
		cal_short,
		phase_vi,
		GameState.get_weather_label_vi(),
	]
	if _ico_vista != null and UIIcons != null:
		var ico_id := GameState.get_weather_icon_id()
		var ico_col := Color(1.0, 0.86, 0.40) if ico_id == "sun" else (Color(0.76, 0.90, 1.0) if ico_id == "moon" else Color(0.56, 0.90, 1.0))
		UIIcons.set_icon_rect(_ico_vista, ico_id, ico_col)


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if not (ctrl is ScrollBar):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "WelcomeRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Lightweight atmospheric scrim (0 blur cost on Metal!)
	var scrim := ColorRect.new()
	scrim.name = "LeftScrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.045, 0.095, 0.24)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scrim)

	_safe_container = Control.new()
	_safe_container.name = "SafeAreaHost"
	_safe_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_safe_container)

	# Glassmorphic Naval Command Card anchored left-center so right 60% shows live 3D sunrise + Fleet!
	_card = PanelContainer.new()
	_card.name = "TitleCard"
	_card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_card.offset_left = 24.0
	_card.offset_top = -256.0
	_card.offset_right = 468.0
	_card.offset_bottom = 256.0
	var card_style := _make_card_style(Color(0.032, 0.075, 0.148, 0.86), Color(0.95, 0.78, 0.28, 0.82), 18, 22, 14)
	_card.add_theme_stylebox_override("panel", card_style)
	_safe_container.add_child(_card)

	var card_scroll := ScrollContainer.new()
	card_scroll.name = "CardScroll"
	card_scroll.scroll_deadzone = 18
	card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(card_scroll)
	_card_scroll = card_scroll

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 7)
	card_scroll.add_child(vbox)

	# Top Naval Crest Chip
	var crest := UIIcons.make_icon_label("star", "HẢI QUÂN NHÂN DÂN VIỆT NAM · TRƯỜNG SA", 12, Color(1.0, 0.84, 0.32), Color(1.0, 0.84, 0.32), 16)
	vbox.add_child(crest)

	# Main Title
	var title := Label.new()
	title.text = "TRƯỜNG SA:\nCHỈ HUY TRƯỞNG"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	vbox.add_child(title)

	# Subtitle + Release Version Badge (v15.0.0)
	var sub := Label.new()
	sub.text = "v15.0.0 - Nhịp Sống Trường Sa & 12 Chiến Dịch Thực Địa 3D"
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.74, 0.90, 1.0))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(sub)

	vbox.add_child(HSeparator.new())

	var loc := UIIcons.make_icon_label("sun", "06:45 · T2 · 04/05 (Bình Minh) · Biển lặng · Quân Cảng Trường Sa", 13, Color(1.0, 0.90, 0.65), Color(1.0, 0.86, 0.40), 16)
	_ico_vista = loc.get_child(0) as TextureRect
	_lbl_vista_info = loc.get_child(1) as Label
	if _lbl_vista_info != null:
		_lbl_vista_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(loc)

	# 1. Continue Button (shown prominently first whenever a Save exists!)
	_btn_continue = _make_action_button("Tiếp Tục Hải Trình", Vector2(300.0, 54.0), Color(0.10, 0.44, 0.72, 0.96), Color(0.45, 0.88, 1.0), "load", Color.WHITE)
	_btn_continue.name = "BtnContinueGame"
	_btn_continue.pressed.connect(_on_continue_pressed)
	vbox.add_child(_btn_continue)

	_lbl_save_info = Label.new()
	_lbl_save_info.name = "LblSaveSummary"
	_lbl_save_info.add_theme_font_size_override("font_size", 12)
	_lbl_save_info.add_theme_color_override("font_color", Color(0.76, 0.94, 0.84))
	_lbl_save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_save_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_lbl_save_info)

	# 2. New Game Button
	_btn_new_game = _make_action_button("Bắt Đầu Hải Trình Mới", Vector2(300.0, 52.0), Color(0.84, 0.60, 0.12, 0.98), Color(1.0, 0.90, 0.48), "play", Color(0.05, 0.08, 0.14))
	_btn_new_game.name = "BtnNewGame"
	_btn_new_game.add_theme_color_override("font_color", Color(0.05, 0.08, 0.14))
	_btn_new_game.add_theme_color_override("font_hover_color", Color(0.03, 0.05, 0.10))
	_btn_new_game.pressed.connect(_on_new_game_pressed)
	vbox.add_child(_btn_new_game)

	# 2b. AAA Cinematic Intro Trailer Button (180s Real-Time 12 Acts)
	_btn_cinematic = _make_action_button("Xem Giới Thiệu Đảo (Điện Ảnh 3 Phút)", Vector2(300.0, 50.0), Color(0.08, 0.24, 0.36, 0.96), Color(0.96, 0.78, 0.30, 0.92), "camera", Color(1.0, 0.88, 0.42))
	_btn_cinematic.name = "BtnWatchCinematicIntro"
	_btn_cinematic.pressed.connect(func() -> void:
		if not is_open or _paused_for_cinematic:
			return
		_close_all_modals()
		play_cinematic_intro_requested.emit("title")
	)
	vbox.add_child(_btn_cinematic)

	# 3. Settings & 4. Guide (clean ergonomic buttons >= 50pt)
	_btn_settings = _make_action_button("Cài Đặt", Vector2(300.0, 50.0), Color(0.06, 0.20, 0.34, 0.94), Color(0.36, 0.84, 0.98), "settings", Color(0.68, 0.94, 1.0))
	_btn_settings.name = "BtnMainSettings"
	_btn_settings.pressed.connect(open_settings_modal)
	vbox.add_child(_btn_settings)

	_btn_guide = _make_action_button("Hướng Dẫn & Điều Khiển", Vector2(300.0, 50.0), Color(0.05, 0.16, 0.26, 0.92), Color(0.30, 0.72, 0.88), "book", Color(1.0, 0.88, 0.46))
	_btn_guide.name = "BtnMainGuide"
	_btn_guide.pressed.connect(open_guide_modal)
	vbox.add_child(_btn_guide)

	# Footer badge (v15.0.0 -- strictly 1 single line even at 667x375!)
	var footer := Label.new()
	footer.name = "LblTitleFooter"
	footer.text = "v15.0.0 | Metal 30/60 FPS | 12 Chiến Dịch 3D & Nhịp Sống Đảo"
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.66, 0.78, 0.90, 0.90))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_OFF
	footer.clip_text = true
	footer.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vbox.add_child(footer)
	_lbl_footer = footer

	_apply_scroll_pass_filters(vbox)
	TouchScrollGuard.install(card_scroll)
	TouchScrollGuard.refresh_children(card_scroll)

	# Subtle live caption badge at bottom-right highlighting the live 3D Kilo 636 & CSB 8002 vista
	_vista_pill = PanelContainer.new()
	_vista_pill.name = "VistaPill"
	_vista_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_vista_pill.offset_left = -436.0
	_vista_pill.offset_top = -54.0
	_vista_pill.offset_right = -12.0
	_vista_pill.offset_bottom = -12.0
	var pill_s := StyleBoxFlat.new()
	pill_s.bg_color = Color(0.03, 0.07, 0.14, 0.72)
	pill_s.border_color = Color(0.45, 0.78, 1.0, 0.54)
	pill_s.set_border_width_all(1)
	pill_s.set_corner_radius_all(16)
	pill_s.content_margin_left = 14
	pill_s.content_margin_right = 14
	pill_s.content_margin_top = 8
	pill_s.content_margin_bottom = 8
	_vista_pill.add_theme_stylebox_override("panel", pill_s)
	_vista_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_container.add_child(_vista_pill)

	var vista_row := UIIcons.make_icon_label("anchor", "Tàu Ngầm Kilo 636 HQ-182 & CSB 8002 · Quân Cảng Trường Sa", 12, Color(0.88, 0.95, 1.0), Color(0.45, 0.88, 1.0), 16)
	_vista_pill.add_child(vista_row)

	# Sub-modal dimmer + Settings / Guide / New-Game Confirm Modals
	_build_modals()


func _build_modals() -> void:
	_modal_dimmer = ColorRect.new()
	_modal_dimmer.name = "MainMenuModalDimmer"
	_modal_dimmer.visible = false
	_modal_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_dimmer.color = Color(0.01, 0.03, 0.07, 0.68)
	_modal_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_modal_dimmer)

	_modal_safe_container = Control.new()
	_modal_safe_container.name = "ModalSafeAreaHost"
	_modal_safe_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_safe_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_modal_safe_container)

	# 1. Settings Modal (hosts shared SettingsPanelView in "main_menu" mode)
	_settings_modal = PanelContainer.new()
	_settings_modal.name = "MainMenuSettingsModal"
	_settings_modal.visible = false
	_settings_modal.anchor_left = 0.5
	_settings_modal.anchor_top = 0.5
	_settings_modal.anchor_right = 0.5
	_settings_modal.anchor_bottom = 0.5
	_settings_modal.add_theme_stylebox_override("panel", _make_card_style(Color(0.03, 0.08, 0.15, 0.96), Color(0.36, 0.86, 0.98, 0.88), 16, 16, 14))
	_modal_safe_container.add_child(_settings_modal)

	var s_vb := VBoxContainer.new()
	s_vb.add_theme_constant_override("separation", 10)
	_settings_modal.add_child(s_vb)

	var s_hdr := HBoxContainer.new()
	s_hdr.add_theme_constant_override("separation", 10)
	s_vb.add_child(s_hdr)

	var s_title := UIIcons.make_icon_label("settings", "CÀI ĐẶT HỆ THỐNG | TRƯỜNG SA CHỈ HUY TRƯỞNG v15.0.0", 16, Color(1.0, 0.88, 0.42), Color(0.42, 0.92, 1.0), 20)
	s_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_hdr.add_child(s_title)

	var btn_s_close := _make_action_button("Đóng", Vector2(104.0, 48.0), Color(0.32, 0.10, 0.12, 0.94), Color(1.0, 0.52, 0.44), "close", Color(1.0, 0.84, 0.80))
	btn_s_close.name = "BtnCloseSettingsModal"
	btn_s_close.pressed.connect(close_settings_modal)
	s_hdr.add_child(btn_s_close)

	_settings_view = SettingsPanelView.new()
	_settings_view.name = "MainMenuSettingsPanelView"
	_settings_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_view.setup("main_menu")
	_settings_view.joystick_customizer_requested.connect(func() -> void: joystick_customizer_requested.emit())
	if _settings_view.has_signal("play_cinematic_intro_requested"):
		_settings_view.play_cinematic_intro_requested.connect(func() -> void:
			if not is_open or _paused_for_cinematic:
				return
			play_cinematic_intro_requested.emit("title_settings")
		)
	s_vb.add_child(_settings_view)

	# 2. Controls & Guide Modal
	_guide_modal = PanelContainer.new()
	_guide_modal.name = "MainMenuGuideModal"
	_guide_modal.visible = false
	_guide_modal.anchor_left = 0.5
	_guide_modal.anchor_top = 0.5
	_guide_modal.anchor_right = 0.5
	_guide_modal.anchor_bottom = 0.5
	_guide_modal.add_theme_stylebox_override("panel", _make_card_style(Color(0.03, 0.08, 0.15, 0.96), Color(0.95, 0.78, 0.28, 0.88), 16, 18, 14))
	_modal_safe_container.add_child(_guide_modal)

	var g_vb := VBoxContainer.new()
	g_vb.add_theme_constant_override("separation", 10)
	_guide_modal.add_child(g_vb)

	var g_hdr := HBoxContainer.new()
	g_hdr.add_theme_constant_override("separation", 10)
	g_vb.add_child(g_hdr)

	var g_title := UIIcons.make_icon_label("book", "HƯỚNG DẪN & ĐIỀU KHIỂN · IPHONE & PC", 16, Color(1.0, 0.88, 0.42), Color(1.0, 0.86, 0.40), 20)
	g_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_hdr.add_child(g_title)

	var btn_g_close := _make_action_button("Đóng", Vector2(104.0, 48.0), Color(0.32, 0.10, 0.12, 0.94), Color(1.0, 0.52, 0.44), "close", Color(1.0, 0.84, 0.80))
	btn_g_close.name = "BtnCloseGuideModal"
	btn_g_close.pressed.connect(close_guide_modal)
	g_hdr.add_child(btn_g_close)

	var g_scroll := ScrollContainer.new()
	g_scroll.scroll_deadzone = 18
	g_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g_vb.add_child(g_scroll)
	_guide_scroll = g_scroll

	var g_body := VBoxContainer.new()
	g_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_body.add_theme_constant_override("separation", 10)
	g_scroll.add_child(g_body)

	var guide_sections: Array[Array] = [
		[
			"joystick",
			"1. Điều Khiển Cảm Ứng iPhone (Joystick Cố Định & Safe-Area 1.15x/1.30x)",
			"- Chế độ Cố Định (Mặc định): chạm trong vòng Joystick góc dưới-trái để di chuyển; vuốt bất kỳ vùng trống nào (kể cả nửa trái ngoài vòng Joystick!) để xoay camera mượt.\n- Vào Cài Đặt -> Kéo Chỉnh Trực Tiếp để kéo đặt lại vị trí Joystick và chỉnh kích thước 75% - 150% ngay trên màn hình.\n- Cỡ Giao Diện (HUD) mặc định Lớn (1.15x) tối ưu tay bấm iPhone 13 6.1 inch; hỗ trợ lên 1.30x không chồng tai thỏ và tương thích MetalFX Full HD+.",
		],
		[
			"csb",
			"2. Tàu CSB 8002 (5 Khoang CIC, Pháo 76mm, Canô RHIB & Flycam Hạm Đội)",
			"- Đi bộ liền mạch 360° quanh Pháo mũi 76mm, Buồng Lái, Boong & 5 khoang nội thất (CIC, Phòng Nghỉ, Phòng Ăn, Hậu Cần, Phòng Máy).\n- Trong khoang CIC: ngồi 3 ghế tác chiến điều khiển Pháo 76mm (EO/FCS), Pháo 23mm (nhấn giữ đa chạm bắn liên thanh trong lúc kéo ngắm) và 2 Vòi Rồng trái/phải độc lập.\n- Cần cẩu Davit mạn trái hạ/cẩu Canô RHIB CSB 8002-01 (tự lái hoặc chọn Thủy Thủ Lái tới 8 điểm quanh đảo + nút Cẩu Lên Tàu khi áp sát mạn trái < 24m) và thả/leo Thang Dây từ mặt nước.\n- Phóng Flycam Hạm Đội trực tiếp ngay khi CSB 8002 đang chạy (Thuyền Phó AI giữ hải trình né đảo; RTH tự bám đuổi hạ cánh về sân đáp tàu).",
		],
		[
			"missile",
			"3. Hỏa Lực Tên Lửa Phóng Lạnh Bastion-P & Phòng Không S-400",
			"- Bước vào Hầm Chỉ Huy Bastion-P hoặc 2 Hầm S-400 (Tây Bắc / Đông Bắc — hỗ trợ Dịch Chuyển Nhanh trên Bản Đồ Tablet) để mở Bảng Điều Khiển Hỏa Lực.\n- Bastion-P: chạm radar Monolit-B khóa GPS mặt biển hoặc thả Bia Tàu mục tiêu, nâng bệ 90° (hỗ trợ hủy nâng giữa chừng), phóng đơn hoặc loạt 2 quả P-800 Oniks siêu thanh.\n- S-400: theo dõi không phận 91N6E/92N6E với IFF Xanh bảo vệ tuyệt đối UAV-01, CASA-212, EC-225 & VN-8618; thả Bia Bay tập và đánh chặn 48N6E3.\n- Quan sát 3 góc máy thực địa 1 chạm: Mặt Đất | Bám Tên Lửa | Đầu Dò ([1]/[2]/[3] trên PC).",
		],
		[
			"submarine",
			"4. Tàu Ngầm Kilo 636 HQ-182, Phương Tiện & Phím Tắt PC",
			"- Kỳ Hạm HQ-179 Đinh Tiên Hoàng (5 Tầng 15 Khoang Đi Bộ Liền Mạch): nhấn [E] tại Cầu Lên Tàu hoặc khi bơi để lên Boong 2 Tầng với HUD Đi Boong thoáng, hoặc nhấn [G] Cầm Lái Ngay; mở 3 cửa kín nước ngoại thất bước thẳng không màn hình tải qua 8 cầu thang bộ xuống trọn 5 tầng 15 khoang với Bảng Hỏa Lực CIC & Cam VLS Trực Tiếp; mở/đóng cửa hầm Ka-27PL [E], chạm 'Đẩy Ka-27' / 'Bay Ka-27' & phóng Flycam Hạm Đội HQ-179 ([F6]).\n- Tàu Ngầm Kilo 636 HQ-182 (Cầu Nhánh 2 Tây): nhấn [C] hoặc chạm 'Vào Khoang' ngay cả khi đang chạy/lặn sâu -45 m / -120 m để dạo 5 khoang vỏ trụ cong FPP với Màn Hình Camera Mũi/Tiềm Vọng/Đuôi LIVE; chạm 'Lái Ngoài Tàu' hoặc [C] để trở lại góc lái ngoài.\n- Rời tàu ngoài khơi tự do xuống biển bơi (Kilo 636 khóa nắp an toàn khi lặn >= 2.5 m, CSB 8002 tự thả Thang Dây), hiển thị Độ Sâu & UKC thời gian thực.\n- Di chuyển PC: WASD | Chạy nhanh: Shift (hoặc giữ nút Chạy Nhanh đa chạm) | Nhảy: Space | Ống Nhòm Quân Sự 2x/4x: [B] | Tương tác: [E] | Ngồi Ghế Phụ UAZ-469 / Thủy Thủ Lái Xuồng / Cầm Lái Ngay HQ-179 & Kilo 636: [G].\n- Xe Vận Tải KamAZ-65224 6x6 (Lữ Đoàn 147 Bay 1): lái trực tiếp trên toàn đảo & cầu cảng, nhận 9 tuyến vận tải Kho Hậu Cần (#30) & Trạm Dầu Khí từ Tablet hoặc bàn điều vận và nhấn [E] tại điểm bốc/dỡ hàng.\n- Tablet Đại Tá Quốc Thông (7 Tab chuẩn hóa v15.0.0): [M] 0 Bản Đồ ECDIS 100% Hệ Mét | [Tab] 1 Hải Quân (Biên Đội & Tập Trận BDA) | 2 Không Quân (Phi Đội & Điều Phối ATC 2 luồng) | 3 Quản Lý Đảo (Đảo & 9 tuyến Hậu Cần, Dầu Khí, Dân Vận & Bão, Quân Lực 88) | 4 Nhiệm Vụ (Chiến Dịch 3D + Hòm Thư & Duyệt + 12 Chuỗi Truyện, cùng Nhật Ký Tác Chiến Yên Tĩnh, Tuần Tra, SAR 24/7 & Họp Tầng 2) | 5 Hồ Sơ (Đại Tá Quốc Thông, Gia Đình & Đi Dạo Cuối Tuần, Lịch 365 Ngày / 4 Mùa, Nhật Ký 15 Ngày & 10 Cột Mốc Nhiệm Kỳ) | 6 Cài Đặt (Nhịp 60p ngày-tối / 20p đêm, Gió 13 cấp Beaufort & Đồ họa Metal).\n- Flycam Cá Nhân & Hạm Đội (CSB 8002 / HQ-179): [F6] | Đồng hồ FPS Analog: [F3] | Chụp Ảnh: [P].",
		],
		[
			"star",
			"5. Điểm Mới v15.0.0: Nhịp Sống Đảo & 12 Chiến Dịch Thực Địa 3D",
			"- Điểm mới v15.0.0:\n  + Nhịp thời gian sống chân thực: 60 phút ngày-tối (06:00 - 22:00) / 20 phút đêm (22:00 - 06:00) ở tốc độ 1x; hỗ trợ Tổng Kết Tuần (+7 Ngày) tự động dừng tại ngày lễ lớn & sinh nhật.\n  + 12 Chiến Dịch Thực Địa 3D 4 giai đoạn (Kế hoạch -> Xuất kích -> Thực địa 3D -> Tổng kết) kèm Camera Hiện Trường 360 độ: nổi bật là Tàu CSB phun vòi rồng cao áp xua đuổi Tàu Giám Sát Nước Ngoài 4601 áp sát Giàn ĐẠI HÙNG-TS / Nhà Giàn DK1/15 và biên đội tiêm kích Su-30MK2 8581/8582 cất cánh QRA đánh chặn Máy Bay Trinh Sát Lạ tại vùng ADIZ Bắc, cùng Diễn tập Hiệp đồng, SAR toàn chuỗi về Bệnh Viện Quân Dân Y, Hộ tống tàu cá tránh bão, Chữa cháy Giàn ĐẠI HÙNG-TS, Chuyển viện C-295M, Dân vận, Đón đoàn, Tiếp tế DK1, Kiểm tra chốt gác đêm & Bóng chuyền/Văn nghệ.\n  + Bộ Lọc Thông Báo Yên Tĩnh (giảm ~80% toast màn hình): thông báo thường lệ tự động lưu gọn vào Nhật Ký Tác Chiến kèm chấm báo nhẹ trên nút Tablet.\n  + Hòm Thư & Công Văn 36 Mẫu (bàn làm việc Sở Chỉ Huy & Tablet): Ký Duyệt, Giao Phó CHT hoặc Gặp Trực Tiếp x2 Gắn bó trên đảo kèm hồi báo hệ quả.\n  + 12 Chuỗi Truyện Dài Ngày không hạn chót (Gia Đình, Đồng Đội/Dân Đảo, Biển Khơi/Dầu Khí), 4 Mùa Trường Sa, 14 Dịp Lễ Hội / Pháo Hoa / Sinh Nhật 10 Sĩ Quan, Bữa Cơm Gia Đình Tương Tác, Kèm Con Học, Trà Sen Tối, Đi Dạo Đảo Cuối Tuần cùng cả nhà & chú Vàng, Nhật Ký 15 Ngày & 10 Cột Mốc Nhiệm Kỳ (Save v15 tự di trú save cũ).\n- Kế thừa trọn vẹn v14.0.0 (Phi Hành Đoàn Sống 25 Khớp trên đủ 8 dòng máy bay, Xe 115 & Cáp Tời SAR; Phòng Họp 3D Tầng 2 Sở Chỉ Huy 24 chủ đề; Tàu CSB 8005 Damen OPV 1800 3 tầng 5 khoang; Đội Tàu Dầu Khí 4 chiếc & Tàu Ngầm Kilo 636 HQ-182 5 khoang vỏ trụ + Camera LIVE 3 góc nhìn), v13.0.0 (Utility AI 2.0 & Mạng Xã Hội), v12.0.0 (88 Quân Lực / 144 NPC), v11.0.0 (SAR 24/7 & Bệnh Viện Quân Dân Y), v10.0.0 (5 Nhân Vật 25 Khớp) & v9.0.0 (Gió 13 cấp Beaufort, Biển Động 6 sóng, ATC 2 luồng, 100% Hệ Mét).",
		],
	]
	for sec: Array in guide_sections:
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", _make_card_style(Color(0.05, 0.13, 0.23, 0.90), Color(0.30, 0.72, 0.90, 0.50), 12, 14, 10))
		g_body.add_child(box)
		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override("separation", 6)
		box.add_child(bvb)
		bvb.add_child(UIIcons.make_icon_label(str(sec[0]), str(sec[1]), 14, Color(1.0, 0.90, 0.44), Color(0.46, 0.94, 1.0), 18))
		var dl := Label.new()
		dl.text = str(sec[2])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
		bvb.add_child(dl)

	_apply_scroll_pass_filters(g_body)
	TouchScrollGuard.install(g_scroll)
	TouchScrollGuard.refresh_children(g_scroll)

	# 3. New Game Overwrite Confirmation Modal (shown only when a save already exists)
	_confirm_modal = PanelContainer.new()
	_confirm_modal.name = "NewGameConfirmModal"
	_confirm_modal.visible = false
	_confirm_modal.anchor_left = 0.5
	_confirm_modal.anchor_top = 0.5
	_confirm_modal.anchor_right = 0.5
	_confirm_modal.anchor_bottom = 0.5
	_confirm_modal.offset_left = -250.0
	_confirm_modal.offset_top = -112.0
	_confirm_modal.offset_right = 250.0
	_confirm_modal.offset_bottom = 112.0
	_confirm_modal.add_theme_stylebox_override("panel", _make_card_style(Color(0.04, 0.09, 0.17, 0.97), Color(1.0, 0.76, 0.30, 0.92), 16, 20, 16))
	_modal_safe_container.add_child(_confirm_modal)

	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override("separation", 12)
	_confirm_modal.add_child(c_vb)

	c_vb.add_child(UIIcons.make_icon_label("warning", "BẮT ĐẦU HẢI TRÌNH MỚI?", 16, Color(1.0, 0.88, 0.40), Color(1.0, 0.74, 0.30), 20))

	var c_desc := Label.new()
	c_desc.text = "Bạn đang có một bản lưu hải trình. Bắt đầu hải trình mới sẽ khởi hành lại lúc 06:45 · Thứ 2, 04/05/2026 (Ngày 1) (các cài đặt đồ họa, cỡ HUD và Joystick vẫn được giữ nguyên)."
	c_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_desc.add_theme_font_size_override("font_size", 14)
	c_desc.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	c_vb.add_child(c_desc)

	var c_row := HBoxContainer.new()
	c_row.add_theme_constant_override("separation", 10)
	c_vb.add_child(c_row)

	var btn_c_cancel := _make_action_button("Quay Lại", Vector2(0.0, 50.0), Color(0.08, 0.22, 0.36, 0.94), Color(0.42, 0.86, 0.98), "close", Color.WHITE)
	btn_c_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_c_cancel.pressed.connect(_close_all_modals)
	c_row.add_child(btn_c_cancel)

	var btn_c_ok := _make_action_button("Bắt Đầu Mới", Vector2(0.0, 50.0), Color(0.84, 0.56, 0.12, 0.98), Color(1.0, 0.90, 0.48), "play", Color(0.05, 0.08, 0.14))
	btn_c_ok.name = "BtnConfirmNewGame"
	btn_c_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_c_ok.add_theme_color_override("font_color", Color(0.05, 0.08, 0.14))
	btn_c_ok.pressed.connect(_confirm_start_new_game)
	c_row.add_child(btn_c_ok)


func _make_card_style(bg: Color, border: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	s.shadow_size = 16
	return s


func _make_action_button(label: String, min_sz: Vector2, bg: Color, border: Color, icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = label
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color.WHITE)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(btn, icon_id, 20, icon_tint)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.content_margin_left = 14
	st.content_margin_right = 14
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
	if _btn_continue != null:
		_btn_continue.visible = has_save
	if _lbl_save_info != null:
		_lbl_save_info.visible = has_save
		if has_save:
			var summary := SaveManager.get_save_summary()
			_lbl_save_info.text = summary if not summary.is_empty() else "Đã tìm thấy bản lưu gần nhất"
	if _card_scroll != null:
		TouchScrollGuard.refresh_children(_card_scroll)


func _apply_safe_area() -> void:
	var vp := get_viewport()
	if _safe_container == null or vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_safe_container, vp, 12.0)
	if _modal_safe_container != null:
		TacticalHUDWidgets.apply_ios_safe_area(_modal_safe_container, vp, 12.0)

	var safe_w := maxf(320.0, vp_size.x - _safe_container.offset_left + _safe_container.offset_right)
	var safe_h := maxf(260.0, vp_size.y - _safe_container.offset_top + _safe_container.offset_bottom)

	# Clamp Main Menu card strictly within safe_h - 24px (works cleanly at 1.15x & 1.30x UI scale!)
	if _card != null:
		var card_w := clampf(safe_w * 0.44, 340.0, 444.0)
		var card_h := minf(568.0, safe_h - 24.0)
		_card.offset_left = 12.0 if safe_w < 960.0 else 24.0
		_card.offset_right = _card.offset_left + card_w
		_card.offset_top = -card_h * 0.5
		_card.offset_bottom = card_h * 0.5
		var btn_w := minf(300.0, card_w - 56.0)
		for b: Button in [_btn_continue, _btn_new_game, _btn_cinematic, _btn_settings, _btn_guide]:
			if b != null:
				b.custom_minimum_size = Vector2(btn_w, b.custom_minimum_size.y)
		if _lbl_footer != null:
			var footer_fs := 10 if card_w < 365.0 else (11 if card_w < 405.0 else 12)
			_lbl_footer.add_theme_font_size_override("font_size", footer_fs)

	# Clamp Settings & Guide modals strictly within safe area (zero clipping at 1.30x!)
	if _settings_modal != null:
		var mw := minf(840.0, safe_w - 24.0)
		var mh := minf(560.0, safe_h - 24.0)
		_settings_modal.offset_left = -mw * 0.5
		_settings_modal.offset_right = mw * 0.5
		_settings_modal.offset_top = -mh * 0.5
		_settings_modal.offset_bottom = mh * 0.5
	if _guide_modal != null:
		var gw := minf(780.0, safe_w - 24.0)
		var gh := minf(520.0, safe_h - 24.0)
		_guide_modal.offset_left = -gw * 0.5
		_guide_modal.offset_right = gw * 0.5
		_guide_modal.offset_top = -gh * 0.5
		_guide_modal.offset_bottom = gh * 0.5
	if _confirm_modal != null:
		var cw := minf(500.0, safe_w - 24.0)
		var ch := minf(228.0, safe_h - 24.0)
		_confirm_modal.offset_left = -cw * 0.5
		_confirm_modal.offset_right = cw * 0.5
		_confirm_modal.offset_top = -ch * 0.5
		_confirm_modal.offset_bottom = ch * 0.5

	if _vista_pill != null:
		_vista_pill.visible = (safe_w >= 860.0) and not _is_any_submodal_open() and not _paused_for_customizer and not _paused_for_cinematic


func _is_any_submodal_open() -> bool:
	return (
		(_settings_modal != null and _settings_modal.visible)
		or (_guide_modal != null and _guide_modal.visible)
		or (_confirm_modal != null and _confirm_modal.visible)
	)


func _close_all_modals() -> void:
	if _settings_modal != null:
		_settings_modal.visible = false
	if _guide_modal != null:
		_guide_modal.visible = false
	if _confirm_modal != null:
		_confirm_modal.visible = false
	if _modal_dimmer != null:
		_modal_dimmer.visible = false
	_apply_safe_area()


func open_settings_modal() -> void:
	if not is_open:
		return
	_close_all_modals()
	if _settings_view != null:
		_settings_view.refresh_from_state()
	if _modal_dimmer != null:
		_modal_dimmer.visible = true
	if _settings_modal != null:
		_settings_modal.visible = true
	_apply_safe_area()


func close_settings_modal() -> void:
	_close_all_modals()


func open_guide_modal() -> void:
	if not is_open:
		return
	_close_all_modals()
	if _modal_dimmer != null:
		_modal_dimmer.visible = true
	if _guide_modal != null:
		_guide_modal.visible = true
	if _guide_scroll != null:
		TouchScrollGuard.refresh_children(_guide_scroll)
	_apply_safe_area()


func close_guide_modal() -> void:
	_close_all_modals()


func is_settings_modal_open() -> bool:
	return _settings_modal != null and _settings_modal.visible


func set_temporarily_hidden_for_customizer(hidden: bool) -> void:
	_paused_for_customizer = hidden
	if _card != null:
		_card.visible = not hidden
	if _settings_modal != null:
		_settings_modal.visible = not hidden
	if _modal_dimmer != null:
		_modal_dimmer.visible = not hidden
	if _vista_pill != null:
		_vista_pill.visible = false if hidden else true
	if not hidden:
		if _settings_view != null:
			_settings_view.refresh_from_state()
		_apply_safe_area()


func set_temporarily_hidden_for_cinematic(hidden: bool, reopen_settings: bool = false) -> void:
	_paused_for_cinematic = hidden
	if hidden:
		visible = false
		if _root != null:
			_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		visible = true
		if _root != null:
			_root.mouse_filter = Control.MOUSE_FILTER_STOP
			_root.modulate.a = 1.0
		_set_card_buttons_disabled(false)
		_refresh_save_button()
		_refresh_vista_subtitle()
		if reopen_settings:
			open_settings_modal()
		else:
			_close_all_modals()
			if _card != null:
				_card.visible = true
			_apply_safe_area()


func reopen_main_menu() -> void:
	_paused_for_customizer = false
	_paused_for_cinematic = false
	_close_all_modals()
	_set_card_buttons_disabled(false)
	_refresh_save_button()
	_refresh_vista_subtitle()
	if _card != null:
		_card.visible = true
	is_open = true
	visible = true
	if _root != null:
		_root.mouse_filter = Control.MOUSE_FILTER_STOP
		_root.modulate.a = 0.0
	_apply_safe_area()
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open or _paused_for_customizer or _paused_for_cinematic:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE and _is_any_submodal_open():
			_close_all_modals()
			get_viewport().set_input_as_handled()


func _on_new_game_pressed() -> void:
	if not is_open:
		return
	var has_save := SaveManager != null and SaveManager.has_save_file()
	if has_save and _confirm_modal != null:
		_close_all_modals()
		if _modal_dimmer != null:
			_modal_dimmer.visible = true
		_confirm_modal.visible = true
		_apply_safe_area()
		return
	_confirm_start_new_game()


func _confirm_start_new_game() -> void:
	if not is_open:
		return
	_close_all_modals()
	_dismiss_smooth()
	new_game_requested.emit()


func _on_continue_pressed() -> void:
	if not is_open:
		return
	_close_all_modals()
	_dismiss_smooth()
	continue_game_requested.emit()


func _set_card_buttons_disabled(dis: bool) -> void:
	for b: Button in [_btn_continue, _btn_new_game, _btn_cinematic, _btn_settings, _btn_guide]:
		if b != null:
			b.disabled = dis
	if _card != null:
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE if dis else Control.MOUSE_FILTER_STOP
	if _card_scroll != null:
		_card_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE if dis else Control.MOUSE_FILTER_PASS


func _dismiss_smooth() -> void:
	is_open = false
	_set_card_buttons_disabled(true)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	_fade_tween.finished.connect(func() -> void:
		if not is_open:
			visible = false
	)


func dismiss_immediate() -> void:
	is_open = false
	_paused_for_customizer = false
	_paused_for_cinematic = false
	_set_card_buttons_disabled(true)
	_close_all_modals()
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	visible = false
	if _root != null:
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.modulate.a = 0.0
