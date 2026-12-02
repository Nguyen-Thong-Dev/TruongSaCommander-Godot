extends Node3D
class_name PublicServicesInterior

## Walkable Public Service Interiors for "Truong Sa: Chi Huy Truong" (Godot 4.7.2 Native Metal iOS 60 FPS + LightmapGI)
## Supports 6 configurable building variants via configure_variant(building_id):
##   - "medical_clinic"    : Tram Y Te Quan Dan Y (13m x 10m) — Live ECG monitor, 2 beds + privacy curtains, pharmacy
##   - "school"            : Truong Tieu Hoc Truong Sa (14m x 10m) — Chalkboard, Vietnam map, spinning globe, 6 desks
##   - "library_hall"      : Nha Van Hoa & Thu Vien (16m x 12m) — Bookshelves, tradition showcase, cultural stage + guitar
##   - "mainland_terminal" : Nha Ga Cang Khach & Buu Cuc (16m x 10m) — Live HQ-561 LED board synced to GameState clock
##   - "town_cafe"         : Quan Nuoc & Tap Hoa Quan Dan (11m x 9m) — Stocked shelves, coffee tables, warm lanterns
##   - "seafood_house"     : Tram Thu Mua Hai San Au Tau (13m x 9m) — Weighing scale, blue ice crates w/ fish, ropes & nets
##
## Shared Interior Room Contract:
##   get_building_id(), get_building_name(), configure_variant(id),
##   get_spawn_transform(), get_activity_slots(), get_interactables(),
##   trigger_room_interact(action_id).

const DEFAULT_VARIANT: String = "medical_clinic"

const VALID_VARIANTS: Dictionary = {
	"medical_clinic": "Trạm Y Tế Quân Dân Y",
	"school": "Trường Tiểu Học Trường Sa",
	"library_hall": "Nhà Văn Hóa & Thư Viện Trường Sa",
	"mainland_terminal": "Nhà Ga Cảng Khách & Bưu Cục Đất Liền",
	"town_cafe": "Quán Nước & Tạp Hóa Quân Dân",
	"seafood_house": "Trạm Thu Mua Hải Sản Âu Tàu",
}

var _building_id: String = DEFAULT_VARIANT
var _built_variant_id: String = ""
var _building_name: String = "Trạm Y Tế Quân Dân Y"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _world_env: WorldEnvironment = null
var _lightmap_gi: LightmapGI = null
var _game_state: Node = null

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _local_mats: Dictionary = {}

# Animated elements (zero allocations in _process!)
var _ceiling_fans: Array[Node3D] = []
var _globe_rotor: Node3D = null
var _anim_time: float = 0.0

# Throttled SubViewport entries: { "vp": SubViewport, "canvas": Control, "interval": float, "accum": float, "mode": String, "init_left": int }
var _dyn_viewports: Array[Dictionary] = []


# ==============================================================================
# INNER CLASS 1: Live Animated ECG Heartbeat Monitor Canvas (384x256 @ ~12 Hz)
# ==============================================================================
class ECGMonitorCanvas extends Control:
	var anim_time: float = 0.0
	var bpm_value: int = 72

	static func _sample_pqrst(phase: float) -> float:
		var p := fposmod(phase, 1.0)
		if p >= 0.12 and p <= 0.22:
			return 0.15 * sin(((p - 0.12) / 0.10) * PI)
		elif p >= 0.27 and p < 0.30:
			return -0.16 * ((p - 0.27) / 0.03)
		elif p >= 0.30 and p < 0.335:
			return lerpf(-0.16, 1.0, (p - 0.30) / 0.035)
		elif p >= 0.335 and p < 0.37:
			return lerpf(1.0, -0.30, (p - 0.335) / 0.035)
		elif p >= 0.37 and p < 0.40:
			return lerpf(-0.30, 0.0, (p - 0.37) / 0.03)
		elif p >= 0.48 and p <= 0.66:
			return 0.28 * sin(((p - 0.48) / 0.18) * PI)
		return 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		# Dark clinical screen background
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.025, 0.065, 0.060), true)

		# Header bar
		draw_rect(Rect2(0.0, 0.0, w, 30.0), Color(0.05, 0.14, 0.16), true)
		draw_string(font, Vector2(12.0, 20.0), "TRẠM Y TẾ QUÂN DÂN Y · MONITOR ECG-II", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.65, 0.96, 0.86))

		# ECG graph box (left 252px)
		var gx0 := 10.0
		var gy0 := 38.0
		var gw := 248.0
		var gh := 206.0
		draw_rect(Rect2(gx0, gy0, gw, gh), Color(0.018, 0.045, 0.040), true)

		# Subtle hospital gridlines
		for xi in range(1, 10):
			var lx := gx0 + (gw / 10.0) * float(xi)
			draw_line(Vector2(lx, gy0), Vector2(lx, gy0 + gh), Color(0.08, 0.24, 0.18, 0.45), 1.0)
		for yi in range(1, 8):
			var ly := gy0 + (gh / 8.0) * float(yi)
			draw_line(Vector2(gx0, ly), Vector2(gx0 + gw, ly), Color(0.08, 0.24, 0.18, 0.45), 1.0)

		# Live scrolling PQRST cardiac wave (1.2 Hz = 72 BPM) with phosphor sweep gap
		var base_y := gy0 + 82.0
		var amp_y := 52.0
		var sweep_speed := 74.0
		var sweep_x := fmod(anim_time * sweep_speed, gw)
		var gap_w := 16.0
		var samples := 96
		var step_x := gw / float(samples)
		var prev_pt := Vector2.ZERO
		var has_prev := false

		for si in range(samples + 1):
			var local_x := float(si) * step_x
			var dist_ahead := fposmod(local_x - sweep_x, gw)
			if dist_ahead < gap_w:
				has_prev = false
				continue
			# Trace time at local_x
			var trace_t := anim_time - (fposmod(sweep_x - local_x, gw) / sweep_speed)
			var val := _sample_pqrst(trace_t * (float(bpm_value) / 60.0))
			var pt := Vector2(gx0 + local_x, base_y - val * amp_y)
			if has_prev:
				var freshness := clampf(1.0 - (fposmod(sweep_x - local_x, gw) / gw) * 0.55, 0.35, 1.0)
				draw_line(prev_pt, pt, Color(0.12, 1.0, 0.42, freshness), 2.2)
			prev_pt = pt
			has_prev = true

		# Bright glowing phosphor head dot
		var head_val := _sample_pqrst(anim_time * (float(bpm_value) / 60.0))
		var head_pt := Vector2(gx0 + sweep_x, base_y - head_val * amp_y)
		draw_circle(head_pt, 4.0, Color(0.75, 1.0, 0.85))

		# Secondary Pleth / SpO2 cyan wave along lower graph
		var pleth_y := gy0 + 168.0
		var p_prev := Vector2.ZERO
		var p_has := false
		for si in range(72):
			var lx := float(si) * (gw / 72.0)
			if fposmod(lx - sweep_x, gw) < gap_w:
				p_has = false
				continue
			var tt := anim_time - (fposmod(sweep_x - lx, gw) / sweep_speed)
			var pv := sin(tt * TAU * 1.2) * 0.65 + sin(tt * TAU * 2.4 + 0.8) * 0.28
			var pt := Vector2(gx0 + lx, pleth_y - pv * 18.0)
			if p_has:
				draw_line(p_prev, pt, Color(0.18, 0.86, 1.0, 0.85), 1.8)
			p_prev = pt
			p_has = true

		draw_string(font, Vector2(gx0 + 6.0, gy0 + 16.0), "II  1mV", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.20, 0.96, 0.45))
		draw_string(font, Vector2(gx0 + 6.0, gy0 + 142.0), "PLETH", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.24, 0.88, 1.0))

		# Right clinical telemetry column
		var rx := 268.0
		draw_rect(Rect2(rx, gy0, 106.0, gh), Color(0.03, 0.08, 0.09), true)
		var beat_pulse := 0.55 + 0.45 * maxf(0.0, head_val)
		draw_circle(Vector2(rx + 18.0, gy0 + 24.0), 6.0 * (0.85 + 0.25 * beat_pulse), Color(1.0, 0.22, 0.22))
		draw_string(font, Vector2(rx + 30.0, gy0 + 28.0), "HR / BPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.55, 0.95, 0.65))
		draw_string(font, Vector2(rx + 14.0, gy0 + 68.0), str(bpm_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.16, 1.0, 0.46))
		draw_string(font, Vector2(rx + 66.0, gy0 + 66.0), "BPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.55, 0.96, 0.66))

		draw_line(Vector2(rx + 6.0, gy0 + 84.0), Vector2(rx + 100.0, gy0 + 84.0), Color(0.16, 0.34, 0.36), 1.0)
		draw_string(font, Vector2(rx + 10.0, gy0 + 104.0), "SpO2", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.45, 0.90, 1.0))
		draw_string(font, Vector2(rx + 10.0, gy0 + 132.0), "99 %", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.24, 0.92, 1.0))

		draw_line(Vector2(rx + 6.0, gy0 + 146.0), Vector2(rx + 100.0, gy0 + 146.0), Color(0.16, 0.34, 0.36), 1.0)
		draw_string(font, Vector2(rx + 10.0, gy0 + 166.0), "NIBP mmHg", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.84, 0.42))
		draw_string(font, Vector2(rx + 10.0, gy0 + 190.0), "118/76", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.86, 0.36))


