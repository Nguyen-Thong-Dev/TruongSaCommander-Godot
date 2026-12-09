extends Node3D
class_name OffshoreOilRig

## V8.4.0 Wave 2 — Offshore Oil Production Rig "ĐẠI HÙNG-TS" at World (220.0, 0.0, 2620.0).
## Strict 2-Tier Metal iOS 30/60 FPS Culling (DO NOT USE merge_island_static_batches!):
## - Tier 2 (Horizon Silhouette, visibility_range_end = 0.0, cast_shadow = OFF -> strictly <= 3 DCs at Truong Sa 2,868m!):
##     1) RigHorizonSilhouetteMesh (1 DC VC ArrayMesh): 4 battered steel jacket legs (Y=-20..12m + yellow splash collars),
##        major structural deck boxes (Y=12.0, Y=18.0, North Helideck Y=24.50 at local (0, 24.5, -20)),
##        48m Steel Lattice Derrick Tower (X[-5..+5], Z[-4..+6], Y=18..48m), Accommodation Block shell
##        (X[-16..+16], Z[-15..-6], Y=18..24.2m), and 28m SE Cantilevered Flare Boom ((16,18.5,12) to (38,31.0,26)).
##     2) RigBeaconEmissiveMesh (1 DC unshaded emissive): 4 red aviation warning strobes (Derrick crown Y=48.5m + Helideck corners).
##     3) RigGasFlareFlameMesh (1 DC unshaded emissive): animated orange-gold gas flare flame at (38.0, 31.5, 26.0)
##        driven live by OilGasManager.flare_lit & flare_intensity (plus heat/smoke GPUParticles3D strictly gated < 1800m).
## - Tier 1 (Close/Mid Walkable Details, visibility_range_end = 1800.0, VISIBILITY_RANGE_FADE_DISABLED, cast_shadow = OFF -> +0 DC on Truong Sa!):
##     <= 6 consolidated SurfaceTool VC/shared-mat meshes + lightweight animated pivots (NW/SE Cranes, Rotary Table, Flag) + Signboard:
##     * Level 1 (Y=3.20m West Boat Landing X[-18.8..-14.8], Z[-6..+6], fenders X=-19.0, toe ramp Z[+6..+12.5] Y=3.20->-1.55m,
##       flush switchback stairs Y=3.20->7.60->12.0m).
##     * Level 2 (Y=12.0m Production/Cellar Deck 36x30m: 6 Wellhead Christmas Trees WELL-01..06 + BOP stacks, 3-Phase Separators,
##       color-coded piping, 2 Orange Free-Fall Lifeboats at South edge, flush stairs Y=12.0->15.0->18.0m).
##     * Level 3 (Y=18.0m Main Drill Floor + Rotating Rotary Table (0,18,1) + 2 Pedestal Cranes W (-16,18,-2.5) & E (16,18,1.8) + Hollow Walkable CCR X[-14.5..-5.5], Z[+5.0..+13.5],
##       Y=18.05..21.40m, 2.2m North doorway + beveled ramp, SCADA wall/desk/red ESD switch, core-sample shelf,
##       max 2 shadowless OmniLight3D strictly gated < 22m & visible=false by default, interior furnishings culled at 75m,
##       flush stairs Y=18.0->21.25->24.50m to Helideck SE edge (6.5, 24.50, -14.0)).
##     * Level 4 (Y=24.50m North-Cantilevered 22x22m Helideck centered (0, 24.50, -20.0), clearing 48m Derrick by 16m,
##       green anti-slip deck + yellow H circle, safety netting, green edge lights, NW windsock).
## - 7 Living Offshore Rig Crew (OilRigLivingCrew, group "oil_rig_crew", vis_end = 165m, _process skipped > 175m, 12.5 Hz 65..175m).
## - 3 [E] Interactable Stations ("interactable_stations" + "oil_rig_stations") + 1 "sittable_anchors" bench + occluder_boxes.
## - Strictly 0 outdoor dynamic lights, 0 Unicode emojis/arrows, clean _exit_tree() teardown (0 ObjectDB leaks).

signal scada_terminal_requested()
signal station_action_requested(action_id: String, station_id: String)

# ==============================================================================
# SHARED WORLD COORDINATE & CONTRACT LOCK (V8.4.0)
# ==============================================================================
const OIL_RIG_POS := Vector3(220.0, 0.0, 2620.0)
const OIL_RIG_BOAT_LANDING := Vector3(203.2, 3.35, 2620.0)   # local (-16.8, 3.35, 0.0)
const OIL_RIG_HELIPAD := Vector3(220.0, 24.50, 2600.0)       # local (0.0, 24.50, -20.0)
const OIL_RIG_DISEMBARK := Vector3(226.5, 24.58, 2606.0)     # local (6.5, 24.58, -14.0)
const OIL_RIG_PSV_BERTH := Vector3(165.0, 0.0, 2580.0)

const BOAT_LANDING_Y: float = 3.20
const PROD_DECK_Y: float = 12.00
const MAIN_DECK_Y: float = 18.00
const HELIDECK_Y: float = 24.50
const HELIDECK_CENTER_LOCAL := Vector3(0.0, 24.50, -20.0)

const CCR_FLOOR_Y: float = 18.05
const CCR_CEIL_Y: float = 21.40
const CCR_CENTER_LOCAL := Vector3(-10.0, 19.65, 9.25)
const CCR_LIGHT_RANGE_SQ: float = 22.0 * 22.0

const FLARE_TIP_LOCAL := Vector3(38.0, 31.50, 26.0)
const TIER1_VIS_END: float = 1800.0
const TIER1_VIS_END_SQ: float = 1800.0 * 1800.0
const RIG_LIVE_ACTIVE_RANGE_SQ: float = 190.0 * 190.0
const HELI_REACT_DIST_SQ: float = 165.0 * 165.0
const HELI_CLOSE_WAVE_DIST_SQ: float = 115.0 * 115.0
const PHOTO_REACT_DIST_SQ: float = 24.0 * 24.0
const PHOTO_MIN_VIEW_DOT: float = 0.28

const SIGN_SRC_W: int = 1024
const SIGN_SRC_H: int = 256
const SIGN_OUT_W: int = 512
const SIGN_OUT_H: int = 128

static var _cached_crane_boom_mesh: ArrayMesh = null

var occluder_boxes: Array[AABB] = []

# Owned dynamic/animated nodes & materials (all nulled cleanly in _exit_tree -> 0 ObjectDB leaks!)
var _strobe_mat: StandardMaterial3D = null
var _flare_mat: StandardMaterial3D = null
var _flare_mesh: MeshInstance3D = null
var _flare_particles: GPUParticles3D = null
var _flare_part_mat: ParticleProcessMaterial = null
var _flare_part_quad: QuadMesh = null
var _flare_part_draw_mat: StandardMaterial3D = null
var _last_flare_wind: float = -1.0
var _last_flare_wind_dir: Vector2 = Vector2.ZERO
var _emissive_tier1_mat: StandardMaterial3D = null
var _sign_tex: ImageTexture = null
var _sign_mat: StandardMaterial3D = null
var _sign_mi: MeshInstance3D = null
var _ccr_well_leds_mm: MultiMeshInstance3D = null
var _ccr_well_leds_mat: StandardMaterial3D = null
var _bop_blowout_root: Node3D = null
var _bop_beacon_mi: MeshInstance3D = null
var _bop_beacon_mat: StandardMaterial3D = null
var _bop_steam_mi: MeshInstance3D = null
var _bop_steam_mat: StandardMaterial3D = null
var _led_sync_accum: float = 0.0

var _crane_nw_pivot: Node3D = null
var _crane_se_pivot: Node3D = null
var _rotary_table_pivot: Node3D = null
var _flag_cloth_pivot: Node3D = null
var _ccr_lights: Array[OmniLight3D] = []
var _rig_crew: Array[Node3D] = []
var _stations: Array[Node3D] = []

var _game_state: Node = null
var _oil_mgr: Node = null
var _player_cache: Node3D = null
var _ec225_cache: Node3D = null
var _vn8618_cache: Node3D = null
var _world_ref_poll_t: float = 0.0
var _anim_t: float = 0.0
var _heli_active: bool = false
var _heli_close: bool = false
var _heli_pos: Vector3 = Vector3.ZERO
var _storm_bracing: bool = false
var _blowout_active: bool = false
var _photo_mode_active: bool = false
var _photo_cam_pos: Vector3 = Vector3.ZERO
var _photo_cam_fwd: Vector3 = Vector3(0.0, 0.0, -1.0)


# ==============================================================================
# INNER CLASS 1: OIL RIG [E] INTERACTABLE STATION ("interactable_stations" + "oil_rig_stations")
# ==============================================================================
class OilRigInteractStation extends Node3D:
	var station_id: String = ""
	var prompt_text: String = ""
	var interact_radius: float = 3.6
	var room_action: String = ""
	var owner_rig: OffshoreOilRig = null

	func _ready() -> void:
		add_to_group("interactable_stations")
		add_to_group("oil_rig_stations")

	func _exit_tree() -> void:
		owner_rig = null

	func get_interact_prompt() -> String:
		if station_id == "oil_rig_bop_valve":
			var om := get_node_or_null("/root/OilGasManager")
			if om != null and bool(om.get("blowout_alert_active")):
				return "[E] KHẨN CẤP: Đóng Van BOP Chặn Phun Trào!"
		return prompt_text

	func get_interact_world_pos() -> Vector3:
		if station_id == "oil_rig_sea_climb":
			return global_position
		return global_position + Vector3(0.0, 0.65, 0.0)

	func get_interact_radius() -> float:
		return interact_radius

	func get_room_action() -> String:
		return room_action

	func trigger_interact() -> String:
		if station_id == "oil_rig_sea_climb":
			return _climb_onto_rig_boat_landing()
		if station_id == "oil_rig_scada":
			return _trigger_scada_terminal()
		if station_id == "oil_rig_bop_valve":
			return _trigger_bop_valve()
		return "[ĐẠI HÙNG-TS] Trạm công tác trên Giàn Khoan đang vận hành ổn định."

	func _climb_onto_rig_boat_landing() -> String:
		var tree := get_tree()
		if tree != null:
			var player := tree.get_first_node_in_group("player") as Node3D
			if player != null and is_instance_valid(player):
				var origin := owner_rig.global_position if (owner_rig != null and is_instance_valid(owner_rig)) else OIL_RIG_POS
				var landing_world := origin + Vector3(-16.8, 3.35, 3.0)
				if player.has_method("teleport_to"):
					player.call("teleport_to", landing_world, 0.0)
				else:
					player.global_position = landing_world
					player.rotation.y = 0.0
		return "[GIÀN KHOAN ĐẠI HÙNG-TS] Thủ Trưởng đã bám thang leo lên Sàn Cập Xuồng Tây an toàn!"

	func _trigger_scada_terminal() -> String:
		if owner_rig != null and is_instance_valid(owner_rig):
			owner_rig.scada_terminal_requested.emit()
			owner_rig.station_action_requested.emit("open_oil_scada_terminal", station_id)
		var om := get_node_or_null("/root/OilGasManager")
		if om != null and om.has_method("get_snapshot"):
			var snap_v: Variant = om.call("get_snapshot")
			if snap_v is Dictionary:
				var snap := snap_v as Dictionary
				var mode_vi := "ESD KHẨN CẤP" if bool(snap.get("esd_active", false)) else ("CẢNH BÁO PHUN TRÀO" if bool(snap.get("blowout_alert_active", false)) else "VẬN HÀNH ỔN ĐỊNH")
				return "[CCR SCADA ĐẠI HÙNG-TS] %s | %d/6 giếng hoạt động | Sản lượng: %d BOPD | FSO Trường Sa-01: %.1f%%." % [
					mode_vi,
					int(snap.get("online_wells", 6)),
					roundi(float(snap.get("daily_bopd_total", 7400.0))),
					float(snap.get("fso_cargo_pct", 38.0)),
				]
		return "[CCR SCADA ĐẠI HÙNG-TS] Kết nối Bảng Điều Khiển 6 Giếng Khai Thác ĐẠI HÙNG-TS."

	func _trigger_bop_valve() -> String:
		var om := get_node_or_null("/root/OilGasManager")
		if om != null:
			if bool(om.get("blowout_alert_active")) and om.has_method("resolve_blowout_alert"):
				om.call("resolve_blowout_alert", true)
				return "[BOP ĐẠI HÙNG-TS] Thủ Trưởng đã đóng chốt Van Chống Phun Trào BOP thủ công - dập tắt sự cố quá áp giếng an toàn! (+5 Uy tín · +4 Quân Dân)"
			if om.has_method("perform_bop_maintenance"):
				var awarded := bool(om.call("perform_bop_maintenance"))
				if awarded:
					return "[BOP ĐẠI HÙNG-TS] Hoàn tất kiểm tra áp suất & bảo dưỡng cụm Van Chống Phun Trào (BOP) cho cả 6 giếng khai thác! (+4 Uy tín)"
				return "[BOP ĐẠI HÙNG-TS] Đã kiểm tra định kỳ cụm Van Chống Phun Trào BOP — toàn bộ 6 giếng đạt trạng thái an toàn 100%."
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_oil_valve_click"):
			am.call("play_oil_valve_click")
		return "[BOP ĐẠI HÙNG-TS] Cụm Van Chống Phun Trào BOP hoạt động ổn định 100%."


