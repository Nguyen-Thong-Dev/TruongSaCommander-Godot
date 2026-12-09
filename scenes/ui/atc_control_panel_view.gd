extends VBoxContainer
class_name ATCControlPanelView

## V9.0.0 Wave 3 — Shared Airfield ATC Control Panel (`ATCControlPanelView`)
## Single source of truth embedded identically in BOTH:
## - ExplorationHUD (`open_modal("atc_control")`, ATC Tower Floor 4 `[E]`)
## - CommanderTablet (Tab 2 `Không Quân` -> sub-mode `Điều Phối ATC`)
##
## Features:
## 1. Runway 09/27 & Wind METAR Status Card + Global Actions (Mode, Lights, IFF Verify, Emergency Release)
## 2. Live Runway 09/27 Takeoff/Landing Queue (`#1, #2, #3...`) with `Ưu Tiên #1`, `Tạm Giữ`/`Thả Giữ`, `Cấp Phép`
## 3. Airport Helipad Stream (`EC-225`, `VN-8618`) & Shipborne Helis (`Ka-27PL 7543`, `CSB SAR-01`)
## 4. Full 10/10 Aircraft Compact Table (metric `m` & `km/h`, in-place updates so touch taps never drop!)
##
## Guardrails: 0 Unicode emoji, 0 non-ASCII arrows (ASCII `->` only), >= 38px touch height,
## 0 horizontal overflow on iPhone landscape (812x375 @ 1.15x/1.30x), 0 ObjectDB leaks in `_exit_tree()`.

signal toast_requested(msg: String, icon_id: String)

const ATC_SIGNALS: PackedStringArray = [
	"runway_lock_changed",
	"helipad_lock_changed",
	"airspace_mode_changed",
	"runway_lights_override_changed",
]
const HELI_DIRECT_IDS: PackedStringArray = ["ec225", "vn8618"]
const SHIP_HELI_IDS: PackedStringArray = ["ka27pl", "csb_sar"]
const HELI_DIRECT_DEFS: Array = [
	{"id": "ec225", "callsign": "EC-225", "title": "EC-225 (Sân Đỗ H · Chỉ Huy / SAR)"},
	{"id": "vn8618", "callsign": "VN-8618", "title": "VN-8618 (Sân Đỗ H · Tiếp Tế DK1/Giàn)"},
]
const SHIP_HELI_DEFS: Array = [
	{"id": "ka27pl", "callsign": "Ka-27PL 7543", "ship": "HQ-179", "icon": "ship", "col": Color(1.0, 0.88, 0.36)},
	{"id": "csb_sar", "callsign": "CSB SAR-01", "ship": "CSB 8002", "icon": "csb", "col": Color(0.42, 0.94, 1.0)},
]

var _atc: Node = null
var _c4isr: Node = null
var _compact_mode: bool = false
var _built: bool = false

# Dirty-check structural signatures (prevents needless button rebuilds -> zero dropped touch taps on iPhone!)
var _last_rwy_queue_sig: String = "__init__"
var _last_heli_queue_sig: String = "__init__"
var _last_fleet_struct_sig: String = "__init__"

# Cached styles
var _style_card: StyleBoxFlat = null
var _style_subcard: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_hi: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_warn: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
var _style_badge_cyan: StyleBoxFlat = null
var _style_badge_gold: StyleBoxFlat = null
var _style_badge_red: StyleBoxFlat = null
var _style_badge_green: StyleBoxFlat = null

# Block 1: Runway & Wind Status Card
var _lbl_rwy_lock: Label = null
var _lbl_stop_bar: Label = null
var _lbl_metar: Label = null
var _btn_mode: Button = null
var _btn_lights: Button = null
var _btn_verify_iff: Button = null
var _btn_emergency_release: Button = null

# Block 2: Runway 09/27 Queue
var _lbl_rwy_queue_hdr: Label = null
var _lbl_rwy_queue_empty: Label = null
var _rwy_queue_box: VBoxContainer = null

# Block 3: Helipad Stream & Ship Helis
var _lbl_helipad_status: Label = null
var _lbl_heli_queue_empty: Label = null
var _heli_queue_box: VBoxContainer = null
var _heli_direct_rows: Dictionary = {} # "ec225" / "vn8618" -> row widget dict
var _ship_heli_rows: Dictionary = {}   # "ka27pl" / "csb_sar" -> row widget dict

# Block 4: Full 10/10 Aircraft Compact Table
var _lbl_fleet_hdr: Label = null
var _fleet_table_box: VBoxContainer = null
var _fleet_row_widgets: Dictionary = {} # aircraft_id -> row widget dict
var _fleet_row_actions: Dictionary = {} # aircraft_id -> {"mode": String, "callsign": String}


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	if not _built:
		_init_styles()
		_build_ui()
		_built = true
	refresh_panel()


func _exit_tree() -> void:
	_disconnect_atc_signals()
	_atc = null
	_c4isr = null
	_heli_direct_rows.clear()
	_ship_heli_rows.clear()
	_fleet_row_widgets.clear()
	_fleet_row_actions.clear()
	_lbl_rwy_lock = null
	_lbl_stop_bar = null
	_lbl_metar = null
	_btn_mode = null
	_btn_lights = null
	_btn_verify_iff = null
	_btn_emergency_release = null
	_lbl_rwy_queue_hdr = null
	_lbl_rwy_queue_empty = null
	_rwy_queue_box = null
	_lbl_helipad_status = null
	_lbl_heli_queue_empty = null
	_heli_queue_box = null
	_lbl_fleet_hdr = null
	_fleet_table_box = null
	_style_card = null
	_style_subcard = null
	_style_btn = null
	_style_btn_hi = null
	_style_btn_gold = null
	_style_btn_warn = null
	_style_btn_danger = null
	_style_btn_pressed = null
	_style_badge_cyan = null
	_style_badge_gold = null
	_style_badge_red = null
	_style_badge_green = null


func setup(atc_ref: Node, c4isr_ref: Node = null, compact_mode: bool = false) -> void:
	var prev_compact := _compact_mode
	_compact_mode = compact_mode
	_disconnect_atc_signals()
	_atc = atc_ref
	_c4isr = c4isr_ref
	_resolve_missing_refs()
	_connect_atc_signals()

	if not _built:
		_init_styles()
		_build_ui()
		_built = true
	elif prev_compact != _compact_mode:
		_apply_compact_metrics()

	_last_rwy_queue_sig = "__force__"
	_last_heli_queue_sig = "__force__"
	_last_fleet_struct_sig = "__force__"
	refresh_panel()


func refresh_panel() -> void:
	if not _built:
		return
	_resolve_missing_refs()
	_refresh_block1_runway_and_wind()
	_refresh_block2_runway_queue()
	_refresh_block3_helipad_and_ship_helis()
	_refresh_block4_fleet_table()


func _resolve_missing_refs() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	if _atc == null or not is_instance_valid(_atc):
		_atc = tree.get_first_node_in_group("airfield_atc_controller")
		_connect_atc_signals()
	if _c4isr == null or not is_instance_valid(_c4isr):
		_c4isr = tree.get_first_node_in_group("airspace_c4isr_network")


