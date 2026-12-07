extends Node3D
class_name MeteoStationInterior

## Hydro-Meteorological Station ("Trạm Khí Tượng Thủy Văn Trường Sa" — building_id: "meteo_station")
## V2.0 Phase 4 Overhaul (10m x 8m x 3.5m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Crisp lab soft-shadow OmniLight3D + ocean-sky bounce fill via InteriorVisualUtils
## - Live time-of-day/weather Scenic Coastal Windows (reacting live to rain & tropical storm streaks!)
## - Detailed framed Synoptic East Sea Isobar & Typhoon Wall Chart (art_meteo_chart.png) beside drill board
## - Dual Live Telemetry Monitors (North Wall main SubViewport + desk auxiliary monitor) synced to GameState
## - Smoothly rotating brass/glass paper-drum Barograph & wind-responsive ink stylus + VHF Radio rack + ceiling fan!
## - Preserves "meteo_forecast", "trigger_storm_event", "exit_to_island" & 2 ActivitySlots!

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
var _meteo_vp: SubViewport = null
var _meteo_canvas: Control = null
var _barograph_drum: Node3D = null
var _barograph_needle: Node3D = null
var _anemometer_rotor: Node3D = null
var _fan_rotor: Node3D = null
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

		var is_storm := (weather_key == "storm" or storm_val > 0.55)
		var hdr_col := Color(0.76, 0.12, 0.10) if (is_storm and int(phase_t * 3.0) % 2 == 0) else (Color(0.55, 0.14, 0.12) if is_storm else Color(0.06, 0.28, 0.44))
		draw_rect(Rect2(8, 8, sz.x - 16, 34), hdr_col)
		var hdr_txt := "CANH BAO BAO BIEN DONG - CAP DO KHAN!" if is_storm else "TRAM KHI TUONG THUY VAN TRUONG SA [LIVE]"
		draw_string(font, Vector2(18, 30), hdr_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.96, 0.80))
		draw_string(font, Vector2(sz.x - 68, 30), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.55, 0.98, 1.0))

		var hpa := lerpf(1014.5, 974.0, clampf(storm_val * 0.85 + (0.28 if weather_key == "rain" else 0.0), 0.0, 1.0))
		var dial_c := Vector2(96.0, 132.0)
		var dial_r := 54.0
		draw_circle(dial_c, dial_r, Color(0.05, 0.13, 0.20))
		draw_arc(dial_c, dial_r, 0.0, TAU, 36, Color(0.28, 0.84, 0.96), 2.2)
		draw_arc(dial_c, dial_r - 7.0, PI * 0.8, PI * 1.25, 14, Color(0.95, 0.26, 0.20), 4.0)
		draw_arc(dial_c, dial_r - 7.0, PI * 1.25, PI * 1.85, 16, Color(0.26, 0.92, 0.56), 4.0)
		var norm_p := clampf((hpa - 965.0) / 60.0, 0.0, 1.0)
		var needle_ang := lerpf(PI * 0.82, PI * 2.18, norm_p)
		draw_line(dial_c, dial_c + Vector2(cos(needle_ang), sin(needle_ang)) * (dial_r - 12.0), Color(1.0, 0.86, 0.24), 2.6)
		draw_circle(dial_c, 5.0, Color(0.95, 0.95, 0.95))
		draw_string(font, Vector2(46, 206), "%.1f hPa" % hpa, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.90, 0.42))
		draw_string(font, Vector2(54, 224), "KHI AP KE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.68, 0.86, 0.94))

		var wind_ms := wind_val * 14.0
		var wind_kt := wind_ms * 1.9438
		var beaufort := clampi(int(round(wind_ms / 2.6)) + 1, 1, 10)
		draw_string(font, Vector2(180, 74), "THOI TIET : %s" % weather_vi.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.52, 0.42) if is_storm else Color(0.36, 1.0, 0.62))
		draw_string(font, Vector2(180, 100), "GIO BIEN  : %.1f m/s (%.0f kt · Cap %d)" % [wind_ms, wind_kt, beaufort], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.86, 0.95, 1.0))
		draw_string(font, Vector2(180, 124), "DO CAO SONG: %.2f m  |  TAM NHIN: %s" % [wave_val, "2 km" if is_storm else ("6 km" if weather_key == "rain" else "18 km")], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.45, 0.92, 1.0))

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
	_build_typhoon_chart_and_windows()
	_update_live_monitor()


