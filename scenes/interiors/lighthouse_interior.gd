extends Node3D
class_name LighthouseInterior

## Walkable Cylindrical Truong Sa Lighthouse Tower Interior ("Tháp Hải Đăng Trường Sa" — building_id: "lighthouse_tower", #28)
## V7.1.1 Wave 3 (Metal iOS 30/60 FPS, ZERO LightmapGI, ZERO SubViewport, ZERO Emojis):
## - Standard InteriorManager isolation at Y = -180m (0 outdoor Draw Calls)
## - Strictly 2 soft shadowless indoor OmniLight3D + warm emissive brass bulkhead sconces
## - Ground Floor Keeper's Watch Room (R = 4.35m, Y = 0.0..3.85m):
##   * Curved cream masonry wall with dark-teak wainscoting, inlaid compass-rose floor
##   * Wooden technical workbench, duty logbook ("So Truc Den Bien"), brass marine barometer & VHF radio
##   * Illuminated "Ban Do He Thong Hai Dang Viet Nam" framed nautical chart (512x256 CPU ImageTexture, 0 SubViewport)
##   * Spare Fresnel glass prism crate, kerosene/diesel reserve canisters & Quick-Climb pedestal ("lighthouse_fast_climb")
##   * Ground South exit door ("exit_to_island") -> returns cleanly to SE Cape (216.0, 2.65, -130.6)
## - Walkable 2.5-Turn Helical Spiral Staircase (Y = 0.0 -> 10.80m, r in [0.72..2.42]):
##   * 54 sculpted cast-iron/stone steps with brass nosing & continuous handrails
##   * Seamless continuous helical ConcavePolygonShape3D ramp collider (~23.9 deg centerline slope, 4.12m headroom -> 0 snag!)
##   * Solid central cast-iron column collider & enclosed cylindrical masonry shaft collider -> impossible to fall through
## - Top Steel Hatch Landing (Y = 10.80m):
##   * Flat 120-deg steel observation landing with guardrails & heavy dark-iron hatch ("lighthouse_top_balcony")
##   * Both "lighthouse_fast_climb" & "lighthouse_top_balcony" exit straight to real 30m outdoor balcony (216.0, 30.15, -135.8)!
## - Full resource cleanup in _exit_tree() -> 0 ObjectDB leaks

const R_GROUND: float = 4.35
const H_GROUND: float = 3.85
const R_SHAFT: float = 2.52
const H_TOWER: float = 14.00

const STAIR_R_IN: float = 0.72
const STAIR_R_OUT: float = 2.42
const STAIR_TOTAL_H: float = 10.80
const STAIR_TURNS: float = 2.5
const STAIR_TOTAL_ANGLE: float = STAIR_TURNS * TAU
const STAIR_THETA_START: float = -PI * 0.5 # North (-Z) arch entry, climbs clockwise (+theta -> East -> South -> ...)
const STAIR_STEP_COUNT: int = 54
const STAIR_RAMP_SLICES: int = 90

const SPAWN_LOCAL_POS := Vector3(-1.85, 0.08, 2.75)
const SPAWN_LOCAL_YAW: float = 0.56
const EXIT_DOOR_LOCAL_POS := Vector3(0.0, 1.15, 3.65)
const BALCONY_WORLD_SPAWN := Vector3(216.0, 30.15, -135.80)
const BALCONY_WORLD_YAW: float = PI # Faces South (+Z) out over East Sea & Naval Harbor; iron turret door right behind!

const MAP_W: int = 512
const MAP_H: int = 256

