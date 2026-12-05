extends CanvasLayer
class_name CinematicIntroOverlay

## AAA Widescreen Cinematic Intro HUD Overlay ("Truong Sa: Mot Ngay Tren Dao Tien Tieu")
## - Layer 55 (above WelcomeTitleScreen layer 40 & ToastLayer layer 50)
## - 2.39:1 responsive widescreen letterbox bars with 1px warm gold hairline borders
## - Smooth dip-to-black curtain layered behind controls, act badge, subtitles & progress bar
## - Top-left Act / Location / Island-Time tactical glass badge with gold accent stripe
## - Top-right 4-button compact control cluster (Prev / Pause-Resume / Next / Skip)
##   with keyboard shortcuts + direct iPhone InputEventScreenTouch hit-test & 220ms debounce
## - Bottom AAA dialogue subtitle card (Military gold vs Civilian cyan-teal header)
## - Center-screen Grand Finale crest (UIIcons "star" + concentric brass rings + motto)
## - Slim 4px brass-gold progress bar with 12 act dividers & live elapsed/total readout
## - Strict iOS Metal 60 FPS compliance: zero Unicode emoji, zero non-ASCII arrows,
##   zero per-frame allocations in _process(delta), full cleanup in _exit_tree().

signal prev_act_requested()
signal next_act_requested()
signal pause_toggled_requested()
signal skip_requested()

const ACT_PREV: int = 0
const ACT_PAUSE: int = 1
const ACT_NEXT: int = 2
const ACT_SKIP: int = 3
const TOUCH_DEBOUNCE_MS: int = 220

const COL_BAR_BG := Color(0.014, 0.028, 0.058, 0.96)
const COL_GOLD_HAIRLINE := Color(0.96, 0.78, 0.30, 0.55)
const COL_GOLD_ACCENT := Color(0.98, 0.82, 0.34, 1.0)
const COL_GOLD_BRIGHT := Color(0.98, 0.82, 0.24, 1.0)
const COL_CIVIL_TEAL := Color(0.40, 0.92, 0.88, 1.0)
const COL_TEXT_WHITE := Color(0.98, 0.99, 1.0, 1.0)
const COL_TEXT_SUB := Color(0.76, 0.90, 1.0, 0.92)
const COL_SHADOW := Color(0.0, 0.0, 0.0, 0.88)


# ==============================================================================
# INNER WIDGET 1: Ceremonial Naval Gold-Ringed Crest Backing (Zero External Assets)
# ==============================================================================
class FinaleCrestBackdrop extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(82.0, 82.0)

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		if r < 14.0:
			return
		var c := size * 0.5
		# Deep navy ceremonial medallion
		draw_circle(c, r - 2.0, Color(0.025, 0.078, 0.165, 0.78))
		# Outer & inner brass-gold concentric rings
		draw_arc(c, r - 2.0, 0.0, TAU, 48, Color(0.98, 0.82, 0.30, 0.88), 2.0, true)
		draw_arc(c, r - 6.5, 0.0, TAU, 44, Color(0.98, 0.86, 0.44, 0.42), 1.0, true)
		# 8 subtle maritime compass ticks between the rings
		var tick_col := Color(0.98, 0.84, 0.38, 0.65)
		for i: int in range(8):
			var ang := float(i) * (TAU / 8.0)
			var dir := Vector2(cos(ang), sin(ang))
			var p0 := c + dir * (r - 6.0)
			var p1 := c + dir * (r - 2.5)
			draw_line(p0, p1, tick_col, 1.4 if (i % 2 == 0) else 1.0, true)


# ==============================================================================
# INNER WIDGET 2: Slim Brass-Gold Progress Bar with 12 Act Dividers (Dirty-Gated)
# ==============================================================================
class CinematicProgressBar extends Control:
	var progress: float = 0.0
	var elapsed_sec: float = 0.0
	var total_sec: float = 180.0
	var total_acts: int = 12
	var current_act_idx: int = 1
	var is_paused: bool = false

	var _boundaries: PackedFloat32Array = PackedFloat32Array()
	var _boundaries_tail: float = -1.0
	var _last_drawn_progress: float = -1.0
	var _last_drawn_act: int = -1
	var _last_drawn_sec_i: int = -1
	var _last_drawn_tot_i: int = -1
	var _last_drawn_paused: bool = false
	var _last_drawn_compact: bool = false
	var _time_label: String = "00:00 / 03:00"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(200.0, 20.0)

	func reset_bar(p_total_sec: float, p_total_acts: int) -> void:
		total_sec = maxf(p_total_sec, 1.0)
		total_acts = maxi(p_total_acts, 1)
		elapsed_sec = 0.0
		progress = 0.0
		current_act_idx = 1
		is_paused = false
		_boundaries = PackedFloat32Array()
		_boundaries_tail = -1.0
		_last_drawn_progress = -1.0
		_last_drawn_act = -1
		_last_drawn_sec_i = -1
		_last_drawn_tot_i = -1
		_last_drawn_paused = false
		_rebuild_time_label(0, maxi(1, int(round(total_sec))), false)
		queue_redraw()

	func set_paused(paused_flag: bool) -> void:
		if is_paused == paused_flag:
			return
		is_paused = paused_flag
		_rebuild_time_label(maxi(0, int(floor(elapsed_sec))), maxi(1, int(round(total_sec))), size.x < 480.0)
		_last_drawn_paused = is_paused
		queue_redraw()

	func update_progress(p_elapsed: float, p_total: float, p_act_idx: int, p_boundaries: PackedFloat32Array) -> void:
		total_sec = maxf(p_total, 0.001)
		elapsed_sec = clampf(p_elapsed, 0.0, total_sec)
		progress = clampf(elapsed_sec / total_sec, 0.0, 1.0)
		current_act_idx = p_act_idx

		var boundaries_changed := false
		var b_sz := p_boundaries.size()
		if b_sz > 0:
			var b_tail := p_boundaries[b_sz - 1]
			if b_sz != _boundaries.size() or absf(b_tail - _boundaries_tail) > 0.01:
				_boundaries = p_boundaries
				_boundaries_tail = b_tail
				boundaries_changed = true

		var sec_i := maxi(0, int(floor(elapsed_sec)))
		var tot_i := maxi(1, int(round(total_sec)))
		var is_compact := size.x < 480.0
		var time_changed := (
			sec_i != _last_drawn_sec_i
			or tot_i != _last_drawn_tot_i
			or is_paused != _last_drawn_paused
			or is_compact != _last_drawn_compact
		)
		if time_changed:
			_last_drawn_sec_i = sec_i
			_last_drawn_tot_i = tot_i
			_last_drawn_paused = is_paused
			_last_drawn_compact = is_compact
			_rebuild_time_label(sec_i, tot_i, is_compact)

		if boundaries_changed or time_changed or absf(progress - _last_drawn_progress) > 0.001 or current_act_idx != _last_drawn_act:
			_last_drawn_progress = progress
			_last_drawn_act = current_act_idx
			queue_redraw()

	func _rebuild_time_label(sec_i: int, tot_i: int, compact: bool) -> void:
		var e_m := int(floor(float(sec_i) / 60.0))
		var e_s := sec_i - e_m * 60
		var t_m := int(floor(float(tot_i) / 60.0))
		var t_s := tot_i - t_m * 60
		if is_paused and not compact:
			_time_label = "%02d:%02d / %02d:%02d · DỪNG" % [e_m, e_s, t_m, t_s]
		elif compact:
			_time_label = "%02d:%02d/%02d:%02d" % [e_m, e_s, t_m, t_s]
		else:
			_time_label = "%02d:%02d / %02d:%02d" % [e_m, e_s, t_m, t_s]

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 80.0 or h < 8.0:
			return
		var font := ThemeDB.fallback_font
		var is_compact := w < 480.0
		var time_w := 82.0 if is_compact else (158.0 if is_paused else 96.0)
		var gap := 10.0
		var track_w := maxf(40.0, w - time_w - gap)
		var cy := h * 0.5
		var bar_h := 4.0
		var bar_y := cy - bar_h * 0.5

		# Recessed dark navy-slate track + subtle brass border
		draw_rect(Rect2(0.0, bar_y, track_w, bar_h), Color(0.14, 0.22, 0.34, 0.72), true)
		draw_rect(Rect2(0.0, bar_y, track_w, bar_h), Color(0.96, 0.78, 0.30, 0.22), false, 1.0)

		# Active brass-gold progress fill + crisp top specular hairline
		var fill_x := clampf(progress * track_w, 0.0, track_w)
		if fill_x > 0.5:
			draw_rect(Rect2(0.0, bar_y, fill_x, bar_h), Color(0.95, 0.74, 0.24, 0.96), true)
			draw_line(Vector2(0.0, bar_y + 0.5), Vector2(fill_x, bar_y + 0.5), Color(1.0, 0.93, 0.62, 0.78), 1.0)

		# 12 Act divider tick marks
		var tick_top := cy - 4.5
		var tick_bot := cy + 4.5
		var b_sz := _boundaries.size()
		if b_sz >= 2:
			var max_b := _boundaries[b_sz - 1]
			var norm_div := maxf(total_sec, max_b) if max_b > 1.05 else 1.0
			for i: int in range(b_sz):
				var frac := clampf(_boundaries[i] / norm_div, 0.0, 1.0)
				if frac <= 0.004 or frac >= 0.996:
					continue
				var tx := frac * track_w
				var passed := tx <= fill_x
				var tick_col := Color(0.04, 0.08, 0.14, 0.88) if passed else Color(0.96, 0.80, 0.36, 0.48)
				draw_line(Vector2(tx, tick_top), Vector2(tx, tick_bot), tick_col, 1.5)
		elif total_acts > 1:
			var inv_acts := 1.0 / float(total_acts)
			for i: int in range(1, total_acts):
				var tx := float(i) * inv_acts * track_w
				var passed := tx <= fill_x
				var tick_col := Color(0.04, 0.08, 0.14, 0.88) if passed else Color(0.96, 0.80, 0.36, 0.48)
				draw_line(Vector2(tx, tick_top), Vector2(tx, tick_bot), tick_col, 1.5)

		# Glowing brass-gold playhead dot
		var dot_pos := Vector2(fill_x, cy)
		draw_circle(dot_pos, 6.0, Color(1.0, 0.84, 0.32, 0.28))
		draw_circle(dot_pos, 3.6, Color(0.98, 0.84, 0.36, 0.92))
		draw_circle(dot_pos, 1.8, Color(1.0, 0.98, 0.88, 1.0))

		# Elapsed / total time readout
		if font != null:
			var t_col := Color(1.0, 0.84, 0.36, 0.96) if is_paused else Color(0.92, 0.96, 1.0, 0.92)
			draw_string(font, Vector2(track_w + gap, cy + 4.5), _time_label, HORIZONTAL_ALIGNMENT_RIGHT, time_w, 12, t_col)