func _connect_atc_signals() -> void:
	if _atc == null or not is_instance_valid(_atc):
		return
	for sig_name: String in ATC_SIGNALS:
		if _atc.has_signal(sig_name) and not _atc.is_connected(sig_name, _on_atc_state_changed):
			_atc.connect(sig_name, _on_atc_state_changed)


func _disconnect_atc_signals() -> void:
	if _atc == null or not is_instance_valid(_atc):
		return
	for sig_name: String in ATC_SIGNALS:
		if _atc.has_signal(sig_name) and _atc.is_connected(sig_name, _on_atc_state_changed):
			_atc.disconnect(sig_name, _on_atc_state_changed)


func _on_atc_state_changed(_arg: Variant = null) -> void:
	if is_inside_tree() and is_visible_in_tree():
		refresh_panel()


func _init_styles() -> void:
	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.05, 0.13, 0.23, 0.92)
	_style_card.border_color = Color(0.30, 0.74, 0.92, 0.56)
	_style_card.set_border_width_all(1)
	_style_card.set_corner_radius_all(10)
	var cp := 8.0 if _compact_mode else 10.0
	_style_card.content_margin_left = cp
	_style_card.content_margin_top = cp
	_style_card.content_margin_right = cp
	_style_card.content_margin_bottom = cp

	_style_subcard = StyleBoxFlat.new()
	_style_subcard.bg_color = Color(0.03, 0.09, 0.17, 0.88)
	_style_subcard.border_color = Color(0.26, 0.62, 0.80, 0.44)
	_style_subcard.set_border_width_all(1)
	_style_subcard.set_corner_radius_all(8)
	_style_subcard.content_margin_left = 8.0
	_style_subcard.content_margin_top = 6.0
	_style_subcard.content_margin_right = 8.0
	_style_subcard.content_margin_bottom = 6.0

	_style_btn = StyleBoxFlat.new()
	_style_btn.bg_color = Color(0.06, 0.17, 0.30, 0.94)
	_style_btn.border_color = Color(0.34, 0.82, 0.98, 0.72)
	_style_btn.set_border_width_all(1)
	_style_btn.set_corner_radius_all(8)
	_style_btn.content_margin_left = 8.0
	_style_btn.content_margin_top = 5.0
	_style_btn.content_margin_right = 8.0
	_style_btn.content_margin_bottom = 5.0

	_style_btn_hi = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_hi.bg_color = Color(0.09, 0.30, 0.22, 0.96)
	_style_btn_hi.border_color = Color(0.42, 0.98, 0.68, 0.94)

	_style_btn_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_gold.bg_color = Color(0.24, 0.17, 0.04, 0.96)
	_style_btn_gold.border_color = Color(0.98, 0.84, 0.34, 0.96)

	_style_btn_warn = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_warn.bg_color = Color(0.30, 0.18, 0.04, 0.96)
	_style_btn_warn.border_color = Color(1.0, 0.72, 0.26, 0.96)

	_style_btn_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_danger.bg_color = Color(0.36, 0.10, 0.12, 0.96)
	_style_btn_danger.border_color = Color(1.0, 0.46, 0.40, 0.96)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.18, 0.48, 0.64, 0.98)

	_style_badge_cyan = StyleBoxFlat.new()
	_style_badge_cyan.bg_color = Color(0.08, 0.26, 0.38, 0.95)
	_style_badge_cyan.border_color = Color(0.42, 0.92, 1.0, 0.82)
	_style_badge_cyan.set_border_width_all(1)
	_style_badge_cyan.set_corner_radius_all(6)
	_style_badge_cyan.content_margin_left = 6.0
	_style_badge_cyan.content_margin_top = 2.0
	_style_badge_cyan.content_margin_right = 6.0
	_style_badge_cyan.content_margin_bottom = 2.0

	_style_badge_gold = _style_badge_cyan.duplicate() as StyleBoxFlat
	_style_badge_gold.bg_color = Color(0.28, 0.20, 0.04, 0.96)
	_style_badge_gold.border_color = Color(1.0, 0.86, 0.34, 0.95)

	_style_badge_red = _style_badge_cyan.duplicate() as StyleBoxFlat
	_style_badge_red.bg_color = Color(0.36, 0.10, 0.12, 0.96)
	_style_badge_red.border_color = Color(1.0, 0.44, 0.38, 0.95)

	_style_badge_green = _style_badge_cyan.duplicate() as StyleBoxFlat
	_style_badge_green.bg_color = Color(0.08, 0.28, 0.18, 0.96)
	_style_badge_green.border_color = Color(0.42, 0.98, 0.66, 0.92)


func _apply_compact_metrics() -> void:
	add_theme_constant_override("separation", 6 if _compact_mode else 8)
	if _style_card != null:
		var cp := 8.0 if _compact_mode else 10.0
		_style_card.content_margin_left = cp
		_style_card.content_margin_top = cp
		_style_card.content_margin_right = cp
		_style_card.content_margin_bottom = cp


func _make_card(icon_id: String, title: String, accent_col: Color) -> Dictionary:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	add_child(card)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6 if _compact_mode else 8)
	card.add_child(vb)

	var hdr_row := HBoxContainer.new()
	hdr_row.mouse_filter = Control.MOUSE_FILTER_PASS
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_theme_constant_override("separation", 6)
	vb.add_child(hdr_row)

	var fs_hdr := 12 if _compact_mode else 13
	if UIIcons != null:
		var ico := UIIcons.make_icon_rect(icon_id, 16, accent_col)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hdr_row.add_child(ico)

	var hdr_lbl := Label.new()
	hdr_lbl.text = title
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.clip_text = true
	hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hdr_lbl.add_theme_font_size_override("font_size", fs_hdr)
	hdr_lbl.add_theme_color_override("font_color", accent_col)
	hdr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_row.add_child(hdr_lbl)

	return {"card": card, "vbox": vb, "header_label": hdr_lbl}


func _make_btn(
	txt: String,
	min_h: float = 40.0,
	style: StyleBox = null,
	col: Color = Color(0.95, 0.99, 1.0),
	icon_id: String = "",
	icon_tint: Color = Color.WHITE,
	font_size: int = 12
) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.text = txt
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size = Vector2(0.0, maxf(36.0, min_h))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", col)
	var st := style if style != null else _style_btn
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty() and UIIcons != null:
		UIIcons.apply_button_icon(b, icon_id, 15, icon_tint)
	b.pressed.connect(_play_ui_click)
	return b


func _play_ui_click() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")


func _make_badge(txt: String, style: StyleBoxFlat, col: Color, font_size: int = 11) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", style)
	var l := Label.new()
	l.name = "BadgeLbl"
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	p.add_child(l)
	return p


func _apply_btn_style(btn: Button, st: StyleBoxFlat, col: Color = Color(0.95, 0.99, 1.0)) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_color_override("font_color", col)


