extends Node3D
class_name MeteoStationInterior

## Hydro-Meteorological Station ("Trạm Khí Tượng Thủy Văn Trường Sa" — building_id: "meteo_station")
## 10m x 8m x 3.5m weather monitoring lab featuring:
## - Live SubViewport Barometer / Wind / Wave / Storm Warning Monitor (512x256, throttled ~10 Hz)
##   synced directly to GameState.weather, GameState.wind_strength, GameState.wave_height & GameState.get_time_string()
## - Smoothly rotating paper-drum Barograph Cylinder inside brass/glass vitrine
## - Weather Radio Telemetry Desk with interactable "meteo_forecast" returning live forecast toast
## - LightmapGI + 2 non-shadow OmniLight3D + InteriorWorldEnvironment, 2 ActivitySlots & Exit Door ("exit_to_island").

const ROOM_W: float = 10.0
const ROOM_D: float = 8.0
const ROOM_H: float = 3.50
const SCREEN_REDRAW_INTERVAL: float = 0.10 # ~10 Hz Metal mobile throttle

var _building_id: String = "meteo_station"
var _building_name: String = "Trạm Khí Tượng Thủy Văn Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _meteo_canvas: Control = null
var _barograph_drum: Node3D = null
var _barograph_needle: Node3D = null
var _anim_t: float = 0.0
var _redraw_accum: float = 0.0

var _m_floor_tile: StandardMaterial3D = null
var _m_wall_sky: StandardMaterial3D = null
var _m_wall_trim: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_desk_lab: StandardMaterial3D = null
var _m_steel: StandardMaterial3D = null
var _m_glass: StandardMaterial3D = null
var _m_drum_paper: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_radio_glow: StandardMaterial3D = null
var _m_window_sky: StandardMaterial3D = null