# ==============================================================================
# INNER CLASS 2: School Green Chalkboard Canvas (512x256, Static UPDATE_ONCE)
# ==============================================================================
class SchoolChalkboardCanvas extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		# Classic Vietnamese dark green slate chalkboard with subtle chalk-dust clouding
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.09, 0.27, 0.17), true)
		draw_rect(Rect2(10.0, 10.0, w - 20.0, h - 20.0), Color(0.12, 0.32, 0.21), true)
		draw_rect(Rect2(10.0, 10.0, w - 20.0, h - 20.0), Color(0.75, 0.86, 0.78, 0.45), false, 2.0)

		# Chalk header & main motto
		draw_string(font, Vector2(58.0, 52.0), "TRƯỜNG TIỂU HỌC TRƯỜNG SA", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.96, 0.72))
		draw_line(Vector2(48.0, 64.0), Vector2(w - 48.0, 64.0), Color(0.95, 0.96, 0.90, 0.75), 2.0)

		draw_string(font, Vector2(78.0, 104.0), "Em yêu biển đảo quê hương", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.96, 0.98, 0.96))

		# Neat classroom lesson lines
		draw_string(font, Vector2(36.0, 148.0), "Thứ Tư  •  Tập đọc: Biển đẹp quê em", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.84, 0.95, 0.98))
		draw_string(font, Vector2(36.0, 180.0), "1. Quần đảo Hoàng Sa - Trường Sa là máu thịt Việt Nam.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94, 0.96, 0.92))
		draw_string(font, Vector2(36.0, 210.0), "2. Ghi nhớ: Chăm ngoan, học giỏi, yêu mến các chú bộ đội.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94, 0.96, 0.92))

		# Little chalk wave & star doodles at bottom right
		for wi in range(5):
			var wx := 360.0 + float(wi) * 24.0
			draw_arc(Vector2(wx, 232.0), 10.0, PI, TAU, 10, Color(0.68, 0.92, 1.0, 0.85), 2.0)


# ==============================================================================
# INNER CLASS 3: Vietnam Hoang Sa - Truong Sa Map Poster (256x384, Static)
# ==============================================================================
class VietnamMapPosterCanvas extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		# East Sea ocean backdrop
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.22, 0.56, 0.82), true)
		draw_rect(Rect2(6.0, 6.0, w - 12.0, h - 12.0), Color(0.95, 0.82, 0.25), false, 2.5)
		draw_rect(Rect2(8.0, 8.0, w - 16.0, 34.0), Color(0.78, 0.12, 0.14), true)
		draw_string(font, Vector2(20.0, 30.0), "BẢN ĐỒ VIỆT NAM", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.94, 0.40))

		# Stylized S-shaped mainland Vietnam polygon in warm golden-yellow
		var vn_poly := PackedVector2Array([
			Vector2(54.0, 56.0), Vector2(114.0, 62.0), Vector2(126.0, 86.0),
			Vector2(104.0, 108.0), Vector2(100.0, 146.0), Vector2(128.0, 186.0),
			Vector2(142.0, 234.0), Vector2(130.0, 278.0), Vector2(96.0, 316.0),
			Vector2(74.0, 342.0), Vector2(58.0, 332.0), Vector2(72.0, 292.0),
			Vector2(98.0, 260.0), Vector2(104.0, 212.0), Vector2(78.0, 162.0),
			Vector2(66.0, 114.0), Vector2(44.0, 84.0),
		])
		draw_colored_polygon(vn_poly, Color(0.96, 0.82, 0.30))
		draw_polyline(vn_poly, Color(0.68, 0.26, 0.12), 2.0)

		# Hanoi & HCMC markers
		draw_circle(Vector2(92.0, 88.0), 5.0, Color(0.88, 0.10, 0.12))
		draw_string(font, Vector2(20.0, 92.0), "HÀ NỘI", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.98, 0.90))
		draw_circle(Vector2(104.0, 290.0), 4.5, Color(0.88, 0.10, 0.12))
		draw_string(font, Vector2(16.0, 294.0), "TP.HCM", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.98, 0.90))

		# Hoang Sa archipelago inset box
		draw_rect(Rect2(154.0, 134.0, 86.0, 52.0), Color(0.14, 0.44, 0.72), true)
		draw_rect(Rect2(154.0, 134.0, 86.0, 52.0), Color(1.0, 0.90, 0.32), false, 1.8)
		for pt in [Vector2(178.0, 150.0), Vector2(198.0, 146.0), Vector2(214.0, 158.0), Vector2(188.0, 164.0)]:
			draw_circle(pt, 3.0, Color(0.96, 0.22, 0.16))
		draw_string(font, Vector2(160.0, 180.0), "HOÀNG SA", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.96, 0.56))

		# Truong Sa archipelago inset box (highlighted!)
		draw_rect(Rect2(146.0, 232.0, 94.0, 74.0), Color(0.10, 0.38, 0.68), true)
		draw_rect(Rect2(146.0, 232.0, 94.0, 74.0), Color(1.0, 0.88, 0.20), false, 2.2)
		for pt in [Vector2(172.0, 250.0), Vector2(196.0, 260.0), Vector2(216.0, 252.0), Vector2(184.0, 276.0), Vector2(210.0, 278.0)]:
			draw_circle(pt, 3.2, Color(0.96, 0.20, 0.14))
		draw_circle(Vector2(196.0, 260.0), 5.5, Color(1.0, 0.90, 0.18))
		draw_string(font, Vector2(153.0, 298.0), "TRƯỜNG SA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.95, 0.42))

		draw_string(font, Vector2(150.0, 212.0), "BIỂN ĐÔNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.84, 0.96, 1.0))
		draw_string(font, Vector2(28.0, h - 18.0), "CHỦ QUYỀN THIÊNG LIÊNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.95, 0.68))


# ==============================================================================
# INNER CLASS 4: Live HQ-561 Ferry Arrival/Departure LED Board (512x256 @ 4 Hz)
# ==============================================================================
class FerryLEDBoardCanvas extends Control:
	var clock_str: String = "06:45"
	var weather_vi: String = "Biển lặng"
	var time_hours: float = 6.75
	var blink_on: bool = true

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		# Deep LED matrix black-navy housing
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.03, 0.05, 0.09), true)
		draw_rect(Rect2(0.0, 0.0, w, 46.0), Color(0.07, 0.18, 0.36), true)
		draw_rect(Rect2(0.0, 46.0, w, 3.0), Color(0.98, 0.78, 0.18), true)

		# Header
		draw_string(font, Vector2(16.0, 30.0), "LỊCH TÀU KHÁCH & TIẾP TẾ HQ-561", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0, 0.92, 0.35))
		draw_string(font, Vector2(w - 92.0, 30.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.32, 1.0, 0.62))

		# Evaluate live morning (08:30-11:30) and afternoon (15:00-18:00) berthing status
		var am_status := "CHỜ CẬP BẾN"
		var am_col := Color(0.55, 0.85, 1.0)
		if time_hours >= 7.833 and time_hours < 8.50:
			am_status = "ĐANG VÀO CẢNG" if blink_on else "TIẾP CẬN CẦU"
			am_col = Color(1.0, 0.84, 0.22)
		elif time_hours >= 8.50 and time_hours <= 11.50:
			am_status = "ĐÃ CẬP CẦU CẢNG"
			am_col = Color(0.22, 1.0, 0.48)
		elif time_hours > 11.50 and time_hours <= 12.25:
			am_status = "ĐANG RỜI CẢNG"
			am_col = Color(1.0, 0.54, 0.24)
		elif time_hours > 12.25:
			am_status = "ĐÃ HOÀN THÀNH"
			am_col = Color(0.56, 0.64, 0.72)

		var pm_status := "CHỜ CẬP BẾN"
		var pm_col := Color(0.55, 0.85, 1.0)
		if time_hours >= 14.333 and time_hours < 15.00:
			pm_status = "ĐANG VÀO CẢNG" if blink_on else "TIẾP CẬN CẦU"
			pm_col = Color(1.0, 0.84, 0.22)
		elif time_hours >= 15.00 and time_hours <= 18.00:
			pm_status = "ĐÃ CẬP CẦU CẢNG"
			pm_col = Color(0.22, 1.0, 0.48)
		elif time_hours > 18.00 and time_hours <= 18.75:
			pm_status = "ĐANG RỜI CẢNG"
			pm_col = Color(1.0, 0.54, 0.24)
		elif time_hours > 18.75:
			pm_status = "ĐÃ HOÀN THÀNH"
			pm_col = Color(0.56, 0.64, 0.72)

		# Column headings
		draw_string(font, Vector2(18.0, 74.0), "CHUYẾN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.80, 0.94))
		draw_string(font, Vector2(118.0, 74.0), "GIỜ CẬP BẾN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.80, 0.94))
		draw_string(font, Vector2(246.0, 74.0), "TUYẾN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.80, 0.94))
		draw_string(font, Vector2(362.0, 74.0), "TRẠNG THÁI", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.80, 0.94))
		draw_line(Vector2(14.0, 82.0), Vector2(w - 14.0, 82.0), Color(0.22, 0.36, 0.52), 1.5)

		# Row 1: 08:30 Morning Ferry
		draw_rect(Rect2(12.0, 90.0, w - 24.0, 48.0), Color(0.06, 0.10, 0.16), true)
		draw_string(font, Vector2(18.0, 120.0), "HQ-561A", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.94, 0.62))
		draw_string(font, Vector2(118.0, 120.0), "08:30 - 11:30", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.98, 1.0))
		draw_string(font, Vector2(246.0, 120.0), "CAM RANH", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.78, 0.92, 1.0))
		draw_string(font, Vector2(354.0, 120.0), am_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, am_col)

		# Row 2: 15:00 Afternoon Ferry
		draw_rect(Rect2(12.0, 148.0, w - 24.0, 48.0), Color(0.06, 0.10, 0.16), true)
		draw_string(font, Vector2(18.0, 178.0), "HQ-561B", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.94, 0.62))
		draw_string(font, Vector2(118.0, 178.0), "15:00 - 18:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.98, 1.0))
		draw_string(font, Vector2(246.0, 178.0), "ĐẤT LIỀN", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.78, 0.92, 1.0))
		draw_string(font, Vector2(354.0, 178.0), pm_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, pm_col)

		# Footer bar: live weather & Truong Sa Post Office notice
		draw_rect(Rect2(0.0, h - 42.0, w, 42.0), Color(0.08, 0.14, 0.24), true)
		var dot_col := Color(0.24, 1.0, 0.48) if blink_on else Color(0.12, 0.45, 0.24)
		draw_circle(Vector2(24.0, h - 21.0), 5.0, dot_col)
		draw_string(
			font,
			Vector2(38.0, h - 15.0),
			"Bưu cục nhận thư & bưu phẩm đất liền · Thời tiết: " + weather_vi,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			13,
			Color(0.88, 0.95, 1.0)
		)


# ==============================================================================
# INNER CLASS 5: Seafood Dispatch Chalkboard (384x256, Static UPDATE_ONCE)
# ==============================================================================
class SeafoodBoardCanvas extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.11, 0.16, 0.18), true)
		draw_rect(Rect2(8.0, 8.0, w - 16.0, h - 16.0), Color(0.72, 0.86, 0.92, 0.45), false, 2.0)
		draw_string(font, Vector2(22.0, 38.0), "BẢNG THU MUA HẢI SẢN ÂU TÀU", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.92, 0.45))
		draw_line(Vector2(18.0, 48.0), Vector2(w - 18.0, 48.0), Color(0.80, 0.92, 0.96, 0.65), 1.5)

		draw_string(font, Vector2(22.0, 82.0), "• KH-901: Cá ngừ đại dương  420 kg", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.98, 0.98))
		draw_string(font, Vector2(22.0, 114.0), "• BD-942: Cá thu & mực nang 315 kg", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.98, 0.98))
		draw_string(font, Vector2(22.0, 146.0), "• QNg-918: Cá hồng, tôm hùm 185 kg", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.98, 0.98))
		draw_string(font, Vector2(22.0, 180.0), "• Tiếp tế đá cây + dầu diesel: SẴN SÀNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.45, 0.96, 0.72))
		draw_string(font, Vector2(22.0, 218.0), "MIỄN PHÍ 100% NƯỚC NGỌT CHO NGƯ DÂN", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.86, 0.32))


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR ROOM CONTRACT
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _built_variant_id.is_empty():
		_build_current_variant()
	_refresh_all_viewports(true)


func _process(delta: float) -> void:
	_anim_time += delta

	for fan in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += delta * 4.2

	if _globe_rotor != null and is_instance_valid(_globe_rotor):
		_globe_rotor.rotation.y += delta * 0.75

	# Throttled SubViewport redraws (~12 Hz ECG, ~4 Hz HQ-561 LED, 1-shot static boards)
	for entry in _dyn_viewports:
		var vp: SubViewport = entry["vp"]
		var canvas: Control = entry["canvas"]
		if not is_instance_valid(vp) or not is_instance_valid(canvas):
			continue
		var init_left: int = entry["init_left"]
		var interval: float = entry["interval"]
		if init_left > 0:
			entry["init_left"] = init_left - 1
			_sync_viewport_entry(entry)
			canvas.queue_redraw()
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		elif interval > 0.0:
			var acc: float = entry["accum"] + delta
			if acc >= interval:
				entry["accum"] = 0.0
				_sync_viewport_entry(entry)
				canvas.queue_redraw()
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			else:
				entry["accum"] = acc


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	var norm := _normalize_variant_id(building_id)
	_building_id = norm
	if _built_variant_id == norm and _room_root != null:
		return
	_build_current_variant()


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 2.8))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	var result: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}

	match action_id:
		"exit_to_island":
			result["toast"] = "Bước ra khỏi %s, trở lại Đảo Trường Sa Lớn." % _building_name
			result["portal_target"] = "exit_to_island"
		"medical_checkup":
			result["toast"] = "Bác sĩ Quân Dân Y đã khám tổng quát: Nhịp tim 72 BPM, huyết áp 118/76 ổn định! Hồi phục 100% Thể lực."
			result["stamina_delta"] = 100.0
			result["buff_name"] = "Sức khỏe dồi dào"
		"inspect_class":
			result["toast"] = "Thăm lớp học Trường Tiểu Học Trường Sa: Các em nhỏ đồng thanh chào Chỉ huy trưởng và đọc bài 'Em yêu biển đảo quê hương'!"
		"play_guitar":
			result["toast"] = "Tiếng đàn Guitar vang lên trên sân khấu Nhà Văn Hóa với khúc ca 'Gần lắm Trường Sa' (+25 Thể lực)!"
			result["stamina_delta"] = 25.0
			result["buff_name"] = "Khí thế văn nghệ"
		"read_archive":
			result["toast"] = "Đọc Hồ sơ Truyền thống Trường Sa: Lịch sử bảo vệ chủ quyền Hoàng Sa – Trường Sa và những tấm gương anh hùng Hải quân Nhân dân Việt Nam."
		"check_ferry":
			result["toast"] = _build_ferry_status_toast()
		"drink_cafe":
			result["toast"] = "Thưởng thức ly cà phê đá đậm đà tại Quán Nước Quân Dân, trò chuyện thân mật cùng cán bộ & bà con thị trấn (+30 Thể lực)."
			result["stamina_delta"] = 30.0
			result["buff_name"] = "Tỉnh táo sảng khoái"
		"inspect_seafood":
			result["toast"] = "Sản lượng Âu tàu hôm nay đạt 920 kg hải sản tươi sống; đã cấp đầy đủ đá lạnh và nước ngọt miễn phí cho các tàu cá KH-901, BD-942, QNg-918!"
		_:
			result["toast"] = "Đã kiểm tra khu vực %s." % _building_name

	return result


func _build_ferry_status_toast() -> String:
	var h: float = float(_game_state.time_of_day) if _game_state != null else 6.75
	var clock: String = String(_game_state.get_time_string()) if _game_state != null else "06:45"
	if (h >= 8.50 and h <= 11.50) or (h >= 15.00 and h <= 18.00):
		return "Lịch tàu HQ-561 (%s): Tàu ĐANG CẬP CẢNG ĐẤT LIỀN! Đã chuyển túi thư từ đảo về đất liền thành công." % clock
	elif (h >= 7.833 and h < 8.50) or (h >= 14.333 and h < 15.00):
		return "Lịch tàu HQ-561 (%s): Tàu ĐANG TIẾN VÀO CẦU CẢNG! Bưu cục đã đóng gói xong bưu phẩm gửi đất liền." % clock
	elif h < 8.50:
		return "Lịch tàu HQ-561 (%s): Chuyến sáng cập cảng lúc 08:30 (chuyến chiều 15:00). Đã gửi thư vào hòm thư Bưu cục Trường Sa!" % clock
	elif h < 15.00:
		return "Lịch tàu HQ-561 (%s): Chuyến chiều cập cảng lúc 15:00. Đã niêm phong thư gửi về đất liền!" % clock
	return "Lịch tàu HQ-561 (%s): Chuyến kế tiếp cập cảng lúc 08:30 sáng mai. Đã gửi thư tại Bưu cục Trường Sa!" % clock


