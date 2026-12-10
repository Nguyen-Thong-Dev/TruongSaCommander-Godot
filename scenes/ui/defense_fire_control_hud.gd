extends CanvasLayer
class_name DefenseFireControlHUD

## V6.0.4 Wave 1 — Bastion-P / S-400 Fire Control Radar & Live Observation Camera HUD
## - Dual-Mode CanvasLayer (layer = 16, 100% vector UIIcons, 0 Unicode emojis, 0 non-ASCII arrows)
## - Mode A ("console_bastion" / "console_s400"):
##     * Custom _draw() PPI Tactical Radar handling iOS multi-touch strictly in _input(event)
##       (device != DEVICE_ID_EMULATION, get_global_rect().has_point(), matching ArchipelagoMapCanvas)
##     * Right ScrollContainer with TouchScrollGuard (scroll_deadzone = 18) & MOUSE_FILTER_PASS on all cards/labels/buttons
##     * Bastion-P: tap sea GPS lock, 1-tap Target Barge presets (East/SE/NE), Lock Pinned GPS,
##       Elevate 90 deg, Fire Single/Salvo-2, Reload, Live Cam
##     * S-400: 91N6E/92N6E Airspace Radar w/ green friendly IFF (anti-friendly-fire),
##       Spawn Target Drone (Crossing/Inbound/Orbit), 92N6E Lock, NW/NE Site Toggle, Elevate 90 deg, Fire
## - Mode B ("live_cam"):
##     * 3 1-tap camera buttons: Mat Dat | Bam Ten Lua | Dau Do
##     * Live telemetry readout: Pha phong / Toc do Mach / Do cao / Cu ly
##     * Return button: Ve Phong Chi Huy
## - Strict iPhone 13 Landscape Safe-Area (844x390 & 812x375 at 1.15x / 1.30x HUD scale, 0px overlap).

signal console_closed()
signal live_cam_entered(system_type: String, cam_mode: int)
signal live_cam_exited()
signal toast_requested(msg: String)


