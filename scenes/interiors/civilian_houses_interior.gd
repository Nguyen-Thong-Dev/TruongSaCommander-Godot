extends Node3D
class_name CivilianHousesInterior

## V2.0 Phase 4 — Walkable Civilian Interiors for "Truong Sa: Chi Huy Truong" (Godot 4.7.2 Metal iOS 60 FPS)
## Supports 7 configurable building variants via configure_variant(building_id):
##   - "guest_house"        : Nha Khach Thu Do (16m x 12m x 3.8m)
##   - "civilian_house_1..6": 6 distinct Vietnamese coastal family homes (11m x 9m x 3.4m)
##
## Features:
##   - ZERO empty LightmapGI nodes; ACES InteriorWorldEnvironment + 2 real soft-shadow OmniLight3D + 1 gentle bounce fill
##   - 100% PBR textured floors (Vietnamese encaustic gach bong / glazed tile), stucco walls, mahogany/oak wood & woven fabrics
##   - Live time-of-day/weather Scenic Coastal Windows + daytime angled sunbeams via InteriorVisualUtils
##   - Rich Vietnamese furnishings: ancestral altar (Duc Luu Quang), carved salon, live VTV1 TV, detailed family meal
##     (ca kho to, canh chua, steaming rice pot, 4 bowls & chopsticks), kids' study desk, spinning ceiling fans & indoor plants.
##
## Shared Interior Room Contract:
##   get_building_id(), get_building_name(), configure_variant(id),
##   get_spawn_transform(), get_activity_slots(), get_interactables(),
##   trigger_room_interact(action_id).

const DEFAULT_VARIANT: String = "guest_house"

const HOUSE_PROFILES: Dictionary = {
	"civilian_house_1": {
		"name": "Nhà Dân Thị Trấn Số 1 (Gia đình Anh Minh)",
		"wall": Color(0.95, 0.91, 0.83),
		"dado": Color(0.84, 0.78, 0.67),
		"floor": Color(0.96, 0.90, 0.84),
		"wood": Color(0.76, 0.58, 0.44),
		"fabric": Color(0.76, 0.22, 0.18),
		"bedspread": Color(0.82, 0.34, 0.28),
		"curtain": Color(0.92, 0.84, 0.72),
		"mirror": 1.0,
		"meal_dish": "cá thu kho tộ, canh chua cá biển, rau muống xào tỏi & cơm trắng dẻo thơm",
		"greeting": "Vợ chồng Anh Minh niềm nở mời Chỉ huy trưởng ngồi vào mâm cơm ấm cúng giữa biển khơi!",
	},
	"civilian_house_2": {
		"name": "Nhà Dân Thị Trấn Số 2 (Gia đình Chị Lan)",
		"wall": Color(0.84, 0.93, 0.87),
		"dado": Color(0.68, 0.82, 0.74),
		"floor": Color(0.94, 0.96, 0.92),
		"wood": Color(0.84, 0.66, 0.48),
		"fabric": Color(0.84, 0.58, 0.18),
		"bedspread": Color(0.28, 0.60, 0.48),
		"curtain": Color(0.86, 0.92, 0.84),
		"mirror": -1.0,
		"meal_dish": "cá hồng hấp gừng, cá kho tộ, dưa giá muối & canh chua cá biển",
		"greeting": "Chị Lan bưng mâm cơm nóng hổi lên bàn, cả nhà rộn ràng hỏi thăm tình hình trực chiến trên đảo!",
	},
	"civilian_house_3": {
		"name": "Nhà Dân Thị Trấn Số 3 (Gia đình Chú Hải)",
		"wall": Color(0.83, 0.90, 0.95),
		"dado": Color(0.66, 0.78, 0.88),
		"floor": Color(0.92, 0.95, 0.97),
		"wood": Color(0.70, 0.55, 0.42),
		"fabric": Color(0.18, 0.38, 0.64),
		"bedspread": Color(0.22, 0.46, 0.70),
		"curtain": Color(0.82, 0.90, 0.95),
		"mirror": 1.0,
		"meal_dish": "mực nang xào hành cần, cá nục kho tiêu, canh chua & rau cải vườn đảo",
		"greeting": "Chú Hải vừa đi biển về, phấn khởi mời Chỉ huy trưởng thưởng thức đặc sản tươi ngon của ngư trường Trường Sa!",
	},
	"civilian_house_4": {
		"name": "Nhà Dân Thị Trấn Số 4 (Gia đình Cô Hoa)",
		"wall": Color(0.95, 0.87, 0.80),
		"dado": Color(0.85, 0.73, 0.64),
		"floor": Color(0.96, 0.91, 0.86),
		"wood": Color(0.80, 0.60, 0.44),
		"fabric": Color(0.76, 0.24, 0.34),
		"bedspread": Color(0.84, 0.46, 0.40),
		"curtain": Color(0.95, 0.86, 0.78),
		"mirror": -1.0,
		"meal_dish": "cá mú nấu ngót, cá kho tộ, đậu phụ rán giòn & rau muống dầm sấu",
		"greeting": "Cô Hoa múc thêm bát canh nóng, gửi lời chúc sức khỏe tới toàn thể cán bộ chiến sĩ trên đảo!",
	},
	"civilian_house_5": {
		"name": "Nhà Dân Thị Trấn Số 5 (Gia đình Anh Tuấn)",
		"wall": Color(0.95, 0.92, 0.80),
		"dado": Color(0.85, 0.80, 0.62),
		"floor": Color(0.96, 0.94, 0.86),
		"wood": Color(0.74, 0.56, 0.42),
		"fabric": Color(0.20, 0.52, 0.36),
		"bedspread": Color(0.78, 0.62, 0.22),
		"curtain": Color(0.94, 0.91, 0.78),
		"mirror": 1.0,
		"meal_dish": "cá bóp kho riềng, canh chua cá biển, trứng rán hành & cơm trắng nóng",
		"greeting": "Gia đình Anh Tuấn vui mừng đón Chỉ huy trưởng ghé thăm, tiếng cười nói ấm áp vang khắp gian nhà!",
	},
	"civilian_house_6": {
		"name": "Nhà Dân Thị Trấn Số 6 (Gia đình Chú Sơn)",
		"wall": Color(0.81, 0.91, 0.90),
		"dado": Color(0.64, 0.79, 0.78),
		"floor": Color(0.92, 0.96, 0.94),
		"wood": Color(0.78, 0.58, 0.44),
		"fabric": Color(0.78, 0.50, 0.16),
		"bedspread": Color(0.22, 0.54, 0.56),
		"curtain": Color(0.84, 0.93, 0.90),
		"mirror": -1.0,
		"meal_dish": "cá chim nướng muối ớt, cá kho tộ, canh cải xanh & cơm nóng thơm lừng",
		"greeting": "Chú Sơn rót chén trà nóng, kể chuyện bám biển giữ ngư trường trong bữa cơm thân mật quân dân!",
	},
}

var _building_id: String = DEFAULT_VARIANT
var _built_variant_id: String = ""
var _building_name: String = "Nhà Khách Thủ Đô"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _game_state: Node = null

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _local_mats: Dictionary = {}

# Animated elements (zero per-frame allocations in _process!)
var _ceiling_fans: Array[Node3D] = []
var _tv_viewport: SubViewport = null
var _tv_canvas: Control = null
var _tv_accum: float = 0.0
var _tv_init_frames: int = 0
var _anim_time: float = 0.0