# ==============================================================================
# OVERLAY STATE & NODE REFERENCES
# ==============================================================================
var _root: Control = null
var _finale_host: Control = null
var _finale_card: PanelContainer = null
var _finale_vb: VBoxContainer = null
var _finale_crest_box: Control = null
var _finale_crest_bg: FinaleCrestBackdrop = null
var _finale_star_ico: TextureRect = null
var _finale_title_lbl: Label = null
var _finale_rule_l: ColorRect = null
var _finale_rule_r: ColorRect = null
var _finale_motto_lbl: Label = null
var _finale_coords_lbl: Label = null

var _fade_curtain: ColorRect = null
var _letterbox_top: ColorRect = null
var _letterbox_bottom: ColorRect = null
var _progress_bar: CinematicProgressBar = null

var _safe_root: Control = null
var _act_badge_panel: PanelContainer = null
var _ico_act_clock: TextureRect = null
var _lbl_act_meta: Label = null
var _ico_act_loc: TextureRect = null
var _lbl_act_loc: Label = null
var _lbl_act_title: Label = null

var _controls_hb: HBoxContainer = null
var _btn_prev: Button = null
var _btn_pause: Button = null
var _btn_next: Button = null
var _btn_skip: Button = null

var _sub_panel: PanelContainer = null
var _sub_header_row: HBoxContainer = null
var _ico_speaker: TextureRect = null
var _lbl_speaker: Label = null
var _lbl_dialogue: Label = null

# Reusable StyleBoxes & cached icon textures (zero runtime allocations)
var _style_act_badge: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_hover: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_skip: StyleBoxFlat = null
var _style_btn_skip_hover: StyleBoxFlat = null
var _style_btn_skip_pressed: StyleBoxFlat = null
var _style_sub_military: StyleBoxFlat = null
var _style_sub_civilian: StyleBoxFlat = null
var _style_finale_card: StyleBoxFlat = null

var _tex_spk_military: Texture2D = null
var _tex_spk_civilian: Texture2D = null

# Primitive float animation & state fields (zero allocations in _process)
var _total_duration: float = 180.0
var _total_acts: int = 12
var _is_paused: bool = false
var _layout_tier: int = -1
var _badge_max_w: float = 500.0
var _badge_base_x: float = 0.0
var _badge_target_w: float = 360.0
var _sub_is_military: bool = true

var _root_alpha: float = 0.0
var _root_target_alpha: float = 0.0

var _fade_alpha: float = 0.0
var _fade_start_alpha: float = 0.0
var _fade_target_alpha: float = 0.0
var _fade_elapsed: float = 0.0
var _fade_duration: float = 0.35
var _fade_active: bool = false

var _act_anim_t: float = 1.0
var _act_anim_active: bool = false

var _sub_alpha: float = 0.0
var _sub_target_alpha: float = 0.0
var _sub_last_line: String = ""

var _finale_alpha: float = 0.0
var _finale_target_alpha: float = 0.0

var _last_action_ms: PackedInt64Array = PackedInt64Array([-1000, -1000, -1000, -1000])
var _last_real_touch_ms: int = -10000


func _init() -> void:
	layer = 55


func _ready() -> void:
	layer = 55
	visible = false
	set_process(false)
	_init_styles_and_icons()
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(refresh_safe_area_and_scale):
		vp.size_changed.connect(refresh_safe_area_and_scale)
	if GameState != null and not GameState.settings_changed.is_connected(refresh_safe_area_and_scale):
		GameState.settings_changed.connect(refresh_safe_area_and_scale)
	refresh_safe_area_and_scale()


func _exit_tree() -> void:
	set_process(false)
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(refresh_safe_area_and_scale):
		vp.size_changed.disconnect(refresh_safe_area_and_scale)
	if GameState != null and GameState.settings_changed.is_connected(refresh_safe_area_and_scale):
		GameState.settings_changed.disconnect(refresh_safe_area_and_scale)
	_tex_spk_military = null
	_tex_spk_civilian = null
	_style_act_badge = null
	_style_btn = null
	_style_btn_hover = null
	_style_btn_pressed = null
	_style_btn_active = null
	_style_btn_skip = null
	_style_btn_skip_hover = null
	_style_btn_skip_pressed = null
	_style_sub_military = null
	_style_sub_civilian = null
	_style_finale_card = null
	_root = null
	_finale_host = null
	_finale_card = null
	_finale_crest_box = null
	_finale_crest_bg = null
	_finale_star_ico = null
	_finale_title_lbl = null
	_finale_rule_l = null
	_finale_rule_r = null
	_finale_motto_lbl = null
	_finale_coords_lbl = null
	_fade_curtain = null
	_letterbox_top = null
	_letterbox_bottom = null
	_progress_bar = null
	_safe_root = null
	_act_badge_panel = null
	_ico_act_clock = null
	_lbl_act_meta = null
	_ico_act_loc = null
	_lbl_act_loc = null
	_lbl_act_title = null
	_controls_hb = null
	_btn_prev = null
	_btn_pause = null
	_btn_next = null
	_btn_skip = null
	_sub_panel = null
	_sub_header_row = null
	_ico_speaker = null
	_lbl_speaker = null
	_lbl_dialogue = null