func _process(delta: float) -> void:
	_anim_t += delta
	if _barograph_drum != null:
		_barograph_drum.rotation.y += delta * 0.45
	if _barograph_needle != null:
		var wind_v: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
		_barograph_needle.rotation.z = sin(_anim_t * (2.2 + wind_v * 2.5)) * (0.04 + wind_v * 0.05)
	if _anemometer_rotor != null:
		var wind_spd: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
		_anemometer_rotor.rotation.y = fposmod(_anemometer_rotor.rotation.y + delta * (1.8 + wind_spd * 5.2), TAU)
	if _fan_rotor != null:
		_fan_rotor.rotation.y = fposmod(_fan_rotor.rotation.y + delta * 2.2, TAU)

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
			var smsg := "[THỜI TIẾT] Kích hoạt diễn tập Ứng Phó Bão Nhiệt Đới 4 Giai Đoạn!"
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
	_m_floor_tile = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.97, 0.98), Vector3(0.55, 0.55, 0.55), 0.60, 0.38)
	_m_wall_sky = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.84, 0.91, 0.96), Vector3(0.30, 0.30, 0.30), 0.22, 0.86)
	_m_wall_trim = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.20, 0.40, 0.58), Vector3(0.35, 0.35, 0.35), 0.24, 0.68)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.98, 0.99), Vector3(0.28, 0.28, 0.28), 0.14, 0.90)
	_m_desk_lab = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.62, 0.70, 0.78), Vector3(0.60, 0.60, 0.60), 0.52, 0.46, 0.24)
	_m_steel = WorldBuilderUtils.get_mat("stainless")
	_m_drum_paper = InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.93, 0.82), 0.86)

	_m_glass = StandardMaterial3D.new()
	_m_glass.albedo_color = Color(0.76, 0.92, 0.98, 0.24)
	_m_glass.roughness = 0.06
	_m_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_led_white = InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.99, 1.0), Color(0.94, 0.98, 1.0), 2.3)
	_m_radio_glow = InteriorVisualUtils.make_emissive_mat(Color(0.20, 0.96, 0.56), Color(0.16, 1.0, 0.52), 2.2)


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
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
		"seat_height": seat_height,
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
	# Bright clean maritime weather-ops lab environment (ambient 0.60, Metal 60 FPS!)
	var met_env := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.68, 0.80, 0.88),
		Color(0.92, 0.97, 1.0),
		0.60,
		0.28,
		0.05
	)
	if met_env != null and met_env.environment != null:
		met_env.environment.ambient_light_energy = 0.60
		met_env.environment.ambient_light_color = Color(0.92, 0.97, 1.0)

	# Crisp Bright Unshadowed Lab Daylight Fill Lights (zero shadow bloat!)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 3.05, -0.45),
		Color(0.97, 0.99, 1.0),
		1.28,
		15.0,
		1.05
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(-2.60, 2.75, 1.10),
		Color(0.90, 0.96, 1.0),
		0.82,
		13.0,
		1.05
	)

	# 2 Recessed Lab LED Ceiling Panels + Coastal Ceiling Fan
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	for lx: float in [-2.35, 2.35]:
		InteriorVisualUtils.add_box(self, Vector3(lx, ROOM_H - 0.04, -0.35), Vector3(1.88, 0.06, 0.72), m_white, false, false)
		InteriorVisualUtils.add_box(self, Vector3(lx, ROOM_H - 0.06, -0.35), Vector3(1.74, 0.04, 0.58), _m_led_white, false, false)
	_fan_rotor = InteriorVisualUtils.add_ceiling_fan(self, Vector3(0.0, ROOM_H, 0.45), m_white)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 5.0
	var hd := ROOM_D * 0.5 # 4.0
	var wt := 0.36
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Sealed Tiled Floor strictly at Y = 0.0 (cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_tile, true, false, "Floor")
	# Sealed Ceiling at Y = 3.50
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")

	# 4 Sealed Shadow-Casting Perimeter Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_sky, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_sky, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_sky, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_sky, true, true, "WallEast")

	# Coastal Blue Baseboard Dado + White Trim Rail
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.52, -hd + 0.025), Vector3(ROOM_W, 1.04, 0.05), _m_wall_trim, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.06, -hd + 0.032), Vector3(ROOM_W, 0.04, 0.055), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.52,  hd - 0.025), Vector3(ROOM_W, 1.04, 0.05), _m_wall_trim, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.06,  hd - 0.032), Vector3(ROOM_W, 0.04, 0.055), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.025, 0.52, 0.0), Vector3(0.05, 1.04, ROOM_D), _m_wall_trim, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.025, 0.52, 0.0), Vector3(0.05, 1.04, ROOM_D), _m_wall_trim, false, false)


