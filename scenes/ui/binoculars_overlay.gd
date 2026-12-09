extends CanvasLayer
class_name BinocularsOverlay

## Military Naval Binoculars Optical Overlay (`layer = 16`, 0 external textures, 0 3D Draw Calls):
## - Works seamlessly on Truong Sa Island, 30m Lighthouse Balcony, and HQ-179 / CSB 8002 decks & bridges.
## - 2 optical pinhole zoom levels: x2 (39.6 deg FOV) and x4 (20.5 deg FOV), smooth FOV lerp (delta * 10.0),
##   automatic look sensitivity scaling 1.0 / zoom_mult (0.50x at x2, 0.25x at x4) for zero iPhone hand shake.
## - Crisp pure `_draw()` vector optics:
##   * Wide dual-barrel vignette retaining >= 78% clear central viewport (pre-cached quads on resize -> 0 allocs!)
##   * Military mil-dot crosshair reticle (5 / 10 mil graduations) + ship range-estimation stadiametric curve
##   * Top compass ribbon HDG 000..359 + pitch elevation readout ELV +/-XX.X
##   * 10 Hz Laser Rangefinder (RNG) reusing 1 PhysicsRayQueryParameters3D + sea-plane fallback up to 4500m
##   * Automatic 4-degree cone identification of live ships, aircraft, offshore islands & Truong Sa landmarks
## - Bottom-right Safe-Area touch controls (x2/x4, Chup Anh, Dong) + drag-anywhere camera panning.
## - Strictly 0 Unicode emojis or non-ASCII arrows; complete cleanup & FOV restore in _exit_tree().

signal binoculars_opened
signal binoculars_closed
signal photo_requested
signal look_dragged(delta_px: Vector2)

const FOV_2X: float = 39.6
const FOV_4X: float = 20.5
const FOV_LERP_SPEED: float = 10.0
const RANGEFINDER_INTERVAL_SEC: float = 0.10
const MAX_RANGE_M: float = 4500.0
const CONE_HALF_ANGLE_RAD: float = 0.06981317  # 4.0 deg
const MAX_TARGET_ANG_BONUS_RAD: float = 0.05235988  # +3.0 deg cap for huge ships/islands
const MIN_OUTDOOR_FAR_M: float = 11000.0

## Static archipelago & Truong Sa landmark atlas for 4-deg cone auto-identification (0 per-frame allocs!)
const BINOCULAR_LANDMARKS: Array[Dictionary] = [
	{"name": "Nhà Giàn DK1/15", "pos": Vector3(1555.0, 14.0, 1315.0), "rad": 48.0, "min_d": 35.0},
	{"name": "Đảo Song Tử Tây (Hải Đăng 36m)", "pos": Vector3(-720.0, 14.0, -1650.0), "rad": 95.0, "min_d": 80.0},
	{"name": "Đảo Sinh Tồn", "pos": Vector3(1320.0, 10.0, 340.0), "rad": 85.0, "min_d": 70.0},
	{"name": "Đảo Nam Yết", "pos": Vector3(-1350.0, 10.0, -280.0), "rad": 90.0, "min_d": 75.0},
	{"name": "Đảo Đá Lớn", "pos": Vector3(2850.0, 18.0, -2450.0), "rad": 185.0, "min_d": 120.0},
	{"name": "Đảo Đá Tây", "pos": Vector3(-2950.0, 14.0, 1450.0), "rad": 120.0, "min_d": 95.0},
	{"name": "Đảo An Bang (Hải Đăng Cổ)", "pos": Vector3(3250.0, 16.0, 2150.0), "rad": 105.0, "min_d": 85.0},
	{"name": "Giàn Khoan ĐẠI HÙNG-TS", "pos": Vector3(220.0, 22.0, 2620.0), "rad": 54.0, "min_d": 35.0},
	{"name": "FSO Trường Sa-01", "pos": Vector3(550.0, 8.0, 2710.0), "rad": 42.0, "min_d": 32.0},
	{"name": "Trụ Sở Dầu Khí Biển Đông", "pos": Vector3(120.0, 6.0, -215.0), "rad": 20.0, "min_d": 22.0},
	{"name": "Hải Đăng Trường Sa (30m)", "pos": Vector3(216.0, 18.0, -138.0), "rad": 16.0, "min_d": 22.0},
	{"name": "Cầu Cảng Kỳ Hạm HQ-179", "pos": Vector3(411.0, 4.5, 65.0), "rad": 36.0, "min_d": 28.0},
	{"name": "Quân Cảng Trường Sa", "pos": Vector3(110.0, 4.0, 40.0), "rad": 42.0, "min_d": 35.0},
	{"name": "Cột Mốc Chủ Quyền Trường Sa", "pos": Vector3(0.0, 7.0, -138.0), "rad": 16.0, "min_d": 18.0},
	{"name": "Sở Chỉ Huy Đảo Trường Sa", "pos": Vector3(0.0, 8.0, -218.0), "rad": 24.0, "min_d": 24.0},
	{"name": "Tháp Không Lưu ATC & Đường Băng 09/27", "pos": Vector3(46.0, 14.0, -274.0), "rad": 32.0, "min_d": 28.0},
	{"name": "Hầm Chỉ Huy Cảnh Báo Sớm AEW&C", "pos": Vector3(-20.0, 8.0, -380.0), "rad": 24.0, "min_d": 24.0},
	{"name": "Trận Địa S-400 Tây Bắc", "pos": Vector3(-221.0, 9.0, -280.0), "rad": 24.0, "min_d": 24.0},
	{"name": "Trận Địa S-400 Đông Bắc", "pos": Vector3(221.0, 9.0, -278.0), "rad": 24.0, "min_d": 24.0},
	{"name": "Trận Địa Bastion-P", "pos": Vector3(169.0, 6.0, -134.0), "rad": 22.0, "min_d": 22.0},
	{"name": "Căn Cứ Lữ Đoàn HQĐB 147", "pos": Vector3(196.0, 8.0, -214.0), "rad": 32.0, "min_d": 28.0},
	{"name": "Âu Tàu Ngư Dân Trường Sa", "pos": Vector3(-174.0, 5.0, -120.0), "rad": 30.0, "min_d": 28.0},
	{"name": "Kho Hậu Cần & Tiếp Tế Trường Sa", "pos": Vector3(44.0, 6.0, -128.0), "rad": 20.0, "min_d": 22.0},
	{"name": "Chùa Trường Sa Lớn", "pos": Vector3(118.0, 8.0, -192.0), "rad": 20.0, "min_d": 22.0},
	{"name": "Đảo Trường Sa Lớn", "pos": Vector3(0.0, 8.0, -200.0), "rad": 210.0, "min_d": 380.0},
]

var _is_open: bool = false
var _zoom_4x: bool = false
var _target_fov: float = FOV_2X
var _current_fov: float = FOV_2X
var _saved_fov: float = 72.0
var _saved_far: float = 11000.0
var _context_label: String = ""

var _target_cam: Camera3D = null
var _look_owner: Node = null
var _owner_has_is_swimming: bool = false
var _owner_has_is_bino_active: bool = false

var _optic_canvas: _BinocularsOpticsCanvas = null
var _safe_root: Control = null
var _controls_bar: HBoxContainer = null
var _btn_zoom: Button = null
var _btn_photo: Button = null
var _btn_close: Button = null

var _style_btn: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null

# Reusable physics raycast & live target cache (zero per-frame heap allocations!)
var _ray_query: PhysicsRayQueryParameters3D = null
var _exclude_rids: Array[RID] = []
var _live_targets: Array[Dictionary] = []
var _range_accum: float = 0.0

# Live telemetry pushed to vector canvas
var _hdg_deg: float = 0.0
var _elv_deg: float = 0.0
var _rng_m: float = -1.0
var _rng_is_sea: bool = false
var _target_name: String = ""
var _target_dist_m: float = -1.0

# Panning state (touch + desktop mouse, filtering DEVICE_ID_EMULATION)
var _drag_touch_id: int = -1
var _mouse_dragging: bool = false


func _ready() -> void:
	name = "BinocularsOverlay"
	layer = 16
	visible = false

	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collide_with_areas = false
	_ray_query.collide_with_bodies = true
	_ray_query.collision_mask = 1 | 2 | 4 | 8

	_init_styles()
	_build_ui()

	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_refresh_layout):
		vp.size_changed.connect(_refresh_layout)
	if GameState != null and not GameState.settings_changed.is_connected(_refresh_layout):
		GameState.settings_changed.connect(_refresh_layout)

	_refresh_layout()
	set_process(false)
	set_process_input(false)