# ==============================================================================
# STYLE & UI TREE CONSTRUCTION
# ==============================================================================
func _init_styles_and_icons() -> void:
	_style_act_badge = TacticalHUDWidgets.make_glass_style(
		Color(0.022, 0.068, 0.138, 0.84),
		Color(0.96, 0.78, 0.30, 0.56),
		10, 12.0, 7.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG,
		Color(0.34, 0.84, 0.98, 0.68),
		10, 10.0, 6.0, 1
	)
	_style_btn_hover = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.16, 0.28, 0.92),
		Color(0.54, 0.92, 1.0, 0.88),
		10, 10.0, 6.0, 1
	)
	_style_btn_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.12, 0.34, 0.50, 0.96),
		Color(0.86, 0.98, 1.0, 0.98),
		10, 10.0, 6.0, 1
	)
	_style_btn_active = TacticalHUDWidgets.make_glass_style(
		Color(0.07, 0.22, 0.32, 0.92),
		Color(0.98, 0.82, 0.34, 0.92),
		10, 10.0, 6.0, 2
	)
	_style_btn_skip = TacticalHUDWidgets.make_glass_style(
		Color(0.18, 0.12, 0.03, 0.88),
		TacticalHUDWidgets.BORDER_BRASS,
		10, 12.0, 6.0, 2
	)
	_style_btn_skip_hover = TacticalHUDWidgets.make_glass_style(
		Color(0.28, 0.19, 0.05, 0.94),
		Color(1.0, 0.88, 0.44, 1.0),
		10, 12.0, 6.0, 2
	)
	_style_btn_skip_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.42, 0.28, 0.06, 0.98),
		Color(1.0, 0.96, 0.70, 1.0),
		10, 12.0, 6.0, 2
	)
	_style_sub_military = TacticalHUDWidgets.make_glass_style(
		Color(0.018, 0.052, 0.105, 0.84),
		Color(0.96, 0.78, 0.30, 0.46),
		12, 18.0, 10.0, 1
	)
	_style_sub_civilian = TacticalHUDWidgets.make_glass_style(
		Color(0.018, 0.058, 0.108, 0.84),
		Color(0.36, 0.88, 0.86, 0.50),
		12, 18.0, 10.0, 1
	)
	_style_finale_card = TacticalHUDWidgets.make_glass_style(
		Color(0.014, 0.042, 0.092, 0.84),
		Color(0.96, 0.78, 0.30, 0.62),
		18, 34.0, 22.0, 1
	)

	if UIIcons != null:
		_tex_spk_military = UIIcons.get_icon("hq", COL_GOLD_ACCENT)
		_tex_spk_civilian = UIIcons.get_icon("chat", COL_CIVIL_TEAL)


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "CinematicOverlayRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1. Grand Finale Center Emblem & Monumental Title (behind dip-to-black curtain so Act 12 fade-out covers it smoothly)
	_build_finale_screen()

	# 2. Dip-to-Black Transition Curtain (covers 3D world & finale while keeping controls & progress bar visible/tappable!)
	_fade_curtain = ColorRect.new()
	_fade_curtain.name = "DipToBlackCurtain"
	_fade_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_curtain.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_curtain.visible = false
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_curtain)

	# 3. Widescreen 2.39:1 Letterbox Bars + 1px Warm Gold Hairline Borders
	_letterbox_top = ColorRect.new()
	_letterbox_top.name = "LetterboxTop"
	_letterbox_top.anchor_left = 0.0
	_letterbox_top.anchor_top = 0.0
	_letterbox_top.anchor_right = 1.0
	_letterbox_top.anchor_bottom = 0.0
	_letterbox_top.offset_top = 0.0
	_letterbox_top.offset_bottom = 58.0
	_letterbox_top.color = COL_BAR_BG
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_letterbox_top)

	var top_hair := ColorRect.new()
	top_hair.name = "TopGoldHairline"
	top_hair.anchor_left = 0.0
	top_hair.anchor_top = 1.0
	top_hair.anchor_right = 1.0
	top_hair.anchor_bottom = 1.0
	top_hair.offset_top = -1.0
	top_hair.offset_bottom = 0.0
	top_hair.color = COL_GOLD_HAIRLINE
	top_hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_top.add_child(top_hair)

	_letterbox_bottom = ColorRect.new()
	_letterbox_bottom.name = "LetterboxBottom"
	_letterbox_bottom.anchor_left = 0.0
	_letterbox_bottom.anchor_top = 1.0
	_letterbox_bottom.anchor_right = 1.0
	_letterbox_bottom.anchor_bottom = 1.0
	_letterbox_bottom.offset_top = -58.0
	_letterbox_bottom.offset_bottom = 0.0
	_letterbox_bottom.color = COL_BAR_BG
	_letterbox_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_letterbox_bottom)

	var bot_hair := ColorRect.new()
	bot_hair.name = "BottomGoldHairline"
	bot_hair.anchor_left = 0.0
	bot_hair.anchor_top = 0.0
	bot_hair.anchor_right = 1.0
	bot_hair.anchor_bottom = 0.0
	bot_hair.offset_top = 0.0
	bot_hair.offset_bottom = 1.0
	bot_hair.color = COL_GOLD_HAIRLINE
	bot_hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_bottom.add_child(bot_hair)

	# 4. Slim Brass-Gold Progress Bar with 12 Act Dividers (inside bottom letterbox, safe-area inset)
	_progress_bar = CinematicProgressBar.new()
	_progress_bar.name = "CinematicProgressBar"
	_progress_bar.anchor_left = 0.0
	_progress_bar.anchor_top = 0.0
	_progress_bar.anchor_right = 1.0
	_progress_bar.anchor_bottom = 0.0
	_letterbox_bottom.add_child(_progress_bar)

	# 5. iOS Landscape Safe-Area Container for Act Badge, Control Cluster & Dialogue Subtitles
	_safe_root = Control.new()
	_safe_root.name = "SafeAreaRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_safe_root)

	_build_act_badge()
	_build_control_cluster()
	_build_subtitle_box()