func _build_spawn_and_exit() -> void:
	# SpawnPoint faces -Z directly toward the Live Meteo Monitor, Barograph & Radio Workbench!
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
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.22, 0.0), Vector3(1.58, 2.44, 0.14), m_white, false, true)
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.16, -0.05), Vector3(1.32, 2.28, 0.08), _m_wall_trim, false, true)
	# Live weather glass pane in exit door
	var dq := QuadMesh.new()
	dq.size = Vector2(0.84, 0.84)
	dq.material = InteriorVisualUtils.get_scenic_window_mat(0)
	var dmi := MeshInstance3D.new()
	dmi.mesh = dq
	dmi.position = Vector3(0.0, 1.62, -0.095)
	dmi.rotation.y = PI
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(dmi)
	InteriorVisualUtils.add_box(door, Vector3(0.46, 1.05, -0.10), Vector3(0.055, 0.22, 0.055), _m_steel, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 3.45), 2.5)


func _build_live_meteo_monitor_and_desk() -> void:
	# Owned Compact SubViewport (512x256, disable_3d=true, UPDATE_ONCE @ 10 Hz)
	var vp := SubViewport.new()
	vp.name = "MeteoMonitorViewport"
	vp.size = Vector2i(512, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.positional_shadow_atlas_size = 0
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.msaa_2d = Viewport.MSAA_DISABLED
	vp.use_occlusion_culling = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)
	_meteo_vp = vp

	var canvas := MeteoMonitorCanvas.new()
	canvas.size = Vector2(512.0, 256.0)
	vp.add_child(canvas)
	_meteo_canvas = canvas

	var scr_mat := StandardMaterial3D.new()
	scr_mat.albedo_texture = vp.get_texture()
	scr_mat.emission_enabled = true
	scr_mat.emission_texture = vp.get_texture()
	scr_mat.emission_energy_multiplier = 1.25
	scr_mat.roughness = 0.18

	# Primary Wall-Mounted Live Barometer / Wind / Wave / Storm Monitor on North Wall
	var mon := Node3D.new()
	mon.name = "LiveMeteoWallMonitor"
	mon.position = Vector3(-0.35, 2.08, -ROOM_D * 0.5 + 0.10)
	add_child(mon)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.0, -0.04), Vector3(3.16, 1.66, 0.09), _m_desk_lab, false, true)

	var qm := QuadMesh.new()
	qm.size = Vector2(2.94, 1.48)
	qm.material = scr_mat
	var smi := MeshInstance3D.new()
	smi.mesh = qm
	smi.position = Vector3(0.0, 0.0, 0.02)
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon.add_child(smi)

	# Secondary Desktop Telemetry Monitor angled on center-right of workbench (shares same live SubViewport!)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var mon2 := Node3D.new()
	mon2.name = "DesktopTelemetryMonitor"
	mon2.position = Vector3(0.15, 0.84, -3.28)
	mon2.rotation.y = -0.22
	add_child(mon2)
	InteriorVisualUtils.add_box(mon2, Vector3(0.0, 0.02, 0.0), Vector3(0.26, 0.03, 0.20), m_dark, false, false)
	InteriorVisualUtils.add_box(mon2, Vector3(0.0, 0.14, -0.04), Vector3(0.06, 0.22, 0.05), m_dark, false, false)
	InteriorVisualUtils.add_box(mon2, Vector3(0.0, 0.36, 0.0), Vector3(0.82, 0.44, 0.045), m_dark, false, true)
	var qm2 := QuadMesh.new()
	qm2.size = Vector2(0.75, 0.38)
	qm2.material = scr_mat
	var smi2 := MeshInstance3D.new()
	smi2.mesh = qm2
	smi2.position = Vector3(0.0, 0.36, 0.028)
	smi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon2.add_child(smi2)
	# Keyboard in front of desk monitor
	InteriorVisualUtils.add_box(mon2, Vector3(0.0, 0.02, 0.26), Vector3(0.46, 0.025, 0.16), m_dark, false, false)

	# Long Hydro-Meteorological Telemetry Workbench along North wall (x in [-3.4, +3.4], z = -3.15)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 0.80, -3.15), Vector3(6.84, 0.08, 1.18), WorldBuilderUtils.get_mat("white_paint"), true, true, "MeteoWorkbench")
	InteriorVisualUtils.add_box(self, Vector3(-3.05, 0.38, -3.15), Vector3(0.56, 0.76, 1.04), _m_desk_lab, true, true)
	InteriorVisualUtils.add_box(self, Vector3( 0.00, 0.38, -3.15), Vector3(0.60, 0.76, 1.04), _m_desk_lab, true, true)
	InteriorVisualUtils.add_box(self, Vector3( 3.05, 0.38, -3.15), Vector3(0.56, 0.76, 1.04), _m_desk_lab, true, true)

	# 2 Ergonomic Lab Swivel Chairs
	for cx: float in [-1.45, 1.45]:
		InteriorVisualUtils.add_cyl(self, Vector3(cx, 0.23, -2.18), 0.045, 0.28, 0.46, m_dark, true, true, 10)
		InteriorVisualUtils.add_box(self, Vector3(cx, 0.50, -2.18), Vector3(0.52, 0.10, 0.50), _m_wall_trim, false, true)
		InteriorVisualUtils.add_box(self, Vector3(cx, 0.85, -1.96), Vector3(0.50, 0.58, 0.10), _m_wall_trim, false, true)

	_register_interactable("meteo_forecast", "[E] Xem Bản Tin Khí Tượng Thủy Văn", Vector3(0.0, 1.05, -2.35), 3.0)
	_register_slot("meteo_barograph", "type_console", Vector3(-1.45, 0.0, -2.20), 0.0, 0.55)
	_register_slot("meteo_radio", "type_console", Vector3( 1.45, 0.0, -2.20), 0.0, 0.55)


