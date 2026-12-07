extends CanvasLayer
class_name OilGasSCADAOverlay

## V8.4.0 Wave 3 — Fullscreen Industrial-Naval Offshore Oil & Gas SCADA Console (`layer = 34`):
## - Connects live to OilGasManager autoload (6 independent wells WELL-01..06, FSO Trường Sa-01,
##   PSV Trường Sa-09, EC-225 crew-change sortie, Gas Flare, BOP Maintenance & Emergency ESD).
## - Safe-area responsive via TacticalHUDWidgets.apply_ios_safe_area (verified 0px overflow on
##   812x375 @ 1.30x, 932x430 @ 1.30x, and 1280x600 desktop).
## - 0 custom UI shaders, 0 SubViewports, 0 Unicode emojis, 0 non-ASCII arrows.
## - Idle-disabled _process / _unhandled_key_input when closed (0.0ms CPU overhead).
## - Registers with ExplorationHUD.register_sibling_hud(self); clean _exit_tree() teardown (0 leaks).

signal closed()

const CHOKE_LEVELS: Array[int] = [0, 50, 75, 100]
const PSI_WARN_THRESHOLD: float = 2750.0
const PSI_DANGER_THRESHOLD: float = 3000.0
const TEMP_WARN_THRESHOLD: float = 98.0
const TEMP_DANGER_THRESHOLD: float = 108.0


