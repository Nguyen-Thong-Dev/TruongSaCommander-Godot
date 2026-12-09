extends Node3D
class_name DK1Platform

## V5.0 Wave 6 — Gen-3 Dual-Block Walkable Offshore Nha Gian DK1/15 at World (1555.0, 0.0, 1315.0).
## Metal iOS 60 FPS Guardrails:
## - Strictly < 22 combined Draw Calls via WorldBuilderUtils.batch_static_meshes(self, 260.0)
##   plus consolidated Matte PBR vertex-colored SurfaceTool ArrayMeshes.
## - Zero outdoor dynamic lights; max 2 short-range unshadowed OmniLight3D INSIDE Block A cabin
##   that ONLY enable when active camera/player is < 22.0m from cabin center.
## - Dual-Block Gen-3 layout:
##   * Block A (0, 0, 0): 28x28m working deck (Y=12.0), walkable 2-room naval cabin (NO teleport!),
##     22x22m helipad (Y=17.5) with smooth 2-flight South stairs, spinning X-band radar, soaring flag.
##   * Block B (0, 0, -30): 16x16m technical/hydroponic deck (Y=12.0) connected via cable-stayed
##     walkway bridge (z=-14..-22), carrying salt-shielded vegetable garden (6 beds), freshwater tanks,
##     tilted solar array, 2 live wind turbines, and yellow maritime cargo jib crane.
##   * West Sea-Level Boat Landing (-14.2, 3.2, 0.0) + low sea boarding steps (down to Y=1.6m & toe)
##     + smooth 2-flight switchback steel stairs (Y=3.2 -> 7.6 -> 12.0m).
## - 5 Living DK1 Soldiers (group "dk1_soldiers", HumanoidRigHelper, cast_shadow = OFF),
##   2 [E] stations ("interactable_stations" + "dk1_stations"), 1 Sit & Chill anchor ("sittable_anchors"),
##   and toggleable resupply cargo crates hook set_resupply_crates_visible(bool).

const DK1_WORLD_ORIGIN := Vector3(1555.0, 0.0, 1315.0)
const WORKING_DECK_Y: float = 12.0
const HELIPAD_DECK_Y: float = 17.5
const HELIPAD_WORLD_POS := Vector3(1555.0, 17.5, 1315.0)

const CABIN_CENTER_LOCAL := Vector3(-1.0, 13.5, -1.5)
const CABIN_FLOOR_Y: float = 12.05
const CABIN_CEIL_Y: float = 15.25
const CABIN_LIGHT_RANGE_SQ: float = 22.0 * 22.0
const RESUPPLY_CRATES_LOCAL := Vector3(12.2, 12.0, 1.2)
const DK1_LIVE_ACTIVE_RANGE_SQ: float = 185.0 * 185.0
const HELI_REACT_DIST_SQ: float = 140.0 * 140.0
const HELI_CLOSE_WAVE_DIST_SQ: float = 75.0 * 75.0
const PHOTO_REACT_DIST_SQ: float = 22.0 * 22.0
const PHOTO_MIN_VIEW_DOT: float = 0.30
const CONV_PLAYER_DIST_SQ: float = 26.0 * 26.0
const CONV_TURN1_END: float = 3.6
const CONV_TURN2_START: float = 3.8
const CONV_TOTAL_DUR: float = 7.2

# Pre-allocated 2-turn DK1/15 duty conversations (0 runtime string allocs, 0 emoji!)
# Indices 0..1: Captain Hung <-> Logistics Duc; 2..3: Captain Hung <-> Sentry Nam; 4..5: Sentry Nam <-> Logistics Duc
const DK1_CONV_A: PackedStringArray = [
	"Đại úy Lê Văn Hùng:\n\"Tình hình tiếp tế sàn Đông thế nào rồi đồng chí Đức?\"",
	"Đại úy Lê Văn Hùng:\n\"Kiểm tra bồn nước ngọt và tua-bin gió Khối B chưa?\"",
	"Đại úy Lê Văn Hùng:\n\"Mặt biển phía Nam ca trực này có tàu lạ áp sát không đồng chí Nam?\"",
	"Đại úy Lê Văn Hùng:\n\"Gió biển bắt đầu lên, đồng chí kiểm tra chốt cầu cập xuồng nhé.\"",
	"Trung sĩ Trần Văn Nam:\n\"Chiều nay gió mát ghê, kho hậu cần còn nhiều rau xanh không Đức?\"",
	"Trung sĩ Trần Văn Nam:\n\"Sắp tới giờ trực thăng tiếp tế ra rồi, anh em chuẩn bị đón thư đất liền nhé!\"",
]
const DK1_CONV_B: PackedStringArray = [
	"Trung sĩ Hoàng Minh Đức:\n\"Báo cáo Đại úy, lưới đệm và cẩu hàng đã sẵn sàng đón VN-8618 ạ!\"",
	"Trung sĩ Hoàng Minh Đức:\n\"Rõ! Bồn nước đầy 95%, hai tua-bin gió quay ổn định thưa Đại úy!\"",
	"Trung sĩ Trần Văn Nam:\n\"Báo cáo Đại úy, chỉ có 2 tàu cá ngư dân ta hoạt động bình thường ạ!\"",
	"Trung sĩ Trần Văn Nam:\n\"Rõ thưa Đại úy! Sàn cập xuồng và phao cứu sinh đều chắc chắn!\"",
	"Trung sĩ Hoàng Minh Đức:\n\"Vườn Khối B mới hái cải xanh tươi, tối nay bếp có canh ngon đấy Nam!\"",
	"Trung sĩ Hoàng Minh Đức:\n\"Nhất trí! Mình vừa kiểm kê xong bãi đáp Đông, chờ lệnh là triển khai ngay!\"",
]
const DK1_CONV_INTERVALS: PackedFloat32Array = [17.5, 21.0, 16.5, 23.5, 19.0, 22.0]

var occluder_boxes: Array[AABB] = []

var _flag_cloth: Node3D = null
var _dk1_radar: Node3D = null
var _radar_ppi_sweep: Node3D = null
var _wind_turbine_hubs: Array[Node3D] = []
var _cabin_lights: Array[OmniLight3D] = []
var _resupply_crates_node: Node3D = null
var _resupply_crates_col: CollisionShape3D = null
var _dk1_soldiers: Array[Node3D] = []
var _strobe_mat: StandardMaterial3D = null
var _green_emissive_mat: StandardMaterial3D = null
var _game_state: Node = null
var _player_cache: Node3D = null
var _vn8618_cache: Node3D = null
var _ec225_cache: Node3D = null
var _world_ref_poll_t: float = 0.0
var _heli_active: bool = false
var _heli_close: bool = false
var _heli_pos: Vector3 = Vector3.ZERO
var _storm_bracing: bool = false
var _photo_mode_active: bool = false
var _photo_cam_pos: Vector3 = Vector3.ZERO
var _photo_cam_fwd: Vector3 = Vector3(0.0, 0.0, -1.0)
var _conv_cooldown: float = 9.0
var _conv_active: bool = false
var _conv_elapsed: float = 0.0
var _conv_turn_applied: int = 0
var _conv_line_idx: int = 0
var _conv_active_pair_line: int = 0
var _conv_speaker_a: DK1LivingSoldier = null
var _conv_speaker_b: DK1LivingSoldier = null
var _anim_t: float = 0.0


# ==============================================================================
# INNER CLASS 1: DK1 [E] INTERACTABLE STATION ("interactable_stations" + "dk1_stations")
# ==============================================================================
class DK1InteractStation extends Node3D:
	var station_id: String = ""
	var prompt_text: String = ""
	var interact_radius: float = 3.2
	var _guestbook_signed: bool = false

	func _ready() -> void:
		add_to_group("interactable_stations")
		add_to_group("dk1_stations")

	func get_interact_prompt() -> String:
		return prompt_text

	func get_interact_world_pos() -> Vector3:
		if station_id == "dk1_sea_climb":
			return global_position
		return global_position + Vector3(0.0, 1.0, 0.0)

	func get_interact_radius() -> float:
		return interact_radius

	func trigger_interact() -> String:
		if station_id == "dk1_sea_climb":
			return _climb_onto_dk1_boat_landing()
		if station_id == "dk1_commander_brief":
			return _build_live_situation_brief()
		if station_id == "dk1_guestbook":
			return _sign_dk1_guestbook()
		return "[NHÀ GIÀN DK1/15] Trạm công tác đang hoạt động ổn định."

	func _climb_onto_dk1_boat_landing() -> String:
		var tree := get_tree()
		if tree != null:
			var player := tree.get_first_node_in_group("player") as Node3D
			if player != null and is_instance_valid(player):
				var landing_world := DK1_WORLD_ORIGIN + Vector3(-14.6, 3.25, 3.6)
				if player.has_method("teleport_to"):
					player.call("teleport_to", landing_world, PI)
				else:
					player.global_position = landing_world
					player.rotation.y = PI
		return "[NHÀ GIÀN DK1/15] Thủ Trưởng đã bám thang leo lên sàn bến cập xuồng Tây DK1/15 an toàn!"

	func _build_live_situation_brief() -> String:
		var gs := get_node_or_null("/root/GameState")
		var icm := get_node_or_null("/root/IslandCommandManager")
		var t_str := str(gs.call("get_time_string")) if (gs != null and gs.has_method("get_time_string")) else "08:00"
		var w_str := str(gs.get("weather")) if gs != null else "calm"
		var wind_bf: int = clampi(GameState.wind_beaufort_level, 0, 12) if GameState != null else 4
		var wind_kmh: int = maxi(0, roundi(GameState.wind_speed_kmh)) if GameState != null else 24
		var wind_compass: String = GameState.get_wind_compass_label(GameState.wind_from_deg) if GameState != null else "ĐB"
		var wave_v: float = GameState.get_display_wave_height_m() if GameState != null else 1.3
		var weather_vi := "Biển êm, tầm nhìn quang"
		if w_str == "storm" or wind_bf >= 9:
			weather_vi = "Bão biển, gió giật dữ dội" if w_str == "storm" else "Gió bão mạnh, biển động dữ dội"
		elif w_str == "rain":
			weather_vi = "Mưa biển rải rác"
		elif wind_bf >= 7:
			weather_vi = "Biển động, gió lớn"
		var heli_status := "Đậu Sân Đỗ Tiếp Tế Trường Sa"
		var delivered := 0
		if icm != null and icm.has_method("get_fleet_snapshot"):
			var snap_v: Variant = icm.call("get_fleet_snapshot")
			if snap_v is Dictionary:
				var snap := snap_v as Dictionary
				heli_status = str(snap.get("dk1_heli_status", heli_status))
				delivered = int(snap.get("dk1_heli_supplies_delivered", 0))
		return "[DK1/15 · %s] Đại úy Lê Văn Hùng báo cáo: %s, gió %s %d km/h (cấp %d), sóng cao %.1f m. 5 cán bộ chiến sĩ SSCĐ 100%%, vườn rau thủy canh xanh tốt. Trực thăng tiếp tế VN-8618: %s (đã giao %d chuyến)." % [
			t_str, weather_vi, wind_compass, wind_kmh, wind_bf, wave_v, heli_status, delivered
		]

	func _sign_dk1_guestbook() -> String:
		var gs := get_node_or_null("/root/GameState")
		var ile := get_node_or_null("/root/IslandLifeEvents")
		var icm := get_node_or_null("/root/IslandCommandManager")
		if ile != null and ile.has_method("unlock_diary"):
			ile.call("unlock_diary", "d17")
		# Suppress duplicate civic-task completion toast on the same frame as returning the guestbook toast
		var completed_visit := false
		if icm != null and icm.has_method("complete_civic_task"):
			var tree := get_tree()
			var mw: Node = tree.current_scene if tree != null else null
			if mw == null or not ("_suppress_life_event_toast_in_interact" in mw):
				var p: Node = get_parent()
				while p != null:
					if "_suppress_life_event_toast_in_interact" in p:
						mw = p
						break
					p = p.get_parent()
			var had_suppress := false
			var prev_suppress := false
			if mw != null and "_suppress_life_event_toast_in_interact" in mw:
				had_suppress = true
				prev_suppress = bool(mw.get("_suppress_life_event_toast_in_interact"))
				mw.set("_suppress_life_event_toast_in_interact", true)
			completed_visit = bool(icm.call("complete_civic_task", "visit_dk1"))
			if had_suppress:
				mw.set("_suppress_life_event_toast_in_interact", prev_suppress)
		if not _guestbook_signed:
			_guestbook_signed = true
			if gs != null:
				if gs.has_method("add_prestige"):
					gs.call("add_prestige", 6.0)
				if gs.has_method("add_morale"):
					gs.call("add_morale", 6.0)
			if completed_visit:
				return "[SỔ THĂM DK1/15] Thủ Trưởng đã ký lưu bút động viên 5 cán bộ chiến sĩ Nhà Giàn DK1/15: 'Còn người, còn Nhà Giàn!' · Hoàn thành công tác thăm DK1/15 (+11 Uy tín · +11 Quân Dân)"
			return "[SỔ THĂM DK1/15] Thủ Trưởng đã ký lưu bút động viên 5 cán bộ chiến sĩ Nhà Giàn DK1/15: 'Còn người, còn Nhà Giàn!' (+6 Uy tín · +6 Quân Dân)"
		return "[SỔ THĂM DK1/15] Lưu bút của Thủ Trưởng được lưu trang trọng tại Phòng Trực Ban Nhà Giàn DK1/15."