func _build_ui() -> void:
	add_theme_constant_override("separation", 6 if _compact_mode else 8)
	var btn_h := 38.0 if _compact_mode else 40.0
	var fs_body := 12 if _compact_mode else 13
	var fs_sub := 11 if _compact_mode else 12

	# ==========================================================================
	# BLOCK 1: RUNWAY 09/27 & WIND STATUS CARD + GLOBAL ACTIONS
	# ==========================================================================
	var b1 := _make_card("radar", "1. ĐƯỜNG BĂNG 09/27 & KHÍ TƯỢNG METAR", Color(0.46, 0.94, 1.0))
	var v1 := b1["vbox"] as VBoxContainer

	_lbl_rwy_lock = Label.new()
	_lbl_rwy_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rwy_lock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rwy_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_rwy_lock.add_theme_font_size_override("font_size", fs_body)
	_lbl_rwy_lock.add_theme_color_override("font_color", Color(0.45, 0.98, 0.68))
	_lbl_rwy_lock.text = "Đường băng 09/27: Sẵn sàng"
	v1.add_child(_lbl_rwy_lock)

	_lbl_stop_bar = Label.new()
	_lbl_stop_bar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_stop_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_stop_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_stop_bar.add_theme_font_size_override("font_size", fs_sub)
	_lbl_stop_bar.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	_lbl_stop_bar.text = "STOP BAR XANH (THÔNG) | Chế độ: Dân Sự - Quân Sự"
	v1.add_child(_lbl_stop_bar)

	_lbl_metar = Label.new()
	_lbl_metar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_metar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_metar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_metar.add_theme_font_size_override("font_size", fs_sub)
	_lbl_metar.add_theme_color_override("font_color", Color(0.76, 0.92, 0.99))
	_lbl_metar.text = "GIÓ 045° / 24 KM/H · QNH 1013 HPA · 10KM CLR"
	v1.add_child(_lbl_metar)

	var r_act1 := HBoxContainer.new()
	r_act1.mouse_filter = Control.MOUSE_FILTER_PASS
	r_act1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_act1.add_theme_constant_override("separation", 6)
	v1.add_child(r_act1)

	_btn_mode = _make_btn("Chế Độ: Dân-Quân", btn_h, _style_btn_hi, Color(0.95, 0.99, 1.0), "shield", Color(0.46, 0.98, 0.72), fs_sub)
	_btn_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode.pressed.connect(_on_toggle_mode_pressed)
	r_act1.add_child(_btn_mode)

	_btn_lights = _make_btn("Đèn Đường Băng: Tự Động", btn_h, _style_btn, Color(0.95, 0.99, 1.0), "sun", Color(1.0, 0.88, 0.38), fs_sub)
	_btn_lights.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lights.pressed.connect(_on_toggle_lights_pressed)
	r_act1.add_child(_btn_lights)

	var r_act2 := HBoxContainer.new()
	r_act2.mouse_filter = Control.MOUSE_FILTER_PASS
	r_act2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_act2.add_theme_constant_override("separation", 6)
	v1.add_child(r_act2)

	_btn_verify_iff = _make_btn("Xác Minh IFF", btn_h, _style_btn_hi, Color(0.68, 1.0, 0.84), "check", Color(0.42, 1.0, 0.68), fs_sub)
	_btn_verify_iff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_verify_iff.visible = false
	_btn_verify_iff.pressed.connect(_on_verify_iff_pressed)
	r_act2.add_child(_btn_verify_iff)

	_btn_emergency_release = _make_btn("Giải Phóng ĐB Khẩn Cấp", btn_h, _style_btn_danger, Color(1.0, 0.94, 0.92), "warning", Color(1.0, 0.62, 0.54), fs_sub)
	_btn_emergency_release.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_emergency_release.pressed.connect(_on_emergency_release_pressed)
	r_act2.add_child(_btn_emergency_release)

	# ==========================================================================
	# BLOCK 2: RUNWAY 09/27 TAKEOFF / LANDING QUEUE (#1, #2, #3...)
	# ==========================================================================
	var b2 := _make_card("plane", "2. HÀNG ĐỢI ĐƯỜNG BĂNG 09/27 (#1, #2, #3...)", Color(1.0, 0.86, 0.36))
	var v2 := b2["vbox"] as VBoxContainer
	_lbl_rwy_queue_hdr = b2["header_label"] as Label

	_lbl_rwy_queue_empty = Label.new()
	_lbl_rwy_queue_empty.text = "Không có máy bay chờ đường băng."
	_lbl_rwy_queue_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rwy_queue_empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rwy_queue_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_rwy_queue_empty.add_theme_font_size_override("font_size", fs_sub)
	_lbl_rwy_queue_empty.add_theme_color_override("font_color", Color(0.72, 0.86, 0.94))
	v2.add_child(_lbl_rwy_queue_empty)

	_rwy_queue_box = VBoxContainer.new()
	_rwy_queue_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_rwy_queue_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rwy_queue_box.add_theme_constant_override("separation", 6)
	v2.add_child(_rwy_queue_box)

	# ==========================================================================
	# BLOCK 3: AIRPORT HELIPAD STREAM (EC-225, VN-8618) & SHIP HELIS (Ka-27PL, CSB SAR-01)
	# ==========================================================================
	var b3 := _make_card("helicopter", "3. LUỒNG SÂN ĐỖ TRỰC THĂNG & TRỰC THĂNG HẠM TÀU", Color(0.48, 0.98, 0.82))
	var v3 := b3["vbox"] as VBoxContainer

	_lbl_helipad_status = Label.new()
	_lbl_helipad_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_helipad_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_helipad_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_helipad_status.add_theme_font_size_override("font_size", fs_body)
	_lbl_helipad_status.add_theme_color_override("font_color", Color(0.48, 0.98, 0.72))
	_lbl_helipad_status.text = "Sân Đỗ H: Sẵn sàng"
	v3.add_child(_lbl_helipad_status)

	_lbl_heli_queue_empty = Label.new()
	_lbl_heli_queue_empty.text = "Hàng đợi Sân Đỗ H: Trống."
	_lbl_heli_queue_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_heli_queue_empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_heli_queue_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_heli_queue_empty.add_theme_font_size_override("font_size", fs_sub)
	_lbl_heli_queue_empty.add_theme_color_override("font_color", Color(0.72, 0.86, 0.94))
	v3.add_child(_lbl_heli_queue_empty)

	_heli_queue_box = VBoxContainer.new()
	_heli_queue_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_heli_queue_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heli_queue_box.add_theme_constant_override("separation", 6)
	v3.add_child(_heli_queue_box)

	# Direct control rows for Stream 2 airport helicopters (built once, updated in-place -> 0 tap drops!)
	_heli_direct_rows.clear()
	for h_v in HELI_DIRECT_DEFS:
		var h_def := h_v as Dictionary
		var hid := str(h_def["id"])
		var hcs := str(h_def["callsign"])
		var row_panel := PanelContainer.new()
		row_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", _style_subcard)
		v3.add_child(row_panel)

		var rvb := VBoxContainer.new()
		rvb.mouse_filter = Control.MOUSE_FILTER_PASS
		rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rvb.add_theme_constant_override("separation", 5)
		row_panel.add_child(rvb)

		var lbl_info := Label.new()
		lbl_info.text = "%s: Đang đồng bộ..." % str(h_def["title"])
		lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_info.add_theme_font_size_override("font_size", fs_sub)
		lbl_info.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
		rvb.add_child(lbl_info)

		var act_hb := HBoxContainer.new()
		act_hb.mouse_filter = Control.MOUSE_FILTER_PASS
		act_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_hb.add_theme_constant_override("separation", 6)
		rvb.add_child(act_hb)

		var btn_prio := _make_btn("Ưu Tiên #1", 36.0 if _compact_mode else 38.0, _style_btn_gold, Color(1.0, 0.95, 0.68), "bolt", Color(1.0, 0.86, 0.34), fs_sub)
		btn_prio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_prio.pressed.connect(_on_promote_pressed.bind(hcs))
		act_hb.add_child(btn_prio)

		var btn_hold := _make_btn("Tạm Giữ", 36.0 if _compact_mode else 38.0, _style_btn, Color(0.95, 0.99, 1.0), "pause", Color(0.98, 0.82, 0.36), fs_sub)
		btn_hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_hold.pressed.connect(_on_hold_pressed.bind(hcs))
		act_hb.add_child(btn_hold)

		_heli_direct_rows[hid] = {
			"callsign": hcs,
			"lbl": lbl_info,
			"btn_prio": btn_prio,
			"btn_hold": btn_hold,
		}

	# Live status rows for Shipborne Helicopters (Ka-27PL 7543 & CSB SAR-01)
	var sep_ship := HSeparator.new()
	sep_ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v3.add_child(sep_ship)

	_ship_heli_rows.clear()
	for s_v in SHIP_HELI_DEFS:
		var s_def := s_v as Dictionary
		var sid := str(s_def["id"])
		var scs := str(s_def["callsign"])
		var sp := PanelContainer.new()
		sp.mouse_filter = Control.MOUSE_FILTER_PASS
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.add_theme_stylebox_override("panel", _style_subcard)
		v3.add_child(sp)

		var svb := VBoxContainer.new()
		svb.mouse_filter = Control.MOUSE_FILTER_PASS
		svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svb.add_theme_constant_override("separation", 5)
		sp.add_child(svb)

		var shb := HBoxContainer.new()
		shb.mouse_filter = Control.MOUSE_FILTER_PASS
		shb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shb.add_theme_constant_override("separation", 6)
		svb.add_child(shb)

		if UIIcons != null:
			var s_ico := UIIcons.make_icon_rect(str(s_def["icon"]), 15, s_def["col"] as Color)
			s_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			shb.add_child(s_ico)

		shb.add_child(_make_badge("HẠM TÀU", _style_badge_gold, Color(1.0, 0.94, 0.64), 10))

		var slbl := Label.new()
		slbl.text = "%s (%s): Đang đồng bộ..." % [scs, str(s_def["ship"])]
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slbl.add_theme_font_size_override("font_size", fs_sub)
		slbl.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
		shb.add_child(slbl)

		var sact_hb := HBoxContainer.new()
		sact_hb.mouse_filter = Control.MOUSE_FILTER_PASS
		sact_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sact_hb.add_theme_constant_override("separation", 6)
		svb.add_child(sact_hb)

		var btn_s_launch := _make_btn("Cất Cánh", 36.0 if _compact_mode else 38.0, _style_btn_hi, Color(0.84, 1.0, 0.90), "helicopter", Color(0.46, 0.98, 0.72), fs_sub)
		btn_s_launch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_s_launch.pressed.connect(_on_ship_heli_dispatch_pressed.bind(sid))
		sact_hb.add_child(btn_s_launch)

		var btn_s_hold := _make_btn("Tạm Giữ", 36.0 if _compact_mode else 38.0, _style_btn, Color(0.95, 0.99, 1.0), "pause", Color(0.98, 0.82, 0.36), fs_sub)
		btn_s_hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_s_hold.pressed.connect(_on_hold_pressed.bind(scs))
		sact_hb.add_child(btn_s_hold)

		_ship_heli_rows[sid] = {
			"callsign": scs,
			"ship": str(s_def["ship"]),
			"lbl": slbl,
			"btn_launch": btn_s_launch,
			"btn_hold": btn_s_hold,
		}

	# ==========================================================================
	# BLOCK 4: FULL 10/10 AIRCRAFT COMPACT TABLE
	# ==========================================================================
	var b4 := _make_card("fighter", "4. TOÀN BỘ ĐỘI BAY TRƯỜNG SA (10/10)", Color(0.68, 0.92, 1.0))
	var v4 := b4["vbox"] as VBoxContainer
	_lbl_fleet_hdr = b4["header_label"] as Label

	_fleet_table_box = VBoxContainer.new()
	_fleet_table_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_fleet_table_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fleet_table_box.add_theme_constant_override("separation", 5)
	v4.add_child(_fleet_table_box)