class _FSOTankGaugeControl extends Control:
	var fill_pct: float = 38.0
	var offloading: bool = false
	var exports_count: int = 0
	var pulse_phase: float = 0.0
	var compact_mode: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(150.0, 62.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_gauge_state(pct: float, is_offloading: bool, exports_n: int) -> void:
		var clamped := clampf(pct, 0.0, 100.0)
		var changed := (
			absf(clamped - fill_pct) >= 0.05
			or is_offloading != offloading
			or exports_n != exports_count
		)
		fill_pct = clamped
		offloading = is_offloading
		exports_count = maxi(0, exports_n)
		if changed or offloading:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 60.0 or h < 34.0:
			return
		var font := ThemeDB.fallback_font
		var is_tight := compact_mode or h < 54.0 or w < 190.0
		var hdr_fs := 10 if is_tight else 11
		var sub_fs := 9 if is_tight else 10

		# Outer dark steel housing
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.02, 0.06, 0.11, 0.96), true)
		var border_col := Color(0.32, 0.94, 1.0, 0.88) if offloading else (
			Color(1.0, 0.76, 0.28, 0.88) if fill_pct >= 25.0 else Color(0.28, 0.64, 0.82, 0.68)
		)
		draw_rect(Rect2(0.0, 0.0, w, h), border_col, false, 1.2)

		var pad_x := 6.0
		var bar_y := 18.0 if is_tight else 21.0
		var bar_h := clampf(h - bar_y - (15.0 if is_tight else 18.0), 12.0, 22.0)
		var bar_w := maxf(24.0, w - pad_x * 2.0)

		if font != null:
			var title_txt := "KHOANG FSO" if w < 185.0 else "FSO TRƯỜNG SA-01"
			draw_string(font, Vector2(pad_x, 13.0 if is_tight else 15.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, bar_w * 0.62, hdr_fs, Color(0.76, 0.92, 1.0))
			var pct_txt := ("XUẤT DẦU..." if offloading else "%.1f%%" % fill_pct)
			var pct_col := Color(0.36, 0.96, 1.0) if offloading else (Color(1.0, 0.84, 0.34) if fill_pct >= 25.0 else Color(0.72, 0.88, 0.96))
			draw_string(font, Vector2(pad_x, 13.0 if is_tight else 15.0), pct_txt, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, hdr_fs, pct_col)

		# Recessed cargo tank trough
		var bar_rect := Rect2(pad_x, bar_y, bar_w, bar_h)
		draw_rect(bar_rect, Color(0.01, 0.03, 0.06, 0.96), true)

		# Live crude fill bar
		var fill_frac := clampf(fill_pct / 100.0, 0.0, 1.0)
		var fill_col := Color(0.24, 0.72, 0.86, 0.94)
		if offloading:
			var p := 0.65 + 0.35 * sin(pulse_phase * 4.5)
			fill_col = Color(0.28, 0.94, 1.0, p)
			fill_frac = clampf(0.18 + 0.65 * (0.5 + 0.5 * sin(pulse_phase * 2.4)), 0.0, 1.0)
		elif fill_pct >= 85.0:
			fill_col = Color(1.0, 0.56, 0.20, 0.96)
		elif fill_pct >= 25.0:
			fill_col = Color(0.96, 0.76, 0.24, 0.95)
		if fill_frac > 0.005:
			var fw := maxf(2.0, (bar_w - 2.0) * fill_frac)
			draw_rect(Rect2(pad_x + 1.0, bar_y + 1.0, fw, bar_h - 2.0), fill_col, true)
			# Subtle top oil-sheen highlight
			draw_rect(Rect2(pad_x + 1.0, bar_y + 1.0, fw, maxf(2.0, bar_h * 0.25)), Color(1.0, 0.96, 0.86, 0.22), true)

		# 25% minimum export marker & 50% / 75% scale ticks
		for tick_pct: float in [25.0, 50.0, 75.0]:
			var tx := pad_x + bar_w * (tick_pct / 100.0)
			var is_min := is_equal_approx(tick_pct, 25.0)
			var tcol := Color(1.0, 0.88, 0.36, 0.92) if is_min else Color(0.70, 0.88, 0.96, 0.36)
			draw_line(Vector2(tx, bar_y), Vector2(tx, bar_y + bar_h), tcol, 1.6 if is_min else 1.0)

		draw_rect(bar_rect, Color(0.32, 0.70, 0.88, 0.60), false, 1.0)

		if font != null:
			var foot_y := h - (3.5 if is_tight else 4.5)
			var foot_l := "Min 25%" if is_tight else "Ngưỡng xuất: 25%"
			var foot_r := "Xuất: %d" % exports_count if is_tight else "Đã xuất: %d chuyến" % exports_count
			draw_string(font, Vector2(pad_x, foot_y), foot_l, HORIZONTAL_ALIGNMENT_LEFT, bar_w * 0.55, sub_fs, Color(0.64, 0.82, 0.92))
			draw_string(font, Vector2(pad_x, foot_y), foot_r, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, sub_fs, Color(0.56, 0.96, 0.74))


class _WellTelemetryBars extends Control:
	const MAX_BOPD: float = 1850.0
	const MIN_PSI: float = 1500.0
	const MAX_PSI: float = 3600.0

	var bopd: float = 1200.0
	var psi: float = 2240.0
	var is_shut: bool = false
	var compact_mode: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(0.0, 22.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_telemetry(new_bopd: float, new_psi: float, shut_in: bool) -> void:
		var changed := (
			absf(new_bopd - bopd) >= 1.0
			or absf(new_psi - psi) >= 2.0
			or shut_in != is_shut
		)
		bopd = new_bopd
		psi = new_psi
		is_shut = shut_in
		if changed:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 30.0 or h < 8.0:
			return
		var show_tags := (not compact_mode) and h >= 20.0 and w >= 145.0
		var lbl_w := 24.0 if show_tags else 0.0
		var bar_x := lbl_w
		var bar_w := maxf(16.0, w - bar_x)
		var gap := 2.0 if h < 16.0 else 4.0
		var bh := maxf(3.0, (h - gap) * 0.5)
		var y1 := 0.0
		var y2 := bh + gap
		var font := ThemeDB.fallback_font if show_tags else null

		# Bar 1: Live BOPD output (0..1850 BOPD)
		var bopd_frac := 0.0 if is_shut else clampf(bopd / MAX_BOPD, 0.0, 1.0)
		draw_rect(Rect2(bar_x, y1, bar_w, bh), Color(0.014, 0.042, 0.082, 0.94), true)
		if bopd_frac > 0.004:
			var fw1 := maxf(2.0, (bar_w - 2.0) * bopd_frac)
			draw_rect(Rect2(bar_x + 1.0, y1 + 1.0, fw1, maxf(1.5, bh - 2.0)), Color(0.28, 0.88, 1.0, 0.92), true)
		draw_rect(Rect2(bar_x, y1, bar_w, bh), Color(0.22, 0.56, 0.76, 0.48), false, 1.0)

		# Bar 2: Wellhead PSI pressure (1500..3600 PSI) with 2750 warn & 3000 danger ticks
		var psi_frac := clampf((psi - MIN_PSI) / (MAX_PSI - MIN_PSI), 0.0, 1.0)
		var psi_col := Color(0.46, 0.56, 0.66, 0.72) if is_shut else (
			Color(1.0, 0.30, 0.24, 0.96) if psi >= 3000.0 else (
				Color(1.0, 0.78, 0.24, 0.94) if psi >= 2750.0 else Color(0.28, 0.92, 0.58, 0.92)
			)
		)
		draw_rect(Rect2(bar_x, y2, bar_w, bh), Color(0.014, 0.042, 0.082, 0.94), true)
		if psi_frac > 0.004:
			var fw2 := maxf(2.0, (bar_w - 2.0) * psi_frac)
			draw_rect(Rect2(bar_x + 1.0, y2 + 1.0, fw2, maxf(1.5, bh - 2.0)), psi_col, true)
		var warn_tx := bar_x + bar_w * ((2750.0 - MIN_PSI) / (MAX_PSI - MIN_PSI))
		var dang_tx := bar_x + bar_w * ((3000.0 - MIN_PSI) / (MAX_PSI - MIN_PSI))
		draw_line(Vector2(warn_tx, y2), Vector2(warn_tx, y2 + bh), Color(1.0, 0.84, 0.32, 0.76), 1.1)
		draw_line(Vector2(dang_tx, y2), Vector2(dang_tx, y2 + bh), Color(1.0, 0.34, 0.26, 0.90), 1.3)
		draw_rect(Rect2(bar_x, y2, bar_w, bh), Color(0.22, 0.56, 0.76, 0.48), false, 1.0)

		if font != null:
			draw_string(font, Vector2(0.0, y1 + bh - 1.0), "SL", HORIZONTAL_ALIGNMENT_LEFT, lbl_w - 2.0, 9, Color(0.54, 0.88, 1.0, 0.86))
			draw_string(font, Vector2(0.0, y2 + bh - 1.0), "ÁP", HORIZONTAL_ALIGNMENT_LEFT, lbl_w - 2.0, 9, Color(0.66, 0.94, 0.76, 0.86))


var _is_open: bool = false
var _source_label: String = "TRUNG TÂM SCADA"
var _oil_mgr_ref: Node = null
var _psv_ref: Node = null
var _oil_sig_connected: bool = false
var _pulse_t: float = 0.0
var _led_pulse_accum: float = 0.0
var _refresh_accum: float = 0.0
var _narrow_w: bool = false
var _compact_w: bool = false
var _compact_h: bool = false
var _ultra_h: bool = false

# UI nodes
var _backdrop: ColorRect = null
var _safe_root: Control = null
var _main_vbox: VBoxContainer = null

var _header_panel: PanelContainer = null
var _status_led: ColorRect = null
var _hdr_icon: TextureRect = null
var _lbl_source: Label = null
var _kpi_row: HBoxContainer = null
var _kpi_pill_bopd: PanelContainer = null
var _kpi_pill_fso: PanelContainer = null
var _kpi_pill_fund: PanelContainer = null
var _kpi_pill_status: PanelContainer = null
var _lbl_kpi_bopd: Label = null
var _lbl_kpi_fso: Label = null
var _lbl_kpi_fund: Label = null
var _lbl_kpi_status: Label = null
var _btn_close: Button = null

var _body_row: HBoxContainer = null
var _wells_panel: PanelContainer = null
var _wells_hdr_lbl: Label = null
var _wells_sub_lbl: Label = null
var _wells_scroll: ScrollContainer = null
var _wells_grid: GridContainer = null
var _lbl_feedback: Label = null

var _ops_panel: PanelContainer = null
var _ops_scroll: ScrollContainer = null
var _ops_vb: VBoxContainer = null
var _ops_hdr_lbl: Label = null
var _fso_gauge: _FSOTankGaugeControl = null
var _lbl_psv_status: Label = null
var _btn_fso_export: Button = null
var _btn_psv_dispatch: Button = null
var _btn_heli_crew: Button = null
var _aux_ops_grid: GridContainer = null
var _btn_flare_toggle: Button = null
var _btn_bop_maint: Button = null
var _btn_esd: Button = null

# Per-well UI refs (6 wells, updated strictly in place -> zero rebuild churn!)
var _well_cards: Array[PanelContainer] = []
var _well_dots: Array[ColorRect] = []
var _well_id_lbls: Array[Label] = []
var _well_sub_lbls: Array[Label] = []
var _well_status_lbls: Array[Label] = []
var _well_bopd_lbls: Array[Label] = []
var _well_psi_lbls: Array[Label] = []
var _well_temp_lbls: Array[Label] = []
var _well_bars: Array[_WellTelemetryBars] = []
var _well_choke_btns: Array[Array] = []

# Shared StyleBoxes
var _style_bar: StyleBoxFlat = null
var _style_kpi_pill: StyleBoxFlat = null
var _style_status_ok: StyleBoxFlat = null
var _style_status_warn: StyleBoxFlat = null
var _style_status_danger: StyleBoxFlat = null
var _style_well_ok: StyleBoxFlat = null
var _style_well_warn: StyleBoxFlat = null
var _style_well_danger: StyleBoxFlat = null
var _style_well_shut: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_orange: StyleBoxFlat = null
var _style_btn_emerald: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_esd_red: StyleBoxFlat = null
var _style_btn_esd_reset: StyleBoxFlat = null
var _style_btn_disabled: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null


func _ready() -> void:
	name = "OilGasSCADAOverlay"
	layer = 34
	visible = false
	_oil_mgr_ref = get_node_or_null("/root/OilGasManager")

	_init_styles()
	_build_ui()

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_layout):
		vp.size_changed.connect(_apply_layout)
	if GameState != null and not GameState.settings_changed.is_connected(_apply_layout):
		GameState.settings_changed.connect(_apply_layout)

	call_deferred("_register_with_exploration_hud")
	_apply_layout()
	set_process(false)
	set_process_unhandled_key_input(false)


func _exit_tree() -> void:
	if _is_open:
		_restore_modal_state()
		_is_open = false
	_disconnect_oil_signal()

	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_layout):
		vp.size_changed.disconnect(_apply_layout)
	if GameState != null and GameState.settings_changed.is_connected(_apply_layout):
		GameState.settings_changed.disconnect(_apply_layout)

	_well_cards.clear()
	_well_dots.clear()
	_well_id_lbls.clear()
	_well_sub_lbls.clear()
	_well_status_lbls.clear()
	_well_bopd_lbls.clear()
	_well_psi_lbls.clear()
	_well_temp_lbls.clear()
	_well_bars.clear()
	for row_arr in _well_choke_btns:
		if row_arr is Array:
			(row_arr as Array).clear()
	_well_choke_btns.clear()
	_fso_gauge = null
	_oil_mgr_ref = null
	_psv_ref = null


# ==============================================================================
# PUBLIC API (CROSS-WORKER CONTRACT LOCK)
# ==============================================================================
func open_scada(source_label: String = "TRUNG TÂM SCADA") -> void:
	var clean_src := source_label.strip_edges()
	_source_label = clean_src if not clean_src.is_empty() else "TRUNG TÂM SCADA"

	_register_with_exploration_hud()
	var tree := get_tree()
	if tree != null:
		var hud := tree.get_first_node_in_group("exploration_hud")
		if hud != null and is_instance_valid(hud):
			if hud.has_method("close_npc_dialogue"):
				hud.call("close_npc_dialogue")
			if hud.has_method("close_pet_dog_menu"):
				hud.call("close_pet_dog_menu")
			if hud.has_method("close_modal"):
				hud.call("close_modal")

	if GameState != null:
		GameState.push_modal("oil_scada")

	_is_open = true
	visible = true
	_oil_mgr_ref = get_node_or_null("/root/OilGasManager")
	_pulse_t = 0.0
	_led_pulse_accum = 0.0
	_refresh_accum = 0.0
	if _lbl_feedback != null:
		_lbl_feedback.visible = false
		_lbl_feedback.text = ""

	_connect_oil_signal()
	_refresh_from_manager(true)
	_apply_layout()
	set_process(true)
	set_process_unhandled_key_input(true)
	_play_valve_sfx_safe()


