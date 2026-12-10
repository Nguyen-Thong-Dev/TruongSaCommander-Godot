extends Node

## Global 24h Astronomical Clock, Weather System, Commander Life Stats, GPS Pin,
## 7 Wonders Photo Album, Settings & Save/Load Persistence (Autoload: GameState)

signal weather_changed(weather_name: String)
signal day_changed(day_number: int)
signal calendar_date_changed(date_dict: Dictionary)
signal stamina_changed(new_stamina: float)
signal commander_stats_changed()
signal outfit_changed(outfit_idx: int, outfit_name: String)
signal phuong_anh_outfit_changed(outfit_id: String)
signal buff_changed(buff_name: String, time_left: float)
signal radar_scan_triggered(duration: float)
signal gps_changed(active: bool, label: String, world_pos: Vector3)
signal wonder_discovered(wonder_id: String, title: String)
signal photo_saved(entry: Dictionary)
signal settings_changed()
signal warehouse_stock_changed(stock_key: String, new_value: int)
signal family_bond_changed(new_bond: float)
signal wind_changed(wind_from_deg: float, wind_speed_kmh: float, wind_dir_xz: Vector2)

const MPS_TO_KMH: float = 3.6
const KMH_TO_MPS: float = 1.0 / 3.6

const SAVE_PATH: String = "user://truongsa_save.json"
const SETTINGS_PATH: String = "user://truongsa_settings.json"
const PHOTOS_DIR: String = "user://photos"

const COMMANDER_NAME := "Quốc Thông"
const COMMANDER_WIFE := "Phương Anh"
const COMMANDER_SON := "Quốc Minh"
const COMMANDER_DAUGHTER := "Minh Anh"

const COMMANDER_RANK_CODE: String = "dai_ta"
const COMMANDER_RANK_LABEL: String = "Đại tá"
const COMMANDER_RANK_DETAIL: String = "2 vạch · 4 sao"
const CALENDAR_START_YEAR: int = 2026
const CALENDAR_START_MONTH: int = 5
const CALENDAR_START_DAY: int = 4 # Thứ 2 · 04/05/2026 chuẩn lịch dương thật 100%, Ngày 1 = Thứ 2
const CALENDAR_START_WEEKDAY: int = 1 # 1=Thứ 2 .. 7=Chủ Nhật
const CALENDAR_WEEKDAY_LABELS: PackedStringArray = [
	"Thứ 2",
	"Thứ 3",
	"Thứ 4",
	"Thứ 5",
	"Thứ 6",
	"Thứ 7",
	"Chủ Nhật",
]
const CALENDAR_WEEKDAY_SHORTS: PackedStringArray = [
	"T2",
	"T3",
	"T4",
	"T5",
	"T6",
	"T7",
	"CN",
]

const DEFAULT_WAREHOUSE_STOCK: Dictionary = {
	"rations": 85,
	"water": 90,
	"fuel": 80,
	"med_supplies": 75,
	"building_mat": 70,
	"school_culture": 80,
}

const WEATHER_STATES: PackedStringArray = ["calm", "rain", "storm"]
const WIND_BEAUFORT_KMH: PackedFloat32Array = [0.0, 4.0, 9.0, 16.0, 24.0, 34.0, 46.0, 58.0, 72.0, 86.0, 102.0, 118.0, 134.0]
const WIND_BEAUFORT_LABELS: PackedStringArray = [
	"Cấp 0 Lặng Gió",
	"Cấp 1 Gió Rất Nhẹ",
	"Cấp 2 Gió Nhẹ",
	"Cấp 3 Gió Yếu",
	"Cấp 4 Gió Vừa",
	"Cấp 5 Gió Khá Mạnh",
	"Cấp 6 Gió Mạnh",
	"Cấp 7 Gió Rất Mạnh",
	"Cấp 8 Gió Giật Bão",
	"Cấp 9 Bão Mạnh",
	"Cấp 10 Bão Rất Mạnh",
	"Cấp 11 Cuồng Phong",
	"Cấp 12 Siêu Bão",
]
const EVENT_PACING_MODES: PackedStringArray = ["relaxed", "balanced", "intense"]
const WAVE_LEVEL_LABELS: PackedStringArray = [
	"Cấp 1 Êm Ả",
	"Cấp 3 Sóng Nhẹ",
	"Cấp 5 Tiêu Chuẩn",
	"Cấp 7 Biển Động",
	"Cấp 9 Bão Mạnh",
	"Cấp 11 Cuồng Phong",
	"Cấp 12 Siêu Bão 14m",
]
const WAVE_LEVEL_SHORT_LABELS: PackedStringArray = [
	"C1 Êm Ả",
	"C3 Nhẹ",
	"C5 Chuẩn",
	"C7 Động",
	"C9 Bão",
	"C11 Cuồng",
	"C12 14m",
]
const WAVE_LEVEL_SCALES: PackedFloat32Array = [0.35, 0.65, 1.00, 1.55, 2.35, 3.25, 4.35]
const OUTFIT_IDS: PackedStringArray = [
	"ceremonial_white",
	"tactical_khaki",
	"marine_camo",
	"casual_island",
]
const OUTFIT_NAMES: PackedStringArray = [
	"Quân phục Lễ nghi Trắng",
	"Quân phục Kaki Công tác",
	"Dã chiến Rằn ri HQĐB",
	"Thường phục Hải quân + Short",
]
const PHUONG_ANH_OUTFIT_IDS: PackedStringArray = [
	"auto",
	"pa_ao_dai",
	"pa_island_midi",
	"pa_home_chef",
	"pa_evening_silk",
]
const PHUONG_ANH_OUTFIT_LABELS: PackedStringArray = [
	"Tự Động Theo Lịch",
	"Áo Dài Hoa Bàng Vuông",
	"Đầm Midi Biển Đảo",
	"Đồ Nấu Bếp & Tạp Dề",
	"Bộ Lụa Mặc Nhà Tối",
]

## 7 Iconic Wonders of the Truong Sa Archipelago (discoverable via Camera Photo Mode!)
const WONDERS_CATALOG: Array[Dictionary] = [
	{
		"id": "sovereignty_monument",
		"title": "Cột Mốc Chủ Quyền & Hải Đăng",
		"desc": "Biểu tượng thiêng liêng trung tâm Đảo Trường Sa Lớn (08°38'30\"B - 111°55'55\"Đ).",
		"pos": Vector3(0.0, 2.5, -138.0),
		"radius": 95.0,
	},
	{
		"id": "bang_vuong_night",
		"title": "Hoa Bàng Vuông Nở Đêm",
		"desc": "Loài hoa kiên cường bung nở tinh khôi từ 18:30 đến 05:30 sáng giữa gió biển.",
		"pos": Vector3(124.0, 2.5, -120.0),
		"radius": 95.0,
	},
	{
		"id": "dk1_platform",
		"title": "Nhà Giàn DK1/15 Trùng Khơi",
		"desc": "Pháo đài thép sừng sững giữa thềm lục địa phía Nam Tổ quốc (1555, 1315).",
		"pos": Vector3(1555.0, 12.0, 1315.0),
		"radius": 180.0,
	},
	{
		"id": "coral_reef",
		"title": "Bãi San Hô Cạn & Cá Rạn",
		"desc": "Vườn san hô ngũ sắc và hàng trăm chú cá rạn rực rỡ tại tọa độ (-1275, -1515).",
		"pos": Vector3(-1275.0, -3.5, -1515.0),
		"radius": 220.0,
	},
	{
		"id": "blue_whale",
		"title": "Cá Voi Xanh Đại Dương",
		"desc": "Gã khổng lồ hiền hòa của Biển Đông với tiếng hát Sonar vang vọng hàng chục km.",
		"pos": Vector3(580.0, -4.0, 680.0),
		"radius": 240.0,
	},
	{
		"id": "abyss_wreck",
		"title": "Xác Tàu Cổ Rãnh 250m",
		"desc": "Con tàu gỗ cổ nằm sâu -182m dưới Rãnh Đại Dương (2260, -182, -2500).",
		"pos": Vector3(2260.0, -182.0, -2500.0),
		"radius": 220.0,
	},
	{
		"id": "satellite_islands",
		"title": "Chuỗi Đảo Vệ Tinh Trường Sa",
		"desc": "Song Tử Tây, Sinh Tồn và Nam Yết — tuyến tiền tiêu vững chắc giữa Biển Đông.",
		"pos": Vector3(-720.0, 4.0, -1650.0),
		"radius": 320.0,
	},
]

## In-game clock in hours [0.0, 24.0). Default 06:45 crisp golden Truong Sa sunrise.
var time_of_day: float = 6.75
## Minutes of game-time per real-world second (1.0 .. 10.0 from Settings)
var time_speed_minutes_per_sec: float = 1.0
var time_paused: bool = false
var day_count: int = 1
var current_day: int:
	get:
		return day_count

## Weather state: "calm", "rain", "storm", 13-level Beaufort wind (0..12) & 7-level wave scale (0..6, default 2 = Cấp 5 Tiêu Chuẩn)
var weather: String = "calm"
var wave_scale_level: int = 2
var wind_from_deg: float = 45.0
var _target_wind_from_deg: float = 45.0
var wind_beaufort_level: int = 4
var wind_speed_kmh: float = 24.0
var _target_wind_speed_kmh: float = 24.0
var wind_dir_xz: Vector2 = Vector2(-0.70710678, 0.70710678)
var wave_override_enabled: bool = false
var event_pacing_mode: String = "balanced"
var _wind_auto_boosted_from: int = -1
var _last_emitted_wind_deg: float = 45.0
var _last_emitted_wind_kmh: float = 24.0
var _last_major_event_s: float = -999.0
var _session_play_time_s: float = 0.0
var _target_rain: float = 0.0
var _target_storm: float = 0.0
var _target_wave_height: float = 0.62
var _target_wind: float = 0.471

## Smoothly interpolated live atmosphere parameters (zero allocations per frame)
var rain_factor: float = 0.0
var storm_factor: float = 0.0
var wave_height: float = 0.62
var wind_strength: float = 0.45

var sun_direction: Vector3 = Vector3(0.85, 0.28, -0.44).normalized()
var moon_direction: Vector3 = Vector3(-0.85, -0.28, 0.44).normalized()
var active_light_direction: Vector3 = Vector3(0.85, 0.28, -0.44).normalized()
var day_factor: float = 0.85
var sunset_factor: float = 0.35
var night_factor: float = 0.0
var bang_vuong_bloom: float = 0.0
var lighthouse_active: bool = false

var horizon_color: Color = Color(0.55, 0.72, 0.86)
var zenith_color: Color = Color(0.09, 0.28, 0.58)
var light_color: Color = Color(1.0, 0.90, 0.74)
var light_energy: float = 1.38
var ambient_energy: float = 0.48
var fog_density: float = 0.00034