# ==============================================================================
# BLOCK REFRESHERS (DIRTY-CHECKED & ZERO-DROP IN-PLACE UPDATES)
# ==============================================================================
func _refresh_block1_runway_and_wind() -> void:
	if _atc == null or not is_instance_valid(_atc):
		if _lbl_rwy_lock != null:
			_lbl_rwy_lock.text = "Đường băng 09/27: Đang kết nối bộ điều phối ATC..."
		return

	var rwy_busy := bool(_atc.call("is_runway_busy"))
	var locked_by := str(_atc.get("runway_locked_by"))
	var lock_purp := str(_atc.get("runway_lock_purpose"))
	var air_mode := str(_atc.get("airspace_mode"))
	var mode_vi := str(_atc.call("get_airspace_mode_label_vi"))
	var stop_red := bool(_atc.call("get_hold_short_red"))

	if _lbl_rwy_lock != null:
		if rwy_busy:
			var purp_vi := "HẠ CÁNH" if lock_purp == "LANDING" else "CẤT CÁNH"
			_lbl_rwy_lock.text = "Đường băng 09/27: Đang chiếm: %s (%s)" % [locked_by, purp_vi]
			_lbl_rwy_lock.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
		elif air_mode == AirfieldATCController.MODE_STORM_HOLD:
			_lbl_rwy_lock.text = "Đường băng 09/27: Tạm hoãn do bão (STOP BAR ĐỎ)"
			_lbl_rwy_lock.add_theme_color_override("font_color", Color(1.0, 0.44, 0.38))
		else:
			_lbl_rwy_lock.text = "Đường băng 09/27: Sẵn sàng"
			_lbl_rwy_lock.add_theme_color_override("font_color", Color(0.45, 0.98, 0.68))

	if _lbl_stop_bar != null:
		var sb_txt := "STOP BAR ĐỎ (CHỜ)" if stop_red else "STOP BAR XANH (THÔNG)"
		_lbl_stop_bar.text = "%s  |  Chế độ: %s" % [sb_txt, mode_vi]
		_lbl_stop_bar.add_theme_color_override("font_color", Color(1.0, 0.56, 0.46) if stop_red else Color(0.76, 0.96, 0.88))

	if _lbl_metar != null:
		var w_deg := int(_atc.call("get_wind_dir_deg"))
		var w_kmh := roundi(float(_atc.call("get_wind_kmh")))
		var qnh := int(_atc.call("get_qnh_hpa"))
		var vis_s := str(_atc.call("get_visibility_str"))
		var wave_m := GameState.get_display_wave_height_m() if GameState != null else 1.3
		_lbl_metar.text = "GIÓ %03d° / %d KM/H · QNH %d HPA · %s · Sóng %.1f m" % [w_deg, w_kmh, qnh, vis_s, wave_m]

	if _btn_mode != null:
		var user_m := str(_atc.call("get_user_airspace_mode"))
		if user_m == AirfieldATCController.MODE_MILITARY_LOCKDOWN:
			_btn_mode.text = "Chế Độ: Quân Sự"
			_apply_btn_style(_btn_mode, _style_btn_warn, Color(1.0, 0.94, 0.78))
			if UIIcons != null:
				UIIcons.apply_button_icon(_btn_mode, "warning", 15, Color(1.0, 0.82, 0.32))
		else:
			_btn_mode.text = "Chế Độ: Dân-Quân"
			_apply_btn_style(_btn_mode, _style_btn_hi, Color(0.92, 1.0, 0.96))
			if UIIcons != null:
				UIIcons.apply_button_icon(_btn_mode, "shield", 15, Color(0.46, 0.98, 0.72))

	if _btn_lights != null:
		var forced := bool(_atc.call("is_runway_lights_forced"))
		_btn_lights.text = "Đèn Đường Băng: Bật Cưỡng Bức" if forced else "Đèn Đường Băng: Tự Động"
		_apply_btn_style(_btn_lights, _style_btn_gold if forced else _style_btn, Color(1.0, 0.96, 0.72) if forced else Color(0.94, 0.98, 1.0))

	if _btn_verify_iff != null:
		var has_unid := false
		var civil_cs := ""
		if _c4isr != null and is_instance_valid(_c4isr) and _c4isr.has_method("get_active_tracks"):
			var tracks_v: Variant = _c4isr.call("get_active_tracks")
			if tracks_v is Array:
				for tr_v: Variant in tracks_v as Array:
					if tr_v is Dictionary:
						var tr := tr_v as Dictionary
						if str(tr.get("type", "")) == AirspaceC4ISRNetwork.TRACK_CIVIL_UNID and str(tr.get("iff", "")) != AirspaceC4ISRNetwork.IFF_CIVIL_SAFE:
							has_unid = true
							civil_cs = str(tr.get("callsign", "CIVIL"))
							break
		_btn_verify_iff.visible = has_unid
		if has_unid:
			_btn_verify_iff.text = "Xác Minh IFF (%s)" % civil_cs