# ==============================================================================
# INNER CLASS 2: LIVING OFFSHORE RIG CREW (Group "oil_rig_crew", 0 NavMesh, 0 CharacterBody3D!)
# ==============================================================================
class OilRigLivingCrew extends Node3D:
	var display_name: String = ""
	var role_title: String = ""
	var crew_id: String = ""
	var is_military: bool = false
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
	var _is_hlo: bool = false
	var _auto_salute_radius: float = 0.0
	var _patrol_points: PackedVector3Array = PackedVector3Array()
	var _patrol_idx: int = 0
	var _patrol_pause: float = 0.0
	var _patrol_speed: float = 1.08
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
	var _ctx_blowout_active: bool = false
	var _ctx_photo_active: bool = false
	var _ctx_photo_cam_pos: Vector3 = Vector3.ZERO
	var _ctx_photo_cam_fwd: Vector3 = Vector3(0.0, 0.0, -1.0)

	func setup(cfg: Dictionary) -> void:
		crew_id = str(cfg.get("id", "rig_crew"))
		display_name = str(cfg.get("name", "Kỹ sư ĐẠI HÙNG-TS"))
		role_title = str(cfg.get("role", "Kỹ sư Dầu Khí"))
		name = "OilRigCrew_" + crew_id
		position = cfg.get("local_pos", Vector3.ZERO) as Vector3
		_base_yaw = float(cfg.get("yaw", 0.0))
		rotation.y = _base_yaw
		_base_activity = str(cfg.get("activity", "idle"))
		_base_prop = str(cfg.get("prop", "none"))
		_seat_height = float(cfg.get("seat_height", 0.46))
		_is_seated = HumanoidRigHelper.is_seated_activity(_base_activity)
		_exposed_deck = bool(cfg.get("exposed_deck", not _is_seated))
		_is_hlo = bool(cfg.get("is_hlo", false))
		_auto_salute_radius = float(cfg.get("auto_salute_radius", 0.0))
		var pts_v: Variant = cfg.get("patrol_points", PackedVector3Array())
		if pts_v is PackedVector3Array:
			_patrol_points = pts_v as PackedVector3Array
		_patrol_pause = 2.4 + float(absi(crew_id.hash()) % 4)
		var lines_v: Variant = cfg.get("lines", PackedStringArray())
		if lines_v is PackedStringArray:
			_dialogue_lines = lines_v as PackedStringArray

		add_to_group("oil_rig_crew")
		set_meta("no_batch", true)

		_rig = HumanoidRigHelper.build_character_rig(self, false, "male_adult")
		if not _rig.is_empty():
			_rig["is_military"] = false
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
		_bubble.outline_modulate = Color(0.04, 0.10, 0.18, 0.96)
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble.width = 400.0
		_bubble.visible = false
		_bubble.visibility_range_end = 34.0
		_bubble.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bubble)

	func _exit_tree() -> void:
		if _bubble != null and is_instance_valid(_bubble):
			_bubble.visible = false
		_rig.clear()
		_bubble = null
		_player_ref = null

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

		var vp := get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		var dist_sq := 999999.0
		if cam != null:
			dist_sq = cam.global_position.distance_squared_to(global_position)
		if dist_sq > 175.0 * 175.0:
			return
		if dist_sq > 65.0 * 65.0:
			_anim_accum += dt
			if _anim_accum < 0.08:
				return
			dt = _anim_accum
			_anim_accum = 0.0

		if _bubble_timer > 0.0:
			_bubble_timer -= dt
			if _bubble_timer <= 0.0 and _bubble != null:
				_bubble.visible = false

		if _reaction_timer > 0.0:
			_reaction_timer = maxf(0.0, _reaction_timer - dt)

		var my_pos := global_position
		var eye_y := my_pos.y + (1.18 if _is_seated else 1.56)
		var player := _get_player_node(dt)
		var auto_greet := false
		var target_look_yaw := 0.0
		var target_look_pitch := 0.0
		var player_dist_sq := 999999.0
		var to_p := Vector3.ZERO
		if player != null and is_instance_valid(player):
			to_p = player.global_position - my_pos
			player_dist_sq = to_p.length_squared()
			if _auto_salute_radius > 0.1 and not _is_seated and player_dist_sq <= _auto_salute_radius * _auto_salute_radius:
				auto_greet = true
				_reaction_yaw = atan2(-to_p.x, -to_p.z)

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
			if _is_seated:
				target_anim = "sit_talk"
			else:
				target_anim = "talk_pair"
				rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(dt * 6.5, 0.0, 1.0))
			if player != null and is_instance_valid(player):
				var horiz_r := sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
				if horiz_r > 0.25:
					var rel_r := wrapf(atan2(-to_p.x, -to_p.z) - rotation.y, -PI, PI)
					target_look_yaw = clampf(rel_r, -0.78, 0.78)
					target_look_pitch = clampf(atan2((player.global_position.y + 1.56) - eye_y, horiz_r), -0.26, 0.26)
			_anim_phase += dt * 1.8
		elif _is_hlo and _ctx_heli_active:
			# HLO actively marshals approaching EC-225 / helicopter with twin glowing orange wands!
			var dx_h := _ctx_heli_pos.x - my_pos.x
			var dy_h := _ctx_heli_pos.y - eye_y
			var dz_h := _ctx_heli_pos.z - my_pos.z
			var horiz_h := sqrt(dx_h * dx_h + dz_h * dz_h)
			var yaw_h := atan2(-dx_h, -dz_h)
			rotation.y = lerp_angle(rotation.y, yaw_h, clampf(dt * 5.8, 0.0, 1.0))
			var rel_h := wrapf(yaw_h - rotation.y, -PI, PI)
			target_look_yaw = clampf(rel_h, -0.82, 0.82)
			target_look_pitch = clampf(atan2(dy_h, maxf(horiz_h, 0.40)), -0.18, 0.60)
			target_anim = "marshall_dual_wave"
			_anim_phase += dt * 2.2
		elif in_photo_pose:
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
				rotation.y = lerp_angle(rotation.y, yaw_c, clampf(dt * 7.2, 0.0, 1.0))
				var rel_c := wrapf(yaw_c - rotation.y, -PI, PI)
				target_look_yaw = clampf(rel_c, -0.82, 0.82)
				target_look_pitch = clampf(atan2(dy_c, maxf(horiz_c, 0.30)), -0.30, 0.45)
			_anim_phase += dt * 1.5
		elif _ctx_heli_active and _exposed_deck and not _is_seated:
			var dx_h := _ctx_heli_pos.x - my_pos.x
			var dy_h := _ctx_heli_pos.y - eye_y
			var dz_h := _ctx_heli_pos.z - my_pos.z
			var horiz_h := sqrt(dx_h * dx_h + dz_h * dz_h)
			var yaw_h := atan2(-dx_h, -dz_h)
			rotation.y = lerp_angle(rotation.y, yaw_h, clampf(dt * 5.0, 0.0, 1.0))
			var rel_h := wrapf(yaw_h - rotation.y, -PI, PI)
			target_look_yaw = clampf(rel_h, -0.82, 0.82)
			target_look_pitch = clampf(atan2(dy_h, maxf(horiz_h, 0.40)), -0.20, 0.58)
			target_anim = "wave" if (_ctx_heli_close and crew_id == "le_van_thang") else "watch_sky"
			_anim_phase += dt * 1.5
		elif _ctx_storm_bracing and _exposed_deck and not _is_seated:
			target_anim = "shelter_huddle"
			rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(dt * 3.0, 0.0, 1.0))
			_anim_phase += dt * 1.7
		elif auto_greet:
			target_anim = "wave"
			rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(dt * 5.8, 0.0, 1.0))
			if player != null and is_instance_valid(player):
				var horiz_a := sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
				if horiz_a > 0.30:
					var rel_a := wrapf(atan2(-to_p.x, -to_p.z) - rotation.y, -PI, PI)
					target_look_yaw = clampf(rel_a, -0.78, 0.78)
					target_look_pitch = clampf(atan2((player.global_position.y + 1.56) - eye_y, horiz_a), -0.24, 0.24)
			_anim_phase += dt * 1.6
		else:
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
					_anim_phase += dt * 1.6
				else:
					var goal_local: Vector3 = _patrol_points[_patrol_idx]
					var diff := goal_local - position
					diff.y = 0.0
					var dist := diff.length()
					if dist <= 0.18:
						_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
						_patrol_pause = 4.6
						_anim_phase += dt * 1.6
					else:
						var step := minf(_patrol_speed * dt, dist)
						var dir := diff / dist
						position += dir * step
						var move_yaw := atan2(-dir.x, -dir.z)
						rotation.y = lerp_angle(rotation.y, move_yaw, clampf(dt * 6.2, 0.0, 1.0))
						target_anim = "walk"
						move_ratio = 0.65
						_anim_phase += (_patrol_speed / 0.68) * PI * dt
			else:
				rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(dt * 3.5, 0.0, 1.0))
				var spd := 2.6 if (_base_activity == "type_console" or _base_activity == "type_radar") else (2.2 if _base_activity == "repair_weld" else 1.6)
				if _ctx_blowout_active and _is_seated:
					spd = 3.8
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
		if _base_prop != "none" and _base_prop != "marshalling_wands":
			var prop_h := _rig.get("prop_holder") as Node3D
			if prop_h != null:
				var hide_prop := (
					target_anim == "salute"
					or target_anim == "photo_pose"
					or target_anim == "watch_sky"
					or target_anim == "wave"
					or target_anim == "shelter_huddle"
				)
				var want_vis := not hide_prop
				if prop_h.visible != want_vis:
					prop_h.visible = want_vis

	func get_interact_world_pos() -> Vector3:
		return global_position + Vector3(0.0, 1.0, 0.0)

	func get_interact_radius() -> float:
		return 3.6

	func get_interact_prompt() -> String:
		return "[E] Trò chuyện: %s (%s)" % [display_name, role_title]

	func interact_with_commander(player_pos: Vector3) -> String:
		var dir := player_pos - global_position
		if not _is_seated:
			_reaction_yaw = atan2(-dir.x, -dir.z)
			rotation.y = _reaction_yaw
		_reaction_timer = 4.6
		var line := ""
		if crew_id == "le_van_thang":
			line = _build_oim_live_brief()
		elif not _dialogue_lines.is_empty():
			line = _dialogue_lines[_dialogue_cursor % _dialogue_lines.size()]
			_dialogue_cursor += 1
		else:
			line = "Chào Thủ Trưởng! Tập thể Giàn Khoan ĐẠI HÙNG-TS đảm bảo an toàn tuyệt đối - Zero LTI!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [display_name, line]
			_bubble.visible = true
			_bubble_timer = 5.6
		return line

	func _build_oim_live_brief() -> String:
		var om := get_node_or_null("/root/OilGasManager")
		if om != null and om.has_method("get_snapshot"):
			var snap_v: Variant = om.call("get_snapshot")
			if snap_v is Dictionary:
				var snap := snap_v as Dictionary
				if bool(snap.get("blowout_alert_active", false)):
					return "Báo cáo khẩn Thủ Trưởng! Giếng %s đang quá áp cảnh báo phun trào! Đề nghị Thủ Trưởng xuống Tầng 2 đóng van BOP hoặc kích hoạt ESD trong phòng CCR ngay!" % str(snap.get("blowout_well_id", "WELL-01"))
				if bool(snap.get("esd_active", false)):
					return "Báo cáo Thủ Trưởng! Hệ thống ESD đang khóa an toàn toàn bộ 6 giếng và dập đuốc giàn. Mọi kỹ sư đều an toàn, sẵn sàng tái khởi động khi có lệnh!"
				return "Báo cáo Thủ Trưởng! Giàn ĐẠI HÙNG-TS đang vận hành %d/6 giếng với sản lượng %d BOPD, kho nổi FSO Trường Sa-01 đạt %.1f%% sức chứa. Mời Thủ Trưởng vào phòng SCADA kiểm tra!" % [
					int(snap.get("online_wells", 6)),
					roundi(float(snap.get("daily_bopd_total", 7400.0))),
					float(snap.get("fso_cargo_pct", 38.0)),
				]
		return "Chào mừng Thủ Trưởng ra thăm Giàn Khoan Khai Thác ĐẠI HÙNG-TS! 6 giếng Lô 05-1A vận hành an toàn tuyệt đối - Zero LTI!"

	func get_dialogue_data(player_pos: Vector3) -> Dictionary:
		var line := interact_with_commander(player_pos)
		var gs := get_node_or_null("/root/GameState")
		var cur_day := int(gs.get("day_count")) if gs != null else 1
		return {
			"npc": self,
			"name": display_name,
			"role": role_title,
			"speech": line,
			"is_military": false,
			"can_boost": (_encouraged_day != cur_day),
		}

	func respond_encourage() -> Dictionary:
		_reaction_timer = 4.2
		var awarded := false
		var gs := get_node_or_null("/root/GameState")
		var cur_day := int(gs.get("day_count")) if gs != null else 1
		if _encouraged_day != cur_day:
			_encouraged_day = cur_day
			if gs != null:
				if gs.has_method("add_prestige"):
					gs.call("add_prestige", 1.0)
				if gs.has_method("add_morale"):
					gs.call("add_morale", 2.0)
			awarded = true
		var reply := "Cảm ơn Thủ Trưởng đã ra thăm động viên anh em kỹ sư dầu khí! Chúng tôi quyết tâm khai thác an toàn - Zero LTI, giữ vững mạch năng lượng Biển Đông!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [display_name, reply]
			_bubble.visible = true
			_bubble_timer = 4.8
		return {
			"reply": reply,
			"awarded": awarded,
			"toast": "[ĐẠI HÙNG-TS] +1 Uy tín · +2 Tinh thần - %s cảm ơn Thủ Trưởng!" % display_name if awarded else "[ĐẠI HÙNG-TS] %s chào cảm ơn Thủ Trưởng!" % display_name,
		}

	func respond_area_report() -> String:
		var rep := "Báo cáo Thủ Trưởng: Giàn ĐẠI HÙNG-TS gồm 4 tầng công nghệ (Bến xuồng, Tầng Khai thác 6 giếng & BOP, Sàn Khoan & Phòng Điều khiển CCR, Sân đáp Trực thăng phía Bắc) kết nối trực tiếp kho nổi FSO Trường Sa-01!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [display_name, rep]
			_bubble.visible = true
			_bubble_timer = 5.4
		return rep


# ==============================================================================
# LIFECYCLE
# ==============================================================================
func _ready() -> void:
	add_to_group("offshore_oil_rig")
	set_meta("no_batch", true)
	if position.is_zero_approx():
		position = OIL_RIG_POS

	_game_state = get_node_or_null("/root/GameState")
	_oil_mgr = get_node_or_null("/root/OilGasManager")

	_init_shared_emissive_materials()

	# Tier 2 SurfaceTools (visibility_range_end = 0.0 -> strictly <= 3 DCs from Truong Sa Island!)
	var st_t2_macro := SurfaceTool.new()
	st_t2_macro.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t2_strobes := SurfaceTool.new()
	st_t2_strobes.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Tier 1 SurfaceTools (visibility_range_end = 1800.0, FADE_DISABLED -> strictly +0 DC on Truong Sa Island!)
	var st_t1_walk := SurfaceTool.new()
	st_t1_walk.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_equip := SurfaceTool.new()
	st_t1_equip.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_ccr_int := SurfaceTool.new()
	st_t1_ccr_int.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_glass := SurfaceTool.new()
	st_t1_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_emissive := SurfaceTool.new()
	st_t1_emissive.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_root := Node3D.new()
	col_root.name = "RigStaticColliders"
	add_child(col_root)

	_build_tier2_horizon_silhouette(col_root, st_t2_macro, st_t2_strobes)
	_build_level1_boat_landing_and_stairs(col_root, st_t1_walk)
	_build_level2_production_deck(col_root, st_t1_walk, st_t1_equip, st_t1_glass)
	_build_level3_drill_floor_and_ccr(col_root, st_t1_walk, st_t1_equip, st_t1_ccr_int, st_t1_glass, st_t1_emissive)
	_build_level4_north_helideck_and_stairs(col_root, st_t1_walk, st_t1_equip, st_t1_emissive)

	_commit_all_consolidated_meshes(
		st_t2_macro,
		st_t2_strobes,
		st_t1_walk,
		st_t1_equip,
		st_t1_ccr_int,
		st_t1_glass,
		st_t1_emissive
	)

	_build_gas_flare_and_particles()
	_build_animated_pivots()
	_build_ccr_well_status_leds()
	_build_bop_blowout_indicator()
	_build_facade_signboard()
	_build_living_crew()
	_build_stations_and_seat()
	_register_occluders()
	_sync_crew_evacuation()
	_update_ccr_well_status_leds(true)


func _exit_tree() -> void:
	for lgt in _ccr_lights:
		if lgt != null and is_instance_valid(lgt):
			lgt.visible = false
	_ccr_lights.clear()
	_rig_crew.clear()
	_stations.clear()
	occluder_boxes.clear()

	if _flare_particles != null and is_instance_valid(_flare_particles):
		_flare_particles.emitting = false
		_flare_particles.visible = false
		_flare_particles.draw_pass_1 = null
		_flare_particles.process_material = null
	if _flare_part_draw_mat != null:
		_flare_part_draw_mat.albedo_texture = null
	if _flare_part_quad != null:
		_flare_part_quad.material = null
	_flare_particles = null
	_flare_part_mat = null
	_flare_part_quad = null
	_flare_part_draw_mat = null

	if _sign_mat != null:
		_sign_mat.albedo_texture = null
	if _sign_mi != null and is_instance_valid(_sign_mi):
		_sign_mi.material_override = null
		if _sign_mi.mesh is PrimitiveMesh:
			(_sign_mi.mesh as PrimitiveMesh).material = null
		_sign_mi.mesh = null
	_sign_mat = null
	_sign_mi = null
	_sign_tex = null

	if _flare_mesh != null and is_instance_valid(_flare_mesh):
		_flare_mesh.material_override = null
	_flare_mesh = null
	_strobe_mat = null
	_flare_mat = null
	_emissive_tier1_mat = null

	if _ccr_well_leds_mm != null and is_instance_valid(_ccr_well_leds_mm):
		_ccr_well_leds_mm.material_override = null
		_ccr_well_leds_mm.multimesh = null
	_ccr_well_leds_mm = null
	_ccr_well_leds_mat = null

	if _bop_beacon_mi != null and is_instance_valid(_bop_beacon_mi):
		_bop_beacon_mi.material_override = null
		_bop_beacon_mi.mesh = null
	if _bop_steam_mi != null and is_instance_valid(_bop_steam_mi):
		_bop_steam_mi.material_override = null
		_bop_steam_mi.mesh = null
	_bop_beacon_mi = null
	_bop_beacon_mat = null
	_bop_steam_mi = null
	_bop_steam_mat = null
	_bop_blowout_root = null

	_crane_nw_pivot = null
	_crane_se_pivot = null
	_rotary_table_pivot = null
	_flag_cloth_pivot = null
	_game_state = null
	_oil_mgr = null
	_player_cache = null
	_ec225_cache = null
	_vn8618_cache = null
	_cached_crane_boom_mesh = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt

	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var cam_dist_sq := INF
	if cam != null and is_instance_valid(cam):
		cam_dist_sq = cam.global_position.distance_squared_to(global_position + Vector3(0.0, MAIN_DECK_Y, 0.0))

	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var cur_wind: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
	var wd_v: Variant = _game_state.get("wind_dir_xz") if _game_state != null else Vector2(-0.70710678, 0.70710678)
	var wd: Vector2 = wd_v if (wd_v is Vector2 and (wd_v as Vector2).is_finite() and (wd_v as Vector2).length_squared() > 1e-6) else Vector2(-0.70710678, 0.70710678)
	wd = wd.normalized()

	# 1. Tier-2 Aviation Strobe Pulse (always lightweight scalar update)
	if _strobe_mat != null:
		var flash := 1.0 if fposmod(_anim_t, 1.35) < 0.24 else 0.0
		var night_boost := lerpf(0.75, 1.85, cur_night)
		_strobe_mat.emission_energy_multiplier = (0.40 + flash * 5.6) * night_boost

	# 2. Tier-2 Live Gas Flare Flame & Tier-1 Gated Heat/Smoke Particles
	_update_gas_flare(cam_dist_sq, cur_wind, wd)

	# Skip all Tier-1 animations, CCR lights & crew reaction updates when camera > 1800m (e.g. Truong Sa Island!)
	if cam_dist_sq > TIER1_VIS_END_SQ:
		if not _ccr_lights.is_empty() and _ccr_lights[0].visible:
			for lgt in _ccr_lights:
				if lgt != null:
					lgt.visible = false
		return

	# 3. Tier-1 Animated Cranes, Rotary Table, National Flag, Evacuation & Blowout Alerts
	var evacuated := (_oil_mgr != null and bool(_oil_mgr.get("rig_evacuated")))
	var esd_now := (_oil_mgr != null and (bool(_oil_mgr.get("esd_active")) or evacuated))
	_sync_crew_evacuation()
	if _crane_nw_pivot != null and not esd_now:
		# West/NW Supply Crane slews cleanly outboard West/WNW away from Accommodation (Z<=-6) & Helideck
		_crane_nw_pivot.rotation.y = 1.45 + sin(_anim_t * 0.16) * 0.35
	if _crane_se_pivot != null and not esd_now:
		# East/NE Crane slews cleanly outboard East/ENE away from SE Flare Boom & stairs
		_crane_se_pivot.rotation.y = -1.35 + cos(_anim_t * 0.13) * 0.35
	if _rotary_table_pivot != null and not esd_now:
		_rotary_table_pivot.rotation.y = wrapf(_rotary_table_pivot.rotation.y + dt * 2.4, -PI, PI)
	if _flag_cloth_pivot != null:
		var clamped_ws := clampf(cur_wind, 0.0, 3.0)
		if absf(clamped_ws - WorldBuilderUtils._flag_wind_strength) > 0.002 or wd.distance_squared_to(WorldBuilderUtils._flag_wind_dir) > 1e-5:
			WorldBuilderUtils.update_flag_wind(cur_wind, wd)
		_flag_cloth_pivot.rotation.y = atan2(-wd.y, wd.x) + sin(_anim_t * (2.5 + cur_wind)) * 0.08

	# 3B. Live 6-Well CCR Status LEDs (1-DC MultiMesh < 75m) & Level 2 BOP Blowout Alert Beacon/Plume
	_led_sync_accum += dt
	if _led_sync_accum >= 0.25:
		_led_sync_accum = 0.0
		_update_ccr_well_status_leds(false)
	_update_bop_blowout_indicator(dt)

	# 4. Proximity-gated CCR Indoor Shadowless OmniLights (< 22.0m ONLY!)
	_update_ccr_lights(cam, cur_night)

	# 5. Zero-alloc Live Crew Reactions (Helicopter HLO Marshalling, Storm Bracing, Blowout, Photo Mode)
	if not evacuated:
		_update_crew_live_reactions(dt, cam)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func get_occluder_boxes() -> Array[AABB]:
	return occluder_boxes


func get_helipad_world_pos() -> Vector3:
	return global_position + HELIDECK_CENTER_LOCAL


func get_disembark_world_pos() -> Vector3:
	return global_position + Vector3(6.5, HELIDECK_Y + 0.08, -14.0)


func get_boat_landing_world_pos() -> Vector3:
	return global_position + Vector3(-16.8, BOAT_LANDING_Y + 0.15, 0.0)


func get_rig_crew() -> Array[Node3D]:
	return _rig_crew


func get_draw_call_estimate() -> Dictionary:
	return {
		"tier2_horizon_dc": 3, # RigHorizonSilhouetteMesh + RigBeaconEmissiveMesh + RigGasFlareFlameMesh
		"tier1_static_dc": 5,  # Walkways/Stairs + Equip/Piping + CCR Interiors(75m) + Glass + Emissives
		"tier1_dynamic_dc": 5, # 2 Cranes + RotaryTable + Signboard(280m) + Flag(600m) + gated flare particles
	}


# ==============================================================================
# SHARED EMISSIVE MATERIALS
# ==============================================================================
func _init_shared_emissive_materials() -> void:
	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_strobe_mat.albedo_color = Color(1.0, 0.14, 0.10)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.16, 0.08)
	_strobe_mat.emission_energy_multiplier = 3.2

	_flare_mat = StandardMaterial3D.new()
	_flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare_mat.vertex_color_use_as_albedo = true
	_flare_mat.albedo_color = Color(1.0, 0.72, 0.24)
	_flare_mat.emission_enabled = true
	_flare_mat.emission = Color(1.0, 0.52, 0.08)
	_flare_mat.emission_energy_multiplier = 4.2
	_flare_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_emissive_tier1_mat = StandardMaterial3D.new()
	_emissive_tier1_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_emissive_tier1_mat.vertex_color_use_as_albedo = true
	_emissive_tier1_mat.albedo_color = Color.WHITE