func _build_act_badge() -> void:
	_act_badge_panel = PanelContainer.new()
	_act_badge_panel.name = "ActInfoBadge"
	_act_badge_panel.anchor_left = 0.0
	_act_badge_panel.anchor_top = 0.0
	_act_badge_panel.anchor_right = 0.0
	_act_badge_panel.anchor_bottom = 0.0
	_act_badge_panel.offset_left = 0.0
	_act_badge_panel.offset_top = 56.0
	_act_badge_panel.offset_right = 440.0
	_act_badge_panel.offset_bottom = 112.0
	_act_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_badge_panel.add_theme_stylebox_override("panel", _style_act_badge)
	_safe_root.add_child(_act_badge_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_badge_panel.add_child(hb)

	# Vertical warm gold accent bar
	var accent_bar := ColorRect.new()
	accent_bar.name = "GoldAccentStripe"
	accent_bar.custom_minimum_size = Vector2(3.5, 0.0)
	accent_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	accent_bar.color = COL_GOLD_ACCENT
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(accent_bar)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	# Top micro-line: Clock icon + Act/Time + GPS icon + Location tag
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 5)
	meta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(meta_row)

	if UIIcons != null:
		_ico_act_clock = UIIcons.make_icon_rect("clock", 13, COL_GOLD_ACCENT)
		_ico_act_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		meta_row.add_child(_ico_act_clock)

	_lbl_act_meta = Label.new()
	_lbl_act_meta.name = "LblActMeta"
	_lbl_act_meta.text = "HỒI 1/12 · 05:45"
	_lbl_act_meta.add_theme_font_size_override("font_size", 12)
	_lbl_act_meta.add_theme_color_override("font_color", COL_GOLD_ACCENT)
	_lbl_act_meta.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_lbl_act_meta.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_act_meta.add_theme_constant_override("shadow_offset_y", 1)
	_lbl_act_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_row.add_child(_lbl_act_meta)

	if UIIcons != null:
		_ico_act_loc = UIIcons.make_icon_rect("gps", 13, Color(0.46, 0.92, 1.0))
		_ico_act_loc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_ico_act_loc.visible = false
		meta_row.add_child(_ico_act_loc)

	_lbl_act_loc = Label.new()
	_lbl_act_loc.name = "LblActLocation"
	_lbl_act_loc.text = ""
	_lbl_act_loc.visible = false
	_lbl_act_loc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_act_loc.clip_text = true
	_lbl_act_loc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_act_loc.add_theme_font_size_override("font_size", 12)
	_lbl_act_loc.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
	_lbl_act_loc.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_lbl_act_loc.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_act_loc.add_theme_constant_override("shadow_offset_y", 1)
	_lbl_act_loc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_row.add_child(_lbl_act_loc)

	# Main bold act title
	_lbl_act_title = Label.new()
	_lbl_act_title.name = "LblActTitle"
	_lbl_act_title.text = "TRƯỜNG SA: MỘT NGÀY TRÊN ĐẢO TIỀN TIÊU"
	_lbl_act_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_act_title.custom_minimum_size = Vector2(120.0, 0.0)
	_lbl_act_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_act_title.max_lines_visible = 2
	_lbl_act_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_act_title.add_theme_font_size_override("font_size", 15)
	_lbl_act_title.add_theme_color_override("font_color", COL_TEXT_WHITE)
	_lbl_act_title.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_lbl_act_title.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_act_title.add_theme_constant_override("shadow_offset_y", 1)
	_lbl_act_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_lbl_act_title)


func _make_ctrl_btn(
	btn_name: String,
	text_val: String,
	min_sz: Vector2,
	style_norm: StyleBox,
	style_hov: StyleBox,
	style_prs: StyleBox,
	text_col: Color,
	icon_id: String,
	icon_tint: Color,
	action_id: int
) -> Button:
	var b := Button.new()
	b.name = btn_name
	b.focus_mode = Control.FOCUS_NONE
	b.text = text_val
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", style_norm)
	b.add_theme_stylebox_override("hover", style_hov)
	b.add_theme_stylebox_override("pressed", style_prs)
	if UIIcons != null and not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 16, icon_tint)
	b.pressed.connect(func() -> void:
		_trigger_action(action_id)
	)
	return b


func _build_control_cluster() -> void:
	_controls_hb = HBoxContainer.new()
	_controls_hb.name = "TopRightControls"
	_controls_hb.anchor_left = 1.0
	_controls_hb.anchor_top = 0.0
	_controls_hb.anchor_right = 1.0
	_controls_hb.anchor_bottom = 0.0
	_controls_hb.offset_left = -456.0
	_controls_hb.offset_top = 56.0
	_controls_hb.offset_right = 0.0
	_controls_hb.offset_bottom = 102.0
	_controls_hb.alignment = BoxContainer.ALIGNMENT_END
	_controls_hb.add_theme_constant_override("separation", 6)
	_controls_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_controls_hb)

	_btn_prev = _make_ctrl_btn(
		"BtnPrevAct", "<< TRƯỚC", Vector2(104.0, 46.0),
		_style_btn, _style_btn_hover, _style_btn_pressed,
		Color(0.92, 0.98, 1.0), "arrow_left", Color(0.56, 0.92, 1.0),
		ACT_PREV
	)
	_controls_hb.add_child(_btn_prev)

	_btn_pause = _make_ctrl_btn(
		"BtnPauseToggle", "TẠM DỪNG", Vector2(116.0, 46.0),
		_style_btn, _style_btn_hover, _style_btn_pressed,
		Color(0.94, 0.99, 1.0), "pause", Color(0.76, 0.96, 1.0),
		ACT_PAUSE
	)
	_controls_hb.add_child(_btn_pause)

	_btn_next = _make_ctrl_btn(
		"BtnNextAct", "TIẾP >>", Vector2(96.0, 46.0),
		_style_btn, _style_btn_hover, _style_btn_pressed,
		Color(0.92, 0.98, 1.0), "arrow_right", Color(0.56, 0.92, 1.0),
		ACT_NEXT
	)
	_controls_hb.add_child(_btn_next)

	_btn_skip = _make_ctrl_btn(
		"BtnSkipIntro", "BỎ QUA", Vector2(104.0, 46.0),
		_style_btn_skip, _style_btn_skip_hover, _style_btn_skip_pressed,
		Color(1.0, 0.92, 0.56), "fast_forward", COL_GOLD_ACCENT,
		ACT_SKIP
	)
	_controls_hb.add_child(_btn_skip)


func _build_subtitle_box() -> void:
	_sub_panel = PanelContainer.new()
	_sub_panel.name = "DialogueSubtitleCard"
	_sub_panel.visible = false
	_sub_panel.anchor_left = 0.5
	_sub_panel.anchor_top = 1.0
	_sub_panel.anchor_right = 0.5
	_sub_panel.anchor_bottom = 1.0
	_sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub_panel.offset_left = -380.0
	_sub_panel.offset_right = 380.0
	_sub_panel.offset_top = -126.0
	_sub_panel.offset_bottom = -62.0
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_panel.add_theme_stylebox_override("panel", _style_sub_military)
	_safe_root.add_child(_sub_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_panel.add_child(vb)

	_sub_header_row = HBoxContainer.new()
	_sub_header_row.name = "SpeakerHeaderRow"
	_sub_header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sub_header_row.add_theme_constant_override("separation", 6)
	_sub_header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_sub_header_row)

	_ico_speaker = TextureRect.new()
	_ico_speaker.texture = _tex_spk_military
	_ico_speaker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ico_speaker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ico_speaker.custom_minimum_size = Vector2(15.0, 15.0)
	_ico_speaker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ico_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_header_row.add_child(_ico_speaker)

	_lbl_speaker = Label.new()
	_lbl_speaker.name = "LblSpeaker"
	_lbl_speaker.text = ""
	_lbl_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_speaker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_speaker.add_theme_font_size_override("font_size", 13)
	_lbl_speaker.add_theme_color_override("font_color", COL_GOLD_ACCENT)
	_lbl_speaker.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_lbl_speaker.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_speaker.add_theme_constant_override("shadow_offset_y", 1)
	_lbl_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_header_row.add_child(_lbl_speaker)

	_lbl_dialogue = Label.new()
	_lbl_dialogue.name = "LblDialogueLine"
	_lbl_dialogue.text = ""
	_lbl_dialogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_dialogue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dialogue.add_theme_font_size_override("font_size", 16)
	_lbl_dialogue.add_theme_color_override("font_color", COL_TEXT_WHITE)
	_lbl_dialogue.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_lbl_dialogue.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_dialogue.add_theme_constant_override("shadow_offset_y", 2)
	_lbl_dialogue.add_theme_constant_override("shadow_outline_size", 2)
	_lbl_dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_lbl_dialogue)


