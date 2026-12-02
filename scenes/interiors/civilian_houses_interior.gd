extends Node3D
class_name CivilianHousesInterior

## Walkable Civilian Interiors for "Truong Sa: Chi Huy Truong" (Godot 4.7.2 Native Metal iOS 60 FPS + LightmapGI)
## Supports 7 configurable building variants via configure_variant(building_id):
##   - "guest_house"       : Nha Khach Thu Do (16m x 12m)
##   - "civilian_house_1..6": 6 distinct Vietnamese coastal family homes (11m x 9m)
##
## Shared Interior Room Contract:
##   get_building_id(), get_building_name(), configure_variant(id),
##   get_spawn_transform(), get_activity_slots(), get_interactables(),
##   trigger_room_interact(action_id).

const DEFAULT_VARIANT: String = "guest_house"

const HOUSE_PROFILES: Dictionary = {
	"civilian_house_1": {
		"name": "Nhà Dân Thị Trấn Số 1 (Gia đình Anh Minh)",
		"wall": Color(0.95, 0.92, 0.84),
		"dado": Color(0.86, 0.81, 0.70),
		"floor": Color(0.78, 0.58, 0.45),
		"wood": Color(0.38, 0.21, 0.12),
		"fabric": Color(0.76, 0.22, 0.18),
		"bedspread": Color(0.84, 0.36, 0.30),
		"mirror": 1.0,
		"meal_dish": "cá thu kho tộ, canh rau muống biển & cơm trắng dẻo thơm",
		"greeting": "Vợ chồng Anh Minh niềm nở mời Chỉ huy trưởng ngồi vào mâm cơm ấm cúng giữa biển khơi!",
	},
	"civilian_house_2": {
		"name": "Nhà Dân Thị Trấn Số 2 (Gia đình Chị Lan)",
		"wall": Color(0.83, 0.93, 0.87),
		"dado": Color(0.70, 0.84, 0.76),
		"floor": Color(0.86, 0.87, 0.81),
		"wood": Color(0.45, 0.28, 0.16),
		"fabric": Color(0.86, 0.62, 0.18),
		"bedspread": Color(0.32, 0.64, 0.52),
		"mirror": -1.0,
		"meal_dish": "cá hồng hấp gừng, dưa giá muối & canh chua cá biển",
		"greeting": "Chị Lan bưng mâm cơm nóng hổi lên bàn, cả nhà rộn ràng hỏi thăm tình hình trực chiến trên đảo!",
	},
	"civilian_house_3": {
		"name": "Nhà Dân Thị Trấn Số 3 (Gia đình Chú Hải)",
		"wall": Color(0.83, 0.90, 0.96),
		"dado": Color(0.68, 0.79, 0.89),
		"floor": Color(0.79, 0.83, 0.86),
		"wood": Color(0.34, 0.22, 0.14),
		"fabric": Color(0.18, 0.38, 0.64),
		"bedspread": Color(0.24, 0.48, 0.72),
		"mirror": 1.0,
		"meal_dish": "mực nang xào hành cần, cá nục kho tiêu & rau cải vườn đảo",
		"greeting": "Chú Hải vừa đi biển về, phấn khởi mời Chỉ huy trưởng thưởng thức đặc sản tươi ngon của ngư trường Trường Sa!",
	},
	"civilian_house_4": {
		"name": "Nhà Dân Thị Trấn Số 4 (Gia đình Cô Hoa)",
		"wall": Color(0.96, 0.87, 0.80),
		"dado": Color(0.87, 0.74, 0.65),
		"floor": Color(0.84, 0.76, 0.68),
		"wood": Color(0.44, 0.24, 0.14),
		"fabric": Color(0.78, 0.26, 0.36),
		"bedspread": Color(0.85, 0.48, 0.42),
		"mirror": -1.0,
		"meal_dish": "cá mú nấu ngót, đậu phụ rán giòn & nước rau muống dầm sấu",
		"greeting": "Cô Hoa múc thêm bát canh nóng, gửi lời chúc sức khỏe tới toàn thể cán bộ chiến sĩ trên đảo!",
	},
	"civilian_house_5": {
		"name": "Nhà Dân Thị Trấn Số 5 (Gia đình Anh Tuấn)",
		"wall": Color(0.96, 0.93, 0.79),
		"dado": Color(0.87, 0.82, 0.62),
		"floor": Color(0.85, 0.80, 0.69),
		"wood": Color(0.36, 0.19, 0.12),
		"fabric": Color(0.20, 0.54, 0.36),
		"bedspread": Color(0.78, 0.64, 0.24),
		"mirror": 1.0,
		"meal_dish": "cá bóp kho riềng, trứng rán hành & canh bí đỏ thịt bằm",
		"greeting": "Gia đình Anh Tuấn vui mừng đón Chỉ huy trưởng ghé thăm, tiếng cười nói ấm áp vang khắp gian nhà!",
	},
	"civilian_house_6": {
		"name": "Nhà Dân Thị Trấn Số 6 (Gia đình Chú Sơn)",
		"wall": Color(0.80, 0.91, 0.90),
		"dado": Color(0.64, 0.80, 0.79),
		"floor": Color(0.79, 0.84, 0.82),
		"wood": Color(0.40, 0.23, 0.15),
		"fabric": Color(0.80, 0.52, 0.16),
		"bedspread": Color(0.22, 0.56, 0.58),
		"mirror": -1.0,
		"meal_dish": "cá chim nướng muối ớt, canh cải xanh & cơm nóng thơm lừng",
		"greeting": "Chú Sơn rót chén trà nóng, kể chuyện bám biển giữ ngư trường trong bữa cơm thân mật quân dân!",
	},
}