# ==============================================================================
# INNER CLASS 2: LIVING DK1 SOLDIER (Group "dk1_soldiers", NO NavMesh needed!)
# ==============================================================================
class DK1LivingSoldier extends Node3D:
	var display_name: String = ""
	var role_title: String = ""
	var soldier_id: String = ""
	var is_military: bool = true
	var _encouraged_day: int = -1
	var _rig: Dictionary = {}
	var _bubble: Label3D = null
	var _bubble_timer: float = 0.0
	var _anim_phase: float = 0.0
	var _base_activity: String = "idle"
	var _base_prop: String = "none"
	var _base_yaw: float = 0.0
	var _seat_height: float = 0.46
	var _is_seated: bool = false
	var _exposed_deck: bool = true
	var _auto_salute_radius: float = 0.0
	var _patrol_points: PackedVector3Array = PackedVector3Array()
	var _patrol_idx: int = 0
	var _patrol_pause: float = 0.0
	var _patrol_speed: float = 1.15
	var _reaction_timer: float = 0.0
	var _reaction_yaw: float = 0.0
	var _dialogue_lines: PackedStringArray = PackedStringArray()
	var _dialogue_cursor: int = 0
	var _player_ref: Node3D = null
	var _player_poll_t: float = 0.0
	var _anim_accum: float = 0.0
	var _look_yaw_cur: float = 0.0
	var _look_pitch_cur: float = 0.0
	var _ctx_heli_active: bool = false
	var _ctx_heli_close: bool = false
	var _ctx_heli_pos: Vector3 = Vector3.ZERO
	var _ctx_storm_bracing: bool = false
	var _ctx_photo_active: bool = false
	var _ctx_photo_cam_pos: Vector3 = Vector3.ZERO
	var _ctx_photo_cam_fwd: Vector3 = Vector3(0.0, 0.0, -1.0)
	var _conv_role: int = 0
	var _conv_partner_pos: Vector3 = Vector3.ZERO
	var _ambient_bubble_active: bool = false

	func setup(cfg: Dictionary) -> void:
		soldier_id = str(cfg.get("id", "dk1_s"))
		display_name = str(cfg.get("name", "Chiến sĩ DK1/15"))
		role_title = str(cfg.get("role", "Chiến sĩ Nhà Giàn"))
		name = "DK1Soldier_" + soldier_id
		position = cfg.get("local_pos", Vector3.ZERO) as Vector3
		_base_yaw = float(cfg.get("yaw", 0.0))
		rotation.y = _base_yaw
		_base_activity = str(cfg.get("activity", "idle"))
		_base_prop = str(cfg.get("prop", "none"))
		_seat_height = float(cfg.get("seat_height", 0.46))
		_is_seated = HumanoidRigHelper.is_seated_activity(_base_activity)
		_exposed_deck = bool(cfg.get("exposed_deck", not _is_seated))
		_auto_salute_radius = float(cfg.get("auto_salute_radius", 0.0))
		var pts_v: Variant = cfg.get("patrol_points", PackedVector3Array())
		if pts_v is PackedVector3Array:
			_patrol_points = pts_v as PackedVector3Array
		_patrol_pause = 2.0 + float(absi(soldier_id.hash()) % 5)
		var lines_v: Variant = cfg.get("lines", PackedStringArray())
		if lines_v is PackedStringArray:
			_dialogue_lines = lines_v as PackedStringArray

		add_to_group("dk1_soldiers")
		set_meta("no_batch", true)

		_rig = HumanoidRigHelper.build_character_rig(self, false, "male_adult")
		if not _rig.is_empty():
			_rig["is_military"] = true
			HumanoidRigHelper.apply_appearance(_rig, cfg.get("palette", {}) as Dictionary)
			HumanoidRigHelper.set_prop(_rig, _base_prop)
			_apply_vis_range(_rig.get("root") as Node, 165.0)
			HumanoidRigHelper.apply_pose(_rig, _base_activity, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, _seat_height)

		_bubble = Label3D.new()
		_bubble.name = "SpeechBubble"
		_bubble.position = Vector3(0.0, 2.08, 0.0)
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.font_size = 20
		_bubble.pixel_size = 0.0026
		_bubble.outline_size = 6
		_bubble.modulate = Color(0.98, 0.99, 1.0, 1.0)
		_bubble.outline_modulate = Color(0.03, 0.09, 0.16, 0.96)
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble.width = 400.0
		_bubble.visible = false
		_bubble.visibility_range_end = 34.0
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bubble)

	func _exit_tree() -> void:
		if _bubble != null and is_instance_valid(_bubble):
			_bubble.visible = false
		_rig.clear()
		_bubble = null
		_player_ref = null
		_ambient_bubble_active = false
		_conv_role = 0

	func set_ambient_speech(line_text: String) -> void:
		if _reaction_timer > 0.0 or _bubble_timer > 0.0:
			return
		if _bubble != null and is_instance_valid(_bubble):
			_bubble.text = line_text
			_bubble.visible = true
			_ambient_bubble_active = true

	func clear_ambient_speech() -> void:
		if _ambient_bubble_active:
			_ambient_bubble_active = false
			if _bubble_timer <= 0.0 and _bubble != null and is_instance_valid(_bubble):
				_bubble.visible = false

	func _apply_vis_range(node: Node, max_dist: float) -> void:
		if node == null:
			return
		var stack: Array[Node] = [node]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is GeometryInstance3D:
				var gi := cur as GeometryInstance3D
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if gi.visibility_range_end <= 0.0 or gi.visibility_range_end > max_dist:
					gi.visibility_range_end = max_dist
					gi.visibility_range_end_margin = 18.0
				gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			for ch in cur.get_children():
				stack.push_back(ch)

	func _get_player_node(dt: float) -> Node3D:
		if _player_ref != null and is_instance_valid(_player_ref):
			return _player_ref
		_player_poll_t -= dt
		if _player_poll_t > 0.0:
			return null
		_player_poll_t = 1.0
		var tree := get_tree()
		if tree != null:
			var p := tree.get_first_node_in_group("player")
			if p is Node3D:
				_player_ref = p as Node3D
		return _player_ref

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or _rig.is_empty():
			return
		var dt := minf(delta, 0.05)

		var cam := get_viewport().get_camera_3d()
		var dist_sq := 999999.0
		if cam != null:
			dist_sq = cam.global_position.distance_squared_to(global_position)
		if dist_sq > 175.0 * 175.0:
			if _ambient_bubble_active:
				clear_ambient_speech()
			return
		if dist_sq > 65.0 * 65.0:
			_anim_accum += dt
			if _anim_accum < 0.08:
				return
			dt = _anim_accum
			_anim_accum = 0.0

		if _bubble_timer > 0.0:
			_bubble_timer -= dt
			if _bubble_timer <= 0.0 and _bubble != null and not _ambient_bubble_active:
				_bubble.visible = false
		elif _ambient_bubble_active and dist_sq > 34.0 * 34.0:
			clear_ambient_speech()

		if _reaction_timer > 0.0:
			_reaction_timer = maxf(0.0, _reaction_timer - dt)

		var my_pos := global_position
		var eye_y := my_pos.y + (1.18 if _is_seated else 1.56)
		var player := _get_player_node(dt)
		var auto_salute := false
		var target_look_yaw := 0.0
		var target_look_pitch := 0.0
		var player_dist_sq := 999999.0
		var to_p := Vector3.ZERO
		if player != null and is_instance_valid(player):
			to_p = player.global_position - my_pos
			player_dist_sq = to_p.length_squared()
			if _auto_salute_radius > 0.1 and not _is_seated and player_dist_sq <= _auto_salute_radius * _auto_salute_radius:
				auto_salute = true
				_reaction_yaw = atan2(-to_p.x, -to_p.z)

		# Check Photo Mode framing (< 22m & in front of active camera lens)
		var in_photo_pose := false
		if _ctx_photo_active and _reaction_timer <= 0.0:
			var to_me := Vector3(my_pos.x, eye_y, my_pos.z) - _ctx_photo_cam_pos
			var cam_d2 := to_me.length_squared()
			if cam_d2 <= PHOTO_REACT_DIST_SQ and cam_d2 > 0.09:
				var inv_d := 1.0 / sqrt(cam_d2)
				var vdot := (to_me.x * _ctx_photo_cam_fwd.x + to_me.y * _ctx_photo_cam_fwd.y + to_me.z * _ctx_photo_cam_fwd.z) * inv_d
				if vdot > PHOTO_MIN_VIEW_DOT:
					in_photo_pose = true

		var target_anim := _base_activity
		var move_ratio := 1.0

		if _reaction_timer > 0.0:
			# Priority 1: Direct [E] Commander interaction (100% preserved!)
			if _is_seated:
				target_anim = "sit_talk"
			else:
				target_anim = "salute"
				rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(dt * 6.5, 0.0, 1.0))
			if player != null and is_instance_valid(player):
				var dx_r := to_p.x
				var dz_r := to_p.z
				var horiz_r := sqrt(dx_r * dx_r + dz_r * dz_r)
				if horiz_r > 0.25:
					var rel_r := wrapf(atan2(-dx_r, -dz_r) - rotation.y, -PI, PI)
					target_look_yaw = clampf(rel_r, -0.78, 0.78)
					target_look_pitch = clampf(atan2((player.global_position.y + 1.56) - eye_y, horiz_r), -0.26, 0.26)
			_anim_phase += dt * 1.8
		elif in_photo_pose:
			# Priority 2: Photo Mode regulation salute / gaze straight into camera lens
			if _ambient_bubble_active:
				clear_ambient_speech()
			var dx_c := _ctx_photo_cam_pos.x - my_pos.x
			var dy_c := _ctx_photo_cam_pos.y - eye_y
			var dz_c := _ctx_photo_cam_pos.z - my_pos.z
			var horiz_c := sqrt(dx_c * dx_c + dz_c * dz_c)
			var yaw_c := atan2(-dx_c, -dz_c)
			if _is_seated:
				target_anim = "sit_talk"
				var rel_sc := wrapf(yaw_c - rotation.y, -PI, PI)
				if absf(rel_sc) <= 1.50:
					target_look_yaw = clampf(rel_sc, -0.84, 0.84)
					target_look_pitch = clampf(atan2(dy_c, maxf(horiz_c, 0.30)), -0.28, 0.42)
			else:
				target_anim = "photo_pose"
				rotation.y = lerp_angle(rotation.y, yaw_c, clampf(dt * 7.5, 0.0, 1.0))
				var rel_c := wrapf(yaw_c - rotation.y, -PI, PI)
				target_look_yaw = clampf(rel_c, -0.82, 0.82)
				target_look_pitch = clampf(atan2(dy_c, maxf(horiz_c, 0.30)), -0.30, 0.45)
			_anim_phase += dt * 1.5
		elif _ctx_heli_active and (_exposed_deck or _is_seated):
			# Priority 3: Helicopter approach (VN-8618 or EC-225 within < 140m & airborne/landing)
			var dx_h := _ctx_heli_pos.x - my_pos.x
			var dy_h := _ctx_heli_pos.y - eye_y
			var dz_h := _ctx_heli_pos.z - my_pos.z
			var horiz_h := sqrt(dx_h * dx_h + dz_h * dz_h)
			var yaw_h := atan2(-dx_h, -dz_h)
			if _is_seated:
				target_anim = _base_activity
				var rel_sh := wrapf(yaw_h - rotation.y, -PI, PI)
				if absf(rel_sh) <= 1.45:
					target_look_yaw = clampf(rel_sh, -0.78, 0.78)
					target_look_pitch = clampf(atan2(dy_h, maxf(horiz_h, 0.50)), -0.18, 0.42)
				_anim_phase += dt * 2.4
			else:
				rotation.y = lerp_angle(rotation.y, yaw_h, clampf(dt * 5.2, 0.0, 1.0))
				var rel_h := wrapf(yaw_h - rotation.y, -PI, PI)
				target_look_yaw = clampf(rel_h, -0.84, 0.84)
				target_look_pitch = clampf(atan2(dy_h, maxf(horiz_h, 0.40)), -0.20, 0.60)
				var is_welcomer := (soldier_id == "le_van_hung" or soldier_id == "hoang_minh_duc")
				if _ctx_heli_close and is_welcomer:
					target_anim = "wave"
					_anim_phase += dt * 1.5
				else:
					target_anim = "watch_sky"
					_anim_phase += dt * 1.4
		elif _ctx_storm_bracing and _exposed_deck and not _is_seated:
			# Priority 4: Storm wind bracing on exposed DK1/15 deck
			target_anim = "shelter_huddle"
			rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(dt * 3.0, 0.0, 1.0))
			_anim_phase += dt * 1.7
		elif auto_salute:
			# Priority 5: Auto-salute for DK1 Commander on approach
			if _ambient_bubble_active:
				clear_ambient_speech()
			target_anim = "salute"
			rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(dt * 6.0, 0.0, 1.0))
			if player != null and is_instance_valid(player):
				var horiz_a := sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
				if horiz_a > 0.30:
					var rel_a := wrapf(atan2(-to_p.x, -to_p.z) - rotation.y, -PI, PI)
					target_look_yaw = clampf(rel_a, -0.78, 0.78)
					target_look_pitch = clampf(atan2((player.global_position.y + 1.56) - eye_y, horiz_a), -0.24, 0.24)
			_anim_phase += dt * 1.8
		elif _conv_role != 0 and not _is_seated:
			# Priority 6: Short 2-Turn Duty Conversation between 2 deck soldiers
			var dx_p := _conv_partner_pos.x - my_pos.x
			var dy_p := (_conv_partner_pos.y + 1.56) - eye_y
			var dz_p := _conv_partner_pos.z - my_pos.z
			var horiz_p := sqrt(dx_p * dx_p + dz_p * dz_p)
			if horiz_p > 0.25:
				var yaw_p := atan2(-dx_p, -dz_p)
				rotation.y = lerp_angle(rotation.y, yaw_p, clampf(dt * 5.8, 0.0, 1.0))
				var rel_p := wrapf(yaw_p - rotation.y, -PI, PI)
				target_look_yaw = clampf(rel_p, -0.75, 0.75)
				target_look_pitch = clampf(atan2(dy_p, horiz_p), -0.20, 0.20)
			if _conv_role == 1:
				target_anim = "talk_pair"
				_anim_phase += dt * 1.8
			else:
				target_anim = "listen_nod"
				_anim_phase += dt * 1.4
		else:
			# Default Patrol / Idle / Radar / Garden + natural < 6m player gaze
			if player != null and is_instance_valid(player) and player_dist_sq <= 36.0:
				var horiz_g := sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
				if horiz_g > 0.35:
					var rel_g := wrapf(atan2(-to_p.x, -to_p.z) - rotation.y, -PI, PI)
					if absf(rel_g) <= 1.25:
						target_look_yaw = clampf(rel_g, -0.78, 0.78)
						target_look_pitch = clampf(atan2((player.global_position.y + 1.56) - eye_y, horiz_g), -0.24, 0.24)

			if not _is_seated and _patrol_points.size() >= 2:
				if _patrol_pause > 0.0:
					_patrol_pause -= dt
					rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(dt * 3.5, 0.0, 1.0))
					_anim_phase += dt * (2.2 if _base_activity == "water_garden" else 1.6)
				else:
					var goal_local: Vector3 = _patrol_points[_patrol_idx]
					var diff := goal_local - position
					diff.y = 0.0
					var dist := diff.length()
					if dist <= 0.18:
						_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
						_patrol_pause = 6.5 if _base_activity == "water_garden" else 5.0
						_anim_phase += dt * 1.6
					else:
						var step := minf(_patrol_speed * dt, dist)
						var dir := diff / dist
						position += dir * step
						var move_yaw := atan2(-dir.x, -dir.z)
						rotation.y = lerp_angle(rotation.y, move_yaw, clampf(dt * 6.5, 0.0, 1.0))
						target_anim = "walk"
						move_ratio = 0.65
						_anim_phase += (_patrol_speed / 0.68) * PI * dt
			else:
				rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(dt * 3.5, 0.0, 1.0))
				var spd := 2.6 if _base_activity == "type_radar" else (2.2 if _base_activity == "water_garden" else 1.6)
				_anim_phase += dt * spd

		var gaze_alpha := clampf(dt * 7.5, 0.0, 1.0)
		_look_yaw_cur = lerpf(_look_yaw_cur, target_look_yaw, gaze_alpha)
		_look_pitch_cur = lerpf(_look_pitch_cur, target_look_pitch, gaze_alpha)

		HumanoidRigHelper.apply_pose(
			_rig,
			target_anim,
			_anim_phase,
			move_ratio,
			clampf(dt * 10.0, 0.0, 1.0),
			0.0,
			_look_yaw_cur,
			_look_pitch_cur,
			0.0,
			_seat_height,
			dt
		)
		if _base_prop != "rifle":
			var prop_h := _rig.get("prop_holder") as Node3D
			if prop_h != null:
				var hide_prop := (
					target_anim == "salute"
					or target_anim == "photo_pose"
					or target_anim == "watch_sky"
					or target_anim == "wave"
					or target_anim == "shelter_huddle"
					or target_anim == "stretch_relax"
				)
				var want_vis := not hide_prop
				if prop_h.visible != want_vis:
					prop_h.visible = want_vis

	func get_interact_world_pos() -> Vector3:
		return global_position + Vector3(0.0, 1.0, 0.0)

	func get_interact_radius() -> float:
		return 3.6

	func get_interact_prompt() -> String:
		var dk1_done := false
		if IslandLifeEvents != null and IslandLifeEvents.gift_parcels.has("dk1_platform"):
			dk1_done = bool(IslandLifeEvents.gift_parcels["dk1_platform"].get("delivered", false))
		if not dk1_done and GameState != null and int(GameState.inventory.get("mainland_gifts", 0)) > 0:
			return "[E] Thăm & Tặng Quà: %s" % display_name
		return "[E] Trò chuyện: %s (%s)" % [display_name, role_title]

	func interact_with_commander(player_pos: Vector3) -> String:
		_ambient_bubble_active = false
		_conv_role = 0
		var dir := player_pos - global_position
		if not _is_seated:
			_reaction_yaw = atan2(-dir.x, -dir.z)
			rotation.y = _reaction_yaw
		_reaction_timer = 4.5
		# Suppress duplicate civic-task completion toast on the same frame as opening NPC dialogue
		var tree := get_tree()
		var mw: Node = tree.current_scene if tree != null else null
		if mw == null or not ("_suppress_life_event_toast_in_interact" in mw):
			var p: Node = get_parent()
			while p != null:
				if "_suppress_life_event_toast_in_interact" in p:
					mw = p
					break
				p = p.get_parent()
		var had_suppress := false
		var prev_suppress := false
		if mw != null and "_suppress_life_event_toast_in_interact" in mw:
			had_suppress = true
			prev_suppress = bool(mw.get("_suppress_life_event_toast_in_interact"))
			mw.set("_suppress_life_event_toast_in_interact", true)
		var hud := mw.get_node_or_null("ExplorationHUD") if mw != null else null
		if hud != null and hud.has_method("suppress_toasts_this_frame"):
			hud.call("suppress_toasts_this_frame")
		if IslandCommandManager != null:
			IslandCommandManager.complete_civic_task("visit_dk1")
		if had_suppress:
			mw.set("_suppress_life_event_toast_in_interact", prev_suppress)
		var dk1_done := false
		if IslandLifeEvents != null and IslandLifeEvents.gift_parcels.has("dk1_platform"):
			dk1_done = bool(IslandLifeEvents.gift_parcels["dk1_platform"].get("delivered", false))
		var line := ""
		if not dk1_done and GameState != null and int(GameState.inventory.get("mainland_gifts", 0)) > 0:
			line = "Cảm ơn Thủ Trưởng vượt sóng mang quà đất liền ra tận Nhà Giàn DK1/15! Còn người, còn Nhà Giàn — 5 anh em chúng tôi luôn vững tay súng!"
		elif soldier_id == "le_van_hung":
			line = _build_commander_greeting()
		elif not _dialogue_lines.is_empty():
			line = _dialogue_lines[_dialogue_cursor % _dialogue_lines.size()]
			_dialogue_cursor += 1
		else:
			line = "Báo cáo Thủ Trưởng! Nhà Giàn DK1/15 duy trì trực SSCĐ 24/7, mọi vị trí đều an toàn tuyệt đối!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [display_name, line]
			_bubble.visible = true
			_bubble_timer = 5.5
		return line

	func _build_commander_greeting() -> String:
		var w_vi := "biển êm"
		var wind_bf := 4
		var wind_kmh := 24
		var wind_compass := "ĐB"
		var wave_m := 1.3
		if GameState != null:
			wind_bf = clampi(GameState.wind_beaufort_level, 0, 12)
			wind_kmh = maxi(0, roundi(GameState.wind_speed_kmh))
			wind_compass = GameState.get_wind_compass_label(GameState.wind_from_deg)
			wave_m = GameState.get_display_wave_height_m()
			if GameState.weather == "storm" or wind_bf >= 9:
				w_vi = "có bão biển" if GameState.weather == "storm" else "biển động dữ dội"
			elif GameState.weather == "rain":
				w_vi = "có mưa rào biển"
			elif wind_bf >= 7:
				w_vi = "biển động"
		var heli_txt := "sẵn sàng lịch bay 09:30 & 15:30"
		if IslandCommandManager != null:
			var snap := IslandCommandManager.get_fleet_snapshot()
			heli_txt = str(snap.get("dk1_heli_status", heli_txt))
		return "Báo cáo Thủ Trưởng! DK1/15 hiện %s (gió %s %d km/h · cấp %d, sóng %.1f m), 5 cán bộ chiến sĩ trực SSCĐ 100%%. Trực thăng tiếp tế VN-8618: %s. Mời Thủ Trưởng vào Phòng Trực Ban và qua cầu treo thăm vườn rau thủy canh!" % [w_vi, wind_compass, wind_kmh, wind_bf, wave_m, heli_txt]

	func get_dialogue_data(player_pos: Vector3) -> Dictionary:
		var line := interact_with_commander(player_pos)
		var cur_day := GameState.day_count if GameState != null else 1
		return {
			"npc": self,
			"name": display_name,
			"role": role_title,
			"speech": line,
			"is_military": true,
			"can_boost": (_encouraged_day != cur_day),
		}

	func respond_encourage() -> Dictionary:
		_reaction_timer = 4.0
		var awarded := false
		var cur_day := GameState.day_count if GameState != null else 1
		if _encouraged_day != cur_day:
			_encouraged_day = cur_day
			if GameState != null:
				GameState.add_prestige(1.0)
				GameState.add_morale(2.0)
			awarded = true
		var reply := "Rõ! Xin cảm ơn Thủ Trưởng vượt sóng gió ra thăm động viên! Tập thể Nhà Giàn DK1/15 quyết tâm giữ vững chủ quyền thềm lục địa phía Nam!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [display_name, reply]
			_bubble.visible = true
			_bubble_timer = 4.8
		return {
			"reply": reply,
			"awarded": awarded,
			"toast": "[NHÀ GIÀN DK1] +1 Uy tín · +2 Tinh thần — %s nghiêm chào cảm ơn Thủ Trưởng!" % display_name if awarded else "[NHÀ GIÀN DK1] %s nghiêm chào Thủ Trưởng!" % display_name,
		}

	func respond_area_report() -> String:
		var rep := "Báo cáo Thủ Trưởng: Nhà Giàn DK1/15 thế hệ 3 gồm Khối A trực chỉ huy và Khối B vườn rau thủy canh, điện gió, pin mặt trời vận hành 100%, sân đỗ trực thăng và cầu cập xuồng đều thông suốt!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [display_name, rep]
			_bubble.visible = true
			_bubble_timer = 5.4
		return rep


# ==============================================================================
# LIFECYCLE
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")

	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.albedo_color = Color(1.0, 0.16, 0.12)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.16, 0.10)
	_strobe_mat.emission_energy_multiplier = 2.6

	_green_emissive_mat = StandardMaterial3D.new()
	_green_emissive_mat.albedo_color = Color(0.14, 0.92, 0.42)
	_green_emissive_mat.emission_enabled = true
	_green_emissive_mat.emission = Color(0.16, 1.0, 0.46)
	_green_emissive_mat.emission_energy_multiplier = 2.6

	# Shared SurfaceTool accumulators for ultra-lean Metal iOS Draw Call budget (< 22 DC total!)
	var st_arch := SurfaceTool.new()
	st_arch.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_interior := SurfaceTool.new()
	st_interior.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_glass := SurfaceTool.new()
	st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_green := SurfaceTool.new()
	st_green.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_red := SurfaceTool.new()
	st_red.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_steel_jacket_substructures(st_arch)
	_build_decks_bridge_and_boat_stairs(st_arch)
	_build_walkable_two_room_cabin(st_arch, st_interior, st_glass, st_green)
	_build_block_b_tech_and_garden(st_arch, st_glass)
	_build_helipad_and_south_stairs(st_arch, st_green, st_red)
	_build_animated_pivots()
	_build_resupply_cargo_crates()
	_commit_consolidated_meshes(st_arch, st_interior, st_glass, st_green, st_red)

	# Batch major textured structural meshes (concrete_dark, runway_asphalt, navy_steel) -> 3 DC!
	WorldBuilderUtils.batch_static_meshes(self, 260.0)

	# Build 5 living soldiers, 2 [E] stations, and 1 Sit & Chill anchor after batching
	_build_dk1_soldiers()
	_build_dk1_interactables_and_seat()
	_register_occluders()