func _exit_tree() -> void:
	if _is_open:
		_restore_camera_and_owner_state()
		_is_open = false
		if GameState != null and GameState.has_method("release_mouse_capture"):
			GameState.release_mouse_capture()
		var tree_e: SceneTree = get_tree()
		if tree_e != null:
			tree_e.call_group("exploration_hud", "set_binoculars_open", false)
	_cancel_drag_state()
	_owner_has_is_swimming = false
	_owner_has_is_bino_active = false

	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_refresh_layout):
		vp.size_changed.disconnect(_refresh_layout)
	if GameState != null and GameState.settings_changed.is_connected(_refresh_layout):
		GameState.settings_changed.disconnect(_refresh_layout)
	if _btn_zoom != null and is_instance_valid(_btn_zoom) and _btn_zoom.pressed.is_connected(_on_zoom_pressed):
		_btn_zoom.pressed.disconnect(_on_zoom_pressed)
	if _btn_photo != null and is_instance_valid(_btn_photo) and _btn_photo.pressed.is_connected(_on_photo_pressed):
		_btn_photo.pressed.disconnect(_on_photo_pressed)
	if _btn_close != null and is_instance_valid(_btn_close) and _btn_close.pressed.is_connected(_on_close_pressed):
		_btn_close.pressed.disconnect(_on_close_pressed)
	if _optic_canvas != null and is_instance_valid(_optic_canvas) and _optic_canvas.gui_input.is_connected(_on_optic_gui_input):
		_optic_canvas.gui_input.disconnect(_on_optic_gui_input)

	_live_targets.clear()
	_exclude_rids.clear()
	_ray_query = null
	_target_cam = null
	_look_owner = null
	_optic_canvas = null
	_safe_root = null
	_controls_bar = null
	_btn_zoom = null
	_btn_photo = null
	_btn_close = null
	_style_btn = null
	_style_btn_gold = null
	_style_btn_danger = null
	_style_btn_pressed = null


# ==============================================================================
# PUBLIC API
# ==============================================================================

func open_binoculars(
	target_cam: Camera3D,
	look_owner: Node,
	context_label: String = "",
	start_zoom_4x: bool = false
) -> void:
	if target_cam == null or not is_instance_valid(target_cam):
		return
	if _is_open:
		close_binoculars()

	_target_cam = target_cam
	_look_owner = look_owner
	_context_label = context_label.strip_edges()
	_saved_fov = target_cam.fov
	_saved_far = target_cam.far
	_zoom_4x = start_zoom_4x
	_target_fov = FOV_4X if _zoom_4x else FOV_2X
	_current_fov = target_cam.fov
	_range_accum = RANGEFINDER_INTERVAL_SEC
	_rng_m = -1.0
	_rng_is_sea = false
	_target_name = ""
	_target_dist_m = -1.0

	_owner_has_is_swimming = false
	_owner_has_is_bino_active = false
	if _look_owner != null and is_instance_valid(_look_owner):
		if _look_owner.has_method("set_binoculars_view"):
			_look_owner.call("set_binoculars_view", true, 0.0)
		if _look_owner.has_method("set_look_sensitivity_mult"):
			_look_owner.call("set_look_sensitivity_mult", get_look_sensitivity_mult())
		_owner_has_is_swimming = _look_owner.has_method("is_swimming")
		_owner_has_is_bino_active = _look_owner.has_method("is_binoculars_active")

	if _target_cam != null and is_instance_valid(_target_cam):
		if _target_cam.far < MIN_OUTDOOR_FAR_M:
			_target_cam.far = MIN_OUTDOOR_FAR_M

	_exclude_rids.clear()
	if _look_owner != null and is_instance_valid(_look_owner):
		_collect_collision_rids(_look_owner, _exclude_rids)
	if _ray_query != null:
		_ray_query.exclude = _exclude_rids

	_refresh_live_target_cache()
	if GameState != null and GameState.has_method("release_mouse_capture"):
		GameState.release_mouse_capture()
	_is_open = true
	visible = true
	var tree_o: SceneTree = get_tree()
	if tree_o != null:
		tree_o.call_group("exploration_hud", "set_binoculars_open", true)
	set_process(true)
	set_process_input(true)
	_cancel_drag_state()
	_sync_zoom_button_ui()
	_refresh_layout()
	_update_orientation_readout()
	_sample_rangefinder_and_targets()
	_push_canvas_state()

	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	binoculars_opened.emit()


func close_binoculars() -> void:
	if not _is_open:
		return
	_is_open = false
	_owner_has_is_swimming = false
	_owner_has_is_bino_active = false
	_cancel_drag_state()
	_restore_camera_and_owner_state()
	_live_targets.clear()
	_exclude_rids.clear()
	if _ray_query != null:
		_ray_query.exclude = _exclude_rids
	_target_cam = null
	_look_owner = null
	visible = false
	if GameState != null and GameState.has_method("release_mouse_capture"):
		GameState.release_mouse_capture()
	var tree_c: SceneTree = get_tree()
	if tree_c != null:
		tree_c.call_group("exploration_hud", "set_binoculars_open", false)
	set_process(false)
	set_process_input(false)
	binoculars_closed.emit()


func _collect_collision_rids(root: Node, out_rids: Array[RID]) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is CollisionObject3D:
		var rid: RID = (root as CollisionObject3D).get_rid()
		if rid.is_valid():
			out_rids.append(rid)
	for ch: Node in root.get_children():
		_collect_collision_rids(ch, out_rids)


func is_open() -> bool:
	return _is_open


func toggle_zoom() -> void:
	set_zoom_4x(not _zoom_4x)


func set_zoom_4x(use_4x: bool) -> void:
	if _zoom_4x == use_4x and _is_open:
		return
	_zoom_4x = use_4x
	_target_fov = FOV_4X if _zoom_4x else FOV_2X
	if _is_open and _look_owner != null and is_instance_valid(_look_owner):
		if _look_owner.has_method("set_look_sensitivity_mult"):
			_look_owner.call("set_look_sensitivity_mult", get_look_sensitivity_mult())
	_sync_zoom_button_ui()
	if _is_open:
		_push_canvas_state()
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")


func get_zoom_mult() -> float:
	return 4.0 if _zoom_4x else 2.0


func get_look_sensitivity_mult() -> float:
	return 1.0 / get_zoom_mult()


func _restore_camera_and_owner_state() -> void:
	var owner_restored_view: bool = false
	if _look_owner != null and is_instance_valid(_look_owner):
		if _look_owner.has_method("set_look_sensitivity_mult"):
			_look_owner.call("set_look_sensitivity_mult", 1.0)
		if _look_owner.has_method("set_binoculars_view"):
			_look_owner.call("set_binoculars_view", false, 0.0)
			owner_restored_view = true
	if _target_cam != null and is_instance_valid(_target_cam):
		if not owner_restored_view and _saved_fov > 1.0:
			_target_cam.fov = _saved_fov
		if _saved_far > 1.0:
			_target_cam.far = _saved_far


# ==============================================================================
# UI CONSTRUCTION & SAFE-AREA LAYOUT (0 EXTERNAL TEXTURES, 0 EMOJI)
# ==============================================================================

func _init_styles() -> void:
	_style_btn = TacticalHUDWidgets.make_glass_style(
		Color(0.02, 0.08, 0.14, 0.88), Color(0.28, 0.90, 0.74, 0.80), 10, 10.0, 6.0, 1
	)
	_style_btn_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.18, 0.13, 0.03, 0.90), TacticalHUDWidgets.BORDER_BRASS, 10, 10.0, 6.0, 1
	)
	_style_btn_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.30, 0.08, 0.10, 0.90), TacticalHUDWidgets.BORDER_DANGER, 10, 10.0, 6.0, 1
	)
	_style_btn_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.10, 0.38, 0.44, 0.96), Color(0.84, 1.0, 0.96, 0.98), 10, 10.0, 6.0, 1
	)