# ==============================================================================
# INNER CLASS: Crisp Live VTV1 Broadcast 2D Canvas (512x320, Throttled ~10 Hz)
# ==============================================================================
class VTV1ScreenCanvas extends Control:
	var anim_time: float = 0.0
	var clock_str: String = "06:45"
	var weather_label: String = "Biển lặng"
	var weather_temp: String = "29°C · Gió ĐB cấp 4"
	var ticker_text: String = "THỜI SỰ VTV1  •  QUẦN ĐẢO TRƯỜNG SA VỮNG CHẮC NƠI ĐẦU SÓNG  •  TÀU HQ-561 CẬP CẢNG ĐẤT LIỀN AN TOÀN  •  QUÂN DÂN TRÊN ĐẢO ĐOÀN KẾT, PHẤN KHỞI VƯƠN KHƠI BÁM BIỂN  •  "

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		if font == null:
			return

		# Studio ocean-navy gradient backdrop
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.04, 0.14, 0.30), true)
		draw_rect(Rect2(0.0, 0.0, w, 48.0), Color(0.07, 0.20, 0.44), true)
		draw_rect(Rect2(0.0, 48.0, w, 3.0), Color(0.96, 0.78, 0.20), true)

		# Left panel: Live East Sea weather & archipelago radar
		draw_rect(Rect2(16.0, 62.0, 232.0, 194.0), Color(0.04, 0.24, 0.42), true)
		draw_rect(Rect2(16.0, 62.0, 232.0, 194.0), Color(0.36, 0.72, 0.94, 0.75), false, 1.8)

		for wi in range(6):
			var wy := 98.0 + float(wi) * 26.0
			var shift := fmod(anim_time * 32.0 + float(wi) * 24.0, 196.0)
			var wx0 := 26.0 + shift * 0.45
			draw_line(
				Vector2(wx0, wy),
				Vector2(minf(wx0 + 58.0, 238.0), wy),
				Color(0.45, 0.84, 1.0, 0.42),
				2.0
			)

		var island_pt := Vector2(154.0, 160.0)
		var pulse_r := 10.0 + fmod(anim_time * 22.0, 34.0)
		var pulse_a := clampf(1.0 - (pulse_r - 10.0) / 34.0, 0.0, 1.0)
		draw_arc(island_pt, pulse_r, 0.0, TAU, 24, Color(1.0, 0.88, 0.25, pulse_a), 2.2)
		draw_circle(island_pt, 6.5, Color(0.95, 0.22, 0.16))
		draw_circle(island_pt, 3.0, Color(1.0, 0.90, 0.18))
		draw_string(font, Vector2(28.0, 86.0), "DỰ BÁO BIỂN ĐÔNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.86, 0.96, 1.0))
		draw_string(font, Vector2(96.0, 190.0), "TRƯỜNG SA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.94, 0.56))
		draw_string(font, Vector2(28.0, 242.0), weather_temp, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.76, 0.96, 0.88))

		# Right panel: Broadcast studio news headline card
		draw_rect(Rect2(262.0, 62.0, 234.0, 194.0), Color(0.08, 0.19, 0.38), true)
		draw_rect(Rect2(262.0, 62.0, 234.0, 32.0), Color(0.78, 0.12, 0.14), true)
		draw_string(font, Vector2(276.0, 84.0), "BẢN TIN BIỂN ĐẢO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.96, 0.84))
		draw_string(font, Vector2(274.0, 122.0), "Trường Sa Lớn hôm nay:", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.78, 0.92, 1.0))
		draw_string(font, Vector2(274.0, 150.0), "Thời tiết: " + weather_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.95, 0.62))
		draw_string(font, Vector2(274.0, 180.0), "Tầm nhìn xa > 10 km", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.88, 0.95, 0.98))
		draw_string(font, Vector2(274.0, 208.0), "Quân dân vững tay chèo", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.66, 0.96, 0.78))
		draw_string(font, Vector2(274.0, 238.0), "Giờ phát sóng: " + clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.82, 0.88, 0.95))

		# Top bar: VTV1 HD logo badge + blinking LIVE dot + clock
		draw_rect(Rect2(16.0, 10.0, 106.0, 28.0), Color(0.84, 0.10, 0.12), true)
		draw_string(font, Vector2(26.0, 30.0), "VTV1 HD", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 1.0, 1.0))
		var live_alpha := 0.45 + 0.55 * absf(sin(anim_time * 3.2))
		draw_circle(Vector2(142.0, 24.0), 5.5, Color(1.0, 0.25, 0.20, live_alpha))
		draw_string(font, Vector2(154.0, 30.0), "TRỰC TIẾP", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.96, 0.98))
		draw_string(font, Vector2(w - 86.0, 31.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0, 0.92, 0.52))

		# Bottom red-gold scrolling news ticker bar
		draw_rect(Rect2(0.0, h - 50.0, w, 50.0), Color(0.76, 0.09, 0.11), true)
		draw_rect(Rect2(0.0, h - 50.0, w, 3.0), Color(1.0, 0.86, 0.22), true)
		var scroll_px := fmod(anim_time * 54.0, 960.0)
		draw_string(
			font,
			Vector2(w - scroll_px, h - 18.0),
			ticker_text + ticker_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			17,
			Color(1.0, 0.98, 0.92)
		)


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR ROOM CONTRACT
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _built_variant_id.is_empty():
		_build_current_variant()
	_request_tv_redraw(true)


func _process(delta: float) -> void:
	_anim_time += delta

	for fan: Node3D in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += delta * 4.4

	if _tv_viewport != null and _tv_canvas != null:
		_tv_accum += delta
		if _tv_init_frames < 2 or _tv_accum >= 0.10:
			_tv_accum = 0.0
			_tv_init_frames += 1
			_request_tv_redraw(false)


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 2.55))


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
			result["toast"] = "Bước ra khỏi %s, trở về Đảo Trường Sa Lớn." % _building_name
			result["portal_target"] = "exit_to_island"
		"guest_register":
			result["toast"] = "Đã ký sổ lưu niệm Nhà Khách Thủ Đô: Chào mừng các đoàn công tác đất liền ra thăm Trường Sa!"
		"brew_tea":
			result["toast"] = "Thưởng thức chén trà sen Tây Hồ ấm nồng cùng đoàn đại biểu đất liền (+30 Thể lực)."
			result["stamina_delta"] = 30.0
			result["buff_name"] = "Tinh thần thư thái"
		"sleep_bed":
			result["toast"] = "Nghỉ ngơi tại phòng khách Nhà Khách Thủ Đô — chọn khung giờ nghỉ."
			result["modal"] = "sleep_picker"
		"wardrobe_4_outfits":
			result["toast"] = "Mở tủ trang phục — chọn giữa 4 bộ quân phục & thường phục Chỉ Huy Trưởng."
			result["modal"] = "outfit_picker"
		"family_meal", "eat_family_meal":
			var prof: Dictionary = HOUSE_PROFILES.get(_building_id, HOUSE_PROFILES["civilian_house_1"])
			var dish: String = String(prof["meal_dish"])
			var greet: String = String(prof["greeting"])
			result["toast"] = "%s Mâm cơm có %s (+35 Thể lực)." % [greet, dish]
			result["stamina_delta"] = 35.0
			result["buff_name"] = "Ấm tình quân dân"
		_:
			result["toast"] = "Đã kiểm tra khu vực %s." % _building_name

	return result


# ==============================================================================
# VARIANT ORCHESTRATION & CLEAN TEARDOWN (ZERO LightmapGI!)
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if lower == "guest_house":
		return "guest_house"
	if HOUSE_PROFILES.has(lower):
		return lower
	if lower.begins_with("civilian_house"):
		return "civilian_house_1"
	return DEFAULT_VARIANT


func _clear_previous_room() -> void:
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_local_mats.clear()
	_tv_viewport = null
	_tv_canvas = null
	_tv_accum = 0.0
	_tv_init_frames = 0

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

	if _building_id == "guest_house":
		_building_name = "Nhà Khách Thủ Đô"
		_build_guest_house()
	else:
		var prof: Dictionary = HOUSE_PROFILES.get(_building_id, HOUSE_PROFILES["civilian_house_1"])
		_building_name = String(prof["name"])
		_build_civilian_house(prof)

	_built_variant_id = _building_id
	if is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")
		_request_tv_redraw(true)


func _request_tv_redraw(force_now: bool) -> void:
	if _tv_viewport == null or _tv_canvas == null:
		return
	var canvas := _tv_canvas as VTV1ScreenCanvas
	if canvas != null:
		canvas.anim_time = _anim_time
		if _game_state != null:
			canvas.clock_str = String(_game_state.get_time_string())
			canvas.weather_label = String(_game_state.get_weather_label_vi())
			match String(_game_state.weather):
				"storm":
					canvas.weather_temp = "25°C · Gió giật cấp 8"
				"rain":
					canvas.weather_temp = "27°C · Mưa rào cấp 5"
				_:
					canvas.weather_temp = "29°C · Gió ĐB cấp 4"
	_tv_canvas.queue_redraw()
	if force_now or is_inside_tree():
		_tv_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