# ==============================================================================
# 1. TIER 2 — HORIZON SILHOUETTE (1 DC MACRO + 1 DC STROBES, visibility_range_end = 0.0)
# ==============================================================================
func _build_tier2_horizon_silhouette(
	col_root: Node3D,
	st_macro: SurfaceTool,
	st_strobes: SurfaceTool
) -> void:
	var c_jacket := Color(0.20, 0.25, 0.31)
	var c_splash_yel := Color(0.92, 0.72, 0.12)
	var c_deck_steel := Color(0.28, 0.32, 0.37)
	var c_deck_top := Color(0.32, 0.36, 0.40)
	var c_heli_green := Color(0.16, 0.36, 0.26)
	var c_accom_white := Color(0.86, 0.87, 0.85)
	var c_accom_navy := Color(0.14, 0.26, 0.42)
	var c_accom_orange := Color(0.90, 0.38, 0.10)
	var c_derrick_steel := Color(0.66, 0.70, 0.74)
	var c_derrick_red := Color(0.82, 0.18, 0.14)
	var c_derrick_white := Color(0.92, 0.93, 0.94)
	var c_flare_truss := Color(0.42, 0.46, 0.50)
	var c_red_strobe := Color(1.0, 0.16, 0.10)

	# --- 1A. 4 Battered Steel Jacket Legs (Y = -20.0..12.0m, bot +/-17.5 X / +/-14.5 Z, top +/-14.0 X / +/-11.5 Z, r = 1.05m) ---
	var bot_legs: Array[Vector3] = [
		Vector3(-17.5, -20.0, -14.5),
		Vector3( 17.5, -20.0, -14.5),
		Vector3( 17.5, -20.0,  14.5),
		Vector3(-17.5, -20.0,  14.5),
	]
	var top_legs: Array[Vector3] = [
		Vector3(-14.0, PROD_DECK_Y - 0.35, -11.5),
		Vector3( 14.0, PROD_DECK_Y - 0.35, -11.5),
		Vector3( 14.0, PROD_DECK_Y - 0.35,  11.5),
		Vector3(-14.0, PROD_DECK_Y - 0.35,  11.5),
	]

	for i in range(4):
		_st_add_strut(st_macro, bot_legs[i], top_legs[i], 1.05, c_jacket, 10)
		# Yellow anti-corrosion splash collars across waterline Y = -1.5..4.5m
		var f_low := (-1.5 - (-20.0)) / (PROD_DECK_Y - 0.35 - (-20.0))
		var f_hi := (4.5 - (-20.0)) / (PROD_DECK_Y - 0.35 - (-20.0))
		_st_add_strut(st_macro, bot_legs[i].lerp(top_legs[i], f_low), bot_legs[i].lerp(top_legs[i], f_hi), 1.24, c_splash_yel, 10)

	# Jacket horizontal ring beams & diagonal K-bracing tiers (Y = -12, -2, +5, +11.2m)
	var j_levels: PackedFloat32Array = [-12.0, -2.0, 5.0, PROD_DECK_Y - 0.80]
	for li in range(j_levels.size()):
		var y_lv := j_levels[li]
		var frac := (y_lv - (-20.0)) / (PROD_DECK_Y - 0.35 - (-20.0))
		var pts: Array[Vector3] = []
		for ci in range(4):
			pts.append(bot_legs[ci].lerp(top_legs[ci], frac))
		for ci in range(4):
			var nxt := (ci + 1) % 4
			_st_add_strut(st_macro, pts[ci], pts[nxt], 0.44, c_jacket, 8)
		if li < j_levels.size() - 1:
			var y_next := j_levels[li + 1]
			var frac_n := (y_next - (-20.0)) / (PROD_DECK_Y - 0.35 - (-20.0))
			var pts_n: Array[Vector3] = []
			for ci in range(4):
				pts_n.append(bot_legs[ci].lerp(top_legs[ci], frac_n))
			for ci in range(4):
				var nxt := (ci + 1) % 4
				var mid_top := pts_n[ci].lerp(pts_n[nxt], 0.5)
				_st_add_strut(st_macro, pts[ci], mid_top, 0.32, c_jacket, 6)
				_st_add_strut(st_macro, pts[nxt], mid_top, 0.32, c_jacket, 6)

	# --- 1B. Major Structural Deck Slabs (Level 2 Y=12.0, Level 3 Y=18.0, Level 4 North Helideck Y=24.50) ---
	# Level 2 Production/Cellar Deck (36.0m x 30.0m, top strictly Y = 12.00m) + Layer-1 collider
	_st_add_box(st_macro, Vector3(0.0, PROD_DECK_Y - 0.40, 0.0), Vector3(36.0, 0.80, 30.0), c_deck_top)
	_st_add_box(st_macro, Vector3(0.0, PROD_DECK_Y - 1.15, -11.5), Vector3(35.0, 0.72, 1.10), c_jacket)
	_st_add_box(st_macro, Vector3(0.0, PROD_DECK_Y - 1.15,  11.5), Vector3(35.0, 0.72, 1.10), c_jacket)
	_st_add_box(st_macro, Vector3(-14.0, PROD_DECK_Y - 1.15, 0.0), Vector3(1.10, 0.72, 29.0), c_jacket)
	_st_add_box(st_macro, Vector3( 14.0, PROD_DECK_Y - 1.15, 0.0), Vector3(1.10, 0.72, 29.0), c_jacket)
	_add_collider_box(col_root, Vector3(0.0, PROD_DECK_Y - 0.40, 0.0), Vector3(36.0, 0.80, 30.0))

	# Level 3 Main Drill Floor (36.0m x 30.0m, top strictly Y = 18.00m) + 8 heavy structural columns
	_st_add_box(st_macro, Vector3(0.0, MAIN_DECK_Y - 0.35, 0.0), Vector3(36.0, 0.70, 30.0), c_deck_steel)
	_add_collider_box(col_root, Vector3(0.0, MAIN_DECK_Y - 0.35, 0.0), Vector3(36.0, 0.70, 30.0))
	var deck_col_pts: Array[Vector2] = [
		Vector2(-16.8, -13.8), Vector2(0.0, -13.8), Vector2(16.8, -13.8),
		Vector2(-16.8,   0.0),                      Vector2(16.8,   0.0),
		Vector2(-16.8,  13.8), Vector2(0.0,  13.8), Vector2(16.8,  13.8),
	]
	for cp: Vector2 in deck_col_pts:
		_st_add_box(st_macro, Vector3(cp.x, (PROD_DECK_Y + MAIN_DECK_Y) * 0.5 - 0.15, cp.y), Vector3(0.85, 5.70, 0.85), c_jacket)
		_add_collider_box(col_root, Vector3(cp.x, (PROD_DECK_Y + MAIN_DECK_Y) * 0.5 - 0.15, cp.y), Vector3(0.90, 5.70, 0.90))

	# Accommodation Block Shell (X[-16..+16], Z[-15..-6], Y=18.0..24.2m) + Layer-1 solid core collider
	_st_add_box(st_macro, Vector3(0.0, 21.10, -10.5), Vector3(32.0, 6.20, 9.0), c_accom_white)
	# Signature offshore navy base skirting & energy-orange corporate horizontal fascia stripe
	_st_add_box(st_macro, Vector3(0.0, 18.65, -10.5), Vector3(32.16, 1.25, 9.16), c_accom_navy)
	_st_add_box(st_macro, Vector3(0.0, 23.82, -10.5), Vector3(32.22, 0.42, 9.22), c_accom_orange)
	_st_add_box(st_macro, Vector3(0.0, 24.16, -10.5), Vector3(32.35, 0.24, 9.35), c_deck_steel)
	_add_collider_box(col_root, Vector3(0.0, 21.10, -10.5), Vector3(32.0, 6.20, 9.0))

	# Level 4 North-Cantilevered Helideck (22.0m x 22.0m centered at (0, 24.50, -20.0), X[-11..+11], Z[-31..-9])
	_st_add_box(st_macro, Vector3(0.0, HELIDECK_Y - 0.28, -20.0), Vector3(22.0, 0.56, 22.0), c_heli_green)
	_st_add_box(st_macro, Vector3(0.0, HELIDECK_Y - 0.68, -20.0), Vector3(21.4, 0.26, 21.4), c_jacket)
	_add_collider_box(col_root, Vector3(0.0, HELIDECK_Y - 0.28, -20.0), Vector3(22.0, 0.56, 22.0))
	# Heavy diagonal steel cantilever truss struts bracing North Helideck back to Accommodation & North jacket edge
	for hx: float in [-9.6, -3.2, 3.2, 9.6]:
		_st_add_strut(st_macro, Vector3(hx, MAIN_DECK_Y - 0.4, -14.5), Vector3(hx, HELIDECK_Y - 0.65, -29.2), 0.36, c_jacket, 8)
		_st_add_strut(st_macro, Vector3(hx, PROD_DECK_Y - 0.2, -14.2), Vector3(hx, HELIDECK_Y - 0.65, -24.5), 0.34, c_jacket, 8)
	_st_add_strut(st_macro, Vector3(-9.6, HELIDECK_Y - 0.72, -29.2), Vector3(9.6, HELIDECK_Y - 0.72, -29.2), 0.32, c_jacket, 8)

	# --- 1C. 48m Steel Lattice Derrick Tower (X[-5..+5], Z[-4..+6], Y = 18.0..48.0m) ---
	var derrick_cx := 0.0
	var derrick_cz := 1.0 # Z[-4..+6] -> center +1.0, half-size 5.0!
	var d_tiers_y: PackedFloat32Array = [18.0, 23.0, 28.5, 34.0, 39.5, 44.0, 48.0]
	var d_tiers_hw: PackedFloat32Array = [5.0, 4.45, 3.85, 3.20, 2.55, 2.05, 1.80]

	# 4 Derrick base corner leg colliders (leaving wide walkable open arches at Drill Floor level!)
	for sx: float in [-4.8, 4.8]:
		for sz: float in [-3.8, 5.8]:
			_add_collider_box(col_root, Vector3(sx, MAIN_DECK_Y + 2.2, sz), Vector3(0.85, 4.4, 0.85))

	for ti in range(d_tiers_y.size() - 1):
		var y0 := d_tiers_y[ti]
		var y1 := d_tiers_y[ti + 1]
		var hw0 := d_tiers_hw[ti]
		var hw1 := d_tiers_hw[ti + 1]
		# Red/white aviation obstruction banding on upper Derrick tiers (Y >= 34m)
		var tier_col := c_derrick_steel
		if ti == 3 or ti == 5:
			tier_col = c_derrick_red
		elif ti == 4:
			tier_col = c_derrick_white

		var c0: Array[Vector3] = [
			Vector3(derrick_cx - hw0, y0, derrick_cz - hw0),
			Vector3(derrick_cx + hw0, y0, derrick_cz - hw0),
			Vector3(derrick_cx + hw0, y0, derrick_cz + hw0),
			Vector3(derrick_cx - hw0, y0, derrick_cz + hw0),
		]
		var c1: Array[Vector3] = [
			Vector3(derrick_cx - hw1, y1, derrick_cz - hw1),
			Vector3(derrick_cx + hw1, y1, derrick_cz - hw1),
			Vector3(derrick_cx + hw1, y1, derrick_cz + hw1),
			Vector3(derrick_cx - hw1, y1, derrick_cz + hw1),
		]
		for ci in range(4):
			var nxt := (ci + 1) % 4
			# Main vertical corner chord
			_st_add_strut(st_macro, c0[ci], c1[ci], 0.24 if ti < 3 else 0.19, tier_col, 8)
			# Upper horizontal girt
			_st_add_strut(st_macro, c1[ci], c1[nxt], 0.15, tier_col, 6)
			# X-bracing diagonals on all upper tiers (leave base tier ti == 0 open on North/East/West/South for walking!)
			if ti >= 1:
				_st_add_strut(st_macro, c0[ci], c1[nxt], 0.11, tier_col, 6)
				_st_add_strut(st_macro, c0[nxt], c1[ci], 0.11, tier_col, 6)

	# Monkeyboard racking balcony at Y = 34.0m + Crown Block pulley house at Y = 48.0m
	_st_add_box(st_macro, Vector3(derrick_cx, 34.05, derrick_cz - 3.65), Vector3(4.2, 0.35, 1.8), c_splash_yel)
	_st_add_box(st_macro, Vector3(derrick_cx, 48.35, derrick_cz), Vector3(4.2, 0.72, 4.2), c_derrick_red)
	_st_add_box(st_macro, Vector3(derrick_cx, 49.05, derrick_cz), Vector3(2.4, 0.78, 2.4), c_splash_yel)

	# --- 1D. 28m SE Cantilevered Flare Boom: (16.0, 18.5, 12.0) to (38.0, 31.0, 26.0) ---
	var f_start := Vector3(16.0, 18.5, 12.0)
	var f_end := Vector3(38.0, 31.0, 26.0)
	var f_dir := (f_end - f_start).normalized()
	var f_side := f_dir.cross(Vector3.UP).normalized()
	var f_up := f_side.cross(f_dir).normalized()
	var boom_segs := 6
	for bi in range(boom_segs):
		var u0 := float(bi) / float(boom_segs)
		var u1 := float(bi + 1) / float(boom_segs)
		var w0 := lerpf(1.35, 0.42, u0)
		var w1 := lerpf(1.35, 0.42, u1)
		var h0 := lerpf(1.45, 0.46, u0)
		var h1 := lerpf(1.45, 0.46, u1)
		var p0 := f_start.lerp(f_end, u0)
		var p1 := f_start.lerp(f_end, u1)
		var tri0: Array[Vector3] = [p0 - f_side * w0, p0 + f_side * w0, p0 + f_up * h0]
		var tri1: Array[Vector3] = [p1 - f_side * w1, p1 + f_side * w1, p1 + f_up * h1]
		for k in range(3):
			var kn := (k + 1) % 3
			_st_add_strut(st_macro, tri0[k], tri1[k], 0.14, c_flare_truss, 6)
			_st_add_strut(st_macro, tri1[k], tri1[kn], 0.09, c_flare_truss, 6)
			_st_add_strut(st_macro, tri0[k], tri1[kn], 0.075, c_flare_truss, 5)
	# High-pressure flare gas header pipe + angled burner nozzle tip at (38.0, 31.0, 26.0)
	_st_add_strut(st_macro, f_start + Vector3(0.0, 0.45, 0.0), f_end + Vector3(0.0, 0.15, 0.0), 0.22, c_accom_orange, 8)
	_st_add_cyl(st_macro, Vector3(38.0, 31.15, 26.0), 0.30, 0.36, 1.35, c_jacket, 10)
	# Twin steel stay cables anchoring Flare Boom midpoint back to Derrick mid-structure
	_st_add_strut(st_macro, Vector3(3.8, 28.5, 4.8), f_start.lerp(f_end, 0.62), 0.09, c_jacket, 6)
	_st_add_strut(st_macro, Vector3(16.0, 13.0, 12.0), f_start.lerp(f_end, 0.36), 0.22, c_jacket, 6)

	# --- 1E. 4 Red Aviation Warning Strobes (Derrick crown Y=48.5m + Helideck NW/NE corner pedestals -> 1 DC!) ---
	_st_add_sphere(st_strobes, Vector3(derrick_cx, 48.50, derrick_cz - 1.85), 0.36, c_red_strobe, 8, 5)
	_st_add_sphere(st_strobes, Vector3(derrick_cx, 48.50, derrick_cz + 1.85), 0.36, c_red_strobe, 8, 5)
	for hx_st: float in [-10.88, 10.88]:
		_st_add_cyl(st_macro, Vector3(hx_st, HELIDECK_Y + 0.24, -30.88), 0.06, 0.09, 0.48, c_jacket, 8)
		_st_add_sphere(st_strobes, Vector3(hx_st, HELIDECK_Y + 0.56, -30.88), 0.18, c_red_strobe, 8, 5)


# ==============================================================================
# 2. LEVEL 1 — WEST BOAT LANDING (Y=3.20m), TOE RAMP & SWITCHBACK STAIRS (3.2->7.6->12.0m)
# ==============================================================================
func _build_level1_boat_landing_and_stairs(col_root: Node3D, st_walk: SurfaceTool) -> void:
	var c_steel := Color(0.32, 0.36, 0.42)
	var c_dark := Color(0.22, 0.25, 0.30)
	var c_yellow := Color(0.92, 0.72, 0.12)
	var c_white := Color(0.86, 0.88, 0.88)
	var c_rubber := Color(0.10, 0.11, 0.13)

	# Main West Boat Landing Deck: X[-18.8..-14.8] (center -16.8, w 4.0m), Z[-6.0..+6.0] (l 12.0m), top Y = 3.20m
	_st_add_box(st_walk, Vector3(-16.8, BOAT_LANDING_Y - 0.18, 0.0), Vector3(4.0, 0.36, 12.0), c_steel)
	_add_collider_box(col_root, Vector3(-16.8, BOAT_LANDING_Y - 0.18, 0.0), Vector3(4.0, 0.36, 12.0))
	# Support steel diagonal struts back to West battered jacket legs
	_st_add_strut(st_walk, Vector3(-15.5, -1.8, -5.2), Vector3(-18.4, BOAT_LANDING_Y - 0.25, -5.2), 0.24, c_dark, 8)
	_st_add_strut(st_walk, Vector3(-15.5, -1.8,  5.2), Vector3(-18.4, BOAT_LANDING_Y - 0.25,  5.2), 0.24, c_dark, 8)
	_st_add_strut(st_walk, Vector3(-15.5, -1.8,  0.0), Vector3(-18.4, BOAT_LANDING_Y - 0.25,  0.0), 0.24, c_dark, 8)

	# Heavy Black Rubber Marine Boat Fenders along West face X = -19.0 (submerged Y[-1.55..+3.85] into troughs)
	for fz: float in [-4.5, -1.5, 1.5, 4.5]:
		_st_add_box(st_walk, Vector3(-19.0, 1.15, fz), Vector3(0.44, 5.40, 0.52), c_rubber)
		_add_collider_box(col_root, Vector3(-19.0, 1.15, fz), Vector3(0.44, 5.40, 0.52))
	# Yellow safety edge strips & boat mooring bollards
	_st_add_box(st_walk, Vector3(-18.65, BOAT_LANDING_Y + 0.015, 0.0), Vector3(0.28, 0.03, 11.8), c_yellow)
	for bz: float in [-4.6, 4.6]:
		_st_add_cyl(st_walk, Vector3(-18.3, BOAT_LANDING_Y + 0.22, bz), 0.14, 0.16, 0.44, c_yellow, 8)

	# Boat Landing Safety Railings (leave West boarding zone Z[-2.6..+4.2] & South toe ramp Z=+6.0 OPEN!)
	_add_railing_span(col_root, st_walk, Vector3(-14.88, BOAT_LANDING_Y, -5.9), Vector3(-14.88, BOAT_LANDING_Y, 5.9), 5, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-18.72, BOAT_LANDING_Y, -5.9), Vector3(-18.72, BOAT_LANDING_Y, -2.8), 2, c_white, c_yellow)

	# Submerged Water-Entry Toe Ramp at South end: Z[+6.0..+12.5], Y = 3.20 -> -1.55m (flush meet, zero lip!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(-16.8, -1.55, 12.5), Vector3(-16.8, BOAT_LANDING_Y, 6.0), 3.0, c_dark, 0.24)
	for si in range(9):
		var fu := float(si + 1) / 10.0
		_st_add_box(st_walk, Vector3(-16.8, lerpf(-1.45, BOAT_LANDING_Y - 0.02, fu), lerpf(12.3, 6.1, fu)), Vector3(2.84, 0.04, 0.09), c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-15.32, -0.45, 11.0), Vector3(-15.32, BOAT_LANDING_Y, 6.0), 3, c_white, c_yellow)

	# 2-Flight Switchback Stairs: Level 1 (3.20m) -> Mid-Landing (7.60m) -> Level 2 (12.00m)
	var mid_y := 7.60
	# Flight 1 (Northbound along X = -16.8, Z = -6.0 -> -14.2, rise 4.40m / run 8.20m = 28.2 deg!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(-16.8, BOAT_LANDING_Y, -6.0), Vector3(-16.8, mid_y, -14.2), 2.30, c_steel, 0.24)
	_add_railing_span(col_root, st_walk, Vector3(-15.65, BOAT_LANDING_Y, -6.0), Vector3(-15.65, mid_y, -14.2), 5, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-17.95, BOAT_LANDING_Y, -6.0), Vector3(-17.95, mid_y, -14.2), 5, c_white, c_yellow)
	for ti in range(11):
		var tu := float(ti + 1) / 12.0
		_st_add_box(st_walk, Vector3(-16.8, lerpf(BOAT_LANDING_Y + 0.02, mid_y - 0.02, tu), lerpf(-6.1, -14.1, tu)), Vector3(2.14, 0.035, 0.08), c_yellow)

	# Mid-Landing at Y = 7.60m: X[-21.1..-15.5], Z[-16.8..-14.2] (South face strictly Z = -14.2!)
	_st_add_box(st_walk, Vector3(-18.3, mid_y - 0.16, -15.5), Vector3(5.6, 0.32, 2.6), c_steel)
	_add_collider_box(col_root, Vector3(-18.3, mid_y - 0.16, -15.5), Vector3(5.6, 0.32, 2.6))
	_st_add_strut(st_walk, Vector3(-15.2, 3.2, -13.0), Vector3(-20.4, mid_y - 0.22, -16.2), 0.22, c_dark, 8)
	_add_railing_span(col_root, st_walk, Vector3(-21.05, mid_y, -16.75), Vector3(-15.55, mid_y, -16.75), 3, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-21.05, mid_y, -16.75), Vector3(-21.05, mid_y, -14.22), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-15.55, mid_y, -16.75), Vector3(-15.55, mid_y, -14.22), 2, c_white, c_yellow)

	# Flight 2 (Southbound along X = -19.8, Z = -14.2 -> -6.0, 28.2 deg!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(-19.8, mid_y, -14.2), Vector3(-19.8, PROD_DECK_Y, -6.0), 2.30, c_steel, 0.24)
	_add_railing_span(col_root, st_walk, Vector3(-20.95, mid_y, -14.2), Vector3(-20.95, PROD_DECK_Y, -6.0), 5, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-18.65, mid_y, -14.2), Vector3(-18.65, PROD_DECK_Y, -6.0), 5, c_white, c_yellow)
	for ti in range(11):
		var tu := float(ti + 1) / 12.0
		_st_add_box(st_walk, Vector3(-19.8, lerpf(mid_y + 0.02, PROD_DECK_Y - 0.02, tu), lerpf(-14.1, -6.1, tu)), Vector3(2.14, 0.035, 0.08), c_yellow)

	# Upper Entry Gangway at Y = 12.0m: X[-21.10..-18.02], Z[-6.0..-3.2] (zero coplanar overlap with Level 2 slab X=-18.0!)
	_st_add_box(st_walk, Vector3(-19.56, PROD_DECK_Y - 0.16, -4.6), Vector3(3.08, 0.32, 2.8), c_steel)
	_add_collider_box(col_root, Vector3(-19.55, PROD_DECK_Y - 0.16, -4.6), Vector3(3.12, 0.32, 2.8))
	_st_add_strut(st_walk, Vector3(-14.85, 5.0, -4.6), Vector3(-20.4, PROD_DECK_Y - 0.22, -4.6), 0.22, c_dark, 8)
	_add_railing_span(col_root, st_walk, Vector3(-21.05, PROD_DECK_Y, -6.0), Vector3(-21.05, PROD_DECK_Y, -3.22), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-21.05, PROD_DECK_Y, -3.22), Vector3(-18.02, PROD_DECK_Y, -3.22), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-18.65, PROD_DECK_Y, -6.0), Vector3(-18.02, PROD_DECK_Y, -6.0), 1, c_white, c_yellow)