class DefenseRadarCanvas extends Control:
	signal bastion_ocean_tapped(world_xz: Vector2, snapped_barge: bool)
	signal s400_target_tapped()
	signal s400_friendly_tapped(aircraft_name: String)

	const RANGE_RINGS_M: PackedFloat32Array = [500.0, 1000.0, 1500.0, 2000.0]
	const OFFSHORE_MARKS: Array = [
		[Vector2(-720.0, -1650.0), 86.0, Color(0.18, 0.50, 0.30, 0.72), "Song Tử Tây"],
		[Vector2(1320.0, 340.0), 74.0, Color(0.18, 0.50, 0.30, 0.72), "Sinh Tồn"],
		[Vector2(-1350.0, -280.0), 80.0, Color(0.18, 0.50, 0.30, 0.72), "Nam Yết"],
		[Vector2(1555.0, 1305.0), 34.0, Color(1.0, 0.80, 0.28, 0.85), "DK1/15"],
		[Vector2(220.0, 2620.0), 42.0, Color(1.0, 0.62, 0.20, 0.90), "ĐẠI HÙNG-TS"],
		[Vector2(550.0, 2710.0), 34.0, Color(1.0, 0.78, 0.28, 0.88), "FSO Trường Sa-01"],
	]
	const S400_SITE_DEFS: Array = [
		["s400_nw", Vector2(-221.0, -280.0), "S-400 TB"],
		["s400_ne", Vector2(221.0, -278.0), "S-400 ĐB"],
	]

	var radar_mode: String = "bastion" # "bastion" | "s400"
	var simulator: MissileDefenseSimulator = null
	var perf_hud: Node = null
	var pan_world: Vector2 = Vector2(360.0, -180.0)
	var zoom_px_per_m: float = 0.14
	var sweep_ang: float = 0.0
	var cached_snap: Dictionary = {}
	var cached_hq179_pos: Vector2 = Vector2(433.0, 65.0)
	var cached_csb_pos: Vector2 = Vector2(236.5, 58.0)
	var cached_kilo_pos: Vector2 = Vector2(133.5, 58.0)
	var cached_psv_pos: Vector2 = Vector2(391.5, 72.0)
	var has_cached_snap: bool = false

	var _touches: Dictionary = {} # touch_index -> Vector2
	var _prev_pinch_dist: float = 0.0
	var _mouse_dragging: bool = false
	var _drag_moved_px: float = 0.0
	var _island_poly_world: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		_build_island_outline_cache()

	func _build_island_outline_cache() -> void:
		_island_poly_world.clear()
		if OceanPhysics == null:
			return
		for i: int in range(36):
			var ang := (float(i) / 36.0) * TAU
			var sr := OceanPhysics.truong_sa_shore_radius(ang)
			var wx := OceanPhysics.ISLAND_CENTER.x + cos(ang) * sr
			var wz := OceanPhysics.ISLAND_CENTER.y + sin(ang) * sr
			_island_poly_world.append(Vector2(wx, wz))

	func reset_view_for_mode(mode: String) -> void:
		radar_mode = mode
		if mode == "bastion":
			pan_world = Vector2(460.0, -140.0)
			zoom_px_per_m = 0.145
		else:
			pan_world = Vector2(0.0, -820.0)
			zoom_px_per_m = 0.130
		queue_redraw()

	func zoom_by(factor: float) -> void:
		zoom_px_per_m = clampf(zoom_px_per_m * factor, 0.065, 0.55)
		queue_redraw()

	func _world_to_screen(wx: float, wz: float) -> Vector2:
		return size * 0.5 + (Vector2(wx, wz) - pan_world) * zoom_px_per_m

	func _screen_to_world(sp: Vector2) -> Vector2:
		return pan_world + (sp - size * 0.5) / maxf(zoom_px_per_m, 0.001)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_touches.clear()
			_mouse_dragging = false
			_prev_pinch_dist = 0.0
			_drag_moved_px = 0.0

	func _is_point_over_perf_hud(screen_pos: Vector2) -> bool:
		if perf_hud == null or not is_instance_valid(perf_hud):
			return false
		if perf_hud is CanvasLayer and not (perf_hud as CanvasLayer).visible:
			return false
		var panel := perf_hud.get_node_or_null("PerfAnalogPanel") as Control
		return panel != null and panel.is_visible_in_tree() and panel.get_global_rect().has_point(screen_pos)

	func _is_blocked_by_overlay() -> bool:
		return GameState != null and (
			GameState.title_screen_open
			or GameState.tablet_open
			or GameState.cinematic_playing
			or GameState.aircraft_observer_open
		)

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if _is_blocked_by_overlay():
			_touches.clear()
			_mouse_dragging = false
			_prev_pinch_dist = 0.0
			_drag_moved_px = 0.0
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.device == InputEvent.DEVICE_ID_EMULATION:
				return
			var rect := get_global_rect()
			var local_pos := t.position - rect.position
			if t.pressed:
				if not rect.has_point(t.position) or _is_point_over_perf_hud(t.position):
					return
				_touches[t.index] = local_pos
				_drag_moved_px = 0.0
				if _touches.size() == 2:
					var ks := _touches.keys()
					_prev_pinch_dist = (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]] as Vector2)
				get_viewport().set_input_as_handled()
			else:
				if not _touches.has(t.index):
					return
				if _touches.size() == 1 and _drag_moved_px < 14.0:
					_handle_tap(local_pos)
				_touches.erase(t.index)
				_prev_pinch_dist = 0.0
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag:
			var d := event as InputEventScreenDrag
			if d.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if not _touches.has(d.index):
				return
			var rect := get_global_rect()
			_touches[d.index] = d.position - rect.position
			_drag_moved_px += d.relative.length()
			if _touches.size() >= 2:
				var ks := _touches.keys()
				var cur_dist := (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]] as Vector2)
				if _prev_pinch_dist > 10.0 and cur_dist > 10.0:
					zoom_by(cur_dist / _prev_pinch_dist)
				_prev_pinch_dist = cur_dist
			else:
				pan_world -= d.relative / maxf(zoom_px_per_m, 0.001)
				queue_redraw()
			get_viewport().set_input_as_handled()

	func _gui_input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if _is_blocked_by_overlay():
			_touches.clear()
			_mouse_dragging = false
			_prev_pinch_dist = 0.0
			_drag_moved_px = 0.0
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				zoom_by(1.18)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				zoom_by(0.85)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if _is_point_over_perf_hud(get_global_rect().position + mb.position):
						return
					_mouse_dragging = true
					_drag_moved_px = 0.0
				else:
					if _mouse_dragging and _drag_moved_px < 10.0:
						_handle_tap(mb.position)
					_mouse_dragging = false
				accept_event()
		elif event is InputEventMouseMotion and _mouse_dragging:
			var mm := event as InputEventMouseMotion
			if mm.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
				return
			_drag_moved_px += mm.relative.length()
			pan_world -= mm.relative / maxf(zoom_px_per_m, 0.001)
			queue_redraw()
			accept_event()

	func _handle_tap(tap_pos: Vector2) -> void:
		if simulator == null or not is_instance_valid(simulator):
			return
		var snap := simulator.get_radar_snapshot()
		if radar_mode == "bastion":
			if bool(snap.get("barge_active", false)):
				var bpos: Vector3 = snap["barge_pos"] as Vector3
				var bsp := _world_to_screen(bpos.x, bpos.z)
				if bsp.distance_to(tap_pos) <= 28.0:
					bastion_ocean_tapped.emit(Vector2(bpos.x, bpos.z), true)
					queue_redraw()
					return
			var w2 := _screen_to_world(tap_pos)
			bastion_ocean_tapped.emit(w2, false)
			queue_redraw()
		else:
			# S-400 IFF Safety Check: check friendly aircraft first so player NEVER targets friendlies!
			var friendlies: Array = snap.get("friendly_aircraft", [])
			for f_v: Variant in friendlies:
				if f_v is Dictionary:
					var fd := f_v as Dictionary
					var fp: Vector3 = fd["pos"] as Vector3
					var fsp := _world_to_screen(fp.x, fp.z)
					if fsp.distance_to(tap_pos) <= 24.0:
						s400_friendly_tapped.emit(str(fd.get("name", "Quân Ta")))
						queue_redraw()
						return
			if bool(snap.get("drone_active", false)) and int(snap.get("drone_state", 0)) == MissileDefenseSimulator.DroneState.FLYING:
				var dp: Vector3 = snap["drone_pos"] as Vector3
				var dsp := _world_to_screen(dp.x, dp.z)
				if dsp.distance_to(tap_pos) <= 34.0:
					s400_target_tapped.emit()
					queue_redraw()
					return

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 40.0:
			return
		var font := ThemeDB.fallback_font
		var is_s400 := (radar_mode == "s400")
		var bg_col := Color(0.015, 0.055, 0.065, 0.96) if is_s400 else Color(0.02, 0.075, 0.135, 0.96)
		var ring_col := Color(0.20, 0.88, 0.52, 0.28) if is_s400 else Color(0.24, 0.82, 0.96, 0.28)
		var sweep_col := Color(0.32, 1.0, 0.60, 0.85) if is_s400 else Color(0.34, 0.92, 1.0, 0.85)
		var border_col := Color(0.30, 0.94, 0.62, 0.78) if is_s400 else Color(0.32, 0.86, 0.98, 0.78)

		draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)

		var snap: Dictionary = cached_snap if has_cached_snap else (simulator.get_radar_snapshot() if (simulator != null and is_instance_valid(simulator)) else {})
		var sel_s400 := str(snap.get("selected_s400_site", "s400_nw"))
		var origin_xz := Vector2(169.0, -134.0)
		if is_s400:
			origin_xz = Vector2(-221.0, -280.0) if sel_s400 == "s400_nw" else Vector2(221.0, -278.0)
		var origin_sc := _world_to_screen(origin_xz.x, origin_xz.y)

		# 1. Concentric Tactical Range Rings (500m, 1000m, 1500m, 2000m) + Cardinal Crosshairs
		for r_m: float in RANGE_RINGS_M:
			var r_px := r_m * zoom_px_per_m
			draw_arc(origin_sc, r_px, 0.0, TAU, 48, ring_col, 1.1, true)
			if font != null and r_px > 26.0:
				var lbl_pos := origin_sc + Vector2(6.0, -r_px + 13.0)
				if Rect2(Vector2(4.0, 14.0), size - Vector2(44.0, 20.0)).has_point(lbl_pos):
					draw_string(font, lbl_pos, "%.0fm" % r_m, HORIZONTAL_ALIGNMENT_LEFT, 54.0, 12, Color(ring_col.r, ring_col.g, ring_col.b, 0.72))

		draw_line(Vector2(origin_sc.x, 0.0), Vector2(origin_sc.x, h), Color(ring_col.r, ring_col.g, ring_col.b, 0.20), 1.0)
		draw_line(Vector2(0.0, origin_sc.y), Vector2(w, origin_sc.y), Color(ring_col.r, ring_col.g, ring_col.b, 0.20), 1.0)

		# 2. Rotating Radar Phosphor Sweep Sector
		var sw_len := maxf(w, h) * 1.1
		var sw_dir := Vector2(cos(sweep_ang), sin(sweep_ang))
		var sw_prev := Vector2(cos(sweep_ang - 0.28), sin(sweep_ang - 0.28))
		var sw_poly := PackedVector2Array([origin_sc, origin_sc + sw_prev * sw_len, origin_sc + sw_dir * sw_len])
		draw_colored_polygon(sw_poly, Color(sweep_col.r, sweep_col.g, sweep_col.b, 0.08))
		draw_line(origin_sc, origin_sc + sw_dir * sw_len, sweep_col, 1.8, true)

		# 3. Safe Northern Practice Drone Corridor Box (S-400 mode only)
		if is_s400:
			var c_tl := _world_to_screen(-980.0, -1650.0)
			var c_br := _world_to_screen(980.0, -650.0)
			var cor_rect := Rect2(c_tl, c_br - c_tl)
			draw_rect(cor_rect, Color(1.0, 0.34, 0.26, 0.06), true)
			draw_rect(cor_rect, Color(1.0, 0.44, 0.32, 0.42), false, 1.2)
			if font != null and cor_rect.position.y > 4.0:
				draw_string(font, cor_rect.position + Vector2(6.0, 14.0), "VÙNG DIỄN TẬP BẮN ĐẠN THẬT PHÍA BẮC", HORIZONTAL_ALIGNMENT_LEFT, 260.0, 12, Color(1.0, 0.62, 0.48, 0.85))

		# 4. Truong Sa Island Coastline + Satellite Islands + DK1/15
		if _island_poly_world.size() >= 3:
			var sc_poly := PackedVector2Array()
			sc_poly.resize(_island_poly_world.size())
			for i: int in range(_island_poly_world.size()):
				var wp := _island_poly_world[i]
				sc_poly[i] = _world_to_screen(wp.x, wp.y)
			draw_colored_polygon(sc_poly, Color(0.14, 0.40, 0.24, 0.78))
			draw_polyline(sc_poly, Color(0.68, 0.84, 0.62, 0.80), 1.4, true)
		var rwy_a := _world_to_screen(-170.0, -326.0)
		var rwy_b := _world_to_screen(170.0, -326.0)
		draw_line(rwy_a, rwy_b, Color(0.84, 0.90, 0.94, 0.72), maxf(2.0, 12.0 * zoom_px_per_m))

		for om in OFFSHORE_MARKS:
			var op: Vector2 = om[0]
			var sp := _world_to_screen(op.x, op.y)
			if Rect2(Vector2(-24.0, -24.0), size + Vector2(48.0, 48.0)).has_point(sp):
				var rad := maxf(4.5, float(om[1]) * zoom_px_per_m)
				draw_circle(sp, rad, om[2])
				if font != null:
					draw_string(font, sp + Vector2(rad + 4.0, 4.0), str(om[3]), HORIZONTAL_ALIGNMENT_LEFT, 128.0, 12, Color(0.76, 0.92, 0.88, 0.82))

		# 5. Friendly Surface Fleet (Bastion-P mode) OR Friendly Green IFF Aircraft (S-400 mode)
		if not is_s400:
			for ship_i: int in range(4):
				var s_lbl: String = "HQ-179" if ship_i == 0 else ("CSB 8002" if ship_i == 1 else ("Kilo 636" if ship_i == 2 else "PSV-09"))
				var s_pos: Vector2 = cached_hq179_pos if ship_i == 0 else (cached_csb_pos if ship_i == 1 else (cached_kilo_pos if ship_i == 2 else cached_psv_pos))
				var s_col: Color = Color(0.42, 0.96, 0.56) if ship_i == 0 else (Color(0.36, 0.92, 1.0) if ship_i == 1 else (Color(0.28, 0.96, 0.78) if ship_i == 2 else Color(1.0, 0.76, 0.36)))
				var sp := _world_to_screen(s_pos.x, s_pos.y)
				if Rect2(Vector2.ZERO, size).has_point(sp):
					draw_circle(sp, 4.2, s_col)
					if font != null:
						draw_string(font, sp + Vector2(6.0, 4.0), s_lbl, HORIZONTAL_ALIGNMENT_LEFT, 76.0, 12, s_col)

			# Bastion-P SE Battery Site Marker
			var bat_sc := _world_to_screen(169.0, -134.0)
			draw_circle(bat_sc, 6.5, Color(1.0, 0.74, 0.24))
			draw_arc(bat_sc, 10.0, 0.0, TAU, 20, Color(1.0, 0.86, 0.36), 1.8, true)
			if font != null:
				draw_string(font, bat_sc + Vector2(11.0, 4.0), "BASTION-P", HORIZONTAL_ALIGNMENT_LEFT, 96.0, 12, Color(1.0, 0.88, 0.42))

			# Target Barge (pulsing red/orange diamond)
			if bool(snap.get("barge_active", false)):
				var bpos: Vector3 = snap["barge_pos"] as Vector3
				var bsp := _world_to_screen(bpos.x, bpos.z)
				var b_st := int(snap.get("barge_state", 1))
				var b_col := Color(1.0, 0.34, 0.24) if b_st == MissileDefenseSimulator.BargeState.FLOATING else Color(0.95, 0.68, 0.28)
				var dia := PackedVector2Array([
					bsp + Vector2(0.0, -8.5), bsp + Vector2(8.5, 0.0),
					bsp + Vector2(0.0, 8.5), bsp + Vector2(-8.5, 0.0),
				])
				draw_colored_polygon(dia, Color(b_col.r, b_col.g, b_col.b, 0.38))
				draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), b_col, 2.0, true)
				if font != null:
					var st_tag := "BIA TÀU" if b_st == MissileDefenseSimulator.BargeState.FLOATING else "ĐANG CHÌM"
					draw_string(font, bsp + Vector2(11.0, 4.0), st_tag, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 12, b_col)

			# Locked Bastion-P GPS Target Crosshair + Firing Azimuth Line
			if bool(snap.get("bastion_locked", false)):
				var txz: Vector2 = snap["bastion_lock_xz"] as Vector2
				var tsc := _world_to_screen(txz.x, txz.y)
				draw_line(bat_sc, tsc, Color(1.0, 0.78, 0.26, 0.68), 1.6, true)
				draw_arc(tsc, 13.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.32), 2.0, true)
				draw_line(tsc - Vector2(17.0, 0.0), tsc - Vector2(6.0, 0.0), Color(1.0, 0.88, 0.32), 1.6)
				draw_line(tsc + Vector2(6.0, 0.0), tsc + Vector2(17.0, 0.0), Color(1.0, 0.88, 0.32), 1.6)
				draw_line(tsc - Vector2(0.0, 17.0), tsc - Vector2(0.0, 6.0), Color(1.0, 0.88, 0.32), 1.6)
				draw_line(tsc + Vector2(0.0, 6.0), tsc + Vector2(0.0, 17.0), Color(1.0, 0.88, 0.32), 1.6)
		else:
			# S-400 NW & NE Battery Site Markers
			for site_def in S400_SITE_DEFS:
				var sid: String = str(site_def[0])
				var sp_w: Vector2 = site_def[1] as Vector2
				var ssc := _world_to_screen(sp_w.x, sp_w.y)
				var is_sel := (sid == sel_s400)
				var scol := Color(0.32, 1.0, 0.62) if is_sel else Color(0.56, 0.78, 0.68, 0.68)
				draw_circle(ssc, 6.0 if is_sel else 4.5, scol)
				if is_sel:
					draw_arc(ssc, 10.5, 0.0, TAU, 20, scol, 2.0, true)
				if font != null:
					draw_string(font, ssc + Vector2(9.0, 4.0), str(site_def[2]), HORIZONTAL_ALIGNMENT_LEFT, 86.0, 12, scol)

			# Friendly Aircraft Marked in Crisp GREEN IFF Squares (Anti-Friendly-Fire!)
			var friendlies: Array = snap.get("friendly_aircraft", [])
			for f_v: Variant in friendlies:
				if f_v is Dictionary:
					var fd := f_v as Dictionary
					var fp: Vector3 = fd["pos"] as Vector3
					var fsp := _world_to_screen(fp.x, fp.z)
					if Rect2(Vector2(-16.0, -16.0), size + Vector2(32.0, 32.0)).has_point(fsp):
						var iff_col := Color(0.26, 0.98, 0.56)
						draw_rect(Rect2(fsp - Vector2(6.5, 6.5), Vector2(13.0, 13.0)), Color(0.04, 0.24, 0.14, 0.85), true)
						draw_rect(Rect2(fsp - Vector2(6.5, 6.5), Vector2(13.0, 13.0)), iff_col, false, 1.6)
						if font != null:
							draw_string(font, fsp + Vector2(9.0, 4.0), "IFF %s" % str(fd.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 102.0, 12, iff_col)

			# Hostile / Practice Target Drone Marked in RED Diamond + Heading Vector!
			if bool(snap.get("drone_active", false)):
				var dp: Vector3 = snap["drone_pos"] as Vector3
				var dv: Vector3 = snap["drone_vel"] as Vector3
				var dsp := _world_to_screen(dp.x, dp.z)
				var dst := int(snap.get("drone_state", 1))
				var dcol := Color(1.0, 0.28, 0.22) if dst == MissileDefenseSimulator.DroneState.FLYING else Color(1.0, 0.64, 0.22)
				var dia := PackedVector2Array([
					dsp + Vector2(0.0, -8.5), dsp + Vector2(8.5, 0.0),
					dsp + Vector2(0.0, 8.5), dsp + Vector2(-8.5, 0.0),
				])
				draw_colored_polygon(dia, Color(dcol.r, dcol.g, dcol.b, 0.42))
				draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), dcol, 2.0, true)
				var v2 := Vector2(dv.x, dv.z)
				if v2.length_squared() > 4.0:
					draw_line(dsp, dsp + v2.normalized() * 18.0, dcol, 1.6, true)
				if bool(snap.get("s400_locked", false)):
					draw_line(origin_sc, dsp, Color(1.0, 0.34, 0.26, 0.75), 1.6, true)
					draw_arc(dsp, 14.0, 0.0, TAU, 24, Color(1.0, 0.38, 0.28), 2.0, true)
				if font != null:
					var d_lbl := "BIA BAY %.0fm" % dp.y if dst == MissileDefenseSimulator.DroneState.FLYING else "BỊ BẮN HẠ"
					draw_string(font, dsp + Vector2(11.0, 4.0), d_lbl, HORIZONTAL_ALIGNMENT_LEFT, 108.0, 12, dcol)

		# 6. Active In-Flight Missiles (Bright Golden-White Chevron Trackers)
		var active_ms: Array = snap.get("active_missiles", [])
		for m_v: Variant in active_ms:
			if m_v is Dictionary:
				var md := m_v as Dictionary
				var mp: Vector3 = md["pos"] as Vector3
				var mv: Vector3 = md["vel"] as Vector3
				var msp := _world_to_screen(mp.x, mp.z)
				var mcol := Color(1.0, 0.92, 0.32)
				draw_circle(msp, 4.5, mcol)
				var mv2 := Vector2(mv.x, mv.z)
				if mv2.length_squared() > 4.0:
					draw_line(msp, msp + mv2.normalized() * 16.0, Color(1.0, 0.72, 0.24), 2.0, true)

		# Compass North badge & outer radar frame border
		if font != null:
			draw_string(font, Vector2(w * 0.5 - 12.0, 16.0), "N", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 12, Color(1.0, 0.88, 0.38, 0.92))
			var tag := "91N6E / 92N6E KHÔNG PHẬN" if is_s400 else "MONOLIT-B MẶT BIỂN"
			draw_string(font, Vector2(8.0, h - 8.0), tag, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 12, Color(border_col.r, border_col.g, border_col.b, 0.85))
		draw_rect(Rect2(Vector2.ZERO, size), border_col, false, 1.6)


