extends Node3D
class_name PublicServicesInterior

## V2.0 Phase 4 — Walkable Public Service Interiors for "Truong Sa: Chi Huy Truong" (Godot 4.7.2 Metal iOS 60 FPS)
## Supports 6 configurable building variants via configure_variant(building_id):
##   - "medical_clinic"    : Tram Y Te Quan Dan Y (13m x 10m x 3.6m) — Glossy tile, MultiMesh pharmacy, 2 beds, IV stands, curtains, Live ECG
##   - "school"            : Truong Tieu Hoc Truong Sa (14m x 10m x 3.8m) — Sunbeams, Chalkboard, Bac Ho portrait, 5 Dieu, Vietnam Map, spinning Globe, 6 desks
##   - "library_hall"      : Nha Van Hoa & Thu Vien (16m x 12m x 4.2m) — MultiMesh bookshelves, Tradition showcase, Crimson Stage + SpotLight3D + sculpted Guitar
##   - "mainland_terminal" : Nha Ga Cang Khach & Buu Cuc (16m x 10m x 4.0m) — Panoramic harbor windows, Glass ticket/post counters, parcels, Live HQ-571 & C-295M LED
##   - "town_cafe"         : Quan Nuoc & Tap Hoa Quan Dan (11m x 9m x 3.4m) — Gach Bong tile, Coffee Phin, Menu board, MultiMesh groceries, warm lanterns
##   - "seafood_house"     : Tram Thu Mua Hai San Au Tau (13m x 9m x 3.8m) — Wet-sheen floor, stainless sorting tables, MultiMesh tuna & squid crates, scales, nets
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
var _game_state: Node = null
var _atc_ref: Node = null
var _c295_ref: Node = null
var _life_events: Node = null
var _last_medevac_stage_prompt: int = -1

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _local_mats: Dictionary = {}

# Animated elements (zero allocations in _process!)
var _ceiling_fans: Array[Node3D] = []
var _steam_puffs: Array[Dictionary] = []
var _globe_rotor: Node3D = null
var _anim_time: float = 0.0

# Throttled live SubViewport entries: { "vp", "canvas", "interval", "accum", "mode", "init_left" }
var _dyn_viewports: Array[Dictionary] = []


# ==============================================================================
# INNER CLASS 1: Live Animated ECG Heartbeat Monitor Canvas (512x320 @ ~12 Hz)
# ==============================================================================
class ECGMonitorCanvas extends Control:
	var anim_time: float = 0.0
	var bpm_value: int = 72
	var blink_on: bool = true
	var medevac_urgent: bool = false
	var medevac_completed: bool = false
	var medevac_badge: String = "MEDEVAC: SẴN SÀNG"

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

		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.022, 0.060, 0.056), true)
		draw_rect(Rect2(0.0, 0.0, w, 36.0), Color(0.05, 0.14, 0.16), true)
		draw_string(font, Vector2(12.0, 24.0), "TRẠM Y TẾ QUÂN DÂN Y · ECG-II", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.68, 0.98, 0.88))

		var badge_bg := Color(0.08, 0.24, 0.30)
		var badge_fg := Color(0.62, 0.94, 1.0)
		if medevac_urgent:
			badge_bg = Color(0.76, 0.14, 0.14) if blink_on else Color(0.42, 0.10, 0.10)
			badge_fg = Color(1.0, 0.96, 0.72)
		elif medevac_completed:
			badge_bg = Color(0.09, 0.36, 0.22)
			badge_fg = Color(0.62, 1.0, 0.78)
		draw_rect(Rect2(314.0, 6.0, 188.0, 24.0), badge_bg, true)
		draw_string(font, Vector2(322.0, 22.0), medevac_badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, badge_fg)

		var gx0 := 14.0
		var gy0 := 46.0
		var gw := 330.0
		var gh := 260.0
		draw_rect(Rect2(gx0, gy0, gw, gh), Color(0.016, 0.042, 0.038), true)

		for xi in range(1, 10):
			var lx := gx0 + (gw / 10.0) * float(xi)
			draw_line(Vector2(lx, gy0), Vector2(lx, gy0 + gh), Color(0.08, 0.25, 0.18, 0.45), 1.0)
		for yi in range(1, 8):
			var ly := gy0 + (gh / 8.0) * float(yi)
			draw_line(Vector2(gx0, ly), Vector2(gx0 + gw, ly), Color(0.08, 0.25, 0.18, 0.45), 1.0)

		var base_y := gy0 + 104.0
		var amp_y := 64.0
		var sweep_speed := 96.0
		var sweep_x := fmod(anim_time * sweep_speed, gw)
		var gap_w := 20.0
		var samples := 110
		var step_x := gw / float(samples)
		var prev_pt := Vector2.ZERO
		var has_prev := false

		for si in range(samples + 1):
			var local_x := float(si) * step_x
			var dist_ahead := fposmod(local_x - sweep_x, gw)
			if dist_ahead < gap_w:
				has_prev = false
				continue
			var trace_t := anim_time - (fposmod(sweep_x - local_x, gw) / sweep_speed)
			var val := _sample_pqrst(trace_t * (float(bpm_value) / 60.0))
			var pt := Vector2(gx0 + local_x, base_y - val * amp_y)
			if has_prev:
				var freshness := clampf(1.0 - (fposmod(sweep_x - local_x, gw) / gw) * 0.55, 0.35, 1.0)
				draw_line(prev_pt, pt, Color(0.14, 1.0, 0.44, freshness), 2.5)
			prev_pt = pt
			has_prev = true

		var head_val := _sample_pqrst(anim_time * (float(bpm_value) / 60.0))
		var head_pt := Vector2(gx0 + sweep_x, base_y - head_val * amp_y)
		draw_circle(head_pt, 5.0, Color(0.78, 1.0, 0.86))

		var pleth_y := gy0 + 212.0
		var p_prev := Vector2.ZERO
		var p_has := false
		for si in range(84):
			var lx := float(si) * (gw / 84.0)
			if fposmod(lx - sweep_x, gw) < gap_w:
				p_has = false
				continue
			var tt := anim_time - (fposmod(sweep_x - lx, gw) / sweep_speed)
			var pv := sin(tt * TAU * 1.2) * 0.65 + sin(tt * TAU * 2.4 + 0.8) * 0.28
			var pt := Vector2(gx0 + lx, pleth_y - pv * 22.0)
			if p_has:
				draw_line(p_prev, pt, Color(0.18, 0.88, 1.0, 0.88), 2.0)
			p_prev = pt
			p_has = true

		draw_string(font, Vector2(gx0 + 8.0, gy0 + 20.0), "II  1mV", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.20, 0.96, 0.45))
		draw_string(font, Vector2(gx0 + 8.0, gy0 + 180.0), "PLETH · SpO2", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.24, 0.90, 1.0))

		var rx := 356.0
		draw_rect(Rect2(rx, gy0, 142.0, gh), Color(0.03, 0.08, 0.09), true)
		var beat_pulse := 0.55 + 0.45 * maxf(0.0, head_val)
		draw_circle(Vector2(rx + 22.0, gy0 + 28.0), 7.0 * (0.85 + 0.25 * beat_pulse), Color(1.0, 0.22, 0.22))
		draw_string(font, Vector2(rx + 36.0, gy0 + 34.0), "HR / BPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.55, 0.96, 0.65))
		draw_string(font, Vector2(rx + 16.0, gy0 + 86.0), str(bpm_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.16, 1.0, 0.46))
		draw_string(font, Vector2(rx + 86.0, gy0 + 82.0), "BPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.55, 0.96, 0.66))

		draw_line(Vector2(rx + 8.0, gy0 + 106.0), Vector2(rx + 134.0, gy0 + 106.0), Color(0.16, 0.34, 0.36), 1.2)
		draw_string(font, Vector2(rx + 12.0, gy0 + 130.0), "SpO2", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.45, 0.90, 1.0))
		draw_string(font, Vector2(rx + 12.0, gy0 + 166.0), "99 %", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.24, 0.92, 1.0))

		draw_line(Vector2(rx + 8.0, gy0 + 186.0), Vector2(rx + 134.0, gy0 + 186.0), Color(0.16, 0.34, 0.36), 1.2)
		draw_string(font, Vector2(rx + 12.0, gy0 + 210.0), "NIBP mmHg", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.84, 0.42))
		draw_string(font, Vector2(rx + 12.0, gy0 + 242.0), "118/76", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.86, 0.36))


# ==============================================================================
# INNER CLASS 2: Live Mainland Port HQ-571 & C-295M LED Board (640x320 @ 4 Hz)
# ==============================================================================
class FerryLEDBoardCanvas extends Control:
	var clock_str: String = "06:45"
	var weather_vi: String = "Biển lặng"
	var time_hours: float = 6.75
	var blink_on: bool = true
	var c295_schedule: String = "07:30 / 14:30"
	var c295_stand: String = "STAND-1"
	var c295_status: String = "SẴN SÀNG"
	var c295_phase_short: String = "Đậu Sân Đỗ S1"
	var c295_color_tag: String = "green"
	var c295_medevac: bool = false
	var rwy_status_str: String = "TRỐNG"
	var airspace_mode_str: String = "DÂN SỰ - QS"
	var metar_wind_str: String = "GIÓ 065/09KT"
	var rwy_busy_or_hold: bool = false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.03, 0.05, 0.09), true)
		draw_rect(Rect2(0.0, 0.0, w, 52.0), Color(0.07, 0.18, 0.38), true)
		draw_rect(Rect2(0.0, 52.0, w, 3.0), Color(0.98, 0.78, 0.18), true)

		draw_string(font, Vector2(16.0, 35.0), "CẢNG ĐẤT LIỀN · HQ-571 & C-295M", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.92, 0.35))
		draw_string(font, Vector2(w - 104.0, 36.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(0.32, 1.0, 0.62))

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

		var c295_col := Color(0.26, 1.0, 0.54)
		if c295_color_tag == "red":
			c295_col = Color(1.0, 0.34, 0.28) if blink_on else Color(1.0, 0.78, 0.26)
		elif c295_color_tag == "amber":
			c295_col = Color(1.0, 0.84, 0.24)
		elif c295_color_tag == "cyan":
			c295_col = Color(0.36, 0.94, 1.0)

		draw_string(font, Vector2(22.0, 74.0), "CHUYẾN / TÀU BAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.68, 0.80, 0.94))
		draw_string(font, Vector2(186.0, 74.0), "LỊCH / TỐC ĐỘ", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.68, 0.80, 0.94))
		draw_string(font, Vector2(326.0, 74.0), "TUYẾN / VỊ TRÍ", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.68, 0.80, 0.94))
		draw_string(font, Vector2(456.0, 74.0), "TRẠNG THÁI", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.68, 0.80, 0.94))
		draw_line(Vector2(18.0, 82.0), Vector2(w - 18.0, 82.0), Color(0.22, 0.36, 0.52), 2.0)

		# Row 1: HQ-571 Morning Ferry
		draw_rect(Rect2(16.0, 88.0, w - 32.0, 46.0), Color(0.06, 0.10, 0.16), true)
		draw_string(font, Vector2(24.0, 118.0), "HQ-571A", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.94, 0.62))
		draw_string(font, Vector2(186.0, 118.0), "08:30 - 11:30", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.95, 0.98, 1.0))
		draw_string(font, Vector2(326.0, 118.0), "CAM RANH", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.78, 0.92, 1.0))
		draw_string(font, Vector2(456.0, 118.0), am_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, am_col)

		# Row 2: HQ-571 Afternoon Ferry
		draw_rect(Rect2(16.0, 140.0, w - 32.0, 46.0), Color(0.06, 0.10, 0.16), true)
		draw_string(font, Vector2(24.0, 170.0), "HQ-571B", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.94, 0.62))
		draw_string(font, Vector2(186.0, 170.0), "15:00 - 18:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.95, 0.98, 1.0))
		draw_string(font, Vector2(326.0, 170.0), "ĐẤT LIỀN", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.78, 0.92, 1.0))
		draw_string(font, Vector2(456.0, 170.0), pm_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, pm_col)

		# Row 3: Live C-295M 8901 Airlift & MEDEVAC Flight (synced from AirfieldATCController)
		var row3_bg := Color(0.18, 0.06, 0.08) if c295_medevac else Color(0.05, 0.13, 0.21)
		var row3_accent := Color(1.0, 0.32, 0.26) if c295_medevac else Color(0.32, 0.90, 1.0)
		draw_rect(Rect2(16.0, 192.0, w - 32.0, 46.0), row3_bg, true)
		draw_rect(Rect2(16.0, 192.0, 5.0, 46.0), row3_accent, true)
		draw_string(font, Vector2(28.0, 222.0), "C-295M 8901", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.86, 0.44) if c295_medevac else Color(0.42, 0.94, 1.0))
		draw_string(font, Vector2(186.0, 222.0), c295_schedule, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.98, 1.0))
		draw_string(font, Vector2(326.0, 222.0), c295_stand, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.78, 0.94, 1.0))
		draw_string(font, Vector2(456.0, 222.0), c295_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c295_col)

		# Row 4: Live Airfield Runway 09/27 & METAR Strip (synced from AirfieldATCController)
		draw_rect(Rect2(16.0, 244.0, w - 32.0, 30.0), Color(0.04, 0.09, 0.15), true)
		var rwy_dot_col := Color(1.0, 0.68, 0.20) if rwy_busy_or_hold else Color(0.24, 0.98, 0.52)
		if airspace_mode_str == "HOÃN BÃO":
			rwy_dot_col = Color(1.0, 0.28, 0.24) if blink_on else Color(0.55, 0.14, 0.12)
		draw_circle(Vector2(28.0, 259.0), 4.5, rwy_dot_col)
		var rwy_line := "SÂN BAY 09/27: %s · %s · %s" % [rwy_status_str, airspace_mode_str, metar_wind_str]
		draw_string(font, Vector2(40.0, 264.0), rwy_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.84, 0.95, 1.0))

		# Footer Bar
		draw_rect(Rect2(0.0, h - 40.0, w, 40.0), Color(0.08, 0.14, 0.24), true)
		var dot_col := Color(0.24, 1.0, 0.48) if blink_on else Color(0.12, 0.45, 0.24)
		draw_circle(Vector2(26.0, h - 20.0), 5.5, dot_col)
		draw_string(
			font,
			Vector2(42.0, h - 14.0),
			"Bưu cục Đất Liền · " + weather_vi + " · C-295M: " + c295_phase_short,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			15,
			Color(0.88, 0.95, 1.0)
		)


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR ROOM CONTRACT
# ==============================================================================
func _ready() -> void:
	_resolve_world_service_refs()
	if _built_variant_id.is_empty():
		_build_current_variant()
	_refresh_all_viewports(true)


func _exit_tree() -> void:
	for entry: Dictionary in _dyn_viewports:
		var mat_v: Variant = entry.get("mat", null)
		if mat_v is StandardMaterial3D:
			(mat_v as StandardMaterial3D).albedo_texture = null
	_dyn_viewports.clear()
	_ceiling_fans.clear()
	_steam_puffs.clear()
	_activity_slots.clear()
	_interactables.clear()
	_local_mats.clear()
	_globe_rotor = null
	_room_root = null
	_spawn_point = null
	_game_state = null
	_atc_ref = null
	_c295_ref = null
	_life_events = null
	_last_medevac_stage_prompt = -1


func _resolve_world_service_refs() -> void:
	if _game_state == null or not is_instance_valid(_game_state):
		_game_state = get_node_or_null("/root/GameState")
	if _life_events == null or not is_instance_valid(_life_events):
		_life_events = get_node_or_null("/root/IslandLifeEvents")
	var tree := get_tree()
	if tree == null:
		return
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _c295_ref == null or not is_instance_valid(_c295_ref):
		_c295_ref = tree.get_first_node_in_group("c295_transport")


