extends Node

## Global 24h Astronomical Clock, Weather System & Shared Vessel Telemetry (Autoload: GameState)
## Drives sky scattering, single DirectionalLight3D, ocean swells, lighthouse beam,
## night-blooming Bang Vuong flowers (18:30-05:30), and fishing boat schedules.

signal weather_changed(weather_name: String)
signal day_changed(day_number: int)
signal stamina_changed(new_stamina: float)
signal outfit_changed(outfit_idx: int, outfit_name: String)
signal buff_changed(buff_name: String, time_left: float)
signal radar_scan_triggered(duration: float)

const WEATHER_STATES: PackedStringArray = ["calm", "rain", "storm"]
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

## In-game clock in hours [0.0, 24.0). Default 06:45 crisp golden Truong Sa sunrise.
var time_of_day: float = 6.75
## Minutes of game-time per real-world second (default 1.0 => 24 real min per full day).
var time_speed_minutes_per_sec: float = 1.0
var time_paused: bool = false
var day_count: int = 1

## Weather state: "calm", "rain", "storm"
var weather: String = "calm"
var _target_rain: float = 0.0
var _target_storm: float = 0.0
var _target_wave_height: float = 0.62
var _target_wind: float = 0.45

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
var light_energy: float = 1.15
var ambient_energy: float = 0.85
var fog_density: float = 0.00034

## Live vessel wake telemetry consumed by gerstner_ocean.gdshader (Kelvin V-wakes)
var sub_pos: Vector2 = Vector2(68.0, 18.0)
var sub_dir: Vector2 = Vector2(1.0, 0.0)
var sub_speed: float = 0.0
var sub_surf: float = 1.0

var aux_pos: Vector2 = Vector2(106.0, -16.5)
var aux_dir: Vector2 = Vector2(0.7, -0.7).normalized()
var aux_speed: float = 0.0

## Wave 3 Commander Life Stats, 4 Outfits, Active Buffs, Radar Scan & Trophies Diary
var stamina: float = 100.0
var current_outfit: int = 0
var active_buff: String = ""
var buff_timer: float = 0.0
var radar_long_scan_timer: float = 0.0
var trophies_log: Array[Dictionary] = [
	{
		"category": "Kỷ vật Hải Quân",
		"title": "Mô hình Tàu Ngầm Hạt Nhân SSN-189 Bạch Đằng",
		"detail": "Tỷ lệ 1:100 chế tác từ đồng và gỗ lũa Trường Sa. Ghi dấu chiến công tuần tra bảo vệ thềm lục địa và tuyến hàng hải trọng yếu Biển Đông.",
	},
	{
		"category": "Kỳ quan Trường Sa",
		"title": "Cột Mốc Chủ Quyền & Hải Đăng 30m",
		"detail": "Tọa độ thiêng liêng 08°38'30\" Bắc - 111°55'55\" Đông. Ngọn hải đăng chiếu sáng suốt đêm dẫn đường cho tàu cá ngư dân về Âu tàu tránh bão.",
	},
	{
		"category": "Thiên nhiên Đảo Xa",
		"title": "Tiêu bản Quả & Hoa Bàng Vuông Nở Đêm",
		"detail": "Loài hoa kiên cường chỉ bung nở rực rỡ từ 18:30 đến 05:30 sáng dưới gió mặn trùng khơi, tỏa hương dịu nhẹ khắp khuôn viên Nhà Đảo Trưởng.",
	},
	{
		"category": "Thư Đất Liền",
		"title": "Tập Thư Tay Chuyến Tàu HQ-561",
		"detail": "Những lá thư đầy yêu thương từ gia đình, học sinh cả nước và Bộ Tư lệnh Vùng 4 Hải Quân gửi ra qua Bưu cục Cảng Đất Liền.",
	},
	{
		"category": "Nhật ký Đảo Trưởng",
		"title": "Sổ Trực Ban & Ghi Chép Hải Trình",
		"detail": "Ngày 1: Kiểm tra SSCĐ hai trận địa S-400 & Bastion-P, thăm bà con thị trấn, tiếp tế nước ngọt Âu tàu và chuẩn bị chuyến bay thăm Nhà Giàn DK1/15.",
	},
]