func _build_finale_screen() -> void:
	_finale_host = Control.new()
	_finale_host.name = "GrandFinaleHost"
	_finale_host.visible = false
	_finale_host.modulate.a = 0.0
	_finale_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finale_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_finale_host)

	var center := CenterContainer.new()
	center.name = "FinaleCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_host.add_child(center)

	_finale_card = PanelContainer.new()
	_finale_card.name = "GrandFinaleCard"
	_finale_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_card.add_theme_stylebox_override("panel", _style_finale_card)
	center.add_child(_finale_card)

	_finale_vb = VBoxContainer.new()
	_finale_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_finale_vb.add_theme_constant_override("separation", 10)
	_finale_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_card.add_child(_finale_vb)
	var vb := _finale_vb

	# Ceremonial gold-ringed naval emblem with 56px Golden Star vector icon
	var crest_center := CenterContainer.new()
	crest_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(crest_center)

	_finale_crest_box = Control.new()
	_finale_crest_box.name = "NavalCrestBox"
	_finale_crest_box.custom_minimum_size = Vector2(82.0, 82.0)
	_finale_crest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_center.add_child(_finale_crest_box)

	_finale_crest_bg = FinaleCrestBackdrop.new()
	_finale_crest_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finale_crest_box.add_child(_finale_crest_bg)

	var star_center := CenterContainer.new()
	star_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	star_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_crest_box.add_child(star_center)

	if UIIcons != null:
		_finale_star_ico = UIIcons.make_icon_rect("star", 56, COL_GOLD_BRIGHT)
		star_center.add_child(_finale_star_ico)

	# Monumental Game Title
	_finale_title_lbl = Label.new()
	_finale_title_lbl.name = "LblFinaleTitle"
	_finale_title_lbl.text = "TRƯỜNG SA: CHỈ HUY TRƯỞNG"
	_finale_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finale_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finale_title_lbl.add_theme_font_size_override("font_size", 34)
	_finale_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_finale_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_finale_title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_finale_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_finale_title_lbl.add_theme_constant_override("shadow_outline_size", 3)
	_finale_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_finale_title_lbl)

	# Gold Divider Rule with center accent star dot
	var rule_row := HBoxContainer.new()
	rule_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rule_row.add_theme_constant_override("separation", 10)
	rule_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(rule_row)

	_finale_rule_l = ColorRect.new()
	_finale_rule_l.custom_minimum_size = Vector2(128.0, 2.0)
	_finale_rule_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_finale_rule_l.color = Color(0.98, 0.80, 0.28, 0.86)
	_finale_rule_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.add_child(_finale_rule_l)

	if UIIcons != null:
		var mini_star := UIIcons.make_icon_rect("star", 14, COL_GOLD_BRIGHT)
		mini_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rule_row.add_child(mini_star)

	_finale_rule_r = ColorRect.new()
	_finale_rule_r.custom_minimum_size = Vector2(128.0, 2.0)
	_finale_rule_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_finale_rule_r.color = Color(0.98, 0.80, 0.28, 0.86)
	_finale_rule_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.add_child(_finale_rule_r)

	# Heroic Motto
	_finale_motto_lbl = Label.new()
	_finale_motto_lbl.name = "LblFinaleMotto"
	_finale_motto_lbl.text = "VỮNG TAY SÚNG · CHẮC TAY LÁI · BẢO VỆ BIỂN ĐẢO TỔ QUỐC"
	_finale_motto_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finale_motto_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finale_motto_lbl.add_theme_font_size_override("font_size", 15)
	_finale_motto_lbl.add_theme_color_override("font_color", Color(0.99, 0.86, 0.38))
	_finale_motto_lbl.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_finale_motto_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_finale_motto_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_finale_motto_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_finale_motto_lbl)

	# Island Coordinates Subtitle
	_finale_coords_lbl = Label.new()
	_finale_coords_lbl.name = "LblFinaleCoords"
	_finale_coords_lbl.text = "ĐẢO TRƯỜNG SA LỚN · 08°38'30\"B - 111°55'55\"Đ"
	_finale_coords_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finale_coords_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finale_coords_lbl.add_theme_font_size_override("font_size", 13)
	_finale_coords_lbl.add_theme_color_override("font_color", COL_TEXT_SUB)
	_finale_coords_lbl.add_theme_color_override("font_shadow_color", COL_SHADOW)
	_finale_coords_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_finale_coords_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_finale_coords_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_finale_coords_lbl)


# ==============================================================================
# PUBLIC API CONTRACT
# ==============================================================================
func show_overlay(total_duration: float = 180.0, total_acts: int = 12) -> void:
	_total_duration = maxf(total_duration, 1.0)
	_total_acts = maxi(total_acts, 1)
	_is_paused = false

	_fade_alpha = 0.0
	_fade_start_alpha = 0.0
	_fade_target_alpha = 0.0
	_fade_elapsed = 0.0
	_fade_active = false
	if _fade_curtain != null:
		_fade_curtain.color.a = 0.0
		_fade_curtain.visible = false

	_finale_alpha = 0.0
	_finale_target_alpha = 0.0
	if _finale_host != null:
		_finale_host.modulate.a = 0.0
		_finale_host.visible = false
	if _finale_card != null:
		_finale_card.scale = Vector2.ONE

	_sub_alpha = 0.0
	_sub_target_alpha = 0.0
	_sub_last_line = ""
	if _sub_panel != null:
		_sub_panel.modulate.a = 0.0
		_sub_panel.visible = false

	_act_anim_t = 1.0
	_act_anim_active = false
	if _act_badge_panel != null:
		_act_badge_panel.modulate.a = 1.0

	if _progress_bar != null:
		_progress_bar.reset_bar(_total_duration, _total_acts)

	_apply_pause_button_visual()
	refresh_safe_area_and_scale()

	_root_alpha = 0.0
	_root_target_alpha = 1.0
	# Keep _root opaque so _fade_curtain renders solid black on Frame 0 (zero bright flash!);
	# smoothly fade only the HUD chrome (letterboxes + safe-area controls/badges).
	if _root != null:
		_root.modulate.a = 1.0
	if _letterbox_top != null:
		_letterbox_top.modulate.a = 0.0
	if _letterbox_bottom != null:
		_letterbox_bottom.modulate.a = 0.0
	if _safe_root != null:
		_safe_root.modulate.a = 0.0
	visible = true
	set_process(true)


func hide_overlay() -> void:
	_fade_active = false
	_fade_alpha = 0.0
	_fade_target_alpha = 0.0
	if _fade_curtain != null:
		_fade_curtain.color.a = 0.0
		_fade_curtain.visible = false

	_finale_alpha = 0.0
	_finale_target_alpha = 0.0
	if _finale_host != null:
		_finale_host.modulate.a = 0.0
		_finale_host.visible = false
	if _finale_card != null:
		_finale_card.scale = Vector2.ONE

	_sub_alpha = 0.0
	_sub_target_alpha = 0.0
	_sub_last_line = ""
	if _sub_panel != null:
		_sub_panel.modulate.a = 0.0
		_sub_panel.visible = false

	_act_anim_active = false
	_act_anim_t = 1.0
	_is_paused = false
	_root_alpha = 0.0
	_root_target_alpha = 0.0
	visible = false
	set_process(false)


func set_act_info(act_idx: int, total_acts: int, time_label: String, title: String, location_tag: String = "") -> void:
	var safe_total := maxi(total_acts, 1)
	var safe_idx := clampi(act_idx, 1, safe_total)
	_total_acts = safe_total

	if _lbl_act_meta != null:
		var clean_time := time_label.strip_edges()
		if clean_time.is_empty():
			_lbl_act_meta.text = "HỒI %d/%d" % [safe_idx, safe_total]
		else:
			_lbl_act_meta.text = "HỒI %d/%d · %s" % [safe_idx, safe_total, clean_time]

	var clean_loc := location_tag.strip_edges()
	var has_loc := not clean_loc.is_empty()
	if _ico_act_loc != null:
		_ico_act_loc.visible = has_loc
	if _lbl_act_loc != null:
		_lbl_act_loc.visible = has_loc
		_lbl_act_loc.text = clean_loc

	if _lbl_act_title != null:
		_lbl_act_title.text = title.strip_edges()

	if _act_badge_panel != null:
		_act_badge_panel.offset_bottom = _act_badge_panel.offset_top + (52.0 if _layout_tier <= 0 else 48.0)
	_recompute_act_badge_width()

	# Smooth horizontal slide + alpha fade-in (zero allocations in _process)
	_act_anim_t = 0.0
	_act_anim_active = true
	if _act_badge_panel != null:
		_act_badge_panel.modulate.a = 0.0
		_act_badge_panel.offset_left = _badge_base_x - 10.0
		_act_badge_panel.offset_right = _badge_base_x - 10.0 + _badge_target_w