# ==============================================================================
# VARIANT ORCHESTRATION & CLEAN TEARDOWN
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if VALID_VARIANTS.has(lower):
		return lower
	return DEFAULT_VARIANT


func _clear_previous_room() -> void:
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_dyn_viewports.clear()
	_local_mats.clear()
	_globe_rotor = null

	if _room_root != null:
		if _room_root.get_parent() == self:
			remove_child(_room_root)
		_room_root.queue_free()
		_room_root = null


func _ensure_shared_nodes() -> void:
	if _world_env == null:
		_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.name = "WorldEnvironment"
		add_child(_world_env)

	if _lightmap_gi == null:
		_lightmap_gi = get_node_or_null("LightmapGI") as LightmapGI
	if _lightmap_gi == null:
		_lightmap_gi = LightmapGI.new()
		_lightmap_gi.name = "LightmapGI"
		_lightmap_gi.interior = true
		_lightmap_gi.bounces = 2
		_lightmap_gi.quality = LightmapGI.BAKE_QUALITY_LOW
		_lightmap_gi.use_denoiser = true
		add_child(_lightmap_gi)

	if _spawn_point == null:
		_spawn_point = get_node_or_null("SpawnPoint") as Marker3D
	if _spawn_point == null:
		_spawn_point = Marker3D.new()
		_spawn_point.name = "SpawnPoint"
		add_child(_spawn_point)


func _configure_interior_environment(ambient_color: Color, ambient_energy: float, bg_color: Color) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_world_env.environment = env


func _build_current_variant() -> void:
	_clear_previous_room()
	_ensure_shared_nodes()

	_room_root = Node3D.new()
	_room_root.name = "RoomContent"
	add_child(_room_root)

	_building_name = String(VALID_VARIANTS.get(_building_id, VALID_VARIANTS[DEFAULT_VARIANT]))

	match _building_id:
		"medical_clinic":
			_build_medical_clinic()
		"school":
			_build_school()
		"library_hall":
			_build_library_hall()
		"mainland_terminal":
			_build_mainland_terminal()
		"town_cafe":
			_build_town_cafe()
		"seafood_house":
			_build_seafood_house()
		_:
			_build_medical_clinic()

	_built_variant_id = _building_id
	if is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")
		_refresh_all_viewports(true)


func _sync_viewport_entry(entry: Dictionary) -> void:
	var mode: String = entry["mode"]
	var canvas: Control = entry["canvas"]
	if mode == "ecg":
		var ecg := canvas as ECGMonitorCanvas
		if ecg != null:
			ecg.anim_time = _anim_time
			ecg.bpm_value = 72 + int(round(sin(_anim_time * 0.45)))
	elif mode == "ferry":
		var led := canvas as FerryLEDBoardCanvas
		if led != null:
			led.blink_on = int(floor(_anim_time * 2.0)) % 2 == 0
			if _game_state != null:
				led.time_hours = _game_state.time_of_day
				led.clock_str = _game_state.get_time_string()
				led.weather_vi = _game_state.get_weather_label_vi()


func _refresh_all_viewports(force_now: bool) -> void:
	for entry in _dyn_viewports:
		var vp: SubViewport = entry["vp"]
		var canvas: Control = entry["canvas"]
		if is_instance_valid(vp) and is_instance_valid(canvas):
			_sync_viewport_entry(entry)
			canvas.queue_redraw()
			if force_now or is_inside_tree():
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# ==============================================================================
# VARIANT 1: TRAM Y TE QUAN DAN Y ("medical_clinic", 13m x 10m x 3.6m)
# ==============================================================================
func _build_medical_clinic() -> void:
	var w := 13.0
	var d := 10.0
	var h := 3.6
	var hw := w * 0.5
	var hd := d * 0.5

	_configure_interior_environment(Color(0.86, 0.94, 0.93), 0.46, Color(0.14, 0.20, 0.20))

	var m_floor := _mat("mc_floor", Color(0.72, 0.81, 0.81), 0.56)
	var m_wall := _mat("mc_wall", Color(0.86, 0.92, 0.91), 0.78)
	var m_dado := _mat("mc_dado", Color(0.54, 0.76, 0.75), 0.62)
	var m_ceil := _mat("mc_ceil", Color(0.90, 0.93, 0.94), 0.84)
	var m_white := _mat("mc_white", Color(0.92, 0.94, 0.95), 0.62)
	var m_oak := _mat("mc_oak", Color(0.68, 0.52, 0.36), 0.65)
	var m_steel := _mat("mc_steel", Color(0.80, 0.85, 0.88), 0.26, 0.65)
	var m_red := _mat("mc_red", Color(0.86, 0.14, 0.14), 0.55)
	var m_sky := _mat("mc_sky", Color(0.48, 0.78, 0.92), 0.78)
	var m_curtain := _transparent_mat("mc_curtain", Color(0.64, 0.86, 0.96, 0.76))
	var m_dark := _mat("mc_dark", Color(0.14, 0.18, 0.22), 0.48)
	var m_led := _emissive_mat("mc_led", Color(0.96, 0.99, 1.0), Color(0.94, 0.99, 1.0), 2.2)

	# 1. Sealed Room Shell + Mint Dado & Medical Cross Emblem
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_dado)
	_add_box(Vector3(0.0, 0.56, -hd + 0.02), Vector3(w - 0.1, 1.12, 0.04), m_dado, false, false)
	_add_box(Vector3(-hw + 0.02, 0.56, 0.0), Vector3(0.04, 1.12, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.02, 0.56, 0.0), Vector3(0.04, 1.12, d - 0.1), m_dado, false, false)
	# Red medical cross on North wall center
	_add_box(Vector3(0.0, 2.55, -hd + 0.06), Vector3(0.86, 0.26, 0.04), m_red, false, false)
	_add_box(Vector3(0.0, 2.55, -hd + 0.06), Vector3(0.26, 0.86, 0.04), m_red, false, false)

	# 2. SpawnPoint & Exit Door
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.10))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.65, 2.25, m_white, m_steel)

	# 3. North-West Pharmacy Counter & Medicine Shelves
	_add_box(Vector3(-4.1, 0.50, -2.15), Vector3(3.6, 1.00, 0.72), m_white, true, true)
	_add_box(Vector3(-4.1, 1.02, -2.15), Vector3(3.7, 0.05, 0.80), m_dado, false, false)
	_add_box(Vector3(-4.1, 1.12, -2.05), Vector3(0.50, 0.16, 0.18), m_red, false, false)
	# Medicine wall shelves behind pharmacy counter
	_add_box(Vector3(-4.1, 1.25, -hd + 0.34), Vector3(3.6, 2.45, 0.48), m_white, true, true)
	var med_cols := [Color(0.22, 0.58, 0.88), Color(0.92, 0.32, 0.28), Color(0.24, 0.74, 0.46), Color(0.95, 0.78, 0.24)]
	for sy in [0.75, 1.28, 1.80, 2.22]:
		for mi in range(7):
			var col_m := _mat("med_box_%d" % ((mi + int(sy * 10)) % 4), med_cols[(mi + int(sy * 10)) % 4], 0.55)
			_add_box(Vector3(-5.55 + float(mi) * 0.48, sy, -hd + 0.48), Vector3(0.28, 0.22, 0.24), col_m, false, false)
	_register_activity_slot("pharmacy", "pharmacy", Vector3(-4.1, 0.0, -3.45), PI)

	# 4. South-West Doctor's Consultation Desk ("medical_checkup")
	var doc_pos := Vector3(-4.2, 0.0, 1.65)
	_add_box(doc_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.95, 0.07, 0.92), m_oak, true, true)
	_add_box(doc_pos + Vector3(-0.78, 0.37, 0.0), Vector3(0.32, 0.74, 0.86), m_white, true, true)
	_add_box(doc_pos + Vector3( 0.78, 0.37, 0.0), Vector3(0.32, 0.74, 0.86), m_white, true, true)
	# Medical chart, blood-pressure monitor, stethoscope tray & doctor chair
	_add_box(doc_pos + Vector3(0.35, 0.82, -0.15), Vector3(0.42, 0.04, 0.30), m_white, false, false)
	_add_box(doc_pos + Vector3(-0.35, 0.90, -0.22), Vector3(0.44, 0.28, 0.04), m_dark, false, false)
	_add_cylinder(doc_pos + Vector3(0.15, 0.81, 0.22), 0.10, 0.10, 0.05, m_steel, false, false)
	_build_chair(doc_pos + Vector3(0.0, 0.0, 0.85), 0.0, m_steel, m_sky)
	_build_stool(doc_pos + Vector3(0.0, 0.0, -0.82), m_steel, m_sky)

	_register_interactable(
		"medical_checkup",
		"[E] 🩺 Khám Sức Khỏe Quân Dân Y (Hồi 100% Thể lực)",
		doc_pos + Vector3(0.35, 0.95, -0.25),
		2.8
	)
	_register_activity_slot("doctor_desk", "doctor_desk", doc_pos + Vector3(0.0, 0.0, 0.95), 0.0)

	# 5. East Ward: 2 Hospital Examination Beds + Light-Blue Privacy Curtains + Live ECG Monitor
	_build_hospital_bed(Vector3(4.65, 0.0, -2.75), m_steel, m_white, m_sky)
	_build_hospital_bed(Vector3(4.65, 0.0,  1.35), m_steel, m_white, m_sky)
	# IV Drip stand next to Bed 1
	_add_cylinder(Vector3(5.65, 0.98, -3.55), 0.02, 0.025, 1.96, m_steel, false, false)
	_add_cylinder(Vector3(5.65, 0.04, -3.55), 0.24, 0.24, 0.06, m_steel, false, false)
	_add_box(Vector3(5.52, 1.72, -3.55), Vector3(0.10, 0.22, 0.06), m_curtain, false, false)

	# Ceiling-mounted light-blue privacy curtain track between Bed 1 & Bed 2 (non-colliding!)
	_add_box(Vector3(4.60, 2.86, -0.70), Vector3(3.25, 0.05, 0.05), m_steel, false, false)
	_add_box(Vector3(4.60, 1.72, -0.70), Vector3(3.15, 2.20, 0.04), m_curtain, false, false)

	# Rolling ECG Heartbeat Monitor Stand angled cleanly toward room center!
	var ecg_stand := Node3D.new()
	ecg_stand.name = "ECGMonitorStand"
	ecg_stand.position = Vector3(2.80, 0.0, -1.65)
	ecg_stand.rotation.y = -0.68
	_room_root.add_child(ecg_stand)
	_add_box_to(ecg_stand, Vector3(0.0, 0.56, 0.0), Vector3(0.56, 1.12, 0.44), m_white, true, true)
	_add_box_to(ecg_stand, Vector3(0.0, 1.38, 0.0), Vector3(0.76, 0.54, 0.16), m_dark, false, true)
	_attach_subviewport_screen(
		ecg_stand,
		"ECGMonitor",
		ECGMonitorCanvas.new(),
		Vector2i(384, 256),
		Vector2(0.68, 0.46),
		Vector3(0.0, 1.38, 0.09),
		0.0,
		0.083,
		"ecg",
		true
	)

	_register_activity_slot("bed_1", "bed_rest", Vector3(3.05, 0.0, -2.75), -PI * 0.5)
	_register_activity_slot("bed_2", "bed_rest", Vector3(3.05, 0.0,  1.35), -PI * 0.5)

	# 6. Balanced Clean Medical Non-Shadow Baked Lighting (prevents whiteout under ACES Mobile)
	_add_indoor_light(Vector3(-3.2, h - 0.35, -1.0), Color(0.94, 0.98, 0.99), 0.80, 17.0, m_led, true)
	_add_indoor_light(Vector3( 3.2, h - 0.35, -1.0), Color(0.94, 0.98, 0.99), 0.80, 17.0, m_led, true)
	_add_indoor_light(Vector3( 0.0, h - 0.35,  2.4), Color(0.95, 0.98, 0.99), 0.72, 15.0, m_led, true)