var _building_id: String = DEFAULT_VARIANT
var _built_variant_id: String = ""
var _building_name: String = "Nhà Khách Thủ Đô"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _world_env: WorldEnvironment = null
var _lightmap_gi: LightmapGI = null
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
# INNER CLASS: Live VTV1 Broadcast 2D Canvas (Throttled ~10 Hz SubViewport)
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

		# Studio ocean-blue gradient bands
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.16, 0.34), true)
		draw_rect(Rect2(0.0, 0.0, w, 40.0), Color(0.08, 0.22, 0.48), true)
		draw_rect(Rect2(0.0, 40.0, w, 3.0), Color(0.95, 0.78, 0.18), true)

		# Live weather & archipelago radar panel (left half)
		draw_rect(Rect2(14.0, 52.0, 174.0, 146.0), Color(0.04, 0.26, 0.44), true)
		draw_rect(Rect2(14.0, 52.0, 174.0, 146.0), Color(0.32, 0.68, 0.92, 0.7), false, 1.5)

		# Animated ocean waves inside weather map
		for wi in range(5):
			var wy := 82.0 + float(wi) * 24.0
			var shift := fmod(anim_time * 28.0 + float(wi) * 19.0, 150.0)
			var wx0 := 22.0 + shift * 0.4
			draw_line(
				Vector2(wx0, wy),
				Vector2(minf(wx0 + 46.0, 180.0), wy),
				Color(0.45, 0.82, 0.98, 0.45),
				2.0
			)

		# Truong Sa archipelago golden marker + pulsing radar ring
		var island_pt := Vector2(118.0, 126.0)
		var pulse_r := 8.0 + fmod(anim_time * 18.0, 26.0)
		var pulse_a := clampf(1.0 - (pulse_r - 8.0) / 26.0, 0.0, 1.0)
		draw_arc(island_pt, pulse_r, 0.0, TAU, 20, Color(1.0, 0.88, 0.25, pulse_a), 2.0)
		draw_circle(island_pt, 5.5, Color(0.95, 0.22, 0.16))
		draw_circle(island_pt, 2.5, Color(1.0, 0.90, 0.18))
		draw_string(font, Vector2(24.0, 72.0), "DỰ BÁO BIỂN ĐÔNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.96, 1.0))
		draw_string(font, Vector2(68.0, 150.0), "TRƯỜNG SA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.94, 0.55))
		draw_string(font, Vector2(22.0, 188.0), weather_temp, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.95, 0.88))

		# Right broadcast studio graphic: Vietnamese flag ribbon & news headline card
		draw_rect(Rect2(198.0, 52.0, 172.0, 146.0), Color(0.09, 0.20, 0.40), true)
		draw_rect(Rect2(198.0, 52.0, 172.0, 26.0), Color(0.76, 0.12, 0.14), true)
		draw_string(font, Vector2(208.0, 70.0), "BẢN TIN BIỂN ĐẢO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.96, 0.82))
		draw_string(font, Vector2(206.0, 100.0), "Trường Sa Lớn hôm nay:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.76, 0.90, 1.0))
		draw_string(font, Vector2(206.0, 122.0), "Thời tiết: " + weather_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.95, 0.62))
		draw_string(font, Vector2(206.0, 146.0), "Tầm nhìn xa > 10 km", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.95, 0.98))
		draw_string(font, Vector2(206.0, 168.0), "Quân dân vững tay chèo", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.66, 0.96, 0.78))
		draw_string(font, Vector2(206.0, 188.0), "Giờ phát sóng: " + clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.80, 0.86, 0.94))

		# Top bar: VTV1 HD logo badge + live red dot + clock
		draw_rect(Rect2(14.0, 8.0, 88.0, 24.0), Color(0.82, 0.10, 0.12), true)
		draw_string(font, Vector2(22.0, 25.0), "VTV1 HD", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 1.0, 1.0))
		var live_alpha := 0.45 + 0.55 * absf(sin(anim_time * 3.2))
		draw_circle(Vector2(118.0, 20.0), 4.5, Color(1.0, 0.25, 0.20, live_alpha))
		draw_string(font, Vector2(128.0, 25.0), "TRỰC TIẾP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.96, 0.98))
		draw_string(font, Vector2(w - 68.0, 25.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.92, 0.52))

		# Bottom red-and-white scrolling news ticker bar
		draw_rect(Rect2(0.0, h - 42.0, w, 42.0), Color(0.74, 0.09, 0.11), true)
		draw_rect(Rect2(0.0, h - 42.0, w, 3.0), Color(1.0, 0.86, 0.22), true)
		var scroll_px := fmod(anim_time * 46.0, 760.0)
		draw_string(
			font,
			Vector2(w - scroll_px, h - 15.0),
			ticker_text + ticker_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			14,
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

	for fan in _ceiling_fans:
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
		"family_meal":
			var prof: Dictionary = HOUSE_PROFILES.get(_building_id, HOUSE_PROFILES["civilian_house_1"])
			var dish: String = prof["meal_dish"]
			var greet: String = prof["greeting"]
			result["toast"] = "%s Mâm cơm có %s (+35 Thể lực)." % [greet, dish]
			result["stamina_delta"] = 35.0
			result["buff_name"] = "Ấm tình quân dân"
		_:
			result["toast"] = "Đã kiểm tra khu vực %s." % _building_name

	return result


# ==============================================================================
# VARIANT ORCHESTRATION & CLEAN TEARDOWN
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

	if _building_id == "guest_house":
		_building_name = "Nhà Khách Thủ Đô"
		_build_guest_house()
	else:
		var prof: Dictionary = HOUSE_PROFILES.get(_building_id, HOUSE_PROFILES["civilian_house_1"])
		_building_name = prof["name"]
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
			canvas.clock_str = _game_state.get_time_string()
			canvas.weather_label = _game_state.get_weather_label_vi()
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

	_configure_interior_environment(Color(0.98, 0.93, 0.84), 0.64, Color(0.18, 0.15, 0.12))

	var m_floor := _mat("gh_floor", Color(0.89, 0.85, 0.78), 0.58)
	var m_wall := _mat("gh_wall", Color(0.95, 0.92, 0.85), 0.78)
	var m_ceil := _mat("gh_ceil", Color(0.97, 0.96, 0.92), 0.82)
	var m_wood := _mat("gh_wood", Color(0.36, 0.20, 0.11), 0.62)
	var m_wood_light := _mat("gh_wood_light", Color(0.54, 0.35, 0.20), 0.65)
	var m_carpet := _mat("gh_carpet", Color(0.68, 0.13, 0.14), 0.92)
	var m_gold := _mat("gh_gold", Color(0.92, 0.76, 0.24), 0.36, 0.45)
	var m_linen := _mat("gh_linen", Color(0.96, 0.97, 0.98), 0.86)
	var m_runner_navy := _mat("gh_runner_navy", Color(0.16, 0.30, 0.52), 0.85)
	var m_cushion := _mat("gh_cushion", Color(0.74, 0.18, 0.16), 0.88)
	var m_porcelain := _mat("gh_porcelain", Color(0.94, 0.96, 0.98), 0.24)
	var m_leaf := _mat("gh_leaf", Color(0.20, 0.52, 0.24), 0.80)
	var m_glass := _mat("gh_mirror", Color(0.66, 0.78, 0.84), 0.12, 0.55)
	var m_lamp_warm := _emissive_mat("gh_lamp", Color(1.0, 0.95, 0.82), Color(1.0, 0.90, 0.68), 2.1)
	var m_win_day := _emissive_mat("gh_win", Color(0.86, 0.94, 0.98), Color(0.82, 0.93, 1.0), 0.85)

	# 1. Sealed Room Shell (Floor strictly at Y = 0.0, collision_layer = 1)
	_build_room_shell(room_w, room_d, room_h, m_floor, m_wall, m_ceil, m_wood)

	# Ceremonial crimson entrance carpet & wooden wainscoting panels
	_add_box(Vector3(0.0, 0.012, 1.4), Vector3(2.2, 0.024, 8.2), m_carpet, false, false)
	_add_box(Vector3(-1.12, 0.014, 1.4), Vector3(0.08, 0.024, 8.2), m_gold, false, false)
	_add_box(Vector3( 1.12, 0.014, 1.4), Vector3(0.08, 0.024, 8.2), m_gold, false, false)

	# Sunlit frosted sea-breeze windows along West & East walls
	for wz in [-3.4, 0.6, 3.8]:
		_add_window_panel(Vector3(-hw + 0.05, 2.05, wz), Vector3(0.08, 1.45, 1.85), m_wood, m_win_day)
	for wz in [-3.8, 2.6]:
		_add_window_panel(Vector3(hw - 0.05, 2.05, wz), Vector3(0.08, 1.45, 1.85), m_wood, m_win_day)

	# 2. SpawnPoint & Exit Door (South wall center, SpawnPoint 2.15m clear inward)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.15))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.75, 2.30, m_wood, m_gold)

	# 3. North Reception Desk & Guestbook ("guest_register")
	var desk_z := -3.85
	_add_box(Vector3(0.0, 0.52, desk_z), Vector3(4.8, 1.04, 0.82), m_wood, true, true)
	_add_box(Vector3(0.0, 1.06, desk_z), Vector3(5.0, 0.07, 0.96), m_wood_light, false, true)
	_add_box(Vector3(0.0, 0.54, desk_z + 0.42), Vector3(4.3, 0.10, 0.04), m_gold, false, false)
	# Side wings of reception counter
	_add_box(Vector3(-2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.10), m_wood, true, true)
	_add_box(Vector3( 2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.10), m_wood, true, true)
	# Open crimson guestbook + brass reception bell + mini desk flag
	_add_box(Vector3(-0.35, 1.12, desk_z + 0.08), Vector3(0.56, 0.04, 0.38), m_carpet, false, false)
	_add_box(Vector3(-0.35, 1.145, desk_z + 0.08), Vector3(0.50, 0.02, 0.33), m_linen, false, false)
	_add_cylinder(Vector3(0.55, 1.14, desk_z + 0.14), 0.06, 0.08, 0.07, m_gold, false, false)
	_add_cylinder(Vector3(1.45, 1.24, desk_z - 0.10), 0.014, 0.014, 0.34, m_gold, false, false)
	_add_box(Vector3(1.56, 1.34, desk_z - 0.10), Vector3(0.22, 0.14, 0.02), m_carpet, false, false)
	_add_box(Vector3(1.56, 1.34, desk_z - 0.088), Vector3(0.06, 0.06, 0.01), m_gold, false, false)
	# Reception chair behind desk (facing South +Z toward guests)
	_build_chair(Vector3(0.0, 0.0, desk_z - 0.95), PI, m_wood, m_cushion)

	# Ceremonial wall crest & 4 Framed Photos of Hanoi & Truong Sa along North wall
	_add_box(Vector3(0.0, 2.45, -hd + 0.06), Vector3(4.2, 0.72, 0.08), m_carpet, false, false)
	_add_box(Vector3(0.0, 2.45, -hd + 0.09), Vector3(4.0, 0.58, 0.03), m_gold, false, false)
	_add_box(Vector3(0.0, 2.45, -hd + 0.105), Vector3(3.86, 0.46, 0.02), m_carpet, false, false)
	var crest_emblem := _add_cylinder(Vector3(0.0, 2.45, -hd + 0.125), 0.16, 0.16, 0.03, m_gold, false, false)
	crest_emblem.rotation.x = PI * 0.5
	# Framed art pieces: Hanoi (Hoan Kiem / Van Mieu) on West-North, Truong Sa (Sovereignty Marker / Lighthouse) on East-North
	_build_framed_photo(Vector3(-4.5, 2.15, -hd + 0.06), Vector2(1.45, 1.05), m_gold, Color(0.76, 0.24, 0.18), Color(0.24, 0.54, 0.42))
	_build_framed_photo(Vector3(-2.6, 2.15, -hd + 0.06), Vector2(1.25, 0.95), m_gold, Color(0.86, 0.64, 0.22), Color(0.18, 0.42, 0.62))
	_build_framed_photo(Vector3( 2.6, 2.15, -hd + 0.06), Vector2(1.25, 0.95), m_gold, Color(0.14, 0.48, 0.74), Color(0.92, 0.88, 0.78))
	_build_framed_photo(Vector3( 4.5, 2.15, -hd + 0.06), Vector2(1.45, 1.05), m_gold, Color(0.12, 0.36, 0.66), Color(0.95, 0.76, 0.24))

	_register_interactable("guest_register", "[E] 📒 Ký Sổ Lưu Niệm Đoàn Công Tác Đất Liền", Vector3(0.0, 1.10, desk_z + 0.25), 2.8)
	_register_activity_slot("reception", "reception", Vector3(0.0, 0.0, desk_z - 1.05), PI)

	# 4. West Wing: Reception Tea Salon ("brew_tea", stamina_delta = 30.0)
	# Long carved wooden sofa along West wall (backrest against -X wall, facing East +X)
	_build_sofa(Vector3(-6.65, 0.0, 0.8), PI * 0.5, 2.45, m_wood, m_cushion)
	# Two facing carved armchairs (North faces South +Z; South faces North -Z)
	_build_armchair(Vector3(-4.85, 0.0, -1.25), 0.0, m_wood, m_cushion)
	_build_armchair(Vector3(-4.85, 0.0,  2.85), PI, m_wood, m_cushion)
	# Carved coffee table with Lotus Tea Set
	var tea_pos := Vector3(-4.90, 0.0, 0.80)
	_add_box(tea_pos + Vector3(0.0, 0.46, 0.0), Vector3(1.15, 0.08, 1.65), m_wood_light, true, true)
	for lx in [-0.48, 0.48]:
		for lz in [-0.72, 0.72]:
			_add_box(tea_pos + Vector3(lx, 0.22, lz), Vector3(0.08, 0.44, 0.08), m_wood, false, true)
	# Lacquer tea tray + lotus porcelain teapot + 4 cups + lotus box
	_add_box(tea_pos + Vector3(0.0, 0.515, 0.0), Vector3(0.62, 0.03, 0.82), m_carpet, false, false)
	_add_cylinder(tea_pos + Vector3(-0.08, 0.61, 0.0), 0.08, 0.11, 0.16, m_porcelain, false, false)
	_add_cylinder(tea_pos + Vector3(-0.08, 0.70, 0.0), 0.05, 0.07, 0.03, m_gold, false, false)
	for cup_off in [Vector3(0.14, 0.56, -0.18), Vector3(0.14, 0.56, -0.02), Vector3(0.14, 0.56, 0.14), Vector3(-0.10, 0.56, 0.24)]:
		_add_cylinder(tea_pos + cup_off, 0.036, 0.030, 0.06, m_porcelain, false, false)
	# Potted ornamental plant in SW corner
	_build_potted_plant(Vector3(-7.05, 0.0, 4.75), m_wood_light, m_leaf)
	_build_potted_plant(Vector3(-7.05, 0.0, -4.85), m_wood_light, m_leaf)

	_register_interactable("brew_tea", "[E] 🍵 Pha Trà Sen Tây Hồ tiếp đoàn (+30 Thể lực)", tea_pos + Vector3(0.0, 0.75, 0.0), 2.8)
	_register_activity_slot("sit_tea", "sit_tea", Vector3(-5.85, 0.0, 0.80), -PI * 0.5)

	# 5. East Wing: 2 Guest Sleeping Alcoves + Wardrobe ("sleep_bed", "wardrobe_4_outfits")
	# Decorative slatted mahogany divider pillar between Alcove 1 & Alcove 2 (leaves wide 2.5m+ openings!)
	_add_box(Vector3(3.15, 1.45, -0.70), Vector3(0.24, 2.90, 1.50), m_wood, true, true)
	for sy in [0.55, 1.15, 1.75, 2.35]:
		_add_box(Vector3(3.15, sy, -0.70), Vector3(0.28, 0.06, 1.32), m_gold, false, false)

	# Alcove 1 (NE) Guest Bed
	_build_bed(Vector3(6.20, 0.0, -4.00), -PI * 0.5, 1.55, 2.15, m_wood, m_linen, m_carpet, false)
	_build_nightstand(Vector3(7.15, 0.0, -2.55), m_wood, m_lamp_warm)
	_register_activity_slot("sleep_1", "sleep", Vector3(4.55, 0.0, -4.00), -PI * 0.5)

	# Alcove 2 (SE) Guest Bed
	_build_bed(Vector3(6.20, 0.0, 2.60), -PI * 0.5, 1.55, 2.15, m_wood, m_linen, m_runner_navy, false)
	_build_nightstand(Vector3(7.15, 0.0, 1.15), m_wood, m_lamp_warm)
	_register_activity_slot("sleep_2", "sleep", Vector3(4.55, 0.0, 2.60), -PI * 0.5)
	_register_interactable("sleep_bed", "[E] 🛏️ Nghỉ ngơi tại Phòng Khách (Chọn giờ ngủ)", Vector3(5.35, 0.80, 2.60), 3.0)

	# Tall Mahogany Wardrobe with Brass Handles & Inset Mirror along East center wall
	var ward_pos := Vector3(7.35, 0.0, -0.70)
	_add_box(ward_pos + Vector3(0.0, 1.12, 0.0), Vector3(0.76, 2.24, 1.85), m_wood, true, true)
	_add_box(ward_pos + Vector3(-0.39, 1.18, -0.44), Vector3(0.04, 1.75, 0.74), m_wood_light, false, false)
	_add_box(ward_pos + Vector3(-0.39, 1.18,  0.44), Vector3(0.04, 1.75, 0.74), m_glass, false, false)
	_add_box(ward_pos + Vector3(-0.41, 1.12, -0.08), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_add_box(ward_pos + Vector3(-0.41, 1.12,  0.08), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_register_interactable("wardrobe_4_outfits", "[E] 👔 Mở Tủ Trang Phục (4 Bộ Quân Phục & Thường Phục)", ward_pos + Vector3(-0.55, 1.10, 0.0), 2.7)

	# 6. Spinning Ceiling Fan & Cozy Non-Shadow Baked Indoor Lighting
	_build_ceiling_fan(Vector3(0.0, room_h - 0.32, 0.2), m_wood, m_gold, m_lamp_warm)
	_add_indoor_light(Vector3( 0.0, room_h - 0.55,  0.2), Color(1.0, 0.92, 0.78), 1.38, 20.0, m_lamp_warm, false)
	_add_indoor_light(Vector3(-4.8, room_h - 0.55,  0.6), Color(1.0, 0.89, 0.72), 1.10, 16.0, m_lamp_warm, true)
	_add_indoor_light(Vector3( 5.0, room_h - 0.55, -0.6), Color(1.0, 0.90, 0.75), 1.10, 16.0, m_lamp_warm, true)


# ==============================================================================
# VARIANTS 2..7: 6 NHA DAN THI TRAN ("civilian_house_1..6", 11m x 9m x 3.4m)
# ==============================================================================
func _build_civilian_house(prof: Dictionary) -> void:
	var room_w := 11.0
	var room_d := 9.0
	var room_h := 3.4
	var hw := room_w * 0.5
	var hd := room_d * 0.5
	var m: float = prof["mirror"]  # +1.0 or -1.0 for architectural layout variation

	var wall_col: Color = prof["wall"]
	var dado_col: Color = prof["dado"]
	var floor_col: Color = prof["floor"]
	var wood_col: Color = prof["wood"]
	var fab_col: Color = prof["fabric"]
	var bed_col: Color = prof["bedspread"]

	_configure_interior_environment(wall_col.lerp(Color(1.0, 0.95, 0.86), 0.55), 0.62, Color(0.16, 0.14, 0.12))

	var m_floor := _mat("ch_floor", floor_col, 0.68)
	var m_wall := _mat("ch_wall", wall_col, 0.78)
	var m_dado := _mat("ch_dado", dado_col, 0.72)
	var m_ceil := _mat("ch_ceil", Color(0.96, 0.96, 0.94), 0.84)
	var m_wood := _mat("ch_wood", wood_col, 0.62)
	var m_wood_l := _mat("ch_wood_l", wood_col.lightened(0.24), 0.66)
	var m_fab := _mat("ch_fab", fab_col, 0.88)
	var m_bed := _mat("ch_bed", bed_col, 0.86)
	var m_white := _mat("ch_white", Color(0.95, 0.96, 0.96), 0.82)
	var m_gold := _mat("ch_gold", Color(0.92, 0.76, 0.22), 0.36, 0.45)
	var m_steel := _mat("ch_steel", Color(0.76, 0.80, 0.84), 0.30, 0.60)
	var m_black := _mat("ch_black", Color(0.10, 0.11, 0.13), 0.45)
	var m_granite := _mat("ch_granite", Color(0.32, 0.35, 0.38), 0.42)
	var m_net_sheer := _transparent_mat("ch_net", Color(0.96, 0.98, 1.0, 0.34))
	var m_lamp_warm := _emissive_mat("ch_lamp", Color(1.0, 0.95, 0.82), Color(1.0, 0.88, 0.65), 2.0)
	var m_candle_red := _emissive_mat("ch_candle", Color(1.0, 0.24, 0.14), Color(1.0, 0.28, 0.12), 2.8)
	var m_win_day := _emissive_mat("ch_win", Color(0.86, 0.95, 1.0), Color(0.82, 0.93, 1.0), 0.85)
	var m_food_fish := _mat("ch_fish", Color(0.56, 0.26, 0.10), 0.50)
	var m_food_veg := _mat("ch_veg", Color(0.18, 0.56, 0.22), 0.78)

	# 1. Sealed Room Shell + Lower Painted Dado Strip
	_build_room_shell(room_w, room_d, room_h, m_floor, m_wall, m_ceil, m_wood)
	# Lower wall wainscot/dado color accent
	_add_box(Vector3(0.0, 0.52, -hd + 0.02), Vector3(room_w - 0.1, 1.04, 0.04), m_dado, false, false)
	_add_box(Vector3(-hw + 0.02, 0.52, 0.0), Vector3(0.04, 1.04, room_d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.02, 0.52, 0.0), Vector3(0.04, 1.04, room_d - 0.1), m_dado, false, false)

	# Coastal windows
	_add_window_panel(Vector3(-hw + 0.05, 1.85,  0.8), Vector3(0.08, 1.25, 1.65), m_wood, m_win_day)
	_add_window_panel(Vector3( hw - 0.05, 1.85, -1.6), Vector3(0.08, 1.25, 1.45), m_wood, m_win_day)
	_add_window_panel(Vector3( hw - 0.05, 1.85,  2.4), Vector3(0.08, 1.25, 1.45), m_wood, m_win_day)

	# 2. SpawnPoint & Exit Door (1.95m clear of South wall, wide unobstructed center)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.35, 2.20, m_wood, m_gold)

	# 3. Family Ancestral Altar (Ban Tho Gia Tien — North Wall Center)
	var altar_pos := Vector3(-0.35 * m, 0.0, -hd + 0.42)
	_add_box(altar_pos + Vector3(0.0, 0.62, 0.0), Vector3(1.55, 1.24, 0.58), m_wood, true, true)
	_add_box(altar_pos + Vector3(0.0, 1.26, 0.0), Vector3(1.66, 0.06, 0.66), m_wood_l, false, true)
	# Red-gold altar cloth drape
	_add_box(altar_pos + Vector3(0.0, 1.08, 0.30), Vector3(1.38, 0.34, 0.03), m_fab, false, false)
	_add_box(altar_pos + Vector3(0.0, 1.08, 0.32), Vector3(0.45, 0.22, 0.02), m_gold, false, false)
	# Brass incense bowl (bat huong) + 3 glowing incense tips
	_add_cylinder(altar_pos + Vector3(0.0, 1.38, 0.08), 0.11, 0.08, 0.18, m_gold, false, false)
	for ix in [-0.03, 0.0, 0.03]:
		_add_cylinder(altar_pos + Vector3(ix, 1.54, 0.08), 0.006, 0.006, 0.18, m_wood_l, false, false)
		_add_box(altar_pos + Vector3(ix, 1.63, 0.08), Vector3(0.018, 0.018, 0.018), m_candle_red, false, false)
	# Twin warm red altar candles (den tho do)
	for cx in [-0.56, 0.56]:
		_add_cylinder(altar_pos + Vector3(cx, 1.41, 0.02), 0.04, 0.06, 0.22, m_gold, false, false)
		_add_cylinder(altar_pos + Vector3(cx, 1.58, 0.02), 0.038, 0.032, 0.14, m_candle_red, false, false)
	# Fruit plate & calligraphy scroll above altar
	_add_cylinder(altar_pos + Vector3(0.32, 1.33, 0.06), 0.14, 0.09, 0.06, m_wood_l, false, false)
	_add_box(altar_pos + Vector3(0.32, 1.39, 0.06), Vector3(0.14, 0.09, 0.14), m_food_veg, false, false)
	_add_box(Vector3(-0.35 * m, 2.38, -hd + 0.06), Vector3(1.85, 0.44, 0.06), m_fab, false, false)
	_add_box(Vector3(-0.35 * m, 2.38, -hd + 0.085), Vector3(1.68, 0.30, 0.02), m_gold, false, false)

	# 4. Carved Dark-Wood Living Room Table & Chairs (Ban Ghe Go)
	var sofa_x := -4.75 * m
	var sofa_yaw := PI * 0.5 if m > 0.0 else -PI * 0.5
	_build_sofa(Vector3(sofa_x, 0.0, 0.55), sofa_yaw, 2.05, m_wood, m_fab)
	var tbl_x := -3.55 * m
	_add_box(Vector3(tbl_x, 0.46, 0.55), Vector3(0.76, 0.07, 1.25), m_wood_l, true, true)
	for lx in [-0.30, 0.30]:
		for lz in [-0.52, 0.52]:
			_add_box(Vector3(tbl_x + lx, 0.22, 0.55 + lz), Vector3(0.06, 0.44, 0.06), m_wood, false, true)
	# Porcelain teapot & cups on living table
	_add_cylinder(Vector3(tbl_x, 0.55, 0.45), 0.06, 0.08, 0.12, m_white, false, false)
	_add_cylinder(Vector3(tbl_x + 0.15 * m, 0.53, 0.72), 0.03, 0.026, 0.055, m_white, false, false)
	_add_cylinder(Vector3(tbl_x - 0.12 * m, 0.53, 0.72), 0.03, 0.026, 0.055, m_white, false, false)
	# Two carved wooden armchairs (North faces South +Z; South faces North -Z)
	_build_armchair(Vector3(tbl_x, 0.0, -0.78), 0.0, m_wood, m_fab)
	_build_armchair(Vector3(tbl_x, 0.0,  1.88), PI, m_wood, m_fab)
	_register_activity_slot("watch_tv", "watch_tv", Vector3(-4.05 * m, 0.0, 0.55), 0.0)

	# 5. Live VTV1 Broadcast TV (SubViewport 384x256, throttled 10 Hz)
	var tv_x := -3.45 * m
	var tv_z := -hd + 0.46
	_add_box(Vector3(tv_x, 0.32, tv_z), Vector3(1.55, 0.64, 0.46), m_wood, true, true)
	_add_box(Vector3(tv_x, 0.66, tv_z), Vector3(1.62, 0.04, 0.50), m_wood_l, false, false)
	# Set-top receiver box
	_add_box(Vector3(tv_x - 0.38 * m, 0.71, tv_z + 0.08), Vector3(0.32, 0.06, 0.20), m_black, false, false)
	# Flat-screen TV bezel & stand
	_add_box(Vector3(tv_x, 0.76, tv_z), Vector3(0.14, 0.22, 0.08), m_black, false, false)
	_add_box(Vector3(tv_x, 1.24, tv_z), Vector3(1.42, 0.86, 0.07), m_black, false, true)
	_build_vtv1_screen(Vector3(tv_x, 1.24, tv_z + 0.045), Vector2(1.32, 0.76))

	# 6. Family Dining Table with Meal Tray (Mam Com Gia Dinh — "family_meal", +35 stamina)
	var dine_pos := Vector3(1.45 * m, 0.0, -1.55)
	_add_box(dine_pos + Vector3(0.0, 0.73, 0.0), Vector3(1.40, 0.06, 1.00), m_wood_l, true, true)
	_add_box(dine_pos + Vector3(0.0, 0.765, 0.0), Vector3(1.10, 0.012, 0.42), m_fab, false, false)
	for lx in [-0.60, 0.60]:
		for lz in [-0.40, 0.40]:
			_add_box(dine_pos + Vector3(lx, 0.36, lz), Vector3(0.07, 0.72, 0.07), m_wood, false, true)
	# 4 neat wooden dining chairs around table
	_build_chair(dine_pos + Vector3(-0.36, 0.0, -0.68), PI, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3( 0.36, 0.0, -0.68), PI, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3(-0.36, 0.0,  0.68), 0.0, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3( 0.36, 0.0,  0.68), 0.0, m_wood, m_wood_l)
	# Authentic Vietnamese stainless meal tray (mam com): rice pot, braised fish clay pot, soup bowl, 4 rice bowls
	_add_cylinder(dine_pos + Vector3(0.0, 0.785, 0.0), 0.40, 0.38, 0.03, m_steel, false, false)
	_add_cylinder(dine_pos + Vector3(-0.18, 0.86, -0.06), 0.11, 0.10, 0.13, m_white, false, false)  # Rice pot
	_add_cylinder(dine_pos + Vector3( 0.15, 0.84, -0.08), 0.10, 0.08, 0.09, m_food_fish, false, false)  # Braised fish
	_add_cylinder(dine_pos + Vector3( 0.02, 0.84,  0.14), 0.11, 0.08, 0.08, m_food_veg, false, false)  # Sea veggie soup
	for b_off in [Vector3(-0.28, 0.82, 0.22), Vector3(0.28, 0.82, 0.22), Vector3(-0.28, 0.82, -0.26), Vector3(0.28, 0.82, -0.26)]:
		_add_cylinder(dine_pos + b_off, 0.055, 0.035, 0.055, m_white, false, false)

	_register_interactable("family_meal", "[E] 🍚 Thăm hỏi & Dùng bữa cùng gia đình (+35 Thể lực)", dine_pos + Vector3(0.0, 0.90, 0.0), 2.7)
	_register_activity_slot("eat_dinner", "eat_dinner", dine_pos + Vector3(0.0, 0.0, 0.98), 0.0)

	# 7. Compact Kitchen Counter & Stove (NE/NW corner)
	var k_wall_x := (hw - 0.42) * m
	_add_box(Vector3(4.05 * m, 0.42, -hd + 0.42), Vector3(2.65, 0.84, 0.68), m_white, true, true)
	_add_box(Vector3(4.05 * m, 0.86, -hd + 0.42), Vector3(2.70, 0.05, 0.72), m_granite, false, false)
	_add_box(Vector3(k_wall_x, 0.42, -2.95), Vector3(0.68, 0.84, 2.20), m_white, true, true)
	_add_box(Vector3(k_wall_x, 0.86, -2.95), Vector3(0.72, 0.05, 2.24), m_granite, false, false)
	# Twin-burner gas stove + stainless cooking pot
	_add_box(Vector3(k_wall_x, 0.93, -3.25), Vector3(0.46, 0.10, 0.74), m_steel, false, false)
	_add_cylinder(Vector3(k_wall_x, 0.99, -3.42), 0.11, 0.11, 0.02, m_black, false, false)
	_add_cylinder(Vector3(k_wall_x, 1.07, -3.05), 0.12, 0.12, 0.14, m_steel, false, false)
	# Kitchen sink + wall cabinet
	_add_box(Vector3(3.65 * m, 0.89, -hd + 0.42), Vector3(0.62, 0.03, 0.44), m_steel, false, false)
	_add_box(Vector3(4.05 * m, 1.85, -hd + 0.25), Vector3(2.20, 0.65, 0.36), m_wood_l, false, true)
	# Compact coastal fridge
	_add_box(Vector3((hw - 0.45) * m, 0.78, -1.42), Vector3(0.66, 1.56, 0.66), m_white, true, true)
	_register_activity_slot("cook", "cook", Vector3(3.95 * m, 0.0, -3.15), -PI * 0.5 if m > 0.0 else PI * 0.5)

	# 8. Cozy Bedroom Nook with Bed & Mosquito-Net Frame (SE/SW corner)
	var bed_pos := Vector3(4.15 * m, 0.0, 2.65)
	var bed_yaw := -PI * 0.5 if m > 0.0 else PI * 0.5
	_build_bed(bed_pos, bed_yaw, 1.55, 2.05, m_wood, m_white, m_bed, true, m_net_sheer)
	# Partial decorative bedroom curtain divider (leaves > 2.4m walk-in space from center!)
	_add_box(Vector3(4.35 * m, 1.35, 0.45), Vector3(2.00, 2.70, 0.14), m_wood_l, true, true)
	_register_activity_slot("sleep", "sleep", Vector3(2.85 * m, 0.0, 2.65), bed_yaw)

	# 9. Children's Wooden Study Desk with Open Notebook & Warm Study Lamp (SW/SE corner)
	var desk_pos := Vector3(-3.85 * m, 0.0, hd - 0.52)
	_add_box(desk_pos + Vector3(0.0, 0.71, 0.0), Vector3(1.30, 0.06, 0.62), m_wood_l, true, true)
	for lx in [-0.58, 0.58]:
		for lz in [-0.24, 0.24]:
			_add_box(desk_pos + Vector3(lx, 0.35, lz), Vector3(0.06, 0.70, 0.06), m_wood, false, true)
	_build_chair(desk_pos + Vector3(0.0, 0.0, -0.58), PI, m_wood, m_wood_l)
	# Open notebook, stack of books & warm glowing desk lamp
	_add_box(desk_pos + Vector3(-0.08 * m, 0.755, 0.0), Vector3(0.36, 0.02, 0.26), m_white, false, false)
	_add_box(desk_pos + Vector3(-0.44 * m, 0.79, 0.10), Vector3(0.24, 0.09, 0.18), m_fab, false, false)
	_add_cylinder(desk_pos + Vector3(0.44 * m, 0.77, 0.14), 0.07, 0.08, 0.04, m_steel, false, false)
	_add_cylinder(desk_pos + Vector3(0.44 * m, 0.94, 0.14), 0.015, 0.015, 0.30, m_steel, false, false)
	_add_cylinder(desk_pos + Vector3(0.40 * m, 1.08, 0.10), 0.07, 0.11, 0.12, m_lamp_warm, false, false)
	# Wall bookshelf above study desk
	_add_box(Vector3(-3.85 * m, 1.65, hd - 0.16), Vector3(1.25, 0.05, 0.24), m_wood_l, false, false)
	_add_box(Vector3(-4.15 * m, 1.78, hd - 0.16), Vector3(0.22, 0.22, 0.16), m_bed, false, false)
	_add_box(Vector3(-3.82 * m, 1.76, hd - 0.16), Vector3(0.18, 0.18, 0.16), m_gold, false, false)
	_register_activity_slot("study", "study", Vector3(-3.85 * m, 0.0, hd - 1.25), PI)

	# 10. Spinning Wooden Ceiling Fan & 2 Cozy Non-Shadow Baked Lights
	_build_ceiling_fan(Vector3(0.0, room_h - 0.30, 0.0), m_wood, m_gold, m_lamp_warm)
	_add_indoor_light(Vector3(0.0, room_h - 0.48, -0.35), Color(1.0, 0.92, 0.76), 1.35, 16.0, m_lamp_warm, false)
	_add_indoor_light(Vector3(2.4 * m, room_h - 0.50, 2.0), Color(1.0, 0.87, 0.70), 0.90, 14.0, m_lamp_warm, true)


# ==============================================================================
# SUBVIEWPORT VTV1 TV BUILDER (Compact 384x256, Zero Leaks)
# ==============================================================================
func _build_vtv1_screen(pos: Vector3, screen_size: Vector2) -> void:
	var vp := SubViewport.new()
	vp.name = "VTV1SubViewport"
	vp.size = Vector2i(384, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(vp)

	var canvas := VTV1ScreenCanvas.new()
	canvas.name = "VTV1Canvas"
	canvas.size = Vector2(384.0, 256.0)
	vp.add_child(canvas)

	var qm := QuadMesh.new()
	qm.size = screen_size
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_texture = vp.get_texture()
	qm.material = smat

	var mi := MeshInstance3D.new()
	mi.name = "VTV1ScreenMesh"
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_room_root.add_child(mi)

	_tv_viewport = vp
	_tv_canvas = canvas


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

	# Floor strictly top at Y = 0.0 (oversized +1.0m to seal all corners)
	_add_box(Vector3(0.0, -floor_t * 0.5, 0.0), Vector3(w + 1.0, floor_t, d + 1.0), m_floor, true, true, "Floor")
	# Ceiling underside at Y = h
	_add_box(Vector3(0.0, h + 0.22, 0.0), Vector3(w + 1.0, 0.44, d + 1.0), m_ceil, true, true, "Ceiling")
	# 4 Overlapping Sealed Walls (collision_layer = 1)
	_add_box(Vector3(0.0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallNorth")
	_add_box(Vector3(0.0, h * 0.5,  hd + wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallSouth")
	_add_box(Vector3(-hw - wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallWest")
	_add_box(Vector3( hw + wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallEast")

	# Baseboards & ceiling crown molding for warm architectural depth
	_add_box(Vector3(0.0, 0.06, -hd + 0.03), Vector3(w, 0.12, 0.05), m_trim, false, false)
	_add_box(Vector3(0.0, 0.06,  hd - 0.03), Vector3(w, 0.12, 0.05), m_trim, false, false)
	_add_box(Vector3(-hw + 0.03, 0.06, 0.0), Vector3(0.05, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.03, 0.06, 0.0), Vector3(0.05, 0.12, d), m_trim, false, false)

	_add_box(Vector3(0.0, h - 0.06, -hd + 0.04), Vector3(w, 0.12, 0.08), m_trim, false, false)
	_add_box(Vector3(0.0, h - 0.06,  hd - 0.04), Vector3(w, 0.12, 0.08), m_trim, false, false)
	_add_box(Vector3(-hw + 0.04, h - 0.06, 0.0), Vector3(0.08, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.04, h - 0.06, 0.0), Vector3(0.08, 0.12, d), m_trim, false, false)


func _build_exit_door(pos: Vector3, door_w: float, door_h: float, m_wood: Material, m_brass: Material) -> void:
	var m_exit_sign := _emissive_mat("exit_sign_green", Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.2)
	var m_mat := _mat("exit_doormat", Color(0.46, 0.32, 0.20), 0.94)

	# Door frame & leaf
	_add_box(pos + Vector3(0.0, door_h * 0.5, 0.0), Vector3(door_w + 0.18, door_h + 0.10, 0.12), m_wood, false, true, "ExitDoorFrame")
	_add_box(pos + Vector3(0.0, door_h * 0.5, -0.04), Vector3(door_w - 0.06, door_h - 0.06, 0.06), m_wood, false, false)
	# Brass door handle
	_add_box(pos + Vector3(door_w * 0.32, 1.05, -0.09), Vector3(0.05, 0.18, 0.06), m_brass, false, false)
	# Welcome doormat
	_add_box(pos + Vector3(0.0, 0.012, -0.48), Vector3(door_w * 0.78, 0.024, 0.55), m_mat, false, false)
	# Glowing green EXIT indicator sign above door
	_add_box(pos + Vector3(0.0, door_h + 0.24, -0.05), Vector3(0.56, 0.18, 0.06), m_exit_sign, false, false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", pos + Vector3(0.0, 1.15, -0.35), 2.5)


func _add_window_panel(pos: Vector3, sz: Vector3, m_frame: Material, m_pane: Material) -> void:
	if sz.x < sz.z:
		# West/East wall window (thin axis is X): keep glowing sunlit pane proud of outer wood frame
		_add_box(pos, Vector3(maxf(sz.x - 0.02, 0.04), sz.y + 0.16, sz.z + 0.16), m_frame, false, false)
		_add_box(pos, Vector3(sz.x + 0.03, sz.y, sz.z), m_pane, false, false)
		# Crisp 4-pane coastal wooden mullions proud of glass
		_add_box(pos, Vector3(sz.x + 0.045, 0.045, sz.z), m_frame, false, false)
		_add_box(pos, Vector3(sz.x + 0.045, sz.y, 0.045), m_frame, false, false)
	else:
		# North/South wall window (thin axis is Z)
		_add_box(pos, Vector3(sz.x + 0.16, sz.y + 0.16, maxf(sz.z - 0.02, 0.04)), m_frame, false, false)
		_add_box(pos, Vector3(sz.x, sz.y, sz.z + 0.03), m_pane, false, false)
		_add_box(pos, Vector3(sz.x, 0.045, sz.z + 0.045), m_frame, false, false)
		_add_box(pos, Vector3(0.045, sz.y, sz.z + 0.045), m_frame, false, false)


func _build_framed_photo(pos: Vector3, sz: Vector2, m_frame: Material, top_col: Color, bot_col: Color) -> void:
	var m_top := _mat("art_t_%d_%d" % [int(top_col.r * 255), int(top_col.b * 255)], top_col, 0.60)
	var m_bot := _mat("art_b_%d_%d" % [int(bot_col.r * 255), int(bot_col.g * 255)], bot_col, 0.65)
	_add_box(pos, Vector3(sz.x + 0.10, sz.y + 0.10, 0.04), m_frame, false, false)
	_add_box(pos + Vector3(0.0,  sz.y * 0.22, 0.025), Vector3(sz.x, sz.y * 0.52, 0.02), m_top, false, false)
	_add_box(pos + Vector3(0.0, -sz.y * 0.24, 0.025), Vector3(sz.x, sz.y * 0.48, 0.02), m_bot, false, false)


func _build_sofa(pos: Vector3, yaw: float, length: float, m_wood: Material, m_cushion: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.24, 0.0), Vector3(length, 0.44, 0.78), m_wood, true, true)
	_add_box_to(n, Vector3(0.0, 0.48, 0.04), Vector3(length - 0.16, 0.12, 0.62), m_cushion, false, false)
	_add_box_to(n, Vector3(0.0, 0.74, -0.32), Vector3(length, 0.56, 0.12), m_wood, false, true)
	_add_box_to(n, Vector3(-length * 0.5 + 0.06, 0.56, 0.0), Vector3(0.12, 0.34, 0.78), m_wood, false, true)
	_add_box_to(n, Vector3( length * 0.5 - 0.06, 0.56, 0.0), Vector3(0.12, 0.34, 0.78), m_wood, false, true)


func _build_armchair(pos: Vector3, yaw: float, m_wood: Material, m_cushion: Material) -> void:
	_build_sofa(pos, yaw, 0.86, m_wood, m_cushion)


func _build_chair(pos: Vector3, yaw: float, m_wood: Material, m_seat: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), m_seat, true, true)
	_add_box_to(n, Vector3(0.0, 0.74, 0.20), Vector3(0.44, 0.56, 0.06), m_wood, false, true)
	for lx in [-0.19, 0.19]:
		for lz in [-0.19, 0.19]:
			_add_box_to(n, Vector3(lx, 0.22, lz), Vector3(0.05, 0.44, 0.05), m_wood, false, false)


func _build_bed(
	pos: Vector3,
	yaw: float,
	bed_w: float,
	bed_l: float,
	m_wood: Material,
	m_linen: Material,
	m_runner: Material,
	with_mosquito_net: bool,
	m_net: Material = null
) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	# Wooden base + mattress
	_add_box_to(n, Vector3(0.0, 0.22, 0.0), Vector3(bed_w, 0.34, bed_l), m_wood, true, true)
	_add_box_to(n, Vector3(0.0, 0.48, 0.0), Vector3(bed_w - 0.08, 0.22, bed_l - 0.08), m_linen, false, true)
	# Quilt / decorative runner
	_add_box_to(n, Vector3(0.0, 0.60, bed_l * 0.18), Vector3(bed_w - 0.06, 0.05, bed_l * 0.55), m_runner, false, false)
	# Headboard & 2 pillows
	_add_box_to(n, Vector3(0.0, 0.68, -bed_l * 0.5 + 0.05), Vector3(bed_w, 0.88, 0.10), m_wood, false, true)
	_add_box_to(n, Vector3(-bed_w * 0.24, 0.64, -bed_l * 0.34), Vector3(0.50, 0.12, 0.34), m_linen, false, false)
	_add_box_to(n, Vector3( bed_w * 0.24, 0.64, -bed_l * 0.34), Vector3(0.50, 0.12, 0.34), m_linen, false, false)

	if with_mosquito_net:
		var post_h := 2.05
		for px in [-bed_w * 0.48, bed_w * 0.48]:
			for pz in [-bed_l * 0.48, bed_l * 0.48]:
				_add_box_to(n, Vector3(px, post_h * 0.5, pz), Vector3(0.055, post_h, 0.055), m_wood, false, false)
		# Top mosquito-net rectangular frame & sheer canopy
		_add_box_to(n, Vector3(0.0, post_h, -bed_l * 0.48), Vector3(bed_w, 0.05, 0.05), m_wood, false, false)
		_add_box_to(n, Vector3(0.0, post_h,  bed_l * 0.48), Vector3(bed_w, 0.05, 0.05), m_wood, false, false)
		_add_box_to(n, Vector3(-bed_w * 0.48, post_h, 0.0), Vector3(0.05, 0.05, bed_l), m_wood, false, false)
		_add_box_to(n, Vector3( bed_w * 0.48, post_h, 0.0), Vector3(0.05, 0.05, bed_l), m_wood, false, false)
		if m_net != null:
			_add_box_to(n, Vector3(0.0, post_h - 0.03, 0.0), Vector3(bed_w - 0.06, 0.03, bed_l - 0.06), m_net, false, false)
			_add_box_to(n, Vector3(0.0, 1.30, -bed_l * 0.46), Vector3(bed_w - 0.08, 1.40, 0.04), m_net, false, false)
			_add_box_to(n, Vector3(bed_w * 0.46, 1.30, 0.0), Vector3(0.04, 1.40, bed_l - 0.08), m_net, false, false)


func _build_nightstand(pos: Vector3, m_wood: Material, m_lamp: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.28, 0.0), Vector3(0.50, 0.56, 0.50), m_wood, true, true)
	_add_cylinder(pos + Vector3(0.0, 0.65, 0.0), 0.05, 0.07, 0.18, m_wood, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.80, 0.0), 0.11, 0.16, 0.18, m_lamp, false, false)


func _build_potted_plant(pos: Vector3, m_pot: Material, m_leaf: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.24, 0.0), 0.24, 0.18, 0.48, m_pot, true, true)
	_add_cylinder(pos + Vector3(0.0, 0.72, 0.0), 0.04, 0.05, 0.55, m_pot, false, false)
	_add_cylinder(pos + Vector3(0.0, 1.05, 0.0), 0.42, 0.18, 0.46, m_leaf, false, false)
	_add_cylinder(pos + Vector3(0.0, 1.34, 0.0), 0.28, 0.36, 0.32, m_leaf, false, false)


func _build_ceiling_fan(pos: Vector3, m_wood: Material, m_brass: Material, m_lamp: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.16, 0.0), 0.04, 0.04, 0.34, m_brass, false, false)
	var rotor := Node3D.new()
	rotor.name = "CeilingFanRotor"
	rotor.position = pos
	_room_root.add_child(rotor)
	_add_cylinder_to(rotor, Vector3.ZERO, 0.16, 0.16, 0.10, m_brass, false, false, GeometryInstance3D.GI_MODE_DISABLED)
	_add_cylinder_to(rotor, Vector3(0.0, -0.09, 0.0), 0.12, 0.08, 0.10, m_lamp, false, false, GeometryInstance3D.GI_MODE_DISABLED)
	for bi in range(4):
		var blade := Node3D.new()
		blade.rotation.y = (float(bi) / 4.0) * TAU
		rotor.add_child(blade)
		_add_box_to(blade, Vector3(0.56, 0.0, 0.0), Vector3(0.86, 0.025, 0.16), m_wood, false, false, GeometryInstance3D.GI_MODE_DISABLED)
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
		_add_cylinder(pos + Vector3(0.0, 0.44, 0.0), 0.24, 0.24, 0.08, m_fixture, false, false)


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
	m.roughness = 0.72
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