const FONT_5X7: Dictionary = {
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
	"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
	"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
	"N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
	"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
	"Q": [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
	"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
	"S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
	"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
	"W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
	"X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
	"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
	"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
	"3": [0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
	"4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
	"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
	"6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
	"7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
	"8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
	"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
	".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
	":": [0x00, 0x04, 0x04, 0x00, 0x04, 0x04, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"(": [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02],
	")": [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08],
}

var _building_id: String = "lighthouse_tower"
var _building_name: String = "Tháp Hải Đăng Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _life_events: Node = null
var _logbook_checked_this_visit: bool = false

# Owned materials & procedural map texture (explicitly released in _exit_tree -> 0 ObjectDB leaks!)
var _owned_materials: Array[Material] = []
var _map_tex: ImageTexture = null
var _map_mat: StandardMaterial3D = null

var _m_floor_stone: StandardMaterial3D = null
var _m_floor_navy: StandardMaterial3D = null
var _m_wall_masonry: StandardMaterial3D = null
var _m_wall_shaft: StandardMaterial3D = null
var _m_wainscot_teak: StandardMaterial3D = null
var _m_wood_bench: StandardMaterial3D = null
var _m_iron_dark: StandardMaterial3D = null
var _m_step_tread: StandardMaterial3D = null
var _m_brass: StandardMaterial3D = null
var _m_red_trim: StandardMaterial3D = null
var _m_crate_wood: StandardMaterial3D = null
var _m_glass_prism: StandardMaterial3D = null
var _m_sconce_glow: StandardMaterial3D = null
var _m_beacon_glow: StandardMaterial3D = null
var _m_paper_cream: StandardMaterial3D = null
var _m_slit_sky: StandardMaterial3D = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_init_materials()
	_setup_lighting_and_environment()
	_build_cylindrical_shell_and_column()
	_build_spiral_staircase_and_top_landing()
	_build_ground_watch_room_props()
	_build_spawn_doors_and_interactables()
	WorldBuilderUtils.batch_static_meshes(self, 0.0)


func _exit_tree() -> void:
	if _map_mat != null:
		_map_mat.albedo_texture = null
		_map_mat.emission_texture = null
	for mat in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_owned_materials.clear()
	_map_tex = null
	_map_mat = null
	_m_floor_stone = null
	_m_floor_navy = null
	_m_wall_masonry = null
	_m_wall_shaft = null
	_m_wainscot_teak = null
	_m_wood_bench = null
	_m_iron_dark = null
	_m_step_tread = null
	_m_brass = null
	_m_red_trim = null
	_m_crate_wood = null
	_m_glass_prism = null
	_m_sconce_glow = null
	_m_beacon_glow = null
	_m_paper_cream = null
	_m_slit_sky = null
	_game_state = null
	_life_events = null
	_spawn_point = null
	_activity_slots.clear()
	_interactables.clear()


# ==============================================================================
# SHARED INTERIOR ROOM CONTRACT (MANDATORY + COMPATIBILITY WRAPPERS)
# ==============================================================================

func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis(Vector3.UP, SPAWN_LOCAL_YAW), SPAWN_LOCAL_POS)


func get_spawn_point() -> Vector3:
	return SPAWN_LOCAL_POS


func get_exit_door_pos() -> Vector3:
	return EXIT_DOOR_LOCAL_POS


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func handle_interact(action_id: String, _player: Node = null) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island":
			return {
				"toast": "Trở ra sân đá chân Tháp Hải Đăng Trường Sa (Mũi Đông Nam).",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"lighthouse_fast_climb":
			if InteriorManager != null and not InteriorManager.is_transitioning:
				InteriorManager.exit_to_island(false, BALCONY_WORLD_SPAWN, BALCONY_WORLD_YAW)
			return {
				"toast": "[HẢI ĐĂNG 30M] Lên thẳng Ban Công Quan Sát Đỉnh Tháp Hải Đăng Trường Sa (độ cao 30m)!",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"lighthouse_top_balcony":
			if InteriorManager != null and not InteriorManager.is_transitioning:
				InteriorManager.exit_to_island(false, BALCONY_WORLD_SPAWN, BALCONY_WORLD_YAW)
			return {
				"toast": "[HẢI ĐĂNG 30M] Mở cửa sắt bước ra Ban Công Đỉnh Hải Đăng Trường Sa 30m!",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"lighthouse_logbook":
			return _handle_logbook_check()
		"lighthouse_vietnam_map":
			return {
				"toast": "[BẢN ĐỒ HẢI ĐĂNG VIỆT NAM] Chuỗi đèn biển chủ quyền: Hòn Dấu · Đại Lãnh · Kê Gà · Song Tử Tây (36m) · Đá Tây · An Bang · Trường Sa Lớn (30m, Mũi Đông Nam)!",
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


func _handle_logbook_check() -> Dictionary:
	var beacon_on := true
	var wind_kmh := 24.0
	var wind_deg := 45
	var wind_compass := "ĐB"
	var wind_bf := 4
	var wave_m := 1.3
	var weather_vi := "Biển lặng"
	if _game_state != null:
		beacon_on = bool(_game_state.get("lighthouse_active"))
		if _game_state.has_method("get_weather_label_vi"):
			weather_vi = str(_game_state.call("get_weather_label_vi"))
	if GameState != null:
		wind_kmh = maxf(0.0, GameState.wind_speed_kmh)
		wind_deg = int(roundf(fposmod(GameState.wind_from_deg, 360.0)))
		wind_compass = GameState.get_wind_compass_label(GameState.wind_from_deg)
		wind_bf = clampi(GameState.wind_beaufort_level, 0, 12)
		wave_m = GameState.get_display_wave_height_m()
	var state_vi := "ĐANG QUAY PHÁT SÁNG (Tầm chiếu 33 km)" if beacon_on else "CHẾ ĐỘ BẢO TRÌ BAN NGÀY (Sẵn sàng bật khi chạng vạng/bão)"
	var completed_civic := false
	if _life_events != null and _life_events.has_method("complete_civic_situation"):
		completed_civic = bool(_life_events.call(
			"complete_civic_situation",
			"lighthouse_check",
			"[SỔ TRỰC HẢI ĐĂNG] Đã kiểm tra thấu kính Fresnel, trục xoay & nguồn điện dự phòng tại Tháp Hải Đăng 30m! (+4 Uy tín · +5 Quân Dân)"
		))
	if completed_civic:
		_logbook_checked_this_visit = true
		return {
			"toast": "[SỔ TRỰC ĐÈN BIỂN] Đèn Fresnel: %s | Thời tiết: %s (Gió %03d° %s · %d km/h · Cấp %d · Sóng %.1f m) — Đã ký sổ trực an toàn hàng hải!" % [state_vi, weather_vi, wind_deg, wind_compass, roundi(wind_kmh), wind_bf, wave_m],
			"modal": "",
			"stamina_delta": 4.0,
			"buff_name": "",
			"portal_target": "",
		}
	var p_delta := 0.0
	var m_delta := 0.0
	var bonus_s := ""
	if not _logbook_checked_this_visit:
		_logbook_checked_this_visit = true
		p_delta = 1.0
		m_delta = 2.0
		bonus_s = " (+1 Uy tín · +2 Quân Dân)"
	return {
		"toast": "[SỔ TRỰC ĐÈN BIỂN] Trạng thái đèn Fresnel: %s | %s · Gió %03d° %s · %d km/h (Cấp %d) · Sóng %.1f m.%s" % [state_vi, weather_vi, wind_deg, wind_compass, roundi(wind_kmh), wind_bf, wave_m, bonus_s],
		"modal": "",
		"stamina_delta": 3.0,
		"prestige_delta": p_delta,
		"morale_delta": m_delta,
		"buff_name": "",
		"portal_target": "",
	}


# ==============================================================================
# MATERIALS & LIGHTING (0 LIGHTMAPGI, STRICTLY 2 SHADOWLESS INDOOR OMNILIGHTS)
# ==============================================================================

func _track_mat(m: Material) -> Material:
	if m != null:
		_owned_materials.append(m)
	return m


func _init_materials() -> void:
	_m_floor_stone = _track_mat(InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.86, 0.85, 0.82), Vector3(0.50, 0.50, 0.50), 0.55, 0.52)) as StandardMaterial3D
	_m_floor_navy = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.18, 0.25, 0.34), Vector3(0.55, 0.55, 0.55), 0.35, 0.56)) as StandardMaterial3D
	_m_wall_masonry = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.93, 0.90, 0.84), Vector3(0.32, 0.32, 0.32), 0.30, 0.86)) as StandardMaterial3D
	_m_wall_shaft = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.90, 0.89, 0.86), Vector3(0.30, 0.30, 0.30), 0.28, 0.88)) as StandardMaterial3D
	_m_wainscot_teak = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.54, 0.38, 0.25), Vector3(0.58, 0.58, 0.58), 0.58, 0.56)) as StandardMaterial3D
	_m_wood_bench = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.66, 0.48, 0.32), Vector3(0.62, 0.62, 0.62), 0.55, 0.52)) as StandardMaterial3D
	_m_iron_dark = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.21, 0.25), Vector3(0.75, 0.75, 0.75), 0.45, 0.58, 0.34)) as StandardMaterial3D
	_m_step_tread = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.28, 0.32, 0.37), Vector3(0.85, 0.85, 0.85), 0.48, 0.64, 0.28)) as StandardMaterial3D
	_m_crate_wood = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.74, 0.60, 0.40), Vector3(0.70, 0.70, 0.70), 0.60, 0.78)) as StandardMaterial3D
	_m_paper_cream = _track_mat(InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.91, 0.80), 0.86)) as StandardMaterial3D

	_m_brass = StandardMaterial3D.new()
	_m_brass.albedo_color = Color(0.84, 0.66, 0.26)
	_m_brass.roughness = 0.34
	_m_brass.metallic = 0.64
	_track_mat(_m_brass)

	_m_red_trim = StandardMaterial3D.new()
	_m_red_trim.albedo_color = Color(0.68, 0.14, 0.12)
	_m_red_trim.roughness = 0.76
	_m_red_trim.metallic_specular = 0.20
	_track_mat(_m_red_trim)

	_m_glass_prism = StandardMaterial3D.new()
	_m_glass_prism.albedo_color = Color(0.78, 0.94, 0.98, 0.42)
	_m_glass_prism.roughness = 0.08
	_m_glass_prism.metallic = 0.12
	_m_glass_prism.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_track_mat(_m_glass_prism)

	_m_sconce_glow = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.95, 0.82), Color(1.0, 0.86, 0.54), 2.5)) as StandardMaterial3D
	_m_beacon_glow = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.97, 0.84), Color(1.0, 0.92, 0.64), 2.8)) as StandardMaterial3D
	_m_slit_sky = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.42, 0.72, 0.92), Color(0.46, 0.78, 0.96), 1.35)) as StandardMaterial3D


func _setup_lighting_and_environment() -> void:
	var we := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.10, 0.12, 0.15),
		Color(0.92, 0.89, 0.82),
		0.46,
		0.30,
		0.05
	)
	if we != null and we.environment != null:
		we.environment.ambient_light_energy = 0.50
		we.environment.ambient_light_color = Color(0.93, 0.90, 0.84)

	# Strictly 2 soft shadowless indoor OmniLight3D (Ground Watch Room + Upper Spiral/Landing)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 3.20, 0.55),
		Color(1.0, 0.93, 0.80),
		1.45,
		14.0,
		1.02
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 11.45, 0.45),
		Color(1.0, 0.95, 0.82),
		1.55,
		17.5,
		1.00
	)


# ==============================================================================
# CYLINDRICAL MASONRY TOWER SHELL, CENTRAL CAST-IRON COLUMN & SCONCES
# ==============================================================================