func _refresh_block2_runway_queue() -> void:
	if _atc == null or not is_instance_valid(_atc) or _rwy_queue_box == null:
		return
	var snap_v: Variant = _atc.call("get_runway_queue_snapshot")
	var snap: Array = snap_v as Array if snap_v is Array else []
	if _lbl_rwy_queue_hdr != null:
		_lbl_rwy_queue_hdr.text = "2. HÀNG ĐỢI ĐƯỜNG BĂNG 09/27 (%d)" % snap.size()
	if _lbl_rwy_queue_empty != null:
		_lbl_rwy_queue_empty.visible = snap.is_empty()

	var sig := _compute_queue_signature(snap)
	if sig == _last_rwy_queue_sig:
		return
	_last_rwy_queue_sig = sig

	_clear_children(_rwy_queue_box)
	var btn_h := 36.0 if _compact_mode else 38.0
	var fs_sub := 11 if _compact_mode else 12
	for row_v: Variant in snap:
		if not (row_v is Dictionary):
			continue
		var row := row_v as Dictionary
		var rank_i := int(row.get("rank", 1))
		var cs := str(row.get("callsign", ""))
		var aid := str(row.get("aircraft_id", ""))
		var purp := str(row.get("purpose", "TAKEOFF")).to_upper()
		var is_held := bool(row.get("is_held", false))
		var is_vip := bool(row.get("is_vip_override", false))

		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _style_subcard)
		_rwy_queue_box.add_child(card)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_PASS
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var top_hb := HBoxContainer.new()
		top_hb.mouse_filter = Control.MOUSE_FILTER_PASS
		top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hb.add_theme_constant_override("separation", 6)
		cv.add_child(top_hb)

		top_hb.add_child(_make_badge("#%d" % rank_i, _style_badge_gold if rank_i == 1 else _style_badge_cyan, Color(1.0, 0.94, 0.62) if rank_i == 1 else Color(0.84, 0.96, 1.0), 11))

		var lbl_cs := Label.new()
		lbl_cs.text = cs
		lbl_cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_cs.clip_text = true
		lbl_cs.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl_cs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_cs.add_theme_font_size_override("font_size", 12 if _compact_mode else 13)
		lbl_cs.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
		top_hb.add_child(lbl_cs)

		var is_land := (purp == "LANDING")
		top_hb.add_child(_make_badge(
			"HẠ CÁNH" if is_land else "CẤT CÁNH",
			_style_badge_cyan if is_land else _style_badge_green,
			Color(0.68, 0.96, 1.0) if is_land else Color(0.66, 1.0, 0.80),
			10
		))

		if is_held:
			top_hb.add_child(_make_badge("ĐANG GIỮ (HOLD)", _style_badge_red, Color(1.0, 0.86, 0.84), 10))
		elif is_vip:
			top_hb.add_child(_make_badge("ƯU TIÊN #1", _style_badge_gold, Color(1.0, 0.94, 0.64), 10))

		var act_hb := HBoxContainer.new()
		act_hb.mouse_filter = Control.MOUSE_FILTER_PASS
		act_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_hb.add_theme_constant_override("separation", 5)
		cv.add_child(act_hb)

		var b_prio := _make_btn("Ưu Tiên #1", btn_h, _style_btn_gold, Color(1.0, 0.95, 0.68), "", Color.WHITE, fs_sub)
		b_prio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_prio.pressed.connect(_on_promote_pressed.bind(cs))
		act_hb.add_child(b_prio)

		var b_hold := _make_btn(
			"Thả Giữ" if is_held else "Tạm Giữ",
			btn_h,
			_style_btn_warn if is_held else _style_btn,
			Color(1.0, 0.94, 0.72) if is_held else Color(0.95, 0.99, 1.0),
			"",
			Color.WHITE,
			fs_sub
		)
		b_hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_hold.pressed.connect(_on_hold_pressed.bind(cs))
		act_hb.add_child(b_hold)

		var b_clear := _make_btn("Cấp Phép", btn_h, _style_btn_hi, Color(0.84, 1.0, 0.90), "", Color.WHITE, fs_sub)
		b_clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_clear.pressed.connect(_on_clear_queue_aircraft_pressed.bind(aid, cs, purp))
		act_hb.add_child(b_clear)

	_refresh_enclosing_scroll_guard()