## Live vessel wake & map telemetry
var sub_pos: Vector2 = Vector2(133.5, 58.0)
var sub_dir: Vector2 = Vector2(0.0, 1.0)
var sub_speed: float = 0.0
var sub_surf: float = 1.0
var sub_depth: float = 0.0

var aux_pos: Vector2 = Vector2(106.0, -17.6)
var aux_dir: Vector2 = Vector2(0.7, -0.7).normalized()
var aux_speed: float = 0.0

var whale_world_pos: Vector3 = Vector3(580.0, -4.5, 680.0)

## Wave 3 + Wave 5 Commander Life Stats, Family Identity, Warehouse Stock, Inventory, GPS, Album & Settings
var commander_name: String = COMMANDER_NAME
var stamina: float = 95.0
var prestige: float = 85.0
var morale: float = 80.0
var family_bond: float = 82.0
var pet_dog_bond: float = 82.0
var current_outfit: int = 0
var phuong_anh_outfit_override: String = "auto"
var active_buff: String = ""
var buff_timer: float = 0.0
var radar_long_scan_timer: float = 0.0

var inventory: Dictionary = {
	"seafood": 6,
	"fresh_veg": 8,
	"mainland_gifts": 5,
	"med_kits": 3,
}

var warehouse_stock: Dictionary = {
	"rations": 85,
	"water": 90,
	"fuel": 80,
	"med_supplies": 75,
	"building_mat": 70,
	"school_culture": 80,
}

var gps_active: bool = false
var gps_label: String = ""
var gps_icon: String = "gps"
var gps_target: Vector3 = Vector3.ZERO

var discovered_wonders: Array[String] = []
var photo_album: Array[Dictionary] = []

## Settings (Tab 5 — synced live to viewport, audio & touch controller!)
var graphics_quality: int = 1  # 0 = Mượt, 1 = Cao, 2 = Tối Đa
var resolution_3d_scale: float = 0.85  # Mobile default 0.85 (Full HD+ MetalFX), Desktop 1.00
var fps_cap: int = 60  # Thermal FPS cap: 30 (mobile default) or 60 (desktop default)
var ocean_battery_saver: bool = false  # True = fast mobile ocean shader without screen/depth copy
var _ocean_battery_saver_user_disabled: bool = false
var show_virtual_joystick: bool = false  # Auto-enabled on mobile/touchscreen & --iphone-test; toggleable in Settings on PC too!
var iphone_test_mode: bool = false  # Activated via --iphone-test (ChayThuGame.bat): iPhone touch UI + LMB acts as finger!
var show_perf_analog_hud: bool = false  # Real-time Analog Performance Dashboard (--perf-panel / --iphone-test / F3 / Settings)
var hud_ui_scale: float = 1.0  # 0.90 Nho / 1.00 Chuan PC / 1.15 Lon (mobile default) / 1.30 Rat Lon
var joystick_fixed: bool = true  # Default fixed joystick at customizable bottom-left anchor
var joystick_scale: float = 1.0  # 0.75..1.50
var joystick_offset: Vector2 = Vector2(0.12, 0.12)  # Normalized [0..1, 0..1] in bottom-left safe zone
var touch_sensitivity: float = 1.0
var touch_look_active: bool = false  # True while player holds touch/mouse camera drag (blocks vehicle cam auto-recenter)
var master_volume: float = 0.85
var auto_play_intro_cinematic: bool = true  # Auto-plays 180s AAA intro once on first launch (no save)
var has_watched_intro_cinematic: bool = false
var _loading_settings: bool = false
var _cli_force_joystick: bool = false
var _cli_force_perf_hud: bool = false
var _cli_force_hud_scale: bool = false
var _persisted_virtual_joystick: bool = false
var _persisted_perf_analog_hud: bool = false
var _persisted_hud_ui_scale: float = 1.0

## Centralized UI Input Lock State (prevents movement, camera look & hotkeys behind Title/Tablet/Modals)
var title_screen_open: bool = false
var tablet_open: bool = false
var modal_open: bool = false
var minigame_active: bool = false
var _modal_stack: Array[String] = []
var photo_mode_open: bool = false
var aircraft_observer_open: bool = false
var cinematic_playing: bool = false
var has_interact_prompt: bool = false

var trophies_log: Array[Dictionary] = _make_default_trophies_log()

var _elapsed_time: float = 0.0
var _astro_last_time: float = -1.0
var _astro_last_storm: float = -1.0
var _astro_last_rain: float = -1.0


func _ready() -> void:
	var user_args := OS.get_cmdline_user_args()
	var all_args := OS.get_cmdline_args()
	var is_mob := is_mobile_platform()
	iphone_test_mode = user_args.has("--iphone-test") or all_args.has("--iphone-test")
	var cli_perf_panel := user_args.has("--perf-panel") or all_args.has("--perf-panel")

	# Base platform defaults (kept clean from transient CLI test flags when persisting user://truongsa_settings.json!)
	show_perf_analog_hud = false
	_persisted_perf_analog_hud = false
	show_virtual_joystick = is_mob or DisplayServer.is_touchscreen_available()
	_persisted_virtual_joystick = show_virtual_joystick
	hud_ui_scale = 1.15 if is_mob else 1.0
	_persisted_hud_ui_scale = hud_ui_scale
	joystick_fixed = true
	joystick_scale = 1.0
	joystick_offset = Vector2(0.12, 0.12)
	resolution_3d_scale = 0.85 if is_mob else 1.0
	fps_cap = 30 if is_mob else 60
	ocean_battery_saver = is_mob
	_ocean_battery_saver_user_disabled = false
	_apply_weather_targets(true)
	_recompute_astronomy()

	var loaded_user_cfg := load_settings()
	if not loaded_user_cfg:
		_loading_settings = true
		apply_graphics_quality(graphics_quality, false)
		apply_fps_cap(fps_cap, false)
		apply_hud_ui_scale(hud_ui_scale, false)
		apply_master_volume(master_volume, false)
		_loading_settings = false

	# Apply transient CLI test flags AFTER loading settings without polluting user://truongsa_settings.json!
	if iphone_test_mode:
		if not show_virtual_joystick:
			_cli_force_joystick = true
			show_virtual_joystick = true
		if not show_perf_analog_hud:
			_cli_force_perf_hud = true
			show_perf_analog_hud = true
		if not loaded_user_cfg:
			_cli_force_hud_scale = true
			_loading_settings = true
			apply_hud_ui_scale(1.15, false)
			_loading_settings = false
	if cli_perf_panel:
		if not show_perf_analog_hud:
			_cli_force_perf_hud = true
			show_perf_analog_hud = true


func reset_state() -> void:
	reset_session_for_new_game()


func reset_session_for_new_game() -> void:
	commander_name = COMMANDER_NAME
	clear_modal_stack()
	photo_mode_open = false
	aircraft_observer_open = false
	cinematic_playing = false
	time_paused = false
	time_speed_minutes_per_sec = 1.0
	day_count = 1
	_last_major_event_s = -999.0
	_session_play_time_s = 0.0
	_wind_auto_boosted_from = -1
	set_time_hours(6.75)
	set_weather("calm", true)
	stamina = 100.0
	prestige = 85.0
	morale = 80.0
	family_bond = 82.0
	pet_dog_bond = 82.0
	active_buff = ""
	buff_timer = 0.0
	radar_long_scan_timer = 0.0
	aux_pos = Vector2(106.0, -17.6)
	aux_dir = Vector2(0.7, -0.7).normalized()
	aux_speed = 0.0
	clear_gps_pin()
	inventory = {
		"seafood": 6,
		"fresh_veg": 8,
		"mainland_gifts": 5,
		"med_kits": 3,
	}
	reset_warehouse_stock(false)
	discovered_wonders.clear()
	photo_album.clear()
	trophies_log = _make_default_trophies_log()
	set_outfit(0)
	set_phuong_anh_outfit_override("auto")
	stamina_changed.emit(stamina)
	family_bond_changed.emit(family_bond)
	buff_changed.emit("", 0.0)
	calendar_date_changed.emit(get_calendar_date())
	commander_stats_changed.emit()
	settings_changed.emit()


func _make_default_trophies_log() -> Array[Dictionary]:
	return [
		{
			"category": "Kỷ vật Hải Quân",
			"title": "Mô hình Tàu Ngầm Kilo 636 HQ-182 Hà Nội",
			"detail": "Tỷ lệ 1:100 chế tác từ đồng và gỗ lũa Trường Sa đặt trang trọng tại phòng khách Nhà Công Vụ Chỉ Huy Trưởng Quốc Thông. Ghi dấu chiến công tuần tra thầm lặng bảo vệ thềm lục địa và tuyến hàng hải trọng yếu Biển Đông.",
		},
		{
			"category": "Kỳ quan Trường Sa",
			"title": "Cột Mốc Chủ Quyền & Hải Đăng 30m",
			"detail": "Tọa độ thiêng liêng 08°38'30\" Bắc - 111°55'55\" Đông. Ngọn hải đăng chiếu sáng suốt đêm dẫn đường cho tàu cá ngư dân về Âu tàu tránh bão.",
		},
		{
			"category": "Thiên nhiên Đảo Xa",
			"title": "Tiêu bản Quả & Hoa Bàng Vuông Nở Đêm",
			"detail": "Loài hoa kiên cường chỉ bung nở rực rỡ từ 18:30 đến 05:30 sáng dưới gió mặn trùng khơi, tỏa hương dịu nhẹ khắp hiên nhà gia đình Quốc Thông - Phương Anh và hai con nhỏ.",
		},
		{
			"category": "Thư Đất Liền",
			"title": "Tập Thư Tay Gia Đình & Chuyến Tàu HQ-571",
			"detail": "Những lá thư đầy yêu thương từ ông bà nội ngoại gửi ra đảo thăm gia đình Chỉ Huy Trưởng Quốc Thông, chị Phương Anh cùng hai bé Quốc Minh và Minh Anh, xen lẫn thư học sinh cả nước và Bộ Tư lệnh Vùng 4 Hải Quân gửi qua Bưu cục Cảng Đất Liền.",
		},
		{
			"category": "Nhật Ký Thủ Trưởng",
			"title": "Sổ Trực Ban & Tổ Ấm Gia Đình Quốc Thông",
			"detail": "Ngày 1: Sáng sớm cùng Phương Anh tiễn hai bé Quốc Minh và Minh Anh tới Trường Tiểu - Trung Học Trường Sa; sau đó kiểm tra SSCĐ hai trận địa S-400 & Bastion-P, kiểm kê Kho Hậu Cần, thăm bà con thị trấn và chuẩn bị chuyến bay thăm Nhà Giàn DK1/15.",
		},
	]