var _sim: MissileDefenseSimulator = null
var _exploration_hud: Node = null
var _perf_hud: Node = null
var _mode: String = "" # "" | "console_bastion" | "console_s400" | "live_cam"
var _return_console_mode: String = "console_bastion"
var _is_narrow_safe: bool = false
var _local_elev_requested: Dictionary = {}

var _safe_root: Control = null

# Mode A: Fire Control Console nodes
var _console_dimmer: ColorRect = null
var _console_frame: PanelContainer = null
var _lbl_header_title: Label = null
var _ico_header: TextureRect = null
var _lbl_header_status: Label = null
var _btn_close: Button = null
var _radar_canvas: DefenseRadarCanvas = null
var _lbl_radar_hint: Label = null
var _right_scroll: ScrollContainer = null
var _bastion_controls_vb: VBoxContainer = null
var _s400_controls_vb: VBoxContainer = null
var _lbl_bastion_target: Label = null
var _lbl_s400_target: Label = null
var _lbl_s400_iff_notice: Label = null
var _btn_bastion_elev: Button = null
var _btn_bastion_fire1: Button = null
var _btn_bastion_fire2: Button = null
var _btn_s400_nw: Button = null
var _btn_s400_ne: Button = null
var _btn_s400_elev: Button = null
var _btn_s400_lock: Button = null
var _btn_s400_fire: Button = null
var _compact_label_entries: Array[Dictionary] = []
var _compact_btn_entries: Array[Dictionary] = []

# Mode B: Live Observation Bar nodes
var _live_root: Control = null
var _live_tel_panel: PanelContainer = null
var _lbl_live_sys: Label = null
var _lbl_live_phase: Label = null
var _lbl_live_mach: Label = null
var _lbl_live_alt: Label = null
var _lbl_live_range: Label = null
var _btn_live_return: Button = null
var _cam_bar_panel: PanelContainer = null
var _cam_hb: HBoxContainer = null
var _cam_btns: Dictionary = {} # CameraView int -> Button

# Reusable Naval Glass styles
var _style_panel: StyleBoxFlat = null
var _style_card: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_fire: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
var _style_glass_bar: StyleBoxFlat = null

var _ui_refresh_accum: float = 0.0
var _radar_redraw_accum: float = 0.0
var _iff_notice_timer: float = 0.0
var _cached_psv_node: Node3D = null
var _psv_lookup_accum: float = 0.0


func _ready() -> void:
	layer = 16
	visible = false
	_init_styles()
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	if GameState != null and not GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _exit_tree() -> void:
	if GameState != null:
		GameState.pop_modal("defense_console")
	_sync_exploration_hud_visibility(false)
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.disconnect(_apply_safe_area)
	_disconnect_simulator()
	_cam_btns.clear()
	_compact_label_entries.clear()
	_compact_btn_entries.clear()
	_sim = null
	_exploration_hud = null
	_perf_hud = null
	_cached_psv_node = null


func set_exploration_hud(hud: Node) -> void:
	_exploration_hud = hud


func set_perf_hud(perf_hud: Node) -> void:
	_perf_hud = perf_hud
	if _radar_canvas != null:
		_radar_canvas.perf_hud = perf_hud


func _resolve_sibling_refs() -> void:
	var p := get_parent()
	if p == null:
		return
	if _exploration_hud == null or not is_instance_valid(_exploration_hud):
		_exploration_hud = p.get_node_or_null("ExplorationHUD")
	if _perf_hud == null or not is_instance_valid(_perf_hud):
		_perf_hud = p.get_node_or_null("PerfAnalogHUD")
	if _radar_canvas != null:
		_radar_canvas.perf_hud = _perf_hud


func _sync_exploration_hud_visibility(console_open: bool) -> void:
	_resolve_sibling_refs()
	if _exploration_hud != null and is_instance_valid(_exploration_hud) and _exploration_hud.has_method("set_defense_console_open"):
		_exploration_hud.call("set_defense_console_open", console_open)


func _is_site_elev_requested(site_id: String) -> bool:
	if _sim == null or not is_instance_valid(_sim):
		return false
	if _sim.has_method("is_site_elevated_requested"):
		return bool(_sim.call("is_site_elevated_requested", site_id))
	if _local_elev_requested.has(site_id):
		return bool(_local_elev_requested[site_id])
	return _sim.is_site_ready(site_id)