func _exit_tree() -> void:
	_stop_duty_conversation()
	for lgt in _cabin_lights:
		if lgt != null and is_instance_valid(lgt):
			lgt.visible = false
	_cabin_lights.clear()
	_wind_turbine_hubs.clear()
	_dk1_soldiers.clear()
	_flag_cloth = null
	_dk1_radar = null
	_radar_ppi_sweep = null
	_resupply_crates_node = null
	_resupply_crates_col = null
	_strobe_mat = null
	_green_emissive_mat = null
	_game_state = null
	_player_cache = null
	_vn8618_cache = null
	_ec225_cache = null
	_conv_speaker_a = null
	_conv_speaker_b = null


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_squared_to(global_position) > 1800.0 * 1800.0:
		for lgt in _cabin_lights:
			if lgt != null and lgt.visible:
				lgt.visible = false
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt
	var cur_wind: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var wd_v: Variant = _game_state.get("wind_dir_xz") if _game_state != null else Vector2(-0.70710678, 0.70710678)
	var wd: Vector2 = wd_v if (wd_v is Vector2 and (wd_v as Vector2).is_finite() and (wd_v as Vector2).length_squared() > 1e-6) else Vector2(-0.70710678, 0.70710678)
	wd = wd.normalized()
	var clamped_ws := clampf(cur_wind, 0.0, 3.0)
	if absf(clamped_ws - WorldBuilderUtils._flag_wind_strength) > 0.002 or wd.distance_squared_to(WorldBuilderUtils._flag_wind_dir) > 1e-5:
		WorldBuilderUtils.update_flag_wind(cur_wind, wd)

	if _flag_cloth != null:
		_flag_cloth.rotation.y = atan2(-wd.y, wd.x) + sin(_anim_t * (2.5 + cur_wind)) * 0.08

	if _dk1_radar != null:
		_dk1_radar.rotation.y = wrapf(_dk1_radar.rotation.y + dt * 1.55, -PI, PI)

	if _radar_ppi_sweep != null:
		_radar_ppi_sweep.rotation.x = wrapf(_radar_ppi_sweep.rotation.x + dt * 2.1, -PI, PI)

	# Live Block B Wind Turbines spinning proportional to GameState.wind_strength
	var turb_spin := (1.4 + cur_wind * 4.8) * dt
	for i in range(_wind_turbine_hubs.size()):
		var hub := _wind_turbine_hubs[i]
		if hub != null:
			hub.rotation.z = wrapf(hub.rotation.z - turb_spin * (1.0 + float(i) * 0.08), -PI, PI)

	if _strobe_mat != null:
		var flash := 1.0 if fposmod(_anim_t, 1.4) < 0.22 else 0.0
		var night_boost := lerpf(0.65, 1.6, cur_night)
		_strobe_mat.emission_energy_multiplier = (0.45 + flash * 5.2) * night_boost

	# Proximity-gated indoor cabin OmniLights (< 22.0m -> ON; afar -> 0 active dynamic lights!)
	_update_cabin_light_proximity(cur_night)

	# Live zero-alloc DK1/15 Garrison Reactions (Helicopter approach, Storm bracing, Photo Mode, 2-Turn Duty Chat)
	_update_dk1_live_reactions(dt)


func _ensure_dk1_world_refs(dt: float) -> void:
	var need_player := (_player_cache == null or not is_instance_valid(_player_cache))
	var need_vn := (_vn8618_cache == null or not is_instance_valid(_vn8618_cache))
	var need_ec := (_ec225_cache == null or not is_instance_valid(_ec225_cache))
	if not need_player and not need_vn and not need_ec:
		return
	_world_ref_poll_t -= dt
	if _world_ref_poll_t > 0.0:
		return
	_world_ref_poll_t = 1.0

	var tree := get_tree()
	if tree == null:
		return
	if need_player:
		var p := tree.get_first_node_in_group("player")
		if p is Node3D:
			_player_cache = p as Node3D
	var p_parent := get_parent()
	var cur_scene := tree.current_scene
	if need_vn:
		var vn: Node = p_parent.get_node_or_null("DK1ResupplyHeli") if p_parent != null else null
		if vn == null and cur_scene != null:
			vn = cur_scene.get_node_or_null("DK1ResupplyHeli")
		if vn is Node3D:
			_vn8618_cache = vn as Node3D
	if need_ec:
		var ec: Node = p_parent.get_node_or_null("HelicopterEC225") if p_parent != null else null
		if ec == null and cur_scene != null:
			ec = cur_scene.get_node_or_null("HelicopterEC225")
		if ec is Node3D:
			_ec225_cache = ec as Node3D


func _update_dk1_live_reactions(dt: float) -> void:
	if _dk1_soldiers.is_empty():
		return
	var deck_center := global_position + Vector3(0.0, WORKING_DECK_Y, 0.0)
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var cam_near := (cam != null and is_instance_valid(cam) and cam.global_position.distance_squared_to(deck_center) <= DK1_LIVE_ACTIVE_RANGE_SQ)
	var player_near := (_player_cache != null and is_instance_valid(_player_cache) and _player_cache.global_position.distance_squared_to(deck_center) <= DK1_LIVE_ACTIVE_RANGE_SQ)
	if not cam_near and not player_near:
		if _conv_active:
			_stop_duty_conversation()
		return

	_ensure_dk1_world_refs(dt)

	# 1. Helicopter Approach Detection (VN-8618 or EC-225 within < 140m & airborne/landing)
	_heli_active = false
	_heli_close = false
	var best_h_d2 := HELI_REACT_DIST_SQ
	var pad_top_y := global_position.y + HELIPAD_DECK_Y

	if _vn8618_cache != null and is_instance_valid(_vn8618_cache):
		var vn_pos := _vn8618_cache.global_position
		var vn_d2 := vn_pos.distance_squared_to(deck_center)
		if vn_d2 < best_h_d2:
			var vn_h := _vn8618_cache as DK1ResupplyHeli
			var vn_active := false
			if vn_h != null:
				var vn_ph := vn_h.get_phase()
				vn_active = vn_h.is_airborne() and (vn_ph != "unloading_dk1" or vn_h.is_using_hover_sling() or vn_pos.y > pad_top_y + 0.45)
			else:
				vn_active = (vn_pos.y > pad_top_y + 0.8)
			if vn_active:
				best_h_d2 = vn_d2
				_heli_active = true
				_heli_pos = vn_pos

	if _ec225_cache != null and is_instance_valid(_ec225_cache):
		var ec_pos := _ec225_cache.global_position
		var ec_d2 := ec_pos.distance_squared_to(deck_center)
		if ec_d2 < best_h_d2:
			var ec_mode := int(_ec225_cache.get("_flight_mode"))
			var ec_active := (ec_mode != 0) or (ec_pos.y > pad_top_y + 0.8)
			if ec_active:
				best_h_d2 = ec_d2
				_heli_active = true
				_heli_pos = ec_pos

	if _heli_active:
		_heli_close = (best_h_d2 <= HELI_CLOSE_WAVE_DIST_SQ)

	# 2. Storm Bracing & Photo Mode State
	var w_str := str(_game_state.get("weather")) if _game_state != null else "calm"
	var sf := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var wind_bf := clampi(GameState.wind_beaufort_level, 0, 12) if GameState != null else 4
	_storm_bracing = (w_str == "storm" or sf > 0.55 or wind_bf >= 9)

	var is_cin := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	_photo_mode_active = false
	if not is_cin and _game_state != null and bool(_game_state.get("photo_mode_open")) and cam != null and is_instance_valid(cam):
		var cfwd := -cam.global_transform.basis.z
		var cfwd_sq := cfwd.length_squared()
		if cfwd_sq > 0.0001:
			_photo_mode_active = true
			_photo_cam_pos = cam.global_position
			_photo_cam_fwd = cfwd / sqrt(cfwd_sq)

	# 3. Short 2-Turn Duty Conversation (calm/rain only, player < 26m, no storm/heli/photo)
	var player_conv_range := (
		_player_cache != null
		and is_instance_valid(_player_cache)
		and _player_cache.global_position.distance_squared_to(deck_center) <= CONV_PLAYER_DIST_SQ
	)
	var allow_conv := player_conv_range and not _storm_bracing and not _heli_active and not _photo_mode_active and not is_cin
	_tick_duty_conversation(dt, allow_conv)

	# 4. Push scalar context directly to the 5 DK1LivingSoldiers (zero allocations!)
	var has_valid_player := (_player_cache != null and is_instance_valid(_player_cache))
	for i in range(_dk1_soldiers.size()):
		var s := _dk1_soldiers[i] as DK1LivingSoldier
		if s == null or not is_instance_valid(s):
			continue
		if has_valid_player:
			s._player_ref = _player_cache
		s._ctx_heli_active = _heli_active
		s._ctx_heli_close = _heli_close
		s._ctx_heli_pos = _heli_pos
		s._ctx_storm_bracing = _storm_bracing
		s._ctx_photo_active = _photo_mode_active
		s._ctx_photo_cam_pos = _photo_cam_pos
		s._ctx_photo_cam_fwd = _photo_cam_fwd


func _tick_duty_conversation(dt: float, allow_conv: bool) -> void:
	if _conv_active:
		if not allow_conv or _conv_speaker_a == null or _conv_speaker_b == null or not is_instance_valid(_conv_speaker_a) or not is_instance_valid(_conv_speaker_b):
			_stop_duty_conversation()
			return
		if _conv_speaker_a._reaction_timer > 0.0 or _conv_speaker_b._reaction_timer > 0.0:
			_stop_duty_conversation()
			return
		if _conv_speaker_a._bubble_timer > 0.0 or _conv_speaker_b._bubble_timer > 0.0:
			_stop_duty_conversation()
			return
		if _conv_speaker_a._auto_salute_radius > 0.1 and _player_cache != null and is_instance_valid(_player_cache):
			if _player_cache.global_position.distance_squared_to(_conv_speaker_a.global_position) <= _conv_speaker_a._auto_salute_radius * _conv_speaker_a._auto_salute_radius:
				_stop_duty_conversation()
				return

		_conv_elapsed += dt
		_conv_speaker_a._conv_partner_pos = _conv_speaker_b.global_position
		_conv_speaker_b._conv_partner_pos = _conv_speaker_a.global_position

		if _conv_elapsed < CONV_TURN1_END:
			if _conv_turn_applied != 1:
				_conv_turn_applied = 1
				_conv_speaker_a._conv_role = 1
				_conv_speaker_b._conv_role = 2
				_conv_speaker_a.set_ambient_speech(DK1_CONV_A[_conv_active_pair_line])
				_conv_speaker_b.clear_ambient_speech()
		elif _conv_elapsed < CONV_TURN2_START:
			if _conv_turn_applied != 2:
				_conv_turn_applied = 2
				_conv_speaker_a._conv_role = 2
				_conv_speaker_b._conv_role = 2
				_conv_speaker_a.clear_ambient_speech()
				_conv_speaker_b.clear_ambient_speech()
		elif _conv_elapsed < CONV_TOTAL_DUR:
			if _conv_turn_applied != 3:
				_conv_turn_applied = 3
				_conv_speaker_a._conv_role = 2
				_conv_speaker_b._conv_role = 1
				_conv_speaker_a.clear_ambient_speech()
				_conv_speaker_b.set_ambient_speech(DK1_CONV_B[_conv_active_pair_line])
		else:
			_stop_duty_conversation()
			_conv_cooldown = DK1_CONV_INTERVALS[_conv_line_idx % DK1_CONV_INTERVALS.size()]
			_conv_line_idx = (_conv_line_idx + 1) % 6
		return

	if not allow_conv:
		return

	_conv_cooldown -= dt
	if _conv_cooldown > 0.0:
		return

	if _dk1_soldiers.size() < 5:
		_conv_cooldown = 18.0
		return

	var s_hung := _dk1_soldiers[0] as DK1LivingSoldier
	var s_nam := _dk1_soldiers[2] as DK1LivingSoldier
	var s_duc := _dk1_soldiers[4] as DK1LivingSoldier
	if s_hung == null or s_nam == null or s_duc == null:
		_conv_cooldown = 18.0
		return

	# Check whether Captain Hung is currently auto-saluting player (< 8.5m)
	var hung_busy := (s_hung._reaction_timer > 0.0 or s_hung._bubble_timer > 0.0)
	if not hung_busy and _player_cache != null and is_instance_valid(_player_cache):
		if _player_cache.global_position.distance_squared_to(s_hung.global_position) <= 8.5 * 8.5:
			hung_busy = true

	var line_slot := _conv_line_idx % 6
	var chosen_a: DK1LivingSoldier = null
	var chosen_b: DK1LivingSoldier = null
	if hung_busy:
		# Fallback to Sentry Nam <-> Logistics Duc when Captain Hung is saluting Commander
		line_slot = 4 + (_conv_line_idx % 2)
		chosen_a = s_nam
		chosen_b = s_duc
	elif line_slot <= 1 and s_duc.position.z >= 2.2:
		chosen_a = s_hung
		chosen_b = s_duc
	elif line_slot <= 3:
		line_slot = 2 + (_conv_line_idx % 2)
		chosen_a = s_hung
		chosen_b = s_nam
	else:
		chosen_a = s_nam
		chosen_b = s_duc

	if chosen_a == null or chosen_b == null or chosen_a._reaction_timer > 0.0 or chosen_b._reaction_timer > 0.0:
		_conv_cooldown = 6.0
		return
	if chosen_a._bubble_timer > 0.0 or chosen_b._bubble_timer > 0.0:
		_conv_cooldown = 6.0
		return

	_conv_speaker_a = chosen_a
	_conv_speaker_b = chosen_b
	_conv_active_pair_line = line_slot
	_conv_active = true
	_conv_elapsed = 0.0
	_conv_turn_applied = 0
	_conv_speaker_a._conv_partner_pos = _conv_speaker_b.global_position
	_conv_speaker_b._conv_partner_pos = _conv_speaker_a.global_position


func _stop_duty_conversation() -> void:
	if _conv_speaker_a != null and is_instance_valid(_conv_speaker_a):
		_conv_speaker_a.clear_ambient_speech()
		_conv_speaker_a._conv_role = 0
	if _conv_speaker_b != null and is_instance_valid(_conv_speaker_b):
		_conv_speaker_b.clear_ambient_speech()
		_conv_speaker_b._conv_role = 0
	_conv_speaker_a = null
	_conv_speaker_b = null
	_conv_active = false
	_conv_elapsed = 0.0
	_conv_turn_applied = 0


func _update_cabin_light_proximity(cur_night: float) -> void:
	if _cabin_lights.is_empty():
		return
	var cabin_world := global_position + CABIN_CENTER_LOCAL
	var cam := get_viewport().get_camera_3d()
	var near_cabin := false
	if cam != null and cam.global_position.distance_squared_to(cabin_world) < CABIN_LIGHT_RANGE_SQ:
		near_cabin = true
	if not near_cabin:
		if _player_cache == null or not is_instance_valid(_player_cache):
			var tree := get_tree()
			if tree != null:
				var p := tree.get_first_node_in_group("player")
				if p is Node3D:
					_player_cache = p as Node3D
		if _player_cache != null and _player_cache.global_position.distance_squared_to(cabin_world) < CABIN_LIGHT_RANGE_SQ:
			near_cabin = true

	var energy_scale := lerpf(0.95, 1.35, cur_night)
	for i in range(_cabin_lights.size()):
		var lgt := _cabin_lights[i]
		if lgt != null:
			lgt.visible = near_cabin
			if near_cabin:
				lgt.light_energy = (1.35 if i == 0 else 1.25) * energy_scale


# ==============================================================================
# PUBLIC API (PRESERVED + WAVE 6 RESUPPLY HOOK)
# ==============================================================================
func get_helipad_world_pos() -> Vector3:
	return global_position + Vector3(0.0, HELIPAD_DECK_Y, 0.0)


func get_disembark_world_pos() -> Vector3:
	return global_position + Vector3(6.0, HELIPAD_DECK_Y + 0.05, 5.5)


func set_resupply_crates_visible(visible_flag: bool) -> void:
	if _resupply_crates_node != null and is_instance_valid(_resupply_crates_node):
		_resupply_crates_node.visible = visible_flag
	if _resupply_crates_col != null and is_instance_valid(_resupply_crates_col):
		_resupply_crates_col.disabled = not visible_flag


func get_dk1_soldiers() -> Array[Node3D]:
	return _dk1_soldiers


# ==============================================================================
# 1. DUAL-BLOCK STEEL-JACKET SUBSTRUCTURES (BLOCK A + BLOCK B)
# ==============================================================================
func _build_steel_jacket_substructures(st_arch: SurfaceTool) -> void:
	var sub := Node3D.new()
	sub.name = "SteelJacketSubstructure"
	add_child(sub)

	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var c_yellow := Color(0.84, 0.66, 0.14)

	# Block A Main Rig (4 battered heavy steel legs anchored down to Y = -16.0m)
	_build_jacket_frame(sub, st_arch, Vector3.ZERO, 11.4, 14.8, 0.78, 0.90, m_steel, c_yellow)
	WorldBuilderUtils.add_box(sub, Vector3(0.0, WORKING_DECK_Y - 0.66, 0.0), Vector3(24.4, 0.72, 0.90), m_steel, false, false)
	WorldBuilderUtils.add_box(sub, Vector3(0.0, WORKING_DECK_Y - 0.66, 0.0), Vector3(0.90, 0.72, 24.4), m_steel, false, false)

	# Block B Technical / Hydroponic Rig centered at (0, 0, -30) North of Block A
	_build_jacket_frame(sub, st_arch, Vector3(0.0, 0.0, -30.0), 6.4, 8.6, 0.56, 0.66, m_steel, c_yellow)
	WorldBuilderUtils.add_box(sub, Vector3(0.0, WORKING_DECK_Y - 0.62, -30.0), Vector3(13.8, 0.64, 0.72), m_steel, false, false)
	WorldBuilderUtils.add_box(sub, Vector3(0.0, WORKING_DECK_Y - 0.62, -30.0), Vector3(0.72, 0.64, 13.8), m_steel, false, false)