func set_dialogue(speaker: String, role_tag: String, line: String, is_military: bool = true) -> void:
	var clean_line := line.strip_edges()
	if clean_line.is_empty():
		_sub_target_alpha = 0.0
		_sub_last_line = ""
		return

	var clean_spk := speaker.strip_edges()
	var clean_role := role_tag.strip_edges()
	var has_header := (not clean_spk.is_empty()) or (not clean_role.is_empty())

	if _sub_is_military != is_military:
		_sub_is_military = is_military
		if _sub_panel != null:
			_sub_panel.add_theme_stylebox_override("panel", _style_sub_military if is_military else _style_sub_civilian)

	if _sub_header_row != null:
		_sub_header_row.visible = has_header
	if _ico_speaker != null:
		_ico_speaker.texture = _tex_spk_military if is_military else _tex_spk_civilian
	if _lbl_speaker != null:
		if not clean_spk.is_empty() and not clean_role.is_empty():
			_lbl_speaker.text = "%s  ·  %s" % [clean_spk, clean_role]
		elif not clean_spk.is_empty():
			_lbl_speaker.text = clean_spk
		else:
			_lbl_speaker.text = clean_role
		_lbl_speaker.add_theme_color_override("font_color", COL_GOLD_ACCENT if is_military else COL_CIVIL_TEAL)

	if _lbl_dialogue != null:
		_lbl_dialogue.text = clean_line

	if _sub_panel != null:
		_sub_panel.offset_top = _sub_panel.offset_bottom - 48.0
		_sub_panel.visible = true
		if clean_line != _sub_last_line:
			_sub_alpha = minf(_sub_alpha, 0.25)
			_sub_panel.modulate.a = _sub_alpha
	_sub_last_line = clean_line
	_sub_target_alpha = 1.0


func request_fade(target_alpha: float, duration_sec: float = 0.35) -> void:
	var clamped := clampf(target_alpha, 0.0, 1.0)
	if duration_sec <= 0.005:
		_fade_alpha = clamped
		_fade_start_alpha = clamped
		_fade_target_alpha = clamped
		_fade_elapsed = 0.0
		_fade_active = false
		if _fade_curtain != null:
			_fade_curtain.color.a = _fade_alpha
			_fade_curtain.visible = (_fade_alpha > 0.002)
		return
	_fade_start_alpha = _fade_alpha
	_fade_target_alpha = clamped
	_fade_duration = maxf(duration_sec, 0.01)
	_fade_elapsed = 0.0
	_fade_active = true
	if _fade_curtain != null and (clamped > 0.002 or _fade_alpha > 0.002):
		_fade_curtain.visible = true


func set_finale_visible(visible_flag: bool) -> void:
	_finale_target_alpha = 1.0 if visible_flag else 0.0
	if visible_flag and _finale_host != null:
		_finale_host.visible = true
		if _finale_card != null:
			_finale_card.pivot_offset = _finale_card.size * 0.5


func set_progress(elapsed_sec: float, total_sec: float, current_act_idx: int, act_boundaries: PackedFloat32Array = PackedFloat32Array()) -> void:
	if _progress_bar != null:
		_progress_bar.update_progress(elapsed_sec, total_sec, current_act_idx, act_boundaries)


func set_paused_state(is_paused: bool) -> void:
	_is_paused = is_paused
	_apply_pause_button_visual()
	if _progress_bar != null:
		_progress_bar.set_paused(is_paused)


