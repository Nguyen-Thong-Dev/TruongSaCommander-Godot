extends CanvasLayer
class_name CommanderTablet

## Wave 5 `Tablet Thủ Trưởng` (`CommanderTablet.tscn` — 5 Full Apps in 1):
## - Tab 1 (0): Bản Đồ & GPS (2-finger pinch zoom & pan, live fleet/island/open-ocean map, Pin GPS & Fast Travel)
## - Tab 2 (1): Chỉ Huy Đảo & Hạm Đội (5 Garrison Orders + 5 Fleet/Aviation Autonomous Missions)
## - Tab 3 (2): Dân Vận & Đời Sống (Living island civic requests, optional Pin GPS / Dismiss)
## - Tab 4 (3): Hồ Sơ & Nhật Ký (Commander stats, resources, 7 Wonders, user://photos/ Album, Diary, Save/Load)
## - Tab 5 (4): Cài Đặt (Graphics Mượt/Cao/Tối Đa, Touch Sensitivity, Audio Volume, Time Speed 1x–10x)

signal tablet_closed
signal tablet_toggle_requested(tab_idx: int)
signal fast_travel_requested(world_pos: Vector3, yaw_rad: float, label: String)
signal save_requested
signal load_requested
signal outfit_modal_requested
signal direct_command_kilo636_requested
signal flycam_requested
signal aircraft_observer_requested(aircraft_id: String)
signal joystick_customizer_requested
signal return_to_main_menu_requested
signal play_cinematic_intro_requested

const MAP_POIS: Array[Dictionary] = [
	{"id": "home", "icon": "home", "name": "Nhà Riêng Thủ Trưởng", "pos": Vector3(113.2, 2.65, -125.2), "yaw": -PI * 0.5, "col": Color(1.0, 0.86, 0.34), "tp": true},
	{"id": "office", "icon": "hq", "name": "Phòng Làm Việc Thủ Trưởng", "pos": Vector3(14.0, 2.65, -206.6), "yaw": 0.0, "col": Color(1.0, 0.44, 0.38), "tp": true},
	{"id": "plaza", "icon": "flag", "name": "Quảng Trường & Cột Mốc", "pos": Vector3(0.0, 2.65, -126.0), "yaw": 0.0, "col": Color(1.0, 0.32, 0.28), "tp": true},
	{"id": "jeep", "icon": "jeep", "name": "Xe Chỉ Huy UAZ-469", "pos": Vector3(104.0, 2.70, -135.0), "yaw": -1.55, "col": Color(0.76, 0.96, 0.42), "tp": true},
	{"id": "pier", "icon": "submarine", "name": "Quân Cảng & Kilo 636 HQ-182", "pos": Vector3(58.0, 3.05, 1.5), "yaw": 0.0, "col": Color(0.32, 0.92, 1.0), "tp": true},
	{"id": "csb8002", "icon": "csb", "name": "Tàu CSB 8002", "pos": Vector3(224.0, 2.85, 58.0), "yaw": -PI * 0.5, "col": Color(1.0, 0.56, 0.24), "tp": true},
	{"id": "hq179_pier", "icon": "anchor", "name": "Cầu Cảng Kỳ Hạm HQ-179", "pos": Vector3(375.5, 3.05, 62.0), "yaw": -PI * 0.5, "col": Color(0.42, 0.90, 1.0), "tp": true},
	{"id": "cq", "icon": "boat", "name": "Xuồng Tuần Tra CQ-01", "pos": Vector3(106.0, 3.05, -8.0), "yaw": 0.0, "col": Color(0.38, 0.98, 0.66), "tp": true},
	{"id": "heli", "icon": "helicopter", "name": "Sân Đỗ Trực Thăng EC-225", "pos": Vector3(121.0, 2.75, -260.0), "yaw": -0.82, "col": Color(0.98, 0.72, 0.28), "tp": true},
	{"id": "air_terminal", "icon": "plane", "name": "Nhà Ga Hàng Không Trường Sa", "pos": Vector3(76.0, 2.65, -242.0), "yaw": 0.0, "col": Color(0.36, 0.86, 1.0), "tp": true},
	{"id": "uav", "icon": "uav", "name": "Tiểu Đoàn UAV", "pos": Vector3(-84.0, 2.65, -261.8), "yaw": 0.0, "col": Color(0.28, 0.96, 0.64), "tp": true},
	{"id": "brigade", "icon": "soldier", "name": "Căn Cứ Lữ Đoàn HQĐB 147", "pos": Vector3(196.0, 2.65, -214.0), "yaw": 0.0, "col": Color(0.45, 0.85, 0.42), "tp": true},
	{"id": "bastion_site", "icon": "missile", "name": "Trận Địa Bastion-P", "pos": Vector3(146.0, 2.65, -138.0), "yaw": 0.0, "col": Color(1.0, 0.42, 0.30), "tp": true},
	{"id": "lighthouse", "icon": "lighthouse", "name": "Hải Đăng Trường Sa (Ban Công 30m)", "pos": Vector3(216.0, 2.65, -130.6), "yaw": PI, "col": Color(1.0, 0.88, 0.34), "tp": true},
	{"id": "s400_site", "icon": "radar", "name": "Trận Địa S-400 Tây Bắc", "pos": Vector3(-198.0, 2.65, -280.0), "yaw": 0.0, "col": Color(0.32, 0.88, 1.0), "tp": true},
	{"id": "s400_site_ne", "icon": "radar", "name": "Trận Địa S-400 Đông Bắc", "pos": Vector3(198.0, 2.65, -278.0), "yaw": 0.0, "col": Color(0.32, 0.88, 1.0), "tp": true},
	{"id": "aewc_bunker", "icon": "radar", "name": "Hầm Chỉ Huy Cảnh Báo Sớm AEW&C", "pos": Vector3(-20.0, 2.65, -361.0), "yaw": 0.0, "col": Color(0.24, 0.94, 0.88), "tp": true},
	{"id": "town", "icon": "school", "name": "Thị Trấn · Trường Học · Y Tế", "pos": Vector3(-142.0, 2.65, -226.0), "yaw": 0.0, "col": Color(0.86, 0.78, 0.98), "tp": true},
	{"id": "volleyball", "icon": "volleyball", "name": "Công Viên Thể Thao & Bóng Chuyền 3v3", "pos": Vector3(-116.0, 2.65, -135.0), "yaw": PI, "col": Color(0.98, 0.78, 0.28), "tp": true},
	{"id": "market", "icon": "market", "name": "Chợ Thị Trấn Trường Sa", "pos": Vector3(-83.0, 2.55, -189.0), "yaw": 0.0, "col": Color(1.0, 0.72, 0.28), "tp": true},
	{"id": "lock", "icon": "fish", "name": "Âu Tàu Ngư Dân & Trạm Hải Sản", "pos": Vector3(-174.0, 2.80, -120.2), "yaw": PI, "col": Color(0.36, 0.84, 0.96), "tp": true},
	{"id": "dk1", "icon": "dk1", "name": "Nhà Giàn DK1/15 (Ngoài khơi)", "pos": Vector3(1561.0, 17.6, 1320.5), "yaw": 0.7, "col": Color(1.0, 0.76, 0.22), "tp": true},
	{"id": "stt", "icon": "island", "name": "Đảo Song Tử Tây (Hải đăng 36m)", "pos": Vector3(-720.0, 4.0, -1598.0), "yaw": 0.0, "col": Color(0.44, 0.94, 0.62), "tp": true},
	{"id": "sinhton", "icon": "island", "name": "Đảo Sinh Tồn", "pos": Vector3(1320.0, 4.0, 382.0), "yaw": 0.0, "col": Color(0.44, 0.94, 0.62), "tp": true},
	{"id": "namyet", "icon": "island", "name": "Đảo Nam Yết", "pos": Vector3(-1350.0, 4.0, -234.0), "yaw": 0.0, "col": Color(0.44, 0.94, 0.62), "tp": true},
	{"id": "da_lon", "icon": "missile", "name": "Đảo Đá Lớn (Tập Trận)", "pos": Vector3(2734.0, 2.35, -2374.0), "yaw": 0.78, "col": Color(1.0, 0.52, 0.28), "tp": true},
	{"id": "da_tay", "icon": "island", "name": "Đảo Đá Tây (San Hô)", "pos": Vector3(-2950.0, 2.15, 1512.0), "yaw": 0.0, "col": Color(0.28, 0.94, 0.84), "tp": true},
	{"id": "an_bang", "icon": "lighthouse", "name": "Đảo An Bang (Hải Đăng Cổ)", "pos": Vector3(3250.0, 2.10, 2096.0), "yaw": PI, "col": Color(1.0, 0.88, 0.36), "tp": true},
	{"id": "reef", "icon": "swim", "name": "Bãi San Hô Cạn & Cá Rạn", "pos": Vector3(-1275.0, 0.0, -1515.0), "yaw": 0.0, "col": Color(0.24, 0.94, 0.86), "tp": false},
	{"id": "abyss", "icon": "anchor", "name": "Rãnh 250m & Xác Tàu Cổ (-182m)", "pos": Vector3(2260.0, -182.0, -2500.0), "yaw": 0.0, "col": Color(0.86, 0.54, 0.98), "tp": false},
]