func _build_default_trophies_log() -> Array[Dictionary]:
	return _make_default_trophies_log()


func is_mobile_platform() -> bool:
	return OS.has_feature("ios") or OS.has_feature("mobile")


func should_use_fast_ocean_shader() -> bool:
	if graphics_quality == 0:
		return true
	if ocean_battery_saver:
		return true
	if is_mobile_platform() and graphics_quality <= 1 and not _ocean_battery_saver_user_disabled:
		return true
	return false


func is_gameplay_input_blocked() -> bool:
	return title_screen_open or tablet_open or modal_open or minigame_active or aircraft_observer_open or cinematic_playing


func release_mouse_capture() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func push_modal(modal_id: String) -> void:
	var clean_id := modal_id.strip_edges()
	if clean_id.is_empty():
		clean_id = "_anonymous"
	if not _modal_stack.has(clean_id):
		_modal_stack.append(clean_id)
	modal_open = true
	release_mouse_capture()


func pop_modal(modal_id: String) -> void:
	var clean_id := modal_id.strip_edges()
	var removed := (not clean_id.is_empty()) and _modal_stack.has(clean_id)
	if removed:
		_modal_stack.erase(clean_id)
	if not _modal_stack.is_empty():
		modal_open = true
	elif removed or clean_id.is_empty():
		modal_open = false


func clear_modal_stack() -> void:
	_modal_stack.clear()
	modal_open = false
	minigame_active = false


func _process(delta: float) -> void:
	_elapsed_time += delta

	if not time_paused and not title_screen_open and not cinematic_playing:
		_session_play_time_s += delta
		# v15.0.0: Daytime + Evening (06:00..22:00 = 16h = 960m) -> exactly 60.0 real min (rate = 4/15)
		# Nighttime (22:00..06:00 = 8h = 480m) -> exactly 20.0 real min (rate = 2/5); total 24h = 80.0 real min
		var clock_rate := (4.0 / 15.0) if (time_of_day >= 6.0 and time_of_day < 22.0) else (2.0 / 5.0)
		time_of_day += (delta * time_speed_minutes_per_sec * clock_rate) / 60.0
		if time_of_day >= 24.0:
			time_of_day -= 24.0
			day_count += 1
			day_changed.emit(day_count)
			calendar_date_changed.emit(get_calendar_date())

		if buff_timer > 0.0:
			buff_timer = maxf(0.0, buff_timer - delta)
			if buff_timer <= 0.0 and not active_buff.is_empty():
				active_buff = ""
				buff_changed.emit("", 0.0)

		if radar_long_scan_timer > 0.0:
			radar_long_scan_timer = maxf(0.0, radar_long_scan_timer - delta)

	var blend := clampf(delta * 0.85, 0.0, 1.0)
	var wave_blend := clampf(delta * 2.5, 0.0, 1.0)
	if absf(rain_factor - _target_rain) > 1e-5:
		rain_factor = lerpf(rain_factor, _target_rain, blend)
	else:
		rain_factor = _target_rain
	if absf(storm_factor - _target_storm) > 1e-5:
		storm_factor = lerpf(storm_factor, _target_storm, blend)
	else:
		storm_factor = _target_storm
	if absf(wave_height - _target_wave_height) > 1e-5:
		wave_height = lerpf(wave_height, _target_wave_height, wave_blend)
	else:
		wave_height = _target_wave_height

	# Smooth global wind direction (22 deg/s shortest arc), wind speed (km/h) & wind_strength (0.05..2.40)
	var wind_deg_diff := wrapf(_target_wind_from_deg - wind_from_deg, -180.0, 180.0)
	if absf(wind_deg_diff) > 1e-4:
		var max_deg_step := 22.0 * delta
		if absf(wind_deg_diff) <= max_deg_step:
			wind_from_deg = fposmod(_target_wind_from_deg, 360.0)
		else:
			wind_from_deg = fposmod(wind_from_deg + signf(wind_deg_diff) * max_deg_step, 360.0)
		var wind_rad := deg_to_rad(wind_from_deg)
		wind_dir_xz = Vector2(-sin(wind_rad), cos(wind_rad)).normalized()

	if absf(wind_speed_kmh - _target_wind_speed_kmh) > 1e-3:
		wind_speed_kmh = lerpf(wind_speed_kmh, _target_wind_speed_kmh, blend)
	else:
		wind_speed_kmh = _target_wind_speed_kmh

	_target_wind = wind_kmh_to_strength(wind_speed_kmh)
	if absf(wind_strength - _target_wind) > 1e-5:
		wind_strength = lerpf(wind_strength, _target_wind, wave_blend)
	else:
		wind_strength = _target_wind

	var emit_deg_delta := absf(wrapf(wind_from_deg - _last_emitted_wind_deg, -180.0, 180.0))
	var emit_kmh_delta := absf(wind_speed_kmh - _last_emitted_wind_kmh)
	if emit_deg_delta >= 0.25 or emit_kmh_delta >= 0.25:
		_last_emitted_wind_deg = wind_from_deg
		_last_emitted_wind_kmh = wind_speed_kmh
		wind_changed.emit(wind_from_deg, wind_speed_kmh, wind_dir_xz)

	if (
		absf(time_of_day - _astro_last_time) > 1e-6
		or absf(storm_factor - _astro_last_storm) > 1e-6
		or absf(rain_factor - _astro_last_rain) > 1e-6
	):
		_recompute_astronomy()


func set_time_hours(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)
	_recompute_astronomy()


func advance_time_hours(delta_hours: float) -> void:
	if not is_finite(delta_hours):
		return
	var total := time_of_day + delta_hours
	var days_crossed := int(floor(total / 24.0))
	time_of_day = fposmod(total, 24.0)
	_recompute_astronomy()
	if days_crossed > 0:
		for _i in range(days_crossed):
			day_count += 1
			day_changed.emit(day_count)
			calendar_date_changed.emit(get_calendar_date())


func advance_time_with_sleep(target_hour: float) -> bool:
	var norm_target := fposmod(target_hour, 24.0)
	var new_day := (norm_target <= time_of_day)
	if new_day:
		day_count += 1
		day_changed.emit(day_count)
		calendar_date_changed.emit(get_calendar_date())
	set_time_hours(norm_target)
	return new_day


func set_time_speed_multiplier(mult: float) -> void:
	time_speed_minutes_per_sec = clampf(mult, 0.5, 10.0)
	settings_changed.emit()


static func format_speed_kmh(mps: float, decimals: int = 0) -> String:
	var v := (mps * MPS_TO_KMH) if is_finite(mps) else 0.0
	if absf(v) < 0.05:
		v = 0.0
	if decimals <= 0:
		return "%d km/h" % int(roundf(v))
	var d := clampi(decimals, 1, 3)
	if d == 1:
		return "%.1f km/h" % v
	if d == 2:
		return "%.2f km/h" % v
	return "%.3f km/h" % v


static func format_distance_metric(meters: float) -> String:
	var dist := meters if is_finite(meters) else 0.0
	if absf(dist) < 1000.0:
		return "%d m" % int(roundf(dist))
	return "%.2f km" % (dist * 0.001)


static func beaufort_to_wave_level(beaufort: int) -> int:
	var b := clampi(beaufort, 0, WIND_BEAUFORT_KMH.size() - 1)
	return clampi(b >> 1, 0, WAVE_LEVEL_SCALES.size() - 1)


static func wind_kmh_to_strength(speed_kmh: float) -> float:
	var t := clampf((speed_kmh if is_finite(speed_kmh) else 0.0) / 134.0, 0.0, 1.0)
	return clampf(lerpf(0.05, 2.40, t), 0.05, 2.40)


func set_weather(new_weather: String, immediate: bool = false) -> void:
	var normalized := new_weather.to_lower()
	if not WEATHER_STATES.has(normalized):
		normalized = "calm"
	if weather == normalized and not immediate:
		return
	weather = normalized
	if weather == "storm":
		if wind_beaufort_level < 9:
			if _wind_auto_boosted_from < 0:
				_wind_auto_boosted_from = wind_beaufort_level
			wind_beaufort_level = 9
	elif weather == "rain":
		if _wind_auto_boosted_from >= 0:
			wind_beaufort_level = maxi(_wind_auto_boosted_from, 6)
		elif wind_beaufort_level < 6:
			_wind_auto_boosted_from = wind_beaufort_level
			wind_beaufort_level = 6
	else:
		if _wind_auto_boosted_from >= 0:
			wind_beaufort_level = clampi(_wind_auto_boosted_from, 0, WIND_BEAUFORT_KMH.size() - 1)
			_wind_auto_boosted_from = -1
	_apply_weather_targets(immediate)
	weather_changed.emit(weather)


func cycle_weather() -> String:
	var idx := WEATHER_STATES.find(weather)
	var next_w := WEATHER_STATES[(idx + 1) % WEATHER_STATES.size()]
	set_weather(next_w, false)
	return next_w


func set_wind_from_deg(deg: float, immediate: bool = false, persist: bool = true) -> void:
	var norm_deg := fposmod(deg if is_finite(deg) else 45.0, 360.0)
	_target_wind_from_deg = norm_deg
	if immediate:
		wind_from_deg = norm_deg
		var rad := deg_to_rad(wind_from_deg)
		wind_dir_xz = Vector2(-sin(rad), cos(rad)).normalized()
		_last_emitted_wind_deg = wind_from_deg
		_last_emitted_wind_kmh = wind_speed_kmh
		wind_changed.emit(wind_from_deg, wind_speed_kmh, wind_dir_xz)
	if persist and not _loading_settings:
		save_settings()
	settings_changed.emit()


func set_wind_beaufort_level(level: int, immediate: bool = false, persist: bool = true) -> void:
	_wind_auto_boosted_from = -1
	wind_beaufort_level = clampi(level, 0, WIND_BEAUFORT_KMH.size() - 1)
	_apply_weather_targets(immediate)
	if persist and not _loading_settings:
		save_settings()
	settings_changed.emit()


func set_wave_override_enabled(enabled: bool, immediate: bool = false, persist: bool = true) -> void:
	wave_override_enabled = enabled
	if not wave_override_enabled:
		wave_scale_level = beaufort_to_wave_level(wind_beaufort_level)
	_apply_weather_targets(immediate)
	if persist and not _loading_settings:
		save_settings()
	settings_changed.emit()


func set_event_pacing_mode(mode: String, persist: bool = true) -> void:
	var norm := mode.strip_edges().to_lower()
	if not EVENT_PACING_MODES.has(norm):
		norm = "balanced"
	event_pacing_mode = norm
	if persist and not _loading_settings:
		save_settings()
	settings_changed.emit()