func refresh_safe_area_and_scale() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	const BASE_PAD: float = 10.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, BASE_PAD)

	var safe_l := _safe_root.offset_left
	var safe_t := _safe_root.offset_top
	var safe_r := -_safe_root.offset_right
	var safe_b := -_safe_root.offset_bottom
	var raw_t := maxf(0.0, safe_t - BASE_PAD)
	var raw_b := maxf(0.0, safe_b - BASE_PAD)
	var safe_w := maxf(320.0, vp_size.x - safe_l - safe_r)
	var safe_h := maxf(220.0, vp_size.y - safe_t - safe_b)

	# 1. Responsive 2.39:1 letterbox heights (~8.2% on 16:9, trimmed to ~6.4% on ultra-wide 844x390)
	var aspect := vp_size.x / maxf(vp_size.y, 1.0)
	var bar_ratio := lerpf(0.082, 0.064, clampf((aspect - 1.80) / 0.30, 0.0, 1.0))
	var base_bar_h := clampf(roundf(vp_size.y * bar_ratio), 24.0, 66.0)
	var top_bar_h := clampf(maxf(base_bar_h, raw_t + 20.0), 24.0, vp_size.y * 0.105)
	var bot_bar_h := clampf(maxf(base_bar_h, raw_b + 24.0), 28.0, vp_size.y * 0.115)

	if _letterbox_top != null:
		_letterbox_top.offset_bottom = top_bar_h
	if _letterbox_bottom != null:
		_letterbox_bottom.offset_top = -bot_bar_h

	# 2. Progress bar neatly centered inside safe band of bottom letterbox (above iOS home bar!)
	if _progress_bar != null:
		var avail_pb_h := maxf(18.0, bot_bar_h - raw_b - 2.0)
		var pb_h := minf(22.0, avail_pb_h)
		var pb_top := 2.0 + maxf(0.0, (avail_pb_h - pb_h) * 0.5)
		_progress_bar.offset_left = safe_l
		_progress_bar.offset_right = -safe_r
		_progress_bar.offset_top = pb_top
		_progress_bar.offset_bottom = pb_top + pb_h
		_progress_bar.queue_redraw()

	# 3. Top-right 4-button responsive tier + top-left act badge width clamping (GUARANTEED 0px overlap!)
	var next_tier := 0 if safe_w >= 1040.0 else (1 if safe_w >= 780.0 else 2)
	var top_gap := 6.0 if vp_size.y < 460.0 else 8.0
	var top_y_safe := maxf(0.0, top_bar_h + top_gap - safe_t)
	var btn_h := 46.0 if next_tier == 0 else 44.0
	var ctrl_reserve_w := 462.0 if next_tier == 0 else (374.0 if next_tier == 1 else 256.0)
	var gap_between := 16.0 if next_tier == 0 else (14.0 if next_tier == 1 else 12.0)

	if _layout_tier != next_tier:
		_layout_tier = next_tier
		_apply_control_tier(next_tier, btn_h)

	if _controls_hb != null:
		_controls_hb.offset_left = -ctrl_reserve_w
		_controls_hb.offset_right = 0.0
		_controls_hb.offset_top = top_y_safe
		_controls_hb.offset_bottom = top_y_safe + btn_h

	_badge_max_w = clampf(safe_w - ctrl_reserve_w - gap_between, 180.0, 540.0 if next_tier == 0 else (470.0 if next_tier == 1 else 410.0))
	_badge_base_x = 0.0
	if _lbl_act_title != null:
		_lbl_act_title.add_theme_font_size_override("font_size", 15 if next_tier == 0 else (14 if next_tier == 1 else 13))
	if _act_badge_panel != null:
		_act_badge_panel.offset_top = top_y_safe
		_act_badge_panel.offset_bottom = top_y_safe + (54.0 if next_tier == 0 else 50.0)
	_recompute_act_badge_width()

	# 4. Bottom dialogue subtitle card strictly ABOVE bottom letterbox & inside safe width (max ~78%)
	if _sub_panel != null:
		var sub_w := clampf(safe_w * 0.78, minf(300.0, safe_w - 16.0), 860.0)
		var sub_hw := sub_w * 0.5
		var sub_bot_from_screen := bot_bar_h + (8.0 if vp_size.y < 460.0 else 10.0)
		var sub_off_bot := -maxf(4.0, sub_bot_from_screen - safe_b)
		_sub_panel.offset_left = -sub_hw
		_sub_panel.offset_right = sub_hw
		_sub_panel.offset_bottom = sub_off_bot
		_sub_panel.offset_top = sub_off_bot - 52.0
		var dlg_fs := 16 if (next_tier == 0 and vp_size.y >= 580.0) else (14 if vp_size.y >= 440.0 else 13)
		var spk_fs := 13 if next_tier == 0 else 12
		if _lbl_dialogue != null:
			_lbl_dialogue.add_theme_font_size_override("font_size", dlg_fs)
		if _lbl_speaker != null:
			_lbl_speaker.add_theme_font_size_override("font_size", spk_fs)

	# 5. Grand Finale responsive scaling so crest + monumental title fit cleanly between letterboxes
	var open_h := maxf(200.0, minf(safe_h, vp_size.y - top_bar_h - bot_bar_h))
	if _finale_host != null:
		var fin_top_pad := 52.0 if open_h < 420.0 else 6.0
		_finale_host.offset_top = top_bar_h + fin_top_pad
		_finale_host.offset_bottom = -(bot_bar_h + 6.0)
		_finale_host.offset_left = safe_l
		_finale_host.offset_right = -safe_r
	if _finale_card != null:
		var fin_w := clampf(safe_w * 0.76, minf(300.0, safe_w - 16.0), 780.0)
		_finale_card.custom_minimum_size = Vector2(fin_w, 0.0)
		var star_sz := 56 if open_h >= 460.0 else (46 if open_h >= 360.0 else 34)
		var crest_sz := float(star_sz) + (26.0 if open_h >= 380.0 else 18.0)
		var title_fs := 34 if (open_h >= 480.0 and safe_w >= 960.0) else (27 if open_h >= 360.0 else 20)
		var motto_fs := 15 if open_h >= 440.0 else (13 if open_h >= 340.0 else 11)
		var coord_fs := 13 if open_h >= 440.0 else 11
		var rule_w := 128.0 if safe_w >= 960.0 else (96.0 if safe_w >= 720.0 else 64.0)
		if _style_finale_card != null:
			var v_pad := 22.0 if open_h >= 380.0 else 12.0
			var h_pad := 34.0 if safe_w >= 720.0 else 20.0
			_style_finale_card.content_margin_top = v_pad
			_style_finale_card.content_margin_bottom = v_pad
			_style_finale_card.content_margin_left = h_pad
			_style_finale_card.content_margin_right = h_pad
		if _finale_vb != null:
			_finale_vb.add_theme_constant_override("separation", 10 if open_h >= 380.0 else 5)
		if _finale_crest_box != null:
			_finale_crest_box.custom_minimum_size = Vector2(crest_sz, crest_sz)
		if _finale_crest_bg != null:
			_finale_crest_bg.custom_minimum_size = Vector2(crest_sz, crest_sz)
			_finale_crest_bg.queue_redraw()
		if _finale_star_ico != null:
			_finale_star_ico.custom_minimum_size = Vector2(float(star_sz), float(star_sz))
		if _finale_title_lbl != null:
			_finale_title_lbl.add_theme_font_size_override("font_size", title_fs)
		if _finale_motto_lbl != null:
			_finale_motto_lbl.add_theme_font_size_override("font_size", motto_fs)
		if _finale_coords_lbl != null:
			_finale_coords_lbl.add_theme_font_size_override("font_size", coord_fs)
		if _finale_rule_l != null:
			_finale_rule_l.custom_minimum_size = Vector2(rule_w, 2.0)
		if _finale_rule_r != null:
			_finale_rule_r.custom_minimum_size = Vector2(rule_w, 2.0)


func _apply_control_tier(tier: int, btn_h: float) -> void:
	var sep := 6 if tier == 0 else (5 if tier == 1 else 4)
	var fs := 13 if tier == 0 else 12
	var isz := 16 if tier == 0 else 15
	if _controls_hb != null:
		_controls_hb.add_theme_constant_override("separation", sep)

	if _btn_prev != null:
		_btn_prev.text = "<< TRƯỚC" if tier == 0 else ("TRƯỚC" if tier == 1 else "")
		_btn_prev.custom_minimum_size = Vector2(104.0 if tier == 0 else (84.0 if tier == 1 else 46.0), btn_h)
		_btn_prev.add_theme_font_size_override("font_size", fs)
		if UIIcons != null:
			UIIcons.apply_button_icon(_btn_prev, "arrow_left", isz, Color(0.56, 0.92, 1.0))

	if _btn_next != null:
		_btn_next.text = "TIẾP >>" if tier == 0 else ("TIẾP" if tier == 1 else "")
		_btn_next.custom_minimum_size = Vector2(96.0 if tier == 0 else (76.0 if tier == 1 else 46.0), btn_h)
		_btn_next.add_theme_font_size_override("font_size", fs)
		if UIIcons != null:
			UIIcons.apply_button_icon(_btn_next, "arrow_right", isz, Color(0.56, 0.92, 1.0))

	if _btn_skip != null:
		_btn_skip.text = "BỎ QUA"
		_btn_skip.custom_minimum_size = Vector2(104.0 if tier == 0 else (96.0 if tier == 1 else 88.0), btn_h)
		_btn_skip.add_theme_font_size_override("font_size", fs)
		if UIIcons != null:
			UIIcons.apply_button_icon(_btn_skip, "fast_forward", isz, COL_GOLD_ACCENT)

	_apply_pause_button_visual()


func _apply_pause_button_visual() -> void:
	if _btn_pause == null:
		return
	var tier := _layout_tier if _layout_tier >= 0 else 0
	var btn_h := 46.0 if tier == 0 else 44.0
	var fs := 13 if tier == 0 else 12
	var isz := 16 if tier == 0 else 15
	if tier == 0:
		_btn_pause.text = "TIẾP TỤC" if _is_paused else "TẠM DỪNG"
		_btn_pause.custom_minimum_size = Vector2(116.0, btn_h)
	elif tier == 1:
		_btn_pause.text = "TIẾP" if _is_paused else "DỪNG"
		_btn_pause.custom_minimum_size = Vector2(88.0, btn_h)
	else:
		_btn_pause.text = ""
		_btn_pause.custom_minimum_size = Vector2(46.0, btn_h)
	_btn_pause.add_theme_font_size_override("font_size", fs)
	_btn_pause.add_theme_stylebox_override("normal", _style_btn_active if _is_paused else _style_btn)
	_btn_pause.add_theme_color_override("font_color", COL_GOLD_ACCENT if _is_paused else Color(0.94, 0.99, 1.0))
	if UIIcons != null:
		var ico_id := "play" if _is_paused else "pause"
		var ico_col := COL_GOLD_ACCENT if _is_paused else Color(0.76, 0.96, 1.0)
		UIIcons.apply_button_icon(_btn_pause, ico_id, isz, ico_col)