var _elapsed_time: float = 0.0


func _ready() -> void:
	_apply_weather_targets(true)
	_recompute_astronomy()


func _process(delta: float) -> void:
	_elapsed_time += delta

	if not time_paused:
		time_of_day += (delta * time_speed_minutes_per_sec) / 60.0
		if time_of_day >= 24.0:
			time_of_day -= 24.0
			day_count += 1
			day_changed.emit(day_count)

	var blend := clampf(delta * 0.85, 0.0, 1.0)
	rain_factor = lerpf(rain_factor, _target_rain, blend)
	storm_factor = lerpf(storm_factor, _target_storm, blend)
	wave_height = lerpf(wave_height, _target_wave_height, blend)
	wind_strength = lerpf(wind_strength, _target_wind, blend)

	if buff_timer > 0.0:
		buff_timer = maxf(0.0, buff_timer - delta)
		if buff_timer <= 0.0 and not active_buff.is_empty():
			active_buff = ""
			buff_changed.emit("", 0.0)

	if radar_long_scan_timer > 0.0:
		radar_long_scan_timer = maxf(0.0, radar_long_scan_timer - delta)

	_recompute_astronomy()


func set_time_hours(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)
	_recompute_astronomy()


func advance_time_hours(delta_hours: float) -> void:
	set_time_hours(time_of_day + delta_hours)


func set_weather(new_weather: String, immediate: bool = false) -> void:
	var normalized := new_weather.to_lower()
	if not WEATHER_STATES.has(normalized):
		normalized = "calm"
	if weather == normalized and not immediate:
		return
	weather = normalized
	_apply_weather_targets(immediate)
	weather_changed.emit(weather)


func cycle_weather() -> String:
	var idx := WEATHER_STATES.find(weather)
	var next_w := WEATHER_STATES[(idx + 1) % WEATHER_STATES.size()]
	set_weather(next_w, false)
	return next_w


func cycle_time_speed() -> float:
	if time_speed_minutes_per_sec < 5.0:
		time_speed_minutes_per_sec = 20.0
	elif time_speed_minutes_per_sec < 40.0:
		time_speed_minutes_per_sec = 90.0
	else:
		time_speed_minutes_per_sec = 1.0
	return time_speed_minutes_per_sec


func get_time_string() -> String:
	var total_mins := int(floor(time_of_day * 60.0)) % 1440
	var hh := int(total_mins / 60)
	var mm := total_mins % 60
	return "%02d:%02d" % [hh, mm]


func get_weather_label_vi() -> String:
	match weather:
		"rain":
			return "Mưa rào"
		"storm":
			return "Bão biển"
		_:
			return "Biển lặng"


func set_stamina(value: float) -> void:
	var clamped := clampf(value, 0.0, 100.0)
	if not is_equal_approx(stamina, clamped):
		stamina = clamped
		stamina_changed.emit(stamina)


func add_stamina(delta_value: float) -> float:
	set_stamina(stamina + delta_value)
	return stamina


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


func apply_buff(buff_name: String, duration_sec: float = 120.0) -> void:
	if buff_name.is_empty():
		return
	active_buff = buff_name
	buff_timer = maxf(buff_timer, maxf(duration_sec, 10.0))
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


func _apply_weather_targets(immediate: bool) -> void:
	match weather:
		"rain":
			_target_rain = 0.78
			_target_storm = 0.36
			_target_wave_height = 1.12
			_target_wind = 0.92
		"storm":
			_target_rain = 1.0
			_target_storm = 1.0
			_target_wave_height = 2.05
			_target_wind = 1.75
		_:
			_target_rain = 0.0
			_target_storm = 0.0
			_target_wave_height = 0.62
			_target_wind = 0.45

	if immediate:
		rain_factor = _target_rain
		storm_factor = _target_storm
		wave_height = _target_wave_height
		wind_strength = _target_wind