class MeteoMonitorCanvas extends Control:
	var clock_str: String = "06:45"
	var weather_key: String = "calm"
	var weather_vi: String = "Biển lặng"
	var wind_val: float = 0.45
	var wave_val: float = 0.62
	var storm_val: float = 0.0
	var phase_t: float = 0.0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.08, 0.13))

		# Header Banner (flashes urgent crimson during storm, teal-blue during calm/rain)
		var is_storm := (weather_key == "storm" or storm_val > 0.55)
		var hdr_col := Color(0.76, 0.12, 0.10) if (is_storm and int(phase_t * 3.0) % 2 == 0) else (Color(0.55, 0.14, 0.12) if is_storm else Color(0.06, 0.28, 0.44))
		draw_rect(Rect2(8, 8, sz.x - 16, 34), hdr_col)
		var hdr_txt := "CANH BAO BAO BIEN DONG - CAP DO KHAN!" if is_storm else "TRAM KHI TUONG THUY VAN TRUONG SA [LIVE]"
		draw_string(font, Vector2(18, 30), hdr_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.96, 0.80))
		draw_string(font, Vector2(sz.x - 68, 30), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.55, 0.98, 1.0))

		# Left Column: Analog Barometer Dial (hPa reacting to storm_val)
		var hpa := lerpf(1014.5, 974.0, clampf(storm_val * 0.85 + (0.28 if weather_key == "rain" else 0.0), 0.0, 1.0))
		var dial_c := Vector2(96.0, 132.0)
		var dial_r := 54.0
		draw_circle(dial_c, dial_r, Color(0.05, 0.13, 0.20))
		draw_arc(dial_c, dial_r, 0.0, TAU, 36, Color(0.28, 0.84, 0.96), 2.2)
		# Pressure zone arcs (low red -> normal green -> high cyan)
		draw_arc(dial_c, dial_r - 7.0, PI * 0.8, PI * 1.25, 14, Color(0.95, 0.26, 0.20), 4.0)
		draw_arc(dial_c, dial_r - 7.0, PI * 1.25, PI * 1.85, 16, Color(0.26, 0.92, 0.56), 4.0)
		var norm_p := clampf((hpa - 965.0) / 60.0, 0.0, 1.0)
		var needle_ang := lerpf(PI * 0.82, PI * 2.18, norm_p)
		draw_line(dial_c, dial_c + Vector2(cos(needle_ang), sin(needle_ang)) * (dial_r - 12.0), Color(1.0, 0.86, 0.24), 2.6)
		draw_circle(dial_c, 5.0, Color(0.95, 0.95, 0.95))
		draw_string(font, Vector2(46, 206), "%.1f hPa" % hpa, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.90, 0.42))
		draw_string(font, Vector2(54, 224), "KHI AP KE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.68, 0.86, 0.94))

		# Right Column: Live Wind, Wave & Animated Ocean Swell Waveform
		var wind_ms := wind_val * 14.0
		var wind_kt := wind_ms * 1.9438
		var beaufort := clampi(int(round(wind_ms / 2.6)) + 1, 1, 10)
		draw_string(font, Vector2(180, 74), "THOI TIET : %s" % weather_vi.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.52, 0.42) if is_storm else Color(0.36, 1.0, 0.62))
		draw_string(font, Vector2(180, 100), "GIO BIEN  : %.1f m/s (%.0f kt · Cap %d)" % [wind_ms, wind_kt, beaufort], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.86, 0.95, 1.0))
		draw_string(font, Vector2(180, 124), "DO CAO SONG: %.2f m  |  TAM NHIN: %s" % [wave_val, "2 km" if is_storm else ("6 km" if weather_key == "rain" else "18 km")], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.45, 0.92, 1.0))

		# Animated Ocean Swell Waveform Box
		var gx := 180.0
		var gy := 142.0
		var gw := 312.0
		var gh := 68.0
		draw_rect(Rect2(gx, gy, gw, gh), Color(0.02, 0.11, 0.18))
		draw_rect(Rect2(gx, gy, gw, gh), Color(0.14, 0.56, 0.72), false, 1.2)
		var pts := PackedVector2Array()
		var amp := clampf(wave_val * 12.5, 5.0, gh * 0.42)
		for i in range(44):
			var u := float(i) / 43.0
			var x := gx + 4.0 + u * (gw - 8.0)
			var y := gy + gh * 0.52 + sin(u * TAU * 3.0 - phase_t * 3.4) * amp * 0.72 + cos(u * TAU * 5.0 - phase_t * 2.1) * amp * 0.28
			pts.append(Vector2(x, y))
		draw_polyline(pts, Color(0.20, 0.92, 1.0), 2.2)

		var advice := "KHUYEN CAO: TAU THUYEN NEO DAU AN TOAN TRONG AU TAU!" if is_storm else "HANG HAI AN TOAN · THUAN LOI TUAN TRA & BAY TRUC THANG"
		draw_string(font, Vector2(180, 230), advice, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.76, 0.34) if is_storm else Color(0.45, 0.96, 0.68))
		draw_rect(Rect2(3, 3, sz.x - 6, sz.y - 6), Color(0.18, 0.72, 0.88), false, 2.2)


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_exit()
	_build_live_meteo_monitor_and_desk()
	_build_rotating_barograph_and_radio()
	_build_typhoon_chart_and_instruments()
	_update_live_monitor()