func _build_ui() -> void:
	_optic_canvas = _BinocularsOpticsCanvas.new()
	_optic_canvas.name = "BinocularsOpticsCanvas"
	_optic_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_optic_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_optic_canvas.gui_input.connect(_on_optic_gui_input)
	add_child(_optic_canvas)

	_safe_root = Control.new()
	_safe_root.name = "BinocularsSafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	_controls_bar = HBoxContainer.new()
	_controls_bar.name = "BinocularsControlsBar"
	_controls_bar.anchor_left = 1.0
	_controls_bar.anchor_top = 1.0
	_controls_bar.anchor_right = 1.0
	_controls_bar.anchor_bottom = 1.0
	_controls_bar.alignment = BoxContainer.ALIGNMENT_END
	_controls_bar.add_theme_constant_override("separation", 6)
	_controls_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_controls_bar)

	_btn_zoom = TacticalHUDWidgets.make_naval_btn(
		"x2 -> x4",
		Vector2(102.0, 46.0),
		_style_btn,
		_style_btn_pressed,
		Color(0.92, 1.0, 0.96),
		"binoculars",
		Color(0.38, 0.96, 0.80),
		12
	)
	_btn_zoom.name = "BtnBinocularsZoom"
	_btn_zoom.clip_text = true
	_btn_zoom.pressed.connect(_on_zoom_pressed)
	_controls_bar.add_child(_btn_zoom)

	_btn_photo = TacticalHUDWidgets.make_naval_btn(
		"Chụp Ảnh",
		Vector2(108.0, 46.0),
		_style_btn,
		_style_btn_pressed,
		Color(0.94, 0.99, 1.0),
		"camera",
		Color.WHITE,
		12
	)
	_btn_photo.name = "BtnBinocularsPhoto"
	_btn_photo.clip_text = true
	_btn_photo.pressed.connect(_on_photo_pressed)
	_controls_bar.add_child(_btn_photo)

	_btn_close = TacticalHUDWidgets.make_naval_btn(
		"Đóng",
		Vector2(86.0, 46.0),
		_style_btn_danger,
		_style_btn_pressed,
		Color(1.0, 0.93, 0.90),
		"exit",
		Color(1.0, 0.80, 0.76),
		12
	)
	_btn_close.name = "BtnBinocularsClose"
	_btn_close.clip_text = true
	_btn_close.pressed.connect(_on_close_pressed)
	_controls_bar.add_child(_btn_close)


func _sync_zoom_button_ui() -> void:
	if _btn_zoom == null:
		return
	var vp: Viewport = get_viewport()
	var compact: bool = vp != null and vp.get_visible_rect().size.x < 720.0
	if _zoom_4x:
		_btn_zoom.text = "x4" if compact else "x4 -> x2"
		_btn_zoom.add_theme_stylebox_override("normal", _style_btn_gold)
		_btn_zoom.add_theme_stylebox_override("hover", _style_btn_gold)
		UIIcons.apply_button_icon(_btn_zoom, "binoculars", 16 if compact else 18, Color(1.0, 0.88, 0.36))
	else:
		_btn_zoom.text = "x2" if compact else "x2 -> x4"
		_btn_zoom.add_theme_stylebox_override("normal", _style_btn)
		_btn_zoom.add_theme_stylebox_override("hover", _style_btn)
		UIIcons.apply_button_icon(_btn_zoom, "binoculars", 16 if compact else 18, Color(0.38, 0.96, 0.80))


func _refresh_layout() -> void:
	if _safe_root == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return

	var base_pad: float = 8.0 if vp_sz.y < 360.0 else 12.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, base_pad)
	var safe_w: float = maxf(320.0, vp_sz.x - _safe_root.offset_left + _safe_root.offset_right)
	var safe_h: float = maxf(220.0, vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom)
	var compact: bool = (safe_w < 720.0) or (safe_h < 350.0)

	var btn_h: float = 44.0 if compact else 48.0
	var btn_fs: int = 11 if compact else 12
	var ico_sz: int = 15 if compact else 18
	var sep: int = 4 if compact else 6
	var w_zoom: float = 72.0 if compact else 104.0
	var w_photo: float = 92.0 if compact else 112.0
	var w_close: float = 74.0 if compact else 90.0

	if _controls_bar != null:
		_controls_bar.add_theme_constant_override("separation", sep)
		var total_w: float = w_zoom + w_photo + w_close + float(sep * 2) + 4.0
		_controls_bar.offset_left = -total_w
		_controls_bar.offset_top = -(btn_h + 2.0)
		_controls_bar.offset_right = 0.0
		_controls_bar.offset_bottom = -2.0

	if _btn_zoom != null:
		_btn_zoom.custom_minimum_size = Vector2(w_zoom, btn_h)
		_btn_zoom.add_theme_font_size_override("font_size", btn_fs)
	if _btn_photo != null:
		_btn_photo.text = "Ảnh" if safe_w < 580.0 else "Chụp Ảnh"
		_btn_photo.custom_minimum_size = Vector2(w_photo, btn_h)
		_btn_photo.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_photo, "camera", ico_sz, Color.WHITE)
	if _btn_close != null:
		_btn_close.custom_minimum_size = Vector2(w_close, btn_h)
		_btn_close.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_close, "exit", ico_sz, Color(1.0, 0.80, 0.76))

	_sync_zoom_button_ui()

	if _optic_canvas != null:
		_optic_canvas.safe_left = _safe_root.offset_left
		_optic_canvas.safe_top = _safe_root.offset_top
		_optic_canvas.safe_right = absf(_safe_root.offset_right)
		_optic_canvas.safe_bottom = absf(_safe_root.offset_bottom)
		_optic_canvas.controls_reserved_h = btn_h + 10.0
		_optic_canvas.queue_redraw()


# ==============================================================================
# INPUT: SMOOTH DRAG-ANYWHERE PANNING & HOTKEYS (0 DOUBLE-ROTATION)
# ==============================================================================

func _is_overlay_input_paused() -> bool:
	if GameState == null:
		return false
	return (
		GameState.title_screen_open
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or GameState.cinematic_playing
		or GameState.aircraft_observer_open
	)


func _cancel_drag_state() -> void:
	var was_dragging: bool = (_drag_touch_id != -1) or _mouse_dragging
	_drag_touch_id = -1
	_mouse_dragging = false
	if was_dragging and GameState != null:
		GameState.touch_look_active = false


func _is_point_over_controls(pos: Vector2) -> bool:
	if _btn_zoom != null and is_instance_valid(_btn_zoom) and _btn_zoom.is_visible_in_tree():
		if _btn_zoom.get_global_rect().grow(6.0).has_point(pos):
			return true
	if _btn_photo != null and is_instance_valid(_btn_photo) and _btn_photo.is_visible_in_tree():
		if _btn_photo.get_global_rect().grow(6.0).has_point(pos):
			return true
	if _btn_close != null and is_instance_valid(_btn_close) and _btn_close.is_visible_in_tree():
		if _btn_close.get_global_rect().grow(6.0).has_point(pos):
			return true
	return false


func _dispatch_look_delta(delta_px: Vector2) -> void:
	if delta_px.length_squared() <= 0.00001:
		return
	var mult: float = get_look_sensitivity_mult()
	look_dragged.emit(delta_px * mult)
	if _look_owner != null and is_instance_valid(_look_owner):
		if _look_owner.has_method("apply_binoculars_look_delta"):
			_look_owner.call("apply_binoculars_look_delta", delta_px, mult)
		elif _look_owner.has_method("apply_look_delta"):
			if _look_owner.has_method("set_look_sensitivity_mult"):
				_look_owner.call("apply_look_delta", delta_px)
			else:
				_look_owner.call("apply_look_delta", delta_px * mult)
		elif _look_owner.has_method("set_touch_input"):
			_look_owner.call("set_touch_input", Vector2.ZERO, delta_px * mult)


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if _is_overlay_input_paused():
		_cancel_drag_state()
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _is_point_over_controls(st.position):
				return
			if _drag_touch_id == -1:
				_drag_touch_id = st.index
				if GameState != null:
					GameState.touch_look_active = true
				var vp_t: Viewport = get_viewport()
				if vp_t != null:
					vp_t.set_input_as_handled()
		elif st.index == _drag_touch_id:
			_drag_touch_id = -1
			if not _mouse_dragging and GameState != null:
				GameState.touch_look_active = false
			var vp_tr: Viewport = get_viewport()
			if vp_tr != null:
				vp_tr.set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if sd.index == _drag_touch_id:
			var sens: float = GameState.touch_sensitivity if GameState != null else 1.0
			_dispatch_look_delta(sd.relative * sens)
			var vp_d: Viewport = get_viewport()
			if vp_d != null:
				vp_d.set_input_as_handled()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				close_binoculars()
				var vp_k1: Viewport = get_viewport()
				if vp_k1 != null:
					vp_k1.set_input_as_handled()
			elif ke.keycode == KEY_Z or ke.keycode == KEY_SPACE:
				toggle_zoom()
				var vp_k2: Viewport = get_viewport()
				if vp_k2 != null:
					vp_k2.set_input_as_handled()
			elif ke.keycode == KEY_P:
				_on_photo_pressed()
				var vp_k3: Viewport = get_viewport()
				if vp_k3 != null:
					vp_k3.set_input_as_handled()