func _recompute_astronomy() -> void:
	# Solar arc: sunrise ~06:00 (+X East), zenith 12:00 (tropical ~72 deg elev), sunset ~18:00 (-X West)
	var solar_angle := ((time_of_day - 6.0) / 24.0) * TAU
	var sin_a := sin(solar_angle)
	var cos_a := cos(solar_angle)

	# Slight tropical southern inclination so shadows look sculpted across Truong Sa landmarks
	var raw_sun := Vector3(cos_a * 0.94, sin_a * 0.92, 0.34 - sin_a * 0.14)
	sun_direction = raw_sun.normalized()

	var raw_moon := Vector3(-cos_a * 0.90, -sin_a * 0.85, -0.32)
	moon_direction = raw_moon.normalized()

	var sun_elev := sun_direction.y
	day_factor = smoothstep(-0.08, 0.24, sun_elev)
	night_factor = 1.0 - day_factor
	sunset_factor = clampf(1.0 - absf(sun_elev - 0.11) * 4.4, 0.0, 1.0) * (1.0 - storm_factor * 0.65)

	# Bang Vuong nocturnal blossoms open 18:30 -> 05:30 with smooth 25-min ramp
	if time_of_day >= 18.25:
		bang_vuong_bloom = smoothstep(18.25, 18.75, time_of_day)
	elif time_of_day <= 5.75:
		bang_vuong_bloom = 1.0 - smoothstep(5.25, 5.75, time_of_day)
	else:
		bang_vuong_bloom = 0.0

	lighthouse_active = (time_of_day >= 17.85 or time_of_day <= 5.85) or storm_factor > 0.65

	# Horizon & Zenith atmospheric colors
	var c_day_horiz := Color(0.56, 0.77, 0.91)
	var c_storm_horiz := Color(0.28, 0.35, 0.42)
	var c_sunset_horiz := Color(0.92, 0.56, 0.34)
	var c_night_horiz := Color(0.03, 0.075, 0.145)

	var h := c_day_horiz.lerp(c_storm_horiz, storm_factor * 0.85)
	h = h.lerp(c_sunset_horiz, sunset_factor * 0.58)
	horizon_color = h.lerp(c_night_horiz, night_factor)

	var c_day_zen := Color(0.085, 0.31, 0.68)
	var c_storm_zen := Color(0.14, 0.19, 0.26)
	var c_night_zen := Color(0.008, 0.022, 0.058)
	zenith_color = c_day_zen.lerp(c_storm_zen, storm_factor * 0.82).lerp(c_night_zen, night_factor)

	# Single DirectionalLight3D tracks Sun during day, transitions cleanly to Moon at night
	if sun_elev >= -0.02:
		active_light_direction = sun_direction
		var warm_sun := Color(1.0, 0.68, 0.42)
		var noon_sun := Color(1.0, 0.97, 0.91)
		var storm_sun := Color(0.76, 0.82, 0.88)
		light_color = noon_sun.lerp(warm_sun, sunset_factor * 0.82).lerp(storm_sun, storm_factor * 0.65)
		light_energy = lerpf(0.22, 1.38, day_factor) * (1.0 - storm_factor * 0.48)
	else:
		# Moonlight direction stays above horizon so shadows never flip from underground
		active_light_direction = Vector3(moon_direction.x, maxf(moon_direction.y, 0.18), moon_direction.z).normalized()
		light_color = Color(0.52, 0.68, 0.95)
		light_energy = lerpf(0.20, 0.38, night_factor) * (1.0 - storm_factor * 0.55)

	ambient_energy = lerpf(0.24, 0.68, day_factor) * (1.0 - storm_factor * 0.25)
	fog_density = lerpf(0.00028, 0.00145, storm_factor * 0.85 + rain_factor * 0.25)
	if night_factor > 0.5:
		fog_density = maxf(fog_density, 0.00046)