class ArchipelagoMapCanvas extends Control:
	signal poi_selected(poi: Dictionary)

	const ARCHIPELAGO_LABEL_IDS: Dictionary = {
		"dk1": true,
		"stt": true,
		"sinhton": true,
		"namyet": true,
		"da_lon": true,
		"da_tay": true,
		"an_bang": true,
		"plaza": true,
	}

	var pan_world: Vector2 = Vector2(0.0, -180.0)
	var zoom_px_per_m: float = 0.62 # Island view default (~0.62 px/m); Archipelago view (0.040 px/m, min 0.020)
	var player_pos: Vector3 = Vector3(116.8, 2.95, -119.6)
	var selected_poi: Dictionary = {}

	var _touches: Dictionary = {} # touch_index -> Vector2
	var _prev_pinch_dist: float = 0.0
	var _mouse_dragging: bool = false
	var _drag_moved_px: float = 0.0
	var _fishing_town_ref: Node = null
	var _ellipse_fill: PackedVector2Array = PackedVector2Array()
	var _ellipse_ring: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		_ellipse_fill.resize(20)
		_ellipse_ring.resize(21)

	func _exit_tree() -> void:
		_fishing_town_ref = null
		_ellipse_fill.clear()
		_ellipse_ring.clear()

	func set_island_view() -> void:
		pan_world = Vector2(0.0, -185.0)
		zoom_px_per_m = 0.62
		queue_redraw()

	func set_archipelago_view() -> void:
		pan_world = Vector2(150.0, -150.0)
		zoom_px_per_m = 0.040
		queue_redraw()

	func zoom_by(factor: float) -> void:
		zoom_px_per_m = clampf(zoom_px_per_m * factor, 0.020, 1.8)
		queue_redraw()

	func _draw_island_ellipse(center_w: Vector2, rx_m: float, rz_m: float, fill_col: Color, outline_col: Color, min_rx_px: float = 7.0) -> void:
		var sc := _world_to_screen(center_w.x, center_w.y)
		var rx_px := maxf(min_rx_px, rx_m * zoom_px_per_m)
		var aspect := rz_m / maxf(rx_m, 1.0)
		var rz_px := maxf(min_rx_px * aspect, rz_m * zoom_px_per_m)
		if sc.x + rx_px < -24.0 or sc.x - rx_px > size.x + 24.0 or sc.y + rz_px < -24.0 or sc.y - rz_px > size.y + 24.0:
			return
		for k in range(20):
			var a := (float(k) / 20.0) * TAU
			var pt := Vector2(sc.x + cos(a) * rx_px, sc.y + sin(a) * rz_px)
			_ellipse_fill[k] = pt
			_ellipse_ring[k] = pt
		_ellipse_ring[20] = _ellipse_fill[0]
		draw_colored_polygon(_ellipse_fill, fill_col)
		if outline_col.a > 0.01:
			draw_polyline(_ellipse_ring, outline_col, 1.5, true)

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

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.device == InputEvent.DEVICE_ID_EMULATION:
				return
			var rect := get_global_rect()
			var local_pos := t.position - rect.position
			if t.pressed:
				if not rect.has_point(t.position):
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
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION or _touches.size() > 0:
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				zoom_by(1.18)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				zoom_by(0.85)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_mouse_dragging = true
					_drag_moved_px = 0.0
				else:
					if _mouse_dragging and _drag_moved_px < 10.0:
						_handle_tap(mb.position)
					_mouse_dragging = false
				accept_event()
		elif event is InputEventMouseMotion and _mouse_dragging:
			var mm := event as InputEventMouseMotion
			if mm.device == InputEvent.DEVICE_ID_EMULATION or _touches.size() > 0:
				return
			_drag_moved_px += mm.relative.length()
			pan_world -= mm.relative / maxf(zoom_px_per_m, 0.001)
			queue_redraw()
			accept_event()

	func _handle_tap(tap_pos: Vector2) -> void:
		var best_poi: Dictionary = {}
		var best_d := 36.0
		for poi in MAP_POIS:
			var wp: Vector3 = poi["pos"]
			var sp := _world_to_screen(wp.x, wp.z)
			var d := sp.distance_to(tap_pos)
			if d < best_d:
				best_d = d
				best_poi = poi
		if best_poi.is_empty():
			var w2 := _screen_to_world(tap_pos)
			best_poi = {
				"id": "custom",
				"icon": "gps",
				"name": "Điểm tọa độ (%.0f, %.0f)" % [w2.x, w2.y],
				"pos": Vector3(w2.x, 3.0, w2.y),
				"yaw": 0.0,
				"tp": false,
			}
		selected_poi = best_poi
		poi_selected.emit(best_poi)
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.09, 0.17))

		# Subtle nautical latitude/longitude grid (scales cleanly down to 0.020 px/m!)
		var step_m := 1000.0 if zoom_px_per_m < 0.06 else (500.0 if zoom_px_per_m < 0.2 else 100.0)
		var tl := _screen_to_world(Vector2.ZERO)
		var br := _screen_to_world(size)
		var gx: float = floorf(tl.x / step_m) * step_m
		while gx <= br.x:
			var sx := _world_to_screen(gx, 0.0).x
			draw_line(Vector2(sx, 0.0), Vector2(sx, size.y), Color(0.10, 0.34, 0.48, 0.25), 1.0)
			gx += step_m
		var gz: float = floorf(tl.y / step_m) * step_m
		while gz <= br.y:
			var sy := _world_to_screen(0.0, gz).y
			draw_line(Vector2(0.0, sy), Vector2(size.x, sy), Color(0.10, 0.34, 0.48, 0.25), 1.0)
			gz += step_m

		# 1. Draw Truong Sa Lon Island Superellipse + Runway
		var poly := PackedVector2Array()
		for i in range(36):
			var ang := (float(i) / 36.0) * TAU
			var sr := OceanPhysics.truong_sa_shore_radius(ang)
			var wx := OceanPhysics.ISLAND_CENTER.x + cos(ang) * sr
			var wz := OceanPhysics.ISLAND_CENTER.y + sin(ang) * sr
			poly.append(_world_to_screen(wx, wz))
		if poly.size() >= 3:
			draw_colored_polygon(poly, Color(0.18, 0.48, 0.26, 0.85))
			draw_polyline(poly, Color(0.84, 0.78, 0.56, 0.85), 1.8, true)

		var r_a := _world_to_screen(-170.0, -326.0)
		var r_b := _world_to_screen( 170.0, -326.0)
		draw_line(r_a, r_b, Color(0.84, 0.88, 0.92, 0.8), maxf(2.0, 14.0 * zoom_px_per_m))

		# 1B. Outer Deepwater Frigate Pier (Flagship HQ-179 x=[362..380], z=[-10..145]) & Zone B Bridge ([354..362, -10..14])
		if zoom_px_per_m >= 0.06:
			var br_tl := _world_to_screen(354.0, -10.0)
			var br_br := _world_to_screen(362.0, 14.0)
			var br_rect := Rect2(br_tl, Vector2(maxf(2.0, br_br.x - br_tl.x), maxf(3.0, br_br.y - br_tl.y)))
			draw_rect(br_rect, Color(0.62, 0.68, 0.74, 0.88))
			var fp_tl := _world_to_screen(362.0, -10.0)
			var fp_br := _world_to_screen(380.0, 145.0)
			var fp_rect := Rect2(fp_tl, Vector2(maxf(3.0, fp_br.x - fp_tl.x), maxf(10.0, fp_br.y - fp_tl.y)))
			draw_rect(fp_rect, Color(0.68, 0.74, 0.80, 0.92))
			draw_rect(fp_rect, Color(0.96, 0.86, 0.42, 0.86), false, 1.4)
			var bcn_sc := _world_to_screen(371.0, 143.5)
			draw_circle(bcn_sc, maxf(2.0, 2.4 * zoom_px_per_m), Color(0.24, 0.96, 0.56, 0.95))

			# Relocated SE Cape Truong Sa Lighthouse tower & golden beacon halo at (216.0, -138.0)
			var lh_sc := _world_to_screen(216.0, -138.0)
			if Rect2(Vector2(-32.0, -32.0), size + Vector2(64.0, 64.0)).has_point(lh_sc):
				var halo_r := maxf(6.5, 11.0 * zoom_px_per_m)
				draw_circle(lh_sc, halo_r, Color(1.0, 0.88, 0.32, 0.22))
				draw_arc(lh_sc, halo_r, 0.0, TAU, 20, Color(1.0, 0.90, 0.42, 0.72), 1.3, true)
				var tower_r := maxf(3.0, 4.0 * zoom_px_per_m)
				draw_circle(lh_sc, tower_r, Color(0.98, 0.96, 0.90, 0.96))
				draw_arc(lh_sc, tower_r, 0.0, TAU, 16, Color(0.88, 0.24, 0.22, 0.95), 1.4, true)

		# 2. Draw All 6 Offshore Island Landmasses/Outlines + Coral Reef & Abyssal Trench Zones
		_draw_island_ellipse(Vector2(-720.0, -1650.0), 92.0, 62.0, Color(0.20, 0.56, 0.32, 0.88), Color(0.82, 0.78, 0.56, 0.85), 7.0)
		_draw_island_ellipse(Vector2(1320.0, 340.0), 78.0, 50.0, Color(0.20, 0.56, 0.32, 0.88), Color(0.82, 0.78, 0.56, 0.85), 6.5)
		_draw_island_ellipse(Vector2(-1350.0, -280.0), 86.0, 56.0, Color(0.20, 0.56, 0.32, 0.88), Color(0.82, 0.78, 0.56, 0.85), 6.8)
		# Dao Da Lon (Rugged Training Island): basalt-olive landmass + tactical amber outline + 30m ridge contour
		_draw_island_ellipse(Vector2(2850.0, -2450.0), 185.0, 135.0, Color(0.38, 0.42, 0.28, 0.90), Color(1.0, 0.58, 0.28, 0.92), 9.5)
		_draw_island_ellipse(Vector2(2868.0, -2465.0), 92.0, 62.0, Color(0.48, 0.44, 0.30, 0.65), Color(0.95, 0.72, 0.42, 0.55), 4.5)
		# Dao Da Tay (Coral Reef Shoal & Sea Outpost): turquoise lagoon halo + emerged white coral sandbar
		_draw_island_ellipse(Vector2(-2950.0, 1450.0), 156.0, 114.0, Color(0.16, 0.76, 0.74, 0.34), Color(0.24, 0.86, 0.84, 0.45), 9.5)
		_draw_island_ellipse(Vector2(-2950.0, 1450.0), 115.0, 82.0, Color(0.72, 0.78, 0.64, 0.88), Color(0.32, 0.96, 0.86, 0.90), 7.2)
		# Dao An Bang (Rocky Crag & Antique Lighthouse): dark coastal crag + warm golden outline
		_draw_island_ellipse(Vector2(3250.0, 2150.0), 98.0, 72.0, Color(0.34, 0.44, 0.32, 0.90), Color(1.0, 0.88, 0.38, 0.92), 7.2)

		var reef_r := maxf(6.5, 82.0 * zoom_px_per_m)
		draw_circle(_world_to_screen(-1275.0, -1515.0), reef_r, Color(0.16, 0.76, 0.74, 0.55))
		var abyss_r := maxf(7.0, 110.0 * zoom_px_per_m)
		draw_circle(_world_to_screen(2260.0, -2500.0), abyss_r, Color(0.32, 0.16, 0.48, 0.65))

		# 3. Active GPS Line
		var p_sc := _world_to_screen(player_pos.x, player_pos.z)
		if GameState.gps_active:
			var g_sc := _world_to_screen(GameState.gps_target.x, GameState.gps_target.z)
			draw_line(p_sc, g_sc, Color(1.0, 0.86, 0.24, 0.88), 2.2, true)
			draw_arc(g_sc, 10.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.28), 2.2, true)

		# 4. Live Fleet & Whale Moving Markers
		var snap := IslandCommandManager.get_fleet_snapshot()
		var csb_pos_v: Variant = snap.get("csb8002_pos", Vector2(236.5, 58.0))
		var csb_pos: Vector2 = csb_pos_v as Vector2 if csb_pos_v is Vector2 else Vector2(236.5, 58.0)
		var hq179_pos_v: Variant = snap.get("hq179_pos", Vector2(392.0, 62.0))
		var hq179_pos: Vector2 = hq179_pos_v as Vector2 if hq179_pos_v is Vector2 else Vector2(392.0, 62.0)
		var hq179_sc := _world_to_screen(hq179_pos.x, hq179_pos.y)
		if Rect2(Vector2(-32, -32), size + Vector2(64, 64)).has_point(hq179_sc):
			draw_arc(hq179_sc, 13.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.36, 0.52), 1.4, true)
		var live_units := [
			["Kỳ Hạm HQ-179", hq179_pos, Color(1.0, 0.88, 0.36), "ship"],
			["Kilo 636", GameState.sub_pos, Color(0.32, 0.94, 1.0), "submarine"],
			["Tàu CSB 8002", csb_pos, Color(1.0, 0.58, 0.24), "csb"],
			["HQ-377", snap.get("hq377_pos", Vector2(166.5, 52.0)), Color(0.45, 1.0, 0.65), "ship"],
			["HQ-378", snap.get("hq378_pos", Vector2(201.5, 52.0)), Color(0.45, 1.0, 0.65), "ship"],
			["HQ-375 (Ụ nổi)", snap.get("hq375_pos", Vector2(303.0, 58.0)), Color(1.0, 0.88, 0.42), "ship"],
			["HQ-571", snap.get("hq561_pos", Vector2(-66, 760)), Color(1.0, 0.68, 0.34), "ship"],
			["Cá Voi", Vector2(GameState.whale_world_pos.x, GameState.whale_world_pos.z), Color(0.54, 0.84, 1.0), "fish"],
		]
		if bool(snap.get("ka27pl_airborne", false)):
			var kp_v: Variant = snap.get("ka27pl_pos", Vector3(hq179_pos.x, 5.44, hq179_pos.y))
			var kp2 := Vector2((kp_v as Vector3).x, (kp_v as Vector3).z) if kp_v is Vector3 else (kp_v as Vector2 if kp_v is Vector2 else hq179_pos)
			live_units.append(["Ka-27PL ASW", kp2, Color(0.42, 0.98, 0.88), "helicopter"])
		if bool(snap.get("csb_heli_airborne", false)):
			var hp_v: Variant = snap.get("csb_heli_pos", Vector3(csb_pos.x, 4.65, csb_pos.y))
			var hp2 := Vector2((hp_v as Vector3).x, (hp_v as Vector3).z) if hp_v is Vector3 else (hp_v as Vector2 if hp_v is Vector2 else csb_pos)
			live_units.append(["SAR 8002", hp2, Color(1.0, 0.90, 0.34), "helicopter"])
		var dk1_hp_v: Variant = snap.get("dk1_heli_pos", Vector3(156.0, 2.66, -266.0))
		var dk1_hp2 := Vector2((dk1_hp_v as Vector3).x, (dk1_hp_v as Vector3).z) if dk1_hp_v is Vector3 else (dk1_hp_v as Vector2 if dk1_hp_v is Vector2 else Vector2(156.0, -266.0))
		var dk1_airborne := bool(snap.get("dk1_heli_airborne", false))
		var dk1_heli_col := Color(0.36, 0.96, 1.0) if dk1_airborne else Color(0.66, 0.86, 1.0)
		if dk1_airborne:
			var pad_a := _world_to_screen(156.0, -266.0)
			var pad_b := _world_to_screen(1555.0, 1315.0)
			draw_line(pad_a, pad_b, Color(0.36, 0.92, 1.0, 0.34), 1.4, true)
			var dk1_sc := _world_to_screen(dk1_hp2.x, dk1_hp2.y)
			if Rect2(Vector2(-24, -24), size + Vector2(48, 48)).has_point(dk1_sc):
				draw_arc(dk1_sc, 11.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.36, 0.85), 1.6, true)
		live_units.append(["VN-8618 DK1", dk1_hp2, dk1_heli_col, "helicopter"])
		if bool(snap.get("c295m_airborne", false)):
			var c295m_v: Variant = snap.get("c295m_pos", Vector3(90.0, 2.585, -296.0))
			var c295m_p2 := Vector2((c295m_v as Vector3).x, (c295m_v as Vector3).z) if c295m_v is Vector3 else Vector2(90.0, -296.0)
			live_units.append(["C295-8901", c295m_p2, Color(0.46, 0.94, 1.0), "plane"])
		if bool(snap.get("c295_aewc_airborne", false)):
			var aewc_v: Variant = snap.get("c295_aewc_pos", Vector3(142.0, 2.585, -296.0))
			var aewc_p2 := Vector2((aewc_v as Vector3).x, (aewc_v as Vector3).z) if aewc_v is Vector3 else Vector2(142.0, -296.0)
			if bool(snap.get("c295_aewc_on_station", false)):
				var aewc_sc := _world_to_screen(aewc_p2.x, aewc_p2.y)
				if Rect2(Vector2(-32, -32), size + Vector2(64, 64)).has_point(aewc_sc):
					draw_arc(aewc_sc, 16.0, 0.0, TAU, 24, Color(0.32, 0.98, 0.74, 0.72), 1.5, true)
			live_units.append(["AEWC-8904", aewc_p2, Color(0.36, 0.98, 0.76), "radar"])
		for u in live_units:
			var up: Vector2 = u[1]
			var sp := _world_to_screen(up.x, up.y)
			if Rect2(Vector2(-20, -20), size + Vector2(40, 40)).has_point(sp):
				var ucol: Color = u[2]
				draw_circle(sp, 7.5, Color(0.02, 0.08, 0.16, 0.88))
				draw_arc(sp, 7.5, 0.0, TAU, 16, ucol, 1.2, true)
				if UIIcons != null:
					draw_texture_rect(UIIcons.get_icon(str(u[3]), ucol), Rect2(sp - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), false)
				if font != null:
					draw_string(font, sp + Vector2(10.0, 4.0), str(u[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ucol)

		# 4B. Live 6 Offshore Fishing Boats (4 Day Deep-Sea + 2 Night Squid Boats via group "fishing_lock_and_town")
		if _fishing_town_ref == null or not is_instance_valid(_fishing_town_ref):
			var tree := get_tree()
			if tree != null:
				_fishing_town_ref = tree.get_first_node_in_group("fishing_lock_and_town")
		if _fishing_town_ref != null and _fishing_town_ref.has_method("get_fishing_boats_telemetry"):
			var boats_v: Variant = _fishing_town_ref.call("get_fishing_boats_telemetry")
			if boats_v is Array:
				var vis_rect := Rect2(Vector2(-24.0, -24.0), size + Vector2(48.0, 48.0))
				for b_item in (boats_v as Array):
					if not (b_item is Dictionary):
						continue
					var bd := b_item as Dictionary
					var bpos_v: Variant = bd.get("pos", Vector3.ZERO)
					var bp3: Vector3 = bpos_v as Vector3 if bpos_v is Vector3 else Vector3.ZERO
					var bsp := _world_to_screen(bp3.x, bp3.z)
					if not vis_rect.has_point(bsp):
						continue
					var bname := str(bd.get("name", ""))
					var is_squid := bool(bd.get("is_night_squid", false))
					var at_sea := bool(bd.get("at_sea", false))
					var lights_on := bool(bd.get("lights_on", false))
					var lbl_col := Color(0.42, 0.92, 0.98)
					if is_squid and lights_on:
						# Warm glowing yellow-green marker for active night squid-jigging boats!
						draw_circle(bsp, 10.5, Color(0.82, 1.0, 0.28, 0.24))
						draw_circle(bsp, 6.8, Color(0.86, 1.0, 0.36, 0.52))
						draw_circle(bsp, 3.8, Color(0.95, 1.0, 0.58, 1.0))
						draw_arc(bsp, 6.8, 0.0, TAU, 16, Color(0.86, 1.0, 0.38, 0.96), 1.3, true)
						lbl_col = Color(0.88, 1.0, 0.42)
					else:
						var bcol := Color(0.76, 0.90, 0.44) if is_squid else (Color(0.38, 0.92, 0.98) if at_sea else Color(0.96, 0.78, 0.36))
						lbl_col = bcol
						draw_circle(bsp, 5.8, Color(0.02, 0.08, 0.16, 0.88))
						draw_arc(bsp, 5.8, 0.0, TAU, 14, bcol, 1.2, true)
						if UIIcons != null:
							draw_texture_rect(UIIcons.get_icon("boat", bcol), Rect2(bsp - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), false)
					var show_boat_lbl := (at_sea and zoom_px_per_m >= 0.032) or (not at_sea and zoom_px_per_m >= 0.32)
					if font != null and show_boat_lbl and not bname.is_empty():
						draw_string(font, bsp + Vector2(9.0, 4.0), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lbl_col)

		# 5. Landmark POIs (Vector UIIcons + clean labels)
		for poi in MAP_POIS:
			var wp: Vector3 = poi["pos"]
			var sp := _world_to_screen(wp.x, wp.z)
			if not Rect2(Vector2(-30, -30), size + Vector2(60, 60)).has_point(sp):
				continue
			var is_sel := (not selected_poi.is_empty() and str(selected_poi.get("name", "")) == str(poi["name"]))
			var pcol: Color = poi["col"]
			var rad := 9.0 if is_sel else 7.5
			draw_circle(sp, rad, Color(0.02, 0.08, 0.16, 0.90))
			draw_arc(sp, rad, 0.0, TAU, 18, pcol, 1.4 if is_sel else 1.1, true)
			if UIIcons != null:
				var isz := 14.0 if is_sel else 12.0
				draw_texture_rect(UIIcons.get_icon(str(poi["icon"]), pcol), Rect2(sp - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false)
			if is_sel:
				draw_arc(sp, 13.0, 0.0, TAU, 24, Color(1.0, 0.95, 0.45), 2.2, true)
			var pid := str(poi["id"])
			var skip_dup_ship_lbl := (
				(pid == "csb8002" and csb_pos.distance_to(Vector2(wp.x, wp.z)) < 45.0)
				or (pid == "hq179_pier" and hq179_pos.distance_to(Vector2(wp.x, wp.z)) < 45.0)
			)
			if font != null and not skip_dup_ship_lbl and (zoom_px_per_m > 0.22 or not bool(poi["tp"]) or ARCHIPELAGO_LABEL_IDS.has(pid)):
				draw_string(font, sp + Vector2(11.0, 4.0), str(poi["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.98, 1.0, 0.94))

		# 6. Player Position Marker
		draw_circle(p_sc, 6.5, Color(1.0, 0.98, 0.96))
		draw_arc(p_sc, 9.5, 0.0, TAU, 20, Color(0.28, 0.94, 1.0), 2.2, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.32, 0.80, 0.96, 0.65), false, 1.6)


var _safe_root: Control = null
var _frame: PanelContainer = null
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _active_tab: int = 0
var _player_ref: Node3D = null

# Tab 1 Map refs
var _map_canvas: ArchipelagoMapCanvas = null
var _lbl_map_sel: Label = null
var _btn_map_pin: Button = null
var _btn_map_tp: Button = null
var _selected_poi: Dictionary = {}

# Tab 2 Command refs
var _lbl_garrison_status: Label = null
var _lbl_fleet_status: Label = null
var _lbl_hq179_status: Label = null
var _btn_hq179_ka27_toggle: Button = null
var _btn_hq179_boat_toggle: Button = null
var _lbl_csb8002_status: Label = null
var _btn_csb_heli_toggle: Button = null
var _btn_dk1_heli_sortie: Button = null
var _lbl_c295m_status: Label = null
var _lbl_c295_aewc_status: Label = null
var _btn_c295_aewc_scramble: Button = null
var _btn_c295_aewc_recall: Button = null

# Tab 3 Civic refs
var _civic_list_vb: VBoxContainer = null

# Tab 4 Profile & Album refs
var _profile_vb: VBoxContainer = null
var _photo_thumb_cache: Dictionary = {} # path -> ImageTexture
var _pending_thumb_loads: Array[Dictionary] = []
var _cmd_refresh_accum: float = 0.0

# Tab 5 Shared SettingsPanelView
var _settings_view: SettingsPanelView = null

var _style_panel: StyleBoxFlat = null
var _style_card: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null


func _ready() -> void:
	layer = 30
	visible = false
	_init_styles()
	_build_tablet_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	if GameState != null:
		if not GameState.settings_changed.is_connected(_apply_safe_area):
			GameState.settings_changed.connect(_apply_safe_area)
		if not GameState.commander_stats_changed.is_connected(_on_commander_stats_changed):
			GameState.commander_stats_changed.connect(_on_commander_stats_changed)
		if not GameState.photo_saved.is_connected(_on_photo_saved):
			GameState.photo_saved.connect(_on_photo_saved)
	if IslandCommandManager != null:
		if not IslandCommandManager.garrison_order_changed.is_connected(_on_garrison_order_changed):
			IslandCommandManager.garrison_order_changed.connect(_on_garrison_order_changed)
		if not IslandCommandManager.fleet_status_changed.is_connected(_refresh_command_tab):
			IslandCommandManager.fleet_status_changed.connect(_refresh_command_tab)
		if not IslandCommandManager.civic_tasks_changed.is_connected(_refresh_civic_tab):
			IslandCommandManager.civic_tasks_changed.connect(_refresh_civic_tab)
	if IslandLifeEvents != null:
		if not IslandLifeEvents.life_data_changed.is_connected(_on_life_data_changed):
			IslandLifeEvents.life_data_changed.connect(_on_life_data_changed)
	_apply_safe_area()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null:
		if GameState.settings_changed.is_connected(_apply_safe_area):
			GameState.settings_changed.disconnect(_apply_safe_area)
		if GameState.commander_stats_changed.is_connected(_on_commander_stats_changed):
			GameState.commander_stats_changed.disconnect(_on_commander_stats_changed)
		if GameState.photo_saved.is_connected(_on_photo_saved):
			GameState.photo_saved.disconnect(_on_photo_saved)
	if IslandCommandManager != null:
		if IslandCommandManager.garrison_order_changed.is_connected(_on_garrison_order_changed):
			IslandCommandManager.garrison_order_changed.disconnect(_on_garrison_order_changed)
		if IslandCommandManager.fleet_status_changed.is_connected(_refresh_command_tab):
			IslandCommandManager.fleet_status_changed.disconnect(_refresh_command_tab)
		if IslandCommandManager.civic_tasks_changed.is_connected(_refresh_civic_tab):
			IslandCommandManager.civic_tasks_changed.disconnect(_refresh_civic_tab)
	if IslandLifeEvents != null:
		if IslandLifeEvents.life_data_changed.is_connected(_on_life_data_changed):
			IslandLifeEvents.life_data_changed.disconnect(_on_life_data_changed)


func _on_garrison_order_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_refresh_command_tab()


func _on_life_data_changed() -> void:
	if visible and _active_tab == 2:
		_refresh_civic_tab()
	elif visible and _active_tab == 3:
		_refresh_profile_tab()


func _on_commander_stats_changed() -> void:
	if visible and _active_tab == 3:
		_refresh_profile_tab()


func _on_photo_saved(_entry: Dictionary) -> void:
	if visible and _active_tab == 3:
		_refresh_profile_tab()


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if ctrl is Range:
			ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


func _init_styles() -> void:
	_style_panel = StyleBoxFlat.new()
	_style_panel.bg_color = Color(0.03, 0.08, 0.15, 0.95)
	_style_panel.border_width_left = 2
	_style_panel.border_width_top = 2
	_style_panel.border_width_right = 2
	_style_panel.border_width_bottom = 2
	_style_panel.border_color = Color(0.32, 0.80, 0.96, 0.82)
	_style_panel.corner_radius_top_left = 18
	_style_panel.corner_radius_top_right = 18
	_style_panel.corner_radius_bottom_right = 18
	_style_panel.corner_radius_bottom_left = 18

	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.05, 0.13, 0.23, 0.88)
	_style_card.border_width_left = 1
	_style_card.border_width_top = 1
	_style_card.border_width_right = 1
	_style_card.border_width_bottom = 1
	_style_card.border_color = Color(0.28, 0.68, 0.86, 0.45)
	_style_card.corner_radius_top_left = 10
	_style_card.corner_radius_top_right = 10
	_style_card.corner_radius_bottom_right = 10
	_style_card.corner_radius_bottom_left = 10
	_style_card.content_margin_left = 12.0
	_style_card.content_margin_top = 8.0
	_style_card.content_margin_right = 12.0
	_style_card.content_margin_bottom = 8.0

	_style_btn = _style_card.duplicate() as StyleBoxFlat
	_style_btn.bg_color = Color(0.06, 0.17, 0.30, 0.92)
	_style_btn.border_color = Color(0.34, 0.84, 0.98, 0.72)

	_style_btn_active = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_active.bg_color = Color(0.12, 0.36, 0.48, 0.98)
	_style_btn_active.border_color = Color(0.96, 0.82, 0.32, 0.95)

	_style_btn_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_gold.bg_color = Color(0.20, 0.15, 0.04, 0.94)
	_style_btn_gold.border_color = Color(0.96, 0.80, 0.28, 0.92)

	_style_btn_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_danger.bg_color = Color(0.36, 0.10, 0.12, 0.94)
	_style_btn_danger.border_color = Color(1.0, 0.48, 0.40, 0.95)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.18, 0.48, 0.64, 0.98)


func _make_btn(txt: String, min_sz: Vector2, style: StyleBox = null, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", col)
	var st := style if style != null else _style_btn
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 18, icon_tint)
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


func _build_tablet_ui() -> void:
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.01, 0.03, 0.06, 0.64)
	add_child(dimmer)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_root)

	_frame = PanelContainer.new()
	_frame.name = "TabletFrame"
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.offset_left = 8.0
	_frame.offset_top = 4.0
	_frame.offset_right = -8.0
	_frame.offset_bottom = -4.0
	_frame.add_theme_stylebox_override("panel", _style_panel)
	_safe_root.add_child(_frame)

	var marg := MarginContainer.new()
	marg.add_theme_constant_override("margin_left", 14)
	marg.add_theme_constant_override("margin_top", 10)
	marg.add_theme_constant_override("margin_right", 14)
	marg.add_theme_constant_override("margin_bottom", 10)
	_frame.add_child(marg)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	marg.add_child(root_vb)

	# Header + 5 App Tabs + Close Button (ergonomic 50pt height!)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	root_vb.add_child(top_bar)

	var tab_defs := [
		["Bản Đồ & GPS", "map", Color(0.45, 0.92, 1.0)],
		["Chỉ Huy Đảo & Hạm Đội", "hq", Color(1.0, 0.88, 0.40)],
		["Dân Vận", "clipboard", Color(0.55, 0.96, 0.78)],
		["Hồ Sơ & Nhật Ký", "home", Color(1.0, 0.88, 0.48)],
		["Cài Đặt", "settings", Color(0.84, 0.92, 1.0)],
	]
	for i in range(tab_defs.size()):
		var ti := i
		var tb := _make_btn(str(tab_defs[i][0]), Vector2(0, 50), _style_btn, Color(0.95, 0.99, 1.0), str(tab_defs[i][1]), tab_defs[i][2])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void: select_tab(ti))
		top_bar.add_child(tb)
		_tab_buttons.append(tb)

	var btn_close := _make_btn("Đóng", Vector2(104, 50), _style_btn_danger, Color(1.0, 0.94, 0.92), "close", Color(1.0, 0.82, 0.78))
	btn_close.pressed.connect(close_tablet)
	top_bar.add_child(btn_close)

	# Content stack
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(body)

	_tab_pages.append(_build_tab_map(body))
	_tab_pages.append(_build_tab_command(body))
	_tab_pages.append(_build_tab_civic(body))
	_tab_pages.append(_build_tab_profile(body))
	_tab_pages.append(_build_tab_settings(body))
	select_tab(0)