func _process(delta: float) -> void:
	_anim_t += delta
	# Smoothly rotate paper-drum barograph cylinder & oscillate ink stylus with live wind
	if _barograph_drum != null:
		_barograph_drum.rotation.y += delta * 0.45
	if _barograph_needle != null:
		var wind_v: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
		_barograph_needle.rotation.z = sin(_anim_t * (2.2 + wind_v * 2.5)) * (0.04 + wind_v * 0.05)

	_redraw_accum += delta
	if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		_update_live_monitor()


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 2.05))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island":
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"meteo_forecast":
			var clock_s := "06:45"
			var w_vi := "Biển lặng"
			var wind_v := 0.45
			var wave_v := 0.62
			var storm_v := 0.0
			if _game_state != null:
				if _game_state.has_method("get_time_string"):
					clock_s = str(_game_state.call("get_time_string"))
				if _game_state.has_method("get_weather_label_vi"):
					w_vi = str(_game_state.call("get_weather_label_vi"))
				wind_v = float(_game_state.get("wind_strength"))
				wave_v = float(_game_state.get("wave_height"))
				storm_v = float(_game_state.get("storm_factor"))
			var hpa := lerpf(1014.5, 974.0, clampf(storm_v * 0.85, 0.0, 1.0))
			var status_note := "Cảnh báo bão — neo tàu an toàn!" if storm_v > 0.5 else "Hàng hải & bay trực thăng thuận lợi."
			return {
				"toast": "Bản tin KTTV %s · %s · Khí áp %.1f hPa · Gió %.1f m/s · Sóng %.2f m · %s" % [clock_s, w_vi, hpa, wind_v * 14.0, wave_v, status_note],
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"trigger_storm_event":
			var life_ev := get_node_or_null("/root/IslandLifeEvents")
			var smsg := "🌀 Kích hoạt diễn tập Ứng Phó Bão Nhiệt Đới 4 Giai Đoạn!"
			if life_ev != null and life_ev.has_method("start_tropical_storm_event"):
				smsg = str(life_ev.call("start_tropical_storm_event"))
			return {
				"toast": smsg,
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _init_materials() -> void:
	_m_floor_tile = _make_mat(Color(0.78, 0.81, 0.83), 0.42)
	_m_wall_sky = _make_mat(Color(0.84, 0.90, 0.95), 0.80)
	_m_wall_trim = _make_mat(Color(0.18, 0.36, 0.54), 0.68)
	_m_ceiling = _make_mat(Color(0.95, 0.97, 0.98), 0.84)
	_m_desk_lab = _make_mat(Color(0.30, 0.36, 0.42), 0.52, 0.20)
	_m_steel = _make_mat(Color(0.74, 0.79, 0.84), 0.30, 0.58)
	_m_drum_paper = _make_mat(Color(0.96, 0.93, 0.82), 0.84)

	_m_glass = StandardMaterial3D.new()
	_m_glass.albedo_color = Color(0.76, 0.92, 0.98, 0.24)
	_m_glass.roughness = 0.08
	_m_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_led_white = StandardMaterial3D.new()
	_m_led_white.albedo_color = Color(0.98, 0.99, 1.0)
	_m_led_white.emission_enabled = true
	_m_led_white.emission = Color(0.94, 0.98, 1.0)
	_m_led_white.emission_energy_multiplier = 2.4

	_m_radio_glow = StandardMaterial3D.new()
	_m_radio_glow.albedo_color = Color(0.20, 0.95, 0.55)
	_m_radio_glow.emission_enabled = true
	_m_radio_glow.emission = Color(0.18, 0.96, 0.50)
	_m_radio_glow.emission_energy_multiplier = 2.2

	_m_window_sky = StandardMaterial3D.new()
	_m_window_sky.albedo_color = Color(0.68, 0.88, 0.97)
	_m_window_sky.emission_enabled = true
	_m_window_sky.emission = Color(0.72, 0.88, 0.96)
	_m_window_sky.emission_energy_multiplier = 0.85


func _make_mat(col: Color, rough: float = 0.78, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_static_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	node_name: String = ""
) -> Node3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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

	if not node_name.is_empty():
		mi.name = node_name
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_static_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	radial_segs: int = 12
) -> Node3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segs
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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

	mi.position = pos
	parent.add_child(mi)
	return mi


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": m,
		"transform": m.transform,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> Node3D:
	var anchor := Marker3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


func _setup_lighting_and_environment() -> void:
	var lm := LightmapGI.new()
	lm.name = "LightmapGI"
	lm.interior = true
	lm.bounces = 2
	lm.quality = LightmapGI.BAKE_QUALITY_LOW
	lm.use_denoiser = true
	add_child(lm)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.14, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 2 Bright Lab Non-Shadow OmniLight3D (BAKE_STATIC) + Emissive LED Ceiling Panels
	for lx: float in [-2.0, 2.0]:
		var l := OmniLight3D.new()
		l.name = "MeteoLight_%d" % int(lx + 5.0)
		l.position = Vector3(lx, 3.10, -0.2)
		l.light_color = Color(0.95, 0.98, 1.0)
		l.light_energy = 1.48
		l.omni_range = 16.0
		l.shadow_enabled = false
		l.light_bake_mode = Light3D.BAKE_STATIC
		add_child(l)
		_add_static_box(self, Vector3(lx, ROOM_H - 0.04, -0.2), Vector3(1.80, 0.06, 0.65), _m_led_white, false)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 5.0
	var hd := ROOM_D * 0.5 # 4.0
	var wt := 0.36

	# Sealed Floor top strictly at Y = 0.0
	_add_static_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_tile, true, "Floor")
	# Sealed Ceiling at Y = 3.50
	_add_static_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, "Ceiling")

	# 4 Sealed Perimeter Walls
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_sky, true, "WallNorth")
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_sky, true, "WallSouth")
	_add_static_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_sky, true, "WallWest")
	_add_static_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_sky, true, "WallEast")

	# Coastal Blue Baseboard Trim
	_add_static_box(shell, Vector3(0.0, 0.52, -hd + 0.03), Vector3(ROOM_W, 1.04, 0.06), _m_wall_trim, false)
	_add_static_box(shell, Vector3(0.0, 0.52,  hd - 0.03), Vector3(ROOM_W, 1.04, 0.06), _m_wall_trim, false)
	_add_static_box(shell, Vector3(-hw + 0.03, 0.52, 0.0), Vector3(0.06, 1.04, ROOM_D), _m_wall_trim, false)
	_add_static_box(shell, Vector3( hw - 0.03, 0.52, 0.0), Vector3(0.06, 1.04, ROOM_D), _m_wall_trim, false)