func _recompute_act_badge_width() -> void:
	if _act_badge_panel == null:
		return
	var font := ThemeDB.fallback_font
	var desired_w := 320.0
	if font != null:
		var meta_w := 24.0
		if _lbl_act_meta != null:
			meta_w += font.get_string_size(_lbl_act_meta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if _lbl_act_loc != null and _lbl_act_loc.visible and not _lbl_act_loc.text.is_empty():
			meta_w += 24.0 + font.get_string_size(_lbl_act_loc.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var title_fs := 15 if _layout_tier <= 0 else (14 if _layout_tier == 1 else 13)
		var title_w := 0.0
		if _lbl_act_title != null:
			title_w = font.get_string_size(_lbl_act_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_fs).x
		desired_w = maxf(meta_w, title_w) + 54.0
	var min_w := minf(220.0, _badge_max_w)
	_badge_target_w = clampf(ceilf(desired_w), min_w, _badge_max_w)
	var cur_x := _act_badge_panel.offset_left if _act_anim_active else _badge_base_x
	_act_badge_panel.offset_left = cur_x
	_act_badge_panel.offset_right = cur_x + _badge_target_w


# ==============================================================================
# ZERO-ALLOCATION PER-FRAME ANIMATIONS (_process only runs while visible)
# ==============================================================================
func _process(delta: float) -> void:
	if not visible:
		return

	# 1. Chrome-only smooth fade-in on show_overlay() (never modulates _fade_curtain!)
	if absf(_root_alpha - _root_target_alpha) > 0.001:
		_root_alpha = move_toward(_root_alpha, _root_target_alpha, delta * 3.6)
		if _letterbox_top != null:
			_letterbox_top.modulate.a = _root_alpha
		if _letterbox_bottom != null:
			_letterbox_bottom.modulate.a = _root_alpha
		if _safe_root != null:
			_safe_root.modulate.a = _root_alpha

	# 2. Smooth Dip-to-Black Curtain (smoothstep easing)
	if _fade_active:
		_fade_elapsed += delta
		var u := clampf(_fade_elapsed / _fade_duration, 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		_fade_alpha = lerpf(_fade_start_alpha, _fade_target_alpha, s)
		if u >= 1.0:
			_fade_alpha = _fade_target_alpha
			_fade_active = false
		if _fade_curtain != null:
			_fade_curtain.color.a = _fade_alpha
			_fade_curtain.visible = (_fade_alpha > 0.002)

	# 3. Act Badge smooth slide-in + alpha ease-out (and gentle hide during Grand Finale)
	if _act_anim_active:
		_act_anim_t = minf(1.0, _act_anim_t + delta / 0.42)
		var inv := 1.0 - _act_anim_t
		var ease_out := 1.0 - inv * inv * inv
		if _act_badge_panel != null:
			_act_badge_panel.modulate.a = ease_out * (1.0 - _finale_alpha)
			var cur_x := _badge_base_x - (1.0 - ease_out) * 10.0
			_act_badge_panel.offset_left = cur_x
			_act_badge_panel.offset_right = cur_x + _badge_target_w
		if _act_anim_t >= 1.0:
			_act_anim_active = false

	# 4. Dialogue Subtitle Card smooth fade-in / fade-out
	if absf(_sub_alpha - _sub_target_alpha) > 0.001:
		var spd := 4.4 if _sub_target_alpha > _sub_alpha else 3.6
		_sub_alpha = move_toward(_sub_alpha, _sub_target_alpha, delta * spd)
		if _sub_panel != null:
			_sub_panel.modulate.a = _sub_alpha
			if _sub_alpha <= 0.003 and _sub_target_alpha <= 0.001:
				_sub_alpha = 0.0
				_sub_panel.modulate.a = 0.0
				_sub_panel.visible = false

	# 5. Grand Finale ceremonial fade + gentle scale settle (fades Act Badge out so compact viewports have 0px overlap!)
	if absf(_finale_alpha - _finale_target_alpha) > 0.001:
		var f_spd := 1.25 if _finale_target_alpha > _finale_alpha else 2.4
		_finale_alpha = move_toward(_finale_alpha, _finale_target_alpha, delta * f_spd)
		if _finale_host != null:
			var fs := _finale_alpha * _finale_alpha * (3.0 - 2.0 * _finale_alpha)
			_finale_host.modulate.a = fs
			if _act_badge_panel != null and not _act_anim_active:
				_act_badge_panel.modulate.a = 1.0 - fs
			if _finale_card != null:
				_finale_card.pivot_offset = _finale_card.size * 0.5
				var sc := lerpf(0.96, 1.0, fs)
				_finale_card.scale = Vector2(sc, sc)
			if _finale_alpha <= 0.003 and _finale_target_alpha <= 0.001:
				_finale_alpha = 0.0
				_finale_host.modulate.a = 0.0
				_finale_host.visible = false
				if _act_badge_panel != null and not _act_anim_active:
					_act_badge_panel.modulate.a = 1.0


# ==============================================================================
# KEYBOARD SHORTCUTS & DIRECT iPHONE TOUCH HIT-TESTING (220ms DEBOUNCE)
# ==============================================================================
func _trigger_action(action_id: int) -> void:
	if not visible or action_id < 0 or action_id >= 4:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_action_ms[action_id] < TOUCH_DEBOUNCE_MS:
		return
	_last_action_ms[action_id] = now_ms
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	match action_id:
		ACT_PREV:
			prev_act_requested.emit()
		ACT_PAUSE:
			pause_toggled_requested.emit()
		ACT_NEXT:
			next_act_requested.emit()
		ACT_SKIP:
			skip_requested.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	# 1. Direct real-iPhone multi-touch hit-test for the 4 control buttons (filtering out mouse emulation!)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_last_real_touch_ms = Time.get_ticks_msec()
		if not st.pressed:
			return
		var pos := st.position
		if _btn_skip != null and _btn_skip.is_visible_in_tree() and _btn_skip.get_global_rect().has_point(pos):
			_trigger_action(ACT_SKIP)
			get_viewport().set_input_as_handled()
			return
		if _btn_pause != null and _btn_pause.is_visible_in_tree() and _btn_pause.get_global_rect().has_point(pos):
			_trigger_action(ACT_PAUSE)
			get_viewport().set_input_as_handled()
			return
		if _btn_next != null and _btn_next.is_visible_in_tree() and _btn_next.get_global_rect().has_point(pos):
			_trigger_action(ACT_NEXT)
			get_viewport().set_input_as_handled()
			return
		if _btn_prev != null and _btn_prev.is_visible_in_tree() and _btn_prev.get_global_rect().has_point(pos):
			_trigger_action(ACT_PREV)
			get_viewport().set_input_as_handled()
			return
		return

	# 1b. Block touch-emulated mouse button press/release on real iOS devices so taps >= 220ms never double-fire!
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION or (Time.get_ticks_msec() - _last_real_touch_ms < 1200):
			var pos := mb.position
			if (
				(_btn_skip != null and _btn_skip.is_visible_in_tree() and _btn_skip.get_global_rect().has_point(pos))
				or (_btn_pause != null and _btn_pause.is_visible_in_tree() and _btn_pause.get_global_rect().has_point(pos))
				or (_btn_next != null and _btn_next.is_visible_in_tree() and _btn_next.get_global_rect().has_point(pos))
				or (_btn_prev != null and _btn_prev.is_visible_in_tree() and _btn_prev.get_global_rect().has_point(pos))
			):
				get_viewport().set_input_as_handled()
				return

	# 2. Keyboard shortcuts (consumed strictly while overlay is visible so title/gameplay never receives them!)
	if event is InputEventKey:
		var ke := event as InputEventKey
		var kc := ke.keycode
		if kc == KEY_ESCAPE or kc == KEY_SPACE or kc == KEY_LEFT or kc == KEY_RIGHT:
			if ke.pressed and not ke.echo:
				match kc:
					KEY_ESCAPE:
						_trigger_action(ACT_SKIP)
					KEY_SPACE:
						_trigger_action(ACT_PAUSE)
					KEY_LEFT:
						_trigger_action(ACT_PREV)
					KEY_RIGHT:
						_trigger_action(ACT_NEXT)
			get_viewport().set_input_as_handled()