func _build_jacket_frame(
	parent: Node3D,
	st_arch: SurfaceTool,
	center_xz: Vector3,
	top_half: float,
	bot_half: float,
	leg_r: float,
	collar_r: float,
	m_steel: Material,
	c_yellow: Color
) -> void:
	var top_corners: Array[Vector3] = [
		center_xz + Vector3(-top_half, WORKING_DECK_Y - 0.30, -top_half),
		center_xz + Vector3( top_half, WORKING_DECK_Y - 0.30, -top_half),
		center_xz + Vector3( top_half, WORKING_DECK_Y - 0.30,  top_half),
		center_xz + Vector3(-top_half, WORKING_DECK_Y - 0.30,  top_half),
	]
	var bot_corners: Array[Vector3] = [
		center_xz + Vector3(-bot_half, -16.0, -bot_half),
		center_xz + Vector3( bot_half, -16.0, -bot_half),
		center_xz + Vector3( bot_half, -16.0,  bot_half),
		center_xz + Vector3(-bot_half, -16.0,  bot_half),
	]

	for i in range(4):
		_add_strut(parent, bot_corners[i], top_corners[i], leg_r, m_steel, 10)
		var p_low := bot_corners[i].lerp(top_corners[i], (-1.5 - (-16.0)) / 27.7)
		var p_hi := bot_corners[i].lerp(top_corners[i], (4.2 - (-16.0)) / 27.7)
		_st_add_strut(st_arch, p_low, p_hi, collar_r, c_yellow, 10)

	var levels: PackedFloat32Array = [-11.0, -3.5, 4.2, WORKING_DECK_Y - 0.55]
	for li in range(levels.size()):
		var y_lv := levels[li]
		var frac := (y_lv - (-16.0)) / 27.7
		var pts: Array[Vector3] = []
		for ci in range(4):
			pts.append(bot_corners[ci].lerp(top_corners[ci], frac))
		for ci in range(4):
			var nxt := (ci + 1) % 4
			_add_strut(parent, pts[ci], pts[nxt], leg_r * 0.44, m_steel, 8)
		if li < levels.size() - 1:
			var y_next := levels[li + 1]
			var frac_n := (y_next - (-16.0)) / 27.7
			var pts_n: Array[Vector3] = []
			for ci in range(4):
				pts_n.append(bot_corners[ci].lerp(top_corners[ci], frac_n))
			for ci in range(4):
				var nxt := (ci + 1) % 4
				_add_strut(parent, pts[ci], pts_n[nxt], leg_r * 0.30, m_steel, 8)
				_add_strut(parent, pts[nxt], pts_n[ci], leg_r * 0.30, m_steel, 8)


# ==============================================================================
# 2. WALKABLE DECKS, CABLE-STAYED BRIDGE & WEST SEA-LEVEL BOAT STAIRS
# ==============================================================================
func _build_decks_bridge_and_boat_stairs(st_arch: SurfaceTool) -> void:
	var deck := Node3D.new()
	deck.name = "WalkableDecksAndAccess"
	add_child(deck)

	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	var c_yellow := Color(0.84, 0.66, 0.16)
	var c_white := Color(0.84, 0.85, 0.84)
	var c_navy := Color(0.24, 0.33, 0.44)
	var c_rubber := Color(0.12, 0.13, 0.15)
	var c_cable := Color(0.68, 0.72, 0.76)

	# --- Block A Working Deck (28.0m x 28.0m, top strictly Y = 12.0m, Layer 1 collider) ---
	WorldBuilderUtils.add_box(deck, Vector3(0.0, WORKING_DECK_Y - 0.30, 0.0), Vector3(28.0, 0.60, 28.0), m_dark, true, false, "DK1WorkingDeckFloor")
	# Yellow perimeter safety edge strips
	_st_add_box(st_arch, Vector3(0.0, WORKING_DECK_Y + 0.014, -13.80), Vector3(27.8, 0.028, 0.34), c_yellow)
	_st_add_box(st_arch, Vector3(0.0, WORKING_DECK_Y + 0.014,  13.80), Vector3(27.8, 0.028, 0.34), c_yellow)
	_st_add_box(st_arch, Vector3(-13.80, WORKING_DECK_Y + 0.014, 0.0), Vector3(0.34, 0.028, 27.8), c_yellow)
	_st_add_box(st_arch, Vector3( 13.80, WORKING_DECK_Y + 0.014, 0.0), Vector3(0.34, 0.028, 27.8), c_yellow)

	# Block A Perimeter Railings (clean gaps at North Bridge x in [-1.65..+1.65] & West Boat Stairs z in [-4.80..-2.00]!)
	_add_railing_span(deck, st_arch, Vector3(-13.78, WORKING_DECK_Y, -13.78), Vector3(-1.68, WORKING_DECK_Y, -13.78), 6, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3( 1.68, WORKING_DECK_Y, -13.78), Vector3( 13.78, WORKING_DECK_Y, -13.78), 6, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-13.78, WORKING_DECK_Y,  13.78), Vector3( 13.78, WORKING_DECK_Y,  13.78), 11, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3( 13.78, WORKING_DECK_Y, -13.78), Vector3( 13.78, WORKING_DECK_Y,  13.78), 11, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-13.78, WORKING_DECK_Y, -13.78), Vector3(-13.78, WORKING_DECK_Y,  -4.88), 4, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-13.78, WORKING_DECK_Y,  -1.92), Vector3(-13.78, WORKING_DECK_Y,  13.78), 7, c_white, c_yellow)

	# --- Block B Technical / Hydroponic Deck (16.0m x 16.0m at (0, 12.0, -30.0), Layer 1 collider) ---
	WorldBuilderUtils.add_box(deck, Vector3(0.0, WORKING_DECK_Y - 0.30, -30.0), Vector3(16.0, 0.60, 16.0), m_dark, true, false, "DK1BlockBDeckFloor")
	_st_add_box(st_arch, Vector3(0.0, WORKING_DECK_Y + 0.014, -37.80), Vector3(15.8, 0.028, 0.30), c_yellow)
	_st_add_box(st_arch, Vector3(0.0, WORKING_DECK_Y + 0.014, -22.20), Vector3(15.8, 0.028, 0.30), c_yellow)
	_st_add_box(st_arch, Vector3(-7.80, WORKING_DECK_Y + 0.014, -30.0), Vector3(0.30, 0.028, 15.8), c_yellow)
	_st_add_box(st_arch, Vector3( 7.80, WORKING_DECK_Y + 0.014, -30.0), Vector3(0.30, 0.028, 15.8), c_yellow)

	# Block B Perimeter Railings (clean South gap x in [-1.65..+1.65] for Cable-Stayed Bridge!)
	_add_railing_span(deck, st_arch, Vector3(-7.78, WORKING_DECK_Y, -37.78), Vector3( 7.78, WORKING_DECK_Y, -37.78), 7, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-7.78, WORKING_DECK_Y, -37.78), Vector3(-7.78, WORKING_DECK_Y, -22.22), 7, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3( 7.78, WORKING_DECK_Y, -37.78), Vector3( 7.78, WORKING_DECK_Y, -22.22), 7, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-7.78, WORKING_DECK_Y, -22.22), Vector3(-1.68, WORKING_DECK_Y, -22.22), 3, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3( 1.68, WORKING_DECK_Y, -22.22), Vector3( 7.78, WORKING_DECK_Y, -22.22), 3, c_white, c_yellow)

	# --- Cable-Stayed Steel Walkway Bridge (Y = 12.0m, z = -14.0 -> -22.0, width = 3.2m) ---
	WorldBuilderUtils.add_box(deck, Vector3(0.0, WORKING_DECK_Y - 0.18, -18.0), Vector3(3.2, 0.36, 8.2), m_dark, true, false, "DK1CableBridgeDeck")
	# Side stringer girders & anti-slip grated cross-ribs
	_st_add_box(st_arch, Vector3(-1.58, WORKING_DECK_Y - 0.14, -18.0), Vector3(0.14, 0.42, 8.2), c_navy)
	_st_add_box(st_arch, Vector3( 1.58, WORKING_DECK_Y - 0.14, -18.0), Vector3(0.14, 0.42, 8.2), c_navy)
	for ri in range(9):
		var rz := -14.4 - float(ri) * 0.90
		_st_add_box(st_arch, Vector3(0.0, WORKING_DECK_Y + 0.01, rz), Vector3(2.96, 0.018, 0.06), c_cable)
	# Bridge waist-high safety railings with solid Layer 1 colliders
	_add_railing_span(deck, st_arch, Vector3(-1.56, WORKING_DECK_Y, -13.9), Vector3(-1.56, WORKING_DECK_Y, -22.1), 5, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3( 1.56, WORKING_DECK_Y, -13.9), Vector3( 1.56, WORKING_DECK_Y, -22.1), 5, c_white, c_yellow)
	# Twin Steel A-Frame Pylons at z = -14.25 and z = -21.75 + Diagonal Tension Stay Cables
	for pz: float in [-14.25, -21.75]:
		var top_l := Vector3(-1.52, WORKING_DECK_Y + 5.2, pz)
		var top_r := Vector3( 1.52, WORKING_DECK_Y + 5.2, pz)
		_st_add_strut(st_arch, Vector3(-1.82, WORKING_DECK_Y, pz), top_l, 0.14, c_white, 8)
		_st_add_strut(st_arch, Vector3( 1.82, WORKING_DECK_Y, pz), top_r, 0.14, c_white, 8)
		_st_add_strut(st_arch, top_l, top_r, 0.12, c_yellow, 8)
		_st_add_strut(st_arch, Vector3(-1.62, WORKING_DECK_Y + 3.85, pz), Vector3(1.62, WORKING_DECK_Y + 3.85, pz), 0.09, c_white, 8)
		# Fanning diagonal tension stay cables down to bridge span anchors
		var span_z_list := PackedFloat32Array([-15.8, -17.4, -19.0]) if pz > -18.0 else PackedFloat32Array([-20.2, -18.6, -17.0])
		for sz: float in span_z_list:
			_st_add_strut(st_arch, top_l, Vector3(-1.58, WORKING_DECK_Y + 0.20, sz), 0.026, c_cable, 6)
			_st_add_strut(st_arch, top_r, Vector3( 1.58, WORKING_DECK_Y + 0.20, sz), 0.026, c_cable, 6)

	# --- Real Walkable West Sea-Level Boat Landing & 2-Flight Switchback Stairs (Y = 1.6m -> 3.2m -> 12.0m) ---
	# Main West Boat-Landing Pier covering (-14.2, 3.2, 0.0): x in [-16.5, -13.1], z in [-5.0, +5.0], top Y = 3.20m
	WorldBuilderUtils.add_box(deck, Vector3(-14.8, 3.20 - 0.18, 0.0), Vector3(3.4, 0.36, 10.0), m_dark, true, false, "DK1BoatLandingPier")
	# Support bracing struts under Boat Landing tied back into West jacket pilings
	_add_strut(deck, Vector3(-13.8, -1.8, -4.4), Vector3(-16.2, 3.05, -4.4), 0.22, m_steel, 8)
	_add_strut(deck, Vector3(-13.8, -1.8,  4.4), Vector3(-16.2, 3.05,  4.4), 0.22, m_steel, 8)
	# Heavy black rubber marine boat fenders along West face
	for fz: float in [-3.8, 0.0, 3.8]:
		_st_add_box(st_arch, Vector3(-16.65, 2.25, fz), Vector3(0.42, 3.1, 0.46), c_rubber)
	# Safety railing along inner/East & West edges of Boat Landing (leaving South boarding steps & West fender boarding gap!)
	_add_railing_span(deck, st_arch, Vector3(-13.2, 3.20, -4.8), Vector3(-13.2, 3.20, 4.8), 4, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-16.4, 3.20, -4.8), Vector3(-16.4, 3.20, -1.2), 2, c_white, c_yellow)

	# Low Sea Boarding Steps reaching down from Boat Landing Y = 3.2m -> Y = 1.6m + water-entry toe ramp!
	# Flush top surfaces meet exact landing leading faces (z = +5.00, z = +8.20, z = +9.80 -> ZERO vertical lip!)
	_add_flush_stair_ramp(deck, Vector3(-15.2, 1.60, 8.20), Vector3(-15.2, 3.20, 5.00), 2.52, m_dark, 0.24)
	WorldBuilderUtils.add_box(deck, Vector3(-15.2, 1.60 - 0.16, 9.00), Vector3(2.52, 0.32, 1.60), m_dark, true, false, "DK1LowSeaStep")
	# Gentle submerged water-entry toe ramp (Y = -1.55m -> 1.60m, 32.2 deg) extending below swimmer feet (-1.28m)!
	_add_flush_stair_ramp(deck, Vector3(-15.2, -1.55, 14.80), Vector3(-15.2, 1.60, 9.80), 2.68, m_dark, 0.24)
	# Visual non-slip yellow step nosings on sea boarding stairs + East handrail (West/South kept open for boat/swimmer!)
	for si in range(7):
		var fu := float(si + 1) / 8.0
		_st_add_box(st_arch, Vector3(-15.2, lerpf(1.62, 3.18, fu), lerpf(8.1, 5.1, fu)), Vector3(2.26, 0.04, 0.10), c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-14.05, 1.60, 8.20), Vector3(-14.05, 3.20, 5.00), 3, c_white, c_yellow)

	# 2-Flight Walkable Steel Switchback Staircase (Y = 3.2m -> Mid-Landing Y = 7.6m -> Working Deck Y = 12.0m)
	var mid_stair_y: float = 7.60
	# Flight 1 (Northbound along x = -15.2, width = 2.2m, exact flush meet at z = -5.00 & z = -13.20!)
	_add_flush_stair_ramp(deck, Vector3(-15.2, 3.20, -5.00), Vector3(-15.2, mid_stair_y, -13.20), 2.2, m_dark, 0.24)
	_add_railing_span(deck, st_arch, Vector3(-14.12, 3.20, -5.00), Vector3(-14.12, mid_stair_y, -13.20), 5, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-16.28, 3.20, -5.00), Vector3(-16.28, mid_stair_y, -13.20), 5, c_white, c_yellow)
	for ti in range(11):
		var tu := float(ti + 1) / 12.0
		_st_add_box(st_arch, Vector3(-15.2, lerpf(3.22, mid_stair_y - 0.02, tu), lerpf(-5.1, -13.1, tu)), Vector3(2.08, 0.035, 0.08), c_yellow)

	# Mid-Landing Platform at Y = 7.60m (x in [-18.8, -14.1], z in [-15.80, -13.20] -- South face strictly at z = -13.20!)
	WorldBuilderUtils.add_box(deck, Vector3(-16.45, mid_stair_y - 0.16, -14.50), Vector3(4.7, 0.32, 2.60), m_dark, true, false, "DK1WestMidLanding")
	_add_strut(deck, Vector3(-13.4, 3.2, -13.4), Vector3(-18.2, mid_stair_y - 0.2, -15.2), 0.22, m_steel, 8)
	_add_railing_span(deck, st_arch, Vector3(-18.75, mid_stair_y, -15.75), Vector3(-14.15, mid_stair_y, -15.75), 3, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-18.75, mid_stair_y, -15.75), Vector3(-18.75, mid_stair_y, -13.22), 2, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-14.15, mid_stair_y, -15.75), Vector3(-14.15, mid_stair_y, -13.22), 2, c_white, c_yellow)

	# Flight 2 (Southbound along x = -17.6, width = 2.2m, exact flush meet at z = -13.20 & z = -4.80!)
	_add_flush_stair_ramp(deck, Vector3(-17.6, mid_stair_y, -13.20), Vector3(-17.6, WORKING_DECK_Y, -4.80), 2.2, m_dark, 0.24)
	_add_railing_span(deck, st_arch, Vector3(-18.68, mid_stair_y, -13.20), Vector3(-18.68, WORKING_DECK_Y, -4.80), 5, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-16.52, mid_stair_y, -13.20), Vector3(-16.52, WORKING_DECK_Y, -4.80), 5, c_white, c_yellow)
	for ti in range(11):
		var tu := float(ti + 1) / 12.0
		_st_add_box(st_arch, Vector3(-17.6, lerpf(mid_stair_y + 0.02, WORKING_DECK_Y - 0.02, tu), lerpf(-13.1, -4.9, tu)), Vector3(2.08, 0.035, 0.08), c_yellow)

	# Upper Entry Gangway at Y = 12.0m (x in [-18.8, -13.8], z in [-4.80, -2.00] -- North face strictly at z = -4.80!)
	WorldBuilderUtils.add_box(deck, Vector3(-16.3, WORKING_DECK_Y - 0.16, -3.40), Vector3(5.0, 0.32, 2.80), m_dark, true, false, "DK1WestTopLanding")
	_add_strut(deck, Vector3(-14.0, 7.6, -3.40), Vector3(-18.2, WORKING_DECK_Y - 0.2, -3.40), 0.22, m_steel, 8)
	_add_railing_span(deck, st_arch, Vector3(-18.75, WORKING_DECK_Y, -4.80), Vector3(-18.75, WORKING_DECK_Y, -2.02), 2, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-18.75, WORKING_DECK_Y, -2.02), Vector3(-13.82, WORKING_DECK_Y, -2.02), 3, c_white, c_yellow)
	_add_railing_span(deck, st_arch, Vector3(-16.50, WORKING_DECK_Y, -4.80), Vector3(-13.82, WORKING_DECK_Y, -4.80), 2, c_white, c_yellow)