# ==============================================================================
# VARIANT 2: TRUONG TIEU HOC TRUONG SA ("school", 14m x 10m x 3.8m)
# ==============================================================================
func _build_school() -> void:
	var w := 14.0
	var d := 10.0
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	_configure_interior_environment(Color(0.99, 0.96, 0.88), 0.66, Color(0.18, 0.18, 0.15))

	var m_floor := _mat("sc_floor", Color(0.84, 0.80, 0.72), 0.65)
	var m_wall := _mat("sc_wall", Color(0.96, 0.93, 0.82), 0.78)
	var m_dado := _mat("sc_dado", Color(0.75, 0.87, 0.94), 0.70)
	var m_ceil := _mat("sc_ceil", Color(0.98, 0.98, 0.96), 0.84)
	var m_wood := _mat("sc_wood", Color(0.56, 0.36, 0.19), 0.64)
	var m_wood_d := _mat("sc_wood_d", Color(0.38, 0.24, 0.13), 0.66)
	var m_steel := _mat("sc_steel", Color(0.36, 0.42, 0.48), 0.48, 0.40)
	var m_red := _mat("sc_red", Color(0.82, 0.12, 0.12), 0.64)
	var m_gold := _mat("sc_gold", Color(0.95, 0.80, 0.22), 0.38, 0.42)
	var m_white := _mat("sc_white", Color(0.96, 0.97, 0.98), 0.82)
	var m_ocean := _mat("sc_ocean", Color(0.16, 0.50, 0.82), 0.45)
	var m_land := _mat("sc_land", Color(0.28, 0.64, 0.30), 0.72)
	var m_led := _emissive_mat("sc_led", Color(1.0, 0.98, 0.90), Color(1.0, 0.96, 0.84), 2.1)
	var m_win := _emissive_mat("sc_win", Color(0.86, 0.95, 1.0), Color(0.82, 0.94, 1.0), 0.88)

	# 1. Sealed Classroom Shell + Sky-Blue Dado + Daylight Windows
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood_d)
	_add_box(Vector3(0.0, 0.52, -hd + 0.02), Vector3(w - 0.1, 1.04, 0.04), m_dado, false, false)
	_add_box(Vector3(-hw + 0.02, 0.52, 0.0), Vector3(0.04, 1.04, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.02, 0.52, 0.0), Vector3(0.04, 1.04, d - 0.1), m_dado, false, false)
	for wz in [-2.2, 0.4, 2.8]:
		_add_window_panel(Vector3(-hw + 0.05, 1.95, wz), Vector3(0.08, 1.35, 1.65), m_wood_d, m_win)
		_add_window_panel(Vector3( hw - 0.05, 1.95, wz), Vector3(0.08, 1.35, 1.65), m_wood_d, m_win)

	# 2. SpawnPoint & Exit Door
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.00))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.55, 2.25, m_wood_d, m_gold)

	# 3. North Front Wall: Green Chalkboard (SubViewport 512x256) + Vietnam Map Poster + Motto Banner
	_add_box(Vector3(0.0, 1.88, -hd + 0.06), Vector3(4.05, 1.50, 0.08), m_wood_d, false, true)
	_add_box(Vector3(0.0, 1.12, -hd + 0.14), Vector3(3.90, 0.06, 0.16), m_wood, false, false)  # Chalk ledge
	for cx in [-0.6, -0.45, 0.35]:
		_add_box(Vector3(cx, 1.165, -hd + 0.15), Vector3(0.08, 0.02, 0.02), m_white, false, false)
	_attach_subviewport_screen(
		_room_root,
		"SchoolChalkboard",
		SchoolChalkboardCanvas.new(),
		Vector2i(512, 256),
		Vector2(3.86, 1.34),
		Vector3(0.0, 1.88, -hd + 0.115),
		0.0,
		0.0,
		"static",
		false
	)

	# Red motto banner above chalkboard
	_add_box(Vector3(0.0, 2.98, -hd + 0.06), Vector3(4.30, 0.42, 0.05), m_red, false, false)
	_add_box(Vector3(0.0, 2.98, -hd + 0.088), Vector3(4.10, 0.30, 0.02), m_gold, false, false)
	_add_box(Vector3(0.0, 2.98, -hd + 0.098), Vector3(3.96, 0.22, 0.02), m_red, false, false)

	# Colorful Hoang Sa - Truong Sa Vietnam Map Poster (NE front wall, SubViewport 256x384 static)
	_add_box(Vector3(4.55, 1.95, -hd + 0.06), Vector3(1.56, 2.12, 0.06), m_wood_d, false, false)
	_attach_subviewport_screen(
		_room_root,
		"VietnamMapPoster",
		VietnamMapPosterCanvas.new(),
		Vector2i(256, 384),
		Vector2(1.42, 1.98),
		Vector3(4.55, 1.95, -hd + 0.105),
		0.0,
		0.0,
		"static",
		false
	)

	# Left front wall: "5 Dieu Bac Ho Day" framed crimson board
	_add_box(Vector3(-4.55, 1.95, -hd + 0.06), Vector3(1.56, 1.92, 0.06), m_gold, false, false)
	_add_box(Vector3(-4.55, 1.95, -hd + 0.095), Vector3(1.42, 1.78, 0.03), m_red, false, false)
	for ly in [2.45, 2.20, 1.95, 1.70, 1.45]:
		_add_box(Vector3(-4.55, ly, -hd + 0.115), Vector3(1.12, 0.06, 0.01), m_gold, false, false)

	# 4. Teacher's Wooden Podium & Desk with Spinning Desktop Globe ("inspect_class")
	_add_box(Vector3(0.0, 0.08, -3.72), Vector3(5.80, 0.16, 1.65), m_wood, true, true, "TeacherPodium")
	var tdesk := Vector3(1.95, 0.16, -3.55)
	_add_box(tdesk + Vector3(0.0, 0.39, 0.0), Vector3(1.48, 0.78, 0.72), m_wood_d, true, true)
	_add_box(tdesk + Vector3(0.0, 0.79, 0.0), Vector3(1.56, 0.05, 0.78), m_wood, false, false)
	_add_box(tdesk + Vector3(-0.38, 0.85, 0.05), Vector3(0.34, 0.08, 0.24), m_red, false, false)
	_build_chair(tdesk + Vector3(0.0, 0.0, -0.68), PI, m_wood_d, m_wood)

	# Spinning Desktop Globe (Qua Dia Cau) on Teacher's Desk!
	var globe_base := tdesk + Vector3(0.45, 0.82, 0.05)
	_add_cylinder(globe_base + Vector3(0.0, 0.025, 0.0), 0.09, 0.11, 0.05, m_wood_d, false, false)
	_add_cylinder(globe_base + Vector3(0.0, 0.12, 0.0), 0.016, 0.016, 0.16, m_gold, false, false)
	var g_pivot := Node3D.new()
	g_pivot.name = "DesktopGlobeRotor"
	g_pivot.position = globe_base + Vector3(0.0, 0.30, 0.0)
	g_pivot.rotation.z = 0.38  # Authentic 23.5 deg axial tilt!
	_room_root.add_child(g_pivot)
	var sm := SphereMesh.new()
	sm.radius = 0.145
	sm.height = 0.29
	sm.radial_segments = 16
	sm.rings = 10
	sm.material = m_ocean
	var g_mi := MeshInstance3D.new()
	g_mi.mesh = sm
	g_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	g_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g_pivot.add_child(g_mi)
	# Green continent patches rotating with globe
	for patch_pos in [Vector3(0.11, 0.05, 0.04), Vector3(-0.11, -0.02, 0.06), Vector3(0.02, 0.04, -0.12)]:
		_add_box_to(g_pivot, patch_pos, Vector3(0.09, 0.10, 0.07), m_land, false, false, GeometryInstance3D.GI_MODE_DISABLED)
	_globe_rotor = g_pivot

	_register_interactable("inspect_class", "[E] 📚 Thăm lớp học & Trò chuyện cùng các em nhỏ", Vector3(0.95, 1.05, -3.40), 3.0)
	_register_activity_slot("teacher", "teach", Vector3(0.0, 0.16, -3.55), PI)

	# 5. 6 Two-Seat Student Desks & Benches (2 columns x 3 rows, 2.2m clear center aisle!)
	var desk_idx := 1
	var row_zs := [-1.55, 0.05, 1.65]
	var col_xs := [-3.40, 3.40]
	for rz in row_zs:
		for cx in col_xs:
			_build_student_desk_pair(Vector3(cx, 0.0, rz), m_wood, m_steel, m_white, m_red if desk_idx % 2 == 0 else m_ocean)
			_register_activity_slot("desk_%d" % desk_idx, "study_class", Vector3(cx, 0.0, rz + 0.45), 0.0)
			desk_idx += 1

	# 6. 2 Spinning Ceiling Fans & Bright Classroom Lighting
	_build_ceiling_fan(Vector3(-2.9, h - 0.34, -0.1), m_wood_d, m_steel, m_led)
	_build_ceiling_fan(Vector3( 2.9, h - 0.34, -0.1), m_wood_d, m_steel, m_led)
	_add_indoor_light(Vector3(-3.0, h - 0.45, -1.6), Color(1.0, 0.96, 0.88), 1.30, 18.0, m_led, true)
	_add_indoor_light(Vector3( 3.0, h - 0.45, -1.6), Color(1.0, 0.96, 0.88), 1.30, 18.0, m_led, true)
	_add_indoor_light(Vector3( 0.0, h - 0.45,  2.2), Color(1.0, 0.95, 0.86), 1.15, 18.0, m_led, true)