# ==============================================================================
# TAB 1 — BẢN ĐỒ & GPS
# ==============================================================================
func _build_tab_map(parent: Control) -> Control:
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 8)
	parent.add_child(vb)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 6)
	vb.add_child(toolbar)

	var b_isl := _make_btn("Đảo Trường Sa", Vector2(132, 44), null, Color(0.95, 0.99, 1.0), "island", Color(0.45, 0.96, 0.65))
	b_isl.pressed.connect(func() -> void: _map_canvas.set_island_view())
	toolbar.add_child(b_isl)

	var b_arch := _make_btn("Toàn Quần Đảo", Vector2(136, 44), null, Color(0.95, 0.99, 1.0), "swim", Color(0.45, 0.92, 1.0))
	b_arch.pressed.connect(func() -> void: _map_canvas.set_archipelago_view())
	toolbar.add_child(b_arch)

	var b_zin := _make_btn("+", Vector2(46, 44))
	b_zin.pressed.connect(func() -> void: _map_canvas.zoom_by(1.35))
	toolbar.add_child(b_zin)

	var b_zout := _make_btn("-", Vector2(46, 44))
	b_zout.pressed.connect(func() -> void: _map_canvas.zoom_by(0.74))
	toolbar.add_child(b_zout)

	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.72, 0.90, 0.98))
	hint.text = "2 ngón thu phóng · Kéo di chuyển · Chạm điểm để Ghim GPS hoặc Đi Nhanh"
	toolbar.add_child(hint)

	_map_canvas = ArchipelagoMapCanvas.new()
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.poi_selected.connect(_on_map_poi_selected)
	vb.add_child(_map_canvas)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	vb.add_child(foot)

	_lbl_map_sel = Label.new()
	_lbl_map_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_map_sel.clip_text = true
	_lbl_map_sel.add_theme_font_size_override("font_size", 13)
	_lbl_map_sel.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	_lbl_map_sel.text = "Chạm vào bất kỳ công trình, đảo vệ tinh hoặc điểm biển trên bản đồ..."
	foot.add_child(_lbl_map_sel)

	_btn_map_pin = _make_btn("Ghim GPS", Vector2(124, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
	_btn_map_pin.disabled = true
	_btn_map_pin.pressed.connect(_on_pin_selected_poi)
	foot.add_child(_btn_map_pin)

	var b_clear := _make_btn("Bỏ Ghim", Vector2(106, 44), null, Color(0.95, 0.99, 1.0), "close", Color(1.0, 0.65, 0.60))
	b_clear.pressed.connect(func() -> void:
		GameState.clear_gps_pin()
		_map_canvas.queue_redraw()
	)
	foot.add_child(b_clear)

	_btn_map_tp = _make_btn("Đi Nhanh", Vector2(120, 44), _style_btn_active, Color(0.95, 0.99, 1.0), "bolt", Color(0.45, 0.95, 1.0))
	_btn_map_tp.disabled = true
	_btn_map_tp.pressed.connect(_on_fast_travel_selected_poi)
	foot.add_child(_btn_map_tp)

	return vb


func _on_map_poi_selected(poi: Dictionary) -> void:
	_selected_poi = poi
	var wp: Vector3 = poi["pos"]
	_lbl_map_sel.text = "%s  (X: %.0f, Z: %.0f)" % [str(poi.get("name", "")), wp.x, wp.z]
	_btn_map_pin.disabled = false
	_btn_map_tp.disabled = not bool(poi.get("tp", false))


func _on_pin_selected_poi() -> void:
	if _selected_poi.is_empty():
		return
	var nm := str(_selected_poi["name"])
	GameState.set_gps_pin(nm, _selected_poi["pos"] as Vector3, str(_selected_poi.get("icon", "gps")))
	if _lbl_map_sel != null and _lbl_map_sel.text.find("Chạy GPS") == -1:
		_lbl_map_sel.text = "Đã ghim GPS: %s" % nm
	_map_canvas.queue_redraw()


func show_map_hint(msg: String) -> void:
	if _lbl_map_sel != null and not msg.is_empty():
		_lbl_map_sel.text = msg


func _on_fast_travel_selected_poi() -> void:
	if _selected_poi.is_empty() or not bool(_selected_poi.get("tp", false)):
		return
	var wp: Vector3 = _selected_poi["pos"]
	var yaw: float = float(_selected_poi.get("yaw", 0.0))
	var nm: String = str(_selected_poi.get("name", ""))
	close_tablet()
	fast_travel_requested.emit(wp, yaw, nm)


# ==============================================================================
# TAB 2 — CHỈ HUY ĐẢO & HẠM ĐỘI
# ==============================================================================
func _build_tab_command(parent: Control) -> Control:
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 12)
	parent.add_child(hb)

	# LEFT COLUMN: 5 Garrison Orders on Island
	var left_sc := ScrollContainer.new()
	left_sc.scroll_deadzone = 12
	left_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(left_sc)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 7)
	left_sc.add_child(left_vb)

	var h_gar := UIIcons.make_icon_label("hq", "5 LỆNH CHỈ HUY BỘ ĐỘI TRÊN ĐẢO (Hiệu ứng 3D tức thì)", 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 18)
	left_vb.add_child(h_gar)

	_lbl_garrison_status = Label.new()
	_lbl_garrison_status.add_theme_font_size_override("font_size", 12)
	_lbl_garrison_status.add_theme_color_override("font_color", Color(0.48, 0.96, 0.74))
	left_vb.add_child(_lbl_garrison_status)

	for o in IslandCommandManager.GARRISON_ORDERS:
		var oid: String = str(o["id"])
		var st := _style_btn_danger if oid == "combat_alert" else _style_btn
		var ico_tint := Color(1.0, 0.65, 0.56) if oid == "combat_alert" else Color(1.0, 0.88, 0.44)
		var b := _make_btn("%s\n%s" % [o["title"], o["desc"]], Vector2(0, 56), st, Color(0.95, 0.99, 1.0), str(o["icon"]), ico_tint)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void: IslandCommandManager.issue_garrison_order(oid))
		left_vb.add_child(b)

	var b_norm := _make_btn("Kết thúc lệnh · Trở về lịch sinh hoạt 24h", Vector2(0, 44), _style_card, Color(0.95, 0.99, 1.0), "shield", Color(0.54, 0.94, 0.84))
	b_norm.pressed.connect(func() -> void: IslandCommandManager.clear_garrison_order())
	left_vb.add_child(b_norm)

	# RIGHT COLUMN: 5 Fleet & Aviation Autonomous Orders
	var right_sc := ScrollContainer.new()
	right_sc.scroll_deadzone = 12
	right_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(right_sc)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 7)
	right_sc.add_child(right_vb)

	var h_flt := UIIcons.make_icon_label("anchor", "ĐIỀU ĐỘNG HẠM ĐỘI & KHÔNG QUÂN TRƯỜNG SA", 14, Color(0.44, 0.92, 1.0), Color(0.44, 0.92, 1.0), 18)
	right_vb.add_child(h_flt)

	_lbl_fleet_status = Label.new()
	_lbl_fleet_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_fleet_status.add_theme_font_size_override("font_size", 13)
	_lbl_fleet_status.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
	right_vb.add_child(_lbl_fleet_status)

	_add_fleet_card(right_vb, "submarine", "Tàu Ngầm Kilo 636 HQ-182 Hà Nội (Thuyền phó AI)", [
		["Chỉ Huy Trực Tiếp Kilo 636", "ssn189", "direct_pilot", "helm"],
		["Tuần tra Tuyến Bắc", "ssn189", "north_patrol", "compass"],
		["Cứu hộ ngoài khơi", "ssn189", "rescue", "sos"],
		["Về neo Cầu Cảng 1", "ssn189", "recall", "anchor"],
	])
	_build_hq179_fleet_card(right_vb)
	_build_csb8002_fleet_card(right_vb)
	_add_fleet_card(right_vb, "missile", "Biên Đội Tàu Tên Lửa Molniya 1241.8 (375 · 377 · 378)", [
		["Báo cáo trực chiến", "hq377", "status", "radio"],
	])
	_add_fleet_card(right_vb, "gift", "Tàu Vận Tải & Tiếp Tế HQ-571 Trường Sa", [
		["Gọi chuyến hàng & quà khẩn cấp từ đất liền", "hq561", "urgent_supply", "ship"],
	])
	_add_fleet_card(right_vb, "plane", "Không Quân Hải Quân & Flycam (CASA-212 · EC-225 · VN-8618 · Flycam)", [
		["CASA-212 Trinh sát biển", "casa212", "recon_sortie", "plane"],
		["Chuẩn bị EC-225 đón Thủ Trưởng", "ec225", "standby_commander", "helicopter"],
		["Điều Động Chuyến Bay Tiếp Tế DK1", "dk1_heli", "supply_sortie", "helicopter"],
		["Tung Flycam Cá Nhân (F6)", "flycam", "deploy", "drone"],
	])
	_build_c295m_fleet_card(right_vb)
	_build_c295_aewc_fleet_card(right_vb)

	_apply_scroll_pass_filters(left_vb)
	_apply_scroll_pass_filters(right_vb)
	return hb