# ==============================================================================
# VARIANT 1: NHA KHACH THU DO ("guest_house", 16m x 12m x 3.8m)
# ==============================================================================
func _build_guest_house() -> void:
	var room_w := 16.0
	var room_d := 12.0
	var room_h := 3.8
	var hw := room_w * 0.5
	var hd := room_d * 0.5

	InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.14, 0.11, 0.09),
		Color(0.84, 0.78, 0.68),
		0.34,
		0.40,
		0.10
	)

	# 100% PBR Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.90, 0.82), Vector3(0.54, 0.54, 0.54), 0.52, 0.52)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.96, 0.93, 0.86), Vector3(0.36, 0.36, 0.36), 0.30, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.82, 0.64, 0.48), Vector3(0.50, 0.50, 0.50), 0.45, 0.68)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.95, 0.91), Vector3(0.30, 0.30, 0.30), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.54, 0.40), Vector3(0.55, 0.55, 0.55), 0.55, 0.58)
	var m_wood_light := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.86, 0.68, 0.50), Vector3(0.55, 0.55, 0.55), 0.48, 0.62)
	var m_granite := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.36, 0.34, 0.32), Vector3(0.70, 0.70, 0.70), 0.30, 0.32, 0.08)
	var m_carpet := InteriorVisualUtils.make_fabric_mat(Color(0.66, 0.12, 0.14), 0.92)
	var m_rug := InteriorVisualUtils.make_fabric_mat(Color(0.78, 0.68, 0.52), 0.94)
	var m_cushion := InteriorVisualUtils.make_fabric_mat(Color(0.72, 0.18, 0.16), 0.88)
	var m_pillow_accent := InteriorVisualUtils.make_fabric_mat(Color(0.90, 0.76, 0.38), 0.88)
	var m_linen := InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.96, 0.97), 0.86)
	var m_runner_navy := InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.30, 0.52), 0.86)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_porcelain := _gloss_mat("gh_porcelain", Color(0.95, 0.97, 0.99), 0.18, 0.05)
	var m_mirror := _gloss_mat("gh_mirror", Color(0.72, 0.84, 0.90), 0.06, 0.72)
	var m_glass_top := _transparent_mat("gh_glass", Color(0.78, 0.90, 0.94, 0.30), 0.08)
	var m_lamp_warm := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.86), Color(1.0, 0.88, 0.62), 2.3)
	var m_bloom_red := _gloss_mat("gh_bloom_red", Color(0.86, 0.18, 0.22), 0.62, 0.0)
	var m_bloom_gold := _gloss_mat("gh_bloom_gold", Color(0.96, 0.78, 0.18), 0.58, 0.0)
	var m_leaf_accent := _gloss_mat("gh_leaf_accent", Color(0.18, 0.48, 0.22), 0.68, 0.0)

	# 1. Sealed Room Shell + Wooden Wainscot & Ceiling Beams (floor/ceiling cast_shadow=false, walls cast_shadow=true)
	_build_room_shell(room_w, room_d, room_h, m_floor, m_wall, m_ceil, m_wood)
	_add_box(Vector3(0.0, 0.46, -hd + 0.025), Vector3(room_w - 0.1, 0.92, 0.05), m_dado, false, false)
	_add_box(Vector3(-hw + 0.025, 0.46, 0.0), Vector3(0.05, 0.92, room_d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.025, 0.46, 0.0), Vector3(0.05, 0.92, room_d - 0.1), m_dado, false, false)
	for bz: float in [-3.4, 0.0, 3.4]:
		_add_box(Vector3(0.0, room_h - 0.10, bz), Vector3(room_w - 0.2, 0.18, 0.20), m_wood, false, false)

	# Ceremonial crimson woven entrance carpet with golden border trim
	_add_box(Vector3(0.0, 0.010, 1.35), Vector3(2.30, 0.020, 8.2), m_carpet, false, false)
	_add_box(Vector3(-1.12, 0.013, 1.35), Vector3(0.07, 0.020, 8.2), m_gold, false, false)
	_add_box(Vector3( 1.12, 0.013, 1.35), Vector3(0.07, 0.020, 8.2), m_gold, false, false)

	# Live Scenic Coastal Windows (West wall +X inward -> rot_y = +PI*0.5; East wall -X inward -> rot_y = -PI*0.5)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, -3.15), PI * 0.5, 1.95, 1.42,
		Color(0.88, 0.80, 0.66), 0, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, 0.80), PI * 0.5, 2.25, 1.42,
		Color(0.88, 0.80, 0.66), 1, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, -3.85), -PI * 0.5, 2.00, 1.42,
		Color(0.86, 0.82, 0.72), 1, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, 2.65), -PI * 0.5, 2.00, 1.42,
		Color(0.86, 0.82, 0.72), 0, true, true, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North into lobby!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.15))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.75, 2.30, m_wood, m_gold)

	# 3. North Reception Desk & Ceremonial Wall ("guest_register")
	var desk_z := -3.85
	_add_box(Vector3(0.0, 0.52, desk_z), Vector3(4.8, 1.04, 0.82), m_wood, true, true)
	_add_box(Vector3(0.0, 1.06, desk_z), Vector3(5.05, 0.07, 0.96), m_granite, false, true)
	# Decorative front carved paneling & brass accent rails
	_add_box(Vector3(0.0, 0.54, desk_z + 0.425), Vector3(4.35, 0.68, 0.03), m_wood_light, false, false)
	_add_box(Vector3(0.0, 0.88, desk_z + 0.435), Vector3(4.45, 0.06, 0.03), m_gold, false, false)
	_add_box(Vector3(0.0, 0.16, desk_z + 0.435), Vector3(4.45, 0.06, 0.03), m_gold, false, false)
	# Side counter wings
	_add_box(Vector3(-2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.10), m_wood, true, true)
	_add_box(Vector3( 2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.10), m_wood, true, true)
	# Open crimson leather guestbook, brass pen, polished reception bell, mini flag & lotus vase
	_add_box(Vector3(-0.38, 1.12, desk_z + 0.10), Vector3(0.58, 0.04, 0.40), m_carpet, false, false)
	_add_box(Vector3(-0.38, 1.148, desk_z + 0.10), Vector3(0.52, 0.02, 0.34), m_linen, false, false)
	_add_box(Vector3( 0.04, 1.12, desk_z + 0.16), Vector3(0.04, 0.02, 0.18), m_gold, false, false)
	_add_cylinder(Vector3(0.55, 1.125, desk_z + 0.14), 0.065, 0.085, 0.06, m_gold, false, false)
	_add_cylinder(Vector3(0.55, 1.165, desk_z + 0.14), 0.022, 0.022, 0.025, m_steel, false, false)
	_add_cylinder(Vector3(1.50, 1.24, desk_z - 0.10), 0.014, 0.014, 0.34, m_gold, false, false)
	_add_box(Vector3(1.62, 1.35, desk_z - 0.10), Vector3(0.24, 0.15, 0.02), m_carpet, false, false)
	_add_box(Vector3(1.62, 1.35, desk_z - 0.086), Vector3(0.06, 0.06, 0.01), m_gold, false, false)
	# Ceramic lotus bouquet on West side of reception counter
	_build_flower_vase(Vector3(-1.75, 1.095, desk_z - 0.08), m_porcelain, m_bloom_red, m_bloom_gold, m_leaf_accent)
	# Receptionist chair behind desk
	_build_chair(Vector3(0.0, 0.0, desk_z - 0.95), PI, m_wood, m_cushion)

	# Ceremonial North Wall Artwork: Portrait of Ho Chi Minh + Nha Khach Thu Do header + Truong Sa Art
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 2.08, -hd + 0.03), 0.0, Vector2(0.96, 1.20),
		"interiors/civilian/portrait_bac_ho.png", m_gold, 0.08
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 3.22, -hd + 0.03), 0.0, Vector2(2.60, 0.65),
		"signs/sign_guest_house.png", m_gold, 0.06
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(-3.85, 2.15, -hd + 0.03), 0.0, Vector2(2.10, 1.05),
		"street/poster_truong_sa_1.png", m_wood, 0.05
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(3.85, 2.15, -hd + 0.03), 0.0, Vector2(2.10, 1.05),
		"street/poster_truong_sa_2.png", m_wood, 0.05
	)

	_register_interactable("guest_register", "[E] 📒 Ký Sổ Lưu Niệm Đoàn Công Tác Đất Liền", Vector3(0.0, 1.10, desk_z + 0.25), 2.8)
	_register_activity_slot("reception", "sit_chair", Vector3(0.0, 0.0, -4.76), PI, 0.47)

	# 4. West Wing: Reception Tea Lounge ("brew_tea", stamina_delta = 30.0)
	var tea_pos := Vector3(-4.90, 0.0, 0.80)
	# Woven lounge rug grounding the salon
	_add_box(tea_pos + Vector3(-0.35, 0.009, 0.0), Vector3(3.75, 0.018, 4.70), m_rug, false, false)
	_build_sofa(Vector3(-6.65, 0.0, 0.80), PI * 0.5, 2.50, m_wood, m_cushion, m_pillow_accent)
	_build_armchair(Vector3(-4.85, 0.0, -1.28), 0.0, m_wood, m_cushion, m_pillow_accent)
	_build_armchair(Vector3(-4.85, 0.0,  2.88), PI, m_wood, m_cushion, m_pillow_accent)

	# Carved glass-top coffee table with Lotus Tea Set
	_add_box(tea_pos + Vector3(0.0, 0.45, 0.0), Vector3(1.18, 0.07, 1.68), m_wood, true, true)
	_add_box(tea_pos + Vector3(0.0, 0.492, 0.0), Vector3(0.96, 0.018, 1.44), m_glass_top, false, false)
	_add_box(tea_pos + Vector3(0.0, 0.16, 0.0), Vector3(0.92, 0.04, 1.38), m_wood_light, false, false)
	for lx: float in [-0.50, 0.50]:
		for lz: float in [-0.74, 0.74]:
			_add_box(tea_pos + Vector3(lx, 0.22, lz), Vector3(0.08, 0.44, 0.08), m_wood, false, true)
	# Crimson lacquer tray + sculpted lotus teapot + 4 porcelain cups + lotus tea canister
	_add_box(tea_pos + Vector3(0.0, 0.515, 0.0), Vector3(0.64, 0.03, 0.84), m_carpet, false, false)
	_build_teapot(tea_pos + Vector3(-0.08, 0.53, -0.02), m_porcelain, m_gold)
	for cup_off: Vector3 in [
		Vector3(0.16, 0.555, -0.22),
		Vector3(0.16, 0.555, -0.04),
		Vector3(0.16, 0.555,  0.14),
		Vector3(-0.10, 0.555, 0.24),
	]:
		_add_cylinder(tea_pos + cup_off + Vector3(0.0, -0.02, 0.0), 0.048, 0.042, 0.012, m_porcelain, false, false)
		_add_cylinder(tea_pos + cup_off, 0.036, 0.028, 0.055, m_porcelain, false, false)
	_add_cylinder(tea_pos + Vector3(-0.14, 0.59, -0.28), 0.045, 0.045, 0.12, m_gold, false, false)

	# Real Alpha-Cutout Tropical Indoor Plants in corners!
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-7.10, 0.0, 4.85), 1.15)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-7.10, 0.0, -4.95), 1.15)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(2.85, 0.0, 4.95), 1.05)

	_register_interactable("brew_tea", "[E] 🍵 Pha Trà Sen Tây Hồ tiếp đoàn (+30 Thể lực)", tea_pos + Vector3(0.0, 0.75, 0.0), 2.8)
	_register_activity_slot("sit_tea", "drink_tea", Vector3(-6.50, 0.0, 0.80), -PI * 0.5, 0.535)

	# 5. East Wing: 2 Guest Sleeping Alcoves + Tall Wardrobe ("sleep_bed", "wardrobe_4_outfits")
	# Carved slatted mahogany screen divider between Alcove 1 & Alcove 2
	_add_box(Vector3(3.15, 1.45, -0.70), Vector3(0.24, 2.90, 0.16), m_wood, true, true)
	_add_box(Vector3(3.15, 1.45, -1.35), Vector3(0.20, 2.90, 0.14), m_wood, true, true)
	_add_box(Vector3(3.15, 1.45, -0.05), Vector3(0.20, 2.90, 0.14), m_wood, true, true)
	for sy: float in [0.45, 0.95, 1.45, 1.95, 2.45]:
		_add_box(Vector3(3.15, sy, -0.70), Vector3(0.10, 0.06, 1.32), m_gold, false, false)

	# Alcove 1 (NE) Guest Bed + Nightstand
	_build_bed(Vector3(6.20, 0.0, -4.00), -PI * 0.5, 1.55, 2.15, m_wood, m_linen, m_carpet, m_pillow_accent, false)
	_build_nightstand(Vector3(7.15, 0.0, -2.55), m_wood, m_wood_light, m_gold, m_lamp_warm)
	_register_activity_slot("sleep_1", "sleep", Vector3(6.20, 0.56, -4.00), PI * 0.5)

	# Alcove 2 (SE) Guest Bed + Nightstand
	_build_bed(Vector3(6.20, 0.0, 2.60), -PI * 0.5, 1.55, 2.15, m_wood, m_linen, m_runner_navy, m_pillow_accent, false)
	_build_nightstand(Vector3(7.15, 0.0, 1.15), m_wood, m_wood_light, m_gold, m_lamp_warm)
	_register_activity_slot("sleep_2", "sleep", Vector3(6.20, 0.56, 2.60), PI * 0.5)
	_register_interactable("sleep_bed", "[E] 🛏️ Nghỉ ngơi tại Phòng Khách (Chọn giờ ngủ)", Vector3(5.35, 0.80, 2.60), 3.0)

	# Tall Mahogany Wardrobe with Recessed Panels, Full-Length Mirror & Crown Molding
	var ward_pos := Vector3(7.35, 0.0, -0.70)
	_add_box(ward_pos + Vector3(0.0, 1.12, 0.0), Vector3(0.76, 2.24, 1.88), m_wood, true, true)
	_add_box(ward_pos + Vector3(-0.02, 2.27, 0.0), Vector3(0.84, 0.08, 1.98), m_wood_light, false, true)
	_add_box(ward_pos + Vector3(-0.39, 1.18, -0.45), Vector3(0.04, 1.82, 0.76), m_wood_light, false, false)
	_add_box(ward_pos + Vector3(-0.39, 1.18,  0.45), Vector3(0.04, 1.82, 0.76), m_mirror, false, false)
	_add_box(ward_pos + Vector3(-0.41, 1.12, -0.08), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_add_box(ward_pos + Vector3(-0.41, 1.12,  0.08), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_register_interactable("wardrobe_4_outfits", "[E] 👔 Mở Tủ Trang Phục (4 Bộ Quân Phục & Thường Phục)", ward_pos + Vector3(-0.55, 1.10, 0.0), 2.7)

	# 6. Spinning 3-Blade Ceiling Fan + Sculpted Fixtures + 2 Real Soft-Shadow Lights + 1 Fill Bounce
	var fan_rotor := InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, room_h, 0.20), m_wood, m_gold)
	_ceiling_fans.append(fan_rotor)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-3.6, room_h,  0.20), Color(1.0, 0.88, 0.64), 0.36, 2.5)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 3.6, room_h, -0.20), Color(1.0, 0.89, 0.66), 0.36, 2.5)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 0.0, room_h, -3.40), Color(1.0, 0.90, 0.68), 0.30, 2.2)

	InteriorVisualUtils.add_shadow_omni_light(_room_root, Vector3(-3.4, room_h - 0.55,  0.25), Color(1.0, 0.90, 0.72), 1.65, 14.5, 2.2, 1.08)
	InteriorVisualUtils.add_shadow_omni_light(_room_root, Vector3( 3.4, room_h - 0.55, -0.35), Color(1.0, 0.91, 0.74), 1.65, 14.5, 2.2, 1.08)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(0.0, 2.10, 1.85), Color(0.98, 0.93, 0.84), 0.56, 15.0, 1.08)


