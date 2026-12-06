extends Node
class_name TouchScrollGuard

## V7.9.0 Wave 1 — Universal iOS Touch & Desktop Drag Scroll Guard (`TouchScrollGuard`)
## Prevents accidental `BaseButton` presses and `HSlider` value jumps while scrolling,
## braking scroll inertia, or lifting a finger inside any `ScrollContainer`:
## - Static idempotent API: `TouchScrollGuard.install(scroll)` & `TouchScrollGuard.refresh_children(scroll)`
## - Sets `scroll.scroll_deadzone = 18`
## - Guards when total drag >= 12.0px OR `abs(scroll_vertical - press_scroll_v) >= 2`
##   OR braking scroll inertia (< 120ms since last scroll change) OR within 160ms release cooldown
## - `BaseButton` descendants: `MOUSE_FILTER_PASS`, `ACTION_MODE_BUTTON_RELEASE`, `FOCUS_NONE`;
##   hard-blocks accidental `pressed`/`toggled` via `accept_event()` and clears pressed visuals
##   cleanly without falsely emitting `toggled`
## - `HSlider` descendants: `MOUSE_FILTER_PASS`, `FOCUS_NONE`, `scrollable = false`;
##   directional intent lock (`SLIDER_INTENT_PX = 10.0`, `RATIO = 1.15`) so press-down/vertical
##   scroll never jumps slider values and horizontal drag scrubs smoothly with `drag_started`/`drag_ended(true)`
## - Desktop vertical LMB drag support so `--iphone-test` QA verifies touch-scroll guarding via mouse
## - 0 allocations in `_process()`, 0 signal/ObjectDB leaks in `_exit_tree()`, 0 Unicode emoji.

const GUARD_NODE_NAME: StringName = &"TouchScrollGuard"
const SCROLL_DEADZONE_PX: int = 18
const DRAG_GUARD_PX: float = 12.0
const SCROLL_DELTA_GUARD_PX: int = 2
const INERTIA_BRAKE_MS: int = 120
const RELEASE_COOLDOWN_MS: int = 160
const SLIDER_INTENT_PX: float = 10.0
const SLIDER_INTENT_RATIO: float = 1.15
const DESKTOP_DRAG_DEADZONE_PX: float = 12.0

const SLIDER_INTENT_NONE: int = 0
const SLIDER_INTENT_UNDECIDED: int = 1
const SLIDER_INTENT_HORIZONTAL: int = 2
const SLIDER_INTENT_VERTICAL: int = 3

var _scroll: ScrollContainer = null
var _vbar: VScrollBar = null
var _scroll_gui_connected: bool = false
var _vbar_connected: bool = false

# Tracked descendant hooks: instance_id (int) -> bound Callable
var _hooked_buttons: Dictionary = {}
var _hooked_sliders: Dictionary = {}

# Scroll position & inertia tracking (primitive fields only -> 0 allocations in _process)
var _last_scroll_v: int = 0
var _last_scroll_change_ms: int = -10000
var _cooldown_until_ms: int = 0

# Active gesture tracking (touch + emulated mouse + desktop mouse)
var _active_touch_idx: int = -1
var _touch_last_pos: Vector2 = Vector2.ZERO
var _touch_drag_px: float = 0.0

var _mouse_down: bool = false
var _desktop_dragging_scroll: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _total_drag_px: float = 0.0
var _scroll_accum_y: float = 0.0

var _emulated_down: bool = false
var _emulated_last_pos: Vector2 = Vector2.ZERO
var _emulated_drag_px: float = 0.0

var _press_scroll_v: int = 0
var _drag_guarded: bool = false

# Pressed button visual-clear tracking & event deduplication (bubbling guard)
var _pressed_button_id: int = 0
var _pending_clear_btn_id: int = 0
var _last_press_eid: int = 0
var _last_motion_eid: int = 0
var _last_release_eid: int = 0