func _on_optic_gui_input(event: InputEvent) -> void:
	if not _is_open or _is_overlay_input_paused():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_dragging = mb.pressed
			if GameState != null:
				GameState.touch_look_active = _mouse_dragging or (_drag_touch_id != -1)
			if _optic_canvas != null:
				_optic_canvas.accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom_4x(true)
			if _optic_canvas != null:
				_optic_canvas.accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom_4x(false)
			if _optic_canvas != null:
				_optic_canvas.accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _mouse_dragging or (mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)) != 0:
			var sens: float = GameState.touch_sensitivity if GameState != null else 1.0
			_dispatch_look_delta(mm.relative * sens)
			if _optic_canvas != null:
				_optic_canvas.accept_event()


func _on_zoom_pressed() -> void:
	toggle_zoom()


func _on_photo_pressed() -> void:
	photo_requested.emit()


func _on_close_pressed() -> void:
	close_binoculars()


# ==============================================================================
# SIMULATION LOOP: SMOOTH FOV LERP + 10 HZ ZERO-ALLOC LASER RANGEFINDER
# ==============================================================================

func _process(delta: float) -> void:
	if not _is_open:
		return
	if _is_overlay_input_paused():
		close_binoculars()
		return
	if _target_cam == null or not is_instance_valid(_target_cam) or not _target_cam.is_inside_tree():
		close_binoculars()
		return
	if InteriorManager != null and (InteriorManager.is_transitioning or InteriorManager.is_inside_interior):
		close_binoculars()
		return
	if _look_owner != null:
		if not is_instance_valid(_look_owner):
			close_binoculars()
			return
		if _owner_has_is_swimming and bool(_look_owner.call("is_swimming")):
			close_binoculars()
			return
		if _owner_has_is_bino_active and not bool(_look_owner.call("is_binoculars_active")):
			close_binoculars()
			return

	# Smooth optical FOV interpolation (delta * 10.0)
	var next_fov: float = lerpf(_target_cam.fov, _target_fov, clampf(delta * FOV_LERP_SPEED, 0.0, 1.0))
	if absf(next_fov - _target_fov) < 0.02:
		next_fov = _target_fov
	_target_cam.fov = next_fov
	_current_fov = next_fov

	_update_orientation_readout()

	# 10 Hz Laser Rangefinder + 4-degree cone target auto-ID (0 per-frame heap allocs!)
	_range_accum += delta
	if _range_accum >= RANGEFINDER_INTERVAL_SEC:
		_range_accum = 0.0
		_sample_rangefinder_and_targets()

	_push_canvas_state()


func _update_orientation_readout() -> void:
	if _target_cam == null or not is_instance_valid(_target_cam):
		return
	var fwd: Vector3 = -_target_cam.global_transform.basis.z
	var flen_sq: float = fwd.length_squared()
	if flen_sq <= 0.00001:
		return
	fwd /= sqrt(flen_sq)
	_hdg_deg = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var horiz: float = sqrt(fwd.x * fwd.x + fwd.z * fwd.z)
	_elv_deg = rad_to_deg(atan2(fwd.y, maxf(horiz, 0.0001)))


func _refresh_live_target_cache() -> void:
	_live_targets.clear()
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	var seen_ids: Dictionary = {}
	_append_group_targets(tree, "hq179_vessel", "Kỳ Hạm HQ-179 Đinh Tiên Hoàng", 42.0, 6.0, seen_ids)
	_append_group_targets(tree, "hq179_boat", "Xuồng Tàng Hình HQ-179-01", 8.0, 1.5, seen_ids)
	_append_group_targets(tree, "ka27pl_ship_heli", "Trực Thăng Ka-27PL", 9.0, 2.0, seen_ids)
	_append_group_targets(tree, "ssn189_submarine", "Tàu Ngầm Kilo 636 HQ-182", 28.0, 3.0, seen_ids)
	_append_group_targets(tree, "c295_transport", "Máy Bay Vận Tải C-295M 8901", 16.0, 2.0, seen_ids)
	_append_group_targets(tree, "c295_aewc", "Máy Bay C-295 AEW&C 8904", 16.0, 2.0, seen_ids)
	_append_group_targets(tree, "offshore_oil_rig", "Giàn Khoan ĐẠI HÙNG-TS", 54.0, 22.0, seen_ids)
	_append_group_targets(tree, "fso_tanker", "FSO Trường Sa-01", 42.0, 8.0, seen_ids)
	_append_group_targets(tree, "psv_supply_vessel", "PSV Trường Sa-09", 24.0, 4.5, seen_ids)

	for v: Node in tree.get_nodes_in_group("interactable_vehicles"):
		if not (v is Node3D) or not is_instance_valid(v):
			continue
		var iid: int = v.get_instance_id()
		if seen_ids.has(iid):
			continue
		seen_ids[iid] = true
		var n_lo: String = v.name.to_lower()
		var lbl: String = ""
		var rad: float = 12.0
		var y_off: float = 2.0
		if n_lo.contains("csb8005") or n_lo.contains("opv1800"):
			lbl = "Tàu CSB 8005 · Damen OPV 1800"
			rad = 34.0
			y_off = 5.8
		elif n_lo.contains("csb8002"):
			lbl = "Tàu CSB 8002 · DN-2000"
			rad = 32.0
			y_off = 5.5
		elif n_lo.contains("rhib"):
			var r_cs: Variant = v.get("rhib_callsign")
			lbl = "Canô RHIB %s" % (str(r_cs) if r_cs != null and not str(r_cs).is_empty() else "CSB 8002-01")
			rad = 6.0
			y_off = 1.0
		elif n_lo.contains("cq"):
			lbl = "Xuồng Tuần Tra CQ-01"
			rad = 6.0
			y_off = 1.0
		elif n_lo.contains("ec225") or n_lo.contains("heli"):
			lbl = "Trực Thăng EC-225"
			rad = 10.0
			y_off = 2.0
		elif n_lo.contains("kamaz"):
			lbl = "Xe Vận Tải KamAZ-65224"
			rad = 6.0
			y_off = 1.6
		elif n_lo.contains("jeep"):
			lbl = "Xe Chỉ Huy UAZ-469"
			rad = 4.0
			y_off = 1.2
		else:
			continue
		_live_targets.append({
			"node": v,
			"name": lbl,
			"rad": rad,
			"y_off": y_off,
		})


func _append_group_targets(
	tree: SceneTree,
	group_name: String,
	label: String,
	rad: float,
	y_off: float,
	seen_ids: Dictionary
) -> void:
	for n: Node in tree.get_nodes_in_group(group_name):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var iid: int = n.get_instance_id()
		if seen_ids.has(iid):
			continue
		seen_ids[iid] = true
		_live_targets.append({
			"node": n,
			"name": label,
			"rad": rad,
			"y_off": y_off,
		})