func _process(delta: float) -> void:
	_anim_time += delta

	for fan: Node3D in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += delta * 4.2

	if _globe_rotor != null and is_instance_valid(_globe_rotor):
		_globe_rotor.rotation.y += delta * 0.78

	# Lightweight rising coffee/tea steam puffs in town_cafe (zero particles, zero allocations!)
	for si in range(_steam_puffs.size()):
		var puff: Dictionary = _steam_puffs[si]
		var node := puff["node"] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var phase: float = fposmod(_anim_time * float(puff["speed"]) + float(puff["phase"]), 1.0)
		var base_p: Vector3 = puff["base_pos"]
		var drift_x: float = sin(_anim_time * 2.2 + float(puff["phase"]) * TAU) * 0.018 * phase
		var drift_z: float = cos(_anim_time * 1.9 + float(puff["phase"]) * TAU) * 0.014 * phase
		node.position = Vector3(base_p.x + drift_x, base_p.y + phase * 0.22, base_p.z + drift_z)
		var sc: float = sin(phase * PI) * 1.15
		node.scale = Vector3(maxf(sc, 0.05), maxf(sc * 1.25, 0.05), maxf(sc, 0.05))

	# Throttled live SubViewport redraws (~12 Hz ECG, ~4 Hz HQ-571 & C-295M LED)
	for entry: Dictionary in _dyn_viewports:
		var vp: SubViewport = entry["vp"]
		var canvas: Control = entry["canvas"]
		if not is_instance_valid(vp) or not is_instance_valid(canvas):
			continue
		var init_left: int = int(entry["init_left"])
		var interval: float = float(entry["interval"])
		if init_left > 0:
			entry["init_left"] = init_left - 1
			_sync_viewport_entry(entry)
			canvas.queue_redraw()
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		elif interval > 0.0:
			var acc: float = float(entry["accum"]) + delta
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
		"medevac_air_transfer", "confirm_medevac_transfer":
			return _handle_medevac_air_transfer()
		"inspect_class":
			result["toast"] = "Thăm lớp học Trường Tiểu Học Trường Sa: Các em nhỏ đồng thanh chào Thủ Trưởng và đọc bài 'Em yêu biển đảo quê hương'!"
		"play_guitar":
			result["action"] = "start_guitar_minigame"
			result["stage_world_pos"] = to_global(Vector3(0.0, 0.45, -3.55))
			result["stage_yaw"] = PI
			result["room_root"] = self
		"read_archive":
			result["toast"] = "Đọc Hồ sơ Truyền thống Trường Sa: Lịch sử bảo vệ chủ quyền Hoàng Sa – Trường Sa và những tấm gương anh hùng Hải quân Nhân dân Việt Nam."
		"check_ferry":
			result["toast"] = _build_ferry_status_toast()
		"drink_cafe":
			result["toast"] = "Thưởng thức ly cà phê phin đá đậm đà tại Quán Nước Quân Dân, trò chuyện thân mật cùng cán bộ & bà con thị trấn (+30 Thể lực)."
			result["stamina_delta"] = 30.0
			result["buff_name"] = "Tỉnh táo sảng khoái"
		"inspect_seafood":
			result["toast"] = "Sản lượng Âu tàu hôm nay đạt 920 kg hải sản tươi sống; đã cấp đầy đủ đá lạnh và nước ngọt miễn phí cho các tàu cá KH-901, BD-942, QNg-918!"
		_:
			result["toast"] = "Đã kiểm tra khu vực %s." % _building_name

	return result


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func _handle_medevac_air_transfer() -> Dictionary:
	_resolve_world_service_refs()
	var result: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}

	var toast_msg := ""
	var dispatched_via_signal := false
	if _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("confirm_medevac_transfer"):
		dispatched_via_signal = not _life_events.get_signal_connection_list("medevac_dispatch_requested").is_empty()
		var ev_res_v: Variant = _life_events.call("confirm_medevac_transfer", "medical_clinic")
		if ev_res_v is Dictionary:
			var ev_res := ev_res_v as Dictionary
			toast_msg = str(ev_res.get("toast", ""))
			result["medevac_confirmed"] = bool(ev_res.get("ok", true))
			result["medevac_completed"] = bool(ev_res.get("completed", false))
			result["medevac_stage"] = int(ev_res.get("stage", 2))

	# Fallback direct dispatch to C-295M 8901 if still parked at Stand 1 (e.g. if main_world has not connected medevac_dispatch_requested yet)
	var storm_f := float(_game_state.get("storm_factor")) if _game_state != null else (GameState.storm_factor if GameState != null else 0.0)
	var storm_hold := (
		storm_f > 0.60
		or (
			_atc_ref != null
			and is_instance_valid(_atc_ref)
			and _atc_ref.has_method("get_airspace_mode_short_vi")
			and str(_atc_ref.call("get_airspace_mode_short_vi")) == "HOÃN BÃO"
		)
	)
	var c295_phase := ""
	if _c295_ref != null and is_instance_valid(_c295_ref):
		var c295_phase_id_v: Variant = _c295_ref.get("_phase")
		var c295_parked := (c295_phase_id_v is int and int(c295_phase_id_v) == 0)
		if (not dispatched_via_signal or c295_parked) and not storm_hold:
			if _c295_ref.has_method("dispatch_medevac_flight"):
				_c295_ref.call("dispatch_medevac_flight", false)
			elif _c295_ref.has_method("dispatch_supply_flight"):
				_c295_ref.call("dispatch_supply_flight", true, false)
		if _c295_ref.has_method("get_flight_phase"):
			c295_phase = str(_c295_ref.call("get_flight_phase"))

	if toast_msg.is_empty():
		toast_msg = "[MEDEVAC] Trạm Y Tế Quân Dân Y đã xác nhận lệnh chuyển tuyến cấp cứu đường không ra Nhà Ga Hàng Không lên C-295M 8901!"
	if storm_hold:
		toast_msg += " (ĐB 09/27 đang HOÃN BÃO -> kíp bay C-295M trực cất cánh ngay khi tâm bão giảm)"
	elif not c295_phase.is_empty():
		toast_msg += " | C-295M 8901: %s." % c295_phase

	_update_medevac_prompt(true)
	_refresh_all_viewports(true)
	result["toast"] = toast_msg
	return result


func _update_medevac_prompt(force: bool = false) -> void:
	if _building_id != "medical_clinic":
		return
	var stage_code := 0
	var done_once := false
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_method("get_medevac_stage"):
			stage_code = int(_life_events.call("get_medevac_stage"))
		if _life_events.has_method("is_air_medevac_completed"):
			done_once = bool(_life_events.call("is_air_medevac_completed"))
	var key := stage_code * 2 + (1 if done_once else 0)
	if not force and key == _last_medevac_stage_prompt:
		return
	_last_medevac_stage_prompt = key

	var next_prompt := "[E] Xác Nhận Chuyển Tuyến Cấp Cứu Đường Không MEDEVAC -> C-295M"
	if stage_code == 1:
		next_prompt = "[E] KHẨN: Xác Nhận Chuyển Ngư Dân MEDEVAC Ra Nhà Ga -> C-295M 8901"
	elif done_once:
		next_prompt = "[E] Kích Hoạt Diễn Tập / Chuyển Tuyến MEDEVAC (C-295M 8901)"

	for item: Dictionary in _interactables:
		if str(item.get("id", "")) == "medevac_air_transfer":
			item["prompt"] = next_prompt
			break


func _build_ferry_status_toast() -> String:
	_resolve_world_service_refs()
	var h: float = float(_game_state.time_of_day) if _game_state != null else 6.75
	var clock: String = String(_game_state.get_time_string()) if _game_state != null else "06:45"
	var ferry_line := ""
	if (h >= 8.50 and h <= 11.50) or (h >= 15.00 and h <= 18.00):
		ferry_line = "Lịch tàu HQ-571 (%s): Tàu ĐANG CẬP CẢNG ĐẤT LIỀN! Đã chuyển túi thư từ đảo về đất liền thành công." % clock
	elif (h >= 7.833 and h < 8.50) or (h >= 14.333 and h < 15.00):
		ferry_line = "Lịch tàu HQ-571 (%s): Tàu ĐANG TIẾN VÀO CẦU CẢNG! Bưu cục đã đóng gói xong bưu phẩm gửi đất liền." % clock
	elif h < 8.50:
		ferry_line = "Lịch tàu HQ-571 (%s): Chuyến sáng cập cảng lúc 08:30 (chuyến chiều 15:00). Đã gửi thư vào hòm thư Bưu cục Trường Sa!" % clock
	elif h < 15.00:
		ferry_line = "Lịch tàu HQ-571 (%s): Chuyến chiều cập cảng lúc 15:00. Đã niêm phong thư gửi về đất liền!" % clock
	else:
		ferry_line = "Lịch tàu HQ-571 (%s): Chuyến kế tiếp cập cảng lúc 08:30 sáng mai. Đã gửi thư tại Bưu cục Trường Sa!" % clock

	var c295_phase := "Đậu Sân Đỗ S1"
	var rwy_str := "TRỐNG"
	if _atc_ref != null and is_instance_valid(_atc_ref):
		if _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
			var cnt := int(_atc_ref.call("get_fleet_count"))
			for i in range(cnt):
				var rec_v: Variant = _atc_ref.call("get_fleet_record_at", i)
				if rec_v is Dictionary and str((rec_v as Dictionary).get("id", "")) == "c295m":
					c295_phase = str((rec_v as Dictionary).get("phase_vi", c295_phase))
					break
		if _atc_ref.has_method("get_runway_status_vi"):
			rwy_str = str(_atc_ref.call("get_runway_status_vi"))
	return "%s | C-295M 8901: %s (ĐB 09/27: %s)" % [ferry_line, c295_phase, rwy_str]


# ==============================================================================
# VARIANT ORCHESTRATION & CLEAN TEARDOWN (ZERO LightmapGI!)
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if VALID_VARIANTS.has(lower):
		return lower
	return DEFAULT_VARIANT


func _clear_previous_room() -> void:
	for entry: Dictionary in _dyn_viewports:
		var mat_v: Variant = entry.get("mat", null)
		if mat_v is StandardMaterial3D:
			(mat_v as StandardMaterial3D).albedo_texture = null
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_steam_puffs.clear()
	_dyn_viewports.clear()
	_local_mats.clear()
	_globe_rotor = null
	_last_medevac_stage_prompt = -1

	if _room_root != null:
		if _room_root.get_parent() == self:
			remove_child(_room_root)
		_room_root.queue_free()
		_room_root = null


func _ensure_spawn_marker() -> void:
	if _spawn_point == null:
		_spawn_point = get_node_or_null("SpawnPoint") as Marker3D
	if _spawn_point == null:
		_spawn_point = Marker3D.new()
		_spawn_point.name = "SpawnPoint"
		add_child(_spawn_point)


func _build_current_variant() -> void:
	_clear_previous_room()
	_ensure_spawn_marker()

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
		_resolve_world_service_refs()
		_update_medevac_prompt(true)
		_refresh_all_viewports(true)


func _sync_viewport_entry(entry: Dictionary) -> void:
	var mode: String = String(entry["mode"])
	var canvas: Control = entry["canvas"]
	if mode == "ecg":
		var ecg := canvas as ECGMonitorCanvas
		if ecg != null:
			_resolve_world_service_refs()
			ecg.anim_time = _anim_time
			ecg.blink_on = int(floor(_anim_time * 2.0)) % 2 == 0
			var m_stage := 0
			var m_done := false
			if _life_events != null and is_instance_valid(_life_events):
				if _life_events.has_method("get_medevac_stage"):
					m_stage = int(_life_events.call("get_medevac_stage"))
				if _life_events.has_method("is_air_medevac_completed"):
					m_done = bool(_life_events.call("is_air_medevac_completed"))
			ecg.medevac_urgent = (m_stage == 1)
			ecg.medevac_completed = (m_stage == 2 or m_done)
			if m_stage == 1:
				ecg.medevac_badge = "MEDEVAC KHẨN -> C-295M"
				ecg.bpm_value = 104 + int(round(sin(_anim_time * 0.9) * 3.0))
			elif m_stage == 2:
				ecg.medevac_badge = "MEDEVAC: C-295M ĐÃ BAY"
				ecg.bpm_value = 72 + int(round(sin(_anim_time * 0.45)))
			else:
				ecg.medevac_badge = "MEDEVAC: SẴN SÀNG"
				ecg.bpm_value = 72 + int(round(sin(_anim_time * 0.45)))
			_update_medevac_prompt(false)
	elif mode == "ferry":
		var led := canvas as FerryLEDBoardCanvas
		if led != null:
			_resolve_world_service_refs()
			led.blink_on = int(floor(_anim_time * 2.0)) % 2 == 0
			if _game_state != null:
				led.time_hours = float(_game_state.time_of_day)
				led.clock_str = String(_game_state.get_time_string())
				led.weather_vi = String(_game_state.get_weather_label_vi())
			_sync_ferry_led_from_atc(led)


func _sync_ferry_led_from_atc(led: FerryLEDBoardCanvas) -> void:
	led.c295_schedule = "07:30 / 14:30"
	led.c295_stand = "STAND-1"
	led.c295_status = "SẴN SÀNG"
	led.c295_phase_short = "Đậu Sân Đỗ S1"
	led.c295_color_tag = "green"
	led.c295_medevac = false
	led.rwy_status_str = "TRỐNG"
	led.airspace_mode_str = "DÂN SỰ - QS"
	led.metar_wind_str = "GIÓ 065/09KT"
	led.rwy_busy_or_hold = false

	if _atc_ref != null and is_instance_valid(_atc_ref):
		if _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
			var fleet_cnt := int(_atc_ref.call("get_fleet_count"))
			for i in range(fleet_cnt):
				var rec_v: Variant = _atc_ref.call("get_fleet_record_at", i)
				if not (rec_v is Dictionary):
					continue
				var rec := rec_v as Dictionary
				if str(rec.get("id", "")) != "c295m":
					continue
				led.c295_stand = str(rec.get("stand_id", "STAND-1"))
				var kts := float(rec.get("knots", 0.0))
				if kts > 4.0:
					led.c295_schedule = "%d KT" % int(round(kts))
				else:
					led.c295_schedule = "07:30 / 14:30"
				var ph_vi := str(rec.get("phase_vi", "Đậu Sân Đỗ S1"))
				led.c295_phase_short = _shorten_c295_phase(ph_vi)
				var st_short := str(rec.get("status_short", "SẴN SÀNG"))
				if st_short == "BỐC DỠ DK1":
					st_short = "BỐC DỠ S1"
				led.c295_status = st_short
				led.c295_color_tag = str(rec.get("color_tag", "green"))
				break

		if _atc_ref.has_method("get_airspace_mode_short_vi"):
			led.airspace_mode_str = str(_atc_ref.call("get_airspace_mode_short_vi"))
		var w_dir := int(_atc_ref.call("get_wind_dir_deg")) if _atc_ref.has_method("get_wind_dir_deg") else 65
		var w_kt := int(_atc_ref.call("get_wind_knots")) if _atc_ref.has_method("get_wind_knots") else 9
		led.metar_wind_str = "GIÓ %03d/%02dKT" % [w_dir, w_kt]
		var rwy_busy := bool(_atc_ref.call("is_runway_busy")) if _atc_ref.has_method("is_runway_busy") else false
		var locked_v: Variant = _atc_ref.get("runway_locked_by")
		var locked_by := str(locked_v) if locked_v != null else ""
		led.rwy_busy_or_hold = rwy_busy or led.airspace_mode_str == "HOÃN BÃO"
		if led.airspace_mode_str == "HOÃN BÃO":
			led.rwy_status_str = "HOÃN BÃO"
			if led.c295_stand == "STAND-1":
				led.c295_status = "HOÃN BÃO"
				led.c295_color_tag = "amber"
		elif rwy_busy and not locked_by.is_empty():
			led.rwy_status_str = "BẬN: " + (locked_by.substr(0, 12) if locked_by.length() > 12 else locked_by)
		else:
			led.rwy_status_str = "TRỐNG"

	if _c295_ref != null and is_instance_valid(_c295_ref):
		if _c295_ref.has_method("is_medevac_mission") and bool(_c295_ref.call("is_medevac_mission")):
			led.c295_medevac = true
			led.c295_status = "MEDEVAC KHẨN" if led.blink_on else "CẤP CỨU BAY"
			led.c295_color_tag = "red"
		elif _atc_ref == null and _c295_ref.has_method("get_flight_phase"):
			var ph_fb := str(_c295_ref.call("get_flight_phase"))
			led.c295_phase_short = _shorten_c295_phase(ph_fb)


func _shorten_c295_phase(raw_phase: String) -> String:
	var p := raw_phase.strip_edges()
	var paren_idx := p.find(" (")
	if paren_idx > 0:
		p = p.substr(0, paren_idx)
	if p.length() > 28:
		p = p.substr(0, 28)
	return p if not p.is_empty() else "Đậu Sân Đỗ S1"