func _build_spawn_and_exit() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 2.05)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	# South Station Exit Door ("exit_to_island") at (0.0, 0.0, +3.92)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.08)
	add_child(door)
	_add_static_box(door, Vector3(0.0, 1.22, 0.0), Vector3(1.56, 2.44, 0.14), m_white, false)
	_add_static_box(door, Vector3(0.0, 1.16, -0.05), Vector3(1.32, 2.28, 0.08), _m_wall_trim, false)
	_add_static_box(door, Vector3(0.0, 1.62, -0.08), Vector3(0.84, 0.84, 0.04), _m_window_sky, false)
	_add_static_box(door, Vector3(0.46, 1.05, -0.10), Vector3(0.06, 0.22, 0.06), _m_steel, false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(0.0, 1.15, 3.45), 2.5)


func _build_live_meteo_monitor_and_desk() -> void:
	# Owned Compact SubViewport (512x256, disable_3d=true, UPDATE_ALWAYS, throttled 10 Hz)
	var vp := SubViewport.new()
	vp.name = "MeteoMonitorViewport"
	vp.size = Vector2i(512, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)

	var canvas := MeteoMonitorCanvas.new()
	canvas.size = Vector2(512.0, 256.0)
	vp.add_child(canvas)
	_meteo_canvas = canvas

	# Wall-Mounted Live Barometer / Wind / Wave / Storm Warning Monitor on North Wall
	var mon := Node3D.new()
	mon.name = "LiveMeteoWallMonitor"
	mon.position = Vector3(0.0, 2.08, -ROOM_D * 0.5 + 0.10)
	add_child(mon)
	_add_static_box(mon, Vector3(0.0, 0.0, -0.04), Vector3(3.10, 1.62, 0.09), _m_desk_lab, false)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_texture = vp.get_texture()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.88, 1.44)
	qm.material = scr_mat
	var smi := MeshInstance3D.new()
	smi.mesh = qm
	smi.position = Vector3(0.0, 0.0, 0.02)
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon.add_child(smi)

	# Long Hydro-Meteorological Telemetry Workbench along North wall (x in [-3.4, +3.4], z = -3.15)
	_add_static_box(self, Vector3(0.0, 0.80, -3.15), Vector3(6.80, 0.08, 1.15), WorldBuilderUtils.get_mat("white_paint"), true, "MeteoWorkbench")
	_add_static_box(self, Vector3(-3.05, 0.38, -3.15), Vector3(0.56, 0.76, 1.02), _m_desk_lab, true)
	_add_static_box(self, Vector3( 0.00, 0.38, -3.15), Vector3(0.60, 0.76, 1.02), _m_desk_lab, true)
	_add_static_box(self, Vector3( 3.05, 0.38, -3.15), Vector3(0.56, 0.76, 1.02), _m_desk_lab, true)

	# 2 Lab Operator Chairs
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	for cx: float in [-1.45, 1.45]:
		_add_static_cyl(self, Vector3(cx, 0.23, -2.18), 0.05, 0.28, 0.46, m_dark, true)
		_add_static_box(self, Vector3(cx, 0.50, -2.18), Vector3(0.50, 0.10, 0.48), _m_wall_trim, false)
		_add_static_box(self, Vector3(cx, 0.84, -1.96), Vector3(0.48, 0.56, 0.10), _m_wall_trim, false)

	_register_interactable("meteo_forecast", "[E] 🌦️ Xem Bản Tin Khí Tượng Thủy Văn", Vector3(0.0, 1.05, -2.35), 3.0)
	_register_slot("meteo_barograph", "check_barograph", Vector3(-1.45, 0.0, -1.85), 0.0)
	_register_slot("meteo_radio", "weather_radio", Vector3( 1.45, 0.0, -1.85), 0.0)