func _sample_rangefinder_and_targets() -> void:
	if _target_cam == null or not is_instance_valid(_target_cam):
		return
	var cam_pos: Vector3 = _target_cam.global_position
	var cam_fwd: Vector3 = -_target_cam.global_transform.basis.z
	var flen_sq: float = cam_fwd.length_squared()
	if flen_sq <= 0.00001:
		return
	cam_fwd /= sqrt(flen_sq)

	var best_rng: float = -1.0
	var is_sea: bool = false
	var hit_name: String = ""

	# 1. Physics raycast (reusing pre-allocated _ray_query -> 0 GDScript object allocs!)
	var w3d: World3D = _target_cam.get_world_3d()
	if w3d != null and _ray_query != null:
		var dss: PhysicsDirectSpaceState3D = w3d.direct_space_state
		if dss != null:
			_ray_query.from = cam_pos + cam_fwd * 1.25
			_ray_query.to = cam_pos + cam_fwd * MAX_RANGE_M
			var hit: Dictionary = dss.intersect_ray(_ray_query)
			if not hit.is_empty():
				var hp: Vector3 = hit.get("position", cam_pos) as Vector3
				best_rng = cam_pos.distance_to(hp)
				var col_obj: Variant = hit.get("collider", null)
				if col_obj is Node:
					hit_name = _classify_hit_node(col_obj as Node)

	# 2. Sea-plane intersection fallback (y = 0.0) up to 4500m
	if best_rng < 0.0 and cam_fwd.y < -0.0008 and cam_pos.y > 0.05:
		var t_sea: float = (0.0 - cam_pos.y) / cam_fwd.y
		if t_sea > 1.0 and t_sea <= MAX_RANGE_M:
			best_rng = t_sea
			is_sea = true

	# 3. 4-degree sight cone identification across live ships/aircraft & archipelago landmarks
	var id_name: String = ""
	var id_dist: float = -1.0
	var best_ang: float = 99.0

	# 3A. Live dynamic units (ships, submarine, boats, aircraft)
	for i: int in range(_live_targets.size()):
		var entry: Dictionary = _live_targets[i]
		var nd: Node3D = entry["node"] as Node3D
		if nd == null or not is_instance_valid(nd) or not nd.is_inside_tree() or not nd.visible:
			continue
		if nd == _look_owner:
			continue
		var tp: Vector3 = nd.global_position
		tp.y += float(entry["y_off"])
		var to_t: Vector3 = tp - cam_pos
		var d_sq: float = to_t.length_squared()
		if d_sq < 64.0 or d_sq > MAX_RANGE_M * MAX_RANGE_M:
			continue
		var dist: float = sqrt(d_sq)
		var cos_a: float = clampf(cam_fwd.dot(to_t / dist), -1.0, 1.0)
		var ang: float = acos(cos_a)
		var rad: float = float(entry["rad"])
		var max_ang: float = CONE_HALF_ANGLE_RAD + minf(atan2(rad * 0.60, dist), MAX_TARGET_ANG_BONUS_RAD)
		if ang <= max_ang and ang < best_ang:
			best_ang = ang
			id_name = String(entry["name"])
			id_dist = dist

	# 3B. Live Blue Whale position from GameState
	if GameState != null:
		var wp: Vector3 = GameState.whale_world_pos
		var to_w: Vector3 = Vector3(wp.x, maxf(wp.y + 1.5, 0.5), wp.z) - cam_pos
		var wd_sq: float = to_w.length_squared()
		if wd_sq >= 100.0 and wd_sq <= MAX_RANGE_M * MAX_RANGE_M:
			var wdist: float = sqrt(wd_sq)
			var wang: float = acos(clampf(cam_fwd.dot(to_w / wdist), -1.0, 1.0))
			if wang <= CONE_HALF_ANGLE_RAD and wang < best_ang:
				best_ang = wang
				id_name = "Cá Voi Xanh Đại Dương"
				id_dist = wdist

	# 3C. Static offshore islands & Truong Sa landmarks
	for i: int in range(BINOCULAR_LANDMARKS.size()):
		var lm: Dictionary = BINOCULAR_LANDMARKS[i]
		var lp: Vector3 = lm["pos"] as Vector3
		var to_l: Vector3 = lp - cam_pos
		var ld_sq: float = to_l.length_squared()
		var min_d: float = float(lm["min_d"])
		if ld_sq < min_d * min_d or ld_sq > MAX_RANGE_M * MAX_RANGE_M:
			continue
		var ldist: float = sqrt(ld_sq)
		var lang: float = acos(clampf(cam_fwd.dot(to_l / ldist), -1.0, 1.0))
		var lrad: float = float(lm["rad"])
		var max_lang: float = CONE_HALF_ANGLE_RAD + minf(atan2(lrad * 0.55, ldist), MAX_TARGET_ANG_BONUS_RAD)
		if lang <= max_lang and lang < best_ang:
			best_ang = lang
			id_name = String(lm["name"])
			id_dist = ldist

	if id_name.is_empty() and not hit_name.is_empty():
		id_name = hit_name
		id_dist = best_rng

	# Prefer direct laser hit range, or identified distant island/ship range when raycast misses beyond collider range
	if id_dist > 0.0 and (best_rng < 0.0 or is_sea):
		best_rng = id_dist
		is_sea = false

	_rng_m = best_rng
	_rng_is_sea = is_sea
	_target_name = id_name
	_target_dist_m = id_dist


static func _classify_hit_node(node: Node) -> String:
	var cur: Node = node
	var steps: int = 0
	while cur != null and steps < 6:
		var lo: String = cur.name.to_lower()
		if lo.contains("hq179"):
			return "Kỳ Hạm HQ-179 Đinh Tiên Hoàng"
		if lo.contains("csb8005") or lo.contains("opv1800"):
			return "Tàu CSB 8005 · Damen OPV 1800"
		if lo.contains("csb8002"):
			return "Tàu CSB 8002 · DN-2000"
		if lo.contains("ssn189") or lo.contains("kilo"):
			return "Tàu Ngầm Kilo 636 HQ-182"
		if lo.contains("oilgashq") or lo.contains("oil_gas_hq"):
			return "Trụ Sở Dầu Khí Biển Đông"
		if lo.contains("oilrig") or lo.contains("oil_rig") or lo.contains("rigstatic") or lo.contains("daihung"):
			return "Giàn Khoan ĐẠI HÙNG-TS"
		if lo.contains("fso"):
			return "FSO Trường Sa-01"
		if lo.contains("psv"):
			return "PSV Trường Sa-09"
		if lo.contains("dk1"):
			return "Nhà Giàn DK1/15"
		if lo.contains("songtutay"):
			return "Đảo Song Tử Tây"
		if lo.contains("sinhton"):
			return "Đảo Sinh Tồn"
		if lo.contains("namyet"):
			return "Đảo Nam Yết"
		if lo.contains("dalon"):
			return "Đảo Đá Lớn"
		if lo.contains("datay"):
			return "Đảo Đá Tây"
		if lo.contains("anbang"):
			return "Đảo An Bang"
		if lo.contains("lighthouse"):
			return "Hải Đăng Trường Sa"
		cur = cur.get_parent()
		steps += 1
	return ""


func _push_canvas_state() -> void:
	if _optic_canvas == null:
		return
	var cur_zoom_mult: float = get_zoom_mult()
	var gps_on: bool = false
	var gps_brg: float = 0.0
	if GameState != null and GameState.gps_active and _target_cam != null and is_instance_valid(_target_cam):
		gps_on = true
		gps_brg = TacticalHUDWidgets.compute_gps_bearing_deg(_target_cam.global_position)
	var changed: bool = (
		absf(_optic_canvas.hdg_deg - _hdg_deg) >= 0.04
		or absf(_optic_canvas.elv_deg - _elv_deg) >= 0.04
		or absf(_optic_canvas.current_fov - _current_fov) >= 0.02
		or absf(_optic_canvas.rng_m - _rng_m) >= 0.25
		or _optic_canvas.rng_is_sea != _rng_is_sea
		or _optic_canvas.target_name != _target_name
		or absf(_optic_canvas.target_dist_m - _target_dist_m) >= 0.5
		or absf(_optic_canvas.zoom_mult - cur_zoom_mult) >= 0.01
		or _optic_canvas.context_label != _context_label
		or _optic_canvas.gps_active != gps_on
		or (gps_on and absf(_optic_canvas.gps_bearing_deg - gps_brg) >= 0.1)
	)
	if not changed:
		return
	_optic_canvas.hdg_deg = _hdg_deg
	_optic_canvas.elv_deg = _elv_deg
	_optic_canvas.rng_m = _rng_m
	_optic_canvas.rng_is_sea = _rng_is_sea
	_optic_canvas.target_name = _target_name
	_optic_canvas.target_dist_m = _target_dist_m
	_optic_canvas.zoom_mult = cur_zoom_mult
	_optic_canvas.current_fov = _current_fov
	_optic_canvas.context_label = _context_label
	_optic_canvas.gps_active = gps_on
	_optic_canvas.gps_bearing_deg = gps_brg
	_optic_canvas.queue_redraw()


# ==============================================================================
# PURE VECTOR _draw() BINOCULARS OPTICS CANVAS (0 TEXTURES, 0 PER-FRAME ALLOCS)
# ==============================================================================