# ==============================================================================
# 3. SEAMLESS WALKABLE 2-ROOM NAVAL CABIN INSIDE BLOCK A (Y = 12.0m, NO TELEPORT!)
# ==============================================================================
func _build_walkable_two_room_cabin(
	st_arch: SurfaceTool,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	st_green: SurfaceTool
) -> void:
	var cab_col := Node3D.new()
	cab_col.name = "WalkableCabinColliders"
	add_child(cab_col)

	var c_wall_ext := Color(0.85, 0.83, 0.78)
	var c_wall_trim := Color(0.20, 0.40, 0.64)
	var c_floor := Color(0.68, 0.70, 0.71)
	var c_ceil := Color(0.88, 0.89, 0.88)
	var c_frame := Color(0.24, 0.31, 0.40)
	var c_glass := Color(0.16, 0.34, 0.48, 0.40)
	var c_wood := Color(0.54, 0.35, 0.20)
	var c_wood_lt := Color(0.76, 0.56, 0.34)
	var c_steel_dk := Color(0.22, 0.26, 0.32)
	var c_steel_lt := Color(0.70, 0.74, 0.78)
	var c_olive := Color(0.24, 0.38, 0.22)
	var c_mattress := Color(0.86, 0.88, 0.90)
	var c_orange := Color(0.92, 0.36, 0.08)
	var c_crimson := Color(0.68, 0.12, 0.12)
	var c_gold := Color(0.86, 0.68, 0.20)
	var c_bronze := Color(0.58, 0.42, 0.22)
	var c_green_veg := Color(0.22, 0.60, 0.24)
	var c_ceramic := Color(0.90, 0.92, 0.95)
	var c_lamp_bar := Color(0.94, 0.96, 0.92)

	# Cabin Floor (16.0m x 12.0m, x in [-9.0, +7.0], z in [-7.5, +4.5], top Y = 12.05m)
	_st_add_box(st_arch, Vector3(-1.0, CABIN_FLOOR_Y - 0.035, -1.5), Vector3(16.0, 0.07, 12.0), c_floor)
	_add_collider_box(cab_col, Vector3(-1.0, CABIN_FLOOR_Y - 0.035, -1.5), Vector3(16.0, 0.07, 12.0))
	# Smooth beveled threshold ramps at South Door (x in [2.0, 3.9], z = +4.5) & East Door (x = +7.0, z in [0.6, 2.5])
	WorldBuilderUtils.add_collider_ramp(cab_col, Vector3(2.95, WORKING_DECK_Y, 4.95), Vector3(2.95, CABIN_FLOOR_Y, 4.50), 1.95, 0.08)
	WorldBuilderUtils.add_collider_ramp(cab_col, Vector3(7.45, WORKING_DECK_Y, 1.55), Vector3(7.00, CABIN_FLOOR_Y, 1.55), 1.95, 0.08)

	# Cabin Roof / Ceiling Slab (Y = 15.25..15.55m) + Navy Blue Fascia Trim
	_st_add_box(st_arch, Vector3(-1.0, 15.40, -1.5), Vector3(16.3, 0.30, 12.3), c_ceil)
	_st_add_box(st_arch, Vector3(-1.0, 15.44, -7.64), Vector3(16.4, 0.36, 0.14), c_wall_trim)
	_st_add_box(st_arch, Vector3(-1.0, 15.44,  4.64), Vector3(16.4, 0.36, 0.14), c_wall_trim)
	_st_add_box(st_arch, Vector3(-9.14, 15.44, -1.5), Vector3(0.14, 0.36, 12.4), c_wall_trim)
	_st_add_box(st_arch, Vector3( 7.14, 15.44, -1.5), Vector3(0.14, 0.36, 12.4), c_wall_trim)
	_add_collider_box(cab_col, Vector3(-1.0, 15.40, -1.5), Vector3(16.3, 0.30, 12.3))

	# --- EXTERIOR & PARTITION WALLS WITH REAL CUTOUTS ---
	# 1. South Wall (z = +4.5, x in [-9.0, +7.0])
	_add_wall_x(cab_col, st_arch, -9.0, -7.2, 4.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	_add_window_wall_x(cab_col, st_arch, st_glass, -7.2, -2.4, 4.5, c_wall_ext, c_wall_trim, c_frame, c_glass, true)
	_add_wall_x(cab_col, st_arch, -2.4,  0.2, 4.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	_add_window_wall_x(cab_col, st_arch, st_glass,  0.2,  2.0, 4.5, c_wall_ext, c_wall_trim, c_frame, c_glass, false)
	# Open South Main Doorway (x in [2.0, 3.9], Y = 12.05..14.40 OPEN!) + header & jambs
	_add_wall_x(cab_col, st_arch,  2.0,  3.9, 4.5, 14.40, CABIN_CEIL_Y, c_wall_ext, c_wall_trim, false)
	_st_add_box(st_arch, Vector3(2.04, 13.22, 4.5), Vector3(0.10, 2.36, 0.30), c_frame)
	_st_add_box(st_arch, Vector3(3.86, 13.22, 4.5), Vector3(0.10, 2.36, 0.30), c_frame)
	_st_add_box(st_arch, Vector3(2.95, 14.42, 4.5), Vector3(1.92, 0.10, 0.30), c_frame)
	_add_wall_x(cab_col, st_arch,  3.9,  7.0, 4.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)

	# 2. North Wall (z = -7.5, x in [-9.0, +7.0])
	_add_wall_x(cab_col, st_arch, -9.0, -7.2, -7.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	_add_window_wall_x(cab_col, st_arch, st_glass, -7.2, -2.4, -7.5, c_wall_ext, c_wall_trim, c_frame, c_glass, true)
	_add_wall_x(cab_col, st_arch, -2.4,  1.0, -7.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	_add_window_wall_x(cab_col, st_arch, st_glass,  1.0,  5.4, -7.5, c_wall_ext, c_wall_trim, c_frame, c_glass, true)
	_add_wall_x(cab_col, st_arch,  5.4,  7.0, -7.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)

	# 3. East Wall (x = +7.0, z in [-7.5, +4.5])
	_add_wall_z(cab_col, st_arch, -7.5, -5.8,  7.0, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	_add_window_wall_z(cab_col, st_arch, st_glass, -5.8, -1.6,  7.0, c_wall_ext, c_wall_trim, c_frame, c_glass, true)
	_add_wall_z(cab_col, st_arch, -1.6,  0.6,  7.0, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	# Open East Deck Doorway (z in [0.6, 2.5], Y = 12.05..14.40 OPEN!)
	_add_wall_z(cab_col, st_arch,  0.6,  2.5,  7.0, 14.40, CABIN_CEIL_Y, c_wall_ext, c_wall_trim, false)
	_st_add_box(st_arch, Vector3(7.0, 13.22, 0.64), Vector3(0.30, 2.36, 0.10), c_frame)
	_st_add_box(st_arch, Vector3(7.0, 13.22, 2.46), Vector3(0.30, 2.36, 0.10), c_frame)
	_st_add_box(st_arch, Vector3(7.0, 14.42, 1.55), Vector3(0.30, 0.10, 1.92), c_frame)
	_add_wall_z(cab_col, st_arch,  2.5,  4.5,  7.0, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)

	# 4. West Wall (x = -9.0, z in [-7.5, +4.5])
	_add_wall_z(cab_col, st_arch, -7.5, -5.2, -9.0, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)
	_add_window_wall_z(cab_col, st_arch, st_glass, -5.2,  2.2, -9.0, c_wall_ext, c_wall_trim, c_frame, c_glass, true)
	_add_wall_z(cab_col, st_arch,  2.2,  4.5, -9.0, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_wall_ext, c_wall_trim)

	# 5. Interior Partition Wall (x = -0.5, z in [-7.36, +4.36]) with wide 1.95m doorway z in [-1.0, +0.95]
	_add_wall_z(cab_col, st_arch, -7.36, -1.00, -0.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_ceil, c_wall_trim, false)
	_add_wall_z(cab_col, st_arch, -1.00,  0.95, -0.5, 14.45, CABIN_CEIL_Y, c_ceil, c_wall_trim, false)
	_add_wall_z(cab_col, st_arch,  0.95,  4.36, -0.5, CABIN_FLOOR_Y, CABIN_CEIL_Y, c_ceil, c_wall_trim, false)
	_st_add_box(st_arch, Vector3(-0.5, 13.25, -0.96), Vector3(0.24, 2.40, 0.08), c_frame)
	_st_add_box(st_arch, Vector3(-0.5, 13.25,  0.91), Vector3(0.24, 2.40, 0.08), c_frame)
	_st_add_box(st_arch, Vector3(-0.5, 14.45, -0.025), Vector3(0.24, 0.08, 1.95), c_frame)

	# Crisp Exterior Signboard ("NHÀ GIÀN DK1/15") on South Facade above Cabin Roof Fascia (1 DC!)
	var sign_node := Node3D.new()
	sign_node.name = "DK1FacadeSignboard"
	sign_node.set_meta("no_batch", true)
	sign_node.position = Vector3(-1.0, 15.62, 4.70)
	add_child(sign_node)
	_st_add_box(st_arch, Vector3(-1.0, 15.62, 4.69), Vector3(6.34, 1.48, 0.08), c_crimson)
	var sign_mi := WorldBuilderUtils.add_sign_panel(sign_node, Vector3(0.0, 0.0, 0.05), Vector2(6.16, 1.32), "sign_dk1_15.png", 0.0, false)
	sign_mi.visibility_range_end = 280.0
	sign_mi.visibility_range_end_margin = 24.0
	sign_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	# --- 2 PROXIMITY-GATED CABIN OMNILIGHTS (Unshadowed, range 11m, OFF when > 22m!) ---
	var l_ops := OmniLight3D.new()
	l_ops.name = "DK1CabinLight_Ops"
	l_ops.position = Vector3(3.2, 14.95, -1.5)
	l_ops.light_color = Color(1.0, 0.96, 0.88)
	l_ops.light_energy = 1.35
	l_ops.omni_range = 11.0
	l_ops.shadow_enabled = false
	l_ops.visible = false
	add_child(l_ops)
	_cabin_lights.append(l_ops)

	var l_liv := OmniLight3D.new()
	l_liv.name = "DK1CabinLight_Living"
	l_liv.position = Vector3(-4.8, 14.95, -1.5)
	l_liv.light_color = Color(1.0, 0.92, 0.78)
	l_liv.light_energy = 1.25
	l_liv.omni_range = 11.0
	l_liv.shadow_enabled = false
	l_liv.visible = false
	add_child(l_liv)
	_cabin_lights.append(l_liv)

	# Ceiling fluorescent fixture bars (unlit visual housings under ceiling)
	_st_add_box(st_int, Vector3(3.2, 15.19, -2.0), Vector3(0.20, 0.06, 2.2), c_lamp_bar)
	_st_add_box(st_int, Vector3(3.2, 15.19,  1.8), Vector3(0.20, 0.06, 2.2), c_lamp_bar)
	_st_add_box(st_int, Vector3(-4.8, 15.19, -2.5), Vector3(0.20, 0.06, 2.2), c_lamp_bar)
	_st_add_box(st_int, Vector3(-4.8, 15.19,  1.5), Vector3(0.20, 0.06, 2.2), c_lamp_bar)

	# ==========================================================================
	# ROOM 1: PHÒNG TRỰC BAN & CHỈ HUY DK1 (East: x in [-0.38, +6.88])
	# ==========================================================================
	var fy := CABIN_FLOOR_Y

	# 1A. Marine Navigation Radar Desk (5.65, fy, -3.6) + Glowing PPI Screen + Swivel Chair
	_st_add_box(st_int, Vector3(5.65, fy + 0.42, -3.6), Vector3(1.25, 0.84, 2.40), c_steel_dk)
	_st_add_box(st_int, Vector3(5.65, fy + 0.86, -3.6), Vector3(1.32, 0.06, 2.48), c_steel_lt)
	_st_add_box(st_int, Vector3(5.88, fy + 1.18, -3.6), Vector3(0.56, 0.62, 1.56), c_steel_dk)
	# Glowing circular PPI radar CRT screen on radar desk (emissive green!)
	_st_add_cyl(st_green, Vector3(5.52, fy + 1.18, -3.6), 0.25, 0.25, 0.04, Color(0.16, 1.0, 0.48), 16, Vector3(0.0, 0.0, PI * 0.5))
	# Secondary status display LEDs on radar console
	_st_add_box(st_green, Vector3(5.59, fy + 1.24, -4.12), Vector3(0.03, 0.22, 0.34), Color(0.16, 1.0, 0.48))
	_st_add_box(st_green, Vector3(5.59, fy + 1.24, -3.08), Vector3(0.03, 0.22, 0.34), Color(0.16, 1.0, 0.48))
	_add_collider_box(cab_col, Vector3(5.65, fy + 0.65, -3.6), Vector3(1.32, 1.30, 2.48))
	# Radar Operator Swivel Chair at (4.35, fy, -3.6) matching seat_height = 0.46
	_st_add_cyl(st_int, Vector3(4.35, fy + 0.04, -3.6), 0.26, 0.30, 0.08, c_steel_dk, 10)
	_st_add_cyl(st_int, Vector3(4.35, fy + 0.24, -3.6), 0.05, 0.05, 0.40, c_steel_lt, 8)
	_st_add_box(st_int, Vector3(4.35, fy + 0.45, -3.6), Vector3(0.46, 0.07, 0.48), c_wall_trim)
	_st_add_box(st_int, Vector3(4.12, fy + 0.76, -3.6), Vector3(0.07, 0.56, 0.46), c_wall_trim)

	# 1B. HF/VHF Radio Console Linked to HQ Truong Sa along North wall (2.8, fy, -6.75)
	_st_add_box(st_int, Vector3(2.8, fy + 0.42, -6.75), Vector3(2.40, 0.84, 0.88), c_steel_dk)
	_st_add_box(st_int, Vector3(2.8, fy + 0.86, -6.75), Vector3(2.48, 0.06, 0.94), c_wood_lt)
	# Twin stacked HF/VHF naval radio transceivers + handset + desk microphone
	_st_add_box(st_int, Vector3(2.15, fy + 1.12, -6.88), Vector3(0.76, 0.44, 0.42), c_steel_dk)
	_st_add_box(st_int, Vector3(3.35, fy + 1.12, -6.88), Vector3(0.76, 0.44, 0.42), c_steel_dk)
	_st_add_box(st_green, Vector3(2.15, fy + 1.16, -6.66), Vector3(0.48, 0.14, 0.02), Color(0.16, 1.0, 0.48))
	_st_add_box(st_green, Vector3(3.35, fy + 1.16, -6.66), Vector3(0.48, 0.14, 0.02), Color(0.16, 1.0, 0.48))
	_st_add_cyl(st_int, Vector3(2.78, fy + 0.98, -6.58), 0.02, 0.05, 0.22, c_steel_lt, 8)
	_add_collider_box(cab_col, Vector3(2.8, fy + 0.60, -6.75), Vector3(2.48, 1.20, 0.94))

	# 1C. Southern Continental Shelf Wall Chart on Partition Wall East Face (1 DC, culled > 42m!)
	var chart_holder := Node3D.new()
	chart_holder.name = "DK1ContinentalShelfChart"
	chart_holder.set_meta("no_batch", true)
	chart_holder.position = Vector3(-0.34, fy + 1.72, -4.65)
	add_child(chart_holder)
	_st_add_box(st_int, Vector3(-0.36, fy + 1.72, -4.65), Vector3(0.05, 1.66, 2.66), c_wood)
	var chart_mi := WorldBuilderUtils.add_sign_panel(
		chart_holder,
		Vector3(0.01, 0.0, 0.0),
		Vector2(2.50, 1.52),
		"interiors/military/art_tactical_east_sea_map.png",
		PI * 0.5,
		false
	)
	chart_mi.visibility_range_end = 42.0
	chart_mi.visibility_range_end_margin = 6.0
	chart_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	# 1D. Dignified Small Bronze Ho Chi Minh Bust Shrine on Partition Wall East Face (0.04, fy, -2.05)
	_st_add_box(st_int, Vector3(-0.34, fy + 1.80, -2.05), Vector3(0.05, 1.65, 1.24), c_crimson)
	_st_add_box(st_int, Vector3(-0.31, fy + 2.48, -2.05), Vector3(0.04, 0.08, 1.18), c_gold)
	# Mahogany shrine pedestal
	_st_add_box(st_int, Vector3(0.02, fy + 0.56, -2.05), Vector3(0.62, 1.12, 0.96), c_wood)
	_st_add_box(st_int, Vector3(0.02, fy + 1.15, -2.05), Vector3(0.68, 0.06, 1.04), c_gold)
	# Sculpted bronze bust (plinth + shoulders + chest + head) & small golden incense bowl
	_st_add_box(st_int, Vector3(-0.04, fy + 1.24, -2.05), Vector3(0.24, 0.14, 0.28), c_bronze)
	_st_add_box(st_int, Vector3(-0.04, fy + 1.40, -2.05), Vector3(0.18, 0.22, 0.34), c_bronze)
	_st_add_cyl(st_int, Vector3(-0.04, fy + 1.61, -2.05), 0.10, 0.11, 0.22, c_bronze, 10)
	_st_add_cyl(st_int, Vector3(0.18, fy + 1.24, -2.05), 0.09, 0.07, 0.11, c_gold, 10)
	_add_collider_box(cab_col, Vector3(0.02, fy + 0.65, -2.05), Vector3(0.70, 1.30, 1.04))

	# 1E. Duty Logbook & Guestbook Desk at (1.75, fy, 2.25)
	_st_add_box(st_int, Vector3(1.75, fy + 0.76, 2.25), Vector3(1.55, 0.07, 0.88), c_wood_lt)
	for lx: float in [1.05, 2.45]:
		for lz: float in [1.88, 2.62]:
			_st_add_box(st_int, Vector3(lx, fy + 0.38, lz), Vector3(0.07, 0.76, 0.07), c_wood)
	# Open Duty Logbook / Guestbook ledger + golden pen stand on desk
	_st_add_box(st_int, Vector3(1.75, fy + 0.81, 2.22), Vector3(0.46, 0.03, 0.34), c_crimson)
	_st_add_box(st_int, Vector3(1.75, fy + 0.83, 2.22), Vector3(0.42, 0.02, 0.30), c_ceramic)
	_st_add_cyl(st_int, Vector3(2.22, fy + 0.87, 2.08), 0.04, 0.045, 0.14, c_gold, 8)
	_add_collider_box(cab_col, Vector3(1.75, fy + 0.42, 2.25), Vector3(1.55, 0.84, 0.88))

	# 1F. Lifejacket & Rifle Locker against Partition Wall East Face (0.04, fy, 2.85)
	_st_add_box(st_int, Vector3(0.02, fy + 0.98, 2.85), Vector3(0.58, 1.96, 1.76), c_steel_dk)
	# 4 bright orange naval lifejackets racked neatly on top shelf
	for ji in range(4):
		_st_add_box(st_int, Vector3(0.14, fy + 1.48, 2.28 + float(ji) * 0.38), Vector3(0.32, 0.38, 0.24), c_orange)
	# Vertical stored rifle rack slots in lower locker bay
	for ri in range(4):
		_st_add_cyl(st_int, Vector3(0.16, fy + 0.56, 2.28 + float(ri) * 0.36), 0.025, 0.032, 0.98, c_wood, 6)
	_add_collider_box(cab_col, Vector3(0.02, fy + 0.98, 2.85), Vector3(0.62, 1.96, 1.76))

	# ==========================================================================
	# ROOM 2: PHÒNG SINH HOẠT CHIẾN SĨ (West: x in [-8.88, -0.62])
	# ==========================================================================
	# 2A. 3 Double-Tier Steel Bunk Beds with Neat Folded Square Army Blankets
	_st_add_bunk_bed(st_int, cab_col, Vector3(-6.9, fy, -6.1), 0.0, c_steel_dk, c_mattress, c_olive)
	_st_add_bunk_bed(st_int, cab_col, Vector3(-3.7, fy, -6.1), 0.0, c_steel_dk, c_mattress, c_olive)
	_st_add_bunk_bed(st_int, cab_col, Vector3(-7.9, fy, -2.0), PI * 0.5, c_steel_dk, c_mattress, c_olive)

	# 2B. Mess Table (ceramic teapot, cups & plate of fresh garden greens) + 2 Benches at (-4.3, fy, 1.25)
	_st_add_box(st_int, Vector3(-4.3, fy + 0.76, 1.25), Vector3(2.15, 0.07, 1.02), c_wood_lt)
	for tx: float in [-5.25, -3.35]:
		for tz: float in [0.84, 1.66]:
			_st_add_box(st_int, Vector3(tx, fy + 0.38, tz), Vector3(0.07, 0.76, 0.07), c_wood)
	# Side benches
	for bz: float in [0.34, 2.16]:
		_st_add_box(st_int, Vector3(-4.3, fy + 0.44, bz), Vector3(1.85, 0.06, 0.34), c_wood)
		_st_add_box(st_int, Vector3(-5.05, fy + 0.22, bz), Vector3(0.07, 0.44, 0.30), c_steel_dk)
		_st_add_box(st_int, Vector3(-3.55, fy + 0.22, bz), Vector3(0.07, 0.44, 0.30), c_steel_dk)
	# Ceramic teapot + 4 cups + plate of fresh hydroponic greens on mess table!
	_st_add_cyl(st_int, Vector3(-4.72, fy + 0.88, 1.22), 0.09, 0.11, 0.16, c_ceramic, 10)
	_st_add_cyl(st_int, Vector3(-4.72, fy + 0.97, 1.22), 0.04, 0.05, 0.04, c_wall_trim, 8)
	for ci in range(4):
		var ca := float(ci) * PI * 0.5 + 0.4
		_st_add_cyl(st_int, Vector3(-4.72 + cos(ca) * 0.24, fy + 0.83, 1.22 + sin(ca) * 0.20), 0.036, 0.028, 0.07, c_ceramic, 8)
	# Ceramic platter piled with lush fresh hydroponic garden greens
	_st_add_cyl(st_int, Vector3(-3.92, fy + 0.81, 1.26), 0.24, 0.20, 0.04, c_ceramic, 12)
	_st_add_cyl(st_int, Vector3(-3.92, fy + 0.86, 1.26), 0.18, 0.21, 0.09, c_green_veg, 10)
	_st_add_cyl(st_int, Vector3(-3.86, fy + 0.90, 1.22), 0.11, 0.14, 0.07, Color(0.32, 0.72, 0.28), 8)
	_add_collider_box(cab_col, Vector3(-4.3, fy + 0.42, 1.25), Vector3(2.15, 0.84, 1.02))

	# 2C. Bookshelf stocked with neat rows of books on Partition Wall West Face (-0.95, fy, -5.1)
	_st_add_box(st_int, Vector3(-0.92, fy + 0.96, -5.1), Vector3(0.46, 1.92, 1.65), c_wood)
	var book_cols: Array[Color] = [c_crimson, c_wall_trim, c_olive, c_gold, c_orange]
	for sh in range(4):
		var sy := fy + 0.34 + float(sh) * 0.42
		_st_add_box(st_int, Vector3(-0.92, sy, -5.1), Vector3(0.42, 0.04, 1.56), c_wood_lt)
		for bi in range(5):
			_st_add_box(st_int, Vector3(-0.98, sy + 0.16, -5.66 + float(bi) * 0.28), Vector3(0.24, 0.26, 0.22), book_cols[(sh + bi) % book_cols.size()])
	_add_collider_box(cab_col, Vector3(-0.92, fy + 0.96, -5.1), Vector3(0.48, 1.92, 1.65))

	# 2D. Acoustic Guitar leaning naturally by Partition Wall West Face (-0.94, fy, 2.45)
	_st_add_cyl(st_int, Vector3(-0.96, fy + 0.24, 2.45), 0.18, 0.18, 0.10, c_wood_lt, 12, Vector3(0.0, 0.0, PI * 0.5 - 0.18))
	_st_add_cyl(st_int, Vector3(-0.92, fy + 0.48, 2.45), 0.13, 0.13, 0.09, c_wood_lt, 12, Vector3(0.0, 0.0, PI * 0.5 - 0.18))
	_st_add_box(st_int, Vector3(-0.84, fy + 0.80, 2.45), Vector3(0.035, 0.54, 0.06), c_wood, Vector3(0.0, 0.0, -0.18))

	# 2E. Compact Stainless Galley Counter along South-West corner (-7.1, fy, 3.72)
	_st_add_box(st_int, Vector3(-7.1, fy + 0.44, 3.72), Vector3(2.60, 0.88, 0.74), c_steel_lt)
	_st_add_box(st_int, Vector3(-7.1, fy + 0.90, 3.72), Vector3(2.66, 0.06, 0.78), c_steel_dk)
	# Sink basin, stainless kettle & induction cooktop
	_st_add_box(st_int, Vector3(-7.85, fy + 0.94, 3.72), Vector3(0.56, 0.04, 0.46), c_steel_lt)
	_st_add_cyl(st_int, Vector3(-6.45, fy + 1.04, 3.70), 0.11, 0.13, 0.20, c_steel_lt, 10)
	_st_add_box(st_int, Vector3(-7.05, fy + 0.94, 3.72), Vector3(0.54, 0.03, 0.44), Color(0.14, 0.16, 0.18))
	_add_collider_box(cab_col, Vector3(-7.1, fy + 0.45, 3.72), Vector3(2.66, 0.90, 0.78))

	# Exterior Briefing Lectern near South Door (2.8, 12.0, 6.2) & Sea-View Tea Bench (9.8, 12.0, 8.8)
	_st_add_box(st_arch, Vector3(2.8, WORKING_DECK_Y + 0.55, 6.2), Vector3(0.62, 1.10, 0.44), c_wall_trim)
	_st_add_box(st_arch, Vector3(2.8, WORKING_DECK_Y + 1.12, 6.2), Vector3(0.72, 0.08, 0.52), c_wood_lt, Vector3(0.18, 0.0, 0.0))
	# Sea-view wooden tea bench for Sit & Chill anchor (seat_height = 0.45, facing SE yaw = -PI*0.75)
	_st_add_box(st_arch, Vector3(9.8, WORKING_DECK_Y + 0.42, 8.8), Vector3(1.55, 0.07, 0.50), c_wood_lt, Vector3(0.0, -PI * 0.75, 0.0))
	_st_add_box(st_arch, Vector3(9.62, WORKING_DECK_Y + 0.74, 8.62), Vector3(1.55, 0.48, 0.07), c_wood, Vector3(0.0, -PI * 0.75, 0.0))
	_st_add_box(st_arch, Vector3(9.8, WORKING_DECK_Y + 0.21, 8.8), Vector3(1.25, 0.42, 0.36), c_steel_dk, Vector3(0.0, -PI * 0.75, 0.0))
	# Companion low side tea table placed to left of bench (11.2, 12.0, 8.2 — leaves stand-up path 100% clear!)
	_st_add_cyl(st_arch, Vector3(11.2, WORKING_DECK_Y + 0.52, 8.2), 0.38, 0.38, 0.05, c_wood_lt, 12)
	_st_add_cyl(st_arch, Vector3(11.2, WORKING_DECK_Y + 0.26, 8.2), 0.06, 0.16, 0.52, c_steel_dk, 8)
	_st_add_cyl(st_arch, Vector3(11.2, WORKING_DECK_Y + 0.62, 8.2), 0.07, 0.09, 0.14, c_ceramic, 10)


# ==============================================================================
# 4. BLOCK B: SALT-SHIELDED HYDROPONIC GARDEN, SOLAR ARRAY, WIND TURBINES & CRANE
# ==============================================================================
func _build_block_b_tech_and_garden(st_arch: SurfaceTool, st_glass: SurfaceTool) -> void:
	var bb_col := Node3D.new()
	bb_col.name = "BlockBEquipmentColliders"
	add_child(bb_col)

	var dy := WORKING_DECK_Y
	var c_pipe := Color(0.76, 0.79, 0.82)
	var c_bed := Color(0.32, 0.36, 0.40)
	var c_soil := Color(0.28, 0.20, 0.14)
	var c_veg_a := Color(0.20, 0.58, 0.24)
	var c_veg_b := Color(0.30, 0.68, 0.28)
	var c_tank_blue := Color(0.14, 0.44, 0.74)
	var c_solar := Color(0.10, 0.18, 0.34)
	var c_crane_y := Color(0.88, 0.68, 0.14)
	var c_steel_dk := Color(0.20, 0.24, 0.30)
	var c_white := Color(0.88, 0.90, 0.92)
	var c_shade_net := Color(0.14, 0.44, 0.26, 0.46)

	# --- 4A. Salt-Shielded Hydroponic Vegetable Garden (West Half: x in [-7.2, -2.2], z in [-35.2, -24.4]) ---
	# Galvanized salt-shield shade-net canopy frame (height 2.85m, open on East aisle x = -2.2!)
	for px: float in [-7.1, -4.65, -2.2]:
		for pz: float in [-35.0, -29.8, -24.6]:
			_st_add_cyl(st_arch, Vector3(px, dy + 1.42, pz), 0.045, 0.055, 2.84, c_pipe, 6)
	for pz: float in [-35.0, -29.8, -24.6]:
		_st_add_box(st_arch, Vector3(-4.65, dy + 2.84, pz), Vector3(5.0, 0.07, 0.07), c_pipe)
	for px: float in [-7.1, -2.2]:
		_st_add_box(st_arch, Vector3(px, dy + 2.84, -29.8), Vector3(0.07, 0.07, 10.5), c_pipe)
	# Translucent green shade-net canopy roof & West salt-wind screen
	_st_add_box(st_glass, Vector3(-4.65, dy + 2.87, -29.8), Vector3(5.05, 0.04, 10.55), c_shade_net)
	_st_add_box(st_glass, Vector3(-7.14, dy + 1.65, -29.8), Vector3(0.04, 2.20, 10.50), c_shade_net)

	# 6 Lush Raised Green Hydroponic Vegetable Beds (2 cols x 3 rows) + PVC drip headers
	var bed_xs: Array[float] = [-5.85, -3.45]
	var bed_zs: Array[float] = [-26.2, -29.8, -33.4]
	for bx: float in bed_xs:
		for bz: float in bed_zs:
			# Raised galvanized trough + legs
			_st_add_box(st_arch, Vector3(bx, dy + 0.72, bz), Vector3(1.62, 0.34, 2.65), c_bed)
			_st_add_box(st_arch, Vector3(bx, dy + 0.88, bz), Vector3(1.50, 0.08, 2.52), c_soil)
			for lx: float in [-0.72, 0.72]:
				for lz: float in [-1.18, 1.18]:
					_st_add_box(st_arch, Vector3(bx + lx, dy + 0.28, bz + lz), Vector3(0.08, 0.56, 0.08), c_steel_dk)
			# Lush leafy rau muong / cai xanh hydroponic crop rows
			for cr in range(4):
				var cz := bz - 0.90 + float(cr) * 0.60
				_st_add_box(st_arch, Vector3(bx - 0.34, dy + 1.02, cz), Vector3(0.56, 0.24, 0.44), c_veg_a)
				_st_add_box(st_arch, Vector3(bx + 0.34, dy + 1.04, cz), Vector3(0.56, 0.28, 0.44), c_veg_b)
			# White PVC hydroponic nutrient pipe along bed rim
			_st_add_cyl(st_arch, Vector3(bx, dy + 0.94, bz), 0.03, 0.03, 2.55, c_white, 6, Vector3(PI * 0.5, 0.0, 0.0))
			_add_collider_box(bb_col, Vector3(bx, dy + 0.52, bz), Vector3(1.65, 1.04, 2.68))

	# 2 Blue Freshwater Storage Tanks at NW Block B (-6.1, -36.5) & (-3.7, -36.5)
	for tx: float in [-6.1, -3.7]:
		_st_add_cyl(st_arch, Vector3(tx, dy + 1.15, -36.5), 0.86, 0.88, 2.30, c_tank_blue, 12)
		_st_add_cyl(st_arch, Vector3(tx, dy + 2.34, -36.5), 0.32, 0.32, 0.14, c_white, 8)
		_add_collider_box(bb_col, Vector3(tx, dy + 1.15, -36.5), Vector3(1.76, 2.30, 1.76))
	_st_add_cyl(st_arch, Vector3(-4.9, dy + 2.15, -36.5), 0.05, 0.05, 2.4, c_pipe, 6, Vector3(0.0, 0.0, PI * 0.5))

	# --- 4B. Tilted Solar Panel Array on NE Quadrant (x in [2.6, 6.8], z in [-34.6, -28.4]) ---
	for sr in range(2):
		var sx := 3.6 + float(sr) * 2.5
		for sc in range(3):
			var sz := -33.8 + float(sc) * 2.4
			_st_add_cyl(st_arch, Vector3(sx, dy + 0.55, sz), 0.07, 0.09, 1.10, c_steel_dk, 6)
			_st_add_box(st_arch, Vector3(sx, dy + 1.12, sz), Vector3(2.05, 0.08, 1.85), c_pipe, Vector3(0.32, 0.0, 0.0))
			_st_add_box(st_arch, Vector3(sx, dy + 1.16, sz), Vector3(1.94, 0.05, 1.74), c_solar, Vector3(0.32, 0.0, 0.0))
	_add_collider_box(bb_col, Vector3(4.85, dy + 0.72, -31.4), Vector3(4.6, 1.44, 6.6))

	# --- 4C. 2 Wind Turbine Tapered Towers on North Edge of Block B (Hubs built as animated pivots!) ---
	for wt_pos: Vector3 in [Vector3(2.8, dy, -36.6), Vector3(6.6, dy, -36.6)]:
		_st_add_cyl(st_arch, wt_pos + Vector3(0.0, 3.85, 0.0), 0.16, 0.30, 7.70, c_white, 10)
		_st_add_box(st_arch, wt_pos + Vector3(0.0, 7.82, -0.18), Vector3(0.42, 0.44, 1.18), c_white)
		_add_collider_box(bb_col, wt_pos + Vector3(0.0, 1.2, 0.0), Vector3(0.70, 2.4, 0.70))

	# --- 4D. Yellow Maritime Cargo Jib Crane on SE Block B (6.2, dy, -24.2) reaching out East over sea! ---
	var cr_base := Vector3(6.2, dy, -24.2)
	_st_add_cyl(st_arch, cr_base + Vector3(0.0, 1.15, 0.0), 0.58, 0.74, 2.30, c_crane_y, 10)
	_st_add_box(st_arch, cr_base + Vector3(0.0, 2.65, 0.0), Vector3(1.65, 1.25, 1.55), c_crane_y)
	_st_add_box(st_arch, cr_base + Vector3(0.65, 2.75, 0.0), Vector3(0.45, 0.68, 1.10), c_steel_dk)
	# Angled yellow boom extending East (+X) out over open ocean
	var boom_a := cr_base + Vector3(0.55, 2.95, 0.0)
	var boom_b := cr_base + Vector3(6.85, 7.10, 0.0)
	_st_add_strut(st_arch, boom_a, boom_b, 0.24, c_crane_y, 8)
	_st_add_strut(st_arch, cr_base + Vector3(0.25, 3.35, 0.0), boom_b, 0.045, c_steel_dk, 6)
	# Steel hoist cable & yellow hook block suspended over water
	_st_add_strut(st_arch, boom_b, boom_b + Vector3(0.0, -5.8, 0.0), 0.032, c_steel_dk, 6)
	_st_add_box(st_arch, boom_b + Vector3(0.0, -6.05, 0.0), Vector3(0.38, 0.46, 0.34), c_crane_y)
	_add_collider_box(bb_col, cr_base + Vector3(0.0, 1.6, 0.0), Vector3(1.8, 3.2, 1.8))


# ==============================================================================
# 5. HELIPAD DECK (22m x 22m, Y = 17.5m) & SMOOTH 2-FLIGHT SOUTH STAIRCASE
# ==============================================================================
func _build_helipad_and_south_stairs(st_arch: SurfaceTool, st_green: SurfaceTool, st_red: SurfaceTool) -> void:
	var hpad := Node3D.new()
	hpad.name = "HelipadAndSouthStairs"
	add_child(hpad)

	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_rwy := WorldBuilderUtils.get_mat("runway_asphalt")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")

	var c_yellow := Color(0.88, 0.70, 0.14)
	var c_white := Color(0.84, 0.85, 0.84)
	var c_net := Color(0.28, 0.36, 0.46)
	var c_rwy_ring := Color(0.22, 0.24, 0.27)
	var c_green := Color(0.16, 1.0, 0.46)
	var c_red := Color(1.0, 0.18, 0.12)

	# 4 Support columns cleanly outside cabin footprint (at +/-10.2m) + under-helipad steel lattice beams
	for sx: float in [-10.2, 10.2]:
		for sz: float in [-10.2, 10.2]:
			WorldBuilderUtils.add_cylinder(hpad, Vector3(sx, WORKING_DECK_Y + 2.5, sz), 0.36, 0.42, 5.0, m_steel, true, false, 10)
	for bx: float in [-9.2, 0.0, 9.2]:
		WorldBuilderUtils.add_box(hpad, Vector3(bx, HELIPAD_DECK_Y - 0.65, 0.0), Vector3(0.45, 0.55, 21.0), m_steel, false, false)
	for bz: float in [-9.2, 0.0, 9.2]:
		WorldBuilderUtils.add_box(hpad, Vector3(0.0, HELIPAD_DECK_Y - 0.65, bz), Vector3(21.0, 0.55, 0.45), m_steel, false, false)

	# Main Walkable Helipad Deck (22.0m x 22.0m, top strictly at Y = 17.50m, Layer 1 collider!)
	WorldBuilderUtils.add_box(hpad, Vector3(0.0, HELIPAD_DECK_Y - 0.22, 0.0), Vector3(22.0, 0.44, 22.0), m_rwy, true, false, "DK1HelipadFloor")

	# Bold Yellow Helipad Circle + Crisp Yellow 'H' centered at (0, 17.5, 0)
	_st_add_cyl(st_arch, Vector3(0.0, HELIPAD_DECK_Y + 0.012, 0.0), 8.6, 8.6, 0.02, c_yellow, 28)
	_st_add_cyl(st_arch, Vector3(0.0, HELIPAD_DECK_Y + 0.018, 0.0), 7.85, 7.85, 0.02, c_rwy_ring, 28)
	_st_add_box(st_arch, Vector3(-2.35, HELIPAD_DECK_Y + 0.028, 0.0), Vector3(1.05, 0.02, 7.2), c_yellow)
	_st_add_box(st_arch, Vector3( 2.35, HELIPAD_DECK_Y + 0.028, 0.0), Vector3(1.05, 0.02, 7.2), c_yellow)
	_st_add_box(st_arch, Vector3( 0.0,  HELIPAD_DECK_Y + 0.028, 0.0), Vector3(5.2, 0.02, 1.05), c_yellow)

	# Outward-angled perimeter safety netting ledges (East side trimmed to 1.05m -> outer lip x=+12.03m, leaving open drop shaft x in [12.05..13.78] for VN-8618 hover-sling!)
	_st_add_box(st_arch, Vector3(0.0, HELIPAD_DECK_Y - 0.05, -11.75), Vector3(22.4, 0.08, 1.5), c_net, Vector3(0.22, 0.0, 0.0))
	_st_add_box(st_arch, Vector3(-11.75, HELIPAD_DECK_Y - 0.05, 0.0), Vector3(1.5, 0.08, 22.4), c_net, Vector3(0.0, 0.0, -0.22))
	_st_add_box(st_arch, Vector3( 11.52, HELIPAD_DECK_Y - 0.04, 0.0), Vector3(1.05, 0.08, 22.4), c_net, Vector3(0.0, 0.0,  0.22))
	# [H9] South helipad safety netting trimmed to x in [-11.2, +1.8] (stops cleanly before Flight 2 stairs at x=+2.0!)
	_st_add_box(st_arch, Vector3(-4.7, HELIPAD_DECK_Y - 0.05,  11.75), Vector3(13.0, 0.08, 1.5), c_net, Vector3(-0.22, 0.0, 0.0))

	# Low perimeter safety curbs (leaving SE stair entry x in [7.2, 10.6], z = +11.0 OPEN!)
	_st_add_box(st_arch, Vector3(0.0, HELIPAD_DECK_Y + 0.14, -10.92), Vector3(22.0, 0.28, 0.18), c_yellow)
	_st_add_box(st_arch, Vector3(-10.92, HELIPAD_DECK_Y + 0.14, 0.0), Vector3(0.18, 0.28, 22.0), c_yellow)
	_st_add_box(st_arch, Vector3( 10.92, HELIPAD_DECK_Y + 0.14, 0.0), Vector3(0.18, 0.28, 22.0), c_yellow)
	_st_add_box(st_arch, Vector3(-2.0, HELIPAD_DECK_Y + 0.14, 10.92), Vector3(18.0, 0.28, 0.18), c_yellow)
	_add_collider_box(hpad, Vector3(0.0, HELIPAD_DECK_Y + 0.14, -10.92), Vector3(22.0, 0.28, 0.18))
	_add_collider_box(hpad, Vector3(-10.92, HELIPAD_DECK_Y + 0.14, 0.0), Vector3(0.18, 0.28, 22.0))
	_add_collider_box(hpad, Vector3( 10.92, HELIPAD_DECK_Y + 0.14, 0.0), Vector3(0.18, 0.28, 22.0))
	_add_collider_box(hpad, Vector3(-2.0, HELIPAD_DECK_Y + 0.14, 10.92), Vector3(18.0, 0.28, 0.18))

	# 12 Green Emissive Helipad Perimeter Lights merged into st_green (0 dynamic lights!)
	for ofs: float in [-9.6, 0.0, 9.6]:
		_st_add_cyl(st_green, Vector3(ofs, HELIPAD_DECK_Y + 0.10, -10.5), 0.16, 0.20, 0.18, c_green, 8)
		_st_add_cyl(st_green, Vector3(ofs, HELIPAD_DECK_Y + 0.10,  10.5), 0.16, 0.20, 0.18, c_green, 8)
	for ofs: float in [-5.2, 5.2]:
		_st_add_cyl(st_green, Vector3(-10.5, HELIPAD_DECK_Y + 0.10, ofs), 0.16, 0.20, 0.18, c_green, 8)
		_st_add_cyl(st_green, Vector3( 10.5, HELIPAD_DECK_Y + 0.10, ofs), 0.16, 0.20, 0.18, c_green, 8)

	# 4 Red Corner Aviation Obstruction Strobes merged into st_red (1 DC total!)
	for cx: float in [-11.0, 11.0]:
		for cz: float in [-11.0, 11.0]:
			_st_add_sphere(st_red, Vector3(cx, HELIPAD_DECK_Y + 0.34, cz), 0.22, c_red, 8, 5)

	# Smooth Walkable 2-Flight South Staircase connecting Y = 12.0m <-> Y = 17.5m (exact flush landing transitions, 0 vertical lip!)
	var mid_y := (WORKING_DECK_Y + HELIPAD_DECK_Y) * 0.5
	# Flight 1: (-8.20, 12.0, 12.2) -> (-0.40, 14.75, 12.2) meeting Mid-Landing West face strictly at x = -0.40!
	_add_flush_stair_ramp(hpad, Vector3(-8.20, WORKING_DECK_Y, 12.2), Vector3(-0.40, mid_y, 12.2), 2.2, m_dark, 0.24)
	# Mid-Landing: x in [-0.40, +2.00] (width = 2.40, depth = 2.50 -> stays in major batch, center = +0.80)
	WorldBuilderUtils.add_box(hpad, Vector3(0.80, mid_y - 0.16, 12.2), Vector3(2.40, 0.32, 2.50), m_dark, true, false, "DK1SouthMidLanding")
	# Flight 2: (+2.00, 14.75, 12.2) -> (+7.60, 17.50, 12.2) (26.15 deg slope!) meeting Upper Entry Landing West face strictly at x = +7.60!
	_add_flush_stair_ramp(hpad, Vector3(2.00, mid_y, 12.2), Vector3(7.60, HELIPAD_DECK_Y, 12.2), 2.2, m_dark, 0.24)
	# Upper Entry Bridge: x in [+7.60, +10.50] (width = 2.90, center = +9.05), seamlessly connects stair top onto Helipad SE opening!
	WorldBuilderUtils.add_box(hpad, Vector3(9.05, HELIPAD_DECK_Y - 0.16, 11.80), Vector3(2.90, 0.32, 3.00), m_dark, true, false, "DK1HelipadEntryLanding")
	WorldBuilderUtils.add_cylinder(hpad, Vector3(0.80, WORKING_DECK_Y + 1.35, 12.2), 0.18, 0.22, 2.7, m_steel, true, false, 8)
	WorldBuilderUtils.add_cylinder(hpad, Vector3(9.05, WORKING_DECK_Y + 2.75, 12.2), 0.18, 0.22, 5.5, m_steel, true, false, 8)

	var rail_z := 13.32
	_add_railing_span(hpad, st_arch, Vector3(-8.20, WORKING_DECK_Y, rail_z), Vector3(-0.40, mid_y, rail_z), 5, c_white, c_yellow)
	_add_railing_span(hpad, st_arch, Vector3(-0.40, mid_y, rail_z), Vector3(2.00, mid_y, rail_z), 2, c_white, c_yellow)
	_add_railing_span(hpad, st_arch, Vector3(2.00, mid_y, rail_z), Vector3(7.60, HELIPAD_DECK_Y, rail_z), 4, c_white, c_yellow)
	_add_railing_span(hpad, st_arch, Vector3(7.60, HELIPAD_DECK_Y, rail_z), Vector3(10.48, HELIPAD_DECK_Y, rail_z), 2, c_white, c_yellow)
	_add_railing_span(hpad, st_arch, Vector3(10.48, HELIPAD_DECK_Y, rail_z), Vector3(10.48, HELIPAD_DECK_Y, 11.00), 2, c_white, c_yellow)
	_add_railing_span(hpad, st_arch, Vector3(2.00, mid_y, 11.12), Vector3(7.45, HELIPAD_DECK_Y, 11.12), 4, c_white, c_yellow)

	# Radar Mast (NW corner -12.4, -12.4) & Flagpole Shaft (NE corner 12.6, -12.8 — clear of East hover-sling!)
	_st_add_cyl(st_arch, Vector3(-12.4, WORKING_DECK_Y + 5.2, -12.4), 0.16, 0.24, 10.4, c_white, 10)
	_add_collider_box(hpad, Vector3(-12.4, WORKING_DECK_Y + 2.0, -12.4), Vector3(0.55, 4.0, 0.55))
	_st_add_cyl(st_arch, Vector3(12.6, WORKING_DECK_Y + 6.75, -12.8), 0.09, 0.18, 13.5, c_white, 10)
	_st_add_cyl(st_arch, Vector3(12.6, WORKING_DECK_Y + 13.6, -12.8), 0.18, 0.18, 0.22, Color(0.88, 0.72, 0.20), 10)
	_add_collider_box(hpad, Vector3(12.6, WORKING_DECK_Y + 2.0, -12.8), Vector3(0.45, 4.0, 0.45))


# ==============================================================================
# 6. ANIMATED PIVOTS (RADAR, FLAG, 2 WIND TURBINES, PPI SWEEP)
# ==============================================================================
func _build_animated_pivots() -> void:
	var c_white := Color(0.90, 0.91, 0.92)
	var c_steel := Color(0.32, 0.38, 0.46)
	var c_red_tip := Color(0.80, 0.16, 0.14)

	# 1. Spinning X-Band Marine Radar on NW mast (1 DC)
	var rad_pivot := Node3D.new()
	rad_pivot.name = "DK1MarineRadar"
	rad_pivot.set_meta("no_batch", true)
	rad_pivot.position = Vector3(-12.4, WORKING_DECK_Y + 10.55, -12.4)
	add_child(rad_pivot)
	var st_rad := SurfaceTool.new()
	st_rad.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_box(st_rad, Vector3.ZERO, Vector3(2.7, 0.28, 0.26), c_white)
	_st_add_box(st_rad, Vector3(0.0, -0.25, 0.0), Vector3(0.42, 0.36, 0.42), c_steel)
	var rad_mi := MeshInstance3D.new()
	rad_mi.name = "RadarScannerMesh"
	rad_mi.mesh = _commit_vc_mesh(st_rad, 0.72, 0.10, 0.24)
	rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad_pivot.add_child(rad_mi)
	_dk1_radar = rad_pivot

	# 2. Soaring Vietnam National Flag on NE Flagpole (1 DC)
	var f_pivot := Node3D.new()
	f_pivot.name = "DK1FlagCloth"
	f_pivot.set_meta("no_batch", true)
	f_pivot.position = Vector3(12.6, WORKING_DECK_Y + 12.1, -12.8)
	add_child(f_pivot)
	WorldBuilderUtils.add_vietnam_flag(f_pivot, Vector3(1.85, 0.0, 0.0), 3.6, 2.4, false)
	_flag_cloth = f_pivot

	# 3. 2 Animated 3-Blade Wind Turbine Hubs on Block B (2 DC, live wind-driven spin!)
	var turbine_hub_positions: Array[Vector3] = [
		Vector3(2.8, WORKING_DECK_Y + 7.82, -36.02),
		Vector3(6.6, WORKING_DECK_Y + 7.82, -36.02),
	]
	var blade_mesh: ArrayMesh = null
	for ti in range(turbine_hub_positions.size()):
		if blade_mesh == null:
			var st_tb := SurfaceTool.new()
			st_tb.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st_add_cyl(st_tb, Vector3(0.0, 0.0, 0.14), 0.12, 0.24, 0.42, c_white, 10, Vector3(PI * 0.5, 0.0, 0.0))
			for bi in range(3):
				var ang := (float(bi) / 3.0) * TAU
				var bx := cos(ang) * 1.18
				var by := sin(ang) * 1.18
				_st_add_box(st_tb, Vector3(bx, by, 0.04), Vector3(2.25, 0.18, 0.05), c_white, Vector3(0.0, 0.16, ang))
				var tx := cos(ang) * 2.18
				var ty := sin(ang) * 2.18
				_st_add_box(st_tb, Vector3(tx, ty, 0.04), Vector3(0.32, 0.15, 0.055), c_red_tip, Vector3(0.0, 0.16, ang))
			blade_mesh = _commit_vc_mesh(st_tb, 0.74, 0.06, 0.22)

		var hub := Node3D.new()
		hub.name = "DK1WindTurbineHub_%d" % ti
		hub.set_meta("no_batch", true)
		hub.position = turbine_hub_positions[ti]
		hub.rotation.z = float(ti) * 1.1
		add_child(hub)
		var hmi := MeshInstance3D.new()
		hmi.mesh = blade_mesh
		hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hub.add_child(hmi)
		_wind_turbine_hubs.append(hub)

	# 4. Rotating Radar PPI Sweep Needle inside Room 1 (1 DC, culled > 28m, sweeps in YZ screen plane!)
	var sweep_pivot := Node3D.new()
	sweep_pivot.name = "DK1RadarPPISweep"
	sweep_pivot.set_meta("no_batch", true)
	sweep_pivot.position = Vector3(5.48, CABIN_FLOOR_Y + 1.18, -3.6)
	add_child(sweep_pivot)
	var smi := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.016, 0.22, 0.020)
	sbm.material = _green_emissive_mat
	smi.mesh = sbm
	smi.position = Vector3(0.0, 0.11, 0.0)
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smi.visibility_range_end = 28.0
	smi.visibility_range_end_margin = 4.0
	smi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	sweep_pivot.add_child(smi)
	_radar_ppi_sweep = sweep_pivot


# ==============================================================================
# 7. STRAPPED NAVAL RESUPPLY CARGO CRATES (TOGGLED BY DK1ResupplyHeli)
# ==============================================================================
func _build_resupply_cargo_crates() -> void:
	var holder := Node3D.new()
	holder.name = "DK1ResupplyCrates"
	holder.set_meta("no_batch", true)
	holder.position = RESUPPLY_CRATES_LOCAL
	holder.visible = false
	add_child(holder)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_pallet := Color(0.56, 0.40, 0.22)
	var c_olive := Color(0.24, 0.36, 0.22)
	var c_navy := Color(0.14, 0.30, 0.54)
	var c_strap := Color(0.92, 0.72, 0.16)
	var c_label := Color(0.94, 0.94, 0.90)
	var c_mail := Color(0.76, 0.16, 0.16)

	# Wooden cargo pallet base
	_st_add_box(st, Vector3(0.0, 0.07, 0.0), Vector3(1.85, 0.14, 2.35), c_pallet)
	# Crate 1 (Rations & Fresh Produce — olive military supply chest + yellow tie-down straps + stencil tag)
	_st_add_box(st, Vector3(0.0, 0.54, -0.56), Vector3(1.36, 0.80, 0.96), c_olive)
	_st_add_box(st, Vector3(0.0, 0.54, -0.56), Vector3(1.40, 0.84, 0.08), c_strap)
	_st_add_box(st, Vector3(0.0, 0.54, -0.56), Vector3(0.08, 0.84, 1.00), c_strap)
	_st_add_box(st, Vector3(-0.69, 0.60, -0.56), Vector3(0.02, 0.24, 0.42), c_label)
	# Crate 2 (Mainland Mail & Naval Logistics — navy blue strapped crate + crimson mail emblem)
	_st_add_box(st, Vector3(0.0, 0.50, 0.56), Vector3(1.32, 0.72, 0.92), c_navy)
	_st_add_box(st, Vector3(0.0, 0.50, 0.56), Vector3(1.36, 0.76, 0.08), c_strap)
	_st_add_box(st, Vector3(0.0, 0.50, 0.56), Vector3(0.08, 0.76, 0.96), c_strap)
	_st_add_box(st, Vector3(-0.67, 0.56, 0.56), Vector3(0.02, 0.22, 0.36), c_mail)

	var mi := MeshInstance3D.new()
	mi.name = "ResupplyCratesMesh"
	mi.mesh = _commit_vc_mesh(st, 0.78, 0.04, 0.20)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(1.85, 0.96, 2.35)
	col.shape = shp
	col.position = Vector3(0.0, 0.48, 0.0)
	col.disabled = true
	body.add_child(col)
	holder.add_child(body)

	_resupply_crates_node = holder
	_resupply_crates_col = col


# ==============================================================================
# 8. COMMIT CONSOLIDATED MESHES (ULTRA-LOW DRAW CALLS)
# ==============================================================================
func _commit_consolidated_meshes(
	st_arch: SurfaceTool,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	st_green: SurfaceTool,
	st_red: SurfaceTool
) -> void:
	# 1. Exterior Architecture, Cabin Shell, Railings, Block B Tech & Garden (1 DC!)
	var arch_mi := MeshInstance3D.new()
	arch_mi.name = "DK1_ArchAndTechMesh"
	arch_mi.set_meta("no_batch", true)
	arch_mi.mesh = _commit_vc_mesh(st_arch, 0.80, 0.08, 0.22)
	arch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arch_mi)

	# 2. Cabin 2-Room Interior Furnishings (1 DC, culled cleanly > 75m!)
	var int_mi := MeshInstance3D.new()
	int_mi.name = "DK1_InteriorFurnishingsMesh"
	int_mi.set_meta("no_batch", true)
	int_mi.mesh = _commit_vc_mesh(st_int, 0.78, 0.08, 0.22)
	int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	int_mi.visibility_range_end = 75.0
	int_mi.visibility_range_end_margin = 10.0
	int_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(int_mi)

	# 3. Translucent Panoramic Cabin Glass & Shade-Net Canopy (1 DC!)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.vertex_color_use_as_albedo = true
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass_mat.roughness = 0.22
	glass_mat.metallic = 0.12
	glass_mat.metallic_specular = 0.36
	var glass_mesh := st_glass.commit()
	if glass_mesh != null and glass_mesh.get_surface_count() > 0:
		glass_mesh.surface_set_material(0, glass_mat)
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "DK1_TranslucentGlassMesh"
	glass_mi.set_meta("no_batch", true)
	glass_mi.mesh = glass_mesh
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass_mi)

	# 4. Green Emissive Lights (Helipad perimeter + Room 1 PPI + Radio LEDs — 1 DC!)
	var green_mesh := st_green.commit()
	if green_mesh != null and green_mesh.get_surface_count() > 0:
		green_mesh.surface_set_material(0, _green_emissive_mat)
	var green_mi := MeshInstance3D.new()
	green_mi.name = "DK1_GreenEmissivesMesh"
	green_mi.set_meta("no_batch", true)
	green_mi.mesh = green_mesh
	green_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(green_mi)

	# 5. Flashing Red Corner Aviation Strobes (1 DC!)
	var red_mesh := st_red.commit()
	if red_mesh != null and red_mesh.get_surface_count() > 0:
		red_mesh.surface_set_material(0, _strobe_mat)
	var red_mi := MeshInstance3D.new()
	red_mi.name = "DK1_CornerStrobesMesh"
	red_mi.set_meta("no_batch", true)
	red_mi.mesh = red_mesh
	red_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(red_mi)


# ==============================================================================
# 9. 5 LIVING DK1 SOLDIERS (GROUP "dk1_soldiers", NO NAVMESH REQUIRED!)
# ==============================================================================
func _build_dk1_soldiers() -> void:
	var pal_officer := {
		"face_style": "male_tanned",
		"skin_tone": "tanned",
		"uniform_style": "ceremonial_white",
		"gear": "officer_k08",
		"shirt": Color(0.95, 0.96, 0.98),
		"trousers": Color(0.09, 0.16, 0.28),
		"shoes": Color(0.10, 0.11, 0.13),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.92, 0.76, 0.22),
		"hat": "peaked_cap",
		"hat_color": Color(0.96, 0.97, 0.99),
	}
	var pal_radar_off := {
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "navy_k82",
		"gear": "officer_k08",
		"shirt": Color(0.14, 0.24, 0.38),
		"trousers": Color(0.08, 0.14, 0.26),
		"shoes": Color(0.10, 0.11, 0.13),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.90, 0.76, 0.24),
		"short_sleeves": true,
		"hat": "field_cap",
		"hat_color": Color(0.10, 0.18, 0.32),
	}
	var pal_sailor := {
		"face_style": "male_tanned",
		"skin_tone": "tanned",
		"uniform_style": "sailor_stripe",
		"gear": "none",
		"shirt": Color.WHITE,
		"trousers": Color(0.10, 0.18, 0.32),
		"shoes": Color(0.10, 0.11, 0.13),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.16, 0.38, 0.66),
		"short_sleeves": true,
		"hat": "sailor_cap",
		"hat_color": Color(0.95, 0.96, 0.98),
	}
	var pal_logistics := {
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "navy_k82",
		"gear": "none",
		"shirt": Color(0.14, 0.24, 0.38),
		"trousers": Color(0.08, 0.14, 0.26),
		"shoes": Color(0.10, 0.11, 0.13),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.88, 0.72, 0.24),
		"short_sleeves": true,
		"hat": "field_cap",
		"hat_color": Color(0.10, 0.18, 0.32),
	}
	var pal_field := {
		"face_style": "male_deep",
		"skin_tone": "deep",
		"uniform_style": "marine_camo",
		"gear": "marine_rig",
		"shirt": Color(0.24, 0.36, 0.20),
		"trousers": Color(0.20, 0.30, 0.17),
		"shoes": Color(0.12, 0.11, 0.10),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.32, 0.38, 0.22),
		"short_sleeves": true,
		"hat": "helmet",
		"hat_color": Color(0.22, 0.32, 0.18),
	}

	var specs: Array[Dictionary] = [
		{
			"id": "le_van_hung",
			"name": "Đại úy Lê Văn Hùng",
			"role": "Chỉ huy trưởng DK1/15",
			"local_pos": Vector3(4.8, WORKING_DECK_Y + 0.02, 7.6),
			"yaw": -2.4,
			"activity": "idle",
			"prop": "clipboard",
			"auto_salute_radius": 8.0,
			"palette": pal_officer,
			"lines": PackedStringArray([
				"Báo cáo Thủ Trưởng! Toàn thể 5 cán bộ chiến sĩ DK1/15 vững tâm trực biển 24/7, sẵn sàng đón tàu và trực thăng tiếp tế!",
			]),
		},
		{
			"id": "nguyen_minh_quan",
			"name": "Thượng úy Nguyễn Minh Quân",
			"role": "Sĩ quan Trực Radar DK1",
			"local_pos": Vector3(4.35, CABIN_FLOOR_Y, -3.6),
			"yaw": -PI * 0.5,
			"activity": "type_radar",
			"prop": "none",
			"seat_height": 0.46,
			"palette": pal_radar_off,
			"lines": PackedStringArray([
				"Báo cáo Thủ Trưởng! Màn hình Radar X-band quét sạch 360 độ, đường truyền HF/VHF về Sở Chỉ Huy Trường Sa thông suốt 100%!",
				"Các tàu cá bà con hoạt động quanh thềm lục địa phía Nam đều nằm trong vùng theo dõi an toàn của trạm DK1/15!",
			]),
		},
		{
			"id": "tran_van_nam",
			"name": "Trung sĩ Trần Văn Nam",
			"role": "Chiến sĩ Cảnh giới",
			"local_pos": Vector3(-4.2, WORKING_DECK_Y + 0.02, 9.6),
			"yaw": PI,
			"activity": "idle",
			"prop": "rifle",
			"patrol_points": PackedVector3Array([
				Vector3(-6.4, WORKING_DECK_Y + 0.02, 9.6),
				Vector3(-1.8, WORKING_DECK_Y + 0.02, 9.6),
			]),
			"palette": pal_field,
			"lines": PackedStringArray([
				"Nghiêm! Báo cáo Thủ Trưởng, ca gác mặt biển phía Nam hoàn toàn yên bình — còn người, còn Nhà Giàn!",
				"Đêm sóng gió lớn nhưng nhìn về phía ngọn Hải đăng Trường Sa, anh em chúng tôi ai cũng thấy ấm lòng!",
			]),
		},
		{
			"id": "pham_van_hai",
			"name": "Hạ sĩ Phạm Văn Hải",
			"role": "Chiến sĩ Tăng Gia",
			"local_pos": Vector3(-1.95, WORKING_DECK_Y + 0.02, -29.8),
			"yaw": PI * 0.5,
			"activity": "water_garden",
			"prop": "watering_can",
			"patrol_points": PackedVector3Array([
				Vector3(-1.95, WORKING_DECK_Y + 0.02, -26.2),
				Vector3(-1.95, WORKING_DECK_Y + 0.02, -29.8),
				Vector3(-1.95, WORKING_DECK_Y + 0.02, -33.4),
			]),
			"palette": pal_sailor,
			"lines": PackedStringArray([
				"Chào Thủ Trưởng ạ! Nhờ dàn lưới chắn hơi mặn Khối B mà 6 luống rau muống, cải xanh thủy canh lúc nào cũng mơn mởn!",
				"Tối nay bếp Nhà Giàn có canh cải xanh tươi hái tận vườn mời Thủ Trưởng thưởng thức nhé!",
			]),
		},
		{
			"id": "hoang_minh_duc",
			"name": "Trung sĩ Hoàng Minh Đức",
			"role": "Chiến sĩ Hậu Cần",
			"local_pos": Vector3(9.0, WORKING_DECK_Y + 0.02, 4.4),
			"yaw": -PI * 0.5,
			"activity": "inspect_cargo",
			"prop": "clipboard",
			"patrol_points": PackedVector3Array([
				Vector3(9.0, WORKING_DECK_Y + 0.02, 0.4),
				Vector3(9.0, WORKING_DECK_Y + 0.02, 4.6),
			]),
			"palette": pal_logistics,
			"lines": PackedStringArray([
				"Báo cáo Thủ Trưởng! Khu vực sàn Đông và cẩu hàng đã sẵn sàng tiếp nhận lương thực, thư đất liền từ trực thăng VN-8618!",
				"Khi sàn H có trực thăng Thủ Trưởng đậu, tổ bay VN-8618 sẽ treo cẩu thả kiện hàng chuẩn xác ngay sàn Đông này ạ!",
			]),
		},
	]

	var garrison_root := Node3D.new()
	garrison_root.name = "DK1LivingGarrison"
	garrison_root.set_meta("no_batch", true)
	add_child(garrison_root)

	for cfg in specs:
		var s := DK1LivingSoldier.new()
		garrison_root.add_child(s)
		s.setup(cfg)
		_dk1_soldiers.append(s)