func get_wind_beaufort_kmh(level: int = -1) -> float:
	var idx := wind_beaufort_level if level < 0 else level
	idx = clampi(idx, 0, WIND_BEAUFORT_KMH.size() - 1)
	return WIND_BEAUFORT_KMH[idx]


func get_wind_beaufort_label(level: int = -1) -> String:
	var idx := wind_beaufort_level if level < 0 else level
	idx = clampi(idx, 0, WIND_BEAUFORT_LABELS.size() - 1)
	return WIND_BEAUFORT_LABELS[idx]


func get_wind_compass_label(deg: float = -1.0) -> String:
	var d := wind_from_deg if deg < 0.0 else deg
	var idx := int(floorf(fposmod(d + 22.5, 360.0) / 45.0)) % 8
	match idx:
		0:
			return "B"
		1:
			return "ĐB"
		2:
			return "Đ"
		3:
			return "ĐN"
		4:
			return "N"
		5:
			return "TN"
		6:
			return "T"
		_:
			return "TB"


func can_trigger_major_event(min_session_sec: float = 45.0) -> bool:
	if title_screen_open or cinematic_playing or _session_play_time_s < min_session_sec:
		return false
	var gap := 150.0
	match event_pacing_mode:
		"relaxed":
			gap = 360.0
		"intense":
			gap = 75.0
		_:
			gap = 150.0
	return (_session_play_time_s - _last_major_event_s) >= gap


func mark_major_event_triggered() -> void:
	_last_major_event_s = _session_play_time_s


func get_pacing_interval_scale() -> float:
	match event_pacing_mode:
		"relaxed":
			return 2.2
		"intense":
			return 0.55
		_:
			return 1.0


func set_wave_scale_level(level: int, immediate: bool = false, enable_override: bool = true) -> void:
	wave_scale_level = clampi(level, 0, WAVE_LEVEL_SCALES.size() - 1)
	if enable_override and not _loading_settings:
		wave_override_enabled = true
	_apply_weather_targets(immediate)
	if not _loading_settings:
		save_settings()
	settings_changed.emit()


func get_wave_level_label(level: int = -1) -> String:
	var idx := wave_scale_level if level < 0 else level
	idx = clampi(idx, 0, WAVE_LEVEL_LABELS.size() - 1)
	return WAVE_LEVEL_LABELS[idx]


func get_wave_level_scale(level: int = -1) -> float:
	var idx := wave_scale_level if level < 0 else level
	idx = clampi(idx, 0, WAVE_LEVEL_SCALES.size() - 1)
	return WAVE_LEVEL_SCALES[idx]


func get_display_wave_height_m() -> float:
	return clampf(wave_height * 2.1, 0.2, 14.5)


func get_wind_auto_boosted_from() -> int:
	return _wind_auto_boosted_from


func set_wind_auto_boosted_from(level: int) -> void:
	_wind_auto_boosted_from = clampi(level, 0, WIND_BEAUFORT_KMH.size() - 1) if level >= 0 else -1


func cycle_time_speed() -> float:
	if time_speed_minutes_per_sec < 2.0:
		time_speed_minutes_per_sec = 5.0
	elif time_speed_minutes_per_sec < 8.0:
		time_speed_minutes_per_sec = 10.0
	else:
		time_speed_minutes_per_sec = 1.0
	settings_changed.emit()
	return time_speed_minutes_per_sec


func get_time_string() -> String:
	var total_mins := int(floor(time_of_day * 60.0)) % 1440
	var hh := int(total_mins / 60)
	var mm := total_mins % 60
	return "%02d:%02d" % [hh, mm]


static func _days_in_month(year: int, month: int) -> int:
	match month:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			var is_leap := ((year % 4 == 0) and (year % 100 != 0)) or (year % 400 == 0)
			return 29 if is_leap else 28
		_:
			return 30


func get_calendar_date(for_day_count: int = -1) -> Dictionary:
	var d: int = maxi(1, day_count if for_day_count < 0 else for_day_count)
	var offset: int = d - 1
	var year: int = CALENDAR_START_YEAR
	var month: int = CALENDAR_START_MONTH
	var day: int = CALENDAR_START_DAY
	var rem: int = offset
	while rem > 0:
		var dim: int = _days_in_month(year, month)
		var left_in_month: int = dim - day
		if rem <= left_in_month:
			day += rem
			rem = 0
		else:
			rem -= (left_in_month + 1)
			day = 1
			month += 1
			if month > 12:
				month = 1
				year += 1
	var weekday_idx: int = (((CALENDAR_START_WEEKDAY - 1) + offset) % 7) + 1
	var w_idx: int = clampi(weekday_idx - 1, 0, CALENDAR_WEEKDAY_LABELS.size() - 1)
	var weekday_label: String = CALENDAR_WEEKDAY_LABELS[w_idx]
	var weekday_short: String = CALENDAR_WEEKDAY_SHORTS[w_idx]
	var date_short: String = "%02d/%02d" % [day, month]
	var date_full: String = "%02d/%02d/%04d" % [day, month, year]
	var display_short: String = "%s · %s" % [weekday_short, date_short]
	var display_full: String = "%s, %s" % [weekday_label, date_full]
	return {
		"day_count": d,
		"weekday_idx": weekday_idx,
		"weekday_label": weekday_label,
		"weekday_short": weekday_short,
		"day": day,
		"month": month,
		"year": year,
		"date_short": date_short,
		"date_full": date_full,
		"display_short": display_short,
		"display_full": display_full,
	}


func get_short_calendar_string(for_day_count: int = -1) -> String:
	var cal: Dictionary = get_calendar_date(for_day_count)
	return str(cal["display_short"])


func get_full_calendar_string(for_day_count: int = -1) -> String:
	var cal: Dictionary = get_calendar_date(for_day_count)
	return "%s (Ngày %d)" % [str(cal["display_full"]), int(cal["day_count"])]


func is_weekend(for_day_count: int = -1) -> bool:
	var d: Dictionary = get_calendar_date(for_day_count)
	return int(d.get("weekday_idx", 1)) >= 6