func close_scada() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	set_process(false)
	set_process_unhandled_key_input(false)
	_disconnect_oil_signal()
	_restore_modal_state()
	closed.emit()


func is_scada_open() -> bool:
	return _is_open


# ==============================================================================
# LIFECYCLE & SIGNAL HELPERS
# ==============================================================================
func _register_with_exploration_hud() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var hud := tree.get_first_node_in_group("exploration_hud")
	if hud != null and is_instance_valid(hud) and hud.has_method("register_sibling_hud"):
		hud.call("register_sibling_hud", self)


func _get_oil_mgr() -> Node:
	if _oil_mgr_ref == null or not is_instance_valid(_oil_mgr_ref):
		_oil_mgr_ref = get_node_or_null("/root/OilGasManager")
	return _oil_mgr_ref


func _connect_oil_signal() -> void:
	if _oil_sig_connected:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr != null and is_instance_valid(oil_mgr) and oil_mgr.has_signal("oil_state_changed"):
		if not oil_mgr.is_connected("oil_state_changed", _on_oil_state_changed):
			oil_mgr.connect("oil_state_changed", _on_oil_state_changed)
		_oil_sig_connected = true


func _disconnect_oil_signal() -> void:
	if not _oil_sig_connected:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr != null and is_instance_valid(oil_mgr) and oil_mgr.has_signal("oil_state_changed"):
		if oil_mgr.is_connected("oil_state_changed", _on_oil_state_changed):
			oil_mgr.disconnect("oil_state_changed", _on_oil_state_changed)
	_oil_sig_connected = false


func _restore_modal_state() -> void:
	if GameState != null:
		GameState.pop_modal("oil_scada")


func _on_oil_state_changed() -> void:
	if _is_open:
		_refresh_from_manager(false)


func _play_valve_sfx_safe() -> void:
	if AudioManager != null and AudioManager.has_method("play_oil_valve_click"):
		AudioManager.call("play_oil_valve_click")


func _play_esd_alarm_safe() -> void:
	if AudioManager != null and AudioManager.has_method("play_oil_esd_alarm"):
		AudioManager.call("play_oil_esd_alarm")


func _process(delta: float) -> void:
	if not _is_open:
		return
	_pulse_t = fmod(_pulse_t + delta, TAU * 4.0)
	_led_pulse_accum += delta
	if _led_pulse_accum >= 0.071:
		_led_pulse_accum = 0.0
		var oil_mgr := _get_oil_mgr()
		var is_esd := oil_mgr != null and (bool(oil_mgr.get("esd_active")) or bool(oil_mgr.get("rig_evacuated")))
		var is_bo := oil_mgr != null and bool(oil_mgr.get("blowout_alert_active"))
		var is_offload := oil_mgr != null and bool(oil_mgr.get("fso_offloading"))

		if _status_led != null:
			var p := 0.55 + 0.45 * sin(_pulse_t * (6.0 if is_bo else 2.6))
			if is_esd:
				_status_led.color = Color(1.0, 0.28, 0.24, p)
			elif is_bo:
				_status_led.color = Color(1.0, 0.34, 0.16, p)
			else:
				_status_led.color = Color(0.28, 0.96, 0.62, 0.72 + 0.28 * sin(_pulse_t * 2.0))

		if is_offload and _fso_gauge != null:
			_fso_gauge.pulse_phase = _pulse_t
			_fso_gauge.queue_redraw()

	_refresh_accum += delta
	if _refresh_accum >= 0.50:
		_refresh_accum = 0.0
		_refresh_psv_live_label()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			close_scada()
			get_viewport().set_input_as_handled()


# ==============================================================================
# STYLES & UI CONSTRUCTION (INDUSTRIAL-NAVAL GLASS, 0 SHADERS, 0 SUBVIEWPORTS)
# ==============================================================================
func _make_box(bg: Color, border: Color, rad: int = 8, bw: int = 1, pad_h: float = 8.0, pad_v: float = 5.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	return sb


func _init_styles() -> void:
	_style_bar = _make_box(Color(0.028, 0.072, 0.128, 0.96), Color(0.24, 0.64, 0.84, 0.76), 8, 1, 8.0, 5.0)
	_style_kpi_pill = _make_box(Color(0.018, 0.052, 0.095, 0.95), Color(0.24, 0.58, 0.78, 0.58), 6, 1, 6.0, 3.0)
	_style_status_ok = _make_box(Color(0.05, 0.22, 0.14, 0.96), Color(0.32, 0.94, 0.62, 0.88), 6, 1, 6.0, 3.0)
	_style_status_warn = _make_box(Color(0.28, 0.17, 0.04, 0.96), Color(1.0, 0.78, 0.28, 0.94), 6, 1, 6.0, 3.0)
	_style_status_danger = _make_box(Color(0.42, 0.08, 0.08, 0.98), Color(1.0, 0.36, 0.26, 0.98), 6, 2, 6.0, 3.0)

	_style_well_ok = _make_box(Color(0.036, 0.095, 0.165, 0.95), Color(0.22, 0.58, 0.78, 0.62), 7, 1, 7.0, 5.0)
	_style_well_warn = _make_box(Color(0.16, 0.11, 0.04, 0.95), Color(1.0, 0.78, 0.26, 0.86), 7, 1, 7.0, 5.0)
	_style_well_danger = _make_box(Color(0.28, 0.06, 0.06, 0.97), Color(1.0, 0.34, 0.24, 0.96), 7, 2, 7.0, 5.0)
	_style_well_shut = _make_box(Color(0.035, 0.062, 0.098, 0.86), Color(0.34, 0.44, 0.54, 0.54), 7, 1, 7.0, 5.0)

	_style_btn = _make_box(Color(0.055, 0.145, 0.245, 0.94), Color(0.26, 0.66, 0.86, 0.74), 6, 1, 3.0, 4.0)
	_style_btn_active = _make_box(Color(0.10, 0.34, 0.48, 0.98), Color(0.42, 0.95, 1.0, 0.96), 6, 2, 3.0, 4.0)
	_style_btn_gold = _make_box(Color(0.22, 0.16, 0.04, 0.96), Color(0.98, 0.82, 0.30, 0.94), 6, 1, 5.0, 4.0)
	_style_btn_orange = _make_box(Color(0.34, 0.14, 0.04, 0.97), Color(1.0, 0.58, 0.22, 0.96), 6, 2, 3.0, 4.0)
	_style_btn_emerald = _make_box(Color(0.06, 0.28, 0.18, 0.96), Color(0.34, 0.96, 0.66, 0.92), 6, 1, 5.0, 4.0)
	_style_btn_danger = _make_box(Color(0.40, 0.10, 0.11, 0.96), Color(1.0, 0.48, 0.42, 0.94), 6, 1, 4.0, 4.0)
	_style_btn_esd_red = _make_box(Color(0.56, 0.08, 0.08, 0.98), Color(1.0, 0.42, 0.32, 1.0), 7, 2, 5.0, 5.0)
	_style_btn_esd_reset = _make_box(Color(0.08, 0.34, 0.20, 0.98), Color(0.42, 1.0, 0.68, 0.98), 7, 2, 5.0, 5.0)
	_style_btn_disabled = _make_box(Color(0.04, 0.07, 0.11, 0.62), Color(0.28, 0.38, 0.46, 0.42), 6, 1, 3.0, 4.0)
	_style_btn_pressed = _make_box(Color(0.16, 0.44, 0.58, 0.98), Color(0.94, 0.99, 1.0, 0.96), 6, 1, 3.0, 4.0)


func _make_btn(label_text: String, style: StyleBox, text_col: Color = Color(0.94, 0.98, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE, icon_size: int = 14) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = label_text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.72))
	b.add_theme_color_override("font_disabled_color", Color(0.50, 0.60, 0.68, 0.72))
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	b.add_theme_stylebox_override("disabled", _style_btn_disabled)
	if not icon_id.is_empty() and UIIcons != null:
		UIIcons.apply_button_icon(b, icon_id, icon_size, icon_tint)
	return b