# ==============================================================================
# 10. 2 DK1 [E] STATIONS + 1 SIT & CHILL ANCHOR + OCCLUDERS
# ==============================================================================
func _build_dk1_interactables_and_seat() -> void:
	# Station 1: Live DK1 Commander Situation Report
	var st_brief := DK1InteractStation.new()
	st_brief.name = "DK1Station_CommanderBrief"
	st_brief.station_id = "dk1_commander_brief"
	st_brief.prompt_text = "[E] Nghe Chỉ Huy DK1/15 Báo Cáo Tình Hình"
	st_brief.interact_radius = 3.2
	st_brief.position = Vector3(2.8, WORKING_DECK_Y + 0.02, 6.2)
	add_child(st_brief)

	# Station 2: DK1 Guestbook inside Room 1 Duty Logbook Desk
	var st_book := DK1InteractStation.new()
	st_book.name = "DK1Station_Guestbook"
	st_book.station_id = "dk1_guestbook"
	st_book.prompt_text = "[E] Ký Sổ Thăm Nhà Giàn DK1/15"
	st_book.interact_radius = 3.0
	st_book.position = Vector3(1.75, CABIN_FLOOR_Y, 2.25)
	add_child(st_book)

	# Station 3 [C2]: Sea-Level Climb-Up Ladder at West Boat-Landing Toe (-14.2, 1.6, 12.2, R=6.5m)
	var st_climb := DK1InteractStation.new()
	st_climb.name = "DK1Station_SeaClimb"
	st_climb.station_id = "dk1_sea_climb"
	st_climb.prompt_text = "[E] Leo Lên Nhà Giàn DK1/15"
	st_climb.interact_radius = 6.5
	st_climb.position = Vector3(-14.2, 1.6, 12.2)
	add_child(st_climb)

	# 1 Sit & Chill Anchor on SE Working Deck Sea-View Tea Bench
	var seat_local := Vector3(9.8, WORKING_DECK_Y, 8.8)
	var anchor := Marker3D.new()
	anchor.name = "DK1SeaViewTeaBenchAnchor"
	anchor.position = seat_local
	anchor.rotation.y = -PI * 0.75
	anchor.add_to_group("sittable_anchors")
	anchor.set_meta("seat_pos", DK1_WORLD_ORIGIN + seat_local)
	anchor.set_meta("yaw", -PI * 0.75)
	anchor.set_meta("seat_height", 0.45)
	anchor.set_meta("seat_type", "dk1_tea_bench")
	anchor.set_meta("seat_name", "Bàn Trà Ngắm Biển Nhà Giàn DK1/15")
	add_child(anchor)