# ==============================================================================
# VARIANT 3: NHA VAN HOA & THU VIEN ("library_hall", 16m x 12m x 4.2m)
# ==============================================================================
func _build_library_hall() -> void:
	var w := 16.0
	var d := 12.0
	var h := 4.2
	var hw := w * 0.5
	var hd := d * 0.5

	_configure_interior_environment(Color(0.97, 0.92, 0.84), 0.62, Color(0.16, 0.12, 0.10))

	var m_floor := _mat("lh_floor", Color(0.56, 0.38, 0.24), 0.58)
	var m_wall := _mat("lh_wall", Color(0.94, 0.90, 0.82), 0.78)
	var m_ceil := _mat("lh_ceil", Color(0.96, 0.95, 0.90), 0.84)
	var m_wood := _mat("lh_wood", Color(0.36, 0.20, 0.11), 0.62)
	var m_wood_l := _mat("lh_wood_l", Color(0.58, 0.38, 0.22), 0.60)
	var m_stage := _mat("lh_stage", Color(0.48, 0.29, 0.16), 0.52)
	var m_velvet := _mat("lh_velvet", Color(0.66, 0.09, 0.11), 0.90)
	var m_gold := _mat("lh_gold", Color(0.94, 0.78, 0.22), 0.36, 0.48)
	var m_steel := _mat("lh_steel", Color(0.78, 0.82, 0.86), 0.28, 0.65)
	var m_black := _mat("lh_black", Color(0.12, 0.13, 0.15), 0.55)
	var m_spruce := _mat("lh_spruce", Color(0.82, 0.58, 0.28), 0.48)
	var m_glass := _transparent_mat("lh_glass", Color(0.72, 0.88, 0.95, 0.32))
	var m_navy := _mat("lh_navy", Color(0.16, 0.30, 0.48), 0.55)
	var m_white := _mat("lh_white", Color(0.95, 0.96, 0.95), 0.75)
	var m_lamp := _emissive_mat("lh_lamp", Color(1.0, 0.94, 0.80), Color(1.0, 0.88, 0.64), 2.2)

	# 1. Sealed Hall Shell
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood)

	# 2. SpawnPoint & Exit Door
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.10))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.85, 2.35, m_wood, m_gold)

	# 3. North End: Raised Wooden Cultural Performance Stage (San Khau Dem Van Nghe)
	var stage_h := 0.45
	_add_box(Vector3(0.0, stage_h * 0.5, -4.15), Vector3(11.4, stage_h, 3.30), m_stage, true, true, "CulturalStage")
	# 2 wide walkable front steps centered at X = 0
	_add_box(Vector3(0.0, 0.15, -2.18), Vector3(3.2, 0.30, 0.38), m_stage, true, true)
	_add_box(Vector3(0.0, 0.075, -1.84), Vector3(3.2, 0.15, 0.34), m_stage, true, true)

	# Red Velvet Backdrop Curtain + Gold Valance + Star Emblem
	_add_box(Vector3(0.0, stage_h + 1.80, -hd + 0.18), Vector3(11.0, 3.60, 0.16), m_velvet, false, true)
	for px in [-5.1, -3.4, -1.7, 0.0, 1.7, 3.4, 5.1]:
		_add_cylinder(Vector3(px, stage_h + 1.80, -hd + 0.28), 0.14, 0.14, 3.55, m_velvet, false, false)
	_add_box(Vector3(0.0, stage_h + 3.45, -2.70), Vector3(11.4, 0.48, 0.18), m_velvet, false, false)
	_add_box(Vector3(0.0, stage_h + 3.22, -2.64), Vector3(11.4, 0.08, 0.12), m_gold, false, false)
	var star_disc := _add_cylinder(Vector3(0.0, stage_h + 2.45, -hd + 0.36), 0.34, 0.34, 0.04, m_gold, false, false)
	star_disc.rotation.x = PI * 0.5
	# Stage footlights & twin PA speakers
	for fx in [-4.0, -2.4, -0.8, 0.8, 2.4, 4.0]:
		_add_box(Vector3(fx, stage_h + 0.04, -2.60), Vector3(0.24, 0.07, 0.10), m_lamp, false, false)
	for sx in [-4.85, 4.85]:
		_add_box(Vector3(sx, stage_h + 0.55, -3.15), Vector3(0.58, 1.10, 0.48), m_black, true, true)
		_add_cylinder(Vector3(sx, stage_h + 0.72, -2.90), 0.18, 0.18, 0.04, m_steel, false, false).rotation.x = PI * 0.5

	# Microphone Stand on Stage (stage_singer)
	var mic_pos := Vector3(0.75, stage_h, -3.55)
	_add_cylinder(mic_pos + Vector3(0.0, 0.03, 0.0), 0.18, 0.20, 0.05, m_black, false, false)
	_add_cylinder(mic_pos + Vector3(0.0, 0.78, 0.0), 0.018, 0.022, 1.50, m_steel, false, false)
	var mic_boom := _add_cylinder(mic_pos + Vector3(0.0, 1.54, 0.14), 0.012, 0.012, 0.42, m_steel, false, false)
	mic_boom.rotation.x = 1.15
	_add_cylinder(mic_pos + Vector3(0.0, 1.62, 0.30), 0.038, 0.030, 0.09, m_black, false, false)

	# Acoustic Wooden Guitar on Stand + Musician Stool ("play_guitar", +25 stamina)
	var gtr_pos := Vector3(-1.35, stage_h, -3.65)
	_build_acoustic_guitar(gtr_pos, m_spruce, m_wood, m_black, m_white)
	_build_stool(Vector3(-1.85, stage_h, -4.05), m_wood, m_wood_l)

	_register_interactable("play_guitar", "[E] 🎸 Chơi Guitar Giao Lưu Văn Nghệ (+25 Thể lực)", gtr_pos + Vector3(0.0, 0.65, 0.15), 2.9)
	_register_activity_slot("stage_guitar", "play_guitar", Vector3(-1.35, stage_h, -4.15), PI)
	_register_activity_slot("stage_singer", "sing", Vector3(0.75, stage_h, -4.10), PI)

	# 4. Audience Seating Rows (wide 2.6m central aisle from SpawnPoint to stage!)
	for row_z in [-0.55, 1.25]:
		for side in [-1.0, 1.0]:
			for ci in range(3):
				var cx: float = side * (1.75 + float(ci) * 0.92)
				_build_chair(Vector3(cx, 0.0, row_z), 0.0, m_wood, m_velvet)
	_register_activity_slot("audience_1", "watch_show", Vector3(-2.65, 0.0, -0.55), 0.0)
	_register_activity_slot("audience_2", "watch_show", Vector3( 2.65, 0.0, -0.55), 0.0)
	_register_activity_slot("audience_3", "watch_show", Vector3(-2.65, 0.0,  1.25), 0.0)
	_register_activity_slot("audience_4", "watch_show", Vector3( 2.65, 0.0,  1.25), 0.0)

	# 5. West Wall: Wooden Bookshelves with MultiMesh Colorful Book Spines + Reading Table
	var book_xforms: Array[Transform3D] = []
	var book_colors := PackedColorArray()
	var spine_palette := [
		Color(0.78, 0.18, 0.16), Color(0.16, 0.36, 0.66), Color(0.18, 0.56, 0.32),
		Color(0.88, 0.68, 0.18), Color(0.56, 0.24, 0.52), Color(0.86, 0.44, 0.16),
		Color(0.92, 0.90, 0.82), Color(0.14, 0.54, 0.56),
	]
	var shelf_zs := [-1.45, 0.85, 3.15]
	for si in range(shelf_zs.size()):
		var sz: float = shelf_zs[si]
		_add_box(Vector3(-hw + 0.34, 1.22, sz), Vector3(0.56, 2.44, 2.05), m_wood, true, true)
		for row_i in range(4):
			var by := 0.42 + float(row_i) * 0.54
			_add_box(Vector3(-hw + 0.38, by - 0.18, sz), Vector3(0.50, 0.04, 1.92), m_wood_l, false, false)
			for bi in range(10):
				var bz := sz - 0.82 + float(bi) * 0.18
				var bh := 0.24 + float((si * 7 + row_i * 3 + bi) % 4) * 0.03
				var xform := Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, bh, 0.13)), Vector3(-hw + 0.48, by - 0.16 + bh * 0.5, bz))
				book_xforms.append(xform)
				book_colors.append(spine_palette[(si * 5 + row_i * 3 + bi) % spine_palette.size()])
	_create_colored_multimesh("LibraryBooksMultiMesh", book_xforms, book_colors)

	# Reading Table near bookshelves
	var read_pos := Vector3(-5.85, 0.0, 2.95)
	_add_box(read_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.55, 0.06, 0.92), m_wood_l, true, true)
	for lx in [-0.66, 0.66]:
		for lz in [-0.36, 0.36]:
			_add_box(read_pos + Vector3(lx, 0.37, lz), Vector3(0.07, 0.74, 0.07), m_wood, false, true)
	_add_box(read_pos + Vector3(-0.20, 0.79, 0.0), Vector3(0.42, 0.04, 0.30), m_white, false, false)
	_add_cylinder(read_pos + Vector3(0.45, 0.90, -0.18), 0.10, 0.14, 0.16, m_lamp, false, false)
	_build_chair(read_pos + Vector3(0.0, 0.0, -0.78), PI, m_wood, m_wood_l)
	_register_activity_slot("reading_table", "read_book", read_pos + Vector3(0.0, 0.0, -0.95), PI)

	# 6. East Wall: Glass Truong Sa Tradition Showcase ("read_archive")
	var sc1 := Vector3(hw - 0.65, 0.0, 0.25)
	var sc2 := Vector3(hw - 0.65, 0.0, 2.85)
	for scp in [sc1, sc2]:
		_add_box(scp + Vector3(0.0, 0.44, 0.0), Vector3(0.92, 0.88, 2.05), m_wood, true, true)
		_add_box(scp + Vector3(0.0, 1.48, 0.0), Vector3(0.86, 1.18, 1.98), m_glass, false, false)
		_add_box(scp + Vector3(0.0, 2.10, 0.0), Vector3(0.94, 0.08, 2.08), m_wood, false, true)
	# Artifacts inside Showcase 1: Miniature Truong Sa Sovereignty Marker & Brass Bell
	_add_box(sc1 + Vector3(0.0, 1.24, -0.45), Vector3(0.24, 0.68, 0.24), m_white, false, false)
	_add_box(sc1 + Vector3(0.0, 1.62, -0.45), Vector3(0.14, 0.14, 0.14), m_gold, false, false)
	_add_cylinder(sc1 + Vector3(0.0, 1.12, 0.42), 0.10, 0.18, 0.32, m_gold, false, false)
	# Artifacts inside Showcase 2: Miniature Naval Ship Model & Framed Medals
	_add_box(sc2 + Vector3(0.0, 1.04, 0.0), Vector3(0.22, 0.14, 1.20), m_navy, false, false)
	_add_box(sc2 + Vector3(0.0, 1.20, -0.10), Vector3(0.16, 0.22, 0.42), m_white, false, false)
	_add_box(Vector3(hw - 0.08, 2.55, 1.55), Vector3(0.06, 0.76, 3.60), m_velvet, false, false)
	_add_box(Vector3(hw - 0.11, 2.55, 1.55), Vector3(0.02, 0.60, 3.40), m_gold, false, false)

	_register_interactable("read_archive", "[E] 📖 Đọc Hồ Sơ Truyền Thống Trường Sa", Vector3(hw - 1.25, 1.15, 1.55), 2.9)

	# 7. Ceiling Fan & Warm Theatrical Baked Lighting
	_build_ceiling_fan(Vector3(0.0, h - 0.38, 1.2), m_wood, m_gold, m_lamp)
	_add_indoor_light(Vector3( 0.0, h - 0.55, -3.6), Color(1.0, 0.92, 0.74), 1.45, 20.0, m_lamp, true)
	_add_indoor_light(Vector3( 0.0, h - 0.55,  1.2), Color(1.0, 0.93, 0.80), 1.30, 22.0, m_lamp, false)
	_add_indoor_light(Vector3( 4.8, h - 0.55,  1.4), Color(1.0, 0.94, 0.82), 1.00, 16.0, m_lamp, true)


# ==============================================================================
# VARIANT 4: NHA GA CANG KHACH & BUU CUC ("mainland_terminal", 16m x 10m x 4.0m)
# ==============================================================================
func _build_mainland_terminal() -> void:
	var w := 16.0
	var d := 10.0
	var h := 4.0
	var hw := w * 0.5
	var hd := d * 0.5

	_configure_interior_environment(Color(0.94, 0.97, 1.0), 0.66, Color(0.14, 0.18, 0.22))

	var m_floor := _mat("mt_floor", Color(0.80, 0.83, 0.85), 0.45)
	var m_wall := _mat("mt_wall", Color(0.93, 0.95, 0.97), 0.72)
	var m_ceil := _mat("mt_ceil", Color(0.96, 0.97, 0.98), 0.82)
	var m_navy := _mat("mt_navy", Color(0.14, 0.30, 0.50), 0.55)
	var m_post_yel := _mat("mt_post_yel", Color(0.95, 0.76, 0.14), 0.52)
	var m_white := _mat("mt_white", Color(0.96, 0.97, 0.98), 0.62)
	var m_steel := _mat("mt_steel", Color(0.76, 0.80, 0.84), 0.30, 0.62)
	var m_parcel := _mat("mt_parcel", Color(0.72, 0.56, 0.38), 0.88)
	var m_red := _mat("mt_red", Color(0.78, 0.16, 0.16), 0.60)
	var m_dark := _mat("mt_dark", Color(0.10, 0.12, 0.16), 0.46)
	var m_leaf := _mat("mt_leaf", Color(0.20, 0.54, 0.24), 0.80)
	var m_led := _emissive_mat("mt_led", Color(0.96, 0.98, 1.0), Color(0.95, 0.98, 1.0), 2.2)

	# 1. Sealed Terminal Shell + Maritime Accent Trim
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_navy)
	_add_box(Vector3(0.0, 0.012, 0.2), Vector3(2.8, 0.024, d - 1.2), m_navy, false, false)

	# 2. SpawnPoint & Exit Door
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.05))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 2.10, 2.40, m_navy, m_steel)

	# 3. Live Digital HQ-561 Ferry LED Board (North Center Wall, SubViewport 512x256 @ 4 Hz!)
	_add_box(Vector3(0.0, 2.80, -hd + 0.08), Vector3(4.10, 1.54, 0.12), m_dark, false, true)
	_attach_subviewport_screen(
		_room_root,
		"HQ561FerryBoard",
		FerryLEDBoardCanvas.new(),
		Vector2i(512, 256),
		Vector2(3.92, 1.38),
		Vector3(0.0, 2.80, -hd + 0.155),
		0.0,
		0.25,
		"ferry",
		true
	)

	# 4. North-West Ferry Ticket Counter ("check_ferry")
	_add_box(Vector3(-4.0, 0.52, -3.25), Vector3(5.6, 1.04, 0.80), m_navy, true, true)
	_add_box(Vector3(-4.0, 1.06, -3.25), Vector3(5.8, 0.06, 0.92), m_white, false, false)
	_add_box(Vector3(-4.6, 1.32, -3.25), Vector3(0.48, 0.34, 0.06), m_dark, false, false)  # Ticket monitor
	_add_box(Vector3(-3.2, 1.16, -3.20), Vector3(0.44, 0.14, 0.28), m_post_yel, false, false)
	_build_chair(Vector3(-4.0, 0.0, -4.15), PI, m_steel, m_navy)

	_register_interactable("check_ferry", "[E] 🚢 Xem Lịch Tàu HQ-561 & Gửi Thư Đất Liền", Vector3(-2.6, 1.10, -2.80), 3.0)
	_register_activity_slot("ticket_desk", "ticket_desk", Vector3(-4.0, 0.0, -4.25), PI)

	# 5. North-East Truong Sa Post Office Counter & Mail Parcels
	_add_box(Vector3(4.2, 0.52, -3.25), Vector3(5.4, 1.04, 0.80), m_post_yel, true, true)
	_add_box(Vector3(4.2, 1.06, -3.25), Vector3(5.6, 0.06, 0.92), m_navy, false, false)
	# Iconic Golden-Yellow Truong Sa Mailbox in front right
	_add_box(Vector3(6.85, 0.68, -2.55), Vector3(0.56, 1.36, 0.48), m_post_yel, true, true)
	_add_box(Vector3(6.85, 1.12, -2.30), Vector3(0.36, 0.06, 0.04), m_dark, false, false)
	# Postal sorting rack + stacked cardboard parcels bound with tape
	_add_box(Vector3(4.4, 0.95, -hd + 0.38), Vector3(4.8, 1.90, 0.55), m_steel, true, true)
	for px in [2.6, 3.3, 4.1, 4.9, 5.7, 6.2]:
		_add_box(Vector3(px, 0.42, -hd + 0.45), Vector3(0.52, 0.36, 0.42), m_parcel, false, false)
		_add_box(Vector3(px, 0.98, -hd + 0.45), Vector3(0.46, 0.30, 0.38), m_parcel, false, false)
		_add_box(Vector3(px, 1.50, -hd + 0.45), Vector3(0.40, 0.24, 0.36), m_white, false, false)
	_add_box(Vector3(3.4, 1.24, -3.20), Vector3(0.46, 0.28, 0.38), m_parcel, false, false)
	_register_activity_slot("postal_sort", "postal_sort", Vector3(4.2, 0.0, -4.18), PI)

	# 6. Passenger Waiting Benches & Luggage Cart
	_build_waiting_bench(Vector3(-4.4, 0.0, -0.35), m_steel, m_navy)
	_build_waiting_bench(Vector3(-4.4, 0.0,  1.65), m_steel, m_navy)
	_build_waiting_bench(Vector3( 4.3, 0.0,  0.35), m_steel, m_navy)
	_register_activity_slot("wait_1", "wait_ferry", Vector3(-4.4, 0.0, -0.35), 0.0)
	_register_activity_slot("wait_2", "wait_ferry", Vector3(-4.4, 0.0,  1.65), 0.0)
	_register_activity_slot("wait_3", "wait_ferry", Vector3( 4.3, 0.0,  0.35), 0.0)

	# Chrome Luggage Cart stacked with mainland suitcases & parcel box (SE corner)
	var cart := Vector3(6.15, 0.0, 2.75)
	_add_box(cart + Vector3(0.0, 0.16, 0.0), Vector3(1.10, 0.08, 0.72), m_steel, true, true)
	_add_box(cart + Vector3(-0.52, 0.56, 0.0), Vector3(0.06, 0.84, 0.68), m_steel, false, false)
	_add_box(cart + Vector3( 0.52, 0.56, 0.0), Vector3(0.06, 0.84, 0.68), m_steel, false, false)
	_add_box(cart + Vector3(-0.18, 0.42, 0.0), Vector3(0.42, 0.44, 0.58), m_navy, false, true)
	_add_box(cart + Vector3( 0.24, 0.38, 0.02), Vector3(0.36, 0.36, 0.52), m_red, false, true)
	_add_box(cart + Vector3( 0.02, 0.78, 0.0), Vector3(0.46, 0.28, 0.40), m_parcel, false, false)

	# Potted plants flanking exit doors
	_build_potted_plant(Vector3(-2.45, 0.0, hd - 0.75), m_navy, m_leaf)
	_build_potted_plant(Vector3( 2.45, 0.0, hd - 0.75), m_navy, m_leaf)

	# 7. Ceiling Fans & Bright Terminal Lighting
	_build_ceiling_fan(Vector3(-3.6, h - 0.35, 0.5), m_steel, m_navy, m_led)
	_build_ceiling_fan(Vector3( 3.6, h - 0.35, 0.5), m_steel, m_navy, m_led)
	_add_indoor_light(Vector3(-4.2, h - 0.45, -1.2), Color(0.96, 0.98, 1.0), 1.35, 19.0, m_led, true)
	_add_indoor_light(Vector3( 4.2, h - 0.45, -1.2), Color(0.96, 0.98, 1.0), 1.35, 19.0, m_led, true)
	_add_indoor_light(Vector3( 0.0, h - 0.45,  2.2), Color(0.96, 0.98, 1.0), 1.15, 18.0, m_led, true)