func _build_hq179_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardHQ179"
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := UIIcons.make_icon_label("ship", "Kỳ Hạm HQ-179 Đinh Tiên Hoàng (Project 22350)", 13, Color(1.0, 0.90, 0.44), Color(1.0, 0.84, 0.34), 17)
	vb.add_child(lbl)

	_lbl_hq179_status = Label.new()
	_lbl_hq179_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_hq179_status.add_theme_font_size_override("font_size", 13)
	_lbl_hq179_status.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_lbl_hq179_status.text = "Trạng thái: Neo Cầu Cảng HQ-179 · HDG 180° · 0.0 kt | Ka-27PL: Trong Hầm"
	vb.add_child(_lbl_hq179_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	for a in [
		["Tuần Tra Biển Đông", "hq179", "patrol", _style_btn_gold, "compass"],
		["Về Cầu Cảng HQ-179", "hq179", "return", _style_btn, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(146, 44), a[3], Color(0.96, 0.99, 1.0), str(a[4]), Color(1.0, 0.88, 0.46))
		b.pressed.connect(func() -> void:
			IslandCommandManager.issue_fleet_order(uid, mid)
			_refresh_command_tab()
		)
		flow.add_child(b)

	_btn_hq179_ka27_toggle = _make_btn("Ka-27PL Săn Ngầm", Vector2(168, 44), _style_btn, Color(0.95, 0.99, 1.0), "helicopter", Color(0.46, 0.98, 0.90))
	_btn_hq179_ka27_toggle.name = "BtnHQ179Ka27Toggle"
	_btn_hq179_ka27_toggle.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("hq179", "ka27_toggle")
		_refresh_command_tab()
	)
	flow.add_child(_btn_hq179_ka27_toggle)

	_btn_hq179_boat_toggle = _make_btn("Hạ/Thu Xuồng HQ-179-01", Vector2(182, 44), _style_btn, Color(0.95, 0.99, 1.0), "boat", Color(0.56, 0.94, 1.0))
	_btn_hq179_boat_toggle.name = "BtnHQ179BoatToggle"
	_btn_hq179_boat_toggle.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("hq179", "boat_toggle")
		_refresh_command_tab()
	)
	flow.add_child(_btn_hq179_boat_toggle)