# ==============================================================================
# 3. LEVEL 2 — PRODUCTION / CELLAR DECK (Y=12.0m, 6 WELLS, BOP, SEPARATORS, CRANES, LIFEBOATS)
# ==============================================================================
func _build_level2_production_deck(
	col_root: Node3D,
	st_walk: SurfaceTool,
	st_equip: SurfaceTool,
	st_glass: SurfaceTool
) -> void:
	var dy := PROD_DECK_Y
	var c_yellow := Color(0.92, 0.72, 0.12)
	var c_white := Color(0.86, 0.88, 0.88)
	var c_steel := Color(0.32, 0.36, 0.42)
	var c_dark := Color(0.20, 0.23, 0.28)
	var c_bop_red := Color(0.86, 0.22, 0.12)
	var c_pipe_red := Color(0.82, 0.16, 0.14)
	var c_pipe_yel := Color(0.94, 0.76, 0.10)
	var c_pipe_brn := Color(0.46, 0.28, 0.14)
	var c_pipe_blu := Color(0.14, 0.46, 0.78)
	var c_sep_grey := Color(0.68, 0.72, 0.75)
	var c_lifeboat_org := Color(0.96, 0.36, 0.06)
	var c_glass := Color(0.14, 0.30, 0.44, 0.46)

	# Perimeter Safety Yellow Edge Lines & Railings (leave West entry Z[-6.0..-3.2] & East stair gap Z[-12.0..-9.2] OPEN!)
	_st_add_box(st_walk, Vector3(0.0, dy + 0.014, -14.80), Vector3(35.6, 0.028, 0.30), c_yellow)
	_st_add_box(st_walk, Vector3(0.0, dy + 0.014,  14.80), Vector3(35.6, 0.028, 0.30), c_yellow)
	_st_add_box(st_walk, Vector3(-17.80, dy + 0.014, 0.0), Vector3(0.30, 0.028, 29.6), c_yellow)
	_st_add_box(st_walk, Vector3( 17.80, dy + 0.014, 0.0), Vector3(0.30, 0.028, 29.6), c_yellow)

	_add_railing_span(col_root, st_walk, Vector3(-17.85, dy, -14.85), Vector3(17.85, dy, -14.85), 14, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-17.85, dy,  14.85), Vector3(17.85, dy,  14.85), 14, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-17.85, dy, -14.85), Vector3(-17.85, dy, -6.05), 4, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-17.85, dy,  -3.15), Vector3(-17.85, dy, 14.85), 7, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3( 17.85, dy, -14.85), Vector3( 17.85, dy, -12.05), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3( 17.85, dy,  -9.15), Vector3( 17.85, dy,  14.85), 10, c_white, c_yellow)

	# --- 3A. 6 Wellhead Christmas Trees (WELL-01..06) + Red-Orange BOP Stacks (X[-8..+8], Z[+2..+9]) ---
	var well_xs: PackedFloat32Array = [-7.5, -5.0, -2.5, 2.5, 5.0, 7.5]
	for wi in range(well_xs.size()):
		var wx := well_xs[wi]
		var wz := 6.60
		# Subsea conductor casing pipe plunging through cellar deck down into sea (-16m -> +12m)
		_st_add_cyl(st_equip, Vector3(wx, dy - 14.0, wz), 0.34, 0.34, 28.0, c_dark, 8)
		# Heavy square wellhead flange pedestal
		_st_add_box(st_equip, Vector3(wx, dy + 0.36, wz), Vector3(1.15, 0.72, 1.15), c_steel)
		# Red-orange Blowout Preventer (BOP) ram stack with lateral hydraulic actuators
		_st_add_cyl(st_equip, Vector3(wx, dy + 1.48, wz), 0.38, 0.42, 1.56, c_bop_red, 10)
		_st_add_box(st_equip, Vector3(wx, dy + 1.25, wz), Vector3(1.42, 0.34, 0.44), c_bop_red)
		_st_add_box(st_equip, Vector3(wx, dy + 1.80, wz), Vector3(1.36, 0.32, 0.42), c_bop_red)
		# Christmas Tree master valve crown, choke wing arms & circular pressure gauge dial
		_st_add_cyl(st_equip, Vector3(wx, dy + 2.72, wz), 0.24, 0.30, 0.96, c_yellow, 8)
		_st_add_box(st_equip, Vector3(wx, dy + 2.65, wz), Vector3(1.48, 0.22, 0.24), c_steel)
		_st_add_cyl(st_equip, Vector3(wx, dy + 2.15, wz - 0.38), 0.16, 0.16, 0.08, c_white, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_add_cyl(st_equip, Vector3(wx, dy + 3.35, wz), 0.14, 0.18, 0.36, c_bop_red, 8)
		# Choke handwheel on North inspection face
		_st_add_cyl(st_equip, Vector3(wx, dy + 1.50, wz - 0.52), 0.22, 0.22, 0.05, c_yellow, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Colliders for West & East 3-wellhead bays (keeping central aisle X[-1.2..+1.2] clear for BOP valve station!)
	_add_collider_box(col_root, Vector3(-5.0, dy + 1.75, 6.60), Vector3(6.6, 3.5, 1.85))
	_add_collider_box(col_root, Vector3( 5.0, dy + 1.75, 6.60), Vector3(6.6, 3.5, 1.85))

	# Central Master BOP Hydraulic Control Manifold & Valve Pedestal at (0.0, dy, 5.5) (Station 3: oil_rig_bop_valve!)
	_st_add_box(st_equip, Vector3(0.0, dy + 0.72, 6.55), Vector3(1.80, 1.44, 1.10), c_bop_red)
	_st_add_box(st_equip, Vector3(0.0, dy + 1.56, 6.55), Vector3(1.64, 0.28, 0.94), c_yellow)
	_st_add_cyl(st_equip, Vector3(-0.45, dy + 1.15, 5.95), 0.24, 0.24, 0.06, c_yellow, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_add_cyl(st_equip, Vector3( 0.45, dy + 1.15, 5.95), 0.24, 0.24, 0.06, c_white, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_add_collider_box(col_root, Vector3(0.0, dy + 0.85, 6.55), Vector3(1.88, 1.70, 1.18))

	# --- 3B. Twin 3-Phase Crude/Gas/Water Separators (X[-13..-5], Z[-11..-5]) ---
	for sz: float in [-9.6, -6.6]:
		# Horizontal heavy cylindrical pressure vessel (length 7.6m along X, radius 1.12m)
		_st_add_cyl(st_equip, Vector3(-9.0, dy + 1.78, sz), 1.12, 1.12, 7.60, c_sep_grey, 14, Vector3(0.0, 0.0, PI * 0.5))
		_st_add_sphere(st_equip, Vector3(-12.8, dy + 1.78, sz), 1.10, c_sep_grey, 10, 6)
		_st_add_sphere(st_equip, Vector3( -5.2, dy + 1.78, sz), 1.10, c_sep_grey, 10, 6)
		# Yellow hazard identification band & concrete/steel cradle saddles
		_st_add_cyl(st_equip, Vector3(-9.0, dy + 1.78, sz), 1.14, 1.14, 0.52, c_yellow, 14, Vector3(0.0, 0.0, PI * 0.5))
		for sx: float in [-11.4, -9.0, -6.6]:
			_st_add_box(st_equip, Vector3(sx, dy + 0.56, sz), Vector3(0.42, 1.12, 1.95), c_dark)
		# Top relief valve stack & inspection platform dome
		_st_add_cyl(st_equip, Vector3(-9.0, dy + 3.15, sz), 0.26, 0.30, 0.65, c_bop_red, 8)
	_add_collider_box(col_root, Vector3(-9.0, dy + 1.65, -8.1), Vector3(8.8, 3.3, 5.6))

	# --- 3C. Color-Coded Process Piping Runs (Red Fire-Water / Yellow Gas / Brown Crude / Blue Seawater) ---
	# Brown Crude Oil Header: Wellheads (Z=8.2) -> East Export Manifold (17.5, dy+0.8, 6.0) feeding FSO floating hose!
	_st_add_strut(st_equip, Vector3(-9.0, dy + 0.85, 8.2), Vector3(17.6, dy + 0.85, 8.2), 0.20, c_pipe_brn, 8)
	# Overhead Crude Bridge (Y = 16.40m -> 4.4m clear headroom!) with vertical risers at Z = -5.0 and Z = 8.2
	_st_add_strut(st_equip, Vector3(-9.0, dy + 1.25, -5.0), Vector3(-9.0, dy + 4.40, -5.0), 0.18, c_pipe_brn, 8)
	_st_add_strut(st_equip, Vector3(-9.0, dy + 4.40, -5.0), Vector3(-9.0, dy + 4.40,  8.2), 0.18, c_pipe_brn, 8)
	_st_add_strut(st_equip, Vector3(-9.0, dy + 4.40,  8.2), Vector3(-9.0, dy + 0.85,  8.2), 0.18, c_pipe_brn, 8)
	_st_add_strut(st_equip, Vector3(17.6, dy + 0.85, 8.2), Vector3(17.6, dy + 0.85, 6.0), 0.20, c_pipe_brn, 8)
	_st_add_strut(st_equip, Vector3(17.6, dy + 0.85, 6.0), Vector3(17.8, 0.15, 6.0), 0.20, c_pipe_brn, 8)
	# Yellow High-Pressure Gas Line: Separators -> SE Flare Boom riser (16.0, 18.5, 12.0)
	_st_add_strut(st_equip, Vector3(-5.0, dy + 2.85, -8.1), Vector3(12.5, dy + 2.85, -8.1), 0.16, c_pipe_yel, 8)
	_st_add_strut(st_equip, Vector3(12.5, dy + 2.85, -8.1), Vector3(12.5, dy + 2.85, 11.8), 0.16, c_pipe_yel, 8)
	_st_add_strut(st_equip, Vector3(12.5, dy + 2.85, 11.8), Vector3(16.0, MAIN_DECK_Y + 0.65, 12.0), 0.16, c_pipe_yel, 8)
	# Red Fire-Water Ring Main along North & South overhead rack (Y = dy + 4.4m -> zero head collision!)
	_st_add_strut(st_equip, Vector3(-16.5, dy + 4.40, -13.4), Vector3(16.5, dy + 4.40, -13.4), 0.14, c_pipe_red, 8)
	_st_add_strut(st_equip, Vector3(-16.5, dy + 4.40,  13.4), Vector3(16.5, dy + 4.40,  13.4), 0.14, c_pipe_red, 8)
	# Blue Seawater Cooling & Ballast Line along East/West overhead rack
	_st_add_strut(st_equip, Vector3(-16.2, dy + 4.10, -13.2), Vector3(-16.2, dy + 4.10, 13.2), 0.14, c_pipe_blu, 8)
	_st_add_strut(st_equip, Vector3( 16.2, dy + 4.10, -13.2), Vector3( 16.2, dy + 4.10, 13.2), 0.14, c_pipe_blu, 8)

	# (Pedestal Cranes relocated unobstructed onto Level 3 Main Deck Y=18.0m in _build_level3_drill_floor_and_ccr!)

	# --- 3E. 2 Bright Orange Free-Fall Lifeboats on Angled Launching Skids at South Edge (X=+/-10.5, Z=+15.8) ---
	for lx: float in [-10.5, 10.5]:
		var sk_base := Vector3(lx, dy, 15.8)
		# Heavy angled steel launch davit frame tilting South (+Z) down at 32 deg over ocean
		_st_add_strut(st_equip, Vector3(lx - 1.1, dy, 14.5), Vector3(lx - 1.1, dy + 3.2, 14.8), 0.18, c_steel, 8)
		_st_add_strut(st_equip, Vector3(lx + 1.1, dy, 14.5), Vector3(lx + 1.1, dy + 3.2, 14.8), 0.18, c_steel, 8)
		_st_add_strut(st_equip, Vector3(lx - 1.1, dy + 2.8, 14.6), Vector3(lx - 1.1, dy - 0.6, 19.6), 0.16, c_yellow, 8)
		_st_add_strut(st_equip, Vector3(lx + 1.1, dy + 2.8, 14.6), Vector3(lx + 1.1, dy - 0.6, 19.6), 0.16, c_yellow, 8)
		# Streamlined bright-orange enclosed Free-Fall Lifeboat hull & canopy
		var lb_rot := Vector3(0.56, 0.0, 0.0)
		_st_add_box(st_equip, sk_base + Vector3(0.0, 1.75, 1.15), Vector3(2.10, 1.55, 5.20), c_lifeboat_org, lb_rot)
		_st_add_cyl(st_equip, sk_base + Vector3(0.0, 0.82, 3.62), 0.42, 0.98, 1.65, c_lifeboat_org, 10, Vector3(0.56 + PI * 0.5, 0.0, 0.0))
		_st_add_box(st_glass, sk_base + Vector3(0.0, 2.38, 1.85), Vector3(1.52, 0.42, 0.78), c_glass, lb_rot)

	# --- 3F. Flush Exterior East Stairs: Level 2 (12.0m) -> Mid-Landing (15.0m) -> Level 3 (18.0m) ---
	var mid23_y := 15.00
	# Lower Step-Out Pad (Y = 12.0m): X[18.0..20.6], Z[-12.0..-9.2]
	_st_add_box(st_walk, Vector3(19.3, dy - 0.16, -10.6), Vector3(2.6, 0.32, 2.8), c_steel)
	_add_collider_box(col_root, Vector3(19.3, dy - 0.16, -10.6), Vector3(2.6, 0.32, 2.8))
	_add_railing_span(col_root, st_walk, Vector3(18.02, dy, -11.98), Vector3(20.55, dy, -11.98), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(20.55, dy, -11.98), Vector3(20.55, dy, -9.20), 2, c_white, c_yellow)

	# Flight 1 (Southbound along X = 19.3, Z = -9.2 -> -3.2, rise 3.0m / run 6.0m = 26.6 deg!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(19.3, dy, -9.2), Vector3(19.3, mid23_y, -3.2), 2.30, c_steel, 0.24)
	_add_railing_span(col_root, st_walk, Vector3(20.48, dy, -9.2), Vector3(20.48, mid23_y, -3.2), 4, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(18.12, dy, -9.2), Vector3(18.12, mid23_y, -3.2), 4, c_white, c_yellow)
	for ti in range(9):
		var tu := float(ti + 1) / 10.0
		_st_add_box(st_walk, Vector3(19.3, lerpf(dy + 0.02, mid23_y - 0.02, tu), lerpf(-9.1, -3.3, tu)), Vector3(2.14, 0.035, 0.08), c_yellow)

	# Mid-Landing (Y = 15.0m): X[18.0..20.6], Z[-3.2..-0.6]
	_st_add_box(st_walk, Vector3(19.3, mid23_y - 0.16, -1.9), Vector3(2.6, 0.32, 2.6), c_steel)
	_add_collider_box(col_root, Vector3(19.3, mid23_y - 0.16, -1.9), Vector3(2.6, 0.32, 2.6))
	_st_add_strut(st_walk, Vector3(17.8, dy - 0.2, -1.9), Vector3(20.4, mid23_y - 0.22, -1.9), 0.20, c_dark, 6)
	_add_railing_span(col_root, st_walk, Vector3(20.55, mid23_y, -3.2), Vector3(20.55, mid23_y, -0.6), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(18.08, mid23_y, -3.2), Vector3(18.08, mid23_y, -0.6), 2, c_white, c_yellow)

	# Flight 2 (Southbound along X = 19.3, Z = -0.6 -> +5.4, 26.6 deg!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(19.3, mid23_y, -0.6), Vector3(19.3, MAIN_DECK_Y, 5.4), 2.30, c_steel, 0.24)
	_add_railing_span(col_root, st_walk, Vector3(20.48, mid23_y, -0.6), Vector3(20.48, MAIN_DECK_Y, 5.4), 4, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(18.12, mid23_y, -0.6), Vector3(18.12, MAIN_DECK_Y, 5.4), 4, c_white, c_yellow)
	for ti in range(9):
		var tu := float(ti + 1) / 10.0
		_st_add_box(st_walk, Vector3(19.3, lerpf(mid23_y + 0.02, MAIN_DECK_Y - 0.02, tu), lerpf(-0.5, 5.3, tu)), Vector3(2.14, 0.035, 0.08), c_yellow)

	# Upper Entry Landing (Y = 18.0m): X[18.0..20.6], Z[+5.4..+8.2] opening straight onto Level 3 Main Deck!
	_st_add_box(st_walk, Vector3(19.3, MAIN_DECK_Y - 0.16, 6.8), Vector3(2.6, 0.32, 2.8), c_steel)
	_add_collider_box(col_root, Vector3(19.3, MAIN_DECK_Y - 0.16, 6.8), Vector3(2.6, 0.32, 2.8))
	_st_add_strut(st_walk, Vector3(17.8, mid23_y, 6.8), Vector3(20.4, MAIN_DECK_Y - 0.22, 6.8), 0.20, c_dark, 6)
	_add_railing_span(col_root, st_walk, Vector3(20.55, MAIN_DECK_Y, 5.4), Vector3(20.55, MAIN_DECK_Y, 8.18), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(18.02, MAIN_DECK_Y, 8.18), Vector3(20.55, MAIN_DECK_Y, 8.18), 2, c_white, c_yellow)


# ==============================================================================
# 4. LEVEL 3 — MAIN DRILL FLOOR (Y=18.0m) & HOLLOW WALKABLE CCR (X[-14.5..-5.5], Z[+5.0..+13.5])
# ==============================================================================
func _build_level3_drill_floor_and_ccr(
	col_root: Node3D,
	st_walk: SurfaceTool,
	st_equip: SurfaceTool,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	st_emissive: SurfaceTool
) -> void:
	var dy := MAIN_DECK_Y
	var fy := CCR_FLOOR_Y
	var c_yellow := Color(0.92, 0.72, 0.12)
	var c_white := Color(0.86, 0.88, 0.88)
	var c_wall_ext := Color(0.84, 0.86, 0.84)
	var c_wall_navy := Color(0.16, 0.28, 0.44)
	var c_wall_org := Color(0.90, 0.38, 0.10)
	var c_floor_ccr := Color(0.28, 0.32, 0.37)
	var c_ceil_ccr := Color(0.86, 0.88, 0.90)
	var c_frame := Color(0.20, 0.25, 0.32)
	var c_glass := Color(0.14, 0.32, 0.46, 0.38)
	var c_steel_dk := Color(0.18, 0.22, 0.28)
	var c_steel_lt := Color(0.68, 0.72, 0.76)
	var c_wood := Color(0.56, 0.36, 0.20)
	var c_red := Color(0.86, 0.14, 0.12)
	var c_cyan_led := Color(0.16, 0.92, 1.0)
	var c_green_led := Color(0.16, 0.98, 0.46)
	var c_red_led := Color(1.0, 0.18, 0.14)

	# Level 3 Perimeter Safety Railings (leave East Level 2->3 entry gap Z[+5.4..+8.2] OPEN!)
	_add_railing_span(col_root, st_walk, Vector3(-17.85, dy, -14.85), Vector3(-17.85, dy, 14.85), 12, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(-17.85, dy,  14.85), Vector3( 17.85, dy, 14.85), 14, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3( 17.85, dy, -14.85), Vector3( 17.85, dy,  5.35), 8, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3( 17.85, dy,   8.25), Vector3( 17.85, dy, 14.85), 3, c_white, c_yellow)

	# --- 4A. Drill Floor Equipment (Drawworks Winch House, Drill Pipe Setback Rack & Safety Rest Bench) ---
	# Rotary Table steel housing collar at (0.0, dy, 1.0) (rotating kelly & drill pipe built as animated pivot!)
	_st_add_box(st_equip, Vector3(0.0, dy + 0.14, 1.0), Vector3(2.80, 0.28, 2.80), c_yellow)
	_st_add_cyl(st_equip, Vector3(0.0, dy + 0.30, 1.0), 0.92, 0.98, 0.20, c_steel_dk, 16)
	# Heavy Drawworks Winch House behind Derrick at (0.0, dy, 8.8)
	_st_add_box(st_equip, Vector3(0.0, dy + 1.35, 9.2), Vector3(5.6, 2.70, 3.2), c_wall_navy)
	_st_add_box(st_equip, Vector3(0.0, dy + 2.78, 9.2), Vector3(5.8, 0.16, 3.4), c_yellow)
	_st_add_cyl(st_equip, Vector3(0.0, dy + 1.45, 7.65), 0.78, 0.78, 2.80, c_steel_lt, 12, Vector3(0.0, 0.0, PI * 0.5))
	_add_collider_box(col_root, Vector3(0.0, dy + 1.40, 9.2), Vector3(5.8, 2.80, 3.4))

	# Stacked Drill Pipe Rack along East Drill Floor (X = 11.8, Z = 2.0)
	_st_add_box(st_equip, Vector3(11.8, dy + 0.28, 2.0), Vector3(4.2, 0.56, 3.4), c_steel_dk)
	for pi in range(5):
		var pz := 0.75 + float(pi) * 0.62
		_st_add_cyl(st_equip, Vector3(11.8, dy + 0.74, pz), 0.14, 0.14, 4.0, c_wall_org, 8, Vector3(0.0, 0.0, PI * 0.5))
	_add_collider_box(col_root, Vector3(11.8, dy + 0.50, 2.0), Vector3(4.3, 1.0, 3.5))

	# 2 Unobstructed Level 3 Pedestal Crane Static Towers: West/NW (-16.0, 18.0, -2.5) & East/NE (16.0, 18.0, +1.8)
	# (East pedestal at Z=+1.8 cleanly clears Level 3->4 Helideck stair Mid-Landing Z[-5.9..-1.3], L2->L3 stairs & Flare Boom!)
	for cp: Vector3 in [Vector3(-16.0, dy, -2.5), Vector3(16.0, dy, 1.8)]:
		_st_add_cyl(st_equip, cp + Vector3(0.0, 1.50, 0.0), 0.85, 1.05, 3.00, c_yellow, 12)
		_st_add_cyl(st_equip, cp + Vector3(0.0, 3.10, 0.0), 1.00, 1.00, 0.22, c_steel_dk, 12)
		_add_collider_box(col_root, cp + Vector3(0.0, 1.60, 0.0), Vector3(2.15, 3.20, 2.15))

	# Accommodation Block South Facade Porthole Windows & Door Details (facing Drill Floor Z = -6.0)
	for wx: float in [-13.0, -9.5, -6.0, 6.0, 9.5, 13.0]:
		_st_add_box(st_equip, Vector3(wx, dy + 1.85, -5.94), Vector3(2.2, 1.25, 0.12), c_frame)
		_st_add_box(st_glass, Vector3(wx, dy + 1.85, -5.88), Vector3(2.0, 1.05, 0.04), c_glass)
		_st_add_box(st_equip, Vector3(wx, dy + 4.35, -5.94), Vector3(2.2, 1.15, 0.12), c_frame)
		_st_add_box(st_glass, Vector3(wx, dy + 4.35, -5.88), Vector3(2.0, 0.95, 0.04), c_glass)
	# Steel bulkhead doors into Accommodation Block
	_st_add_box(st_equip, Vector3(-11.2, dy + 1.12, -5.92), Vector3(1.25, 2.24, 0.14), c_wall_org)

	# Main Deck Crew Rest Bench at (11.5, dy, 8.5) (matches "sittable_anchors"!)
	var b_xf := Transform3D(Basis(Vector3.UP, -PI * 0.75), Vector3(11.5, dy, 8.5))
	_st_add_box_xf(st_walk, b_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.0)), Vector3(2.20, 0.08, 0.56), c_wood)
	_st_add_box_xf(st_walk, b_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, 0.24)), Vector3(2.20, 0.42, 0.07), c_wood)
	for blx: float in [-0.88, 0.88]:
		_st_add_box_xf(st_walk, b_xf * Transform3D(Basis.IDENTITY, Vector3(blx, 0.22, 0.0)), Vector3(0.10, 0.44, 0.48), c_steel_dk)
	_add_collider_box(col_root, Vector3(11.5, dy + 0.44, 8.5), Vector3(1.85, 0.88, 1.85))

	# --- 4B. Hollow Walkable Central Control Room (CCR): X[-14.5..-5.5], Z[+5.0..+13.5], Y=18.05..21.40m ---
	# Floor Slab & Ceiling Roof Slab
	_st_add_box(st_equip, Vector3(-10.0, fy - 0.03, 9.25), Vector3(9.0, 0.06, 8.5), c_floor_ccr)
	_add_collider_box(col_root, Vector3(-10.0, fy - 0.03, 9.25), Vector3(9.0, 0.06, 8.5))
	# Smooth beveled threshold ramp at wide 2.2m North doorway (X[-11.1..-8.9], Z = +5.0)
	WorldBuilderUtils.add_collider_ramp(col_root, Vector3(-10.0, dy, 4.55), Vector3(-10.0, fy, 5.00), 2.24, 0.08)

	_st_add_box(st_equip, Vector3(-10.0, CCR_CEIL_Y + 0.14, 9.25), Vector3(9.30, 0.28, 8.80), c_ceil_ccr)
	_st_add_box(st_equip, Vector3(-10.0, CCR_CEIL_Y + 0.24, 9.25), Vector3(9.42, 0.14, 8.92), c_wall_org)
	_add_collider_box(col_root, Vector3(-10.0, CCR_CEIL_Y + 0.14, 9.25), Vector3(9.30, 0.28, 8.80))

	# North Wall (Z = +5.0) with WIDE 2.2m OPEN DOORWAY X[-11.1..-8.9] + flanking windows!
	_add_ccr_window_wall_x(col_root, st_equip, st_glass, -14.5, -11.1, 5.0, c_wall_ext, c_wall_navy, c_frame, c_glass)
	# Doorway header & jambs (X[-11.1..-8.9], Y = 18.05..20.60 OPEN!)
	_add_ccr_wall_x(col_root, st_equip, -11.1, -8.9, 5.0, 20.60, CCR_CEIL_Y, c_wall_ext, c_wall_navy, false)
	_st_add_box(st_equip, Vector3(-11.06, 19.32, 5.0), Vector3(0.10, 2.54, 0.30), c_frame)
	_st_add_box(st_equip, Vector3( -8.94, 19.32, 5.0), Vector3(0.10, 2.54, 0.30), c_frame)
	_st_add_box(st_equip, Vector3(-10.00, 20.62, 5.0), Vector3(2.22, 0.10, 0.30), c_yellow)
	_add_ccr_window_wall_x(col_root, st_equip, st_glass, -8.9, -5.5, 5.0, c_wall_ext, c_wall_navy, c_frame, c_glass)

	# South Solid Wall (Z = +13.5, backs SCADA Mimic Wall)
	_add_ccr_wall_x(col_root, st_equip, -14.5, -5.5, 13.5, fy, CCR_CEIL_Y, c_wall_ext, c_wall_navy, true)
	# West & East Panoramic Window Walls (X = -14.5 & X = -5.5)
	_add_ccr_wall_z(col_root, st_equip, 5.0, 6.2, -14.5, fy, CCR_CEIL_Y, c_wall_ext, c_wall_navy, true)
	_add_ccr_window_wall_z(col_root, st_equip, st_glass, 6.2, 12.2, -14.5, c_wall_ext, c_wall_navy, c_frame, c_glass)
	_add_ccr_wall_z(col_root, st_equip, 12.2, 13.5, -14.5, fy, CCR_CEIL_Y, c_wall_ext, c_wall_navy, true)

	_add_ccr_wall_z(col_root, st_equip, 5.0, 6.2, -5.5, fy, CCR_CEIL_Y, c_wall_ext, c_wall_navy, true)
	_add_ccr_window_wall_z(col_root, st_equip, st_glass, 6.2, 12.2, -5.5, c_wall_ext, c_wall_navy, c_frame, c_glass)
	_add_ccr_wall_z(col_root, st_equip, 12.2, 13.5, -5.5, fy, CCR_CEIL_Y, c_wall_ext, c_wall_navy, true)

	# --- 4C. CCR Interior Furnishings (STRICTLY culled visibility_range_end = 75.0!) ---
	# 1) SCADA Mimic Wall along South wall (Z = +13.15)
	_st_add_box(st_int, Vector3(-10.0, fy + 1.55, 13.18), Vector3(7.4, 2.30, 0.24), c_steel_dk)
	# 6-Well glowing telemetry screens on mimic wall (lower status LED bar driven live by 1-DC MultiMesh!)
	for wi in range(6):
		var sx := -12.75 + float(wi) * 1.10
		var col_led := c_cyan_led if (wi % 2 == 0) else c_green_led
		_st_add_box(st_emissive, Vector3(sx, fy + 1.92, 13.04), Vector3(0.86, 0.62, 0.03), col_led)

	# 2) 6-Well SCADA Operator Console Desk (X[-13.0..-7.0], Z = +10.85) + Red ESD Emergency Switch!
	_st_add_box(st_int, Vector3(-10.0, fy + 0.42, 10.90), Vector3(6.0, 0.84, 1.05), c_steel_dk)
	_st_add_box(st_int, Vector3(-10.0, fy + 0.86, 10.90), Vector3(6.12, 0.06, 1.12), c_steel_lt)
	# Dual operator monitor banks on desk
	for mx: float in [-11.4, -8.6]:
		_st_add_box(st_int, Vector3(mx, fy + 1.24, 11.18), Vector3(1.65, 0.62, 0.14), c_steel_dk)
		_st_add_box(st_emissive, Vector3(mx, fy + 1.24, 11.09), Vector3(1.50, 0.48, 0.02), c_cyan_led)
		# Swivel operator chair seated cleanly at (mx, fy, 9.75), seat_height = 0.46!
		_st_add_cyl(st_int, Vector3(mx, fy + 0.04, 9.75), 0.26, 0.30, 0.08, c_steel_dk, 10)
		_st_add_cyl(st_int, Vector3(mx, fy + 0.24, 9.75), 0.05, 0.05, 0.40, c_steel_lt, 8)
		_st_add_box(st_int, Vector3(mx, fy + 0.45, 9.75), Vector3(0.48, 0.07, 0.48), c_wall_navy)
		_st_add_box(st_int, Vector3(mx, fy + 0.76, 9.52), Vector3(0.46, 0.56, 0.07), c_wall_navy)
	# Prominent Red ESD Emergency Shut-Down Mushroom Switch at center of SCADA console (-10.0, fy+0.92, 10.62)
	_st_add_box(st_int, Vector3(-10.0, fy + 0.96, 10.62), Vector3(0.38, 0.16, 0.34), c_yellow)
	_st_add_cyl(st_int, Vector3(-10.0, fy + 1.08, 10.62), 0.11, 0.11, 0.10, c_red, 12)
	_st_add_cyl(st_emissive, Vector3(-10.0, fy + 1.14, 10.62), 0.08, 0.08, 0.04, c_red_led, 10)
	_add_collider_box(col_root, Vector3(-10.0, fy + 0.62, 10.90), Vector3(6.12, 1.24, 1.14))

	# 3) Geology Core-Sample Shelf along East wall (X = -5.95, Z[+7.2..+11.4])
	_st_add_box(st_int, Vector3(-5.95, fy + 0.98, 9.30), Vector3(0.56, 1.96, 4.00), c_wood)
	for sh_y: float in [0.45, 0.95, 1.45]:
		for ci in range(5):
			var cz := 7.80 + float(ci) * 0.75
			_st_add_cyl(st_int, Vector3(-6.02, fy + sh_y + 0.12, cz), 0.06, 0.06, 0.24, Color(0.52, 0.48, 0.42), 8)
	_add_collider_box(col_root, Vector3(-5.95, fy + 0.98, 9.30), Vector3(0.62, 1.96, 4.05))

	# 4) Safety PPE Rack & Briefing Counter along West wall (X = -14.02, Z[+7.4..+11.0])
	_st_add_box(st_int, Vector3(-14.02, fy + 0.46, 9.20), Vector3(0.64, 0.92, 3.40), c_steel_dk)
	_st_add_box(st_int, Vector3(-14.02, fy + 0.95, 9.20), Vector3(0.68, 0.06, 3.46), c_steel_lt)
	_st_add_sphere(st_int, Vector3(-14.0, fy + 1.08, 8.20), 0.14, c_yellow, 8, 5)
	_st_add_sphere(st_int, Vector3(-14.0, fy + 1.08, 8.75), 0.14, c_red, 8, 5)
	_st_add_sphere(st_int, Vector3(-14.0, fy + 1.08, 9.30), 0.14, c_white, 8, 5)
	_add_collider_box(col_root, Vector3(-14.02, fy + 0.55, 9.20), Vector3(0.70, 1.10, 3.48))

	# Ceiling fluorescent fixture bars (2 unlit housings paired with 2 proximity-gated shadowless OmniLights)
	_st_add_box(st_int, Vector3(-12.0, CCR_CEIL_Y - 0.05, 9.25), Vector3(0.24, 0.06, 2.8), c_white)
	_st_add_box(st_int, Vector3( -8.0, CCR_CEIL_Y - 0.05, 9.25), Vector3(0.24, 0.06, 2.8), c_white)

	# --- 4D. Max 2 Shadowless Indoor CCR OmniLight3Ds (visible=false by default, strictly gated < 22.0m!) ---
	for li in range(2):
		var lgt := OmniLight3D.new()
		lgt.name = "RigCCRLight_%d" % li
		lgt.position = Vector3(-12.0 if li == 0 else -8.0, CCR_CEIL_Y - 0.30, 9.25)
		lgt.light_color = Color(0.96, 0.98, 1.0)
		lgt.light_energy = 1.25
		lgt.omni_range = 9.0
		lgt.shadow_enabled = false
		lgt.visible = false
		add_child(lgt)
		_ccr_lights.append(lgt)