func bind_simulator(sim: MissileDefenseSimulator) -> void:
	_disconnect_simulator()
	_sim = sim
	if _radar_canvas != null:
		_radar_canvas.simulator = sim
	if _sim != null and is_instance_valid(_sim):
		if not _sim.announcement_requested.is_connected(_on_sim_announcement):
			_sim.announcement_requested.connect(_on_sim_announcement)
		if not _sim.site_state_changed.is_connected(_on_sim_site_changed):
			_sim.site_state_changed.connect(_on_sim_site_changed)
		if not _sim.live_observation_changed.is_connected(_on_sim_live_obs_changed):
			_sim.live_observation_changed.connect(_on_sim_live_obs_changed)


func _disconnect_simulator() -> void:
	if _sim != null and is_instance_valid(_sim):
		if _sim.announcement_requested.is_connected(_on_sim_announcement):
			_sim.announcement_requested.disconnect(_on_sim_announcement)
		if _sim.site_state_changed.is_connected(_on_sim_site_changed):
			_sim.site_state_changed.disconnect(_on_sim_site_changed)
		if _sim.live_observation_changed.is_connected(_on_sim_live_obs_changed):
			_sim.live_observation_changed.disconnect(_on_sim_live_obs_changed)


func open_console(console_mode: String = "console_bastion") -> void:
	_resolve_sibling_refs()
	var norm := "console_s400" if console_mode.to_lower().contains("s400") else "console_bastion"
	_mode = norm
	_return_console_mode = norm
	visible = true
	if _sim != null and is_instance_valid(_sim) and _sim.is_live_observation_active():
		_sim.exit_live_observation()
	_sync_exploration_hud_visibility(true)
	_apply_mode_visibility()
	var is_s400 := (norm == "console_s400")
	if _radar_canvas != null:
		_radar_canvas.reset_view_for_mode("s400" if is_s400 else "bastion")
	if _right_scroll != null:
		_right_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_right_scroll)
	if GameState != null:
		GameState.push_modal("defense_console")
	_apply_safe_area()
	_refresh_ui_state()


func open_live_cam(system_type: String = "", cam_mode: int = MissileDefenseSimulator.CameraView.GROUND_CAM) -> void:
	_resolve_sibling_refs()
	var sys := system_type.strip_edges().to_lower()
	if sys.is_empty():
		sys = "s400" if _return_console_mode == "console_s400" else "bastion"
	_mode = "live_cam"
	visible = true
	if GameState != null:
		GameState.pop_modal("defense_console")
	_sync_exploration_hud_visibility(false)
	if _sim != null and is_instance_valid(_sim):
		_sim.enter_live_observation(sys, cam_mode)
	_apply_mode_visibility()
	_apply_safe_area()
	_update_cam_button_highlights(cam_mode)
	_refresh_ui_state()
	live_cam_entered.emit(sys, cam_mode)


func close_hud() -> void:
	var was_live := (_mode == "live_cam")
	_mode = ""
	visible = false
	if GameState != null:
		GameState.pop_modal("defense_console")
	_sync_exploration_hud_visibility(false)
	if _sim != null and is_instance_valid(_sim) and _sim.is_live_observation_active():
		_sim.exit_live_observation()
	if was_live:
		live_cam_exited.emit()
	console_closed.emit()


func is_console_open() -> bool:
	return visible and (_mode == "console_bastion" or _mode == "console_s400")


func is_live_cam_open() -> bool:
	return visible and _mode == "live_cam"


func get_current_mode() -> String:
	return _mode


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or _mode.is_empty():
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_ESCAPE:
				if _mode == "live_cam":
					_on_return_to_command_pressed()
				else:
					close_hud()
				get_viewport().set_input_as_handled()
			elif _mode == "live_cam":
				if k.keycode == KEY_1:
					_select_live_camera(MissileDefenseSimulator.CameraView.GROUND_CAM)
					get_viewport().set_input_as_handled()
				elif k.keycode == KEY_2:
					_select_live_camera(MissileDefenseSimulator.CameraView.MISSILE_CHASE_CAM)
					get_viewport().set_input_as_handled()
				elif k.keycode == KEY_3:
					_select_live_camera(MissileDefenseSimulator.CameraView.MISSILE_NOSE_CAM)
					get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or _mode.is_empty():
		return
	if _iff_notice_timer > 0.0:
		_iff_notice_timer = maxf(0.0, _iff_notice_timer - delta)
		if _iff_notice_timer <= 0.0 and _lbl_s400_iff_notice != null:
			_lbl_s400_iff_notice.text = "IFF Xanh: Bảo vệ tuyệt đối UAV-01, CASA-212, EC-225 & VN-8618"
			_lbl_s400_iff_notice.add_theme_color_override("font_color", Color(0.42, 0.96, 0.68))
	if is_console_open() and _radar_canvas != null:
		_radar_redraw_accum += delta
		if _radar_redraw_accum >= 0.066:
			_radar_canvas.sweep_ang = fmod(_radar_canvas.sweep_ang + _radar_redraw_accum * 1.45, TAU)
			_radar_redraw_accum = 0.0
			_radar_canvas.queue_redraw()
	_ui_refresh_accum += delta
	if _ui_refresh_accum >= 0.10:
		_ui_refresh_accum = 0.0
		_refresh_ui_state()


# ==============================================================================
# UI CONSTRUCTION (RESPONSIVE IPHONE 13 SAFE-AREA + SCROLL PASS FILTERS!)
# ==============================================================================
func _init_styles() -> void:
	_style_panel = TacticalHUDWidgets.make_glass_style(
		Color(0.025, 0.075, 0.14, 0.94), Color(0.32, 0.84, 0.98, 0.84), 14, 10.0, 8.0, 2
	)
	_style_card = TacticalHUDWidgets.make_glass_style(
		Color(0.04, 0.11, 0.20, 0.90), Color(0.28, 0.72, 0.88, 0.45), 10, 10.0, 7.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.17, 0.30, 0.92), Color(0.34, 0.84, 0.98, 0.72), 9, 8.0, 5.0, 1
	)
	_style_btn_active = TacticalHUDWidgets.make_glass_style(
		Color(0.08, 0.36, 0.32, 0.96), Color(0.34, 0.98, 0.68, 0.96), 9, 8.0, 5.0, 1
	)
	_style_btn_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.22, 0.16, 0.04, 0.94), TacticalHUDWidgets.BORDER_BRASS, 9, 8.0, 5.0, 1
	)
	_style_btn_fire = TacticalHUDWidgets.make_glass_style(
		Color(0.46, 0.10, 0.08, 0.96), Color(1.0, 0.56, 0.28, 0.98), 10, 10.0, 6.0, 2
	)
	_style_btn_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.34, 0.09, 0.11, 0.92), TacticalHUDWidgets.BORDER_DANGER, 9, 8.0, 5.0, 1
	)
	_style_btn_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.16, 0.44, 0.58, 0.98), Color(0.90, 0.98, 1.0, 0.98), 9, 8.0, 5.0, 1
	)
	_style_glass_bar = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG_DARK, TacticalHUDWidgets.BORDER_CYAN, 12, 10.0, 6.0, 1
	)


func _make_btn(
	txt: String,
	min_sz: Vector2,
	style: StyleBox = null,
	col: Color = Color(0.95, 0.99, 1.0),
	icon_id: String = "",
	icon_tint: Color = Color.WHITE,
	font_size: int = 13
) -> Button:
	var b := TacticalHUDWidgets.make_naval_btn(
		txt, min_sz, style if style != null else _style_btn, _style_btn_pressed, col, icon_id, icon_tint, font_size
	)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return b


func _make_section_header(icon_id: String, full_txt: String, short_txt: String, font_size: int, col: Color, icon_tint: Color, ico_sz: int = 16) -> HBoxContainer:
	var hb := UIIcons.make_icon_label(icon_id, full_txt, font_size, col, icon_tint, ico_sz)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ch in hb.get_children():
		if ch is Label:
			var lb := ch as Label
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lb.clip_text = true
			lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_compact_label_entries.append({"lbl": lb, "full": full_txt, "short": short_txt})
	return hb


func _register_compact_btn(btn: Button, full_txt: String, short_txt: String) -> void:
	if btn != null:
		_compact_btn_entries.append({"btn": btn, "full": full_txt, "short": short_txt})


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if not (ctrl is ScrollBar):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


func _build_ui() -> void:
	# Dimmer shown ONLY in Mode A (Fire Control Console)
	_console_dimmer = ColorRect.new()
	_console_dimmer.name = "ConsoleDimmer"
	_console_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_console_dimmer.color = Color(0.01, 0.03, 0.06, 0.62)
	add_child(_console_dimmer)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	_build_console_mode_ui()
	_build_live_cam_mode_ui()