class _BinocularsOpticsCanvas extends Control:
	const CARDINALS: Dictionary = {
		0: "N", 45: "NE", 90: "E", 135: "SE",
		180: "S", 225: "SW", 270: "W", 315: "NW",
	}
	const VIGNETTE_SEGS_PER_SIDE: int = 32
	const STADIA_RANGES_KM: PackedFloat32Array = [0.5, 1.0, 2.0, 3.0, 4.0]
	const COL_MASK_SOLID := Color(0.01, 0.02, 0.03, 0.96)
	const COL_FEATHER_1 := Color(0.01, 0.03, 0.04, 0.44)
	const COL_FEATHER_2 := Color(0.01, 0.03, 0.05, 0.18)
	const COL_FEATHER_3 := Color(0.01, 0.04, 0.06, 0.07)
	const COL_RIM_TINT := Color(0.26, 0.88, 0.76, 0.28)
	const COL_RETICLE := Color(0.28, 0.96, 0.72, 0.86)
	const COL_RETICLE_DIM := Color(0.24, 0.86, 0.68, 0.42)
	const COL_GLASS_BG := Color(0.02, 0.07, 0.12, 0.76)
	const COL_BORDER := Color(0.28, 0.88, 0.74, 0.64)
	const COL_AMBER := Color(1.0, 0.86, 0.34, 0.94)
	const COL_TEXT := Color(0.92, 0.99, 0.97, 0.96)

	var hdg_deg: float = 0.0
	var elv_deg: float = 0.0
	var rng_m: float = -1.0
	var rng_is_sea: bool = false
	var target_name: String = ""
	var target_dist_m: float = -1.0
	var zoom_mult: float = 2.0
	var current_fov: float = 39.6
	var context_label: String = ""
	var gps_active: bool = false
	var gps_bearing_deg: float = 0.0

	var safe_left: float = 12.0
	var safe_top: float = 12.0
	var safe_right: float = 12.0
	var safe_bottom: float = 12.0
	var controls_reserved_h: float = 58.0

	var _cached_size: Vector2 = Vector2.ZERO
	var _vignette_quads: Array[PackedVector2Array] = []
	var _rim_pts: PackedVector2Array = PackedVector2Array()
	var _feather1_pts: PackedVector2Array = PackedVector2Array()
	var _feather2_pts: PackedVector2Array = PackedVector2Array()
	var _feather3_pts: PackedVector2Array = PackedVector2Array()
	var _stadia_pts: PackedVector2Array = PackedVector2Array()
	var _lubber_tri: PackedVector2Array = PackedVector2Array()
	var _gps_tri: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		_stadia_pts.resize(25)
		_lubber_tri.resize(3)
		_gps_tri.resize(3)

	func _exit_tree() -> void:
		_vignette_quads.clear()
		_rim_pts.clear()
		_feather1_pts.clear()
		_feather2_pts.clear()
		_feather3_pts.clear()
		_stadia_pts.clear()
		_lubber_tri.clear()
		_gps_tri.clear()

	func _rebuild_vignette_cache(sz: Vector2) -> void:
		_cached_size = sz
		_vignette_quads.clear()
		var w: float = sz.x
		var h: float = sz.y
		if w < 64.0 or h < 64.0:
			return

		var c := Vector2(w * 0.5, h * 0.5)
		# Wide dual-barrel aperture guaranteed to keep >= 78% clear central viewport on 16:9 and 19.5:9 iPhone!
		var radius: float = clampf(maxf(h * 0.58, w * 0.295), h * 0.56, h * 0.62)
		var sep: float = clampf(w * 0.185, radius * 0.48, radius * 0.64)
		var y_int: float = sqrt(maxf(radius * radius - sep * sep, 1.0))
		var outer_diag: float = sqrt(w * w + h * h) + 64.0

		var total_pts: int = VIGNETTE_SEGS_PER_SIDE * 2
		_rim_pts.resize(total_pts + 1)
		_feather1_pts.resize(total_pts + 1)
		_feather2_pts.resize(total_pts + 1)
		_feather3_pts.resize(total_pts + 1)

		var c_right := Vector2(c.x + sep, c.y)
		var c_left := Vector2(c.x - sep, c.y)
		var ang_top_r: float = atan2(-y_int, -sep)
		var ang_bot_r: float = atan2(y_int, -sep)
		var ang_bot_l: float = atan2(y_int, sep)
		var ang_top_l: float = TAU - ang_bot_l

		var idx: int = 0
		for i: int in range(VIGNETTE_SEGS_PER_SIDE):
			var t: float = float(i) / float(VIGNETTE_SEGS_PER_SIDE)
			var a: float = lerpf(ang_top_r, ang_bot_r, t)
			_rim_pts[idx] = c_right + Vector2(cos(a) * radius, sin(a) * radius)
			idx += 1
		for i: int in range(VIGNETTE_SEGS_PER_SIDE):
			var t: float = float(i) / float(VIGNETTE_SEGS_PER_SIDE)
			var a: float = lerpf(ang_bot_l, ang_top_l, t)
			_rim_pts[idx] = c_left + Vector2(cos(a) * radius, sin(a) * radius)
			idx += 1
		_rim_pts[total_pts] = _rim_pts[0]

		var f1_in: float = maxf(3.0, h * 0.008)
		var f2_in: float = maxf(9.0, h * 0.022)
		var f3_in: float = maxf(18.0, h * 0.042)
		for i: int in range(total_pts + 1):
			var p: Vector2 = _rim_pts[i]
			var in_dir: Vector2 = (c - p).normalized()
			_feather1_pts[i] = p + in_dir * f1_in
			_feather2_pts[i] = p + in_dir * f2_in
			_feather3_pts[i] = p + in_dir * f3_in

		for i: int in range(total_pts):
			var p0: Vector2 = _rim_pts[i]
			var p1: Vector2 = _rim_pts[i + 1]
			var q0: Vector2 = c + (p0 - c).normalized() * outer_diag
			var q1: Vector2 = c + (p1 - c).normalized() * outer_diag
			var quad := PackedVector2Array()
			quad.resize(4)
			quad[0] = p0
			quad[1] = p1
			quad[2] = q1
			quad[3] = q0
			_vignette_quads.append(quad)

	func _draw() -> void:
		var sz: Vector2 = size
		if sz.x < 120.0 or sz.y < 120.0:
			return
		if not sz.is_equal_approx(_cached_size):
			_rebuild_vignette_cache(sz)

		var font: Font = ThemeDB.fallback_font
		var c: Vector2 = sz * 0.5
		var compact: bool = (sz.x < 860.0) or (sz.y < 420.0)

		# 1. Wide Dual-Barrel Optical Vignette Mask (pre-cached -> 0 allocs!)
		for qi: int in range(_vignette_quads.size()):
			draw_colored_polygon(_vignette_quads[qi], COL_MASK_SOLID)
		if _rim_pts.size() >= 3:
			draw_polyline(_feather3_pts, COL_FEATHER_3, 18.0 if compact else 24.0, true)
			draw_polyline(_feather2_pts, COL_FEATHER_2, 10.0 if compact else 14.0, true)
			draw_polyline(_feather1_pts, COL_FEATHER_1, 5.0 if compact else 7.0, true)
			draw_polyline(_rim_pts, COL_RIM_TINT, 1.4, true)

		# 2. Military Mil-Dot Crosshair Reticle (5 / 10 mil graduations scaled smoothly by live FOV)
		_draw_mil_dot_reticle(c, sz, font, compact)

		# 3. Ship Range-Estimation Stadiametric Curve (bottom-left clear optical quadrant)
		_draw_stadiametric_rangefinder(c, sz, font, compact)

		# 4. Top Compass Ribbon (HDG 000..359 deg) + Context/Zoom/ELV Cards
		_draw_top_compass_and_cards(sz, font, compact)

		# 5. Bottom-Center Laser Rangefinder (RNG) & Auto-ID Target Lock Readout
		_draw_laser_rangefinder_readout(c, sz, font, compact)

	func _draw_mil_dot_reticle(c: Vector2, sz: Vector2, font: Font, compact: bool) -> void:
		var vf_rad: float = deg_to_rad(clampf(current_fov, 10.0, 90.0))
		var px_per_rad: float = (sz.y * 0.5) / maxf(tan(vf_rad * 0.5), 0.05)
		# True optical 5-mil tick spacing = 0.005 rad scaled smoothly with live FOV (x2 -> x4)
		var step_5mil: float = clampf(px_per_rad * 0.005, 2.5, 48.0)
		var max_h_ticks: int = clampi(int(floorf((sz.x * 0.24) / step_5mil)), 4, 16)
		var max_v_ticks: int = clampi(int(floorf((sz.y * 0.26) / step_5mil)), 3, 10)
		var h_arm: float = step_5mil * float(max_h_ticks) + 6.0
		var v_arm: float = step_5mil * float(max_v_ticks) + 6.0
		var gap: float = minf(6.5, maxf(3.0, step_5mil * 0.85))

		# Fine central crosshair axes
		draw_line(Vector2(c.x - h_arm, c.y), Vector2(c.x - gap, c.y), COL_RETICLE_DIM, 1.2, true)
		draw_line(Vector2(c.x + gap, c.y), Vector2(c.x + h_arm, c.y), COL_RETICLE_DIM, 1.2, true)
		draw_line(Vector2(c.x, c.y - v_arm), Vector2(c.x, c.y - gap), COL_RETICLE_DIM, 1.2, true)
		draw_line(Vector2(c.x, c.y + gap), Vector2(c.x, c.y + v_arm), COL_RETICLE_DIM, 1.2, true)

		# Central laser dot + subtle lock ring
		draw_circle(c, 2.1, COL_AMBER if not target_name.is_empty() else COL_RETICLE)
		draw_arc(c, maxf(gap - 0.8, 3.2), 0.0, TAU, 24, Color(COL_RETICLE.r, COL_RETICLE.g, COL_RETICLE.b, 0.36), 1.0, true)

		var fs_mil: int = 9 if compact else 10
		var lbl_step_ticks: int = 2 if step_5mil >= 9.0 else (4 if step_5mil >= 4.5 else 8)
		var dot_r: float = 2.0 if step_5mil >= 7.0 else 1.4
		# Horizontal 5 / 10 mil graduations & mil-dots
		for ti: int in range(1, max_h_ticks + 1):
			var off_x: float = step_5mil * float(ti)
			if off_x < gap + 0.5:
				continue
			var is_10mil: bool = (ti % 2 == 0)
			if not is_10mil and step_5mil < 3.5:
				continue
			var tick_h: float = (6.0 if is_10mil else 3.4) if step_5mil >= 5.0 else (4.6 if is_10mil else 2.6)
			for sgn_i: int in range(2):
				var sgn: float = -1.0 if sgn_i == 0 else 1.0
				var tx: float = c.x + sgn * off_x
				draw_line(Vector2(tx, c.y - tick_h), Vector2(tx, c.y + tick_h), COL_RETICLE, 1.4 if is_10mil else 1.0, true)
				if is_10mil:
					draw_circle(Vector2(tx, c.y), dot_r, COL_RETICLE)
					if font != null and (ti % lbl_step_ticks == 0):
						var mil_val: int = ti * 5
						draw_string(font, Vector2(tx - 10.0, c.y + tick_h + 11.0), "%d" % mil_val, HORIZONTAL_ALIGNMENT_CENTER, 20.0, fs_mil, COL_RETICLE_DIM)

		# Vertical 5 / 10 mil graduations & mil-dots
		for ti: int in range(1, max_v_ticks + 1):
			var off_y: float = step_5mil * float(ti)
			if off_y < gap + 0.5:
				continue
			var is_10mil: bool = (ti % 2 == 0)
			if not is_10mil and step_5mil < 3.5:
				continue
			var tick_w: float = (6.0 if is_10mil else 3.4) if step_5mil >= 5.0 else (4.6 if is_10mil else 2.6)
			for sgn_i: int in range(2):
				var sgn: float = -1.0 if sgn_i == 0 else 1.0
				var ty: float = c.y + sgn * off_y
				draw_line(Vector2(c.x - tick_w, ty), Vector2(c.x + tick_w, ty), COL_RETICLE, 1.4 if is_10mil else 1.0, true)
				if is_10mil:
					draw_circle(Vector2(c.x, ty), dot_r, COL_RETICLE)
					if font != null and (ti % lbl_step_ticks == 0):
						var mil_val: int = ti * 5
						draw_string(font, Vector2(c.x + tick_w + 4.0, ty + 3.5), "%d" % mil_val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_mil, COL_RETICLE_DIM)

	func _draw_stadiametric_rangefinder(c: Vector2, sz: Vector2, font: Font, compact: bool) -> void:
		# Classic naval ship stadiametric range-estimation curve (H_ref = 20m superstructure height, 0.5..4.0 km)
		# Scales vertically by zoom_mult / 2.0 (1.0x at x2, 2.0x at x4) to match angular optical magnification!
		var base_w: float = 112.0 if compact else 156.0
		var x0: float = maxf(safe_left + (18.0 if compact else 32.0), c.x - (210.0 if compact else 305.0))
		var y_base: float = minf(sz.y - safe_bottom - (26.0 if compact else 36.0), c.y + (96.0 if compact else 148.0))
		if x0 + base_w > c.x - 28.0:
			x0 = maxf(safe_left + 12.0, c.x - base_w - 32.0)
		var zoom_scale: float = maxf(zoom_mult * 0.5, 0.5)
		var max_h: float = minf((42.0 if compact else 58.0) * zoom_scale, maxf(24.0, y_base - safe_top - 52.0))

		# Waterline horizontal reference bar
		draw_line(Vector2(x0, y_base), Vector2(x0 + base_w, y_base), COL_RETICLE, 1.4, true)

		# Hyperbolic 1 / R curve for ship height H=20m over range 0.5 km .. 4.0 km
		var n_pts: int = _stadia_pts.size()
		for i: int in range(n_pts):
			var u: float = float(i) / float(n_pts - 1)
			var range_km: float = lerpf(0.5, 4.0, u)
			var h_px: float = max_h * (0.5 / range_km)
			_stadia_pts[i] = Vector2(x0 + u * base_w, y_base - h_px)
		draw_polyline(_stadia_pts, COL_RETICLE, 1.4, true)

		var fs_s: int = 9 if compact else 10
		# Tick markers at 0.5, 1, 2, 3, 4 km
		for ri: int in range(STADIA_RANGES_KM.size()):
			var rk: float = STADIA_RANGES_KM[ri]
			var u: float = (rk - 0.5) / 3.5
			var tx: float = x0 + u * base_w
			var h_px: float = max_h * (0.5 / rk)
			draw_line(Vector2(tx, y_base - h_px), Vector2(tx, y_base + 3.0), COL_RETICLE_DIM, 1.0, true)
			if font != null:
				var lbl: String = "0.5" if rk < 0.75 else ("%d" % int(roundf(rk)))
				draw_string(font, Vector2(tx - 10.0, y_base + 12.5), lbl, HORIZONTAL_ALIGNMENT_CENTER, 20.0, fs_s, COL_RETICLE)
		if font != null:
			draw_string(font, Vector2(x0, y_base - max_h - 4.0), "ĐO CỰ LY TÀU (KM · H=20M)", HORIZONTAL_ALIGNMENT_LEFT, -1, fs_s, COL_RETICLE_DIM)

	func _draw_top_compass_and_cards(sz: Vector2, font: Font, compact: bool) -> void:
		var top_y: float = safe_top
		var tape_w: float = minf(220.0 if compact else 320.0, sz.x - safe_left - safe_right - 16.0)
		var tape_h: float = 34.0 if compact else 40.0
		var tx0: float = (sz.x - tape_w) * 0.5
		var cx: float = sz.x * 0.5

		# Compass glass strip
		var tape_rect := Rect2(tx0, top_y, tape_w, tape_h)
		draw_rect(tape_rect, COL_GLASS_BG, true)
		draw_rect(tape_rect, COL_BORDER, false, 1.0)

		var half_fov: float = 48.0 if compact else 56.0
		var px_per_deg: float = (tape_w - 16.0) / (half_fov * 2.0)
		var start_tick: int = int(floor((hdg_deg - half_fov) / 5.0)) * 5
		var end_tick: int = int(ceil((hdg_deg + half_fov) / 5.0)) * 5
		var fs_c: int = 10 if compact else 11

		for deg_i: int in range(start_tick, end_tick + 5, 5):
			var rel: float = float(deg_i) - hdg_deg
			var px: float = cx + rel * px_per_deg
			if px < tx0 + 8.0 or px > tx0 + tape_w - 8.0:
				continue
			var norm_deg: int = posmod(deg_i, 360)
			var is_card: bool = CARDINALS.has(norm_deg)
			var is_maj: bool = (norm_deg % 15 == 0)
			var tick_h: float = 8.0 if is_card else (5.5 if is_maj else 3.5)
			var tc: Color = COL_AMBER if norm_deg == 0 else Color(0.68, 0.96, 0.88, 0.84 if is_card else 0.44)
			draw_line(Vector2(px, top_y + tape_h - 2.0), Vector2(px, top_y + tape_h - 2.0 - tick_h), tc, 1.4 if is_card else 1.0, true)

			if absf(px - cx) < 38.0 or font == null:
				continue
			if is_card:
				var clbl: String = str(CARDINALS[norm_deg])
				draw_string(font, Vector2(px - 12.0, top_y + 15.0), clbl, HORIZONTAL_ALIGNMENT_CENTER, 24.0, fs_c, COL_AMBER if norm_deg == 0 else COL_TEXT)
			elif norm_deg % 30 == 0:
				draw_string(font, Vector2(px - 12.0, top_y + 15.0), "%02d" % int(norm_deg / 10), HORIZONTAL_ALIGNMENT_CENTER, 24.0, fs_c, COL_RETICLE_DIM)

		# GPS Bearing Chevron on Compass Ribbon
		if gps_active:
			var diff: float = fposmod(gps_bearing_deg - hdg_deg + 180.0, 360.0) - 180.0
			var clamped: float = clampf(diff, -half_fov + 2.0, half_fov - 2.0)
			var gx: float = clampf(cx + clamped * px_per_deg, tx0 + 10.0, tx0 + tape_w - 10.0)
			_gps_tri[0] = Vector2(gx, top_y + tape_h - 9.0)
			_gps_tri[1] = Vector2(gx - 4.5, top_y + tape_h - 2.0)
			_gps_tri[2] = Vector2(gx + 4.5, top_y + tape_h - 2.0)
			draw_colored_polygon(_gps_tri, COL_AMBER)

		# Center HDG Readout Badge
		var box_w: float = 72.0 if compact else 82.0
		var box_h: float = 20.0 if compact else 22.0
		var bx: float = cx - box_w * 0.5
		draw_rect(Rect2(bx, top_y + 2.0, box_w, box_h), Color(0.01, 0.05, 0.09, 0.94), true)
		draw_rect(Rect2(bx, top_y + 2.0, box_w, box_h), COL_RETICLE, false, 1.1)
		_lubber_tri[0] = Vector2(cx, top_y + box_h + 7.0)
		_lubber_tri[1] = Vector2(cx - 4.5, top_y + box_h + 2.0)
		_lubber_tri[2] = Vector2(cx + 4.5, top_y + box_h + 2.0)
		draw_colored_polygon(_lubber_tri, COL_RETICLE)
		if font != null:
			var hdg_i: int = int(roundf(hdg_deg)) % 360
			draw_string(font, Vector2(bx, top_y + (15.5 if compact else 17.5)), "HDG %03d°" % hdg_i, HORIZONTAL_ALIGNMENT_CENTER, box_w, 11 if compact else 12, COL_TEXT)

		# Top-Left Status Card (Context Label + Zoom)
		if font != null:
			var fs_meta: int = 10 if compact else 11
			var ctx: String = context_label if not context_label.is_empty() else "ỐNG NHÒM QUÂN SỰ"
			var zoom_txt: String = "QUANG HỌC x%d · FOV %.1f°" % [int(roundf(zoom_mult)), current_fov]
			var lw_max: float = maxf(60.0, tx0 - safe_left - 10.0)
			if lw_max >= 108.0:
				var card_w: float = minf(lw_max, 198.0 if compact else 248.0)
				var card_h: float = 34.0 if compact else 40.0
				var lrect := Rect2(safe_left, top_y, card_w, card_h)
				draw_rect(lrect, COL_GLASS_BG, true)
				draw_rect(lrect, COL_BORDER, false, 1.0)
				draw_string(font, lrect.position + Vector2(8.0, 14.0 if compact else 16.0), ctx, HORIZONTAL_ALIGNMENT_LEFT, card_w - 14.0, fs_meta, COL_AMBER)
				draw_string(font, lrect.position + Vector2(8.0, 28.0 if compact else 33.0), zoom_txt, HORIZONTAL_ALIGNMENT_LEFT, card_w - 14.0, fs_meta, COL_TEXT)

			# Top-Right Pitch Elevation Readout Card (ELV +/-XX.X deg)
			var rw_max: float = maxf(60.0, (sz.x - safe_right) - (tx0 + tape_w) - 10.0)
			var elv_str: String = "ELV %+05.1f°" % elv_deg
			if rw_max >= 92.0:
				var r_w: float = minf(rw_max, 118.0 if compact else 142.0)
				var r_h: float = 34.0 if compact else 40.0
				var rrect := Rect2(sz.x - safe_right - r_w, top_y, r_w, r_h)
				draw_rect(rrect, COL_GLASS_BG, true)
				draw_rect(rrect, COL_BORDER, false, 1.0)
				draw_string(font, rrect.position + Vector2(8.0, 14.0 if compact else 16.0), elv_str, HORIZONTAL_ALIGNMENT_LEFT, r_w - 12.0, fs_meta, COL_TEXT)
				draw_string(font, rrect.position + Vector2(8.0, 28.0 if compact else 33.0), "ĐỘ PHÓNG x%d" % int(roundf(zoom_mult)), HORIZONTAL_ALIGNMENT_LEFT, r_w - 12.0, fs_meta, COL_RETICLE)
			else:
				# Compact fallback directly below compass ribbon
				var e_w: float = 92.0
				var erect := Rect2(cx - e_w * 0.5, top_y + tape_h + 4.0, e_w, 18.0)
				draw_rect(erect, COL_GLASS_BG, true)
				draw_rect(erect, COL_BORDER, false, 1.0)
				draw_string(font, erect.position + Vector2(0.0, 13.0), elv_str, HORIZONTAL_ALIGNMENT_CENTER, e_w, fs_meta, COL_TEXT)

	func _draw_laser_rangefinder_readout(c: Vector2, sz: Vector2, font: Font, compact: bool) -> void:
		if font == null:
			return
		var fs_rng: int = 11 if compact else 13
		var fs_id: int = 11 if compact else 12
		var rng_txt: String
		if rng_m < 0.0:
			rng_txt = "RNG > 4,500 M"
		elif rng_m >= 1000.0:
			rng_txt = "RNG %.2f KM (%d M)%s" % [rng_m * 0.001, int(roundf(rng_m)), " · MẶT BIỂN" if rng_is_sea else ""]
		else:
			rng_txt = "RNG %d M%s" % [int(roundf(rng_m)), " · MẶT BIỂN" if rng_is_sea else ""]

		var has_id: bool = not target_name.is_empty()
		var id_txt: String = ""
		if has_id:
			if target_dist_m >= 1000.0:
				id_txt = "MỤC TIÊU: %s · %.2f KM" % [target_name, target_dist_m * 0.001]
			elif target_dist_m > 0.0:
				id_txt = "MỤC TIÊU: %s · %d M" % [target_name, int(roundf(target_dist_m))]
			else:
				id_txt = "MỤC TIÊU: %s" % target_name

		var rng_w: float = font.get_string_size(rng_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_rng).x
		var id_w: float = font.get_string_size(id_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_id).x if has_id else 0.0
		var box_w: float = clampf(maxf(rng_w, id_w) + 22.0, 148.0, sz.x - safe_left - safe_right - 24.0)
		var box_h: float = (40.0 if compact else 46.0) if has_id else (24.0 if compact else 26.0)

		var max_bot_y: float = sz.y - safe_bottom - controls_reserved_h - 4.0
		var by: float = minf(c.y + (76.0 if compact else 108.0), max_bot_y - box_h)
		by = maxf(by, c.y + 42.0)
		var brect := Rect2(c.x - box_w * 0.5, by, box_w, box_h)
		draw_rect(brect, COL_GLASS_BG, true)
		draw_rect(brect, COL_AMBER if has_id else COL_BORDER, false, 1.2 if has_id else 1.0)
		draw_string(font, brect.position + Vector2(0.0, 16.5 if compact else 18.5), rng_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, fs_rng, COL_RETICLE)
		if has_id:
			draw_string(font, brect.position + Vector2(8.0, 33.5 if compact else 38.0), id_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w - 16.0, fs_id, COL_AMBER)