func _build_csb8002_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := UIIcons.make_icon_label("csb", "Tàu CSB 8002 · DN-2000", 13, Color(1.0, 0.78, 0.42), Color(1.0, 0.72, 0.34), 17)
	vb.add_child(lbl)

	_lbl_csb8002_status = Label.new()
	_lbl_csb8002_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_csb8002_status.add_theme_font_size_override("font_size", 13)
	_lbl_csb8002_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_csb8002_status.text = "Trạng thái: Neo Cầu Cảng 3 · HDG 180° · 0.0 kt | SAR: Đậu Sàn Đáp"
	vb.add_child(_lbl_csb8002_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	for a in [
		["Tuần Tra Trường Sa", "csb8002", "patrol", _style_btn, "compass"],
		["Ra DK1/15", "csb8002", "dk1", _style_btn, "dk1"],
		["Cứu Hộ Ngoài Khơi", "csb8002", "rescue", _style_btn_gold, "sos"],
		["Về Cầu Cảng 3", "csb8002", "return", _style_btn, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(128, 44), a[3], Color(0.95, 0.99, 1.0), str(a[4]), Color(0.75, 0.95, 1.0))
		b.pressed.connect(func() -> void: IslandCommandManager.issue_fleet_order(uid, mid))
		flow.add_child(b)

	_btn_csb_heli_toggle = _make_btn("Trực Thăng SAR Tuần Tra/Về Tàu", Vector2(220, 44), _style_btn, Color(0.95, 0.99, 1.0), "helicopter", Color(1.0, 0.86, 0.42))
	_btn_csb_heli_toggle.pressed.connect(func() -> void: IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_toggle"))
	flow.add_child(_btn_csb_heli_toggle)


func _build_c295m_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardC295M"
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := UIIcons.make_icon_label("plane", "Vận tải C-295M (8901)", 13, Color(0.48, 0.94, 1.0), Color(0.42, 0.92, 1.0), 17)
	vb.add_child(lbl)

	_lbl_c295m_status = Label.new()
	_lbl_c295m_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_c295m_status.add_theme_font_size_override("font_size", 13)
	_lbl_c295m_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_c295m_status.text = "Trạng thái: Đậu Sân Đỗ S1"
	vb.add_child(_lbl_c295m_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var btn_supply := _make_btn("Bay Tiếp Tế", Vector2(134, 48), _style_btn, Color(0.95, 0.99, 1.0), "plane", Color(0.62, 0.95, 1.0))
	btn_supply.name = "BtnC295MSupply"
	btn_supply.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295m", "supply_flight")
		_refresh_command_tab()
	)
	flow.add_child(btn_supply)

	var btn_medevac := _make_btn("Cấp Cứu MEDEVAC", Vector2(170, 48), _style_btn_gold, Color(1.0, 0.96, 0.76), "sos", Color(1.0, 0.72, 0.48))
	btn_medevac.name = "BtnC295MMedevac"
	btn_medevac.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295m", "medevac_flight")
		_refresh_command_tab()
	)
	flow.add_child(btn_medevac)

	var btn_cam := _make_btn("Xem Camera", Vector2(138, 48), _style_btn_active, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnC295MCamera"
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("c295m")
	)
	flow.add_child(btn_cam)


func _build_c295_aewc_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardC295Aewc"
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := UIIcons.make_icon_label("radar", "Cảnh Báo Sớm C-295 AEW&C (8904)", 13, Color(0.44, 0.98, 0.78), Color(0.36, 0.98, 0.72), 17)
	vb.add_child(lbl)

	_lbl_c295_aewc_status = Label.new()
	_lbl_c295_aewc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_c295_aewc_status.add_theme_font_size_override("font_size", 13)
	_lbl_c295_aewc_status.add_theme_color_override("font_color", Color(0.76, 0.96, 0.90))
	_lbl_c295_aewc_status.text = "Trạng thái: Trực Chiến Sân Đỗ S2 | LINK-T: CHỜ CẤT CÁNH"
	vb.add_child(_lbl_c295_aewc_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	_btn_c295_aewc_scramble = _make_btn("Cất Cánh Cảnh Giới", Vector2(174, 48), _style_btn_gold, Color(1.0, 0.96, 0.76), "radar", Color(0.42, 0.98, 0.82))
	_btn_c295_aewc_scramble.name = "BtnC295AewcScramble"
	_btn_c295_aewc_scramble.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295_aewc", "scramble")
		_refresh_command_tab()
	)
	flow.add_child(_btn_c295_aewc_scramble)

	_btn_c295_aewc_recall = _make_btn("Thu Hồi Sân Đỗ", Vector2(150, 48), _style_btn, Color(0.95, 0.99, 1.0), "land", Color(0.76, 0.94, 1.0))
	_btn_c295_aewc_recall.name = "BtnC295AewcRecall"
	_btn_c295_aewc_recall.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295_aewc", "recall")
		_refresh_command_tab()
	)
	flow.add_child(_btn_c295_aewc_recall)

	var btn_cam := _make_btn("Xem Camera", Vector2(138, 48), _style_btn_active, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnC295AewcCamera"
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("c295_aewc")
	)
	flow.add_child(btn_cam)


func _add_fleet_card(parent: VBoxContainer, icon_id: String, title: String, actions: Array) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := UIIcons.make_icon_label(icon_id, title, 12, Color(0.96, 0.90, 0.56), Color(0.96, 0.86, 0.42), 16)
	vb.add_child(lbl)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	for a in actions:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var ico: String = str(a[3]) if a.size() > 3 else ""
		var is_direct_kilo := (uid == "ssn189" and mid == "direct_pilot")
		var is_flycam := (uid == "flycam" and mid == "deploy")
		var is_dk1_heli := (uid == "dk1_heli" and mid == "supply_sortie")
		var b_style := _style_btn_gold if (is_direct_kilo or is_dk1_heli) else (_style_btn_active if is_flycam else null)
		var b_col := Color(1.0, 0.96, 0.72) if (is_direct_kilo or is_dk1_heli) else Color(0.95, 0.99, 1.0)
		var b_tint := Color(1.0, 0.90, 0.44) if is_direct_kilo else (Color(0.42, 0.96, 1.0) if is_dk1_heli else (Color(0.36, 0.98, 0.88) if is_flycam else Color(0.68, 0.94, 1.0)))
		var min_w := 256 if is_dk1_heli else (210 if is_flycam else (186 if is_direct_kilo else 124))
		var b := _make_btn(str(a[0]), Vector2(min_w, 44), b_style, b_col, ico, b_tint)
		if is_direct_kilo:
			b.pressed.connect(func() -> void:
				close_tablet()
				direct_command_kilo636_requested.emit()
			)
		elif is_flycam:
			b.name = "BtnTabletFlycam"
			b.pressed.connect(func() -> void:
				close_tablet()
				flycam_requested.emit()
			)
		elif is_dk1_heli:
			b.name = "BtnDK1ResupplySortie"
			_btn_dk1_heli_sortie = b
			b.pressed.connect(func() -> void:
				IslandCommandManager.issue_fleet_order("dk1_heli", "supply_sortie")
				_refresh_command_tab()
			)
		else:
			b.pressed.connect(func() -> void: IslandCommandManager.issue_fleet_order(uid, mid))
		flow.add_child(b)


func _refresh_command_tab() -> void:
	if _lbl_garrison_status != null:
		var t_left := int(ceil(IslandCommandManager.active_garrison_timer))
		var t_tag := (" (còn %ds)" % t_left) if t_left > 0 else ""
		_lbl_garrison_status.text = "Trạng thái bộ đội: %s%s" % [IslandCommandManager.get_garrison_order_label(), t_tag]
	var s := IslandCommandManager.get_fleet_snapshot()
	if _lbl_fleet_status != null:
		var dk1_status := str(s.get("dk1_heli_status", "Đậu Sân Đỗ Tiếp Tế"))
		var dk1_delivered := int(s.get("dk1_heli_supplies_delivered", 0))
		_lbl_fleet_status.text = "Kilo 636 HQ-182: %s  |  CSB 8002: %s\nCASA-212: %s  |  EC-225: %s\nVN-8618 (Tiếp tế DK1): %s · Đã giao: %d chuyến" % [
			s.get("ssn189_status", ""),
			s.get("csb8002_state", "Neo Cầu Cảng 3"),
			s.get("casa212_phase", ""),
			s.get("ec225_status", ""),
			dk1_status,
			dk1_delivered,
		]
	if _btn_dk1_heli_sortie != null:
		var dk1_busy := bool(s.get("dk1_heli_airborne", false)) or str(s.get("dk1_heli_phase", "parked_island")) != "parked_island"
		var dst := _style_btn_active if dk1_busy else _style_btn_gold
		_btn_dk1_heli_sortie.add_theme_stylebox_override("normal", dst)
		_btn_dk1_heli_sortie.add_theme_stylebox_override("hover", dst)
	if _lbl_hq179_status != null:
		_lbl_hq179_status.text = "Trạng thái: %s · HDG %03d° · %.1f kt | Ka-27PL: %s | Xuồng: %s" % [
			str(s.get("hq179_state", "Neo Cầu Cảng HQ-179")),
			int(s.get("hq179_heading", 180)),
			float(s.get("hq179_knots", 0.0)),
			str(s.get("ka27pl_status", "Trong Hầm")),
			str(s.get("hq179_boat_label", "Trong Khoang")),
		]
	if _btn_hq179_ka27_toggle != null:
		var ka_busy := bool(s.get("ka27pl_airborne", false)) or str(s.get("ka27pl_state", "hangar_stowed")) != "hangar_stowed"
		_btn_hq179_ka27_toggle.text = "Thu Hồi Ka-27PL Về Hầm" if ka_busy else "Ka-27PL Xuất Kích ASW"
		UIIcons.apply_button_icon(_btn_hq179_ka27_toggle, "land" if ka_busy else "helicopter", 17, Color(0.46, 0.98, 0.90))
		var kst := _style_btn_active if ka_busy else _style_btn
		_btn_hq179_ka27_toggle.add_theme_stylebox_override("normal", kst)
		_btn_hq179_ka27_toggle.add_theme_stylebox_override("hover", kst)
	if _btn_hq179_boat_toggle != null:
		var boat_out := str(s.get("hq179_boat_state", "stowed_in_bay")) != "stowed_in_bay"
		_btn_hq179_boat_toggle.text = "Thu Xuồng HQ-179-01" if boat_out else "Hạ Xuồng HQ-179-01"
		var bst := _style_btn_active if boat_out else _style_btn
		_btn_hq179_boat_toggle.add_theme_stylebox_override("normal", bst)
		_btn_hq179_boat_toggle.add_theme_stylebox_override("hover", bst)
	if _lbl_csb8002_status != null:
		_lbl_csb8002_status.text = "Trạng thái: %s · HDG %03d° · %.1f kt | SAR: %s" % [
			str(s.get("csb8002_state", "Neo Cầu Cảng 3")),
			int(s.get("csb8002_heading", 180)),
			float(s.get("csb8002_knots", 0.0)),
			str(s.get("csb_heli_status", "Đậu Sàn Đáp")),
		]
	if _btn_csb_heli_toggle != null:
		var heli_busy := bool(s.get("csb_heli_airborne", false)) or str(s.get("csb_heli_state", "parked")) == "spool_up"
		_btn_csb_heli_toggle.text = "Thu Hồi Trực Thăng SAR Về Tàu" if heli_busy else "Trực Thăng SAR Tuần Tra/Về Tàu"
		UIIcons.apply_button_icon(_btn_csb_heli_toggle, "land" if heli_busy else "helicopter", 17, Color(1.0, 0.86, 0.42))
		var hst := _style_btn_active if heli_busy else _style_btn
		_btn_csb_heli_toggle.add_theme_stylebox_override("normal", hst)
		_btn_csb_heli_toggle.add_theme_stylebox_override("hover", hst)
	if _lbl_c295m_status != null:
		var c295m_ph := str(s.get("c295m_phase", "Đậu Sân Đỗ S1"))
		var c295m_kt := float(s.get("c295m_knots", 0.0))
		var c295m_air := bool(s.get("c295m_airborne", false))
		if c295m_air or c295m_kt > 1.0:
			_lbl_c295m_status.text = "Trạng thái: %s · %.0f kt" % [c295m_ph, c295m_kt]
		else:
			_lbl_c295m_status.text = "Trạng thái: %s" % c295m_ph
	if _lbl_c295_aewc_status != null:
		var aewc_ph := str(s.get("c295_aewc_phase", "Trực Chiến Sân Đỗ S2"))
		var aewc_on_st := bool(s.get("c295_aewc_on_station", false))
		var aewc_air := bool(s.get("c295_aewc_airborne", false))
		var aewc_kt := float(s.get("c295_aewc_knots", 0.0))
		var link_t_str := "LINK-T: PHÁT SÓNG TRỰC TUYẾN" if aewc_on_st else ("LINK-T: ĐỒNG BỘ ĐƯỜNG BAY" if aewc_air else "LINK-T: CHỜ CẤT CÁNH")
		if aewc_air or aewc_kt > 1.0:
			_lbl_c295_aewc_status.text = "Trạng thái: %s · %.0f kt | %s" % [aewc_ph, aewc_kt, link_t_str]
		else:
			_lbl_c295_aewc_status.text = "Trạng thái: %s | %s" % [aewc_ph, link_t_str]
		_lbl_c295_aewc_status.add_theme_color_override(
			"font_color",
			Color(0.36, 1.0, 0.74) if aewc_on_st else Color(0.76, 0.96, 0.90)
		)
	if _btn_c295_aewc_scramble != null and _btn_c295_aewc_recall != null:
		var aewc_busy := bool(s.get("c295_aewc_airborne", false)) or bool(s.get("c295_aewc_on_station", false))
		var sc_st := _style_btn_active if aewc_busy else _style_btn_gold
		_btn_c295_aewc_scramble.add_theme_stylebox_override("normal", sc_st)
		_btn_c295_aewc_scramble.add_theme_stylebox_override("hover", sc_st)
		var rc_st := _style_btn_gold if aewc_busy else _style_btn
		_btn_c295_aewc_recall.add_theme_stylebox_override("normal", rc_st)
		_btn_c295_aewc_recall.add_theme_stylebox_override("hover", rc_st)


# ==============================================================================
# TAB 3 — DÂN VẬN & ĐỜI SỐNG
# ==============================================================================
func _build_tab_civic(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 12
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)

	_civic_list_vb = VBoxContainer.new()
	_civic_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_civic_list_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_civic_list_vb)
	return sc