func _build_console_mode_ui() -> void:
	_console_frame = PanelContainer.new()
	_console_frame.name = "FireControlFrame"
	_console_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_console_frame.add_theme_stylebox_override("panel", _style_panel)
	_safe_root.add_child(_console_frame)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	_console_frame.add_child(root_vb)

	# 1. Console Header Bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(hdr)

	_ico_header = UIIcons.make_icon_rect("missile", 20, Color(1.0, 0.78, 0.32))
	hdr.add_child(_ico_header)

	_lbl_header_title = Label.new()
	_lbl_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_header_title.clip_text = true
	_lbl_header_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_header_title.add_theme_font_size_override("font_size", 14)
	_lbl_header_title.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	_lbl_header_title.text = "ĐIỀU KHIỂN HỎA LỰC K-300P BASTION-P"
	hdr.add_child(_lbl_header_title)

	_lbl_header_status = Label.new()
	_lbl_header_status.clip_text = true
	_lbl_header_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_header_status.add_theme_font_size_override("font_size", 12)
	_lbl_header_status.add_theme_color_override("font_color", Color(0.48, 0.96, 0.80))
	_lbl_header_status.text = "Bệ: 0° | Đạn: 4/4"
	hdr.add_child(_lbl_header_status)

	_btn_close = _make_btn("Đóng", Vector2(88, 42), _style_btn_danger, Color(1.0, 0.94, 0.92), "close", Color(1.0, 0.80, 0.76), 13)
	_btn_close.pressed.connect(close_hud)
	hdr.add_child(_btn_close)

	# 2. Split Body: Left Interactive PPI Radar | Right Scrollable Fire Control Cards
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	root_vb.add_child(split)

	# Left Pane: Custom Radar Canvas + Zoom Mini Toolbar
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_stretch_ratio = 1.06
	left_vb.add_theme_constant_override("separation", 5)
	split.add_child(left_vb)

	_radar_canvas = DefenseRadarCanvas.new()
	_radar_canvas.name = "DefenseRadarCanvas"
	_radar_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radar_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_radar_canvas.bastion_ocean_tapped.connect(_on_radar_bastion_tapped)
	_radar_canvas.s400_target_tapped.connect(_on_radar_s400_target_tapped)
	_radar_canvas.s400_friendly_tapped.connect(_on_radar_s400_friendly_tapped)
	left_vb.add_child(_radar_canvas)

	var radar_foot := HBoxContainer.new()
	radar_foot.add_theme_constant_override("separation", 6)
	left_vb.add_child(radar_foot)

	_lbl_radar_hint = Label.new()
	_lbl_radar_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_radar_hint.clip_text = true
	_lbl_radar_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_radar_hint.add_theme_font_size_override("font_size", 12)
	_lbl_radar_hint.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
	_lbl_radar_hint.text = "Chạm mặt biển để khóa GPS · 2 ngón thu phóng"
	radar_foot.add_child(_lbl_radar_hint)

	var btn_zin := _make_btn("+", Vector2(40, 36), _style_btn, Color.WHITE, "", Color.WHITE, 14)
	btn_zin.pressed.connect(func() -> void: _radar_canvas.zoom_by(1.25))
	radar_foot.add_child(btn_zin)

	var btn_zout := _make_btn("-", Vector2(40, 36), _style_btn, Color.WHITE, "", Color.WHITE, 14)
	btn_zout.pressed.connect(func() -> void: _radar_canvas.zoom_by(0.80))
	radar_foot.add_child(btn_zout)

	# Right Pane: iOS Touch-Safe ScrollContainer (TouchScrollGuard, scroll_deadzone = 18, MOUSE_FILTER_PASS on all children!)
	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "FireControlScroll"
	_right_scroll.scroll_deadzone = 18
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_stretch_ratio = 0.98
	split.add_child(_right_scroll)

	var scroll_stack := VBoxContainer.new()
	scroll_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_stack.add_theme_constant_override("separation", 8)
	_right_scroll.add_child(scroll_stack)

	_build_bastion_panel(scroll_stack)
	_build_s400_panel(scroll_stack)

	# Enforce iOS ScrollContainer touch rule + TouchScrollGuard to prevent accidental missile launches!
	_apply_scroll_pass_filters(scroll_stack)
	TouchScrollGuard.install(_right_scroll)
	TouchScrollGuard.refresh_children(_right_scroll)


func _build_bastion_panel(parent: VBoxContainer) -> void:
	_bastion_controls_vb = VBoxContainer.new()
	_bastion_controls_vb.name = "BastionControls"
	_bastion_controls_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bastion_controls_vb.add_theme_constant_override("separation", 8)
	parent.add_child(_bastion_controls_vb)

	# Card 1: Target Barge Presets & GPS Target Lock
	var card_tgt := PanelContainer.new()
	card_tgt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_tgt.add_theme_stylebox_override("panel", _style_card)
	_bastion_controls_vb.add_child(card_tgt)
	var vb1 := VBoxContainer.new()
	vb1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb1.add_theme_constant_override("separation", 6)
	card_tgt.add_child(vb1)

	vb1.add_child(_make_section_header("gps", "THẢ BIA TÀU MỤC TIÊU & KHÓA GPS", "BIA TÀU & KHÓA GPS", 13, Color(1.0, 0.88, 0.38), Color(1.0, 0.84, 0.32), 16))

	_lbl_bastion_target = Label.new()
	_lbl_bastion_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_bastion_target.add_theme_font_size_override("font_size", 12)
	_lbl_bastion_target.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_lbl_bastion_target.text = "Chưa khóa mục tiêu. Chạm radar biển hoặc thả bia tàu 48m bên dưới."
	vb1.add_child(_lbl_bastion_target)

	var barge_row := HBoxContainer.new()
	barge_row.add_theme_constant_override("separation", 5)
	vb1.add_child(barge_row)

	for preset in [
		["Bia Đông", "Đông", "east"],
		["Đông Nam", "Đ.Nam", "se"],
		["Đông Bắc", "Đ.Bắc", "ne"],
	]:
		var pid: String = str(preset[2])
		var b := _make_btn(str(preset[0]), Vector2(0, 44), _style_btn, Color(0.96, 0.99, 1.0), "ship", Color(1.0, 0.62, 0.34), 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _on_spawn_barge_preset(pid))
		barge_row.add_child(b)
		_register_compact_btn(b, str(preset[0]), str(preset[1]))

	var btn_lock_pin := _make_btn("Khóa Điểm GPS Đang Ghim", Vector2(0, 44), _style_btn_gold, Color(1.0, 0.95, 0.62), "gps", Color(1.0, 0.86, 0.34), 13)
	btn_lock_pin.pressed.connect(_on_lock_pinned_gps_pressed)
	vb1.add_child(btn_lock_pin)
	_register_compact_btn(btn_lock_pin, "Khóa Điểm GPS Đang Ghim", "Khóa GPS Đã Ghim")

	# Card 2: Hydraulic Elevation, Launch P-800 Oniks, Reload & Live Observation
	var card_fire := PanelContainer.new()
	card_fire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_fire.add_theme_stylebox_override("panel", _style_card)
	_bastion_controls_vb.add_child(card_fire)
	var vb2 := VBoxContainer.new()
	vb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb2.add_theme_constant_override("separation", 6)
	card_fire.add_child(vb2)

	vb2.add_child(_make_section_header("missile", "ĐIỀU KHIỂN BỆ PHÓNG K-340P & KHAI HỎA", "BỆ PHÓNG K-340P & HỎA LỰC", 13, Color(1.0, 0.64, 0.36), Color(1.0, 0.56, 0.28), 16))

	_btn_bastion_elev = _make_btn("Nâng Bệ 90°", Vector2(0, 44), _style_btn, Color(0.94, 0.99, 1.0), "arrow_up", Color(0.42, 0.96, 0.80), 13)
	_btn_bastion_elev.pressed.connect(_on_bastion_elevate_pressed)
	vb2.add_child(_btn_bastion_elev)

	_btn_bastion_fire1 = _make_btn("PHÓNG P-800 ONIKS (1 QUẢ)", Vector2(0, 48), _style_btn_fire, Color(1.0, 0.96, 0.92), "missile", Color(1.0, 0.86, 0.42), 13)
	_btn_bastion_fire1.pressed.connect(func() -> void: _on_fire_bastion_pressed(1))
	vb2.add_child(_btn_bastion_fire1)
	_register_compact_btn(_btn_bastion_fire1, "PHÓNG P-800 ONIKS (1 QUẢ)", "PHÓNG P-800 (1 QUẢ)")

	_btn_bastion_fire2 = _make_btn("LOẠT 2 QUẢ", Vector2(0, 46), _style_btn_fire, Color(1.0, 0.95, 0.88), "fire", Color(1.0, 0.82, 0.34), 13)
	_btn_bastion_fire2.pressed.connect(func() -> void: _on_fire_bastion_pressed(2))
	vb2.add_child(_btn_bastion_fire2)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 5)
	vb2.add_child(util_row)

	var btn_reload := _make_btn("Nạp Đạn", Vector2(0, 44), _style_btn, Color(0.94, 0.99, 1.0), "load", Color(0.68, 0.92, 1.0), 12)
	btn_reload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reload.pressed.connect(_on_reload_bastion_pressed)
	util_row.add_child(btn_reload)

	var btn_live := _make_btn("Quan Sát Thực Địa", Vector2(0, 44), _style_btn_active, Color(0.94, 1.0, 0.98), "camera", Color(0.45, 1.0, 0.80), 12)
	btn_live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_live.pressed.connect(func() -> void: open_live_cam("bastion", MissileDefenseSimulator.CameraView.GROUND_CAM))
	util_row.add_child(btn_live)
	_register_compact_btn(btn_live, "Quan Sát Thực Địa", "Thực Địa")