## V15.0.0 14 Major Truong Sa Holidays & Family Occasions (+ 02/01 & 03/01 Tet Continuation) + 10 Key Officer Birthdays
const ISLAND_HOLIDAYS_CATALOG: Array[Dictionary] = [
	{
		"id": "navy_day",
		"day": 7,
		"month": 5,
		"title": "Ngày Thành lập Hải quân Nhân dân Việt Nam",
		"short_title": "Ngày Hải quân VN",
		"summary": "Kỷ niệm Ngày truyền thống Hải quân Nhân dân Việt Nam (07/05). Toàn đảo treo cờ hội, chào cờ trang trọng và duyệt đội ngũ quân cảng.",
		"kind": "military",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "bday_minh_anh",
		"day": 13,
		"month": 5,
		"title": "Sinh nhật bé Minh Anh",
		"short_title": "Sinh nhật Minh Anh",
		"summary": "Sinh nhật cô con gái út Minh Anh tại Nhà Công Vụ Gia Đình Quốc Thông! Cả nhà quây quần thổi nến và cắt bánh kem mừng tuổi mới.",
		"kind": "family_birthday",
		"npc_id": "fam_daughter",
		"decor_mode": "birthday",
		"has_cake": true,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "ho_chi_minh_birthday",
		"day": 19,
		"month": 5,
		"title": "Ngày sinh Chủ tịch Hồ Chí Minh",
		"short_title": "Sinh nhật Bác Hồ",
		"summary": "Kỷ niệm Ngày sinh Chủ tịch Hồ Chí Minh (19/05). Quân dân Trường Sa dâng hương, chào cờ và thi đua học tập làm theo lời Bác.",
		"kind": "national",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "wedding_anniversary",
		"day": 25,
		"month": 5,
		"title": "Kỷ niệm Ngày Cưới Quốc Thông & Phương Anh",
		"short_title": "Kỷ niệm Ngày Cưới",
		"summary": "Ngày kỷ niệm hạnh phúc của Đại tá Quốc Thông và chị Phương Anh nơi đảo xa. Bàn ăn gia đình ấm áp với hoa tươi, bánh kem và bữa cơm sum vầy.",
		"kind": "family_anniversary",
		"npc_id": "fam_wife",
		"decor_mode": "birthday",
		"has_cake": true,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "childrens_day",
		"day": 1,
		"month": 6,
		"title": "Ngày Quốc tế Thiếu nhi",
		"short_title": "Quốc tế Thiếu nhi",
		"summary": "Ngày hội vui tươi của Quốc Minh, Minh Anh và các em nhỏ Trường Tiểu - Trung Học Trường Sa với trò chơi dân gian và quà từ đất liền.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "bday_phuong_anh",
		"day": 15,
		"month": 6,
		"title": "Sinh nhật vợ Phương Anh",
		"short_title": "Sinh nhật Phương Anh",
		"summary": "Chúc mừng sinh nhật chị Phương Anh - hậu phương ấm áp của Đại tá Quốc Thông và hai bé Quốc Minh, Minh Anh trên Đảo Trường Sa Lớn.",
		"kind": "family_birthday",
		"npc_id": "fam_wife",
		"decor_mode": "birthday",
		"has_cake": true,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "war_invalids_martyrs_day",
		"day": 27,
		"month": 7,
		"title": "Ngày Thương binh - Liệt sĩ",
		"short_title": "Ngày 27/07",
		"summary": "Quân dân Trường Sa trang nghiêm dâng hương tưởng niệm các anh hùng liệt sĩ đã hy sinh vì chủ quyền biển đảo thiêng liêng của Tổ quốc.",
		"kind": "national",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "bday_quoc_minh",
		"day": 20,
		"month": 8,
		"title": "Sinh nhật con trai Quốc Minh",
		"short_title": "Sinh nhật Quốc Minh",
		"summary": "Sinh nhật cậu con trai lớn Quốc Minh! Cả nhà chuẩn bị bánh kem, hoa tươi và lời chúc cậu bé chăm ngoan, mạnh mẽ như người lính hải quân.",
		"kind": "family_birthday",
		"npc_id": "fam_son",
		"decor_mode": "birthday",
		"has_cake": true,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "national_day",
		"day": 2,
		"month": 9,
		"title": "Quốc khánh nước CHXHCN Việt Nam",
		"short_title": "Quốc khánh 02/09",
		"summary": "Lễ Quốc khánh 02/09 rực rỡ cờ hoa tại Quảng trường Cột Mốc Chủ Quyền, tối 19:45 bắn pháo hoa chào mừng trên bầu trời Trường Sa.",
		"kind": "national",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": true,
		"is_major": true,
	},
	{
		"id": "mid_autumn_festival",
		"day": 25,
		"month": 9,
		"title": "Đêm Hội Trăng Rằm Trung Thu",
		"short_title": "Tết Trung Thu",
		"summary": "Đèn lồng đỏ vàng thắp sáng từ Quảng trường tới Nhà Văn Hóa và Khu Dân Cư. Các em nhỏ rước đèn, phá cỗ dưới ánh trăng rằm Biển Đông.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "lanterns",
		"has_cake": false,
		"has_lanterns": true,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "vietnamese_womens_day",
		"day": 20,
		"month": 10,
		"title": "Ngày Phụ nữ Việt Nam",
		"short_title": "Ngày Phụ nữ 20/10",
		"summary": "Gửi những đóa hoa tươi và lời chúc trân trọng tới chị Phương Anh, các nữ quân y, cô giáo và phụ nữ 11 hộ dân trên Đảo Trường Sa Lớn.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "vietnamese_teachers_day",
		"day": 20,
		"month": 11,
		"title": "Ngày Nhà giáo Việt Nam",
		"short_title": "Ngày Nhà giáo 20/11",
		"summary": "Tri ân các thầy cô giáo Trường Tiểu - Trung Học Trường Sa đang ngày ngày gieo chữ nơi đầu sóng ngọn gió.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "vpa_founding_day",
		"day": 22,
		"month": 12,
		"title": "Ngày Thành lập Quân đội Nhân dân Việt Nam",
		"short_title": "Ngày Quân đội 22/12",
		"summary": "Kỷ niệm Ngày Thành lập Quân đội Nhân dân Việt Nam và Ngày hội Quốc phòng toàn dân. Toàn đảo diễu duyệt và giao lưu văn nghệ quân dân.",
		"kind": "military",
		"npc_id": "",
		"decor_mode": "bunting",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": true,
	},
	{
		"id": "tet_day_1",
		"day": 1,
		"month": 1,
		"title": "Tết Nguyên Đán - Mừng Xuân Trường Sa",
		"short_title": "Mùng 1 Tết",
		"summary": "Chúc Mừng Năm Mới trên Đảo Trường Sa Lớn! Cờ hội, đèn lồng đỏ rực, bánh mứt ngày Xuân và pháo hoa chào năm mới lúc 19:45.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "tet",
		"has_cake": true,
		"has_lanterns": true,
		"has_fireworks": true,
		"is_major": true,
	},
	{
		"id": "tet_day_2",
		"day": 2,
		"month": 1,
		"title": "Mừng Xuân Trường Sa (Mùng 2 Tết)",
		"short_title": "Mùng 2 Tết",
		"summary": "Không khí du Xuân ấm áp tiếp nối trên đảo: thăm chúc Tết bà con 11 hộ dân, ngư dân Âu Tàu và các đơn vị trực chiến.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "tet",
		"has_cake": true,
		"has_lanterns": true,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "tet_day_3",
		"day": 3,
		"month": 1,
		"title": "Mừng Xuân Trường Sa (Mùng 3 Tết)",
		"short_title": "Mùng 3 Tết",
		"summary": "Ngày Mùng 3 Tết bình yên bên sắc hoa Bàng Vuông, giao lưu thể thao và chúc Tết chiến sĩ Nhà Giàn DK1/15.",
		"kind": "festival",
		"npc_id": "",
		"decor_mode": "tet",
		"has_cake": true,
		"has_lanterns": true,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_cmd_cos",
		"day": 11,
		"month": 5,
		"title": "Sinh nhật Tham mưu trưởng Nguyễn Quang Hùng",
		"short_title": "SN Tham mưu trưởng",
		"summary": "Sinh nhật Trung tá Nguyễn Quang Hùng (Phó Chỉ huy trưởng kiêm Tham mưu trưởng). Gửi lời chúc sức khỏe và mừng tuổi đồng đội.",
		"kind": "officer_birthday",
		"npc_id": "cmd_cos",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_cmd_pol",
		"day": 28,
		"month": 5,
		"title": "Sinh nhật Chính ủy Trần Văn Bình",
		"short_title": "SN Chính ủy Đảo",
		"summary": "Sinh nhật Thượng tá Trần Văn Bình (Chính ủy Quần đảo Trường Sa). Anh em Sở Chỉ Huy chuẩn bị chén trà sen chúc mừng.",
		"kind": "officer_birthday",
		"npc_id": "cmd_pol",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_med_doc",
		"day": 9,
		"month": 6,
		"title": "Sinh nhật Bác sĩ Nguyễn Hữu Phước",
		"short_title": "SN Bác sĩ Phước",
		"summary": "Sinh nhật Bác sĩ Thiếu tá Nguyễn Hữu Phước (Giám đốc Bệnh Viện Quân Dân Y Trường Sa). Chúc anh luôn vững tay nghề vì sức khỏe quân dân.",
		"kind": "officer_birthday",
		"npc_id": "med_doc",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_hq179_cpt",
		"day": 18,
		"month": 7,
		"title": "Sinh nhật Thuyền trưởng HQ-179 Phạm Minh Dũng",
		"short_title": "SN Thuyền trưởng HQ-179",
		"summary": "Sinh nhật Trung tá Phạm Minh Dũng (Thuyền trưởng Kỳ hạm HQ-179 Đinh Tiên Hoàng). Chúc anh và thủy thủ đoàn luôn vững tay lái.",
		"kind": "officer_birthday",
		"npc_id": "hq179_cpt",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_csb8002_cpt",
		"day": 5,
		"month": 8,
		"title": "Sinh nhật Thuyền trưởng CSB 8002 Nguyễn Hữu Tùng",
		"short_title": "SN Thuyền trưởng CSB 8002",
		"summary": "Sinh nhật Thiếu tá Nguyễn Hữu Tùng (Thuyền trưởng Tàu CSB 8002). Chúc anh cùng kíp tàu hoàn thành xuất sắc mọi chuyến cứu hộ và tuần tra.",
		"kind": "officer_birthday",
		"npc_id": "csb8002_cpt",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_cmd_ops",
		"day": 14,
		"month": 9,
		"title": "Sinh nhật Trưởng ban Tác chiến Lê Minh Tuấn",
		"short_title": "SN Trưởng ban Tác chiến",
		"summary": "Sinh nhật Thiếu tá Lê Minh Tuấn (Trưởng ban Tác chiến Sở Chỉ Huy). Chúc anh luôn sắc bén trong công tác tham mưu hiệp đồng.",
		"kind": "officer_birthday",
		"npc_id": "cmd_ops",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_mar_1",
		"day": 8,
		"month": 10,
		"title": "Sinh nhật Đại đội trưởng HQĐB 147 Trần Quốc Việt",
		"short_title": "SN ĐĐT HQĐB 147",
		"summary": "Sinh nhật Đại úy Trần Quốc Việt (Đại đội trưởng Lữ đoàn HQĐB 147). Chúc anh và toàn đơn vị luôn kiên cường, sẵn sàng chiến đấu.",
		"kind": "officer_birthday",
		"npc_id": "mar_1",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_av_1",
		"day": 12,
		"month": 11,
		"title": "Sinh nhật Thiếu tá Nguyễn Hồng Phong",
		"short_title": "SN Thiếu tá Phong",
		"summary": "Sinh nhật Thiếu tá Nguyễn Hồng Phong (Sĩ quan Không phận & Cảnh báo sớm - Đài Hiệp đồng ATC). Chúc mọi chuyến bay Trường Sa cất hạ cánh an toàn tuyệt đối.",
		"kind": "officer_birthday",
		"npc_id": "av_1",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_lib_guitar",
		"day": 4,
		"month": 12,
		"title": "Sinh nhật Thượng úy Đỗ Thành Đạt",
		"short_title": "SN Thượng úy Đạt",
		"summary": "Sinh nhật Thượng úy Đỗ Thành Đạt (Thủ thư & Nghệ sĩ Guitar Nhà Văn Hóa). Tối nay anh em hẹn nhau một bản đàn mừng sinh nhật.",
		"kind": "officer_birthday",
		"npc_id": "lib_guitar",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
	{
		"id": "bday_sch_teacher",
		"day": 16,
		"month": 2,
		"title": "Sinh nhật Cô giáo Nguyễn Minh Thư",
		"short_title": "SN Cô giáo Thư",
		"summary": "Sinh nhật Cô giáo Nguyễn Minh Thư (Trường Tiểu - Trung Học Trường Sa). Các em học sinh và bé Minh Anh chuẩn bị hoa giấy tặng cô.",
		"kind": "officer_birthday",
		"npc_id": "sch_teacher",
		"decor_mode": "",
		"has_cake": false,
		"has_lanterns": false,
		"has_fireworks": false,
		"is_major": false,
	},
]


func get_season_info(for_day_count: int = -1) -> Dictionary:
	var cal: Dictionary = get_calendar_date(for_day_count)
	var m: int = int(cal.get("month", CALENDAR_START_MONTH))
	match m:
		3, 4, 5:
			return {
				"id": "dry",
				"name": "Mùa Khô Nắng Vàng",
				"summary": "Biển êm nắng trong, tầm nhìn xa tốt.",
				"month": m,
				"weather_hint": "Nắng trong, biển lặng, gió nhẹ thuận lợi tuần tra và tham quan đảo.",
			}
		6, 7, 8:
			return {
				"id": "southwest",
				"name": "Mùa Gió Tây Nam",
				"summary": "Gió Tây Nam mát mẻ, thường có mưa rào chiều và cầu vồng.",
				"month": m,
				"weather_hint": "Gió Tây Nam mát mẻ, đôi lúc có mưa rào ngắn buổi chiều và cầu vồng.",
			}
		9, 10, 11:
			return {
				"id": "storm",
				"name": "Mùa Mưa Bão Biển Đông",
				"summary": "Áp thấp nhiệt đới và sóng lớn, cần theo dõi sát biển khơi.",
				"month": m,
				"weather_hint": "Áp thấp nhiệt đới, gió giật và sóng lớn, cần theo dõi sát biển khơi.",
			}
		_:
			return {
				"id": "northeast",
				"name": "Mùa Gió Chướng & Hoa Bàng Vuông",
				"summary": "Gió mùa Đông Bắc, hoa Bàng Vuông nở rộ và không khí đón Xuân.",
				"month": m,
				"weather_hint": "Gió mùa Đông Bắc se mát, hoa Bàng Vuông nở rộ quanh đảo.",
			}


func get_holiday_for_day(for_day_count: int = -1) -> Dictionary:
	var cal: Dictionary = get_calendar_date(for_day_count)
	var d: int = int(cal.get("day", CALENDAR_START_DAY))
	var m: int = int(cal.get("month", CALENDAR_START_MONTH))
	var fallback: Dictionary = {}
	for h: Dictionary in ISLAND_HOLIDAYS_CATALOG:
		if int(h.get("day", 0)) == d and int(h.get("month", 0)) == m:
			if bool(h.get("is_major", false)):
				return h.duplicate(true)
			if fallback.is_empty():
				fallback = h
	if not fallback.is_empty():
		return fallback.duplicate(true)
	return {}


func get_upcoming_holidays(limit: int = 4, from_day_count: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if limit <= 0:
		return out
	var base_day: int = maxi(1, day_count if from_day_count < 0 else from_day_count)
	for offset in range(1, 367):
		var target_day: int = base_day + offset
		var hol: Dictionary = get_holiday_for_day(target_day)
		if hol.is_empty():
			continue
		var cal: Dictionary = get_calendar_date(target_day)
		hol["days_until"] = offset
		hol["target_day_count"] = target_day
		hol["date_short"] = str(cal.get("date_short", "%02d/%02d" % [int(hol.get("day", 1)), int(hol.get("month", 1))]))
		out.append(hol)
		if out.size() >= limit:
			break
	return out


func advance_week_smart(max_days: int = 7) -> Dictionary:
	var steps_cap: int = clampi(max_days, 1, 7)
	var from_day: int = day_count
	var target_day: int = from_day
	var stopped_for_holiday: bool = false
	var matched_holiday: Dictionary = {}

	for step in range(1, steps_cap + 1):
		var cand_day: int = from_day + step
		target_day = cand_day
		var hol: Dictionary = get_holiday_for_day(cand_day)
		if not hol.is_empty():
			var h_kind: String = str(hol.get("kind", ""))
			if bool(hol.get("is_major", false)) or h_kind == "family_birthday" or h_kind == "family_anniversary":
				stopped_for_holiday = true
				matched_holiday = hol
				break

	day_count = target_day
	time_of_day = 6.5
	_recompute_astronomy()

	var cal: Dictionary = get_calendar_date(day_count)
	var season: Dictionary = get_season_info(day_count)
	if matched_holiday.is_empty():
		matched_holiday = get_holiday_for_day(day_count)

	day_changed.emit(day_count)
	calendar_date_changed.emit(cal)

	return {
		"days_advanced": day_count - from_day,
		"from_day": from_day,
		"to_day": day_count,
		"stopped_for_holiday": stopped_for_holiday,
		"holiday": matched_holiday,
		"calendar_date": cal,
		"season": season,
	}


func get_time_period_id(hr: float = -1.0) -> String:
	var raw_hr: float = time_of_day if hr < 0.0 else hr
	var h: float = fposmod(raw_hr if is_finite(raw_hr) else time_of_day, 24.0)
	if h >= 5.0 and h < 6.75:
		return "dawn"
	if h >= 6.75 and h < 11.25:
		return "morning"
	if h >= 11.25 and h < 13.75:
		return "noon"
	if h >= 13.75 and h < 16.75:
		return "afternoon"
	if h >= 16.75 and h < 18.50:
		return "sunset"
	if h >= 18.50 and h < 21.50:
		return "evening"
	return "night"


func get_weather_label_vi() -> String:
	match weather:
		"rain":
			return "Mưa rào"
		"storm":
			return "Bão biển"
		_:
			return "Biển lặng"


func get_weather_icon_id() -> String:
	match weather:
		"storm":
			return "storm"
		"rain":
			return "rain"
		_:
			return "moon" if night_factor > 0.6 else "sun"


func get_weather_emoji() -> String:
	return get_weather_icon_id()


func set_stamina(value: float) -> void:
	var clamped := clampf(value, 0.0, 100.0)
	if not is_equal_approx(stamina, clamped):
		stamina = clamped
		stamina_changed.emit(stamina)
		commander_stats_changed.emit()


func add_stamina(delta_value: float) -> float:
	set_stamina(stamina + delta_value)
	return stamina


func add_prestige(delta_value: float) -> float:
	prestige = clampf(prestige + delta_value, 0.0, 100.0)
	commander_stats_changed.emit()
	return prestige


func add_morale(delta_value: float) -> float:
	morale = clampf(morale + delta_value, 0.0, 100.0)
	commander_stats_changed.emit()
	return morale


func add_family_bond(delta: float) -> void:
	family_bond = clampf(family_bond + delta, 0.0, 100.0)
	family_bond_changed.emit(family_bond)
	commander_stats_changed.emit()


func add_pet_dog_bond(delta: float) -> void:
	pet_dog_bond = clampf(pet_dog_bond + delta, 0.0, 100.0)
	commander_stats_changed.emit()


func add_inventory(item_key: String, delta_amount: int) -> int:
	var cur := int(inventory.get(item_key, 0))
	var nxt := maxi(0, cur + delta_amount)
	inventory[item_key] = nxt
	commander_stats_changed.emit()
	return nxt


func get_commander_display_name() -> String:
	var trimmed := commander_name.strip_edges()
	return trimmed if not trimmed.is_empty() else COMMANDER_NAME


func get_commander_titled_name() -> String:
	return "%s %s" % [COMMANDER_RANK_LABEL, get_commander_display_name()]


func get_family_members() -> Dictionary:
	return {
		"commander": get_commander_display_name(),
		"wife": COMMANDER_WIFE,
		"son": COMMANDER_SON,
		"daughter": COMMANDER_DAUGHTER,
	}


func get_warehouse_stock(stock_key: String) -> int:
	return clampi(int(warehouse_stock.get(stock_key, DEFAULT_WAREHOUSE_STOCK.get(stock_key, 0))), 0, 100)


func set_warehouse_stock(stock_key: String, value: int, emit_signals: bool = true) -> int:
	if not DEFAULT_WAREHOUSE_STOCK.has(stock_key):
		return 0
	var clamped := clampi(value, 0, 100)
	warehouse_stock[stock_key] = clamped
	if emit_signals:
		warehouse_stock_changed.emit(stock_key, clamped)
		commander_stats_changed.emit()
	return clamped


func add_warehouse_stock(stock_key: String, delta_amount: int) -> int:
	if not DEFAULT_WAREHOUSE_STOCK.has(stock_key):
		return 0
	var cur := get_warehouse_stock(stock_key)
	return set_warehouse_stock(stock_key, cur + delta_amount, true)


func reset_warehouse_stock(emit_signals: bool = true) -> void:
	warehouse_stock = DEFAULT_WAREHOUSE_STOCK.duplicate()
	if emit_signals:
		for k in DEFAULT_WAREHOUSE_STOCK.keys():
			warehouse_stock_changed.emit(str(k), int(warehouse_stock[k]))
		commander_stats_changed.emit()


func get_warehouse_stock_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for k in DEFAULT_WAREHOUSE_STOCK.keys():
		out[k] = get_warehouse_stock(str(k))
	return out


func import_warehouse_stock(raw_stock: Dictionary) -> void:
	warehouse_stock = DEFAULT_WAREHOUSE_STOCK.duplicate()
	if not raw_stock.is_empty():
		for k in DEFAULT_WAREHOUSE_STOCK.keys():
			if raw_stock.has(k):
				var v: Variant = raw_stock[k]
				if v is int or v is float:
					warehouse_stock[k] = clampi(int(roundf(float(v))), 0, 100)
	for k in DEFAULT_WAREHOUSE_STOCK.keys():
		warehouse_stock_changed.emit(str(k), int(warehouse_stock[k]))
	commander_stats_changed.emit()


func set_gps_pin(label: String, world_pos: Vector3, icon: String = "gps") -> void:
	gps_active = true
	gps_label = label
	gps_target = world_pos
	gps_icon = UIIcons.resolve_icon_id(icon) if UIIcons != null else "gps"
	gps_changed.emit(true, label, world_pos)


func clear_gps_pin() -> void:
	gps_active = false
	gps_label = ""
	gps_changed.emit(false, "", Vector3.ZERO)


func get_outfit_name(idx: int = -1) -> String:
	var use_idx := current_outfit if idx < 0 else idx
	use_idx = clampi(use_idx, 0, OUTFIT_NAMES.size() - 1)
	return OUTFIT_NAMES[use_idx]


func get_outfit_id(idx: int = -1) -> String:
	var use_idx := current_outfit if idx < 0 else idx
	use_idx = clampi(use_idx, 0, OUTFIT_IDS.size() - 1)
	return OUTFIT_IDS[use_idx]


func set_outfit_by_id(outfit_id: String) -> String:
	var idx := OUTFIT_IDS.find(outfit_id)
	if idx < 0:
		idx = 0
	return set_outfit(idx)


func set_outfit(idx: int) -> String:
	var clamped := clampi(idx, 0, OUTFIT_NAMES.size() - 1)
	current_outfit = clamped
	var label := OUTFIT_NAMES[clamped]
	outfit_changed.emit(current_outfit, label)
	return label


func set_phuong_anh_outfit_override(outfit_id: String) -> void:
	var clean_id := outfit_id.strip_edges()
	if not PHUONG_ANH_OUTFIT_IDS.has(clean_id):
		clean_id = "auto"
	phuong_anh_outfit_override = clean_id
	phuong_anh_outfit_changed.emit(phuong_anh_outfit_override)


func get_phuong_anh_outfit_label(outfit_id: String = "") -> String:
	var key := phuong_anh_outfit_override if outfit_id.is_empty() else outfit_id
	var idx := PHUONG_ANH_OUTFIT_IDS.find(key)
	if idx < 0:
		idx = 0
	return PHUONG_ANH_OUTFIT_LABELS[idx]


func apply_buff(buff_name: String, duration_sec: float = 120.0) -> void:
	if buff_name.is_empty():
		return
	var dur := maxf(duration_sec, 10.0)
	if buff_name == active_buff:
		buff_timer = maxf(buff_timer, dur)
	else:
		active_buff = buff_name
		buff_timer = dur
	buff_changed.emit(active_buff, buff_timer)


func trigger_radar_long_scan(duration_sec: float = 45.0) -> void:
	radar_long_scan_timer = maxf(radar_long_scan_timer, maxf(duration_sec, 10.0))
	radar_scan_triggered.emit(radar_long_scan_timer)


func add_trophy_entry(category: String, title: String, detail: String) -> void:
	for entry in trophies_log:
		if str(entry.get("title", "")) == title:
			return
	trophies_log.append({
		"category": category,
		"title": title,
		"detail": detail,
	})


func detect_nearby_wonder(world_pos: Vector3) -> Dictionary:
	var best_undiscovered: Dictionary = {}
	var best_undiscovered_norm: float = INF
	var best_any: Dictionary = {}
	var best_any_norm: float = INF
	var sat_pts: Array[Vector3] = [
		Vector3(-720.0, 4.0, -1650.0),
		Vector3(1320.0, 4.0, 340.0),
		Vector3(-1350.0, 4.0, -280.0),
	]

	for w in WONDERS_CATALOG:
		var wid: String = str(w["id"])
		var dist: float = INF
		var wrad: float = maxf(float(w["radius"]), 1.0)
		if wid == "blue_whale":
			dist = world_pos.distance_to(whale_world_pos)
			wrad = 240.0
		elif wid == "satellite_islands":
			wrad = 340.0
			for sp in sat_pts:
				dist = minf(dist, world_pos.distance_to(sp))
		elif wid == "bang_vuong_night":
			if bang_vuong_bloom <= 0.25:
				continue
			var bv_pos: Vector3 = w["pos"]
			wrad = minf(wrad, 95.0)
			dist = world_pos.distance_to(bv_pos)
		else:
			var wpos: Vector3 = w["pos"]
			dist = world_pos.distance_to(wpos)

		if dist <= wrad:
			var norm_d := dist / wrad
			if not discovered_wonders.has(wid):
				if norm_d < best_undiscovered_norm:
					best_undiscovered_norm = norm_d
					best_undiscovered = w
			if norm_d < best_any_norm:
				best_any_norm = norm_d
				best_any = w

	if not best_undiscovered.is_empty():
		return best_undiscovered
	return best_any


func register_photo(file_path: String, title: String, wonder_id: String = "") -> Dictionary:
	var entry := {
		"path": file_path,
		"title": title,
		"wonder_id": wonder_id,
		"time": get_time_string(),
		"day": day_count,
	}
	photo_album.insert(0, entry)
	if photo_album.size() > 24:
		var kept_paths: Dictionary = {}
		for k in range(24):
			var kp := str(photo_album[k].get("path", ""))
			if not kp.is_empty():
				kept_paths[kp] = true
		for idx in range(24, photo_album.size()):
			var old_path := str(photo_album[idx].get("path", ""))
			if old_path.begins_with(PHOTOS_DIR) and old_path.ends_with(".png") and not kept_paths.has(old_path):
				if FileAccess.file_exists(old_path):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))
		photo_album.resize(24)

	if not wonder_id.is_empty() and not discovered_wonders.has(wonder_id):
		discovered_wonders.append(wonder_id)
		add_prestige(5.0)
		add_morale(4.0)
		add_trophy_entry("7 Kỳ Quan Trường Sa", title, "Đã ghi lại hình ảnh Kỳ Quan vào Album Thủ Trưởng (Ngày %d, %s)." % [day_count, get_time_string()])
		wonder_discovered.emit(wonder_id, title)
	else:
		add_morale(1.0)

	photo_saved.emit(entry)
	return entry