func _build_cylindrical_shell_and_column() -> void:
	var shell := Node3D.new()
	shell.name = "LighthouseInteriorShell"
	add_child(shell)

	# 1. Ground Floor Circular Stone Slab (top strictly Y = 0.0, solid Layer-1 collider!)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, -0.20, 0.0), R_GROUND + 0.30, R_GROUND + 0.30, 0.40, _m_floor_stone, true, false, 24)
	# Subtle navy border ring & compass brass inlay flush above floor (Y = 0.008)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, 0.005, 0.0), R_GROUND - 0.35, R_GROUND - 0.35, 0.010, _m_floor_navy, false, false, 24)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, 0.008, 0.0), R_GROUND - 0.75, R_GROUND - 0.75, 0.010, _m_floor_stone, false, false, 24)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, 0.011, 0.0), 2.55, 2.55, 0.010, _m_floor_navy, false, false, 20)

	# 2. Ground Watch Room Outer Cylindrical Wall (20 solid wall segments, R_GROUND = 4.35m, H_GROUND = 3.85m)
	var wall_segs: int = 20
	var g_chord: float = 2.0 * R_GROUND * sin(PI / float(wall_segs)) + 0.16
	var g_wall_body := StaticBody3D.new()
	g_wall_body.name = "GroundOuterWallCollider"
	g_wall_body.collision_layer = 1
	g_wall_body.collision_mask = 0
	shell.add_child(g_wall_body)
	var g_seg_shape := BoxShape3D.new()
	g_seg_shape.size = Vector3(g_chord, H_GROUND + 0.30, 0.34)
	for i: int in range(wall_segs):
		var a := (float(i) + 0.5) / float(wall_segs) * TAU
		var ca := cos(a)
		var sa := sin(a)
		var rot_y := atan2(ca, sa)
		var w_pos := Vector3(ca * (R_GROUND + 0.15), H_GROUND * 0.5, sa * (R_GROUND + 0.15))
		var w_mi := InteriorVisualUtils.add_box(shell, w_pos, Vector3(g_chord, H_GROUND + 0.20, 0.30), _m_wall_masonry, false, false)
		w_mi.rotation.y = rot_y
		# Warm teak lower wainscoting + brass dado rail along inside of ground watch room wall
		var wain := InteriorVisualUtils.add_box(shell, Vector3(ca * (R_GROUND - 0.03), 0.56, sa * (R_GROUND - 0.03)), Vector3(g_chord * 0.98, 1.12, 0.06), _m_wainscot_teak, false, false)
		wain.rotation.y = rot_y
		var dado := InteriorVisualUtils.add_box(shell, Vector3(ca * (R_GROUND - 0.05), 1.14, sa * (R_GROUND - 0.05)), Vector3(g_chord * 0.98, 0.05, 0.08), _m_brass, false, false)
		dado.rotation.y = rot_y
		# Solid collider segment
		var col := CollisionShape3D.new()
		col.shape = g_seg_shape
		col.position = Vector3(ca * (R_GROUND + 0.16), H_GROUND * 0.5, sa * (R_GROUND + 0.16))
		col.rotation.y = rot_y
		g_wall_body.add_child(col)

	# Ground Watch Room Annular Ceiling Deck (r in [R_SHAFT..R_GROUND+0.30] at Y = H_GROUND, leaving central shaft open!)
	for i: int in range(wall_segs):
		var a := (float(i) + 0.5) / float(wall_segs) * TAU
		var ca := cos(a)
		var sa := sin(a)
		var r_mid := (R_SHAFT + R_GROUND + 0.25) * 0.5
		var rad_d := (R_GROUND + 0.25) - R_SHAFT
		var c_w := 2.0 * (R_GROUND + 0.25) * sin(PI / float(wall_segs)) + 0.20
		var ceil_mi := InteriorVisualUtils.add_box(shell, Vector3(ca * r_mid, H_GROUND + 0.12, sa * r_mid), Vector3(c_w, 0.24, rad_d), _m_wall_shaft, false, false)
		ceil_mi.rotation.y = atan2(ca, sa)

	# 3. Upper Cylindrical Masonry Tower Shaft (Y = H_GROUND .. H_TOWER, R_SHAFT = 2.52m, solid Layer-1 collider!)
	var shaft_h: float = H_TOWER - H_GROUND
	var s_chord: float = 2.0 * R_SHAFT * sin(PI / float(wall_segs)) + 0.14
	var s_wall_body := StaticBody3D.new()
	s_wall_body.name = "UpperShaftWallCollider"
	s_wall_body.collision_layer = 1
	s_wall_body.collision_mask = 0
	shell.add_child(s_wall_body)
	var s_seg_shape := BoxShape3D.new()
	s_seg_shape.size = Vector3(s_chord, shaft_h + 0.20, 0.30)
	for i: int in range(wall_segs):
		var a := (float(i) + 0.5) / float(wall_segs) * TAU
		var ca := cos(a)
		var sa := sin(a)
		var rot_y := atan2(ca, sa)
		var sw_mi := InteriorVisualUtils.add_box(
			shell,
			Vector3(ca * (R_SHAFT + 0.13), H_GROUND + shaft_h * 0.5, sa * (R_SHAFT + 0.13)),
			Vector3(s_chord, shaft_h + 0.16, 0.26),
			_m_wall_shaft,
			false,
			false
		)
		sw_mi.rotation.y = rot_y
		var col := CollisionShape3D.new()
		col.shape = s_seg_shape
		col.position = Vector3(ca * (R_SHAFT + 0.10), H_GROUND + shaft_h * 0.5, sa * (R_SHAFT + 0.10))
		col.rotation.y = rot_y
		s_wall_body.add_child(col)

	# Crimson & brass interior tower band rings at Y = 3.85, 7.20, 10.65 & 13.70
	for band_y: float in [H_GROUND, 7.20, 10.65, H_TOWER - 0.25]:
		var tm := TorusMesh.new()
		tm.inner_radius = R_SHAFT - 0.08
		tm.outer_radius = R_SHAFT + 0.04
		tm.rings = 24
		tm.ring_segments = 6
		tm.material = _m_red_trim if band_y < 12.0 else _m_brass
		var tmi := MeshInstance3D.new()
		tmi.mesh = tm
		tmi.position = Vector3(0.0, band_y, 0.0)
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.add_child(tmi)

	# Recessed coastal stairwell slit windows + warm emissive brass bulkhead sconces spiraling up the shaft (0 lights!)
	for si: int in range(6):
		var sy: float = 4.95 + float(si) * 1.45
		var sang: float = float(si) * 1.28 + 0.35
		var ca := cos(sang)
		var sa := sin(sang)
		var rot_y := atan2(ca, sa)
		# Coastal stairwell slit window
		var w_frame := InteriorVisualUtils.add_box(shell, Vector3(ca * (R_SHAFT - 0.02), sy, sa * (R_SHAFT - 0.02)), Vector3(0.36, 0.92, 0.08), _m_iron_dark, false, false)
		w_frame.rotation.y = rot_y
		var w_pane := InteriorVisualUtils.add_box(shell, Vector3(ca * (R_SHAFT - 0.05), sy, sa * (R_SHAFT - 0.05)), Vector3(0.24, 0.78, 0.04), _m_slit_sky, false, false)
		w_pane.rotation.y = rot_y
		# Warm brass bulkhead sconce opposite the window
		var s_ang := sang + PI
		var sca := cos(s_ang)
		var ssa := sin(s_ang)
		var srot := atan2(sca, ssa)
		var sc_base := InteriorVisualUtils.add_box(shell, Vector3(sca * (R_SHAFT - 0.04), sy + 0.25, ssa * (R_SHAFT - 0.04)), Vector3(0.20, 0.28, 0.10), _m_brass, false, false)
		sc_base.rotation.y = srot
		var sc_lens := InteriorVisualUtils.add_box(shell, Vector3(sca * (R_SHAFT - 0.10), sy + 0.25, ssa * (R_SHAFT - 0.10)), Vector3(0.14, 0.20, 0.06), _m_sconce_glow, false, false)
		sc_lens.rotation.y = srot

	# 4. Top Lantern-Room Ceiling Cap (Y = H_TOWER = 14.0m) + Overhead Glowing Fresnel Skylight Ring
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, H_TOWER + 0.15, 0.0), R_SHAFT + 0.35, R_SHAFT + 0.35, 0.30, _m_iron_dark, true, false, 20)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, H_TOWER - 0.04, 0.0), 1.48, 1.48, 0.08, _m_brass, false, false, 18)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, H_TOWER - 0.06, 0.0), 1.28, 1.28, 0.05, _m_beacon_glow, false, false, 18)

	# 5. Central Cast-Iron Structural Core Column (r = 0.68m visual, 0.72m solid Layer-1 collider!)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, H_TOWER * 0.5, 0.0), 0.66, 0.68, H_TOWER, _m_iron_dark, false, false, 16)
	InteriorVisualUtils.add_cyl(shell, Vector3(0.0, 0.22, 0.0), 0.78, 0.84, 0.44, _m_iron_dark, false, false, 16)
	for ring_y: float in [0.46, 2.80, 5.40, 8.00, 10.60, 13.20]:
		InteriorVisualUtils.add_cyl(shell, Vector3(0.0, ring_y, 0.0), 0.73, 0.73, 0.11, _m_brass, false, false, 16)
	var col_body := StaticBody3D.new()
	col_body.name = "CentralIronColumnCollider"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	col_body.position = Vector3(0.0, H_TOWER * 0.5, 0.0)
	var c_col := CollisionShape3D.new()
	var c_sh := CylinderShape3D.new()
	c_sh.radius = STAIR_R_IN
	c_sh.height = H_TOWER
	c_col.shape = c_sh
	col_body.add_child(c_col)
	shell.add_child(col_body)

	# 6. Ground-Floor Curved Stair Drum Enclosure (Y = 0.0..H_GROUND at r = 2.46m)
	#    Keeps watch room tidy & prevents walking under the low Turn-1 soffit, while leaving the
	#    broad North stair entrance archway (theta in [-130 deg .. -68 deg]) completely open!
	var drum_body := StaticBody3D.new()
	drum_body.name = "GroundStairDrumCollider"
	drum_body.collision_layer = 1
	drum_body.collision_mask = 0
	shell.add_child(drum_body)
	var drum_seg_shape := BoxShape3D.new()
	drum_seg_shape.size = Vector3(0.92, H_GROUND, 0.18)
	var drum_segs: int = 20
	for i: int in range(drum_segs):
		var a := -PI + (float(i) + 0.5) / float(drum_segs) * TAU # [-PI .. +PI]
		var deg := rad_to_deg(a)
		# Keep North entrance arch wide open: [-128 deg .. -66 deg] (~2.6m clear doorway!)
		if deg >= -128.0 and deg <= -66.0:
			continue
		var ca := cos(a)
		var sa := sin(a)
		var rot_y := atan2(ca, sa)
		var d_mi := InteriorVisualUtils.add_box(shell, Vector3(ca * 2.48, H_GROUND * 0.5, sa * 2.48), Vector3(0.90, H_GROUND, 0.16), _m_wall_masonry, false, false)
		d_mi.rotation.y = rot_y
		var d_trim := InteriorVisualUtils.add_box(shell, Vector3(ca * 2.57, 0.56, sa * 2.57), Vector3(0.92, 1.12, 0.05), _m_wainscot_teak, false, false)
		d_trim.rotation.y = rot_y
		var d_col := CollisionShape3D.new()
		d_col.shape = drum_seg_shape
		d_col.position = Vector3(ca * 2.48, H_GROUND * 0.5, sa * 2.48)
		d_col.rotation.y = rot_y
		drum_body.add_child(d_col)
	# Brass archway header lintel over the North stair entrance
	InteriorVisualUtils.add_box(shell, Vector3(-0.32, 3.20, -2.42), Vector3(2.45, 0.24, 0.24), _m_wainscot_teak, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-0.32, 3.06, -2.54), Vector3(2.35, 0.07, 0.06), _m_brass, false, false)

	# Two Warm Scenic Coastal Windows in Ground Watch Room (East & South-West walls, 0 lights!)
	InteriorVisualUtils.add_scenic_window(shell, Vector3( R_GROUND - 0.02, 2.05, 0.0), -PI * 0.5, 1.55, 1.35, Color(0.76, 0.22, 0.18), 0, false, true, true, _m_wainscot_teak)
	InteriorVisualUtils.add_scenic_window(shell, Vector3(-3.08, 2.05, 3.08), PI * 0.75, 1.45, 1.35, Color(0.76, 0.22, 0.18), 2, false, true, true, _m_wainscot_teak)

	# 4 Warm Ground-Floor Brass Wall Sconces (emissive only, 0 dynamic lights!)
	for g_ang: float in [-PI * 0.75, -PI * 0.25, PI * 0.25, PI * 0.75]:
		var gca := cos(g_ang)
		var gsa := sin(g_ang)
		var grot := atan2(gca, gsa)
		var gb := InteriorVisualUtils.add_box(shell, Vector3(gca * (R_GROUND - 0.05), 2.55, gsa * (R_GROUND - 0.05)), Vector3(0.22, 0.30, 0.10), _m_brass, false, false)
		gb.rotation.y = grot
		var gl := InteriorVisualUtils.add_box(shell, Vector3(gca * (R_GROUND - 0.11), 2.55, gsa * (R_GROUND - 0.11)), Vector3(0.15, 0.22, 0.06), _m_sconce_glow, false, false)
		gl.rotation.y = grot