func _build_s400_panel(parent: VBoxContainer) -> void:
	_s400_controls_vb = VBoxContainer.new()
	_s400_controls_vb.name = "S400Controls"
	_s400_controls_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_s400_controls_vb.add_theme_constant_override("separation", 8)
	parent.add_child(_s400_controls_vb)

	# Card 1: Site Toggle + Airspace Target Drone Spawner & 92N6E Radar Lock
	var card_air := PanelContainer.new()
	card_air.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_air.add_theme_stylebox_override("panel", _style_card)
	_s400_controls_vb.add_child(card_air)
	var vb1 := VBoxContainer.new()
	vb1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb1.add_theme_constant_override("separation", 6)
	card_air.add_child(vb1)

	vb1.add_child(_make_section_header("radar", "TRẬN ĐỊA S-400 & MỤC TIÊU KHÔNG PHẬN", "S-400 & KHÔNG PHẬN", 13, Color(0.38, 0.98, 0.68), Color(0.34, 0.98, 0.66), 16))

	var site_row := HBoxContainer.new()
	site_row.add_theme_constant_override("separation", 5)
	vb1.add_child(site_row)

	_btn_s400_nw = _make_btn("Tây Bắc", Vector2(0, 42), _style_btn_active, Color(0.94, 1.0, 0.96), "radar", Color(0.42, 1.0, 0.72), 13)
	_btn_s400_nw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_s400_nw.pressed.connect(func() -> void: _on_select_s400_site("s400_nw"))
	site_row.add_child(_btn_s400_nw)

	_btn_s400_ne = _make_btn("Đông Bắc", Vector2(0, 42), _style_btn, Color(0.94, 0.99, 1.0), "radar", Color(0.68, 0.92, 1.0), 13)
	_btn_s400_ne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_s400_ne.pressed.connect(func() -> void: _on_select_s400_site("s400_ne"))
	site_row.add_child(_btn_s400_ne)

	_lbl_s400_iff_notice = Label.new()
	_lbl_s400_iff_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_s400_iff_notice.add_theme_font_size_override("font_size", 12)
	_lbl_s400_iff_notice.add_theme_color_override("font_color", Color(0.42, 0.96, 0.68))
	_lbl_s400_iff_notice.text = "IFF Xanh: Bảo vệ tuyệt đối UAV-01, CASA-212, EC-225 & VN-8618"
	vb1.add_child(_lbl_s400_iff_notice)

	_lbl_s400_target = Label.new()
	_lbl_s400_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_s400_target.add_theme_font_size_override("font_size", 12)
	_lbl_s400_target.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_lbl_s400_target.text = "Mục tiêu bia bay: Chưa triển khai. Chọn tuyến bay bên dưới."
	vb1.add_child(_lbl_s400_target)

	var drone_row := HBoxContainer.new()
	drone_row.add_theme_constant_override("separation", 5)
	vb1.add_child(drone_row)

	for route in [
		["Bay Ngang", "Ngang", "crossing"],
		["Lao Vào", "Lao Vào", "inbound"],
		["Bay Vòng", "Vòng", "orbit"],
	]:
		var rid: String = str(route[2])
		var b := _make_btn(str(route[0]), Vector2(0, 44), _style_btn, Color(0.96, 0.99, 1.0), "plane", Color(1.0, 0.44, 0.34), 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _on_spawn_drone_route(rid))
		drone_row.add_child(b)
		_register_compact_btn(b, str(route[0]), str(route[1]))

	_btn_s400_lock = _make_btn("Khóa Mục Tiêu 92N6E", Vector2(0, 44), _style_btn_gold, Color(1.0, 0.95, 0.62), "radar", Color(1.0, 0.84, 0.32), 13)
	_btn_s400_lock.pressed.connect(_on_lock_s400_pressed)
	vb1.add_child(_btn_s400_lock)
	_register_compact_btn(_btn_s400_lock, "Khóa Mục Tiêu 92N6E", "Khóa 92N6E")

	# Card 2: Elevate 90 deg, Fire 48N6E3 Intercept, Reload & Live Observation
	var card_fire := PanelContainer.new()
	card_fire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_fire.add_theme_stylebox_override("panel", _style_card)
	_s400_controls_vb.add_child(card_fire)
	var vb2 := VBoxContainer.new()
	vb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb2.add_theme_constant_override("separation", 6)
	card_fire.add_child(vb2)

	vb2.add_child(_make_section_header("missile", "KHAI HỎA ĐÁNH CHẶN 48N6E3 (PN 3D)", "KHAI HỎA 48N6E3 (PN 3D)", 13, Color(1.0, 0.62, 0.36), Color(1.0, 0.56, 0.28), 16))

	_btn_s400_elev = _make_btn("Nâng Bệ 90°", Vector2(0, 44), _style_btn, Color(0.94, 0.99, 1.0), "arrow_up", Color(0.42, 0.96, 0.80), 13)
	_btn_s400_elev.pressed.connect(_on_s400_elevate_pressed)
	vb2.add_child(_btn_s400_elev)

	_btn_s400_fire = _make_btn("PHÓNG ĐÁNH CHẶN S-400", Vector2(0, 48), _style_btn_fire, Color(1.0, 0.96, 0.92), "missile", Color(1.0, 0.86, 0.42), 13)
	_btn_s400_fire.pressed.connect(_on_fire_s400_pressed)
	vb2.add_child(_btn_s400_fire)
	_register_compact_btn(_btn_s400_fire, "PHÓNG ĐÁNH CHẶN S-400", "PHÓNG S-400")

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 5)
	vb2.add_child(util_row)

	var btn_reload := _make_btn("Nạp Đạn", Vector2(0, 44), _style_btn, Color(0.94, 0.99, 1.0), "load", Color(0.68, 0.92, 1.0), 12)
	btn_reload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reload.pressed.connect(_on_reload_s400_pressed)
	util_row.add_child(btn_reload)

	var btn_live := _make_btn("Quan Sát Thực Địa", Vector2(0, 44), _style_btn_active, Color(0.94, 1.0, 0.98), "camera", Color(0.45, 1.0, 0.80), 12)
	btn_live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_live.pressed.connect(func() -> void: open_live_cam("s400", MissileDefenseSimulator.CameraView.GROUND_CAM))
	util_row.add_child(btn_live)
	_register_compact_btn(btn_live, "Quan Sát Thực Địa", "Thực Địa")


func _build_live_cam_mode_ui() -> void:
	_live_root = Control.new()
	_live_root.name = "LiveCamRoot"
	_live_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_root.visible = false
	_safe_root.add_child(_live_root)

	# 1. Top-Left Live Telemetry Pill (Pha phong / Toc do Mach / Do cao / Cu ly)
	_live_tel_panel = PanelContainer.new()
	_live_tel_panel.name = "LiveTelemetryPanel"
	_live_tel_panel.anchor_left = 0.0
	_live_tel_panel.anchor_top = 0.0
	_live_tel_panel.anchor_right = 0.0
	_live_tel_panel.anchor_bottom = 0.0
	_live_tel_panel.offset_left = 0.0
	_live_tel_panel.offset_top = 0.0
	_live_tel_panel.offset_right = 330.0
	_live_tel_panel.offset_bottom = 86.0
	_live_tel_panel.add_theme_stylebox_override("panel", _style_glass_bar)
	_live_tel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_root.add_child(_live_tel_panel)

	var tel_vb := VBoxContainer.new()
	tel_vb.add_theme_constant_override("separation", 3)
	tel_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_tel_panel.add_child(tel_vb)

	_lbl_live_sys = Label.new()
	_lbl_live_sys.add_theme_font_size_override("font_size", 12)
	_lbl_live_sys.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	_lbl_live_sys.text = "BASTION-P · P-800 ONIKS"
	_lbl_live_sys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_live_sys)

	_lbl_live_phase = Label.new()
	_lbl_live_phase.add_theme_font_size_override("font_size", 13)
	_lbl_live_phase.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	_lbl_live_phase.text = "Pha: Sẵn sàng khai hỏa"
	_lbl_live_phase.clip_text = true
	_lbl_live_phase.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_live_phase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_live_phase)

	var metrics_hb := HBoxContainer.new()
	metrics_hb.add_theme_constant_override("separation", 10)
	metrics_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(metrics_hb)

	_lbl_live_mach = Label.new()
	_lbl_live_mach.add_theme_font_size_override("font_size", 12)
	_lbl_live_mach.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	_lbl_live_mach.text = "M 0.00"
	_lbl_live_mach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics_hb.add_child(_lbl_live_mach)

	_lbl_live_alt = Label.new()
	_lbl_live_alt.add_theme_font_size_override("font_size", 12)
	_lbl_live_alt.add_theme_color_override("font_color", Color(0.56, 0.98, 0.74))
	_lbl_live_alt.text = "Độ cao: 0 m"
	_lbl_live_alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics_hb.add_child(_lbl_live_alt)

	_lbl_live_range = Label.new()
	_lbl_live_range.add_theme_font_size_override("font_size", 12)
	_lbl_live_range.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	_lbl_live_range.text = "Cự ly: 0 m"
	_lbl_live_range.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics_hb.add_child(_lbl_live_range)

	# 2. Top-Right Return Button ("Về Phòng Chỉ Huy")
	_btn_live_return = _make_btn("Về Phòng Chỉ Huy", Vector2(158, 46), _style_btn_danger, Color(1.0, 0.95, 0.92), "exit", Color(1.0, 0.82, 0.78), 13)
	_btn_live_return.anchor_left = 1.0
	_btn_live_return.anchor_top = 0.0
	_btn_live_return.anchor_right = 1.0
	_btn_live_return.anchor_bottom = 0.0
	_btn_live_return.offset_left = -164.0
	_btn_live_return.offset_top = 0.0
	_btn_live_return.offset_right = 0.0
	_btn_live_return.offset_bottom = 46.0
	_btn_live_return.pressed.connect(_on_return_to_command_pressed)
	_live_root.add_child(_btn_live_return)

	# 3. Bottom-Center 3 1-Tap Observation Camera Switcher ("Mặt Đất" | "Bám Tên Lửa" | "Đầu Dò")
	_cam_bar_panel = PanelContainer.new()
	_cam_bar_panel.name = "LiveCamBar"
	_cam_bar_panel.anchor_left = 0.5
	_cam_bar_panel.anchor_top = 1.0
	_cam_bar_panel.anchor_right = 0.5
	_cam_bar_panel.anchor_bottom = 1.0
	_cam_bar_panel.offset_left = -212.0
	_cam_bar_panel.offset_top = -60.0
	_cam_bar_panel.offset_right = 212.0
	_cam_bar_panel.offset_bottom = 0.0
	_cam_bar_panel.add_theme_stylebox_override("panel", _style_glass_bar)
	_live_root.add_child(_cam_bar_panel)

	_cam_hb = HBoxContainer.new()
	_cam_hb.add_theme_constant_override("separation", 8)
	_cam_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_cam_bar_panel.add_child(_cam_hb)

	var cam_defs := [
		[MissileDefenseSimulator.CameraView.GROUND_CAM, "Mặt Đất", "Mặt Đất", "eye"],
		[MissileDefenseSimulator.CameraView.MISSILE_CHASE_CAM, "Bám Tên Lửa", "Bám Đạn", "missile"],
		[MissileDefenseSimulator.CameraView.MISSILE_NOSE_CAM, "Đầu Dò", "Đầu Dò", "radar"],
	]
	for cd in cam_defs:
		var cid: int = int(cd[0])
		var b := _make_btn(str(cd[1]), Vector2(124, 46), _style_btn, Color(0.95, 0.99, 1.0), str(cd[3]), Color(0.74, 0.96, 1.0), 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _select_live_camera(cid))
		_cam_hb.add_child(b)
		_cam_btns[cid] = b
		_register_compact_btn(b, str(cd[1]), str(cd[2]))