# ==============================================================================
# 5. LEVEL 4 — NORTH-CANTILEVERED HELIDECK (Y=24.50m, local (0, 24.5, -20)) & STAIRS (18->21.25->24.5m)
# ==============================================================================
func _build_level4_north_helideck_and_stairs(
	col_root: Node3D,
	st_walk: SurfaceTool,
	st_equip: SurfaceTool,
	st_emissive: SurfaceTool
) -> void:
	var hy := HELIDECK_Y
	var hc := HELIDECK_CENTER_LOCAL # (0.0, 24.50, -20.0)
	var c_yellow := Color(0.94, 0.76, 0.12)
	var c_white := Color(0.90, 0.91, 0.92)
	var c_heli_green := Color(0.16, 0.36, 0.26)
	var c_net := Color(0.26, 0.34, 0.44)
	var c_steel := Color(0.32, 0.36, 0.42)
	var c_dark := Color(0.20, 0.23, 0.28)
	var c_orange := Color(0.96, 0.38, 0.06)
	var c_green_led := Color(0.14, 1.0, 0.44)

	# --- 5A. Crisp Yellow 'H' Aiming Circle & Load Limit Ring centered at (0, 24.50, -20.0) ---
	_st_add_cyl(st_equip, Vector3(hc.x, hy + 0.014, hc.z), 8.20, 8.20, 0.02, c_yellow, 28)
	_st_add_cyl(st_equip, Vector3(hc.x, hy + 0.020, hc.z), 7.50, 7.50, 0.02, c_heli_green, 28)
	_st_add_box(st_equip, Vector3(hc.x - 2.25, hy + 0.028, hc.z), Vector3(0.98, 0.02, 6.80), c_yellow)
	_st_add_box(st_equip, Vector3(hc.x + 2.25, hy + 0.028, hc.z), Vector3(0.98, 0.02, 6.80), c_yellow)
	_st_add_box(st_equip, Vector3(hc.x,        hy + 0.028, hc.z), Vector3(5.00, 0.02, 0.98), c_yellow)
	# Crisp white touchdown perimeter ring
	_st_add_box(st_equip, Vector3(hc.x, hy + 0.015, hc.z - 10.65), Vector3(21.4, 0.02, 0.28), c_white)
	_st_add_box(st_equip, Vector3(hc.x, hy + 0.015, hc.z + 10.65), Vector3(21.4, 0.02, 0.28), c_white)
	_st_add_box(st_equip, Vector3(hc.x - 10.65, hy + 0.015, hc.z), Vector3(0.28, 0.02, 21.4), c_white)
	_st_add_box(st_equip, Vector3(hc.x + 10.65, hy + 0.015, hc.z), Vector3(0.28, 0.02, 21.4), c_white)

	# Outward-angled perimeter safety netting ledges (leave SE stair opening X[5.4..8.2] on South edge OPEN!)
	_st_add_box(st_equip, Vector3(hc.x, hy - 0.06, hc.z - 11.70), Vector3(22.6, 0.08, 1.45), c_net, Vector3(0.22, 0.0, 0.0))
	_st_add_box(st_equip, Vector3(hc.x - 11.70, hy - 0.06, hc.z), Vector3(1.45, 0.08, 22.6), c_net, Vector3(0.0, 0.0, -0.22))
	_st_add_box(st_equip, Vector3(hc.x + 11.70, hy - 0.06, hc.z), Vector3(1.45, 0.08, 22.6), c_net, Vector3(0.0, 0.0,  0.22))
	_st_add_box(st_equip, Vector3(-2.85, hy - 0.06, hc.z + 11.70), Vector3(16.4, 0.08, 1.45), c_net, Vector3(-0.22, 0.0, 0.0))
	_st_add_box(st_equip, Vector3( 9.65, hy - 0.06, hc.z + 11.70), Vector3( 2.8, 0.08, 1.45), c_net, Vector3(-0.22, 0.0, 0.0))

	# Low yellow perimeter safety curbs (leave SE stair entry X[5.4..8.2], Z = -9.0 OPEN!)
	_st_add_box(st_equip, Vector3(hc.x, hy + 0.13, hc.z - 10.92), Vector3(22.0, 0.26, 0.18), c_yellow)
	_st_add_box(st_equip, Vector3(hc.x - 10.92, hy + 0.13, hc.z), Vector3(0.18, 0.26, 22.0), c_yellow)
	_st_add_box(st_equip, Vector3(hc.x + 10.92, hy + 0.13, hc.z), Vector3(0.18, 0.26, 22.0), c_yellow)
	_st_add_box(st_equip, Vector3(-2.85, hy + 0.13, hc.z + 10.92), Vector3(16.3, 0.26, 0.18), c_yellow)
	_st_add_box(st_equip, Vector3( 9.65, hy + 0.13, hc.z + 10.92), Vector3( 2.7, 0.26, 0.18), c_yellow)
	_add_collider_box(col_root, Vector3(hc.x, hy + 0.13, hc.z - 10.92), Vector3(22.0, 0.26, 0.18))
	_add_collider_box(col_root, Vector3(hc.x - 10.92, hy + 0.13, hc.z), Vector3(0.18, 0.26, 22.0))
	_add_collider_box(col_root, Vector3(hc.x + 10.92, hy + 0.13, hc.z), Vector3(0.18, 0.26, 22.0))
	_add_collider_box(col_root, Vector3(-2.85, hy + 0.13, hc.z + 10.92), Vector3(16.3, 0.26, 0.18))
	_add_collider_box(col_root, Vector3( 9.65, hy + 0.13, hc.z + 10.92), Vector3( 2.7, 0.26, 0.18))

	# 16 Green Emissive Helideck Perimeter Edge Lights (0 dynamic lights!)
	for ofs: float in [-9.6, -3.2, 3.2, 9.6]:
		_st_add_cyl(st_emissive, Vector3(hc.x + ofs, hy + 0.09, hc.z - 10.55), 0.14, 0.18, 0.16, c_green_led, 8)
		_st_add_cyl(st_emissive, Vector3(hc.x + ofs, hy + 0.09, hc.z + 10.55), 0.14, 0.18, 0.16, c_green_led, 8)
		_st_add_cyl(st_emissive, Vector3(hc.x - 10.55, hy + 0.09, hc.z + ofs), 0.14, 0.18, 0.16, c_green_led, 8)
		_st_add_cyl(st_emissive, Vector3(hc.x + 10.55, hy + 0.09, hc.z + ofs), 0.14, 0.18, 0.16, c_green_led, 8)

	# Windsock Pole on NW corner (-10.6, 24.50, -30.6) cleanly away from South/East approach!
	var ws_base := Vector3(-10.6, hy, -30.6)
	_st_add_cyl(st_equip, ws_base + Vector3(0.0, 1.95, 0.0), 0.055, 0.085, 3.90, c_white, 8)
	# Striped orange-white conical windsock streaming gently downwind (+X/+Z)
	_st_add_cyl(st_equip, ws_base + Vector3(0.45, 3.72, 0.22), 0.19, 0.24, 0.42, c_orange, 10, Vector3(0.24, 0.42, -PI * 0.46))
	_st_add_cyl(st_equip, ws_base + Vector3(0.84, 3.65, 0.40), 0.15, 0.19, 0.40, c_white, 10, Vector3(0.24, 0.42, -PI * 0.46))
	_st_add_cyl(st_equip, ws_base + Vector3(1.20, 3.58, 0.56), 0.10, 0.15, 0.38, c_orange, 10, Vector3(0.24, 0.42, -PI * 0.46))

	# --- 5B. Flush 2-Flight Stairs (Y=18.0 -> 21.25 -> 24.50m) + Catwalk to Helideck SE Edge (6.5, 24.50, -14.0) ---
	var mid34_y := 21.25
	# Flight 1 (Eastbound along Z = -4.8, X = 8.2 -> 14.4, rise 3.25m / run 6.20m = 27.66 deg!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(8.2, MAIN_DECK_Y, -4.8), Vector3(14.4, mid34_y, -4.8), 2.20, c_steel, 0.24)
	_add_railing_span(col_root, st_walk, Vector3(8.2, MAIN_DECK_Y, -5.88), Vector3(14.4, mid34_y, -5.88), 4, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(8.2, MAIN_DECK_Y, -3.72), Vector3(14.4, mid34_y, -3.72), 4, c_white, c_yellow)
	for ti in range(9):
		var tu := float(ti + 1) / 10.0
		_st_add_box(st_walk, Vector3(lerpf(8.3, 14.3, tu), lerpf(MAIN_DECK_Y + 0.02, mid34_y - 0.02, tu), -4.8), Vector3(0.08, 0.035, 2.04), c_yellow)

	# Mid-Landing (Y = 21.25m): X[14.4..17.0], Z[-5.9..-1.3] (West face strictly X = 14.4!)
	_st_add_box(st_walk, Vector3(15.7, mid34_y - 0.16, -3.6), Vector3(2.6, 0.32, 4.6), c_steel)
	_add_collider_box(col_root, Vector3(15.7, mid34_y - 0.16, -3.6), Vector3(2.6, 0.32, 4.6))
	_st_add_cyl(st_walk, Vector3(16.6, (MAIN_DECK_Y + mid34_y) * 0.5, -1.6), 0.16, 0.20, 3.2, c_dark, 8)
	_add_railing_span(col_root, st_walk, Vector3(16.95, mid34_y, -5.88), Vector3(16.95, mid34_y, -1.32), 3, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(14.42, mid34_y, -5.88), Vector3(16.95, mid34_y, -5.88), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(14.42, mid34_y, -1.32), Vector3(16.95, mid34_y, -1.32), 2, c_white, c_yellow)

	# Flight 2 (Westbound along Z = -2.4, X = 14.4 -> 8.2, 27.66 deg -> meets Catwalk East edge X = 8.2 flush!)
	_add_flush_stair_ramp(col_root, st_walk, Vector3(14.4, mid34_y, -2.4), Vector3(8.2, hy, -2.4), 2.20, c_steel, 0.24)
	_add_railing_span(col_root, st_walk, Vector3(14.4, mid34_y, -1.32), Vector3(8.2, hy, -1.32), 4, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(14.4, mid34_y, -3.48), Vector3(8.2, hy, -3.48), 4, c_white, c_yellow)
	for ti in range(9):
		var tu := float(ti + 1) / 10.0
		_st_add_box(st_walk, Vector3(lerpf(14.3, 8.3, tu), lerpf(mid34_y + 0.02, hy - 0.02, tu), -2.4), Vector3(0.08, 0.035, 2.04), c_yellow)

	# Elevated Catwalk Bridge (Y = 24.50m, X[5.4..8.2], Z[-9.0..-1.3]) seamlessly connecting onto Helideck SE opening!
	_st_add_box(st_walk, Vector3(6.8, hy - 0.14, -5.15), Vector3(2.80, 0.28, 7.70), c_steel)
	_add_collider_box(col_root, Vector3(6.8, hy - 0.14, -5.15), Vector3(2.80, 0.28, 7.70))
	_st_add_cyl(st_walk, Vector3(5.8, (MAIN_DECK_Y + hy) * 0.5, -1.6), 0.16, 0.20, 6.4, c_dark, 8)
	_add_railing_span(col_root, st_walk, Vector3(5.45, hy, -9.00), Vector3(5.45, hy, -1.32), 4, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(5.45, hy, -1.32), Vector3(8.18, hy, -1.32), 2, c_white, c_yellow)
	_add_railing_span(col_root, st_walk, Vector3(8.15, hy, -9.00), Vector3(8.15, hy, -3.48), 3, c_white, c_yellow)


