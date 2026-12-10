extends CanvasLayer
class_name ExplorationHUD

## v12.0.0 Minimalist GTA-Style Exploration HUD (`ExplorationHUD.tscn`):
## - >90% clean unobstructed 3D viewport on iPhone Landscape Safe-Area (min 44x44pt touch buttons!)
## - Top-Left: Single sleek pill (Time + Vector Weather Icon + Location + Stamina/Prestige/Morale)
## - Top-Right: 4 compact vector icon buttons (Tablet, Photo, View, Settings) + Rotating Circular Minimap (tap -> Map!)
## - Bottom: Dynamic left virtual joystick, contextual [E] button, compact Salute/Jump, & auto-fading subtitle bar
## - Built-in Camera Photo Mode (saves PNG to user://photos/ + detects 7 Wonders) & Interior Modals

signal move_changed(move_vec: Vector2)
signal look_dragged(delta_px: Vector2)
signal camera_toggle_pressed
signal jump_pressed
signal salute_pressed
signal interact_pressed
signal tablet_requested(tab_idx: int)
signal commander_order_pressed(order_id: String)
signal modal_closed(modal_id: String)
signal photo_capture_requested
signal photo_mode_opened
signal photo_mode_closed
signal call_jeep_pressed
signal chauffeur_board_pressed
signal sit_chill_stand_pressed
signal sit_chill_photo_pressed
signal chauffeur_dest_selected(dest_idx: int)
signal chauffeur_exit_pressed
signal chauffeur_camera_toggle_pressed
signal chauffeur_hoist_pressed
signal flycam_requested
signal return_to_kilo_exterior_pressed
signal sprint_toggled(active: bool)
signal binoculars_requested
signal family_affection_requested(npc: Node, action_id: String)
signal pet_dog_action_requested(dog: Node, action_id: String)
signal sleep_scene_requested(wake_hour: float, wake_msg: String)
signal meeting_debate_focus_changed(speaker_npc_id: String, cam_mode: String, state: Dictionary)
signal quick_convene_meeting_requested(meeting_type: String)
signal field_camera_requested()
signal week_skip_requested()
signal family_outing_toggled(active: bool)
signal open_tablet_tab_requested(tab_idx: int, sub_mode: String)

const QUIET_TOAST_PRIORITY_SOURCES: PackedStringArray = [
	"urgent_alert",
	"player",
	"operation",
	"daily_life",
	"family",
	"story",
]

const QUIET_TOAST_PRIORITY_PREFIXES: PackedStringArray = [
	"[ĐÃ LƯU]",
	"[LƯU GAME]",
	"[TẢI GAME]",
	"[CHỤP ẢNH]",
	"[MÁY ẢNH]",
	"[CAMERA",
	"[KỲ QUAN]",
	"[GPS]",
	"[GIA ĐÌNH]",
	"[BỮA CƠM",
	"[CHÓ PHÚ QUỐC]",
	"[CHIẾN DỊCH",
	"[HÒM THƯ]",
	"[TRUYỆN",
	"[HỌP",
	"[KÝ DUYỆT]",
	"[THĂNG HÀM]",
	"[KHẨN CẤP",
	"[CẢNH BÁO",
	"[SAR]",
	"[SOS CỨU HỘ",
	"[CỨU HỘ SAR]",
	"[BÃO]",
	"[ĐẠI HÙNG",
]

const SLEEP_CHOICES: Array[Dictionary] = [
	{"label": "05:30 · Chào cờ sáng", "hour": 5.5, "toast": "Thức dậy lúc 05:30 đón bình minh & nghi lễ Chào cờ sáng Trường Sa! (Thể lực 100%)"},
	{"label": "08:15 · Đón tàu HQ-571", "hour": 8.25, "toast": "Thức dậy lúc 08:15 chuẩn bị ra Cảng Đất Liền đón tàu HQ-571! (Thể lực 100%)"},
	{"label": "13:50 · Diễn tập S-400", "hour": 13.8334, "toast": "Thức dậy lúc 13:50 sẵn sàng theo dõi diễn tập S-400 & Bastion-P 14:00! (Thể lực 100%)"},
	{"label": "16:30 · Thể thao chiều", "hour": 16.5, "toast": "Thức dậy lúc 16:30 rèn luyện thể thao chiều cùng cán bộ chiến sĩ! (Thể lực 100%)"},
	{"label": "19:00 · Hoa Bàng Vuông đêm", "hour": 19.0, "toast": "Thức dậy lúc 19:00 ngắm Hoa Bàng Vuông bung nở & Đêm Văn Nghệ Guitar! (Thể lực 100%)"},
]

const OUTFIT_DESCRIPTIONS: PackedStringArray = [
	"Quân phục lễ nghi trắng, mũ kê-pi & cầu vai vàng (ceremonial_white)",
	"Quân phục Kaki công tác trực chỉ huy & đi kiểm tra (tactical_khaki)",
	"Quân phục dã chiến rằn ri HQĐB Lữ đoàn 147 & mũ sắt (marine_camo)",
	"Áo phông kẻ sọc Hải quân + quần short chạy bộ & dạo biển (casual_island)",
]

const PHUONG_ANH_WARDROBE_CHIPS: Array[Dictionary] = [
	{"id": "auto", "label": "Tự Động"},
	{"id": "pa_ao_dai", "label": "Áo Dài"},
	{"id": "pa_island_midi", "label": "Đầm Biển"},
	{"id": "pa_home_chef", "label": "Đồ Bếp"},
	{"id": "pa_evening_silk", "label": "Lụa Tối"},
]

const PHUONG_ANH_WARDROBE_REPLIES: Dictionary = {
	"pa_ao_dai": "Anh Quốc Thông thích em mặc Áo dài hoa bàng vuông này nhất đúng không? Em thay ngay đây anh nhé!",
	"pa_island_midi": "Váy xanh biển đảo này mát lắm anh ơi, chiều nay hai vợ chồng mình dạo biển nha!",
	"pa_home_chef": "Em búi tóc đeo tạp dề vào bếp nấu canh chua cá mú cho anh ngay!",
	"pa_evening_silk": "Em thay đồ lụa thoải mái rồi, anh xong việc nghỉ ngơi với em và hai con nhé!",
	"auto": "Để em tự thay đồ theo giờ sinh hoạt cho gọn gàng nha anh!",
}

## Static landmark pins drawn cleanly on Rotating Circular Minimap (vector UIIcons)
const MINIMAP_LANDMARKS: Array[Dictionary] = [
	{"icon": "home", "col": Color(1.0, 0.85, 0.32), "pos": Vector2(120.0, -124.0)}, # Nhà Riêng Thủ Trưởng
	{"icon": "hq", "col": Color(1.0, 0.42, 0.36), "pos": Vector2(0.0, -218.0)},     # Đài Chỉ Huy
	{"icon": "anchor", "col": Color(0.32, 0.92, 1.0),  "pos": Vector2(68.0, 18.0)}, # Quân Cảng / SSN-189
	{"icon": "boat", "col": Color(0.38, 0.96, 0.64), "pos": Vector2(106.0, -16.5)}, # Ca nô CQ-01
	{"icon": "jeep", "col": Color(0.76, 0.96, 0.42), "pos": Vector2(108.5, -135.2)},# Xe Jeep UAZ-469
	{"icon": "helicopter", "col": Color(0.98, 0.72, 0.28), "pos": Vector2(128.0, -266.0)}, # Sân đỗ EC-225
	{"icon": "lighthouse", "col": Color(1.0, 0.88, 0.36), "pos": Vector2(216.0, -138.0)}, # Hải Đăng Mũi Đông Nam
]


class RotatingMinimapControl extends Control:
	signal minimap_tapped

	const SHORE_POINTS: int = 28
	const LANDMARK_ICONS: PackedStringArray = ["home", "hq", "anchor", "boat", "jeep", "helicopter", "lighthouse"]
	const LANDMARK_COLORS: PackedColorArray = [
		Color(1.0, 0.86, 0.34),
		Color(1.0, 0.44, 0.38),
		Color(0.32, 0.92, 1.0),
		Color(0.38, 0.98, 0.66),
		Color(0.76, 0.96, 0.42),
		Color(0.98, 0.72, 0.28),
		Color(1.0, 0.88, 0.36),
	]

	var player_pos: Vector3 = Vector3(44.0, 3.0, -2.0)
	var heading_rad: float = 0.0
	var jeep_pos: Vector2 = Vector2(108.5, -135.2)
	var kamaz_pos: Vector2 = Vector2(225.65, -214.20)
	var kamaz_active: bool = false
	var heli_pos: Vector2 = Vector2(128.0, -266.0)
	var pulse_t: float = 0.0
	var c4isr_snapshot: Dictionary = {}

	var _shore_world_pts: PackedVector2Array = PackedVector2Array()
	var _poly_scratch: PackedVector2Array = PackedVector2Array()
	var _arrow_scratch: PackedVector2Array = PackedVector2Array()
	var _diamond_scratch: PackedVector2Array = PackedVector2Array()
	var _tri_scratch: PackedVector2Array = PackedVector2Array()
	var _pier_scratch: PackedVector2Array = PackedVector2Array()
	var _bridge_scratch: PackedVector2Array = PackedVector2Array()
	var _basin_water_rect: Rect2 = Rect2(-285.0, -118.0, 137.0, 76.0)
	var _harbor_pier_rects: Array[Rect2] = []
	var _harbor_pier_fills: PackedColorArray = PackedColorArray()
	var _harbor_pier_borders: PackedColorArray = PackedColorArray()
	var _harbor_breakwater_rects: Array[Rect2] = []
	var _lm_positions: PackedVector2Array = PackedVector2Array()
	var _lm_textures: Array[Texture2D] = []
	var _tex_kamaz: Texture2D = null
	var _tex_c295m: Texture2D = null
	var _tex_aewc: Texture2D = null
	var _tex_casa212: Texture2D = null
	var _tex_uav01: Texture2D = null
	var _tex_vn8618: Texture2D = null
	var _tex_csb8002: Texture2D = null
	var _tex_hq179: Texture2D = null
	var _tex_ka27pl: Texture2D = null

	func _ready() -> void:
		_shore_world_pts.resize(SHORE_POINTS)
		_poly_scratch.resize(SHORE_POINTS)
		for i in range(SHORE_POINTS):
			var ang := (float(i) / float(SHORE_POINTS)) * TAU
			var sr := OceanPhysics.truong_sa_shore_radius(ang)
			_shore_world_pts[i] = Vector2(
				OceanPhysics.ISLAND_CENTER.x + cos(ang) * sr,
				OceanPhysics.ISLAND_CENTER.y + sin(ang) * sr
			)
		_arrow_scratch.resize(4)
		_diamond_scratch.resize(4)
		_tri_scratch.resize(3)
		_pier_scratch.resize(4)
		_bridge_scratch.resize(4)
		# Cache all harbor piers, Zone B, Mainland Passenger Pier & SW Fishing Harbor Basin geometry once (0 per-frame allocs!)
		_harbor_pier_rects = [
			Rect2(10.0, -10.0, 116.0, 16.0),     # Main Pier 1 [10..126, -10..6]
			Rect2(126.0, -10.0, 124.0, 16.0),    # Extended Naval Spine [126..250, -10..6]
			Rect2(142.0, 6.0, 16.0, 94.0),       # Finger Pier 2 [142..158, 6..100]
			Rect2(210.0, 6.0, 16.0, 102.0),      # Finger Pier 3 [210..226, 6..108]
			Rect2(250.0, -14.0, 104.0, 28.0),    # Zone B Heavy Technical Apron [250..354, -14..14]
			Rect2(-110.0, -48.0, 93.1, 16.0),    # Mainland Passenger Pier [-110..-16.9, -48..-32]
			Rect2(-245.0, -138.0, 97.0, 20.0),   # SW Fishing Harbor Main Quay [-245..-148, -138..-118]
			Rect2(-214.0, -118.0, 8.0, 44.0),    # SW Fishing Harbor Jetty Spur [-214..-206, -118..-74]
			Rect2(354.0, -10.0, 48.0, 14.0),     # Flagship Approach Trestle [354..402, -10..4]
			Rect2(402.0, -10.0, 18.0, 160.0),    # Outer Deepwater Frigate Pier HQ-179 [402..420, -10..150]
		]
		_harbor_pier_fills = PackedColorArray([
			Color(0.64, 0.70, 0.76, 0.88),
			Color(0.62, 0.68, 0.74, 0.88),
			Color(0.64, 0.70, 0.76, 0.88),
			Color(0.64, 0.70, 0.76, 0.88),
			Color(0.56, 0.63, 0.70, 0.90),
			Color(0.74, 0.76, 0.74, 0.90),
			Color(0.66, 0.68, 0.64, 0.88),
			Color(0.66, 0.68, 0.64, 0.88),
			Color(0.62, 0.68, 0.74, 0.88),
			Color(0.68, 0.74, 0.80, 0.90),
		])
		_harbor_pier_borders = PackedColorArray([
			Color(0.86, 0.92, 0.96, 0.78),
			Color(0.84, 0.90, 0.96, 0.74),
			Color(0.86, 0.92, 0.96, 0.78),
			Color(0.86, 0.92, 0.96, 0.78),
			Color(0.92, 0.84, 0.56, 0.76),
			Color(0.96, 0.88, 0.58, 0.82),
			Color(0.86, 0.84, 0.68, 0.76),
			Color(0.86, 0.84, 0.68, 0.76),
			Color(0.84, 0.90, 0.96, 0.72),
			Color(0.96, 0.86, 0.42, 0.86),
		])
		_harbor_breakwater_rects = [
			Rect2(346.0, 14.0, 16.0, 104.0),     # Zone B SE Breakwater Arm [346..362, 14..118]
			Rect2(322.0, 110.0, 40.0, 14.0),     # Zone B South Harbor Spur [322..362, 110..124]
			Rect2(-279.0, -139.0, 34.0, 12.0),   # SW Lock NW Horiz Breakwater
			Rect2(-291.0, -139.0, 12.0, 48.0),   # SW Lock NW Vert Breakwater
			Rect2(-291.0, -65.0, 12.0, 17.0),    # SW Lock SW Vert Breakwater
			Rect2(-291.0, -48.0, 149.0, 12.0),   # SW Lock South Breakwater
			Rect2(-154.0, -118.0, 12.0, 70.0),   # SW Lock East Breakwater
		]
		_lm_positions.resize(LANDMARK_ICONS.size())
		_lm_positions[0] = Vector2(120.0, -124.0)
		_lm_positions[1] = Vector2(0.0, -218.0)
		_lm_positions[6] = Vector2(216.0, -138.0)
		_lm_textures.resize(LANDMARK_ICONS.size())
		if UIIcons != null:
			for i in range(LANDMARK_ICONS.size()):
				_lm_textures[i] = UIIcons.get_icon(LANDMARK_ICONS[i], LANDMARK_COLORS[i])
			_tex_kamaz = UIIcons.get_icon("truck", Color(0.98, 0.78, 0.30))
			_tex_c295m = UIIcons.get_icon("plane", Color(0.56, 0.96, 1.0))
			_tex_aewc = UIIcons.get_icon("plane", Color(0.16, 0.98, 1.0))
			_tex_casa212 = UIIcons.get_icon("plane", Color(0.46, 0.94, 0.68))
			_tex_uav01 = UIIcons.get_icon("uav", Color(0.32, 1.0, 0.56))
			_tex_vn8618 = UIIcons.get_icon("helicopter", Color(1.0, 0.86, 0.34))
			_tex_csb8002 = UIIcons.get_icon("csb", Color(0.28, 0.86, 1.0))
			_tex_hq179 = UIIcons.get_icon("ship", Color(1.0, 0.88, 0.36))
			_tex_ka27pl = UIIcons.get_icon("helicopter", Color(0.42, 0.98, 0.88))

	func _exit_tree() -> void:
		c4isr_snapshot = {}
		_lm_textures.clear()
		_tex_kamaz = null
		_tex_c295m = null
		_tex_aewc = null
		_tex_casa212 = null
		_tex_uav01 = null
		_tex_vn8618 = null
		_tex_csb8002 = null
		_tex_hq179 = null
		_tex_ka27pl = null

	func _is_point_over_perf_hud(screen_pos: Vector2) -> bool:
		var tree := get_tree()
		if tree == null:
			return false
		var perf := tree.get_first_node_in_group("perf_analog_hud")
		if perf == null and tree.current_scene != null:
			perf = tree.current_scene.get_node_or_null("PerfAnalogHUD")
		if perf == null or not is_instance_valid(perf):
			return false
		if perf.has_method("is_point_inside_panel"):
			return bool(perf.call("is_point_inside_panel", screen_pos))
		if perf is CanvasLayer and not (perf as CanvasLayer).visible:
			return false
		var panel := perf.get_node_or_null("PerfAnalogPanel") as Control
		return panel != null and panel.is_visible_in_tree() and panel.get_global_rect().has_point(screen_pos)

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			return
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.device == InputEvent.DEVICE_ID_EMULATION or not st.pressed:
				return
			if get_global_rect().has_point(st.position) and not _is_point_over_perf_hud(st.position):
				minimap_tapped.emit()
				get_viewport().set_input_as_handled()

	func _gui_input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				if _is_point_over_perf_hud(get_global_rect().position + mb.position):
					return
				minimap_tapped.emit()
				accept_event()

	func _world_to_radar(wx: float, wz: float, center: Vector2, scale_px: float, cos_h: float, sin_h: float) -> Vector2:
		# Rotate world offset into camera-facing frame (-Z forward points UP on minimap!)
		var dx := wx - player_pos.x
		var dz := wz - player_pos.z
		var rx := dx * cos_h - dz * sin_h
		var rz := dx * sin_h + dz * cos_h
		return center + Vector2(rx * scale_px, rz * scale_px)

	func _draw_world_rect_clipped(
		r_world: Rect2,
		fill_col: Color,
		border_col: Color,
		border_w: float,
		center: Vector2,
		scale_px: float,
		cos_h: float,
		sin_h: float,
		max_r: float,
		max_r_sq: float
	) -> void:
		var x0 := r_world.position.x
		var z0 := r_world.position.y
		var x1 := x0 + r_world.size.x
		var z1 := z0 + r_world.size.y
		var cdx := maxf(0.0, maxf(x0 - player_pos.x, player_pos.x - x1))
		var cdz := maxf(0.0, maxf(z0 - player_pos.z, player_pos.z - z1))
		if cdx * cdx + cdz * cdz > 255.0 * 255.0:
			return
		_pier_scratch[0] = _world_to_radar(x0, z0, center, scale_px, cos_h, sin_h)
		_pier_scratch[1] = _world_to_radar(x1, z0, center, scale_px, cos_h, sin_h)
		_pier_scratch[2] = _world_to_radar(x1, z1, center, scale_px, cos_h, sin_h)
		_pier_scratch[3] = _world_to_radar(x0, z1, center, scale_px, cos_h, sin_h)
		for bi: int in range(4):
			var boff := _pier_scratch[bi] - center
			var blsq := boff.length_squared()
			if blsq > max_r_sq:
				_pier_scratch[bi] = center + boff * (max_r / sqrt(blsq))
		var area2 := (
			(_pier_scratch[0].x * _pier_scratch[1].y - _pier_scratch[1].x * _pier_scratch[0].y)
			+ (_pier_scratch[1].x * _pier_scratch[2].y - _pier_scratch[2].x * _pier_scratch[1].y)
			+ (_pier_scratch[2].x * _pier_scratch[3].y - _pier_scratch[3].x * _pier_scratch[2].y)
			+ (_pier_scratch[3].x * _pier_scratch[0].y - _pier_scratch[0].x * _pier_scratch[3].y)
		)
		if absf(area2) < 2.0:
			return
		draw_colored_polygon(_pier_scratch, fill_col)
		if border_w > 0.0 and border_col.a > 0.01:
			draw_polyline(_pier_scratch, border_col, border_w, true)
			draw_line(_pier_scratch[3], _pier_scratch[0], border_col, border_w, true)

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5 - 3.0
		var center := size * 0.5
		var scale_px := r / 260.0 # ~260m radius view around player
		var font := ThemeDB.fallback_font
		var cos_h := cos(heading_rad)
		var sin_h := sin(heading_rad)

		# Deep maritime glass circular backdrop
		draw_circle(center, r, Color(0.03, 0.11, 0.21, 0.84))
		draw_arc(center, r * 0.5, 0.0, TAU, 36, Color(0.22, 0.68, 0.86, 0.22), 1.0, true)

		# Truong Sa Lon island superellipse footprint rotated by player heading (cached 28 pts, 0 heap allocs!)
		var max_r := r - 2.0
		var max_r_sq := max_r * max_r
		var dist_island := Vector2(player_pos.x - OceanPhysics.ISLAND_CENTER.x, player_pos.z - OceanPhysics.ISLAND_CENTER.y).length()
		if dist_island < 640.0 and _shore_world_pts.size() == SHORE_POINTS:
			for i in range(SHORE_POINTS):
				var sp := _shore_world_pts[i]
				var pt := _world_to_radar(sp.x, sp.y, center, scale_px, cos_h, sin_h)
				var off := pt - center
				var off_len_sq := off.length_squared()
				if off_len_sq > max_r_sq:
					pt = center + off * (max_r / sqrt(off_len_sq))
				_poly_scratch[i] = pt
			if Geometry2D.triangulate_polygon(_poly_scratch).size() >= 3:
				draw_colored_polygon(_poly_scratch, Color(0.18, 0.44, 0.24, 0.78))
				draw_polyline(_poly_scratch, Color(0.76, 0.72, 0.52, 0.70), 1.4, true)

		# SW Fishing Harbor Basin water (matches ECDIS chart, 0 heap allocs!)
		_draw_world_rect_clipped(
			_basin_water_rect,
			Color(0.05, 0.24, 0.36, 0.88),
			Color(0.32, 0.78, 0.92, 0.52),
			1.0,
			center, scale_px, cos_h, sin_h, max_r, max_r_sq
		)

		# Harbor Breakwaters (Zone B SE Breakwater & South Spur + SW Fishing Lock Arms)
		for bwr: Rect2 in _harbor_breakwater_rects:
			_draw_world_rect_clipped(
				bwr,
				Color(0.46, 0.48, 0.44, 0.88),
				Color(0.72, 0.74, 0.68, 0.64),
				0.9,
				center, scale_px, cos_h, sin_h, max_r, max_r_sq
			)

		# All Piers & Quays: Main Pier 1, Naval Spine, Finger Piers 2 & 3, Zone B, Mainland Passenger Pier, SW Fishing Quays, Frigate Pier HQ-179
		var pier_cnt := _harbor_pier_rects.size()
		for pi: int in range(pier_cnt):
			_draw_world_rect_clipped(
				_harbor_pier_rects[pi],
				_harbor_pier_fills[pi],
				_harbor_pier_borders[pi],
				1.2 if pi == pier_cnt - 1 else 1.0,
				center, scale_px, cos_h, sin_h, max_r, max_r_sq
			)

		# Harbor entrance & flagship pier navigation beacons
		var bcn_pt := _world_to_radar(411.0, 148.5, center, scale_px, cos_h, sin_h)
		if (bcn_pt - center).length_squared() <= max_r_sq:
			draw_circle(bcn_pt, 2.2, Color(0.24, 0.96, 0.56, 0.95))
		var fl_red := _world_to_radar(-285.0, -94.0, center, scale_px, cos_h, sin_h)
		if (fl_red - center).length_squared() <= max_r_sq:
			draw_circle(fl_red, 2.0, Color(1.0, 0.34, 0.28, 0.94))
		var fl_grn := _world_to_radar(-285.0, -62.0, center, scale_px, cos_h, sin_h)
		if (fl_grn - center).length_squared() <= max_r_sq:
			draw_circle(fl_grn, 2.0, Color(0.26, 0.96, 0.54, 0.94))

		# Runway 09/27 strip
		var rwy_a := _world_to_radar(-165.0, -326.0, center, scale_px, cos_h, sin_h)
		var rwy_b := _world_to_radar( 165.0, -326.0, center, scale_px, cos_h, sin_h)
		if rwy_a.distance_to(center) < r + 40.0 or rwy_b.distance_to(center) < r + 40.0:
			var ca := center + (rwy_a - center).limit_length(r - 3.0)
			var cb := center + (rwy_b - center).limit_length(r - 3.0)
			draw_line(ca, cb, Color(0.82, 0.86, 0.90, 0.72), 3.0, true)

		# Live GPS Pin & dashed route line
		if GameState.gps_active:
			var g_raw := _world_to_radar(GameState.gps_target.x, GameState.gps_target.z, center, scale_px, cos_h, sin_h)
			var g_off := g_raw - center
			var clamped := g_off.length() > (r - 7.0)
			var g_pt := center + g_off.normalized() * (r - 7.0) if clamped else g_raw
			draw_line(center, g_pt, Color(1.0, 0.84, 0.22, 0.85), 2.0, true)
			var pr := 4.5 + sin(pulse_t * 5.0) * 1.6
			draw_circle(g_pt, pr, Color(1.0, 0.86, 0.24, 0.95))
			draw_arc(g_pt, pr + 2.5, 0.0, TAU, 16, Color(1.0, 0.94, 0.56, 0.75), 1.4, true)

		# Key GPS Landmark Vector Icons (Home, HQ, Kilo 636, CQ-01, Jeep, EC-225 — zero Dictionary allocations!)
		# Clamp CommanderJeep (i == 4) to Minimap edge whenever distance > 260m so Commander always sees Jeep direction!
		_lm_positions[2] = GameState.sub_pos
		_lm_positions[3] = GameState.aux_pos
		_lm_positions[4] = jeep_pos
		_lm_positions[5] = heli_pos
		var lm_max_r := r - 9.0
		var lm_max_r_sq := lm_max_r * lm_max_r
		for i in range(LANDMARK_ICONS.size()):
			var wp := _lm_positions[i]
			if not wp.is_finite():
				continue
			var pt := _world_to_radar(wp.x, wp.y, center, scale_px, cos_h, sin_h)
			var off := pt - center
			var off_sq := off.length_squared()
			var is_clamped_jeep := (i == 4) and (off_sq > lm_max_r_sq)
			if off_sq <= lm_max_r_sq or is_clamped_jeep:
				var draw_pt := pt
				if is_clamped_jeep:
					draw_pt = center + off * (lm_max_r / sqrt(maxf(off_sq, 0.0001)))
				var lm_col := LANDMARK_COLORS[i]
				var badge_r := 7.0 if is_clamped_jeep else 7.5
				draw_circle(draw_pt, badge_r, Color(0.02, 0.08, 0.16, 0.90 if is_clamped_jeep else 0.88))
				draw_arc(draw_pt, badge_r, 0.0, TAU, 16, lm_col, 1.5 if is_clamped_jeep else 1.1, true)
				var tex: Texture2D = _lm_textures[i]
				if tex == null and UIIcons != null:
					tex = UIIcons.get_icon(LANDMARK_ICONS[i], lm_col)
					_lm_textures[i] = tex
				if tex != null:
					var ico_half := 5.5 if is_clamped_jeep else 6.0
					draw_texture_rect(tex, Rect2(draw_pt - Vector2(ico_half, ico_half), Vector2(ico_half * 2.0, ico_half * 2.0)), false)

		# Live KamAZ-65224 Logistics Truck pin on minimap (0 heap allocations!)
		if kamaz_active and kamaz_pos.is_finite():
			var k_pt := _world_to_radar(kamaz_pos.x, kamaz_pos.y, center, scale_px, cos_h, sin_h)
			if (k_pt - center).length_squared() <= lm_max_r_sq:
				draw_circle(k_pt, 7.0, Color(0.03, 0.08, 0.14, 0.90))
				draw_arc(k_pt, 7.0, 0.0, TAU, 16, Color(0.98, 0.78, 0.30), 1.2, true)
				if _tex_kamaz == null and UIIcons != null:
					_tex_kamaz = UIIcons.get_icon("truck", Color(0.98, 0.78, 0.30))
				if _tex_kamaz != null:
					draw_texture_rect(_tex_kamaz, Rect2(k_pt - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), false)

		# Live C4ISR Friendly Aviation (C-295M, C-295 AEW&C, CASA-212, UAV-01, VN-8618) & CSB 8002 Flagship (0 heap allocs!)
		var c4_alert_lvl := 0
		if not c4isr_snapshot.is_empty():
			c4_alert_lvl = int(c4isr_snapshot.get("alert_level", 0))
			var aewc_on_st := bool(c4isr_snapshot.get("aewc_on_station", false))
			var rim_r := r - 6.5
			var units_v: Variant = c4isr_snapshot.get("friendly_units", null)
			if units_v is Array:
				var units := units_v as Array
				var u_cnt := units.size()
				for ui: int in range(u_cnt):
					var uv: Variant = units[ui]
					if not (uv is Dictionary):
						continue
					var u := uv as Dictionary
					var uid := str(u.get("id", ""))
					var u_col := Color.WHITE
					var u_tex: Texture2D = null
					var is_air := true
					if uid == "c295m":
						u_col = Color(0.56, 0.96, 1.0)
						u_tex = _tex_c295m
					elif uid == "c295_aewc":
						u_col = Color(0.16, 0.98, 1.0)
						u_tex = _tex_aewc
					elif uid == "casa212":
						u_col = Color(0.46, 0.94, 0.68)
						u_tex = _tex_casa212
					elif uid == "uav01":
						u_col = Color(0.32, 1.0, 0.56)
						u_tex = _tex_uav01
					elif uid == "vn8618":
						u_col = Color(1.0, 0.86, 0.34)
						u_tex = _tex_vn8618
					elif uid == "csb8002" or uid == "csb8005":
						u_col = Color(0.28, 0.86, 1.0) if uid == "csb8002" else Color(1.0, 0.56, 0.24)
						u_tex = _tex_csb8002
						is_air = false
					elif uid == "hq179":
						u_col = Color(1.0, 0.88, 0.36)
						u_tex = _tex_hq179
						is_air = false
					elif uid == "ka27pl":
						if not bool(u.get("active", false)):
							continue
						u_col = Color(0.42, 0.98, 0.88)
						u_tex = _tex_ka27pl
						is_air = true
					else:
						continue
					var upos: Vector3 = u.get("pos", Vector3.ZERO) as Vector3
					var u_active := bool(u.get("active", false))
					var pt := _world_to_radar(upos.x, upos.z, center, scale_px, cos_h, sin_h)
					var off := pt - center
					var off_sq := off.length_squared()
					if off_sq <= lm_max_r_sq:
						draw_circle(pt, 6.5, Color(0.02, 0.08, 0.16, 0.88))
						draw_arc(pt, 6.5, 0.0, TAU, 14, u_col, 1.1, true)
						if uid == "c295_aewc" and (aewc_on_st or u_active):
							var pr_ae := 8.5 + sin(pulse_t * 4.5) * 1.8
							draw_arc(pt, pr_ae, 0.0, TAU, 14, Color(0.20, 1.0, 1.0, 0.72), 1.1, true)
						elif uid == "hq179":
							var pr_hq := 8.2 + sin(pulse_t * 3.8) * 1.4
							draw_arc(pt, pr_hq, 0.0, TAU, 14, Color(1.0, 0.88, 0.36, 0.62), 1.1, true)
						if u_tex != null:
							draw_texture_rect(u_tex, Rect2(pt - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), false)
					elif (is_air and u_active) or (not is_air and off_sq <= (r * 4.5) * (r * 4.5)):
						var edge_pt := center + off * (rim_r / sqrt(maxf(off_sq, 0.001)))
						if is_air:
							_tri_scratch[0] = edge_pt + Vector2(0.0, -4.0)
							_tri_scratch[1] = edge_pt + Vector2(3.6, 3.2)
							_tri_scratch[2] = edge_pt + Vector2(-3.6, 3.2)
							draw_colored_polygon(_tri_scratch, u_col)
						else:
							draw_circle(edge_pt, 3.8, Color(0.02, 0.08, 0.16, 0.90))
							draw_circle(edge_pt, 2.8, u_col)

			# Live C4ISR Detected ADIZ / Sea Intruders (blinking yellow UNKNOWN / red HOSTILE / green CIVIL_SAFE diamonds!)
			var tracks_v: Variant = c4isr_snapshot.get("active_tracks", null)
			if tracks_v is Array:
				var tracks := tracks_v as Array
				var t_cnt := tracks.size()
				var edge_r := r - 7.5
				var edge_r_sq := edge_r * edge_r
				for ti: int in range(t_cnt):
					var tr_v: Variant = tracks[ti]
					if not (tr_v is Dictionary):
						continue
					var tr := tr_v as Dictionary
					if not bool(tr.get("active", true)) or not bool(tr.get("detected", true)):
						continue
					var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
					var tpt := _world_to_radar(tp.x, tp.z, center, scale_px, cos_h, sin_h)
					var toff := tpt - center
					var toff_sq := toff.length_squared()
					var draw_pt := center + toff * (edge_r / sqrt(maxf(toff_sq, 0.001))) if toff_sq > edge_r_sq else tpt
					var iff_s := str(tr.get("iff", "UNKNOWN"))
					var tcol := Color(1.0, 0.84, 0.20)
					var blink_a := 0.56 + 0.44 * sin(pulse_t * 5.5)
					var ds := 4.6
					if iff_s == "HOSTILE":
						tcol = Color(1.0, 0.24, 0.20)
						blink_a = 0.52 + 0.48 * sin(pulse_t * 9.0)
						ds = 5.2
					elif iff_s == "CIVIL_SAFE":
						tcol = Color(0.28, 1.0, 0.56)
						blink_a = 0.88 + 0.12 * sin(pulse_t * 3.0)
						ds = 4.4
					_diamond_scratch[0] = Vector2(draw_pt.x, draw_pt.y - ds)
					_diamond_scratch[1] = Vector2(draw_pt.x + ds, draw_pt.y)
					_diamond_scratch[2] = Vector2(draw_pt.x, draw_pt.y + ds)
					_diamond_scratch[3] = Vector2(draw_pt.x - ds, draw_pt.y)
					draw_colored_polygon(_diamond_scratch, Color(tcol.r, tcol.g, tcol.b, blink_a))
					var out_c := Color(1.0, 0.98, 0.92, 0.78 * blink_a)
					draw_line(_diamond_scratch[0], _diamond_scratch[1], out_c, 1.0, true)
					draw_line(_diamond_scratch[1], _diamond_scratch[2], out_c, 1.0, true)
					draw_line(_diamond_scratch[2], _diamond_scratch[3], out_c, 1.0, true)
					draw_line(_diamond_scratch[3], _diamond_scratch[0], out_c, 1.0, true)
					if iff_s == "HOSTILE" or iff_s == "UNKNOWN":
						var halo_r := ds + 2.4 + (1.0 - blink_a) * 2.2
						draw_arc(draw_pt, halo_r, 0.0, TAU, 14, Color(tcol.r, tcol.g, tcol.b, 0.72 * blink_a), 1.2, true)

		# North 'N' indicator on outer compass rim (matches _world_to_radar: dx=0, dz=-1 -> (+sin, -cos))
		var n_pt := center + Vector2(sin_h, -cos_h) * (r - 9.0)
		if font != null:
			draw_string(font, n_pt + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.42, 0.36))

		# Player Center Arrow (always pointing UP in heading-up GTA minimap!)
		_arrow_scratch[0] = center + Vector2(0.0, -7.5)
		_arrow_scratch[1] = center + Vector2(5.5, 5.5)
		_arrow_scratch[2] = center + Vector2(0.0, 2.5)
		_arrow_scratch[3] = center + Vector2(-5.5, 5.5)
		draw_colored_polygon(_arrow_scratch, Color(0.98, 0.99, 1.0))

		# Crisp outer bezel ring (subtle alert feedback when C4ISR detects ADIZ/Sea intruders)
		var bezel_col := Color(0.36, 0.86, 0.98, 0.86)
		if c4_alert_lvl >= 2:
			var bp := 0.5 + 0.5 * sin(pulse_t * 7.0)
			bezel_col = Color(1.0, 0.30, 0.24, 0.70 + bp * 0.28)
		elif c4_alert_lvl == 1:
			bezel_col = Color(1.0, 0.82, 0.24, 0.88)
		draw_arc(center, r, 0.0, TAU, 48, bezel_col, 2.2, true)


@export var joystick_radius: float = 68.0
@export var joystick_deadzone: float = 0.08
@export var safe_padding: float = 12.0

var _joystick_touch_id: int = -1
var _mouse_joystick_active: bool = false
var _mouse_look_active: bool = false
var _mouse_look_pos: Vector2 = Vector2.ZERO
var _look_touch_id: int = -1
var _joystick_origin: Vector2 = Vector2.ZERO
var _joystick_knob: Vector2 = Vector2.ZERO
var _joystick_default_center: Vector2 = Vector2(118.0, 580.0)
var _current_move: Vector2 = Vector2.ZERO

var _player_ref: Node3D = null
var _jeep_ref: Node3D = null
var _kamaz_ref: Node3D = null
var _heli_ref: Node3D = null
var _sub_ref: Node = null
var _atc_ref: AirfieldATCController = null
var _atc_panel_view: ATCControlPanelView = null
var _c4isr_ref: AirspaceC4ISRNetwork = null
var _hq_c4_lbl_packet: Label = null
var _hq_c4_lbl_tracks: Label = null
var _hq_c4_lbl_assets: Label = null
var _hq_c4_btn_atc: Button = null
var _hq_c4_btn_civil: Button = null
var _meeting_mgr_ref: Node = null
var _family_director_ref: Node = null
var _pending_handshake_toast: String = ""
var _meeting_step: int = 1
var _meeting_selected_dir_idx: int = 0
var _meeting_conclude_res: Dictionary = {}
var _sibling_huds: Array[CanvasLayer] = []
var _player_is_tpp: bool = false
var _exploration_visible: bool = true
var _hud_mode: String = "foot" # "title" | "foot" | "vehicle" | "submarine" | "onboard_walk" | "sit_chill" | "chauffeur" | "uav"
var _is_inside_interior: bool = false
var _is_swimming: bool = false
var _flycam_allowed: bool = true
var _touch_controls_enabled: bool = false
var _tablet_open: bool = false
var _camera_mode_open: bool = false
var _defense_console_open: bool = false
var _binoculars_open: bool = false

const TOAST_ENTER_DUR: float = 0.16
const TOAST_SLIDE_PX: float = 12.0

var _stats_timer: float = 0.0
var _minimap_redraw_accum: float = 0.0
var _minimap_c4_accum: float = 0.083333
var _minimap_last_pos: Vector3 = Vector3(1e9, 0.0, 0.0)
var _minimap_last_heading: float = 1e9
var _last_safe_w: float = 1280.0
var _last_safe_h: float = 720.0
var _subtitle_time_left: float = 0.0
var _subtitle_target_top: float = 54.0
var _subtitle_enter_t: float = 1.0
var _subtitle_font_sz: int = 13
var _subtitle_is_urgent: bool = false
var _subtitle_anchor_bottom: bool = false
var _subtitle_clearing_bulletin: bool = false
var _suppress_toast_frame: int = -1
var _active_modal_id: String = ""

var _safe_root: Control = null
var _toast_layer: CanvasLayer = null
var _toast_safe_root: Control = null
var _joystick_overlay: Control = null
var _explore_layer: Control = null
var _top_status_pill: PanelContainer = null
var _pill_row: HBoxContainer = null
var _lbl_pill: Label = null
var _lbl_pill_time: Label = null
var _ico_pill_weather: TextureRect = null
var _lbl_pill_stam: Label = null
var _lbl_pill_prest: Label = null
var _lbl_pill_morale: Label = null
var _pill_gps_box: HBoxContainer = null
var _pill_swim_box: HBoxContainer = null
var _ico_pill_gps: TextureRect = null
var _lbl_pill_gps: Label = null
var _last_pill_weather_id: String = ""
var _last_pill_gps_id: String = ""
var _btn_tablet: Button = null
var _tablet_badge_panel: PanelContainer = null
var _lbl_tablet_badge: Label = null
var _tablet_unread_dot: PanelContainer = null
var _badge_last_pending: int = -1
var _badge_last_urgent: int = -1
var _daily_life_ref: Node = null

# V15.0.0 Morning Bulletin Card (non-blocking top-center/right, auto-fades after 8.0s)
var _morning_bulletin_panel: PanelContainer = null
var _morning_bulletin_vbox: VBoxContainer = null
var _morning_bulletin_timer: float = 0.0
var _desk_week_confirm_visible: bool = false
var _desk_feedback_text: String = ""
var _btn_flycam: Button = null
var _btn_photo: Button = null
var _btn_view: Button = null
var _btn_settings: Button = null
var _btn_binoculars: Button = null
var _tr_vbox: VBoxContainer = null
var _map_align_row: HBoxContainer = null
var _interact_row: HBoxContainer = null
var _minimap: RotatingMinimapControl = null
var _sub_interior_bar: PanelContainer = null
var _lbl_sub_int_status: Label = null
var _btn_sub_ext_pilot: Button = null
var _btn_interact: Button = null
var _btn_chauffeur_board: Button = null
var _br_actions_row: HBoxContainer = null
var _btn_call_jeep: Button = null
var _call_jeep_wanted: bool = false
var _btn_salute: Button = null
var _btn_sprint: Button = null
var _btn_jump: Button = null
var _sprint_btn_down: bool = false
var _sprint_touch_id: int = -1
var _sprint_hold_emitted: bool = false
var _sprint_visual_active: bool = false
var _sprint_visual_applied: int = -1
var _subtitle_panel: PanelContainer = null
var _ico_subtitle: TextureRect = null
var _lbl_subtitle: Label = null
var _photo_flash_rect: ColorRect = null
var _photo_flash_alpha: float = 0.0
var _bunk_sleep_fade_rect: ColorRect = null
var _bunk_sleep_phase: int = 0
var _bunk_sleep_timer: float = 0.0
var _bunk_sleep_target_hr: float = 6.0
var _bunk_sleep_toast: String = ""
var _pending_bunk_sleep_journal: Dictionary = {}
var _minigame_hidden: bool = false

# V3.0 Wave 2 — Minimalist Sit & Chill Bar + Chauffeur Mode HUD (Safe-Area & Zero Overlap!)
var _sit_chill_layer: Control = null
var _sit_chill_panel: PanelContainer = null
var _lbl_sit_status: Label = null
var _btn_sit_convene: Button = null
var _btn_sit_photo: Button = null
var _btn_sit_stand: Button = null
var _sit_status_base: String = "Đang ngồi hóng gió ngắm biển Trường Sa · Hồi Thể Lực..."
var _hq_chair_idle_convene: bool = false

# V14.0.0 Compact Bottom 3D Live Debate Bar (~32-36% bottom height, 0 full-screen dimmer!)
var _debate_panel: PanelContainer = null
var _debate_marg: MarginContainer = null
var _debate_vbox: VBoxContainer = null
var _debate_hdr_lbl: Label = null
var _debate_phase_badge: PanelContainer = null
var _debate_phase_lbl: Label = null
var _debate_btn_close: Button = null
var _debate_scroll: ScrollContainer = null
var _debate_body_vbox: VBoxContainer = null
var _debate_actions_row: HBoxContainer = null
var _style_debate_bar: StyleBoxFlat = null
var _style_debate_badge: StyleBoxFlat = null
var _style_debate_btn: StyleBoxFlat = null
var _style_debate_btn_gold: StyleBoxFlat = null
var _style_debate_btn_green: StyleBoxFlat = null
var _debate_pick_mode: bool = false
var _debate_state_cache: Dictionary = {}

const DEFAULT_CHAUFFEUR_DEST_DEFS: Array = [
	["Nhà Riêng", "home"],
	["Đài CH", "hq"],
	["Sân Bay", "plane"],
	["Chợ Đảo", "market"],
	["Thị Trấn", "clinic"],
	["Quân Cảng", "anchor"],
	["Cảng Khách", "port"],
	["Âu Tàu", "fish"],
	["Dầu Khí", "fuel"],
]

var _chauffeur_layer: Control = null
var _chauffeur_top_pill: PanelContainer = null
var _chauffeur_top_right: HBoxContainer = null
var _ico_chauffeur: TextureRect = null
var _lbl_chauffeur_status: Label = null
var _btn_chauf_hoist: Button = null
var _btn_chauf_cam: Button = null
var _btn_chauf_map: Button = null
var _btn_chauf_exit: Button = null
var _chauffeur_exit_full_label: String = "Xuống Xe"
var _chauffeur_dest_bar: PanelContainer = null
var _chauffeur_dest_grid: GridContainer = null
var _chauffeur_dest_btns: Array[Button] = []
var _chauffeur_active_dest: int = -1
var _style_btn_exit: StyleBoxFlat = null

# Camera Photo Mode Viewfinder
var _photo_overlay: Control = null
var _photo_wonder_pill: PanelContainer = null
var _ico_photo_wonder: TextureRect = null
var _lbl_photo_wonder: Label = null
var _btn_shutter: Button = null
var _btn_photo_close: Button = null

# Wave 3 Interior Modals (Sleep, Outfits, Trophy Diary, Radar Scan)
var _modal_dimmer: ColorRect = null
var _modal_safe_root: Control = null
var _modal_panel: PanelContainer = null
var _lbl_modal_title: Label = null
var _lbl_modal_subtitle: Label = null
var _modal_scroll: ScrollContainer = null
var _modal_body_vbox: VBoxContainer = null
var _btn_modal_close: Button = null

# V2.0 Phase 5 Compact Bottom-Screen NPC Dialogue Panel (Safe-Area Compliant!)
var _dialogue_panel: PanelContainer = null
var _lbl_dlg_name: Label = null
var _lbl_dlg_role: Label = null
var _lbl_dlg_mind_status: Label = null
var _dlg_reward_badge: PanelContainer = null
var _ico_dlg_reward: TextureRect = null
var _lbl_dlg_reward: Label = null
var _lbl_dlg_speech: Label = null
var _dlg_btn_row: HBoxContainer = null
var _btn_dlg_encourage: Button = null
var _btn_dlg_news: Button = null
var _btn_dlg_report: Button = null
var _btn_dlg_close: Button = null
var _dlg_news_asked_this_open: bool = false
var _family_btn_row: HBoxContainer = null
var _btn_dlg_fam_1: Button = null
var _btn_dlg_fam_2: Button = null
var _fam_action_1: String = ""
var _fam_action_2: String = ""
var _dlg_scroll: ScrollContainer = null
var _wife_wardrobe_box: VBoxContainer = null
var _wife_wardrobe_flow: HFlowContainer = null
var _wife_wardrobe_btns: Dictionary = {} # outfit_id -> Button
var _active_dialogue_npc: Node = null

# V8.2.0 Compact Bottom Pet Dog Interaction Card (Safe-Area Compliant!)
var _pet_dog_panel: PanelContainer = null
var _lbl_pet_dog_title: Label = null
var _btn_pet_dog_pet: Button = null
var _btn_pet_dog_feed: Button = null
var _btn_pet_dog_follow: Button = null
var _btn_pet_dog_close: Button = null
var _active_pet_dog: Node = null

var _style_pill: StyleBoxFlat = null
var _style_toast: StyleBoxFlat = null
var _style_toast_urgent: StyleBoxFlat = null
var _style_badge_urgent: StyleBoxFlat = null
var _style_badge_routine: StyleBoxFlat = null
var _style_dlg_reward: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_sprint_active: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
var _style_interact: StyleBoxFlat = null
var _style_modal: StyleBoxFlat = null
var _style_modal_btn: StyleBoxFlat = null
var _style_modal_btn_hi: StyleBoxFlat = null
var _style_dlg_btn: StyleBoxFlat = null
var _style_dlg_btn_hi: StyleBoxFlat = null
var _style_dlg_news_hi: StyleBoxFlat = null
var _style_family_btn: StyleBoxFlat = null
var _style_wardrobe_chip: StyleBoxFlat = null
var _style_wardrobe_chip_active: StyleBoxFlat = null
var _style_tablet_unread_dot_log: StyleBoxFlat = null
var _style_tablet_unread_dot_inbox: StyleBoxFlat = null
var _style_morning_bulletin: StyleBoxFlat = null


func _ready() -> void:
	layer = 10
	add_to_group("exploration_hud")
	_touch_controls_enabled = GameState.show_virtual_joystick
	_init_styles()
	_build_ui_tree()
	if not visibility_changed.is_connected(_on_hud_visibility_changed):
		visibility_changed.connect(_on_hud_visibility_changed)
	get_viewport().size_changed.connect(_apply_safe_area)
	if not GameState.settings_changed.is_connected(_on_settings_changed):
		GameState.settings_changed.connect(_on_settings_changed)
	if GameState.has_signal("phuong_anh_outfit_changed") and not GameState.phuong_anh_outfit_changed.is_connected(_on_phuong_anh_outfit_changed):
		GameState.phuong_anh_outfit_changed.connect(_on_phuong_anh_outfit_changed)
	if GameState.has_signal("calendar_date_changed") and not GameState.is_connected("calendar_date_changed", _on_calendar_date_changed):
		GameState.connect("calendar_date_changed", _on_calendar_date_changed)
	if IslandCommandManager != null and IslandCommandManager.has_signal("approvals_changed"):
		if not IslandCommandManager.is_connected("approvals_changed", _on_approvals_changed):
			IslandCommandManager.connect("approvals_changed", _on_approvals_changed)
	if IslandLifeEvents != null:
		if IslandLifeEvents.has_signal("medevac_stage_changed") and not IslandLifeEvents.is_connected("medevac_stage_changed", _on_medevac_stage_changed):
			IslandLifeEvents.connect("medevac_stage_changed", _on_medevac_stage_changed)
		elif IslandLifeEvents.has_signal("medevac_state_changed") and not IslandLifeEvents.is_connected("medevac_state_changed", _on_medevac_stage_changed):
			IslandLifeEvents.connect("medevac_state_changed", _on_medevac_stage_changed)
	_bind_daily_life_director_signals()
	call_deferred("_bind_meeting_manager_if_ready")
	_apply_safe_area()
	_is_inside_interior = InteriorManager.is_inside_interior if InteriorManager != null else false
	_sync_flycam_button_visibility()
	_sync_binoculars_button_visibility()
	_sync_layer_visibility()
	_update_joystick_visibility()
	_refresh_pill_text()
	_sync_tablet_approval_badge()
	_update_tablet_badge_dot()


func _exit_tree() -> void:
	_reset_sprint_state()
	if GameState != null:
		if _camera_mode_open:
			GameState.photo_mode_open = false
		GameState.pop_modal("exploration_modal")
		GameState.pop_modal("hq_debate_bar")
		GameState.pop_modal("npc_dialogue")
		GameState.pop_modal("pet_dog_menu")
	if visibility_changed.is_connected(_on_hud_visibility_changed):
		visibility_changed.disconnect(_on_hud_visibility_changed)
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_on_settings_changed):
		GameState.settings_changed.disconnect(_on_settings_changed)
	if GameState != null and GameState.has_signal("phuong_anh_outfit_changed") and GameState.phuong_anh_outfit_changed.is_connected(_on_phuong_anh_outfit_changed):
		GameState.phuong_anh_outfit_changed.disconnect(_on_phuong_anh_outfit_changed)
	if GameState != null and GameState.has_signal("calendar_date_changed") and GameState.is_connected("calendar_date_changed", _on_calendar_date_changed):
		GameState.disconnect("calendar_date_changed", _on_calendar_date_changed)
	if _meeting_mgr_ref != null and is_instance_valid(_meeting_mgr_ref):
		if _meeting_mgr_ref.has_signal("meeting_state_changed") and _meeting_mgr_ref.is_connected("meeting_state_changed", _on_hq_meeting_state_changed):
			_meeting_mgr_ref.disconnect("meeting_state_changed", _on_hq_meeting_state_changed)
		if _meeting_mgr_ref.has_signal("delegation_state_changed") and _meeting_mgr_ref.is_connected("delegation_state_changed", _on_hq_delegation_state_changed):
			_meeting_mgr_ref.disconnect("delegation_state_changed", _on_hq_delegation_state_changed)
	_meeting_mgr_ref = null
	if _family_director_ref != null and is_instance_valid(_family_director_ref):
		if _family_director_ref.has_signal("scene_finished") and _family_director_ref.is_connected("scene_finished", _on_family_director_scene_finished):
			_family_director_ref.disconnect("scene_finished", _on_family_director_scene_finished)
	_family_director_ref = null
	_pending_handshake_toast = ""
	_meeting_conclude_res.clear()
	_disconnect_daily_life_director_signals()
	if IslandCommandManager != null and IslandCommandManager.has_signal("approvals_changed") and IslandCommandManager.is_connected("approvals_changed", _on_approvals_changed):
		IslandCommandManager.disconnect("approvals_changed", _on_approvals_changed)
	if IslandLifeEvents != null:
		if IslandLifeEvents.has_signal("medevac_stage_changed") and IslandLifeEvents.is_connected("medevac_stage_changed", _on_medevac_stage_changed):
			IslandLifeEvents.disconnect("medevac_stage_changed", _on_medevac_stage_changed)
		if IslandLifeEvents.has_signal("medevac_state_changed") and IslandLifeEvents.is_connected("medevac_state_changed", _on_medevac_stage_changed):
			IslandLifeEvents.disconnect("medevac_state_changed", _on_medevac_stage_changed)
	for sh: CanvasLayer in _sibling_huds:
		if sh != null and is_instance_valid(sh) and sh.visibility_changed.is_connected(_on_sibling_hud_visibility_changed):
			sh.visibility_changed.disconnect(_on_sibling_hud_visibility_changed)
	_sibling_huds.clear()
	_player_ref = null
	_jeep_ref = null
	_kamaz_ref = null
	_heli_ref = null
	_sub_ref = null
	_atc_ref = null
	_c4isr_ref = null
	if _minimap != null and is_instance_valid(_minimap):
		_minimap.c4isr_snapshot = {}
	_clear_atc_modal_refs()
	_clear_hq_c4isr_modal_refs()
	_active_dialogue_npc = null
	_active_pet_dog = null
	_lbl_dlg_mind_status = null
	_dlg_btn_row = null
	_btn_dlg_news = null
	_dlg_news_asked_this_open = false
	_style_dlg_btn = null
	_style_dlg_btn_hi = null
	_style_dlg_news_hi = null
	_family_btn_row = null
	_dlg_scroll = null
	_wife_wardrobe_box = null
	_wife_wardrobe_flow = null
	_wife_wardrobe_btns.clear()
	_pet_dog_panel = null
	_bunk_sleep_phase = 0
	_bunk_sleep_timer = 0.0
	_bunk_sleep_fade_rect = null
	_pending_bunk_sleep_journal.clear()
	_tablet_badge_panel = null
	_lbl_tablet_badge = null
	_tablet_unread_dot = null
	_morning_bulletin_panel = null
	_morning_bulletin_vbox = null
	_morning_bulletin_timer = 0.0
	_desk_week_confirm_visible = false
	_desk_feedback_text = ""
	_style_tablet_unread_dot_log = null
	_style_tablet_unread_dot_inbox = null
	_style_morning_bulletin = null
	_tr_vbox = null
	_map_align_row = null
	_interact_row = null
	_dlg_reward_badge = null
	_ico_dlg_reward = null
	_lbl_dlg_reward = null
	_btn_sit_convene = null
	_hq_chair_idle_convene = false
	_debate_panel = null
	_debate_marg = null
	_debate_vbox = null
	_debate_hdr_lbl = null
	_debate_phase_badge = null
	_debate_phase_lbl = null
	_debate_btn_close = null
	_debate_scroll = null
	_debate_body_vbox = null
	_debate_actions_row = null
	_style_debate_bar = null
	_style_debate_badge = null
	_style_debate_btn = null
	_style_debate_btn_gold = null
	_style_debate_btn_green = null
	_debate_pick_mode = false
	_debate_state_cache.clear()


func set_atc_controller(atc: AirfieldATCController) -> void:
	_atc_ref = atc


func set_c4isr_network(net: AirspaceC4ISRNetwork) -> void:
	_c4isr_ref = net


func _get_c4isr_network() -> AirspaceC4ISRNetwork:
	if _c4isr_ref != null and is_instance_valid(_c4isr_ref):
		return _c4isr_ref
	var tree := get_tree()
	if tree != null:
		_c4isr_ref = tree.get_first_node_in_group("airspace_c4isr_network") as AirspaceC4ISRNetwork
	return _c4isr_ref


func _clear_atc_modal_refs() -> void:
	_atc_panel_view = null


func _clear_hq_c4isr_modal_refs() -> void:
	_hq_c4_lbl_packet = null
	_hq_c4_lbl_tracks = null
	_hq_c4_lbl_assets = null
	_hq_c4_btn_atc = null
	_hq_c4_btn_civil = null


func _bind_meeting_manager_if_ready() -> void:
	_get_meeting_manager()


func _get_meeting_manager() -> Node:
	if _meeting_mgr_ref != null and is_instance_valid(_meeting_mgr_ref):
		return _meeting_mgr_ref
	var found: Node = null
	var tree: SceneTree = get_tree()
	if tree != null:
		found = tree.get_first_node_in_group("hq_meeting_manager")
	if found == null:
		var par: Node = get_parent()
		if par != null and is_instance_valid(par):
			if par.has_method("get_meeting_manager"):
				var mv: Variant = par.call("get_meeting_manager")
				if mv is Node and is_instance_valid(mv as Node):
					found = mv as Node
			if found == null:
				found = par.get_node_or_null("HQMeetingManager")
	if found == null and tree != null and tree.current_scene != null:
		var cur_sc: Node = tree.current_scene
		if cur_sc.has_method("get_meeting_manager"):
			var mv2: Variant = cur_sc.call("get_meeting_manager")
			if mv2 is Node and is_instance_valid(mv2 as Node):
				found = mv2 as Node
		if found == null:
			found = cur_sc.get_node_or_null("HQMeetingManager")
	if found != null and is_instance_valid(found):
		_meeting_mgr_ref = found
		if _meeting_mgr_ref.has_signal("meeting_state_changed") and not _meeting_mgr_ref.is_connected("meeting_state_changed", _on_hq_meeting_state_changed):
			_meeting_mgr_ref.connect("meeting_state_changed", _on_hq_meeting_state_changed)
		if _meeting_mgr_ref.has_signal("delegation_state_changed") and not _meeting_mgr_ref.is_connected("delegation_state_changed", _on_hq_delegation_state_changed):
			_meeting_mgr_ref.connect("delegation_state_changed", _on_hq_delegation_state_changed)
		return _meeting_mgr_ref
	return null


func _connect_family_director_signals(dir_node: Node) -> void:
	if dir_node == null or not is_instance_valid(dir_node):
		return
	if dir_node.has_signal("scene_finished") and not dir_node.is_connected("scene_finished", _on_family_director_scene_finished):
		dir_node.connect("scene_finished", _on_family_director_scene_finished)


func _get_family_director() -> Node:
	if _family_director_ref != null and is_instance_valid(_family_director_ref):
		return _family_director_ref
	var found: Node = null
	var par: Node = get_parent()
	if par != null and is_instance_valid(par):
		if par.has_method("get_family_director"):
			var fd_v: Variant = par.call("get_family_director")
			if fd_v is Node and is_instance_valid(fd_v as Node):
				found = fd_v as Node
		if found == null:
			found = par.get_node_or_null("FamilyLifeDirector")
	var tree: SceneTree = get_tree()
	if found == null and tree != null:
		found = tree.get_first_node_in_group("family_life_director")
		if found == null and tree.current_scene != null:
			var cur_sc: Node = tree.current_scene
			if cur_sc.has_method("get_family_director"):
				var fd2_v: Variant = cur_sc.call("get_family_director")
				if fd2_v is Node and is_instance_valid(fd2_v as Node):
					found = fd2_v as Node
			if found == null:
				found = cur_sc.find_child("FamilyLifeDirector", true, false)
	if found != null and is_instance_valid(found):
		_family_director_ref = found
		_connect_family_director_signals(_family_director_ref)
		return _family_director_ref
	return null


func _on_family_director_scene_finished(scene_kind: String) -> void:
	if scene_kind == "handshake" and not _pending_handshake_toast.is_empty():
		var msg: String = _pending_handshake_toast
		_pending_handshake_toast = ""
		show_toast(msg, 3.8, "heart", "family")
	elif scene_kind == "handshake":
		_pending_handshake_toast = ""


func _on_calendar_date_changed(_cal: Dictionary) -> void:
	_refresh_pill_text()


func _on_hq_meeting_state_changed(_state: Dictionary) -> void:
	# HQMeetingManager._announce() already delivers the single detailed toast via IslandCommandManager.command_announced -> MainWorld!
	if _debate_panel != null and _debate_panel.visible and _debate_pick_mode:
		if bool(_state.get("active", false)):
			var mgr: Node = _get_meeting_manager()
			if mgr != null and is_instance_valid(mgr) and mgr.has_method("start_live_debate_session"):
				var st_v: Variant = mgr.call("start_live_debate_session", str(_state.get("type", "")))
				if st_v is Dictionary and bool((st_v as Dictionary).get("active", false)):
					open_hq_debate_bar(st_v as Dictionary)
					return
		_render_hq_debate_bar()
	elif _active_modal_id == "hq_meeting_console" and _modal_panel != null and _modal_panel.visible and _meeting_step != 3:
		_render_hq_meeting_console()
	if _hq_chair_idle_convene and _btn_sit_convene != null:
		_refresh_sit_convene_button_label()


func _on_hq_delegation_state_changed(_state: Dictionary) -> void:
	# HQMeetingManager._announce() is the single toast channel for delegation arrival & reception; refresh HUD pill only.
	_refresh_pill_text()


func _on_settings_changed() -> void:
	var want_joy := GameState.show_virtual_joystick
	if _touch_controls_enabled != want_joy:
		_touch_controls_enabled = want_joy
		if not _touch_controls_enabled:
			_cancel_active_touches()
	_apply_safe_area()
	if _joystick_touch_id == -1 and not _mouse_joystick_active:
		_joystick_origin = _joystick_default_center
		_joystick_knob = _joystick_default_center
	_update_joystick_visibility()


func _init_styles() -> void:
	_style_pill = StyleBoxFlat.new()
	_style_pill.bg_color = Color(0.03, 0.10, 0.19, 0.78)
	_style_pill.border_width_left = 1
	_style_pill.border_width_top = 1
	_style_pill.border_width_right = 1
	_style_pill.border_width_bottom = 1
	_style_pill.border_color = Color(0.32, 0.82, 0.96, 0.56)
	_style_pill.corner_radius_top_left = 20
	_style_pill.corner_radius_top_right = 20
	_style_pill.corner_radius_bottom_right = 20
	_style_pill.corner_radius_bottom_left = 20
	_style_pill.content_margin_left = 16.0
	_style_pill.content_margin_top = 8.0
	_style_pill.content_margin_right = 16.0
	_style_pill.content_margin_bottom = 8.0

	_style_tablet_unread_dot_log = StyleBoxFlat.new()
	_style_tablet_unread_dot_log.bg_color = Color(0.24, 0.88, 1.0, 0.96)
	_style_tablet_unread_dot_log.set_border_width_all(1)
	_style_tablet_unread_dot_log.border_color = Color(0.92, 0.99, 1.0, 0.92)
	_style_tablet_unread_dot_log.set_corner_radius_all(6)

	_style_tablet_unread_dot_inbox = StyleBoxFlat.new()
	_style_tablet_unread_dot_inbox.bg_color = Color(1.0, 0.76, 0.22, 0.98)
	_style_tablet_unread_dot_inbox.set_border_width_all(1)
	_style_tablet_unread_dot_inbox.border_color = Color(1.0, 0.96, 0.78, 0.95)
	_style_tablet_unread_dot_inbox.set_corner_radius_all(6)

	_style_morning_bulletin = StyleBoxFlat.new()
	_style_morning_bulletin.bg_color = Color(0.03, 0.09, 0.18, 0.92)
	_style_morning_bulletin.set_border_width_all(2)
	_style_morning_bulletin.border_color = Color(0.95, 0.78, 0.30, 0.88)
	_style_morning_bulletin.set_corner_radius_all(14)
	_style_morning_bulletin.content_margin_left = 12.0
	_style_morning_bulletin.content_margin_right = 12.0
	_style_morning_bulletin.content_margin_top = 10.0
	_style_morning_bulletin.content_margin_bottom = 10.0

	_style_toast = StyleBoxFlat.new()
	_style_toast.bg_color = Color(0.03, 0.10, 0.19, 0.88)
	_style_toast.border_width_left = 1
	_style_toast.border_width_top = 1
	_style_toast.border_width_right = 1
	_style_toast.border_width_bottom = 1
	_style_toast.border_color = Color(0.36, 0.84, 0.98, 0.70)
	_style_toast.corner_radius_top_left = 16
	_style_toast.corner_radius_top_right = 16
	_style_toast.corner_radius_bottom_right = 16
	_style_toast.corner_radius_bottom_left = 16
	_style_toast.content_margin_left = 12.0
	_style_toast.content_margin_top = 6.0
	_style_toast.content_margin_right = 12.0
	_style_toast.content_margin_bottom = 6.0

	_style_toast_urgent = _style_toast.duplicate() as StyleBoxFlat
	_style_toast_urgent.bg_color = Color(0.24, 0.05, 0.06, 0.94)
	_style_toast_urgent.border_width_left = 2
	_style_toast_urgent.border_width_top = 2
	_style_toast_urgent.border_width_right = 2
	_style_toast_urgent.border_width_bottom = 2
	_style_toast_urgent.border_color = Color(1.0, 0.34, 0.28, 0.95)

	_style_badge_urgent = StyleBoxFlat.new()
	_style_badge_urgent.bg_color = Color(0.92, 0.16, 0.16, 0.98)
	_style_badge_urgent.border_width_left = 1
	_style_badge_urgent.border_width_top = 1
	_style_badge_urgent.border_width_right = 1
	_style_badge_urgent.border_width_bottom = 1
	_style_badge_urgent.border_color = Color(1.0, 0.86, 0.84, 0.95)
	_style_badge_urgent.corner_radius_top_left = 10
	_style_badge_urgent.corner_radius_top_right = 10
	_style_badge_urgent.corner_radius_bottom_right = 10
	_style_badge_urgent.corner_radius_bottom_left = 10
	_style_badge_urgent.content_margin_left = 5.0
	_style_badge_urgent.content_margin_top = 1.0
	_style_badge_urgent.content_margin_right = 5.0
	_style_badge_urgent.content_margin_bottom = 1.0

	_style_badge_routine = _style_badge_urgent.duplicate() as StyleBoxFlat
	_style_badge_routine.bg_color = Color(0.84, 0.56, 0.08, 0.98)
	_style_badge_routine.border_color = Color(1.0, 0.94, 0.66, 0.95)

	_style_dlg_reward = StyleBoxFlat.new()
	_style_dlg_reward.bg_color = Color(0.08, 0.28, 0.18, 0.95)
	_style_dlg_reward.border_width_left = 1
	_style_dlg_reward.border_width_top = 1
	_style_dlg_reward.border_width_right = 1
	_style_dlg_reward.border_width_bottom = 1
	_style_dlg_reward.border_color = Color(0.42, 0.98, 0.66, 0.92)
	_style_dlg_reward.corner_radius_top_left = 10
	_style_dlg_reward.corner_radius_top_right = 10
	_style_dlg_reward.corner_radius_bottom_right = 10
	_style_dlg_reward.corner_radius_bottom_left = 10
	_style_dlg_reward.content_margin_left = 9.0
	_style_dlg_reward.content_margin_top = 3.0
	_style_dlg_reward.content_margin_right = 9.0
	_style_dlg_reward.content_margin_bottom = 3.0

	_style_btn = StyleBoxFlat.new()
	_style_btn.bg_color = Color(0.04, 0.13, 0.24, 0.82)
	_style_btn.border_width_left = 1
	_style_btn.border_width_top = 1
	_style_btn.border_width_right = 1
	_style_btn.border_width_bottom = 1
	_style_btn.border_color = Color(0.34, 0.84, 0.98, 0.68)
	_style_btn.corner_radius_top_left = 14
	_style_btn.corner_radius_top_right = 14
	_style_btn.corner_radius_bottom_right = 14
	_style_btn.corner_radius_bottom_left = 14
	_style_btn.content_margin_left = 10.0
	_style_btn.content_margin_top = 6.0
	_style_btn.content_margin_right = 10.0
	_style_btn.content_margin_bottom = 6.0

	_style_btn_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_gold.bg_color = Color(0.16, 0.12, 0.04, 0.86)
	_style_btn_gold.border_color = Color(0.96, 0.78, 0.28, 0.88)

	_style_btn_sprint_active = _style_btn_gold.duplicate() as StyleBoxFlat
	_style_btn_sprint_active.bg_color = Color(0.28, 0.20, 0.04, 0.96)
	_style_btn_sprint_active.border_width_left = 2
	_style_btn_sprint_active.border_width_top = 2
	_style_btn_sprint_active.border_width_right = 2
	_style_btn_sprint_active.border_width_bottom = 2
	_style_btn_sprint_active.border_color = Color(1.0, 0.88, 0.34, 0.98)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.14, 0.42, 0.58, 0.95)
	_style_btn_pressed.border_color = Color(0.84, 0.98, 1.0, 0.98)

	_style_interact = _style_btn.duplicate() as StyleBoxFlat
	_style_interact.bg_color = Color(0.07, 0.26, 0.18, 0.90)
	_style_interact.border_width_left = 2
	_style_interact.border_width_top = 2
	_style_interact.border_width_right = 2
	_style_interact.border_width_bottom = 2
	_style_interact.border_color = Color(0.38, 0.96, 0.66, 0.92)
	_style_interact.content_margin_left = 16.0
	_style_interact.content_margin_right = 16.0

	_style_modal = StyleBoxFlat.new()
	_style_modal.bg_color = Color(0.03, 0.09, 0.17, 0.94)
	_style_modal.border_width_left = 2
	_style_modal.border_width_top = 2
	_style_modal.border_width_right = 2
	_style_modal.border_width_bottom = 2
	_style_modal.border_color = Color(0.94, 0.78, 0.30, 0.88)
	_style_modal.corner_radius_top_left = 16
	_style_modal.corner_radius_top_right = 16
	_style_modal.corner_radius_bottom_right = 16
	_style_modal.corner_radius_bottom_left = 16

	_style_modal_btn = _style_btn.duplicate() as StyleBoxFlat
	_style_modal_btn.corner_radius_top_left = 10
	_style_modal_btn.corner_radius_top_right = 10
	_style_modal_btn.corner_radius_bottom_right = 10
	_style_modal_btn.corner_radius_bottom_left = 10
	_style_modal_btn.content_margin_left = 14.0
	_style_modal_btn.content_margin_top = 10.0
	_style_modal_btn.content_margin_right = 14.0
	_style_modal_btn.content_margin_bottom = 10.0

	_style_modal_btn_hi = _style_modal_btn.duplicate() as StyleBoxFlat
	_style_modal_btn_hi.bg_color = Color(0.10, 0.30, 0.22, 0.92)
	_style_modal_btn_hi.border_color = Color(0.45, 0.96, 0.68, 0.95)

	_style_dlg_btn = _style_modal_btn.duplicate() as StyleBoxFlat
	_style_dlg_btn.content_margin_left = 8.0
	_style_dlg_btn.content_margin_top = 6.0
	_style_dlg_btn.content_margin_right = 8.0
	_style_dlg_btn.content_margin_bottom = 6.0

	_style_dlg_btn_hi = _style_modal_btn_hi.duplicate() as StyleBoxFlat
	_style_dlg_btn_hi.content_margin_left = 8.0
	_style_dlg_btn_hi.content_margin_top = 6.0
	_style_dlg_btn_hi.content_margin_right = 8.0
	_style_dlg_btn_hi.content_margin_bottom = 6.0

	_style_dlg_news_hi = _style_dlg_btn.duplicate() as StyleBoxFlat
	_style_dlg_news_hi.bg_color = Color(0.24, 0.17, 0.05, 0.94)
	_style_dlg_news_hi.border_color = Color(1.0, 0.84, 0.32, 0.96)

	_style_family_btn = _style_modal_btn.duplicate() as StyleBoxFlat
	_style_family_btn.bg_color = Color(0.30, 0.14, 0.20, 0.94)
	_style_family_btn.border_color = Color(1.0, 0.66, 0.54, 0.95)
	_style_family_btn.content_margin_top = 8.0
	_style_family_btn.content_margin_bottom = 8.0

	_style_wardrobe_chip = _style_modal_btn.duplicate() as StyleBoxFlat
	_style_wardrobe_chip.bg_color = Color(0.06, 0.16, 0.28, 0.92)
	_style_wardrobe_chip.border_color = Color(0.36, 0.80, 0.96, 0.68)
	_style_wardrobe_chip.set_border_width_all(1)
	_style_wardrobe_chip.set_corner_radius_all(10)
	_style_wardrobe_chip.content_margin_left = 10.0
	_style_wardrobe_chip.content_margin_top = 4.0
	_style_wardrobe_chip.content_margin_right = 10.0
	_style_wardrobe_chip.content_margin_bottom = 4.0

	_style_wardrobe_chip_active = _style_wardrobe_chip.duplicate() as StyleBoxFlat
	_style_wardrobe_chip_active.bg_color = Color(0.24, 0.17, 0.05, 0.96)
	_style_wardrobe_chip_active.border_color = Color(1.0, 0.84, 0.28, 0.98)
	_style_wardrobe_chip_active.set_border_width_all(2)

	_style_btn_exit = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_exit.bg_color = Color(0.32, 0.10, 0.12, 0.90)
	_style_btn_exit.border_color = Color(1.0, 0.56, 0.48, 0.90)


func _build_ui_tree() -> void:
	# 1. Virtual Joystick Canvas (stays cleanly active in exploration & vehicle modes!)
	_joystick_overlay = Control.new()
	_joystick_overlay.name = "JoystickOverlay"
	_joystick_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_joystick_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_overlay.draw.connect(_draw_virtual_joystick)
	add_child(_joystick_overlay)

	# 2. Safe-Area Root
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 3. Minimalist Exploration Layer (>90% unobstructed 3D screen!)
	_explore_layer = Control.new()
	_explore_layer.name = "ExploreLayer"
	_explore_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_explore_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_explore_layer)

	# Top-Left SINGLE Sleek Pill: Time + Vector Weather + Location + Stamina/Prestige/Morale + GPS
	var top_pill := PanelContainer.new()
	top_pill.name = "TopStatusPill"
	top_pill.add_theme_stylebox_override("panel", _style_pill)
	top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_pill.position = Vector2(0.0, 0.0)
	_explore_layer.add_child(top_pill)
	_top_status_pill = top_pill

	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 6)
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_pill.add_child(pill_row)
	_pill_row = pill_row

	_lbl_pill_time = Label.new()
	_lbl_pill_time.add_theme_font_size_override("font_size", 14)
	_lbl_pill_time.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_lbl_pill_time.text = "06:45 · T2 · 04/05"
	_lbl_pill_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(_lbl_pill_time)

	_ico_pill_weather = UIIcons.make_icon_rect("sun", 16, Color(1.0, 0.88, 0.42))
	pill_row.add_child(_ico_pill_weather)

	_lbl_pill = Label.new()
	_lbl_pill.name = "LblStatusPill"
	_lbl_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_pill.clip_text = true
	_lbl_pill.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_pill.add_theme_font_size_override("font_size", 14)
	_lbl_pill.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_lbl_pill.text = "· Đảo Trường Sa Lớn ·"
	_lbl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(_lbl_pill)

	pill_row.add_child(UIIcons.make_icon_rect("bolt", 14, Color(0.38, 0.92, 1.0)))
	_lbl_pill_stam = Label.new()
	_lbl_pill_stam.add_theme_font_size_override("font_size", 13)
	_lbl_pill_stam.add_theme_color_override("font_color", Color(0.86, 0.98, 1.0))
	_lbl_pill_stam.text = "95%"
	_lbl_pill_stam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(_lbl_pill_stam)

	pill_row.add_child(UIIcons.make_icon_rect("star", 14, Color(1.0, 0.86, 0.32)))
	_lbl_pill_prest = Label.new()
	_lbl_pill_prest.add_theme_font_size_override("font_size", 13)
	_lbl_pill_prest.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	_lbl_pill_prest.text = "85"
	_lbl_pill_prest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(_lbl_pill_prest)

	pill_row.add_child(UIIcons.make_icon_rect("heart", 14, Color(1.0, 0.48, 0.48)))
	_lbl_pill_morale = Label.new()
	_lbl_pill_morale.add_theme_font_size_override("font_size", 13)
	_lbl_pill_morale.add_theme_color_override("font_color", Color(1.0, 0.84, 0.84))
	_lbl_pill_morale.text = "80"
	_lbl_pill_morale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(_lbl_pill_morale)

	_pill_gps_box = HBoxContainer.new()
	_pill_gps_box.name = "PillGPSBox"
	_pill_gps_box.add_theme_constant_override("separation", 4)
	_pill_gps_box.visible = false
	_pill_gps_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_pill_gps_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pill_gps_box.gui_input.connect(_on_pill_gps_gui_input)
	pill_row.add_child(_pill_gps_box)

	_pill_swim_box = HBoxContainer.new()
	_pill_swim_box.name = "SwimBadgeBox"
	_pill_swim_box.add_theme_constant_override("separation", 4)
	_pill_swim_box.visible = false
	_pill_swim_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(_pill_swim_box)

	var swim_dot := Label.new()
	swim_dot.text = "·"
	swim_dot.add_theme_font_size_override("font_size", 13)
	swim_dot.add_theme_color_override("font_color", Color(0.38, 0.96, 1.0))
	swim_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_swim_box.add_child(swim_dot)
	_pill_swim_box.add_child(UIIcons.make_icon_rect("swim", 15, Color(0.38, 0.96, 1.0)))
	var swim_lbl := Label.new()
	swim_lbl.text = "Đang bơi"
	swim_lbl.add_theme_font_size_override("font_size", 13)
	swim_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 1.0))
	swim_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_swim_box.add_child(swim_lbl)

	var gps_dot := Label.new()
	gps_dot.text = "·"
	gps_dot.add_theme_font_size_override("font_size", 13)
	gps_dot.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	gps_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_gps_box.add_child(gps_dot)

	_ico_pill_gps = UIIcons.make_icon_rect("gps", 14, Color(1.0, 0.86, 0.34))
	_ico_pill_gps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_gps_box.add_child(_ico_pill_gps)

	_lbl_pill_gps = Label.new()
	_lbl_pill_gps.add_theme_font_size_override("font_size", 13)
	_lbl_pill_gps.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_lbl_pill_gps.text = "GPS: 0m"
	_lbl_pill_gps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_gps_box.add_child(_lbl_pill_gps)

	# V6.0.2 Wave 2/3: Compact Kilo 636 Submarine Interior Live Status Bar + 1-Tap "Lái Ngoài Tàu" (Top-Left below TopStatusPill)
	_sub_interior_bar = PanelContainer.new()
	_sub_interior_bar.name = "SubmarineInteriorStatusBar"
	_sub_interior_bar.visible = false
	_sub_interior_bar.add_theme_stylebox_override("panel", _style_pill)
	_sub_interior_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_sub_interior_bar.anchor_left = 0.0
	_sub_interior_bar.anchor_top = 0.0
	_sub_interior_bar.anchor_right = 0.0
	_sub_interior_bar.anchor_bottom = 0.0
	_sub_interior_bar.offset_left = 0.0
	_sub_interior_bar.offset_top = 48.0
	_explore_layer.add_child(_sub_interior_bar)

	var sub_bar_row := HBoxContainer.new()
	sub_bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_bar_row.add_theme_constant_override("separation", 8)
	sub_bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_interior_bar.add_child(sub_bar_row)

	sub_bar_row.add_child(UIIcons.make_icon_rect("submarine", 18, Color(0.32, 0.96, 0.84)))

	_lbl_sub_int_status = Label.new()
	_lbl_sub_int_status.name = "LblSubInteriorStatus"
	_lbl_sub_int_status.add_theme_font_size_override("font_size", 14)
	_lbl_sub_int_status.add_theme_color_override("font_color", Color(0.88, 0.98, 1.0))
	_lbl_sub_int_status.text = "Kilo 636 · 0.0 km/h · -0m · HDG 270°"
	_lbl_sub_int_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_bar_row.add_child(_lbl_sub_int_status)

	_btn_sub_ext_pilot = _make_btn("Lái Ngoài Tàu", Vector2(152, 48), _style_btn_gold, Color(1.0, 0.95, 0.64), "submarine", Color(1.0, 0.90, 0.44))
	_btn_sub_ext_pilot.name = "BtnReturnKiloExterior"
	_btn_sub_ext_pilot.pressed.connect(func() -> void: return_to_kilo_exterior_pressed.emit())
	sub_bar_row.add_child(_btn_sub_ext_pilot)

	# Top-Right Ergonomic 5-Button Bar (54x50 pt) + Rotating Circular Minimap (148x148) below it
	var tr_vbox := VBoxContainer.new()
	tr_vbox.name = "TopRightCluster"
	tr_vbox.anchor_left = 1.0
	tr_vbox.anchor_right = 1.0
	tr_vbox.offset_left = -368.0
	tr_vbox.offset_right = 0.0
	tr_vbox.offset_top = 0.0
	tr_vbox.offset_bottom = 218.0
	tr_vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	tr_vbox.add_theme_constant_override("separation", 8)
	tr_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_explore_layer.add_child(tr_vbox)
	_tr_vbox = tr_vbox

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 6)
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vbox.add_child(btn_row)

	_btn_tablet = _make_btn("Tablet", Vector2(108, 50), _style_btn_gold, Color(1.0, 0.92, 0.56), "tablet", Color(1.0, 0.88, 0.42))
	_btn_tablet.pressed.connect(_on_tablet_button_pressed)
	btn_row.add_child(_btn_tablet)

	# Crisp numeric approval queue notification badge on top-right corner of Tablet button (0 click interference!)
	_tablet_badge_panel = PanelContainer.new()
	_tablet_badge_panel.name = "TabletApprovalBadge"
	_tablet_badge_panel.visible = false
	_tablet_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tablet_badge_panel.anchor_left = 1.0
	_tablet_badge_panel.anchor_right = 1.0
	_tablet_badge_panel.anchor_top = 0.0
	_tablet_badge_panel.anchor_bottom = 0.0
	_tablet_badge_panel.offset_left = -22.0
	_tablet_badge_panel.offset_right = 2.0
	_tablet_badge_panel.offset_top = -4.0
	_tablet_badge_panel.offset_bottom = 16.0
	_tablet_badge_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tablet_badge_panel.add_theme_stylebox_override("panel", _style_badge_routine)
	_btn_tablet.add_child(_tablet_badge_panel)

	_lbl_tablet_badge = Label.new()
	_lbl_tablet_badge.name = "LblTabletBadgeCount"
	_lbl_tablet_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_tablet_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_tablet_badge.add_theme_font_size_override("font_size", 11)
	_lbl_tablet_badge.add_theme_color_override("font_color", Color(1.0, 0.99, 0.96))
	_lbl_tablet_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_tablet_badge.text = "0"
	_tablet_badge_panel.add_child(_lbl_tablet_badge)

	# Subtle unread quiet-log / inbox dot on top-left corner of Tablet button (0 click interference!)
	_tablet_unread_dot = PanelContainer.new()
	_tablet_unread_dot.name = "TabletQuietUnreadDot"
	_tablet_unread_dot.visible = false
	_tablet_unread_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tablet_unread_dot.anchor_left = 0.0
	_tablet_unread_dot.anchor_right = 0.0
	_tablet_unread_dot.anchor_top = 0.0
	_tablet_unread_dot.anchor_bottom = 0.0
	_tablet_unread_dot.offset_left = -3.0
	_tablet_unread_dot.offset_top = -3.0
	_tablet_unread_dot.offset_right = 9.0
	_tablet_unread_dot.offset_bottom = 9.0
	_tablet_unread_dot.add_theme_stylebox_override("panel", _style_tablet_unread_dot_log)
	_btn_tablet.add_child(_tablet_unread_dot)

	_btn_flycam = _make_btn("", Vector2(54, 50), _style_btn, Color(0.94, 0.98, 1.0), "drone", Color(0.46, 0.98, 0.88))
	_btn_flycam.name = "BtnFlycam"
	_btn_flycam.tooltip_text = "Triển khai Flycam Cá Nhân"
	_btn_flycam.pressed.connect(func() -> void: flycam_requested.emit())
	btn_row.add_child(_btn_flycam)

	_btn_photo = _make_btn("", Vector2(54, 50), _style_btn, Color(0.94, 0.98, 1.0), "camera", Color.WHITE)
	_btn_photo.pressed.connect(open_photo_mode)
	btn_row.add_child(_btn_photo)

	_btn_view = _make_btn("", Vector2(54, 50), _style_btn, Color(0.94, 0.98, 1.0), "eye", Color(0.62, 0.94, 1.0))
	_btn_view.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	btn_row.add_child(_btn_view)

	_btn_settings = _make_btn("", Vector2(54, 50), _style_btn, Color(0.94, 0.98, 1.0), "settings", Color.WHITE)
	_btn_settings.pressed.connect(func() -> void: tablet_requested.emit(6))
	btn_row.add_child(_btn_settings)

	# Rotating Circular Minimap right-aligned underneath the top buttons + Binoculars immediately to its LEFT
	var map_align := HBoxContainer.new()
	map_align.name = "MinimapAndBinocularsRow"
	map_align.alignment = BoxContainer.ALIGNMENT_END
	map_align.add_theme_constant_override("separation", 8)
	map_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vbox.add_child(map_align)
	_map_align_row = map_align

	_btn_binoculars = _make_btn("", Vector2(54, 50), _style_btn, Color(0.94, 0.98, 1.0), "binoculars", Color(0.46, 0.94, 1.0))
	_btn_binoculars.name = "BtnBinoculars"
	_btn_binoculars.tooltip_text = "Ống Nhòm Quân Sự [B]"
	_btn_binoculars.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_btn_binoculars.pressed.connect(_on_binoculars_pressed)
	map_align.add_child(_btn_binoculars)

	_minimap = RotatingMinimapControl.new()
	_minimap.name = "RotatingMinimap"
	_minimap.custom_minimum_size = Vector2(148.0, 148.0)
	_minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	_minimap.minimap_tapped.connect(func() -> void: tablet_requested.emit(0))
	map_align.add_child(_minimap)

	# Bottom-Right Contextual [G] Chauffeur + [E] Interact Row (strictly below Minimap & above bottom actions!)
	var interact_row := HBoxContainer.new()
	interact_row.name = "BottomRightInteractRow"
	interact_row.anchor_left = 1.0
	interact_row.anchor_top = 1.0
	interact_row.anchor_right = 1.0
	interact_row.anchor_bottom = 1.0
	interact_row.offset_left = -580.0
	interact_row.offset_top = -138.0
	interact_row.offset_right = -4.0
	interact_row.offset_bottom = -80.0
	interact_row.alignment = BoxContainer.ALIGNMENT_END
	interact_row.add_theme_constant_override("separation", 8)
	interact_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_explore_layer.add_child(interact_row)
	_interact_row = interact_row

	_btn_chauffeur_board = _make_btn("[G] Ngồi Ghế Phụ", Vector2(196, 54), _style_btn_gold, Color(1.0, 0.95, 0.66), "hq", Color(1.0, 0.90, 0.46))
	_btn_chauffeur_board.name = "BtnChauffeurBoard"
	_btn_chauffeur_board.visible = false
	_btn_chauffeur_board.pressed.connect(func() -> void: chauffeur_board_pressed.emit())
	interact_row.add_child(_btn_chauffeur_board)

	_btn_interact = _make_btn("[E] Tương tác", Vector2(196, 54), _style_interact, Color(0.95, 1.0, 0.96), "door", Color(0.75, 1.0, 0.86))
	_btn_interact.name = "BtnInteract"
	_btn_interact.visible = false
	_btn_interact.pressed.connect(func() -> void: interact_pressed.emit())
	interact_row.add_child(_btn_interact)

	_br_actions_row = HBoxContainer.new()
	_br_actions_row.name = "BottomRightActions"
	_br_actions_row.anchor_left = 1.0
	_br_actions_row.anchor_top = 1.0
	_br_actions_row.anchor_right = 1.0
	_br_actions_row.anchor_bottom = 1.0
	_br_actions_row.offset_left = -346.0
	_br_actions_row.offset_top = -70.0
	_br_actions_row.offset_right = -4.0
	_br_actions_row.offset_bottom = -6.0
	_br_actions_row.alignment = BoxContainer.ALIGNMENT_END
	_br_actions_row.add_theme_constant_override("separation", 10)
	_br_actions_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_br_actions_row)

	_btn_call_jeep = _make_btn("Gọi Xe", Vector2(118, 52), _style_btn_gold, Color(1.0, 0.94, 0.62), "phone", Color(1.0, 0.88, 0.42))
	_btn_call_jeep.name = "BtnCallJeep"
	_btn_call_jeep.visible = false
	_btn_call_jeep.pressed.connect(func() -> void: call_jeep_pressed.emit())
	_br_actions_row.add_child(_btn_call_jeep)

	_btn_salute = _make_btn("", Vector2(56, 56), _style_btn_gold, Color(1.0, 0.92, 0.56), "hq", Color(1.0, 0.88, 0.42))
	_btn_salute.pressed.connect(func() -> void: salute_pressed.emit())
	_br_actions_row.add_child(_btn_salute)

	_btn_sprint = _make_btn("", Vector2(56, 56), _style_btn, Color(0.94, 0.98, 1.0), "sprint", Color(0.56, 0.96, 1.0))
	_btn_sprint.name = "BtnSprint"
	_btn_sprint.tooltip_text = "Giữ Chạy Nhanh [Shift]"
	_btn_sprint.button_down.connect(_on_sprint_button_down)
	_btn_sprint.button_up.connect(_on_sprint_button_up)
	_btn_sprint.visibility_changed.connect(_on_sprint_visibility_changed)
	_br_actions_row.add_child(_btn_sprint)

	_btn_jump = _make_btn("", Vector2(62, 62), _style_btn, Color(0.94, 0.98, 1.0), "arrow_up", Color.WHITE)
	_btn_jump.button_down.connect(func() -> void: jump_pressed.emit())
	_br_actions_row.add_child(_btn_jump)

	# Top-Center Compact Auto-Sizing Toast Bar on dedicated layer = 50 (ABOVE CommanderTablet layer = 30, 0px overlap!)
	_toast_layer = CanvasLayer.new()
	_toast_layer.name = "ToastLayer"
	_toast_layer.layer = 50
	add_child(_toast_layer)

	_photo_flash_rect = ColorRect.new()
	_photo_flash_rect.name = "PhotoFlashOverlay"
	_photo_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_photo_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_flash_rect.visible = false
	_toast_layer.add_child(_photo_flash_rect)

	_bunk_sleep_fade_rect = ColorRect.new()
	_bunk_sleep_fade_rect.name = "BunkSleepFadeOverlay"
	_bunk_sleep_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bunk_sleep_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_bunk_sleep_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bunk_sleep_fade_rect.visible = false
	_toast_layer.add_child(_bunk_sleep_fade_rect)

	_toast_safe_root = Control.new()
	_toast_safe_root.name = "ToastSafeRoot"
	_toast_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(_toast_safe_root)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.name = "SubtitleBar"
	_subtitle_panel.visible = false
	_subtitle_panel.anchor_left = 0.5
	_subtitle_panel.anchor_top = 0.0
	_subtitle_panel.anchor_right = 0.5
	_subtitle_panel.anchor_bottom = 0.0
	_subtitle_panel.offset_left = -280.0
	_subtitle_panel.offset_top = 64.0
	_subtitle_panel.offset_right = 280.0
	_subtitle_panel.offset_bottom = 64.0
	_subtitle_panel.grow_vertical = Control.GROW_DIRECTION_END
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.add_theme_stylebox_override("panel", _style_toast)
	_toast_safe_root.add_child(_subtitle_panel)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 7)
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.add_child(sub_row)

	_ico_subtitle = UIIcons.make_icon_rect("radio", 16, Color(1.0, 0.88, 0.42))
	_ico_subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ico_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(_ico_subtitle)

	_lbl_subtitle = Label.new()
	_lbl_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lbl_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_subtitle.max_lines_visible = 2
	_lbl_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_subtitle.add_theme_font_size_override("font_size", 13)
	_lbl_subtitle.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_lbl_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(_lbl_subtitle)

	_build_sit_chill_overlay()
	_build_chauffeur_overlay()
	_build_camera_photo_overlay()
	_build_interior_modals()
	_build_npc_dialogue_panel()
	_build_pet_dog_panel()
	_build_hq_debate_bar()
	_build_morning_bulletin_card()


func _build_sit_chill_overlay() -> void:
	_sit_chill_layer = Control.new()
	_sit_chill_layer.name = "SitChillLayer"
	_sit_chill_layer.visible = false
	_sit_chill_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sit_chill_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_sit_chill_layer)

	_sit_chill_panel = PanelContainer.new()
	_sit_chill_panel.name = "SitChillBottomBar"
	_sit_chill_panel.anchor_left = 0.5
	_sit_chill_panel.anchor_top = 1.0
	_sit_chill_panel.anchor_right = 0.5
	_sit_chill_panel.anchor_bottom = 1.0
	_sit_chill_panel.offset_left = -340.0
	_sit_chill_panel.offset_top = -72.0
	_sit_chill_panel.offset_right = 340.0
	_sit_chill_panel.offset_bottom = -8.0
	_sit_chill_panel.add_theme_stylebox_override("panel", _style_pill)
	_sit_chill_layer.add_child(_sit_chill_panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_sit_chill_panel.add_child(row)

	row.add_child(UIIcons.make_icon_rect("sit", 18, Color(0.45, 0.92, 1.0)))

	_lbl_sit_status = Label.new()
	_lbl_sit_status.name = "LblSitChillStatus"
	_lbl_sit_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_sit_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_sit_status.clip_text = true
	_lbl_sit_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_sit_status.add_theme_font_size_override("font_size", 14)
	_lbl_sit_status.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_lbl_sit_status.text = _sit_status_base
	row.add_child(_lbl_sit_status)

	_btn_sit_convene = _make_btn("Triệu tập Họp ngay", Vector2(158, 48), _style_btn_gold, Color(1.0, 0.96, 0.72), "hq", Color(1.0, 0.88, 0.38))
	_btn_sit_convene.name = "BtnSitChillConveneMeeting"
	_btn_sit_convene.visible = false
	_btn_sit_convene.clip_text = true
	_btn_sit_convene.pressed.connect(_on_sit_convene_pressed)
	row.add_child(_btn_sit_convene)

	_btn_sit_photo = _make_btn("", Vector2(52, 48), _style_btn, Color(0.94, 0.98, 1.0), "photo", Color.WHITE)
	_btn_sit_photo.name = "BtnSitChillPhoto"
	_btn_sit_photo.pressed.connect(func() -> void: sit_chill_photo_pressed.emit())
	row.add_child(_btn_sit_photo)

	_btn_sit_stand = _make_btn("Đứng Dậy (E / Space)", Vector2(188, 48), _style_btn_gold, Color(1.0, 0.94, 0.62), "walk", Color(1.0, 0.90, 0.45))
	_btn_sit_stand.name = "BtnSitChillStand"
	_btn_sit_stand.pressed.connect(func() -> void: sit_chill_stand_pressed.emit())
	row.add_child(_btn_sit_stand)


func _build_chauffeur_overlay() -> void:
	_chauffeur_layer = Control.new()
	_chauffeur_layer.name = "ChauffeurLayer"
	_chauffeur_layer.visible = false
	_chauffeur_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chauffeur_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_chauffeur_layer)

	# Top-Left Compact Chauffeur Telemetry Pill (clamped dynamically in _apply_safe_area so it never overlaps top-right)
	_chauffeur_top_pill = PanelContainer.new()
	_chauffeur_top_pill.name = "ChauffeurStatusPill"
	_chauffeur_top_pill.add_theme_stylebox_override("panel", _style_pill)
	_chauffeur_top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chauffeur_top_pill.anchor_left = 0.0
	_chauffeur_top_pill.anchor_top = 0.0
	_chauffeur_top_pill.anchor_right = 0.0
	_chauffeur_top_pill.anchor_bottom = 0.0
	_chauffeur_top_pill.offset_left = 0.0
	_chauffeur_top_pill.offset_top = 0.0
	_chauffeur_top_pill.offset_right = 460.0
	_chauffeur_top_pill.offset_bottom = 44.0
	_chauffeur_layer.add_child(_chauffeur_top_pill)

	var ch_hb := HBoxContainer.new()
	ch_hb.add_theme_constant_override("separation", 7)
	ch_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chauffeur_top_pill.add_child(ch_hb)
	_ico_chauffeur = UIIcons.make_icon_rect("jeep", 17, Color(0.76, 0.96, 0.42))
	ch_hb.add_child(_ico_chauffeur)

	_lbl_chauffeur_status = Label.new()
	_lbl_chauffeur_status.name = "LblChauffeurStatus"
	_lbl_chauffeur_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_chauffeur_status.clip_text = true
	_lbl_chauffeur_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_chauffeur_status.add_theme_font_size_override("font_size", 14)
	_lbl_chauffeur_status.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_lbl_chauffeur_status.text = "Ghế Phụ UAZ-469 · Công vụ Hùng chờ lệnh điểm đến"
	ch_hb.add_child(_lbl_chauffeur_status)

	# Top-Right Compact Controls (Camera View, GPS Map, Exit Vehicle)
	_chauffeur_top_right = HBoxContainer.new()
	_chauffeur_top_right.name = "ChauffeurTopRight"
	_chauffeur_top_right.anchor_left = 1.0
	_chauffeur_top_right.anchor_right = 1.0
	_chauffeur_top_right.offset_left = -332.0
	_chauffeur_top_right.offset_top = 0.0
	_chauffeur_top_right.offset_right = 0.0
	_chauffeur_top_right.offset_bottom = 50.0
	_chauffeur_top_right.alignment = BoxContainer.ALIGNMENT_END
	_chauffeur_top_right.add_theme_constant_override("separation", 6)
	_chauffeur_top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chauffeur_layer.add_child(_chauffeur_top_right)

	_btn_chauf_hoist = _make_btn("Cẩu Lên Tàu", Vector2(126, 48), _style_btn_gold, Color(1.0, 0.95, 0.64), "csb", Color(1.0, 0.90, 0.42))
	_btn_chauf_hoist.name = "BtnChauffeurHoist"
	_btn_chauf_hoist.clip_text = true
	_btn_chauf_hoist.visible = false
	_btn_chauf_hoist.pressed.connect(func() -> void: chauffeur_hoist_pressed.emit())
	_chauffeur_top_right.add_child(_btn_chauf_hoist)

	_btn_chauf_cam = _make_btn("Góc Nhìn", Vector2(108, 48), _style_btn, Color(0.94, 0.98, 1.0), "eye", Color.WHITE)
	_btn_chauf_cam.name = "BtnChauffeurCam"
	_btn_chauf_cam.clip_text = true
	_btn_chauf_cam.pressed.connect(func() -> void: chauffeur_camera_toggle_pressed.emit())
	_chauffeur_top_right.add_child(_btn_chauf_cam)

	_btn_chauf_map = _make_btn("GPS", Vector2(80, 48), _style_btn, Color(0.94, 0.98, 1.0), "map", Color(0.45, 0.92, 1.0))
	_btn_chauf_map.name = "BtnChauffeurMap"
	_btn_chauf_map.clip_text = true
	_btn_chauf_map.pressed.connect(func() -> void: tablet_requested.emit(0))
	_chauffeur_top_right.add_child(_btn_chauf_map)

	_btn_chauf_exit = _make_btn("Xuống Xe", Vector2(110, 48), _style_btn_exit, Color(1.0, 0.94, 0.92), "exit", Color(1.0, 0.80, 0.76))
	_btn_chauf_exit.name = "BtnChauffeurExit"
	_btn_chauf_exit.clip_text = true
	_btn_chauf_exit.pressed.connect(func() -> void: chauffeur_exit_pressed.emit())
	_chauffeur_top_right.add_child(_btn_chauf_exit)

	# Bottom-Center 8-Destination Quick Picker Bar (compact -> zero overlap on 16:9 & 19.5:9!)
	_chauffeur_dest_bar = PanelContainer.new()
	_chauffeur_dest_bar.name = "ChauffeurDestBar"
	_chauffeur_dest_bar.anchor_left = 0.5
	_chauffeur_dest_bar.anchor_top = 1.0
	_chauffeur_dest_bar.anchor_right = 0.5
	_chauffeur_dest_bar.anchor_bottom = 1.0
	_chauffeur_dest_bar.offset_left = -420.0
	_chauffeur_dest_bar.offset_top = -68.0
	_chauffeur_dest_bar.offset_right = 420.0
	_chauffeur_dest_bar.offset_bottom = -6.0
	_chauffeur_dest_bar.add_theme_stylebox_override("panel", _style_pill)
	_chauffeur_layer.add_child(_chauffeur_dest_bar)

	_chauffeur_dest_grid = GridContainer.new()
	_chauffeur_dest_grid.name = "ChauffeurDestGrid"
	_chauffeur_dest_grid.columns = 8
	_chauffeur_dest_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chauffeur_dest_grid.add_theme_constant_override("h_separation", 4)
	_chauffeur_dest_grid.add_theme_constant_override("v_separation", 4)
	_chauffeur_dest_bar.add_child(_chauffeur_dest_grid)

	set_chauffeur_profile(DEFAULT_CHAUFFEUR_DEST_DEFS, "Xuống Xe", "Ghế Phụ UAZ-469 · Công vụ Hùng chờ lệnh điểm đến")


func _build_camera_photo_overlay() -> void:
	_photo_overlay = Control.new()
	_photo_overlay.name = "CameraPhotoOverlay"
	_photo_overlay.visible = false
	_photo_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_photo_overlay)

	var wonder_pill := PanelContainer.new()
	wonder_pill.name = "PhotoWonderPill"
	wonder_pill.anchor_left = 0.5
	wonder_pill.anchor_right = 0.5
	wonder_pill.offset_left = -255.0
	wonder_pill.offset_top = 8.0
	wonder_pill.offset_right = 255.0
	wonder_pill.offset_bottom = 48.0
	wonder_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wonder_pill.add_theme_stylebox_override("panel", _style_pill)
	_photo_overlay.add_child(wonder_pill)
	_photo_wonder_pill = wonder_pill

	var wp_row := HBoxContainer.new()
	wp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wp_row.add_theme_constant_override("separation", 7)
	wp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wonder_pill.add_child(wp_row)

	_ico_photo_wonder = UIIcons.make_icon_rect("camera", 17, Color(1.0, 0.92, 0.44))
	_ico_photo_wonder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wp_row.add_child(_ico_photo_wonder)

	_lbl_photo_wonder = Label.new()
	_lbl_photo_wonder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_photo_wonder.clip_text = true
	_lbl_photo_wonder.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_photo_wonder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_photo_wonder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_photo_wonder.add_theme_font_size_override("font_size", 14)
	_lbl_photo_wonder.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	_lbl_photo_wonder.text = "CHẾ ĐỘ MÁY ẢNH · Thủ Trưởng · Đại tá Quốc Thông & 7 Kỳ Quan"
	wp_row.add_child(_lbl_photo_wonder)

	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_top = 1.0
	bar.anchor_right = 0.5
	bar.anchor_bottom = 1.0
	bar.offset_left = -165.0
	bar.offset_top = -68.0
	bar.offset_right = 165.0
	bar.offset_bottom = -10.0
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 14)
	_photo_overlay.add_child(bar)

	_btn_shutter = _make_btn("CHỤP ẢNH", Vector2(165, 52), _style_btn_gold, Color(1.0, 0.95, 0.62), "photo", Color(1.0, 0.92, 0.45))
	_btn_shutter.pressed.connect(func() -> void: photo_capture_requested.emit())
	bar.add_child(_btn_shutter)

	_btn_photo_close = _make_btn("Đóng", Vector2(110, 52), _style_btn, Color(0.94, 0.98, 1.0), "close", Color.WHITE)
	_btn_photo_close.pressed.connect(close_photo_mode)
	bar.add_child(_btn_photo_close)


func _build_interior_modals() -> void:
	_modal_dimmer = ColorRect.new()
	_modal_dimmer.name = "ModalDimmer"
	_modal_dimmer.visible = false
	_modal_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_dimmer.color = Color(0.01, 0.04, 0.08, 0.56)
	_modal_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_dimmer)

	_modal_safe_root = Control.new()
	_modal_safe_root.name = "ModalSafeRoot"
	_modal_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_safe_root)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "ModalPanel"
	_modal_panel.visible = false
	_modal_panel.anchor_left = 0.5
	_modal_panel.anchor_top = 0.5
	_modal_panel.anchor_right = 0.5
	_modal_panel.anchor_bottom = 0.5
	_modal_panel.offset_left = -280.0
	_modal_panel.offset_top = -205.0
	_modal_panel.offset_right = 280.0
	_modal_panel.offset_bottom = 205.0
	_modal_panel.add_theme_stylebox_override("panel", _style_modal)
	_modal_safe_root.add_child(_modal_panel)

	var marg := MarginContainer.new()
	marg.add_theme_constant_override("margin_left", 16)
	marg.add_theme_constant_override("margin_top", 14)
	marg.add_theme_constant_override("margin_right", 16)
	marg.add_theme_constant_override("margin_bottom", 14)
	_modal_panel.add_child(marg)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	marg.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	_lbl_modal_title = Label.new()
	_lbl_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_modal_title.add_theme_font_size_override("font_size", 16)
	_lbl_modal_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.36))
	hdr.add_child(_lbl_modal_title)

	_btn_modal_close = _make_btn("Đóng", Vector2(98, 48), _style_btn, Color(0.94, 0.98, 1.0), "close", Color.WHITE)
	_btn_modal_close.pressed.connect(close_modal)
	hdr.add_child(_btn_modal_close)

	_lbl_modal_subtitle = Label.new()
	_lbl_modal_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_modal_subtitle.add_theme_font_size_override("font_size", 13)
	_lbl_modal_subtitle.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
	vb.add_child(_lbl_modal_subtitle)

	var scroll := ScrollContainer.new()
	scroll.scroll_deadzone = 18
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_modal_scroll = scroll

	_modal_body_vbox = VBoxContainer.new()
	_modal_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_body_vbox)
	TouchScrollGuard.install(scroll)


func _build_npc_dialogue_panel() -> void:
	# Sleek compact bottom-screen NPC Dialogue Box inside Safe-Area (>75% viewport stays clear to see NPC face!)
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.name = "NPCDialoguePanel"
	_dialogue_panel.visible = false
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = -350.0
	_dialogue_panel.offset_top = -196.0
	_dialogue_panel.offset_right = 350.0
	_dialogue_panel.offset_bottom = -10.0
	_dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue_panel.add_theme_stylebox_override("panel", _style_modal)
	_safe_root.add_child(_dialogue_panel)

	var marg := MarginContainer.new()
	marg.add_theme_constant_override("margin_left", 16)
	marg.add_theme_constant_override("margin_top", 12)
	marg.add_theme_constant_override("margin_right", 16)
	marg.add_theme_constant_override("margin_bottom", 12)
	_dialogue_panel.add_child(marg)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	marg.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	_lbl_dlg_name = Label.new()
	_lbl_dlg_name.add_theme_font_size_override("font_size", 16)
	_lbl_dlg_name.add_theme_color_override("font_color", Color(0.99, 0.86, 0.36))
	hdr.add_child(_lbl_dlg_name)

	_lbl_dlg_role = Label.new()
	_lbl_dlg_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dlg_role.clip_text = true
	_lbl_dlg_role.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_dlg_role.add_theme_font_size_override("font_size", 13)
	_lbl_dlg_role.add_theme_color_override("font_color", Color(0.62, 0.88, 0.98))
	hdr.add_child(_lbl_dlg_role)

	_dlg_reward_badge = PanelContainer.new()
	_dlg_reward_badge.name = "NPCRewardBadge"
	_dlg_reward_badge.visible = false
	_dlg_reward_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_reward_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dlg_reward_badge.add_theme_stylebox_override("panel", _style_dlg_reward)
	hdr.add_child(_dlg_reward_badge)

	var rwd_hb := HBoxContainer.new()
	rwd_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	rwd_hb.add_theme_constant_override("separation", 5)
	rwd_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_reward_badge.add_child(rwd_hb)

	_ico_dlg_reward = UIIcons.make_icon_rect("heart", 13, Color(0.56, 1.0, 0.76))
	_ico_dlg_reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rwd_hb.add_child(_ico_dlg_reward)

	_lbl_dlg_reward = Label.new()
	_lbl_dlg_reward.name = "LblNPCRewardBadge"
	_lbl_dlg_reward.add_theme_font_size_override("font_size", 12)
	_lbl_dlg_reward.add_theme_color_override("font_color", Color(0.76, 1.0, 0.84))
	_lbl_dlg_reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_dlg_reward.text = "+2 Uy tín · +3 Tinh thần"
	rwd_hb.add_child(_lbl_dlg_reward)

	_btn_dlg_close = _make_btn("Đóng", Vector2(98, 48), _style_btn, Color(0.94, 0.98, 1.0), "close", Color.WHITE)
	_btn_dlg_close.pressed.connect(close_npc_dialogue)
	hdr.add_child(_btn_dlg_close)

	# V13.0.0 Subtle NPC Mind / Mood / Trait / Rapport / Intent Line (hidden for non-IslandNPCs)
	_lbl_dlg_mind_status = Label.new()
	_lbl_dlg_mind_status.name = "LblNPCMindStatus"
	_lbl_dlg_mind_status.visible = false
	_lbl_dlg_mind_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_dlg_mind_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dlg_mind_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dlg_mind_status.add_theme_font_size_override("font_size", 11)
	_lbl_dlg_mind_status.add_theme_color_override("font_color", Color(0.68, 0.90, 0.96))
	vb.add_child(_lbl_dlg_mind_status)

	_dlg_scroll = ScrollContainer.new()
	_dlg_scroll.name = "NPCDialogueScroll"
	_dlg_scroll.scroll_deadzone = 18
	_dlg_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_dlg_scroll)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 7)
	_dlg_scroll.add_child(body_vb)

	_lbl_dlg_speech = Label.new()
	_lbl_dlg_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dlg_speech.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lbl_dlg_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dlg_speech.add_theme_font_size_override("font_size", 14)
	_lbl_dlg_speech.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	body_vb.add_child(_lbl_dlg_speech)

	_dlg_btn_row = HBoxContainer.new()
	_dlg_btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_btn_row.add_theme_constant_override("separation", 8)
	body_vb.add_child(_dlg_btn_row)

	_btn_dlg_encourage = _make_btn("Động viên (+Uy tín)", Vector2(0, 48), _style_dlg_btn_hi, Color(0.94, 1.0, 0.95), "chat", Color(0.70, 1.0, 0.84))
	_btn_dlg_encourage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_dlg_encourage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_dlg_encourage.add_theme_font_size_override("font_size", 12)
	if UIIcons != null:
		UIIcons.apply_button_icon(_btn_dlg_encourage, "chat", 16, Color(0.70, 1.0, 0.84))
	_btn_dlg_encourage.pressed.connect(_on_dlg_encourage_pressed)
	_dlg_btn_row.add_child(_btn_dlg_encourage)

	_btn_dlg_news = _make_btn("Hỏi tin tức đảo", Vector2(0, 48), _style_dlg_btn, Color(0.92, 0.97, 1.0), "radio", Color(0.56, 0.92, 1.0))
	_btn_dlg_news.name = "BtnDlgIslandNews"
	_btn_dlg_news.visible = false
	_btn_dlg_news.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_dlg_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_dlg_news.add_theme_font_size_override("font_size", 12)
	if UIIcons != null:
		UIIcons.apply_button_icon(_btn_dlg_news, "radio", 16, Color(0.56, 0.92, 1.0))
	_btn_dlg_news.pressed.connect(_on_dlg_news_pressed)
	_dlg_btn_row.add_child(_btn_dlg_news)

	_btn_dlg_report = _make_btn("Nghe báo cáo khu vực", Vector2(0, 48), _style_dlg_btn, Color(0.92, 0.97, 1.0), "clipboard", Color(0.56, 0.92, 1.0))
	_btn_dlg_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_dlg_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_dlg_report.add_theme_font_size_override("font_size", 12)
	if UIIcons != null:
		UIIcons.apply_button_icon(_btn_dlg_report, "clipboard", 16, Color(0.56, 0.92, 1.0))
	_btn_dlg_report.pressed.connect(_on_dlg_report_pressed)
	_dlg_btn_row.add_child(_btn_dlg_report)

	# V8.2.0 Contextual Family Affection Row (visible ONLY for commander_family NPCs!)
	_family_btn_row = HBoxContainer.new()
	_family_btn_row.name = "FamilyAffectionRow"
	_family_btn_row.visible = false
	_family_btn_row.add_theme_constant_override("separation", 10)
	body_vb.add_child(_family_btn_row)

	_btn_dlg_fam_1 = _make_btn("Ôm Phương Anh", Vector2(0, 44), _style_family_btn, Color(1.0, 0.95, 0.90), "hug", Color(1.0, 0.76, 0.64))
	_btn_dlg_fam_1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_dlg_fam_1.pressed.connect(_on_dlg_family_action_pressed.bind(1))
	_family_btn_row.add_child(_btn_dlg_fam_1)

	_btn_dlg_fam_2 = _make_btn("Hôn trán", Vector2(0, 44), _style_family_btn, Color(1.0, 0.95, 0.90), "heart", Color(1.0, 0.56, 0.60))
	_btn_dlg_fam_2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_dlg_fam_2.pressed.connect(_on_dlg_family_action_pressed.bind(2))
	_family_btn_row.add_child(_btn_dlg_fam_2)

	# V10.0.0 Commander Quốc Thông Wardrobe Selector (5 chips, visible ONLY for npc_id == "fam_wife"!)
	_wife_wardrobe_box = VBoxContainer.new()
	_wife_wardrobe_box.name = "WifeWardrobeBox"
	_wife_wardrobe_box.visible = false
	_wife_wardrobe_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wife_wardrobe_box.add_theme_constant_override("separation", 5)
	body_vb.add_child(_wife_wardrobe_box)

	var w_hdr := HBoxContainer.new()
	w_hdr.add_theme_constant_override("separation", 6)
	w_hdr.alignment = BoxContainer.ALIGNMENT_BEGIN
	_wife_wardrobe_box.add_child(w_hdr)
	if UIIcons != null:
		var w_ico := UIIcons.make_icon_rect("wardrobe", 15, Color(1.0, 0.86, 0.36))
		w_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w_hdr.add_child(w_ico)
	var w_lbl := Label.new()
	w_lbl.text = "Đổi trang phục cho vợ:"
	w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_lbl.add_theme_font_size_override("font_size", 12)
	w_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	w_hdr.add_child(w_lbl)

	_wife_wardrobe_flow = HFlowContainer.new()
	_wife_wardrobe_flow.name = "WifeWardrobeFlow"
	_wife_wardrobe_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wife_wardrobe_flow.add_theme_constant_override("h_separation", 6)
	_wife_wardrobe_flow.add_theme_constant_override("v_separation", 6)
	_wife_wardrobe_box.add_child(_wife_wardrobe_flow)

	_wife_wardrobe_btns.clear()
	for chip_def: Dictionary in PHUONG_ANH_WARDROBE_CHIPS:
		var oid := str(chip_def["id"])
		var clbl := str(chip_def["label"])
		var cbtn := _make_btn(clbl, Vector2(0.0, 38.0), _style_wardrobe_chip, Color(0.90, 0.96, 1.0))
		cbtn.name = "BtnWifeOutfit_" + oid
		cbtn.add_theme_font_size_override("font_size", 12)
		cbtn.pressed.connect(_on_wife_wardrobe_chip_pressed.bind(oid))
		_wife_wardrobe_flow.add_child(cbtn)
		_wife_wardrobe_btns[oid] = cbtn

	TouchScrollGuard.install(_dlg_scroll)
	TouchScrollGuard.refresh_children(_dlg_scroll)


func _build_pet_dog_panel() -> void:
	_pet_dog_panel = PanelContainer.new()
	_pet_dog_panel.name = "PetDogPanel"
	_pet_dog_panel.visible = false
	_pet_dog_panel.anchor_left = 0.5
	_pet_dog_panel.anchor_top = 1.0
	_pet_dog_panel.anchor_right = 0.5
	_pet_dog_panel.anchor_bottom = 1.0
	_pet_dog_panel.offset_left = -280.0
	_pet_dog_panel.offset_top = -132.0
	_pet_dog_panel.offset_right = 280.0
	_pet_dog_panel.offset_bottom = -10.0
	_pet_dog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_pet_dog_panel.add_theme_stylebox_override("panel", _style_modal)
	_safe_root.add_child(_pet_dog_panel)

	var marg := MarginContainer.new()
	marg.add_theme_constant_override("margin_left", 14)
	marg.add_theme_constant_override("margin_top", 10)
	marg.add_theme_constant_override("margin_right", 14)
	marg.add_theme_constant_override("margin_bottom", 10)
	_pet_dog_panel.add_child(marg)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	marg.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hdr)

	if UIIcons != null:
		var dog_ico := UIIcons.make_icon_rect("dog", 20, Color(1.0, 0.84, 0.36))
		dog_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hdr.add_child(dog_ico)

	_lbl_pet_dog_title = Label.new()
	_lbl_pet_dog_title.name = "LblPetDogTitle"
	_lbl_pet_dog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_pet_dog_title.clip_text = true
	_lbl_pet_dog_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_pet_dog_title.add_theme_font_size_override("font_size", 15)
	_lbl_pet_dog_title.add_theme_color_override("font_color", Color(0.99, 0.88, 0.42))
	_lbl_pet_dog_title.text = "Chú Chó Phú Quốc: Vàng · Độ gắn kết 82%"
	hdr.add_child(_lbl_pet_dog_title)

	_btn_pet_dog_close = _make_btn("Đóng", Vector2(92, 46), _style_btn, Color(0.94, 0.98, 1.0), "close", Color.WHITE)
	_btn_pet_dog_close.pressed.connect(close_pet_dog_menu)
	hdr.add_child(_btn_pet_dog_close)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	vb.add_child(act_row)

	_btn_pet_dog_pet = _make_btn("Vuốt ve", Vector2(0, 46), _style_modal_btn_hi, Color(0.94, 1.0, 0.95), "heart", Color(0.62, 1.0, 0.80))
	_btn_pet_dog_pet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pet_dog_pet.pressed.connect(_on_pet_dog_action_pressed.bind("pet"))
	act_row.add_child(_btn_pet_dog_pet)

	_btn_pet_dog_feed = _make_btn("Cho ăn", Vector2(0, 46), _style_family_btn, Color(1.0, 0.96, 0.90), "cook", Color(1.0, 0.82, 0.46))
	_btn_pet_dog_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pet_dog_feed.pressed.connect(_on_pet_dog_action_pressed.bind("feed"))
	act_row.add_child(_btn_pet_dog_feed)

	_btn_pet_dog_follow = _make_btn("Gọi đi cùng", Vector2(0, 46), _style_modal_btn, Color(0.92, 0.97, 1.0), "walk", Color(0.56, 0.92, 1.0))
	_btn_pet_dog_follow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pet_dog_follow.pressed.connect(_on_pet_dog_action_pressed.bind("toggle_follow"))
	act_row.add_child(_btn_pet_dog_follow)


func _sync_dialogue_panel_height() -> void:
	if _dialogue_panel == null:
		return
	var fam_vis: bool = (_family_btn_row != null and _family_btn_row.visible)
	var wardrobe_vis: bool = (_wife_wardrobe_box != null and _wife_wardrobe_box.visible)
	var mind_vis: bool = (_lbl_dlg_mind_status != null and _lbl_dlg_mind_status.visible)
	var mind_extra: float = (26.0 if _last_safe_w < 740.0 else 20.0) if mind_vis else 0.0
	var base_h: float = 196.0 + mind_extra
	if wardrobe_vis:
		base_h = (330.0 if _last_safe_w < 600.0 else 300.0) + mind_extra
	elif fam_vis:
		base_h = 240.0 + mind_extra
	var max_h: float = maxf(180.0, _last_safe_h - 14.0)
	_dialogue_panel.offset_top = -minf(base_h, max_h)
	_dialogue_panel.offset_bottom = -10.0


func _on_phuong_anh_outfit_changed(_outfit_id: String) -> void:
	_sync_wife_wardrobe_chips()


func _sync_wife_wardrobe_chips() -> void:
	if _wife_wardrobe_btns.is_empty():
		return
	var cur_id := GameState.phuong_anh_outfit_override if GameState != null else "auto"
	for oid_v: Variant in _wife_wardrobe_btns.keys():
		var oid := str(oid_v)
		var btn := _wife_wardrobe_btns[oid_v] as Button
		if btn == null or not is_instance_valid(btn):
			continue
		var active := (oid == cur_id)
		var st: StyleBox = _style_wardrobe_chip_active if active else _style_wardrobe_chip
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.60) if active else Color(0.90, 0.96, 1.0))


func _on_wife_wardrobe_chip_pressed(outfit_id: String) -> void:
	if GameState != null and GameState.has_method("set_phuong_anh_outfit_override"):
		GameState.set_phuong_anh_outfit_override(outfit_id)
	_sync_wife_wardrobe_chips()
	var reply := str(PHUONG_ANH_WARDROBE_REPLIES.get(outfit_id, PHUONG_ANH_WARDROBE_REPLIES["auto"]))
	if _lbl_dlg_speech != null:
		_lbl_dlg_speech.text = "\"%s\"" % reply
	var badge_lbl := GameState.get_phuong_anh_outfit_label(outfit_id) if (GameState != null and GameState.has_method("get_phuong_anh_outfit_label")) else outfit_id
	_show_dlg_reward_badge(badge_lbl, "wardrobe")
	_refresh_dlg_mind_status()


func _on_dlg_family_action_pressed(slot: int) -> void:
	var npc := _active_dialogue_npc
	var action_id := _fam_action_1 if slot == 1 else _fam_action_2
	close_npc_dialogue()
	if npc != null and is_instance_valid(npc) and not action_id.is_empty():
		family_affection_requested.emit(npc, action_id)


func open_pet_dog_menu(dog: Node) -> void:
	if _pet_dog_panel == null or dog == null or not is_instance_valid(dog):
		return
	close_modal()
	close_npc_dialogue()
	_cancel_active_touches()
	_hide_toast_immediately()
	GameState.release_mouse_capture()
	_active_pet_dog = dog

	var d_name := str(dog.get("dog_name")) if dog.get("dog_name") != null else "Vàng"
	if d_name.is_empty():
		d_name = "Vàng"
	var bond_v: Variant = GameState.get("pet_dog_bond") if GameState != null else null
	var bond_pct := clampi(int(round(float(bond_v))) if bond_v != null else 82, 0, 100)
	if _lbl_pet_dog_title != null:
		_lbl_pet_dog_title.text = "Chú Chó Phú Quốc: %s · Độ gắn kết %d%%" % [d_name, bond_pct]

	var dog_mode := str(dog.get("_mode")) if dog.get("_mode") != null else ""
	var is_outdoor_dog := (not _is_inside_interior) and (dog_mode != "indoor")
	if _btn_pet_dog_follow != null:
		_btn_pet_dog_follow.visible = is_outdoor_dog
		if is_outdoor_dog:
			var is_following := bool(dog.get("following_commander"))
			_btn_pet_dog_follow.text = "Ở nhà" if is_following else "Gọi đi cùng"
			if UIIcons != null:
				UIIcons.apply_button_icon(
					_btn_pet_dog_follow,
					"home" if is_following else "walk",
					18,
					Color(1.0, 0.86, 0.44) if is_following else Color(0.56, 0.92, 1.0)
				)

	_pet_dog_panel.visible = true
	if GameState != null:
		GameState.push_modal("pet_dog_menu")
	if _btn_interact != null:
		_btn_interact.visible = false
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func close_pet_dog_menu() -> void:
	if _pet_dog_panel == null or not _pet_dog_panel.visible:
		_active_pet_dog = null
		return
	_pet_dog_panel.visible = false
	_active_pet_dog = null
	if GameState != null:
		GameState.pop_modal("pet_dog_menu")
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func is_pet_dog_menu_open() -> bool:
	return _pet_dog_panel != null and _pet_dog_panel.visible


func _build_hq_debate_bar() -> void:
	_style_debate_bar = StyleBoxFlat.new()
	_style_debate_bar.bg_color = Color(0.024, 0.064, 0.132, 0.89)
	_style_debate_bar.border_width_left = 2
	_style_debate_bar.border_width_top = 2
	_style_debate_bar.border_width_right = 2
	_style_debate_bar.border_width_bottom = 2
	_style_debate_bar.border_color = Color(0.95, 0.79, 0.30, 0.92)
	_style_debate_bar.corner_radius_top_left = 12
	_style_debate_bar.corner_radius_top_right = 12
	_style_debate_bar.corner_radius_bottom_right = 12
	_style_debate_bar.corner_radius_bottom_left = 12

	_style_debate_badge = StyleBoxFlat.new()
	_style_debate_badge.bg_color = Color(0.10, 0.28, 0.44, 0.94)
	_style_debate_badge.border_width_left = 1
	_style_debate_badge.border_width_top = 1
	_style_debate_badge.border_width_right = 1
	_style_debate_badge.border_width_bottom = 1
	_style_debate_badge.border_color = Color(0.48, 0.90, 1.0, 0.92)
	_style_debate_badge.corner_radius_top_left = 8
	_style_debate_badge.corner_radius_top_right = 8
	_style_debate_badge.corner_radius_bottom_right = 8
	_style_debate_badge.corner_radius_bottom_left = 8
	_style_debate_badge.content_margin_left = 8.0
	_style_debate_badge.content_margin_top = 2.0
	_style_debate_badge.content_margin_right = 8.0
	_style_debate_badge.content_margin_bottom = 2.0

	_style_debate_btn = StyleBoxFlat.new()
	_style_debate_btn.bg_color = Color(0.05, 0.16, 0.29, 0.92)
	_style_debate_btn.border_width_left = 1
	_style_debate_btn.border_width_top = 1
	_style_debate_btn.border_width_right = 1
	_style_debate_btn.border_width_bottom = 1
	_style_debate_btn.border_color = Color(0.40, 0.86, 1.0, 0.78)
	_style_debate_btn.corner_radius_top_left = 9
	_style_debate_btn.corner_radius_top_right = 9
	_style_debate_btn.corner_radius_bottom_right = 9
	_style_debate_btn.corner_radius_bottom_left = 9
	_style_debate_btn.content_margin_left = 8.0
	_style_debate_btn.content_margin_top = 3.0
	_style_debate_btn.content_margin_right = 8.0
	_style_debate_btn.content_margin_bottom = 3.0

	_style_debate_btn_gold = _style_debate_btn.duplicate() as StyleBoxFlat
	_style_debate_btn_gold.bg_color = Color(0.22, 0.16, 0.04, 0.95)
	_style_debate_btn_gold.border_width_left = 2
	_style_debate_btn_gold.border_width_top = 2
	_style_debate_btn_gold.border_width_right = 2
	_style_debate_btn_gold.border_width_bottom = 2
	_style_debate_btn_gold.border_color = Color(0.98, 0.82, 0.30, 0.96)

	_style_debate_btn_green = _style_debate_btn.duplicate() as StyleBoxFlat
	_style_debate_btn_green.bg_color = Color(0.06, 0.26, 0.16, 0.95)
	_style_debate_btn_green.border_width_left = 2
	_style_debate_btn_green.border_width_top = 2
	_style_debate_btn_green.border_width_right = 2
	_style_debate_btn_green.border_width_bottom = 2
	_style_debate_btn_green.border_color = Color(0.42, 0.98, 0.68, 0.95)

	_debate_panel = PanelContainer.new()
	_debate_panel.name = "HQMeetingDebateBar"
	_debate_panel.visible = false
	_debate_panel.anchor_left = 0.5
	_debate_panel.anchor_top = 1.0
	_debate_panel.anchor_right = 0.5
	_debate_panel.anchor_bottom = 1.0
	_debate_panel.offset_left = -460.0
	_debate_panel.offset_top = -236.0
	_debate_panel.offset_right = 460.0
	_debate_panel.offset_bottom = -6.0
	_debate_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_debate_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_debate_panel.add_theme_stylebox_override("panel", _style_debate_bar)
	_safe_root.add_child(_debate_panel)

	_debate_marg = MarginContainer.new()
	_debate_marg.add_theme_constant_override("margin_left", 12)
	_debate_marg.add_theme_constant_override("margin_top", 8)
	_debate_marg.add_theme_constant_override("margin_right", 12)
	_debate_marg.add_theme_constant_override("margin_bottom", 8)
	_debate_panel.add_child(_debate_marg)

	_debate_vbox = VBoxContainer.new()
	_debate_vbox.add_theme_constant_override("separation", 5)
	_debate_marg.add_child(_debate_vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	_debate_vbox.add_child(hdr)

	_debate_hdr_lbl = Label.new()
	_debate_hdr_lbl.name = "LblDebateHeader"
	_debate_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_debate_hdr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_debate_hdr_lbl.clip_text = true
	_debate_hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_debate_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_debate_hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.89, 0.42))
	hdr.add_child(_debate_hdr_lbl)

	_debate_phase_badge = PanelContainer.new()
	_debate_phase_badge.name = "DebatePhaseBadge"
	_debate_phase_badge.add_theme_stylebox_override("panel", _style_debate_badge)
	hdr.add_child(_debate_phase_badge)

	_debate_phase_lbl = Label.new()
	_debate_phase_lbl.name = "LblDebatePhase"
	_debate_phase_lbl.add_theme_font_size_override("font_size", 11)
	_debate_phase_lbl.add_theme_color_override("font_color", Color(0.84, 0.98, 1.0))
	_debate_phase_badge.add_child(_debate_phase_lbl)

	_debate_btn_close = _make_btn("Đóng", Vector2(70, 28), _style_debate_btn, Color(0.94, 0.98, 1.0), "close", Color.WHITE)
	_debate_btn_close.name = "BtnDebateClose"
	_debate_btn_close.add_theme_font_size_override("font_size", 11)
	_debate_btn_close.pressed.connect(func() -> void: close_hq_debate_bar(true))
	hdr.add_child(_debate_btn_close)

	_debate_scroll = ScrollContainer.new()
	_debate_scroll.name = "DebateSpeechScroll"
	_debate_scroll.scroll_deadzone = 16
	_debate_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_debate_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_debate_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_debate_vbox.add_child(_debate_scroll)
	TouchScrollGuard.install(_debate_scroll)

	_debate_body_vbox = VBoxContainer.new()
	_debate_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_debate_body_vbox.add_theme_constant_override("separation", 3)
	_debate_scroll.add_child(_debate_body_vbox)

	_debate_actions_row = HBoxContainer.new()
	_debate_actions_row.name = "DebateActionsRow"
	_debate_actions_row.add_theme_constant_override("separation", 6)
	_debate_actions_row.alignment = BoxContainer.ALIGNMENT_END
	_debate_vbox.add_child(_debate_actions_row)


func is_hq_debate_bar_open() -> bool:
	return _debate_panel != null and _debate_panel.visible


func _update_debate_bar_bounds() -> void:
	if _debate_panel == null:
		return
	var safe_w: float = maxf(320.0, _last_safe_w)
	var safe_h: float = maxf(240.0, _last_safe_h)
	var compact_h: bool = safe_h < 440.0
	var compact_w: bool = safe_w < 780.0
	var bar_w: float = minf(920.0, safe_w - 16.0)
	var bar_hw: float = bar_w * 0.5
	var frac: float = 0.355 if compact_h else 0.34
	var bar_h: float = clampf(safe_h * frac, 122.0, 246.0)
	_debate_panel.offset_left = -bar_hw
	_debate_panel.offset_right = bar_hw
	_debate_panel.offset_bottom = -6.0
	_debate_panel.offset_top = -(bar_h + 6.0)
	if _debate_marg != null:
		var mx: int = 8 if compact_h else 14
		var my: int = 5 if compact_h else 9
		_debate_marg.add_theme_constant_override("margin_left", mx)
		_debate_marg.add_theme_constant_override("margin_top", my)
		_debate_marg.add_theme_constant_override("margin_right", mx)
		_debate_marg.add_theme_constant_override("margin_bottom", my)
	if _debate_vbox != null:
		_debate_vbox.add_theme_constant_override("separation", 3 if compact_h else 6)
	if _debate_hdr_lbl != null:
		_debate_hdr_lbl.add_theme_font_size_override("font_size", 11 if compact_h else 14)
	if _debate_phase_lbl != null:
		_debate_phase_lbl.add_theme_font_size_override("font_size", 10 if compact_h else 11)
	if _debate_btn_close != null:
		_debate_btn_close.text = "" if compact_w else "Đóng"
		_debate_btn_close.custom_minimum_size = Vector2(32.0 if compact_w else 74.0, 24.0 if compact_h else 30.0)
		_debate_btn_close.add_theme_font_size_override("font_size", 10 if compact_h else 12)
	if _debate_actions_row != null:
		_debate_actions_row.add_theme_constant_override("separation", 4 if compact_w else 7)


func open_hq_debate_picker() -> void:
	if _debate_panel == null:
		return
	close_npc_dialogue()
	close_pet_dog_menu()
	if _modal_panel != null and _modal_panel.visible:
		_modal_panel.visible = false
		if _modal_dimmer != null:
			_modal_dimmer.visible = false
		_active_modal_id = ""
		if GameState != null:
			GameState.pop_modal("exploration_modal")
	_cancel_active_touches()
	_hide_toast_immediately()
	GameState.release_mouse_capture()
	_debate_pick_mode = true
	_debate_state_cache.clear()
	_debate_panel.visible = true
	if GameState != null:
		GameState.push_modal("hq_debate_bar")
	_update_debate_bar_bounds()
	_render_hq_debate_bar()
	_sync_layer_visibility()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func open_hq_debate_bar(state: Dictionary = {}) -> void:
	if _debate_panel == null:
		return
	var use_state: Dictionary = state
	if use_state.is_empty() or not bool(use_state.get("active", false)):
		var mgr: Node = _get_meeting_manager()
		if mgr != null and is_instance_valid(mgr):
			var ms_v: Variant = mgr.call("get_meeting_state") if mgr.has_method("get_meeting_state") else {}
			var ms: Dictionary = ms_v as Dictionary if ms_v is Dictionary else {}
			var has_sched: bool = bool(ms.get("active", false)) or bool(ms.get("reminding", false))
			if has_sched and mgr.has_method("start_live_debate_session"):
				var st_v: Variant = mgr.call("start_live_debate_session")
				if st_v is Dictionary:
					use_state = st_v as Dictionary
			elif mgr.has_method("get_live_debate_state"):
				var cur_v: Variant = mgr.call("get_live_debate_state")
				if cur_v is Dictionary and bool((cur_v as Dictionary).get("active", false)):
					use_state = cur_v as Dictionary
	if use_state.is_empty() or not bool(use_state.get("active", false)):
		open_hq_debate_picker()
		return

	close_npc_dialogue()
	close_pet_dog_menu()
	if _modal_panel != null and _modal_panel.visible:
		_modal_panel.visible = false
		if _modal_dimmer != null:
			_modal_dimmer.visible = false
		_active_modal_id = ""
		if GameState != null:
			GameState.pop_modal("exploration_modal")
	_cancel_active_touches()
	_hide_toast_immediately()
	GameState.release_mouse_capture()
	_debate_pick_mode = false
	_debate_state_cache = use_state.duplicate(true)
	_debate_panel.visible = true
	if GameState != null:
		GameState.push_modal("hq_debate_bar")
	_update_debate_bar_bounds()
	_render_hq_debate_bar()
	_sync_layer_visibility()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()
	_emit_debate_focus(_debate_state_cache)


func close_hq_debate_bar(emit_close: bool = true) -> void:
	var was_open: bool = (_debate_panel != null and _debate_panel.visible)
	_debate_pick_mode = false
	_debate_state_cache.clear()
	if _debate_panel != null:
		_debate_panel.visible = false
	if _debate_body_vbox != null:
		for c: Node in _debate_body_vbox.get_children():
			_debate_body_vbox.remove_child(c)
			c.queue_free()
	if _debate_actions_row != null:
		for c2: Node in _debate_actions_row.get_children():
			_debate_actions_row.remove_child(c2)
			c2.queue_free()
	if GameState != null:
		GameState.pop_modal("hq_debate_bar")
	_sync_layer_visibility()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()
	if was_open and emit_close:
		modal_closed.emit("hq_meeting_console")
	if was_open:
		var mgr_close: Node = _get_meeting_manager()
		if mgr_close != null and is_instance_valid(mgr_close) and mgr_close.has_method("cancel_live_debate_session"):
			var pend_v: Variant = mgr_close.get("_pending_phase5_dismiss_emit")
			if pend_v != null and bool(pend_v):
				mgr_close.call("cancel_live_debate_session")
	if _hq_chair_idle_convene and _btn_sit_convene != null:
		_refresh_sit_convene_button_label()


func _emit_debate_focus(state: Dictionary) -> void:
	if state.is_empty() or not bool(state.get("active", false)):
		return
	var sp_id: String = str(state.get("speaker_npc_id", ""))
	var cam_mode: String = str(state.get("camera_mode", "wide"))
	meeting_debate_focus_changed.emit(sp_id, cam_mode, state)


func _get_debate_phase_badge_info(phase: int, third_requested: bool) -> Dictionary:
	match phase:
		1:
			return {"label": "Khai mạc", "bg": Color(0.08, 0.28, 0.44, 0.95), "bd": Color(0.46, 0.90, 1.0, 0.94), "fg": Color(0.86, 0.98, 1.0)}
		2:
			return {"label": "Đề xuất A", "bg": Color(0.28, 0.20, 0.05, 0.95), "bd": Color(0.98, 0.80, 0.30, 0.95), "fg": Color(1.0, 0.95, 0.72)}
		3:
			return {"label": "Phản biện B", "bg": Color(0.32, 0.14, 0.06, 0.95), "bd": Color(1.0, 0.62, 0.30, 0.95), "fg": Color(1.0, 0.90, 0.74)}
		4:
			if third_requested:
				return {"label": "Ý kiến dung hòa C", "bg": Color(0.08, 0.28, 0.24, 0.95), "bd": Color(0.42, 0.96, 0.78, 0.95), "fg": Color(0.84, 1.0, 0.94)}
			return {"label": "Quyết định", "bg": Color(0.26, 0.18, 0.04, 0.95), "bd": Color(1.0, 0.84, 0.32, 0.96), "fg": Color(1.0, 0.96, 0.74)}
		5:
			return {"label": "Nghị quyết", "bg": Color(0.06, 0.30, 0.16, 0.96), "bd": Color(0.42, 1.0, 0.66, 0.96), "fg": Color(0.86, 1.0, 0.90)}
		_:
			return {"label": "Triệu tập họp", "bg": Color(0.24, 0.17, 0.04, 0.95), "bd": Color(0.98, 0.82, 0.30, 0.95), "fg": Color(1.0, 0.95, 0.70)}


func _make_debate_btn(text_s: String, style_box: StyleBox, fg_col: Color, compact_h: bool, compact_w: bool, min_w: float = 0.0) -> Button:
	var btn := Button.new()
	btn.text = text_s
	btn.custom_minimum_size = Vector2(min_w, 29.0 if compact_h else 38.0)
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11 if (compact_h or compact_w) else 12)
	btn.add_theme_color_override("font_color", fg_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", style_box)
	btn.add_theme_stylebox_override("hover", style_box)
	btn.add_theme_stylebox_override("pressed", _style_btn_pressed)
	return btn


func _start_quick_convene_debate(meeting_type: String) -> void:
	quick_convene_meeting_requested.emit(meeting_type)
	var mgr: Node = _get_meeting_manager()
	if mgr == null or not is_instance_valid(mgr) or not mgr.has_method("start_live_debate_session"):
		close_hq_debate_bar(true)
		return
	# Clear pick mode BEFORE start_live_debate_session() so meeting_state_changed cannot re-enter!
	_debate_pick_mode = false
	var st_v: Variant = mgr.call("start_live_debate_session", meeting_type)
	if st_v is Dictionary and bool((st_v as Dictionary).get("active", false)):
		_debate_state_cache = (st_v as Dictionary).duplicate(true)
		_render_hq_debate_bar()
		_emit_debate_focus(_debate_state_cache)
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	else:
		_debate_pick_mode = true
		_render_hq_debate_bar()


func _render_hq_debate_bar() -> void:
	if _debate_body_vbox == null or _debate_actions_row == null:
		return
	for c: Node in _debate_body_vbox.get_children():
		_debate_body_vbox.remove_child(c)
		c.queue_free()
	for c2: Node in _debate_actions_row.get_children():
		_debate_actions_row.remove_child(c2)
		c2.queue_free()

	var compact_h: bool = _last_safe_h < 440.0
	var compact_w: bool = _last_safe_w < 780.0
	var sp_fs: int = 11 if compact_h else 13
	var body_fs: int = 11 if compact_h else 13
	var sub_fs: int = 10 if compact_h else 12

	# Idle Pick-Type Mode (launched from "Triệu tập Họp ngay" while seated in Chairman Chair!)
	if _debate_pick_mode:
		var badge_idle: Dictionary = _get_debate_phase_badge_info(0, false)
		if _style_debate_badge != null:
			_style_debate_badge.bg_color = badge_idle["bg"] as Color
			_style_debate_badge.border_color = badge_idle["bd"] as Color
		if _debate_phase_lbl != null:
			_debate_phase_lbl.text = str(badge_idle["label"])
			_debate_phase_lbl.add_theme_color_override("font_color", badge_idle["fg"] as Color)
		if _debate_hdr_lbl != null:
			_debate_hdr_lbl.text = "PHÒNG HỌP TẦNG 2 · TRIỆU TẬP PHIÊN HỌP TRỰC TIẾP 3D"

		var cmd_lbl: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Đại tá Quốc Thông"
		var pick_lbl := Label.new()
		pick_lbl.text = "%s chọn 1 trong 3 hội nghị để triệu tập đại biểu & tranh luận 3D ngay tại Ghế Chủ Tọa:" % cmd_lbl
		pick_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pick_lbl.add_theme_font_size_override("font_size", body_fs)
		pick_lbl.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
		_debate_body_vbox.add_child(pick_lbl)

		var pick_defs: Array[Dictionary] = [
			{"type": "daily_briefing", "label": "1. Giao Ban Đảo (10 SQ)", "full": "1. Họp Giao Ban Đảo (10 sĩ quan)", "style": _style_debate_btn},
			{"type": "party_committee", "label": "2. Đảng Ủy (10 Cấp ủy)", "full": "2. Hội Nghị Đảng Ủy (10 đồng chí)", "style": _style_debate_btn},
			{"type": "joint_ops_briefing", "label": "3. Hiệp Đồng (14 CH)", "full": "3. Họp Hiệp Đồng HQ-KQ (14 chỉ huy)", "style": _style_debate_btn_gold},
		]
		_debate_actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
		for pd: Dictionary in pick_defs:
			var mtype_cap: String = str(pd["type"])
			var b_pick := _make_debate_btn(
				str(pd["label"]) if compact_w else str(pd["full"]),
				pd["style"] as StyleBox,
				Color(1.0, 0.96, 0.74) if mtype_cap == "joint_ops_briefing" else Color(0.94, 0.99, 1.0),
				compact_h,
				compact_w
			)
			b_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_pick.pressed.connect(func() -> void: _start_quick_convene_debate(mtype_cap))
			_debate_actions_row.add_child(b_pick)

		_apply_scroll_pass_filters(_debate_body_vbox)
		if _debate_scroll != null:
			_debate_scroll.scroll_vertical = 0
			TouchScrollGuard.refresh_children(_debate_scroll)
		return

	# Active Live 3D Debate State (Phases 1..5)
	var st: Dictionary = _debate_state_cache
	var phase: int = int(st.get("phase", 1))
	var third_req: bool = bool(st.get("third_requested", false))
	var can_ask_third: bool = bool(st.get("can_ask_third", false))
	var m_short: String = str(st.get("meeting_short_title", "Họp Sở Chỉ Huy"))
	var topic_t: String = str(st.get("topic_title", "Thảo luận Nghị quyết Trường Sa"))
	var sp_name: String = str(st.get("speaker_name", ""))
	var sp_title: String = str(st.get("speaker_title", ""))
	var line_txt: String = str(st.get("dialogue_line", ""))

	var badge_info: Dictionary = _get_debate_phase_badge_info(phase, third_req)
	if _style_debate_badge != null:
		_style_debate_badge.bg_color = badge_info["bg"] as Color
		_style_debate_badge.border_color = badge_info["bd"] as Color
	if _debate_phase_lbl != null:
		_debate_phase_lbl.text = str(badge_info["label"])
		_debate_phase_lbl.add_theme_color_override("font_color", badge_info["fg"] as Color)
	if _debate_hdr_lbl != null:
		_debate_hdr_lbl.text = "%s · %s" % [m_short, topic_t]

	if phase >= 1 and phase <= 4:
		var sp_lbl := Label.new()
		sp_lbl.text = ("%s · %s" % [sp_name, sp_title]) if not sp_title.is_empty() else sp_name
		sp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sp_lbl.add_theme_font_size_override("font_size", sp_fs)
		sp_lbl.add_theme_color_override("font_color", Color(0.56, 0.95, 1.0) if phase != 4 else Color(1.0, 0.90, 0.46))
		_debate_body_vbox.add_child(sp_lbl)

		if not line_txt.is_empty():
			var speech_lbl := Label.new()
			speech_lbl.text = "\"%s\"" % line_txt
			speech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			speech_lbl.add_theme_font_size_override("font_size", body_fs)
			speech_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
			_debate_body_vbox.add_child(speech_lbl)

		if phase <= 3:
			_debate_actions_row.alignment = BoxContainer.ALIGNMENT_END
			var step_hint := Label.new()
			step_hint.text = "Lượt %d/3 · Nghe báo cáo & phản biện trực tiếp" % phase if not compact_w else "Lượt %d/3" % phase
			step_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			step_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			step_hint.clip_text = true
			step_hint.add_theme_font_size_override("font_size", sub_fs)
			step_hint.add_theme_color_override("font_color", Color(0.72, 0.88, 0.96))
			_debate_actions_row.add_child(step_hint)

			var btn_next := _make_debate_btn("Tiếp tục >>", _style_debate_btn_gold, Color(1.0, 0.96, 0.72), compact_h, compact_w, 126.0 if compact_w else 156.0)
			btn_next.name = "BtnDebateNext"
			btn_next.pressed.connect(func() -> void:
				var mgr: Node = _get_meeting_manager()
				if mgr == null or not is_instance_valid(mgr) or not mgr.has_method("advance_debate_step"):
					return
				var next_v: Variant = mgr.call("advance_debate_step")
				if next_v is Dictionary:
					_debate_state_cache = (next_v as Dictionary).duplicate(true)
					_render_hq_debate_bar()
					_emit_debate_focus(_debate_state_cache)
					if AudioManager != null and AudioManager.has_method("play_ui_click"):
						AudioManager.call("play_ui_click")
			)
			_debate_actions_row.add_child(btn_next)
		else:
			# Phase 4: Commander Decision ([A], [B], [C] with concise effect summary + Optional 3rd Opinion)
			var choices_v: Variant = st.get("choices", [])
			var choices_arr: Array = choices_v as Array if choices_v is Array else []
			var eff_parts: PackedStringArray = PackedStringArray()
			for ci: int in range(mini(3, choices_arr.size())):
				if not (choices_arr[ci] is Dictionary):
					continue
				var ch_d: Dictionary = choices_arr[ci] as Dictionary
				var c_key: String = str(ch_d.get("key", "A"))
				var c_lbl: String = str(ch_d.get("label", ""))
				var c_sum: String = str(ch_d.get("summary", ""))
				eff_parts.append("[%s] %s (%s)" % [c_key, c_lbl, c_sum])
			if not eff_parts.is_empty():
				var eff_lbl := Label.new()
				eff_lbl.text = " | ".join(eff_parts)
				eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				eff_lbl.add_theme_font_size_override("font_size", sub_fs)
				eff_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.82))
				_debate_body_vbox.add_child(eff_lbl)

			_debate_actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
			var default_btn_titles: PackedStringArray = PackedStringArray(["[A] Phương án 1", "[B] Phương án 2", "[C] Dung hòa"])
			for ci2: int in range(mini(3, choices_arr.size())):
				if not (choices_arr[ci2] is Dictionary):
					continue
				var ch_d2: Dictionary = choices_arr[ci2] as Dictionary
				var c_idx: int = int(ch_d2.get("idx", ci2))
				var c_key2: String = str(ch_d2.get("key", ["A", "B", "C"][ci2]))
				var c_lbl2: String = str(ch_d2.get("label", ""))
				var c_sum2: String = str(ch_d2.get("summary", ""))
				var hi_third: bool = bool(ch_d2.get("highlighted_by_third", false))
				var btn_txt: String = default_btn_titles[ci2]
				if not compact_w and not c_lbl2.is_empty():
					btn_txt = "[%s] %s" % [c_key2, c_lbl2]
				var st_box: StyleBox = _style_debate_btn_green if hi_third else (_style_debate_btn_gold if ci2 == 2 else _style_debate_btn)
				var fg_c: Color = Color(0.88, 1.0, 0.92) if hi_third else (Color(1.0, 0.96, 0.72) if ci2 == 2 else Color(0.94, 0.99, 1.0))
				var b_ch := _make_debate_btn(btn_txt, st_box, fg_c, compact_h, compact_w)
				b_ch.name = "BtnDebateChoice_%s" % c_key2
				b_ch.tooltip_text = "%s: %s" % [c_lbl2, c_sum2]
				b_ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var cap_choice: int = c_idx
				b_ch.pressed.connect(func() -> void:
					var mgr: Node = _get_meeting_manager()
					if mgr == null or not is_instance_valid(mgr) or not mgr.has_method("commit_debate_decision"):
						return
					var res_v: Variant = mgr.call("commit_debate_decision", cap_choice)
					if res_v is Dictionary and bool((res_v as Dictionary).get("ok", false)):
						_debate_state_cache = (res_v as Dictionary).duplicate(true)
						_refresh_pill_text()
						_render_hq_debate_bar()
						_emit_debate_focus(_debate_state_cache)
						if AudioManager != null and AudioManager.has_method("play_ui_click"):
							AudioManager.call("play_ui_click")
				)
				_debate_actions_row.add_child(b_ch)

			if can_ask_third:
				var q3_txt: String = "Chất vấn (Ý 3)" if compact_w else "Chất vấn thêm (Ý kiến 3)"
				var b_third := _make_debate_btn(q3_txt, _style_debate_btn_gold, Color(1.0, 0.94, 0.64), compact_h, compact_w, 108.0 if compact_w else 188.0)
				b_third.name = "BtnDebateThirdOpinion"
				b_third.pressed.connect(func() -> void:
					var mgr: Node = _get_meeting_manager()
					if mgr == null or not is_instance_valid(mgr) or not mgr.has_method("request_third_opinion"):
						return
					var t3_v: Variant = mgr.call("request_third_opinion")
					if t3_v is Dictionary:
						_debate_state_cache = (t3_v as Dictionary).duplicate(true)
						_render_hq_debate_bar()
						_emit_debate_focus(_debate_state_cache)
						if AudioManager != null and AudioManager.has_method("play_ui_click"):
							AudioManager.call("play_ui_click")
				)
				_debate_actions_row.add_child(b_third)
	else:
		# Phase 5: Ratified Resolution + Disciplined Officer A & B Reactions
		var dir_title: String = str(st.get("chosen_directive_title", "Nghị quyết Sở Chỉ Huy"))
		var dir_sum: String = str(st.get("chosen_summary", ""))
		var res_lbl := Label.new()
		res_lbl.text = "NGHỊ QUYẾT: %s · %s" % [dir_title, dir_sum]
		res_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		res_lbl.add_theme_font_size_override("font_size", sp_fs)
		res_lbl.add_theme_color_override("font_color", Color(0.54, 1.0, 0.74))
		_debate_body_vbox.add_child(res_lbl)

		var react_a_v: Variant = st.get("reaction_a", {})
		if react_a_v is Dictionary and not (react_a_v as Dictionary).is_empty():
			var ra: Dictionary = react_a_v as Dictionary
			var ra_lbl := Label.new()
			ra_lbl.text = "%s: \"%s\"" % [str(ra.get("name", "Đại biểu A")), str(ra.get("line", ""))]
			ra_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ra_lbl.add_theme_font_size_override("font_size", sub_fs)
			ra_lbl.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
			_debate_body_vbox.add_child(ra_lbl)

		var react_b_v: Variant = st.get("reaction_b", {})
		if react_b_v is Dictionary and not (react_b_v as Dictionary).is_empty():
			var rb: Dictionary = react_b_v as Dictionary
			var rb_lbl := Label.new()
			rb_lbl.text = "%s: \"%s\"" % [str(rb.get("name", "Đại biểu B")), str(rb.get("line", ""))]
			rb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rb_lbl.add_theme_font_size_override("font_size", sub_fs)
			rb_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
			_debate_body_vbox.add_child(rb_lbl)

		_debate_actions_row.alignment = BoxContainer.ALIGNMENT_END
		var done_hint := Label.new()
		done_hint.text = "Toàn quân nghiêm chỉnh chấp hành nghị quyết Sở Chỉ Huy." if not compact_w else "Đã ban hành Nghị quyết"
		done_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		done_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		done_hint.clip_text = true
		done_hint.add_theme_font_size_override("font_size", sub_fs)
		done_hint.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		_debate_actions_row.add_child(done_hint)

		var btn_end := _make_debate_btn("Kết thúc phiên họp", _style_debate_btn_green, Color(0.90, 1.0, 0.94), compact_h, compact_w, 152.0 if compact_w else 192.0)
		btn_end.name = "BtnDebateEnd"
		btn_end.pressed.connect(func() -> void:
			close_hq_debate_bar(true)
			_refresh_pill_text()
		)
		_debate_actions_row.add_child(btn_end)

	_apply_scroll_pass_filters(_debate_body_vbox)
	if _debate_scroll != null:
		_debate_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_debate_scroll)


func _on_pet_dog_action_pressed(action_id: String) -> void:
	var dog := _active_pet_dog
	close_pet_dog_menu()
	if dog != null and is_instance_valid(dog) and not action_id.is_empty():
		pet_dog_action_requested.emit(dog, action_id)


func _show_dlg_reward_badge(badge_text: String, icon_id: String = "heart") -> void:
	if _dlg_reward_badge == null or _lbl_dlg_reward == null:
		return
	if badge_text.is_empty():
		_dlg_reward_badge.visible = false
		return
	_lbl_dlg_reward.text = badge_text
	if _ico_dlg_reward != null and UIIcons != null:
		UIIcons.set_icon_rect(_ico_dlg_reward, icon_id, Color(0.56, 1.0, 0.76))
	_dlg_reward_badge.visible = true


func _refresh_dlg_mind_status() -> void:
	var npc: Node = _active_dialogue_npc
	var valid_npc: bool = (npc != null and is_instance_valid(npc))
	var has_news_flag: bool = false

	if _lbl_dlg_mind_status != null:
		if valid_npc and npc.has_method("get_dialogue_status_summary"):
			var sum_v: Variant = npc.call("get_dialogue_status_summary")
			if sum_v is Dictionary:
				var sd: Dictionary = sum_v as Dictionary
				var mood_lbl: String = str(sd.get("mood_label", "")).strip_edges()
				var trait_lbl: String = str(sd.get("trait_label", "")).strip_edges()
				var rapport_lbl: String = str(sd.get("rapport_label", "")).strip_edges()
				var rapport_pct: int = clampi(int(round(float(sd.get("rapport_value", 0.0)))), 0, 100)
				var intent_lbl: String = str(sd.get("intent_label", "")).strip_edges()
				has_news_flag = bool(sd.get("has_island_news", false))

				var parts: PackedStringArray = PackedStringArray()
				if not mood_lbl.is_empty():
					parts.append("Tâm trạng: %s" % mood_lbl)
				if not trait_lbl.is_empty():
					parts.append("Tính cách: %s" % trait_lbl)
				if not rapport_lbl.is_empty():
					parts.append("Thân tình: %s (%d%%)" % [rapport_lbl, rapport_pct])
				if not intent_lbl.is_empty():
					parts.append(intent_lbl)

				if not parts.is_empty():
					_lbl_dlg_mind_status.text = " · ".join(parts)
					_lbl_dlg_mind_status.visible = true
				else:
					_lbl_dlg_mind_status.visible = false
			else:
				_lbl_dlg_mind_status.visible = false
		else:
			_lbl_dlg_mind_status.visible = false

	if _btn_dlg_news != null:
		var can_ask_news: bool = valid_npc and npc.has_method("ask_island_news")
		_btn_dlg_news.visible = can_ask_news
		if can_ask_news:
			var show_new_hi: bool = has_news_flag and (not _dlg_news_asked_this_open)
			if show_new_hi:
				_btn_dlg_news.text = "Hỏi tin tức đảo (Mới)"
				_btn_dlg_news.add_theme_stylebox_override("normal", _style_dlg_news_hi)
				_btn_dlg_news.add_theme_stylebox_override("hover", _style_dlg_news_hi)
				_btn_dlg_news.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
				if UIIcons != null:
					UIIcons.apply_button_icon(_btn_dlg_news, "radio", 16, Color(1.0, 0.86, 0.36))
			else:
				_btn_dlg_news.text = "Hỏi tin tức đảo"
				_btn_dlg_news.add_theme_stylebox_override("normal", _style_dlg_btn)
				_btn_dlg_news.add_theme_stylebox_override("hover", _style_dlg_btn)
				_btn_dlg_news.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
				if UIIcons != null:
					UIIcons.apply_button_icon(_btn_dlg_news, "radio", 16, Color(0.56, 0.92, 1.0))

	_sync_dialogue_panel_height()


func open_npc_dialogue(data: Dictionary) -> void:
	if _dialogue_panel == null:
		return
	close_modal()
	close_pet_dog_menu()
	_cancel_active_touches()
	_hide_toast_immediately()
	GameState.release_mouse_capture()
	_active_dialogue_npc = data.get("npc", null) as Node
	_dlg_news_asked_this_open = false
	_lbl_dlg_name.text = str(data.get("name", "Chiến sĩ Trường Sa"))
	_lbl_dlg_role.text = "·  " + str(data.get("role", "Quân dân Đảo"))
	_lbl_dlg_speech.text = "\"%s\"" % str(data.get("speech", ""))
	var can_boost := bool(data.get("can_boost", true))
	_btn_dlg_encourage.text = "Động viên (+Uy tín)" if can_boost else "Động viên"
	var init_badge := str(data.get("reward_badge", ""))
	_show_dlg_reward_badge(init_badge, "star" if not init_badge.is_empty() else "heart")

	# V8.2.0 Contextual Family Affection buttons ONLY for commander_family NPCs
	# V10.0.0 Wardrobe Selector (5 chips) ONLY for Phương Anh (npc_id == "fam_wife")
	var show_fam := false
	var nid := ""
	_fam_action_1 = ""
	_fam_action_2 = ""
	if _active_dialogue_npc != null and is_instance_valid(_active_dialogue_npc):
		var raw_nid: Variant = _active_dialogue_npc.get("npc_id")
		if raw_nid != null:
			nid = str(raw_nid)
		var fg := str(_active_dialogue_npc.get("faction_group"))
		if fg == "commander_family":
			if nid == "fam_wife":
				show_fam = true
				_fam_action_1 = "hug_wife"
				_fam_action_2 = "kiss_forehead_wife"
				if _btn_dlg_fam_1 != null:
					_btn_dlg_fam_1.text = "Ôm Phương Anh"
					if UIIcons != null:
						UIIcons.apply_button_icon(_btn_dlg_fam_1, "hug", 18, Color(1.0, 0.78, 0.64))
				if _btn_dlg_fam_2 != null:
					_btn_dlg_fam_2.text = "Hôn trán"
					if UIIcons != null:
						UIIcons.apply_button_icon(_btn_dlg_fam_2, "heart", 18, Color(1.0, 0.56, 0.62))
			elif nid == "fam_son" or nid == "fam_daughter":
				show_fam = true
				_fam_action_1 = "pat_head_kid"
				_fam_action_2 = "hug_kid"
				if _btn_dlg_fam_1 != null:
					_btn_dlg_fam_1.text = "Xoa đầu con"
					if UIIcons != null:
						UIIcons.apply_button_icon(_btn_dlg_fam_1, "heart", 18, Color(1.0, 0.72, 0.56))
				if _btn_dlg_fam_2 != null:
					_btn_dlg_fam_2.text = "Ôm con"
					if UIIcons != null:
						UIIcons.apply_button_icon(_btn_dlg_fam_2, "hug", 18, Color(1.0, 0.80, 0.64))
	if nid.is_empty():
		nid = str(data.get("npc_id", ""))
	var show_wife_wardrobe := (nid == "fam_wife")
	if _family_btn_row != null:
		_family_btn_row.visible = show_fam
	if _wife_wardrobe_box != null:
		_wife_wardrobe_box.visible = show_wife_wardrobe
		if show_wife_wardrobe:
			_sync_wife_wardrobe_chips()
	if _dlg_scroll != null:
		_dlg_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_dlg_scroll)
	_refresh_dlg_mind_status()

	_dialogue_panel.visible = true
	if GameState != null:
		GameState.push_modal("npc_dialogue")
	if _btn_interact != null:
		_btn_interact.visible = false
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func close_npc_dialogue() -> void:
	if _dialogue_panel == null or not _dialogue_panel.visible:
		return
	_dialogue_panel.visible = false
	if _family_btn_row != null:
		_family_btn_row.visible = false
	if _wife_wardrobe_box != null:
		_wife_wardrobe_box.visible = false
	_fam_action_1 = ""
	_fam_action_2 = ""
	if _dlg_reward_badge != null:
		_dlg_reward_badge.visible = false
	if _lbl_dlg_mind_status != null:
		_lbl_dlg_mind_status.visible = false
	if _btn_dlg_news != null:
		_btn_dlg_news.visible = false
	_dlg_news_asked_this_open = false
	_active_dialogue_npc = null
	if GameState != null:
		GameState.pop_modal("npc_dialogue")
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()
	modal_closed.emit("npc_dialogue")


func show_npc_dialogue(npc: Node, ref_pos: Vector3 = Vector3.INF) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	var use_pos: Vector3 = ref_pos
	if not use_pos.is_finite():
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref is Node3D:
			use_pos = (_player_ref as Node3D).global_position
		elif npc is Node3D:
			use_pos = (npc as Node3D).global_position
		else:
			use_pos = Vector3.ZERO
	var dlg_data: Dictionary = {}
	if npc.has_method("get_dialogue_data"):
		var raw_v: Variant = npc.call("get_dialogue_data", use_pos)
		if raw_v is Dictionary:
			dlg_data = raw_v as Dictionary
	if dlg_data.is_empty():
		var speech_s: String = ""
		if npc.has_method("interact_with_commander"):
			speech_s = str(npc.call("interact_with_commander", use_pos))
		var disp_name: String = str(npc.get("display_name")) if npc.get("display_name") != null else (str(npc.get("npc_name")) if npc.get("npc_name") != null else "Chiến sĩ Trường Sa")
		var role_s: String = str(npc.get("role_title")) if npc.get("role_title") != null else (str(npc.get("npc_role")) if npc.get("npc_role") != null else "Thủy thủ đoàn")
		dlg_data = {
			"npc": npc,
			"name": disp_name,
			"role": role_s,
			"speech": speech_s,
			"can_boost": true,
		}
	open_npc_dialogue(dlg_data)


func is_npc_dialogue_open() -> bool:
	return _dialogue_panel != null and _dialogue_panel.visible


func _on_dlg_encourage_pressed() -> void:
	var target_npc: Node = _active_dialogue_npc
	if target_npc != null and is_instance_valid(target_npc) and target_npc.has_method("respond_encourage"):
		var p_before: float = GameState.prestige if GameState != null else 0.0
		var m_before: float = GameState.morale if GameState != null else 0.0
		var res_v: Variant = target_npc.call("respond_encourage")
		var res: Dictionary = res_v as Dictionary if res_v is Dictionary else {}
		var reply_text: String = str(res.get("reply", ""))
		var toast_text: String = str(res.get("toast", ""))
		_refresh_pill_text()

		var handshake_started: bool = false
		if target_npc is Node3D:
			var director: Node = _get_family_director()
			if director != null and is_instance_valid(director) and director.has_method("play_handshake_scene"):
				var had_dlg: bool = is_npc_dialogue_open()
				if had_dlg and GameState != null:
					GameState.pop_modal("npc_dialogue")
				handshake_started = bool(director.call("play_handshake_scene", target_npc as Node3D, reply_text))
				if handshake_started:
					if is_npc_dialogue_open():
						close_npc_dialogue()
					if not toast_text.is_empty():
						_pending_handshake_toast = toast_text
					return
				elif had_dlg and GameState != null:
					GameState.push_modal("npc_dialogue")

		_lbl_dlg_speech.text = "\"%s\"" % reply_text
		_btn_dlg_encourage.text = "Động viên"
		var dp: int = int(round((GameState.prestige - p_before) if GameState != null else 0.0))
		var dm: int = int(round((GameState.morale - m_before) if GameState != null else 0.0))
		var awarded: bool = bool(res.get("awarded", false))
		var badge_txt: String = str(res.get("badge", ""))
		if badge_txt.is_empty():
			if dp > 0 and dm > 0:
				badge_txt = "+%d Uy tín · +%d Tinh thần" % [dp, dm]
			elif dp > 0:
				badge_txt = "+%d Uy tín" % dp
			elif dm > 0:
				badge_txt = "+%d Tinh thần" % dm
			elif awarded:
				badge_txt = "+2 Uy tín · +3 Tinh thần"
			else:
				badge_txt = "Đã thăm hỏi hôm nay"
		_show_dlg_reward_badge(badge_txt, "heart" if (awarded or dp > 0 or dm > 0) else "check")
		_refresh_pill_text()
		_refresh_dlg_mind_status()
	else:
		if GameState != null:
			GameState.add_morale(1.0)
		var fallback_reply: String = "Cảm ơn Thủ Trưởng · Đại tá Quốc Thông đã quan tâm động viên! Quân dân Trường Sa luôn vững tin!"
		if target_npc != null and is_instance_valid(target_npc) and target_npc is Node3D:
			var director_fb: Node = _get_family_director()
			if director_fb != null and is_instance_valid(director_fb) and director_fb.has_method("play_handshake_scene"):
				var had_dlg_fb: bool = is_npc_dialogue_open()
				if had_dlg_fb and GameState != null:
					GameState.pop_modal("npc_dialogue")
				var started_fb: bool = bool(director_fb.call("play_handshake_scene", target_npc as Node3D, fallback_reply))
				if started_fb:
					if is_npc_dialogue_open():
						close_npc_dialogue()
					_refresh_pill_text()
					return
				elif had_dlg_fb and GameState != null:
					GameState.push_modal("npc_dialogue")
		_lbl_dlg_speech.text = "\"%s\"" % fallback_reply
		_show_dlg_reward_badge("+1 Tinh thần", "heart")
		_refresh_pill_text()
		_refresh_dlg_mind_status()


func _on_dlg_news_pressed() -> void:
	var target_npc: Node = _active_dialogue_npc
	if target_npc == null or not is_instance_valid(target_npc) or not target_npc.has_method("ask_island_news"):
		return
	var res_v: Variant = target_npc.call("ask_island_news")
	var res: Dictionary = res_v as Dictionary if res_v is Dictionary else {}
	var speech_txt: String = str(res.get("speech", "")).strip_edges()
	var source_badge: String = str(res.get("source_badge", "")).strip_edges()
	var rapport_delta: float = float(res.get("rapport_delta", 0.0))
	var has_news: bool = bool(res.get("has_news", false))

	if speech_txt.is_empty():
		speech_txt = "Báo cáo Thủ Trưởng: Hôm nay trên đảo mọi hoạt động đều bình yên, chưa có tin mới đột xuất ạ!"
	var quoted_speech: String = speech_txt if (speech_txt.begins_with("\"") and speech_txt.ends_with("\"")) else ("\"%s\"" % speech_txt)
	if _lbl_dlg_speech != null:
		_lbl_dlg_speech.text = ("[%s] %s" % [source_badge, quoted_speech]) if not source_badge.is_empty() else quoted_speech

	if rapport_delta > 0.0:
		var r_delta_i: int = maxi(1, int(round(rapport_delta)))
		_show_dlg_reward_badge("+%d Thân tình" % r_delta_i, "radio" if has_news else "heart")
	elif not source_badge.is_empty():
		_show_dlg_reward_badge(source_badge, "radio")
	elif _dlg_reward_badge != null:
		_dlg_reward_badge.visible = false

	_dlg_news_asked_this_open = true
	_refresh_dlg_mind_status()
	if _dlg_scroll != null:
		_dlg_scroll.scroll_vertical = 0


func _on_dlg_report_pressed() -> void:
	if _dlg_reward_badge != null:
		_dlg_reward_badge.visible = false
	if _active_dialogue_npc != null and is_instance_valid(_active_dialogue_npc) and _active_dialogue_npc.has_method("respond_area_report"):
		var rep := str(_active_dialogue_npc.call("respond_area_report"))
		_lbl_dlg_speech.text = "\"%s\"" % rep
	else:
		_lbl_dlg_speech.text = "\"Báo cáo Thủ Trưởng: Khu vực đảm bảo an toàn 100%, mọi hoạt động trực sẵn sàng chiến đấu bình thường!\""
	_refresh_dlg_mind_status()


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.98, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = lbl
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 20 if not lbl.is_empty() else 22, icon_tint)
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


func bind_world_refs(player: Node3D, jeep: Node3D, heli: Node3D) -> void:
	_player_ref = player
	_jeep_ref = jeep
	_heli_ref = heli


func bind_kamaz_ref(truck: Node3D) -> void:
	_kamaz_ref = truck
	if _minimap != null and is_instance_valid(_minimap):
		_minimap.kamaz_active = (_kamaz_ref != null and is_instance_valid(_kamaz_ref))
		if _minimap.kamaz_active and _kamaz_ref.global_position.is_finite():
			_minimap.kamaz_pos = Vector2(_kamaz_ref.global_position.x, _kamaz_ref.global_position.z)


func _on_tablet_button_pressed() -> void:
	var urgent_n := maxi(0, _badge_last_urgent)
	if IslandCommandManager != null and IslandCommandManager.has_method("get_approval_counts"):
		var counts_v: Variant = IslandCommandManager.call("get_approval_counts")
		if counts_v is Dictionary:
			urgent_n = maxi(0, int((counts_v as Dictionary).get("urgent", urgent_n)))
	if urgent_n > 0:
		tablet_requested.emit(4)
		var tab_node: Node = get_parent().get_node_or_null("CommanderTablet") if get_parent() != null else null
		if tab_node != null and is_instance_valid(tab_node) and tab_node.has_method("is_tablet_open") and bool(tab_node.call("is_tablet_open")) and tab_node.has_method("open_approvals_tab"):
			tab_node.call("open_approvals_tab")
	else:
		tablet_requested.emit(1)


func _on_approvals_changed(pending_count: int, urgent_count: int) -> void:
	_apply_tablet_badge_state(pending_count, urgent_count)


func _on_medevac_stage_changed(_stage: int = 0, _label: String = "") -> void:
	_sync_tablet_approval_badge()


func _sync_tablet_approval_badge() -> void:
	var pending := 0
	var urgent := 0
	if IslandCommandManager != null and IslandCommandManager.has_method("get_approval_counts"):
		var counts_v: Variant = IslandCommandManager.call("get_approval_counts")
		if counts_v is Dictionary:
			var counts := counts_v as Dictionary
			pending = int(counts.get("pending", 0))
			urgent = int(counts.get("urgent", 0))
	elif IslandLifeEvents != null and IslandLifeEvents.has_method("has_active_medevac") and bool(IslandLifeEvents.call("has_active_medevac")):
		pending = 1
		urgent = 1
	_apply_tablet_badge_state(pending, urgent)


func _apply_tablet_badge_state(pending_count: int, urgent_count: int) -> void:
	if _tablet_badge_panel == null or _lbl_tablet_badge == null:
		return
	var p := maxi(0, pending_count)
	var u := maxi(0, urgent_count)
	if p == _badge_last_pending and u == _badge_last_urgent:
		return
	_badge_last_pending = p
	_badge_last_urgent = u
	if p <= 0:
		_tablet_badge_panel.visible = false
		return
	_lbl_tablet_badge.text = "9+" if p > 9 else str(p)
	var st := _style_badge_urgent if u > 0 else _style_badge_routine
	_tablet_badge_panel.add_theme_stylebox_override("panel", st)
	_lbl_tablet_badge.add_theme_color_override("font_color", Color(1.0, 0.98, 0.98) if u > 0 else Color(1.0, 0.99, 0.92))
	_tablet_badge_panel.visible = true


func bind_submarine_ref(sub: Node) -> void:
	_sub_ref = sub
	_refresh_sub_interior_bar()


func get_joystick_right_edge_px() -> float:
	if not _touch_controls_enabled:
		return _safe_root.offset_left if _safe_root != null else safe_padding
	return _joystick_default_center.x + _active_joystick_radius()


func register_sibling_hud(hud_layer: CanvasLayer) -> void:
	if hud_layer != null and not _sibling_huds.has(hud_layer):
		_sibling_huds.append(hud_layer)
		if not hud_layer.visibility_changed.is_connected(_on_sibling_hud_visibility_changed):
			hud_layer.visibility_changed.connect(_on_sibling_hud_visibility_changed)


func _on_sibling_hud_visibility_changed() -> void:
	_sync_subtitle_bar_layout()


func _active_joystick_radius() -> float:
	var base_r := 58.0 if _hud_mode == "onboard_walk" else joystick_radius
	return JoystickCustomizerOverlay.compute_joystick_radius(base_r)


func _update_joystick_visibility() -> void:
	if _joystick_overlay == null:
		return
	var no_joy_mode := (_hud_mode == "title" or _hud_mode == "sit_chill" or _hud_mode == "chauffeur" or _hud_mode == "uav" or _hud_mode == "vehicle" or _hud_mode == "submarine")
	var should_show := _touch_controls_enabled and not no_joy_mode and not _tablet_open and not _camera_mode_open and not _defense_console_open and not is_modal_open() and not _minigame_hidden
	_joystick_overlay.visible = (should_show or _mouse_look_active) and not _defense_console_open
	_joystick_overlay.queue_redraw()


func _sync_layer_visibility() -> void:
	var hide_chrome := _camera_mode_open or _tablet_open or _defense_console_open or _minigame_hidden
	if _explore_layer != null:
		_explore_layer.visible = _exploration_visible and not hide_chrome
	if _br_actions_row != null:
		var is_foot := (_hud_mode == "foot")
		var is_onboard := (_hud_mode == "onboard_walk")
		_br_actions_row.visible = (is_foot or is_onboard) and not hide_chrome
		if _btn_call_jeep != null:
			_btn_call_jeep.visible = is_foot and _call_jeep_wanted
		if _btn_salute != null:
			_btn_salute.visible = is_foot
		if _btn_jump != null:
			_btn_jump.visible = is_foot
		if _btn_sprint != null:
			_btn_sprint.visible = is_foot or is_onboard
	if _sit_chill_layer != null:
		_sit_chill_layer.visible = (_hud_mode == "sit_chill") and not hide_chrome and not is_hq_debate_bar_open()
	if _chauffeur_layer != null:
		_chauffeur_layer.visible = (_hud_mode == "chauffeur") and not hide_chrome
	if _toast_layer != null:
		var hide_toast_global := GameState != null and (GameState.title_screen_open or GameState.cinematic_playing)
		_toast_layer.visible = (_bunk_sleep_phase > 0) or (visible and not hide_toast_global and not _minigame_hidden and not _defense_console_open and not _binoculars_open)


func _on_hud_visibility_changed() -> void:
	if not visible:
		_cancel_active_touches()
	_sync_layer_visibility()


func set_binoculars_open(is_open: bool) -> void:
	if _binoculars_open == is_open:
		_sync_layer_visibility()
		return
	_binoculars_open = is_open
	if is_open:
		_cancel_active_touches()
	_sync_layer_visibility()


func set_defense_console_open(is_open: bool) -> void:
	_defense_console_open = is_open
	if is_open:
		_cancel_active_touches()
		_hide_toast_immediately()
	_sync_layer_visibility()
	_update_joystick_visibility()


func set_hud_mode(mode: String) -> void:
	var prev_mode := _hud_mode
	_hud_mode = mode
	_exploration_visible = (mode == "foot")
	if prev_mode != mode or (mode != "foot" and mode != "onboard_walk"):
		_reset_sprint_state()
	if mode == "title" or mode == "sit_chill" or mode == "chauffeur" or mode == "uav" or mode == "vehicle" or mode == "submarine":
		_cancel_active_touches()
	if mode != "chauffeur" and _btn_chauf_hoist != null:
		_btn_chauf_hoist.visible = false
	_sync_layer_visibility()
	if (prev_mode == "onboard_walk") != (mode == "onboard_walk"):
		_recalc_joystick_default_center()
	_sync_flycam_button_visibility()
	_sync_binoculars_button_visibility()
	_refresh_sub_interior_bar()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func set_exploration_hud_active(active: bool) -> void:
	set_hud_mode("foot" if active else "vehicle")


func set_tablet_open(is_open: bool) -> void:
	_tablet_open = is_open
	GameState.tablet_open = is_open
	if is_open:
		_cancel_active_touches()
		GameState.release_mouse_capture()
		_hide_morning_bulletin(false)
		if _subtitle_time_left > 0.0 and not _subtitle_is_urgent:
			_hide_toast_immediately()
	else:
		_update_tablet_badge_dot()
	_sync_layer_visibility()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func open_photo_mode() -> void:
	if GameState.title_screen_open or GameState.cinematic_playing or _tablet_open or _defense_console_open or _binoculars_open or GameState.aircraft_observer_open or is_modal_open() or _minigame_hidden or GameState.modal_open or InteriorManager.is_transitioning:
		return
	_camera_mode_open = true
	if GameState != null:
		GameState.photo_mode_open = true
	_cancel_active_touches()
	GameState.release_mouse_capture()
	_sync_layer_visibility()
	if _photo_overlay != null:
		_photo_overlay.visible = true
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()
	_update_photo_wonder_label()
	photo_mode_opened.emit()


func close_photo_mode() -> void:
	if not _camera_mode_open:
		return
	_camera_mode_open = false
	if GameState != null:
		GameState.photo_mode_open = false
	if _photo_overlay != null:
		_photo_overlay.visible = false
	_sync_layer_visibility()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()
	photo_mode_closed.emit()


func is_photo_mode_open() -> bool:
	return _camera_mode_open


func set_hud_hidden_for_capture(hidden_for_shot: bool) -> void:
	if hidden_for_shot:
		_reset_sprint_state()
	visible = not hidden_for_shot
	_sync_layer_visibility()


func set_camera_mode_label(is_tpp: bool) -> void:
	_player_is_tpp = is_tpp
	if _btn_view != null:
		UIIcons.apply_button_icon(_btn_view, "eye", 20, Color(1.0, 0.88, 0.42) if is_tpp else Color(0.62, 0.94, 1.0))


func set_swimming_indicator(active: bool) -> void:
	_is_swimming = active
	if _pill_swim_box != null:
		_pill_swim_box.visible = active
	_sync_flycam_button_visibility()
	_sync_binoculars_button_visibility()
	_update_top_pill_width()


func set_flycam_button_visible(can_show: bool) -> void:
	_flycam_allowed = can_show
	_sync_flycam_button_visibility()


func _sync_flycam_button_visibility() -> void:
	if _btn_flycam == null:
		return
	_btn_flycam.visible = (_hud_mode == "foot") and not _is_inside_interior and not _is_swimming and _flycam_allowed
	_update_top_pill_width()


func _sync_binoculars_button_visibility() -> void:
	if _btn_binoculars == null:
		return
	_btn_binoculars.visible = (_hud_mode == "foot") and not _is_inside_interior and not _is_swimming


func _on_binoculars_pressed() -> void:
	if _hud_mode != "foot" or _is_inside_interior or _is_swimming:
		return
	if _tablet_open or _camera_mode_open or _defense_console_open or _minigame_hidden or is_modal_open():
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		return
	binoculars_requested.emit()


func _can_sprint_button_be_active() -> bool:
	if _hud_mode != "foot" and _hud_mode != "onboard_walk":
		return false
	if _tablet_open or _camera_mode_open or _defense_console_open or _minigame_hidden or is_modal_open():
		return false
	if GameState != null and GameState.is_gameplay_input_blocked():
		return false
	return true


func _on_sprint_button_down() -> void:
	_sprint_btn_down = true
	_sync_sprint_hold_state()


func _on_sprint_button_up() -> void:
	_sprint_btn_down = false
	_sync_sprint_hold_state()


func _on_sprint_visibility_changed() -> void:
	if _btn_sprint != null and not _btn_sprint.is_visible_in_tree():
		_reset_sprint_state()


func _sync_sprint_hold_state() -> void:
	var want_active := (_sprint_btn_down or _sprint_touch_id != -1) and _can_sprint_button_be_active()
	if want_active != _sprint_hold_emitted:
		_sprint_hold_emitted = want_active
		sprint_toggled.emit(want_active)
	if not want_active:
		_sprint_visual_active = false
		_apply_sprint_button_visual(false)
	else:
		_apply_sprint_button_visual(_sprint_visual_active or _sprint_hold_emitted)


func _reset_sprint_state() -> void:
	var was_emitted := _sprint_hold_emitted
	_sprint_btn_down = false
	_sprint_touch_id = -1
	_sprint_hold_emitted = false
	_sprint_visual_active = false
	if was_emitted:
		sprint_toggled.emit(false)
	_apply_sprint_button_visual(false)


func set_sprint_visual_active(active: bool) -> void:
	_sprint_visual_active = active
	_apply_sprint_button_visual(active)


func _apply_sprint_button_visual(is_active: bool) -> void:
	if _btn_sprint == null:
		return
	var state_i := 1 if is_active else 0
	if _sprint_visual_applied == state_i:
		return
	_sprint_visual_applied = state_i
	var st := _style_btn_sprint_active if is_active else _style_btn
	_btn_sprint.add_theme_stylebox_override("normal", st)
	_btn_sprint.add_theme_stylebox_override("hover", st)
	_btn_sprint.self_modulate = Color(1.0, 0.96, 0.72, 1.0) if is_active else Color.WHITE
	var ico_col := Color(1.0, 0.90, 0.36) if is_active else Color(0.56, 0.96, 1.0)
	UIIcons.apply_button_icon(_btn_sprint, "sprint", 22, ico_col)


func set_interact_prompt(prompt_text: String, show_button: bool) -> void:
	if _btn_interact == null:
		return
	_btn_interact.visible = show_button and not prompt_text.is_empty()
	if _btn_interact.visible:
		_btn_interact.text = prompt_text
		UIIcons.apply_button_icon(_btn_interact, UIIcons.infer_icon_from_text(prompt_text), 18, Color(0.75, 1.0, 0.86))
	_sync_subtitle_bar_layout()


func set_chauffeur_board_prompt(prompt_text: String, show_button: bool) -> void:
	if _btn_chauffeur_board == null:
		return
	_btn_chauffeur_board.visible = show_button and not prompt_text.is_empty()
	if _btn_chauffeur_board.visible:
		_btn_chauffeur_board.text = prompt_text
		var ico := "submarine" if prompt_text.contains("Kilo") else "soldier"
		UIIcons.apply_button_icon(_btn_chauffeur_board, ico, 18, Color(1.0, 0.90, 0.44))
	_sync_subtitle_bar_layout()


func set_call_jeep_visible(show_button: bool, is_calling: bool = false) -> void:
	_call_jeep_wanted = show_button
	if _btn_call_jeep == null:
		return
	_btn_call_jeep.visible = show_button and (_hud_mode == "foot")
	if show_button:
		_btn_call_jeep.text = "Đang Tới..." if is_calling else "Gọi Xe"
		UIIcons.apply_button_icon(_btn_call_jeep, "jeep" if is_calling else "phone", 18, Color(1.0, 0.88, 0.42))


func set_sit_chill_status(status_text: String) -> void:
	_sit_status_base = status_text if not status_text.is_empty() else "Đang ngồi hóng gió ngắm biển Trường Sa · Hồi Thể Lực..."
	_refresh_sit_chill_label()


func _is_hq_meeting_currently_active() -> bool:
	var mgr: Node = _get_meeting_manager()
	if mgr == null or not is_instance_valid(mgr):
		return false
	if mgr.has_method("is_meeting_active") and bool(mgr.call("is_meeting_active")):
		return true
	var act_v: Variant = mgr.get("_active")
	if act_v != null and bool(act_v):
		return true
	var rem_v: Variant = mgr.get("_reminding")
	return rem_v != null and bool(rem_v)


func _refresh_sit_convene_button_label() -> void:
	if _btn_sit_convene == null:
		return
	var safe_w: float = maxf(320.0, _last_safe_w)
	var safe_h: float = maxf(240.0, _last_safe_h)
	var narrow_sit: bool = safe_w < 780.0
	if _is_hq_meeting_currently_active():
		_btn_sit_convene.text = "Chủ trì Họp"
		_btn_sit_convene.custom_minimum_size = Vector2(118.0 if narrow_sit else 150.0, 44.0 if safe_h < 420.0 else 48.0)
	else:
		_btn_sit_convene.text = "Triệu tập Họp" if narrow_sit else "Triệu tập Họp ngay"
		_btn_sit_convene.custom_minimum_size = Vector2(126.0 if narrow_sit else 164.0, 44.0 if safe_h < 420.0 else 48.0)
	_btn_sit_convene.add_theme_font_size_override("font_size", 11 if narrow_sit else 13)


func _on_sit_convene_pressed() -> void:
	if _is_hq_meeting_currently_active():
		open_hq_debate_bar()
	else:
		open_hq_debate_picker()


func set_hq_chairman_idle_convene(active: bool) -> void:
	_hq_chair_idle_convene = active
	if _btn_sit_convene != null:
		_btn_sit_convene.visible = active
		if active:
			_refresh_sit_convene_button_label()
	if _safe_root != null and is_inside_tree():
		_apply_safe_area()


func _refresh_sit_chill_label() -> void:
	if _lbl_sit_status == null:
		return
	_lbl_sit_status.text = "%s  ·  Thể lực %d%%" % [_sit_status_base, int(round(GameState.stamina))]


func set_chauffeur_profile(dest_defs: Array, exit_label: String = "Xuống Xe", header_title: String = "") -> void:
	if _chauffeur_dest_grid == null:
		return
	var use_defs: Array = dest_defs if not dest_defs.is_empty() else DEFAULT_CHAUFFEUR_DEST_DEFS
	for b in _chauffeur_dest_btns:
		if b != null and is_instance_valid(b):
			if b.get_parent() != null:
				b.get_parent().remove_child(b)
			b.queue_free()
	_chauffeur_dest_btns.clear()
	_chauffeur_active_dest = -1

	var first_icon := ""
	for i in range(use_defs.size()):
		var idx := i
		var entry: Variant = use_defs[i]
		var lbl := ""
		var ico := "gps"
		if entry is Array:
			var arr := entry as Array
			if arr.size() >= 1:
				lbl = str(arr[0])
			if arr.size() >= 2:
				ico = str(arr[1])
		elif entry is Dictionary:
			var d := entry as Dictionary
			lbl = str(d.get("short", d.get("label", d.get("name", ""))))
			ico = str(d.get("icon", "gps"))
		else:
			lbl = str(entry)
		if i == 0:
			first_icon = ico
		var b := _make_btn(lbl, Vector2(78, 48), _style_btn, Color(0.95, 0.99, 1.0), ico, Color(0.75, 0.95, 1.0))
		b.name = "BtnChauffeurDest_%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: chauffeur_dest_selected.emit(idx))
		_chauffeur_dest_grid.add_child(b)
		_chauffeur_dest_btns.append(b)

	_chauffeur_exit_full_label = exit_label if not exit_label.is_empty() else "Xuống Xe"
	if _btn_chauf_exit != null:
		_btn_chauf_exit.text = _chauffeur_exit_full_label
	if _lbl_chauffeur_status != null:
		if not header_title.is_empty():
			_lbl_chauffeur_status.text = header_title
		elif dest_defs.is_empty():
			_lbl_chauffeur_status.text = "Ghế Phụ UAZ-469 · Công vụ Hùng chờ lệnh điểm đến"
	var h_lo := (header_title + " " + exit_label).to_lower()
	var is_marine := (first_icon == "csb" or first_icon == "boat" or h_lo.contains("xuồng") or h_lo.contains("rhib") or h_lo.contains("thủy thủ"))
	if _ico_chauffeur != null and UIIcons != null:
		UIIcons.set_icon_rect(_ico_chauffeur, "boat" if is_marine else "jeep", Color(1.0, 0.58, 0.26) if is_marine else Color(0.76, 0.96, 0.42))
	if not is_marine and _btn_chauf_hoist != null:
		_btn_chauf_hoist.visible = false
	if _safe_root != null and is_inside_tree():
		_apply_safe_area()


func set_chauffeur_hoist_visible(can_hoist: bool) -> void:
	if _btn_chauf_hoist == null:
		return
	var want := can_hoist and (_hud_mode == "chauffeur")
	if _btn_chauf_hoist.visible != want:
		_btn_chauf_hoist.visible = want
		if _safe_root != null and is_inside_tree():
			_apply_chauffeur_top_layout()


func set_chauffeur_status(status_text: String, active_dest_idx: int = -1) -> void:
	if _lbl_chauffeur_status != null and not status_text.is_empty():
		_lbl_chauffeur_status.text = status_text
	if active_dest_idx != _chauffeur_active_dest:
		_chauffeur_active_dest = active_dest_idx
		for i in range(_chauffeur_dest_btns.size()):
			var b := _chauffeur_dest_btns[i]
			if b != null:
				var st := _style_modal_btn_hi if i == _chauffeur_active_dest else _style_btn
				b.add_theme_stylebox_override("normal", st)
				b.add_theme_stylebox_override("hover", st)


func trigger_photo_flash() -> void:
	if _photo_flash_rect == null:
		return
	_photo_flash_alpha = 0.72
	_photo_flash_rect.color = Color(1.0, 1.0, 1.0, _photo_flash_alpha)
	_photo_flash_rect.visible = true


func _start_bunk_sleep_transition(hr: float, tmsg: String) -> void:
	_pending_bunk_sleep_journal.clear()
	if _bunk_sleep_fade_rect == null or _bunk_sleep_phase != 0:
		_commit_bunk_sleep(hr, tmsg)
		return
	_bunk_sleep_target_hr = hr
	_bunk_sleep_toast = tmsg
	_bunk_sleep_phase = 1
	_bunk_sleep_timer = 0.0
	_bunk_sleep_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_bunk_sleep_fade_rect.visible = true
	if _toast_layer != null:
		_toast_layer.visible = true
	if AudioManager != null and AudioManager.has_method("play_family_affection_chime"):
		AudioManager.call("play_family_affection_chime")


func _commit_bunk_sleep(hr: float, tmsg: String) -> void:
	var will_be_new_day: bool = false
	if GameState != null:
		will_be_new_day = (fposmod(hr, 24.0) <= GameState.time_of_day)

	var journal_entry: Dictionary = {}
	var dl: Node = get_node_or_null("/root/DailyLifeDirector")
	if will_be_new_day and dl != null and is_instance_valid(dl) and dl.has_method("build_and_store_end_of_day_journal"):
		var jv: Variant = dl.call("build_and_store_end_of_day_journal")
		if jv is Dictionary and not (jv as Dictionary).is_empty():
			journal_entry = (jv as Dictionary).duplicate(true)

	var advanced_new_day: bool = will_be_new_day
	if GameState != null and GameState.has_method("advance_time_with_sleep"):
		advanced_new_day = bool(GameState.call("advance_time_with_sleep", hr))
	elif GameState != null:
		GameState.set_time_hours(hr)
	if GameState != null:
		GameState.set_stamina(100.0)

	if (will_be_new_day or advanced_new_day) and journal_entry.is_empty():
		if dl == null or not is_instance_valid(dl):
			dl = get_node_or_null("/root/DailyLifeDirector")
		if dl != null and is_instance_valid(dl) and dl.has_method("build_and_store_end_of_day_journal"):
			var jv2: Variant = dl.call("build_and_store_end_of_day_journal")
			if jv2 is Dictionary and not (jv2 as Dictionary).is_empty():
				journal_entry = (jv2 as Dictionary).duplicate(true)

	if SaveManager != null:
		SaveManager.auto_save("sleep")
	show_toast(tmsg + " (Đã tự động lưu!)", 4.4, "save", "player")

	if not journal_entry.is_empty():
		if _bunk_sleep_phase > 0:
			_pending_bunk_sleep_journal = journal_entry
		else:
			call_deferred("show_end_of_day_journal", journal_entry)


func _hide_toast_immediately() -> void:
	_subtitle_time_left = 0.0
	_subtitle_enter_t = 1.0
	_subtitle_is_urgent = false
	if _subtitle_panel != null:
		_subtitle_panel.visible = false
		_subtitle_panel.modulate.a = 1.0


func suppress_toasts_this_frame() -> void:
	_suppress_toast_frame = Engine.get_process_frames()


func _find_visible_sibling_hud(hud_kind: String) -> CanvasLayer:
	for sh: CanvasLayer in _sibling_huds:
		if sh == null or not is_instance_valid(sh) or not sh.visible:
			continue
		if hud_kind == "hq179" and sh is HQ179HUD:
			return sh
		if hud_kind == "csb8002" and sh is CSB8002HUD:
			return sh
	return null


func _sync_subtitle_bar_layout() -> void:
	if _subtitle_panel == null:
		return
	var safe_w := maxf(320.0, _last_safe_w)
	var safe_h := maxf(240.0, _last_safe_h)
	var toast_origin_x := _toast_safe_root.offset_left if _toast_safe_root != null else 0.0
	var toast_origin_y := _toast_safe_root.offset_top if _toast_safe_root != null else 0.0
	var target_top := 54.0
	var anchor_bottom := false
	var free_l := 12.0
	var free_r := safe_w - 12.0
	var want_w := minf(540.0, safe_w * 0.62)

	var bottom_panel_active := is_npc_dialogue_open() or is_pet_dog_menu_open() or is_hq_debate_bar_open()
	var bottom_overlay_active := (not bottom_panel_active) and (_tablet_open or is_modal_open() or (GameState != null and (GameState.tablet_open or GameState.modal_open)))
	var has_gps_pill := (GameState != null and GameState.gps_active)
	var clearing_bulletin := false
	if bottom_overlay_active:
		# Anchors urgent Toast cleanly clear of Modal/Tablet bottom border (and above ECDIS AIS card on Tab 0)
		anchor_bottom = true
		target_top = -18.0
		if _modal_panel != null and _modal_panel.visible:
			var modal_bot_gap := (safe_h * 0.5) - _modal_panel.offset_bottom
			target_top = -10.0 if modal_bot_gap >= 46.0 else -22.0
		var tab_node: Node = get_parent().get_node_or_null("CommanderTablet") if get_parent() != null else null
		if tab_node != null and (tab_node is CanvasLayer) and (tab_node as CanvasLayer).visible and int(tab_node.get("_active_tab")) == 0:
			var card_ctrl := tab_node.get("_map_action_card") as Control
			if card_ctrl != null and card_ctrl.visible:
				var card_h := maxf(card_ctrl.size.y, card_ctrl.get_combined_minimum_size().y)
				target_top = -(maxf(card_h, 96.0) + 18.0)
		free_l = 16.0
		free_r = safe_w - 16.0
		want_w = clampf(safe_w * 0.78, 220.0, 560.0)
	elif _camera_mode_open:
		# Clears CameraPhotoOverlay wonder_pill (offset_top 8..48)
		target_top = 54.0
		free_l = 12.0
		free_r = safe_w - 12.0
		want_w = clampf(safe_w * 0.72, 220.0, 540.0)
	elif _hud_mode == "sit_chill":
		target_top = 8.0
		free_l = 12.0
		free_r = safe_w - 12.0
		want_w = clampf(safe_w * 0.76, 220.0, 560.0)
	elif _hud_mode == "chauffeur":
		target_top = 56.0
		free_l = 12.0
		free_r = safe_w - 12.0
		want_w = clampf(safe_w * 0.72, 220.0, 540.0)
	elif _hud_mode == "vehicle":
		# Clears HeadingTape (0..44 + optional 16px GPS pill), TopRightBar (0..52), and left TruckCargoStatusPill
		target_top = 66.0 if has_gps_pill else 54.0
		free_l = 266.0 if safe_w >= 860.0 else 228.0
		free_r = safe_w - 12.0
		free_l = minf(free_l, maxf(12.0, free_r - 180.0))
		want_w = minf(520.0, maxf(180.0, free_r - free_l))
	elif _hud_mode == "submarine" or _hud_mode == "onboard_walk":
		var hq_hud := _find_visible_sibling_hud("hq179")
		var csb_hud := _find_visible_sibling_hud("csb8002") if hq_hud == null else null
		if hq_hud != null:
			# HQ-179 dedicated clearance: sit strictly below 2-row TopRightCluster (<= 82px -> >= 84px)
			# and right of live 1-col / 2-col _ops_grid -> 0px overlap with both 415px Row 2 & _ops_grid!
			target_top = 84.0
			var hq_tr := hq_hud.get("_top_right_root") as Control
			if hq_tr != null and hq_tr.is_visible_in_tree():
				var tr_bot_local := (hq_tr.get_global_rect().end.y - toast_origin_y) if hq_tr.size.y > 1.0 else hq_tr.offset_bottom
				target_top = maxf(target_top, tr_bot_local + 4.0)
			var hq_comp := hq_hud.get("_compartment_pill") as Control
			if hq_comp != null and hq_comp.is_visible_in_tree():
				var comp_bot_local := (hq_comp.get_global_rect().end.y - toast_origin_y) if hq_comp.size.y > 1.0 else hq_comp.offset_bottom
				target_top = maxf(target_top, comp_bot_local + 6.0)
			var hq_left := 128.0 if _hud_mode == "onboard_walk" else (226.0 if safe_w < 760.0 else (284.0 if safe_h < 380.0 else 212.0))
			var hq_ops := hq_hud.get("_ops_grid") as Control
			if hq_ops != null and hq_ops.is_visible_in_tree():
				var ops_r_local := (hq_ops.get_global_rect().end.x - toast_origin_x) if hq_ops.size.x > 1.0 else hq_ops.offset_right
				if ops_r_local > 1.0:
					hq_left = maxf(hq_left, ops_r_local + 10.0)
			free_r = safe_w - 12.0
			free_l = minf(hq_left, maxf(12.0, free_r - 180.0))
			want_w = minf(460.0, maxf(180.0, free_r - free_l))
		elif csb_hud != null:
			# CSB 8002 dedicated clearance: clear top-center _btn_onboard_interact Y[52..102] when safe_w >= 880,
			# plus live RightTacticalStack (>= 248px) and left AuxOpsBar!
			if _hud_mode == "onboard_walk" and safe_w >= 880.0:
				target_top = 108.0
				var csb_ob := csb_hud.get("_btn_onboard_interact") as Control
				if csb_ob != null and csb_ob.is_visible_in_tree() and csb_ob.anchor_top < 0.5 and csb_ob.size.y > 1.0:
					target_top = maxf(target_top, (csb_ob.get_global_rect().end.y - toast_origin_y) + 6.0)
			else:
				target_top = 66.0 if has_gps_pill else (52.0 if safe_h >= 340.0 else 50.0)
			free_r = safe_w - 252.0
			var csb_rs := csb_hud.get("_right_stack") as Control
			if csb_rs != null and csb_rs.is_visible_in_tree() and csb_rs.size.x > 1.0:
				free_r = minf(free_r, (csb_rs.get_global_rect().position.x - toast_origin_x) - 8.0)
			var csb_left := 244.0 if safe_w >= 860.0 else (212.0 if safe_w >= 680.0 else 176.0)
			var csb_aux := csb_hud.get("_aux_ops_bar") as Control
			if csb_aux != null and csb_aux.is_visible_in_tree() and csb_aux.size.x > 1.0:
				csb_left = maxf(csb_left, (csb_aux.get_global_rect().end.x - toast_origin_x) + 8.0)
			free_l = minf(csb_left, maxf(12.0, free_r - 180.0))
			want_w = minf(440.0, maxf(180.0, free_r - free_l))
		else:
			# Kilo 636 SubmarineHUD (and generic fallback): clears HeadingTape (+ optional GPS pill), right tactical stack (>= 248px), and left pill
			target_top = 66.0 if has_gps_pill else (52.0 if safe_h >= 340.0 else 50.0)
			free_r = safe_w - 248.0
			var left_clear := 244.0 if safe_w >= 860.0 else (212.0 if safe_w >= 680.0 else 176.0)
			free_l = minf(left_clear, maxf(12.0, free_r - 180.0))
			want_w = minf(420.0, maxf(180.0, free_r - free_l))
	elif _hud_mode == "uav":
		if GameState != null and GameState.aircraft_observer_open:
			target_top = 66.0
			free_l = 16.0
			free_r = safe_w - 16.0
			want_w = minf(540.0, safe_w * 0.72)
		else:
			target_top = 48.0
			free_l = 16.0
			free_r = safe_w - 168.0
			want_w = minf(500.0, maxf(180.0, free_r - free_l))
	else:
		# Foot exploration: clears TopStatusPill and reserves 218px (safe_h >= 356) / 194px (safe_h < 356)
		# on the right for BOTH RotatingMinimap AND BtnBinoculars (0px overlap!)
		if _sub_interior_bar != null and _sub_interior_bar.visible and safe_w < 960.0:
			target_top = 106.0
		else:
			target_top = 54.0
		var right_reserve := 218.0 if safe_h >= 356.0 else 194.0
		free_l = 12.0
		free_r = safe_w - right_reserve
		want_w = minf(540.0, maxf(180.0, safe_w * 0.56))

	if not anchor_bottom and _explore_layer != null and _explore_layer.visible and _morning_bulletin_panel != null and is_instance_valid(_morning_bulletin_panel) and _morning_bulletin_panel.visible:
		var mb_max_h: float = maxf(120.0, minf(240.0, safe_h - 140.0))
		var mb_h: float = maxf(_morning_bulletin_panel.size.y, _morning_bulletin_panel.get_combined_minimum_size().y)
		if mb_h < 1.0:
			mb_h = minf(185.0, mb_max_h)
		else:
			mb_h = minf(mb_h, mb_max_h)
		var mb_bot_y: float = _morning_bulletin_panel.offset_top + mb_h
		target_top = maxf(target_top, minf(mb_bot_y + 8.0, maxf(54.0, safe_h - 86.0)))
		clearing_bulletin = true

	var avail_w := maxf(160.0, free_r - free_l)
	var toast_w := minf(want_w, avail_w)
	var ideal_l := (safe_w - toast_w) * 0.5
	var final_l := clampf(ideal_l, free_l, maxf(free_l, free_r - toast_w))

	_subtitle_anchor_bottom = anchor_bottom
	_subtitle_clearing_bulletin = clearing_bulletin
	_subtitle_target_top = target_top
	_subtitle_panel.anchor_left = 0.0
	_subtitle_panel.anchor_right = 0.0
	_subtitle_panel.anchor_top = 1.0 if anchor_bottom else 0.0
	_subtitle_panel.anchor_bottom = 1.0 if anchor_bottom else 0.0
	_subtitle_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if anchor_bottom else Control.GROW_DIRECTION_END
	_subtitle_panel.offset_left = final_l
	_subtitle_panel.offset_right = final_l + toast_w
	if _subtitle_enter_t >= 1.0:
		_subtitle_panel.offset_top = target_top
		_subtitle_panel.offset_bottom = target_top
	else:
		var inv_t := 1.0 - _subtitle_enter_t
		var ease_out := 1.0 - inv_t * inv_t * inv_t
		var cur_y := (target_top + TOAST_SLIDE_PX * (1.0 - ease_out)) if anchor_bottom else (target_top - TOAST_SLIDE_PX * (1.0 - ease_out))
		_subtitle_panel.offset_top = cur_y
		_subtitle_panel.offset_bottom = cur_y
	if _lbl_subtitle != null:
		var want_fs := 12 if safe_w < 740.0 else 13
		if _subtitle_font_sz != want_fs:
			_subtitle_font_sz = want_fs
			_lbl_subtitle.add_theme_font_size_override("font_size", want_fs)


func _should_display_toast_banner(msg: String, source: String) -> bool:
	var src: String = source.strip_edges().to_lower()
	if QUIET_TOAST_PRIORITY_SOURCES.has(src):
		return true
	if src == "ambient":
		return false
	var clean_msg: String = msg.strip_edges()
	for pref: String in QUIET_TOAST_PRIORITY_PREFIXES:
		if clean_msg.begins_with(pref):
			return true
	return false


func show_toast(msg: String, duration: float = 3.2, icon_id: String = "", source: String = "system") -> void:
	if msg.is_empty():
		return
	if not _should_display_toast_banner(msg, source):
		var dld := _get_daily_life_director()
		if dld != null and dld.has_method("add_command_log"):
			dld.call("add_command_log", "system", msg, true)
		_update_tablet_badge_dot()
		return
	if _minigame_hidden or _defense_console_open or (GameState != null and GameState.cinematic_playing) or _subtitle_panel == null or _lbl_subtitle == null:
		return
	var is_urgent := (source == "urgent_alert")
	if GameState != null and GameState.title_screen_open and not is_urgent:
		return
	if _suppress_toast_frame == Engine.get_process_frames() and not is_urgent:
		return
	var modal_or_tablet_open: bool = is_modal_open() or _tablet_open or (GameState != null and (GameState.tablet_open or GameState.modal_open))
	if modal_or_tablet_open and not is_urgent:
		var dld_q := _get_daily_life_director()
		if dld_q != null and dld_q.has_method("add_command_log"):
			var log_cat: String = source.strip_edges().to_lower()
			if log_cat.is_empty():
				log_cat = "system"
			dld_q.call("add_command_log", log_cat, msg, false)
		_update_tablet_badge_dot()
		return
	if not is_urgent and _explore_layer != null and _explore_layer.visible and _morning_bulletin_panel != null and is_instance_valid(_morning_bulletin_panel) and _morning_bulletin_panel.visible and _last_safe_h < 340.0:
		var dld_b := _get_daily_life_director()
		if dld_b != null and dld_b.has_method("add_command_log"):
			var log_cat_b: String = source.strip_edges().to_lower()
			if log_cat_b.is_empty():
				log_cat_b = "system"
			dld_b.call("add_command_log", log_cat_b, msg, false)
		_update_tablet_badge_dot()
		return
	if is_npc_dialogue_open():
		if not is_urgent:
			return
		if _lbl_dlg_speech != null:
			var clean_msg := msg.strip_edges().trim_prefix("\"").trim_suffix("\"").strip_edges()
			var clean_dlg := _lbl_dlg_speech.text.strip_edges().trim_prefix("\"").trim_suffix("\"").strip_edges()
			if not clean_msg.is_empty() and not clean_dlg.is_empty() and (clean_msg == clean_dlg or (clean_msg.length() >= 12 and clean_dlg.length() >= 12 and (clean_dlg.contains(clean_msg) or clean_msg.contains(clean_dlg)))):
				return
	_subtitle_is_urgent = is_urgent
	_lbl_subtitle.text = msg
	_subtitle_panel.add_theme_stylebox_override("panel", _style_toast_urgent if is_urgent else _style_toast)
	_lbl_subtitle.add_theme_color_override("font_color", Color(1.0, 0.92, 0.90) if is_urgent else Color(1.0, 0.96, 0.84))
	if _ico_subtitle != null and UIIcons != null:
		var use_id := icon_id if not icon_id.is_empty() else UIIcons.infer_icon_from_text(msg)
		var ico_tint := Color(1.0, 0.42, 0.34) if is_urgent else Color(1.0, 0.88, 0.42)
		if not is_urgent:
			if use_id == "warning" or use_id == "sos":
				ico_tint = Color(1.0, 0.46, 0.36)
			elif use_id == "check":
				ico_tint = Color(0.42, 0.98, 0.66)
			elif use_id in ["submarine", "csb", "ship", "radar", "sonar", "uav", "rain", "storm"]:
				ico_tint = Color(0.45, 0.92, 1.0)
		UIIcons.set_icon_rect(_ico_subtitle, use_id, ico_tint)
	_subtitle_time_left = maxf(duration, 1.8)
	_subtitle_enter_t = 0.0
	_sync_subtitle_bar_layout()
	var start_y := (_subtitle_target_top + TOAST_SLIDE_PX) if _subtitle_anchor_bottom else (_subtitle_target_top - TOAST_SLIDE_PX)
	_subtitle_panel.offset_top = start_y
	_subtitle_panel.offset_bottom = start_y
	_subtitle_panel.modulate.a = 0.0
	_subtitle_panel.visible = true


func set_minigame_hidden(hidden: bool) -> void:
	_minigame_hidden = hidden
	if hidden:
		_reset_sprint_state()
	visible = not hidden
	_sync_layer_visibility()
	if hidden:
		_hide_toast_immediately()


func set_interior_mode(inside: bool) -> void:
	_is_inside_interior = inside
	_reset_sprint_state()
	close_npc_dialogue()
	close_pet_dog_menu()
	close_modal()
	_sync_flycam_button_visibility()
	_sync_binoculars_button_visibility()
	_refresh_sub_interior_bar()
	_refresh_pill_text()


func is_modal_open() -> bool:
	return (_modal_panel != null and _modal_panel.visible) or is_hq_debate_bar_open() or is_npc_dialogue_open() or is_pet_dog_menu_open()


func is_ui_blocking_input() -> bool:
	return _tablet_open or is_modal_open() or _camera_mode_open or _defense_console_open or GameState.title_screen_open or GameState.cinematic_playing


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if not (ctrl is ScrollBar):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


func close_modal() -> void:
	if is_hq_debate_bar_open():
		close_hq_debate_bar(true)
	if _modal_panel == null:
		return
	var prev_id := _active_modal_id
	_active_modal_id = ""
	_meeting_step = 1
	_meeting_selected_dir_idx = 0
	_meeting_conclude_res.clear()
	_clear_atc_modal_refs()
	_clear_hq_c4isr_modal_refs()
	_modal_panel.visible = false
	if GameState != null:
		GameState.pop_modal("exploration_modal")
	if _modal_dimmer != null:
		_modal_dimmer.visible = false
	for c in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()
	_update_modal_panel_bounds()
	_update_debate_bar_bounds()
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()
	if not prev_id.is_empty():
		modal_closed.emit(prev_id)


func _update_modal_panel_bounds() -> void:
	if _modal_panel == null:
		return
	var safe_w: float = maxf(320.0, _last_safe_w)
	var safe_h: float = maxf(240.0, _last_safe_h)
	var want_hw: float = 340.0 if _active_modal_id == "hq_meeting_console" else (332.0 if (_active_modal_id == "desk_inbox_overlay" or _active_modal_id == "end_of_day_journal" or _active_modal_id.begins_with("family_interactive_")) else 290.0)
	var want_hh: float = 265.0 if _active_modal_id == "hq_meeting_console" else (246.0 if (_active_modal_id == "desk_inbox_overlay" or _active_modal_id == "end_of_day_journal" or _active_modal_id.begins_with("family_interactive_")) else 210.0)
	var pad_x: float = 16.0 if safe_w < 720.0 else 24.0
	var pad_y: float = 14.0 if safe_h < 420.0 else 24.0
	var modal_hw: float = minf(want_hw, (safe_w - pad_x) * 0.5)
	var modal_hh: float = minf(want_hh, (safe_h - pad_y) * 0.5)
	_modal_panel.offset_left = -modal_hw
	_modal_panel.offset_right = modal_hw
	_modal_panel.offset_top = -modal_hh
	_modal_panel.offset_bottom = modal_hh


func _format_meeting_hour_hm(hour_val: float) -> String:
	var wrapped: float = fposmod(hour_val, 24.0)
	var total_mins: int = int(floor(wrapped * 60.0 + 0.001)) % 1440
	var hh: int = int(total_mins / 60)
	var mm: int = total_mins % 60
	return "%02d:%02d" % [hh, mm]


func _resolve_meeting_attendee_names(attendee_ids: Array) -> PackedStringArray:
	var lookup: Dictionary = {}
	if IslandCommandManager != null and IslandCommandManager.has_method("get_personnel_roster"):
		var rv: Variant = IslandCommandManager.call("get_personnel_roster", "all")
		if rv is Array:
			for item_v: Variant in (rv as Array):
				if item_v is Dictionary:
					var d: Dictionary = item_v as Dictionary
					var nid: String = str(d.get("npc_id", ""))
					if not nid.is_empty():
						var dname: String = str(d.get("display_name", nid))
						var rtitle: String = str(d.get("role_title", ""))
						lookup[nid] = ("%s (%s)" % [dname, rtitle]) if not rtitle.is_empty() else dname
	var fallback_names: Dictionary = {
		"cmd_pol": "Chính ủy Đảo",
		"cmd_cos": "Phó CHT / Tham mưu trưởng",
		"cmd_dpol": "Phó Chính ủy Đảo",
		"cmd_dlog": "Phó CHT Hậu cần - Kỹ thuật",
		"cmd_pol_chief": "Chủ nhiệm Chính trị",
		"cmd_ops": "Trưởng ban Tác chiến",
		"hq_personnel": "Trợ lý Quân lực",
		"cmd_log": "Chủ nhiệm Hậu cần",
		"hq_c4isr": "Trưởng ban TT-C4ISR",
		"hq_duty_off": "Trực ban Sở Chỉ Huy",
		"hq179_cpt": "Thuyền trưởng Kỳ Hạm HQ-179",
		"hq179_pol": "Chính trị viên HQ-179",
		"csb8002_cpt": "Thuyền trưởng CSB 8002",
		"csb8002_pol": "Chính trị viên CSB 8002",
		"csb8005_cpt": "Thuyền trưởng CSB 8005",
		"csb8005_pol": "Chính trị viên CSB 8005",
		"sub_6": "Chỉ huy Tàu ngầm Kilo 636",
		"pil_su30_8581_1": "Phi đội trưởng Su-30MK2",
		"pil_ec225_1": "Cơ trưởng Trực thăng EC-225",
	}
	var out: PackedStringArray = PackedStringArray()
	for id_v: Variant in attendee_ids:
		var aid: String = str(id_v).strip_edges()
		if aid.is_empty():
			continue
		if lookup.has(aid):
			out.append(str(lookup[aid]))
		elif fallback_names.has(aid):
			out.append(str(fallback_names[aid]))
		else:
			out.append(aid)
	return out


func _render_hq_meeting_console() -> void:
	if _modal_body_vbox == null:
		return
	for c: Node in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()

	var mgr: Node = _get_meeting_manager()
	var time_s: String = GameState.get_time_string() if GameState != null else "06:45"
	var cal_full: String = GameState.get_full_calendar_string() if (GameState != null and GameState.has_method("get_full_calendar_string")) else "Thứ 2, 04/05/2026 (Ngày 1)"
	var cmd_titled: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Đại tá Quốc Thông"

	if mgr == null or not is_instance_valid(mgr):
		_lbl_modal_title.text = "PHÒNG HỌP TẦNG 2 · SỞ CHỈ HUY TRƯỜNG SA"
		_lbl_modal_subtitle.text = "%s · %s" % [time_s, cal_full]
		var err_lbl: Label = Label.new()
		err_lbl.text = "Hệ thống điều phối Phòng Họp Tầng 2 đang khởi động, vui lòng thử lại sau giây lát."
		err_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		err_lbl.add_theme_font_size_override("font_size", 13)
		_modal_body_vbox.add_child(err_lbl)
		_apply_scroll_pass_filters(_modal_body_vbox)
		if _modal_scroll != null:
			_modal_scroll.scroll_vertical = 0
			TouchScrollGuard.refresh_children(_modal_scroll)
		return

	var mstate_v: Variant = mgr.call("get_meeting_state") if mgr.has_method("get_meeting_state") else {}
	var mstate: Dictionary = mstate_v as Dictionary if mstate_v is Dictionary else {}
	var is_active: bool = bool(mstate.get("active", false))
	var is_reminding: bool = bool(mstate.get("reminding", false))
	var cd_left: float = float(mstate.get("cooldown_left", 0.0))

	# Step 3 Conclusion view remains visible right after conclude_meeting() transitions manager to idle!
	if _meeting_step == 3 and not _meeting_conclude_res.is_empty():
		_render_hq_meeting_step3(mgr, cmd_titled, time_s, cal_full)
		_apply_scroll_pass_filters(_modal_body_vbox)
		if _modal_scroll != null:
			_modal_scroll.scroll_vertical = 0
			TouchScrollGuard.refresh_children(_modal_scroll)
		return

	# Idle state: allow immediate manual summon of any of the 3 official meeting types
	if not is_active and not is_reminding:
		_meeting_step = 1
		_lbl_modal_title.text = "PHÒNG HỌP TẦNG 2 · SỞ CHỈ HUY TRƯỜNG SA"
		_lbl_modal_subtitle.text = "%s · %s  |  Chủ tọa: %s · Hiện chưa có phiên họp — Triệu tập ngay:" % [time_s, cal_full, cmd_titled]

		if cd_left > 0.1:
			var cd_card: PanelContainer = PanelContainer.new()
			cd_card.add_theme_stylebox_override("panel", _style_modal_btn)
			var cd_lbl: Label = Label.new()
			cd_lbl.text = "Các chỉ huy vừa hoàn tất phiên trước — vui lòng chờ %d giây để triệu tập phiên mới." % maxi(1, int(ceilf(cd_left)))
			cd_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cd_lbl.add_theme_font_size_override("font_size", 12)
			cd_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
			cd_card.add_child(cd_lbl)
			_modal_body_vbox.add_child(cd_card)

		var summon_defs: Array[Dictionary] = [
			{
				"type": "daily_briefing",
				"icon": "clipboard",
				"tint": Color(0.46, 0.94, 1.0),
				"title": "Triệu Tập Ngay: Họp Giao Ban Đảo Trường Sa",
				"desc": "10 sĩ quan Ban Chỉ Huy & Tham mưu · Khung 1.5g · Buff Tuần tra / Tiết kiệm -30% Dầu DO / SAR 115",
			},
			{
				"type": "party_committee",
				"icon": "star",
				"tint": Color(1.0, 0.86, 0.34),
				"title": "Triệu Tập Ngay: Hội Nghị Đảng Ủy / Sinh Hoạt Cấp Ủy",
				"desc": "10 đồng chí Đảng ủy & Chính trị viên tàu · Khung 1.5g · Thi đua thăng hàm / Lá chắn tinh thần",
			},
			{
				"type": "joint_ops_briefing",
				"icon": "radar",
				"tint": Color(0.46, 1.0, 0.72),
				"title": "Triệu Tập Ngay: Họp Hiệp Đồng Tác Chiến Hải - Không Quân",
				"desc": "14 chỉ huy HQ-179, CSB 8002/8005, Kilo 636, Su-30MK2 & EC-225 · Quét Radar / SAR / Hậu cần",
			},
		]
		for sdef: Dictionary in summon_defs:
			var cap_type: String = str(sdef["type"])
			var b_sum: Button = _make_btn(
				"%s\n%s" % [str(sdef["title"]), str(sdef["desc"])],
				Vector2(0.0, 56.0),
				_style_modal_btn_hi if cap_type == "joint_ops_briefing" else _style_modal_btn,
				Color(0.95, 0.99, 1.0),
				str(sdef["icon"]),
				sdef["tint"] as Color
			)
			b_sum.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b_sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_sum.add_theme_font_size_override("font_size", 12)
			b_sum.disabled = (cd_left > 0.1)
			b_sum.pressed.connect(func() -> void:
				var mm: Node = _get_meeting_manager()
				if mm == null or not mm.has_method("summon_manual_meeting"):
					return
				var sres_v: Variant = mm.call("summon_manual_meeting", cap_type)
				var sres: Dictionary = sres_v as Dictionary if sres_v is Dictionary else {}
				if bool(sres.get("ok", false)):
					_meeting_step = 1
					_meeting_selected_dir_idx = 0
					_meeting_conclude_res.clear()
					_render_hq_meeting_console()
				else:
					var t_s: String = str(sres.get("toast", ""))
					if not t_s.is_empty():
						show_toast(t_s, 4.2, "warning", "player")
					_render_hq_meeting_console()
			)
			_modal_body_vbox.add_child(b_sum)

		var buffs_v: Variant = mstate.get("active_buffs", {})
		var buffs_d: Dictionary = buffs_v as Dictionary if buffs_v is Dictionary else {}
		var info_card: PanelContainer = PanelContainer.new()
		info_card.add_theme_stylebox_override("panel", _style_modal_btn)
		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.add_theme_constant_override("separation", 4)
		info_card.add_child(info_vb)
		var sched_lbl: Label = Label.new()
		sched_lbl.text = "Lịch định kỳ: T2/T4/T6 07:30 Giao Ban | T6 & mùng 1/15 14:00 Đảng Ủy | T4 14:00 & Bão >= C2 Hiệp Đồng."
		sched_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sched_lbl.add_theme_font_size_override("font_size", 11)
		sched_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
		info_vb.add_child(sched_lbl)
		if not buffs_d.is_empty():
			var b_parts: PackedStringArray = PackedStringArray()
			for bk_v: Variant in buffs_d.keys():
				var bv: Variant = buffs_d[bk_v]
				if bv is Dictionary:
					var b_ent: Dictionary = bv as Dictionary
					b_parts.append("%s (hết Ngày %d)" % [str(b_ent.get("label", bk_v)), int(b_ent.get("expires_day", 1))])
			var buff_lbl: Label = Label.new()
			buff_lbl.text = "Nghị quyết đang hiệu lực: %s" % " | ".join(b_parts)
			buff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			buff_lbl.add_theme_font_size_override("font_size", 11)
			buff_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.76))
			info_vb.add_child(buff_lbl)
		_modal_body_vbox.add_child(info_card)

		_apply_scroll_pass_filters(_modal_body_vbox)
		if _modal_scroll != null:
			_modal_scroll.scroll_vertical = 0
			TouchScrollGuard.refresh_children(_modal_scroll)
		return

	# Active or Reminding Meeting -> 3-Step Presiding Wizard
	var rep_v: Variant = mgr.call("get_meeting_briefing_report") if mgr.has_method("get_meeting_briefing_report") else {}
	var report: Dictionary = rep_v as Dictionary if rep_v is Dictionary else {}
	var m_title: String = str(report.get("title", mstate.get("title", "Họp Sở Chỉ Huy Trường Sa")))
	var m_cal: String = str(report.get("calendar_label", cal_full))
	var start_s: String = _format_meeting_hour_hm(float(mstate.get("start_hour", 7.5)))
	var end_s: String = _format_meeting_hour_hm(float(mstate.get("end_hour", 8.5)))

	_lbl_modal_title.text = "CHỦ TRÌ · %s" % m_title.to_upper()
	_lbl_modal_subtitle.text = "%s · %s (%s - %s)  |  Chủ tọa: %s" % [time_s, m_cal, start_s, end_s, cmd_titled]

	# Step Indicator Strip (ASCII arrows ->)
	var step_flow: HFlowContainer = HFlowContainer.new()
	step_flow.add_theme_constant_override("h_separation", 4)
	step_flow.add_theme_constant_override("v_separation", 4)
	_modal_body_vbox.add_child(step_flow)
	var step_labels: PackedStringArray = PackedStringArray([
		"1. Điểm Danh & Báo Cáo",
		"2. Chọn Chỉ Đạo",
		"3. Kết Luận",
	])
	for si: int in range(step_labels.size()):
		var step_num: int = si + 1
		var sp_panel: PanelContainer = PanelContainer.new()
		sp_panel.add_theme_stylebox_override("panel", _style_modal_btn_hi if step_num == _meeting_step else (_style_wardrobe_chip_active if step_num < _meeting_step else _style_wardrobe_chip))
		var sp_lbl: Label = Label.new()
		sp_lbl.text = step_labels[si]
		sp_lbl.add_theme_font_size_override("font_size", 11)
		sp_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.68) if step_num == _meeting_step else (Color(0.62, 1.0, 0.78) if step_num < _meeting_step else Color(0.76, 0.88, 0.96)))
		sp_panel.add_child(sp_lbl)
		step_flow.add_child(sp_panel)
		if si < step_labels.size() - 1:
			var arr_l: Label = Label.new()
			arr_l.text = "->"
			arr_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			arr_l.add_theme_font_size_override("font_size", 11)
			arr_l.add_theme_color_override("font_color", Color(0.72, 0.88, 0.98))
			step_flow.add_child(arr_l)

	if _meeting_step == 1:
		# STEP 1: Roll-call + 3 Live Island Metric & Officer Briefing Cards
		var att_v: Variant = report.get("attendees", mstate.get("attendees", []))
		var att_arr: Array = att_v as Array if att_v is Array else []
		var att_names: PackedStringArray = _resolve_meeting_attendee_names(att_arr)
		var att_card: PanelContainer = PanelContainer.new()
		att_card.add_theme_stylebox_override("panel", _style_modal_btn)
		var att_vb: VBoxContainer = VBoxContainer.new()
		att_vb.add_theme_constant_override("separation", 4)
		att_card.add_child(att_vb)
		att_vb.add_child(UIIcons.make_icon_label("soldier", "ĐIỂM DANH ĐẠI BIỂU CÓ MẶT (%d ĐỒNG CHÍ)" % att_arr.size(), 12, Color(1.0, 0.88, 0.38), Color(1.0, 0.88, 0.38), 15))
		var att_lbl: Label = Label.new()
		att_lbl.text = " · ".join(att_names) if not att_names.is_empty() else "Các chỉ huy đơn vị đã có mặt đầy đủ tại Phòng Họp Tầng 2."
		att_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		att_lbl.add_theme_font_size_override("font_size", 11)
		att_lbl.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
		att_vb.add_child(att_lbl)
		_modal_body_vbox.add_child(att_card)

		# Live Snapshot for 3 Tactical Situation Cards
		var pers_total: int = IslandCommandManager.get_personnel_count() if (IslandCommandManager != null and IslandCommandManager.has_method("get_personnel_count")) else 88
		if pers_total <= 0:
			pers_total = 88
		var pers_elig: int = 0
		var pend_n: int = 0
		var urg_n: int = 0
		var su30_rdy: int = 2
		var hq179_st: String = "Neo Cầu Cảng HQ-179"
		var csb8002_st: String = "Neo Cầu Cảng 3"
		var csb8005_st: String = "Neo Cầu Cảng 3 Tây"
		if IslandCommandManager != null:
			if IslandCommandManager.has_method("get_personnel_summary"):
				var ps_v: Variant = IslandCommandManager.call("get_personnel_summary")
				if ps_v is Dictionary:
					pers_elig = int((ps_v as Dictionary).get("eligible_count", 0))
			if IslandCommandManager.has_method("get_approval_counts"):
				var ac_v: Variant = IslandCommandManager.call("get_approval_counts")
				if ac_v is Dictionary:
					pend_n = int((ac_v as Dictionary).get("pending", 0))
					urg_n = int((ac_v as Dictionary).get("urgent", 0))
			if IslandCommandManager.has_method("get_fleet_snapshot"):
				var fs_v: Variant = IslandCommandManager.call("get_fleet_snapshot")
				if fs_v is Dictionary:
					var fs: Dictionary = fs_v as Dictionary
					su30_rdy = int(fs.get("su30_ready_count", 2))
					hq179_st = str(fs.get("hq179_state", hq179_st))
					csb8002_st = str(fs.get("csb8002_state", csb8002_st))
					csb8005_st = str(fs.get("csb8005_state", csb8005_st))

		var fuel_pct: int = GameState.get_warehouse_stock("fuel") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 80
		var rations_pct: int = GameState.get_warehouse_stock("rations") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 85
		var water_pct: int = GameState.get_warehouse_stock("water") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 90
		var wx_vi: String = GameState.get_weather_label_vi() if (GameState != null and GameState.has_method("get_weather_label_vi")) else "Biển lặng"
		var wind_vi: String = GameState.get_wind_beaufort_label() if (GameState != null and GameState.has_method("get_wind_beaufort_label")) else "Cấp 4 Gió Vừa"
		var wave_m: float = GameState.get_display_wave_height_m() if (GameState != null and GameState.has_method("get_display_wave_height_m")) else 1.2
		var prestige_i: int = int(roundf(GameState.prestige)) if GameState != null else 85
		var morale_i: int = int(roundf(GameState.morale)) if GameState != null else 80

		var sar_txt: String = "Ứng trực 24/7"
		var tree_m: SceneTree = get_tree()
		if tree_m != null:
			var sar_n: Node = tree_m.get_first_node_in_group("maritime_sar_manager")
			if sar_n != null and is_instance_valid(sar_n):
				var sar_act: bool = sar_n.has_method("is_mission_active") and bool(sar_n.call("is_mission_active"))
				var sar_done: int = int(sar_n.call("get_completed_count")) if sar_n.has_method("get_completed_count") else 0
				sar_txt = ("%s · Đã cứu %d ca" % ["Đang triển khai SOS" if sar_act else "Sẵn sàng 24/7", sar_done])

		var live_cards: Array[Dictionary] = [
			{
				"icon": "rank_star",
				"tint": Color(1.0, 0.86, 0.36),
				"title": "Quân Số & Quân Lực",
				"line": "Quân số: %d quân nhân (%d đủ ĐK thăng hàm) · Hồ sơ chờ duyệt: %d (%d khẩn) · Uy tín %d | Quân Dân %d" % [pers_total, pers_elig, pend_n, urg_n, prestige_i, morale_i],
			},
			{
				"icon": "warehouse",
				"tint": Color(0.46, 0.94, 1.0),
				"title": "Hậu Cần & Thời Tiết Biển",
				"line": "Kho đảo: Lương thực %d%% · Nước RO %d%% · Dầu DO %d%% | %s · %s · Sóng %.1f m" % [rations_pct, water_pct, fuel_pct, wx_vi, wind_vi, wave_m],
			},
			{
				"icon": "ship",
				"tint": Color(0.48, 1.0, 0.74),
				"title": "Tàu Chiến, Không Quân & Cứu Hộ SAR",
				"line": "HQ-179: %s | CSB 8002: %s | CSB 8005: %s | Su-30MK2 trực: %d/2 | SAR 115: %s" % [hq179_st, csb8002_st, csb8005_st, su30_rdy, sar_txt],
			},
		]
		for lc: Dictionary in live_cards:
			var card: PanelContainer = PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style_modal_btn)
			var cvb: VBoxContainer = VBoxContainer.new()
			cvb.add_theme_constant_override("separation", 3)
			card.add_child(cvb)
			cvb.add_child(UIIcons.make_icon_label(str(lc["icon"]), str(lc["title"]), 12, lc["tint"] as Color, lc["tint"] as Color, 15))
			var clbl: Label = Label.new()
			clbl.text = str(lc["line"])
			clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			clbl.add_theme_font_size_override("font_size", 11)
			clbl.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
			cvb.add_child(clbl)
			_modal_body_vbox.add_child(card)

		# Live Officer Briefing Reports from HQMeetingManager
		var ritems_v: Variant = report.get("report_items", [])
		if ritems_v is Array and not (ritems_v as Array).is_empty():
			var rep_card: PanelContainer = PanelContainer.new()
			rep_card.add_theme_stylebox_override("panel", _style_modal_btn)
			var rep_vb: VBoxContainer = VBoxContainer.new()
			rep_vb.add_theme_constant_override("separation", 4)
			rep_card.add_child(rep_vb)
			rep_vb.add_child(UIIcons.make_icon_label("chat", "BÁO CÁO TRỰC TIẾP TẠI HỘI NGHỊ", 12, Color(0.56, 0.96, 1.0), Color(0.56, 0.96, 1.0), 15))
			for item_v: Variant in (ritems_v as Array):
				if not (item_v is Dictionary):
					continue
				var it: Dictionary = item_v as Dictionary
				var r_l: Label = Label.new()
				r_l.text = "- %s (%s): %s" % [str(it.get("section", "")), str(it.get("speaker", "")), str(it.get("text", ""))]
				r_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				r_l.add_theme_font_size_override("font_size", 11)
				r_l.add_theme_color_override("font_color", Color(0.86, 0.94, 0.98))
				rep_vb.add_child(r_l)
			_modal_body_vbox.add_child(rep_card)

		var btn_next: Button = _make_btn("Tiếp Tục -> Chọn Chỉ Đạo", Vector2(0.0, 50.0), _style_modal_btn_hi, Color(0.95, 1.0, 0.96), "check", Color(0.50, 1.0, 0.72))
		btn_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_next.pressed.connect(func() -> void:
			_meeting_step = 2
			_render_hq_meeting_console()
		)
		_modal_body_vbox.add_child(btn_next)

	elif _meeting_step == 2:
		# STEP 2: Commander chooses 1 of 3 tactical directives / resolutions
		var prompt_lbl: Label = Label.new()
		prompt_lbl.text = "%s chọn 1 Nghị quyết / Chỉ đạo chiến thuật để ban hành toàn đảo:" % cmd_titled
		prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prompt_lbl.add_theme_font_size_override("font_size", 13)
		prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
		_modal_body_vbox.add_child(prompt_lbl)

		var dirs_v: Variant = report.get("directives", [])
		var dirs_arr: Array = dirs_v as Array if dirs_v is Array else []
		if dirs_arr.size() > 0:
			_meeting_selected_dir_idx = clampi(_meeting_selected_dir_idx, 0, dirs_arr.size() - 1)
		for i: int in range(dirs_arr.size()):
			var dv: Variant = dirs_arr[i]
			if not (dv is Dictionary):
				continue
			var dd: Dictionary = dv as Dictionary
			var d_idx: int = int(dd.get("idx", i))
			var is_sel: bool = (d_idx == _meeting_selected_dir_idx)
			var sel_tag: String = " [ĐANG CHỌN]" if is_sel else ""
			var b_dir: Button = _make_btn(
				"Phương án %d: %s%s\n%s\nHiệu ứng: %s" % [i + 1, str(dd.get("title", "")), sel_tag, str(dd.get("desc", "")), str(dd.get("effect_summary", ""))],
				Vector2(0.0, 74.0),
				_style_modal_btn_hi if is_sel else _style_modal_btn,
				Color(1.0, 0.98, 0.88) if is_sel else Color(0.92, 0.97, 1.0),
				"check" if is_sel else "star",
				Color(0.52, 1.0, 0.72) if is_sel else Color(1.0, 0.86, 0.36)
			)
			b_dir.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_dir.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_dir.add_theme_font_size_override("font_size", 12)
			var cap_idx: int = d_idx
			b_dir.pressed.connect(func() -> void:
				_meeting_selected_dir_idx = cap_idx
				_render_hq_meeting_console()
			)
			_modal_body_vbox.add_child(b_dir)

		var nav_row: HBoxContainer = HBoxContainer.new()
		nav_row.add_theme_constant_override("separation", 8)
		_modal_body_vbox.add_child(nav_row)

		var btn_back: Button = _make_btn("<- Quay Lại", Vector2(114.0, 48.0), _style_modal_btn, Color(0.92, 0.97, 1.0))
		btn_back.pressed.connect(func() -> void:
			_meeting_step = 1
			_render_hq_meeting_console()
		)
		nav_row.add_child(btn_back)

		var btn_enact: Button = _make_btn("Ban Hành Nghị Quyết -> Kết Luận", Vector2(0.0, 48.0), _style_btn_gold, Color(1.0, 0.96, 0.72), "hq", Color(1.0, 0.88, 0.38))
		btn_enact.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_enact.pressed.connect(func() -> void:
			var mm: Node = _get_meeting_manager()
			if mm == null or not mm.has_method("conclude_meeting"):
				return
			var cres_v: Variant = mm.call("conclude_meeting", _meeting_selected_dir_idx)
			var cres: Dictionary = cres_v as Dictionary if cres_v is Dictionary else {}
			if bool(cres.get("ok", false)):
				_meeting_conclude_res = cres
				_meeting_step = 3
				_refresh_pill_text()
				_render_hq_meeting_console()
			else:
				var ctoast: String = str(cres.get("toast", ""))
				if not ctoast.is_empty():
					show_toast(ctoast, 4.2, "warning", "player")
				_meeting_step = 1
				_render_hq_meeting_console()
		)
		nav_row.add_child(btn_enact)

	_apply_scroll_pass_filters(_modal_body_vbox)
	if _modal_scroll != null:
		_modal_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_modal_scroll)


func _render_hq_meeting_step3(mgr: Node, cmd_titled: String, time_s: String, cal_full: String) -> void:
	var m_title: String = str(_meeting_conclude_res.get("title", "Họp Sở Chỉ Huy Trường Sa"))
	var dir_title: String = str(_meeting_conclude_res.get("directive_title", ""))
	var summary_s: String = str(_meeting_conclude_res.get("summary", ""))
	var diary_id: String = str(_meeting_conclude_res.get("diary_id", ""))

	_lbl_modal_title.text = "KẾT LUẬN & BAN HÀNH NGHỊ QUYẾT"
	_lbl_modal_subtitle.text = "%s · %s  |  %s đã kết luận %s" % [time_s, cal_full, cmd_titled, m_title]

	var res_card: PanelContainer = PanelContainer.new()
	res_card.add_theme_stylebox_override("panel", _style_modal_btn_hi)
	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	res_card.add_child(rvb)

	rvb.add_child(UIIcons.make_icon_label("check", "NGHỊ QUYẾT ĐÃ BAN HÀNH: %s" % dir_title, 13, Color(1.0, 0.94, 0.56), Color(0.52, 1.0, 0.72), 17))

	var r_sum: Label = Label.new()
	r_sum.text = "Phần thưởng & Hiệu lực triển khai:\n%s" % summary_s
	r_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_sum.add_theme_font_size_override("font_size", 12)
	r_sum.add_theme_color_override("font_color", Color(0.92, 1.0, 0.94))
	rvb.add_child(r_sum)

	if GameState != null:
		var r_stats: Label = Label.new()
		r_stats.text = "Chỉ số đảo hiện tại: Uy tín %d/100 · Tình Quân Dân %d/100 · Dầu DO %d%%" % [
			int(roundf(GameState.prestige)),
			int(roundf(GameState.morale)),
			GameState.get_warehouse_stock("fuel") if GameState.has_method("get_warehouse_stock") else 80,
		]
		r_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r_stats.add_theme_font_size_override("font_size", 12)
		r_stats.add_theme_color_override("font_color", Color(0.68, 0.96, 1.0))
		rvb.add_child(r_stats)

	if not diary_id.is_empty():
		var r_diary: Label = Label.new()
		r_diary.text = "Đã ghi nhận biên bản vào Nhật Ký Thủ Trưởng (%s)." % diary_id.to_upper()
		r_diary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r_diary.add_theme_font_size_override("font_size", 11)
		r_diary.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
		rvb.add_child(r_diary)

	_modal_body_vbox.add_child(res_card)

	var buffs_v: Variant = mgr.call("get_active_buffs") if mgr.has_method("get_active_buffs") else {}
	if buffs_v is Dictionary and not (buffs_v as Dictionary).is_empty():
		var b_card: PanelContainer = PanelContainer.new()
		b_card.add_theme_stylebox_override("panel", _style_modal_btn)
		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.add_theme_constant_override("separation", 3)
		b_card.add_child(bvb)
		bvb.add_child(UIIcons.make_icon_label("shield", "BUFF CHIẾN THUẬT ĐANG CÓ HIỆU LỰC TOÀN ĐẢO", 12, Color(0.54, 0.96, 1.0), Color(0.54, 0.96, 1.0), 15))
		var bd: Dictionary = buffs_v as Dictionary
		for bk_v: Variant in bd.keys():
			var bv: Variant = bd[bk_v]
			if bv is Dictionary:
				var bent: Dictionary = bv as Dictionary
				var bl: Label = Label.new()
				bl.text = "- %s (hiệu lực đến Ngày %d)" % [str(bent.get("label", bk_v)), int(bent.get("expires_day", 1))]
				bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				bl.add_theme_font_size_override("font_size", 11)
				bl.add_theme_color_override("font_color", Color(0.62, 1.0, 0.78))
				bvb.add_child(bl)
		_modal_body_vbox.add_child(b_card)

	var btn_done: Button = _make_btn("Hoàn Tất & Giải Tán Cuộc Họp", Vector2(0.0, 52.0), _style_btn_gold, Color(1.0, 0.96, 0.72), "check", Color(0.52, 1.0, 0.72))
	btn_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_done.pressed.connect(func() -> void:
		close_modal()
		_refresh_pill_text()
	)
	_modal_body_vbox.add_child(btn_done)


func open_modal(modal_id: String, context: Dictionary = {}) -> void:
	close_npc_dialogue()
	close_pet_dog_menu()
	if modal_id == "commander_ops":
		# Opens CommanderTablet directly on Tab 3 (Quản Lý Đảo)!
		tablet_requested.emit(3)
		return
	if _modal_panel == null or _modal_body_vbox == null or modal_id.is_empty():
		return
	_hide_morning_bulletin(false)
	_cancel_active_touches()
	for c in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()
	_active_modal_id = modal_id

	match modal_id:
		"sleep_picker":
			var cal_sleep: String = GameState.get_full_calendar_string() if (GameState != null and GameState.has_method("get_full_calendar_string")) else ("Ngày %d" % GameState.day_count)
			_lbl_modal_title.text = "NGHỈ NGƠI · THỦ TRƯỞNG · ĐẠI TÁ QUỐC THÔNG"
			_lbl_modal_subtitle.text = "Giờ đảo: %s · %s  |  Thể lực %d%%  ·  Nghỉ ngơi hồi phục 100%% Thể lực." % [GameState.get_time_string(), cal_sleep, int(round(GameState.stamina))]
			for ch in SLEEP_CHOICES:
				var hr: float = float(ch["hour"])
				var tmsg: String = str(ch["toast"])
				var b := _make_btn(str(ch["label"]), Vector2(0, 46), _style_modal_btn, Color(0.94, 0.98, 1.0), "clock", Color(0.55, 0.92, 1.0))
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.pressed.connect(func() -> void:
					var cur_bldg := InteriorManager.current_building_id if InteriorManager != null else ""
					if cur_bldg == "commander_home":
						close_modal()
						sleep_scene_requested.emit(hr, tmsg)
						return
					close_modal()
					if cur_bldg == "submarine_interior" or cur_bldg == "hq179_interior" or cur_bldg == "guest_house" or cur_bldg == "marine_barracks" or not cur_bldg.is_empty():
						_start_bunk_sleep_transition(hr, tmsg)
					else:
						_commit_bunk_sleep(hr, tmsg)
				)
				_modal_body_vbox.add_child(b)
		"outfit_picker":
			_lbl_modal_title.text = "TỦ 4 TRANG PHỤC · THỦ TRƯỞNG · ĐẠI TÁ QUỐC THÔNG"
			_lbl_modal_subtitle.text = "Đang mặc: %s  ·  Chạm nút Góc Nhìn (góc phải) để chuyển TPP ngắm quân phục." % GameState.get_outfit_name()
			for i in range(GameState.OUTFIT_NAMES.size()):
				var is_cur := (i == GameState.current_outfit)
				var desc := OUTFIT_DESCRIPTIONS[i] if i < OUTFIT_DESCRIPTIONS.size() else ""
				var idx := i
				var b := _make_btn("%s — %s" % [GameState.OUTFIT_NAMES[i], desc], Vector2(0, 48), _style_modal_btn_hi if is_cur else _style_modal_btn, Color(0.94, 0.98, 1.0), "check" if is_cur else "wardrobe", Color(0.45, 0.98, 0.68) if is_cur else Color(0.68, 0.88, 1.0))
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.pressed.connect(func() -> void:
					var nm := GameState.set_outfit(idx)
					close_modal()
					show_toast("Đã thay trang phục: %s!" % nm, 4.0, "wardrobe", "player")
				)
				_modal_body_vbox.add_child(b)
		"trophy_diary":
			var diary_cnt := IslandLifeEvents.unlocked_diary_ids.size() if IslandLifeEvents != null else 0
			var diary_total := IslandLifeEvents.get_total_diary_count() if (IslandLifeEvents != null and IslandLifeEvents.has_method("get_total_diary_count")) else 42
			_lbl_modal_title.text = "TỦ KỶ VẬT & %d DÒNG NHẬT KÝ · ĐẠI TÁ QUỐC THÔNG (%d/%d)" % [diary_total, diary_cnt, diary_total]
			_lbl_modal_subtitle.text = "Bộ sưu tập kỷ vật, thư đất liền, 7 Kỳ Quan (%d/7) & Nhật Ký Hải Trình." % GameState.discovered_wonders.size()
			if IslandLifeEvents != null:
				for d_item in IslandLifeEvents.DIARY_CATALOG:
					var did := str(d_item["id"])
					var unlocked := IslandLifeEvents.unlocked_diary_ids.has(did)
					var card := PanelContainer.new()
					card.add_theme_stylebox_override("panel", _style_modal_btn_hi if unlocked else _style_modal_btn)
					var cv := VBoxContainer.new()
					card.add_child(cv)
					var h_col := Color(0.98, 0.86, 0.38) if unlocked else Color(0.58, 0.68, 0.78)
					var h := UIIcons.make_icon_label("book" if unlocked else "lock", str(d_item["title"]), 13, h_col, h_col, 15)
					cv.add_child(h)
					if unlocked:
						var d := Label.new()
						d.text = str(d_item["text"])
						d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
						d.add_theme_font_size_override("font_size", 12)
						cv.add_child(d)
					_modal_body_vbox.add_child(card)
			for entry in GameState.trophies_log:
				var cat := str(entry.get("category", ""))
				if cat == "Nhật Ký Thủ Trưởng" or cat == "Nhật Ký Đảo Trưởng":
					continue
				var card := PanelContainer.new()
				card.add_theme_stylebox_override("panel", _style_modal_btn)
				var cv := VBoxContainer.new()
				card.add_child(cv)
				var h := Label.new()
				h.text = "[%s] %s" % [str(entry.get("category", "")).to_upper(), str(entry.get("title", ""))]
				h.add_theme_font_size_override("font_size", 13)
				h.add_theme_color_override("font_color", Color(0.98, 0.86, 0.38))
				cv.add_child(h)
				var d := Label.new()
				d.text = str(entry.get("detail", ""))
				d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				d.add_theme_font_size_override("font_size", 12)
				cv.add_child(d)
				_modal_body_vbox.add_child(card)
		"radar_scan":
			var snap := IslandCommandManager.get_fleet_snapshot()
			var net := _get_c4isr_network()
			var c4_snap: Dictionary = net.get_c4isr_snapshot() if net != null else {}
			var sens_km := float(c4_snap.get("sensor_range_m", 2250.0)) / 1000.0
			var trk_arr: Array = c4_snap.get("active_tracks", []) as Array if c4_snap.get("active_tracks") is Array else []
			var pkt_d: Dictionary = c4_snap.get("latest_hq_packet", {}) as Dictionary if c4_snap.get("latest_hq_packet") is Dictionary else {}
			var pkt_s := str(pkt_d.get("packet_id", "")) if bool(pkt_d.get("has_packet", false)) else "CHƯA CÓ"
			var boost_s := int(round(GameState.radar_long_scan_timer))
			_lbl_modal_title.text = "RADAR TẦM XA 360° · QUẦN ĐẢO TRƯỜNG SA"
			_lbl_modal_subtitle.text = "Giờ đảo: %s · Quét: %.1f km%s · Gói tin HQ: %s" % [
				GameState.get_time_string(),
				sens_km,
				(" (+%ds)" % boost_s) if boost_s > 0 else "",
				pkt_s,
			]
			var info_card := PanelContainer.new()
			info_card.add_theme_stylebox_override("panel", _style_modal_btn)
			var info_vb := VBoxContainer.new()
			info_vb.add_theme_constant_override("separation", 4)
			info_card.add_child(info_vb)
			var info_lbl := Label.new()
			info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_lbl.add_theme_font_size_override("font_size", 12)
			info_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
			var trk_summary := "Mục tiêu C4ISR phát hiện: %d (Đỏ: %d · Vàng: %d · Xanh: %d)\nCSB 8002: %s | Kilo 636 HQ-182: %s" % [
				trk_arr.size(),
				int(c4_snap.get("hostile_count", 0)),
				int(c4_snap.get("unknown_count", 0)),
				int(c4_snap.get("civil_safe_count", 0)),
				str(snap.get("csb8002_state", "Neo Cầu Cảng 3")),
				str(snap.get("ssn189_status", "Neo Cầu Cảng 1")),
			]
			info_lbl.text = trk_summary
			info_vb.add_child(info_lbl)
			_modal_body_vbox.add_child(info_card)

			var b := _make_btn("Phát xung Quét Radar Tầm Xa 3.1km (+45s)", Vector2(0, 48), _style_modal_btn_hi, Color(0.94, 1.0, 0.96), "radar", Color(0.45, 0.98, 0.78))
			b.pressed.connect(func() -> void:
				var c4_n := _get_c4isr_network()
				close_modal()
				if c4_n != null and c4_n.has_method("boost_ground_radar_scan"):
					var r_v: Variant = c4_n.call("boost_ground_radar_scan", 45.0)
					var t_s := str((r_v as Dictionary).get("toast", "")) if r_v is Dictionary else ""
					if t_s.is_empty():
						t_s = "[RADAR ĐẢO] Quét Radar Tầm Xa 360° (3.1km · 45s): Đã cập nhật toàn bộ mục tiêu C4ISR!"
					show_toast(t_s, 4.6, "radar", "player")
				else:
					commander_order_pressed.emit("cmd_radar_scan")
			)
			_modal_body_vbox.add_child(b)
		"atc_control":
			_clear_atc_modal_refs()
			_lbl_modal_title.text = "ĐÀI KIỂM SOÁT KHÔNG LƯU · ATC TRƯỜNG SA (09/27)"
			_lbl_modal_subtitle.text = "Điều phối đường băng 09/27 · METAR sống · Không phận lưỡng dụng"

			_atc_panel_view = ATCControlPanelView.new()
			_atc_panel_view.name = "ATCControlPanelView"
			_modal_body_vbox.add_child(_atc_panel_view)
			_atc_panel_view.setup(_atc_ref, _get_c4isr_network(), _last_safe_w < 780.0)
			_refresh_atc_modal()
		"hq_c4isr_board":
			_clear_hq_c4isr_modal_refs()
			_lbl_modal_title.text = "BÀN TÁC CHIẾN C4ISR · SỞ CHỈ HUY TRƯỜNG SA"
			_lbl_modal_subtitle.text = "Gói tin cảnh báo sớm LINK-T từ Hầm P5 -> Phê duyệt hỏa lực & ngăn chặn"

			# Card 1: Latest Early Warning Packet from Bunker P5
			var pkt_card := PanelContainer.new()
			pkt_card.add_theme_stylebox_override("panel", _style_modal_btn_hi)
			var pkt_vb := VBoxContainer.new()
			pkt_vb.add_theme_constant_override("separation", 4)
			pkt_card.add_child(pkt_vb)
			pkt_vb.add_child(UIIcons.make_icon_label("radar", "GÓI TIN CẢNH BÁO SỚM MỚI NHẤT (HẦM P5 -> HQ)", 13, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 16))
			_hq_c4_lbl_packet = Label.new()
			_hq_c4_lbl_packet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_hq_c4_lbl_packet.add_theme_font_size_override("font_size", 13)
			pkt_vb.add_child(_hq_c4_lbl_packet)
			_hq_c4_lbl_tracks = Label.new()
			_hq_c4_lbl_tracks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_hq_c4_lbl_tracks.add_theme_font_size_override("font_size", 12)
			_hq_c4_lbl_tracks.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
			pkt_vb.add_child(_hq_c4_lbl_tracks)
			_modal_body_vbox.add_child(pkt_card)

			# Card 2: Live Firepower & Airspace Readiness
			var ast_card := PanelContainer.new()
			ast_card.add_theme_stylebox_override("panel", _style_modal_btn)
			var ast_vb := VBoxContainer.new()
			ast_vb.add_theme_constant_override("separation", 4)
			ast_card.add_child(ast_vb)
			ast_vb.add_child(UIIcons.make_icon_label("shield", "HỎA LỰC S-400 / BASTION-P · CSB 8002 · AEW&C · ATC", 13, Color(0.45, 0.94, 1.0), Color(0.45, 0.94, 1.0), 16))
			_hq_c4_lbl_assets = Label.new()
			_hq_c4_lbl_assets.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_hq_c4_lbl_assets.add_theme_font_size_override("font_size", 12)
			_hq_c4_lbl_assets.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
			ast_vb.add_child(_hq_c4_lbl_assets)
			_modal_body_vbox.add_child(ast_card)

			# 1-Tap Command 1: Bàn Giao S-400
			var btn_s400 := _make_btn("Bàn Giao S-400 (Nâng Bệ 90° & Khóa Mục Tiêu Bay)", Vector2(0, 48), _style_modal_btn_hi, Color(1.0, 0.92, 0.88), "missile", Color(1.0, 0.44, 0.32))
			btn_s400.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_s400.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					var tid := str(net.get_latest_hq_packet().get("track_id", ""))
					net.approve_hq_response(tid, "handoff_s400")
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(btn_s400)

			# 1-Tap Command 2: Bàn Giao Bastion-P
			var btn_bast := _make_btn("Bàn Giao Bastion-P (Nâng Bệ 90° & Khóa Mục Tiêu Biển)", Vector2(0, 48), _style_modal_btn_hi, Color(1.0, 0.94, 0.86), "missile", Color(1.0, 0.72, 0.26))
			btn_bast.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_bast.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					var tid := str(net.get_latest_hq_packet().get("track_id", ""))
					net.approve_hq_response(tid, "handoff_bastion")
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(btn_bast)

			# 1-Tap Command 3: Điều CSB 8002
			var btn_csb := _make_btn("Điều CSB 8002 (Cài GPS & Xuất Kích Ngăn Chặn)", Vector2(0, 48), _style_modal_btn_hi, Color(0.92, 0.98, 1.0), "csb", Color(0.38, 0.92, 1.0))
			btn_csb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_csb.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					var tid := str(net.get_latest_hq_packet().get("track_id", ""))
					net.approve_hq_response(tid, "intercept_csb8002")
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(btn_csb)

			# 1-Tap Command 4: Mở Khóa / Phong Tỏa Không Phận ATC
			_hq_c4_btn_atc = _make_btn("Mở Khóa Không Phận ATC", Vector2(0, 48), _style_modal_btn, Color(0.94, 0.98, 1.0), "shield", Color(0.45, 0.98, 0.72))
			_hq_c4_btn_atc.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_hq_c4_btn_atc.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					var snap_c4 := net.get_c4isr_snapshot()
					var cur_m := str(snap_c4.get("user_airspace_mode", snap_c4.get("atc_mode", AirfieldATCController.MODE_CIVIL_MILITARY)))
					if _atc_ref != null and is_instance_valid(_atc_ref):
						cur_m = _atc_ref.get_user_airspace_mode()
					var cmd := "unlock_atc" if cur_m == AirfieldATCController.MODE_MILITARY_LOCKDOWN else "lockdown_atc"
					net.approve_hq_response("", cmd)
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(_hq_c4_btn_atc)

			# 1-Tap Command 4B: Xác Minh IFF Dân Sự (only visible when CIVIL-UNID pending!)
			_hq_c4_btn_civil = _make_btn("Xác Minh IFF Chuyến Bay Dân Sự -> XANH (AN TOÀN)", Vector2(0, 48), _style_modal_btn_hi, Color(0.56, 1.0, 0.78), "check", Color(0.36, 1.0, 0.64))
			_hq_c4_btn_civil.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_hq_c4_btn_civil.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					var res := net.verify_civil_track_atc("")
					if not bool(res.get("ok", false)):
						show_toast(str(res.get("toast", "")), 4.6, "radar", "player")
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(_hq_c4_btn_civil)

			# 1-Tap Command 5: Xuất Kích C-295 AEW&C 8904
			var btn_aewc := _make_btn("Xuất Kích C-295 AEW&C 8904 (Quét 4.5km · 2x Radar Đảo)", Vector2(0, 48), _style_modal_btn, Color(0.86, 0.98, 1.0), "plane", Color(0.36, 0.96, 1.0))
			btn_aewc.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_aewc.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					net.approve_hq_response("", "scramble_aewc")
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(btn_aewc)

			# 1-Tap Command 6: Kích Hoạt Diễn Tập ADIZ
			var btn_drill := _make_btn("Kích Hoạt Diễn Tập ADIZ (Phát Sinh Mục Tiêu & Đẩy Gói Tin HQ)", Vector2(0, 48), _style_modal_btn_hi, Color(1.0, 0.96, 0.74), "bolt", Color(1.0, 0.84, 0.28))
			btn_drill.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_drill.pressed.connect(func() -> void:
				var net := _get_c4isr_network()
				if net != null:
					var dr := net.trigger_adiz_drill("", false)
					if bool(dr.get("ok", false)):
						var new_tid := str(dr.get("track_id", ""))
						net.push_intel_packet_to_hq(new_tid, false)
					else:
						show_toast(str(dr.get("toast", "")), 4.8, "warning", "player")
					_refresh_hq_c4isr_modal()
			)
			_modal_body_vbox.add_child(btn_drill)

			# Secondary Shortcut: Open CommanderTablet Tab 3 (Quản Lý Đảo)
			var btn_tab := _make_btn("Mở Quản Lý Đảo (Điều Hành Trường Sa)", Vector2(0, 46), _style_modal_btn, Color(0.84, 0.94, 1.0), "tablet", Color(0.56, 0.88, 1.0))
			btn_tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_tab.pressed.connect(func() -> void:
				close_modal()
				tablet_requested.emit(3)
			)
			_modal_body_vbox.add_child(btn_tab)

			_refresh_hq_c4isr_modal()
		"hq_meeting_console":
			_active_modal_id = ""
			open_hq_debate_bar(context)
			return
		_:
			return

	_update_modal_panel_bounds()
	_update_debate_bar_bounds()
	_apply_scroll_pass_filters(_modal_body_vbox)
	if _modal_scroll != null:
		_modal_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_modal_scroll)
	_modal_dimmer.visible = true
	_modal_panel.visible = true
	if _subtitle_time_left > 0.0 and not _subtitle_is_urgent:
		_hide_toast_immediately()
	if GameState != null:
		GameState.push_modal("exploration_modal")
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func _process(delta: float) -> void:
	var title_or_cine := GameState != null and (GameState.title_screen_open or GameState.cinematic_playing)
	var explore_active := visible and _explore_layer != null and _explore_layer.visible and not title_or_cine
	var live_modal := visible and not title_or_cine and _modal_panel != null and _modal_panel.visible and (_active_modal_id == "atc_control" or _active_modal_id == "hq_c4isr_board")
	if explore_active or live_modal or (visible and not title_or_cine and (_camera_mode_open or _hud_mode == "sit_chill")):
		_stats_timer += delta
		if _stats_timer >= 0.25:
			_stats_timer = 0.0
			if explore_active:
				_refresh_pill_text()
				_refresh_sub_interior_bar()
			if _hud_mode == "sit_chill":
				_refresh_sit_chill_label()
			if _camera_mode_open:
				_update_photo_wonder_label()
			if _active_modal_id == "atc_control" and _modal_panel != null and _modal_panel.visible:
				_refresh_atc_modal()
			elif _active_modal_id == "hq_c4isr_board" and _modal_panel != null and _modal_panel.visible:
				_refresh_hq_c4isr_modal()

	if _photo_flash_alpha > 0.0 and _photo_flash_rect != null:
		_photo_flash_alpha = maxf(0.0, _photo_flash_alpha - delta * 2.6)
		_photo_flash_rect.color.a = _photo_flash_alpha
		if _photo_flash_alpha <= 0.001:
			_photo_flash_rect.visible = false

	if _bunk_sleep_phase > 0 and _bunk_sleep_fade_rect != null:
		var fade_step := minf(delta, 0.05)
		_bunk_sleep_timer += fade_step
		if _bunk_sleep_phase == 1:
			var a_in := clampf(_bunk_sleep_timer / 0.25, 0.0, 1.0)
			_bunk_sleep_fade_rect.color.a = a_in
			if _bunk_sleep_timer >= 0.25:
				_commit_bunk_sleep(_bunk_sleep_target_hr, _bunk_sleep_toast)
				_bunk_sleep_phase = 2
				_bunk_sleep_timer = 0.0
		elif _bunk_sleep_phase == 2:
			var a_out := clampf(1.0 - (_bunk_sleep_timer / 0.25), 0.0, 1.0)
			_bunk_sleep_fade_rect.color.a = a_out
			if _bunk_sleep_timer >= 0.25:
				_bunk_sleep_phase = 0
				_bunk_sleep_timer = 0.0
				_bunk_sleep_fade_rect.visible = false
				_update_joystick_visibility()
				if not _pending_bunk_sleep_journal.is_empty():
					var pending_entry: Dictionary = _pending_bunk_sleep_journal.duplicate(true)
					_pending_bunk_sleep_journal.clear()
					call_deferred("show_end_of_day_journal", pending_entry)

	if _minimap != null and explore_active:
		_minimap.pulse_t += delta
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var fwd := -cam.global_transform.basis.z
			_minimap.heading_rad = atan2(-fwd.x, -fwd.z)
		if _player_ref != null and is_instance_valid(_player_ref):
			_minimap.player_pos = _player_ref.global_position
		_minimap_redraw_accum += delta
		_minimap_c4_accum += delta
		var pos_moved := _minimap.player_pos.distance_squared_to(_minimap_last_pos) > 0.25
		var yaw_turned := absf(wrapf(_minimap.heading_rad - _minimap_last_heading, -PI, PI)) > 0.034906585
		if _minimap_redraw_accum >= 0.083333 or pos_moved or yaw_turned:
			if _jeep_ref != null and is_instance_valid(_jeep_ref) and _jeep_ref.global_position.is_finite():
				_minimap.jeep_pos = Vector2(_jeep_ref.global_position.x, _jeep_ref.global_position.z)
			if _kamaz_ref != null and is_instance_valid(_kamaz_ref) and _kamaz_ref.global_position.is_finite():
				_minimap.kamaz_active = true
				_minimap.kamaz_pos = Vector2(_kamaz_ref.global_position.x, _kamaz_ref.global_position.z)
			else:
				_minimap.kamaz_active = false
			if _heli_ref != null and is_instance_valid(_heli_ref):
				_minimap.heli_pos = Vector2(_heli_ref.global_position.x, _heli_ref.global_position.z)
			if _minimap_c4_accum >= 0.083333:
				_minimap_c4_accum = 0.0
				var c4_net := _get_c4isr_network()
				if c4_net != null:
					_minimap.c4isr_snapshot = c4_net.get_c4isr_snapshot()
			_minimap_redraw_accum = 0.0
			_minimap_last_pos = _minimap.player_pos
			_minimap_last_heading = _minimap.heading_rad
			_minimap.queue_redraw()

	if _toast_layer != null:
		var hide_toast_global := GameState != null and (GameState.title_screen_open or GameState.cinematic_playing)
		var want_toast_layer := (_bunk_sleep_phase > 0) or (visible and not hide_toast_global and not _minigame_hidden and not _defense_console_open and not _binoculars_open)
		if _toast_layer.visible != want_toast_layer:
			_toast_layer.visible = want_toast_layer

	if _subtitle_time_left > 0.0:
		var modal_or_tab := _tablet_open or is_modal_open() or (GameState != null and (GameState.tablet_open or GameState.modal_open))
		if modal_or_tab and not _subtitle_is_urgent:
			_hide_toast_immediately()
		else:
			var want_bottom_toast := modal_or_tab and not (is_npc_dialogue_open() or is_pet_dog_menu_open() or is_hq_debate_bar_open())
			var bulletin_vis := (_explore_layer != null and _explore_layer.visible and _morning_bulletin_panel != null and is_instance_valid(_morning_bulletin_panel) and _morning_bulletin_panel.visible)
			if want_bottom_toast != _subtitle_anchor_bottom or want_bottom_toast or bulletin_vis != _subtitle_clearing_bulletin:
				_sync_subtitle_bar_layout()
			if _subtitle_enter_t < 1.0:
				_subtitle_enter_t = minf(1.0, _subtitle_enter_t + delta / TOAST_ENTER_DUR)
				var inv_t := 1.0 - _subtitle_enter_t
				var ease_out := 1.0 - inv_t * inv_t * inv_t
				var cur_y := (_subtitle_target_top + TOAST_SLIDE_PX * (1.0 - ease_out)) if _subtitle_anchor_bottom else (_subtitle_target_top - TOAST_SLIDE_PX * (1.0 - ease_out))
				_subtitle_panel.offset_top = cur_y
				_subtitle_panel.offset_bottom = cur_y
				_subtitle_panel.modulate.a = ease_out
			_subtitle_time_left = maxf(0.0, _subtitle_time_left - delta)
			if _subtitle_time_left <= 0.0:
				_subtitle_is_urgent = false
				_subtitle_panel.visible = false
				_subtitle_panel.modulate.a = 1.0
			elif _subtitle_time_left < 0.6:
				var fade_a := clampf(_subtitle_time_left / 0.6, 0.0, 1.0)
				_subtitle_panel.modulate.a = minf(_subtitle_panel.modulate.a, fade_a) if _subtitle_enter_t < 1.0 else fade_a

	if _morning_bulletin_panel != null and _morning_bulletin_panel.visible:
		if title_or_cine or _tablet_open or is_modal_open() or _minigame_hidden or _defense_console_open:
			_morning_bulletin_panel.visible = false
			_morning_bulletin_timer = 0.0
			_sync_subtitle_bar_layout()
		elif _morning_bulletin_timer > 0.0:
			_morning_bulletin_timer = maxf(0.0, _morning_bulletin_timer - delta)
			if _morning_bulletin_timer <= 0.0:
				_morning_bulletin_panel.visible = false
				_morning_bulletin_panel.modulate.a = 1.0
				_sync_subtitle_bar_layout()
			elif _morning_bulletin_timer < 0.8:
				_morning_bulletin_panel.modulate.a = clampf(_morning_bulletin_timer / 0.8, 0.0, 1.0)


func _refresh_atc_modal() -> void:
	if _active_modal_id != "atc_control":
		return
	var time_s := GameState.get_time_string()
	var weather_s := GameState.get_weather_label_vi()
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		if _lbl_modal_subtitle != null:
			_lbl_modal_subtitle.text = "Giờ đảo: %s | %s | Đang kết nối bộ điều phối ATC..." % [time_s, weather_s]
		if _atc_panel_view != null and is_instance_valid(_atc_panel_view):
			_atc_panel_view.refresh_panel()
		return

	var mode_vi := _atc_ref.get_airspace_mode_label_vi()
	var stop_bar_vi := "STOP BAR ĐỎ (CHỜ)" if _atc_ref.get_hold_short_red() else "STOP BAR XANH (THÔNG)"
	if _lbl_modal_subtitle != null:
		_lbl_modal_subtitle.text = "Giờ đảo: %s | Chế độ: %s | %s" % [time_s, mode_vi, stop_bar_vi]
	if _atc_panel_view != null and is_instance_valid(_atc_panel_view):
		_atc_panel_view.refresh_panel()


func _refresh_hq_c4isr_modal() -> void:
	if _active_modal_id != "hq_c4isr_board":
		return
	var net := _get_c4isr_network()
	var time_s := GameState.get_time_string()
	if net == null:
		if _hq_c4_lbl_packet != null:
			_hq_c4_lbl_packet.text = "Đang kết nối Mạng Tác Chiến C4ISR Toàn Đảo..."
		return

	var snap := net.get_c4isr_snapshot()
	var pkt: Dictionary = snap.get("latest_hq_packet", {}) as Dictionary
	var tracks: Array = snap.get("active_tracks", []) as Array
	var def_st: Dictionary = snap.get("defense_status", {}) as Dictionary
	var has_pkt := bool(pkt.get("has_packet", false))
	var atc_short := str(snap.get("atc_mode_short", "DÂN SỰ - QS"))
	var aewc_link := str(snap.get("aewc_link_status", "STANDBY"))
	var rng_km := float(snap.get("sensor_range_m", 2250.0)) / 1000.0

	if _lbl_modal_subtitle != null:
		_lbl_modal_subtitle.text = "Giờ đảo: %s | Quét: %.1f km (%s) | Không phận: %s" % [time_s, rng_km, aewc_link, atc_short]

	if _hq_c4_lbl_packet != null:
		if has_pkt:
			var stg_vi := AirspaceC4ISRNetwork.stage_label_vi(str(pkt.get("stage", "")))
			var relay_tag := " (Tự động chuyển tiếp 10s)" if bool(pkt.get("auto_relayed", false)) else ""
			var uav_tag := " [UAV-01 EO/IR]" if bool(pkt.get("uav_tagged", false)) else ""
			_hq_c4_lbl_packet.text = "[%s · %s]%s%s\n%s\nGiai đoạn: %s" % [
				str(pkt.get("packet_id", "PKT")),
				str(pkt.get("time_str", time_s)),
				relay_tag,
				uav_tag,
				str(pkt.get("summary_vi", "")),
				stg_vi,
			]
			var iff_s := str(pkt.get("iff", "UNKNOWN"))
			var is_resolved := bool(pkt.get("resolved", false))
			var pcol := Color(0.46, 1.0, 0.68) if (is_resolved or iff_s == AirspaceC4ISRNetwork.IFF_CIVIL_SAFE or iff_s == AirspaceC4ISRNetwork.IFF_FRIENDLY) else (Color(1.0, 0.44, 0.36) if iff_s == AirspaceC4ISRNetwork.IFF_HOSTILE else Color(1.0, 0.86, 0.36))
			_hq_c4_lbl_packet.add_theme_color_override("font_color", pcol)
		else:
			_hq_c4_lbl_packet.text = "Chưa nhận gói tin cảnh báo mới từ Hầm P5 (tự động chuyển tiếp sau 10s khi có mục tiêu, hoặc bấm Kích Hoạt Diễn Tập ADIZ)."
			_hq_c4_lbl_packet.add_theme_color_override("font_color", Color(0.76, 0.94, 0.98))

	var has_unid_civil := false
	var civil_cs := ""
	if _hq_c4_lbl_tracks != null:
		if tracks.is_empty():
			_hq_c4_lbl_tracks.text = "Mục tiêu sống trên mạng C4ISR: 0 (Vùng trời & vùng biển Trường Sa ổn định)."
		else:
			var tlines: PackedStringArray = PackedStringArray()
			for tr_v: Variant in tracks:
				if not (tr_v is Dictionary):
					continue
				var tr := tr_v as Dictionary
				var ttype := str(tr.get("type", ""))
				var iff_s := str(tr.get("iff", "UNKNOWN"))
				if ttype == AirspaceC4ISRNetwork.TRACK_CIVIL_UNID and iff_s != AirspaceC4ISRNetwork.IFF_CIVIL_SAFE:
					has_unid_civil = true
					civil_cs = str(tr.get("callsign", "CIVIL"))
				tlines.append("- %s [%s | %s]: %dm · %03d° · %dm (%s)" % [
					str(tr.get("callsign", "TRK")),
					ttype,
					AirspaceC4ISRNetwork._iff_label_vi(iff_s),
					roundi(float(tr.get("range_m", 0.0))),
					roundi(float(tr.get("bearing_deg", 0.0))),
					roundi(float(tr.get("alt_m", 0.0))),
					str(tr.get("detected_by", "")),
				])
			_hq_c4_lbl_tracks.text = "Mục tiêu C4ISR đang theo dõi (%d):\n%s" % [tracks.size(), "\n".join(tlines)]

	if _hq_c4_lbl_assets != null:
		var s_nw := roundi(float(def_st.get("elev_s400_nw", 0.0)))
		var s_ne := roundi(float(def_st.get("elev_s400_ne", 0.0)))
		var b_el := roundi(float(def_st.get("elev_bastion", 0.0)))
		var ms_cnt := int(def_st.get("active_missile_count", 0))
		_hq_c4_lbl_assets.text = "S-400 TB: %d° (%d/8) | S-400 ĐB: %d° (%d/8) | Bastion-P SE: %d° (%d/4) | Tên lửa đang bay: %d\nC-295 AEW&C 8904: %s | Gói tin HQ: %d | Đánh dấu UAV-01: %d" % [
			s_nw, int(def_st.get("ammo_s400_nw", 8)),
			s_ne, int(def_st.get("ammo_s400_ne", 8)),
			b_el, int(def_st.get("ammo_bastion", 4)),
			ms_cnt,
			aewc_link,
			int(snap.get("hq_packets_sent", 0)),
			int(snap.get("uav_tags_count", 0)),
		]

	if _hq_c4_btn_atc != null:
		var cur_m := str(snap.get("user_airspace_mode", snap.get("atc_mode", AirfieldATCController.MODE_CIVIL_MILITARY)))
		if _atc_ref != null and is_instance_valid(_atc_ref):
			cur_m = _atc_ref.get_user_airspace_mode()
		var in_storm := str(snap.get("atc_mode", "")) == AirfieldATCController.MODE_STORM_HOLD
		if cur_m == AirfieldATCController.MODE_MILITARY_LOCKDOWN:
			_hq_c4_btn_atc.text = (
				"Mở Khóa Không Phận ATC (Chờ sau bão: Phong Tỏa QS -> Dân Sự - QS)"
				if in_storm
				else "Mở Khóa Không Phận ATC (Phong Tỏa QS -> Dân Sự - Quân Sự)"
			)
			UIIcons.apply_button_icon(_hq_c4_btn_atc, "shield", 18, Color(0.45, 0.98, 0.72))
		else:
			_hq_c4_btn_atc.text = (
				"Phong Tỏa Không Phận ATC (Chờ sau bão: Dân Sự - QS -> Phong Tỏa QS)"
				if in_storm
				else "Phong Tỏa Không Phận ATC (Dân Sự - QS -> Phong Tỏa Quân Sự)"
			)
			UIIcons.apply_button_icon(_hq_c4_btn_atc, "warning", 18, Color(1.0, 0.80, 0.30))

	if _hq_c4_btn_civil != null:
		_hq_c4_btn_civil.visible = has_unid_civil
		if has_unid_civil:
			_hq_c4_btn_civil.text = "Xác Minh IFF %s -> XANH (DÂN SỰ AN TOÀN · TRÁNH BẮN NHẦM)" % civil_cs


func _update_photo_wonder_label() -> void:
	if _lbl_photo_wonder == null:
		return
	var cam := get_viewport().get_camera_3d()
	var pos := cam.global_position if cam != null else (_player_ref.global_position if _player_ref != null else Vector3.ZERO)
	var w := GameState.detect_nearby_wonder(pos)
	if not w.is_empty():
		_lbl_photo_wonder.text = "PHÁT HIỆN KỲ QUAN: %s · Chạm Chụp Ảnh!" % str(w["title"])
		if _ico_photo_wonder != null:
			UIIcons.set_icon_rect(_ico_photo_wonder, "star", Color(1.0, 0.90, 0.36))
	else:
		_lbl_photo_wonder.text = "MÁY ẢNH THỦ TRƯỞNG · ĐẠI TÁ QUỐC THÔNG · Kỳ Quan: %d/7 · Chụp lưu Album" % GameState.discovered_wonders.size()
		if _ico_photo_wonder != null:
			UIIcons.set_icon_rect(_ico_photo_wonder, "camera", Color(1.0, 0.92, 0.44))


func _refresh_sub_interior_bar() -> void:
	if _sub_interior_bar == null:
		return
	var show_sub_bar := (
		_hud_mode == "foot"
		and InteriorManager != null
		and InteriorManager.is_inside_interior
		and InteriorManager.current_building_id == "submarine_interior"
	)
	var prev_sub_bar_vis := _sub_interior_bar.visible
	_sub_interior_bar.visible = show_sub_bar
	if prev_sub_bar_vis != show_sub_bar:
		_sync_subtitle_bar_layout()
	if not show_sub_bar or _lbl_sub_int_status == null:
		return
	var kmh := 0.0
	var depth_m := 0.0
	var hdg := 270
	if _sub_ref != null and is_instance_valid(_sub_ref) and _sub_ref.has_method("get_sub_telemetry_dict"):
		var tel_v: Variant = _sub_ref.call("get_sub_telemetry_dict")
		if tel_v is Dictionary:
			var tel := tel_v as Dictionary
			kmh = float(tel.get("speed_kmh", absf(float(tel.get("speed_mps", 0.0))) * GameState.MPS_TO_KMH))
			depth_m = maxf(0.0, float(tel.get("depth", 0.0)))
			hdg = int(tel.get("heading", 270)) % 360
	elif GameState != null:
		kmh = absf(GameState.sub_speed) * GameState.MPS_TO_KMH
		depth_m = maxf(0.0, GameState.sub_depth)
		var sd := GameState.sub_dir
		if sd.length_squared() > 0.001:
			hdg = int(round(fposmod(rad_to_deg(atan2(sd.x, -sd.y)), 360.0))) % 360
	_lbl_sub_int_status.text = "Kilo 636 · %.1f km/h · -%.0fm · HDG %03d°" % [kmh, depth_m, hdg]


func _format_pill_time_text() -> String:
	if GameState == null:
		return "06:30 · T2 · 04/05"
	var t_str: String = GameState.get_time_string()
	if _last_safe_w < 720.0 and GameState.has_method("get_calendar_date"):
		var cal_v: Variant = GameState.call("get_calendar_date")
		if cal_v is Dictionary:
			var cal_d: Dictionary = cal_v as Dictionary
			return "%s · %s %s" % [t_str, str(cal_d.get("weekday_short", "T2")), str(cal_d.get("date_short", "04/05"))]
	if GameState.has_method("get_short_calendar_string"):
		return "%s · %s" % [t_str, GameState.get_short_calendar_string()]
	return t_str


func _refresh_pill_text() -> void:
	if _lbl_pill == null:
		return
	var loc := _get_short_location_vi()
	if _lbl_pill_time != null:
		_lbl_pill_time.text = _format_pill_time_text()
	var w_id := GameState.get_weather_icon_id()
	if _ico_pill_weather != null and w_id != _last_pill_weather_id:
		_last_pill_weather_id = w_id
		var w_col := Color(1.0, 0.88, 0.42)
		if w_id == "moon":
			w_col = Color(0.76, 0.88, 1.0)
		elif w_id == "rain":
			w_col = Color(0.48, 0.86, 1.0)
		elif w_id == "storm":
			w_col = Color(1.0, 0.62, 0.34)
		UIIcons.set_icon_rect(_ico_pill_weather, w_id, w_col)
	_lbl_pill.text = "· %s ·" % loc
	if _lbl_pill_stam != null:
		_lbl_pill_stam.text = "%d%%" % int(round(GameState.stamina))
	if _lbl_pill_prest != null:
		_lbl_pill_prest.text = "%d" % int(round(GameState.prestige))
	if _lbl_pill_morale != null:
		_lbl_pill_morale.text = "%d" % int(round(GameState.morale))
	if _pill_gps_box != null:
		var show_gps := GameState != null and GameState.gps_active
		_pill_gps_box.visible = show_gps
		if show_gps:
			var origin := _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else (_minimap.player_pos if _minimap != null else Vector3.ZERO)
			var dx_g := GameState.gps_target.x - origin.x
			var dz_g := GameState.gps_target.z - origin.z
			var dist_m := sqrt(dx_g * dx_g + dz_g * dz_g)
			var max_name_len := 12 if _last_safe_w < 780.0 else 16
			if _lbl_pill_gps != null:
				_lbl_pill_gps.text = TacticalHUDWidgets.format_gps_readout(GameState.gps_label, dist_m, max_name_len)
			var g_id := UIIcons.resolve_icon_id(GameState.gps_icon)
			if _ico_pill_gps != null and g_id != _last_pill_gps_id:
				_last_pill_gps_id = g_id
				UIIcons.set_icon_rect(_ico_pill_gps, g_id, Color(1.0, 0.86, 0.34))
	_update_top_pill_width()


func _on_pill_gps_gui_input(event: InputEvent) -> void:
	if _pill_gps_box == null or not _pill_gps_box.is_visible_in_tree():
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if AudioManager != null and AudioManager.has_method("play_ui_click"):
				AudioManager.call("play_ui_click")
			tablet_requested.emit(0)
			_pill_gps_box.accept_event()


func _update_top_pill_width() -> void:
	if _top_status_pill == null or _lbl_pill == null:
		return
	var safe_w := maxf(320.0, _last_safe_w)
	var compact_pill := safe_w < 780.0
	var ultra_pill := safe_w < 720.0
	var main_fs := 11 if ultra_pill else (12 if compact_pill else 14)
	var stat_fs := 11 if compact_pill else 13
	if _style_pill != null:
		var pm_h := 10.0 if compact_pill else 16.0
		_style_pill.content_margin_left = pm_h
		_style_pill.content_margin_right = pm_h
	if _pill_row != null:
		_pill_row.add_theme_constant_override("separation", 4 if compact_pill else 6)
	if _lbl_pill_time != null:
		_lbl_pill_time.text = _format_pill_time_text()
		_lbl_pill_time.add_theme_font_size_override("font_size", main_fs)
	_lbl_pill.add_theme_font_size_override("font_size", main_fs)
	for sl: Label in [_lbl_pill_stam, _lbl_pill_prest, _lbl_pill_morale, _lbl_pill_gps]:
		if sl != null:
			sl.add_theme_font_size_override("font_size", stat_fs)

	var tr_w := 294.0 if ultra_pill else 348.0
	if _tr_vbox != null and _tr_vbox.visible:
		var measured_tr := _tr_vbox.get_combined_minimum_size().x
		if measured_tr > 40.0:
			tr_w = measured_tr
	var max_pill_w := clampf(safe_w - tr_w - 8.0, 176.0, 680.0)
	var font := _lbl_pill.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var loc_w := 140.0
	if font != null:
		loc_w = ceilf(font.get_string_size(_lbl_pill.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, main_fs).x) + 4.0

	var other_w := 22.0 if compact_pill else 34.0
	if _pill_row != null:
		var sep := float(_pill_row.get_theme_constant("separation"))
		var vis_cnt := 0
		for ch in _pill_row.get_children():
			if ch is Control and (ch as Control).visible:
				vis_cnt += 1
				if ch != _lbl_pill:
					other_w += (ch as Control).get_combined_minimum_size().x
		if vis_cnt > 1:
			other_w += sep * float(vis_cnt - 1)

	var avail_loc_w := maxf(36.0, max_pill_w - other_w)
	_lbl_pill.custom_minimum_size.x = minf(loc_w, avail_loc_w)
	var final_w := minf(max_pill_w, other_w + _lbl_pill.custom_minimum_size.x)
	_top_status_pill.offset_left = 0.0
	_top_status_pill.offset_right = final_w
	_top_status_pill.size.x = final_w


func _get_short_location_vi() -> String:
	if InteriorManager.is_inside_interior:
		return InteriorManager.current_building_name
	if _player_ref == null or not is_instance_valid(_player_ref):
		return "Đảo Trường Sa Lớn"
	var p := _player_ref.global_position
	if Vector2(p.x - 220.0, p.z - 2620.0).length() < 115.0:
		return "Giàn Khoan ĐẠI HÙNG-TS"
	if Vector2(p.x - 550.0, p.z - 2710.0).length() < 130.0:
		return "FSO Trường Sa-01"
	if p.distance_to(Vector3(1555.0, 12.0, 1315.0)) < 110.0:
		return "Nhà Giàn DK1/15"
	if p.distance_to(Vector3(-720.0, 2.0, -1650.0)) < 160.0:
		return "Đảo Song Tử Tây"
	if p.distance_to(Vector3(1320.0, 2.0, 340.0)) < 150.0:
		return "Đảo Sinh Tồn"
	if p.distance_to(Vector3(-1350.0, 2.0, -280.0)) < 160.0:
		return "Đảo Nam Yết"
	if p.distance_to(Vector3(-1275.0, 0.0, -1515.0)) < 180.0:
		return "Bãi San Hô Cạn"
	if p.distance_to(Vector3(2260.0, -182.0, -2500.0)) < 220.0:
		return "Rãnh 250m · Tàu Cổ"
	if OceanPhysics.is_inside_chief_house_reserve(p.x, p.z, 3.0):
		return "Nhà Riêng"
	var dist_lh := Vector2(p.x - 216.0, p.z + 138.0).length()
	if p.y >= 26.0 and dist_lh < 12.0:
		return "Ban Công Hải Đăng 30m"
	if dist_lh < 18.0:
		return "Mũi Hải Đăng Trường Sa"
	if p.x >= 146.0 and p.x <= 200.0 and p.z >= -150.0 and p.z <= -104.0:
		return "Trận Địa Bastion-P"
	if p.x <= -178.0 and p.z >= -320.0 and p.z <= -244.0:
		return "Trận Địa S-400 Tây Bắc"
	if p.x >= 178.0 and p.z >= -320.0 and p.z <= -244.0:
		return "Trận Địa S-400 Đông Bắc"
	if p.x >= -50.0 and p.x <= 10.0 and p.z >= -398.0 and p.z <= -360.0:
		return "Hầm Cảnh Báo Sớm"
	if p.x >= 105.0 and p.x <= 135.0 and p.z >= -228.0 and p.z <= -204.0:
		return "Trụ Sở Dầu Khí Biển Đông"
	if p.x >= 146.0 and p.x <= 250.0 and p.z >= -248.0 and p.z <= -148.0:
		return "Lữ Đoàn 147"
	if (p.x >= 398.0 and p.x <= 452.0 and p.z >= -16.0 and p.z <= 156.0) or (p.x >= 354.0 and p.x <= 402.0 and p.z >= -14.0 and p.z <= 8.0):
		return "Cầu Cảng Kỳ Hạm HQ-179"
	if p.z >= -40.0 and p.z <= 125.0 and p.x >= 248.0 and p.x <= 360.0:
		return "Xưởng Molniya · Zone B"
	if p.z >= -24.0 and p.z <= 125.0 and p.x >= 190.0 and p.x < 248.0:
		return "Cầu Cảng 3 · CSB 8002 / 8005"
	if p.z > -24.0 and p.x >= 6.0 and p.x < 190.0:
		return "Quân Cảng"
	if p.z > -60.0 and p.x < -14.0 and p.x > -120.0:
		return "Cảng Đất Liền"
	if p.x >= 26.0 and p.x <= 56.0 and p.z >= -148.0 and p.z <= -126.0:
		return "Kho Hậu Cần - Kỹ Thuật"
	if p.x >= -255.0 and p.x <= -209.0 and p.z >= -232.0 and p.z <= -189.0:
		return "Khu Văn Hóa · Bóng Chuyền"
	if p.z > -142.0 and p.x <= -140.0:
		return "Âu Tàu Ngư Dân"
	if p.x >= -60.0 and p.x <= -30.0 and p.z >= -186.0 and p.z <= -158.0:
		return "Nhà Khách Thủ Đô"
	if p.x >= -138.0 and p.x <= -114.0 and p.z >= -175.0 and p.z <= -154.0:
		return "Bệnh Viện Quân Dân Y"
	if (p.x < -65.0 and p.z <= -142.0) or (p.x > -140.0 and p.x <= -94.0 and p.z > -142.0 and p.z <= -118.0):
		return "Thị Trấn Trường Sa"
	if p.x >= 55.0 and p.x <= 100.0 and p.z >= -278.0 and p.z <= -235.0:
		return "Nhà Ga Hàng Không"
	if p.z < -248.0 and absf(p.x) < 190.0:
		return "Sân Bay 09/27"
	return "Quảng Trường Đảo"


func _apply_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, safe_padding)
	var inset_l := _safe_root.offset_left
	var inset_t := _safe_root.offset_top
	var inset_r := -_safe_root.offset_right
	var inset_b := -_safe_root.offset_bottom
	if _toast_safe_root != null:
		_toast_safe_root.offset_left = inset_l
		_toast_safe_root.offset_top = inset_t
		_toast_safe_root.offset_right = -inset_r
		_toast_safe_root.offset_bottom = -inset_b
	if _modal_safe_root != null:
		_modal_safe_root.offset_left = inset_l
		_modal_safe_root.offset_top = inset_t
		_modal_safe_root.offset_right = -inset_r
		_modal_safe_root.offset_bottom = -inset_b

	# Responsive clamping so bottom bars, modals, minimap & toasts NEVER overflow or collide at 1.15x/1.30x UI scale!
	var safe_w := maxf(320.0, vp_size.x - inset_l - inset_r)
	var safe_h := maxf(240.0, vp_size.y - inset_t - inset_b)
	_last_safe_w = safe_w
	_last_safe_h = safe_h
	var map_sz := 148.0
	var tr_sep := 8
	var top_btn_h := 50.0
	if safe_h < 262.0:
		map_sz = 84.0
		tr_sep = 4
		top_btn_h = 44.0
	elif safe_h < 290.0:
		map_sz = 96.0
		tr_sep = 4
		top_btn_h = 46.0
	elif safe_h < 340.0:
		map_sz = 104.0
		tr_sep = 4
		top_btn_h = 48.0
	elif safe_h < 356.0:
		map_sz = 124.0
		tr_sep = 6
		top_btn_h = 50.0
	var narrow_top := safe_w < 720.0
	if _tr_vbox != null:
		_tr_vbox.add_theme_constant_override("separation", tr_sep)
		_tr_vbox.offset_left = -302.0 if narrow_top else -368.0
		_tr_vbox.offset_bottom = top_btn_h + float(tr_sep) + map_sz + 4.0
	if _btn_tablet != null:
		_btn_tablet.custom_minimum_size = Vector2(94.0 if narrow_top else 108.0, top_btn_h)
	for b_top in [_btn_flycam, _btn_photo, _btn_view, _btn_settings, _btn_binoculars]:
		if b_top != null:
			b_top.custom_minimum_size = Vector2(46.0 if narrow_top else 54.0, top_btn_h)
	if _minimap != null:
		_minimap.custom_minimum_size = Vector2(map_sz, map_sz)
	if _interact_row != null:
		if safe_h < 262.0:
			_interact_row.offset_top = -104.0
			_interact_row.offset_bottom = -58.0
		elif safe_h < 290.0:
			_interact_row.offset_top = -114.0
			_interact_row.offset_bottom = -64.0
		elif safe_h < 340.0:
			_interact_row.offset_top = -124.0
			_interact_row.offset_bottom = -72.0
		else:
			_interact_row.offset_top = -138.0
			_interact_row.offset_bottom = -80.0
	var inter_h := 44.0 if safe_h < 262.0 else (46.0 if safe_h < 290.0 else (48.0 if safe_h < 340.0 else 54.0))
	if _btn_interact != null:
		_btn_interact.custom_minimum_size = Vector2(196.0, inter_h)
	if _btn_chauffeur_board != null:
		_btn_chauffeur_board.custom_minimum_size = Vector2(196.0, inter_h)
	if _br_actions_row != null:
		if safe_h < 262.0:
			_br_actions_row.offset_top = -54.0
			_br_actions_row.offset_bottom = -4.0
		elif safe_h < 290.0:
			_br_actions_row.offset_top = -58.0
			_br_actions_row.offset_bottom = -4.0
		elif safe_h < 340.0:
			_br_actions_row.offset_top = -64.0
			_br_actions_row.offset_bottom = -4.0
		else:
			_br_actions_row.offset_top = -70.0
			_br_actions_row.offset_bottom = -6.0
	var act_sq := 44.0 if safe_h < 262.0 else (48.0 if safe_h < 290.0 else (50.0 if safe_h < 340.0 else 56.0))
	var jump_sq := 48.0 if safe_h < 262.0 else (52.0 if safe_h < 290.0 else (56.0 if safe_h < 340.0 else 62.0))
	if _btn_salute != null:
		_btn_salute.custom_minimum_size = Vector2(act_sq, act_sq)
	if _btn_sprint != null:
		_btn_sprint.custom_minimum_size = Vector2(act_sq, act_sq)
	if _btn_jump != null:
		_btn_jump.custom_minimum_size = Vector2(jump_sq, jump_sq)
	if _btn_call_jeep != null:
		_btn_call_jeep.custom_minimum_size = Vector2(102.0 if safe_h < 262.0 else (106.0 if safe_h < 290.0 else (110.0 if safe_h < 340.0 else 118.0)), 44.0 if safe_h < 262.0 else (46.0 if safe_h < 290.0 else (48.0 if safe_h < 340.0 else 52.0)))
	if _sit_chill_panel != null:
		var sit_hw := minf(420.0 if _hq_chair_idle_convene else 350.0, (safe_w - 14.0) * 0.5)
		_sit_chill_panel.offset_left = -sit_hw
		_sit_chill_panel.offset_right = sit_hw
		var narrow_sit := safe_w < 780.0
		if _btn_sit_convene != null:
			_refresh_sit_convene_button_label()
		if _btn_sit_stand != null:
			_btn_sit_stand.text = "Đứng Dậy" if (narrow_sit and _hq_chair_idle_convene) else "Đứng Dậy (E / Space)"
			_btn_sit_stand.custom_minimum_size = Vector2(106.0 if (narrow_sit and _hq_chair_idle_convene) else 184.0, 44.0 if safe_h < 420.0 else 48.0)
			_btn_sit_stand.add_theme_font_size_override("font_size", 11 if (narrow_sit and _hq_chair_idle_convene) else 13)
		if _btn_sit_photo != null:
			_btn_sit_photo.custom_minimum_size = Vector2(46.0 if narrow_sit else 52.0, 44.0 if safe_h < 420.0 else 48.0)
	_apply_chauffeur_top_layout(safe_w)
	if _chauffeur_dest_bar != null:
		var btn_count := maxi(_chauffeur_dest_btns.size(), 1)
		var use_two_rows := (safe_w < 920.0)
		var cols := 4 if use_two_rows else btn_count
		if _chauffeur_dest_grid != null:
			_chauffeur_dest_grid.columns = cols
		var ch_hw := minf(350.0, safe_w * 0.48) if use_two_rows else minf(440.0, safe_w * 0.49)
		_chauffeur_dest_bar.offset_left = -ch_hw
		_chauffeur_dest_bar.offset_right = ch_hw
		_chauffeur_dest_bar.offset_top = -118.0 if use_two_rows else -68.0
		_chauffeur_dest_bar.offset_bottom = -6.0
		var pad_total := 24.0 + float(cols - 1) * 4.0
		var btn_min_w := clampf((ch_hw * 2.0 - pad_total) / float(cols), 68.0, 144.0)
		for b in _chauffeur_dest_btns:
			if b != null:
				b.custom_minimum_size = Vector2(btn_min_w, 48.0)
	if _sub_interior_bar != null:
		var narrow := safe_w < 840.0
		_sub_interior_bar.offset_top = 46.0 if narrow else 48.0
		if _lbl_sub_int_status != null:
			_lbl_sub_int_status.add_theme_font_size_override("font_size", 12 if narrow else 14)
		if _btn_sub_ext_pilot != null:
			_btn_sub_ext_pilot.custom_minimum_size = Vector2(138.0 if narrow else 152.0, 48.0)
			_btn_sub_ext_pilot.add_theme_font_size_override("font_size", 13 if narrow else 14)
	_update_modal_panel_bounds()
	_update_debate_bar_bounds()
	if _dialogue_panel != null:
		var dlg_hw: float = minf(360.0, (safe_w - 16.0) * 0.5)
		_dialogue_panel.offset_left = -dlg_hw
		_dialogue_panel.offset_right = dlg_hw
		var dlg_narrow: bool = safe_w < 740.0
		if _dlg_btn_row != null:
			_dlg_btn_row.add_theme_constant_override("separation", 6 if dlg_narrow else 8)
		var dlg_btn_fs: int = 12 if dlg_narrow else 13
		for db: Button in [_btn_dlg_encourage, _btn_dlg_news, _btn_dlg_report]:
			if db != null:
				db.add_theme_font_size_override("font_size", dlg_btn_fs)
		_sync_dialogue_panel_height()
	if _pet_dog_panel != null:
		var dog_hw := minf(280.0, (safe_w - 20.0) * 0.5)
		_pet_dog_panel.offset_left = -dog_hw
		_pet_dog_panel.offset_right = dog_hw
		var dog_h := minf(132.0, maxf(114.0, safe_h - 14.0))
		_pet_dog_panel.offset_top = -dog_h
		_pet_dog_panel.offset_bottom = -10.0
	if _photo_wonder_pill != null:
		var wp_w := minf(510.0, safe_w - 24.0)
		_photo_wonder_pill.offset_left = -wp_w * 0.5
		_photo_wonder_pill.offset_right = wp_w * 0.5
	_update_top_pill_width()
	_layout_morning_bulletin_card()
	_sync_subtitle_bar_layout()
	_recalc_joystick_default_center()


func _apply_chauffeur_top_layout(safe_w_override: float = -1.0) -> void:
	var safe_w := safe_w_override
	if safe_w <= 0.0:
		var vp := get_viewport()
		if vp == null or _safe_root == null:
			return
		var vp_sz := vp.get_visible_rect().size
		safe_w = maxf(320.0, vp_sz.x - _safe_root.offset_left + _safe_root.offset_right)
	var hoist_vis := (_btn_chauf_hoist != null and _btn_chauf_hoist.visible)
	var narrow := safe_w < 780.0
	var ultra := safe_w < 640.0
	var sep := 4 if narrow else 6
	var btn_fs := 12 if narrow else 13
	var w_hoist := (84.0 if ultra else (106.0 if narrow else 126.0)) if hoist_vis else 0.0
	var w_cam := 64.0 if ultra else (84.0 if narrow else 108.0)
	var w_map := 56.0 if ultra else (68.0 if narrow else 80.0)
	var w_ext := 64.0 if ultra else (88.0 if narrow else 110.0)
	var vis_cnt := 4 if hoist_vis else 3
	var tr_w := w_hoist + w_cam + w_map + w_ext + float(sep * (vis_cnt - 1)) + 4.0

	if _chauffeur_top_right != null:
		_chauffeur_top_right.add_theme_constant_override("separation", sep)
		_chauffeur_top_right.offset_left = -tr_w
		_chauffeur_top_right.offset_right = 0.0
	if _btn_chauf_hoist != null:
		_btn_chauf_hoist.text = "Cẩu Tàu" if narrow else "Cẩu Lên Tàu"
		_btn_chauf_hoist.custom_minimum_size = Vector2(maxf(w_hoist, 84.0), 48.0)
		_btn_chauf_hoist.add_theme_font_size_override("font_size", btn_fs)
	if _btn_chauf_cam != null:
		_btn_chauf_cam.text = "Cam" if ultra else ("Góc" if narrow else "Góc Nhìn")
		_btn_chauf_cam.custom_minimum_size = Vector2(w_cam, 48.0)
		_btn_chauf_cam.add_theme_font_size_override("font_size", btn_fs)
	if _btn_chauf_map != null:
		_btn_chauf_map.custom_minimum_size = Vector2(w_map, 48.0)
		_btn_chauf_map.add_theme_font_size_override("font_size", btn_fs)
	if _btn_chauf_exit != null:
		_btn_chauf_exit.text = "Rời" if ultra else _chauffeur_exit_full_label
		_btn_chauf_exit.custom_minimum_size = Vector2(w_ext, 48.0)
		_btn_chauf_exit.add_theme_font_size_override("font_size", btn_fs)
	if _chauffeur_top_pill != null:
		_chauffeur_top_pill.offset_right = clampf(safe_w - tr_w - 10.0, 160.0, 520.0)
	if _lbl_chauffeur_status != null:
		_lbl_chauffeur_status.add_theme_font_size_override("font_size", 12 if narrow else 14)


func _recalc_joystick_default_center() -> void:
	if get_viewport() == null or _safe_root == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var inset_l := _safe_root.offset_left
	var inset_b := -_safe_root.offset_bottom
	var j_rad := _active_joystick_radius()
	var joy_off := GameState.joystick_offset if GameState != null else Vector2(0.12, 0.12)
	_joystick_default_center = JoystickCustomizerOverlay.compute_joystick_center(vp_size, inset_l, inset_b, j_rad, joy_off)
	if _joystick_touch_id == -1 and not _mouse_joystick_active:
		_joystick_origin = _joystick_default_center
		_joystick_knob = _joystick_default_center
	elif GameState != null and GameState.joystick_fixed:
		_joystick_origin = _joystick_default_center
	if _joystick_overlay != null:
		_joystick_overlay.queue_redraw()


func _sync_touch_look_state() -> void:
	if GameState != null:
		GameState.touch_look_active = (_look_touch_id != -1) or _mouse_look_active


func _cancel_active_touches() -> void:
	_reset_sprint_state()
	_joystick_touch_id = -1
	_mouse_joystick_active = false
	_mouse_look_active = false
	_look_touch_id = -1
	_sync_touch_look_state()
	_joystick_origin = _joystick_default_center
	_joystick_knob = _joystick_default_center
	_set_move_vec(Vector2.ZERO)
	if _joystick_overlay != null:
		_joystick_overlay.queue_redraw()


func _is_point_over_interactive_ui(pos: Vector2) -> bool:
	if _tablet_open or is_modal_open():
		return true
	if _camera_mode_open:
		for ctrl in [_btn_shutter, _btn_photo_close]:
			if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
				return true
		return false
	if _sit_chill_layer != null and _sit_chill_layer.visible:
		for ctrl in [_btn_sit_convene, _btn_sit_photo, _btn_sit_stand, _sit_chill_panel]:
			if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
				return true
		return false
	if _chauffeur_layer != null and _chauffeur_layer.visible:
		for ctrl in [_btn_chauf_hoist, _btn_chauf_cam, _btn_chauf_map, _btn_chauf_exit, _chauffeur_dest_bar]:
			if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
				return true
		for b in _chauffeur_dest_btns:
			if b != null and b.visible and b.get_global_rect().has_point(pos):
				return true
		return false
	if _explore_layer != null and _explore_layer.visible:
		if _morning_bulletin_panel != null and _morning_bulletin_panel.visible and _morning_bulletin_panel.get_global_rect().has_point(pos):
			return true
		for ctrl in [_pill_gps_box, _btn_tablet, _btn_flycam, _btn_photo, _btn_view, _btn_settings, _btn_binoculars, _minimap, _btn_sub_ext_pilot, _sub_interior_bar, _btn_interact, _btn_chauffeur_board]:
			if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
				return true
	if _br_actions_row != null and _br_actions_row.visible:
		for ctrl in [_btn_call_jeep, _btn_salute, _btn_sprint, _btn_jump]:
			if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
				return true
	# Explicit multi-touch hit-test across ALL registered sibling HUD layers (VehicleHUD, SubmarineHUD, CSB8002HUD, PerfAnalogHUD)
	# Fixes iOS first-touch & multi-finger (index >= 1) bleed-through where gui_get_hovered_control() is null!
	for sh in _sibling_huds:
		if sh != null and is_instance_valid(sh) and sh.visible:
			if _has_interactive_control_at(sh, pos):
				return true

	# Fallback hovered check for any transient GUI popups/controls (must actually contain `pos` for multi-touch!)
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != null and hovered != _joystick_overlay and hovered.is_visible_in_tree() and hovered.get_global_rect().has_point(pos):
		if hovered is BaseButton or hovered is Range or hovered is LineEdit or hovered is TextEdit or hovered.mouse_filter == Control.MOUSE_FILTER_STOP:
			return true
	return false


func _has_interactive_control_at(node: Node, pos: Vector2) -> bool:
	if node is Control:
		var ctrl := node as Control
		if not ctrl.is_visible_in_tree():
			return false
		var interactive := (ctrl is BaseButton or ctrl is Range or ctrl is LineEdit or ctrl is TextEdit or ctrl.mouse_filter == Control.MOUSE_FILTER_STOP)
		if interactive and ctrl.get_global_rect().has_point(pos):
			return true
	for child in node.get_children():
		if _has_interactive_control_at(child, pos):
			return true
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	if GameState.title_screen_open or GameState.cinematic_playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _camera_mode_open:
				close_photo_mode()
				get_viewport().set_input_as_handled()
			elif is_npc_dialogue_open():
				close_npc_dialogue()
				get_viewport().set_input_as_handled()
			elif is_pet_dog_menu_open():
				close_pet_dog_menu()
				get_viewport().set_input_as_handled()
			elif is_hq_debate_bar_open():
				close_hq_debate_bar(true)
				get_viewport().set_input_as_handled()
			elif is_modal_open():
				close_modal()
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_P and not _tablet_open and not is_modal_open() and (_camera_mode_open or (not _minigame_hidden and not GameState.modal_open)):
			# Do NOT hijack KEY_P when piloting SSN-189 Submarine, CSB 8002, or UAV/Flycam!
			if (_hud_mode == "submarine" or _hud_mode == "onboard_walk" or _hud_mode == "uav") and not _camera_mode_open:
				return
			if _hud_mode == "sit_chill" and not _camera_mode_open:
				sit_chill_photo_pressed.emit()
				get_viewport().set_input_as_handled()
				return
			if _camera_mode_open:
				close_photo_mode()
			else:
				open_photo_mode()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _binoculars_open or GameState.is_gameplay_input_blocked() or _hud_mode == "title" or _hud_mode == "uav" or _minigame_hidden:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _is_point_over_interactive_ui(mb.position):
				return
			var vp_size := get_viewport().get_visible_rect().size
			var split_x := vp_size.x * 0.45
			var j_rad := _active_joystick_radius()
			var is_fixed := (GameState == null or GameState.joystick_fixed)
			var orbit_only_mode := _camera_mode_open or _hud_mode == "sit_chill" or _hud_mode == "chauffeur" or _hud_mode == "vehicle" or _hud_mode == "submarine"
			if GameState.iphone_test_mode:
				# 100% iPhone-identical mouse-as-finger touch handling:
				# Fixed mode: touches within 1.45*r of _joystick_default_center lock to joystick; ANY other touch rotates camera!
				# Floating mode: left 45% -> floating joystick; right 55% (or orbit-only modes) -> camera look!
				var hit_fixed_joy := is_fixed and _touch_controls_enabled and not orbit_only_mode and _joystick_touch_id == -1 and not _mouse_joystick_active and mb.position.distance_to(_joystick_default_center) <= j_rad * 1.45
				var hit_float_joy := (not is_fixed) and _touch_controls_enabled and not orbit_only_mode and mb.position.x < split_x and _joystick_touch_id == -1 and not _mouse_joystick_active
				if hit_fixed_joy:
					_mouse_joystick_active = true
					_joystick_origin = _joystick_default_center
					_update_joystick_from_pos(mb.position)
					get_viewport().set_input_as_handled()
				elif hit_float_joy:
					var min_y := j_rad + 72.0
					_mouse_joystick_active = true
					if mb.position.distance_to(_joystick_default_center) <= j_rad * 1.25:
						_joystick_origin = _joystick_default_center
						_update_joystick_from_pos(mb.position)
					else:
						_joystick_origin = Vector2(
							clampf(mb.position.x, j_rad + 14.0, split_x - 20.0),
							clampf(mb.position.y, min_y, vp_size.y - j_rad - 14.0)
						)
						_joystick_knob = _joystick_origin
						_set_move_vec(Vector2.ZERO)
						_joystick_overlay.queue_redraw()
					get_viewport().set_input_as_handled()
				elif not _mouse_look_active and _look_touch_id == -1:
					_mouse_look_active = true
					_mouse_look_pos = mb.position
					_sync_touch_look_state()
					_update_joystick_visibility()
					get_viewport().set_input_as_handled()
			elif _touch_controls_enabled and not orbit_only_mode and _joystick_touch_id == -1 and not _mouse_joystick_active:
				if mb.position.distance_to(_joystick_default_center) <= j_rad * 1.45:
					_mouse_joystick_active = true
					_joystick_origin = _joystick_default_center
					_update_joystick_from_pos(mb.position)
					get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not touch.pressed:
			return
		if _is_point_over_interactive_ui(touch.position):
			return
		var vp_size := get_viewport().get_visible_rect().size
		var split_x := vp_size.x * 0.45
		var j_rad := _active_joystick_radius()
		var is_fixed := (GameState == null or GameState.joystick_fixed)
		var orbit_only_mode := _camera_mode_open or _hud_mode == "sit_chill" or _hud_mode == "chauffeur" or _hud_mode == "vehicle" or _hud_mode == "submarine"
		var hit_fixed_joy := is_fixed and _touch_controls_enabled and not orbit_only_mode and _joystick_touch_id == -1 and touch.position.distance_to(_joystick_default_center) <= j_rad * 1.45
		var hit_float_joy := (not is_fixed) and _touch_controls_enabled and not orbit_only_mode and touch.position.x < split_x and _joystick_touch_id == -1
		if hit_fixed_joy:
			_joystick_touch_id = touch.index
			_joystick_origin = _joystick_default_center
			_update_joystick_from_pos(touch.position)
		elif hit_float_joy:
			var min_y := j_rad + 72.0
			_joystick_touch_id = touch.index
			_joystick_origin = Vector2(
				clampf(touch.position.x, j_rad + 14.0, split_x - 20.0),
				clampf(touch.position.y, min_y, vp_size.y - j_rad - 14.0)
			)
			_joystick_knob = _joystick_origin
			_set_move_vec(Vector2.ZERO)
			_joystick_overlay.queue_redraw()
		elif _look_touch_id == -1:
			_look_touch_id = touch.index
			_sync_touch_look_state()


func _update_joystick_from_pos(pos: Vector2) -> void:
	var j_rad := _active_joystick_radius()
	var offset := pos - _joystick_origin
	var clamped := offset.limit_length(j_rad)
	_joystick_knob = _joystick_origin + clamped
	var normalized := clamped / j_rad
	if normalized.length() < joystick_deadzone:
		normalized = Vector2.ZERO
	_set_move_vec(normalized)
	_joystick_overlay.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or _binoculars_open or GameState.is_gameplay_input_blocked() or _hud_mode == "title" or _hud_mode == "uav" or _minigame_hidden:
		if _joystick_touch_id != -1 or _mouse_joystick_active or _mouse_look_active or _look_touch_id != -1 or _sprint_touch_id != -1 or _sprint_btn_down or _sprint_hold_emitted:
			_cancel_active_touches()
		return
	if _sprint_btn_down and event is InputEventMouseButton:
		var smb := event as InputEventMouseButton
		if smb.device != InputEvent.DEVICE_ID_EMULATION and smb.button_index == MOUSE_BUTTON_LEFT and not smb.pressed:
			_sprint_btn_down = false
			_sync_sprint_hold_state()
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device != InputEvent.DEVICE_ID_EMULATION:
			if st.pressed:
				if _pill_gps_box != null and _pill_gps_box.is_visible_in_tree() and _pill_gps_box.get_global_rect().grow(6.0).has_point(st.position) and not (_minimap != null and _minimap._is_point_over_perf_hud(st.position)):
					if AudioManager != null and AudioManager.has_method("play_ui_click"):
						AudioManager.call("play_ui_click")
					tablet_requested.emit(0)
					get_viewport().set_input_as_handled()
					return
				if _sprint_touch_id == -1 and _btn_sprint != null and _btn_sprint.is_visible_in_tree() and _can_sprint_button_be_active() and _btn_sprint.get_global_rect().has_point(st.position):
					_sprint_touch_id = st.index
					_sync_sprint_hold_state()
					get_viewport().set_input_as_handled()
					return
				if st.index > 0 and _btn_binoculars != null and _btn_binoculars.is_visible_in_tree() and _btn_binoculars.get_global_rect().has_point(st.position):
					_on_binoculars_pressed()
					get_viewport().set_input_as_handled()
					return
			elif st.index == _sprint_touch_id:
				_sprint_touch_id = -1
				_sprint_btn_down = false
				_sync_sprint_hold_state()
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventScreenDrag and _sprint_touch_id != -1:
		var sd := event as InputEventScreenDrag
		if sd.device != InputEvent.DEVICE_ID_EMULATION and sd.index == _sprint_touch_id:
			if _btn_sprint == null or not _btn_sprint.is_visible_in_tree() or not _can_sprint_button_be_active() or not _btn_sprint.get_global_rect().grow(32.0).has_point(sd.position):
				_sprint_touch_id = -1
				_sprint_btn_down = false
				_sync_sprint_hold_state()
			get_viewport().set_input_as_handled()
			return
	if _mouse_joystick_active:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_mouse_joystick_active = false
				_joystick_origin = _joystick_default_center
				_joystick_knob = _joystick_default_center
				_set_move_vec(Vector2.ZERO)
				_joystick_overlay.queue_redraw()
				return
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != InputEvent.DEVICE_ID_EMULATION:
				if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
					_mouse_joystick_active = false
					_joystick_origin = _joystick_default_center
					_joystick_knob = _joystick_default_center
					_set_move_vec(Vector2.ZERO)
					_joystick_overlay.queue_redraw()
				else:
					_update_joystick_from_pos(mm.position)
				return
	if _mouse_look_active:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_mouse_look_active = false
				_sync_touch_look_state()
				_update_joystick_visibility()
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != InputEvent.DEVICE_ID_EMULATION:
				if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
					_mouse_look_active = false
					_sync_touch_look_state()
					_update_joystick_visibility()
				else:
					_mouse_look_pos = mm.position
					look_dragged.emit(mm.relative * GameState.touch_sensitivity)
					_joystick_overlay.queue_redraw()
					get_viewport().set_input_as_handled()
				return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not touch.pressed:
			if touch.index == _joystick_touch_id:
				_joystick_touch_id = -1
				_joystick_origin = _joystick_default_center
				_joystick_knob = _joystick_default_center
				_set_move_vec(Vector2.ZERO)
				_joystick_overlay.queue_redraw()
			elif touch.index == _look_touch_id:
				_look_touch_id = -1
				_sync_touch_look_state()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if drag.index == _joystick_touch_id:
			_update_joystick_from_pos(drag.position)
		elif drag.index == _look_touch_id:
			look_dragged.emit(drag.relative * GameState.touch_sensitivity)


func _set_move_vec(vec: Vector2) -> void:
	_current_move = vec
	move_changed.emit(_current_move)


func _draw_virtual_joystick() -> void:
	var no_joy_mode := (_hud_mode == "title" or _hud_mode == "sit_chill" or _hud_mode == "chauffeur" or _hud_mode == "uav" or _hud_mode == "vehicle" or _hud_mode == "submarine")
	var show_joy := _touch_controls_enabled and not no_joy_mode and not _tablet_open and not _camera_mode_open and not _defense_console_open and not is_modal_open() and not _minigame_hidden
	if show_joy:
		var j_rad := _active_joystick_radius()
		var active := (_joystick_touch_id != -1) or _mouse_joystick_active
		var sprinting := active and (_current_move.length() > 0.90 or _sprint_visual_active)
		var ring_fill := Color(0.03, 0.11, 0.21, 0.44 if active else 0.26)
		var ring_border := Color(1.0, 0.86, 0.34, 0.92) if sprinting else Color(0.32, 0.86, 0.98, 0.90 if active else 0.58)
		var knob_fill := Color(1.0, 0.88, 0.38, 0.92) if sprinting else Color(0.36, 0.88, 0.98, 0.90 if active else 0.62)
		_joystick_overlay.draw_circle(_joystick_origin, j_rad, ring_fill)
		_joystick_overlay.draw_arc(_joystick_origin, j_rad, 0.0, TAU, 40, ring_border, 2.4 if active else 2.0, true)
		_joystick_overlay.draw_arc(_joystick_origin, j_rad * 0.90, 0.0, TAU, 32, Color(ring_border.r, ring_border.g, ring_border.b, 0.22), 1.0, true)
		# Crisp iPhone directional cardinal ticks inside joystick rim
		var tick_col := Color(0.75, 0.94, 1.0, 0.52 if active else 0.32)
		for dir in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			var p0: Vector2 = _joystick_origin + dir * (j_rad - 11.0)
			var p1: Vector2 = _joystick_origin + dir * (j_rad - 4.0)
			_joystick_overlay.draw_line(p0, p1, tick_col, 2.0, true)
		# Thumbstick knob + glossy specular center
		var knob_r := j_rad * 0.36
		_joystick_overlay.draw_circle(_joystick_knob, knob_r + 3.0, Color(knob_fill.r, knob_fill.g, knob_fill.b, 0.20 if active else 0.10))
		_joystick_overlay.draw_circle(_joystick_knob, knob_r, knob_fill)
		_joystick_overlay.draw_arc(_joystick_knob, knob_r, 0.0, TAU, 24, Color(0.95, 0.99, 1.0, 0.82), 1.4, true)
		_joystick_overlay.draw_circle(_joystick_knob + Vector2(-knob_r * 0.22, -knob_r * 0.24), knob_r * 0.28, Color(1.0, 1.0, 1.0, 0.32))

	# Subtle iPhone finger-drag indicator ring when rotating camera with LMB in --iphone-test mode
	if _mouse_look_active and GameState.iphone_test_mode:
		_joystick_overlay.draw_circle(_mouse_look_pos, 22.0, Color(0.28, 0.86, 1.0, 0.14))
		_joystick_overlay.draw_arc(_mouse_look_pos, 22.0, 0.0, TAU, 28, Color(0.42, 0.92, 1.0, 0.72), 1.8, true)
		_joystick_overlay.draw_circle(_mouse_look_pos, 5.0, Color(0.92, 0.98, 1.0, 0.82))


# ==============================================================================
# V15.0.0 QUIET BADGE DOT, MORNING BULLETIN, END-OF-DAY JOURNAL,
# FAMILY INTERACTIVE CARD & QUICK DESK INBOX OVERLAY
# ==============================================================================
func _get_daily_life_director() -> Node:
	if _daily_life_ref != null and is_instance_valid(_daily_life_ref):
		return _daily_life_ref
	var n: Node = get_node_or_null("/root/DailyLifeDirector")
	if n != null and is_instance_valid(n):
		_daily_life_ref = n
	return _daily_life_ref


func _bind_daily_life_director_signals() -> void:
	var dld := _get_daily_life_director()
	if dld == null:
		return
	if dld.has_signal("command_log_added") and not dld.is_connected("command_log_added", _on_daily_life_badge_log):
		dld.connect("command_log_added", _on_daily_life_badge_log)
	if dld.has_signal("inbox_updated") and not dld.is_connected("inbox_updated", _on_daily_life_badge_inbox):
		dld.connect("inbox_updated", _on_daily_life_badge_inbox)


func _disconnect_daily_life_director_signals() -> void:
	var dld: Node = _daily_life_ref if (_daily_life_ref != null and is_instance_valid(_daily_life_ref)) else get_node_or_null("/root/DailyLifeDirector")
	if dld != null and is_instance_valid(dld):
		if dld.has_signal("command_log_added") and dld.is_connected("command_log_added", _on_daily_life_badge_log):
			dld.disconnect("command_log_added", _on_daily_life_badge_log)
		if dld.has_signal("inbox_updated") and dld.is_connected("inbox_updated", _on_daily_life_badge_inbox):
			dld.disconnect("inbox_updated", _on_daily_life_badge_inbox)
	_daily_life_ref = null


func _on_daily_life_badge_log(_entry: Dictionary) -> void:
	_update_tablet_badge_dot()


func _on_daily_life_badge_inbox() -> void:
	_update_tablet_badge_dot()


func _update_tablet_badge_dot() -> void:
	if _tablet_unread_dot == null or not is_instance_valid(_tablet_unread_dot):
		return
	var dld := _get_daily_life_director()
	var unread_log: int = 0
	var unread_inbox: int = 0
	if dld != null:
		if dld.has_method("get_unread_log_count"):
			unread_log = int(dld.call("get_unread_log_count"))
		if dld.has_method("get_unread_inbox_count"):
			unread_inbox = int(dld.call("get_unread_inbox_count"))
	var show_dot: bool = (unread_log > 0 or unread_inbox > 0)
	_tablet_unread_dot.visible = show_dot
	if show_dot:
		var st := _style_tablet_unread_dot_inbox if unread_inbox > 0 else _style_tablet_unread_dot_log
		if st != null:
			_tablet_unread_dot.add_theme_stylebox_override("panel", st)


func _build_morning_bulletin_card() -> void:
	if _explore_layer == null:
		return
	_morning_bulletin_panel = PanelContainer.new()
	_morning_bulletin_panel.name = "MorningBulletinCard"
	_morning_bulletin_panel.visible = false
	_morning_bulletin_panel.clip_contents = true
	_morning_bulletin_panel.anchor_left = 0.5
	_morning_bulletin_panel.anchor_right = 0.5
	_morning_bulletin_panel.anchor_top = 0.0
	_morning_bulletin_panel.anchor_bottom = 0.0
	_morning_bulletin_panel.grow_vertical = Control.GROW_DIRECTION_END
	_morning_bulletin_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_morning_bulletin_panel.custom_minimum_size = Vector2(360.0, 0.0)
	if _style_morning_bulletin != null:
		_morning_bulletin_panel.add_theme_stylebox_override("panel", _style_morning_bulletin)
	_explore_layer.add_child(_morning_bulletin_panel)

	_morning_bulletin_vbox = VBoxContainer.new()
	_morning_bulletin_vbox.name = "MorningBulletinVBox"
	_morning_bulletin_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_morning_bulletin_vbox.custom_minimum_size = Vector2(336.0, 0.0)
	_morning_bulletin_vbox.add_theme_constant_override("separation", 5)
	_morning_bulletin_panel.add_child(_morning_bulletin_vbox)


func _get_morning_bulletin_card_width(safe_w: float) -> float:
	var max_w: float = 460.0 if safe_w >= 860.0 else 420.0
	var min_w: float = minf(300.0, maxf(240.0, safe_w - 20.0))
	return clampf(safe_w - 40.0, min_w, max_w)


func _layout_morning_bulletin_card() -> void:
	if _morning_bulletin_panel == null or not is_instance_valid(_morning_bulletin_panel):
		return
	var safe_w: float = maxf(320.0, _last_safe_w)
	var card_w: float = _get_morning_bulletin_card_width(safe_w)
	var inner_w: float = maxf(240.0, card_w - 24.0)
	_morning_bulletin_panel.custom_minimum_size = Vector2(card_w, 0.0)
	if _morning_bulletin_vbox != null and is_instance_valid(_morning_bulletin_vbox):
		_morning_bulletin_vbox.custom_minimum_size = Vector2(inner_w, 0.0)
		_morning_bulletin_vbox.size = Vector2(inner_w, 0.0)
	if safe_w >= 860.0:
		# Top-center-right slot cleanly clear of top-left pill & top-right minimap (never blocks bottom-left joystick!)
		var right_clear: float = safe_w - 224.0
		var left_x: float = clampf(right_clear - card_w, 12.0, maxf(12.0, right_clear - card_w))
		_morning_bulletin_panel.anchor_left = 0.0
		_morning_bulletin_panel.anchor_right = 0.0
		_morning_bulletin_panel.offset_left = left_x
		_morning_bulletin_panel.offset_right = left_x + card_w
		_morning_bulletin_panel.offset_top = 56.0
		_morning_bulletin_panel.offset_bottom = 56.0
	else:
		# Compact 667x375 safe top-center placement well above bottom touch controls
		_morning_bulletin_panel.anchor_left = 0.5
		_morning_bulletin_panel.anchor_right = 0.5
		_morning_bulletin_panel.offset_left = -card_w * 0.5
		_morning_bulletin_panel.offset_right = card_w * 0.5
		_morning_bulletin_panel.offset_top = 50.0
		_morning_bulletin_panel.offset_bottom = 50.0
	_morning_bulletin_panel.size = Vector2(card_w, 0.0)
	if _morning_bulletin_panel.visible:
		_morning_bulletin_panel.reset_size()
		call_deferred("_finalize_morning_bulletin_rect")


func _finalize_morning_bulletin_rect() -> void:
	if _morning_bulletin_panel == null or not is_instance_valid(_morning_bulletin_panel) or not _morning_bulletin_panel.visible:
		return
	var safe_w: float = maxf(320.0, _last_safe_w)
	var safe_h: float = maxf(240.0, _last_safe_h)
	var card_w: float = _get_morning_bulletin_card_width(safe_w)
	var inner_w: float = maxf(240.0, card_w - 24.0)
	var max_h: float = maxf(120.0, minf(240.0, safe_h - 140.0))

	_morning_bulletin_panel.custom_minimum_size = Vector2(card_w, 0.0)
	if _morning_bulletin_vbox != null and is_instance_valid(_morning_bulletin_vbox):
		_morning_bulletin_vbox.custom_minimum_size = Vector2(inner_w, 0.0)
		for child in _morning_bulletin_vbox.get_children():
			if child is Label:
				(child as Label).size.x = inner_w
			elif child is HBoxContainer:
				var hb := child as HBoxContainer
				hb.size.x = inner_w
				if hb.get_child_count() >= 2 and hb.get_child(1) is Label:
					(hb.get_child(1) as Label).size.x = maxf(120.0, inner_w - 24.0)
			elif child is HFlowContainer:
				var hf := child as HFlowContainer
				hf.custom_minimum_size = Vector2(inner_w, 38.0)
				hf.size.x = inner_w

	_morning_bulletin_panel.size = Vector2(card_w, 0.0)
	_morning_bulletin_panel.reset_size()

	var natural_h: float = maxf(_morning_bulletin_panel.size.y, _morning_bulletin_panel.get_combined_minimum_size().y)
	if natural_h > max_h and _morning_bulletin_vbox != null and is_instance_valid(_morning_bulletin_vbox):
		_morning_bulletin_vbox.add_theme_constant_override("separation", 2)
		for child in _morning_bulletin_vbox.get_children():
			if child is Label:
				(child as Label).max_lines_visible = 1
			elif child is HBoxContainer and child.get_child_count() >= 2 and child.get_child(1) is Label:
				(child.get_child(1) as Label).max_lines_visible = 1
		_morning_bulletin_panel.size = Vector2(card_w, 0.0)
		_morning_bulletin_panel.reset_size()
		natural_h = maxf(_morning_bulletin_panel.size.y, _morning_bulletin_panel.get_combined_minimum_size().y)

	var final_h: float = clampf(natural_h, 0.0, max_h)
	var top_y: float = 56.0 if safe_w >= 860.0 else 50.0
	var max_bot_y: float = maxf(top_y + 120.0, safe_h - 86.0)
	if top_y + final_h > max_bot_y:
		top_y = maxf(46.0, max_bot_y - final_h)
	_morning_bulletin_panel.offset_top = top_y
	_morning_bulletin_panel.offset_bottom = top_y + final_h
	_morning_bulletin_panel.size = Vector2(card_w, final_h)
	_sync_subtitle_bar_layout()


func _hide_morning_bulletin(mark_dismissed: bool = true) -> void:
	_morning_bulletin_timer = 0.0
	if _morning_bulletin_panel != null and is_instance_valid(_morning_bulletin_panel):
		_morning_bulletin_panel.visible = false
		_morning_bulletin_panel.modulate.a = 1.0
	if mark_dismissed:
		var dld := _get_daily_life_director()
		if dld != null and dld.has_method("dismiss_morning_bulletin"):
			dld.call("dismiss_morning_bulletin")
	_sync_subtitle_bar_layout()


func show_morning_bulletin(bulletin: Dictionary) -> void:
	if bulletin.is_empty() or _morning_bulletin_panel == null or _morning_bulletin_vbox == null:
		return
	if GameState != null and (GameState.title_screen_open or GameState.cinematic_playing):
		return
	if _minigame_hidden or _defense_console_open or _tablet_open or is_modal_open():
		return

	_morning_bulletin_panel.visible = false
	for c in _morning_bulletin_vbox.get_children():
		_morning_bulletin_vbox.remove_child(c)
		c.queue_free()

	# Pre-compute & lock width BEFORE adding any AUTOWRAP_WORD_SMART Labels (prevents 1px-wrap 4460px height spike!)
	_morning_bulletin_vbox.add_theme_constant_override("separation", 5)
	_layout_morning_bulletin_card()
	var safe_w: float = maxf(320.0, _last_safe_w)
	var card_w: float = _get_morning_bulletin_card_width(safe_w)
	var inner_w: float = maxf(240.0, card_w - 24.0)
	_morning_bulletin_panel.custom_minimum_size = Vector2(card_w, 0.0)
	_morning_bulletin_vbox.custom_minimum_size = Vector2(inner_w, 0.0)
	_morning_bulletin_vbox.size = Vector2(inner_w, 0.0)

	var day_n: int = maxi(1, int(bulletin.get("day_count", GameState.day_count if GameState != null else 1)))
	var date_str: String = str(bulletin.get("date_full", bulletin.get("date_short", "Ngày %d" % day_n)))
	var season_v: Variant = bulletin.get("season", {})
	var season: Dictionary = season_v as Dictionary if season_v is Dictionary else {}
	var season_name: String = str(season.get("name", "Mùa Khô Nắng Vàng"))
	var weather_hint: String = str(season.get("weather_hint", ""))
	var holiday_v: Variant = bulletin.get("holiday", {})
	var holiday: Dictionary = holiday_v as Dictionary if holiday_v is Dictionary else {}
	var theme_v: Variant = bulletin.get("theme", {})
	var theme: Dictionary = theme_v as Dictionary if theme_v is Dictionary else {}
	var theme_title: String = str(theme.get("title", "Ngày mới bình yên trên Đảo Trường Sa Lớn"))
	var weather_lbl: String = str(bulletin.get("weather_label", "Biển lặng"))
	var unread_n: int = int(bulletin.get("unread_inbox_count", 0))
	var arcs_v: Variant = bulletin.get("active_arc_titles", [])
	var arc_titles: Array = arcs_v as Array if arcs_v is Array else []

	var narrow: bool = safe_w < 720.0
	var hdr_fs: int = 12 if narrow else 13
	var body_fs: int = 11 if narrow else 12

	var hdr := UIIcons.make_icon_label("sun", "BẢN TIN SÁNG NGÀY %d | %s" % [day_n, date_str], hdr_fs, Color(1.0, 0.90, 0.42), Color(1.0, 0.86, 0.36), 16)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.size = Vector2(inner_w, 0.0)
	if hdr.get_child_count() >= 2 and hdr.get_child(1) is Label:
		var hdr_lbl := hdr.get_child(1) as Label
		hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hdr_lbl.max_lines_visible = 2
		hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hdr_lbl.size = Vector2(maxf(120.0, inner_w - 24.0), 0.0)
	_morning_bulletin_vbox.add_child(hdr)

	var l_season := Label.new()
	l_season.text = "%s | Thời tiết: %s%s" % [season_name, weather_lbl, (" - " + weather_hint) if (not narrow and not weather_hint.is_empty()) else ""]
	l_season.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_season.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_season.max_lines_visible = 2
	l_season.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_season.size = Vector2(inner_w, 0.0)
	l_season.add_theme_font_size_override("font_size", body_fs)
	l_season.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	_morning_bulletin_vbox.add_child(l_season)

	if not holiday.is_empty():
		var h_title: String = str(holiday.get("title", "")).strip_edges()
		if not h_title.is_empty():
			var l_hol := Label.new()
			l_hol.text = "Dịp đặc biệt hôm nay: %s" % h_title
			l_hol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l_hol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_hol.max_lines_visible = 2
			l_hol.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l_hol.size = Vector2(inner_w, 0.0)
			l_hol.add_theme_font_size_override("font_size", body_fs)
			l_hol.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
			_morning_bulletin_vbox.add_child(l_hol)

	var l_theme := Label.new()
	l_theme.text = "Diện mạo đảo: %s" % theme_title
	l_theme.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_theme.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_theme.max_lines_visible = 2
	l_theme.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_theme.size = Vector2(inner_w, 0.0)
	l_theme.add_theme_font_size_override("font_size", body_fs)
	l_theme.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_morning_bulletin_vbox.add_child(l_theme)

	var notice_parts: PackedStringArray = PackedStringArray()
	notice_parts.append("Hòm thư mới: %d" % unread_n)
	if not arc_titles.is_empty():
		notice_parts.append("Chuỗi truyện mở: %s" % str(arc_titles[0]))
	var l_notice := Label.new()
	l_notice.text = " | ".join(notice_parts)
	l_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_notice.max_lines_visible = 2
	l_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_notice.size = Vector2(inner_w, 0.0)
	l_notice.add_theme_font_size_override("font_size", body_fs)
	l_notice.add_theme_color_override("font_color", Color(0.64, 0.98, 0.80))
	_morning_bulletin_vbox.add_child(l_notice)

	var act_row := HFlowContainer.new()
	act_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.custom_minimum_size = Vector2(inner_w, 38.0)
	act_row.size = Vector2(inner_w, 38.0)
	act_row.add_theme_constant_override("h_separation", 8)
	act_row.add_theme_constant_override("v_separation", 4)
	_morning_bulletin_vbox.add_child(act_row)

	var btn_inbox := _make_btn("Mở Hòm Thư", Vector2(126, 38), _style_btn_gold, Color(1.0, 0.95, 0.62), "clipboard", Color(1.0, 0.88, 0.40))
	btn_inbox.name = "BtnMorningBulletinInbox"
	btn_inbox.add_theme_font_size_override("font_size", 12)
	btn_inbox.pressed.connect(func() -> void:
		_hide_morning_bulletin(true)
		open_tablet_tab_requested.emit(4, "inbox")
	)
	act_row.add_child(btn_inbox)

	var btn_close := _make_btn("Đóng", Vector2(82, 38), _style_btn, Color(0.90, 0.96, 1.0), "close", Color.WHITE)
	btn_close.name = "BtnMorningBulletinClose"
	btn_close.add_theme_font_size_override("font_size", 12)
	btn_close.pressed.connect(func() -> void: _hide_morning_bulletin(true))
	act_row.add_child(btn_close)

	_morning_bulletin_timer = 8.0
	_morning_bulletin_panel.modulate.a = 1.0
	_morning_bulletin_panel.visible = true
	_morning_bulletin_panel.size = Vector2(card_w, 0.0)
	_morning_bulletin_panel.reset_size()
	call_deferred("_finalize_morning_bulletin_rect")
	_sync_subtitle_bar_layout()
	_update_tablet_badge_dot()


func _format_signed_delta(val: float) -> String:
	if val > 0.05:
		return "+%.1f" % val
	if val < -0.05:
		return "%.1f" % val
	return "0.0"


func _open_v15_modal_shell(modal_id: String, title_text: String, subtitle_text: String) -> bool:
	if _modal_panel == null or _modal_body_vbox == null or _modal_dimmer == null:
		return false
	if GameState != null and (GameState.title_screen_open or GameState.cinematic_playing):
		return false
	if is_modal_open():
		close_modal()
	_hide_morning_bulletin(false)
	_cancel_active_touches()
	GameState.release_mouse_capture()
	_active_modal_id = modal_id
	if _lbl_modal_title != null:
		_lbl_modal_title.text = title_text
	if _lbl_modal_subtitle != null:
		_lbl_modal_subtitle.text = subtitle_text
	for c in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()
	return true


func _finalize_v15_modal_shell() -> void:
	_update_modal_panel_bounds()
	_update_debate_bar_bounds()
	_apply_scroll_pass_filters(_modal_body_vbox)
	if _modal_scroll != null:
		_modal_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_modal_scroll)
	_modal_dimmer.visible = true
	_modal_panel.visible = true
	if _subtitle_time_left > 0.0 and not _subtitle_is_urgent:
		_hide_toast_immediately()
	if GameState != null:
		GameState.push_modal("exploration_modal")
	_sync_subtitle_bar_layout()
	_update_joystick_visibility()


func show_end_of_day_journal(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var day_n: int = maxi(1, int(entry.get("day_count", GameState.day_count if GameState != null else 1)))
	var ddmmyyyy: String = ""
	if GameState != null and GameState.has_method("get_calendar_date"):
		var cal_v: Variant = GameState.call("get_calendar_date", day_n)
		if cal_v is Dictionary:
			ddmmyyyy = str((cal_v as Dictionary).get("date_full", ""))
	if ddmmyyyy.is_empty():
		ddmmyyyy = str(entry.get("date_short", "Ngày %d" % day_n))
	var theme_title: String = str(entry.get("theme_title", "Một ngày công tác tại Trường Sa"))
	var title_txt: String = "Nhật Ký Ngày %d - %s" % [day_n, ddmmyyyy]
	var sub_txt: String = "Diện mạo đảo: %s" % theme_title
	if not _open_v15_modal_shell("end_of_day_journal", title_txt, sub_txt):
		return

	# 1. Day Highlights (3-5 lines)
	var hl_card := PanelContainer.new()
	hl_card.add_theme_stylebox_override("panel", _style_modal_btn)
	_modal_body_vbox.add_child(hl_card)
	var hl_vb := VBoxContainer.new()
	hl_vb.add_theme_constant_override("separation", 5)
	hl_card.add_child(hl_vb)

	var hl_hdr := UIIcons.make_icon_label("book", "DẤU ẤN TRONG NGÀY", 13, Color(1.0, 0.90, 0.44), Color(1.0, 0.86, 0.36), 16)
	hl_vb.add_child(hl_hdr)

	var hl_v: Variant = entry.get("highlights", [])
	var hl_arr: Array = hl_v as Array if hl_v is Array else []
	if hl_arr.is_empty():
		var empty_l := Label.new()
		empty_l.text = "- Một ngày chỉ huy bình yên và kỷ cương trên Đảo Trường Sa Lớn."
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		hl_vb.add_child(empty_l)
	else:
		for i: int in range(mini(hl_arr.size(), 5)):
			var hl_l := Label.new()
			hl_l.text = "- %s" % str(hl_arr[i])
			hl_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hl_l.add_theme_font_size_override("font_size", 12)
			hl_l.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
			hl_vb.add_child(hl_l)

	# 2. Prestige / Morale / Family Deltas
	var delta_grid := GridContainer.new()
	delta_grid.columns = 3
	delta_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delta_grid.add_theme_constant_override("h_separation", 6)
	delta_grid.add_theme_constant_override("v_separation", 6)
	_modal_body_vbox.add_child(delta_grid)

	var p_d: float = float(entry.get("prestige_delta", 0.0))
	var m_d: float = float(entry.get("morale_delta", 0.0))
	var f_d: float = float(entry.get("family_bond_delta", 0.0))
	var delta_specs: Array[Array] = [
		["Uy Tín", _format_signed_delta(p_d), Color(1.0, 0.88, 0.42) if p_d >= 0.0 else Color(1.0, 0.56, 0.46)],
		["Quân Dân", _format_signed_delta(m_d), Color(0.54, 0.98, 0.78) if m_d >= 0.0 else Color(1.0, 0.56, 0.46)],
		["Gia Đình", _format_signed_delta(f_d), Color(1.0, 0.74, 0.82) if f_d >= 0.0 else Color(1.0, 0.56, 0.46)],
	]
	for ds: Array in delta_specs:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", _style_modal_btn)
		delta_grid.add_child(cell)
		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 2)
		cell.add_child(cvb)
		var l_k := Label.new()
		l_k.text = str(ds[0])
		l_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_k.add_theme_font_size_override("font_size", 11)
		l_k.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
		cvb.add_child(l_k)
		var l_v := Label.new()
		l_v.text = str(ds[1])
		l_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_v.add_theme_font_size_override("font_size", 15)
		l_v.add_theme_color_override("font_color", ds[2] as Color)
		cvb.add_child(l_v)

	# 3. Tomorrow Forecast
	var tom_forecast: String = str(entry.get("tomorrow_forecast", "Biển êm, nắng nhẹ thuận lợi tuần tra."))
	var tom_hol: String = str(entry.get("tomorrow_holiday_title", "")).strip_edges()
	var fc_card := PanelContainer.new()
	fc_card.add_theme_stylebox_override("panel", _style_modal_btn)
	_modal_body_vbox.add_child(fc_card)
	var fc_vb := VBoxContainer.new()
	fc_vb.add_theme_constant_override("separation", 4)
	fc_card.add_child(fc_vb)
	fc_vb.add_child(UIIcons.make_icon_label("sun", "DỰ BÁO NGÀY MAI", 12, Color(0.56, 0.94, 1.0), Color(0.56, 0.94, 1.0), 15))
	var l_fc := Label.new()
	l_fc.text = tom_forecast if tom_hol.is_empty() else ("%s\nDịp đặc biệt ngày mai: %s" % [tom_forecast, tom_hol])
	l_fc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_fc.add_theme_font_size_override("font_size", 12)
	l_fc.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	fc_vb.add_child(l_fc)

	# 4. Primary CTA
	var btn_new_day := _make_btn("Bắt Đầu Ngày Mới", Vector2(0, 46), _style_btn_gold, Color(1.0, 0.96, 0.70), "sun", Color(1.0, 0.88, 0.36))
	btn_new_day.name = "BtnJournalStartNewDay"
	btn_new_day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_new_day.pressed.connect(close_modal)
	_modal_body_vbox.add_child(btn_new_day)

	_finalize_v15_modal_shell()


func open_family_interactive_card(kind: String, payload: Dictionary = {}) -> void:
	var norm_kind: String = kind.strip_edges().to_lower()
	if norm_kind != "dinner" and norm_kind != "study" and norm_kind != "tea":
		norm_kind = "dinner"
	var data: Dictionary = payload.duplicate(true)
	var dld := _get_daily_life_director()
	if data.is_empty() and dld != null:
		if norm_kind == "dinner" and dld.has_method("get_interactive_dinner_script"):
			var dv: Variant = dld.call("get_interactive_dinner_script")
			if dv is Dictionary:
				data = (dv as Dictionary).duplicate(true)
		elif norm_kind == "study" and dld.has_method("get_home_study_prompt"):
			var sv: Variant = dld.call("get_home_study_prompt")
			if sv is Dictionary:
				data = (sv as Dictionary).duplicate(true)
		elif norm_kind == "tea" and dld.has_method("get_home_tea_prompt"):
			var tv: Variant = dld.call("get_home_tea_prompt")
			if tv is Dictionary:
				data = (tv as Dictionary).duplicate(true)

	var title_txt: String = "Bữa Cơm Gia Đình Ấm Cúng"
	var sub_txt: String = "Nhà Gia Đình Thủ Trưởng Quốc Thông"
	match norm_kind:
		"dinner":
			title_txt = str(data.get("title", "Bữa Cơm Gia Đình Ấm Cúng"))
			sub_txt = "Cả nhà quây quần bên mâm cơm Trường Sa"
		"study":
			title_txt = "Kèm Con Học Bài - %s" % str(data.get("subject", "Học Tập"))
			sub_txt = str(data.get("title", "Cùng Quốc Minh & Minh Anh ôn bài tối"))
		"tea":
			title_txt = str(data.get("title", "Trà Sen Tối Cùng Phương Anh"))
			sub_txt = "Phút giây bình yên bên hiên Nhà Công Vụ"

	if not _open_v15_modal_shell("family_interactive_" + norm_kind, title_txt, sub_txt):
		return

	_populate_family_interactive_body(norm_kind, data)
	_finalize_v15_modal_shell()


func _populate_family_interactive_body(norm_kind: String, data: Dictionary) -> void:
	if _modal_body_vbox == null:
		return
	for c in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()

	var story_card := PanelContainer.new()
	story_card.add_theme_stylebox_override("panel", _style_modal_btn)
	_modal_body_vbox.add_child(story_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 6)
	story_card.add_child(svb)

	if norm_kind == "dinner":
		var sp1: String = str(data.get("opening_speaker", "Phương Anh"))
		var ln1: String = str(data.get("opening_line", "Mời anh Quốc Thông và hai con dùng cơm nóng nhé!"))
		var ln2: String = str(data.get("kids_line", "Quốc Minh và Minh Anh hào hứng kể chuyện trường lớp hôm nay!"))
		var l1 := Label.new()
		l1.text = "%s: \"%s\"" % [sp1, ln1]
		l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l1.add_theme_font_size_override("font_size", 13)
		l1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.86))
		svb.add_child(l1)
		if not ln2.is_empty():
			var l2 := Label.new()
			l2.text = ln2
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l2.add_theme_font_size_override("font_size", 12)
			l2.add_theme_color_override("font_color", Color(0.74, 0.94, 1.0))
			svb.add_child(l2)
	elif norm_kind == "study":
		var ctx_note: String = str(data.get("context_note", ""))
		if not ctx_note.is_empty():
			var ln_ctx := Label.new()
			ln_ctx.text = ctx_note
			ln_ctx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ln_ctx.add_theme_font_size_override("font_size", 11)
			ln_ctx.add_theme_color_override("font_color", Color(0.68, 0.90, 1.0))
			svb.add_child(ln_ctx)
		var sp_s: String = str(data.get("prompt_speaker", "Quốc Minh"))
		var ln_s: String = str(data.get("prompt_line", "Bố ơi, bố hướng dẫn giúp con bài này nhé!"))
		var ls := Label.new()
		ls.text = "%s: \"%s\"" % [sp_s, ln_s]
		ls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ls.add_theme_font_size_override("font_size", 13)
		ls.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
		svb.add_child(ls)
	else:
		var ctx_t: String = str(data.get("context_note", ""))
		if not ctx_t.is_empty():
			var ln_ct := Label.new()
			ln_ct.text = ctx_t
			ln_ct.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ln_ct.add_theme_font_size_override("font_size", 11)
			ln_ct.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
			svb.add_child(ln_ct)
		var ln_w: String = str(data.get("wife_line", "Em mới pha ấm trà sen thơm, anh nghỉ lưng một chút nhé."))
		var lw := Label.new()
		lw.text = "Phương Anh: \"%s\"" % ln_w
		lw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lw.add_theme_font_size_override("font_size", 13)
		lw.add_theme_color_override("font_color", Color(1.0, 0.90, 0.88))
		svb.add_child(lw)

	if bool(data.get("already_done_today", false)):
		var done_note := Label.new()
		done_note.text = "(Hôm nay cả nhà đã nhận thưởng gắn kết lượt đầu - vẫn có thể trò chuyện ấm áp!)"
		done_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		done_note.add_theme_font_size_override("font_size", 11)
		done_note.add_theme_color_override("font_color", Color(0.74, 0.86, 0.94))
		svb.add_child(done_note)

	var prompt_lbl := Label.new()
	prompt_lbl.text = "Chọn lời đáp của Đại tá Quốc Thông:"
	prompt_lbl.add_theme_font_size_override("font_size", 12)
	prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	_modal_body_vbox.add_child(prompt_lbl)

	var opts_v: Variant = data.get("options", [])
	var opts: Array = opts_v as Array if opts_v is Array else []
	for i: int in range(opts.size()):
		if not (opts[i] is Dictionary):
			continue
		var opt: Dictionary = opts[i] as Dictionary
		var opt_lbl: String = "%d. %s" % [i + 1, str(opt.get("label", "Trò chuyện ấm áp"))]
		var opt_key: Variant = opt.get("key", i) if norm_kind == "dinner" else i
		var b := _make_btn(opt_lbl, Vector2(0, 44), _style_modal_btn_hi if i == 1 else _style_modal_btn, Color(0.96, 0.99, 1.0), "heart", Color(1.0, 0.68, 0.76))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		var cap_kind: String = norm_kind
		var cap_key: Variant = opt_key
		var cap_idx: int = i
		b.pressed.connect(func() -> void: _on_family_interactive_choice(cap_kind, cap_key, cap_idx))
		_modal_body_vbox.add_child(b)


func _on_family_interactive_choice(norm_kind: String, choice_key: Variant, choice_idx: int) -> void:
	var dld := _get_daily_life_director()
	var res: Dictionary = {}
	if dld != null:
		if norm_kind == "dinner" and dld.has_method("submit_dinner_choice"):
			var rv: Variant = dld.call("submit_dinner_choice", str(choice_key))
			if rv is Dictionary:
				res = rv as Dictionary
		elif norm_kind == "study" and dld.has_method("complete_home_study_session"):
			var rv2: Variant = dld.call("complete_home_study_session", choice_idx)
			if rv2 is Dictionary:
				res = rv2 as Dictionary
		elif norm_kind == "tea" and dld.has_method("complete_home_tea_session"):
			var rv3: Variant = dld.call("complete_home_tea_session", choice_idx)
			if rv3 is Dictionary:
				res = rv3 as Dictionary

	if AudioManager != null and AudioManager.has_method("play_family_affection_chime"):
		AudioManager.call("play_family_affection_chime")

	if _modal_body_vbox == null:
		return
	for c in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()

	var react_card := PanelContainer.new()
	react_card.add_theme_stylebox_override("panel", _style_modal_btn_hi)
	_modal_body_vbox.add_child(react_card)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 8)
	react_card.add_child(rvb)

	var father_line: String = str(res.get("father_line", "Bố rất vui và tự hào về cả nhà mình!"))
	var reply_speaker: String = "Phương Anh"
	var reply_line: String = ""
	if norm_kind == "dinner":
		reply_speaker = str(res.get("family_reply_speaker", "Phương Anh"))
		reply_line = str(res.get("family_reply_line", "Cả nhà cùng cười vui rộn ràng bên mâm cơm ấm áp!"))
	elif norm_kind == "study":
		reply_speaker = "Hai con"
		reply_line = str(res.get("child_reply", "Con hiểu bài ngay rồi, cảm ơn bố Quốc Thông ạ!"))
	else:
		reply_speaker = "Phương Anh"
		reply_line = str(res.get("wife_reply", "Nghe anh nói vậy em thấy thật ấm lòng anh ạ."))

	var lf := Label.new()
	lf.text = "Đại tá Quốc Thông: \"%s\"" % father_line
	lf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lf.add_theme_font_size_override("font_size", 13)
	lf.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
	rvb.add_child(lf)

	var lr := Label.new()
	lr.text = "%s: \"%s\"" % [reply_speaker, reply_line]
	lr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lr.add_theme_font_size_override("font_size", 13)
	lr.add_theme_color_override("font_color", Color(0.76, 0.98, 0.88))
	rvb.add_child(lr)

	if bool(res.get("reward_applied", false)):
		var parts: PackedStringArray = PackedStringArray()
		var bd: float = float(res.get("bond_delta", 0.0))
		var md: float = float(res.get("morale_delta", 0.0))
		var pd: float = float(res.get("prestige_delta", 0.0))
		var sd: float = float(res.get("stamina_delta", 0.0))
		if bd > 0.05:
			parts.append("+%.1f Gắn Kết Gia Đình" % bd)
		if md > 0.05:
			parts.append("+%.1f Quân Dân" % md)
		if pd > 0.05:
			parts.append("+%.1f Uy Tín" % pd)
		if sd > 0.05:
			parts.append("+%.0f Thể Lực" % sd)
		if not parts.is_empty():
			var l_rew := UIIcons.make_icon_label("heart", " | ".join(parts), 12, Color(0.56, 1.0, 0.78), Color(1.0, 0.56, 0.66), 15)
			rvb.add_child(l_rew)

	var close_lbl: String = "Hoàn Tất Bữa Cơm" if norm_kind == "dinner" else ("Xong Giờ Học" if norm_kind == "study" else "Kết Thúc Uống Trà")
	var b_done := _make_btn(close_lbl, Vector2(0, 46), _style_btn_gold, Color(1.0, 0.96, 0.68), "check", Color(0.52, 1.0, 0.76))
	b_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_done.pressed.connect(close_modal)
	_modal_body_vbox.add_child(b_done)

	_apply_scroll_pass_filters(_modal_body_vbox)
	if _modal_scroll != null:
		_modal_scroll.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_modal_scroll)


func _try_pin_npc_gps_from_hud(npc_id: String, fallback_label: String) -> bool:
	var clean_id: String = npc_id.strip_edges()
	if clean_id.is_empty() or GameState == null or not GameState.has_method("set_gps_pin"):
		return false
	var tree := get_tree()
	if tree == null:
		return false
	var lai: Node = tree.get_first_node_in_group("living_island_ai")
	if lai != null and is_instance_valid(lai) and lai.has_method("get_npc_by_id"):
		var npc_v: Variant = lai.call("get_npc_by_id", clean_id)
		if npc_v is Node3D and is_instance_valid(npc_v as Node3D):
			var n3: Node3D = npc_v as Node3D
			var lbl: String = fallback_label if not fallback_label.is_empty() else clean_id
			GameState.set_gps_pin("Gặp %s" % lbl, n3.global_position, "gps")
			return true
	return false


func open_desk_inbox_overlay() -> void:
	_desk_week_confirm_visible = false
	_desk_feedback_text = ""
	if not _open_v15_modal_shell(
		"desk_inbox_overlay",
		"BÀN LÀM VIỆC SỞ CHỈ HUY - HÒM THƯ & CÔNG VĂN",
		"Xử lý nhanh công văn hôm nay, hẹn gặp trực tiếp x2 gắn bó hoặc tổng kết tuần."
	):
		return
	_rebuild_desk_inbox_body()
	_finalize_v15_modal_shell()


func _rebuild_desk_inbox_body() -> void:
	if _modal_body_vbox == null:
		return
	for c in _modal_body_vbox.get_children():
		_modal_body_vbox.remove_child(c)
		c.queue_free()

	var dld := _get_daily_life_director()
	var items: Array[Dictionary] = []
	if dld != null:
		var raw_v: Variant = dld.call("get_daily_inbox", false) if dld.has_method("get_daily_inbox") else (dld.call("get_inbox_items", false) if dld.has_method("get_inbox_items") else [])
		if raw_v is Array:
			for it: Variant in (raw_v as Array):
				if it is Dictionary:
					items.append(it as Dictionary)

	# Top quick shortcut strip
	var top_flow := HFlowContainer.new()
	top_flow.add_theme_constant_override("h_separation", 8)
	top_flow.add_theme_constant_override("v_separation", 6)
	_modal_body_vbox.add_child(top_flow)

	var b_tab := _make_btn("Mở Tab Nhiệm Vụ", Vector2(164, 42), _style_btn, Color(0.92, 0.98, 1.0), "tablet", Color(0.46, 0.94, 1.0))
	b_tab.add_theme_font_size_override("font_size", 12)
	b_tab.pressed.connect(func() -> void:
		close_modal()
		open_tablet_tab_requested.emit(4, "inbox")
	)
	top_flow.add_child(b_tab)

	var b_week := _make_btn("Tổng Kết Tuần (+7 Ngày)", Vector2(196, 42), _style_btn_gold, Color(1.0, 0.95, 0.62), "fast_forward", Color(1.0, 0.88, 0.36))
	b_week.name = "BtnDeskWeekSkip"
	b_week.add_theme_font_size_override("font_size", 12)
	b_week.pressed.connect(func() -> void:
		_desk_week_confirm_visible = not _desk_week_confirm_visible
		_rebuild_desk_inbox_body()
	)
	top_flow.add_child(b_week)

	# Brief inline confirmation for +7 days skip
	if _desk_week_confirm_visible:
		var conf_card := PanelContainer.new()
		conf_card.add_theme_stylebox_override("panel", _style_modal_btn_hi)
		_modal_body_vbox.add_child(conf_card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		conf_card.add_child(cvb)
		var cl := Label.new()
		cl.text = "Xác nhận Tổng Kết Tuần (+7 Ngày)? Hệ thống tự động dừng sớm nếu gặp ngày lễ lớn hoặc sinh nhật quan trọng."
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.add_theme_font_size_override("font_size", 12)
		cl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
		cvb.add_child(cl)
		var crow := HFlowContainer.new()
		crow.add_theme_constant_override("h_separation", 8)
		crow.add_theme_constant_override("v_separation", 4)
		cvb.add_child(crow)
		var b_ok := _make_btn("Xác Nhận +7 Ngày", Vector2(158, 40), _style_btn_gold, Color(1.0, 0.96, 0.72), "check", Color(0.52, 1.0, 0.76))
		b_ok.add_theme_font_size_override("font_size", 12)
		b_ok.pressed.connect(func() -> void:
			_desk_week_confirm_visible = false
			close_modal()
			week_skip_requested.emit()
		)
		crow.add_child(b_ok)
		var b_no := _make_btn("Hủy", Vector2(82, 40), _style_btn, Color(0.90, 0.96, 1.0), "close", Color.WHITE)
		b_no.add_theme_font_size_override("font_size", 12)
		b_no.pressed.connect(func() -> void:
			_desk_week_confirm_visible = false
			_rebuild_desk_inbox_body()
		)
		crow.add_child(b_no)

	if not _desk_feedback_text.is_empty():
		var fb := Label.new()
		fb.text = _desk_feedback_text
		fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb.add_theme_font_size_override("font_size", 12)
		fb.add_theme_color_override("font_color", Color(0.56, 1.0, 0.78))
		_modal_body_vbox.add_child(fb)

	if items.is_empty():
		var emp_card := PanelContainer.new()
		emp_card.add_theme_stylebox_override("panel", _style_modal_btn)
		_modal_body_vbox.add_child(emp_card)
		var el := UIIcons.make_icon_label("check", "Không còn công văn hay thư chờ xử lý hôm nay. Bàn làm việc Sở Chỉ Huy đã gọn gàng!", 12, Color(0.64, 0.98, 0.80), Color(0.52, 1.0, 0.76), 16)
		if el.get_child_count() >= 2 and el.get_child(1) is Label:
			(el.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp_card.add_child(el)
	else:
		for item: Dictionary in items:
			var iid: String = str(item.get("id", ""))
			var kind_s: String = str(item.get("kind", "dossier"))
			var tag_vi: String = "[THƯ ĐẤT LIỀN]" if kind_s == "letter" else ("[HỒI BÁO]" if kind_s == "followup" else "[CÔNG VĂN]")
			var sender: String = str(item.get("sender_name", "Đơn vị đảo"))
			var role_s: String = str(item.get("sender_role", ""))
			var npc_id: String = str(item.get("npc_id", ""))
			var awaiting: bool = bool(item.get("awaiting_meeting", false))

			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style_modal_btn_hi if awaiting else _style_modal_btn)
			_modal_body_vbox.add_child(card)
			var ivb := VBoxContainer.new()
			ivb.add_theme_constant_override("separation", 5)
			card.add_child(ivb)

			var l_t := Label.new()
			l_t.text = "%s %s" % [tag_vi, str(item.get("title", "Công văn"))]
			l_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_t.add_theme_font_size_override("font_size", 13)
			l_t.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
			ivb.add_child(l_t)

			var l_s := Label.new()
			l_s.text = "Người gửi: %s%s" % [sender, (" - " + role_s) if not role_s.is_empty() else ""]
			l_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_s.add_theme_font_size_override("font_size", 11)
			l_s.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
			ivb.add_child(l_s)

			var l_b := Label.new()
			l_b.text = str(item.get("body", ""))
			l_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_b.add_theme_font_size_override("font_size", 12)
			l_b.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
			ivb.add_child(l_b)

			var brow := HFlowContainer.new()
			brow.add_theme_constant_override("h_separation", 6)
			brow.add_theme_constant_override("v_separation", 6)
			ivb.add_child(brow)

			var cap_iid: String = iid
			var cap_npc: String = npc_id
			var cap_sender: String = sender
			if awaiting:
				var note_m := Label.new()
				note_m.text = "Đang hẹn gặp trực tiếp %s trên đảo (nhấn [E] để nhận 2x Gắn bó)." % sender
				note_m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				note_m.add_theme_font_size_override("font_size", 11)
				note_m.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
				ivb.add_child(note_m)

				var b_pin := _make_btn("Ghim GPS Gặp", Vector2(130, 38), _style_btn_gold, Color(1.0, 0.95, 0.62), "gps", Color(1.0, 0.88, 0.40))
				b_pin.add_theme_font_size_override("font_size", 12)
				b_pin.pressed.connect(func() -> void:
					_try_pin_npc_gps_from_hud(cap_npc, cap_sender)
					close_modal()
				)
				brow.add_child(b_pin)
			else:
				var b_app := _make_btn("Ký Duyệt", Vector2(108, 38), _style_btn_gold, Color(1.0, 0.96, 0.70), "check", Color(0.52, 1.0, 0.76))
				b_app.add_theme_font_size_override("font_size", 12)
				b_app.pressed.connect(func() -> void: _resolve_desk_inbox_action(cap_iid, "approve", cap_npc, cap_sender))
				brow.add_child(b_app)

				var b_del := _make_btn("Giao Phó CHT", Vector2(126, 38), _style_btn, Color(0.92, 0.98, 1.0), "clipboard", Color(0.56, 0.94, 1.0))
				b_del.add_theme_font_size_override("font_size", 12)
				b_del.pressed.connect(func() -> void: _resolve_desk_inbox_action(cap_iid, "delegate", cap_npc, cap_sender))
				brow.add_child(b_del)

				var b_meet := _make_btn("Gặp Trực Tiếp x2", Vector2(146, 38), _style_modal_btn_hi, Color(1.0, 0.94, 0.64), "gps", Color(1.0, 0.86, 0.36))
				b_meet.add_theme_font_size_override("font_size", 12)
				b_meet.pressed.connect(func() -> void: _resolve_desk_inbox_action(cap_iid, "meet_npc", cap_npc, cap_sender))
				brow.add_child(b_meet)

	_apply_scroll_pass_filters(_modal_body_vbox)
	if _modal_scroll != null:
		TouchScrollGuard.refresh_children(_modal_scroll)


func _resolve_desk_inbox_action(item_id: String, action: String, npc_id: String, sender_name: String) -> void:
	var dld := _get_daily_life_director()
	if dld == null or not dld.has_method("resolve_inbox_item"):
		return
	var rv: Variant = dld.call("resolve_inbox_item", item_id, action)
	if rv is Dictionary:
		var rd: Dictionary = rv as Dictionary
		var rtxt: String = str(rd.get("result_text", "Đã xử lý công văn."))
		if action == "meet_npc":
			var pinned: bool = _try_pin_npc_gps_from_hud(npc_id, sender_name)
			_desk_feedback_text = "[HÒM THƯ] %s%s" % [rtxt, " (Đã ghim GPS!)" if pinned else ""]
		else:
			_desk_feedback_text = "[KÝ DUYỆT] %s" % rtxt
	_update_tablet_badge_dot()
	_rebuild_desk_inbox_body()