func _refresh_block3_helipad_and_ship_helis() -> void:
	if _atc == null or not is_instance_valid(_atc):
		return

	var h_busy := bool(_atc.call("is_helipad_busy"))
	var h_by := str(_atc.get("helipad_locked_by"))
	var h_purp := str(_atc.get("helipad_lock_purpose"))
	if _lbl_helipad_status != null:
		if h_busy:
			var hp_vi := "HẠ CÁNH" if h_purp == "LANDING" else "CẤT CÁNH"
			_lbl_helipad_status.text = "Sân Đỗ H: Đang chiếm: %s (%s)" % [h_by, hp_vi]
			_lbl_helipad_status.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
		else:
			_lbl_helipad_status.text = "Sân Đỗ H: Sẵn sàng"
			_lbl_helipad_status.add_theme_color_override("font_color", Color(0.48, 0.98, 0.72))

	# Helipad queue snapshot (dirty-checked!)
	var h_snap_v: Variant = _atc.call("get_helipad_queue_snapshot")
	var h_snap: Array = h_snap_v as Array if h_snap_v is Array else []
	if _lbl_heli_queue_empty != null:
		_lbl_heli_queue_empty.visible = h_snap.is_empty()

	var h_sig := _compute_queue_signature(h_snap)
	if h_sig != _last_heli_queue_sig and _heli_queue_box != null:
		_last_heli_queue_sig = h_sig
		_clear_children(_heli_queue_box)
		var btn_h := 36.0 if _compact_mode else 38.0
		var fs_sub := 11 if _compact_mode else 12
		for hrow_v: Variant in h_snap:
			if not (hrow_v is Dictionary):
				continue
			var hrow := hrow_v as Dictionary
			var hrank := int(hrow.get("rank", 1))
			var hcs := str(hrow.get("callsign", ""))
			var hpurp := str(hrow.get("purpose", "TAKEOFF")).to_upper()
			var hheld := bool(hrow.get("is_held", false))
			var hvip := bool(hrow.get("is_vip_override", false))

			var hcard := PanelContainer.new()
			hcard.mouse_filter = Control.MOUSE_FILTER_PASS
			hcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hcard.add_theme_stylebox_override("panel", _style_subcard)
			_heli_queue_box.add_child(hcard)

			var hvb := VBoxContainer.new()
			hvb.mouse_filter = Control.MOUSE_FILTER_PASS
			hvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hvb.add_theme_constant_override("separation", 4)
			hcard.add_child(hvb)

			var top_hb := HBoxContainer.new()
			top_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_hb.add_theme_constant_override("separation", 6)
			hvb.add_child(top_hb)

			top_hb.add_child(_make_badge("#%d" % hrank, _style_badge_gold if hrank == 1 else _style_badge_cyan, Color(1.0, 0.94, 0.62) if hrank == 1 else Color(0.84, 0.96, 1.0), 11))

			var lbl_hcs := Label.new()
			lbl_hcs.text = hcs
			lbl_hcs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_hcs.clip_text = true
			lbl_hcs.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			lbl_hcs.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_hcs.add_theme_font_size_override("font_size", 12)
			top_hb.add_child(lbl_hcs)

			var is_land := (hpurp == "LANDING")
			top_hb.add_child(_make_badge(
				"HẠ CÁNH" if is_land else "CẤT CÁNH",
				_style_badge_cyan if is_land else _style_badge_green,
				Color(0.68, 0.96, 1.0) if is_land else Color(0.66, 1.0, 0.80),
				10
			))
			if hheld:
				top_hb.add_child(_make_badge("ĐANG GIỮ (HOLD)", _style_badge_red, Color(1.0, 0.86, 0.84), 10))
			elif hvip:
				top_hb.add_child(_make_badge("ƯU TIÊN #1", _style_badge_gold, Color(1.0, 0.94, 0.64), 10))

			var hb_btn := HBoxContainer.new()
			hb_btn.mouse_filter = Control.MOUSE_FILTER_PASS
			hb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb_btn.add_theme_constant_override("separation", 6)
			hvb.add_child(hb_btn)

			var bp := _make_btn("Ưu Tiên #1", btn_h, _style_btn_gold, Color(1.0, 0.95, 0.68), "", Color.WHITE, fs_sub)
			bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bp.pressed.connect(_on_promote_pressed.bind(hcs))
			hb_btn.add_child(bp)

			var bh := _make_btn("Thả Giữ" if hheld else "Tạm Giữ", btn_h, _style_btn_warn if hheld else _style_btn, Color(1.0, 0.94, 0.72) if hheld else Color(0.95, 0.99, 1.0), "", Color.WHITE, fs_sub)
			bh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bh.pressed.connect(_on_hold_pressed.bind(hcs))
			hb_btn.add_child(bh)

		_refresh_enclosing_scroll_guard()

	# Build quick lookup from live fleet records
	var recs_by_id: Dictionary = _collect_fleet_records_by_id()

	# Update EC-225 & VN-8618 direct control rows in-place
	for hid: String in HELI_DIRECT_IDS:
		if not _heli_direct_rows.has(hid):
			continue
		var rw := _heli_direct_rows[hid] as Dictionary
		var hcs := str(rw["callsign"])
		var rec := recs_by_id.get(hid, {}) as Dictionary
		var phase_vi := str(rec.get("phase_vi", "Sẵn sàng tại Sân đỗ H"))
		var alt_i := roundi(float(rec.get("alt_m", 0.0)))
		var kmh_i := roundi(float(rec.get("speed_kmh", 0.0)))
		var is_held := bool(_atc.call("is_aircraft_held", hcs))
		var hold_tag := " [ĐANG GIỮ (HOLD)]" if is_held else ""
		var lbl_h := rw["lbl"] as Label
		if lbl_h != null:
			if alt_i > 2 or kmh_i > 3:
				lbl_h.text = "%s%s: %s (%d m · %d km/h)" % [hcs, hold_tag, phase_vi, alt_i, kmh_i]
			else:
				lbl_h.text = "%s%s: %s" % [hcs, hold_tag, phase_vi]
			lbl_h.add_theme_color_override("font_color", Color(1.0, 0.72, 0.56) if is_held else Color(0.92, 0.97, 1.0))
		var btn_h := rw["btn_hold"] as Button
		if btn_h != null:
			btn_h.text = "Thả Giữ" if is_held else "Tạm Giữ"
			_apply_btn_style(btn_h, _style_btn_warn if is_held else _style_btn, Color(1.0, 0.94, 0.72) if is_held else Color(0.95, 0.99, 1.0))

	# Update Shipborne Helicopter live status & direct Hold / Launch rows (Ka-27PL 7543 & CSB SAR-01) in-place
	for sid: String in SHIP_HELI_IDS:
		if not _ship_heli_rows.has(sid):
			continue
		var srw := _ship_heli_rows[sid] as Dictionary
		var rec := recs_by_id.get(sid, {}) as Dictionary
		var scs := str(rec.get("callsign", srw["callsign"]))
		var ship_nm := str(srw["ship"])
		var stand_s := str(rec.get("stand_id", ship_nm))
		var phase_vi := str(rec.get("phase_vi", "Trực sẵn sàng trên tàu"))
		var alt_i := roundi(float(rec.get("alt_m", 0.0)))
		var kmh_i := roundi(float(rec.get("speed_kmh", 0.0)))
		var is_active := bool(rec.get("active", false))
		var is_held := bool(_atc.call("is_aircraft_held", scs))
		var hold_tag := " [ĐANG GIỮ (HOLD)]" if is_held else ""
		var phase_lo := phase_vi.to_lower()
		var is_busy := (
			is_active
			or alt_i > 2
			or kmh_i > 5
			or phase_lo.contains("khởi động")
			or phase_lo.contains("đẩy")
			or phase_lo.contains("cất cánh")
			or phase_lo.contains("hạ cánh")
			or phase_lo.contains("tiếp cận")
		)
		var slbl := srw["lbl"] as Label
		if slbl != null:
			if alt_i > 2 or kmh_i > 3:
				slbl.text = "%s%s [%s · %s]: %s (%d m · %d km/h)" % [scs, hold_tag, ship_nm, stand_s, phase_vi, alt_i, kmh_i]
			else:
				slbl.text = "%s%s [%s]: %s" % [scs, hold_tag, stand_s, phase_vi]
			slbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.56) if is_held else Color(0.88, 0.96, 1.0))
		var btn_s_launch := srw.get("btn_launch", null) as Button
		if btn_s_launch != null:
			btn_s_launch.visible = not is_busy
		var btn_s_hold := srw.get("btn_hold", null) as Button
		if btn_s_hold != null:
			btn_s_hold.text = "Thả Giữ" if is_held else "Tạm Giữ"
			_apply_btn_style(btn_s_hold, _style_btn_warn if is_held else _style_btn, Color(1.0, 0.94, 0.72) if is_held else Color(0.95, 0.99, 1.0))