# ==============================================================================
# VARIANT 5: QUAN NUOC & TAP HOA QUAN DAN ("town_cafe", 11m x 9m x 3.4m)
# ==============================================================================
func _build_town_cafe() -> void:
	var w := 11.0
	var d := 9.0
	var h := 3.4
	var hw := w * 0.5
	var hd := d * 0.5

	_configure_interior_environment(Color(0.98, 0.92, 0.80), 0.64, Color(0.18, 0.14, 0.10))

	var m_floor := _mat("tc_floor", Color(0.78, 0.72, 0.62), 0.68)
	var m_wall := _mat("tc_wall", Color(0.93, 0.91, 0.84), 0.78)
	var m_dado := _mat("tc_dado", Color(0.68, 0.82, 0.86), 0.72)
	var m_ceil := _mat("tc_ceil", Color(0.96, 0.95, 0.90), 0.84)
	var m_wood := _mat("tc_wood", Color(0.46, 0.28, 0.15), 0.64)
	var m_wood_l := _mat("tc_wood_l", Color(0.66, 0.45, 0.25), 0.62)
	var m_steel := _mat("tc_steel", Color(0.80, 0.84, 0.88), 0.28, 0.65)
	var m_coffee := _mat("tc_coffee", Color(0.24, 0.13, 0.07), 0.32)
	var m_tea := _mat("tc_tea", Color(0.82, 0.64, 0.20), 0.26)
	var m_red := _mat("tc_red", Color(0.82, 0.20, 0.16), 0.65)
	var m_lantern := _emissive_mat("tc_lantern", Color(1.0, 0.88, 0.58), Color(1.0, 0.78, 0.36), 2.4)
	var m_win := _emissive_mat("tc_win", Color(0.88, 0.95, 1.0), Color(0.84, 0.94, 1.0), 0.85)

	# 1. Sealed Cozy Cafe Shell + Windows
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood)
	_add_box(Vector3(0.0, 0.50, -hd + 0.02), Vector3(w - 0.1, 1.00, 0.04), m_dado, false, false)
	_add_box(Vector3(-hw + 0.02, 0.50, 0.0), Vector3(0.04, 1.00, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.02, 0.50, 0.0), Vector3(0.04, 1.00, d - 0.1), m_dado, false, false)
	_add_window_panel(Vector3(-hw + 0.05, 1.85, 0.8), Vector3(0.08, 1.25, 2.10), m_wood, m_win)
	_add_window_panel(Vector3( hw - 0.05, 1.85, 0.8), Vector3(0.08, 1.25, 2.10), m_wood, m_win)

	# 2. SpawnPoint & Exit Door
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.45, 2.20, m_wood, m_steel)

	# 3. Cozy Wooden Beverage & Grocery Counter ("drink_cafe", +30 stamina)
	var bar_z := -2.85
	_add_box(Vector3(0.0, 0.50, bar_z), Vector3(5.6, 1.00, 0.78), m_wood, true, true)
	_add_box(Vector3(0.0, 1.02, bar_z), Vector3(5.8, 0.06, 0.90), m_wood_l, false, false)
	# Vietnamese coffee phin drippers, iced-tea pitcher, thermos & snack jars
	for px in [-1.5, -1.1, -0.7]:
		_add_cylinder(Vector3(px, 1.14, bar_z + 0.05), 0.055, 0.055, 0.16, m_steel, false, false)
	_add_cylinder(Vector3(0.25, 1.19, bar_z), 0.11, 0.11, 0.28, m_tea, false, false)
	_add_cylinder(Vector3(0.85, 1.22, bar_z - 0.08), 0.08, 0.09, 0.34, m_red, false, false)  # Thermos flask
	_add_cylinder(Vector3(1.55, 1.18, bar_z + 0.06), 0.12, 0.12, 0.24, m_lantern, false, false)  # Lime & snack jar

	# Colorful Stocked Grocery Shelves behind counter (MultiMeshInstance3D — 1 draw call!)
	_add_box(Vector3(0.0, 1.22, -hd + 0.34), Vector3(7.2, 2.40, 0.48), m_wood, true, true)
	var item_xforms: Array[Transform3D] = []
	var item_cols := PackedColorArray()
	var goods_palette := [
		Color(0.92, 0.24, 0.18), Color(0.95, 0.78, 0.16), Color(0.20, 0.62, 0.34),
		Color(0.20, 0.48, 0.82), Color(0.94, 0.50, 0.16), Color(0.96, 0.95, 0.90),
	]
	for ry in range(4):
		var iy := 0.50 + float(ry) * 0.52
		_add_box(Vector3(0.0, iy - 0.16, -hd + 0.38), Vector3(7.0, 0.04, 0.46), m_wood_l, false, false)
		for gi in range(16):
			var gx := -3.20 + float(gi) * 0.42
			var gh := 0.20 + float((ry * 5 + gi) % 3) * 0.05
			item_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.24, gh, 0.22)), Vector3(gx, iy - 0.14 + gh * 0.5, -hd + 0.46)))
			item_cols.append(goods_palette[(ry * 3 + gi) % goods_palette.size()])
	_create_colored_multimesh("CafeGroceryItemsMultiMesh", item_xforms, item_cols)

	_register_interactable("drink_cafe", "[E] ☕ Uống cà phê đá & Giao lưu quân dân (+30 Thể lực)", Vector3(0.0, 1.08, bar_z + 0.35), 2.8)
	_register_activity_slot("barista", "barista", Vector3(0.0, 0.0, -3.65), PI)

	# 4. 3 Cozy Vietnamese Iced-Tea / Coffee Tables & Wooden Stools (4m clear center lane!)
	var tables := [
		{"pos": Vector3(-3.35, 0.0, -0.35), "slot": "table_1", "slot_pos": Vector3(-2.45, 0.0, -0.35), "yaw": PI * 0.5},
		{"pos": Vector3(-3.35, 0.0,  2.05), "slot": "table_2", "slot_pos": Vector3(-2.45, 0.0,  2.05), "yaw": PI * 0.5},
		{"pos": Vector3( 3.30, 0.0,  0.65), "slot": "table_3", "slot_pos": Vector3( 2.40, 0.0,  0.65), "yaw": -PI * 0.5},
	]
	for t in tables:
		var tp: Vector3 = t["pos"]
		_add_box(tp + Vector3(0.0, 0.64, 0.0), Vector3(0.88, 0.06, 0.88), m_wood_l, true, true)
		for lx in [-0.36, 0.36]:
			for lz in [-0.36, 0.36]:
				_add_box(tp + Vector3(lx, 0.32, lz), Vector3(0.06, 0.64, 0.06), m_wood, false, true)
		# Iced coffee & tea glasses on table
		_add_cylinder(tp + Vector3(-0.18, 0.74, -0.14), 0.04, 0.035, 0.14, m_coffee, false, false)
		_add_cylinder(tp + Vector3( 0.18, 0.74,  0.14), 0.04, 0.035, 0.14, m_tea, false, false)
		# 3 low wooden cafe stools around each table
		_build_stool(tp + Vector3(0.0, 0.0, -0.68), m_wood, m_wood_l)
		_build_stool(tp + Vector3(0.0, 0.0,  0.68), m_wood, m_wood_l)
		_build_stool(tp + Vector3(-0.68 if tp.x < 0.0 else 0.68, 0.0, 0.0), m_wood, m_wood_l)
		_register_activity_slot(t["slot"], "drink_cafe", t["slot_pos"], t["yaw"])

	# 5. Spinning Ceiling Fan, 4 Warm Glowing Hanging Lanterns & Baked Warm Lights
	_build_ceiling_fan(Vector3(0.0, h - 0.30, 0.35), m_wood, m_steel, m_lantern)
	for lp in [Vector3(-3.35, 2.48, -0.35), Vector3(-3.35, 2.48, 2.05), Vector3(3.30, 2.48, 0.65), Vector3(0.0, 2.52, bar_z)]:
		_add_cylinder(lp + Vector3(0.0, 0.46, 0.0), 0.012, 0.012, 0.88, m_wood, false, false)
		_add_cylinder(lp, 0.14, 0.18, 0.28, m_lantern, false, false)

	_add_indoor_light(Vector3(0.0, h - 0.45, -1.2), Color(1.0, 0.89, 0.68), 1.35, 16.0, m_lantern, false)
	_add_indoor_light(Vector3(0.0, h - 0.45,  1.8), Color(1.0, 0.90, 0.72), 1.15, 15.0, m_lantern, false)