func _register_occluders() -> void:
	# Solid opaque structural deck slabs only (NEVER occlude the walkable cabin interior!)
	occluder_boxes.append(AABB(
		DK1_WORLD_ORIGIN + Vector3(-13.8, WORKING_DECK_Y - 0.58, -13.8),
		Vector3(27.6, 0.52, 27.6)
	))
	occluder_boxes.append(AABB(
		DK1_WORLD_ORIGIN + Vector3(-10.8, HELIPAD_DECK_Y - 0.42, -10.8),
		Vector3(21.6, 0.38, 21.6)
	))


# ==============================================================================
# GEOMETRY & COLLIDER HELPERS
# ==============================================================================
func _add_collider_box(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = sz
	col.shape = shp
	body.add_child(col)
	parent.add_child(body)


## Exact top-surface-aligned stair ramp (Layer 1 collider + batched mesh):
## Top plane passes strictly through start_pos and end_pos with zero vertical landing-lip block!
func _add_flush_stair_ramp(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	mat: Material,
	thickness: float = 0.24
) -> StaticBody3D:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))
	var rot_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var local_up := rot_basis.y

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid - local_up * (thickness * 0.5)
	body.basis = rot_basis

	var bm := BoxMesh.new()
	bm.size = Vector3(width, thickness, slope_len)
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = bm.size
	col.shape = shp
	body.add_child(col)
	parent.add_child(body)
	return body