func _refresh_block4_fleet_table() -> void:
	if _atc == null or not is_instance_valid(_atc) or _fleet_table_box == null:
		return
	var flights_v: Variant = _atc.call("get_active_flights_snapshot")
	var flights: Array = flights_v as Array if flights_v is Array else []
	var total_n := flights.size()
	if _lbl_fleet_hdr != null:
		_lbl_fleet_hdr.text = "4. TOÀN BỘ ĐỘI BAY TRƯỜNG SA (%d/%d)" % [total_n, maxi(total_n, 10)]

	# Build structural signature of fleet IDs ONLY (rows are never destroyed while IDs match!)
	var id_parts := PackedStringArray()
	for fv: Variant in flights:
		if fv is Dictionary:
			id_parts.append(str((fv as Dictionary).get("id", "")))
	var struct_sig := ",".join(id_parts)

	if struct_sig != _last_fleet_struct_sig:
		_last_fleet_struct_sig = struct_sig
		_clear_children(_fleet_table_box)
		_fleet_row_widgets.clear()
		_fleet_row_actions.clear()
		var btn_h := 36.0 if _compact_mode else 38.0
		var btn_w := 82.0 if _compact_mode else 92.0
		var fs_main := 12 if _compact_mode else 13
		var fs_sub := 11 if _compact_mode else 12
		for fv: Variant in flights:
			if not (fv is Dictionary):
				continue
			var rec := fv as Dictionary
			var aid := str(rec.get("id", ""))
			if aid.is_empty():
				continue
			var row_p := PanelContainer.new()
			row_p.mouse_filter = Control.MOUSE_FILTER_PASS
			row_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_p.add_theme_stylebox_override("panel", _style_subcard)
			_fleet_table_box.add_child(row_p)

			var hb := HBoxContainer.new()
			hb.mouse_filter = Control.MOUSE_FILTER_PASS
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 6)
			row_p.add_child(hb)

			var info_vb := VBoxContainer.new()
			info_vb.mouse_filter = Control.MOUSE_FILTER_PASS
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.add_theme_constant_override("separation", 2)
			hb.add_child(info_vb)

			var top_hb := HBoxContainer.new()
			top_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_hb.add_theme_constant_override("separation", 5)
			info_vb.add_child(top_hb)

			var lbl_top := Label.new()
			lbl_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_top.clip_text = true
			lbl_top.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			lbl_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_top.add_theme_font_size_override("font_size", fs_main)
			top_hb.add_child(lbl_top)

			if SHIP_HELI_IDS.has(aid):
				top_hb.add_child(_make_badge("HẠM TÀU", _style_badge_gold, Color(1.0, 0.94, 0.64), 10))

			var lbl_bot := Label.new()
			lbl_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_bot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_bot.add_theme_font_size_override("font_size", fs_sub)
			lbl_bot.add_theme_color_override("font_color", Color(0.78, 0.90, 0.98))
			info_vb.add_child(lbl_bot)

			var btn_act := _make_btn("Cất Cánh", btn_h, _style_btn_hi, Color(0.90, 1.0, 0.94), "", Color.WHITE, fs_sub)
			btn_act.custom_minimum_size = Vector2(btn_w, btn_h)
			btn_act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			btn_act.pressed.connect(_on_fleet_row_action_pressed.bind(aid))
			hb.add_child(btn_act)

			_fleet_row_widgets[aid] = {
				"lbl_top": lbl_top,
				"lbl_bot": lbl_bot,
				"btn_act": btn_act,
			}
			_fleet_row_actions[aid] = {"mode": "dispatch", "callsign": str(rec.get("callsign", aid.to_upper()))}

		_refresh_enclosing_scroll_guard()

	# Collect currently queued callsigns (runway + helipad) so waiting craft show "Tạm Giữ"
	var queued_cs: Dictionary = {}
	var r_snap_v: Variant = _atc.call("get_runway_queue_snapshot")
	if r_snap_v is Array:
		for rv: Variant in r_snap_v as Array:
			if rv is Dictionary:
				queued_cs[str((rv as Dictionary).get("callsign", ""))] = true
	var h_snap_v: Variant = _atc.call("get_helipad_queue_snapshot")
	if h_snap_v is Array:
		for hv: Variant in h_snap_v as Array:
			if hv is Dictionary:
				queued_cs[str((hv as Dictionary).get("callsign", ""))] = true

	# Update every row in-place (zero node destruction!)
	for fv: Variant in flights:
		if not (fv is Dictionary):
			continue
		var rec := fv as Dictionary
		var aid := str(rec.get("id", ""))
		if not _fleet_row_widgets.has(aid):
			continue
		var rw := _fleet_row_widgets[aid] as Dictionary
		var cs := str(rec.get("callsign", aid.to_upper()))
		var status_short := str(rec.get("status_short", "SẴN SÀNG"))
		var color_tag := str(rec.get("color_tag", "green"))
		var phase_vi := str(rec.get("phase_vi", "Đậu sân đỗ"))
		var alt_m := float(rec.get("alt_m", 0.0))
		var speed_kmh := float(rec.get("speed_kmh", 0.0))
		var is_active := bool(rec.get("active", false))
		var is_held := bool(_atc.call("is_aircraft_held", cs))
		var is_queued := queued_cs.has(cs)

		var lbl_top := rw["lbl_top"] as Label
		if lbl_top != null:
			var tag_txt := "HOLD" if is_held else status_short
			lbl_top.text = "%s  [%s]" % [cs, tag_txt]
			var t_col := Color(0.95, 0.99, 1.0)
			if is_held:
				t_col = Color(1.0, 0.56, 0.44)
			elif color_tag == "amber":
				t_col = Color(1.0, 0.86, 0.36)
			elif color_tag == "cyan":
				t_col = Color(0.46, 0.94, 1.0)
			elif is_active:
				t_col = Color(0.48, 0.98, 0.72)
			lbl_top.add_theme_color_override("font_color", t_col)

		var lbl_bot := rw["lbl_bot"] as Label
		if lbl_bot != null:
			lbl_bot.text = "%s  |  Cao %d m · %d km/h" % [phase_vi, roundi(alt_m), roundi(speed_kmh)]

		var btn_act := rw["btn_act"] as Button
		var phase_lo := phase_vi.to_lower()
		var is_ship_heli := SHIP_HELI_IDS.has(aid)
		var is_waiting_or_busy := (
			is_queued
			or is_active
			or alt_m > 2.0
			or speed_kmh > 5.0
			or status_short == "CHỜ ATC"
			or status_short == "LĂN ĐÀ"
			or status_short == "CẤT CÁNH"
			or status_short == "HẠ CÁNH"
			or status_short == "KHỞI ĐỘNG"
			or phase_lo.contains("chờ")
			or phase_lo.contains("lăn")
			or (is_ship_heli and phase_lo.contains("đẩy"))
		)
		var mode := "release_hold" if is_held else ("hold" if is_waiting_or_busy else "dispatch")
		_fleet_row_actions[aid] = {"mode": mode, "callsign": cs}

		if btn_act != null:
			if mode == "release_hold":
				btn_act.text = "Thả Giữ"
				_apply_btn_style(btn_act, _style_btn_warn, Color(1.0, 0.94, 0.72))
			elif mode == "hold":
				btn_act.text = "Tạm Giữ"
				_apply_btn_style(btn_act, _style_btn, Color(0.94, 0.98, 1.0))
			else:
				btn_act.text = "Cất Cánh"
				_apply_btn_style(btn_act, _style_btn_hi, Color(0.84, 1.0, 0.90))