func _build_rotating_barograph_and_radio() -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.52, 0.36), Vector3(0.8, 0.8, 0.8), 0.55, 0.50)

	# 1. Spinning Brass-and-Glass Paper-Drum Barograph at (-1.45, 0.84, -3.12)
	var bg := Node3D.new()
	bg.name = "RotatingBarograph"
	bg.position = Vector3(-1.45, 0.84, -3.12)
	add_child(bg)

	InteriorVisualUtils.add_box(bg, Vector3(0.0, 0.03, 0.0), Vector3(0.76, 0.06, 0.46), m_wood, false, true)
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
	InteriorVisualUtils.add_cyl(drum_pivot, Vector3(0.0, 0.02, 0.0), 0.123, 0.123, 0.014, m_red, false, false, 16)
	InteriorVisualUtils.add_cyl(drum_pivot, Vector3(0.0, 0.15, 0.0), 0.126, 0.126, 0.02, m_gold, false, false, 16)
	InteriorVisualUtils.add_cyl(drum_pivot, Vector3(0.0, -0.14, 0.0), 0.126, 0.126, 0.02, m_gold, false, false, 16)
	_barograph_drum = drum_pivot

	InteriorVisualUtils.add_cyl(bg, Vector3(0.20, 0.14, 0.0), 0.09, 0.09, 0.14, m_gold, false, false, 14)
	var needle := Node3D.new()
	needle.name = "BarographNeedle"
	needle.position = Vector3(0.20, 0.22, 0.08)
	bg.add_child(needle)
	InteriorVisualUtils.add_box(needle, Vector3(-0.14, 0.0, 0.04), Vector3(0.28, 0.015, 0.015), m_gold, false, false)
	InteriorVisualUtils.add_box(needle, Vector3(-0.26, 0.0, 0.02), Vector3(0.03, 0.03, 0.04), m_red, false, false)
	_barograph_needle = needle

	InteriorVisualUtils.add_box(bg, Vector3(0.0, 0.24, 0.0), Vector3(0.72, 0.38, 0.42), _m_glass, false, false)

	# 2. VHF/HF Weather Radio Transceiver, Barometer Rack & Microphone (+1.68, 0.84, -3.12)
	var rad := Node3D.new()
	rad.name = "WeatherRadioDesk"
	rad.position = Vector3(1.68, 0.84, -3.12)
	add_child(rad)
	InteriorVisualUtils.add_box(rad, Vector3(0.0, 0.14, -0.08), Vector3(0.88, 0.28, 0.46), m_dark, false, true)
	InteriorVisualUtils.add_box(rad, Vector3(-0.14, 0.18, 0.155), Vector3(0.38, 0.10, 0.03), _m_radio_glow, false, false)
	InteriorVisualUtils.add_cyl(rad, Vector3(0.24, 0.16, 0.165), 0.045, 0.045, 0.04, _m_steel, false, false, 12).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(rad, Vector3(-0.56, 0.04, 0.14), 0.08, 0.09, 0.05, m_dark, false, false, 10)
	InteriorVisualUtils.add_cyl(rad, Vector3(-0.56, 0.18, 0.14), 0.014, 0.016, 0.26, _m_steel, false, false, 8)
	InteriorVisualUtils.add_box(rad, Vector3(0.72, 0.025, 0.18), Vector3(0.38, 0.04, 0.28), WorldBuilderUtils.get_mat("white_paint"), false, false)

	# Wall-mounted Brass Marine Aneroid Barometer & Hygrometer Dial Cluster on North-East Wall
	for bx: float in [2.30, 3.05]:
		InteriorVisualUtils.add_cyl(self, Vector3(bx, 2.05, -ROOM_D * 0.5 + 0.06), 0.24, 0.24, 0.07, m_gold, false, false, 18).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(self, Vector3(bx, 2.05, -ROOM_D * 0.5 + 0.10), 0.20, 0.20, 0.02, WorldBuilderUtils.get_mat("white_paint"), false, false, 18).rotation.x = PI * 0.5
		InteriorVisualUtils.add_box(self, Vector3(bx, 2.07, -ROOM_D * 0.5 + 0.12), Vector3(0.02, 0.14, 0.015), m_red, false, false)