func _resolve_viewport_scaling_mode() -> Viewport.Scaling3DMode:
	var drv := RenderingServer.get_current_rendering_driver_name().to_lower()
	if OS.has_feature("ios") and drv == "metal":
		var rd := RenderingServer.get_rendering_device()
		if rd != null and rd.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL):
			return Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	return Viewport.SCALING_3D_MODE_BILINEAR


func sync_viewport_graphics_settings() -> void:
	var is_mob := is_mobile_platform()
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_mode = _resolve_viewport_scaling_mode()
		vp.scaling_3d_scale = clampf(resolution_3d_scale, 0.65, 1.0)
		match graphics_quality:
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
			1:
				vp.msaa_3d = Viewport.MSAA_2X
			2:
				vp.msaa_3d = Viewport.MSAA_2X if is_mob else Viewport.MSAA_4X
	Engine.max_fps = clampi(fps_cap, 30, 60)


func apply_graphics_quality(level: int, emit_changed: bool = true) -> void:
	graphics_quality = clampi(level, 0, 2)
	var is_mob := is_mobile_platform()
	match graphics_quality:
		0: # Mượt (Thermal / battery priority)
			resolution_3d_scale = 0.75 if is_mob else 0.85
			ocean_battery_saver = true
		1: # Cao · Mặc định (Full HD+ MetalFX on iPhone / native on PC)
			resolution_3d_scale = 0.85 if is_mob else 1.0
			ocean_battery_saver = is_mob and not _ocean_battery_saver_user_disabled
		2: # Tối Đa (95% MetalFX + 2x MSAA on iPhone; 100% + 4x MSAA on PC)
			resolution_3d_scale = 0.95 if is_mob else 1.0
			ocean_battery_saver = false
	sync_viewport_graphics_settings()
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_fps_cap(cap: int, emit_changed: bool = true) -> void:
	fps_cap = clampi(cap, 30, 60)
	Engine.max_fps = fps_cap
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_resolution_3d_scale(val: float, emit_changed: bool = true) -> void:
	resolution_3d_scale = clampf(val, 0.65, 1.0)
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_mode = _resolve_viewport_scaling_mode()
		vp.scaling_3d_scale = resolution_3d_scale
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_ocean_battery_saver(enabled: bool, emit_changed: bool = true) -> void:
	ocean_battery_saver = enabled
	_ocean_battery_saver_user_disabled = not enabled
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_hud_ui_scale(scale: float, emit_changed: bool = true) -> void:
	hud_ui_scale = clampf(scale, 0.85, 1.35)
	if not _loading_settings:
		_cli_force_hud_scale = false
		_persisted_hud_ui_scale = hud_ui_scale
	var win := get_window()
	if win != null:
		win.content_scale_factor = hud_ui_scale
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_joystick_fixed(fixed: bool, emit_changed: bool = true) -> void:
	joystick_fixed = fixed
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_joystick_scale(scale: float, emit_changed: bool = true, persist: bool = true) -> void:
	joystick_scale = clampf(scale, 0.75, 1.50)
	if emit_changed:
		if persist and not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_joystick_offset(offset: Vector2, emit_changed: bool = true, persist: bool = true) -> void:
	joystick_offset = Vector2(clampf(offset.x, 0.0, 1.0), clampf(offset.y, 0.0, 1.0))
	if emit_changed:
		if persist and not _loading_settings:
			save_settings()
		settings_changed.emit()