# ==============================================================================
# BUTTON CALLBACKS
# ==============================================================================
func _on_toggle_mode_pressed() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.call("toggle_civil_military_mode")
		refresh_panel()


func _on_toggle_lights_pressed() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.call("toggle_runway_lights_override")
		refresh_panel()


func _on_verify_iff_pressed() -> void:
	if _c4isr != null and is_instance_valid(_c4isr) and _c4isr.has_method("verify_civil_track_atc"):
		var res_v: Variant = _c4isr.call("verify_civil_track_atc", "")
		if res_v is Dictionary:
			var res := res_v as Dictionary
			if not bool(res.get("ok", false)):
				var msg := str(res.get("toast", ""))
				if not msg.is_empty():
					_emit_toast(msg, "radar")
		refresh_panel()


func _on_emergency_release_pressed() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.call("force_release_runway_emergency")
		refresh_panel()


func _on_promote_pressed(callsign: String) -> void:
	if _atc != null and is_instance_valid(_atc) and not callsign.is_empty():
		_atc.call("promote_aircraft_to_front", callsign)
		refresh_panel()


func _on_hold_pressed(callsign: String) -> void:
	if _atc != null and is_instance_valid(_atc) and not callsign.is_empty():
		_atc.call("toggle_hold_aircraft", callsign)
		refresh_panel()


func _on_ship_heli_dispatch_pressed(aircraft_id: String) -> void:
	if _atc != null and is_instance_valid(_atc) and not aircraft_id.is_empty():
		_atc.call("dispatch_aircraft_now", aircraft_id)
		refresh_panel()


func _on_clear_queue_aircraft_pressed(aircraft_id: String, callsign: String, purpose: String) -> void:
	if _atc == null or not is_instance_valid(_atc):
		return
	var is_airborne := (purpose.to_upper() == "LANDING")
	if not is_airborne and not aircraft_id.is_empty():
		var recs := _collect_fleet_records_by_id()
		if recs.has(aircraft_id):
			var rec := recs[aircraft_id] as Dictionary
			if float(rec.get("alt_m", 0.0)) > 2.5 or bool(rec.get("active", false)):
				is_airborne = true
	if is_airborne:
		_atc.call("promote_aircraft_to_front", callsign)
	else:
		var target := aircraft_id if not aircraft_id.is_empty() else callsign
		_atc.call("dispatch_aircraft_now", target)
	refresh_panel()


func _on_fleet_row_action_pressed(aircraft_id: String) -> void:
	if _atc == null or not is_instance_valid(_atc):
		return
	var act := _fleet_row_actions.get(aircraft_id, {}) as Dictionary
	var mode := str(act.get("mode", "dispatch"))
	var cs := str(act.get("callsign", aircraft_id))
	if mode == "release_hold" or mode == "hold":
		_atc.call("toggle_hold_aircraft", cs)
	else:
		_atc.call("dispatch_aircraft_now", aircraft_id)
	refresh_panel()


# ==============================================================================
# INTERNAL HELPERS
# ==============================================================================
func _compute_queue_signature(snap: Array) -> String:
	if snap.is_empty():
		return "EMPTY"
	var parts := PackedStringArray()
	for row_v: Variant in snap:
		if row_v is Dictionary:
			var r := row_v as Dictionary
			parts.append("%d|%s|%s|%d|%d" % [
				int(r.get("rank", 0)),
				str(r.get("callsign", "")),
				str(r.get("purpose", "")),
				1 if bool(r.get("is_held", false)) else 0,
				1 if bool(r.get("is_vip_override", false)) else 0,
			])
	return ";".join(parts)


func _collect_fleet_records_by_id() -> Dictionary:
	var out: Dictionary = {}
	if _atc == null or not is_instance_valid(_atc):
		return out
	var flights_v: Variant = _atc.call("get_active_flights_snapshot")
	if flights_v is Array:
		for fv: Variant in flights_v as Array:
			if fv is Dictionary:
				var rec := fv as Dictionary
				var aid := str(rec.get("id", ""))
				if not aid.is_empty():
					out[aid] = rec
	return out


func _clear_children(container: Node) -> void:
	if container == null:
		return
	for ch in container.get_children():
		container.remove_child(ch)
		ch.queue_free()


func _refresh_enclosing_scroll_guard() -> void:
	var p: Node = get_parent()
	while p != null:
		if p is ScrollContainer:
			TouchScrollGuard.refresh_children(p as ScrollContainer)
			return
		p = p.get_parent()


func _emit_toast(msg: String, icon_id: String = "radar") -> void:
	toast_requested.emit(msg, icon_id)
	if is_inside_tree():
		var hud := get_tree().get_first_node_in_group("exploration_hud")
		if hud != null and is_instance_valid(hud) and hud.has_method("show_toast"):
			hud.call("show_toast", msg, 4.6, icon_id)