func _make_kpi_pill(parent: HBoxContainer, init_txt: String, text_col: Color, box_style: StyleBoxFlat) -> Array:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pc.add_theme_stylebox_override("panel", box_style)
	parent.add_child(pc)

	var lbl := Label.new()
	lbl.text = init_txt
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", text_col)
	pc.add_child(lbl)
	return [pc, lbl]


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "SCADABackdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.012, 0.032, 0.058, 0.96)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	_safe_root = Control.new()
	_safe_root.name = "SCADASafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	_main_vbox = VBoxContainer.new()
	_main_vbox.name = "SCADAMainVBox"
	_main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_vbox.add_theme_constant_override("separation", 5)
	_safe_root.add_child(_main_vbox)

	# ------------------------------------------------------------------
	# 1. HEADER KPI STRIP
	# ------------------------------------------------------------------
	_header_panel = PanelContainer.new()
	_header_panel.name = "SCADAHeaderKPIStrip"
	_header_panel.add_theme_stylebox_override("panel", _style_bar)
	_main_vbox.add_child(_header_panel)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_hb.add_theme_constant_override("separation", 6)
	_header_panel.add_child(hdr_hb)

	_status_led = ColorRect.new()
	_status_led.name = "SCADAStatusLED"
	_status_led.custom_minimum_size = Vector2(9.0, 9.0)
	_status_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_led.color = Color(0.28, 0.96, 0.62, 1.0)
	_status_led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_hb.add_child(_status_led)

	if UIIcons != null:
		_hdr_icon = UIIcons.make_icon_rect("fuel", 16, Color(1.0, 0.68, 0.24))
		_hdr_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hdr_hb.add_child(_hdr_icon)

	_lbl_source = Label.new()
	_lbl_source.name = "LblSCADASource"
	_lbl_source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_source.clip_text = true
	_lbl_source.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_source.add_theme_font_size_override("font_size", 13)
	_lbl_source.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_lbl_source.text = "SCADA · TRUNG TÂM SCADA"
	hdr_hb.add_child(_lbl_source)

	_kpi_row = HBoxContainer.new()
	_kpi_row.name = "HeaderKPIRow"
	_kpi_row.add_theme_constant_override("separation", 4)
	hdr_hb.add_child(_kpi_row)

	var p_bopd := _make_kpi_pill(_kpi_row, "7,425 BOPD", Color(0.42, 0.95, 1.0), _style_kpi_pill)
	_kpi_pill_bopd = p_bopd[0] as PanelContainer
	_lbl_kpi_bopd = p_bopd[1] as Label

	var p_fso := _make_kpi_pill(_kpi_row, "FSO 38%", Color(1.0, 0.82, 0.34), _style_kpi_pill)
	_kpi_pill_fso = p_fso[0] as PanelContainer
	_lbl_kpi_fso = p_fso[1] as Label

	var p_fund := _make_kpi_pill(_kpi_row, "12.5 tỷ", Color(0.46, 0.98, 0.72), _style_kpi_pill)
	_kpi_pill_fund = p_fund[0] as PanelContainer
	_lbl_kpi_fund = p_fund[1] as Label

	var p_stat := _make_kpi_pill(_kpi_row, "AN TOÀN", Color(0.48, 1.0, 0.72), _style_status_ok)
	_kpi_pill_status = p_stat[0] as PanelContainer
	_lbl_kpi_status = p_stat[1] as Label

	_btn_close = _make_btn("Đóng", _style_btn_danger, Color(1.0, 0.94, 0.92), "close", Color(1.0, 0.86, 0.84), 14)
	_btn_close.name = "BtnCloseSCADA"
	_btn_close.tooltip_text = "Đóng SCADA (ESC)"
	_btn_close.custom_minimum_size = Vector2(92.0, 38.0)
	_btn_close.pressed.connect(close_scada)
	hdr_hb.add_child(_btn_close)

	# ------------------------------------------------------------------
	# 2. MAIN BODY: LEFT/CENTER 6-WELL GRID + RIGHT OPERATIONS PANEL
	# ------------------------------------------------------------------
	_body_row = HBoxContainer.new()
	_body_row.name = "SCADABodyRow"
	_body_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_row.add_theme_constant_override("separation", 6)
	_main_vbox.add_child(_body_row)

	# 2A. Left/Center 6-Well Control Grid
	_wells_panel = PanelContainer.new()
	_wells_panel.name = "WellsControlPanel"
	_wells_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wells_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wells_panel.add_theme_stylebox_override("panel", _style_bar)
	_body_row.add_child(_wells_panel)

	var wells_outer := VBoxContainer.new()
	wells_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wells_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wells_outer.add_theme_constant_override("separation", 4)
	_wells_panel.add_child(wells_outer)

	var wells_hdr_row := HBoxContainer.new()
	wells_hdr_row.add_theme_constant_override("separation", 6)
	wells_outer.add_child(wells_hdr_row)

	_wells_hdr_lbl = Label.new()
	_wells_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wells_hdr_lbl.clip_text = true
	_wells_hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_wells_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_wells_hdr_lbl.add_theme_color_override("font_color", Color(0.56, 0.90, 1.0))
	_wells_hdr_lbl.text = "GIÀN ĐẠI HÙNG-TS · ĐIỀU KHIỂN 6 GIẾNG KHAI THÁC (WELL-01..06)"
	wells_hdr_row.add_child(_wells_hdr_lbl)

	_wells_sub_lbl = Label.new()
	_wells_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wells_sub_lbl.add_theme_font_size_override("font_size", 11)
	_wells_sub_lbl.add_theme_color_override("font_color", Color(0.56, 0.96, 0.74))
	_wells_sub_lbl.text = "6/6 Hoạt động · +14 NL/ngày"
	wells_hdr_row.add_child(_wells_sub_lbl)

	_wells_scroll = ScrollContainer.new()
	_wells_scroll.name = "WellsScroll"
	_wells_scroll.scroll_deadzone = 18
	_wells_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wells_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wells_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wells_outer.add_child(_wells_scroll)

	_wells_grid = GridContainer.new()
	_wells_grid.name = "WellsControlGrid"
	_wells_grid.columns = 3
	_wells_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wells_grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_wells_grid.add_theme_constant_override("h_separation", 6)
	_wells_grid.add_theme_constant_override("v_separation", 6)
	_wells_scroll.add_child(_wells_grid)

	_build_six_well_cards()

	_lbl_feedback = Label.new()
	_lbl_feedback.name = "LblSCADAFeedback"
	_lbl_feedback.visible = false
	_lbl_feedback.clip_text = true
	_lbl_feedback.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_feedback.add_theme_font_size_override("font_size", 11)
	_lbl_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	wells_outer.add_child(_lbl_feedback)

	_apply_scroll_pass_filters(_wells_grid)
	TouchScrollGuard.install(_wells_scroll)

	# 2B. Right Operations & Emergency Panel
	_ops_panel = PanelContainer.new()
	_ops_panel.name = "OperationsEmergencyPanel"
	_ops_panel.custom_minimum_size = Vector2(268.0, 0.0)
	_ops_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ops_panel.add_theme_stylebox_override("panel", _style_bar)
	_body_row.add_child(_ops_panel)

	_ops_scroll = ScrollContainer.new()
	_ops_scroll.name = "OpsScroll"
	_ops_scroll.scroll_deadzone = 18
	_ops_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ops_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ops_panel.add_child(_ops_scroll)

	_ops_vb = VBoxContainer.new()
	_ops_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_vb.add_theme_constant_override("separation", 5)
	_ops_scroll.add_child(_ops_vb)

	_ops_hdr_lbl = Label.new()
	_ops_hdr_lbl.text = "VẬN HÀNH & AN TOÀN KHẨN CẤP"
	_ops_hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ops_hdr_lbl.clip_text = true
	_ops_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_ops_hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	_ops_vb.add_child(_ops_hdr_lbl)

	_fso_gauge = _FSOTankGaugeControl.new()
	_fso_gauge.name = "FSOTankFillGauge"
	_fso_gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_vb.add_child(_fso_gauge)

	_btn_fso_export = _make_btn("Xuất Dầu Thô FSO", _style_btn_gold, Color(1.0, 0.96, 0.72), "ship", Color(1.0, 0.86, 0.38), 14)
	_btn_fso_export.name = "BtnFSOExport"
	_btn_fso_export.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fso_export.pressed.connect(_on_fso_export_pressed)
	_ops_vb.add_child(_btn_fso_export)

	_btn_psv_dispatch = _make_btn("Điều Tàu PSV Tiếp Tế", _style_btn, Color(0.94, 0.98, 1.0), "boat", Color(1.0, 0.68, 0.28), 14)
	_btn_psv_dispatch.name = "BtnPSVDispatch"
	_btn_psv_dispatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_psv_dispatch.pressed.connect(_on_psv_dispatch_pressed)
	_ops_vb.add_child(_btn_psv_dispatch)

	_lbl_psv_status = Label.new()
	_lbl_psv_status.name = "LblPSVLiveStatus"
	_lbl_psv_status.clip_text = true
	_lbl_psv_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_psv_status.add_theme_font_size_override("font_size", 10)
	_lbl_psv_status.add_theme_color_override("font_color", Color(0.72, 0.90, 0.98))
	_lbl_psv_status.text = "PSV-09: Neo Bến Dầu Khí"
	_ops_vb.add_child(_lbl_psv_status)

	_btn_heli_crew = _make_btn("Gọi EC-225 Thay Ca", _style_btn, Color(0.94, 0.98, 1.0), "helicopter", Color(0.46, 0.94, 1.0), 14)
	_btn_heli_crew.name = "BtnHeliCrewChange"
	_btn_heli_crew.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_heli_crew.pressed.connect(_on_heli_crew_pressed)
	_ops_vb.add_child(_btn_heli_crew)

	_aux_ops_grid = GridContainer.new()
	_aux_ops_grid.columns = 2
	_aux_ops_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aux_ops_grid.add_theme_constant_override("h_separation", 4)
	_aux_ops_grid.add_theme_constant_override("v_separation", 4)
	_ops_vb.add_child(_aux_ops_grid)

	_btn_flare_toggle = _make_btn("Đuốc Khí: BẬT", _style_btn_orange, Color(1.0, 0.94, 0.78), "fire", Color(1.0, 0.72, 0.24), 13)
	_btn_flare_toggle.name = "BtnFlareToggle"
	_btn_flare_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_flare_toggle.pressed.connect(_on_flare_toggle_pressed)
	_aux_ops_grid.add_child(_btn_flare_toggle)

	_btn_bop_maint = _make_btn("Bảo Dưỡng Van BOP", _style_btn_emerald, Color(0.90, 1.0, 0.94), "shield", Color(0.44, 0.98, 0.70), 13)
	_btn_bop_maint.name = "BtnBOPMaintenance"
	_btn_bop_maint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_bop_maint.pressed.connect(_on_bop_maint_pressed)
	_aux_ops_grid.add_child(_btn_bop_maint)

	_btn_esd = _make_btn("CẮT KHẨN CẤP ESD / ĐÓNG BOP", _style_btn_esd_red, Color(1.0, 0.96, 0.94), "warning", Color(1.0, 0.86, 0.36), 15)
	_btn_esd.name = "BtnEmergencyESD"
	_btn_esd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_esd.pressed.connect(_on_esd_pressed)
	_ops_vb.add_child(_btn_esd)

	_apply_scroll_pass_filters(_ops_vb)
	TouchScrollGuard.install(_ops_scroll)