# ==============================================================================
# WALKABLE 2.5-TURN HELICAL SPIRAL STAIRCASE (Y = 0.0 -> 10.80M) & TOP LANDING
# ==============================================================================

func _build_spiral_staircase_and_top_landing() -> void:
	var stairs := Node3D.new()
	stairs.name = "WalkableSpiralStaircase"
	add_child(stairs)

	# 1. Seamless Continuous Helical Ramp Collider (90 slices -> 10 deg/slice, ~23.9 deg centerline slope -> 0 snag!)
	#    Includes a flush ground entry lip (-102 deg .. -90 deg at Y=0.0) and the full 120-deg Top Steel Landing (Y=10.80m)!
	var col_st := SurfaceTool.new()
	col_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_c_in: float = STAIR_R_IN - 0.06
	var r_c_out: float = STAIR_R_OUT + 0.08
	var slab_t: float = 0.16

	# Helper closure to append one smooth ramp/landing quad strip segment
	var add_ramp_seg := func(th0: float, y0: float, th1: float, y1: float) -> void:
		var p_in0 := Vector3(cos(th0) * r_c_in, y0, sin(th0) * r_c_in)
		var p_out0 := Vector3(cos(th0) * r_c_out, y0, sin(th0) * r_c_out)
		var p_in1 := Vector3(cos(th1) * r_c_in, y1, sin(th1) * r_c_in)
		var p_out1 := Vector3(cos(th1) * r_c_out, y1, sin(th1) * r_c_out)
		WorldBuilderUtils._st_add_quad_outward(col_st, p_in0, p_out0, p_out1, p_in1, Vector3.UP)
		# Lower soffit closing underside cleanly
		var b_in0 := p_in0 - Vector3(0.0, slab_t, 0.0)
		var b_out0 := p_out0 - Vector3(0.0, slab_t, 0.0)
		var b_in1 := p_in1 - Vector3(0.0, slab_t, 0.0)
		var b_out1 := p_out1 - Vector3(0.0, slab_t, 0.0)
		WorldBuilderUtils._st_add_quad_outward(col_st, b_in1, b_out1, b_out0, b_in0, Vector3.DOWN)

	# Flush ground approach apron right before Step 1
	add_ramp_seg.call(STAIR_THETA_START - 0.20, 0.0, STAIR_THETA_START, 0.0)

	# 90 smooth helical ramp slices rising Y = 0.0 -> 10.80m across 2.5 turns
	for si: int in range(STAIR_RAMP_SLICES):
		var t0 := float(si) / float(STAIR_RAMP_SLICES)
		var t1 := float(si + 1) / float(STAIR_RAMP_SLICES)
		var th0 := STAIR_THETA_START + t0 * STAIR_TOTAL_ANGLE
		var th1 := STAIR_THETA_START + t1 * STAIR_TOTAL_ANGLE
		add_ramp_seg.call(th0, t0 * STAIR_TOTAL_H, th1, t1 * STAIR_TOTAL_H)

	# Flat 120-degree Top Steel Hatch Landing (theta_end .. theta_end + 2.10 rad at EXACT Y = 10.80m!)
	var theta_end: float = STAIR_THETA_START + STAIR_TOTAL_ANGLE
	var landing_arc: float = deg_to_rad(120.0)
	var landing_slices: int = 12
	for li: int in range(landing_slices):
		var u0 := float(li) / float(landing_slices)
		var u1 := float(li + 1) / float(landing_slices)
		add_ramp_seg.call(theta_end + u0 * landing_arc, STAIR_TOTAL_H, theta_end + u1 * landing_arc, STAIR_TOTAL_H)

	col_st.generate_normals()
	var ramp_col_mesh := col_st.commit()
	var ramp_body := StaticBody3D.new()
	ramp_body.name = "SpiralStairSmoothRampCollider"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	var ramp_col := CollisionShape3D.new()
	ramp_col.shape = ramp_col_mesh.create_trimesh_shape()
	ramp_body.add_child(ramp_col)
	stairs.add_child(ramp_body)

	# 2. Visual Cast-Iron & Stone Spiral Steps (54 sculpted wedge treads + brass anti-slip nosing + structural stringer soffit!)
	var steps_st := SurfaceTool.new()
	steps_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nosing_st := SurfaceTool.new()
	nosing_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron_st := SurfaceTool.new()
	iron_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var d_th_step: float = STAIR_TOTAL_ANGLE / float(STAIR_STEP_COUNT)
	var step_rise: float = STAIR_TOTAL_H / float(STAIR_STEP_COUNT) # 0.20m exact rise!
	var r_v_in: float = STAIR_R_IN - 0.02
	var r_v_out: float = STAIR_R_OUT + 0.02

	for i: int in range(STAIR_STEP_COUNT):
		var th0 := STAIR_THETA_START + float(i) * d_th_step
		var th1 := th0 + d_th_step * 1.06 # Slight overlap so zero gaps between treads!
		var y_top := (float(i) + 0.5) * step_rise
		var y_bot := y_top - 0.14
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)

		var t_i0 := Vector3(c0 * r_v_in,  y_top, s0 * r_v_in)
		var t_o0 := Vector3(c0 * r_v_out, y_top, s0 * r_v_out)
		var t_o1 := Vector3(c1 * r_v_out, y_top, s1 * r_v_out)
		var t_i1 := Vector3(c1 * r_v_in,  y_top, s1 * r_v_in)

		var b_i0 := Vector3(c0 * r_v_in,  y_bot, s0 * r_v_in)
		var b_o0 := Vector3(c0 * r_v_out, y_bot, s0 * r_v_out)
		var b_o1 := Vector3(c1 * r_v_out, y_bot, s1 * r_v_out)
		var b_i1 := Vector3(c1 * r_v_in,  y_bot, s1 * r_v_in)

		# Tread top & bottom
		WorldBuilderUtils._st_add_quad_outward(steps_st, t_i0, t_o0, t_o1, t_i1, Vector3.UP)
		WorldBuilderUtils._st_add_quad_outward(iron_st, b_i1, b_o1, b_o0, b_i0, Vector3.DOWN)
		# Front riser face (facing -theta) & outer fascia
		var riser_n := Vector3(s0, 0.0, -c0)
		WorldBuilderUtils._st_add_quad_outward(iron_st, b_i0, b_o0, t_o0, t_i0, riser_n)
		WorldBuilderUtils._st_add_quad_outward(iron_st, b_o0, b_o1, t_o1, t_o0, Vector3(c0, 0.0, s0))
		# Crisp brass anti-slip nosing strip along front lip of each step
		var th_n1 := th0 + d_th_step * 0.14
		var cn1 := cos(th_n1); var sn1 := sin(th_n1)
		WorldBuilderUtils._st_add_quad_outward(
			nosing_st,
			Vector3(c0 * (r_v_in + 0.04), y_top + 0.006, s0 * (r_v_in + 0.04)),
			Vector3(c0 * (r_v_out - 0.04), y_top + 0.006, s0 * (r_v_out - 0.04)),
			Vector3(cn1 * (r_v_out - 0.04), y_top + 0.006, sn1 * (r_v_out - 0.04)),
			Vector3(cn1 * (r_v_in + 0.04), y_top + 0.006, sn1 * (r_v_in + 0.04)),
			Vector3.UP
		)

	# Visual Flat Steel Top Landing Deck (120-deg arc at Y = 10.80m)
	for li: int in range(landing_slices):
		var u0 := float(li) / float(landing_slices)
		var u1 := float(li + 1) / float(landing_slices)
		var th0 := theta_end + u0 * landing_arc
		var th1 := theta_end + u1 * landing_arc
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		var t_i0 := Vector3(c0 * r_v_in, STAIR_TOTAL_H, s0 * r_v_in)
		var t_o0 := Vector3(c0 * (R_SHAFT + 0.02), STAIR_TOTAL_H, s0 * (R_SHAFT + 0.02))
		var t_o1 := Vector3(c1 * (R_SHAFT + 0.02), STAIR_TOTAL_H, s1 * (R_SHAFT + 0.02))
		var t_i1 := Vector3(c1 * r_v_in, STAIR_TOTAL_H, s1 * r_v_in)
		var b_i0 := t_i0 - Vector3(0.0, 0.18, 0.0)
		var b_o0 := t_o0 - Vector3(0.0, 0.18, 0.0)
		var b_o1 := t_o1 - Vector3(0.0, 0.18, 0.0)
		var b_i1 := t_i1 - Vector3(0.0, 0.18, 0.0)
		WorldBuilderUtils._st_add_quad_outward(steps_st, t_i0, t_o0, t_o1, t_i1, Vector3.UP)
		WorldBuilderUtils._st_add_quad_outward(iron_st, b_i1, b_o1, b_o0, b_i0, Vector3.DOWN)
		if li == landing_slices - 1:
			WorldBuilderUtils._st_add_quad_outward(iron_st, b_i1, b_o1, t_o1, t_i1, Vector3(-s1, 0.0, c1))

	_commit_visual_st(stairs, "SpiralStepsTreadsMesh", steps_st, _m_step_tread)
	_commit_visual_st(stairs, "SpiralStepsIronMesh", iron_st, _m_iron_dark)
	_commit_visual_st(stairs, "SpiralStepsBrassNosingMesh", nosing_st, _m_brass)

	# 3. Continuous Helical Brass Handrails (inner r = 0.84m along column & outer r = 2.34m along wall!) + Balusters
	var rail_segs: int = 60
	var prev_in := Vector3.ZERO
	var prev_out := Vector3.ZERO
	for ri: int in range(rail_segs + 1):
		var t := float(ri) / float(rail_segs)
		var th := STAIR_THETA_START + t * STAIR_TOTAL_ANGLE
		var ry := t * STAIR_TOTAL_H + 0.98
		var p_in := Vector3(cos(th) * 0.84, ry, sin(th) * 0.84)
		var p_out := Vector3(cos(th) * 2.34, ry, sin(th) * 2.34)
		if ri > 0:
			WorldBuilderUtils._add_beam_between(stairs, prev_in, p_in, 0.045, 0.045, _m_brass, false)
			WorldBuilderUtils._add_beam_between(stairs, prev_out, p_out, 0.045, 0.045, _m_brass, false)
		if ri % 3 == 0:
			# Wall bracket & iron baluster post
			InteriorVisualUtils.add_box(stairs, Vector3(cos(th) * 2.40, ry - 0.06, sin(th) * 2.40), Vector3(0.08, 0.06, 0.14), _m_iron_dark, false, false).rotation.y = atan2(cos(th), sin(th))
			InteriorVisualUtils.add_box(stairs, Vector3(cos(th) * 0.78, ry - 0.06, sin(th) * 0.78), Vector3(0.08, 0.06, 0.14), _m_iron_dark, false, false).rotation.y = atan2(cos(th), sin(th))
		prev_in = p_in
		prev_out = p_out

	# 4. Top Landing Safety End-Guardrail at far edge (theta_far = theta_end + landing_arc) with solid Layer-1 collider!
	var th_far: float = theta_end + landing_arc
	var far_a := Vector3(cos(th_far) * STAIR_R_IN, STAIR_TOTAL_H, sin(th_far) * STAIR_R_IN)
	var far_b := Vector3(cos(th_far) * R_SHAFT, STAIR_TOTAL_H, sin(th_far) * R_SHAFT)
	var far_mid := (far_a + far_b) * 0.5
	var far_len := far_a.distance_to(far_b)
	var far_yaw := atan2(far_b.x - far_a.x, far_b.z - far_a.z)
	for rail_h: float in [0.55, 1.05]:
		var gr := InteriorVisualUtils.add_box(stairs, far_mid + Vector3(0.0, rail_h, 0.0), Vector3(0.055, 0.055, far_len), _m_brass, false, false)
		gr.rotation.y = far_yaw
	for pi: int in range(4):
		var pf := float(pi) / 3.0
		var post_p := far_a.lerp(far_b, pf)
		InteriorVisualUtils.add_box(stairs, post_p + Vector3(0.0, 0.54, 0.0), Vector3(0.05, 1.08, 0.05), _m_iron_dark, false, false)
	var far_col_body := StaticBody3D.new()
	far_col_body.name = "TopLandingEndRailCollider"
	far_col_body.collision_layer = 1
	far_col_body.collision_mask = 0
	far_col_body.position = far_mid + Vector3(0.0, 0.75, 0.0)
	far_col_body.rotation.y = far_yaw
	var far_col := CollisionShape3D.new()
	var far_sh := BoxShape3D.new()
	far_sh.size = Vector3(0.18, 1.50, far_len + 0.12)
	far_col.shape = far_sh
	far_col_body.add_child(far_col)
	stairs.add_child(far_col_body)

	# 5. Ground Entry Back-Guard Balustrade (behind Step 1 at theta = -126 deg, prevents walking behind first step!)
	var th_back: float = deg_to_rad(-124.0)
	var bk_a := Vector3(cos(th_back) * STAIR_R_IN, 0.0, sin(th_back) * STAIR_R_IN)
	var bk_b := Vector3(cos(th_back) * 2.46, 0.0, sin(th_back) * 2.46)
	var bk_mid := (bk_a + bk_b) * 0.5
	var bk_len := bk_a.distance_to(bk_b)
	var bk_yaw := atan2(bk_b.x - bk_a.x, bk_b.z - bk_a.z)
	for rh: float in [0.52, 0.98]:
		var br := InteriorVisualUtils.add_box(stairs, bk_mid + Vector3(0.0, rh, 0.0), Vector3(0.05, 0.05, bk_len), _m_brass, false, false)
		br.rotation.y = bk_yaw
	for pi: int in range(4):
		var pp := bk_a.lerp(bk_b, float(pi) / 3.0)
		InteriorVisualUtils.add_box(stairs, pp + Vector3(0.0, 0.50, 0.0), Vector3(0.045, 1.00, 0.045), _m_iron_dark, false, false)
	var bk_col_body := StaticBody3D.new()
	bk_col_body.name = "GroundStairBackGuardCollider"
	bk_col_body.collision_layer = 1
	bk_col_body.collision_mask = 0
	bk_col_body.position = bk_mid + Vector3(0.0, 0.65, 0.0)
	bk_col_body.rotation.y = bk_yaw
	var bk_col := CollisionShape3D.new()
	var bk_sh := BoxShape3D.new()
	bk_sh.size = Vector3(0.16, 1.30, bk_len)
	bk_col.shape = bk_sh
	bk_col_body.add_child(bk_col)
	stairs.add_child(bk_col_body)