func reset_joystick_defaults() -> void:
	joystick_fixed = true
	joystick_scale = 1.0
	joystick_offset = Vector2(0.12, 0.12)
	if not _loading_settings:
		save_settings()
	settings_changed.emit()


func apply_show_virtual_joystick(enabled: bool, emit_changed: bool = true) -> void:
	show_virtual_joystick = enabled
	if not _loading_settings:
		_cli_force_joystick = false
		_persisted_virtual_joystick = enabled
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_show_perf_analog_hud(enabled: bool, emit_changed: bool = true) -> void:
	show_perf_analog_hud = enabled
	if not _loading_settings:
		_cli_force_perf_hud = false
		_persisted_perf_analog_hud = enabled
	if emit_changed:
		if not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_touch_sensitivity(val: float, emit_changed: bool = true, persist: bool = true) -> void:
	touch_sensitivity = clampf(val, 0.4, 2.0)
	if emit_changed:
		if persist and not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_master_volume(val: float, emit_changed: bool = true, persist: bool = true) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	var db := -80.0 if master_volume <= 0.01 else linear_to_db(master_volume)
	AudioServer.set_bus_volume_db(0, db)
	if emit_changed:
		if persist and not _loading_settings:
			save_settings()
		settings_changed.emit()


func apply_auto_play_intro_cinematic(enabled: bool, persist: bool = true) -> void:
	auto_play_intro_cinematic = enabled
	if persist:
		save_settings()
	settings_changed.emit()


func mark_intro_cinematic_watched(persist: bool = true) -> void:
	if has_watched_intro_cinematic:
		return
	has_watched_intro_cinematic = true
	if persist:
		save_settings()
	settings_changed.emit()


func export_settings_dict() -> Dictionary:
	return {
		"graphics_quality": graphics_quality,
		"resolution_3d_scale": resolution_3d_scale,
		"fps_cap": fps_cap,
		"ocean_battery_saver": ocean_battery_saver,
		"ocean_battery_saver_user_disabled": _ocean_battery_saver_user_disabled,
		"hud_ui_scale": _persisted_hud_ui_scale if _cli_force_hud_scale else hud_ui_scale,
		"touch_sensitivity": touch_sensitivity,
		"master_volume": master_volume,
		"wave_scale_level": wave_scale_level,
		"wind_from_deg": _target_wind_from_deg,
		"wind_beaufort_level": wind_beaufort_level,
		"wave_override_enabled": wave_override_enabled,
		"event_pacing_mode": event_pacing_mode,
		"virtual_joystick_enabled": _persisted_virtual_joystick if _cli_force_joystick else show_virtual_joystick,
		"joystick_fixed": joystick_fixed,
		"joystick_scale": joystick_scale,
		"joystick_offset": [joystick_offset.x, joystick_offset.y],
		"show_perf_analog_hud": _persisted_perf_analog_hud if _cli_force_perf_hud else show_perf_analog_hud,
		"auto_play_intro_cinematic": auto_play_intro_cinematic,
		"has_watched_intro_cinematic": has_watched_intro_cinematic,
	}