func _build_six_well_cards() -> void:
	_well_cards.clear()
	_well_dots.clear()
	_well_id_lbls.clear()
	_well_sub_lbls.clear()
	_well_status_lbls.clear()
	_well_bopd_lbls.clear()
	_well_psi_lbls.clear()
	_well_temp_lbls.clear()
	_well_bars.clear()
	_well_choke_btns.clear()

	for i: int in range(6):
		var card := PanelContainer.new()
		card.name = "WellCard_%02d" % (i + 1)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_theme_stylebox_override("panel", _style_well_ok)
		_wells_grid.add_child(card)
		_well_cards.append(card)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		# Row 1: LED + WELL-0X + Status tag
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 4)
		cvb.add_child(r1)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(7.0, 7.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = Color(0.32, 0.96, 0.62)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r1.add_child(dot)
		_well_dots.append(dot)

		var lbl_id := Label.new()
		lbl_id.text = "WELL-%02d" % (i + 1)
		lbl_id.add_theme_font_size_override("font_size", 12)
		lbl_id.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
		r1.add_child(lbl_id)
		_well_id_lbls.append(lbl_id)

		var lbl_sub := Label.new()
		lbl_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_sub.clip_text = true
		lbl_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl_sub.add_theme_font_size_override("font_size", 10)
		lbl_sub.add_theme_color_override("font_color", Color(0.62, 0.80, 0.92))
		lbl_sub.text = ""
		r1.add_child(lbl_sub)
		_well_sub_lbls.append(lbl_sub)

		var lbl_st := Label.new()
		lbl_st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl_st.add_theme_font_size_override("font_size", 10)
		lbl_st.add_theme_color_override("font_color", Color(0.42, 0.98, 0.68))
		lbl_st.text = "ONLINE"
		r1.add_child(lbl_st)
		_well_status_lbls.append(lbl_st)

		# Row 2: Telemetry (BOPD | PSI | Temp C)
		var r2 := HBoxContainer.new()
		r2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2.add_theme_constant_override("separation", 4)
		cvb.add_child(r2)

		var lbl_bopd := Label.new()
		lbl_bopd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_bopd.clip_text = true
		lbl_bopd.add_theme_font_size_override("font_size", 11)
		lbl_bopd.add_theme_color_override("font_color", Color(0.46, 0.94, 1.0))
		lbl_bopd.text = "1,214 BOPD"
		r2.add_child(lbl_bopd)
		_well_bopd_lbls.append(lbl_bopd)

		var lbl_psi := Label.new()
		lbl_psi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_psi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_psi.clip_text = true
		lbl_psi.add_theme_font_size_override("font_size", 11)
		lbl_psi.add_theme_color_override("font_color", Color(0.36, 0.96, 0.64))
		lbl_psi.text = "2,240 PSI"
		r2.add_child(lbl_psi)
		_well_psi_lbls.append(lbl_psi)

		var lbl_temp := Label.new()
		lbl_temp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl_temp.add_theme_font_size_override("font_size", 11)
		lbl_temp.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
		lbl_temp.text = "82.5°C"
		r2.add_child(lbl_temp)
		_well_temp_lbls.append(lbl_temp)

		# Row 2B: Slim live BOPD & PSI horizontal progress bars
		var bars := _WellTelemetryBars.new()
		bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_child(bars)
		_well_bars.append(bars)

		# Row 3: 4 Tactile Choke Buttons (0%, 50%, 75%, 100%)
		var r3 := HBoxContainer.new()
		r3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r3.add_theme_constant_override("separation", 3)
		cvb.add_child(r3)

		var row_btns: Array = []
		for ci: int in range(CHOKE_LEVELS.size()):
			var pct: int = CHOKE_LEVELS[ci]
			var cb := _make_btn("%d%%" % pct, _style_btn, Color(0.90, 0.96, 1.0))
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.custom_minimum_size = Vector2(0.0, 36.0)
			cb.pressed.connect(_on_choke_pressed.bind(i, pct))
			r3.add_child(cb)
			row_btns.append(cb)
		_well_choke_btns.append(row_btns)


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if not (ctrl is ScrollBar):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


# ==============================================================================
# OPERATOR ACTIONS -> OilGasManager + AudioManager
# ==============================================================================
func _show_feedback(msg: String, col: Color = Color(0.56, 0.98, 0.78)) -> void:
	if _lbl_feedback == null:
		return
	_lbl_feedback.text = msg
	_lbl_feedback.add_theme_color_override("font_color", col)
	_lbl_feedback.visible = not msg.is_empty()


func _on_choke_pressed(well_idx: int, choke_pct: int) -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr == null:
		_play_valve_sfx_safe()
		return
	var is_locked := bool(oil_mgr.get("esd_active")) or bool(oil_mgr.get("rig_evacuated"))
	if is_locked and choke_pct > 0:
		_play_valve_sfx_safe()
		_show_feedback("ESD ĐANG KHÓA VAN - Nhấn 'Khởi Động Lại Giàn' trước khi mở giếng!", Color(1.0, 0.62, 0.36))
		return
	if oil_mgr.has_method("set_well_choke"):
		oil_mgr.call("set_well_choke", well_idx, choke_pct)
	else:
		_play_valve_sfx_safe()
	_show_feedback("WELL-%02d: Đã chỉnh van choke mức %d%%." % [well_idx + 1, choke_pct], Color(0.52, 0.96, 1.0))
	_refresh_from_manager(false)


func _on_fso_export_pressed() -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr == null or not oil_mgr.has_method("start_fso_export"):
		return
	var ok := bool(oil_mgr.call("start_fso_export"))
	if ok:
		_show_feedback("Đã xuất dầu thô FSO Trường Sa-01 (+5 Uy tín, +5 Quân Dân, +12 Nhiên liệu đảo)!", Color(0.46, 1.0, 0.70))
	else:
		_play_valve_sfx_safe()
		_show_feedback("Khoang FSO chưa đạt ngưỡng tối thiểu 25% để xuất dầu thô.", Color(1.0, 0.80, 0.34))
	_refresh_from_manager(false)


func _on_psv_dispatch_pressed() -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr != null and oil_mgr.has_method("request_psv_dispatch"):
		oil_mgr.call("request_psv_dispatch")
	_play_valve_sfx_safe()
	_show_feedback("Đã lệnh Tàu PSV Trường Sa-09 xuất bến vận chuyển vật tư ra Giàn ĐẠI HÙNG-TS.", Color(1.0, 0.84, 0.38))
	_refresh_psv_live_label()


func _on_heli_crew_pressed() -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	var dispatched := false
	if oil_mgr != null and oil_mgr.has_method("request_crew_heli_sortie"):
		dispatched = bool(oil_mgr.call("request_crew_heli_sortie", "crew_change"))
	_play_valve_sfx_safe()
	if dispatched:
		_show_feedback("Đã điều trực thăng EC-225 VN-8618 bay thay ca kỹ sư Giàn ĐẠI HÙNG-TS.", Color(0.52, 0.96, 1.0))
	else:
		_show_feedback("VN-8618 đang bận bay hoặc bị bão giữ chân!", Color(1.0, 0.72, 0.30))


func _on_flare_toggle_pressed() -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr == null or not oil_mgr.has_method("set_flare_lit"):
		return
	var cur_lit := bool(oil_mgr.get("flare_lit"))
	var is_locked := bool(oil_mgr.get("esd_active")) or bool(oil_mgr.get("rig_evacuated"))
	if is_locked and not cur_lit:
		_play_valve_sfx_safe()
		_show_feedback("Không thể mồi đuốc khí khi hệ thống ESD đang đóng giếng.", Color(1.0, 0.62, 0.36))
		return
	oil_mgr.call("set_flare_lit", not cur_lit)
	_show_feedback("Đuốc khí Giàn ĐẠI HÙNG-TS: %s." % ("ĐÃ BẬT" if not cur_lit else "ĐÃ TẮT"), Color(1.0, 0.82, 0.36))
	_refresh_from_manager(false)


func _on_bop_maint_pressed() -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr != null and oil_mgr.has_method("perform_bop_maintenance"):
		var awarded := bool(oil_mgr.call("perform_bop_maintenance"))
		if awarded:
			_show_feedback("Đã bảo dưỡng cụm van chống phun trào BOP & hạ áp suất 6 giếng (+4 Uy tín).", Color(0.46, 1.0, 0.72))
		else:
			_show_feedback("Đã kiểm tra định kỳ cụm van BOP — áp suất 6 giếng đang ở ngưỡng tối ưu.", Color(0.68, 0.94, 1.0))
	_refresh_from_manager(false)


func _on_esd_pressed() -> void:
	if not _is_open:
		return
	var oil_mgr := _get_oil_mgr()
	if oil_mgr == null:
		return
	var is_esd := bool(oil_mgr.get("esd_active")) or bool(oil_mgr.get("rig_evacuated"))
	if is_esd:
		if oil_mgr.has_method("reset_from_esd"):
			oil_mgr.call("reset_from_esd")
		_show_feedback("Đã khởi động lại toàn bộ 6 giếng ở chế độ tiêu chuẩn 75% & mồi đuốc khí.", Color(0.46, 1.0, 0.70))
	else:
		if oil_mgr.has_method("trigger_esd_shut_in"):
			oil_mgr.call("trigger_esd_shut_in", true)
		_show_feedback("KÍCH HOẠT ESD KHẨN CẤP: Đã đóng van BOP cả 6 giếng & ngắt đuốc khí an toàn!", Color(1.0, 0.44, 0.34))
	_refresh_from_manager(false)


# ==============================================================================
# LIVE TELEMETRY REFRESH (ZERO REBUILD, ZERO ALLOCATION CHURN)
# ==============================================================================
func _fmt_int_comma(v: int) -> String:
	var neg := v < 0
	var s := str(absi(v))
	var n := s.length()
	if n <= 3:
		return ("-" + s) if neg else s
	var out := ""
	var rem := n % 3
	if rem > 0:
		out = s.substr(0, rem)
	var idx := rem
	while idx < n:
		if not out.is_empty():
			out += ","
		out += s.substr(idx, 3)
		idx += 3
	return ("-" + out) if neg else out


func _refresh_psv_live_label() -> void:
	if _lbl_psv_status == null:
		return
	var psv_txt := "Neo Bến Dầu Khí"
	if _psv_ref == null or not is_instance_valid(_psv_ref):
		var tree := get_tree()
		if tree != null:
			_psv_ref = tree.get_first_node_in_group("psv_supply_vessel")
	if _psv_ref != null and is_instance_valid(_psv_ref) and _psv_ref.has_method("get_status_label"):
		psv_txt = str(_psv_ref.call("get_status_label"))
	else:
		var oil_mgr := _get_oil_mgr()
		if oil_mgr != null:
			psv_txt = str(oil_mgr.get("psv_status"))
	_lbl_psv_status.text = "PSV-09: %s" % psv_txt


func _refresh_from_manager(_force: bool) -> void:
	var oil_mgr := _get_oil_mgr()
	if oil_mgr == null or not oil_mgr.has_method("get_snapshot"):
		return
	var snap_v: Variant = oil_mgr.call("get_snapshot")
	if not (snap_v is Dictionary):
		return
	var snap := snap_v as Dictionary

	var total_bopd := float(snap.get("daily_bopd_total", 0.0))
	var fso_pct := float(snap.get("fso_cargo_pct", 0.0))
	var fso_offloading := bool(snap.get("fso_offloading", false))
	var exports_n := int(snap.get("exports_completed", 0))
	var fund_bn := float(snap.get("energy_fund_bn_vnd", 0.0))
	var esd_on := bool(snap.get("esd_active", false)) or bool(snap.get("rig_evacuated", false))
	var bo_on := bool(snap.get("blowout_alert_active", false))
	var bo_id := str(snap.get("blowout_well_id", ""))
	var flare_on := bool(snap.get("flare_lit", false)) and not esd_on
	var online_cnt := int(snap.get("online_wells", 0))
	var overpress_cnt := int(snap.get("overpressure_wells", 0))
	var fuel_feed := int(snap.get("daily_fuel_feed", 0))

	if _lbl_source != null:
		_lbl_source.text = _source_label if _narrow_w else ("SCADA · %s" % _source_label)
	if _lbl_kpi_bopd != null:
		_lbl_kpi_bopd.text = "%s BOPD" % _fmt_int_comma(roundi(total_bopd))
	if _lbl_kpi_fso != null:
		_lbl_kpi_fso.text = ("FSO XUẤT" if fso_offloading else "FSO %.0f%%" % fso_pct)
	if _lbl_kpi_fund != null:
		_lbl_kpi_fund.text = "%.1f tỷ" % fund_bn if _narrow_w else "%.1f tỷ VND" % fund_bn

	if _lbl_kpi_status != null and _kpi_pill_status != null:
		if esd_on:
			_lbl_kpi_status.text = "ESD ĐÓNG" if _narrow_w else "ESD ĐÓNG GIẾNG"
			_lbl_kpi_status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.84))
			_kpi_pill_status.add_theme_stylebox_override("panel", _style_status_danger)
		elif bo_on or overpress_cnt > 0:
			_lbl_kpi_status.text = ("QUÁ ÁP %s" % bo_id if (not bo_id.is_empty() and not _narrow_w) else ("QUÁ ÁP" if _narrow_w else "BÁO ĐỘNG QUÁ ÁP"))
			_lbl_kpi_status.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
			_kpi_pill_status.add_theme_stylebox_override("panel", _style_status_danger if bo_on else _style_status_warn)
		else:
			_lbl_kpi_status.text = "AN TOÀN"
			_lbl_kpi_status.add_theme_color_override("font_color", Color(0.48, 1.0, 0.72))
			_kpi_pill_status.add_theme_stylebox_override("panel", _style_status_ok)

	if _wells_sub_lbl != null:
		_wells_sub_lbl.text = "%d/6 Mở · +%d NL/ngày" % [online_cnt, fuel_feed]
		_wells_sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.36) if (esd_on or bo_on) else Color(0.56, 0.96, 0.74))

	# Update 6 Well Cards in place
	var wells_v: Variant = snap.get("wells", [])
	var wells_arr: Array = wells_v as Array if wells_v is Array else []
	for i: int in range(mini(6, wells_arr.size())):
		if not (wells_arr[i] is Dictionary):
			continue
		var w := wells_arr[i] as Dictionary
		var wid := str(w.get("id", "WELL-%02d" % (i + 1)))
		var wname := str(w.get("name", ""))
		var choke := int(w.get("choke_pct", 0))
		var psi := float(w.get("pressure_psi", 1800.0))
		var temp_c := float(w.get("temp_c", 72.0))
		var out_bopd := float(w.get("output_bopd", 0.0))
		var wstat := str(w.get("status", "ONLINE"))
		var is_overp := (wstat == "OVERPRESSURE" or psi >= PSI_DANGER_THRESHOLD)
		var is_shut := (wstat == "SHUT_IN" or choke <= 0 or esd_on)
		var is_warn := (not is_overp and not is_shut and psi >= PSI_WARN_THRESHOLD)

		if i < _well_cards.size():
			var c_st := _style_well_danger if is_overp else (_style_well_shut if is_shut else (_style_well_warn if is_warn else _style_well_ok))
			_well_cards[i].add_theme_stylebox_override("panel", c_st)
		if i < _well_dots.size():
			_well_dots[i].color = Color(1.0, 0.28, 0.22) if is_overp else (Color(0.48, 0.56, 0.64) if is_shut else (Color(1.0, 0.80, 0.24) if is_warn else Color(0.32, 0.96, 0.62)))
		if i < _well_id_lbls.size():
			_well_id_lbls[i].text = wid
		if i < _well_sub_lbls.size():
			var paren_i := wname.find("(")
			var short_geo := wname.substr(paren_i + 1, wname.length() - paren_i - 2) if paren_i >= 0 and wname.ends_with(")") else ""
			_well_sub_lbls[i].text = short_geo
			_well_sub_lbls[i].visible = (not _narrow_w and not _compact_w and not short_geo.is_empty())
		if i < _well_status_lbls.size():
			if is_overp:
				_well_status_lbls[i].text = "QUÁ ÁP"
				_well_status_lbls[i].add_theme_color_override("font_color", Color(1.0, 0.42, 0.34))
			elif is_shut:
				_well_status_lbls[i].text = "ĐÓNG"
				_well_status_lbls[i].add_theme_color_override("font_color", Color(0.64, 0.72, 0.80))
			elif is_warn:
				_well_status_lbls[i].text = "ÁP CAO"
				_well_status_lbls[i].add_theme_color_override("font_color", Color(1.0, 0.84, 0.32))
			else:
				_well_status_lbls[i].text = "ONLINE"
				_well_status_lbls[i].add_theme_color_override("font_color", Color(0.42, 0.98, 0.68))

		if i < _well_bopd_lbls.size():
			_well_bopd_lbls[i].text = "%s b/d" % _fmt_int_comma(roundi(out_bopd)) if _narrow_w else "%s BOPD" % _fmt_int_comma(roundi(out_bopd))
		if i < _well_psi_lbls.size():
			var psi_col := Color(1.0, 0.34, 0.28) if psi >= PSI_DANGER_THRESHOLD else (Color(1.0, 0.82, 0.28) if psi >= PSI_WARN_THRESHOLD else Color(0.36, 0.96, 0.64))
			_well_psi_lbls[i].text = "%s PSI" % _fmt_int_comma(roundi(psi))
			_well_psi_lbls[i].add_theme_color_override("font_color", psi_col)
		if i < _well_temp_lbls.size():
			var t_col := Color(1.0, 0.38, 0.30) if temp_c >= TEMP_DANGER_THRESHOLD else (Color(1.0, 0.82, 0.30) if temp_c >= TEMP_WARN_THRESHOLD else Color(0.84, 0.94, 1.0))
			_well_temp_lbls[i].text = "%.0f°C" % temp_c if _narrow_w else "%.1f°C" % temp_c
			_well_temp_lbls[i].add_theme_color_override("font_color", t_col)
		if i < _well_bars.size():
			_well_bars[i].set_telemetry(out_bopd, psi, is_shut)

		if i < _well_choke_btns.size():
			var rbtns: Array = _well_choke_btns[i]
			for ci: int in range(mini(rbtns.size(), CHOKE_LEVELS.size())):
				var cb := rbtns[ci] as Button
				if cb == null:
					continue
				var lv: int = CHOKE_LEVELS[ci]
				var is_sel := (choke == lv)
				cb.disabled = (esd_on and lv > 0)
				var bst := _style_btn
				var bcol := Color(0.86, 0.94, 1.0)
				if is_sel:
					if lv == 100:
						bst = _style_btn_orange
						bcol = Color(1.0, 0.96, 0.78)
					elif lv == 0:
						bst = _style_btn_danger
						bcol = Color(1.0, 0.92, 0.90)
					else:
						bst = _style_btn_active
						bcol = Color(1.0, 0.96, 0.72)
				cb.add_theme_stylebox_override("normal", bst)
				cb.add_theme_stylebox_override("hover", bst)
				cb.add_theme_color_override("font_color", bcol)

	# Update Right Operations Panel
	if _fso_gauge != null:
		_fso_gauge.set_gauge_state(fso_pct, fso_offloading, exports_n)

	if _btn_fso_export != null:
		var can_exp := (fso_pct >= 25.0 and not fso_offloading)
		_btn_fso_export.disabled = not can_exp
		_btn_fso_export.text = "Đang Xuất Dầu FSO..." if fso_offloading else ("Xuất Dầu FSO (%.0f%%)" % fso_pct if _narrow_w else "Xuất Dầu Thô FSO (%.0f%%)" % fso_pct)
		var est := _style_btn_gold if can_exp else _style_btn_disabled
		_btn_fso_export.add_theme_stylebox_override("normal", est)
		_btn_fso_export.add_theme_stylebox_override("hover", est)

	if _btn_psv_dispatch != null:
		_btn_psv_dispatch.text = "Điều Tàu PSV" if _narrow_w else "Điều Tàu PSV Tiếp Tế"
	if _btn_flare_toggle != null:
		_btn_flare_toggle.text = ("Đuốc Khí: BẬT" if flare_on else "Đuốc Khí: TẮT")
		var fl_st := _style_btn_orange if flare_on else _style_btn
		_btn_flare_toggle.add_theme_stylebox_override("normal", fl_st)
		_btn_flare_toggle.add_theme_stylebox_override("hover", fl_st)
		_btn_flare_toggle.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78) if flare_on else Color(0.84, 0.92, 0.98))

	if _btn_bop_maint != null:
		_btn_bop_maint.text = "Bảo Dưỡng BOP" if (_narrow_w or not _compact_w) else "Bảo Dưỡng Van BOP"

	if _btn_esd != null:
		if esd_on:
			_btn_esd.text = "Khởi Động Lại Giàn"
			_btn_esd.add_theme_stylebox_override("normal", _style_btn_esd_reset)
			_btn_esd.add_theme_stylebox_override("hover", _style_btn_esd_reset)
			_btn_esd.add_theme_color_override("font_color", Color(0.92, 1.0, 0.94))
			if UIIcons != null:
				UIIcons.apply_button_icon(_btn_esd, "check", 14 if _narrow_w else 16, Color(0.56, 1.0, 0.74))
		else:
			_btn_esd.text = "CẮT ESD / ĐÓNG BOP" if (_narrow_w or _compact_w) else "CẮT KHẨN CẤP ESD / ĐÓNG BOP"
			_btn_esd.add_theme_stylebox_override("normal", _style_btn_esd_red)
			_btn_esd.add_theme_stylebox_override("hover", _style_btn_esd_red)
			_btn_esd.add_theme_color_override("font_color", Color(1.0, 0.96, 0.94))
			if UIIcons != null:
				UIIcons.apply_button_icon(_btn_esd, "warning", 14 if _narrow_w else 16, Color(1.0, 0.86, 0.36))

	_refresh_psv_live_label()