# ==============================================================================
# VARIANTS 2..7: 6 NHA DAN THI TRAN ("civilian_house_1..6", 11m x 9m x 3.4m)
# ==============================================================================
func _build_civilian_house(prof: Dictionary) -> void:
	var room_w := 11.0
	var room_d := 9.0
	var room_h := 3.4
	var hw := room_w * 0.5
	var hd := room_d * 0.5
	var m: float = float(prof["mirror"])  # +1.0 or -1.0 for architectural variation

	var wall_col: Color = prof["wall"]
	var dado_col: Color = prof["dado"]
	var floor_col: Color = prof["floor"]
	var wood_col: Color = prof["wood"]
	var fab_col: Color = prof["fabric"]
	var bed_col: Color = prof["bedspread"]
	var curt_col: Color = prof["curtain"]

	InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.13, 0.11, 0.09),
		wall_col.lerp(Color(0.84, 0.78, 0.68), 0.45),
		0.33,
		0.38,
		0.09
	)

	# 100% PBR Materials (Classic Vietnamese Gach Bong Encaustic Floral Floor!)
	var m_floor := _make_vietnam_tile_hoa_mat(floor_col, 0.625)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", wall_col, Vector3(0.38, 0.38, 0.38), 0.30, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", dado_col, Vector3(0.42, 0.42, 0.42), 0.24, 0.80)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.96, 0.93), Vector3(0.32, 0.32, 0.32), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", wood_col, Vector3(0.55, 0.55, 0.55), 0.52, 0.58)
	var m_wood_l := InteriorVisualUtils.make_pbr_mat("wood_deck", wood_col.lightened(0.20), Vector3(0.55, 0.55, 0.55), 0.46, 0.62)
	var m_altar_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.64, 0.42, 0.30), Vector3(0.55, 0.55, 0.55), 0.55, 0.48)
	var m_fab := InteriorVisualUtils.make_fabric_mat(fab_col, 0.88)
	var m_pillow_acc := InteriorVisualUtils.make_fabric_mat(Color(0.94, 0.84, 0.56), 0.88)
	var m_rug := InteriorVisualUtils.make_fabric_mat(dado_col.lerp(Color(0.76, 0.66, 0.52), 0.55), 0.94)
	var m_bed := InteriorVisualUtils.make_fabric_mat(bed_col, 0.86)
	var m_linen := InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.96, 0.96), 0.86)
	var m_cabinet_w := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.95, 0.93), Vector3(0.50, 0.50, 0.50), 0.16, 0.52)
	var m_kitchen_tile := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.92, 0.96, 0.96), Vector3(0.85, 0.85, 0.85), 0.35, 0.35)
	var m_granite := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.30, 0.33, 0.36), Vector3(0.68, 0.68, 0.68), 0.30, 0.30, 0.08)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_black := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.16, 0.18, 0.21), Vector3(0.60, 0.60, 0.60), 0.25, 0.42, 0.22)
	var m_porcelain := _gloss_mat("ch_porcelain", Color(0.96, 0.97, 0.98), 0.18, 0.04)
	var m_glass_top := _transparent_mat("ch_glass", Color(0.78, 0.90, 0.94, 0.30), 0.08)
	var m_net_sheer := _transparent_mat("ch_net", Color(0.96, 0.98, 1.0, 0.28), 0.84)
	var m_lamp_warm := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.84), Color(1.0, 0.86, 0.58), 2.4)
	var m_candle_amber := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.72, 0.24), Color(1.0, 0.54, 0.14), 3.0)
	var m_incense_tip := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.30, 0.12), Color(1.0, 0.32, 0.10), 3.4)
	var m_led_green := InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.96, 0.44), Color(0.18, 1.0, 0.40), 2.0)

	# Appetizing Vietnamese culinary materials
	var m_claypot := _gloss_mat("ch_claypot", Color(0.44, 0.18, 0.10), 0.68, 0.0)
	var m_ca_kho := _gloss_mat("ch_ca_kho", Color(0.56, 0.22, 0.07), 0.22, 0.0)
	var m_canh_chua := _gloss_mat("ch_canh_chua", Color(0.92, 0.66, 0.22), 0.18, 0.0)
	var m_rice := _gloss_mat("ch_rice", Color(0.98, 0.97, 0.94), 0.74, 0.0)
	var m_veg := _gloss_mat("ch_veg", Color(0.16, 0.54, 0.20), 0.42, 0.0)
	var m_chili := _gloss_mat("ch_chili", Color(0.88, 0.14, 0.12), 0.34, 0.0)
	var m_fish_sauce := _gloss_mat("ch_nuoc_mam", Color(0.74, 0.30, 0.08), 0.16, 0.0)
	var m_steam := _transparent_mat("ch_steam", Color(0.96, 0.98, 1.0, 0.22), 0.90)
	var m_bloom_red := _gloss_mat("ch_bloom_red", Color(0.86, 0.18, 0.20), 0.62, 0.0)
	var m_bloom_yel := _gloss_mat("ch_bloom_yel", Color(0.96, 0.78, 0.16), 0.58, 0.0)

	# 1. Sealed Room Shell + Painted Dado + Ceiling Wood Trim
	_build_room_shell(room_w, room_d, room_h, m_floor, m_wall, m_ceil, m_wood)
	_add_box(Vector3(0.0, 0.52, -hd + 0.022), Vector3(room_w - 0.1, 1.04, 0.044), m_dado, false, false)
	_add_box(Vector3(-hw + 0.022, 0.52, 0.0), Vector3(0.044, 1.04, room_d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.022, 0.52, 0.0), Vector3(0.044, 1.04, room_d - 0.1), m_dado, false, false)
	# Dado wooden chair rail molding
	_add_box(Vector3(0.0, 1.05, -hd + 0.04), Vector3(room_w - 0.1, 0.05, 0.04), m_wood_l, false, false)
	_add_box(Vector3(-hw + 0.04, 1.05, 0.0), Vector3(0.04, 0.05, room_d - 0.1), m_wood_l, false, false)
	_add_box(Vector3( hw - 0.04, 1.05, 0.0), Vector3(0.04, 0.05, room_d - 0.1), m_wood_l, false, false)
	for bz: float in [-2.2, 2.2]:
		_add_box(Vector3(0.0, room_h - 0.08, bz), Vector3(room_w - 0.1, 0.14, 0.16), m_wood, false, false)

	# Live Scenic Coastal Windows (facing INTO room cleanly on mirrored or normal layouts!)
	var liv_wall_x := (-hw + 0.02) * m
	var liv_win_rot := PI * 0.5 if m > 0.0 else -PI * 0.5
	var bed_wall_x := (hw - 0.02) * m
	var bed_win_rot := -PI * 0.5 if m > 0.0 else PI * 0.5

	# Living-room coastal window above carved sofa (curtain bottom at Y=1.03m, clear of sofa!)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(liv_wall_x, 1.98, 0.55), liv_win_rot, 1.85, 1.28,
		curt_col, 1, true, true, true, m_wood
	)
	# Bedroom coastal window with draped curtains & sunlit shaft
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(bed_wall_x, 1.98, 2.55), bed_win_rot, 1.65, 1.24,
		curt_col, 0, true, true, true, m_wood
	)
	# Kitchen harbor-view coastal window (no curtains near gas stove!)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(bed_wall_x, 2.02, -2.85), bed_win_rot, 1.48, 1.12,
		curt_col, 2, false, false, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North into room!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.35, 2.20, m_wood, m_gold)

	# 3. Dignified Family Ancestral Altar (Ban Tho Gia Tien — North Wall Center)
	var altar_pos := Vector3(-0.35 * m, 0.0, -hd + 0.42)
	_add_box(altar_pos + Vector3(0.0, 0.62, 0.0), Vector3(1.56, 1.24, 0.58), m_altar_wood, true, true)
	_add_box(altar_pos + Vector3(0.0, 1.26, 0.0), Vector3(1.68, 0.06, 0.66), m_wood_l, false, true)
	# Carved side altar brackets & crimson-gold altar valance cloth
	_add_box(altar_pos + Vector3(0.0, 1.07, 0.305), Vector3(1.42, 0.34, 0.025), m_fab, false, false)
	_add_box(altar_pos + Vector3(0.0, 1.07, 0.322), Vector3(0.46, 0.22, 0.015), m_gold, false, false)
	# Crisp framed Vietnamese ancestral calligraphy scroll ("ĐỨC LƯU QUANG" + keepsake portrait)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(-0.35 * m, 2.18, -hd + 0.03), 0.0, Vector2(1.16, 1.16),
		"interiors/civilian/family_altar_scroll.png", m_gold, 0.09
	)
	# Brass incense bowl (bat huong) + 5 incense sticks with glowing amber-red embers
	_add_cylinder(altar_pos + Vector3(0.0, 1.38, 0.10), 0.115, 0.085, 0.18, m_gold, false, false)
	for ix: float in [-0.04, -0.02, 0.0, 0.02, 0.04]:
		_add_cylinder(altar_pos + Vector3(ix, 1.54, 0.10), 0.005, 0.005, 0.18, m_wood_l, false, false)
		_add_box(altar_pos + Vector3(ix, 1.635, 0.10), Vector3(0.016, 0.016, 0.016), m_incense_tip, false, false)
	# Twin brass warm-amber altar candles (emissive only, 0 dynamic lights!)
	for cx: float in [-0.58, 0.58]:
		_add_cylinder(altar_pos + Vector3(cx, 1.38, 0.04), 0.035, 0.058, 0.18, m_gold, false, false)
		_add_cylinder(altar_pos + Vector3(cx, 1.53, 0.04), 0.036, 0.030, 0.13, m_candle_amber, false, false)
	# Twin porcelain flower vases with vibrant red & yellow blossoms
	_build_flower_vase(altar_pos + Vector3(-0.42, 1.29, -0.10), m_porcelain, m_bloom_red, m_bloom_yel, m_veg)
	_build_flower_vase(altar_pos + Vector3( 0.42, 1.29, -0.10), m_porcelain, m_bloom_yel, m_bloom_red, m_veg)
	# Offering fruit plate (mam ngu qua) + 3 tiny tea offering cups
	_add_cylinder(altar_pos + Vector3(0.0, 1.32, -0.12), 0.15, 0.08, 0.055, m_gold, false, false)
	_add_sphere(altar_pos + Vector3(-0.04, 1.39, -0.12), 0.055, m_veg)
	_add_sphere(altar_pos + Vector3( 0.05, 1.38, -0.10), 0.048, m_bloom_yel)
	_add_sphere(altar_pos + Vector3( 0.00, 1.43, -0.14), 0.042, m_chili)
	for tx: float in [-0.14, 0.0, 0.14]:
		_add_cylinder(altar_pos + Vector3(tx, 1.32, 0.24), 0.024, 0.018, 0.035, m_porcelain, false, false)

	# 4. Phong Khach: Sculpted Vietnamese Wooden Salon Sofa + 2 Armchairs + Glass Tea Table
	var sofa_x := -4.75 * m
	var sofa_yaw := PI * 0.5 if m > 0.0 else -PI * 0.5
	var tbl_x := -3.55 * m
	# Woven living-room rug under salon
	_add_box(Vector3(-4.05 * m, 0.008, 0.55), Vector3(2.45, 0.016, 3.25), m_rug, false, false)
	_build_sofa(Vector3(sofa_x, 0.0, 0.55), sofa_yaw, 2.08, m_wood, m_fab, m_pillow_acc)
	# Carved wooden glass-top tea table
	_add_box(Vector3(tbl_x, 0.45, 0.55), Vector3(0.78, 0.065, 1.26), m_wood, true, true)
	_add_box(Vector3(tbl_x, 0.488, 0.55), Vector3(0.62, 0.016, 1.06), m_glass_top, false, false)
	_add_box(Vector3(tbl_x, 0.16, 0.55), Vector3(0.62, 0.035, 1.06), m_wood_l, false, false)
	for lx: float in [-0.32, 0.32]:
		for lz: float in [-0.54, 0.54]:
			_add_box(Vector3(tbl_x + lx, 0.22, 0.55 + lz), Vector3(0.06, 0.44, 0.06), m_wood, false, true)
	# Porcelain teapot & 3 cups on tea table
	_build_teapot(Vector3(tbl_x, 0.50, 0.42), m_porcelain, m_gold)
	for cx_off: float in [-0.14, 0.0, 0.14]:
		_add_cylinder(Vector3(tbl_x + cx_off, 0.525, 0.72), 0.03, 0.024, 0.052, m_porcelain, false, false)
	_build_armchair(Vector3(tbl_x, 0.0, -0.78), 0.0, m_wood, m_fab, m_pillow_acc)
	_build_armchair(Vector3(tbl_x, 0.0,  1.88), PI, m_wood, m_fab, m_pillow_acc)
	_register_activity_slot("watch_tv", "sit_chair", Vector3(tbl_x, 0.0, 1.82), 0.0, 0.535)

	# Classic Vietnamese Red-Gold Tear-Off Wall Calendar ("LỊCH TRƯỜNG SA") on Living Wall!
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3((-hw + 0.03) * m, 1.88, -2.05), liv_win_rot, Vector2(0.64, 0.80),
		"interiors/civilian/truong_sa_calendar.png", m_gold, 0.06
	)
	# Potted indoor plant in living room front corner
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-4.85 * m, 0.0, -3.55), 0.92)

	# 5. Live VTV1 Broadcast TV (512x320, 10 Hz) on Wooden Console + Stereo Speakers
	var tv_x := -3.45 * m
	var tv_z := -hd + 0.46
	_add_box(Vector3(tv_x, 0.32, tv_z), Vector3(1.66, 0.64, 0.46), m_wood, true, true)
	_add_box(Vector3(tv_x, 0.655, tv_z), Vector3(1.74, 0.04, 0.50), m_wood_l, false, false)
	# Drawer fronts & brass pulls on TV console
	_add_box(Vector3(tv_x - 0.40, 0.30, tv_z + 0.235), Vector3(0.66, 0.44, 0.02), m_wood_l, false, false)
	_add_box(Vector3(tv_x + 0.40, 0.30, tv_z + 0.235), Vector3(0.66, 0.44, 0.02), m_wood_l, false, false)
	_add_box(Vector3(tv_x - 0.40, 0.34, tv_z + 0.25), Vector3(0.14, 0.03, 0.02), m_gold, false, false)
	_add_box(Vector3(tv_x + 0.40, 0.34, tv_z + 0.25), Vector3(0.14, 0.03, 0.02), m_gold, false, false)
	# Set-top satellite receiver with green LED + twin black bookshelf speakers
	_add_box(Vector3(tv_x - 0.42 * m, 0.705, tv_z + 0.08), Vector3(0.32, 0.06, 0.20), m_black, false, false)
	_add_box(Vector3(tv_x - 0.30 * m, 0.705, tv_z + 0.185), Vector3(0.03, 0.015, 0.01), m_led_green, false, false)
	for sp_x: float in [-0.74, 0.74]:
		_add_box(Vector3(tv_x + sp_x, 0.86, tv_z + 0.04), Vector3(0.18, 0.36, 0.20), m_black, false, true)
		var woofer := _add_cylinder(Vector3(tv_x + sp_x, 0.80, tv_z + 0.145), 0.055, 0.055, 0.012, m_steel, false, false)
		woofer.rotation.x = PI * 0.5
		var tweeter := _add_cylinder(Vector3(tv_x + sp_x, 0.94, tv_z + 0.145), 0.032, 0.032, 0.012, m_gold, false, false)
		tweeter.rotation.x = PI * 0.5
	# Flat-screen TV bezel & live VTV1 screen
	_add_box(Vector3(tv_x, 0.76, tv_z), Vector3(0.24, 0.20, 0.09), m_black, false, false)
	_add_box(Vector3(tv_x, 1.24, tv_z), Vector3(1.42, 0.86, 0.07), m_black, false, true)
	_build_vtv1_screen(Vector3(tv_x, 1.24, tv_z + 0.044), Vector2(1.32, 0.76))

	# 6. Ban An Gia Dinh with Appetizing Detailed Vietnamese Meal ("family_meal", +35 stamina)
	var dine_pos := Vector3(1.45 * m, 0.0, -1.55)
	_add_box(dine_pos + Vector3(0.0, 0.73, 0.0), Vector3(1.46, 0.06, 1.04), m_wood_l, true, true)
	_add_box(dine_pos + Vector3(0.0, 0.766, 0.0), Vector3(1.16, 0.012, 0.44), m_fab, false, false)
	for lx: float in [-0.62, 0.62]:
		for lz: float in [-0.42, 0.42]:
			_add_box(dine_pos + Vector3(lx, 0.36, lz), Vector3(0.07, 0.72, 0.07), m_wood, false, true)
	# 4 slatted wooden dining chairs around table
	_build_chair(dine_pos + Vector3(-0.38, 0.0, -0.70), PI, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3( 0.38, 0.0, -0.70), PI, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3(-0.38, 0.0,  0.70), 0.0, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3( 0.38, 0.0,  0.70), 0.0, m_wood, m_wood_l)

	# Detailed Appetizing Vietnamese Family Meal Spread!
	var table_y := 0.772
	# Brushed stainless family tray center mat
	_add_cylinder(dine_pos + Vector3(0.0, table_y + 0.012, 0.0), 0.44, 0.42, 0.022, m_steel, false, false)
	# (a) Clay pot of braised fish (Ca Kho To) w/ caramelized fish steaks, chili & scallions
	var clay_p := dine_pos + Vector3(0.18, table_y + 0.024, -0.10)
	_add_cylinder(clay_p + Vector3(0.0, 0.05, 0.0), 0.125, 0.095, 0.10, m_claypot, false, false)
	_add_cylinder(clay_p + Vector3(0.0, 0.092, 0.0), 0.112, 0.112, 0.016, m_ca_kho, false, false)
	_add_box(clay_p + Vector3(-0.02, 0.105, 0.01), Vector3(0.07, 0.024, 0.045), m_ca_kho, false, false)
	_add_box(clay_p + Vector3( 0.03, 0.104, -0.02), Vector3(0.06, 0.022, 0.04), m_ca_kho, false, false)
	_add_box(clay_p + Vector3( 0.02, 0.116, 0.02), Vector3(0.022, 0.008, 0.012), m_chili, false, false)
	_add_box(clay_p + Vector3(-0.03, 0.116, -0.02), Vector3(0.025, 0.008, 0.018), m_veg, false, false)
	# (b) Large porcelain bowl of Sour Fish Soup (Canh Chua Ca Bien) w/ tomato & herbs
	var soup_p := dine_pos + Vector3(0.0, table_y + 0.024, 0.15)
	_add_cylinder(soup_p + Vector3(0.0, 0.048, 0.0), 0.135, 0.088, 0.096, m_porcelain, false, false)
	_add_cylinder(soup_p + Vector3(0.0, 0.086, 0.0), 0.122, 0.122, 0.012, m_canh_chua, false, false)
	_add_box(soup_p + Vector3(-0.04, 0.096, 0.01), Vector3(0.045, 0.014, 0.030), m_chili, false, false)
	_add_box(soup_p + Vector3( 0.03, 0.096, -0.02), Vector3(0.042, 0.016, 0.032), m_rice, false, false)
	_add_box(soup_p + Vector3( 0.01, 0.098, 0.03), Vector3(0.038, 0.010, 0.028), m_veg, false, false)
	# (c) Steaming white rice pot (Noi Com Trang) + fluffy mounded rice + soft steam wisps
	var rice_p := dine_pos + Vector3(-0.20, table_y + 0.024, -0.07)
	_add_cylinder(rice_p + Vector3(0.0, 0.068, 0.0), 0.115, 0.105, 0.136, m_porcelain, false, false)
	_add_sphere(rice_p + Vector3(0.0, 0.128, 0.0), 0.095, m_rice)
	_add_cylinder(rice_p + Vector3(-0.02, 0.25, 0.0), 0.035, 0.018, 0.16, m_steam, false, false)
	_add_cylinder(rice_p + Vector3( 0.03, 0.29, 0.01), 0.042, 0.020, 0.18, m_steam, false, false)
	# (d) Side plate of stir-fried sea spinach (Rau Muong Xao) + chili fish-sauce dipping bowl!
	var veg_p := dine_pos + Vector3(-0.22, table_y + 0.024, 0.18)
	_add_cylinder(veg_p + Vector3(0.0, 0.016, 0.0), 0.105, 0.085, 0.026, m_porcelain, false, false)
	_add_sphere(veg_p + Vector3(0.0, 0.036, 0.0), 0.068, m_veg)
	var dip_p := dine_pos + Vector3(0.02, table_y + 0.024, -0.02)
	_add_cylinder(dip_p + Vector3(0.0, 0.018, 0.0), 0.046, 0.032, 0.034, m_porcelain, false, false)
	_add_cylinder(dip_p + Vector3(0.0, 0.032, 0.0), 0.040, 0.040, 0.008, m_fish_sauce, false, false)
	_add_box(dip_p + Vector3(0.008, 0.038, 0.0), Vector3(0.014, 0.005, 0.014), m_chili, false, false)
	# (e) 4 Porcelain Rice Bowls + Twin Wooden Chopsticks at each seat!
	for b_off: Vector3 in [
		Vector3(-0.38, table_y + 0.030,  0.34),
		Vector3( 0.38, table_y + 0.030,  0.34),
		Vector3(-0.38, table_y + 0.030, -0.34),
		Vector3( 0.38, table_y + 0.030, -0.34),
	]:
		_add_cylinder(dine_pos + b_off, 0.062, 0.038, 0.058, m_porcelain, false, false)
		_add_cylinder(dine_pos + b_off + Vector3(0.0, 0.018, 0.0), 0.054, 0.054, 0.012, m_rice, false, false)
		# Twin chopsticks resting beside each bowl
		_add_box(dine_pos + b_off + Vector3(0.095, -0.022, 0.0), Vector3(0.007, 0.007, 0.21), m_wood, false, false)
		_add_box(dine_pos + b_off + Vector3(0.112, -0.022, 0.0), Vector3(0.007, 0.007, 0.21), m_wood, false, false)

	_register_interactable("family_meal", "[E] 🍚 Thăm hỏi & Dùng bữa cùng gia đình (+35 Thể lực)", dine_pos + Vector3(0.0, 0.90, 0.0), 2.7)
	_register_activity_slot("eat_dinner", "eat_meal", dine_pos + Vector3(-0.38, 0.0, 0.70), 0.0, 0.47)
	_register_activity_slot("eat_dinner_2", "eat_meal", dine_pos + Vector3(0.38, 0.0, 0.70), 0.0, 0.47)

	# 7. Compact Island Kitchen Counter, Tiled Backsplash, Gas Stove & Fridge (NE/NW corner)
	var k_wall_x := (hw - 0.42) * m
	_add_box(Vector3(4.05 * m, 0.42, -hd + 0.42), Vector3(2.65, 0.84, 0.68), m_cabinet_w, true, true)
	_add_box(Vector3(4.05 * m, 0.86, -hd + 0.42), Vector3(2.70, 0.05, 0.72), m_granite, false, false)
	_add_box(Vector3(4.05 * m, 1.24, -hd + 0.045), Vector3(2.68, 0.72, 0.03), m_kitchen_tile, false, false)
	_add_box(Vector3(k_wall_x, 0.42, -2.95), Vector3(0.68, 0.84, 2.20), m_cabinet_w, true, true)
	_add_box(Vector3(k_wall_x, 0.86, -2.95), Vector3(0.72, 0.05, 2.24), m_granite, false, false)
	# Twin-burner stainless gas stove + cooking pot + tea kettle
	_add_box(Vector3(k_wall_x, 0.93, -3.25), Vector3(0.46, 0.10, 0.74), m_steel, false, false)
	_add_cylinder(Vector3(k_wall_x, 0.99, -3.44), 0.11, 0.11, 0.02, m_black, false, false)
	_add_cylinder(Vector3(k_wall_x, 1.07, -3.04), 0.12, 0.12, 0.14, m_steel, false, false)
	_add_cylinder(Vector3(k_wall_x, 1.08, -3.44), 0.08, 0.10, 0.13, m_steel, false, false)
	# Kitchen sink, curved faucet & wall wooden cabinets
	_add_box(Vector3(3.65 * m, 0.89, -hd + 0.42), Vector3(0.62, 0.03, 0.44), m_steel, false, false)
	_add_cylinder(Vector3(3.65 * m, 1.04, -hd + 0.22), 0.015, 0.018, 0.28, m_steel, false, false)
	_add_box(Vector3(3.65 * m, 1.18, -hd + 0.30), Vector3(0.03, 0.03, 0.16), m_steel, false, false)
	_add_box(Vector3(4.05 * m, 1.92, -hd + 0.25), Vector3(2.24, 0.68, 0.38), m_wood_l, false, true)
	# Compact coastal refrigerator with chrome handles
	_add_box(Vector3((hw - 0.45) * m, 0.78, -1.42), Vector3(0.66, 1.56, 0.66), m_cabinet_w, true, true)
	_add_box(Vector3((hw - 0.80) * m, 1.15, -1.20), Vector3(0.03, 0.34, 0.04), m_steel, false, false)
	_add_box(Vector3((hw - 0.80) * m, 0.66, -1.20), Vector3(0.03, 0.34, 0.04), m_steel, false, false)
	_register_activity_slot("cook", "cook", Vector3(3.95 * m, 0.0, -3.15), -PI * 0.5 if m > 0.0 else PI * 0.5)

	# 8. Cozy Bedroom Nook + Wardrobe + Slatted Divider (SE/SW corner)
	var bed_pos := Vector3(4.15 * m, 0.0, 2.55)
	var bed_yaw := -PI * 0.5 if m > 0.0 else PI * 0.5
	_build_bed(bed_pos, bed_yaw, 1.55, 2.05, m_wood, m_linen, m_bed, m_pillow_acc, true, m_net_sheer)
	# Decorative slatted wooden bedroom partition (wide > 2.4m walk-in clearance!)
	_add_box(Vector3(4.35 * m, 1.35, 0.45), Vector3(2.00, 2.70, 0.12), m_wood, true, true)
	for slx: float in [-0.70, -0.35, 0.0, 0.35, 0.70]:
		_add_box(Vector3((4.35 + slx) * m, 1.85, 0.45), Vector3(0.08, 1.20, 0.15), m_wood_l, false, false)
	# Compact family wooden wardrobe on South wall beside bedroom
	var fam_ward := Vector3(2.35 * m, 0.0, hd - 0.38)
	_add_box(fam_ward + Vector3(0.0, 1.04, 0.0), Vector3(1.18, 2.08, 0.58), m_wood, true, true)
	_add_box(fam_ward + Vector3(-0.28, 1.06, -0.30), Vector3(0.48, 1.72, 0.03), m_wood_l, false, false)
	_add_box(fam_ward + Vector3( 0.28, 1.06, -0.30), Vector3(0.48, 1.72, 0.03), m_wood_l, false, false)
	_add_box(fam_ward + Vector3(-0.05, 1.04, -0.32), Vector3(0.03, 0.18, 0.03), m_gold, false, false)
	_add_box(fam_ward + Vector3( 0.05, 1.04, -0.32), Vector3(0.03, 0.18, 0.03), m_gold, false, false)
	_register_activity_slot("sleep", "sleep", Vector3(4.15 * m, 0.56, 2.55), -bed_yaw)

	# 9. Goc Hoc Tap Tre Em (Children's Wooden Study Desk, Glowing Lamp, Open Notebooks & Bookshelf)
	var desk_pos := Vector3(-3.85 * m, 0.0, hd - 0.52)
	_add_box(desk_pos + Vector3(0.0, 0.71, 0.0), Vector3(1.36, 0.06, 0.64), m_wood_l, true, true)
	_add_box(desk_pos + Vector3(-0.42 * m, 0.40, 0.0), Vector3(0.42, 0.58, 0.56), m_wood, true, true)
	for lx: float in [-0.60, 0.60]:
		for lz: float in [-0.25, 0.25]:
			_add_box(desk_pos + Vector3(lx, 0.35, lz), Vector3(0.06, 0.70, 0.06), m_wood, false, true)
	_build_chair(desk_pos + Vector3(0.10 * m, 0.0, -0.58), PI, m_wood, m_wood_l)
	# Open notebooks, textbook stack, pen cup with pencils & warm glowing gooseneck study lamp
	_add_box(desk_pos + Vector3( 0.04 * m, 0.752, -0.02), Vector3(0.38, 0.018, 0.26), m_linen, false, false)
	_add_box(desk_pos + Vector3(-0.36 * m, 0.770,  0.08), Vector3(0.24, 0.045, 0.18), m_fab, false, false)
	_add_box(desk_pos + Vector3(-0.36 * m, 0.812,  0.08), Vector3(0.22, 0.040, 0.16), m_bed, false, false)
	_add_box(desk_pos + Vector3(-0.36 * m, 0.850,  0.08), Vector3(0.20, 0.036, 0.15), m_gold, false, false)
	# Pen cup + pencils
	_add_cylinder(desk_pos + Vector3(-0.14 * m, 0.79, 0.16), 0.036, 0.032, 0.10, m_porcelain, false, false)
	_add_cylinder(desk_pos + Vector3(-0.15 * m, 0.85, 0.16), 0.006, 0.006, 0.14, m_chili, false, false)
	_add_cylinder(desk_pos + Vector3(-0.13 * m, 0.85, 0.15), 0.006, 0.006, 0.14, m_bloom_yel, false, false)
	# Warm glowing study lamp
	_add_cylinder(desk_pos + Vector3(0.46 * m, 0.76, 0.14), 0.075, 0.085, 0.035, m_steel, false, false)
	_add_cylinder(desk_pos + Vector3(0.46 * m, 0.94, 0.14), 0.014, 0.014, 0.34, m_steel, false, false)
	_add_cylinder(desk_pos + Vector3(0.40 * m, 1.10, 0.08), 0.068, 0.115, 0.13, m_lamp_warm, false, false)
	# Wall study bookshelf above desk
	_add_box(Vector3(-3.85 * m, 1.66, hd - 0.16), Vector3(1.30, 0.05, 0.25), m_wood_l, false, false)
	var b_mats: Array[Material] = [m_fab, m_bed, m_gold, m_wood, m_linen]
	for bi in range(7):
		var bx := -4.32 + float(bi) * 0.14
		var bh := 0.20 + float(bi % 3) * 0.03
		_add_box(Vector3(bx * m, 1.69 + bh * 0.5, hd - 0.17), Vector3(0.09, bh, 0.17), b_mats[bi % b_mats.size()], false, false)
	_register_activity_slot("study", "study_class", desk_pos + Vector3(0.10 * m, 0.0, -0.58), PI, 0.47)

	# 10. Spinning 3-Blade Ceiling Fan + Sculpted Fixtures + 2 Real Soft-Shadow Lights + 1 Fill Bounce
	var fan_rotor := InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, room_h, 0.10), m_wood, m_gold)
	_ceiling_fans.append(fan_rotor)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-1.4 * m, room_h, -0.8), Color(1.0, 0.89, 0.66), 0.30, 2.3)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 2.8 * m, room_h,  1.6), Color(1.0, 0.87, 0.62), 0.28, 2.1)

	InteriorVisualUtils.add_shadow_omni_light(_room_root, Vector3(-1.1 * m, room_h - 0.50, -0.35), Color(1.0, 0.91, 0.74), 1.68, 13.0, 2.1, 1.08)
	InteriorVisualUtils.add_shadow_omni_light(_room_root, Vector3( 2.8 * m, room_h - 0.50,  1.25), Color(1.0, 0.88, 0.70), 1.22, 10.5, 2.1, 1.10)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-2.6 * m, 2.15, 1.95), Color(0.98, 0.92, 0.80), 0.50, 10.5, 1.08)