# Active HSlider directional intent-lock state
var _slider_active: HSlider = null
var _slider_intent: int = SLIDER_INTENT_NONE
var _slider_press_global: Vector2 = Vector2.ZERO
var _slider_last_global: Vector2 = Vector2.ZERO
var _slider_drag_started_emitted: bool = false
var _slider_from_emulated: bool = false


static func _find_guard(scroll: ScrollContainer) -> TouchScrollGuard:
	if scroll == null:
		return null
	var by_name := scroll.get_node_or_null(NodePath(GUARD_NODE_NAME))
	if by_name is TouchScrollGuard:
		return by_name as TouchScrollGuard
	for ch in scroll.get_children():
		if ch is TouchScrollGuard:
			return ch as TouchScrollGuard
	return null


static func install(scroll: ScrollContainer) -> TouchScrollGuard:
	if scroll == null:
		return null
	var existing := _find_guard(scroll)
	if existing != null:
		existing._attach_to_scroll(scroll)
		existing.refresh()
		return existing
	var guard := TouchScrollGuard.new()
	guard.name = GUARD_NODE_NAME
	guard._attach_to_scroll(scroll)
	scroll.add_child(guard)
	guard.refresh()
	return guard


static func refresh_children(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	var guard := _find_guard(scroll)
	if guard != null:
		guard.refresh()


func _enter_tree() -> void:
	if _scroll == null and get_parent() is ScrollContainer:
		_scroll = get_parent() as ScrollContainer
	if _scroll != null:
		_attach_to_scroll(_scroll)
		refresh()


func _ready() -> void:
	if _scroll == null and get_parent() is ScrollContainer:
		_scroll = get_parent() as ScrollContainer
	if _scroll != null:
		_attach_to_scroll(_scroll)
		_last_scroll_v = _scroll.scroll_vertical
		refresh()
	set_process(true)
	set_process_input(true)


func _exit_tree() -> void:
	_disconnect_all()
	_reset_interaction_state()
	_scroll = null
	_vbar = null


func _attach_to_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	_scroll = scroll
	_scroll.scroll_deadzone = SCROLL_DEADZONE_PX
	_last_scroll_v = _scroll.scroll_vertical
	if not _scroll_gui_connected and not _scroll.gui_input.is_connected(_on_scroll_gui_input):
		_scroll.gui_input.connect(_on_scroll_gui_input)
		_scroll_gui_connected = true
	var vb := _scroll.get_v_scroll_bar()
	if vb != null and not _vbar_connected:
		_vbar = vb
		if not _vbar.value_changed.is_connected(_on_vbar_value_changed):
			_vbar.value_changed.connect(_on_vbar_value_changed)
		_vbar_connected = true


func _disconnect_all() -> void:
	if _scroll != null and is_instance_valid(_scroll):
		if _scroll.gui_input.is_connected(_on_scroll_gui_input):
			_scroll.gui_input.disconnect(_on_scroll_gui_input)
	_scroll_gui_connected = false

	if _vbar != null and is_instance_valid(_vbar):
		if _vbar.value_changed.is_connected(_on_vbar_value_changed):
			_vbar.value_changed.disconnect(_on_vbar_value_changed)
	_vbar_connected = false

	for bid_v: Variant in _hooked_buttons.keys():
		var bid: int = int(bid_v)
		if is_instance_id_valid(bid):
			var btn := instance_from_id(bid) as BaseButton
			var cb: Callable = _hooked_buttons[bid_v] as Callable
			if btn != null and btn.gui_input.is_connected(cb):
				btn.gui_input.disconnect(cb)
	_hooked_buttons.clear()

	for sid_v: Variant in _hooked_sliders.keys():
		var sid: int = int(sid_v)
		if is_instance_id_valid(sid):
			var sl := instance_from_id(sid) as HSlider
			var cb: Callable = _hooked_sliders[sid_v] as Callable
			if sl != null and sl.gui_input.is_connected(cb):
				sl.gui_input.disconnect(cb)
	_hooked_sliders.clear()


func refresh() -> void:
	if _scroll == null or not is_instance_valid(_scroll):
		return
	_scroll.scroll_deadzone = SCROLL_DEADZONE_PX
	_prune_stale_hooks()
	for child in _scroll.get_children():
		_hook_subtree(child)


func _prune_stale_hooks() -> void:
	if not _hooked_buttons.is_empty():
		var stale_b: Array[int] = []
		for bid_v: Variant in _hooked_buttons.keys():
			var bid: int = int(bid_v)
			if not is_instance_id_valid(bid):
				stale_b.append(bid)
			else:
				var obj := instance_from_id(bid)
				if obj == null or obj.is_queued_for_deletion():
					if obj is BaseButton:
						var btn := obj as BaseButton
						var cb: Callable = _hooked_buttons[bid_v] as Callable
						if btn.gui_input.is_connected(cb):
							btn.gui_input.disconnect(cb)
					stale_b.append(bid)
		for bid in stale_b:
			_hooked_buttons.erase(bid)
	if not _hooked_sliders.is_empty():
		var stale_s: Array[int] = []
		for sid_v: Variant in _hooked_sliders.keys():
			var sid: int = int(sid_v)
			if not is_instance_id_valid(sid):
				stale_s.append(sid)
			else:
				var obj := instance_from_id(sid)
				if obj == null or obj.is_queued_for_deletion():
					if obj is HSlider:
						var sl := obj as HSlider
						var cb: Callable = _hooked_sliders[sid_v] as Callable
						if sl.gui_input.is_connected(cb):
							sl.gui_input.disconnect(cb)
					stale_s.append(sid)
		for sid in stale_s:
			_hooked_sliders.erase(sid)


func _hook_subtree(node: Node) -> void:
	if node == null or node == self:
		return
	if node is ScrollBar or node is ScrollContainer:
		return
	if node is BaseButton:
		var btn := node as BaseButton
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		btn.focus_mode = Control.FOCUS_NONE
		var bid: int = btn.get_instance_id()
		if not _hooked_buttons.has(bid):
			var cb := _on_button_gui_input.bind(btn)
			if not btn.gui_input.is_connected(cb):
				btn.gui_input.connect(cb)
			_hooked_buttons[bid] = cb
	elif node is HSlider:
		var sl := node as HSlider
		sl.mouse_filter = Control.MOUSE_FILTER_PASS
		sl.focus_mode = Control.FOCUS_NONE
		sl.scrollable = false
		var sid: int = sl.get_instance_id()
		if not _hooked_sliders.has(sid):
			var cb := _on_slider_gui_input.bind(sl)
			if not sl.gui_input.is_connected(cb):
				sl.gui_input.connect(cb)
			_hooked_sliders[sid] = cb
	elif node is PanelContainer or node is MarginContainer or node is BoxContainer or node is GridContainer or node is CenterContainer or node is FlowContainer:
		var container := node as Control
		if container.mouse_filter == Control.MOUSE_FILTER_STOP:
			container.mouse_filter = Control.MOUSE_FILTER_PASS

	for child in node.get_children():
		_hook_subtree(child)


func _reset_interaction_state() -> void:
	if _slider_active != null and is_instance_valid(_slider_active) and _slider_drag_started_emitted:
		_slider_active.drag_ended.emit(true)
	_slider_active = null
	_slider_intent = SLIDER_INTENT_NONE
	_slider_drag_started_emitted = false
	_slider_from_emulated = false

	_active_touch_idx = -1
	_touch_drag_px = 0.0
	_mouse_down = false
	_desktop_dragging_scroll = false
	_total_drag_px = 0.0
	_scroll_accum_y = 0.0
	_emulated_down = false
	_emulated_drag_px = 0.0
	_drag_guarded = false
	_pressed_button_id = 0
	_pending_clear_btn_id = 0


func _process(_delta: float) -> void:
	if _scroll == null:
		return
	if not _scroll.is_visible_in_tree():
		if _mouse_down or _emulated_down or _active_touch_idx != -1 or _slider_active != null or _pressed_button_id != 0 or _pending_clear_btn_id != 0:
			_reset_interaction_state()
		return
	_sync_scroll_tracker()
	if _pending_clear_btn_id != 0:
		var bid: int = _pending_clear_btn_id
		_pending_clear_btn_id = 0
		if is_instance_id_valid(bid):
			var btn := instance_from_id(bid) as BaseButton
			if btn != null:
				_clear_button_visual_state(btn)


func _on_vbar_value_changed(_value: float) -> void:
	_sync_scroll_tracker()


func _sync_scroll_tracker() -> void:
	if _scroll == null:
		return
	var cur_v: int = _scroll.scroll_vertical
	if cur_v != _last_scroll_v:
		_last_scroll_v = cur_v
		_last_scroll_change_ms = Time.get_ticks_msec()


func _is_inertia_or_cooldown(now_ms: int) -> bool:
	return (now_ms - _last_scroll_change_ms) < INERTIA_BRAKE_MS or now_ms < _cooldown_until_ms


func _should_block_gesture(now_ms: int) -> bool:
	if _drag_guarded:
		return true
	if _total_drag_px >= DRAG_GUARD_PX or _touch_drag_px >= DRAG_GUARD_PX or _emulated_drag_px >= DRAG_GUARD_PX:
		return true
	if _scroll != null and absi(_scroll.scroll_vertical - _press_scroll_v) >= SCROLL_DELTA_GUARD_PX:
		return true
	if _is_inertia_or_cooldown(now_ms):
		return true
	return false


func _activate_drag_guard() -> void:
	if not _drag_guarded:
		_drag_guarded = true
	if _pressed_button_id != 0:
		var bid: int = _pressed_button_id
		if is_instance_id_valid(bid):
			var btn := instance_from_id(bid) as BaseButton
			if btn != null:
				_clear_button_visual_state(btn)


func _clear_button_visual_state(btn: BaseButton) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	# Toggling disabled clears BaseButton internal pressing_inside / press_attempt
	# without altering button_pressed on toggle_mode buttons or emitting pressed/toggled.
	var saved_toggle: bool = btn.button_pressed if btn.toggle_mode else false
	if not btn.disabled:
		btn.disabled = true
		btn.disabled = false
	if btn.toggle_mode and btn.button_pressed != saved_toggle:
		btn.set_pressed_no_signal(saved_toggle)
	elif not btn.toggle_mode and btn.button_pressed:
		btn.set_pressed_no_signal(false)
	if btn.has_focus():
		btn.release_focus()
	btn.queue_redraw()


func _get_max_scroll_vertical() -> int:
	if _vbar != null and is_instance_valid(_vbar) and _vbar.max_value > 0.0:
		return maxi(0, int(ceilf(_vbar.max_value - _vbar.page)))
	if _scroll == null:
		return 0
	var child_h: float = 0.0
	for ch in _scroll.get_children():
		if ch is Control:
			var c := ch as Control
			if c.visible:
				child_h = maxf(child_h, c.size.y)
	return maxi(0, int(ceilf(child_h - _scroll.size.y)))


func _apply_scroll_delta_y(delta_y: float) -> void:
	if _scroll == null:
		return
	_scroll_accum_y += delta_y
	var step_px: int = int(_scroll_accum_y)
	if step_px == 0:
		return
	_scroll_accum_y -= float(step_px)
	var max_v: int = _get_max_scroll_vertical()
	var next_v: int = clampi(_scroll.scroll_vertical + step_px, 0, max_v)
	if next_v != _scroll.scroll_vertical:
		_scroll.scroll_vertical = next_v
		_last_scroll_v = next_v
		_last_scroll_change_ms = Time.get_ticks_msec()


# ==============================================================================
# REAL TOUCH STREAM + RELEASE SAFETY (_input)
# ==============================================================================
func _input(event: InputEvent) -> void:
	if _scroll == null or not _scroll.is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_sync_scroll_tracker()
		var now_ms: int = Time.get_ticks_msec()
		if st.pressed:
			if _active_touch_idx == -1 and _scroll.get_global_rect().has_point(st.position):
				_active_touch_idx = st.index
				_touch_last_pos = st.position
				_touch_drag_px = 0.0
				_emulated_drag_px = 0.0
				_total_drag_px = 0.0
				_press_scroll_v = _scroll.scroll_vertical
				_drag_guarded = _is_inertia_or_cooldown(now_ms)
		elif st.index == _active_touch_idx:
			var is_horiz_slider := (_slider_active != null and _slider_intent == SLIDER_INTENT_HORIZONTAL)
			if not is_horiz_slider and _should_block_gesture(now_ms):
				_drag_guarded = true
				_cooldown_until_ms = maxi(_cooldown_until_ms, now_ms + RELEASE_COOLDOWN_MS)
			_active_touch_idx = -1

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if sd.index != _active_touch_idx:
			return
		var delta_p: Vector2 = sd.position - _touch_last_pos
		_touch_last_pos = sd.position
		_touch_drag_px += delta_p.length()
		_sync_scroll_tracker()
		if _slider_active != null and is_instance_valid(_slider_active) and _slider_intent == SLIDER_INTENT_HORIZONTAL:
			var vp_sd: Viewport = get_viewport()
			if vp_sd != null:
				vp_sd.set_input_as_handled()
			return
		if _slider_active == null or _slider_intent == SLIDER_INTENT_VERTICAL:
			if _touch_drag_px >= DRAG_GUARD_PX or absi(_scroll.scroll_vertical - _press_scroll_v) >= SCROLL_DELTA_GUARD_PX:
				_activate_drag_guard()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device != InputEvent.DEVICE_ID_EMULATION and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			if _mouse_down and _slider_active == null:
				_sync_scroll_tracker()
				var now_ms: int = Time.get_ticks_msec()
				if _should_block_gesture(now_ms):
					_drag_guarded = true
					_cooldown_until_ms = maxi(_cooldown_until_ms, now_ms + RELEASE_COOLDOWN_MS)
				_mouse_down = false
				_desktop_dragging_scroll = false
				_scroll_accum_y = 0.0


# ==============================================================================
# SCROLL CONTAINER GUI INPUT (DESKTOP VERTICAL DRAG + UNOCCLUDED EMULATED TOUCH)
# ==============================================================================
func _on_scroll_gui_input(event: InputEvent) -> void:
	if _scroll == null or not _scroll.is_visible_in_tree():
		return
	if _slider_active != null:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var eid: int = mb.get_instance_id()
		_sync_scroll_tracker()
		var now_ms: int = Time.get_ticks_msec()
		if mb.pressed:
			if eid == _last_press_eid:
				return
			_last_press_eid = eid
			_begin_gui_press(mb, now_ms)
		else:
			if eid == _last_release_eid:
				return
			_last_release_eid = eid
			_finish_gui_release(mb, now_ms)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var eid: int = mm.get_instance_id()
		if eid == _last_motion_eid:
			return
		_last_motion_eid = eid
		_handle_gui_motion(mm)


func _begin_gui_press(mb: InputEventMouseButton, now_ms: int) -> void:
	if mb.device == InputEvent.DEVICE_ID_EMULATION:
		_emulated_down = true
		_emulated_last_pos = mb.global_position
		_emulated_drag_px = 0.0
		if _active_touch_idx == -1:
			_press_scroll_v = _scroll.scroll_vertical
			_drag_guarded = _is_inertia_or_cooldown(now_ms)
	elif _active_touch_idx == -1:
		_mouse_down = true
		_desktop_dragging_scroll = false
		_press_pos = mb.global_position
		_last_pos = mb.global_position
		_total_drag_px = 0.0
		_touch_drag_px = 0.0
		_emulated_drag_px = 0.0
		_scroll_accum_y = 0.0
		_press_scroll_v = _scroll.scroll_vertical
		_drag_guarded = _is_inertia_or_cooldown(now_ms)


func _handle_gui_motion(mm: InputEventMouseMotion) -> bool:
	_sync_scroll_tracker()
	if mm.device == InputEvent.DEVICE_ID_EMULATION:
		if not _emulated_down:
			return false
		var step_e: Vector2 = mm.global_position - _emulated_last_pos
		_emulated_last_pos = mm.global_position
		_emulated_drag_px += step_e.length()
		if _emulated_drag_px >= DRAG_GUARD_PX or absi(_scroll.scroll_vertical - _press_scroll_v) >= SCROLL_DELTA_GUARD_PX:
			_activate_drag_guard()
		return false

	if not _mouse_down or _active_touch_idx != -1:
		return false
	if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		var now_ms: int = Time.get_ticks_msec()
		if _should_block_gesture(now_ms):
			_drag_guarded = true
			_cooldown_until_ms = maxi(_cooldown_until_ms, now_ms + RELEASE_COOLDOWN_MS)
		_mouse_down = false
		_desktop_dragging_scroll = false
		_scroll_accum_y = 0.0
		return false

	var step: Vector2 = mm.global_position - _last_pos
	_last_pos = mm.global_position
	_total_drag_px += step.length()

	var total_delta: Vector2 = mm.global_position - _press_pos
	var abs_y: float = absf(total_delta.y)
	var abs_x: float = absf(total_delta.x)

	if _total_drag_px >= DRAG_GUARD_PX or absi(_scroll.scroll_vertical - _press_scroll_v) >= SCROLL_DELTA_GUARD_PX:
		_activate_drag_guard()

	if not _desktop_dragging_scroll:
		if abs_y >= DESKTOP_DRAG_DEADZONE_PX and abs_y >= abs_x * 0.75:
			_desktop_dragging_scroll = true
			_activate_drag_guard()
			_apply_scroll_delta_y(-step.y)
			return true
	else:
		_apply_scroll_delta_y(-step.y)
		return true

	return false


func _finish_gui_release(mb: InputEventMouseButton, now_ms: int) -> bool:
	var blocked: bool = _should_block_gesture(now_ms)
	if blocked:
		_drag_guarded = true
		_cooldown_until_ms = maxi(_cooldown_until_ms, now_ms + RELEASE_COOLDOWN_MS)
	if mb.device == InputEvent.DEVICE_ID_EMULATION:
		_emulated_down = false
	else:
		_mouse_down = false
		_desktop_dragging_scroll = false
		_scroll_accum_y = 0.0
	return blocked


# ==============================================================================
# DESCENDANT BASEBUTTON GUARD
# ==============================================================================
func _on_button_gui_input(event: InputEvent, btn: BaseButton) -> void:
	if _scroll == null or not is_instance_valid(_scroll) or not _scroll.is_visible_in_tree():
		return
	if btn == null or not is_instance_valid(btn) or not _scroll.is_ancestor_of(btn):
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_sync_scroll_tracker()
		var now_ms: int = Time.get_ticks_msec()
		var eid: int = mb.get_instance_id()
		if mb.pressed:
			if eid != _last_press_eid:
				_last_press_eid = eid
				_begin_gui_press(mb, now_ms)
			_pressed_button_id = btn.get_instance_id()
			if _drag_guarded or _is_inertia_or_cooldown(now_ms):
				_drag_guarded = true
				_pending_clear_btn_id = _pressed_button_id
		else:
			var blocked: bool
			if eid != _last_release_eid:
				_last_release_eid = eid
				blocked = _finish_gui_release(mb, now_ms)
			else:
				blocked = _should_block_gesture(now_ms)
			_pressed_button_id = 0
			_pending_clear_btn_id = 0
			if blocked:
				_clear_button_visual_state(btn)
				btn.accept_event()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var eid: int = mm.get_instance_id()
		if eid == _last_motion_eid:
			return
		_last_motion_eid = eid
		var scrolled_desktop: bool = _handle_gui_motion(mm)
		if scrolled_desktop:
			btn.accept_event()


# ==============================================================================
# DESCENDANT HSLIDER DIRECTIONAL INTENT-LOCK GUARD
# ==============================================================================
func _scrub_slider_to_local_x(sl: HSlider, local_x: float) -> void:
	if sl == null or not is_instance_valid(sl) or not sl.editable:
		return
	if sl.max_value <= sl.min_value:
		return
	var grabber := sl.get_theme_icon("grabber")
	var grabber_w: float = float(grabber.get_width()) if grabber != null else 16.0
	var usable_w: float = maxf(1.0, sl.size.x - grabber_w)
	var ratio: float = clampf((local_x - grabber_w * 0.5) / usable_w, 0.0, 1.0)
	sl.ratio = ratio


func _finish_slider_gesture(sl: HSlider, now_ms: int) -> void:
	if _slider_intent == SLIDER_INTENT_HORIZONTAL and _slider_drag_started_emitted:
		if sl != null and is_instance_valid(sl):
			sl.drag_ended.emit(true)
	elif _slider_intent == SLIDER_INTENT_VERTICAL:
		_drag_guarded = true
		_cooldown_until_ms = maxi(_cooldown_until_ms, now_ms + RELEASE_COOLDOWN_MS)
	_slider_active = null
	_slider_intent = SLIDER_INTENT_NONE
	_slider_drag_started_emitted = false
	_slider_from_emulated = false
	_scroll_accum_y = 0.0


func _on_slider_gui_input(event: InputEvent, sl: HSlider) -> void:
	if _scroll == null or not is_instance_valid(_scroll) or not _scroll.is_visible_in_tree():
		return
	if sl == null or not is_instance_valid(sl) or not _scroll.is_ancestor_of(sl):
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_sync_scroll_tracker()
		var now_ms: int = Time.get_ticks_msec()
		# Always accept left press/release on HSlider so tapping or starting a vertical scroll
		# NEVER jumps the slider value!
		sl.accept_event()

		if mb.pressed:
			if _slider_active != null and _slider_active != sl:
				_finish_slider_gesture(_slider_active, now_ms)
			_slider_active = sl
			_slider_from_emulated = (mb.device == InputEvent.DEVICE_ID_EMULATION)
			_slider_press_global = mb.global_position
			_slider_last_global = mb.global_position
			_slider_drag_started_emitted = false
			_scroll_accum_y = 0.0
			_press_scroll_v = _scroll.scroll_vertical
			if not sl.editable or _is_inertia_or_cooldown(now_ms):
				_slider_intent = SLIDER_INTENT_VERTICAL
				_drag_guarded = true
			else:
				_slider_intent = SLIDER_INTENT_UNDECIDED
				_drag_guarded = false
		else:
			if _slider_active == sl:
				_finish_slider_gesture(sl, now_ms)

	elif event is InputEventMouseMotion:
		if _slider_active != sl:
			return
		var mm := event as InputEventMouseMotion
		sl.accept_event()
		if not _slider_from_emulated and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_finish_slider_gesture(sl, Time.get_ticks_msec())
			return

		var step: Vector2 = mm.global_position - _slider_last_global
		_slider_last_global = mm.global_position

		if _slider_intent == SLIDER_INTENT_UNDECIDED:
			var total: Vector2 = mm.global_position - _slider_press_global
			var abs_x: float = absf(total.x)
			var abs_y: float = absf(total.y)
			var dist: float = total.length()
			if dist < SLIDER_INTENT_PX:
				return
			if sl.editable and abs_x >= SLIDER_INTENT_PX and abs_x >= abs_y * SLIDER_INTENT_RATIO:
				_slider_intent = SLIDER_INTENT_HORIZONTAL
				_slider_drag_started_emitted = true
				sl.drag_started.emit()
				_scrub_slider_to_local_x(sl, mm.position.x)
			elif abs_y >= SLIDER_INTENT_PX or dist >= SLIDER_INTENT_PX * 1.25:
				_slider_intent = SLIDER_INTENT_VERTICAL
				_drag_guarded = true
				if not _slider_from_emulated:
					_apply_scroll_delta_y(-total.y)
		elif _slider_intent == SLIDER_INTENT_HORIZONTAL:
			_scrub_slider_to_local_x(sl, mm.position.x)
		elif _slider_intent == SLIDER_INTENT_VERTICAL:
			_drag_guarded = true
			if not _slider_from_emulated:
				_apply_scroll_delta_y(-step.y)