# ==============================================================================
# VARIANT 6: TRAM THU MUA HAI SAN AU TAU ("seafood_house", 13m x 9m x 3.8m)
# ==============================================================================
func _build_seafood_house() -> void:
	var w := 13.0
	var d := 9.0
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	_configure_interior_environment(Color(0.92, 0.96, 0.98), 0.64, Color(0.14, 0.18, 0.20))

	var m_floor := _mat("sf_floor", Color(0.66, 0.70, 0.72), 0.58)
	var m_drain := _mat("sf_drain", Color(0.32, 0.36, 0.38), 0.45, 0.55)
	var m_wall := _mat("sf_wall", Color(0.88, 0.90, 0.92), 0.80)
	var m_dado := _mat("sf_dado", Color(0.54, 0.74, 0.84), 0.52)
	var m_ceil := _mat("sf_ceil", Color(0.84, 0.87, 0.89), 0.82)
	var m_steel := _mat("sf_steel", Color(0.76, 0.81, 0.86), 0.28, 0.65)
	var m_crate_blue := _mat("sf_crate", Color(0.12, 0.44, 0.76), 0.48)
	var m_ice := _mat("sf_ice", Color(0.86, 0.95, 0.99), 0.22)
	var m_tuna := _mat("sf_tuna", Color(0.32, 0.46, 0.62), 0.24, 0.42)
	var m_snapper := _mat("sf_snapper", Color(0.86, 0.36, 0.28), 0.32, 0.18)
	var m_rope := _mat("sf_rope", Color(0.80, 0.68, 0.40), 0.92)
	var m_net := _mat("sf_net", Color(0.14, 0.48, 0.36), 0.92)
	var m_buoy := _mat("sf_buoy", Color(0.95, 0.42, 0.12), 0.52)
	var m_wood := _mat("sf_wood", Color(0.52, 0.36, 0.20), 0.82)
	var m_white := _mat("sf_white", Color(0.95, 0.96, 0.97), 0.72)
	var m_red := _mat("sf_red", Color(0.86, 0.16, 0.14), 0.55)
	var m_lamp := _emissive_mat("sf_lamp", Color(0.96, 0.99, 1.0), Color(0.94, 0.98, 1.0), 2.2)

	# 1. Sealed Industrial Fish-House Shell + Floor Drain + Overhead Steel Beams
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_dado)
	_add_box(Vector3(0.0, 0.62, -hd + 0.02), Vector3(w - 0.1, 1.24, 0.04), m_dado, false, false)
	_add_box(Vector3(-hw + 0.02, 0.62, 0.0), Vector3(0.04, 1.24, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.02, 0.62, 0.0), Vector3(0.04, 1.24, d - 0.1), m_dado, false, false)
	_add_box(Vector3(0.0, 0.008, -0.5), Vector3(0.32, 0.016, d - 2.2), m_drain, false, false)
	for bz in [-2.6, 0.0, 2.6]:
		_add_box(Vector3(0.0, h - 0.18, bz), Vector3(w - 0.2, 0.22, 0.18), m_steel, false, false)

	# 2. SpawnPoint & Exit Door
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.90))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.80, 2.30, m_steel, m_crate_blue)

	# 3. North-Center: Platform & Hanging Weighing Scale ("inspect_seafood")
	var sc_pos := Vector3(-0.35, 0.0, -2.25)
	_add_box(sc_pos + Vector3(0.0, 0.09, 0.0), Vector3(1.25, 0.18, 1.25), m_steel, true, true)
	_add_box(sc_pos + Vector3(0.0, 0.85, -0.58), Vector3(0.14, 1.48, 0.12), m_crate_blue, true, true)
	# Big circular white scale dial facing South (+Z)
	var dial := _add_cylinder(sc_pos + Vector3(0.0, 1.62, -0.54), 0.28, 0.28, 0.08, m_white, false, false)
	dial.rotation.x = PI * 0.5
	_add_box(sc_pos + Vector3(0.04, 1.68, -0.49), Vector3(0.03, 0.20, 0.02), m_red, false, false)
	# Hanging chain + fresh tuna on scale tray
	_add_cylinder(sc_pos + Vector3(0.0, 2.85, 0.05), 0.02, 0.02, 1.75, m_steel, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 1.92, 0.05), 0.16, 0.16, 0.07, m_steel, false, false).rotation.x = PI * 0.5
	_build_fish_prop(sc_pos + Vector3(0.0, 0.28, 0.05), 0.0, 1.25, m_tuna)

	_register_interactable("inspect_seafood", "[E] 🐟 Kiểm tra sản lượng hải sản & tiếp tế ngư dân", sc_pos + Vector3(0.0, 1.05, 0.25), 2.9)
	_register_activity_slot("weigh_station", "weigh_fish", sc_pos + Vector3(0.0, 0.0, 1.25), 0.0)

	# 4. West Wing: Blue Insulated Ice Crates Packed with Fresh Ocean Fish
	var crate_positions := [
		Vector3(-4.85, 0.0, -2.55), Vector3(-3.65, 0.0, -2.55),
		Vector3(-4.85, 0.0, -0.45), Vector3(-3.65, 0.0, -0.45),
		Vector3(-4.85, 0.0,  1.65), Vector3(-3.65, 0.0,  1.65),
	]
	for ci in range(crate_positions.size()):
		var cp: Vector3 = crate_positions[ci]
		_add_box(cp + Vector3(0.0, 0.28, 0.0), Vector3(0.96, 0.56, 0.72), m_crate_blue, true, true)
		_add_box(cp + Vector3(0.0, 0.53, 0.0), Vector3(0.86, 0.08, 0.62), m_ice, false, false)
		# 3 ocean fish props packed in crushed ice
		_build_fish_prop(cp + Vector3(-0.18, 0.61, -0.10), 0.25, 0.62, m_tuna if ci % 2 == 0 else m_snapper)
		_build_fish_prop(cp + Vector3( 0.16, 0.61,  0.08), -0.30, 0.58, m_snapper if ci % 2 == 0 else m_tuna)
		_build_fish_prop(cp + Vector3( 0.00, 0.63, -0.02), 1.45, 0.52, m_tuna)

	# Stainless sorting table along NW wall
	_add_box(Vector3(-4.25, 0.44, -hd + 0.55), Vector3(2.80, 0.88, 0.76), m_steel, true, true)
	_register_activity_slot("crate_sort", "sort_fish", Vector3(-2.45, 0.0, 0.25), PI * 0.5)

	# 5. North-East Wall: Fishery Dispatch Chalkboard (SubViewport 384x256) + Clerk Desk
	_add_box(Vector3(3.45, 2.05, -hd + 0.06), Vector3(2.38, 1.32, 0.07), m_wood, false, false)
	_attach_subviewport_screen(
		_room_root,
		"SeafoodDispatchBoard",
		SeafoodBoardCanvas.new(),
		Vector2i(384, 256),
		Vector2(2.24, 1.18),
		Vector3(3.45, 2.05, -hd + 0.108),
		0.0,
		0.0,
		"static",
		false
	)
	_add_box(Vector3(3.45, 0.42, -3.45), Vector3(1.65, 0.84, 0.72), m_wood, true, true)
	_add_box(Vector3(3.25, 0.87, -3.42), Vector3(0.42, 0.04, 0.30), m_white, false, false)

	# 6. East/South-East: Coiled Marine Ropes, Folded Fishing Nets, Buoys & Fisherman Bench
	# Wooden pallet with 2 stacks of coiled mooring rope
	_add_box(Vector3(5.20, 0.08, -1.15), Vector3(1.45, 0.16, 1.85), m_wood, true, true)
	for rz in [-1.55, -0.75]:
		for ry in [0.24, 0.40, 0.56]:
			_add_cylinder(Vector3(5.20, ry, rz), 0.34, 0.36, 0.14, m_rope, false, false)
	# Folded emerald fishing net mound + orange marine buoys
	_add_box(Vector3(5.35, 0.32, 0.85), Vector3(1.15, 0.64, 1.35), m_net, true, true)
	for bp in [Vector3(5.15, 0.74, 0.55), Vector3(5.52, 0.74, 0.95), Vector3(5.10, 0.74, 1.25)]:
		var bs := SphereMesh.new()
		bs.radius = 0.16
		bs.height = 0.32
		bs.radial_segments = 12
		bs.rings = 8
		bs.material = m_buoy
		var bmi := MeshInstance3D.new()
		bmi.mesh = bs
		bmi.position = bp
		bmi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_room_root.add_child(bmi)

	# Fisherman rest bench & thermos
	_add_box(Vector3(4.15, 0.44, 2.25), Vector3(1.75, 0.08, 0.48), m_wood, true, true)
	_add_box(Vector3(3.45, 0.22, 2.25), Vector3(0.10, 0.44, 0.44), m_steel, false, false)
	_add_box(Vector3(4.85, 0.22, 2.25), Vector3(0.10, 0.44, 0.44), m_steel, false, false)
	_register_activity_slot("fisherman_chat", "chat", Vector3(3.05, 0.0, 2.05), -PI * 0.5)

	# 7. Ceiling Fan & Crisp Industrial Baked Lighting
	_build_ceiling_fan(Vector3(0.0, h - 0.36, 0.85), m_steel, m_crate_blue, m_lamp)
	_add_indoor_light(Vector3(-3.2, h - 0.45, -0.8), Color(0.95, 0.98, 1.0), 1.35, 18.0, m_lamp, true)
	_add_indoor_light(Vector3( 3.2, h - 0.45, -0.8), Color(0.95, 0.98, 1.0), 1.35, 18.0, m_lamp, true)
	_add_indoor_light(Vector3( 0.0, h - 0.45,  2.0), Color(0.95, 0.98, 1.0), 1.15, 16.0, m_lamp, true)


# ==============================================================================
# SPECIALTY PROP BUILDERS & SUBVIEWPORT FACTORY
# ==============================================================================
func _attach_subviewport_screen(
	parent: Node3D,
	screen_name: String,
	canvas: Control,
	vp_size: Vector2i,
	quad_size: Vector2,
	local_pos: Vector3,
	yaw: float,
	update_interval: float,
	mode: String,
	unshaded: bool
) -> void:
	var vp := SubViewport.new()
	vp.name = screen_name + "_VP"
	vp.size = vp_size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(vp)

	canvas.name = screen_name + "_Canvas"
	canvas.size = Vector2(float(vp_size.x), float(vp_size.y))
	vp.add_child(canvas)

	var qm := QuadMesh.new()
	qm.size = quad_size
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = vp.get_texture()
	if unshaded:
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		smat.roughness = 0.72
		smat.emission_enabled = true
		smat.emission_texture = vp.get_texture()
		smat.emission_energy_multiplier = 0.28
	qm.material = smat

	var mi := MeshInstance3D.new()
	mi.name = screen_name + "_Quad"
	mi.mesh = qm
	mi.position = local_pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)

	_dyn_viewports.append({
		"vp": vp,
		"canvas": canvas,
		"interval": update_interval,
		"accum": 0.0,
		"mode": mode,
		"init_left": 2,
	})


func _build_hospital_bed(pos: Vector3, m_steel: Material, m_white: Material, m_sky: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.34, 0.0), Vector3(2.05, 0.14, 1.02), m_steel, true, true)
	_add_box(pos + Vector3(0.0, 0.50, 0.0), Vector3(1.98, 0.20, 0.96), m_white, false, true)
	_add_box(pos + Vector3(-0.22, 0.61, 0.0), Vector3(1.18, 0.04, 0.94), m_sky, false, false)
	_add_box(pos + Vector3( 0.72, 0.65, 0.0), Vector3(0.38, 0.12, 0.58), m_white, false, false)  # Pillow
	# Steel head/foot rails & legs
	_add_box(pos + Vector3( 0.98, 0.66, 0.0), Vector3(0.06, 0.78, 1.00), m_steel, false, true)
	_add_box(pos + Vector3(-0.98, 0.54, 0.0), Vector3(0.06, 0.54, 1.00), m_steel, false, true)
	for lx in [-0.94, 0.94]:
		for lz in [-0.45, 0.45]:
			_add_cylinder(pos + Vector3(lx, 0.16, lz), 0.03, 0.03, 0.32, m_steel, false, false)


func _build_student_desk_pair(pos: Vector3, m_wood: Material, m_steel: Material, m_white: Material, m_bag: Material) -> void:
	# 2-seat Vietnamese classroom desk (1.72m wide) + separate bench behind it
	_add_box(pos + Vector3(0.0, 0.68, 0.0), Vector3(1.72, 0.05, 0.50), m_wood, true, true)
	_add_box(pos + Vector3(0.0, 0.54, -0.02), Vector3(1.62, 0.18, 0.42), m_wood, false, false)  # Book cubby
	for lx in [-0.78, 0.78]:
		_add_box(pos + Vector3(lx, 0.34, 0.0), Vector3(0.05, 0.68, 0.44), m_steel, false, false)
	# 2 open student notebooks on desktop + hanging backpack
	_add_box(pos + Vector3(-0.42, 0.715, 0.02), Vector3(0.32, 0.02, 0.22), m_white, false, false)
	_add_box(pos + Vector3( 0.42, 0.715, 0.02), Vector3(0.32, 0.02, 0.22), m_white, false, false)
	_add_box(pos + Vector3( 0.90, 0.46,  0.00), Vector3(0.12, 0.32, 0.26), m_bag, false, false)
	# Matching 2-seat wooden student bench
	_add_box(pos + Vector3(0.0, 0.42, 0.46), Vector3(1.66, 0.05, 0.30), m_wood, true, true)
	_add_box(pos + Vector3(0.0, 0.66, 0.59), Vector3(1.66, 0.16, 0.04), m_wood, false, false)
	for lx in [-0.74, 0.74]:
		_add_box(pos + Vector3(lx, 0.21, 0.46), Vector3(0.05, 0.42, 0.26), m_steel, false, false)