func _refresh_all_viewports(force_now: bool) -> void:
	for entry: Dictionary in _dyn_viewports:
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

	var mc_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.76, 0.87, 0.90),
		Color(0.94, 0.98, 0.99),
		0.62,
		0.26,
		0.05
	)
	if mc_env != null and mc_env.environment != null:
		mc_env.environment.ambient_light_energy = 0.62
		mc_env.environment.ambient_light_color = Color(0.94, 0.98, 0.99)

	# 100% PBR Clinical Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.98, 0.98), Vector3(0.65, 0.65, 0.65), 0.40, 0.28)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.93, 0.96, 0.96), Vector3(0.36, 0.36, 0.36), 0.20, 0.88)
	var m_dado := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.64, 0.84, 0.82), Vector3(0.85, 0.85, 0.85), 0.35, 0.36)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.97, 0.98), Vector3(0.30, 0.30, 0.30), 0.14, 0.94)
	var m_cabinet := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.92, 0.95, 0.96), Vector3(0.55, 0.55, 0.55), 0.16, 0.42)
	var m_oak := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.76, 0.58, 0.40), Vector3(0.55, 0.55, 0.55), 0.42, 0.58)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_dark := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.22, 0.26), Vector3(0.60, 0.60, 0.60), 0.25, 0.44, 0.22)
	var m_sheet := InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.98, 0.99), 0.86)
	var m_blanket := InteriorVisualUtils.make_fabric_mat(Color(0.42, 0.74, 0.88), 0.88)
	var m_curtain := _transparent_mat("mc_curtain_green", Color(0.60, 0.88, 0.74, 0.84), 0.88)
	var m_glass := _transparent_mat("mc_glass", Color(0.80, 0.94, 0.98, 0.24), 0.08)
	var m_saline := _transparent_mat("mc_saline", Color(0.82, 0.95, 1.0, 0.56), 0.12)
	var m_red := _gloss_mat("mc_red", Color(0.84, 0.14, 0.14), 0.42, 0.0)
	var m_blue := _gloss_mat("mc_blue", Color(0.22, 0.56, 0.82), 0.45, 0.0)
	var m_led := InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.99, 1.0), Color(0.92, 0.98, 1.0), 2.1)

	# 1. Sealed Clinical Room Shell + Mint Tile Dado + Medical Cross + Signboard
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_steel)
	_add_box(Vector3(0.0, 0.58, -hd + 0.025), Vector3(w - 0.1, 1.16, 0.05), m_dado, false, false)
	_add_box(Vector3(-hw + 0.025, 0.58, 0.0), Vector3(0.05, 1.16, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.025, 0.58, 0.0), Vector3(0.05, 1.16, d - 0.1), m_dado, false, false)
	# Crisp Red Medical Cross + Clinic Header Sign on North Wall Center
	_add_box(Vector3(0.0, 2.02, -hd + 0.05), Vector3(0.76, 0.24, 0.04), m_red, false, false)
	_add_box(Vector3(0.0, 2.02, -hd + 0.05), Vector3(0.24, 0.76, 0.04), m_red, false, false)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 2.98, -hd + 0.03), 0.0, Vector2(2.60, 0.65),
		"signs/sign_medical_clinic.png", m_steel, 0.06
	)

	# Live Scenic Coastal Windows (West above doctor desk, East above clinical beds)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.08, 1.65), PI * 0.5, 2.05, 1.32,
		Color(0.82, 0.93, 0.90), 0, true, true, true, m_steel
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, -2.75), -PI * 0.5, 1.75, 1.18,
		Color(0.84, 0.94, 0.92), 1, true, false, true, m_steel
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, 1.35), -PI * 0.5, 1.75, 1.18,
		Color(0.84, 0.94, 0.92), 0, true, false, true, m_steel
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North into clinic!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.10))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.65, 2.25, m_cabinet, m_steel)

	# 3. NW Pharmacy Counter & Glass-Front Stocked Medicine Cabinet (MultiMesh Bottles + Boxes!)
	_add_box(Vector3(-4.1, 0.50, -2.15), Vector3(3.6, 1.00, 0.72), m_cabinet, true, true)
	_add_box(Vector3(-4.1, 1.02, -2.15), Vector3(3.7, 0.05, 0.82), m_dado, false, true)
	# First-aid box with red cross + prescription clipboard on dispensing counter
	_add_box(Vector3(-4.45, 1.14, -2.05), Vector3(0.46, 0.18, 0.24), m_cabinet, false, false)
	_add_box(Vector3(-4.45, 1.14, -1.92), Vector3(0.14, 0.04, 0.01), m_red, false, false)
	_add_box(Vector3(-4.45, 1.14, -1.92), Vector3(0.04, 0.14, 0.01), m_red, false, false)
	_add_box(Vector3(-3.35, 1.07, -2.06), Vector3(0.32, 0.02, 0.24), m_oak, false, false)

	# Tall Glass-Front Aluminum/White Pharmacy Cabinet behind counter
	var cab_x := -4.1
	var cab_z := -hd + 0.34
	_add_box(Vector3(cab_x, 0.32, cab_z), Vector3(3.75, 0.64, 0.50), m_cabinet, true, true)
	_add_box(Vector3(cab_x, 1.54, cab_z - 0.22), Vector3(3.75, 1.84, 0.06), m_cabinet, true, true)
	_add_box(Vector3(cab_x - 1.84, 1.54, cab_z), Vector3(0.07, 1.84, 0.50), m_steel, false, true)
	_add_box(Vector3(cab_x + 1.84, 1.54, cab_z), Vector3(0.07, 1.84, 0.50), m_steel, false, true)
	_add_box(Vector3(cab_x, 2.48, cab_z), Vector3(3.80, 0.08, 0.54), m_steel, false, true)
	# 4 internal display shelves + crisp cabinet LED illumination strip + glass sliding front doors
	for sy: float in [0.96, 1.38, 1.80, 2.22]:
		_add_box(Vector3(cab_x, sy - 0.14, cab_z), Vector3(3.64, 0.03, 0.44), m_steel, false, false)
	_add_box(Vector3(cab_x, 2.41, cab_z + 0.08), Vector3(3.48, 0.025, 0.06), m_led, false, false)
	_add_box(Vector3(cab_x, 1.56, cab_z + 0.24), Vector3(3.64, 1.80, 0.02), m_glass, false, false)
	_add_box(Vector3(cab_x, 1.56, cab_z + 0.25), Vector3(0.04, 1.80, 0.03), m_steel, false, false)
	# Organized clinic hand sanitizer & medicine dispensing tray on counter
	_add_cylinder(Vector3(-2.82, 1.13, -2.05), 0.035, 0.042, 0.16, m_saline, false, false)
	_add_box(Vector3(-5.18, 1.07, -2.06), Vector3(0.42, 0.03, 0.28), m_steel, false, false)
	_add_cylinder(Vector3(-5.26, 1.13, -2.06), 0.028, 0.028, 0.09, m_blue, false, false)
	_add_cylinder(Vector3(-5.12, 1.13, -2.04), 0.028, 0.028, 0.09, m_red, false, false)

	# MultiMesh #1: Colorful Medicine Boxes + MultiMesh #2: Cylindrical Medicine Bottles (96 items, 2 draw calls!)
	var box_xforms: Array[Transform3D] = []
	var box_cols := PackedColorArray()
	var bot_xforms: Array[Transform3D] = []
	var bot_cols := PackedColorArray()
	var med_palette: Array[Color] = [
		Color(0.20, 0.58, 0.88), Color(0.90, 0.26, 0.24), Color(0.22, 0.72, 0.46),
		Color(0.96, 0.76, 0.20), Color(0.95, 0.96, 0.98), Color(0.62, 0.36, 0.78),
		Color(0.94, 0.52, 0.22),
	]
	for si in range(4):
		var shelf_y := 0.835 + float(si) * 0.42
		for mi in range(12):
			var mx := cab_x - 1.64 + float(mi) * 0.295
			var col: Color = med_palette[(si * 5 + mi * 3) % med_palette.size()]
			if (si + mi) % 2 == 0:
				var bh := 0.13 + float((mi + si) % 3) * 0.035
				var bw := 0.14 + float(mi % 2) * 0.04
				box_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(bw, bh, 0.14)), Vector3(mx, shelf_y + bh * 0.5, cab_z + 0.02)))
				box_cols.append(col)
			else:
				var th := 0.14 + float(mi % 3) * 0.028
				var br := 0.038 + float(si % 2) * 0.008
				bot_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(br * 2.0, th, br * 2.0)), Vector3(mx, shelf_y + th * 0.5, cab_z + 0.02)))
				bot_cols.append(col)
				# Second row bottle tucked neatly behind
				bot_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(br * 1.9, th * 0.92, br * 1.9)), Vector3(mx + 0.05, shelf_y + th * 0.46, cab_z - 0.10)))
				bot_cols.append(med_palette[(si * 3 + mi + 2) % med_palette.size()])
	_create_colored_box_multimesh("PharmacyMedBoxesMM", box_xforms, box_cols, 0.48)
	_create_colored_cyl_multimesh("PharmacyMedBottlesMM", bot_xforms, bot_cols, 0.24)
	_register_activity_slot("pharmacy", "pharmacy", Vector3(-4.1, 0.0, -3.45), PI)

	# 4. SW Doctor's Consultation Desk ("medical_checkup")
	var doc_pos := Vector3(-4.2, 0.0, 1.65)
	_add_box(doc_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.98, 0.07, 0.94), m_oak, true, true)
	_add_box(doc_pos + Vector3(-0.78, 0.37, 0.0), Vector3(0.34, 0.74, 0.86), m_cabinet, true, true)
	_add_box(doc_pos + Vector3( 0.78, 0.37, 0.0), Vector3(0.34, 0.74, 0.86), m_cabinet, true, true)
	# Medical files, desktop monitor, stainless tray & sculpted stethoscope
	_add_box(doc_pos + Vector3(0.40, 0.80, -0.14), Vector3(0.40, 0.03, 0.28), m_cabinet, false, false)
	_add_box(doc_pos + Vector3(-0.42, 0.94, -0.22), Vector3(0.46, 0.30, 0.04), m_dark, false, true)
	_add_box(doc_pos + Vector3(-0.42, 0.79, -0.22), Vector3(0.10, 0.08, 0.08), m_steel, false, false)
	_add_cylinder(doc_pos + Vector3(0.10, 0.795, 0.20), 0.11, 0.09, 0.035, m_steel, false, false)
	# Stethoscope chestpiece & tubing on desk
	_add_cylinder(doc_pos + Vector3(0.08, 0.818, 0.20), 0.028, 0.028, 0.015, m_steel, false, false)
	_add_box(doc_pos + Vector3(0.18, 0.785, 0.26), Vector3(0.20, 0.012, 0.018), m_dark, false, false)
	_add_box(doc_pos + Vector3(0.28, 0.785, 0.18), Vector3(0.018, 0.012, 0.18), m_dark, false, false)
	_build_chair(doc_pos + Vector3(0.0, 0.0, 0.86), 0.0, m_steel, m_blue)
	_build_stool(doc_pos + Vector3(0.0, 0.0, -0.82), m_steel, m_blue)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-5.75, 0.0, 4.15), 0.95)

	_register_interactable(
		"medical_checkup",
		"[E] Khám Sức Khỏe Quân Dân Y (Hồi 100% Thể lực)",
		doc_pos + Vector3(0.35, 0.95, -0.25),
		2.8
	)
	_register_activity_slot("doctor_desk", "read_book", doc_pos + Vector3(0.0, 0.0, 0.82), 0.0, 0.47)

	# 5. East Ward: 2 Detailed Hospital Beds + 2 Stainless IV Drip Stands + Light-Green Privacy Curtains + Live ECG
	_build_hospital_bed(Vector3(4.65, 0.0, -2.75), m_steel, m_sheet, m_blanket)
	_build_hospital_bed(Vector3(4.65, 0.0,  1.35), m_steel, m_sheet, m_blanket)
	_build_iv_drip_stand(Vector3(5.68, 0.0, -3.55), m_steel, m_saline)
	_build_iv_drip_stand(Vector3(5.68, 0.0,  0.55), m_steel, m_saline)

	# Ceiling-mounted stainless track + pleated light-green hospital privacy curtains (non-colliding!)
	_add_box(Vector3(4.65, 2.86, -0.70), Vector3(3.30, 0.05, 0.05), m_steel, false, false)
	for px: float in [-1.35, -0.90, -0.45, 0.0, 0.45, 0.90, 1.35]:
		_add_cylinder(Vector3(4.65 + px, 1.72, -0.70 + (0.04 if absf(px) > 0.5 else -0.02)), 0.22, 0.24, 2.24, m_curtain, false, false)

	# Rolling Clinical Cart with Live ECG Heartbeat Monitor (512x320 @ 12 Hz) + MEDEVAC Air-Transfer Station
	var ecg_stand := Node3D.new()
	ecg_stand.name = "ECGMonitorStand"
	ecg_stand.position = Vector3(2.80, 0.0, -1.65)
	ecg_stand.rotation.y = -0.68
	_room_root.add_child(ecg_stand)
	_add_box_to(ecg_stand, Vector3(0.0, 0.56, 0.0), Vector3(0.56, 1.12, 0.44), m_cabinet, true, true)
	_add_box_to(ecg_stand, Vector3(0.0, 1.38, 0.0), Vector3(0.78, 0.54, 0.16), m_dark, false, true)
	# Compact MEDEVAC red-cross transfer clipboard & VHF aviation hotline handset on cart shelf (0 extra lights)
	_add_box_to(ecg_stand, Vector3(-0.14, 1.135, 0.16), Vector3(0.24, 0.025, 0.16), m_red, false, false)
	_add_box_to(ecg_stand, Vector3(-0.14, 1.150, 0.16), Vector3(0.10, 0.008, 0.03), m_cabinet, false, false)
	_add_box_to(ecg_stand, Vector3(-0.14, 1.150, 0.16), Vector3(0.03, 0.008, 0.10), m_cabinet, false, false)
	_add_box_to(ecg_stand, Vector3( 0.18, 1.160, 0.15), Vector3(0.10, 0.075, 0.09), m_dark, false, false)
	_add_cylinder_to(ecg_stand, Vector3(0.20, 1.245, 0.14), 0.008, 0.008, 0.14, m_steel, false, false)
	_attach_subviewport_screen(
		ecg_stand,
		"ECGMonitor",
		ECGMonitorCanvas.new(),
		Vector2i(512, 320),
		Vector2(0.70, 0.46),
		Vector3(0.0, 1.38, 0.09),
		0.0,
		0.083,
		"ecg"
	)
	_register_interactable(
		"medevac_air_transfer",
		"[E] Xác Nhận Chuyển Tuyến Cấp Cứu Đường Không MEDEVAC -> C-295M",
		Vector3(2.80, 1.10, -1.65),
		3.2
	)
	_update_medevac_prompt(true)

	# Patient consultation chair beside Bed 1 (seated patient fish_7 faces Doctor cleanly, zero air-sitting!)
	_build_chair(Vector3(3.18, 0.0, -2.75), PI * 0.5, m_steel, m_blue)
	_register_activity_slot("bed_1", "sit_chair", Vector3(3.18, 0.0, -2.75), PI * 0.5, 0.47)
	# Bed 2 mattress top at Y=0.60, head resting cleanly on East pillow (+X via rot_y = +PI*0.5)!
	_register_activity_slot("bed_2", "bed_rest", Vector3(4.55, 0.60,  1.35), PI * 0.5)
	# Additional standing clinical rounds slots + Wall Duty-Roster Board + extra potted greenery!
	_register_activity_slot("cabinet_check", "pharmacy", Vector3(-2.65, 0.0, -3.45), 0.0, 0.0)
	_register_activity_slot("ward_check", "examine_med", Vector3(2.35, 0.0, -0.45), -PI * 0.5, 0.0)
	_build_duty_roster_board(Vector3(3.25, 2.10, -hd + 0.05), 0.0, 1.75, 1.08, m_steel, m_cabinet, m_blue, m_red)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(2.45, 0.0, 4.15), 0.88)

	# 6. Clean Clinical LED Ceiling Panels + Bright Unshadowed Daylight Fill Lights (Metal 60 FPS!)
	for lx: float in [-3.2, 3.2]:
		_add_box(Vector3(lx, h - 0.04, -0.85), Vector3(1.15, 0.06, 0.34), m_led, false, false)
	_add_box(Vector3(0.0, h - 0.04, 2.25), Vector3(1.15, 0.06, 0.34), m_led, false, false)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-3.2, h - 0.48, -0.75), Color(0.96, 0.99, 1.0), 1.18, 14.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 3.2, h - 0.48, -0.75), Color(0.96, 0.99, 1.0), 1.18, 14.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.30,  2.40), Color(0.95, 0.98, 1.0), 0.62, 13.0, 1.05)