# ==============================================================================
# SUBVIEWPORT VTV1 TV BUILDER (Crisp 512x320, Zero Leaks)
# ==============================================================================
func _build_vtv1_screen(pos: Vector3, screen_size: Vector2) -> void:
	var vp := SubViewport.new()
	vp.name = "VTV1SubViewport"
	vp.size = Vector2i(512, 320)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(vp)

	var canvas := VTV1ScreenCanvas.new()
	canvas.name = "VTV1Canvas"
	canvas.size = Vector2(512.0, 320.0)
	vp.add_child(canvas)

	var qm := QuadMesh.new()
	qm.size = screen_size
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_texture = vp.get_texture()
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	qm.material = smat

	var mi := MeshInstance3D.new()
	mi.name = "VTV1ScreenMesh"
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)

	_tv_viewport = vp
	_tv_canvas = canvas


# ==============================================================================
# SHARED ARCHITECTURAL & SCULPTED FURNITURE PRIMITIVES (Real Soft Shadows!)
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

	# Floor strictly top at Y = 0.0 (cast_shadow = false on floor & ceiling, true on walls)
	_add_box(Vector3(0.0, -floor_t * 0.5, 0.0), Vector3(w + 1.0, floor_t, d + 1.0), m_floor, true, false, "Floor")
	_add_box(Vector3(0.0, h + 0.22, 0.0), Vector3(w + 1.0, 0.44, d + 1.0), m_ceil, true, false, "Ceiling")
	_add_box(Vector3(0.0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallNorth")
	_add_box(Vector3(0.0, h * 0.5,  hd + wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallSouth")
	_add_box(Vector3(-hw - wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallWest")
	_add_box(Vector3( hw + wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallEast")

	# Wooden baseboards (phao chan tuong) & ceiling crown molding
	_add_box(Vector3(0.0, 0.065, -hd + 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(0.0, 0.065,  hd - 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(-hw + 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)

	_add_box(Vector3(0.0, h - 0.06, -hd + 0.045), Vector3(w, 0.12, 0.09), m_trim, false, false)
	_add_box(Vector3(0.0, h - 0.06,  hd - 0.045), Vector3(w, 0.12, 0.09), m_trim, false, false)
	_add_box(Vector3(-hw + 0.045, h - 0.06, 0.0), Vector3(0.09, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.045, h - 0.06, 0.0), Vector3(0.09, 0.12, d), m_trim, false, false)


func _build_exit_door(pos: Vector3, door_w: float, door_h: float, m_wood: Material, m_brass: Material) -> void:
	var m_exit_sign := InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.0)
	var m_mat := InteriorVisualUtils.make_fabric_mat(Color(0.46, 0.30, 0.18), 0.95)
	var m_panel := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.64, 0.42, 0.26), Vector3(0.6, 0.6, 0.6), 0.45, 0.62)

	# Molded wooden door frame, paneled door leaf & brass hardware
	_add_box(pos + Vector3(0.0, door_h * 0.5, 0.0), Vector3(door_w + 0.20, door_h + 0.12, 0.14), m_wood, false, true, "ExitDoorFrame")
	_add_box(pos + Vector3(0.0, door_h * 0.5, -0.045), Vector3(door_w - 0.08, door_h - 0.08, 0.06), m_wood, false, false)
	_add_box(pos + Vector3(0.0, door_h * 0.72, -0.08), Vector3(door_w * 0.66, door_h * 0.34, 0.02), m_panel, false, false)
	_add_box(pos + Vector3(0.0, door_h * 0.28, -0.08), Vector3(door_w * 0.66, door_h * 0.34, 0.02), m_panel, false, false)
	_add_box(pos + Vector3(door_w * 0.34, 1.05, -0.10), Vector3(0.045, 0.20, 0.06), m_brass, false, false)
	_add_box(pos + Vector3(0.0, 0.012, -0.50), Vector3(door_w * 0.80, 0.024, 0.56), m_mat, false, false)
	_add_box(pos + Vector3(0.0, door_h + 0.24, -0.05), Vector3(0.56, 0.17, 0.06), m_exit_sign, false, false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", pos + Vector3(0.0, 1.15, -0.35), 2.5)


func _build_sofa(pos: Vector3, yaw: float, length: float, m_wood: Material, m_cushion: Material, m_pillow: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	# Sculpted Vietnamese salon wooden frame (raised on legs for crisp floor shadow!)
	_add_box_to(n, Vector3(0.0, 0.34, 0.0), Vector3(length, 0.14, 0.78), m_wood, true, true)
	for lx: float in [-length * 0.46, length * 0.46]:
		for lz: float in [-0.34, 0.34]:
			_add_box_to(n, Vector3(lx, 0.15, lz), Vector3(0.08, 0.30, 0.08), m_wood, false, true)
	# Plush fabric seat cushion & backrest cushions
	_add_box_to(n, Vector3(0.0, 0.47, 0.04), Vector3(length - 0.18, 0.13, 0.64), m_cushion, false, true)
	_add_box_to(n, Vector3(0.0, 0.72, -0.25), Vector3(length - 0.22, 0.38, 0.14), m_cushion, false, true)
	# Carved mahogany top crest rail & slatted backrest
	_add_box_to(n, Vector3(0.0, 0.95, -0.34), Vector3(length, 0.10, 0.10), m_wood, false, true)
	_add_box_to(n, Vector3(0.0, 0.66, -0.34), Vector3(length - 0.12, 0.50, 0.07), m_wood, false, true)
	# Carved curved wooden armrests
	_add_box_to(n, Vector3(-length * 0.5 + 0.06, 0.58, 0.0), Vector3(0.12, 0.36, 0.78), m_wood, false, true)
	_add_box_to(n, Vector3( length * 0.5 - 0.06, 0.58, 0.0), Vector3(0.12, 0.36, 0.78), m_wood, false, true)
	# Decorative fabric throw pillows at corners
	if length >= 1.6:
		for px: float in [-length * 0.36, length * 0.36]:
			var pil := _add_box_to(n, Vector3(px, 0.64, -0.06), Vector3(0.32, 0.28, 0.12), m_pillow, false, false)
			pil.rotation.y = 0.22 if px < 0.0 else -0.22
	else:
		_add_box_to(n, Vector3(0.0, 0.62, -0.10), Vector3(0.32, 0.24, 0.11), m_pillow, false, false)


func _build_armchair(pos: Vector3, yaw: float, m_wood: Material, m_cushion: Material, m_pillow: Material) -> void:
	_build_sofa(pos, yaw, 0.88, m_wood, m_cushion, m_pillow)


func _build_chair(pos: Vector3, yaw: float, m_wood: Material, m_seat: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), m_seat, true, true)
	# Backrest uprights + top rail + vertical slats
	_add_box_to(n, Vector3(-0.19, 0.74, 0.20), Vector3(0.05, 0.58, 0.05), m_wood, false, true)
	_add_box_to(n, Vector3( 0.19, 0.74, 0.20), Vector3(0.05, 0.58, 0.05), m_wood, false, true)
	_add_box_to(n, Vector3( 0.00, 0.99, 0.20), Vector3(0.44, 0.08, 0.05), m_wood, false, true)
	_add_box_to(n, Vector3( 0.00, 0.72, 0.20), Vector3(0.18, 0.42, 0.03), m_wood, false, false)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			_add_box_to(n, Vector3(lx, 0.22, lz), Vector3(0.05, 0.44, 0.05), m_wood, false, true)


func _build_bed(
	pos: Vector3,
	yaw: float,
	bed_w: float,
	bed_l: float,
	m_wood: Material,
	m_linen: Material,
	m_runner: Material,
	m_pillow_acc: Material,
	with_mosquito_net: bool,
	m_net: Material = null
) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	# Wooden bed frame raised on legs + plush mattress
	_add_box_to(n, Vector3(0.0, 0.26, 0.0), Vector3(bed_w, 0.24, bed_l), m_wood, true, true)
	for lx: float in [-bed_w * 0.45, bed_w * 0.45]:
		for lz: float in [-bed_l * 0.45, bed_l * 0.45]:
			_add_box_to(n, Vector3(lx, 0.08, lz), Vector3(0.09, 0.16, 0.09), m_wood, false, true)
	_add_box_to(n, Vector3(0.0, 0.48, 0.0), Vector3(bed_w - 0.08, 0.22, bed_l - 0.08), m_linen, false, true)
	# Patterned folded fabric bedspread & accent throw trim
	_add_box_to(n, Vector3(0.0, 0.60, bed_l * 0.16), Vector3(bed_w - 0.05, 0.055, bed_l * 0.58), m_runner, false, true)
	_add_box_to(n, Vector3(0.0, 0.615, -bed_l * 0.10), Vector3(bed_w - 0.04, 0.04, 0.20), m_pillow_acc, false, false)
	# Carved wooden headboard, footboard & plump pillows
	_add_box_to(n, Vector3(0.0, 0.72, -bed_l * 0.5 + 0.05), Vector3(bed_w + 0.04, 0.96, 0.10), m_wood, false, true)
	_add_box_to(n, Vector3(0.0, 0.36,  bed_l * 0.5 - 0.04), Vector3(bed_w + 0.02, 0.44, 0.08), m_wood, false, true)
	_add_box_to(n, Vector3(-bed_w * 0.24, 0.64, -bed_l * 0.34), Vector3(0.52, 0.13, 0.34), m_linen, false, false)
	_add_box_to(n, Vector3( bed_w * 0.24, 0.64, -bed_l * 0.34), Vector3(0.52, 0.13, 0.34), m_linen, false, false)
	_add_box_to(n, Vector3( 0.00, 0.65, -bed_l * 0.20), Vector3(0.46, 0.11, 0.20), m_pillow_acc, false, false)

	if with_mosquito_net:
		var post_h := 2.05
		for px: float in [-bed_w * 0.48, bed_w * 0.48]:
			for pz: float in [-bed_l * 0.48, bed_l * 0.48]:
				_add_box_to(n, Vector3(px, post_h * 0.5, pz), Vector3(0.055, post_h, 0.055), m_wood, false, false)
		_add_box_to(n, Vector3(0.0, post_h, -bed_l * 0.48), Vector3(bed_w, 0.05, 0.05), m_wood, false, false)
		_add_box_to(n, Vector3(0.0, post_h,  bed_l * 0.48), Vector3(bed_w, 0.05, 0.05), m_wood, false, false)
		_add_box_to(n, Vector3(-bed_w * 0.48, post_h, 0.0), Vector3(0.05, 0.05, bed_l), m_wood, false, false)
		_add_box_to(n, Vector3( bed_w * 0.48, post_h, 0.0), Vector3(0.05, 0.05, bed_l), m_wood, false, false)
		if m_net != null:
			_add_box_to(n, Vector3(0.0, post_h - 0.03, 0.0), Vector3(bed_w - 0.06, 0.03, bed_l - 0.06), m_net, false, false)
			_add_box_to(n, Vector3(0.0, 1.32, -bed_l * 0.46), Vector3(bed_w - 0.08, 1.38, 0.03), m_net, false, false)
			_add_box_to(n, Vector3(bed_w * 0.46, 1.32, 0.0), Vector3(0.03, 1.38, bed_l - 0.08), m_net, false, false)


func _build_nightstand(pos: Vector3, m_wood: Material, m_drawer: Material, m_gold: Material, m_lamp: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.28, 0.0), Vector3(0.52, 0.56, 0.52), m_wood, true, true)
	_add_box(pos + Vector3(-0.265, 0.36, 0.0), Vector3(0.02, 0.16, 0.40), m_drawer, false, false)
	_add_box(pos + Vector3(-0.28, 0.36, 0.0), Vector3(0.02, 0.03, 0.08), m_gold, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.65, 0.0), 0.05, 0.075, 0.18, m_gold, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.80, 0.0), 0.11, 0.16, 0.18, m_lamp, false, false)


func _build_teapot(pos: Vector3, m_porcelain: Material, m_gold: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.07, 0.0), 0.072, 0.095, 0.13, m_porcelain, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.145, 0.0), 0.048, 0.066, 0.025, m_gold, false, false)
	var spout := _add_cylinder(pos + Vector3(0.095, 0.085, 0.0), 0.012, 0.022, 0.095, m_porcelain, false, false)
	spout.rotation.z = -0.82
	_add_box(pos + Vector3(-0.09, 0.08, 0.0), Vector3(0.05, 0.09, 0.022), m_porcelain, false, false)


func _build_flower_vase(pos: Vector3, m_vase: Material, m_b1: Material, m_b2: Material, m_leaf: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.09, 0.0), 0.042, 0.068, 0.18, m_vase, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.21, 0.0), 0.052, 0.036, 0.07, m_vase, false, false)
	_add_sphere(pos + Vector3(0.0, 0.28, 0.0), 0.065, m_leaf)
	_add_sphere(pos + Vector3(-0.045, 0.34,  0.02), 0.036, m_b1)
	_add_sphere(pos + Vector3( 0.045, 0.35, -0.02), 0.036, m_b2)
	_add_sphere(pos + Vector3( 0.005, 0.38,  0.01), 0.040, m_b1)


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


func _add_sphere(pos: Vector3, radius: float, mat: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 6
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