# ==============================================================================
# 6. COMMIT CONSOLIDATED TIER 2 & TIER 1 MESHES (STRICT METAL BUDGET!)
# ==============================================================================
func _commit_all_consolidated_meshes(
	st_t2_macro: SurfaceTool,
	st_t2_strobes: SurfaceTool,
	st_t1_walk: SurfaceTool,
	st_t1_equip: SurfaceTool,
	st_t1_ccr_int: SurfaceTool,
	st_t1_glass: SurfaceTool,
	st_t1_emissive: SurfaceTool
) -> void:
	# TIER 2 #1: RigHorizonSilhouetteMesh (1 DC, visibility_range_end = 0.0, cast_shadow = OFF!)
	var t2_macro := MeshInstance3D.new()
	t2_macro.name = "RigHorizonSilhouetteMesh"
	t2_macro.set_meta("no_batch", true)
	t2_macro.mesh = _commit_vc_mesh(st_t2_macro, 0.78, 0.14, 0.22)
	t2_macro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t2_macro.visibility_range_end = 0.0
	t2_macro.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t2_macro)

	# TIER 2 #2: RigBeaconEmissiveMesh (1 DC, visibility_range_end = 0.0, cast_shadow = OFF!)
	var t2_strobe_mesh := st_t2_strobes.commit()
	if t2_strobe_mesh != null and t2_strobe_mesh.get_surface_count() > 0:
		t2_strobe_mesh.surface_set_material(0, _strobe_mat)
	var t2_strobe := MeshInstance3D.new()
	t2_strobe.name = "RigBeaconEmissiveMesh"
	t2_strobe.set_meta("no_batch", true)
	t2_strobe.mesh = t2_strobe_mesh
	t2_strobe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t2_strobe.visibility_range_end = 0.0
	t2_strobe.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t2_strobe)

	# TIER 1 #1: Walkways, Stairs, Boat Landing & Safety Railings (1 DC, culled > 1800m!)
	var t1_walk := MeshInstance3D.new()
	t1_walk.name = "Rig_Tier1_WalkwaysAndStairs"
	t1_walk.set_meta("no_batch", true)
	t1_walk.mesh = _commit_vc_mesh(st_t1_walk, 0.80, 0.10, 0.22)
	t1_walk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_walk.visibility_range_end = TIER1_VIS_END
	t1_walk.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t1_walk)

	# TIER 1 #2: Wellheads, BOPs, Separators, Piping, Lifeboats, CCR Shell & Helideck Markings (1 DC, culled > 1800m!)
	var t1_equip := MeshInstance3D.new()
	t1_equip.name = "Rig_Tier1_EquipmentAndPiping"
	t1_equip.set_meta("no_batch", true)
	t1_equip.mesh = _commit_vc_mesh(st_t1_equip, 0.76, 0.14, 0.24)
	t1_equip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_equip.visibility_range_end = TIER1_VIS_END
	t1_equip.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t1_equip)

	# TIER 1 #3: CCR Interior Furnishings (1 DC, strictly culled > 75.0m!)
	var t1_int := MeshInstance3D.new()
	t1_int.name = "Rig_Tier1_CCRInteriorFurnishings"
	t1_int.set_meta("no_batch", true)
	t1_int.mesh = _commit_vc_mesh(st_t1_ccr_int, 0.76, 0.08, 0.22)
	t1_int.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_int.visibility_range_end = 75.0
	t1_int.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t1_int)

	# TIER 1 #4: Translucent Tinted Windows & Lifeboat Windscreens (1 DC, culled > 1800m!)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.vertex_color_use_as_albedo = true
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass_mat.roughness = 0.22
	glass_mat.metallic = 0.14
	glass_mat.metallic_specular = 0.36
	var glass_mesh := st_t1_glass.commit()
	if glass_mesh != null and glass_mesh.get_surface_count() > 0:
		glass_mesh.surface_set_material(0, glass_mat)
	var t1_glass := MeshInstance3D.new()
	t1_glass.name = "Rig_Tier1_TranslucentGlass"
	t1_glass.set_meta("no_batch", true)
	t1_glass.mesh = glass_mesh
	t1_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_glass.visibility_range_end = TIER1_VIS_END
	t1_glass.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t1_glass)

	# TIER 1 #5: Helideck Edge Lights & CCR SCADA Screen LEDs (1 DC, culled > 1800m!)
	var em_mesh := st_t1_emissive.commit()
	if em_mesh != null and em_mesh.get_surface_count() > 0:
		em_mesh.surface_set_material(0, _emissive_tier1_mat)
	var t1_em := MeshInstance3D.new()
	t1_em.name = "Rig_Tier1_EmissiveAccents"
	t1_em.set_meta("no_batch", true)
	t1_em.mesh = em_mesh
	t1_em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_em.visibility_range_end = TIER1_VIS_END
	t1_em.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(t1_em)


# ==============================================================================
# 7. LIVE GAS FLARE FLAME (TIER 2) & GATED HEAT/SMOKE PARTICLES (< 1800m ONLY!)
# ==============================================================================
func _build_gas_flare_and_particles() -> void:
	# Tier 2 #3: Sculpted layered orange-gold Gas Flare Flame at (38.0, 31.50, 26.0) (1 DC, vis_end = 0.0!)
	var st_fl := SurfaceTool.new()
	st_fl.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_cyl(st_fl, Vector3(0.0, 1.45, 0.0), 0.14, 0.85, 2.90, Color(1.0, 0.44, 0.06), 10)
	_st_add_cyl(st_fl, Vector3(0.0, 2.95, 0.0), 0.02, 0.45, 1.80, Color(1.0, 0.68, 0.14), 8)
	_st_add_cyl(st_fl, Vector3(0.0, 0.92, 0.0), 0.08, 0.48, 1.85, Color(1.0, 0.94, 0.56), 8)
	var fl_mesh := st_fl.commit()
	if fl_mesh != null and fl_mesh.get_surface_count() > 0:
		fl_mesh.surface_set_material(0, _flare_mat)

	_flare_mesh = MeshInstance3D.new()
	_flare_mesh.name = "RigGasFlareFlameMesh"
	_flare_mesh.set_meta("no_batch", true)
	_flare_mesh.position = FLARE_TIP_LOCAL
	_flare_mesh.mesh = fl_mesh
	_flare_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flare_mesh.visibility_range_end = 0.0
	_flare_mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(_flare_mesh)

	# Optional Flare Heat/Smoke GPUParticles3D strictly gated < 1800.0m (0 DC on Truong Sa Island!)
	_flare_part_mat = ParticleProcessMaterial.new()
	_flare_part_mat.direction = Vector3(0.45, 1.0, 0.25).normalized()
	_flare_part_mat.spread = 22.0
	_flare_part_mat.initial_velocity_min = 3.2
	_flare_part_mat.initial_velocity_max = 6.5
	_flare_part_mat.gravity = Vector3(0.6, 1.4, 0.3)
	_flare_part_mat.scale_min = 1.6
	_flare_part_mat.scale_max = 3.8
	_flare_part_mat.color = Color(0.28, 0.22, 0.18, 0.36)

	_flare_part_draw_mat = StandardMaterial3D.new()
	_flare_part_draw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare_part_draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare_part_draw_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_flare_part_draw_mat.vertex_color_use_as_albedo = true
	_flare_part_draw_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	_flare_part_draw_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_flare_part_quad = QuadMesh.new()
	_flare_part_quad.size = Vector2(2.4, 2.4)
	_flare_part_quad.material = _flare_part_draw_mat

	_flare_particles = GPUParticles3D.new()
	_flare_particles.name = "RigFlareSmokeParticles"
	_flare_particles.set_meta("no_batch", true)
	_flare_particles.position = FLARE_TIP_LOCAL + Vector3(0.2, 2.2, 0.1)
	_flare_particles.amount = 18
	_flare_particles.lifetime = 2.6
	_flare_particles.process_material = _flare_part_mat
	_flare_particles.draw_pass_1 = _flare_part_quad
	_flare_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flare_particles.visibility_range_end = TIER1_VIS_END
	_flare_particles.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_flare_particles.visibility_aabb = AABB(Vector3(-12.0, -4.0, -12.0), Vector3(24.0, 34.0, 24.0))
	_flare_particles.emitting = false
	_flare_particles.visible = false
	add_child(_flare_particles)


func _update_gas_flare(cam_dist_sq: float, cur_wind: float, wd: Vector2) -> void:
	var lit := true
	var inten := 1.0
	var blowout := false
	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		lit = bool(_oil_mgr.get("flare_lit")) and not bool(_oil_mgr.get("esd_active")) and not bool(_oil_mgr.get("rig_evacuated"))
		inten = float(_oil_mgr.get("flare_intensity"))
		blowout = bool(_oil_mgr.get("blowout_alert_active"))

	var active := lit and inten > 0.05
	var lean := clampf(0.14 + cur_wind * 0.28, 0.10, 0.65)
	var up_dir := Vector3(wd.x * lean, 1.0, wd.y * lean).normalized()
	if _flare_mesh != null:
		_flare_mesh.visible = active
		if active:
			var flick := 0.88 + 0.16 * sin(_anim_t * 13.7) + 0.08 * cos(_anim_t * 23.1)
			var h_sc := clampf(inten, 0.35, 2.8) * flick
			var w_sc := clampf(0.75 + inten * 0.32, 0.65, 1.85) * (0.94 + 0.06 * sin(_anim_t * 17.3))
			# Lean flare flame along 3D downwind vector Vector3(wd.x * lean, 1.0, wd.y * lean) with zero shear
			var ref_ax := Vector3(1.0, 0.0, 0.0) if absf(up_dir.x) < 0.9 else Vector3(0.0, 0.0, 1.0)
			var b_z := ref_ax.cross(up_dir).normalized()
			var b_x := up_dir.cross(b_z).normalized()
			_flare_mesh.basis = Basis(b_x, up_dir, b_z).rotated(up_dir, sin(_anim_t * 3.2) * 0.12).scaled_local(Vector3(w_sc, h_sc, w_sc))
			if _flare_mat != null:
				_flare_mat.emission = Color(1.0, 0.28, 0.05) if blowout else Color(1.0, 0.54, 0.10)
				_flare_mat.emission_energy_multiplier = (3.4 + inten * 2.2) * flick

	if _flare_particles != null:
		var want_part := active and (cam_dist_sq < TIER1_VIS_END_SQ)
		if _flare_particles.emitting != want_part:
			_flare_particles.emitting = want_part
		if _flare_particles.visible != want_part:
			_flare_particles.visible = want_part
		if want_part and (absf(cur_wind - _last_flare_wind) > 0.004 or wd.distance_squared_to(_last_flare_wind_dir) > 0.0001):
			_last_flare_wind = cur_wind
			_last_flare_wind_dir = wd
			if _flare_part_mat != null:
				_flare_part_mat.direction = up_dir
				var drift := 0.45 + cur_wind * 1.45
				_flare_part_mat.gravity = Vector3(wd.x * drift, 1.4, wd.y * drift)
			_flare_particles.position = FLARE_TIP_LOCAL + up_dir * 2.2