# ==============================================================================
# VARIANT 2: TRUONG TIEU HOC TRUONG SA ("school", 14m x 10m x 3.8m)
# ==============================================================================
func _build_school() -> void:
	var w := 14.0
	var d := 10.0
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	var sc_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.78, 0.88, 0.95),
		Color(0.98, 0.97, 0.92),
		0.64,
		0.28,
		0.05
	)
	if sc_env != null and sc_env.environment != null:
		sc_env.environment.ambient_light_energy = 0.64
		sc_env.environment.ambient_light_color = Color(0.98, 0.97, 0.92)

	# 100% PBR Cheerful Classroom Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.92, 0.88, 0.78), Vector3(0.58, 0.58, 0.58), 0.48, 0.54)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.97, 0.94, 0.84), Vector3(0.38, 0.38, 0.38), 0.28, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.74, 0.87, 0.94), Vector3(0.42, 0.42, 0.42), 0.22, 0.78)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.97, 0.95), Vector3(0.30, 0.30, 0.30), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.88, 0.70, 0.48), Vector3(0.55, 0.55, 0.55), 0.46, 0.58)
	var m_wood_d := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.54, 0.38), Vector3(0.55, 0.55, 0.55), 0.52, 0.56)
	var m_steel := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.36, 0.42, 0.48), Vector3(0.60, 0.60, 0.60), 0.28, 0.45, 0.35)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_paper := InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.97, 0.98), 0.85)
	var m_red := _gloss_mat("sc_red", Color(0.84, 0.18, 0.18), 0.55, 0.0)
	var m_blue := _gloss_mat("sc_blue", Color(0.16, 0.48, 0.80), 0.42, 0.0)
	var m_green := _gloss_mat("sc_green", Color(0.24, 0.62, 0.28), 0.64, 0.0)
	var m_ink := _gloss_mat("sc_ink", Color(0.10, 0.14, 0.32), 0.22, 0.10)
	var m_yellow := _gloss_mat("sc_yellow", Color(0.94, 0.80, 0.24), 0.56, 0.0)

	# 1. Sealed Classroom Shell + Sky-Blue Dado + Sunlit Scenic Coastal Windows w/ Sunbeams!
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood_d)
	_add_box(Vector3(0.0, 0.52, -hd + 0.022), Vector3(w - 0.1, 1.04, 0.044), m_dado, false, false)
	_add_box(Vector3(-hw + 0.022, 0.52, 0.0), Vector3(0.044, 1.04, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.022, 0.52, 0.0), Vector3(0.044, 1.04, d - 0.1), m_dado, false, false)
	for wz: float in [-2.05, 0.45, 2.85]:
		InteriorVisualUtils.add_scenic_window(
			_room_root, Vector3(-hw + 0.02, 2.02, wz), PI * 0.5, 1.72, 1.34,
			Color(0.84, 0.92, 0.96), 1, true, true, true, m_wood_d
		)
		InteriorVisualUtils.add_scenic_window(
			_room_root, Vector3(hw - 0.02, 2.02, wz), -PI * 0.5, 1.72, 1.34,
			Color(0.84, 0.92, 0.96), 0, true, true, true, m_wood_d
		)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight down central aisle!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.00))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.55, 2.25, m_wood_d, m_gold)

	# 3. North Front Teaching Wall: Crisp Chalkboard + Portrait of Bac Ho + 5 Dieu Bac Ho + Vietnam Map!
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 1.72, -hd + 0.04), 0.0, Vector2(3.40, 1.70),
		"interiors/civilian/school_chalkboard.png", m_wood_d, 0.06
	)
	# Protruding wooden chalk tray + white/yellow chalk sticks + felt board duster
	_add_box(Vector3(0.0, 0.84, -hd + 0.14), Vector3(3.52, 0.06, 0.16), m_wood, false, true)
	for cx: float in [-0.72, -0.56, 0.48]:
		_add_box(Vector3(cx, 0.885, -hd + 0.15), Vector3(0.085, 0.018, 0.018), m_paper, false, false)
	_add_box(Vector3(0.64, 0.885, -hd + 0.15), Vector3(0.08, 0.018, 0.018), m_yellow, false, false)
	_add_box(Vector3(-1.12, 0.895, -hd + 0.15), Vector3(0.18, 0.048, 0.065), m_wood_d, false, false)

	# Portrait of Ho Chi Minh centered proudly above chalkboard
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 3.16, -hd + 0.04), 0.0, Vector2(0.76, 0.95),
		"interiors/civilian/portrait_bac_ho.png", m_gold, 0.08
	)
	# Left front wall: Iconic "5 Dieu Bac Ho Day" crimson-gold plaque
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(-4.25, 2.02, -hd + 0.04), 0.0, Vector2(1.44, 1.80),
		"interiors/civilian/school_5_dieu_bac_ho.png", m_gold, 0.07
	)
	# Right front wall: Colorful Vietnam Map (Ha Noi, TP.HCM, Hoang Sa & Truong Sa)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(4.25, 2.02, -hd + 0.04), 0.0, Vector2(1.36, 2.04),
		"interiors/civilian/school_vietnam_map.png", m_wood_d, 0.06
	)

	# 4. Teacher's Wooden Podium & Desk with Spinning 3D Globe ("inspect_class")
	_add_box(Vector3(0.0, 0.08, -3.72), Vector3(5.80, 0.16, 1.65), m_wood, true, true, "TeacherPodium")
	var tdesk := Vector3(1.95, 0.16, -3.55)
	_add_box(tdesk + Vector3(0.0, 0.39, 0.0), Vector3(1.50, 0.78, 0.72), m_wood_d, true, true)
	_add_box(tdesk + Vector3(0.0, 0.79, 0.0), Vector3(1.58, 0.05, 0.78), m_wood, false, true)
	_add_box(tdesk + Vector3(-0.38, 0.84, 0.05), Vector3(0.36, 0.05, 0.25), m_red, false, false)
	_add_box(tdesk + Vector3(-0.38, 0.87, 0.05), Vector3(0.32, 0.02, 0.22), m_paper, false, false)
	_add_cylinder(tdesk + Vector3(-0.02, 0.825, 0.16), 0.008, 0.006, 0.60, m_wood_d, false, false).rotation.z = PI * 0.5
	_build_chair(tdesk + Vector3(0.0, 0.0, -0.68), PI, m_wood_d, m_wood)

	# Spinning 3D Desktop Globe (Qua Dia Cau) on Teacher's Desk!
	var globe_base := tdesk + Vector3(0.46, 0.82, 0.04)
	_add_cylinder(globe_base + Vector3(0.0, 0.025, 0.0), 0.09, 0.11, 0.05, m_wood_d, false, false)
	_add_cylinder(globe_base + Vector3(0.0, 0.12, 0.0), 0.016, 0.016, 0.16, m_gold, false, false)
	# Brass meridian half-frame
	_add_box(globe_base + Vector3(-0.155, 0.30, 0.0), Vector3(0.016, 0.32, 0.016), m_gold, false, false)
	var g_pivot := Node3D.new()
	g_pivot.name = "DesktopGlobeRotor"
	g_pivot.position = globe_base + Vector3(0.0, 0.30, 0.0)
	g_pivot.rotation.z = 0.38  # Authentic 23.5 deg axial tilt
	_room_root.add_child(g_pivot)
	var sm := SphereMesh.new()
	sm.radius = 0.145
	sm.height = 0.29
	sm.radial_segments = 16
	sm.rings = 10
	sm.material = m_blue
	var g_mi := MeshInstance3D.new()
	g_mi.mesh = sm
	g_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	g_pivot.add_child(g_mi)
	for patch_pos: Vector3 in [
		Vector3(0.11, 0.05, 0.04),
		Vector3(-0.11, -0.02, 0.06),
		Vector3(0.02, 0.04, -0.12),
		Vector3(0.06, -0.08, 0.09),
	]:
		_add_box_to(g_pivot, patch_pos, Vector3(0.085, 0.095, 0.065), m_green, false, false)
	_globe_rotor = g_pivot

	_register_interactable("inspect_class", "[E] Thăm lớp học & Trò chuyện cùng các em nhỏ", Vector3(0.95, 1.05, -3.40), 3.0)
	_register_activity_slot("teacher", "teach", Vector3(0.0, 0.16, -3.55), PI)

	# 5. 6 Detailed Wooden Student Desks & Benches (2 columns x 3 rows, 2.2m clear central aisle!)
	var desk_idx := 1
	var row_zs: Array[float] = [-1.55, 0.05, 1.65]
	var col_xs: Array[float] = [-3.40, 3.40]
	var book_mats: Array[Material] = [m_red, m_blue, m_green, m_yellow]
	for rz: float in row_zs:
		for cx: float in col_xs:
			_build_student_desk_pair(
				Vector3(cx, 0.0, rz),
				m_wood, m_wood_d, m_steel, m_paper, m_ink,
				book_mats[desk_idx % book_mats.size()],
				book_mats[(desk_idx + 1) % book_mats.size()]
			)
			_register_activity_slot("desk_%d" % desk_idx, "study_class", Vector3(cx, 0.0, rz + 0.45), 0.0, 0.445)
			desk_idx += 1

	# Potted plants framing back corners + Classroom Duty-Roster & Star Board + teacher aisle stroll slot!
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-6.15, 0.0, 4.10), 0.95)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 6.15, 0.0, 4.10), 0.95)
	_build_duty_roster_board(Vector3(-3.85, 2.02, hd - 0.05), PI, 1.85, 1.10, m_wood_d, m_paper, m_blue, m_red)
	_register_activity_slot("aisle_check", "teach", Vector3(0.0, 0.0, 0.05), PI, 0.0)

	# 6. 2 Spinning 3-Blade Ceiling Fans + Warm-White LED Fixtures + Bright Unshadowed Fill Lights (Metal 60 FPS!)
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(-2.9, h, -0.1), m_wood_d, m_steel))
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3( 2.9, h, -0.1), m_wood_d, m_steel))
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-3.0, h, -2.4), Color(0.99, 0.98, 0.94), 0.30, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 3.0, h, -2.4), Color(0.99, 0.98, 0.94), 0.30, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 0.0, h,  2.4), Color(0.99, 0.98, 0.94), 0.30, 2.1)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-3.1, h - 0.55, -0.75), Color(0.99, 0.98, 0.94), 1.25, 15.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 3.1, h - 0.55, -0.75), Color(0.99, 0.98, 0.94), 1.25, 15.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.30,  2.35), Color(0.97, 0.98, 0.96), 0.62, 14.0, 1.05)


# ==============================================================================
# VARIANT 3: NHA VAN HOA & THU VIEN ("library_hall", 16m x 12m x 4.2m)
# ==============================================================================
func _build_library_hall() -> void:
	var w := 16.0
	var d := 12.0
	var h := 4.2
	var hw := w * 0.5
	var hd := d * 0.5

	var lh_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.72, 0.78, 0.84),
		Color(0.96, 0.94, 0.90),
		0.58,
		0.32,
		0.06
	)
	if lh_env != null and lh_env.environment != null:
		lh_env.environment.ambient_light_energy = 0.58
		lh_env.environment.ambient_light_color = Color(0.96, 0.94, 0.90)

	# 100% PBR Warm Cultural Hall Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.84, 0.66, 0.48), Vector3(0.42, 0.42, 0.42), 0.50, 0.52)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.95, 0.91, 0.83), Vector3(0.36, 0.36, 0.36), 0.28, 0.90)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.95, 0.90), Vector3(0.30, 0.30, 0.30), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.70, 0.52, 0.38), Vector3(0.55, 0.55, 0.55), 0.55, 0.56)
	var m_wood_l := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.84, 0.64, 0.44), Vector3(0.55, 0.55, 0.55), 0.46, 0.58)
	var m_velvet := InteriorVisualUtils.make_fabric_mat(Color(0.64, 0.09, 0.11), 0.92)
	var m_stage_carpet := InteriorVisualUtils.make_fabric_mat(Color(0.58, 0.10, 0.12), 0.94)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_black := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.15, 0.18), Vector3(0.60, 0.60, 0.60), 0.28, 0.50, 0.20)
	var m_spruce := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.92, 0.68, 0.36), Vector3(0.80, 0.80, 0.80), 0.35, 0.36)
	var m_rosewood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.56, 0.36, 0.24), Vector3(0.70, 0.70, 0.70), 0.40, 0.42)
	var m_glass := _transparent_mat("lh_glass", Color(0.76, 0.90, 0.96, 0.26), 0.08)
	var m_navy := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.32, 0.50), Vector3(0.50, 0.50, 0.50), 0.35, 0.52, 0.25)
	var m_white := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.96, 0.95), Vector3(0.50, 0.50, 0.50), 0.18, 0.65)
	var m_lamp := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.95, 0.82), Color(1.0, 0.86, 0.58), 2.5)
	var m_banker_lamp := InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.78, 0.42), Color(0.38, 0.92, 0.54), 1.8)

	# 1. Sealed Hall Shell + Acoustic Timber Ceiling Beams
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood)
	for bz: float in [-3.2, 0.2, 3.4]:
		_add_box(Vector3(0.0, h - 0.11, bz), Vector3(w - 0.2, 0.20, 0.22), m_wood, false, false)

	# Coastal Scenic Windows in reading & showcase bays (clear of bookshelves & stage!)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.25, 4.75), PI * 0.5, 1.65, 1.42,
		Color(0.72, 0.18, 0.18), 0, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.25, -1.65), -PI * 0.5, 1.75, 1.42,
		Color(0.72, 0.18, 0.18), 2, true, true, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight toward Stage!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.10))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.85, 2.35, m_wood, m_gold)

	# 3. North End: Raised Crimson-Carpeted Cultural Performance Stage (San Khau Dem Van Nghe)
	var stage_h := 0.45
	_add_box(Vector3(0.0, stage_h * 0.5, -4.15), Vector3(11.4, stage_h, 3.30), m_wood, true, true, "CulturalStage")
	_add_box(Vector3(0.0, stage_h + 0.012, -4.15), Vector3(11.15, 0.024, 3.12), m_stage_carpet, false, false)
	_add_box(Vector3(0.0, stage_h - 0.03, -2.49), Vector3(11.42, 0.06, 0.05), m_gold, false, false)
	# 2 wide walkable front steps centered at X = 0
	_add_box(Vector3(0.0, 0.15, -2.18), Vector3(3.2, 0.30, 0.38), m_wood, true, true)
	_add_box(Vector3(0.0, 0.306, -2.18), Vector3(3.0, 0.014, 0.34), m_stage_carpet, false, false)
	_add_box(Vector3(0.0, 0.075, -1.84), Vector3(3.2, 0.15, 0.34), m_wood, true, true)
	_add_box(Vector3(0.0, 0.156, -1.84), Vector3(3.0, 0.014, 0.30), m_stage_carpet, false, false)

	# Pleated Crimson Velvet Backdrop & Side Wing Curtains + Gold Valance + Ceremonial Portrait & Header
	_add_box(Vector3(0.0, stage_h + 1.80, -hd + 0.18), Vector3(11.2, 3.60, 0.14), m_velvet, false, true)
	for px: float in [-5.2, -3.9, -2.6, -1.3, 0.0, 1.3, 2.6, 3.9, 5.2]:
		_add_cylinder(Vector3(px, stage_h + 1.80, -hd + 0.28), 0.16, 0.18, 3.56, m_velvet, false, true)
	# Framed side proscenium velvet wing drapes
	for wx: float in [-5.35, 5.35]:
		for pi in range(3):
			_add_cylinder(Vector3(wx + float(pi - 1) * 0.22, stage_h + 1.75, -2.68), 0.14, 0.16, 3.45, m_velvet, false, true)
	_add_box(Vector3(0.0, stage_h + 3.45, -2.68), Vector3(11.4, 0.48, 0.18), m_velvet, false, false)
	_add_box(Vector3(0.0, stage_h + 3.22, -2.62), Vector3(11.4, 0.08, 0.12), m_gold, false, false)
	# Ceremonial Bac Ho Portrait & Cultural Hall Banner positioned +0.14m forward of velvet pleats (ZERO clipping!)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, stage_h + 1.85, -hd + 0.52), 0.0, Vector2(0.92, 1.15),
		"interiors/civilian/portrait_bac_ho.png", m_gold, 0.12
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, stage_h + 2.86, -hd + 0.52), 0.0, Vector2(3.00, 0.75),
		"signs/sign_cultural_hall.png", m_gold, 0.08
	)

	# Warm Stage Footlights & Twin Black PA Concert Speakers
	for fx: float in [-4.0, -2.4, -0.8, 0.8, 2.4, 4.0]:
		_add_box(Vector3(fx, stage_h + 0.04, -2.58), Vector3(0.24, 0.07, 0.10), m_lamp, false, false)
	for sx: float in [-4.75, 4.75]:
		_add_box(Vector3(sx, stage_h + 0.58, -3.15), Vector3(0.60, 1.16, 0.50), m_black, true, true)
		_add_cylinder(Vector3(sx, stage_h + 0.40, -2.89), 0.20, 0.20, 0.03, m_steel, false, false).rotation.x = PI * 0.5
		_add_cylinder(Vector3(sx, stage_h + 0.86, -2.89), 0.14, 0.14, 0.03, m_steel, false, false).rotation.x = PI * 0.5

	# Standing Vocal Microphone on Tripod Stand (stage_singer)
	var mic_pos := Vector3(0.75, stage_h, -3.55)
	for li in range(3):
		var a := float(li) * (TAU / 3.0)
		var leg := _add_cylinder(mic_pos + Vector3(cos(a) * 0.14, 0.09, sin(a) * 0.14), 0.012, 0.014, 0.30, m_black, false, false)
		leg.rotation = Vector3(sin(a) * 0.78, 0.0, -cos(a) * 0.78)
	_add_cylinder(mic_pos + Vector3(0.0, 0.80, 0.0), 0.016, 0.020, 1.48, m_steel, false, true)
	var mic_boom := _add_cylinder(mic_pos + Vector3(0.0, 1.54, 0.14), 0.011, 0.011, 0.44, m_steel, false, false)
	mic_boom.rotation.x = 1.15
	_add_cylinder(mic_pos + Vector3(0.0, 1.62, 0.30), 0.038, 0.028, 0.095, m_black, false, false)
	_add_sphere(mic_pos + Vector3(0.0, 1.665, 0.32), 0.036, m_steel)

	# Detailed Sculpted Acoustic Wooden Guitar on A-Frame Stand + Musician Stool ("play_guitar")
	var gtr_pos := Vector3(-1.35, stage_h, -3.65)
	_build_acoustic_guitar(gtr_pos, m_spruce, m_rosewood, m_black, m_steel, m_gold)
	_build_stool(Vector3(-1.85, stage_h, -4.05), m_wood, m_wood_l)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.35, 0.0, -2.05), 0.92)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 2.35, 0.0, -2.05), 0.92)

	_register_interactable("play_guitar", "[E] Biểu Diễn Guitar Đêm Văn Nghệ", gtr_pos + Vector3(0.0, 0.65, 0.15), 2.9)
	_register_activity_slot("stage_guitar", "play_guitar", Vector3(-1.35, stage_h, -4.15), PI)
	_register_activity_slot("stage_singer", "sing", Vector3(0.75, stage_h, -4.10), PI)

	# 4. Audience Seating Rows (wide 2.6m central aisle from SpawnPoint to stage!)
	for row_z: float in [-0.55, 1.25]:
		for side: float in [-1.0, 1.0]:
			for ci in range(3):
				var cx := side * (1.75 + float(ci) * 0.92)
				_build_chair(Vector3(cx, 0.0, row_z), 0.0, m_wood, m_velvet)
	_register_activity_slot("audience_1", "sit_chair", Vector3(-2.67, 0.0, -0.55), 0.0, 0.47)
	_register_activity_slot("audience_2", "sit_chair", Vector3( 2.67, 0.0, -0.55), 0.0, 0.47)
	_register_activity_slot("audience_3", "sit_chair", Vector3(-2.67, 0.0,  1.25), 0.0, 0.47)
	_register_activity_slot("audience_4", "sit_chair", Vector3( 2.67, 0.0,  1.25), 0.0, 0.47)

	# 5. West Wall: Tall Wooden Bookshelves Packed Full of Multi-Colored Books (MultiMesh!) + Reading Table
	var book_xforms: Array[Transform3D] = []
	var book_colors := PackedColorArray()
	var spine_palette: Array[Color] = [
		Color(0.78, 0.18, 0.16), Color(0.16, 0.36, 0.68), Color(0.18, 0.56, 0.32),
		Color(0.88, 0.68, 0.18), Color(0.56, 0.24, 0.52), Color(0.86, 0.44, 0.16),
		Color(0.92, 0.90, 0.82), Color(0.14, 0.54, 0.56), Color(0.42, 0.24, 0.16),
	]
	var shelf_zs: Array[float] = [-1.45, 0.85, 3.15]
	for si in range(shelf_zs.size()):
		var sz: float = shelf_zs[si]
		_add_box(Vector3(-hw + 0.34, 1.28, sz), Vector3(0.56, 2.56, 2.08), m_wood, true, true)
		_add_box(Vector3(-hw + 0.36, 2.59, sz), Vector3(0.62, 0.07, 2.16), m_wood_l, false, true)
		for row_i in range(5):
			var by := 0.34 + float(row_i) * 0.46
			_add_box(Vector3(-hw + 0.38, by - 0.16, sz), Vector3(0.50, 0.036, 1.96), m_wood_l, false, false)
			for bi in range(12):
				var bz := sz - 0.86 + float(bi) * 0.156
				var bh := 0.22 + float((si * 7 + row_i * 3 + bi) % 4) * 0.032
				var bt := 0.08 + float((bi + row_i) % 3) * 0.025
				var tilt := 0.14 if (bi == 11 and (row_i + si) % 2 == 0) else 0.0
				var b_basis := Basis(Vector3.RIGHT, tilt).scaled(Vector3(0.26, bh, bt))
				book_xforms.append(Transform3D(b_basis, Vector3(-hw + 0.48, by - 0.14 + bh * 0.5, bz)))
				book_colors.append(spine_palette[(si * 5 + row_i * 3 + bi) % spine_palette.size()])
	_create_colored_box_multimesh("LibraryBooksMultiMesh", book_xforms, book_colors, 0.62)

	# Reading Table near bookshelves w/ open book & classic banker's reading lamp
	var read_pos := Vector3(-5.85, 0.0, 2.95)
	_add_box(read_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.58, 0.06, 0.94), m_wood_l, true, true)
	for lx: float in [-0.68, 0.68]:
		for lz: float in [-0.38, 0.38]:
			_add_box(read_pos + Vector3(lx, 0.37, lz), Vector3(0.07, 0.74, 0.07), m_wood, false, true)
	_add_box(read_pos + Vector3(-0.22, 0.785, 0.02), Vector3(0.42, 0.03, 0.30), m_white, false, false)
	_add_cylinder(read_pos + Vector3(0.46, 0.79, -0.18), 0.07, 0.08, 0.035, m_gold, false, false)
	_add_cylinder(read_pos + Vector3(0.46, 0.94, -0.18), 0.014, 0.014, 0.28, m_gold, false, false)
	_add_box(read_pos + Vector3(0.42, 1.07, -0.16), Vector3(0.22, 0.09, 0.12), m_banker_lamp, false, false)
	_build_chair(read_pos + Vector3(0.0, 0.0, -0.78), PI, m_wood, m_wood_l)
	_build_chair(read_pos + Vector3(0.0, 0.0,  0.78), 0.0, m_wood, m_wood_l)
	_register_activity_slot("reading_table", "read_book", read_pos + Vector3(0.0, 0.0, -0.78), PI, 0.47)

	# 6. East Wall: Glass Truong Sa Tradition Display Showcase ("read_archive")
	var sc1 := Vector3(hw - 0.65, 0.0, 0.25)
	var sc2 := Vector3(hw - 0.65, 0.0, 2.85)
	for scp: Vector3 in [sc1, sc2]:
		_add_box(scp + Vector3(0.0, 0.44, 0.0), Vector3(0.92, 0.88, 2.06), m_wood, true, true)
		_add_box(scp + Vector3(0.0, 1.48, 0.0), Vector3(0.86, 1.18, 1.98), m_glass, false, false)
		_add_box(scp + Vector3(0.0, 2.10, 0.0), Vector3(0.96, 0.08, 2.10), m_wood, false, true)
		_add_box(scp + Vector3(0.0, 2.04, 0.0), Vector3(0.68, 0.03, 1.72), m_lamp, false, false)
	# Artifacts in Showcase 1: Miniature Truong Sa Sovereignty Marker & Brass Naval Bell
	_add_box(sc1 + Vector3(0.0, 1.24, -0.45), Vector3(0.24, 0.68, 0.24), m_white, false, false)
	_add_box(sc1 + Vector3(0.0, 1.62, -0.45), Vector3(0.14, 0.14, 0.14), m_gold, false, false)
	_add_cylinder(sc1 + Vector3(0.0, 1.12, 0.42), 0.10, 0.18, 0.32, m_gold, false, false)
	# Artifacts in Showcase 2: Miniature Naval Ship Model & Framed Truong Sa Art above
	_add_box(sc2 + Vector3(0.0, 1.04, 0.0), Vector3(0.22, 0.14, 1.20), m_navy, false, false)
	_add_box(sc2 + Vector3(0.0, 1.20, -0.10), Vector3(0.16, 0.22, 0.42), m_white, false, false)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(hw - 0.03, 2.86, 0.25), -PI * 0.5, Vector2(2.00, 1.00),
		"street/poster_truong_sa_1.png", m_gold, 0.06
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(hw - 0.03, 2.86, 2.85), -PI * 0.5, Vector2(2.00, 1.00),
		"street/poster_truong_sa_2.png", m_gold, 0.06
	)

	_register_interactable("read_archive", "[E] Đọc Hồ Sơ Truyền Thống Trường Sa", Vector3(hw - 1.25, 1.15, 1.55), 2.9)
	# Extra standing cultural hall slots + Event Duty Board + reading nook potted greenery
	_register_activity_slot("bookshelf_browse", "examine_med", Vector3(-6.45, 0.0, 0.85), PI * 0.5, 0.0)
	_register_activity_slot("showcase_view", "idle", Vector3(hw - 1.75, 0.0, 1.55), -PI * 0.5, 0.0)
	_build_duty_roster_board(Vector3(4.15, 2.08, hd - 0.05), PI, 1.95, 1.12, m_wood, m_white, m_velvet, m_gold)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-6.75, 0.0, 4.95), 0.92)

	# 7. Spinning Ceiling Fan + Warm Stage Spotlight + Bright Unshadowed Hall Fill Lights!
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, h, 1.25), m_wood, m_gold))
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-4.2, h, 1.4), Color(0.99, 0.98, 0.94), 0.34, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 4.2, h, 1.4), Color(0.99, 0.98, 0.94), 0.34, 2.2)

	# Dramatic warm theatrical stage spotlight casting crisp guitar & microphone focus!
	InteriorVisualUtils.add_shadow_spot_light(
		_room_root,
		Vector3(0.0, h - 0.25, -1.65),
		Vector3(-0.30, stage_h + 0.10, -3.90),
		Color(1.0, 0.94, 0.78),
		2.8,
		12.0,
		58.0,
		2.0
	)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, h - 0.58, 1.35), Color(0.99, 0.97, 0.92), 1.30, 16.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-4.2, 2.35, 1.65), Color(0.97, 0.96, 0.93), 0.68, 14.0, 1.05)