func _build_typhoon_chart_and_windows() -> void:
	# East Wall: Crisp Framed Synoptic Isobar & Typhoon Weather Chart (art_meteo_chart.png) + Drill Trigger!
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(ROOM_W * 0.5 - 0.05, 2.04, 0.20),
		-PI * 0.5,
		Vector2(2.76, 1.38),
		"interiors/military/art_meteo_chart.png",
		_m_desk_lab,
		0.16
	)
	# Compact red emergency typhoon drill alert box beneath chart
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.16, 1.04, 0.20), Vector3(0.24, 0.22, 0.54), _m_desk_lab, false, true)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.29, 1.06, 0.20), Vector3(0.04, 0.10, 0.16), WorldBuilderUtils.get_mat("beacon_red"), false, false)

	_register_interactable("trigger_storm_event", "[E] Kích Hoạt Diễn Tập Bão Nhiệt Đới (4 Giai Đoạn)", Vector3(ROOM_W * 0.5 - 0.85, 1.20, 0.20), 2.55)

	# West Wall: Large Live Storm-Reactive Coastal Observation Window + Telemetry Equipment Rack
	InteriorVisualUtils.add_scenic_window(
		self,
		Vector3(-ROOM_W * 0.5, 1.94, -0.45),
		PI * 0.5,
		2.80,
		1.56,
		Color(0.76, 0.86, 0.92),
		0,
		true,
		true,
		true
	)
	InteriorVisualUtils.add_box(self, Vector3(-ROOM_W * 0.5 + 0.44, 0.96, 2.35), Vector3(0.74, 1.92, 1.22), _m_desk_lab, true, true, "InstrumentLocker")
	for li in range(4):
		InteriorVisualUtils.add_box(self, Vector3(-ROOM_W * 0.5 + 0.82, 1.56 - float(li) * 0.26, 2.35), Vector3(0.03, 0.05, 0.68), _m_radio_glow if li % 2 == 0 else _m_led_white, false, false)

	# South Wall: Twin Flanking Coastal Windows + Potted Plant
	for wx: float in [-3.05, 3.05]:
		InteriorVisualUtils.add_scenic_window(
			self,
			Vector3(wx, 1.94, ROOM_D * 0.5),
			PI,
			1.72,
			1.44,
			Color(0.76, 0.86, 0.92),
			2,
			true,
			true,
			true
		)
	InteriorVisualUtils.add_potted_plant(self, Vector3( 4.25, 0.0, 3.10), 0.88)
	InteriorVisualUtils.add_potted_plant(self, Vector3(-4.25, 0.0, 3.10), 0.84)

	# Spinning Desktop 3-Cup Anemometer Test Stand on Workbench West end + Wall Meteo Shift Duty-Roster Board!
	var anemo_base := Vector3(-2.72, 0.84, -3.12)
	InteriorVisualUtils.add_cyl(self, anemo_base + Vector3(0.0, 0.02, 0.0), 0.10, 0.12, 0.04, _m_desk_lab, false, false, 10)
	InteriorVisualUtils.add_cyl(self, anemo_base + Vector3(0.0, 0.18, 0.0), 0.014, 0.016, 0.30, _m_steel, false, false, 8)
	var anemo_rot := Node3D.new()
	anemo_rot.name = "DesktopAnemometerRotor"
	anemo_rot.position = anemo_base + Vector3(0.0, 0.33, 0.0)
	add_child(anemo_rot)
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	for ai in range(3):
		var a := float(ai) * (TAU / 3.0)
		var arm := Node3D.new()
		arm.rotation.y = a
		anemo_rot.add_child(arm)
		InteriorVisualUtils.add_box(arm, Vector3(0.08, 0.0, 0.0), Vector3(0.16, 0.012, 0.012), _m_steel, false, false)
		InteriorVisualUtils.add_cyl(arm, Vector3(0.16, 0.0, 0.015), 0.028, 0.020, 0.032, m_red if ai == 0 else _m_wall_trim, false, false, 8).rotation.x = PI * 0.5
	_anemometer_rotor = anemo_rot

	# Wall Weather Shift Duty-Roster Board on East Wall South bay (clear of typhoon chart!)
	var mbrd := Node3D.new()
	mbrd.name = "MeteoDutyRosterBoard"
	mbrd.position = Vector3(ROOM_W * 0.5 - 0.05, 2.02, 2.48)
	mbrd.rotation.y = -PI * 0.5
	add_child(mbrd)
	InteriorVisualUtils.add_box(mbrd, Vector3.ZERO, Vector3(1.36, 0.96, 0.04), _m_desk_lab, false, false)
	InteriorVisualUtils.add_box(mbrd, Vector3(0.0, 0.0, 0.024), Vector3(1.24, 0.84, 0.015), m_white, false, false)
	InteriorVisualUtils.add_box(mbrd, Vector3(0.0, 0.32, 0.034), Vector3(1.18, 0.14, 0.010), _m_wall_trim, false, false)
	for ri in range(3):
		InteriorVisualUtils.add_box(mbrd, Vector3(0.0, 0.10 - float(ri) * 0.18, 0.034), Vector3(1.10, 0.022, 0.008), _m_desk_lab, false, false)

	# Standing observation slots AFTER meteo_barograph & meteo_radio so meteorologists walk naturally!
	_register_slot("chart_inspect", "examine_med", Vector3(3.65, 0.0, 0.20), -PI * 0.5, 0.0)
	_register_slot("barometer_check", "examine_med", Vector3(2.65, 0.0, -2.05), 0.0, 0.0)
	_register_slot("window_observe", "idle", Vector3(-3.65, 0.0, -0.45), PI * 0.5, 0.0)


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
	if _meteo_vp != null:
		_meteo_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