func import_settings_dict(d: Dictionary, persist: bool = false) -> void:
	var prev_loading := _loading_settings
	_loading_settings = true
	var is_mob := is_mobile_platform()
	if d.has("ocean_battery_saver_user_disabled"):
		_ocean_battery_saver_user_disabled = bool(d.get("ocean_battery_saver_user_disabled", false))
	else:
		_ocean_battery_saver_user_disabled = false
	apply_graphics_quality(int(d.get("graphics_quality", graphics_quality)), false)
	if d.has("resolution_3d_scale"):
		apply_resolution_3d_scale(float(d.get("resolution_3d_scale", resolution_3d_scale)), false)
	var default_fps := 30 if is_mob else 60
	var next_fps := int(d["fps_cap"]) if (d.has("fps_cap") and (d["fps_cap"] is int or d["fps_cap"] is float)) else default_fps
	apply_fps_cap(next_fps, false)
	if d.has("ocean_battery_saver"):
		ocean_battery_saver = bool(d.get("ocean_battery_saver", is_mob))
	var default_scale := 1.15 if is_mob else 1.0
	var next_scale := float(d.get("hud_ui_scale", default_scale))
	_persisted_hud_ui_scale = clampf(next_scale, 0.85, 1.35)
	_cli_force_hud_scale = false
	apply_hud_ui_scale(next_scale, false)
	apply_touch_sensitivity(float(d.get("touch_sensitivity", touch_sensitivity)), false, false)
	apply_master_volume(float(d.get("master_volume", master_volume)), false, false)
	if d.has("wind_from_deg") and (d["wind_from_deg"] is float or d["wind_from_deg"] is int):
		var loaded_deg := fposmod(float(d["wind_from_deg"]), 360.0)
		_target_wind_from_deg = loaded_deg
		wind_from_deg = loaded_deg
		var lrad := deg_to_rad(wind_from_deg)
		wind_dir_xz = Vector2(-sin(lrad), cos(lrad)).normalized()
	if d.has("wave_override_enabled"):
		wave_override_enabled = bool(d.get("wave_override_enabled", false))
	else:
		wave_override_enabled = false
	_wind_auto_boosted_from = -1
	if d.has("wind_beaufort_level") and (d["wind_beaufort_level"] is int or d["wind_beaufort_level"] is float):
		wind_beaufort_level = clampi(int(roundf(float(d["wind_beaufort_level"]))), 0, WIND_BEAUFORT_KMH.size() - 1)
	elif d.has("wave_scale_level"):
		var legacy_lvl := clampi(int(d.get("wave_scale_level", 2)), 0, WAVE_LEVEL_SCALES.size() - 1)
		wind_beaufort_level = clampi(legacy_lvl * 2, 0, WIND_BEAUFORT_KMH.size() - 1)
	if d.has("wave_scale_level"):
		wave_scale_level = clampi(int(d.get("wave_scale_level", 2)), 0, WAVE_LEVEL_SCALES.size() - 1)
	if d.has("event_pacing_mode"):
		var loaded_pacing := str(d.get("event_pacing_mode", "balanced")).strip_edges().to_lower()
		event_pacing_mode = loaded_pacing if EVENT_PACING_MODES.has(loaded_pacing) else "balanced"
	_apply_weather_targets(true)
	var def_joy := is_mob or DisplayServer.is_touchscreen_available()
	if d.has("virtual_joystick_enabled"):
		show_virtual_joystick = bool(d.get("virtual_joystick_enabled", def_joy))
	elif d.has("show_virtual_joystick"):
		show_virtual_joystick = bool(d.get("show_virtual_joystick", def_joy))
	_persisted_virtual_joystick = show_virtual_joystick
	_cli_force_joystick = false
	joystick_fixed = bool(d.get("joystick_fixed", true))
	joystick_scale = clampf(float(d.get("joystick_scale", 1.0)), 0.75, 1.50)
	var joff: Variant = d.get("joystick_offset")
	if joff is Array and (joff as Array).size() >= 2:
		var jx: Variant = (joff as Array)[0]
		var jy: Variant = (joff as Array)[1]
		if (jx is float or jx is int) and (jy is float or jy is int):
			joystick_offset = Vector2(clampf(float(jx), 0.0, 1.0), clampf(float(jy), 0.0, 1.0))
	elif joff is Vector2:
		var jv := joff as Vector2
		joystick_offset = Vector2(clampf(jv.x, 0.0, 1.0), clampf(jv.y, 0.0, 1.0))
	if d.has("show_perf_analog_hud"):
		show_perf_analog_hud = bool(d.get("show_perf_analog_hud", show_perf_analog_hud))
	_persisted_perf_analog_hud = show_perf_analog_hud
	_cli_force_perf_hud = false
	if d.has("auto_play_intro_cinematic"):
		auto_play_intro_cinematic = bool(d.get("auto_play_intro_cinematic", true))
	if d.has("has_watched_intro_cinematic"):
		has_watched_intro_cinematic = bool(d.get("has_watched_intro_cinematic", false))
	_loading_settings = prev_loading
	if persist:
		save_settings()
	settings_changed.emit()


func save_settings() -> bool:
	if _loading_settings:
		return false
	var tmp_path := SETTINGS_PATH + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(export_settings_dict(), "\t"))
	f.flush()
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_dst := ProjectSettings.globalize_path(SETTINGS_PATH)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		if FileAccess.file_exists(SETTINGS_PATH):
			DirAccess.remove_absolute(abs_dst)
			err = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err != OK:
			if FileAccess.file_exists(tmp_path):
				DirAccess.remove_absolute(abs_tmp)
			return false
	return true


func load_settings() -> bool:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return false
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return false
	import_settings_dict(parsed as Dictionary, false)
	return true


func save_game_state(_player_pos: Vector3 = Vector3.ZERO, _player_yaw: float = 0.0) -> bool:
	# Legacy entry point: delegate strictly to SaveManager (Schema v8 atomic save)
	# so an existing v8 save can never be accidentally downgraded to legacy schema v7.
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_game"):
		return bool(sm.call("save_game", "legacy_api"))
	push_warning("[GameState] save_game_state() skipped: SaveManager autoload unavailable (refusing legacy v7 downgrade).")
	return false


func load_game_state() -> Dictionary:
	# Legacy entry point: delegate strictly to SaveManager (Schema v8 atomic load).
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("load_game"):
		if not bool(sm.call("load_game")):
			return {}
		if sm.has_method("_read_valid_save_dict"):
			var loaded: Variant = sm.call("_read_valid_save_dict")
			if loaded is Dictionary and not (loaded as Dictionary).is_empty():
				return loaded as Dictionary
		return {"loaded": true, "version": 8}
	push_warning("[GameState] load_game_state() skipped: SaveManager autoload unavailable.")
	return {}


func _apply_weather_targets(immediate: bool) -> void:
	var base_wave := 0.62
	match weather:
		"rain":
			_target_rain = 0.78
			_target_storm = 0.36
			base_wave = 1.12
		"storm":
			_target_rain = 1.0
			_target_storm = 1.0
			base_wave = 2.05
		_:
			_target_rain = 0.0
			_target_storm = 0.0
			base_wave = 0.62

	wind_beaufort_level = clampi(wind_beaufort_level, 0, WIND_BEAUFORT_KMH.size() - 1)
	if not wave_override_enabled:
		wave_scale_level = beaufort_to_wave_level(wind_beaufort_level)
		if wind_beaufort_level >= 9:
			var storm_t := clampf(float(wind_beaufort_level - 9) / 3.0, 0.0, 1.0)
			base_wave = maxf(base_wave, lerpf(1.75, 2.05, storm_t))
		elif wind_beaufort_level >= 7:
			var rough_t := clampf(float(wind_beaufort_level - 6) / 3.0, 0.0, 1.0)
			base_wave = maxf(base_wave, lerpf(0.95, 1.55, rough_t))
	_target_wind_speed_kmh = WIND_BEAUFORT_KMH[wind_beaufort_level]
	_target_wind = wind_kmh_to_strength(_target_wind_speed_kmh)

	var wave_scale := WAVE_LEVEL_SCALES[clampi(wave_scale_level, 0, WAVE_LEVEL_SCALES.size() - 1)]
	_target_wave_height = clampf(base_wave * wave_scale, 0.18, 6.65)

	if immediate:
		rain_factor = _target_rain
		storm_factor = _target_storm
		wave_height = _target_wave_height
		wind_from_deg = fposmod(_target_wind_from_deg, 360.0)
		var rad := deg_to_rad(wind_from_deg)
		wind_dir_xz = Vector2(-sin(rad), cos(rad)).normalized()
		wind_speed_kmh = _target_wind_speed_kmh
		wind_strength = _target_wind
		_last_emitted_wind_deg = wind_from_deg
		_last_emitted_wind_kmh = wind_speed_kmh
		wind_changed.emit(wind_from_deg, wind_speed_kmh, wind_dir_xz)


func _recompute_astronomy() -> void:
	_astro_last_time = time_of_day
	_astro_last_storm = storm_factor
	_astro_last_rain = rain_factor
	var solar_angle := ((time_of_day - 6.0) / 24.0) * TAU
	var sin_a := sin(solar_angle)
	var cos_a := cos(solar_angle)

	var raw_sun := Vector3(cos_a * 0.94, sin_a * 0.92, 0.34 - sin_a * 0.14)
	sun_direction = raw_sun.normalized()

	var raw_moon := Vector3(-cos_a * 0.90, -sin_a * 0.85, -0.32)
	moon_direction = raw_moon.normalized()

	var sun_elev := sun_direction.y
	day_factor = smoothstep(-0.08, 0.24, sun_elev)
	night_factor = 1.0 - day_factor
	sunset_factor = clampf(1.0 - absf(sun_elev - 0.16) * 2.8, 0.0, 1.0) * (1.0 - storm_factor * 0.65)

	if time_of_day >= 18.25:
		bang_vuong_bloom = smoothstep(18.25, 18.75, time_of_day)
	elif time_of_day <= 5.75:
		bang_vuong_bloom = 1.0 - smoothstep(5.25, 5.75, time_of_day)
	else:
		bang_vuong_bloom = 0.0

	lighthouse_active = (time_of_day >= 17.85 or time_of_day <= 5.85) or storm_factor > 0.65

	var c_day_horiz := Color(0.48, 0.68, 0.84)
	var c_storm_horiz := Color(0.26, 0.33, 0.40)
	var c_sunset_horiz := Color(0.94, 0.54, 0.30)
	var c_night_horiz := Color(0.025, 0.068, 0.135)

	var h := c_day_horiz.lerp(c_storm_horiz, storm_factor * 0.85)
	h = h.lerp(c_sunset_horiz, sunset_factor * 0.62)
	horizon_color = h.lerp(c_night_horiz, night_factor)

	var c_day_zen := Color(0.075, 0.25, 0.56)
	var c_storm_zen := Color(0.13, 0.18, 0.25)
	var c_night_zen := Color(0.008, 0.020, 0.055)
	zenith_color = c_day_zen.lerp(c_storm_zen, storm_factor * 0.82).lerp(c_night_zen, night_factor)

	if sun_elev >= -0.02:
		active_light_direction = sun_direction
		var warm_sun := Color(1.0, 0.62, 0.30)
		var noon_sun := Color(1.0, 0.96, 0.90)
		var storm_sun := Color(0.74, 0.80, 0.88)
		light_color = noon_sun.lerp(warm_sun, clampf(sunset_factor * 0.92, 0.0, 1.0)).lerp(storm_sun, storm_factor * 0.65)
		light_energy = lerpf(0.42, 1.48, smoothstep(-0.04, 0.65, sun_elev)) * (1.0 - storm_factor * 0.42)
	else:
		active_light_direction = Vector3(moon_direction.x, maxf(moon_direction.y, 0.18), moon_direction.z).normalized()
		light_color = Color(0.62, 0.78, 1.0)
		light_energy = lerpf(0.26, 0.46, night_factor) * (1.0 - storm_factor * 0.48)

	# V5.0 Wave 1: Crisp iPhone OLED AgX ambient (0.48 noon / ~0.42 golden hour / 0.36 readable silver-blue night)
	var base_ambient := lerpf(0.36, 0.48, day_factor)
	base_ambient = lerpf(base_ambient, 0.42, clampf(sunset_factor * 0.65, 0.0, 1.0))
	ambient_energy = base_ambient * (1.0 - storm_factor * 0.16)
	fog_density = lerpf(0.00022, 0.00135, storm_factor * 0.85 + rain_factor * 0.25)
	if night_factor > 0.5:
		fog_density = maxf(fog_density, 0.00042)