# ==============================================================================
# VARIANT 4: NHA GA CANG KHACH & BUU CUC ("mainland_terminal", 16m x 10m x 4.0m)
# ==============================================================================
func _build_mainland_terminal() -> void:
	var w := 16.0
	var d := 10.0
	var h := 4.0
	var hw := w * 0.5
	var hd := d * 0.5

	var mt_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.76, 0.86, 0.94),
		Color(0.94, 0.97, 1.0),
		0.62,
		0.26,
		0.05
	)
	if mt_env != null and mt_env.environment != null:
		mt_env.environment.ambient_light_energy = 0.62
		mt_env.environment.ambient_light_color = Color(0.94, 0.97, 1.0)

	# 100% PBR Modern Maritime Terminal Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.88, 0.91, 0.93), Vector3(0.52, 0.52, 0.52), 0.44, 0.38)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.94, 0.96, 0.98), Vector3(0.36, 0.36, 0.36), 0.20, 0.86)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.97, 0.98), Vector3(0.30, 0.30, 0.30), 0.14, 0.92)
	var m_navy := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.16, 0.34, 0.56), Vector3(0.48, 0.48, 0.48), 0.30, 0.48, 0.20)
	var m_post_yel := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.96, 0.76, 0.14), Vector3(0.55, 0.55, 0.55), 0.20, 0.46)
	var m_white := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.97, 0.98), Vector3(0.50, 0.50, 0.50), 0.16, 0.52)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_parcel := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.76, 0.58, 0.38), Vector3(0.80, 0.80, 0.80), 0.45, 0.86)
	var m_tape := _gloss_mat("mt_tape", Color(0.94, 0.86, 0.62), 0.45, 0.0)
	var m_red := _gloss_mat("mt_red", Color(0.80, 0.18, 0.18), 0.48, 0.0)
	var m_dark := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.17, 0.22), Vector3(0.60, 0.60, 0.60), 0.26, 0.42, 0.22)
	var m_glass := _transparent_mat("mt_glass", Color(0.80, 0.94, 0.98, 0.24), 0.08)
	var m_bench_pad := InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.32, 0.54), 0.82)
	var m_led := InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.98, 1.0), Color(0.94, 0.98, 1.0), 2.1)

	# 1. Sealed Terminal Shell + Maritime Walkway Runner + Overhead Steel Beams
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_navy)
	_add_box(Vector3(0.0, 0.010, 0.2), Vector3(2.8, 0.020, d - 1.2), m_navy, false, false)
	for bz: float in [-2.4, 0.6, 3.2]:
		_add_box(Vector3(0.0, h - 0.12, bz), Vector3(w - 0.2, 0.20, 0.18), m_steel, false, false)

	# Big Panoramic Harbor-View Sea Windows (view_variant = 2, harbor horizon!)
	for wz: float in [-1.05, 2.05]:
		InteriorVisualUtils.add_scenic_window(
			_room_root, Vector3(-hw + 0.02, 2.08, wz), PI * 0.5, 2.55, 1.62,
			Color(0.85, 0.92, 0.98), 2, true, false, true, m_navy
		)
		InteriorVisualUtils.add_scenic_window(
			_room_root, Vector3(hw - 0.02, 2.08, wz), -PI * 0.5, 2.55, 1.62,
			Color(0.85, 0.92, 0.98), 2, true, false, true, m_navy
		)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight toward Mainland Port LED Board!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.05))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 2.10, 2.40, m_navy, m_steel)

	# 3. Live Digital HQ-571 & C-295M LED Board (North Center Wall, 640x320 @ 4 Hz synced to GameState & AirfieldATCController!)
	_add_box(Vector3(0.0, 2.82, -hd + 0.08), Vector3(4.20, 1.62, 0.14), m_dark, false, true)
	_attach_subviewport_screen(
		_room_root,
		"MainlandPortLEDBoard",
		FerryLEDBoardCanvas.new(),
		Vector2i(640, 320),
		Vector2(4.02, 1.44),
		Vector3(0.0, 2.82, -hd + 0.165),
		0.0,
		0.25,
		"ferry"
	)

	# 4. NW Ferry Ticket Counter with Glass Service Partition ("check_ferry")
	_add_box(Vector3(-4.0, 0.52, -3.25), Vector3(5.6, 1.04, 0.80), m_navy, true, true)
	_add_box(Vector3(-4.0, 1.06, -3.25), Vector3(5.8, 0.06, 0.92), m_white, false, true)
	# Tempered glass customer service partition with stainless posts & service pass-through
	_add_box(Vector3(-4.0, 1.56, -2.92), Vector3(5.4, 0.86, 0.025), m_glass, false, false)
	for post_x: float in [-6.7, -4.0, -1.3]:
		_add_cylinder(Vector3(post_x, 1.54, -2.92), 0.025, 0.025, 0.92, m_steel, false, false)
	_add_box(Vector3(-4.0, 2.00, -2.92), Vector3(5.6, 0.05, 0.06), m_steel, false, false)
	# Ticket computer monitor & brochure stand behind glass
	_add_box(Vector3(-4.65, 1.32, -3.32), Vector3(0.50, 0.34, 0.05), m_dark, false, false)
	_add_box(Vector3(-3.15, 1.16, -3.28), Vector3(0.44, 0.14, 0.28), m_post_yel, false, false)
	_build_chair(Vector3(-4.0, 0.0, -4.15), PI, m_steel, m_bench_pad)

	_register_interactable("check_ferry", "[E] Xem Lịch Tàu HQ-571 · Chuyến Bay C-295M & Gửi Thư", Vector3(-2.6, 1.10, -2.80), 3.0)
	_register_activity_slot("ticket_desk", "type_console", Vector3(-4.0, 0.0, -4.11), PI, 0.47)

	# 5. NE Truong Sa Post Office Counter w/ Glass Partition, Parcel Scales & Stacked Mainland Boxes!
	_add_box(Vector3(4.2, 0.52, -3.25), Vector3(5.4, 1.04, 0.80), m_post_yel, true, true)
	_add_box(Vector3(4.2, 1.06, -3.25), Vector3(5.6, 0.06, 0.92), m_navy, false, true)
	_add_box(Vector3(4.2, 1.56, -2.92), Vector3(5.2, 0.86, 0.025), m_glass, false, false)
	for post_x: float in [1.6, 4.2, 6.8]:
		_add_cylinder(Vector3(post_x, 1.54, -2.92), 0.025, 0.025, 0.92, m_steel, false, false)
	_add_box(Vector3(4.2, 2.00, -2.92), Vector3(5.4, 0.05, 0.06), m_steel, false, false)
	# Digital parcel scale on post counter
	_add_box(Vector3(2.55, 1.14, -3.25), Vector3(0.46, 0.10, 0.42), m_steel, false, false)
	_add_box(Vector3(2.55, 1.28, -3.44), Vector3(0.24, 0.18, 0.04), m_dark, false, false)
	# Iconic Golden-Yellow Truong Sa Mailbox in front right
	_add_box(Vector3(6.85, 0.68, -2.55), Vector3(0.56, 1.36, 0.48), m_post_yel, true, true)
	_add_box(Vector3(6.85, 1.38, -2.55), Vector3(0.62, 0.07, 0.54), m_navy, false, false)
	_add_box(Vector3(6.85, 1.12, -2.30), Vector3(0.36, 0.06, 0.04), m_dark, false, false)
	# Postal sorting rack + stacked taped mainland parcels
	_add_box(Vector3(4.4, 0.96, -hd + 0.38), Vector3(4.8, 1.92, 0.55), m_steel, true, true)
	for px: float in [2.6, 3.3, 4.1, 4.9, 5.7, 6.2]:
		_add_box(Vector3(px, 0.42, -hd + 0.46), Vector3(0.52, 0.36, 0.42), m_parcel, false, true)
		_add_box(Vector3(px, 0.42, -hd + 0.68), Vector3(0.22, 0.14, 0.01), m_white, false, false)
		_add_box(Vector3(px, 0.98, -hd + 0.46), Vector3(0.46, 0.30, 0.38), m_parcel, false, false)
		_add_box(Vector3(px, 0.98, -hd + 0.66), Vector3(0.46, 0.04, 0.01), m_tape, false, false)
		_add_box(Vector3(px, 1.50, -hd + 0.46), Vector3(0.40, 0.24, 0.36), m_white, false, false)
	_add_box(Vector3(3.45, 1.24, -3.25), Vector3(0.46, 0.28, 0.38), m_parcel, false, true)
	_add_box(Vector3(3.45, 1.385, -3.25), Vector3(0.46, 0.01, 0.06), m_tape, false, false)
	_register_activity_slot("postal_sort", "postal_sort", Vector3(4.2, 0.0, -4.18), PI)

	# 6. Rows of Stainless Waiting Benches & Chrome Luggage Cart
	_build_waiting_bench(Vector3(-4.4, 0.0, -0.35), m_steel, m_bench_pad)
	_build_waiting_bench(Vector3(-4.4, 0.0,  1.65), m_steel, m_bench_pad)
	_build_waiting_bench(Vector3( 4.3, 0.0,  0.35), m_steel, m_bench_pad)
	_register_activity_slot("wait_1", "sit_chair", Vector3(-4.4, 0.0, -0.35), 0.0, 0.49)
	_register_activity_slot("wait_2", "sit_chair", Vector3(-4.4, 0.0,  1.65), 0.0, 0.49)
	_register_activity_slot("wait_3", "sit_chair", Vector3( 4.3, 0.0,  0.35), 0.0, 0.49)

	# Chrome Luggage Cart stacked with mainland suitcases & parcel box
	var cart := Vector3(6.15, 0.0, 2.75)
	_add_box(cart + Vector3(0.0, 0.16, 0.0), Vector3(1.10, 0.08, 0.72), m_steel, true, true)
	_add_box(cart + Vector3(-0.52, 0.56, 0.0), Vector3(0.06, 0.84, 0.68), m_steel, false, false)
	_add_box(cart + Vector3( 0.52, 0.56, 0.0), Vector3(0.06, 0.84, 0.68), m_steel, false, false)
	_add_box(cart + Vector3(-0.18, 0.42, 0.0), Vector3(0.42, 0.44, 0.58), m_navy, false, true)
	_add_box(cart + Vector3( 0.24, 0.38, 0.02), Vector3(0.36, 0.36, 0.52), m_red, false, true)
	_add_box(cart + Vector3( 0.02, 0.78, 0.0), Vector3(0.46, 0.28, 0.40), m_parcel, false, false)

	# Real Alpha-Cutout Indoor Plants flanking entrance doors + Port Duty-Roster Board + standing slot
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.45, 0.0, hd - 0.75), 1.05)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 2.45, 0.0, hd - 0.75), 1.05)
	_build_duty_roster_board(Vector3(-4.85, 2.55, -hd + 0.05), 0.0, 1.85, 1.05, m_navy, m_white, m_navy, m_post_yel)
	_register_activity_slot("board_check", "idle", Vector3(0.0, 0.0, -1.65), 0.0, 0.0)

	# 7. Spinning Ceiling Fans + LED Fixtures + Bright Unshadowed Fill Lights (Metal 60 FPS!)
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(-3.6, h, 0.6), m_steel, m_navy))
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3( 3.6, h, 0.6), m_steel, m_navy))
	for lx: float in [-4.0, 0.0, 4.0]:
		_add_box(Vector3(lx, h - 0.05, -1.35), Vector3(1.20, 0.06, 0.30), m_led, false, false)
	_add_box(Vector3(0.0, h - 0.05, 2.30), Vector3(1.20, 0.06, 0.30), m_led, false, false)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-3.8, h - 0.52, -0.55), Color(0.96, 0.98, 1.0), 1.25, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 3.8, h - 0.52, -0.55), Color(0.96, 0.98, 1.0), 1.25, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.35,  2.35), Color(0.95, 0.98, 1.0), 0.62, 14.0, 1.05)