func _refresh_civic_tab() -> void:
	if _civic_list_vb == null:
		return
	for c in _civic_list_vb.get_children():
		_civic_list_vb.remove_child(c)
		c.queue_free()

	var ppos := _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else Vector3.ZERO

	# ==========================================================================
	# SECTION 1: 4-STAGE TROPICAL STORM RESPONSE EVENT
	# ==========================================================================
	if IslandLifeEvents != null:
		var storm_card := PanelContainer.new()
		storm_card.add_theme_stylebox_override("panel", _style_btn_danger if IslandLifeEvents.storm_stage in [1, 2, 3] else _style_card)
		_civic_list_vb.add_child(storm_card)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 6)
		storm_card.add_child(sv)

		var st_idx := clampi(IslandLifeEvents.storm_stage, 0, IslandLifeEvents.STORM_STAGE_NAMES.size() - 1)
		var s_hdr := UIIcons.make_icon_label("storm", "SỰ KIỆN ỨNG PHÓ BÃO NHIỆT ĐỚI (4 GIAI ĐOẠN) · %s (Đã vượt bão: %d lần)" % [
			IslandLifeEvents.STORM_STAGE_NAMES[st_idx],
			IslandLifeEvents.storm_completed_count,
		], 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.72, 0.34), 18)
		(s_hdr.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sv.add_child(s_hdr)

		var s_row := HFlowContainer.new()
		s_row.add_theme_constant_override("h_separation", 8)
		s_row.add_theme_constant_override("v_separation", 6)
		sv.add_child(s_row)

		if IslandLifeEvents.storm_stage == 0 or IslandLifeEvents.storm_stage == 4:
			var b_storm := _make_btn("Diễn Tập Bão Nhiệt Đới (4 Giai Đoạn)", Vector2(280, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "storm", Color(1.0, 0.86, 0.40))
			b_storm.pressed.connect(func() -> void: IslandLifeEvents.start_tropical_storm_event())
			s_row.add_child(b_storm)
		else:
			var b_boats := _make_btn(
				("Đã gọi 6 tàu cá vào Âu Tàu" if IslandLifeEvents.storm_prep_boats else "1. Gọi 6 tàu cá vào Âu Tàu"),
				Vector2(220, 44),
				_style_btn_active if IslandLifeEvents.storm_prep_boats else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if IslandLifeEvents.storm_prep_boats else "boat",
				Color(0.45, 0.98, 0.68) if IslandLifeEvents.storm_prep_boats else Color(1.0, 0.90, 0.45)
			)
			b_boats.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("shelter_boats"))
			s_row.add_child(b_boats)

			var b_roofs := _make_btn(
				("HQĐB 147 đã chằng mái nhà" if IslandLifeEvents.storm_prep_roofs else "2. Điều HQĐB 147 chằng mái nhà"),
				Vector2(240, 44),
				_style_btn_active if IslandLifeEvents.storm_prep_roofs else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if IslandLifeEvents.storm_prep_roofs else "soldier",
				Color(0.45, 0.98, 0.68) if IslandLifeEvents.storm_prep_roofs else Color(1.0, 0.90, 0.45)
			)
			b_roofs.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("brace_roofs"))
			s_row.add_child(b_roofs)

			var b_resc := _make_btn(
				("CSB 8002 & SAR đã trực cứu hộ" if IslandLifeEvents.storm_prep_rescue else "3. Cử Tàu CSB 8002 & SAR trực cứu hộ"),
				Vector2(265, 44),
				_style_btn_active if IslandLifeEvents.storm_prep_rescue else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if IslandLifeEvents.storm_prep_rescue else "csb",
				Color(0.45, 0.98, 0.68) if IslandLifeEvents.storm_prep_rescue else Color(1.0, 0.90, 0.45)
			)
			b_resc.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("rescue_standby"))
			s_row.add_child(b_resc)

		# ======================================================================
		# SECTION 2: HQ-561 MAINLAND GIFTS & LETTERS CHAIN (4 PARCELS)
		# ======================================================================
		var g_card := PanelContainer.new()
		g_card.add_theme_stylebox_override("panel", _style_card)
		_civic_list_vb.add_child(g_card)
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 6)
		g_card.add_child(gv)

		var g_top := HBoxContainer.new()
		g_top.add_theme_constant_override("separation", 8)
		gv.add_child(g_top)

		var g_hdr := UIIcons.make_icon_label("gift", "CHUỖI PHÁT 4 KIỆN QUÀ & THƯ ĐẤT LIỀN HQ-571 (%d / 4 đã trao tận tay)" % IslandLifeEvents.get_delivered_gift_count(), 14, Color(0.54, 0.94, 1.0), Color(0.54, 0.94, 1.0), 17)
		g_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_top.add_child(g_hdr)

		var b_recv := _make_btn("Nhận 4 Kiện Quà HQ-571", Vector2(210, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gift", Color(1.0, 0.88, 0.42))
		b_recv.pressed.connect(func() -> void: IslandLifeEvents.start_hq561_gift_chain())
		g_top.add_child(b_recv)

		var g_grid := GridContainer.new()
		g_grid.columns = 2
		g_grid.add_theme_constant_override("h_separation", 8)
		g_grid.add_theme_constant_override("v_separation", 6)
		gv.add_child(g_grid)

		for pk in ["school", "town_families", "fishermen_lock", "dk1_platform"]:
			var pd: Dictionary = IslandLifeEvents.gift_parcels[pk]
			var done_g := bool(pd["delivered"])
			var gpos: Vector3 = pd["pos"]
			var g_row := HBoxContainer.new()
			g_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g_grid.add_child(g_row)

			var gcol := Color(0.54, 0.98, 0.68) if done_g else Color(0.95, 0.97, 1.0)
			var gl := UIIcons.make_icon_label("check" if done_g else "gift", "%s (%dm)" % [str(pd["title"]), int(round(ppos.distance_to(gpos)))], 12, gcol, gcol, 15)
			gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g_row.add_child(gl)

			if not done_g:
				var gp_title := str(pd["title"])
				var b_gpin := _make_btn("GPS", Vector2(78, 44), _style_btn, Color(0.95, 0.99, 1.0), "gps", Color(1.0, 0.86, 0.36))
				b_gpin.pressed.connect(func() -> void:
					GameState.set_gps_pin(gp_title, gpos, "gift")
					close_tablet()
				)
				g_row.add_child(b_gpin)

		# ======================================================================
		# SECTION 3: SỔ DÂN VẬN (ORGANIC CIVIC & CIVIL-MILITARY AVIATION SITUATIONS)
		# ======================================================================
		var total_civic := IslandLifeEvents.get_total_civic_count() if IslandLifeEvents.has_method("get_total_civic_count") else IslandLifeEvents.civic_situations.size()
		var c8_hdr := UIIcons.make_icon_label("book", "SỔ DÂN VẬN TRƯỜNG SA (%d / %d tình huống đời thường & hàng không)" % [IslandLifeEvents.get_completed_civic_count(), total_civic], 14, Color(1.0, 0.90, 0.42), Color(1.0, 0.90, 0.42), 17)
		_civic_list_vb.add_child(c8_hdr)

		for sit in IslandLifeEvents.civic_situations:
			var sid := str(sit["id"])
			var s_done := bool(sit["done"])
			var spos: Vector3 = sit["pos"]
			var sdist := int(round(ppos.distance_to(spos)))

			var scard := PanelContainer.new()
			scard.add_theme_stylebox_override("panel", _style_btn_active if s_done else _style_card)
			_civic_list_vb.add_child(scard)

			var srow := HBoxContainer.new()
			srow.add_theme_constant_override("separation", 8)
			scard.add_child(srow)

			var sinfo := VBoxContainer.new()
			sinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			srow.add_child(sinfo)

			var scol := Color(0.54, 0.98, 0.68) if s_done else Color(1.0, 0.94, 0.56)
			var reward_txt := "+4 Uy tín · +5 QĐ"
			if sid == "airlift_mainland_cargo":
				reward_txt = "+5 Uy tín · +6 QĐ"
			elif sid == "air_medevac_emergency":
				reward_txt = "+8 Uy tín · +10 QĐ"
			var urgent_tag := "KHẨN · " if (sid == "air_medevac_emergency" and IslandLifeEvents.has_method("has_active_medevac") and IslandLifeEvents.has_active_medevac()) else ""
			var sl1 := UIIcons.make_icon_label(
				"check" if s_done else str(sit["icon"]),
				"%s %s" % [sit["title"], "· ĐÃ XONG" if s_done else ("· %sCách %dm (%s)" % [urgent_tag, sdist, reward_txt])],
				13, scol, scol, 16
			)
			sinfo.add_child(sl1)

			var sl2 := Label.new()
			sl2.text = str(sit["desc"])
			sl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl2.add_theme_font_size_override("font_size", 13)
			sinfo.add_child(sl2)

			if not s_done:
				if sid == "boat_rescue_choice":
					var b_self := _make_btn("Đích Thân Cứu", Vector2(130, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "boat", Color(1.0, 0.88, 0.40))
					b_self.pressed.connect(func() -> void:
						GameState.set_gps_pin("Tàu cá hỏng máy QNg-918", spos, "sos")
						close_tablet()
					)
					srow.add_child(b_self)
					var b_fleet := _make_btn("Cử CSB 8002 + SAR", Vector2(154, 44), _style_btn_active, Color(0.95, 0.99, 1.0), "csb", Color(0.55, 0.94, 1.0))
					b_fleet.pressed.connect(func() -> void: IslandLifeEvents.resolve_offshore_boat_rescue(true))
					srow.add_child(b_fleet)
				else:
					var stitle := str(sit["title"])
					var sicon := str(sit["icon"])
					var b_spin := _make_btn("Ghim GPS", Vector2(110, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
					b_spin.pressed.connect(func() -> void:
						GameState.set_gps_pin(stitle, spos, sicon)
						close_tablet()
					)
					srow.add_child(b_spin)

	# ==========================================================================
	# SECTION 4: ADDITIONAL OPEN-WORLD THỈNH NGUYỆN
	# ==========================================================================
	var hdr := UIIcons.make_icon_label("clipboard", "THỈNH NGUYỆN MỞ RỘNG (Tự do chọn ghim GPS hoặc bỏ qua)", 13, Color(0.76, 0.92, 0.98), Color(0.76, 0.92, 0.98), 16)
	_civic_list_vb.add_child(hdr)

	for task in IslandCommandManager.civic_tasks:
		var status: String = str(task.get("status", "active"))
		if status == "dismissed":
			continue
		var tid: String = str(task["id"])
		var tpos: Vector3 = task["pos"]
		var dist := int(round(ppos.distance_to(tpos)))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style_card)
		_civic_list_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var badge := " · ĐÃ XONG" if status == "done" else (" · Cách %dm · %s" % [dist, task["reward"]])
		var tcol := Color(0.54, 0.98, 0.68) if status == "done" else Color(1.0, 0.94, 0.54)
		var l1 := UIIcons.make_icon_label("check" if status == "done" else str(task["icon"]), "%s%s" % [task["title"], badge], 14, tcol, tcol, 16)
		info.add_child(l1)

		var l2 := Label.new()
		l2.text = "Từ: %s — %s" % [task["giver"], task["desc"]]
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 12)
		info.add_child(l2)

		if status != "done":
			var b_pin := _make_btn("Ghim GPS", Vector2(114, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
			b_pin.pressed.connect(func() -> void: IslandCommandManager.pin_civic_task(tid))
			row.add_child(b_pin)

			var b_skip := _make_btn("Bỏ qua", Vector2(78, 44))
			b_skip.pressed.connect(func() -> void: IslandCommandManager.dismiss_civic_task(tid))
			row.add_child(b_skip)

	_apply_scroll_pass_filters(_civic_list_vb)


# ==============================================================================
# TAB 4 — HỒ SƠ, KHO VẬT TƯ, 7 KỲ QUAN, ALBUM ẢNH & SAVE/LOAD
# ==============================================================================
func _build_tab_profile(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 12
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)

	_profile_vb = VBoxContainer.new()
	_profile_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_vb.add_theme_constant_override("separation", 10)
	sc.add_child(_profile_vb)
	return sc


func _refresh_profile_tab() -> void:
	if _profile_vb == null:
		return
	_pending_thumb_loads.clear()
	for c in _profile_vb.get_children():
		_profile_vb.remove_child(c)
		c.queue_free()

	# Prune stale cached photo thumbnails if album shrank/changed
	var active_paths: Dictionary = {}
	for pe_chk in GameState.photo_album:
		var cp := str(pe_chk.get("path", ""))
		if not cp.is_empty():
			active_paths[cp] = true
	for cached_p in _photo_thumb_cache.keys():
		if not active_paths.has(cached_p):
			_photo_thumb_cache.erase(cached_p)

	# 1. Commander Stats & Save/Load Bar
	var top_card := PanelContainer.new()
	top_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(top_card)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	top_card.add_child(tv)

	var l_stat := UIIcons.make_icon_label("hq", "HỒ SƠ THỦ TRƯỞNG · Ngày %d (%s)  |  Thể lực: %d%%  |  Uy tín: %d  |  Quân Dân: %d\nQuân phục: %s" % [
		GameState.day_count, GameState.get_time_string(),
		int(round(GameState.stamina)), int(round(GameState.prestige)), int(round(GameState.morale)),
		GameState.get_outfit_name(),
	], 13, Color(0.95, 0.98, 1.0), Color(1.0, 0.88, 0.36), 20)
	(l_stat.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(l_stat)

	var l_inv := UIIcons.make_icon_label("gift", "Kho Thủ Trưởng:  Hải sản: %d   |   Rau xanh: %d   |   Quà đất liền (tặng DK1): %d   |   Túi quân y: %d" % [
		int(GameState.inventory.get("seafood", 0)),
		int(GameState.inventory.get("fresh_veg", 0)),
		int(GameState.inventory.get("mainland_gifts", 0)),
		int(GameState.inventory.get("med_kits", 0)),
	], 12, Color(0.64, 0.96, 0.84), Color(0.64, 0.96, 0.84), 16)
	tv.add_child(l_inv)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	tv.add_child(act_row)

	var b_save := _make_btn("Lưu Game", Vector2(128, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "save", Color(1.0, 0.88, 0.42))
	b_save.pressed.connect(func() -> void: save_requested.emit())
	act_row.add_child(b_save)

	var b_load := _make_btn("Tải Save", Vector2(122, 44), _style_btn_active, Color(0.95, 0.99, 1.0), "load", Color(0.54, 0.94, 1.0))
	b_load.pressed.connect(func() -> void: load_requested.emit())
	act_row.add_child(b_load)

	var b_out := _make_btn("Đổi 4 Trang Phục", Vector2(165, 44), null, Color(0.95, 0.99, 1.0), "wardrobe", Color(0.84, 0.94, 1.0))
	b_out.pressed.connect(func() -> void:
		close_tablet()
		outfit_modal_requested.emit()
	)
	act_row.add_child(b_out)

	# 2. 7 Wonders of Truong Sa Checklist
	var w_hdr := UIIcons.make_icon_label("star", "7 KỲ QUAN QUẦN ĐẢO TRƯỜNG SA (%d / 7 đã khám phá qua Máy Ảnh)" % GameState.discovered_wonders.size(), 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 17)
	_profile_vb.add_child(w_hdr)

	var w_grid := GridContainer.new()
	w_grid.columns = 2
	w_grid.add_theme_constant_override("h_separation", 8)
	w_grid.add_theme_constant_override("v_separation", 6)
	_profile_vb.add_child(w_grid)

	for w in GameState.WONDERS_CATALOG:
		var got := GameState.discovered_wonders.has(str(w["id"]))
		var wc := PanelContainer.new()
		wc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wc.add_theme_stylebox_override("panel", _style_btn_active if got else _style_card)
		w_grid.add_child(wc)
		var wcol := Color(0.54, 0.98, 0.68) if got else Color(0.76, 0.86, 0.94)
		var wl := UIIcons.make_icon_label("check" if got else "lock", "%s\n%s" % [w["title"], w["desc"]], 13, wcol, wcol, 16)
		(wl.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wc.add_child(wl)

	# 3. Photo Album (real PNG thumbnails from user://photos/)
	var a_hdr := UIIcons.make_icon_label("photo", "ALBUM ẢNH THỦ TRƯỞNG (%d ảnh đã lưu tại user://photos/)" % GameState.photo_album.size(), 14, Color(0.54, 0.94, 1.0), Color(0.54, 0.94, 1.0), 17)
	_profile_vb.add_child(a_hdr)

	if GameState.photo_album.is_empty():
		var emp := Label.new()
		emp.text = "Chưa có ảnh chụp nào. Chạm nút Máy Ảnh trên màn hình để lưu lại bình minh, tàu ngầm Kilo 636 HQ-182, CSB 8002 & 7 Kỳ Quan!"
		emp.add_theme_font_size_override("font_size", 12)
		_profile_vb.add_child(emp)
	else:
		var p_flow := HFlowContainer.new()
		p_flow.add_theme_constant_override("h_separation", 8)
		p_flow.add_theme_constant_override("v_separation", 8)
		_profile_vb.add_child(p_flow)
		for i in range(mini(GameState.photo_album.size(), 24)):
			var pe := GameState.photo_album[i]
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", _style_card)
			p_flow.add_child(pc)
			var pvb := VBoxContainer.new()
			pc.add_child(pvb)
			var fpath := str(pe.get("path", ""))
			if not fpath.is_empty():
				var tr := TextureRect.new()
				tr.custom_minimum_size = Vector2(176, 99)
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				pvb.add_child(tr)
				if _photo_thumb_cache.has(fpath):
					tr.texture = _photo_thumb_cache[fpath]
				elif FileAccess.file_exists(fpath):
					_pending_thumb_loads.append({"path": fpath, "rect": tr})
			var pl := Label.new()
			pl.text = "%s (%s)" % [str(pe.get("title", "Ảnh Trường Sa")), str(pe.get("time", ""))]
			pl.add_theme_font_size_override("font_size", 12)
			pvb.add_child(pl)

	# 4. Commander Diary ("Nhật Ký Thủ Trưởng")
	var diary_cnt := IslandLifeEvents.unlocked_diary_ids.size() if IslandLifeEvents != null else 0
	var diary_total := IslandLifeEvents.get_total_diary_count() if (IslandLifeEvents != null and IslandLifeEvents.has_method("get_total_diary_count")) else 32
	var d_hdr := UIIcons.make_icon_label("book", "NHẬT KÝ THỦ TRƯỞNG (%d / %d dòng hải trình · Tự động ghi nhận khi khám phá)" % [diary_cnt, diary_total], 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 17)
	_profile_vb.add_child(d_hdr)

	if IslandLifeEvents != null:
		var d_grid := GridContainer.new()
		d_grid.columns = 2
		d_grid.add_theme_constant_override("h_separation", 8)
		d_grid.add_theme_constant_override("v_separation", 6)
		_profile_vb.add_child(d_grid)
		for d_item in IslandLifeEvents.DIARY_CATALOG:
			var did := str(d_item["id"])
			var unlocked := IslandLifeEvents.unlocked_diary_ids.has(did)
			var dc := PanelContainer.new()
			dc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dc.add_theme_stylebox_override("panel", _style_btn_active if unlocked else _style_card)
			d_grid.add_child(dc)
			var dcol := Color(0.98, 0.96, 0.86) if unlocked else Color(0.58, 0.68, 0.78)
			var dtxt := ("%s\n%s" % [str(d_item["title"]), str(d_item["text"])]) if unlocked else ("%s\n(Chưa mở khóa — hãy tiếp tục khám phá Trường Sa!)" % str(d_item["title"]))
			var dl := UIIcons.make_icon_label("book" if unlocked else "lock", dtxt, 13, dcol, dcol, 15)
			(dl.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dc.add_child(dl)

	_apply_scroll_pass_filters(_profile_vb)


# ==============================================================================
# TAB 5 — CÀI ĐẶT (SHARED SettingsPanelView IN "ingame" MODE)
# ==============================================================================
func _build_tab_settings(parent: Control) -> Control:
	_settings_view = SettingsPanelView.new()
	_settings_view.name = "TabletSettingsPanelView"
	_settings_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_view.setup("ingame")
	_settings_view.joystick_customizer_requested.connect(func() -> void: joystick_customizer_requested.emit())
	_settings_view.return_to_main_menu_requested.connect(func() -> void: return_to_main_menu_requested.emit())
	if _settings_view.has_signal("play_cinematic_intro_requested"):
		_settings_view.play_cinematic_intro_requested.connect(func() -> void: play_cinematic_intro_requested.emit())
	parent.add_child(_settings_view)
	return _settings_view


func _refresh_settings_tab() -> void:
	if _settings_view != null:
		_settings_view.refresh_from_state()


func bind_player(player: Node3D) -> void:
	_player_ref = player


func open_tablet(tab_idx: int = 0) -> void:
	if GameState.title_screen_open or GameState.cinematic_playing:
		return
	visible = true
	GameState.tablet_open = true
	GameState.release_mouse_capture()
	_cmd_refresh_accum = 0.0
	select_tab(tab_idx)


func close_tablet() -> void:
	if not visible:
		return
	visible = false
	GameState.tablet_open = false
	_pending_thumb_loads.clear()
	tablet_closed.emit()


func is_tablet_open() -> bool:
	return visible


func select_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, _tab_pages.size() - 1)
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
		if i < _tab_buttons.size():
			var st := _style_btn_active if i == _active_tab else _style_btn
			_tab_buttons[i].add_theme_stylebox_override("normal", st)
			_tab_buttons[i].add_theme_stylebox_override("hover", st)
	match _active_tab:
		0:
			if _map_canvas != null:
				if _player_ref != null and is_instance_valid(_player_ref):
					_map_canvas.player_pos = _player_ref.global_position
				_map_canvas.queue_redraw()
		1:
			_cmd_refresh_accum = 0.0
			_refresh_command_tab()
		2: _refresh_civic_tab()
		3: _refresh_profile_tab()
		4: _refresh_settings_tab()


func _process(delta: float) -> void:
	if not visible:
		return
	if _active_tab == 0 and _map_canvas != null:
		if _player_ref != null and is_instance_valid(_player_ref):
			_map_canvas.player_pos = _player_ref.global_position
		_map_canvas.queue_redraw()
	elif _active_tab == 1:
		_cmd_refresh_accum += delta
		if _cmd_refresh_accum >= 1.0:
			_cmd_refresh_accum = 0.0
			_refresh_command_tab()
	elif _active_tab == 3 and not _pending_thumb_loads.is_empty():
		var item: Dictionary = _pending_thumb_loads.pop_front()
		var fpath: String = str(item.get("path", ""))
		var tr = item.get("rect", null)
		if tr != null and is_instance_valid(tr) and not fpath.is_empty():
			if _photo_thumb_cache.has(fpath):
				(tr as TextureRect).texture = _photo_thumb_cache[fpath]
			elif FileAccess.file_exists(fpath):
				var img := Image.load_from_file(fpath)
				if img != null:
					img.resize(176, 99, Image.INTERPOLATE_BILINEAR)
					var tex := ImageTexture.create_from_image(img)
					_photo_thumb_cache[fpath] = tex
					(tr as TextureRect).texture = tex


func _unhandled_key_input(event: InputEvent) -> void:
	if GameState.title_screen_open or GameState.cinematic_playing or InteriorManager.is_transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and visible:
			close_tablet()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M or event.keycode == KEY_TAB:
			if visible:
				close_tablet()
				get_viewport().set_input_as_handled()
			elif not GameState.modal_open and not InteriorManager.is_external_uav_pilot_view_active():
				tablet_toggle_requested.emit(0 if event.keycode == KEY_M else 1)
				get_viewport().set_input_as_handled()


func _apply_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, 12.0)
	var safe_w := maxf(320.0, vp_size.x - _safe_root.offset_left + _safe_root.offset_right)
	if _frame != null:
		# Strictly clamp TabletFrame within safe_h - 24px (12px safe_root top+bottom) so 1.30x UI scale never clips!
		_frame.offset_left = 4.0
		_frame.offset_top = 0.0
		_frame.offset_right = -4.0
		_frame.offset_bottom = 0.0
	var compact_tabs := safe_w < 1040.0
	var short_titles := ["Bản Đồ", "Chỉ Huy", "Dân Vận", "Hồ Sơ", "Cài Đặt"]
	var full_titles := ["Bản Đồ & GPS", "Chỉ Huy Đảo & Hạm Đội", "Dân Vận", "Hồ Sơ & Nhật Ký", "Cài Đặt"]
	for i in range(mini(_tab_buttons.size(), 5)):
		var tb := _tab_buttons[i]
		if tb != null:
			tb.text = short_titles[i] if compact_tabs else full_titles[i]
			tb.add_theme_font_size_override("font_size", 13 if compact_tabs else 14)