func _commit_visual_st(parent: Node3D, node_name: String, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	st.generate_normals()
	var arrs := st.commit_to_arrays()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	if mat != null:
		am.surface_set_material(0, mat)
	am.set_meta("cpu_arrays", arrs)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# GROUND FLOOR KEEPER'S WATCH ROOM PROPS & VIETNAM LIGHTHOUSE MAP CHART
# ==============================================================================

func _build_ground_watch_room_props() -> void:
	var props := Node3D.new()
	props.name = "WatchRoomProps"
	add_child(props)

	# 1. West Wall Keeper's Technical Workbench & Duty Logbook ("So Truc Den Bien") at (-3.58, 0.0, 0.35)
	var desk := Node3D.new()
	desk.name = "KeeperWorkbench"
	desk.position = Vector3(-3.58, 0.0, 0.35)
	desk.rotation.y = PI * 0.5 # Local +Z faces East (+X) into watch room
	props.add_child(desk)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.82, 0.0), Vector3(1.96, 0.07, 0.88), _m_wood_bench, true, false, "WorkbenchTop")
	for lx: float in [-0.82, 0.82]:
		InteriorVisualUtils.add_box(desk, Vector3(lx, 0.40, 0.0), Vector3(0.18, 0.80, 0.78), _m_wainscot_teak, true, false)
	# Open crimson-bound Duty Logbook ("So Truc Den Bien") with cream pages & brass pen
	InteriorVisualUtils.add_box(desk, Vector3(-0.22, 0.875, 0.06), Vector3(0.46, 0.035, 0.34), _m_red_trim, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-0.22, 0.896, 0.06), Vector3(0.41, 0.012, 0.30), _m_paper_cream, false, false)
	InteriorVisualUtils.add_cyl(desk, Vector3(0.08, 0.872, 0.14), 0.008, 0.008, 0.18, _m_brass, false, false, 6).rotation.z = PI * 0.5
	# Marine VHF Transceiver & Brass Aneroid Barometer on workbench
	InteriorVisualUtils.add_box(desk, Vector3(0.56, 0.99, -0.14), Vector3(0.46, 0.26, 0.32), _m_iron_dark, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.56, 1.02, 0.025), Vector3(0.24, 0.08, 0.02), _m_slit_sky, false, false)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.68, 0.96, -0.18), 0.11, 0.12, 0.22, _m_brass, false, false, 12)
	# Warm brass desk lamp (emissive glow only, 0 dynamic lights!)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.72, 0.88, 0.18), 0.08, 0.09, 0.05, _m_brass, false, false, 10)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.72, 1.08, 0.18), 0.016, 0.016, 0.36, _m_brass, false, false, 8)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.72, 1.24, 0.18), 0.08, 0.15, 0.14, _m_sconce_glow, false, false, 10)
	# Wooden keeper stool tucked near workbench
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.18, 0.24, 0.66), 0.20, 0.22, 0.48, _m_wainscot_teak, true, false, 10)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.18, 0.49, 0.66), 0.23, 0.23, 0.04, _m_wood_bench, false, false, 12)

	# 2. Illuminated Framed "Bản Đồ Hệ Thống Hải Đăng Việt Nam" Chart on North-West Curved Wall!
	var map_holder := Node3D.new()
	map_holder.name = "VietnamLighthouseMapFrame"
	var map_ang: float = deg_to_rad(-138.0) # NW wall clearly visible from SpawnPoint & Workbench!
	map_holder.position = Vector3(cos(map_ang) * (R_GROUND - 0.10), 2.02, sin(map_ang) * (R_GROUND - 0.10))
	map_holder.rotation.y = atan2(-cos(map_ang), -sin(map_ang))
	props.add_child(map_holder)
	InteriorVisualUtils.add_box(map_holder, Vector3(0.0, 0.0, -0.04), Vector3(2.26, 1.24, 0.08), _m_wainscot_teak, false, false)
	InteriorVisualUtils.add_box(map_holder, Vector3(0.0, 0.0, -0.01), Vector3(2.14, 1.12, 0.04), _m_brass, false, false)
	# Overhead brass gallery map-light bar (emissive only, 0 lights!)
	InteriorVisualUtils.add_box(map_holder, Vector3(0.0, 0.68, 0.12), Vector3(1.40, 0.05, 0.08), _m_brass, false, false)
	InteriorVisualUtils.add_box(map_holder, Vector3(0.0, 0.65, 0.12), Vector3(1.30, 0.025, 0.05), _m_sconce_glow, false, false)

	_map_tex = _build_vietnam_lighthouse_map_tex()
	_map_mat = StandardMaterial3D.new()
	_map_mat.albedo_color = Color(0.96, 0.98, 1.0)
	_map_mat.albedo_texture = _map_tex
	_map_mat.emission_enabled = true
	_map_mat.emission_texture = _map_tex
	_map_mat.emission_energy_multiplier = 0.62
	_map_mat.roughness = 0.34
	_map_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(_map_mat)

	var map_qm := QuadMesh.new()
	map_qm.size = Vector2(2.04, 1.02)
	map_qm.material = _map_mat
	var map_mi := MeshInstance3D.new()
	map_mi.name = "VietnamLighthouseMapQuad"
	map_mi.mesh = map_qm
	map_mi.position = Vector3(0.0, 0.0, 0.02)
	map_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map_mi.set_meta("no_batch", true)
	map_holder.add_child(map_mi)

	# 3. East Wing Spare Fresnel Glass Prism Crate & Reserve Fuel Drums at (+3.28, 0.0, +1.55)
	var crate := Node3D.new()
	crate.name = "SpareFresnelPrismCrate"
	crate.position = Vector3(3.25, 0.0, 1.55)
	crate.rotation.y = -0.35
	props.add_child(crate)
	InteriorVisualUtils.add_box(crate, Vector3(0.0, 0.36, 0.0), Vector3(1.12, 0.72, 0.86), _m_crate_wood, true, false, "FresnelCrateBase")
	InteriorVisualUtils.add_box(crate, Vector3(0.0, 0.36, 0.44), Vector3(1.16, 0.08, 0.04), _m_iron_dark, false, false)
	InteriorVisualUtils.add_box(crate, Vector3(0.0, 0.36, -0.44), Vector3(1.16, 0.08, 0.04), _m_iron_dark, false, false)
	# Spare translucent glass Fresnel lens ring resting atop protective wood cradle!
	InteriorVisualUtils.add_cyl(crate, Vector3(0.0, 0.94, 0.0), 0.28, 0.28, 0.42, _m_glass_prism, false, false, 14)
	for pr_y: float in [0.76, 0.94, 1.12]:
		InteriorVisualUtils.add_cyl(crate, Vector3(0.0, pr_y, 0.0), 0.30, 0.30, 0.035, _m_brass, false, false, 14)
	# Twin red reserve diesel/oil jerrycans beside crate
	for jx: float in [-0.76, -1.04]:
		InteriorVisualUtils.add_box(crate, Vector3(jx, 0.24, -0.10), Vector3(0.20, 0.48, 0.34), _m_red_trim, false, false)
		InteriorVisualUtils.add_box(crate, Vector3(jx, 0.50, -0.10), Vector3(0.08, 0.06, 0.14), _m_brass, false, false)

	# 4. Quick-Climb Brass Signpost Pedestal beside NE Stair Base at (+2.55, 0.0, -2.10)
	var qc := Node3D.new()
	qc.name = "FastClimbPedestal"
	qc.position = Vector3(2.65, 0.0, -2.18)
	qc.rotation.y = -0.68
	props.add_child(qc)
	InteriorVisualUtils.add_box(qc, Vector3(0.0, 0.05, 0.0), Vector3(0.54, 0.10, 0.42), _m_iron_dark, true, false)
	InteriorVisualUtils.add_cyl(qc, Vector3(0.0, 0.62, 0.0), 0.045, 0.055, 1.12, _m_brass, false, false, 8)
	var plaque := InteriorVisualUtils.add_box(qc, Vector3(0.0, 1.22, 0.04), Vector3(0.68, 0.38, 0.06), _m_red_trim, false, false)
	plaque.rotation.x = -0.28
	var plaque_trim := InteriorVisualUtils.add_box(qc, Vector3(0.0, 1.22, 0.072), Vector3(0.60, 0.30, 0.02), _m_brass, false, false)
	plaque_trim.rotation.x = -0.28