func _apply_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	var compact := vp_size.x < 760.0 or vp_size.y < 380.0
	var base_pad := 6.0 if compact else 12.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, base_pad)

	var safe_w := maxf(vp_size.x - _safe_root.offset_left + _safe_root.offset_right, 320.0)
	_is_narrow_safe = safe_w < 640.0

	var btn_pad_h := 5.0 if _is_narrow_safe else 8.0
	for sb in [_style_btn, _style_btn_active, _style_btn_gold, _style_btn_danger, _style_btn_pressed]:
		if sb != null:
			sb.content_margin_left = btn_pad_h
			sb.content_margin_right = btn_pad_h
	if _style_card != null:
		_style_card.content_margin_left = 7.0 if _is_narrow_safe else 10.0
		_style_card.content_margin_right = 7.0 if _is_narrow_safe else 10.0

	if _lbl_header_title != null:
		_lbl_header_title.add_theme_font_size_override("font_size", 12 if _is_narrow_safe else 14)
	if _btn_close != null:
		_btn_close.custom_minimum_size = Vector2(72.0 if _is_narrow_safe else 88.0, 40.0 if _is_narrow_safe else 42.0)

	for entry in _compact_label_entries:
		var lb := entry.get("lbl") as Label
		if lb != null and is_instance_valid(lb):
			lb.text = str(entry["short"]) if _is_narrow_safe else str(entry["full"])
			lb.add_theme_font_size_override("font_size", 12 if _is_narrow_safe else 13)
	for entry in _compact_btn_entries:
		var b := entry.get("btn") as Button
		if b != null and is_instance_valid(b):
			b.text = str(entry["short"]) if _is_narrow_safe else str(entry["full"])

	var ret_w := 124.0 if _is_narrow_safe else 158.0
	if _btn_live_return != null:
		_btn_live_return.text = "Về Chỉ Huy" if _is_narrow_safe else "Về Phòng Chỉ Huy"
		_btn_live_return.custom_minimum_size = Vector2(ret_w, 46.0)
		_btn_live_return.offset_left = -(ret_w + 4.0)
		_btn_live_return.offset_right = 0.0
		_btn_live_return.add_theme_font_size_override("font_size", 12 if _is_narrow_safe else 13)
	if _live_tel_panel != null:
		var max_tel_w := maxf(safe_w - ret_w - 14.0, 200.0)
		var tel_w := clampf(safe_w * 0.56, 200.0, minf(360.0, max_tel_w))
		_live_tel_panel.offset_right = tel_w

	var cam_btn_w := 96.0 if _is_narrow_safe else 124.0
	var cam_btn_h := 46.0
	if _cam_hb != null:
		_cam_hb.add_theme_constant_override("separation", 5 if _is_narrow_safe else 8)
	for cid_v: Variant in _cam_btns.keys():
		var cb := _cam_btns[cid_v] as Button
		if cb != null and is_instance_valid(cb):
			cb.custom_minimum_size = Vector2(cam_btn_w, cam_btn_h)
			cb.add_theme_font_size_override("font_size", 12 if _is_narrow_safe else 13)
	if _cam_bar_panel != null:
		var min_bar_w := cam_btn_w * 3.0 + (30.0 if _is_narrow_safe else 40.0)
		var bar_w := clampf(safe_w * (0.90 if _is_narrow_safe else 0.72), min_bar_w, minf(440.0, safe_w - 8.0))
		_cam_bar_panel.offset_left = -bar_w * 0.5
		_cam_bar_panel.offset_right = bar_w * 0.5


func _apply_mode_visibility() -> void:
	var in_console := (_mode == "console_bastion" or _mode == "console_s400")
	var in_live := (_mode == "live_cam")
	if _console_dimmer != null:
		_console_dimmer.visible = in_console
	if _console_frame != null:
		_console_frame.visible = in_console
	if _live_root != null:
		_live_root.visible = in_live
	if _bastion_controls_vb != null:
		_bastion_controls_vb.visible = (_mode == "console_bastion")
	if _s400_controls_vb != null:
		_s400_controls_vb.visible = (_mode == "console_s400")


func _set_btn_style_cached(btn: Button, st: StyleBox) -> void:
	if btn == null or btn.get_theme_stylebox("normal") == st:
		return
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)


func _refresh_radar_cache(snap: Dictionary) -> void:
	if _radar_canvas == null:
		return
	_radar_canvas.cached_snap = snap
	_radar_canvas.has_cached_snap = true
	if _mode == "console_bastion":
		var fleet := IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
		var hq179_v: Variant = fleet.get("hq179_pos", Vector2(433.0, 65.0))
		_radar_canvas.cached_hq179_pos = hq179_v as Vector2 if hq179_v is Vector2 else Vector2(433.0, 65.0)
		var csb_v: Variant = fleet.get("csb8002_pos", Vector2(236.5, 58.0))
		_radar_canvas.cached_csb_pos = csb_v as Vector2 if csb_v is Vector2 else Vector2(236.5, 58.0)
		_radar_canvas.cached_kilo_pos = GameState.sub_pos if GameState != null else Vector2(133.5, 58.0)
		if _cached_psv_node == null or not is_instance_valid(_cached_psv_node):
			_psv_lookup_accum += 0.10
			if _psv_lookup_accum >= 1.0:
				_psv_lookup_accum = 0.0
				var tree := get_tree()
				if tree != null:
					_cached_psv_node = tree.get_first_node_in_group("psv_supply_vessel") as Node3D
		if _cached_psv_node != null and is_instance_valid(_cached_psv_node):
			_radar_canvas.cached_psv_pos = Vector2(_cached_psv_node.global_position.x, _cached_psv_node.global_position.z)
		else:
			_radar_canvas.cached_psv_pos = Vector2(391.5, 72.0)