func _build_acoustic_guitar(pos: Vector3, m_spruce: Material, m_wood: Material, m_black: Material, m_white: Material) -> void:
	var g := Node3D.new()
	g.name = "AcousticGuitarProp"
	g.position = pos
	g.rotation.y = 0.28
	_room_root.add_child(g)
	# A-frame guitar stand
	_add_box_to(g, Vector3(-0.18, 0.24, 0.06), Vector3(0.03, 0.48, 0.03), m_black, false, false)
	_add_box_to(g, Vector3( 0.18, 0.24, 0.06), Vector3(0.03, 0.48, 0.03), m_black, false, false)
	_add_box_to(g, Vector3( 0.00, 0.24, -0.16), Vector3(0.03, 0.50, 0.03), m_black, false, false)
	# Guitar leaned slightly back on stand
	var body_root := Node3D.new()
	body_root.position = Vector3(0.0, 0.12, 0.02)
	body_root.rotation.x = -0.18
	g.add_child(body_root)
	# Lower bout & upper bout (spruce acoustic body cylinders rotated horizontal!)
	var lower := _add_cylinder_to(body_root, Vector3(0.0, 0.20, 0.0), 0.20, 0.20, 0.11, m_spruce, false, true)
	lower.rotation.x = PI * 0.5
	var upper := _add_cylinder_to(body_root, Vector3(0.0, 0.46, 0.0), 0.15, 0.15, 0.11, m_spruce, false, true)
	upper.rotation.x = PI * 0.5
	# Dark soundhole & bridge
	var hole := _add_cylinder_to(body_root, Vector3(0.0, 0.40, 0.058), 0.055, 0.055, 0.01, m_black, false, false)
	hole.rotation.x = PI * 0.5
	_add_box_to(body_root, Vector3(0.0, 0.22, 0.060), Vector3(0.14, 0.035, 0.015), m_wood, false, false)
	# Neck, fretboard, headstock & subtle strings
	_add_box_to(body_root, Vector3(0.0, 0.78, 0.02), Vector3(0.058, 0.56, 0.035), m_wood, false, true)
	_add_box_to(body_root, Vector3(0.0, 1.12, 0.01), Vector3(0.085, 0.15, 0.030), m_wood, false, false)
	_add_box_to(body_root, Vector3(0.0, 0.62, 0.058), Vector3(0.036, 0.80, 0.004), m_white, false, false)


func _build_waiting_bench(pos: Vector3, m_steel: Material, m_navy: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.42, 0.0), Vector3(2.85, 0.06, 0.52), m_navy, true, true)
	_add_box(pos + Vector3(0.0, 0.74, 0.24), Vector3(2.85, 0.42, 0.06), m_navy, false, true)
	for lx in [-1.25, 0.0, 1.25]:
		_add_box(pos + Vector3(lx, 0.21, 0.0), Vector3(0.08, 0.42, 0.48), m_steel, false, false)


func _build_fish_prop(pos: Vector3, yaw: float, fish_scale: float, mat: Material) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation.y = yaw
	f.scale = Vector3.ONE * fish_scale
	_room_root.add_child(f)
	var body := _add_cylinder_to(f, Vector3.ZERO, 0.075, 0.095, 0.42, mat, false, false)
	body.rotation.z = PI * 0.5
	var nose := _add_cylinder_to(f, Vector3(0.28, 0.0, 0.0), 0.015, 0.075, 0.16, mat, false, false)
	nose.rotation.z = -PI * 0.5
	var tail := _add_box_to(f, Vector3(-0.27, 0.0, 0.0), Vector3(0.14, 0.16, 0.02), mat, false, false)
	tail.rotation.z = 0.0


func _create_colored_multimesh(node_name: String, xforms: Array[Transform3D], colors: PackedColorArray) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.68
	bm.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mmi)


# ==============================================================================
# SHARED ARCHITECTURAL & FURNITURE PRIMITIVES (GI_MODE_STATIC + Layer 1 Colliders)
# ==============================================================================
func _build_room_shell(
	w: float,
	d: float,
	h: float,
	m_floor: Material,
	m_wall: Material,
	m_ceil: Material,
	m_trim: Material
) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var wall_t := 0.50
	var floor_t := 0.50

	# Sealed floor strictly at Y = 0.0, sealed ceiling at Y = h, 4 overlapping layer-1 walls
	_add_box(Vector3(0.0, -floor_t * 0.5, 0.0), Vector3(w + 1.0, floor_t, d + 1.0), m_floor, true, true, "Floor")
	_add_box(Vector3(0.0, h + 0.22, 0.0), Vector3(w + 1.0, 0.44, d + 1.0), m_ceil, true, true, "Ceiling")
	_add_box(Vector3(0.0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallNorth")
	_add_box(Vector3(0.0, h * 0.5,  hd + wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallSouth")
	_add_box(Vector3(-hw - wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallWest")
	_add_box(Vector3( hw + wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallEast")

	# Baseboards & crown molding
	_add_box(Vector3(0.0, 0.06, -hd + 0.03), Vector3(w, 0.12, 0.05), m_trim, false, false)
	_add_box(Vector3(0.0, 0.06,  hd - 0.03), Vector3(w, 0.12, 0.05), m_trim, false, false)
	_add_box(Vector3(-hw + 0.03, 0.06, 0.0), Vector3(0.05, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.03, 0.06, 0.0), Vector3(0.05, 0.12, d), m_trim, false, false)


func _build_exit_door(pos: Vector3, door_w: float, door_h: float, m_door: Material, m_handle: Material) -> void:
	var m_exit_sign := _emissive_mat("exit_sign_green", Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.2)
	var m_mat := _mat("exit_mat", Color(0.32, 0.34, 0.36), 0.92)

	_add_box(pos + Vector3(0.0, door_h * 0.5, 0.0), Vector3(door_w + 0.18, door_h + 0.10, 0.12), m_door, false, true, "ExitDoorFrame")
	_add_box(pos + Vector3(0.0, door_h * 0.5, -0.04), Vector3(door_w - 0.08, door_h - 0.08, 0.06), m_door, false, false)
	_add_box(pos + Vector3(door_w * 0.30, 1.05, -0.09), Vector3(0.05, 0.20, 0.06), m_handle, false, false)
	_add_box(pos + Vector3(0.0, 0.012, -0.48), Vector3(door_w * 0.82, 0.024, 0.56), m_mat, false, false)
	_add_box(pos + Vector3(0.0, door_h + 0.24, -0.05), Vector3(0.58, 0.18, 0.06), m_exit_sign, false, false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", pos + Vector3(0.0, 1.15, -0.35), 2.5)


func _add_window_panel(pos: Vector3, sz: Vector3, m_frame: Material, m_pane: Material) -> void:
	if sz.x < sz.z:
		# West/East wall window (thin axis is X): keep sunlit glass proud of wood frame
		_add_box(pos, Vector3(maxf(sz.x - 0.02, 0.04), sz.y + 0.16, sz.z + 0.16), m_frame, false, false)
		_add_box(pos, Vector3(sz.x + 0.03, sz.y, sz.z), m_pane, false, false)
		_add_box(pos, Vector3(sz.x + 0.045, 0.045, sz.z), m_frame, false, false)
		_add_box(pos, Vector3(sz.x + 0.045, sz.y, 0.045), m_frame, false, false)
	else:
		# North/South wall window (thin axis is Z)
		_add_box(pos, Vector3(sz.x + 0.16, sz.y + 0.16, maxf(sz.z - 0.02, 0.04)), m_frame, false, false)
		_add_box(pos, Vector3(sz.x, sz.y, sz.z + 0.03), m_pane, false, false)
		_add_box(pos, Vector3(sz.x, 0.045, sz.z + 0.045), m_frame, false, false)
		_add_box(pos, Vector3(0.045, sz.y, sz.z + 0.045), m_frame, false, false)


func _build_chair(pos: Vector3, yaw: float, m_frame: Material, m_seat: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), m_seat, true, true)
	_add_box_to(n, Vector3(0.0, 0.74, 0.20), Vector3(0.44, 0.54, 0.06), m_seat, false, true)
	for lx in [-0.19, 0.19]:
		for lz in [-0.19, 0.19]:
			_add_box_to(n, Vector3(lx, 0.22, lz), Vector3(0.045, 0.44, 0.045), m_frame, false, false)


func _build_stool(pos: Vector3, m_frame: Material, m_top: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.42, 0.0), 0.18, 0.18, 0.05, m_top, true, false)
	for lx in [-0.12, 0.12]:
		for lz in [-0.12, 0.12]:
			_add_box(pos + Vector3(lx, 0.21, lz), Vector3(0.04, 0.42, 0.04), m_frame, false, false)


func _build_potted_plant(pos: Vector3, m_pot: Material, m_leaf: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.24, 0.0), 0.24, 0.18, 0.48, m_pot, true, true)
	_add_cylinder(pos + Vector3(0.0, 0.72, 0.0), 0.04, 0.05, 0.55, m_pot, false, false)
	_add_cylinder(pos + Vector3(0.0, 1.05, 0.0), 0.42, 0.18, 0.46, m_leaf, false, false)
	_add_cylinder(pos + Vector3(0.0, 1.34, 0.0), 0.28, 0.36, 0.32, m_leaf, false, false)


func _build_ceiling_fan(pos: Vector3, m_blade: Material, m_hub: Material, m_lamp: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.16, 0.0), 0.04, 0.04, 0.34, m_hub, false, false)
	var rotor := Node3D.new()
	rotor.name = "CeilingFanRotor"
	rotor.position = pos
	_room_root.add_child(rotor)
	_add_cylinder_to(rotor, Vector3.ZERO, 0.16, 0.16, 0.10, m_hub, false, false, GeometryInstance3D.GI_MODE_DISABLED)
	_add_cylinder_to(rotor, Vector3(0.0, -0.09, 0.0), 0.12, 0.08, 0.10, m_lamp, false, false, GeometryInstance3D.GI_MODE_DISABLED)
	for bi in range(4):
		var blade := Node3D.new()
		blade.rotation.y = (float(bi) / 4.0) * TAU
		rotor.add_child(blade)
		_add_box_to(blade, Vector3(0.56, 0.0, 0.0), Vector3(0.86, 0.025, 0.16), m_blade, false, false, GeometryInstance3D.GI_MODE_DISABLED)
	_ceiling_fans.append(rotor)


func _add_indoor_light(
	pos: Vector3,
	color: Color,
	energy: float,
	omni_range: float,
	m_fixture: Material,
	draw_fixture: bool
) -> void:
	var omni := OmniLight3D.new()
	omni.position = pos
	omni.light_color = color
	omni.light_energy = energy
	omni.omni_range = omni_range
	omni.omni_attenuation = 1.25
	omni.shadow_enabled = false
	omni.light_bake_mode = Light3D.BAKE_STATIC
	_room_root.add_child(omni)

	if draw_fixture:
		_add_box(pos + Vector3(0.0, 0.36, 0.0), Vector3(0.95, 0.06, 0.24), m_fixture, false, false)


func _register_activity_slot(slot_name: String, activity: String, pos: Vector3, yaw: float) -> void:
	var marker := Marker3D.new()
	marker.name = "ActivitySlot_" + slot_name
	marker.position = pos
	marker.rotation.y = yaw
	_room_root.add_child(marker)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": marker,
		"transform": marker.transform,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> void:
	var anchor := Node3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	_room_root.add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})


# ==============================================================================
# LOW-LEVEL GEOMETRY & MATERIAL CACHE HELPERS
# ==============================================================================
func _mat(key: String, col: Color, rough: float = 0.78, metal: float = 0.0) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_local_mats[key] = m
	return m


func _emissive_mat(key: String, col: Color, em_col: Color, em_energy: float) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = em_col
	m.emission_energy_multiplier = em_energy
	_local_mats[key] = m
	return m


func _transparent_mat(key: String, col: Color) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.45
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_local_mats[key] = m
	return m


func _add_box(
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	node_name: String = ""
) -> Node3D:
	return _add_box_to(_room_root, pos, size, mat, with_collider, cast_shadow, GeometryInstance3D.GI_MODE_STATIC, node_name)


func _add_box_to(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	gi_mode: GeometryInstance3D.GIMode = GeometryInstance3D.GI_MODE_STATIC,
	node_name: String = ""
) -> Node3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.gi_mode = gi_mode
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	if with_collider:
		var body := StaticBody3D.new()
		if not node_name.is_empty():
			body.name = node_name
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		if not node_name.is_empty():
			mi.name = node_name
		mi.position = pos
		parent.add_child(mi)
		return mi


func _add_cylinder(
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	cast_shadow: bool = false
) -> Node3D:
	return _add_cylinder_to(_room_root, pos, top_r, bot_r, height, mat, with_collider, cast_shadow, GeometryInstance3D.GI_MODE_STATIC)


func _add_cylinder_to(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	cast_shadow: bool = false,
	gi_mode: GeometryInstance3D.GIMode = GeometryInstance3D.GI_MODE_STATIC
) -> Node3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = 12
	cm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.gi_mode = gi_mode
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	if with_collider:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bot_r)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		mi.position = pos
		parent.add_child(mi)
		return mi