# ==============================================================================
# SPAWN, GROUND EXIT DOOR, TOP STEEL HATCH DOOR & INTERACTABLES
# ==============================================================================

func _build_spawn_doors_and_interactables() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = SPAWN_LOCAL_POS
	_spawn_point.rotation = Vector3(0.0, SPAWN_LOCAL_YAW, 0.0) # Faces WNW toward Watch Desk, Vietnam Map & Spiral Stair Arch!
	add_child(_spawn_point)

	# 1. Ground Floor South Exit Door at (0.0, 0.0, +4.26)
	var exit_d := Node3D.new()
	exit_d.name = "GroundExitDoor"
	exit_d.position = Vector3(0.0, 0.0, R_GROUND - 0.08)
	add_child(exit_d)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.24, 0.0), Vector3(1.62, 2.48, 0.16), _m_wainscot_teak, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.18, -0.05), Vector3(1.36, 2.32, 0.08), _m_wood_bench, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.72, -0.095), Vector3(0.84, 0.72, 0.03), _m_slit_sky, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.48, 1.06, -0.11), Vector3(0.05, 0.24, 0.05), _m_brass, false, false)

	# 2. Top Landing Heavy Dark-Iron Watertight Hatch Door to 30m Outdoor Observation Balcony!
	#    Mounted cleanly on the outer shaft wall of the 120-deg Top Landing (theta = +145 deg, Y = 10.80m)
	var hatch_ang: float = deg_to_rad(145.0)
	var hca := cos(hatch_ang)
	var hsa := sin(hatch_ang)
	var hatch := Node3D.new()
	hatch.name = "TopBalconyIronHatch"
	hatch.position = Vector3(hca * (R_SHAFT - 0.05), STAIR_TOTAL_H, hsa * (R_SHAFT - 0.05))
	hatch.rotation.y = atan2(-hca, -hsa) # Local +Z faces inward onto the Top Landing!
	add_child(hatch)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.05, 0.0), Vector3(1.16, 2.10, 0.14), _m_iron_dark, false, false)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.03, 0.06), Vector3(0.96, 1.92, 0.06), _m_step_tread, false, false)
	# Rivet cross-bars, glowing sea-sky porthole & brass watertight handwheel
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 0.56, 0.095), Vector3(0.82, 0.06, 0.025), _m_iron_dark, false, false)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.48, 0.095), Vector3(0.82, 0.06, 0.025), _m_iron_dark, false, false)
	var h_rim := InteriorVisualUtils.add_cyl(hatch, Vector3(0.0, 1.62, 0.095), 0.18, 0.18, 0.04, _m_brass, false, false, 12)
	h_rim.rotation.x = PI * 0.5
	var h_glass := InteriorVisualUtils.add_cyl(hatch, Vector3(0.0, 1.62, 0.112), 0.13, 0.13, 0.02, _m_beacon_glow, false, false, 12)
	h_glass.rotation.x = PI * 0.5
	var h_wheel := InteriorVisualUtils.add_cyl(hatch, Vector3(0.28, 1.04, 0.12), 0.13, 0.13, 0.035, _m_brass, false, false, 10)
	h_wheel.rotation.x = PI * 0.5
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 2.22, 0.05), Vector3(0.98, 0.14, 0.06), _m_red_trim, false, false)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 2.22, 0.085), Vector3(0.84, 0.05, 0.02), _m_brass, false, false)

	# 3. Register All 5 Interactables (strictly Y-separated so Ground & Top Landing never conflict!)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Chân Tháp Hải Đăng", EXIT_DOOR_LOCAL_POS, 2.6)
	_register_interactable("lighthouse_fast_climb", "[E] Lên Thẳng Ban Công Đỉnh 30m", Vector3(2.35, 1.15, -2.05), 2.5)
	_register_interactable("lighthouse_logbook", "[E] Kiểm Tra Sổ Trực Đèn Biển & Trục Xoay Fresnel", Vector3(-3.00, 1.10, 0.35), 2.6)
	_register_interactable("lighthouse_vietnam_map", "[E] Xem Bản Đồ Hệ Thống Hải Đăng Việt Nam", Vector3(-2.40, 1.45, -2.50), 2.7)
	_register_interactable(
		"lighthouse_top_balcony",
		"[E] Ra Ban Công Đỉnh Hải Đăng 30m",
		Vector3(hca * 1.72, STAIR_TOTAL_H + 1.05, hsa * 1.72),
		2.8
	)

	# 4. Optional NPC Activity Slot for Lighthouse Keeper on Ground Watch Room
	_register_slot("lighthouse_keeper_desk", "type_console", Vector3(-2.92, 0.0, 0.53), PI * 0.5, 0.49)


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