# ==============================================================================
# 8. TIER 1 ANIMATED PIVOTS (2 PEDESTAL CRANES, ROTARY TABLE & VIETNAM FLAG)
# ==============================================================================
func _build_animated_pivots() -> void:
	var c_yellow := Color(0.94, 0.74, 0.12)
	var c_dark := Color(0.18, 0.22, 0.28)
	var c_steel := Color(0.68, 0.72, 0.76)
	var c_orange := Color(0.94, 0.38, 0.08)

	# 1) Shared Cached Pedestal Crane Cab + Lattice Boom Mesh (2 pivots sharing 1 ArrayMesh, culled > 1800m!)
	if _cached_crane_boom_mesh == null:
		var st_cr := SurfaceTool.new()
		st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Machinery house & operator cab
		_st_add_box(st_cr, Vector3(0.0, 1.15, 0.0), Vector3(2.40, 1.90, 3.20), c_yellow)
		_st_add_box(st_cr, Vector3(0.95, 1.25, -1.05), Vector3(1.10, 1.55, 1.45), c_dark)
		_st_add_box(st_cr, Vector3(0.0, 2.80, 0.85), Vector3(1.60, 1.60, 0.42), c_yellow)
		# 18m Angled lattice boom extending forward (-Z) & upward
		var b_l0 := Vector3(-0.65, 1.50, -1.2)
		var b_r0 := Vector3( 0.65, 1.50, -1.2)
		var b_tip := Vector3(0.0, 12.8, -15.5)
		_st_add_strut(st_cr, b_l0, b_tip + Vector3(-0.35, 0.0, 0.0), 0.15, c_yellow, 6)
		_st_add_strut(st_cr, b_r0, b_tip + Vector3( 0.35, 0.0, 0.0), 0.15, c_yellow, 6)
		_st_add_strut(st_cr, Vector3(0.0, 2.35, -1.0), b_tip + Vector3(0.0, 0.65, 0.0), 0.13, c_yellow, 6)
		for bi in range(1, 5):
			var u := float(bi) / 5.0
			var pl := b_l0.lerp(b_tip + Vector3(-0.35, 0.0, 0.0), u)
			var pr := b_r0.lerp(b_tip + Vector3( 0.35, 0.0, 0.0), u)
			var pt := Vector3(0.0, 2.35, -1.0).lerp(b_tip + Vector3(0.0, 0.65, 0.0), u)
			_st_add_strut(st_cr, pl, pr, 0.07, c_yellow, 5)
			_st_add_strut(st_cr, pl, pt, 0.07, c_yellow, 5)
			_st_add_strut(st_cr, pr, pt, 0.07, c_yellow, 5)
		# Luffing cable + vertical hoist wire & orange headache ball hook
		_st_add_strut(st_cr, Vector3(0.0, 3.55, 0.85), b_tip + Vector3(0.0, 0.65, 0.0), 0.045, c_dark, 5)
		_st_add_strut(st_cr, b_tip, b_tip + Vector3(0.0, -7.2, 0.0), 0.035, c_steel, 5)
		_st_add_box(st_cr, b_tip + Vector3(0.0, -7.45, 0.0), Vector3(0.45, 0.55, 0.40), c_orange)
		_cached_crane_boom_mesh = _commit_vc_mesh(st_cr, 0.72, 0.16, 0.24)

	_crane_nw_pivot = Node3D.new()
	_crane_nw_pivot.name = "RigCranePivot_NW"
	_crane_nw_pivot.set_meta("no_batch", true)
	_crane_nw_pivot.position = Vector3(-16.0, MAIN_DECK_Y + 3.20, -2.5)
	_crane_nw_pivot.rotation.y = 1.45
	add_child(_crane_nw_pivot)
	var nw_mi := MeshInstance3D.new()
	nw_mi.mesh = _cached_crane_boom_mesh
	nw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nw_mi.visibility_range_end = TIER1_VIS_END
	nw_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_crane_nw_pivot.add_child(nw_mi)

	_crane_se_pivot = Node3D.new()
	_crane_se_pivot.name = "RigCranePivot_SE"
	_crane_se_pivot.set_meta("no_batch", true)
	_crane_se_pivot.position = Vector3(16.0, MAIN_DECK_Y + 3.20, 1.8)
	_crane_se_pivot.rotation.y = -1.35
	add_child(_crane_se_pivot)
	var se_mi := MeshInstance3D.new()
	se_mi.mesh = _cached_crane_boom_mesh
	se_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	se_mi.visibility_range_end = TIER1_VIS_END
	se_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_crane_se_pivot.add_child(se_mi)

	# 2) Rotating Rotary Table & Drill String inside Derrick base (0.0, 18.0, 1.0) (1 DC, culled > 360m!)
	_rotary_table_pivot = Node3D.new()
	_rotary_table_pivot.name = "RigRotaryTablePivot"
	_rotary_table_pivot.set_meta("no_batch", true)
	_rotary_table_pivot.position = Vector3(0.0, MAIN_DECK_Y + 0.35, 1.0)
	add_child(_rotary_table_pivot)

	var st_rot := SurfaceTool.new()
	st_rot.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_cyl(st_rot, Vector3(0.0, 0.12, 0.0), 0.72, 0.78, 0.24, c_orange, 12)
	_st_add_box(st_rot, Vector3(0.0, 0.28, 0.0), Vector3(0.62, 0.18, 0.62), c_yellow)
	# Vertical rotating Kelly & steel drill pipe string climbing up into traveling block
	_st_add_cyl(st_rot, Vector3(0.0, 8.5, 0.0), 0.14, 0.15, 17.0, c_steel, 8)
	_st_add_box(st_rot, Vector3(0.0, 12.5, 0.0), Vector3(0.92, 1.65, 0.92), c_yellow)
	var rot_mi := MeshInstance3D.new()
	rot_mi.name = "RotaryDrillStringMesh"
	rot_mi.mesh = _commit_vc_mesh(st_rot, 0.48, 0.42, 0.36)
	rot_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rot_mi.visibility_range_end = 360.0
	rot_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_rotary_table_pivot.add_child(rot_mi)

	# 3) Soaring Vietnam National Flag atop Accommodation Block NE corner (14.5, 24.2, -14.5) (1 DC, culled > 600m!)
	var pole_mi := MeshInstance3D.new()
	pole_mi.name = "RigFlagpole"
	pole_mi.set_meta("no_batch", true)
	var st_fp := SurfaceTool.new()
	st_fp.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_cyl(st_fp, Vector3(14.5, 29.2, -14.5), 0.07, 0.13, 10.0, Color(0.90, 0.91, 0.92), 8)
	pole_mi.mesh = _commit_vc_mesh(st_fp, 0.65, 0.24, 0.28)
	pole_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole_mi.visibility_range_end = 600.0
	pole_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(pole_mi)

	_flag_cloth_pivot = Node3D.new()
	_flag_cloth_pivot.name = "RigFlagCloth"
	_flag_cloth_pivot.set_meta("no_batch", true)
	_flag_cloth_pivot.position = Vector3(14.5, 32.8, -14.5)
	add_child(_flag_cloth_pivot)
	var fl_mi := WorldBuilderUtils.add_vietnam_flag(_flag_cloth_pivot, Vector3(1.85, 0.0, 0.0), 3.6, 2.4, false)
	fl_mi.visibility_range_end = 600.0
	fl_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


# ==============================================================================
# 8B. LIVE 6-WELL CCR STATUS LEDS (1 DC MULTIMESH) & BOP BLOWOUT INDICATOR
# ==============================================================================
func _build_ccr_well_status_leds() -> void:
	_ccr_well_leds_mat = StandardMaterial3D.new()
	_ccr_well_leds_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ccr_well_leds_mat.vertex_color_use_as_albedo = true
	_ccr_well_leds_mat.albedo_color = Color.WHITE

	var bm := BoxMesh.new()
	bm.size = Vector3(0.86, 0.36, 0.04)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	mm.instance_count = 6

	var c_init := Color(0.16, 0.98, 0.46)
	for wi in range(6):
		var sx := -12.75 + float(wi) * 1.10
		mm.set_instance_transform(wi, Transform3D(Basis.IDENTITY, Vector3(sx, CCR_FLOOR_Y + 1.18, 13.04)))
		mm.set_instance_color(wi, c_init)

	_ccr_well_leds_mm = MultiMeshInstance3D.new()
	_ccr_well_leds_mm.name = "RigCCRWellStatusLEDs"
	_ccr_well_leds_mm.set_meta("no_batch", true)
	_ccr_well_leds_mm.multimesh = mm
	_ccr_well_leds_mm.material_override = _ccr_well_leds_mat
	_ccr_well_leds_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ccr_well_leds_mm.visibility_range_end = 75.0
	_ccr_well_leds_mm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(_ccr_well_leds_mm)


func _update_ccr_well_status_leds(force: bool) -> void:
	if _ccr_well_leds_mm == null or _ccr_well_leds_mm.multimesh == null:
		return
	var mm := _ccr_well_leds_mm.multimesh
	var esd_now := false
	var blowout_now := false
	var blowout_idx := -1
	var wells_arr: Array = []
	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		esd_now = bool(_oil_mgr.get("esd_active")) or bool(_oil_mgr.get("rig_evacuated"))
		blowout_now = bool(_oil_mgr.get("blowout_alert_active"))
		blowout_idx = int(_oil_mgr.get("blowout_well_idx"))
		var wv: Variant = _oil_mgr.get("wells")
		if wv is Array:
			wells_arr = wv as Array
	elif not force:
		return

	var c_green := Color(0.16, 0.98, 0.46)
	var c_amber := Color(1.0, 0.72, 0.12)
	var c_red := Color(1.0, 0.16, 0.12)
	var c_red_pulse := Color(1.0, 0.36, 0.20) if (fposmod(_anim_t, 0.50) < 0.25) else Color(0.75, 0.08, 0.06)

	for wi in range(6):
		var col := c_green
		if esd_now:
			col = c_red
		elif blowout_now and wi == blowout_idx:
			col = c_red_pulse
		elif wi < wells_arr.size() and wells_arr[wi] is Dictionary:
			var wd := wells_arr[wi] as Dictionary
			var st := str(wd.get("status", "ONLINE"))
			if st == "SHUT_IN":
				col = c_red
			elif st == "OVERPRESSURE":
				col = c_amber
			else:
				col = c_green
		mm.set_instance_color(wi, col)


func _build_bop_blowout_indicator() -> void:
	_bop_blowout_root = Node3D.new()
	_bop_blowout_root.name = "RigBOPBlowoutAlertRoot"
	_bop_blowout_root.set_meta("no_batch", true)
	_bop_blowout_root.position = Vector3(0.0, PROD_DECK_Y, 6.55)
	_bop_blowout_root.visible = false
	add_child(_bop_blowout_root)

	# 1) Unshaded Red Warning Beacon Dome atop BOP Manifold (1 DC, visible only during blowout!)
	_bop_beacon_mat = StandardMaterial3D.new()
	_bop_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bop_beacon_mat.albedo_color = Color(1.0, 0.16, 0.10)
	_bop_beacon_mat.emission_enabled = true
	_bop_beacon_mat.emission = Color(1.0, 0.12, 0.08)
	_bop_beacon_mat.emission_energy_multiplier = 4.5

	var st_b := SurfaceTool.new()
	st_b.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_sphere(st_b, Vector3(0.0, 1.96, 0.0), 0.28, Color.WHITE, 10, 6)
	_st_add_cyl(st_b, Vector3(0.0, 1.96, 0.0), 0.62, 0.62, 0.08, Color.WHITE, 12)
	var b_mesh := st_b.commit()
	if b_mesh != null and b_mesh.get_surface_count() > 0:
		b_mesh.surface_set_material(0, _bop_beacon_mat)

	_bop_beacon_mi = MeshInstance3D.new()
	_bop_beacon_mi.name = "RigBOPWarningBeacon"
	_bop_beacon_mi.set_meta("no_batch", true)
	_bop_beacon_mi.mesh = b_mesh
	_bop_beacon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bop_beacon_mi.visibility_range_end = TIER1_VIS_END
	_bop_beacon_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_bop_blowout_root.add_child(_bop_beacon_mi)

	# 2) Lightweight Translucent Gas/Steam Blowout Plume rising from BOP stack (1 DC, visible only during blowout!)
	_bop_steam_mat = StandardMaterial3D.new()
	_bop_steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bop_steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bop_steam_mat.vertex_color_use_as_albedo = true
	_bop_steam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bop_steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var st_s := SurfaceTool.new()
	st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_cyl(st_s, Vector3(0.0, 1.10, 0.0), 0.85, 0.22, 2.20, Color(0.95, 0.90, 0.78, 0.42), 10)
	_st_add_cyl(st_s, Vector3(0.0, 2.15, 0.0), 1.45, 0.68, 1.65, Color(0.98, 0.76, 0.44, 0.30), 10)
	_st_add_cyl(st_s, Vector3(0.0, 0.75, 0.0), 0.42, 0.14, 1.50, Color(1.0, 0.56, 0.20, 0.52), 8)
	var s_mesh := st_s.commit()
	if s_mesh != null and s_mesh.get_surface_count() > 0:
		s_mesh.surface_set_material(0, _bop_steam_mat)

	_bop_steam_mi = MeshInstance3D.new()
	_bop_steam_mi.name = "RigBOPGasBlowoutPlume"
	_bop_steam_mi.set_meta("no_batch", true)
	_bop_steam_mi.position = Vector3(0.0, 1.72, 0.0)
	_bop_steam_mi.mesh = s_mesh
	_bop_steam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bop_steam_mi.visibility_range_end = TIER1_VIS_END
	_bop_steam_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_bop_blowout_root.add_child(_bop_steam_mi)


func _update_bop_blowout_indicator(dt: float) -> void:
	if _bop_blowout_root == null:
		return
	var active := (_oil_mgr != null and is_instance_valid(_oil_mgr) and bool(_oil_mgr.get("blowout_alert_active")))
	if _bop_blowout_root.visible != active:
		_bop_blowout_root.visible = active
	if not active:
		return
	if _bop_beacon_mat != null:
		var flash := 1.0 if fposmod(_anim_t, 0.48) < 0.24 else 0.0
		_bop_beacon_mat.emission_energy_multiplier = 1.2 + flash * 5.6
	if _bop_steam_mi != null:
		var pulse_y := 0.90 + 0.24 * sin(_anim_t * 14.5) + 0.10 * cos(_anim_t * 23.0)
		var pulse_xz := 0.88 + 0.18 * cos(_anim_t * 11.2)
		_bop_steam_mi.scale = Vector3(pulse_xz, pulse_y, pulse_xz)
		_bop_steam_mi.rotation.y = wrapf(_bop_steam_mi.rotation.y + dt * 3.8, -PI, PI)


func _sync_crew_evacuation() -> void:
	var evacuated := (_oil_mgr != null and is_instance_valid(_oil_mgr) and bool(_oil_mgr.get("rig_evacuated")))
	var want_vis := not evacuated
	for i in range(_rig_crew.size()):
		var cn := _rig_crew[i]
		if cn != null and is_instance_valid(cn) and cn.visible != want_vis:
			cn.visible = want_vis


# ==============================================================================
# 9. CRISP VIETNAMESE FACADE SIGNBOARD (visibility_range_end = 280m, cast_shadow = OFF)
# ==============================================================================
func _build_facade_signboard() -> void:
	_sign_tex = _build_signboard_texture()
	_sign_mat = StandardMaterial3D.new()
	_sign_mat.albedo_color = Color.WHITE
	_sign_mat.albedo_texture = _sign_tex
	_sign_mat.roughness = 0.68
	_sign_mat.metallic = 0.06
	_sign_mat.metallic_specular = 0.22
	_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var qm := QuadMesh.new()
	qm.size = Vector2(8.60, 1.85)
	qm.material = _sign_mat

	_sign_mi = MeshInstance3D.new()
	_sign_mi.name = "RigFacadeSignboard"
	_sign_mi.set_meta("no_batch", true)
	_sign_mi.mesh = qm
	# Mounted prominently on Accommodation Block South facade facing Drill Floor (+Z)
	_sign_mi.position = Vector3(0.0, 22.85, -5.84)
	_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sign_mi.visibility_range_end = 280.0
	_sign_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(_sign_mi)