# ==============================================================================
# VARIANT 5: QUAN NUOC & TAP HOA QUAN DAN ("town_cafe", 11m x 9m x 3.4m)
# ==============================================================================
func _build_town_cafe() -> void:
	var w := 11.0
	var d := 9.0
	var h := 3.4
	var hw := w * 0.5
	var hd := d * 0.5

	var tc_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.78, 0.87, 0.93),
		Color(0.98, 0.96, 0.90),
		0.62,
		0.30,
		0.06
	)
	if tc_env != null and tc_env.environment != null:
		tc_env.environment.ambient_light_energy = 0.62
		tc_env.environment.ambient_light_color = Color(0.98, 0.96, 0.90)

	# 100% PBR Cozy Vietnamese Island Cafe Materials (Classic Gach Bong Floor!)
	var m_floor := _make_vietnam_tile_hoa_mat(Color(0.98, 0.94, 0.88), 0.625)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.95, 0.91, 0.82), Vector3(0.38, 0.38, 0.38), 0.28, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.66, 0.82, 0.84), Vector3(0.42, 0.42, 0.42), 0.24, 0.78)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.94, 0.88), Vector3(0.32, 0.32, 0.32), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.74, 0.54, 0.38), Vector3(0.55, 0.55, 0.55), 0.52, 0.56)
	var m_wood_l := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.88, 0.68, 0.46), Vector3(0.55, 0.55, 0.55), 0.46, 0.58)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_coffee := _gloss_mat("tc_coffee", Color(0.20, 0.10, 0.05), 0.18, 0.0)
	var m_tea := _gloss_mat("tc_tea", Color(0.84, 0.62, 0.16), 0.18, 0.0)
	var m_glass_cup := _transparent_mat("tc_glass", Color(0.90, 0.96, 0.98, 0.42), 0.10)
	var m_red := _gloss_mat("tc_red", Color(0.84, 0.18, 0.16), 0.48, 0.0)
	var m_white := _gloss_mat("tc_white", Color(0.96, 0.96, 0.95), 0.45, 0.0)
	var m_lantern := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.90, 0.62), Color(1.0, 0.76, 0.32), 2.5)

	# 1. Sealed Cozy Cafe Shell + Coastal Dado + Sunlit Scenic Windows
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood)
	_add_box(Vector3(0.0, 0.50, -hd + 0.022), Vector3(w - 0.1, 1.00, 0.044), m_dado, false, false)
	_add_box(Vector3(-hw + 0.022, 0.50, 0.0), Vector3(0.044, 1.00, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.022, 0.50, 0.0), Vector3(0.044, 1.00, d - 0.1), m_dado, false, false)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 1.96, 0.85), PI * 0.5, 2.20, 1.32,
		Color(0.95, 0.84, 0.62), 1, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 1.96, 0.85), -PI * 0.5, 2.20, 1.32,
		Color(0.95, 0.84, 0.62), 0, true, true, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight to Beverage Counter!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.45, 2.20, m_wood, m_gold)

	# 3. Cozy Wooden Beverage Counter ("drink_cafe", +30 stamina) w/ Vietnamese Coffee Phin Drippers!
	var bar_z := -2.85
	_add_box(Vector3(0.0, 0.50, bar_z), Vector3(5.6, 1.00, 0.78), m_wood, true, true)
	_add_box(Vector3(0.0, 1.02, bar_z), Vector3(5.8, 0.06, 0.92), m_wood_l, false, true)
	# Slatted wood vertical front decor panels on bar
	for sx: float in [-2.2, -1.4, -0.6, 0.2, 1.0, 1.8]:
		_add_box(Vector3(sx, 0.50, bar_z + 0.40), Vector3(0.58, 0.78, 0.025), m_wood_l, false, false)
	# 3 Authentic Vietnamese Aluminum Coffee Phin Drippers atop clear glass cups + lightly rising steam puffs!
	var m_steam := _transparent_mat("tc_steam", Color(0.98, 0.99, 1.0, 0.24), 0.90)
	for px: float in [-1.55, -1.15, -0.75]:
		_add_cylinder(Vector3(px, 1.11, bar_z + 0.06), 0.040, 0.034, 0.11, m_glass_cup, false, false)
		_add_cylinder(Vector3(px, 1.08, bar_z + 0.06), 0.034, 0.032, 0.045, m_coffee, false, false)
		_add_cylinder(Vector3(px, 1.17, bar_z + 0.06), 0.052, 0.052, 0.012, m_steel, false, false)  # Phin saucer
		_add_cylinder(Vector3(px, 1.21, bar_z + 0.06), 0.038, 0.036, 0.068, m_steel, false, false)  # Phin chamber
		_add_cylinder(Vector3(px, 1.25, bar_z + 0.06), 0.042, 0.042, 0.010, m_steel, false, false)  # Phin lid
		_add_steam_puffs(Vector3(px, 1.27, bar_z + 0.06), m_steam, 2)
	# Serving tray on bar counter
	_add_box(Vector3(-0.30, 1.06, bar_z + 0.12), Vector3(0.42, 0.02, 0.28), m_steel, false, false)
	# Iced-tea pitcher, classic red Rang Dong thermos flask, stainless kettle & glass snack jar!
	_add_cylinder(Vector3(0.18, 1.19, bar_z + 0.02), 0.105, 0.105, 0.26, m_tea, false, false)
	_add_cylinder(Vector3(0.18, 1.33, bar_z + 0.02), 0.108, 0.108, 0.02, m_white, false, false)
	_add_cylinder(Vector3(0.75, 1.23, bar_z - 0.08), 0.082, 0.088, 0.34, m_red, false, false)  # Red thermos
	_add_cylinder(Vector3(0.75, 1.42, bar_z - 0.08), 0.055, 0.072, 0.05, m_white, false, false)
	_add_cylinder(Vector3(1.25, 1.16, bar_z - 0.06), 0.078, 0.102, 0.20, m_steel, false, false)  # Kettle
	_add_cylinder(Vector3(1.78, 1.17, bar_z + 0.08), 0.115, 0.115, 0.23, m_glass_cup, false, false)  # Candy/lime jar

	# Crisp Framed Cafe Menu Board ("QUÁN NƯỚC QUÂN DÂN TRƯỜNG SA") above grocery shelves!
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 2.66, -hd + 0.04), 0.0, Vector2(2.60, 1.30),
		"interiors/civilian/cafe_menu_board.png", m_wood, 0.08
	)

	# Stocked Grocery Shelves Bursting with Colorful Snack Boxes, Cans & Bottles (2 MultiMeshes!)
	_add_box(Vector3(0.0, 0.96, -hd + 0.34), Vector3(7.4, 1.92, 0.48), m_wood, true, true)
	var snack_xforms: Array[Transform3D] = []
	var snack_cols := PackedColorArray()
	var drink_xforms: Array[Transform3D] = []
	var drink_cols := PackedColorArray()
	var goods_palette: Array[Color] = [
		Color(0.92, 0.24, 0.18), Color(0.96, 0.78, 0.16), Color(0.20, 0.64, 0.34),
		Color(0.20, 0.48, 0.84), Color(0.94, 0.50, 0.16), Color(0.96, 0.94, 0.88),
		Color(0.72, 0.26, 0.58),
	]
	for ry in range(4):
		var iy := 0.34 + float(ry) * 0.44
		_add_box(Vector3(0.0, iy - 0.12, -hd + 0.38), Vector3(7.2, 0.036, 0.46), m_wood_l, false, false)
		for gi in range(18):
			var gx := -3.35 + float(gi) * 0.39
			var col: Color = goods_palette[(ry * 5 + gi * 3) % goods_palette.size()]
			if ry < 2 or gi % 2 == 0:
				var gh := 0.18 + float((ry * 5 + gi) % 3) * 0.04
				snack_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.24, gh, 0.20)), Vector3(gx, iy - 0.10 + gh * 0.5, -hd + 0.46)))
				snack_cols.append(col)
			else:
				var ch := 0.17 + float(gi % 3) * 0.04
				drink_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.11, ch, 0.11)), Vector3(gx - 0.05, iy - 0.10 + ch * 0.5, -hd + 0.48)))
				drink_cols.append(col)
				drink_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.11, ch, 0.11)), Vector3(gx + 0.07, iy - 0.10 + ch * 0.5, -hd + 0.44)))
				drink_cols.append(goods_palette[(ry * 2 + gi + 3) % goods_palette.size()])
	_create_colored_box_multimesh("CafeGroceryBoxesMM", snack_xforms, snack_cols, 0.56)
	_create_colored_cyl_multimesh("CafeGroceryBottlesMM", drink_xforms, drink_cols, 0.26)

	_register_interactable("drink_cafe", "[E] Uống cà phê đá & Giao lưu quân dân (+30 Thể lực)", Vector3(0.0, 1.08, bar_z + 0.35), 2.8)
	_register_activity_slot("barista", "barista", Vector3(0.0, 0.0, -3.65), PI)

	# 4. 3 Cozy Vietnamese Iced-Tea / Coffee Tables & Wooden Stools (4m clear center aisle!)
	var tables: Array[Dictionary] = [
		{"pos": Vector3(-3.35, 0.0, -0.35), "slot": "table_1", "slot_pos": Vector3(-3.35, 0.0,  0.33), "yaw": 0.0},
		{"pos": Vector3(-3.35, 0.0,  2.05), "slot": "table_2", "slot_pos": Vector3(-3.35, 0.0,  2.73), "yaw": 0.0},
		{"pos": Vector3( 3.30, 0.0,  0.65), "slot": "table_3", "slot_pos": Vector3( 3.30, 0.0,  1.33), "yaw": 0.0},
	]
	for t: Dictionary in tables:
		var tp: Vector3 = t["pos"]
		_add_box(tp + Vector3(0.0, 0.64, 0.0), Vector3(0.90, 0.06, 0.90), m_wood_l, true, true)
		for lx: float in [-0.37, 0.37]:
			for lz: float in [-0.37, 0.37]:
				_add_box(tp + Vector3(lx, 0.32, lz), Vector3(0.06, 0.64, 0.06), m_wood, false, true)
		# Iced coffee & hot steaming porcelain tea/coffee cups + straws + napkin box!
		_add_cylinder(tp + Vector3(-0.18, 0.74, -0.14), 0.040, 0.034, 0.14, m_coffee, false, false)
		_add_cylinder(tp + Vector3(-0.17, 0.83, -0.14), 0.005, 0.005, 0.08, m_white, false, false)
		_add_cylinder(tp + Vector3( 0.18, 0.71,  0.14), 0.044, 0.036, 0.08, m_white, false, false)
		_add_cylinder(tp + Vector3( 0.18, 0.75,  0.14), 0.038, 0.036, 0.012, m_tea, false, false)
		_add_steam_puffs(tp + Vector3(0.18, 0.77, 0.14), m_steam, 2)
		_add_box(tp + Vector3(0.0, 0.71, -0.20), Vector3(0.14, 0.07, 0.10), m_white, false, false)
		# 3 low wooden cafe stools around each table
		_build_stool(tp + Vector3(0.0, 0.0, -0.68), m_wood, m_wood_l)
		_build_stool(tp + Vector3(0.0, 0.0,  0.68), m_wood, m_wood_l)
		_build_stool(tp + Vector3(-0.68 if tp.x < 0.0 else 0.68, 0.0, 0.0), m_wood, m_wood_l)
		_register_activity_slot(String(t["slot"]), "drink_tea", t["slot_pos"], float(t["yaw"]), 0.445)

	# Extra Cafe serving/strolling slots AFTER Wave 1 table_1..3 slots (preserves Sit & Chill binding!)
	_register_activity_slot("serve_table_1", "talk_pair", Vector3(-2.30, 0.0, -0.35), PI * 0.5, 0.0)
	_register_activity_slot("serve_table_3", "talk_pair", Vector3( 2.25, 0.0,  0.65), -PI * 0.5, 0.0)
	_register_activity_slot("counter_chat", "idle", Vector3(0.85, 0.0, -1.75), 0.0, 0.0)

	# Wall Cafe Community Notice & Specials Board + lush tropical potted plants in café corners
	_build_duty_roster_board(Vector3(hw - 0.05, 1.98, -1.65), -PI * 0.5, 1.55, 0.96, m_wood, m_white, m_dado, m_red)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 4.65, 0.0,  3.65), 0.95)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-4.65, 0.0,  3.65), 0.95)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-4.65, 0.0, -3.55), 0.85)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 4.65, 0.0, -3.55), 0.85)

	# 5. Spinning 3-Blade Ceiling Fan + 4 Warm Bamboo/Paper Hanging Lanterns + Bright Warm-White Fill Lights!
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, h, 0.35), m_wood, m_gold))
	for lp: Vector3 in [
		Vector3(-3.35, 2.50, -0.35),
		Vector3(-3.35, 2.50,  2.05),
		Vector3( 3.30, 2.50,  0.65),
		Vector3( 0.00, 2.55, bar_z),
	]:
		_add_cylinder(lp + Vector3(0.0, 0.45, 0.0), 0.010, 0.010, 0.88, m_wood, false, false)
		_add_cylinder(lp + Vector3(0.0, 0.16, 0.0), 0.10, 0.13, 0.04, m_wood, false, false)
		_add_cylinder(lp, 0.16, 0.16, 0.28, m_lantern, false, false)
		_add_cylinder(lp + Vector3(0.0, -0.15, 0.0), 0.12, 0.09, 0.035, m_wood, false, false)
		_add_cylinder(lp + Vector3(0.0, -0.24, 0.0), 0.018, 0.025, 0.12, m_red, false, false)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-1.4, h - 0.50, -0.55), Color(0.99, 0.97, 0.92), 1.25, 14.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 1.9, h - 0.50,  1.05), Color(0.99, 0.97, 0.92), 1.15, 13.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.20, -2.55), Color(0.99, 0.96, 0.88), 0.65, 11.5, 1.05)