func _add_wall_x(
	col_parent: Node3D,
	st: SurfaceTool,
	x0: float,
	x1: float,
	z_pos: float,
	y0: float,
	y1: float,
	col_wall: Color,
	col_trim: Color,
	with_skirt: bool = true
) -> void:
	var sx := absf(x1 - x0)
	var sy := absf(y1 - y0)
	if sx < 0.05 or sy < 0.05:
		return
	var cx := (x0 + x1) * 0.5
	var cy := (y0 + y1) * 0.5
	_st_add_box(st, Vector3(cx, cy, z_pos), Vector3(sx, sy, 0.24), col_wall)
	if with_skirt and y0 <= CABIN_FLOOR_Y + 0.05:
		_st_add_box(st, Vector3(cx, y0 + 0.36, z_pos), Vector3(sx + 0.02, 0.72, 0.28), col_trim)
	_add_collider_box(col_parent, Vector3(cx, cy, z_pos), Vector3(sx, sy, 0.26))


func _add_wall_z(
	col_parent: Node3D,
	st: SurfaceTool,
	z0: float,
	z1: float,
	x_pos: float,
	y0: float,
	y1: float,
	col_wall: Color,
	col_trim: Color,
	with_skirt: bool = true
) -> void:
	var sz := absf(z1 - z0)
	var sy := absf(y1 - y0)
	if sz < 0.05 or sy < 0.05:
		return
	var cz := (z0 + z1) * 0.5
	var cy := (y0 + y1) * 0.5
	_st_add_box(st, Vector3(x_pos, cy, cz), Vector3(0.24, sy, sz), col_wall)
	if with_skirt and y0 <= CABIN_FLOOR_Y + 0.05:
		_st_add_box(st, Vector3(x_pos, y0 + 0.36, cz), Vector3(0.28, 0.72, sz + 0.02), col_trim)
	_add_collider_box(col_parent, Vector3(x_pos, cy, cz), Vector3(0.26, sy, sz))


func _add_window_wall_x(
	col_parent: Node3D,
	st_arch: SurfaceTool,
	st_glass: SurfaceTool,
	x0: float,
	x1: float,
	z_pos: float,
	col_wall: Color,
	col_trim: Color,
	col_frame: Color,
	col_glass: Color,
	with_mullion: bool
) -> void:
	var sx := absf(x1 - x0)
	var cx := (x0 + x1) * 0.5
	# Waist wall (12.05..13.05) + header wall (14.35..15.25)
	_add_wall_x(col_parent, st_arch, x0, x1, z_pos, CABIN_FLOOR_Y, 13.05, col_wall, col_trim, true)
	_add_wall_x(col_parent, st_arch, x0, x1, z_pos, 14.35, CABIN_CEIL_Y, col_wall, col_trim, false)
	# Steel sill, lintel, side jambs & optional center mullion
	_st_add_box(st_arch, Vector3(cx, 13.07, z_pos), Vector3(sx, 0.07, 0.30), col_frame)
	_st_add_box(st_arch, Vector3(cx, 14.33, z_pos), Vector3(sx, 0.07, 0.30), col_frame)
	_st_add_box(st_arch, Vector3(x0 + 0.04, 13.70, z_pos), Vector3(0.08, 1.30, 0.28), col_frame)
	_st_add_box(st_arch, Vector3(x1 - 0.04, 13.70, z_pos), Vector3(0.08, 1.30, 0.28), col_frame)
	if with_mullion:
		_st_add_box(st_arch, Vector3(cx, 13.70, z_pos), Vector3(0.07, 1.30, 0.24), col_frame)
	# Translucent sea-facing panoramic glass pane + glass barrier collider
	_st_add_box(st_glass, Vector3(cx, 13.70, z_pos), Vector3(sx - 0.12, 1.22, 0.04), col_glass)
	_add_collider_box(col_parent, Vector3(cx, 13.70, z_pos), Vector3(sx, 1.30, 0.14))


func _add_window_wall_z(
	col_parent: Node3D,
	st_arch: SurfaceTool,
	st_glass: SurfaceTool,
	z0: float,
	z1: float,
	x_pos: float,
	col_wall: Color,
	col_trim: Color,
	col_frame: Color,
	col_glass: Color,
	with_mullion: bool
) -> void:
	var sz := absf(z1 - z0)
	var cz := (z0 + z1) * 0.5
	_add_wall_z(col_parent, st_arch, z0, z1, x_pos, CABIN_FLOOR_Y, 13.05, col_wall, col_trim, true)
	_add_wall_z(col_parent, st_arch, z0, z1, x_pos, 14.35, CABIN_CEIL_Y, col_wall, col_trim, false)
	_st_add_box(st_arch, Vector3(x_pos, 13.07, cz), Vector3(0.30, 0.07, sz), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, 14.33, cz), Vector3(0.30, 0.07, sz), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, 13.70, z0 + 0.04), Vector3(0.28, 1.30, 0.08), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, 13.70, z1 - 0.04), Vector3(0.28, 1.30, 0.08), col_frame)
	if with_mullion:
		_st_add_box(st_arch, Vector3(x_pos, 13.70, cz), Vector3(0.24, 1.30, 0.07), col_frame)
	_st_add_box(st_glass, Vector3(x_pos, 13.70, cz), Vector3(0.04, 1.22, sz - 0.12), col_glass)
	_add_collider_box(col_parent, Vector3(x_pos, 13.70, cz), Vector3(0.14, 1.30, sz))


func _st_add_bunk_bed(
	st: SurfaceTool,
	col_parent: Node3D,
	base_pos: Vector3,
	rot_y: float,
	c_frame: Color,
	c_mattress: Color,
	c_blanket: Color
) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), base_pos)
	# 4 corner steel posts (height 1.88m)
	for lx: float in [-0.98, 0.98]:
		for lz: float in [-0.46, 0.46]:
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(lx, 0.94, lz)), Vector3(0.06, 1.88, 0.06), c_frame)
	# Lower & upper bed frames, mattresses, white pillows & crisp folded square army blankets
	for tier_y: float in [0.42, 1.34]:
		_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, tier_y, 0.0)), Vector3(1.98, 0.07, 0.94), c_frame)
		_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, tier_y + 0.09, 0.0)), Vector3(1.88, 0.12, 0.86), c_mattress)
		_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-0.72, tier_y + 0.19, 0.0)), Vector3(0.32, 0.10, 0.56), Color(0.94, 0.95, 0.96))
		# Crisp square-folded military blanket ("chăn gấp vuông") at foot of each bunk
		_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.58, tier_y + 0.25, 0.0)), Vector3(0.46, 0.20, 0.44), c_blanket)
	# Access ladder rungs on front side
	for ri in range(4):
		_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.28, 0.36 + float(ri) * 0.34, 0.48)), Vector3(0.38, 0.04, 0.04), c_frame)
	var col_sz := Vector3(2.04, 1.88, 1.00) if absf(rot_y) < 0.5 else Vector3(1.00, 1.88, 2.04)
	_add_collider_box(col_parent, base_pos + Vector3(0.0, 0.94, 0.0), col_sz)


func _add_railing_span(
	col_parent: Node3D,
	st: SurfaceTool,
	start_base: Vector3,
	end_base: Vector3,
	post_segments: int,
	c_post: Color,
	c_top_rail: Color
) -> void:
	var rail_h := 1.06
	var mid_h := 0.54
	_st_add_strut(st, start_base + Vector3(0.0, rail_h, 0.0), end_base + Vector3(0.0, rail_h, 0.0), 0.042, c_top_rail, 6)
	_st_add_strut(st, start_base + Vector3(0.0, mid_h, 0.0), end_base + Vector3(0.0, mid_h, 0.0), 0.028, c_post, 6)
	var segs := maxi(post_segments, 1)
	for i in range(segs + 1):
		var p := start_base.lerp(end_base, float(i) / float(segs))
		_st_add_strut(st, p, p + Vector3(0.0, rail_h, 0.0), 0.030, c_post, 6)

	var diff := end_base - start_base
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if slope_len < 0.05:
		return
	var mid := (start_base + end_base) * 0.5 + Vector3(0.0, rail_h * 0.52, 0.0)
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid
	body.rotation = Vector3(pitch, yaw, 0.0)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(0.14, rail_h + 0.08, slope_len + 0.08)
	col.shape = shp
	body.add_child(col)
	col_parent.add_child(body)


func _add_strut(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, segs: int) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = segs
	cm.rings = 1
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = mid
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	mi.basis = Basis(x_axis, dir, z_axis)
	parent.add_child(mi)


func _st_add_strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color, segs: int = 8) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = segs
	cm.rings = 1
	_st_append_prim(st, cm, Transform3D(Basis(x_axis, dir, z_axis), mid), col)


func _st_add_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_add_box_xf(st, Transform3D(Basis.from_euler(rot_euler), pos), sz, col)


func _st_add_box_xf(st: SurfaceTool, xf: Transform3D, sz: Vector3, col: Color) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_st_append_prim(st, bm, xf, col)


func _st_add_cyl(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	_st_append_prim(st, cm, Transform3D(Basis.from_euler(rot_euler), pos), col)


func _st_add_sphere(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = segs
	sm.rings = rings
	_st_append_prim(st, sm, Transform3D(Basis.IDENTITY, pos), col)


func _st_append_prim(st: SurfaceTool, prim: PrimitiveMesh, xform: Transform3D, col: Color) -> void:
	var arrs := prim.get_mesh_arrays()
	if arrs.size() < Mesh.ARRAY_MAX:
		return
	var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
	if not (verts_v is PackedVector3Array):
		return
	var verts := verts_v as PackedVector3Array
	var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
	var has_nrm := (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == verts.size()
	var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()
	var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
	var has_idx := (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
	var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()
	var norm_basis := xform.basis.inverse().transposed()
	if has_idx:
		for k in range(idxs.size()):
			var vi := idxs[k]
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.add_vertex(xform * verts[vi])
	else:
		for vi in range(verts.size()):
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.add_vertex(xform * verts[vi])


func _commit_vc_mesh(st: SurfaceTool, rough: float, metal: float, spec: float) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = spec
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	return mesh