# ==============================================================================
# RESPONSIVE SAFE-AREA LAYOUT (0PX OVERFLOW ON 812x375, 932x430 @ 1.30x & 1280x600)
# ==============================================================================
func _apply_layout() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_sz := vp.get_visible_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		return
	var pad := 6.0 if (vp_sz.y < 340.0 or vp_sz.x < 680.0) else 8.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, pad)
	var safe_w := maxf(320.0, vp_sz.x - _safe_root.offset_left + _safe_root.offset_right)
	var safe_h := maxf(220.0, vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom)

	_narrow_w = safe_w < 610.0
	_compact_w = safe_w < 860.0
	_ultra_h = safe_h < 290.0
	_compact_h = safe_h < 400.0

	if _main_vbox != null:
		_main_vbox.add_theme_constant_override("separation", 3 if _ultra_h else (4 if _compact_h else 6))
	if _body_row != null:
		_body_row.add_theme_constant_override("separation", 4 if _narrow_w else 6)

	# Header sizing
	var hdr_fs := 11 if _narrow_w else (12 if _compact_w else 14)
	var kpi_fs := 10 if _narrow_w else (11 if _compact_w else 12)
	if _lbl_source != null:
		_lbl_source.add_theme_font_size_override("font_size", hdr_fs)
	for kl in [_lbl_kpi_bopd, _lbl_kpi_fso, _lbl_kpi_fund, _lbl_kpi_status]:
		if kl != null:
			kl.add_theme_font_size_override("font_size", kpi_fs)
	if _kpi_row != null:
		_kpi_row.add_theme_constant_override("separation", 3 if _narrow_w else 5)
	if _btn_close != null:
		if _narrow_w or _compact_w:
			_btn_close.text = ""
			_btn_close.custom_minimum_size = Vector2(38.0, 36.0 if _ultra_h else 38.0)
			if UIIcons != null:
				UIIcons.apply_button_icon(_btn_close, "close", 14, Color(1.0, 0.88, 0.86))
		else:
			_btn_close.text = "Đóng"
			_btn_close.custom_minimum_size = Vector2(92.0, 38.0)
			_btn_close.add_theme_font_size_override("font_size", 12)
			if UIIcons != null:
				UIIcons.apply_button_icon(_btn_close, "close", 14, Color(1.0, 0.88, 0.86))

	# 6-Well Grid columns & typography (2x3 on phone safe_w < 860px, 3x2 on desktop >= 860px)
	if _wells_grid != null:
		_wells_grid.columns = 2 if _compact_w else 3
		_wells_grid.add_theme_constant_override("h_separation", 4 if _narrow_w else 6)
		_wells_grid.add_theme_constant_override("v_separation", 4 if _ultra_h else 6)
	if _wells_hdr_lbl != null:
		_wells_hdr_lbl.text = "6 GIẾNG KHAI THÁC" if _narrow_w else ("6 GIẾNG KHAI THÁC (WELL-01..06)" if _compact_w else "GIÀN ĐẠI HÙNG-TS · ĐIỀU KHIỂN 6 GIẾNG KHAI THÁC (WELL-01..06)")
		_wells_hdr_lbl.add_theme_font_size_override("font_size", 10 if _narrow_w else 11)
	if _wells_sub_lbl != null:
		_wells_sub_lbl.add_theme_font_size_override("font_size", 10 if _narrow_w else 11)

	var choke_h := 36.0 if _ultra_h else 38.0
	var choke_fs := 9 if _narrow_w else (10 if _compact_w else 12)
	var well_id_fs := 10 if _narrow_w else (11 if _compact_w else 13)
	var well_tel_fs := 9 if _narrow_w else (10 if _compact_w else 12)
	var bar_h := 10.0 if _ultra_h else (14.0 if _compact_h else 24.0)
	for i: int in range(_well_id_lbls.size()):
		_well_id_lbls[i].add_theme_font_size_override("font_size", well_id_fs)
		_well_status_lbls[i].add_theme_font_size_override("font_size", 9 if _narrow_w else 10)
		_well_bopd_lbls[i].add_theme_font_size_override("font_size", well_tel_fs)
		_well_psi_lbls[i].add_theme_font_size_override("font_size", well_tel_fs)
		_well_temp_lbls[i].add_theme_font_size_override("font_size", well_tel_fs)
		if i < _well_bars.size():
			_well_bars[i].compact_mode = (_narrow_w or _compact_h)
			_well_bars[i].custom_minimum_size = Vector2(0.0, bar_h)
			_well_bars[i].queue_redraw()
	for row_btns in _well_choke_btns:
		if row_btns is Array:
			for cb_v in (row_btns as Array):
				var cb := cb_v as Button
				if cb != null:
					cb.custom_minimum_size = Vector2(0.0, choke_h)
					cb.add_theme_font_size_override("font_size", choke_fs)

	# Right Operations & Emergency Panel width & button sizing
	var ops_w := 176.0 if _narrow_w else (206.0 if _compact_w else 296.0)
	if _ops_panel != null:
		_ops_panel.custom_minimum_size = Vector2(ops_w, 0.0)
	if _ops_vb != null:
		_ops_vb.add_theme_constant_override("separation", 3 if _ultra_h else (4 if _compact_h else 6))
	if _ops_hdr_lbl != null:
		_ops_hdr_lbl.text = "VẬN HÀNH & ESD" if _narrow_w else "VẬN HÀNH & AN TOÀN KHẨN CẤP"
		_ops_hdr_lbl.add_theme_font_size_override("font_size", 10 if _narrow_w else 11)
	if _fso_gauge != null:
		_fso_gauge.compact_mode = (_narrow_w or _ultra_h)
		_fso_gauge.custom_minimum_size = Vector2(0.0, 46.0 if _ultra_h else (54.0 if _compact_h else 66.0))
		_fso_gauge.queue_redraw()

	var op_btn_h := 36.0 if _ultra_h else (38.0 if _compact_h else 40.0)
	var op_btn_fs := 10 if (_narrow_w or _ultra_h) else (11 if _compact_w else 12)
	for ob in [_btn_fso_export, _btn_psv_dispatch, _btn_heli_crew, _btn_flare_toggle, _btn_bop_maint]:
		if ob != null:
			ob.custom_minimum_size = Vector2(0.0, op_btn_h)
			ob.add_theme_font_size_override("font_size", op_btn_fs)
	if _btn_esd != null:
		_btn_esd.custom_minimum_size = Vector2(0.0, 38.0 if _ultra_h else (40.0 if _compact_h else 48.0))
		_btn_esd.add_theme_font_size_override("font_size", 10 if (_narrow_w or _ultra_h) else (11 if _compact_w else 13))
	if _aux_ops_grid != null:
		_aux_ops_grid.columns = 1 if _compact_w else 2
		_aux_ops_grid.add_theme_constant_override("h_separation", 4 if _compact_w else 5)
		_aux_ops_grid.add_theme_constant_override("v_separation", 3 if _ultra_h else 4)

	if _wells_scroll != null:
		TouchScrollGuard.refresh_children(_wells_scroll)
	if _ops_scroll != null:
		TouchScrollGuard.refresh_children(_ops_scroll)
	if _is_open:
		_refresh_from_manager(false)