# ==============================================================================
# VARIANT 6: TRAM THU MUA HAI SAN AU TAU ("seafood_house", 13m x 9m x 3.8m)
# ==============================================================================
func _build_seafood_house() -> void:
	var w := 13.0
	var d := 9.0
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	var sf_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.74, 0.84, 0.90),
		Color(0.93, 0.97, 0.99),
		0.60,
		0.26,
		0.05
	)
	if sf_env != null and sf_env.environment != null:
		sf_env.environment.ambient_light_energy = 0.60
		sf_env.environment.ambient_light_color = Color(0.93, 0.97, 0.99)

	# 100% PBR Maritime Fish-House Materials (Wet-Sheen Coastal Concrete Floor!)
	var m_floor := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.76, 0.80, 0.82), Vector3(0.45, 0.45, 0.45), 0.55, 0.25)
	var m_drain := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.32, 0.36, 0.38), Vector3(0.80, 0.80, 0.80), 0.45, 0.40, 0.55)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.89, 0.91, 0.93), Vector3(0.36, 0.36, 0.36), 0.26, 0.82)
	var m_dado := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.56, 0.76, 0.86), Vector3(0.80, 0.80, 0.80), 0.36, 0.30)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.84, 0.87, 0.90), Vector3(0.30, 0.30, 0.30), 0.22, 0.88)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_steel_frame := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.30, 0.38, 0.46), Vector3(0.50, 0.50, 0.50), 0.35, 0.45, 0.45)
	var m_crate_blue := _gloss_mat("sf_crate_blue", Color(0.12, 0.44, 0.78), 0.42, 0.0)
	var m_crate_orange := _gloss_mat("sf_crate_orange", Color(0.90, 0.42, 0.14), 0.44, 0.0)
	var m_ice := _gloss_mat("sf_ice", Color(0.88, 0.96, 1.0), 0.16, 0.06)
	var m_tuna := _gloss_mat("sf_tuna", Color(0.38, 0.54, 0.70), 0.20, 0.52)
	var m_rope := InteriorVisualUtils.make_fabric_mat(Color(0.78, 0.66, 0.40), 0.94)
	var m_net := InteriorVisualUtils.make_fabric_mat(Color(0.14, 0.50, 0.36), 0.92)
	var m_buoy := _gloss_mat("sf_buoy", Color(0.96, 0.40, 0.12), 0.36, 0.0)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.76, 0.58, 0.40), Vector3(0.55, 0.55, 0.55), 0.55, 0.74)
	var m_white := _gloss_mat("sf_white", Color(0.96, 0.97, 0.98), 0.36, 0.0)
	var m_red := _gloss_mat("sf_red", Color(0.86, 0.16, 0.14), 0.45, 0.0)
	var m_lamp := InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.99, 1.0), Color(0.94, 0.98, 1.0), 2.3)

	# 1. Sealed Industrial Fish-House Shell + Floor Drain + Overhead Steel Beams + Harbor Windows!
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_dado)
	_add_box(Vector3(0.0, 0.62, -hd + 0.024), Vector3(w - 0.1, 1.24, 0.048), m_dado, false, false)
	_add_box(Vector3(-hw + 0.024, 0.62, 0.0), Vector3(0.048, 1.24, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.024, 0.62, 0.0), Vector3(0.048, 1.24, d - 0.1), m_dado, false, false)
	_add_box(Vector3(0.0, 0.008, -0.45), Vector3(0.32, 0.016, d - 2.2), m_drain, false, false)
	for bz: float in [-2.6, 0.0, 2.6]:
		_add_box(Vector3(0.0, h - 0.18, bz), Vector3(w - 0.2, 0.22, 0.18), m_steel_frame, false, false)

	# Wide Open Harbor-View Windows (view_variant = 2, fishing port horizon!)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, -0.35), PI * 0.5, 3.20, 1.42,
		Color(0.85, 0.92, 0.96), 2, true, false, true, m_steel_frame
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, -0.35), -PI * 0.5, 3.20, 1.42,
		Color(0.85, 0.92, 0.96), 2, true, false, true, m_steel_frame
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight toward Weighing Scale!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.90))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.80, 2.30, m_steel_frame, m_steel)

	# 3. North-Center: Platform Scale & Hanging Dial Weighing Scale ("inspect_seafood")
	var sc_pos := Vector3(-0.35, 0.0, -2.25)
	_add_box(sc_pos + Vector3(0.0, 0.09, 0.0), Vector3(1.26, 0.18, 1.26), m_steel, true, true)
	_add_box(sc_pos + Vector3(0.0, 0.85, -0.58), Vector3(0.14, 1.48, 0.12), m_crate_blue, true, true)
	# Big circular white platform scale dial facing South (+Z)
	_add_cylinder(sc_pos + Vector3(0.0, 1.62, -0.54), 0.29, 0.29, 0.08, m_crate_blue, false, true).rotation.x = PI * 0.5
	_add_cylinder(sc_pos + Vector3(0.0, 1.62, -0.50), 0.25, 0.25, 0.02, m_white, false, false).rotation.x = PI * 0.5
	_add_box(sc_pos + Vector3(0.04, 1.68, -0.48), Vector3(0.028, 0.19, 0.015), m_red, false, false)
	# Overhead Hanging Dial Scale (Can Treo) + stainless chain + tray + hero silvery tuna!
	_add_cylinder(sc_pos + Vector3(0.0, 3.02, 0.08), 0.018, 0.018, 1.40, m_steel, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 2.26, 0.08), 0.18, 0.18, 0.08, m_crate_orange, false, true).rotation.x = PI * 0.5
	_add_cylinder(sc_pos + Vector3(0.0, 2.26, 0.125), 0.14, 0.14, 0.015, m_white, false, false).rotation.x = PI * 0.5
	_add_box(sc_pos + Vector3(0.02, 2.30, 0.135), Vector3(0.018, 0.11, 0.01), m_red, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 1.80, 0.08), 0.012, 0.012, 0.68, m_steel, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 1.42, 0.08), 0.36, 0.28, 0.06, m_steel, false, true)
	# Hero fresh tuna on platform scale
	var hero_tuna := MeshInstance3D.new()
	hero_tuna.mesh = _build_tuna_mesh(m_tuna)
	hero_tuna.position = sc_pos + Vector3(0.0, 0.28, 0.06)
	hero_tuna.scale = Vector3.ONE * 1.38
	hero_tuna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_room_root.add_child(hero_tuna)

	_register_interactable("inspect_seafood", "[E] Kiểm tra sản lượng hải sản & tiếp tế ngư dân", sc_pos + Vector3(0.0, 1.05, 0.25), 2.9)
	_register_activity_slot("weigh_station", "weigh_fish", sc_pos + Vector3(0.0, 0.0, 1.25), 0.0)

	# 4. West Wing: Shiny Stainless Sorting Tables + Blue/Orange Ice Crates Packed w/ MultiMesh Tuna & Squid!
	# Main shiny stainless sorting table along NW wall
	_build_stainless_table(Vector3(-4.25, 0.0, -hd + 0.56), Vector3(2.90, 0.88, 0.78), m_steel)
	# Secondary stainless wash/fillet table SW
	_build_stainless_table(Vector3(-4.35, 0.0, 3.15), Vector3(2.20, 0.86, 0.76), m_steel)

	var crate_positions: Array[Vector3] = [
		Vector3(-4.85, 0.0, -2.55), Vector3(-3.65, 0.0, -2.55),
		Vector3(-4.85, 0.0, -0.45), Vector3(-3.65, 0.0, -0.45),
		Vector3(-4.85, 0.0,  1.65), Vector3(-3.65, 0.0,  1.65),
	]
	var tuna_xforms: Array[Transform3D] = []
	var tuna_cols := PackedColorArray()
	var squid_xforms: Array[Transform3D] = []
	var squid_cols := PackedColorArray()

	for ci in range(crate_positions.size()):
		var cp: Vector3 = crate_positions[ci]
		var c_mat: Material = m_crate_blue if ci % 2 == 0 else m_crate_orange
		_add_box(cp + Vector3(0.0, 0.28, 0.0), Vector3(0.96, 0.56, 0.72), c_mat, true, true)
		_add_box(cp + Vector3(0.0, 0.535, 0.0), Vector3(0.86, 0.08, 0.62), m_ice, false, false)

		# Pack silvery tuna & pink/ivory squid cleanly into each ice crate
		for fi in range(3):
			var fx := -0.22 + float(fi) * 0.21
			var fz := -0.10 + float((ci + fi) % 2) * 0.18
			var fyaw := 0.25 + float(fi) * 0.55 - float(ci) * 0.22
			var fsc := 0.64 + float(fi % 2) * 0.14
			var basis_f := Basis(Vector3.UP, fyaw).scaled(Vector3.ONE * fsc)
			if (ci + fi) % 3 == 2:
				squid_xforms.append(Transform3D(basis_f, cp + Vector3(fx, 0.60, fz)))
				squid_cols.append(Color(0.96, 0.86, 0.84) if fi % 2 == 0 else Color(0.92, 0.78, 0.78))
			else:
				tuna_xforms.append(Transform3D(basis_f, cp + Vector3(fx, 0.605, fz)))
				tuna_cols.append(Color(0.48, 0.66, 0.82) if (ci + fi) % 2 == 0 else Color(0.88, 0.42, 0.34))

	# Also place 2 fresh tuna & 2 fresh squid right on the NW stainless sorting table!
	tuna_xforms.append(Transform3D(Basis(Vector3.UP, 0.18).scaled(Vector3.ONE * 0.92), Vector3(-4.75, 0.94, -hd + 0.56)))
	tuna_cols.append(Color(0.46, 0.64, 0.82))
	tuna_xforms.append(Transform3D(Basis(Vector3.UP, -0.25).scaled(Vector3.ONE * 0.85), Vector3(-3.80, 0.94, -hd + 0.54)))
	tuna_cols.append(Color(0.90, 0.44, 0.34))
	squid_xforms.append(Transform3D(Basis(Vector3.UP, 0.80).scaled(Vector3.ONE * 0.82), Vector3(-3.20, 0.93, -hd + 0.58)))
	squid_cols.append(Color(0.96, 0.88, 0.86))

	_create_custom_multimesh("SeafoodTunaMM", _build_tuna_mesh(null), tuna_xforms, tuna_cols, 0.22, 0.45)
	_create_custom_multimesh("SeafoodSquidMM", _build_squid_mesh(null), squid_xforms, squid_cols, 0.32, 0.08)

	_register_activity_slot("crate_sort", "sort_fish", Vector3(-2.45, 0.0, 0.25), PI * 0.5)

	# 5. NE Wall: Crisp Maritime Seafood Price Board ("seafood_price_board.png") + Clerk Desk
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(3.45, 2.25, -hd + 0.04), 0.0, Vector2(2.80, 1.40),
		"interiors/civilian/seafood_price_board.png", m_steel_frame, 0.06
	)
	_add_box(Vector3(3.45, 0.42, -3.45), Vector3(1.68, 0.84, 0.74), m_wood, true, true)
	_add_box(Vector3(3.25, 0.865, -3.42), Vector3(0.44, 0.035, 0.32), m_white, false, false)
	_add_cylinder(Vector3(3.92, 0.96, -3.44), 0.12, 0.10, 0.22, m_crate_blue, false, false)

	# 6. East/SE Wing: Coiled Fishing Ropes, Hanging Green Nets along Wall, Buoys & Fisherman Bench
	_add_box(Vector3(5.20, 0.08, -1.15), Vector3(1.45, 0.16, 1.85), m_wood, true, true)
	for rz: float in [-1.55, -0.75]:
		for ry: float in [0.24, 0.40, 0.56]:
			_add_cylinder(Vector3(5.20, ry, rz), 0.34, 0.36, 0.14, m_rope, false, true)

	# Green fishing nets draped cleanly along East wall pegs + folded net mound + orange marine buoys!
	for nz: float in [1.95, 2.70, 3.45]:
		_add_cylinder(Vector3(hw - 0.12, 2.30, nz), 0.025, 0.025, 0.22, m_steel, false, false).rotation.z = PI * 0.5
		_add_cylinder(Vector3(hw - 0.16, 1.56, nz), 0.14, 0.26, 1.44, m_net, false, true)
	_add_box(Vector3(5.35, 0.32, 0.85), Vector3(1.15, 0.64, 1.35), m_net, true, true)
	for bp: Vector3 in [Vector3(5.15, 0.74, 0.55), Vector3(5.52, 0.74, 0.95), Vector3(5.10, 0.74, 1.25)]:
		_add_sphere(bp, 0.16, m_buoy, true)

	# Fisherman rest bench & thermos
	_add_box(Vector3(4.15, 0.44, 2.25), Vector3(1.75, 0.08, 0.48), m_wood, true, true)
	_add_box(Vector3(3.45, 0.22, 2.25), Vector3(0.10, 0.44, 0.44), m_steel_frame, false, true)
	_add_box(Vector3(4.85, 0.22, 2.25), Vector3(0.10, 0.44, 0.44), m_steel_frame, false, true)
	_add_cylinder(Vector3(4.72, 0.63, 2.25), 0.065, 0.072, 0.30, m_red, false, false)
	_register_activity_slot("fisherman_chat", "sit_talk", Vector3(4.00, 0.0, 2.25), 0.0, 0.48)
	_register_activity_slot("desk_log", "idle", Vector3(3.45, 0.0, -2.55), 0.0, 0.0)
	_build_duty_roster_board(Vector3(-2.85, 2.25, -hd + 0.05), 0.0, 1.75, 1.02, m_steel_frame, m_white, m_crate_blue, m_crate_orange)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.15, 0.0, hd - 0.72), 0.88)

	# 7. Spinning Ceiling Fan + Industrial Dome Fixtures + Bright Unshadowed Fill Lights (Metal 60 FPS!)
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, h, 0.85), m_steel, m_crate_blue))
	for lx: float in [-3.0, 3.0]:
		InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(lx, h, -0.75), Color(0.97, 0.99, 1.0), 0.34, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(0.0, h, 2.15), Color(0.97, 0.99, 1.0), 0.30, 2.0)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-2.9, h - 0.52, -0.65), Color(0.96, 0.99, 1.0), 1.25, 14.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 2.9, h - 0.52, -0.65), Color(0.96, 0.99, 1.0), 1.25, 14.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.25,  2.20), Color(0.95, 0.98, 1.0), 0.62, 13.0, 1.05)


func _build_duty_roster_board(
	pos: Vector3,
	rot_y: float,
	bw: float,
	bh: float,
	m_frame: Material,
	m_board: Material,
	m_header: Material,
	m_accent: Material
) -> void:
	# Compact wall-mounted duty-roster / schedule board (cast_shadow = OFF, zero draw bloat!)
	var brd := Node3D.new()
	brd.name = "WallDutyRosterBoard"
	brd.position = pos
	brd.rotation.y = rot_y
	_room_root.add_child(brd)
	_add_box_to(brd, Vector3(0.0, 0.0, 0.0), Vector3(bw, bh, 0.04), m_frame, false, false)
	_add_box_to(brd, Vector3(0.0, 0.0, 0.022), Vector3(bw - 0.10, bh - 0.10, 0.015), m_board, false, false)
	_add_box_to(brd, Vector3(0.0, bh * 0.36, 0.032), Vector3(bw - 0.14, bh * 0.16, 0.010), m_header, false, false)
	for ri in range(3):
		var ry := bh * 0.14 - float(ri) * (bh * 0.22)
		_add_box_to(brd, Vector3(0.0, ry, 0.032), Vector3(bw - 0.22, 0.022, 0.008), m_frame, false, false)
	for ci in range(3):
		var cx := -bw * 0.28 + float(ci) * (bw * 0.28)
		_add_box_to(brd, Vector3(cx, -bh * 0.08, 0.034), Vector3(bw * 0.20, bh * 0.16, 0.008), m_accent if ci == 0 else m_header, false, false)


func _add_steam_puffs(base_pos: Vector3, m_steam: Material, count: int = 2) -> void:
	# Lightweight animated rising steam puffs above hot coffee/tea cups (zero GPU particles!)
	for i in range(count):
		var mi := _add_sphere(base_pos + Vector3(0.0, float(i) * 0.08, 0.0), 0.026, m_steam, false)
		mi.name = "SteamPuff_%d" % _steam_puffs.size()
		_steam_puffs.append({
			"node": mi,
			"base_pos": base_pos,
			"phase": float(i) / maxf(float(count), 1.0) + float(_steam_puffs.size() % 5) * 0.17,
			"speed": 0.42 + float(i % 2) * 0.08,
		})


# ==============================================================================
# SPECIALTY SCULPTED PROP BUILDERS & LIVE SUBVIEWPORT FACTORY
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
	mode: String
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
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	qm.material = smat

	var mi := MeshInstance3D.new()
	mi.name = screen_name + "_Quad"
	mi.mesh = qm
	mi.position = local_pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

	_dyn_viewports.append({
		"vp": vp,
		"canvas": canvas,
		"mat": smat,
		"interval": update_interval,
		"accum": 0.0,
		"mode": mode,
		"init_left": 2,
	})


func _build_hospital_bed(pos: Vector3, m_steel: Material, m_sheet: Material, m_blanket: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.34, 0.0), Vector3(2.06, 0.14, 1.04), m_steel, true, true)
	_add_box(pos + Vector3(0.0, 0.50, 0.0), Vector3(1.98, 0.20, 0.96), m_sheet, false, true)
	# Neatly folded medical blanket across lower half + plump pillow
	_add_box(pos + Vector3(-0.28, 0.615, 0.0), Vector3(1.16, 0.045, 0.96), m_blanket, false, false)
	_add_box(pos + Vector3( 0.72, 0.655, 0.0), Vector3(0.38, 0.125, 0.60), m_sheet, false, false)
	# Stainless head/foot frames, protective side rails & legs
	_add_box(pos + Vector3( 0.98, 0.68, 0.0), Vector3(0.055, 0.80, 1.02), m_steel, false, true)
	_add_box(pos + Vector3(-0.98, 0.56, 0.0), Vector3(0.055, 0.56, 1.02), m_steel, false, true)
	for sz: float in [-0.50, 0.50]:
		_add_box(pos + Vector3(0.18, 0.64, sz), Vector3(0.95, 0.035, 0.03), m_steel, false, false)
	for lx: float in [-0.94, 0.94]:
		for lz: float in [-0.46, 0.46]:
			_add_cylinder(pos + Vector3(lx, 0.17, lz), 0.028, 0.028, 0.34, m_steel, false, true)


func _build_iv_drip_stand(pos: Vector3, m_steel: Material, m_saline: Material) -> void:
	# 4-prong wheeled stainless base + upright pole + top cross-hook + clear saline IV bag & tubing!
	_add_box(pos + Vector3(0.0, 0.04, 0.0), Vector3(0.46, 0.035, 0.05), m_steel, false, false)
	_add_box(pos + Vector3(0.0, 0.04, 0.0), Vector3(0.05, 0.035, 0.46), m_steel, false, false)
	_add_cylinder(pos + Vector3(0.0, 1.00, 0.0), 0.016, 0.022, 1.92, m_steel, false, true)
	_add_box(pos + Vector3(0.0, 1.94, 0.0), Vector3(0.32, 0.022, 0.022), m_steel, false, false)
	# Clear saline infusion bag hanging on hook + drip chamber
	_add_box(pos + Vector3(-0.12, 1.76, 0.0), Vector3(0.095, 0.22, 0.045), m_saline, false, false)
	_add_cylinder(pos + Vector3(-0.12, 1.56, 0.0), 0.012, 0.012, 0.14, m_saline, false, false)
	_add_cylinder(pos + Vector3( 0.12, 1.78, 0.0), 0.036, 0.036, 0.16, m_saline, false, false)