func _refresh_ui_state() -> void:
	if _sim == null or not is_instance_valid(_sim):
		return
	var tel := _sim.get_telemetry_snapshot()
	var snap := _sim.get_radar_snapshot()
	_refresh_radar_cache(snap)

	if _mode == "console_bastion":
		var elev := float(tel.get("elev_bastion", 0.0))
		var ammo := int(tel.get("ammo_bastion", 0))
		var ready := elev >= 88.5
		var elev_req := _is_site_elev_requested("bastion_se")
		if _ico_header != null:
			UIIcons.set_icon_rect(_ico_header, "missile", Color(1.0, 0.78, 0.32))
		if _lbl_header_title != null:
			_lbl_header_title.text = "K-300P BASTION-P" if _is_narrow_safe else "BẢNG ĐIỀU KHIỂN HỎA LỰC K-300P BASTION-P"
		if _lbl_header_status != null:
			_lbl_header_status.text = "%.0f° | %d/4" % [elev, ammo] if _is_narrow_safe else ("Bệ: %.0f°%s | Đạn: %d/4" % [elev, " (SẴN SÀNG)" if ready else "", ammo])
		if _lbl_radar_hint != null:
			_lbl_radar_hint.text = "Chạm biển để khóa GPS · Chạm Bia Tàu để bắt mục tiêu"
		if _btn_bastion_elev != null:
			if ready:
				_btn_bastion_elev.text = "Hạ Bệ (90°)" if _is_narrow_safe else "Bệ Đã Nâng 90° (Hạ Bệ)"
			elif elev_req:
				_btn_bastion_elev.text = "Hủy Nâng (%.0f°)" % elev if _is_narrow_safe else "Đang Nâng (%.0f°) · Hủy" % elev
			elif elev > 2.0:
				_btn_bastion_elev.text = "Đang Hạ (%.0f°)" % elev
			else:
				_btn_bastion_elev.text = "Nâng Bệ 90°"
			var st := _style_btn_active if ready else (_style_btn_gold if elev_req else _style_btn)
			_set_btn_style_cached(_btn_bastion_elev, st)
		if _lbl_bastion_target != null:
			if bool(snap.get("bastion_locked", false)):
				var txz: Vector2 = snap["bastion_lock_xz"] as Vector2
				var dist := Vector2(169.0, -134.0).distance_to(txz)
				var brg := fposmod(rad_to_deg(atan2(txz.x - 169.0, -(txz.y - (-134.0)))), 360.0)
				_lbl_bastion_target.text = "Khóa: %s | Cự ly %.0fm | Phương vị %03d°" % [str(snap.get("bastion_lock_label", "GPS")), dist, int(round(brg)) % 360]
				_lbl_bastion_target.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
			else:
				_lbl_bastion_target.text = "Chưa khóa mục tiêu. Chạm radar biển hoặc thả Bia Tàu 48m bên dưới."
				_lbl_bastion_target.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))

	elif _mode == "console_s400":
		var sel_site := _sim.get_selected_s400_site()
		var elev := float(tel.get("elev_s400_nw", 0.0)) if sel_site == "s400_nw" else float(tel.get("elev_s400_ne", 0.0))
		var ammo := int(tel.get("ammo_s400_nw", 0)) if sel_site == "s400_nw" else int(tel.get("ammo_s400_ne", 0))
		var ready := elev >= 88.5
		var elev_req := _is_site_elev_requested(sel_site)
		if _ico_header != null:
			UIIcons.set_icon_rect(_ico_header, "radar", Color(0.36, 0.98, 0.66))
		if _lbl_header_title != null:
			_lbl_header_title.text = "S-400 PHÒNG KHÔNG" if _is_narrow_safe else "PHÒNG KHÔNG S-400 (RADAR 91N6E / 92N6E)"
		if _lbl_header_status != null:
			var s_tag := "TB" if (_is_narrow_safe and sel_site == "s400_nw") else ("ĐB" if _is_narrow_safe else ("Tây Bắc" if sel_site == "s400_nw" else "Đông Bắc"))
			_lbl_header_status.text = "%s · %.0f° | %d/8" % [s_tag, elev, ammo] if _is_narrow_safe else "%s · %.0f° | Đạn: %d/8" % [s_tag, elev, ammo]
		if _lbl_radar_hint != null:
			_lbl_radar_hint.text = "Đỏ: Bia bay tập | Xanh IFF: Máy bay ta (khóa an toàn)"
		if _btn_s400_nw != null and _btn_s400_ne != null:
			var nw_st := _style_btn_active if sel_site == "s400_nw" else _style_btn
			var ne_st := _style_btn_active if sel_site == "s400_ne" else _style_btn
			_set_btn_style_cached(_btn_s400_nw, nw_st)
			_set_btn_style_cached(_btn_s400_ne, ne_st)
		if _btn_s400_elev != null:
			if ready:
				_btn_s400_elev.text = "Hạ Bệ (90°)" if _is_narrow_safe else "Bệ Đã Nâng 90° (Hạ Bệ)"
			elif elev_req:
				_btn_s400_elev.text = "Hủy Nâng (%.0f°)" % elev if _is_narrow_safe else "Đang Nâng (%.0f°) · Hủy" % elev
			elif elev > 2.0:
				_btn_s400_elev.text = "Đang Hạ (%.0f°)" % elev
			else:
				_btn_s400_elev.text = "Nâng Bệ 90°"
			var est := _style_btn_active if ready else (_style_btn_gold if elev_req else _style_btn)
			_set_btn_style_cached(_btn_s400_elev, est)
		if _lbl_s400_target != null:
			if bool(snap.get("drone_active", false)) and int(snap.get("drone_state", 0)) == MissileDefenseSimulator.DroneState.FLYING:
				var dp: Vector3 = snap["drone_pos"] as Vector3
				var locked := bool(snap.get("s400_locked", false))
				var s_pos := Vector2(-221.0, -280.0) if sel_site == "s400_nw" else Vector2(221.0, -278.0)
				var rng := s_pos.distance_to(Vector2(dp.x, dp.z))
				_lbl_s400_target.text = "%s: Bia Bay · Độ cao %.0fm · Cự ly %.0fm" % ["92N6E ĐÃ KHÓA" if locked else "PHÁT HIỆN 91N6E", dp.y, rng]
				_lbl_s400_target.add_theme_color_override("font_color", Color(1.0, 0.56, 0.42) if locked else Color(1.0, 0.88, 0.44))
			elif int(snap.get("drone_state", 0)) == MissileDefenseSimulator.DroneState.SHOT_DOWN:
				_lbl_s400_target.text = "Mục tiêu đã bị bắn hạ! Đang bốc khói lao xuống biển..."
				_lbl_s400_target.add_theme_color_override("font_color", Color(0.48, 0.98, 0.72))
			else:
				_lbl_s400_target.text = "Chưa có Máy Bay Bia trên radar. Chọn tuyến bay để triển khai."
				_lbl_s400_target.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))

	elif _mode == "live_cam":
		var sys := str(tel.get("system_type", "bastion"))
		if _lbl_live_sys != null:
			if sys == "s400":
				var sn := "Tây Bắc" if str(tel.get("site_id", "s400_nw")) == "s400_nw" else "Đông Bắc"
				_lbl_live_sys.text = "S-400 (%s) · 48N6E3" % sn
			else:
				_lbl_live_sys.text = "BASTION-P · P-800 ONIKS"
		if _lbl_live_phase != null:
			_lbl_live_phase.text = "Pha: %s" % str(tel.get("phase_label", "Sẵn sàng"))
		if _lbl_live_mach != null:
			_lbl_live_mach.text = "M %.2f (%.0f m/s)" % [float(tel.get("mach", 0.0)), float(tel.get("speed_mps", 0.0))]
		if _lbl_live_alt != null:
			_lbl_live_alt.text = "Độ cao: %.0f m" % float(tel.get("altitude_m", 0.0))
		if _lbl_live_range != null:
			_lbl_live_range.text = "Cự ly: %.0f m" % float(tel.get("range_to_target_m", 0.0))
		_update_cam_button_highlights(int(tel.get("cam_view", 0)))


func _update_cam_button_highlights(active_cam: int) -> void:
	for cid_v: Variant in _cam_btns.keys():
		var cid: int = int(cid_v)
		var btn: Button = _cam_btns[cid] as Button
		if btn != null:
			var st := _style_btn_active if cid == active_cam else _style_btn
			_set_btn_style_cached(btn, st)


# ==============================================================================
# BUTTON & RADAR INTERACTION CALLBACKS
# ==============================================================================
func _on_radar_bastion_tapped(world_xz: Vector2, snapped_barge: bool) -> void:
	if _sim == null:
		return
	if snapped_barge:
		_sim.lock_bastion_to_barge()
		toast_requested.emit("[BASTION-P] Đã khóa radar Monolit-B vào Bia Tàu mục tiêu!")
	else:
		var clamped := _sim.lock_bastion_gps(world_xz)
		toast_requested.emit("[BASTION-P] Đã khóa tọa độ biển GPS (%.0f, %.0f)!" % [clamped.x, clamped.y])
	_refresh_ui_state()


func _on_radar_s400_target_tapped() -> void:
	if _sim == null:
		return
	_sim.lock_s400_target_drone()
	_refresh_ui_state()


func _on_radar_s400_friendly_tapped(aircraft_name: String) -> void:
	_iff_notice_timer = 4.0
	var warn := "IFF QUÂN TA (%s) - KHÓA AN TOÀN, CẤM KHAI HỎA!" % aircraft_name
	if _lbl_s400_iff_notice != null:
		_lbl_s400_iff_notice.text = warn
		_lbl_s400_iff_notice.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	toast_requested.emit("[S-400 IFF] " + warn)


func _on_spawn_barge_preset(preset_id: String) -> void:
	if _sim == null:
		return
	_sim.spawn_target_barge(preset_id)
	_refresh_ui_state()


func _on_lock_pinned_gps_pressed() -> void:
	if _sim == null:
		return
	if GameState != null and GameState.gps_active:
		var clamped := _sim.lock_bastion_gps(Vector2(GameState.gps_target.x, GameState.gps_target.z), GameState.gps_label)
		toast_requested.emit("[BASTION-P] Đã khóa điểm GPS đang ghim: %s (%.0f, %.0f)!" % [GameState.gps_label, clamped.x, clamped.y])
	else:
		toast_requested.emit("[BASTION-P] Chưa có điểm GPS đang ghim trên Tablet! Chạm trực tiếp mặt biển trên radar để khóa.")
	_refresh_ui_state()


func _on_bastion_elevate_pressed() -> void:
	if _sim == null:
		return
	var next_req := not _is_site_elev_requested("bastion_se")
	_local_elev_requested["bastion_se"] = next_req
	_sim.elevate_site("bastion_se", next_req)
	_refresh_ui_state()


func _on_fire_bastion_pressed(salvo_count: int) -> void:
	if _sim == null:
		return
	if _sim.fire_bastion(salvo_count):
		open_live_cam("bastion", MissileDefenseSimulator.CameraView.GROUND_CAM)
	else:
		_refresh_ui_state()


func _on_reload_bastion_pressed() -> void:
	if _sim == null:
		return
	_sim.reload_bastion()
	_refresh_ui_state()


func _on_select_s400_site(site_id: String) -> void:
	if _sim == null:
		return
	_sim.select_s400_site(site_id)
	_refresh_ui_state()


func _on_spawn_drone_route(route_id: String) -> void:
	if _sim == null:
		return
	_sim.spawn_target_drone(route_id)
	_refresh_ui_state()


func _on_lock_s400_pressed() -> void:
	if _sim == null:
		return
	_sim.lock_s400_target_drone()
	_refresh_ui_state()


func _on_s400_elevate_pressed() -> void:
	if _sim == null:
		return
	var sid := _sim.get_selected_s400_site()
	var next_req := not _is_site_elev_requested(sid)
	_local_elev_requested[sid] = next_req
	_sim.elevate_site(sid, next_req)
	_refresh_ui_state()


func _on_fire_s400_pressed() -> void:
	if _sim == null:
		return
	if _sim.fire_s400():
		open_live_cam("s400", MissileDefenseSimulator.CameraView.GROUND_CAM)
	else:
		_refresh_ui_state()


func _on_reload_s400_pressed() -> void:
	if _sim == null:
		return
	_sim.reload_s400()
	_refresh_ui_state()


func _select_live_camera(cam_mode: int) -> void:
	if _sim == null:
		return
	_sim.set_camera_view(cam_mode)
	_update_cam_button_highlights(cam_mode)


func _on_return_to_command_pressed() -> void:
	close_hud()


func _on_sim_announcement(msg: String) -> void:
	toast_requested.emit(msg)


func _on_sim_site_changed(_site_id: String) -> void:
	if visible:
		_refresh_ui_state()


func _on_sim_live_obs_changed(active: bool, cam_mode: int) -> void:
	if active and _mode == "live_cam":
		_update_cam_button_highlights(cam_mode)