static func _build_signboard_texture() -> ImageTexture:
	var img := Image.create(SIGN_SRC_W, SIGN_SRC_H, false, Image.FORMAT_RGBA8)
	var c_navy := Color(0.06, 0.16, 0.30, 1.0)
	var c_deep := Color(0.04, 0.10, 0.20, 1.0)
	var c_orange := Color(0.94, 0.42, 0.08, 1.0)
	var c_gold := Color(0.98, 0.84, 0.20, 1.0)
	var c_white := Color(0.97, 0.98, 0.99, 1.0)

	img.fill(c_navy)
	img.fill_rect(Rect2i(0, 0, SIGN_SRC_W, 8), c_gold)
	img.fill_rect(Rect2i(0, SIGN_SRC_H - 8, SIGN_SRC_W, 8), c_gold)
	img.fill_rect(Rect2i(0, 0, 8, SIGN_SRC_H), c_gold)
	img.fill_rect(Rect2i(SIGN_SRC_W - 8, 0, 8, SIGN_SRC_H), c_gold)
	img.fill_rect(Rect2i(8, 8, SIGN_SRC_W - 16, 14), c_orange)
	img.fill_rect(Rect2i(8, SIGN_SRC_H - 22, SIGN_SRC_W - 16, 14), c_orange)
	img.fill_rect(Rect2i(16, 26, SIGN_SRC_W - 32, SIGN_SRC_H - 52), c_deep)
	img.fill_rect(Rect2i(42, 146, SIGN_SRC_W - 84, 3), c_orange)

	# Reuse OilGasHQExterior's crisp Vietnamese full-diacritic stroke renderer!
	OilGasHQExterior._px_draw_text_fit(
		img,
		"GIÀN KHOAN KHAI THÁC ĐẠI HÙNG-TS",
		512.0, 56.0, 920.0, 22.0, 56.0, 4.6, 5.2, c_gold
	)
	OilGasHQExterior._px_draw_text_fit(
		img,
		"· AN TOÀN LÀ TRÊN HẾT · ZERO LTI ·",
		512.0, 174.0, 860.0, 17.0, 36.0, 4.2, 3.8, c_white
	)

	img.resize(SIGN_OUT_W, SIGN_OUT_H, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# 10. 7 LIVING OFFSHORE RIG CREW (GROUP "oil_rig_crew", WAVE 1 UNIFORMS/HATS/PROPS)
# ==============================================================================
func _build_living_crew() -> void:
	var pal_oim := {
		"face_style": "male_tanned",
		"skin_tone": "tanned",
		"uniform_style": "oil_ops_navy",
		"gear": "none",
		"hat": "hard_hat_white",
		"shoes": Color(0.10, 0.10, 0.11),
		"hair": Color(0.08, 0.08, 0.08),
	}
	var pal_drill_eng := {
		"face_style": "male_deep",
		"skin_tone": "deep",
		"uniform_style": "oil_engineer_orange",
		"gear": "none",
		"hat": "hard_hat_yellow",
		"shoes": Color(0.11, 0.10, 0.10),
		"hair": Color(0.08, 0.07, 0.07),
	}
	var pal_scada_1 := {
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "oil_ops_navy",
		"gear": "none",
		"hat": "hard_hat_white",
		"shoes": Color(0.10, 0.11, 0.12),
		"hair": Color(0.09, 0.08, 0.08),
	}
	var pal_scada_2 := {
		"face_style": "male_fair",
		"skin_tone": "fair",
		"uniform_style": "oil_ops_navy",
		"gear": "none",
		"hat": "comms_headset",
		"shoes": Color(0.10, 0.11, 0.12),
		"hair": Color(0.09, 0.08, 0.08),
	}
	var pal_hse := {
		"face_style": "male_tanned",
		"skin_tone": "tanned",
		"uniform_style": "oil_engineer_orange",
		"gear": "safety_vest",
		"hat": "hard_hat_red",
		"shoes": Color(0.10, 0.10, 0.11),
		"hair": Color(0.08, 0.08, 0.08),
	}
	var pal_crane_hlo := {
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "oil_engineer_orange",
		"gear": "safety_vest",
		"hat": "hard_hat_yellow",
		"shoes": Color(0.10, 0.10, 0.11),
		"hair": Color(0.08, 0.08, 0.08),
	}

	var specs: Array[Dictionary] = [
		{
			"id": "le_van_thang",
			"name": "KS. Lê Văn Thắng",
			"role": "Giàn trưởng (OIM)",
			"local_pos": Vector3(-7.4, MAIN_DECK_Y + 0.02, 3.2),
			"yaw": -0.65,
			"activity": "idle",
			"prop": "rugged_tablet",
			"auto_salute_radius": 7.5,
			"exposed_deck": true,
			"palette": pal_oim,
			"lines": PackedStringArray([
				"Báo cáo Thủ Trưởng! Tập thể Giàn ĐẠI HÙNG-TS duy trì khai thác ổn định, đảm bảo tuyệt đối An toàn - Zero LTI!",
			]),
		},
		{
			"id": "nguyen_huu_phuoc",
			"name": "KS. Nguyễn Hữu Phước",
			"role": "Kỹ sư Khoan",
			"local_pos": Vector3(2.8, MAIN_DECK_Y + 0.02, 1.0),
			"yaw": PI * 0.5,
			"activity": "repair_weld",
			"prop": "wrench",
			"exposed_deck": true,
			"palette": pal_drill_eng,
			"lines": PackedStringArray([
				"Chào Thủ Trưởng! Bàn xoay Rotary Table và cần khoan dưới tháp 48m đang vận hành êm ái, thông số mô-men xoắn đạt chuẩn!",
				"Tầng vỉa Miocene Hạ cho lưu lượng dầu rất đẹp, anh em kỹ sư khoan luôn canh trực 24/24 để bảo vệ thiết bị!",
			]),
		},
		{
			"id": "tran_duc_huy",
			"name": "KS. Trần Đức Huy",
			"role": "Kỹ sư SCADA 1",
			"local_pos": Vector3(-11.4, CCR_FLOOR_Y, 9.75),
			"yaw": PI,
			"activity": "type_console",
			"prop": "none",
			"seat_height": 0.46,
			"exposed_deck": false,
			"palette": pal_scada_1,
			"lines": PackedStringArray([
				"Báo cáo Thủ Trưởng! Tín hiệu cảm biến áp suất và nhiệt độ từ cả 6 giếng đang truyền trực tuyến về Sở Dầu Khí trên đảo!",
				"Thủ Trưởng có thể nhấn [E] tại bàn điều khiển SCADA ngay cạnh để điều chỉnh van choke hoặc kiểm tra nút ESD khẩn cấp!",
			]),
		},
		{
			"id": "vu_minh_tuan",
			"name": "KS. Vũ Minh Tuấn",
			"role": "Kỹ sư SCADA 2",
			"local_pos": Vector3(-8.6, CCR_FLOOR_Y, 9.75),
			"yaw": PI,
			"activity": "type_radar",
			"prop": "none",
			"seat_height": 0.46,
			"exposed_deck": false,
			"palette": pal_scada_2,
			"lines": PackedStringArray([
				"Chào Thủ Trưởng! Tuyến ống nổi từ giàn qua phao SPM sang tàu kho nổi FSO Trường Sa-01 đang duy trì áp suất bơm chuẩn xác!",
				"Kênh liên lạc VHF hàng hải với tàu dịch vụ PSV Trường Sa-09 và tàu Hải Quân tuần tra luôn thông suốt 100%!",
			]),
		},
		{
			"id": "dang_thanh_son",
			"name": "KS. Đặng Thanh Sơn",
			"role": "Kỹ sư An toàn HSE",
			"local_pos": Vector3(-3.8, PROD_DECK_Y + 0.02, 3.2),
			"yaw": PI,
			"activity": "idle",
			"prop": "walkie_talkie",
			"exposed_deck": true,
			"patrol_points": PackedVector3Array([
				Vector3(-6.5, PROD_DECK_Y + 0.02, 3.2),
				Vector3( 0.0, PROD_DECK_Y + 0.02, 3.2),
				Vector3( 6.5, PROD_DECK_Y + 0.02, 3.2),
			]),
			"palette": pal_hse,
			"lines": PackedStringArray([
				"An toàn là trên hết - Zero LTI! Tôi đang tuần kiểm cụm 6 đầu giếng Christmas Tree và bình tách 3 pha tầng sản xuất!",
				"Nếu có cảnh báo quá áp phun trào, Thủ Trưởng có thể thao tác đóng Van BOP thủ công ngay tại cụm trung tâm tầng này!",
			]),
		},
		{
			"id": "pham_ngoc_cuong",
			"name": "Đ/c Phạm Ngọc Cường",
			"role": "Thợ máy Cầu trục",
			"local_pos": Vector3(-13.6, MAIN_DECK_Y + 0.02, -2.5),
			"yaw": PI * 0.5,
			"activity": "repair_weld",
			"prop": "wrench",
			"exposed_deck": true,
			"palette": pal_crane_hlo,
			"lines": PackedStringArray([
				"Chào Thủ Trưởng! Cầu trục Tây Bắc tầng sàn khoan đã kiểm tra cáp tời và thủy lực, sẵn sàng bốc dỡ vật tư khi tàu PSV Trường Sa-09 cập mạn!",
				"Hai xuồng cứu sinh rơi tự do phía Nam cũng được bảo dưỡng hàng tuần, đảm bảo hạ thủy tức thì khi có tình huống khẩn!",
			]),
		},
		{
			"id": "phan_quoc_dat",
			"name": "Đ/c Phan Quốc Đạt",
			"role": "Điều phối Sân bay (HLO)",
			"local_pos": Vector3(8.8, HELIDECK_Y + 0.02, -13.2),
			"yaw": 0.72,
			"activity": "idle",
			"prop": "marshalling_wands",
			"exposed_deck": true,
			"is_hlo": true,
			"palette": pal_crane_hlo,
			"lines": PackedStringArray([
				"Báo cáo Thủ Trưởng! Sân đáp trực thăng phía Bắc thông thoáng hoàn toàn, cách tháp khoan 48m tới 16 mét an toàn tuyệt đối!",
				"Mỗi khi trực thăng EC-225 tiếp cận, tôi dùng gậy dẫn hướng phát sáng đón tổ bay hạ cánh an toàn ngay cả lúc biển động!",
			]),
		},
	]

	var crew_root := Node3D.new()
	crew_root.name = "OilRigLivingCrewRoot"
	crew_root.set_meta("no_batch", true)
	add_child(crew_root)

	for cfg: Dictionary in specs:
		var member := OilRigLivingCrew.new()
		crew_root.add_child(member)
		member.setup(cfg)
		_rig_crew.append(member)


# ==============================================================================
# 11. 3 [E] STATIONS + 1 SIT & CHILL BENCH + HARDWARE OCCLUDERS
# ==============================================================================
func _build_stations_and_seat() -> void:
	# Station 1: Sea-level Boat-Landing Climb-Up at local (-16.5, 1.5, 11.0), R = 6.5m
	var st_climb := OilRigInteractStation.new()
	st_climb.name = "OilRigStation_SeaClimb"
	st_climb.station_id = "oil_rig_sea_climb"
	st_climb.prompt_text = "[E] Leo Lên Giàn Khoan ĐẠI HÙNG-TS"
	st_climb.interact_radius = 6.5
	st_climb.owner_rig = self
	st_climb.position = Vector3(-16.5, 1.5, 11.0)
	add_child(st_climb)
	_stations.append(st_climb)

	# Station 2: CCR SCADA Control Terminal at local (-10.0, 18.8, 9.5), R = 3.6m
	var st_scada := OilRigInteractStation.new()
	st_scada.name = "OilRigStation_SCADA"
	st_scada.station_id = "oil_rig_scada"
	st_scada.room_action = "open_oil_scada_terminal"
	st_scada.prompt_text = "[E] Vận Hành Hệ Thống SCADA & Nút ESD Giàn ĐẠI HÙNG-TS"
	st_scada.interact_radius = 3.6
	st_scada.owner_rig = self
	st_scada.position = Vector3(-10.0, 18.8, 9.5)
	add_child(st_scada)
	_stations.append(st_scada)

	# Station 3: Manual BOP Valve Inspection / Blowout Override at local (0.0, 12.8, 5.5), R = 3.8m
	var st_bop := OilRigInteractStation.new()
	st_bop.name = "OilRigStation_BOPValve"
	st_bop.station_id = "oil_rig_bop_valve"
	st_bop.prompt_text = "[E] Kiểm Tra & Bảo Dưỡng Cụm Van BOP 6 Giếng"
	st_bop.interact_radius = 3.8
	st_bop.owner_rig = self
	st_bop.position = Vector3(0.0, 12.8, 5.5)
	add_child(st_bop)
	_stations.append(st_bop)

	# 1 Sit & Chill Anchor on Level 3 Main Deck Rest Bench
	var seat_local := Vector3(11.5, MAIN_DECK_Y, 8.5)
	var anchor := Marker3D.new()
	anchor.name = "OilRigMainDeckBenchAnchor"
	anchor.position = seat_local
	anchor.rotation.y = -PI * 0.75
	anchor.add_to_group("sittable_anchors")
	anchor.set_meta("seat_pos", global_position + seat_local)
	anchor.set_meta("yaw", -PI * 0.75)
	anchor.set_meta("seat_height", 0.45)
	anchor.set_meta("seat_type", "oil_rig_bench")
	anchor.set_meta("seat_name", "Ghế Nghỉ Giữa Biển · Giàn Khoan ĐẠI HÙNG-TS")
	add_child(anchor)


func _register_occluders() -> void:
	occluder_boxes.clear()
	# Solid opaque structural slabs & Accommodation Block core ONLY (NEVER occlude hollow walkable CCR!)
	occluder_boxes.append(AABB(
		global_position + Vector3(-17.8, PROD_DECK_Y - 0.76, -14.8),
		Vector3(35.6, 0.72, 29.6)
	))
	occluder_boxes.append(AABB(
		global_position + Vector3(-17.8, MAIN_DECK_Y - 0.68, -14.8),
		Vector3(35.6, 0.64, 29.6)
	))
	occluder_boxes.append(AABB(
		global_position + Vector3(-15.6, 18.2, -14.6),
		Vector3(31.2, 5.8, 8.2)
	))
	occluder_boxes.append(AABB(
		global_position + Vector3(-10.8, HELIDECK_Y - 0.54, -30.8),
		Vector3(21.6, 0.50, 21.6)
	))


# ==============================================================================
# 12. CCR PROXIMITY LIGHTS & LIVE CREW REACTIONS (ZERO ALLOC!)
# ==============================================================================
func _update_ccr_lights(cam: Camera3D, cur_night: float) -> void:
	if _ccr_lights.is_empty():
		return
	var ccr_world := global_position + CCR_CENTER_LOCAL
	var near_ccr := false
	if cam != null and is_instance_valid(cam) and cam.global_position.distance_squared_to(ccr_world) < CCR_LIGHT_RANGE_SQ:
		near_ccr = true
	if not near_ccr and _player_cache != null and is_instance_valid(_player_cache):
		if _player_cache.global_position.distance_squared_to(ccr_world) < CCR_LIGHT_RANGE_SQ:
			near_ccr = true

	var energy := 1.25 * lerpf(0.92, 1.35, cur_night)
	for lgt in _ccr_lights:
		if lgt != null:
			lgt.visible = near_ccr
			if near_ccr:
				lgt.light_energy = energy


func _ensure_world_refs(dt: float) -> void:
	var need_p := (_player_cache == null or not is_instance_valid(_player_cache))
	var need_ec := (_ec225_cache == null or not is_instance_valid(_ec225_cache))
	var need_vn := (_vn8618_cache == null or not is_instance_valid(_vn8618_cache))
	if not need_p and not need_ec and not need_vn:
		return
	_world_ref_poll_t -= dt
	if _world_ref_poll_t > 0.0:
		return
	_world_ref_poll_t = 1.0
	var tree := get_tree()
	if tree == null:
		return
	if need_p:
		var p := tree.get_first_node_in_group("player")
		if p is Node3D:
			_player_cache = p as Node3D
	var p_parent := get_parent()
	var cur_scene := tree.current_scene
	if need_ec:
		var ec: Node = p_parent.get_node_or_null("HelicopterEC225") if p_parent != null else null
		if ec == null and cur_scene != null:
			ec = cur_scene.get_node_or_null("HelicopterEC225")
		if ec is Node3D:
			_ec225_cache = ec as Node3D
	if need_vn:
		var vn: Node = p_parent.get_node_or_null("DK1ResupplyHeli") if p_parent != null else null
		if vn == null and cur_scene != null:
			vn = cur_scene.get_node_or_null("DK1ResupplyHeli")
		if vn is Node3D:
			_vn8618_cache = vn as Node3D


func _update_crew_live_reactions(dt: float, cam: Camera3D) -> void:
	if _rig_crew.is_empty():
		return
	var rig_center := global_position + Vector3(0.0, MAIN_DECK_Y, 0.0)
	var cam_near := (cam != null and is_instance_valid(cam) and cam.global_position.distance_squared_to(rig_center) <= RIG_LIVE_ACTIVE_RANGE_SQ)
	var player_near := (_player_cache != null and is_instance_valid(_player_cache) and _player_cache.global_position.distance_squared_to(rig_center) <= RIG_LIVE_ACTIVE_RANGE_SQ)
	if not cam_near and not player_near:
		return

	_ensure_world_refs(dt)

	# 1) Helicopter Approach Detection (EC-225 or Resupply Heli within 165m & airborne/landing!)
	_heli_active = false
	_heli_close = false
	var best_h_d2 := HELI_REACT_DIST_SQ
	var heli_pad_w := global_position + HELIDECK_CENTER_LOCAL

	if _ec225_cache != null and is_instance_valid(_ec225_cache):
		var ec_pos := _ec225_cache.global_position
		var ec_d2 := ec_pos.distance_squared_to(heli_pad_w)
		if ec_d2 < best_h_d2:
			var ec_mode := int(_ec225_cache.get("_flight_mode"))
			var ec_active := (ec_mode != 0) or (ec_pos.y > heli_pad_w.y + 0.8)
			if ec_active:
				best_h_d2 = ec_d2
				_heli_active = true
				_heli_pos = ec_pos

	if _vn8618_cache != null and is_instance_valid(_vn8618_cache):
		var vn_pos := _vn8618_cache.global_position
		var vn_d2 := vn_pos.distance_squared_to(heli_pad_w)
		if vn_d2 < best_h_d2 and vn_pos.y > heli_pad_w.y + 0.6:
			best_h_d2 = vn_d2
			_heli_active = true
			_heli_pos = vn_pos

	if _heli_active:
		_heli_close = (best_h_d2 <= HELI_CLOSE_WAVE_DIST_SQ)

	# 2) Storm Bracing, Blowout Alert & Photo Mode
	var w_str := str(_game_state.get("weather")) if _game_state != null else "calm"
	var sf := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	_storm_bracing = (w_str == "storm" or sf > 0.55)
	_blowout_active = (_oil_mgr != null and bool(_oil_mgr.get("blowout_alert_active")))

	var is_cin := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	_photo_mode_active = false
	if not is_cin and _game_state != null and bool(_game_state.get("photo_mode_open")) and cam != null and is_instance_valid(cam):
		var cfwd := -cam.global_transform.basis.z
		var cfwd_sq := cfwd.length_squared()
		if cfwd_sq > 0.0001:
			_photo_mode_active = true
			_photo_cam_pos = cam.global_position
			_photo_cam_fwd = cfwd / sqrt(cfwd_sq)

	# 3) Push scalar context to all 7 crew members (zero alloc!)
	var has_p := (_player_cache != null and is_instance_valid(_player_cache))
	for i in range(_rig_crew.size()):
		var c := _rig_crew[i] as OilRigLivingCrew
		if c == null or not is_instance_valid(c):
			continue
		if has_p:
			c._player_ref = _player_cache
		c._ctx_heli_active = _heli_active
		c._ctx_heli_close = _heli_close
		c._ctx_heli_pos = _heli_pos
		c._ctx_storm_bracing = _storm_bracing
		c._ctx_blowout_active = _blowout_active
		c._ctx_photo_active = _photo_mode_active
		c._ctx_photo_cam_pos = _photo_cam_pos
		c._ctx_photo_cam_fwd = _photo_cam_fwd


# ==============================================================================
# GEOMETRY, COLLIDER & SURFACE TOOL HELPERS (REPLICATING dk1_platform.gd)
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


## Exact top-surface-aligned flush stair ramp (Layer 1 StaticBody3D + consolidated SurfaceTool mesh -> 0 extra DC!)
func _add_flush_stair_ramp(
	col_parent: Node3D,
	st: SurfaceTool,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	col: Color,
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
	var center := mid - local_up * (thickness * 0.5)
	var sz := Vector3(width, thickness, slope_len)

	_st_add_box_xf(st, Transform3D(rot_basis, center), sz, col)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center
	body.basis = rot_basis
	var cshape := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = sz
	cshape.shape = shp
	body.add_child(cshape)
	col_parent.add_child(body)
	return body


func _add_railing_span(
	col_parent: Node3D,
	st: SurfaceTool,
	start_base: Vector3,
	end_base: Vector3,
	post_segments: int,
	c_post: Color,
	c_top_rail: Color
) -> void:
	var rail_h := 1.08
	var mid_h := 0.54
	_st_add_strut(st, start_base + Vector3(0.0, rail_h, 0.0), end_base + Vector3(0.0, rail_h, 0.0), 0.044, c_top_rail, 6)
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


func _add_ccr_wall_x(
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
	if with_skirt and y0 <= CCR_FLOOR_Y + 0.05:
		_st_add_box(st, Vector3(cx, y0 + 0.36, z_pos), Vector3(sx + 0.02, 0.72, 0.28), col_trim)
	_add_collider_box(col_parent, Vector3(cx, cy, z_pos), Vector3(sx, sy, 0.26))


func _add_ccr_wall_z(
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
	if with_skirt and y0 <= CCR_FLOOR_Y + 0.05:
		_st_add_box(st, Vector3(x_pos, y0 + 0.36, cz), Vector3(0.28, 0.72, sz + 0.02), col_trim)
	_add_collider_box(col_parent, Vector3(x_pos, cy, cz), Vector3(0.26, sy, sz))


func _add_ccr_window_wall_x(
	col_parent: Node3D,
	st_arch: SurfaceTool,
	st_glass: SurfaceTool,
	x0: float,
	x1: float,
	z_pos: float,
	col_wall: Color,
	col_trim: Color,
	col_frame: Color,
	col_glass: Color
) -> void:
	var sx := absf(x1 - x0)
	var cx := (x0 + x1) * 0.5
	var y_sill := CCR_FLOOR_Y + 1.05
	var y_head := CCR_FLOOR_Y + 2.40
	var y_mid := (y_sill + y_head) * 0.5
	var win_h := y_head - y_sill
	_add_ccr_wall_x(col_parent, st_arch, x0, x1, z_pos, CCR_FLOOR_Y, y_sill, col_wall, col_trim, true)
	_add_ccr_wall_x(col_parent, st_arch, x0, x1, z_pos, y_head, CCR_CEIL_Y, col_wall, col_trim, false)
	_st_add_box(st_arch, Vector3(cx, y_sill + 0.02, z_pos), Vector3(sx, 0.07, 0.30), col_frame)
	_st_add_box(st_arch, Vector3(cx, y_head - 0.02, z_pos), Vector3(sx, 0.07, 0.30), col_frame)
	_st_add_box(st_arch, Vector3(x0 + 0.04, y_mid, z_pos), Vector3(0.08, win_h, 0.28), col_frame)
	_st_add_box(st_arch, Vector3(x1 - 0.04, y_mid, z_pos), Vector3(0.08, win_h, 0.28), col_frame)
	_st_add_box(st_glass, Vector3(cx, y_mid, z_pos), Vector3(sx - 0.12, win_h - 0.08, 0.04), col_glass)
	_add_collider_box(col_parent, Vector3(cx, y_mid, z_pos), Vector3(sx, win_h, 0.14))


func _add_ccr_window_wall_z(
	col_parent: Node3D,
	st_arch: SurfaceTool,
	st_glass: SurfaceTool,
	z0: float,
	z1: float,
	x_pos: float,
	col_wall: Color,
	col_trim: Color,
	col_frame: Color,
	col_glass: Color
) -> void:
	var sz := absf(z1 - z0)
	var cz := (z0 + z1) * 0.5
	var y_sill := CCR_FLOOR_Y + 1.05
	var y_head := CCR_FLOOR_Y + 2.40
	var y_mid := (y_sill + y_head) * 0.5
	var win_h := y_head - y_sill
	_add_ccr_wall_z(col_parent, st_arch, z0, z1, x_pos, CCR_FLOOR_Y, y_sill, col_wall, col_trim, true)
	_add_ccr_wall_z(col_parent, st_arch, z0, z1, x_pos, y_head, CCR_CEIL_Y, col_wall, col_trim, false)
	_st_add_box(st_arch, Vector3(x_pos, y_sill + 0.02, cz), Vector3(0.30, 0.07, sz), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, y_head - 0.02, cz), Vector3(0.30, 0.07, sz), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, y_mid, z0 + 0.04), Vector3(0.28, win_h, 0.08), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, y_mid, z1 - 0.04), Vector3(0.28, win_h, 0.08), col_frame)
	_st_add_box(st_arch, Vector3(x_pos, y_mid, cz), Vector3(0.24, win_h, 0.07), col_frame)
	_st_add_box(st_glass, Vector3(x_pos, y_mid, cz), Vector3(0.04, win_h - 0.08, sz - 0.12), col_glass)
	_add_collider_box(col_parent, Vector3(x_pos, y_mid, cz), Vector3(0.14, win_h, sz))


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