func _build_rotating_barograph_and_radio() -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")

	# 1. Rotating Paper-Drum Barograph Cylinder inside Glass & Brass Vitrine at (-1.45, 0.84, -3.12)
	var bg := Node3D.new()
	bg.name = "RotatingBarograph"
	bg.position = Vector3(-1.45, 0.84, -3.12)
	add_child(bg)

	_add_static_box(bg, Vector3(0.0, 0.03, 0.0), Vector3(0.74, 0.06, 0.44), WorldBuilderUtils.get_mat("wood_brown"), false)
	# Rotating paper-chart drum cylinder (animated in _process!)
	var drum_pivot := Node3D.new()
	drum_pivot.name = "BarographDrumPivot"
	drum_pivot.position = Vector3(-0.14, 0.21, 0.0)
	bg.add_child(drum_pivot)

	var drum_m := CylinderMesh.new()
	drum_m.top_radius = 0.12
	drum_m.bottom_radius = 0.12
	drum_m.height = 0.28
	drum_m.radial_segments = 16
	drum_m.material = _m_drum_paper
	var drum_mi := MeshInstance3D.new()
	drum_mi.mesh = drum_m
	drum_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drum_pivot.add_child(drum_mi)
	# Ink trace line band wrapped visually on drum
	_add_static_cyl(drum_pivot, Vector3(0.0, 0.02, 0.0), 0.123, 0.123, 0.015, m_red, false, 16)
	_add_static_cyl(drum_pivot, Vector3(0.0, 0.15, 0.0), 0.126, 0.126, 0.02, m_gold, false, 16)
	_add_static_cyl(drum_pivot, Vector3(0.0, -0.14, 0.0), 0.126, 0.126, 0.02, m_gold, false, 16)
	_barograph_drum = drum_pivot

	# Aneroid pressure capsule + oscillating ink stylus arm
	_add_static_cyl(bg, Vector3(0.20, 0.14, 0.0), 0.09, 0.09, 0.14, m_gold)
	var needle := Node3D.new()
	needle.name = "BarographNeedle"
	needle.position = Vector3(0.20, 0.22, 0.08)
	bg.add_child(needle)
	_add_static_box(needle, Vector3(-0.14, 0.0, 0.04), Vector3(0.28, 0.015, 0.015), m_gold, false)
	_add_static_box(needle, Vector3(-0.26, 0.0, 0.02), Vector3(0.03, 0.03, 0.04), m_red, false)
	_barograph_needle = needle

	# Clear Glass Protective Hood
	_add_static_box(bg, Vector3(0.0, 0.24, 0.0), Vector3(0.70, 0.38, 0.40), _m_glass, false)

	# 2. VHF/HF Weather Radio Transceiver & Microphone on Right Workbench (+1.45, 0.84, -3.12)
	var rad := Node3D.new()
	rad.name = "WeatherRadioDesk"
	rad.position = Vector3(1.45, 0.84, -3.12)
	add_child(rad)
	_add_static_box(rad, Vector3(0.0, 0.14, -0.08), Vector3(0.86, 0.28, 0.44), m_dark, false)
	_add_static_box(rad, Vector3(-0.14, 0.18, 0.15), Vector3(0.36, 0.10, 0.03), _m_radio_glow, false)
	_add_static_cyl(rad, Vector3(0.24, 0.16, 0.16), 0.045, 0.045, 0.04, _m_steel).rotation.x = PI * 0.5
	# Gooseneck desk microphone + weather logbook
	_add_static_cyl(rad, Vector3(-0.56, 0.04, 0.12), 0.08, 0.09, 0.05, m_dark)
	_add_static_cyl(rad, Vector3(-0.56, 0.18, 0.12), 0.014, 0.016, 0.26, _m_steel)
	_add_static_box(rad, Vector3(0.72, 0.025, 0.18), Vector3(0.38, 0.04, 0.28), WorldBuilderUtils.get_mat("white_paint"), false)