# ==============================================================================
# PROCEDURAL 512x256 "BAN DO HE THONG HAI DANG VIET NAM" NAUTICAL CHART
# ==============================================================================

func _build_vietnam_lighthouse_map_tex() -> ImageTexture:
	var img := Image.create(MAP_W, MAP_H, false, Image.FORMAT_RGBA8)
	var c_sea := Color(0.04, 0.13, 0.24, 1.0)
	var c_sea_shallow := Color(0.07, 0.22, 0.36, 1.0)
	var c_grid := Color(0.11, 0.28, 0.42, 1.0)
	var c_land := Color(0.24, 0.46, 0.28, 1.0)
	var c_coast := Color(0.86, 0.78, 0.50, 1.0)
	var c_gold := Color(0.98, 0.84, 0.28, 1.0)
	var c_red := Color(0.94, 0.22, 0.16, 1.0)
	var c_cyan := Color(0.45, 0.90, 0.98, 1.0)
	var c_hdr := Color(0.08, 0.20, 0.34, 1.0)

	img.fill(c_sea)
	# Subtle maritime lat/lon chart grid
	for gx: int in range(24, MAP_W, 44):
		img.fill_rect(Rect2i(gx, 32, 1, MAP_H - 42), c_grid)
	for gy: int in range(44, MAP_H - 12, 36):
		img.fill_rect(Rect2i(10, gy, MAP_W - 20, 1), c_grid)

	# Stylized Vietnam S-curve mainland coast on left half (x ~ 60..215, y ~ 40..236)
	var coast_pts: Array[Vector2i] = [
		Vector2i(136, 42), Vector2i(158, 52), Vector2i(144, 72), Vector2i(138, 92),
		Vector2i(162, 114), Vector2i(184, 134), Vector2i(196, 158), Vector2i(192, 182),
		Vector2i(172, 204), Vector2i(144, 224), Vector2i(118, 234),
	]
	for i: int in range(coast_pts.size() - 1):
		var a := coast_pts[i]
		var b := coast_pts[i + 1]
		for s: int in range(24):
			var t := float(s) / 23.0
			var cx := int(lerpf(float(a.x), float(b.x), t))
			var cy := int(lerpf(float(a.y), float(b.y), t))
			img.fill_rect(Rect2i(maxi(12, cx - 56), cy - 3, 56, 7), c_land)
			img.fill_rect(Rect2i(cx, cy - 2, 10, 5), c_sea_shallow)
			img.fill_rect(Rect2i(cx - 1, cy - 1, 3, 3), c_coast)

	# Hoang Sa & Truong Sa maritime sovereignty shelf rings on East Sea (right half)
	_map_draw_ring(img, 308, 104, 28, c_sea_shallow)
	_map_draw_ring(img, 366, 178, 56, c_sea_shallow)
	_map_draw_ring(img, 366, 178, 58, c_grid)

	# Iconic Vietnam Lighthouses (golden beacon stars + crisp 5x7 labels)
	var beacons: Array[Array] = [
		[156,  54, "HON DAU", false],
		[198, 154, "DAI LANH", false],
		[182, 196, "KE GA", false],
		[308, 104, "HOANG SA", false],
		[342, 146, "SONG TU TAY 36M", false],
		[328, 196, "DA TAY", false],
		[404, 204, "AN BANG", false],
		[366, 178, "TRUONG SA 30M", true],
	]
	for bk: Array in beacons:
		var bx: int = int(bk[0])
		var by: int = int(bk[1])
		var lbl: String = str(bk[2])
		var is_hero: bool = bool(bk[3])
		var r_dot: int = 5 if is_hero else 3
		_map_draw_ring(img, bx, by, 14 if is_hero else 8, c_gold if is_hero else c_cyan)
		img.fill_rect(Rect2i(bx - r_dot, by - r_dot, r_dot * 2 + 1, r_dot * 2 + 1), c_red if is_hero else c_gold)
		if is_hero:
			img.fill_rect(Rect2i(bx - 2, by - 2, 5, 5), c_gold)
		var lx := bx + (10 if bx < 340 else -lbl.length() * 6 - 8)
		if is_hero:
			lx = bx + 10
		_map_draw_text(img, lbl, clampi(lx, 14, MAP_W - lbl.length() * 6 - 10), clampi(by - 4, 38, MAP_H - 18), 1, c_gold if is_hero else c_cyan)

	# Title Banner & Golden Frame Border
	img.fill_rect(Rect2i(6, 6, MAP_W - 12, 26), c_hdr)
	img.fill_rect(Rect2i(4, 4, MAP_W - 8, 2), c_gold)
	img.fill_rect(Rect2i(4, MAP_H - 6, MAP_W - 8, 2), c_gold)
	img.fill_rect(Rect2i(4, 4, 2, MAP_H - 8), c_gold)
	img.fill_rect(Rect2i(MAP_W - 6, 4, 2, MAP_H - 8), c_gold)
	img.fill_rect(Rect2i(6, 32, MAP_W - 12, 1), c_gold)
	_map_draw_text(img, "BAN DO HE THONG HAI DANG VIET NAM", 54, 12, 2, c_gold)
	_map_draw_text(img, "BIEN DONG - CHU QUYEN TO QUOC", 232, MAP_H - 19, 1, c_coast)

	return ImageTexture.create_from_image(img)


static func _map_draw_ring(img: Image, cx: int, cy: int, rad: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var steps := maxi(16, rad * 4)
	for i: int in range(steps):
		var a := (float(i) / float(steps)) * TAU
		var px := cx + int(roundf(cos(a) * float(rad)))
		var py := cy + int(roundf(sin(a) * float(rad)))
		if px >= 0 and px < w and py >= 0 and py < h:
			img.set_pixel(px, py, col)


static func _map_draw_text(img: Image, text: String, x0: int, y0: int, sc: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var cx := x0
	for i: int in range(text.length()):
		var ch := text.substr(i, 1).to_upper()
		if ch == " ":
			cx += 4 * sc
			continue
		var rows_v: Variant = FONT_5X7.get(ch, null)
		if rows_v is Array:
			var rows := rows_v as Array
			for ry: int in range(7):
				var mask: int = int(rows[ry])
				for rx: int in range(5):
					if (mask & (1 << (4 - rx))) != 0:
						var px := cx + rx * sc
						var py := y0 + ry * sc
						if px >= 0 and py >= 0 and px + sc <= w and py + sc <= h:
							img.fill_rect(Rect2i(px, py, sc, sc), col)
		cx += 6 * sc