func _build_student_desk_pair(
	pos: Vector3,
	m_wood: Material,
	m_wood_d: Material,
	m_steel: Material,
	m_paper: Material,
	m_ink: Material,
	m_book_a: Material,
	m_book_b: Material
) -> void:
	# 2-seat Vietnamese classroom desk (1.72m wide) + cubby + matching slatted bench
	_add_box(pos + Vector3(0.0, 0.68, 0.0), Vector3(1.72, 0.05, 0.50), m_wood, true, true)
	_add_box(pos + Vector3(0.0, 0.54, -0.02), Vector3(1.62, 0.18, 0.42), m_wood_d, false, true)
	for lx: float in [-0.78, 0.78]:
		_add_box(pos + Vector3(lx, 0.34, 0.0), Vector3(0.05, 0.68, 0.44), m_steel, false, true)
	# 2 Open student notebooks, stacked textbooks, inkwell & pen cases on desktop!
	for sx: float in [-0.42, 0.42]:
		_add_box(pos + Vector3(sx, 0.715, 0.03), Vector3(0.32, 0.016, 0.22), m_paper, false, false)
		_add_box(pos + Vector3(sx + 0.24, 0.725, -0.06), Vector3(0.18, 0.034, 0.24), m_book_a if sx < 0.0 else m_book_b, false, false)
		_add_box(pos + Vector3(sx - 0.22, 0.720, -0.14), Vector3(0.16, 0.024, 0.05), m_wood_d, false, false)  # Pen case
		_add_cylinder(pos + Vector3(sx, 0.728, -0.16), 0.022, 0.024, 0.04, m_ink, false, false)  # Inkwell
	# Student backpack hanging on side hook
	_add_box(pos + Vector3(0.90, 0.46, 0.0), Vector3(0.12, 0.32, 0.26), m_book_a, false, true)
	# Matching 2-seat wooden student bench
	_add_box(pos + Vector3(0.0, 0.42, 0.46), Vector3(1.66, 0.05, 0.30), m_wood, true, true)
	_add_box(pos + Vector3(0.0, 0.66, 0.59), Vector3(1.66, 0.16, 0.04), m_wood, false, true)
	for lx: float in [-0.74, 0.74]:
		_add_box(pos + Vector3(lx, 0.21, 0.46), Vector3(0.05, 0.42, 0.26), m_steel, false, true)


func _build_acoustic_guitar(
	pos: Vector3,
	m_spruce: Material,
	m_rosewood: Material,
	m_black: Material,
	m_steel: Material,
	m_gold: Material
) -> void:
	var g := Node3D.new()
	g.name = "AcousticGuitarProp"
	g.position = pos
	g.rotation.y = 0.28
	_room_root.add_child(g)

	# Sleek black A-frame guitar stand
	_add_box_to(g, Vector3(-0.18, 0.24,  0.07), Vector3(0.03, 0.48, 0.03), m_black, false, true)
	_add_box_to(g, Vector3( 0.18, 0.24,  0.07), Vector3(0.03, 0.48, 0.03), m_black, false, true)
	_add_box_to(g, Vector3( 0.00, 0.25, -0.16), Vector3(0.03, 0.52, 0.03), m_black, false, true)
	_add_box_to(g, Vector3( 0.00, 0.10,  0.09), Vector3(0.32, 0.03, 0.10), m_black, false, false)

	var body_root := Node3D.new()
	body_root.position = Vector3(0.0, 0.13, 0.03)
	body_root.rotation.x = -0.18
	g.add_child(body_root)

	# Acoustic figure-8 spruce body + mahogany dark rim binding (lower bout, waist, upper bout)
	var lower_rim := _add_cylinder_to(body_root, Vector3(0.0, 0.21, -0.004), 0.215, 0.215, 0.112, m_rosewood, false, true)
	lower_rim.rotation.x = PI * 0.5
	var lower_top := _add_cylinder_to(body_root, Vector3(0.0, 0.21,  0.006), 0.202, 0.202, 0.104, m_spruce, false, true)
	lower_top.rotation.x = PI * 0.5
	var upper_rim := _add_cylinder_to(body_root, Vector3(0.0, 0.47, -0.004), 0.160, 0.160, 0.108, m_rosewood, false, true)
	upper_rim.rotation.x = PI * 0.5
	var upper_top := _add_cylinder_to(body_root, Vector3(0.0, 0.47,  0.006), 0.148, 0.148, 0.100, m_spruce, false, true)
	upper_top.rotation.x = PI * 0.5

	# Gold inlaid rosette ring + dark acoustic soundhole + rosewood bridge & bone saddle
	_add_cylinder_to(body_root, Vector3(0.0, 0.40, 0.059), 0.068, 0.068, 0.006, m_gold, false, false).rotation.x = PI * 0.5
	_add_cylinder_to(body_root, Vector3(0.0, 0.40, 0.063), 0.056, 0.056, 0.006, m_black, false, false).rotation.x = PI * 0.5
	_add_box_to(body_root, Vector3(0.0, 0.21, 0.063), Vector3(0.15, 0.036, 0.016), m_rosewood, false, false)
	_add_box_to(body_root, Vector3(0.0, 0.215, 0.072), Vector3(0.085, 0.006, 0.008), m_steel, false, false)
	# Teardrop dark pickguard next to soundhole
	_add_box_to(body_root, Vector3(0.095, 0.32, 0.060), Vector3(0.065, 0.11, 0.004), m_rosewood, false, false)

	# Mahogany neck, dark fretboard, metallic fret wires, headstock & 6 brass tuning pegs + 6 taut strings!
	_add_box_to(body_root, Vector3(0.0, 0.80, 0.024), Vector3(0.056, 0.58, 0.032), m_rosewood, false, true)
	_add_box_to(body_root, Vector3(0.0, 0.78, 0.044), Vector3(0.050, 0.62, 0.010), m_black, false, false)
	for fi in range(10):
		var fy := 0.52 + float(fi) * 0.052
		_add_box_to(body_root, Vector3(0.0, fy, 0.051), Vector3(0.048, 0.004, 0.004), m_steel, false, false)
	# Headstock + 6 brass tuning pegs (3 per side)
	_add_box_to(body_root, Vector3(0.0, 1.15, 0.018), Vector3(0.084, 0.15, 0.026), m_rosewood, false, true)
	for sx: float in [-0.052, 0.052]:
		for pi in range(3):
			var py := 1.10 + float(pi) * 0.044
			_add_cylinder_to(body_root, Vector3(sx, py, 0.018), 0.008, 0.008, 0.032, m_gold, false, false).rotation.z = PI * 0.5
	# 6 Fine taut steel guitar strings from bridge to nut
	for si in range(6):
		var sx := -0.020 + float(si) * 0.008
		_add_box_to(body_root, Vector3(sx, 0.65, 0.060), Vector3(0.0022, 0.88, 0.0022), m_steel, false, false)


func _build_waiting_bench(pos: Vector3, m_steel: Material, m_pad: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.42, 0.0), Vector3(2.86, 0.06, 0.52), m_steel, true, true)
	for sx: float in [-0.90, 0.0, 0.90]:
		_add_box(pos + Vector3(sx, 0.465, -0.01), Vector3(0.76, 0.05, 0.44), m_pad, false, true)
		_add_box(pos + Vector3(sx, 0.74, 0.23), Vector3(0.76, 0.38, 0.055), m_pad, false, true)
	for ax: float in [-1.38, -0.45, 0.45, 1.38]:
		_add_box(pos + Vector3(ax, 0.56, 0.0), Vector3(0.05, 0.22, 0.46), m_steel, false, false)
	for lx: float in [-1.26, 0.0, 1.26]:
		_add_box(pos + Vector3(lx, 0.21, 0.0), Vector3(0.08, 0.42, 0.48), m_steel, false, true)


func _build_stainless_table(pos: Vector3, sz: Vector3, m_steel: Material) -> void:
	_add_box(pos + Vector3(0.0, sz.y - 0.035, 0.0), Vector3(sz.x, 0.07, sz.z), m_steel, true, true)
	_add_box(pos + Vector3(0.0, 0.22, 0.0), Vector3(sz.x - 0.14, 0.04, sz.z - 0.14), m_steel, false, false)
	for lx: float in [-sz.x * 0.46, sz.x * 0.46]:
		for lz: float in [-sz.z * 0.42, sz.z * 0.42]:
			_add_cylinder(pos + Vector3(lx, sz.y * 0.48, lz), 0.028, 0.028, sz.y - 0.04, m_steel, false, true)


## Streamlined sculpted 3D Ocean Tuna ArrayMesh for zero-bloat MultiMesh seafood crates!
func _build_tuna_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each Vector3 holds (x_pos, z_half_width, y_half_height)
	var rings: Array[Vector3] = [
		Vector3( 0.34, 0.006, 0.008),
		Vector3( 0.22, 0.052, 0.076),
		Vector3( 0.06, 0.074, 0.106),
		Vector3(-0.12, 0.056, 0.082),
		Vector3(-0.26, 0.020, 0.030),
		Vector3(-0.38, 0.008, 0.115),
	]
	var segs := 8
	for ri in range(rings.size() - 1):
		var r0: Vector3 = rings[ri]
		var r1: Vector3 = rings[ri + 1]
		for si in range(segs):
			var a0 := float(si) * TAU / float(segs)
			var a1 := float((si + 1) % segs) * TAU / float(segs)
			var p00 := Vector3(r0.x, sin(a0) * r0.z, cos(a0) * r0.y)
			var p01 := Vector3(r0.x, sin(a1) * r0.z, cos(a1) * r0.y)
			var p10 := Vector3(r1.x, sin(a0) * r1.z, cos(a0) * r1.y)
			var p11 := Vector3(r1.x, sin(a1) * r1.z, cos(a1) * r1.y)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var mesh := st.commit()
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


## Streamlined sculpted 3D Coastal Squid ArrayMesh for MultiMesh seafood crates!
func _build_squid_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each Vector3 holds (x_pos, z_half_width, y_half_height)
	var rings: Array[Vector3] = [
		Vector3( 0.28, 0.006, 0.006),
		Vector3( 0.18, 0.095, 0.022),  # Lateral squid diamond fins
		Vector3( 0.06, 0.048, 0.044),
		Vector3(-0.12, 0.052, 0.048),  # Mantle body
		Vector3(-0.22, 0.036, 0.034),  # Head collar
		Vector3(-0.36, 0.018, 0.016),  # Tapered tentacle bundle
	]
	var segs := 8
	for ri in range(rings.size() - 1):
		var r0: Vector3 = rings[ri]
		var r1: Vector3 = rings[ri + 1]
		for si in range(segs):
			var a0 := float(si) * TAU / float(segs)
			var a1 := float((si + 1) % segs) * TAU / float(segs)
			var p00 := Vector3(r0.x, sin(a0) * r0.z, cos(a0) * r0.y)
			var p01 := Vector3(r0.x, sin(a1) * r0.z, cos(a1) * r0.y)
			var p10 := Vector3(r1.x, sin(a0) * r1.z, cos(a0) * r1.y)
			var p11 := Vector3(r1.x, sin(a1) * r1.z, cos(a1) * r1.y)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var mesh := st.commit()
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


func _create_colored_box_multimesh(
	node_name: String,
	xforms: Array[Transform3D],
	colors: PackedColorArray,
	rough: float = 0.62
) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_create_custom_multimesh(node_name, bm, xforms, colors, rough, 0.0)


func _create_colored_cyl_multimesh(
	node_name: String,
	xforms: Array[Transform3D],
	colors: PackedColorArray,
	rough: float = 0.28
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.50
	cm.height = 1.0
	cm.radial_segments = 10
	_create_custom_multimesh(node_name, cm, xforms, colors, rough, 0.12)


func _create_custom_multimesh(
	node_name: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	colors: PackedColorArray,
	rough: float = 0.58,
	metal: float = 0.0
) -> void:
	if xforms.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic = metal
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = mat
	elif mesh is ArrayMesh and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mmi)


# ==============================================================================
# SHARED ARCHITECTURAL & FURNITURE PRIMITIVES (Real Soft Shadows!)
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

	# Floor strictly top at Y = 0.0 (floor/ceiling cast_shadow=false, walls cast_shadow=true)
	_add_box(Vector3(0.0, -floor_t * 0.5, 0.0), Vector3(w + 1.0, floor_t, d + 1.0), m_floor, true, false, "Floor")
	_add_box(Vector3(0.0, h + 0.22, 0.0), Vector3(w + 1.0, 0.44, d + 1.0), m_ceil, true, false, "Ceiling")
	_add_box(Vector3(0.0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallNorth")
	_add_box(Vector3(0.0, h * 0.5,  hd + wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallSouth")
	_add_box(Vector3(-hw - wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallWest")
	_add_box(Vector3( hw + wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallEast")

	# Baseboards & crown molding
	_add_box(Vector3(0.0, 0.065, -hd + 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(0.0, 0.065,  hd - 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(-hw + 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)

	_add_box(Vector3(0.0, h - 0.06, -hd + 0.04), Vector3(w, 0.12, 0.08), m_trim, false, false)
	_add_box(Vector3(0.0, h - 0.06,  hd - 0.04), Vector3(w, 0.12, 0.08), m_trim, false, false)
	_add_box(Vector3(-hw + 0.04, h - 0.06, 0.0), Vector3(0.08, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.04, h - 0.06, 0.0), Vector3(0.08, 0.12, d), m_trim, false, false)


func _build_exit_door(pos: Vector3, door_w: float, door_h: float, m_door: Material, m_handle: Material) -> void:
	var m_exit_sign := InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.0)
	var m_mat := InteriorVisualUtils.make_fabric_mat(Color(0.32, 0.34, 0.36), 0.94)

	_add_box(pos + Vector3(0.0, door_h * 0.5, 0.0), Vector3(door_w + 0.18, door_h + 0.10, 0.12), m_door, false, true, "ExitDoorFrame")
	_add_box(pos + Vector3(0.0, door_h * 0.5, -0.04), Vector3(door_w - 0.08, door_h - 0.08, 0.06), m_door, false, false)
	_add_box(pos + Vector3(door_w * 0.30, 1.05, -0.09), Vector3(0.05, 0.20, 0.06), m_handle, false, false)
	_add_box(pos + Vector3(0.0, 0.012, -0.48), Vector3(door_w * 0.82, 0.024, 0.56), m_mat, false, false)
	_add_box(pos + Vector3(0.0, door_h + 0.24, -0.05), Vector3(0.58, 0.18, 0.06), m_exit_sign, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", pos + Vector3(0.0, 1.15, -0.35), 2.5)


func _build_chair(pos: Vector3, yaw: float, m_frame: Material, m_seat: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), m_seat, true, true)
	_add_box_to(n, Vector3(0.0, 0.74, 0.20), Vector3(0.44, 0.56, 0.06), m_frame, false, true)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			_add_box_to(n, Vector3(lx, 0.22, lz), Vector3(0.05, 0.44, 0.05), m_frame, false, true)


func _build_stool(pos: Vector3, m_leg: Material, m_top: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.42, 0.0), 0.19, 0.19, 0.05, m_top, true, true)
	for lx: float in [-0.12, 0.12]:
		for lz: float in [-0.12, 0.12]:
			_add_box(pos + Vector3(lx, 0.20, lz), Vector3(0.04, 0.40, 0.04), m_leg, false, true)


func _register_activity_slot(slot_name: String, activity: String, pos: Vector3, yaw: float, seat_height: float = 0.0) -> void:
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
		"seat_height": seat_height,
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
# LOW-LEVEL PBR MATERIAL & GEOMETRY HELPERS
# ==============================================================================
func _make_vietnam_tile_hoa_mat(tint: Color, tile_uv: float = 0.625) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	var alb := WorldBuilderUtils.load_tex("interiors/civilian/vietnam_tile_hoa.png")
	if alb != null:
		m.albedo_texture = alb
	else:
		m.albedo_texture = WorldBuilderUtils.load_tex("tile_floor_vn_albedo.png")
	var nrm := WorldBuilderUtils.load_tex("tile_floor_vn_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.55
	var rgh := WorldBuilderUtils.load_tex("tile_floor_vn_rough.png")
	if rgh != null:
		m.roughness_texture = rgh
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = 0.60
	else:
		m.roughness = 0.48
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(tile_uv, tile_uv, tile_uv)
	m.uv1_triplanar_sharpness = 4.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _gloss_mat(key: String, col: Color, rough: float = 0.45, metal: float = 0.0) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_local_mats[key] = m
	return m


func _transparent_mat(key: String, col: Color, rough: float = 0.25) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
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
	return InteriorVisualUtils.add_box(_room_root, pos, size, mat, with_collider, cast_shadow, node_name)


func _add_box_to(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	node_name: String = ""
) -> Node3D:
	return InteriorVisualUtils.add_box(parent, pos, size, mat, with_collider, cast_shadow, node_name)


func _add_cylinder(
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	cast_shadow: bool = false
) -> Node3D:
	return InteriorVisualUtils.add_cyl(_room_root, pos, top_r, bot_r, height, mat, with_collider, cast_shadow, 12)


func _add_cylinder_to(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	cast_shadow: bool = false
) -> Node3D:
	return InteriorVisualUtils.add_cyl(parent, pos, top_r, bot_r, height, mat, with_collider, cast_shadow, 12)


func _add_sphere(pos: Vector3, radius: float, mat: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	sm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.position = pos
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	_room_root.add_child(mi)
	return mi