func _build_typhoon_chart_and_instruments() -> void:
	# East Wall: East Sea Typhoon Tracking Chart + Rain-Gauge & Anemometer Instrument Cabinet
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.07, 1.98, 0.20), Vector3(0.07, 1.48, 2.25), m_white, false)
	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.10, 1.98, 0.20), Vector3(0.04, 1.32, 2.08), _m_wall_trim, false)
	# Stylized typhoon track curve pins
	for ti in range(5):
		_add_static_cyl(self, Vector3(ROOM_W * 0.5 - 0.13, 1.65 + float(ti) * 0.15, 0.90 - float(ti) * 0.36), 0.045, 0.045, 0.03, m_red if ti >= 3 else m_gold).rotation.z = PI * 0.5

	# Wave 6: Interactive Typhoon Drill Board trigger right beside East Wall Chart
	_register_interactable("trigger_storm_event", "[E] 🌀 Kích Hoạt Diễn Tập Bão Nhiệt Đới (4 Giai Đoạn)", Vector3(ROOM_W * 0.5 - 0.85, 1.20, 0.20), 2.55)

	# West Wall: Coastal Observation Window + Instrument Locker
	_add_static_box(self, Vector3(-ROOM_W * 0.5 + 0.06, 1.88, -0.35), Vector3(0.08, 1.42, 2.30), m_white, false)
	_add_static_box(self, Vector3(-ROOM_W * 0.5 + 0.09, 1.88, -0.35), Vector3(0.04, 1.26, 2.14), _m_window_sky, false)
	_add_static_box(self, Vector3(-ROOM_W * 0.5 + 0.44, 0.95, 2.35), Vector3(0.72, 1.90, 1.18), _m_desk_lab, true, "InstrumentLocker")


func _update_live_monitor() -> void:
	if not (_meteo_canvas is MeteoMonitorCanvas):
		return
	var mc := _meteo_canvas as MeteoMonitorCanvas
	mc.phase_t = _anim_t
	if _game_state != null:
		if _game_state.has_method("get_time_string"):
			mc.clock_str = str(_game_state.call("get_time_string"))
		if _game_state.has_method("get_weather_label_vi"):
			mc.weather_vi = str(_game_state.call("get_weather_label_vi"))
		mc.weather_key = str(_game_state.get("weather"))
		mc.wind_val = float(_game_state.get("wind_strength"))
		mc.wave_val = float(_game_state.get("wave_height"))
		mc.storm_val = float(_game_state.get("storm_factor"))
	mc.queue_redraw()
