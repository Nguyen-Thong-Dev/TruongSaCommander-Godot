extends Node
class_name FamilyLifeDirector

## V8.2.0 Heartwarming Family & Pet Cutscene Director
## Orchestrates intimate family affection moments, Phu Quoc dog interactions,
## Master Bedroom sleep sequences, and 4-person family dinners with strict
## Visual Layer 1 (outdoor) / Layer 2 (indoor live-isolated) camera isolation.
##
## Metal iOS 30/60 FPS Guardrails:
## - Strictly 0 dynamic outdoor lights, 0 Unicode emoji, 0 non-ASCII arrows
## - Zero per-frame heap allocations in _process(delta)
## - Wall-safe Layer-1 raycasted close-up cameras & room-space coordinate mapping (InteriorStage Y = -180m)
## - Clean cancel_or_skip() and full _exit_tree() teardown (0 ObjectDB leaks)

signal scene_started(scene_kind: String)
signal scene_finished(scene_kind: String)
signal sleep_journal_ready(journal_entry: Dictionary)
signal interactive_dinner_requested(dinner_script: Dictionary)

const MODE_NONE: int = 0
const MODE_AFFECTION: int = 1
const MODE_PET_DOG: int = 2
const MODE_SLEEP: int = 3
const MODE_DINNER: int = 4
const MODE_HANDSHAKE: int = 5

const AFFECTION_DURATION: float = 3.8
const PET_DOG_DURATION: float = 3.0
const DINNER_DURATION: float = 6.5
const HANDSHAKE_DURATION: float = 2.25
const DEFAULT_CAM_FOV: float = 52.0
const HANDSHAKE_CAM_FOV: float = 46.0
const HANDSHAKE_BED_CAM_FOV: float = 48.0
const HANDSHAKE_CAM_MIN_DIST: float = 0.85

const SLEEP_PAN_END: float = 4.2
const SLEEP_FADE_OUT_END: float = 5.1
const SLEEP_HOLD_BLACK_END: float = 5.45
const SLEEP_FADE_IN_END: float = 6.20

const DAILY_AFFECTION_PRESTIGE_CAP: int = 3
const DOG_FEED_COOLDOWN_SEC: float = 120.0

const ROOM_SAFE_HALF_X: float = 9.8
const ROOM_SAFE_HALF_Z: float = 6.8

const AFFECTION_DIALOGUES: Dictionary = {
	"kiss_forehead_wife": [
		["Quốc Thông", "Cảm ơn em đã luôn vững vàng chăm lo cho tổ ấm mình giữa biển khơi."],
		["Phương Anh", "Anh cứ yên tâm công tác, ba mẹ con lúc nào cũng đợi anh về."],
	],
	"hug_wife": [
		["Quốc Thông", "Gió biển chiều nay dịu quá, để anh ôm em một cái tiếp thêm sức nhé."],
		["Phương Anh", "Anh đi tuần tra cả ngày vất vả rồi, về nhà là ấm áp nhất đấy anh ạ."],
	],
	"pat_head_son": [
		["Quốc Thông", "Quốc Minh dạo này học chăm và phụ mẹ giỏi lắm, bố rất tự hào về con!"],
		["Quốc Minh", "Dạ con cảm ơn bố! Con sẽ cố gắng học thật giỏi như bố Quốc Thông!"],
	],
	"pat_head_daughter": [
		["Quốc Thông", "Minh Anh của bố hôm nay ngoan quá, bài tập viết chữ đẹp lắm rồi đấy!"],
		["Minh Anh", "Hihi con cảm ơn bố! Chiều nay con lại kể chuyện ở lớp cho bố nghe nha!"],
	],
	"hug_son": [
		["Quốc Thông", "Lại đây bố ôm con trai một cái nào, ở nhà nhớ bảo vệ em Minh Anh nhé!"],
		["Quốc Minh", "Dạ vâng ạ! Con sẽ chăm sóc mẹ và em thật tốt để bố yên tâm công tác!"],
	],
	"hug_daughter": [
		["Quốc Thông", "Lại đây bố ôm công chúa nhỏ một cái nào, con nhớ ăn cơm ngoan nhé!"],
		["Minh Anh", "Dạ vâng ạ! Con thương bố Quốc Thông nhiều thật là nhiều luôn!"],
	],
}

const DINNER_DIALOGUES: Array[Array] = [
	["Phương Anh", "Cơm nóng, canh chua cá biển và cá kho tộ xong rồi, cả nhà ăn ngon miệng nhé!"],
	["Quốc Minh · Minh Anh", "Con thích món cá kho tộ mẹ nấu nhất! Bố Quốc Thông ăn nhiều cho thật khỏe nhé!"],
	["Quốc Thông", "Bữa cơm gia đình giữa Trường Sa thật ấm cúng, chúc cả nhà mình luôn bình an!"],
]

var is_playing: bool = false

# Bound runtime refs (injected via setup)
var _player: Node3D = null
var _living_ai: Node = null
var _hud: Node = null
var _sit_chill: Node = null

# Dedicated cutscene Camera3D
var _cam: Camera3D = null
var _prev_cam: Camera3D = null

# Minimal cinematic subtitle / skip / sleep-fade UI (CanvasLayer layer = 42)
var _ui_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _card_panel: PanelContainer = null
var _icon_rect: TextureRect = null
var _lbl_speaker: Label = null
var _lbl_line: Label = null
var _btn_skip: Button = null
var _style_card: StyleBoxFlat = null
var _style_skip_n: StyleBoxFlat = null
var _style_skip_h: StyleBoxFlat = null

# Pre-allocated raycast query (zero per-call heap allocations)
var _ray_query: PhysicsRayQueryParameters3D = null

# Active scene playback state (100% scalar / value types for 0-alloc _process)
var _mode: int = MODE_NONE
var _scene_kind: String = ""
var _action_id: String = ""
var _elapsed: float = 0.0
var _duration: float = 0.0
var _turn_idx: int = -1
var _rewards_applied: bool = false
var _sleep_committed: bool = false
var _sleep_is_night: bool = true
var _sleep_wake_hour: float = 6.0
var _sleep_wake_label: String = ""
var _saved_player_pos: Vector3 = Vector3.ZERO
var _saved_player_yaw: float = 0.0
var _exit_pos: Vector3 = Vector3.INF
var _exit_yaw: float = NAN
var _is_indoor_scene: bool = false
var _used_live_layer2: bool = false

# Active actors & room references for the current scene
var _active_room: Node3D = null
var _active_npc: Node3D = null
var _active_wife_npc: Node3D = null
var _active_dog: Node3D = null
var _manual_staged_npcs: Array[Node3D] = []
var _used_living_ai_home_stage: bool = false
var _handshake_is_lying: bool = false
var _custom_npc_rig: Dictionary = {}
var _custom_npc_pose: String = ""
var _custom_npc_phase: float = 0.0

# Camera interpolation anchors (world space)
var _cam_start: Vector3 = Vector3.ZERO
var _cam_mid: Vector3 = Vector3.ZERO
var _cam_end: Vector3 = Vector3.ZERO
var _cam_target: Vector3 = Vector3.ZERO
var _cam_use_mid: bool = false

# Active dialogue table for current scene (assigned from constants or small setup array)
var _cur_lines: Array = []
var _cur_icon_id: String = "heart"
var _cur_finish_toast: String = ""
var _cur_finish_icon: String = "heart"

# Daily prestige reward cap & pet feed cooldown tracker
var _affection_prestige_day: int = -1
var _affection_prestige_count: int = 0
var _last_dog_feed_msec: int = -1000000
var _last_dog_feed_day: int = -1
var _prev_cinematic_flag: bool = false
var _hud_hidden_by_director: bool = false

# V15.0.0 Sleep End-of-Day Journal & Interactive Dinner state (cleaned cleanly in _exit_tree)
var _pending_sleep_journal: Dictionary = {}
var _pending_dinner_script: Dictionary = {}
var _dinner_interactive_emitted: bool = false
var _last_interactive_dinner_day: int = -1


func _ready() -> void:
	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collision_mask = 1
	_build_camera()
	_build_ui()
	if InteriorManager != null and InteriorManager.has_signal("interior_exiting"):
		if not InteriorManager.interior_exiting.is_connected(_on_interior_exiting):
			InteriorManager.interior_exiting.connect(_on_interior_exiting)


func _exit_tree() -> void:
	if is_playing:
		_finish_active_scene(true, true)
	if InteriorManager != null and InteriorManager.has_signal("interior_exiting"):
		if InteriorManager.interior_exiting.is_connected(_on_interior_exiting):
			InteriorManager.interior_exiting.disconnect(_on_interior_exiting)
	if _cam != null and is_instance_valid(_cam):
		_cam.current = false
		_cam.environment = null
	_cam = null
	_prev_cam = null
	_player = null
	_living_ai = null
	_hud = null
	_sit_chill = null
	_active_room = null
	_active_npc = null
	_active_wife_npc = null
	_active_dog = null
	_manual_staged_npcs.clear()
	_custom_npc_rig.clear()
	_custom_npc_pose = ""
	_custom_npc_phase = 0.0
	_handshake_is_lying = false
	_cur_lines = []
	_pending_sleep_journal.clear()
	_pending_dinner_script.clear()
	_dinner_interactive_emitted = false
	_last_interactive_dinner_day = -1
	_ray_query = null
	_style_card = null
	_style_skip_n = null
	_style_skip_h = null
	_fade_rect = null
	_card_panel = null
	_icon_rect = null
	_lbl_speaker = null
	_lbl_line = null
	_btn_skip = null
	_ui_layer = null


func setup(player: Node, living_ai: Node, hud: Node, sit_chill: Node) -> void:
	_player = player as Node3D
	_living_ai = living_ai
	_hud = hud
	_sit_chill = sit_chill


func _build_camera() -> void:
	_cam = Camera3D.new()
	_cam.name = "FamilyLifeDirectorCamera"
	_cam.fov = 52.0
	_cam.near = 0.08
	_cam.far = 4500.0
	_cam.current = false
	_cam.cull_mask = 1
	add_child(_cam)


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "FamilyLifeDirectorUI"
	_ui_layer.layer = 42
	_ui_layer.visible = false
	add_child(_ui_layer)

	# Full-screen fade rect for Master Bedroom sleep transitions
	_fade_rect = ColorRect.new()
	_fade_rect.name = "SleepFadeOverlay"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.03, 0.06, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = false
	_ui_layer.add_child(_fade_rect)

	# Warm translucent dark navy-gold cinematic subtitle & skip card
	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.055, 0.092, 0.165, 0.90)
	_style_card.border_color = Color(0.92, 0.76, 0.34, 0.88)
	_style_card.set_border_width_all(2)
	_style_card.set_corner_radius_all(12)
	_style_card.content_margin_left = 16.0
	_style_card.content_margin_right = 14.0
	_style_card.content_margin_top = 11.0
	_style_card.content_margin_bottom = 11.0

	_style_skip_n = StyleBoxFlat.new()
	_style_skip_n.bg_color = Color(0.14, 0.22, 0.36, 0.92)
	_style_skip_n.border_color = Color(0.92, 0.76, 0.34, 0.78)
	_style_skip_n.set_border_width_all(1)
	_style_skip_n.set_corner_radius_all(8)
	_style_skip_n.content_margin_left = 12.0
	_style_skip_n.content_margin_right = 12.0
	_style_skip_n.content_margin_top = 8.0
	_style_skip_n.content_margin_bottom = 8.0

	_style_skip_h = _style_skip_n.duplicate() as StyleBoxFlat
	_style_skip_h.bg_color = Color(0.24, 0.34, 0.52, 0.98)
	_style_skip_h.border_color = Color(1.0, 0.88, 0.44, 0.95)

	_card_panel = PanelContainer.new()
	_card_panel.name = "FamilySubtitleCard"
	_card_panel.anchor_left = 0.5
	_card_panel.anchor_right = 0.5
	_card_panel.anchor_top = 1.0
	_card_panel.anchor_bottom = 1.0
	_card_panel.offset_left = -330.0
	_card_panel.offset_right = 330.0
	_card_panel.offset_top = -104.0
	_card_panel.offset_bottom = -24.0
	_card_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card_panel.add_theme_stylebox_override("panel", _style_card)
	_ui_layer.add_child(_card_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_panel.add_child(hbox)

	_icon_rect = TextureRect.new()
	_icon_rect.custom_minimum_size = Vector2(28.0, 28.0)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_icon_rect)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(vbox)

	_lbl_speaker = Label.new()
	_lbl_speaker.add_theme_font_size_override("font_size", 13)
	_lbl_speaker.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	_lbl_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_lbl_speaker)

	_lbl_line = Label.new()
	_lbl_line.add_theme_font_size_override("font_size", 15)
	_lbl_line.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	_lbl_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_lbl_line)

	_btn_skip = Button.new()
	_btn_skip.text = "Bỏ qua"
	_btn_skip.custom_minimum_size = Vector2(88.0, 40.0)
	_btn_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_btn_skip.focus_mode = Control.FOCUS_NONE
	_btn_skip.add_theme_font_size_override("font_size", 13)
	_btn_skip.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	_btn_skip.add_theme_stylebox_override("normal", _style_skip_n)
	_btn_skip.add_theme_stylebox_override("hover", _style_skip_h)
	_btn_skip.add_theme_stylebox_override("pressed", _style_skip_h)
	_btn_skip.pressed.connect(cancel_or_skip)
	hbox.add_child(_btn_skip)


func _layout_subtitle_card() -> void:
	if _card_panel == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	var half_w := clampf(vp_size.x * 0.42, 240.0, 350.0)
	var bottom_pad := 26.0
	var safe_rect := DisplayServer.get_display_safe_area()
	var win_size := DisplayServer.window_get_size()
	if win_size.y > 0 and safe_rect.size.y > 0:
		var bot_px := float(maxi(0, win_size.y - (safe_rect.position.y + safe_rect.size.y)))
		var scale_y := vp_size.y / float(win_size.y)
		bottom_pad = maxf(24.0, bot_px * scale_y + 14.0)
	_card_panel.offset_left = -half_w
	_card_panel.offset_right = half_w
	_card_panel.offset_bottom = -bottom_pad
	_card_panel.offset_top = -(bottom_pad + 84.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.keycode == KEY_SPACE):
			cancel_or_skip()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _on_interior_exiting(_building_id: String) -> void:
	if is_playing:
		_finish_active_scene(true, true)


# ==============================================================================
# PUBLIC SCENE ENTRYPOINTS
# ==============================================================================

func play_affection_scene(npc: Node, action_id: String) -> void:
	if is_playing or (GameState != null and (GameState.cinematic_playing or GameState.modal_open)):
		return
	if _player == null or not is_instance_valid(_player):
		return
	if npc == null or not is_instance_valid(npc) or not (npc is Node3D):
		return
	var npc_3d := npc as Node3D

	var npc_id := str(npc_3d.get("npc_id")) if npc_3d.get("npc_id") != null else ""
	var body_type := str(npc_3d.get("body_type")) if npc_3d.get("body_type") != null else ""
	var is_daughter := (npc_id == "fam_daughter" or body_type == "child")

	var spacing := 0.36
	var qt_pose := "hug_wife_giver"
	var npc_pose := "hug_wife_receiver"
	var focus_y := 1.32
	var dlg_key := "hug_wife"
	var icon_id := "hug"
	var bond_delta := 3.0
	var toast_label := "Ôm ấm áp bên Phương Anh"

	match action_id:
		"kiss_forehead_wife":
			spacing = 0.37
			qt_pose = "kiss_forehead_giver"
			npc_pose = "kiss_forehead_receiver"
			focus_y = 1.48
			dlg_key = "kiss_forehead_wife"
			icon_id = "hug"
			bond_delta = 3.0
			toast_label = "Hôn trán đầy yêu thương với Phương Anh"
		"hug_wife":
			spacing = 0.35
			qt_pose = "hug_wife_giver"
			npc_pose = "hug_wife_receiver"
			focus_y = 1.32
			dlg_key = "hug_wife"
			icon_id = "hug"
			bond_delta = 3.0
			toast_label = "Cái ôm ấm áp bên Phương Anh"
		"pat_head_kid":
			spacing = 0.50 if is_daughter else 0.48
			qt_pose = "pat_head_daughter" if is_daughter else "pat_head_son"
			npc_pose = "pat_head_receive"
			focus_y = 1.04 if is_daughter else 1.24
			dlg_key = "pat_head_daughter" if is_daughter else "pat_head_son"
			icon_id = "heart"
			bond_delta = 2.0
			toast_label = "Xoa đầu động viên %s" % ("Minh Anh" if is_daughter else "Quốc Minh")
		"hug_kid":
			spacing = 0.38 if is_daughter else 0.42
			qt_pose = "hug_kid_giver"
			npc_pose = "hug_kid_receiver"
			focus_y = 1.04 if is_daughter else 1.18
			dlg_key = "hug_daughter" if is_daughter else "hug_son"
			icon_id = "hug"
			bond_delta = 2.0
			toast_label = "Ôm %s vào lòng thật ấm áp" % ("Minh Anh" if is_daughter else "Quốc Minh")
		_:
			return

	_begin_common_scene(MODE_AFFECTION, "affection", action_id, AFFECTION_DURATION, _resolve_active_room(null))
	_active_npc = npc_3d

	# Compute furniture- & wall-safe pair placement preserving exact spacing D!
	var p_pos := _player.global_position
	var n_raw := npc_3d.global_position
	var slot_name := str(npc_3d.get("goal_slot_name")) if npc_3d.get("goal_slot_name") != null else ""
	var indoor_act := str(npc_3d.get("_indoor_slot_activity")) if npc_3d.get("_indoor_slot_activity") != null else ""
	var goal_act := str(npc_3d.get("goal_activity")) if npc_3d.get("goal_activity") != null else ""
	var npc_in_furniture := (
		bool(npc_3d.get("_current_slot_is_seated"))
		or slot_name.begins_with("sleep_")
		or indoor_act.begins_with("sleep_")
		or indoor_act == "bed_rest"
		or goal_act.begins_with("sleep_")
		or goal_act == "bed_rest"
	)
	var pair := _resolve_clear_pair_positions(p_pos, n_raw, -npc_3d.global_basis.z, spacing, npc_in_furniture, _active_room)
	var qt_pos: Vector3 = pair["qt_pos"] as Vector3
	var npc_pos: Vector3 = pair["other_pos"] as Vector3
	var dir_xz: Vector2 = pair["dir_xz"] as Vector2

	npc_pos = _snap_y_to_ground(npc_pos)
	qt_pos = _snap_y_to_ground(qt_pos)
	# Keep pair level on slopes/veranda edges so arms & forehead line up precisely
	var level_y := maxf(npc_pos.y, qt_pos.y)
	if absf(npc_pos.y - qt_pos.y) <= 0.35:
		npc_pos.y = level_y
		qt_pos.y = level_y

	var qt_yaw := atan2(dir_xz.x, dir_xz.y)
	var npc_yaw := atan2(-dir_xz.x, -dir_xz.y)

	_enter_player_scene_pose(qt_pos, qt_yaw, qt_pose, "none", 0.47)
	_enter_npc_scene_pose(npc_3d, npc_pos, npc_yaw, npc_pose)
	_sync_actors_visual_layer()

	# Warm 3/4 close-up camera framing both faces smoothly
	var mid := (qt_pos + npc_pos) * 0.5 + Vector3(0.0, focus_y, 0.0)
	_setup_closeup_arc_camera(mid, dir_xz, 1.48, 0.36, 0.12, 0.26)
	_activate_director_camera()

	_cur_lines = AFFECTION_DIALOGUES.get(dlg_key, AFFECTION_DIALOGUES["hug_wife"]) as Array
	_cur_icon_id = icon_id
	_cur_finish_icon = icon_id
	_cur_finish_toast = "[GIA ĐÌNH] %s (+%d Gắn Kết · +12 Thể Lực · +2 Quân Dân)" % [toast_label, int(bond_delta)]
	_set_dialogue_turn(0)

	if AudioManager != null and AudioManager.has_method("play_family_affection_chime"):
		AudioManager.call("play_family_affection_chime")

	scene_started.emit(_scene_kind)


func play_pet_dog_scene(dog: Node, action_id: String) -> void:
	if is_playing or (GameState != null and (GameState.cinematic_playing or GameState.modal_open)):
		return
	if dog == null or not is_instance_valid(dog) or not (dog is Node3D):
		return
	var dog_3d := dog as Node3D
	var dog_name := _get_dog_name(dog_3d)

	if action_id == "feed":
		var now_msec := Time.get_ticks_msec()
		var cur_day := GameState.day_count if GameState != null else 1
		var cd_msec := int(DOG_FEED_COOLDOWN_SEC * 1000.0)
		if cur_day == _last_dog_feed_day and _last_dog_feed_msec >= 0 and (now_msec - _last_dog_feed_msec) < cd_msec:
			var rem_sec := ceili(float(cd_msec - (now_msec - _last_dog_feed_msec)) * 0.001)
			_show_hud_toast("[CHÓ PHÚ QUỐC] Chú chó %s vừa ăn no rồi, đang vẫy đuôi vui vẻ! (Chờ %d giây nữa để cho ăn tiếp)" % [dog_name, rem_sec], 3.4, "dog")
			return
		_last_dog_feed_msec = now_msec
		_last_dog_feed_day = cur_day
		if dog_3d.has_method("trigger_feed_reaction"):
			dog_3d.call("trigger_feed_reaction")
		else:
			if AudioManager != null and AudioManager.has_method("play_dog_bark"):
				AudioManager.call("play_dog_bark", dog_3d.global_position)
			if GameState != null:
				GameState.add_morale(1.0)
		_add_pet_dog_bond(4.0)
		_add_family_bond(1.0)
		_show_hud_toast("[CHÓ PHÚ QUỐC] Chú chó %s mừng rỡ chạy tới bát ăn, vẫy đuôi rối rít! (+4 Gắn Kết Thú Cưng · +1 Quân Dân)" % dog_name, 4.2, "dog")
		return

	if action_id == "toggle_follow":
		var now_following := false
		if dog_3d.has_method("toggle_follow_commander"):
			now_following = bool(dog_3d.call("toggle_follow_commander"))
		elif AudioManager != null and AudioManager.has_method("play_dog_bark"):
			AudioManager.call("play_dog_bark", dog_3d.global_position)
		var fmsg := (
			"[CHÓ PHÚ QUỐC] Chú chó %s vui vẻ chạy theo chân Thủ Trưởng Quốc Thông!" % dog_name
			if now_following
			else "[CHÓ PHÚ QUỐC] Chú chó %s ngoan ngoãn ở lại trông coi sân nhà công vụ." % dog_name
		)
		_show_hud_toast(fmsg, 3.8, "dog")
		return

	if action_id != "pet":
		return
	if is_playing or _player == null or not is_instance_valid(_player):
		return

	_begin_common_scene(MODE_PET_DOG, "pet_dog", action_id, PET_DOG_DURATION, _resolve_active_room(null))
	_active_dog = dog_3d

	var p_pos := _player.global_position
	var d_raw := dog_3d.global_position
	var spacing := 0.66
	var pair := _resolve_clear_pair_positions(p_pos, d_raw, -dog_3d.global_basis.z, spacing, false, _active_room)
	var qt_pos: Vector3 = _snap_y_to_ground(pair["qt_pos"] as Vector3)
	var dog_pos: Vector3 = _snap_y_to_ground(pair["other_pos"] as Vector3)
	var dir_xz: Vector2 = pair["dir_xz"] as Vector2
	if absf(dog_pos.y - qt_pos.y) <= 0.25:
		var pet_y := maxf(dog_pos.y, qt_pos.y)
		dog_pos.y = pet_y
		qt_pos.y = pet_y

	var qt_yaw := atan2(dir_xz.x, dir_xz.y)
	var dog_yaw := atan2(-dir_xz.x, -dir_xz.y)

	_enter_player_scene_pose(qt_pos, qt_yaw, "pet_dog_crouch", "none", 0.47)
	if dog_3d.has_method("enter_scene_pose"):
		dog_3d.call("enter_scene_pose", dog_pos, dog_yaw, "pet_happy")
	_sync_actors_visual_layer()

	# Warm low-angle close-up framing crouching commander & wagging dog
	var mid := (qt_pos + dog_pos) * 0.5 + Vector3(0.0, 0.54, 0.0)
	_setup_closeup_arc_camera(mid, dir_xz, 1.32, 0.34, 0.22, 0.24)
	_activate_director_camera()

	_cur_lines = [
		["Quốc Thông", "Ngoan lắm %s ơi! Chú chó Phú Quốc giữ nhà giỏi nhất Đảo Trường Sa Lớn đấy!" % dog_name],
	]
	_cur_icon_id = "dog"
	_cur_finish_icon = "dog"
	_cur_finish_toast = "[CHÓ PHÚ QUỐC] Chú chó %s vẫy đuôi thích thú khi được Thủ Trưởng xoa đầu! (+5 Gắn Kết Thú Cưng · +10 Thể Lực)" % dog_name
	_set_dialogue_turn(0)

	if AudioManager != null and AudioManager.has_method("play_dog_whimper"):
		AudioManager.call("play_dog_whimper", dog_pos)

	scene_started.emit(_scene_kind)


func play_sleep_scene(wake_hour: float, wake_label: String, room: Node) -> void:
	if is_playing or (GameState != null and (GameState.cinematic_playing or GameState.modal_open)):
		return
	if _player == null or not is_instance_valid(_player):
		return

	var room_3d := _resolve_active_room(room)
	_begin_common_scene(MODE_SLEEP, "sleep", "sleep", SLEEP_FADE_IN_END, room_3d)
	_sleep_wake_hour = fposmod(wake_hour, 24.0)
	_sleep_wake_label = wake_label
	_sleep_committed = false

	var cur_hr := GameState.time_of_day if GameState != null else 21.0
	_sleep_is_night = (cur_hr >= 19.5 or cur_hr < 5.5 or _sleep_wake_hour <= cur_hr)

	# Exit standing cleanly beside Master Bed on soft rug facing open Master Bedroom
	_exit_pos = _room_to_world(room_3d, Vector3(7.60, 0.08, -4.35))
	_exit_yaw = PI * 0.5

	# 1. Stage Commander Quoc Thong on Master Bed North half (local (9.50, 0.58, -4.85), rot_y = PI * 0.5)
	var qt_bed_pos := _room_to_world(room_3d, Vector3(9.50, 0.58, -4.85))
	_enter_player_scene_pose(qt_bed_pos, PI * 0.5, "sleep_cuddle_husband", "none", 0.58)

	# 2. If nighttime or waking next morning, stage wife Phuong Anh on South half & kids into kids' beds
	var wife_staged := false
	if _sleep_is_night:
		if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("stage_family_for_home_activity"):
			_living_ai.call("stage_family_for_home_activity", "sleep")
			_used_living_ai_home_stage = true
		var wife_npc := _find_family_npc("fam_wife")
		if wife_npc != null and is_instance_valid(wife_npc) and (_used_living_ai_home_stage or bool(wife_npc.get("_staged_indoors"))):
			_active_wife_npc = wife_npc
			wife_staged = true
			var wife_bed_pos := _room_to_world(room_3d, Vector3(9.50, 0.58, -3.85))
			_enter_npc_scene_pose(wife_npc, wife_bed_pos, PI * 0.5, "sleep_cuddle_wife")
		var indoor_dog := _get_room_indoor_dog(room_3d)
		if indoor_dog != null:
			_active_dog = indoor_dog
			if indoor_dog.has_method("enter_scene_pose"):
				indoor_dog.call("enter_scene_pose", _room_to_world(room_3d, Vector3(3.80, 0.02, 6.20)), 0.0, "sleep")

	_sync_actors_visual_layer()

	# 3. Moonlit Master Bedroom camera pan in room space -> world space
	_cam_start = _room_to_world(room_3d, Vector3(5.40, 2.00, -2.00))
	_cam_end = _room_to_world(room_3d, Vector3(6.40, 1.65, -3.40))
	_cam_target = _room_to_world(room_3d, Vector3(9.55, 0.72, -4.35))
	_cam_use_mid = false
	_activate_director_camera()

	if _sleep_is_night and wife_staged and _active_wife_npc != null and is_instance_valid(_active_wife_npc):
		_cur_lines = [
			["Phương Anh", "Chúc anh ngủ ngon nhé, mai lại một ngày mới bình yên trên đảo..."],
		]
	elif _sleep_is_night:
		_cur_lines = [
			["Quốc Thông", "Một ngày công tác trên đảo đã khép lại, nghỉ ngơi lấy sức cho ngày mai..."],
		]
	else:
		_cur_lines = [
			["Quốc Thông", "Chợp mắt nghỉ trưa một chút cho lại sức, chiều còn nhiều việc trên đảo..."],
		]
	_cur_icon_id = "sleep"
	_cur_finish_icon = "sleep"
	_cur_finish_toast = ""
	_set_dialogue_turn(0)

	if AudioManager != null and AudioManager.has_method("play_sleep_night_crickets"):
		AudioManager.call("play_sleep_night_crickets")

	scene_started.emit(_scene_kind)


func play_family_dinner_scene(room: Node) -> void:
	if is_playing or (GameState != null and (GameState.cinematic_playing or GameState.modal_open)):
		return
	if _player == null or not is_instance_valid(_player):
		return

	var room_3d := _resolve_active_room(room)
	_begin_common_scene(MODE_DINNER, "dinner", "family_dinner_scene", DINNER_DURATION, room_3d)

	# Exit standing cleanly beside dining table clear of chairs & dog
	_exit_pos = _room_to_world(room_3d, Vector3(-6.45, 0.08, 5.20))
	_exit_yaw = PI * 0.5

	# 1. Stage family around dining table (dining_wife, dining_son, dining_daughter)
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("stage_family_for_home_activity"):
		_living_ai.call("stage_family_for_home_activity", "dinner")
		_used_living_ai_home_stage = true
	else:
		# Graceful fallback if Wave 2 LivingIslandAI staging helper is not wired yet
		_fallback_stage_family_for_dinner(room_3d)

	# 2. Seat Commander Quoc Thong at dining_commander (-8.85, 0.0, 5.30), rot_y = 0.0
	var qt_seat_pos := _room_to_world(room_3d, Vector3(-8.85, 0.0, 5.30))
	_enter_player_scene_pose(qt_seat_pos, 0.0, "eat_meal", "none", 0.47)

	# 3. Position indoor dog "Vang" attentively beside the dining table (-6.80, 0.0, 4.45) facing table (-X -> yaw +PI/2)
	var indoor_dog := _get_room_indoor_dog(room_3d)
	if indoor_dog != null:
		_active_dog = indoor_dog
		if indoor_dog.has_method("enter_scene_pose"):
			indoor_dog.call("enter_scene_pose", _room_to_world(room_3d, Vector3(-6.80, 0.0, 4.45)), PI * 0.5, "sit_wait")

	_sync_actors_visual_layer()

	# 4. Warm 3-point sweeping Layer-2 dining camera arc around the family table
	_cam_start = _room_to_world(room_3d, Vector3(-6.15, 1.72, 6.25))
	_cam_mid = _room_to_world(room_3d, Vector3(-5.75, 1.60, 4.45))
	_cam_end = _room_to_world(room_3d, Vector3(-6.25, 1.68, 2.70))
	_cam_target = _room_to_world(room_3d, Vector3(-8.35, 0.92, 4.45))
	_cam_use_mid = true
	_activate_director_camera()

	_cur_lines = DINNER_DIALOGUES
	_pending_dinner_script.clear()
	_dinner_interactive_emitted = false

	var cur_hr: float = GameState.time_of_day if GameState != null else 18.5
	var cur_day: int = GameState.day_count if GameState != null else 1
	var is_evening_dinner: bool = (cur_hr >= 17.5 and cur_hr <= 22.5)
	if is_evening_dinner or (_last_interactive_dinner_day != cur_day):
		var dl := get_node_or_null("/root/DailyLifeDirector")
		if dl != null and dl.has_method("get_interactive_dinner_script"):
			var script_v: Variant = dl.call("get_interactive_dinner_script")
			if script_v is Dictionary and not (script_v as Dictionary).is_empty():
				_pending_dinner_script = (script_v as Dictionary).duplicate(true)
				var enriched: Array = _build_dinner_lines_from_script(_pending_dinner_script)
				if not enriched.is_empty():
					_cur_lines = enriched

	_cur_icon_id = "heart"
	_cur_finish_icon = "heart"
	_cur_finish_toast = "[BỮA CƠM GIA ĐÌNH] Bữa cơm cá kho tộ & canh chua ấm áp bên gia đình! (+35 Thể Lực · +5 Quân Dân · +4 Gắn Kết)"
	_set_dialogue_turn(0)

	if AudioManager != null and AudioManager.has_method("play_family_affection_chime"):
		AudioManager.call("play_family_affection_chime")

	scene_started.emit(_scene_kind)


func play_home_study_moment(room: Node) -> Dictionary:
	var room_3d := _resolve_active_room(room)
	var focus_pos := _room_to_world(room_3d, Vector3(-5.65, 1.05, -7.25))
	var prompt: Dictionary = {}

	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and dl.has_method("get_home_study_prompt"):
		var pv: Variant = dl.call("get_home_study_prompt")
		if pv is Dictionary and not (pv as Dictionary).is_empty():
			prompt = (pv as Dictionary).duplicate(true)

	if prompt.is_empty():
		prompt = {
			"id": "home_study_fallback",
			"subject": "Góc Học Tập Gia Đình",
			"title": "Kèm Quốc Minh và Minh Anh học bài tối",
			"prompt_speaker": "Quốc Minh",
			"prompt_line": "Bố Quốc Thông ơi, hai anh em con đang làm bài tập trên lớp, bố ngồi xem giúp con một chút nhé!",
			"options": [
				{"label": "Gợi ý con tự suy nghĩ từng bước rõ ràng"},
				{"label": "Kể thêm ví dụ thực tế ngoài biển đảo Trường Sa"},
				{"label": "Khen hai con chăm ngoan và động viên nhẹ nhàng"},
			],
		}

	if not is_playing:
		_gently_frame_home_moment(focus_pos, ["fam_son", "fam_daughter"], false)

	if not prompt.has("focus_world_pos"):
		prompt["focus_world_pos"] = focus_pos
	if not prompt.has("moment_kind"):
		prompt["moment_kind"] = "home_study"
	return prompt


func play_home_tea_moment(room: Node) -> Dictionary:
	var room_3d := _resolve_active_room(room)
	var focus_pos := _room_to_world(room_3d, Vector3(-0.66, 1.02, 3.65))
	var prompt: Dictionary = {}

	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and dl.has_method("get_home_tea_prompt"):
		var pv: Variant = dl.call("get_home_tea_prompt")
		if pv is Dictionary and not (pv as Dictionary).is_empty():
			prompt = (pv as Dictionary).duplicate(true)

	if prompt.is_empty():
		prompt = {
			"id": "home_tea_fallback",
			"title": "Chén trà sen tối bên Phương Anh",
			"wife_line": "Anh Quốc Thông ngồi nghỉ lưng uống chén trà sen nóng đi, nhìn đèn Quân Cảng ngoài cửa sổ tối nay yên bình quá anh ạ.",
			"options": [
				{"label": "Cảm ơn em đã luôn giữ ấm tổ ấm nơi đảo xa"},
				{"label": "Chia sẻ niềm vui công việc hôm nay trên đảo"},
				{"label": "Hỏi thăm sức khỏe của em và chuyện hai con"},
			],
		}

	if not is_playing:
		_gently_frame_home_moment(focus_pos, ["fam_wife"], true)

	if not prompt.has("focus_world_pos"):
		prompt["focus_world_pos"] = focus_pos
	if not prompt.has("moment_kind"):
		prompt["moment_kind"] = "home_tea"
	return prompt


func play_handshake_scene(npc: Node3D, reply_text: String = "") -> bool:
	if is_playing:
		return false
	if _player == null or not is_instance_valid(_player):
		return false
	if npc == null or not is_instance_valid(npc):
		return false
	if GameState != null:
		if (
			GameState.cinematic_playing
			or GameState.title_screen_open
			or GameState.tablet_open
			or GameState.minigame_active
			or GameState.photo_mode_open
			or GameState.aircraft_observer_open
		):
			return false
		var dlg_open: bool = (
			_hud != null
			and is_instance_valid(_hud)
			and _hud.has_method("is_npc_dialogue_open")
			and bool(_hud.call("is_npc_dialogue_open"))
		)
		if GameState.modal_open and not dlg_open:
			return false

	# Reject safely whenever player is piloting/driving/passenger/swimming/using binoculars/inactive
	if _player.has_method("is_player_active") and not bool(_player.call("is_player_active")):
		return false
	if not _player.visible:
		return false
	if _safe_bool_prop(_player, "is_chauffeur_passenger"):
		return false
	if _safe_bool_prop(_player, "is_in_family_scene"):
		return false
	if _player.has_method("is_swimming") and bool(_player.call("is_swimming")):
		return false
	if _player.has_method("is_binoculars_active") and bool(_player.call("is_binoculars_active")):
		return false
	if _safe_bool_prop(_player, "is_sitting_chill") and _safe_str_prop(_player, "_sit_anim") == "steer_wheel":
		return false

	# Smart NPC context detection (child, wife Phuong Anh, seated on chair/bench, lying in hospital bed)
	var is_child_npc: bool = _is_npc_child(npc)
	var is_wife_npc: bool = _is_npc_wife(npc)
	var is_lying_npc: bool = _is_npc_lying_in_bed(npc)
	var is_seated_npc: bool = (not is_lying_npc) and _is_npc_seated(npc)
	var is_mil_npc: bool = _safe_bool_prop(npc, "is_military")
	var body_type: String = _safe_str_prop(npc, "body_type")
	var npc_id: String = _safe_str_prop(npc, "npc_id")

	# Capture stationary NPC seat height BEFORE _begin_common_scene / enter_family_scene_pose clears any utility bench reflex!
	var saved_reflex_seat_h: float = 0.0
	if is_seated_npc and _safe_bool_prop(npc, "_reflex_seated"):
		saved_reflex_seat_h = _safe_float_prop(npc, "_reflex_seat_height", 0.0)

	var room_3d: Node3D = _resolve_active_room(null)
	_begin_common_scene(MODE_HANDSHAKE, "handshake", "handshake", HANDSHAKE_DURATION, room_3d)
	_active_npc = npc
	_handshake_is_lying = is_lying_npc
	_custom_npc_rig.clear()
	_custom_npc_pose = ""
	_custom_npc_phase = 0.0

	# Support composite non-IslandNPC holders (e.g. SARPatientBed1 -> SARPatientBed1Actor / RescuedFishermanHolder on Hospital Bed 1)
	var actor_node: Node3D = npc
	var holder_v: Node = npc.get_node_or_null("SARPatientBed1Actor")
	if holder_v == null:
		holder_v = npc.get_node_or_null("RescuedFishermanHolder")
	if holder_v is Node3D and is_instance_valid(holder_v):
		actor_node = holder_v as Node3D

	var p_pos: Vector3 = _player.global_position
	var npc_pos: Vector3 = actor_node.global_position
	var npc_yaw: float = actor_node.rotation.y
	var qt_pos: Vector3 = p_pos
	var qt_yaw: float = _player.rotation.y
	var qt_pose: String = "handshake_giver"
	var npc_pose: String = "handshake_receiver"
	var focus_y: float = 1.24
	var cam_npc_pos: Vector3 = npc_pos

	if is_lying_npc or is_seated_npc:
		# STRICT: NEVER move or stand up a seated or bedridden NPC! Keep exact position & yaw on chair/bed.
		npc_pos = actor_node.global_position
		npc_yaw = actor_node.rotation.y
		qt_pose = "handshake_bow_seated"
		npc_pose = "bed_handshake" if is_lying_npc else "sit_handshake"
		focus_y = 1.18 if is_lying_npc else 1.12

		var npc_fwd: Vector3 = -actor_node.global_basis.z
		npc_fwd.y = 0.0
		if npc_fwd.length_squared() < 0.0004:
			npc_fwd = Vector3(-sin(npc_yaw), 0.0, -cos(npc_yaw))
		else:
			npc_fwd = npc_fwd.normalized()

		# For lying bed patients, anchor beside chest/shoulder (-npc_fwd * 0.34 toward pillow) instead of hips!
		var stand_anchor: Vector3 = (npc_pos - npc_fwd * 0.34) if is_lying_npc else npc_pos
		var stand_dist: float = 0.90 if is_lying_npc else 0.92
		qt_pos = _resolve_clear_stand_near_stationary_npc(p_pos, stand_anchor, npc_fwd, stand_dist, is_lying_npc, _active_room)
		cam_npc_pos = stand_anchor

		var to_npc_x: float = stand_anchor.x - qt_pos.x
		var to_npc_z: float = stand_anchor.z - qt_pos.z
		if (to_npc_x * to_npc_x + to_npc_z * to_npc_z) > 0.0004:
			qt_yaw = atan2(-to_npc_x, -to_npc_z)
		else:
			qt_yaw = atan2(npc_fwd.x, npc_fwd.z)

		if saved_reflex_seat_h > 0.05:
			npc.set("_current_seat_height", saved_reflex_seat_h)
	elif is_child_npc:
		var is_small_child: bool = (body_type == "child")
		var child_spacing: float = 0.88 if is_small_child else 0.52
		qt_pose = "wave" if is_small_child else "pat_head_son"
		npc_pose = "wave"
		focus_y = 1.12 if is_small_child else 1.24
		var pair_c: Dictionary = _resolve_clear_pair_positions(p_pos, npc_pos, -actor_node.global_basis.z, child_spacing, false, _active_room)
		qt_pos = _snap_y_to_ground(pair_c["qt_pos"] as Vector3)
		npc_pos = _snap_y_to_ground(pair_c["other_pos"] as Vector3)
		cam_npc_pos = npc_pos
		var dir_c: Vector2 = pair_c["dir_xz"] as Vector2
		if absf(npc_pos.y - qt_pos.y) <= 0.35:
			var lvl_c: float = maxf(npc_pos.y, qt_pos.y)
			npc_pos.y = lvl_c
			qt_pos.y = lvl_c
		qt_yaw = atan2(dir_c.x, dir_c.y)
		npc_yaw = atan2(-dir_c.x, -dir_c.y)
	elif is_wife_npc:
		qt_pose = "wave"
		npc_pose = "wife_greet_warm"
		focus_y = 1.24
		var pair_w: Dictionary = _resolve_clear_pair_positions(p_pos, npc_pos, -actor_node.global_basis.z, 0.92, false, _active_room)
		qt_pos = _snap_y_to_ground(pair_w["qt_pos"] as Vector3)
		npc_pos = _snap_y_to_ground(pair_w["other_pos"] as Vector3)
		cam_npc_pos = npc_pos
		var dir_w: Vector2 = pair_w["dir_xz"] as Vector2
		if absf(npc_pos.y - qt_pos.y) <= 0.35:
			var lvl_w: float = maxf(npc_pos.y, qt_pos.y)
			npc_pos.y = lvl_w
			qt_pos.y = lvl_w
		qt_yaw = atan2(dir_w.x, dir_w.y)
		npc_yaw = atan2(-dir_w.x, -dir_w.y)
	else:
		# Standing military / civilian / mainland guest bilateral handshake at 1.03m spacing + 0.08m Commander left shift!
		qt_pose = "handshake_giver"
		npc_pose = "handshake_receiver"
		focus_y = 1.24
		var pair_s: Dictionary = _resolve_clear_pair_positions(p_pos, npc_pos, -actor_node.global_basis.z, 1.03, false, _active_room)
		qt_pos = _snap_y_to_ground(pair_s["qt_pos"] as Vector3)
		npc_pos = _snap_y_to_ground(pair_s["other_pos"] as Vector3)
		cam_npc_pos = npc_pos
		var dir_s: Vector2 = pair_s["dir_xz"] as Vector2
		if absf(npc_pos.y - qt_pos.y) <= 0.35:
			var lvl_s: float = maxf(npc_pos.y, qt_pos.y)
			npc_pos.y = lvl_s
			qt_pos.y = lvl_s
		qt_yaw = atan2(dir_s.x, dir_s.y)
		npc_yaw = atan2(-dir_s.x, -dir_s.y)

		# Shift Commander 0.08m to Commander's left (-dir_s.y, 0, +dir_s.x) so both right palms align dead-on!
		var qt_left := Vector3(-dir_s.y, 0.0, dir_s.x)
		var shifted_qt := qt_pos + qt_left * 0.08
		var w3d_s := _player.get_world_3d()
		var sp_s: PhysicsDirectSpaceState3D = w3d_s.direct_space_state if w3d_s != null else null
		if sp_s == null or _is_standing_spot_clear(sp_s, shifted_qt, _active_room):
			qt_pos = shifted_qt

	# Synchronize handshake animation phase to 0.0 on BOTH actors for lockstep clasp motion!
	if npc.get("_anim_phase") != null:
		npc.set("_anim_phase", 0.0)
	# Tell bed_handshake which bedside (+1 right / -1 left) Commander stands on so both walls & open beds clasp cleanly!
	if is_lying_npc:
		var local_qt_bed: Vector3 = actor_node.to_local(qt_pos)
		var bed_side: float = 1.0 if local_qt_bed.x >= 0.0 else -1.0
		var bed_rig_v: Variant = npc.get("_rig")
		if (not (bed_rig_v is Dictionary) or (bed_rig_v as Dictionary).is_empty()) and _active_room != null and is_instance_valid(_active_room):
			bed_rig_v = _active_room.get("_sar_patient_rig")
		if bed_rig_v is Dictionary and not (bed_rig_v as Dictionary).is_empty():
			(bed_rig_v as Dictionary)["bed_handshake_side"] = bed_side
	_enter_player_scene_pose(qt_pos, qt_yaw, qt_pose, "none", 0.47)
	if npc.has_method("enter_family_scene_pose"):
		_enter_npc_scene_pose(npc, npc_pos, npc_yaw, npc_pose)
	else:
		# Custom non-IslandNPC rig (e.g. Hospital Bed 1 SAR Patient fallback): preserve exact transform & drive rig directly!
		if actor_node == npc and not is_lying_npc and not is_seated_npc:
			npc.global_position = npc_pos
			npc.rotation.y = npc_yaw
		var custom_rig_v: Variant = npc.get("_rig")
		if (not (custom_rig_v is Dictionary) or (custom_rig_v as Dictionary).is_empty()) and is_lying_npc and _active_room != null and is_instance_valid(_active_room):
			custom_rig_v = _active_room.get("_sar_patient_rig")
		if custom_rig_v is Dictionary and not (custom_rig_v as Dictionary).is_empty():
			_custom_npc_rig = custom_rig_v as Dictionary
			_custom_npc_pose = npc_pose
			_custom_npc_phase = 0.0
			HumanoidRigHelper.apply_pose(_custom_npc_rig, _custom_npc_pose, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46, -1.0)
			HumanoidRigHelper.set_face_expression(_custom_npc_rig, 0.0, 1)
	# Ensure IslandNPC rigs also display a warm smile during the handshake
	var npc_rig_v: Variant = npc.get("_rig")
	if npc_rig_v is Dictionary and not (npc_rig_v as Dictionary).is_empty():
		HumanoidRigHelper.set_face_expression(npc_rig_v as Dictionary, 0.0, 1)
	_sync_actors_visual_layer()

	# 3/4 over-the-shoulder close-up camera (FOV 48 bed / 46 stand, wall-safe, framing full Colonel head/kepi/epaulettes & clasped hands!)
	_setup_handshake_shoulder_camera(qt_pos, cam_npc_pos, focus_y, is_lying_npc)
	_activate_director_camera()

	var cmd_title: String = _get_commander_titled_name()
	var npc_name: String = _get_npc_display_name(npc)
	var line_txt: String = reply_text.strip_edges()
	if line_txt.is_empty():
		if is_wife_npc:
			line_txt = "Anh công tác cả ngày vất vả rồi, về nhà có em và các con luôn đợi anh!"
		elif is_child_npc:
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				line_txt = "Dạ con chào bố! Con sẽ ngoan và học thật giỏi ạ!"
			else:
				line_txt = "Cháu chào bác %s ạ! Cháu chúc bác luôn mạnh khỏe!" % cmd_title
		elif is_lying_npc:
			line_txt = "Cảm ơn %s cùng đội ngũ quân y Trường Sa đã ân cần thăm hỏi và chăm sóc tôi!" % cmd_title
		elif is_mil_npc:
			line_txt = "Báo cáo %s! Cán bộ, chiến sĩ đơn vị luôn vững tay súng, sẵn sàng nhận nhiệm vụ!" % cmd_title
		else:
			line_txt = "Chào %s! Cảm ơn Thủ trưởng đã luôn quan tâm động viên quân dân trên đảo!" % cmd_title

	_cur_lines = [
		["%s · %s" % [cmd_title, npc_name], line_txt],
	]
	_cur_icon_id = "heart" if (is_wife_npc or is_child_npc or is_lying_npc) else ("salute" if is_mil_npc else "chat")
	_cur_finish_icon = _cur_icon_id
	_cur_finish_toast = ""
	_set_dialogue_turn(0)

	if AudioManager != null:
		if (is_wife_npc or is_child_npc) and AudioManager.has_method("play_family_affection_chime"):
			AudioManager.call("play_family_affection_chime")
		elif AudioManager.has_method("play_cinematic_dialogue_chime"):
			AudioManager.call("play_cinematic_dialogue_chime", is_mil_npc)

	scene_started.emit(_scene_kind)
	return true


func set_pending_finish_toast(msg: String, icon_id: String = "heart") -> void:
	if not is_playing or msg.is_empty():
		return
	_cur_finish_toast = msg
	if not icon_id.is_empty():
		_cur_finish_icon = icon_id


func cancel_or_skip() -> void:
	if not is_playing:
		return
	_finish_active_scene(true, false)


# ==============================================================================
# FRAME UPDATE (ZERO PER-FRAME ALLOCATIONS)
# ==============================================================================

func _process(delta: float) -> void:
	if not is_playing:
		return

	_elapsed += delta
	match _mode:
		MODE_AFFECTION, MODE_PET_DOG, MODE_DINNER, MODE_HANDSHAKE:
			_tick_standard_scene(delta)
		MODE_SLEEP:
			_tick_sleep_scene()


func _tick_standard_scene(delta: float) -> void:
	var t := clampf(_elapsed / maxf(_duration, 0.01), 0.0, 1.0)
	var smooth_t := t * t * (3.0 - 2.0 * t)
	_update_camera_along_curve(smooth_t)

	if _mode == MODE_HANDSHAKE and not _custom_npc_rig.is_empty() and not _custom_npc_pose.is_empty():
		_custom_npc_phase += delta * 1.35
		HumanoidRigHelper.apply_pose(_custom_npc_rig, _custom_npc_pose, _custom_npc_phase, 0.0, clampf(delta * 10.0, 0.0, 1.0), 0.0, 0.0, 0.0, 0.0, 0.46, delta)

	var line_cnt := _cur_lines.size()
	if line_cnt > 1:
		var want_turn := clampi(int(floorf(t * float(line_cnt))), 0, line_cnt - 1)
		if want_turn != _turn_idx:
			_set_dialogue_turn(want_turn)

	if _elapsed >= _duration:
		_finish_active_scene(false, false)


func _tick_sleep_scene() -> void:
	if _elapsed < SLEEP_PAN_END:
		var pan_t := clampf(_elapsed / SLEEP_PAN_END, 0.0, 1.0)
		var smooth_t := pan_t * pan_t * (3.0 - 2.0 * pan_t)
		_update_camera_along_curve(smooth_t)
		var dim_t := clampf(_elapsed / 2.2, 0.0, 1.0)
		_set_room_bedroom_dim(dim_t)
		return

	if _elapsed < SLEEP_FADE_OUT_END:
		_update_camera_along_curve(1.0)
		_set_room_bedroom_dim(1.0)
		var fade_t := clampf((_elapsed - SLEEP_PAN_END) / (SLEEP_FADE_OUT_END - SLEEP_PAN_END), 0.0, 1.0)
		_set_fade_alpha(fade_t)
		return

	if _elapsed < SLEEP_HOLD_BLACK_END:
		_set_fade_alpha(1.0)
		if not _sleep_committed:
			_commit_sleep_transition()
		return

	if _elapsed < SLEEP_FADE_IN_END:
		if not _sleep_committed:
			_commit_sleep_transition()
		var fi_t := clampf((_elapsed - SLEEP_HOLD_BLACK_END) / (SLEEP_FADE_IN_END - SLEEP_HOLD_BLACK_END), 0.0, 1.0)
		_set_fade_alpha(1.0 - fi_t)
		return

	_finish_active_scene(false, false)


func _commit_sleep_transition() -> void:
	if _sleep_committed:
		return
	_sleep_committed = true

	# Hide subtitle card once screen is black so wake-up fade-in feels crisp and fresh
	if _card_panel != null:
		_card_panel.visible = false

	# Advance clock & restore stamina; capture end-of-day journal cleanly when advancing overnight into a new day
	var will_be_new_day: bool = false
	if GameState != null:
		will_be_new_day = (fposmod(_sleep_wake_hour, 24.0) <= GameState.time_of_day)

	if will_be_new_day:
		var dl_pre := get_node_or_null("/root/DailyLifeDirector")
		if dl_pre != null and dl_pre.has_method("build_and_store_end_of_day_journal"):
			var jv: Variant = dl_pre.call("build_and_store_end_of_day_journal")
			if jv is Dictionary and not (jv as Dictionary).is_empty():
				_pending_sleep_journal = (jv as Dictionary).duplicate(true)

	var new_day: bool = false
	if GameState != null:
		if GameState.has_method("advance_time_with_sleep"):
			new_day = bool(GameState.call("advance_time_with_sleep", _sleep_wake_hour))
		else:
			if _sleep_wake_hour <= GameState.time_of_day:
				new_day = true
				GameState.day_count += 1
				GameState.day_changed.emit(GameState.day_count)
			GameState.set_time_hours(_sleep_wake_hour)
		GameState.set_stamina(100.0)

	if new_day and _pending_sleep_journal.is_empty():
		var dl_post := get_node_or_null("/root/DailyLifeDirector")
		if dl_post != null and dl_post.has_method("build_and_store_end_of_day_journal"):
			var jv2: Variant = dl_post.call("build_and_store_end_of_day_journal")
			if jv2 is Dictionary and not (jv2 as Dictionary).is_empty():
				_pending_sleep_journal = (jv2 as Dictionary).duplicate(true)
	if _sleep_is_night:
		_add_family_bond(2.0)

	# Reset Master Bedroom lights to normal daytime/evening brightness
	_set_room_bedroom_dim(0.0)

	# Release bed poses & place Commander standing cleanly beside Master Bed BEFORE fade-in!
	_release_all_actors(_exit_pos, _exit_yaw)
	_deactivate_director_camera()

	# Temporarily clear cinematic_playing so SaveManager.auto_save("sleep") is NEVER blocked!
	if GameState != null:
		GameState.cinematic_playing = false
	if SaveManager != null and SaveManager.has_method("auto_save"):
		SaveManager.call("auto_save", "sleep")
	if GameState != null:
		GameState.cinematic_playing = true

	if _sleep_wake_hour <= 8.5 and AudioManager != null and AudioManager.has_method("play_flag_bugle"):
		AudioManager.call("play_flag_bugle")

	var wake_txt := _sleep_wake_label
	if wake_txt.is_empty():
		var t_str := GameState.get_time_string() if GameState != null else "06:00"
		wake_txt = "Đã nghỉ ngơi và thức dậy lúc %s" % t_str
	_cur_finish_toast = "%s · Thể lực 100%% (Đã tự động lưu!)" % wake_txt
	_cur_finish_icon = "sleep"


# ==============================================================================
# SCENE SETUP & TEARDOWN HELPERS
# ==============================================================================

func _begin_common_scene(mode_id: int, kind: String, action_id: String, dur: float, room_3d: Node3D) -> void:
	if _sit_chill != null and is_instance_valid(_sit_chill):
		if _sit_chill.has_method("is_sitting") and bool(_sit_chill.call("is_sitting")):
			if _sit_chill.has_method("stand_up"):
				_sit_chill.call("stand_up", true)

	_mode = mode_id
	_scene_kind = kind
	_action_id = action_id
	_elapsed = 0.0
	_duration = dur
	_turn_idx = -1
	_rewards_applied = false
	_sleep_committed = false
	_pending_sleep_journal.clear()
	_pending_dinner_script.clear()
	_dinner_interactive_emitted = false
	_active_room = room_3d
	_active_npc = null
	_active_wife_npc = null
	_active_dog = null
	_manual_staged_npcs.clear()
	_used_living_ai_home_stage = false
	_exit_pos = Vector3.INF
	_exit_yaw = NAN
	_is_indoor_scene = (InteriorManager != null and InteriorManager.is_in_interior())
	_used_live_layer2 = (
		_is_indoor_scene
		and InteriorManager != null
		and InteriorManager.has_method("is_live_layer_isolation_active")
		and bool(InteriorManager.call("is_live_layer_isolation_active"))
	)

	if _player != null and is_instance_valid(_player):
		_saved_player_pos = _player.global_position
		_saved_player_yaw = _player.rotation.y
	else:
		_saved_player_pos = Vector3.ZERO
		_saved_player_yaw = 0.0

	var vp := get_viewport()
	_prev_cam = vp.get_camera_3d() if vp != null else null

	is_playing = true
	if GameState != null:
		_prev_cinematic_flag = GameState.cinematic_playing
		GameState.cinematic_playing = true
		GameState.release_mouse_capture()

	_hud_hidden_by_director = false
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("close_npc_dialogue"):
			_hud.call("close_npc_dialogue")
		if _hud.has_method("close_pet_dog_menu"):
			_hud.call("close_pet_dog_menu")
		if _hud.has_method("close_modal"):
			_hud.call("close_modal")
		if _hud.has_method("set_minigame_hidden"):
			_hud.call("set_minigame_hidden", true)
			_hud_hidden_by_director = true

	if _ui_layer != null:
		_layout_subtitle_card()
		_ui_layer.visible = true
	if _card_panel != null:
		_card_panel.visible = true
	_set_fade_alpha(0.0)


func _finish_active_scene(was_skipped: bool, external_abort: bool) -> void:
	if not is_playing and _mode == MODE_NONE:
		return

	var finished_kind := _scene_kind
	var finish_toast := _cur_finish_toast
	var finish_icon := _cur_finish_icon

	# Guarantee sleep time-advance & save commit even when player taps Skip!
	if _mode == MODE_SLEEP:
		if not _sleep_committed and not external_abort:
			_commit_sleep_transition()
			finish_toast = _cur_finish_toast
			finish_icon = _cur_finish_icon
		else:
			_set_room_bedroom_dim(0.0)
	elif not external_abort:
		_apply_scene_rewards()

	# Release actors & camera cleanly if not already released by sleep commit
	var use_exit_pos := _exit_pos if _exit_pos.is_finite() else _saved_player_pos
	var use_exit_yaw := _exit_yaw if not is_nan(_exit_yaw) else _saved_player_yaw
	if external_abort:
		_release_all_actors(Vector3.INF, NAN)
	elif _mode != MODE_SLEEP or not _sleep_committed:
		_release_all_actors(use_exit_pos, use_exit_yaw)
	_deactivate_director_camera()

	# Hide UI & reset fade overlay
	_set_fade_alpha(0.0)
	if _card_panel != null:
		_card_panel.visible = false
	if _ui_layer != null:
		_ui_layer.visible = false

	var pending_journal_emit: Dictionary = {}
	if not external_abort and finished_kind == "sleep" and not _pending_sleep_journal.is_empty():
		pending_journal_emit = _pending_sleep_journal.duplicate(true)
	_pending_sleep_journal.clear()

	var should_emit_dinner: bool = (
		not external_abort
		and finished_kind == "dinner"
		and not _dinner_interactive_emitted
		and not _pending_dinner_script.is_empty()
	)
	if not should_emit_dinner:
		_pending_dinner_script.clear()

	# Reset state BEFORE restoring HUD & emitting toast so HUD does not suppress our toast!
	is_playing = false
	_mode = MODE_NONE
	_scene_kind = ""
	_action_id = ""
	_active_room = null
	_cur_lines = []

	if GameState != null:
		GameState.cinematic_playing = _prev_cinematic_flag
		GameState.release_mouse_capture()

	if _hud_hidden_by_director and _hud != null and is_instance_valid(_hud) and _hud.has_method("set_minigame_hidden"):
		_hud.call("set_minigame_hidden", false)
	_hud_hidden_by_director = false

	if not external_abort and not finish_toast.is_empty():
		_show_hud_toast(finish_toast, 4.4, finish_icon)

	if was_skipped and not external_abort and AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")

	scene_finished.emit(finished_kind)

	if not pending_journal_emit.is_empty():
		sleep_journal_ready.emit(pending_journal_emit)
	if should_emit_dinner:
		_emit_pending_interactive_dinner()
	_pending_dinner_script.clear()


func _apply_scene_rewards() -> void:
	if _rewards_applied:
		return
	_rewards_applied = true

	match _mode:
		MODE_AFFECTION:
			var is_wife := (_action_id == "hug_wife" or _action_id == "kiss_forehead_wife")
			_add_family_bond(3.0 if is_wife else 2.0)
			if GameState != null:
				GameState.add_morale(2.0)
				GameState.add_stamina(12.0)
				var cur_day := GameState.day_count
				if _affection_prestige_day != cur_day:
					_affection_prestige_day = cur_day
					_affection_prestige_count = 0
				if _affection_prestige_count < DAILY_AFFECTION_PRESTIGE_CAP:
					_affection_prestige_count += 1
					GameState.add_prestige(1.0)
		MODE_PET_DOG:
			_add_pet_dog_bond(5.0)
			_add_family_bond(2.0)
			if GameState != null:
				GameState.add_morale(2.0)
				GameState.add_stamina(10.0)
		MODE_DINNER:
			_add_family_bond(4.0)
			if GameState != null:
				GameState.add_stamina(35.0)
				GameState.add_morale(5.0)
				GameState.apply_buff("Cơm Nhà Đầm Ấm (+15% Thể lực)", 120.0)
			if IslandLifeEvents != null and IslandLifeEvents.has_method("unlock_diary"):
				IslandLifeEvents.call("unlock_diary", "d03")


func _release_all_actors(return_pos: Vector3, return_yaw: float) -> void:
	if _active_npc != null and is_instance_valid(_active_npc):
		var rel_rig_v: Variant = _active_npc.get("_rig")
		if rel_rig_v is Dictionary:
			(rel_rig_v as Dictionary).erase("bed_handshake_side")
		_exit_npc_scene_pose(_active_npc)
	_active_npc = null

	if not _custom_npc_rig.is_empty():
		_custom_npc_rig.erase("bed_handshake_side")
		var skel_v: Variant = _custom_npc_rig.get("skeleton")
		if skel_v is Node and is_instance_valid(skel_v as Node):
			if _custom_npc_pose == "bed_handshake":
				HumanoidRigHelper.apply_pose(_custom_npc_rig, "sleep_lie", 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46, -1.0)
			HumanoidRigHelper.set_face_expression(_custom_npc_rig, 0.0, 0)
		_custom_npc_rig.clear()
	_custom_npc_pose = ""
	_custom_npc_phase = 0.0
	_handshake_is_lying = false

	if _active_wife_npc != null and is_instance_valid(_active_wife_npc):
		_exit_npc_scene_pose(_active_wife_npc)
	_active_wife_npc = null

	for m_npc in _manual_staged_npcs:
		if m_npc != null and is_instance_valid(m_npc):
			_exit_npc_scene_pose(m_npc)
	_manual_staged_npcs.clear()

	if _used_living_ai_home_stage and _living_ai != null and is_instance_valid(_living_ai):
		if _living_ai.has_method("restore_family_after_home_activity"):
			_living_ai.call("restore_family_after_home_activity")
	_used_living_ai_home_stage = false

	if _active_dog != null and is_instance_valid(_active_dog):
		if _active_dog.has_method("exit_scene_pose"):
			_active_dog.call("exit_scene_pose")
	_active_dog = null

	if _player != null and is_instance_valid(_player):
		if _player.has_method("exit_family_scene"):
			_player.call("exit_family_scene", return_pos, return_yaw)
		else:
			if return_pos.is_finite():
				_player.global_position = return_pos
			if not is_nan(return_yaw):
				_player.rotation.y = return_yaw


# ==============================================================================
# CAMERA, VISUAL LAYER & GEOMETRY HELPERS
# ==============================================================================

func _activate_director_camera() -> void:
	if _cam == null or not is_instance_valid(_cam):
		return
	if _mode == MODE_HANDSHAKE:
		_cam.fov = HANDSHAKE_BED_CAM_FOV if _handshake_is_lying else HANDSHAKE_CAM_FOV
	else:
		_cam.fov = DEFAULT_CAM_FOV
	if _mode == MODE_HANDSHAKE and _prev_cam != null and is_instance_valid(_prev_cam):
		# Mirror exact active camera cull_mask & environment (Outdoor Layer 1 / Standard Indoor / Live Layer 2 / Ships!)
		_cam.cull_mask = _prev_cam.cull_mask
		_cam.environment = _prev_cam.environment
		_cam.far = clampf(_prev_cam.far, 80.0, 11000.0)
		if _used_live_layer2 and _cam.environment == null:
			if _active_room != null and is_instance_valid(_active_room) and _active_room.has_method("get_camera_environment"):
				_cam.environment = _active_room.call("get_camera_environment") as Environment
	elif _used_live_layer2:
		_cam.cull_mask = 2
		var room_env: Environment = null
		if _active_room != null and is_instance_valid(_active_room) and _active_room.has_method("get_camera_environment"):
			room_env = _active_room.call("get_camera_environment") as Environment
		_cam.environment = room_env
		_cam.far = 120.0
	elif _is_indoor_scene:
		_cam.cull_mask = 1048575
		_cam.environment = null
		_cam.far = 120.0
	else:
		_cam.cull_mask = 1
		_cam.environment = null
		_cam.far = 6000.0
	_update_camera_along_curve(0.0)
	_cam.current = true
	_cam.make_current()


func _deactivate_director_camera() -> void:
	if _cam != null and is_instance_valid(_cam):
		_cam.current = false
		_cam.environment = null
		_cam.cull_mask = 1
		_cam.fov = DEFAULT_CAM_FOV
	if _prev_cam != null and is_instance_valid(_prev_cam) and not _prev_cam.current:
		_prev_cam.current = true
		_prev_cam.make_current()
	_prev_cam = null


func _update_camera_along_curve(t: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		return
	var pos: Vector3
	if _cam_use_mid:
		var u := 1.0 - t
		pos = (u * u) * _cam_start + (2.0 * u * t) * _cam_mid + (t * t) * _cam_end
	else:
		pos = _cam_start.lerp(_cam_end, t)
	if pos.distance_squared_to(_cam_target) < 0.0025:
		pos += Vector3(0.0, 0.2, 0.8)
	_cam.global_transform = Transform3D(Basis.IDENTITY, pos).looking_at(_cam_target, Vector3.UP)


func _setup_closeup_arc_camera(
	mid: Vector3,
	pair_dir_xz: Vector2,
	side_dist: float,
	front_bias: float,
	height_ofs: float,
	arc_span: float
) -> void:
	var dir3 := Vector3(pair_dir_xz.x, 0.0, pair_dir_xz.y).normalized()
	var side_r := Vector3(-dir3.z, 0.0, dir3.x)
	var cand_r := mid + side_r * side_dist + dir3 * front_bias + Vector3(0.0, height_ofs, 0.0)
	var cand_l := mid - side_r * side_dist + dir3 * front_bias + Vector3(0.0, height_ofs, 0.0)
	var safe_r := _resolve_wall_safe_cam_pos(mid, cand_r)
	var safe_l := _resolve_wall_safe_cam_pos(mid, cand_l)
	var use_side := side_r
	var base_cam := safe_r
	if safe_l.distance_squared_to(mid) > safe_r.distance_squared_to(mid) + 0.08:
		use_side = -side_r
		base_cam = safe_l
	var tangent := use_side.cross(Vector3.UP).normalized()
	_cam_start = _resolve_wall_safe_cam_pos(mid, base_cam - tangent * (arc_span * 0.5))
	_cam_end = _resolve_wall_safe_cam_pos(mid, base_cam + tangent * (arc_span * 0.5) + Vector3(0.0, -0.04, 0.0))
	_cam_target = mid
	_cam_use_mid = false


func _resolve_wall_safe_cam_pos(from_pos: Vector3, desired_pos: Vector3) -> Vector3:
	return _resolve_wall_safe_cam_pos_min(from_pos, desired_pos, 0.55)


func _resolve_wall_safe_cam_pos_min(from_pos: Vector3, desired_pos: Vector3, min_dist: float) -> Vector3:
	if _ray_query == null or _player == null or not is_instance_valid(_player):
		return desired_pos
	var w3d := _player.get_world_3d()
	if w3d == null:
		return desired_pos
	var space := w3d.direct_space_state
	if space == null:
		return desired_pos
	_ray_query.from = from_pos
	_ray_query.to = desired_pos
	_ray_query.collision_mask = 1
	_ray_query.hit_from_inside = false
	var hit := space.intersect_ray(_ray_query)
	if hit.is_empty():
		return desired_pos
	var hit_p: Vector3 = hit["position"] as Vector3
	var to_cam := desired_pos - from_pos
	var dist := to_cam.length()
	if dist < 0.001:
		return desired_pos
	var dir_n := to_cam / dist
	var hit_dist := hit_p.distance_to(from_pos)
	var wall_safe_d := hit_dist - 0.20
	if wall_safe_d >= min_dist:
		return from_pos + dir_n * wall_safe_d
	# Tight room corner: try slightly higher camera angle to clear desk/chair backrest while keeping >= min_dist
	var high_desired := desired_pos + Vector3(0.0, 0.28, 0.0)
	_ray_query.from = from_pos
	_ray_query.to = high_desired
	var hit_hi := space.intersect_ray(_ray_query)
	if hit_hi.is_empty():
		return high_desired
	var hi_dist := (hit_hi["position"] as Vector3).distance_to(from_pos)
	var hi_safe := hi_dist - 0.18
	if hi_safe >= wall_safe_d:
		var to_hi := high_desired - from_pos
		var hi_len := to_hi.length()
		if hi_len > 0.001:
			return from_pos + (to_hi / hi_len) * clampf(hi_safe, minf(min_dist, maxf(0.45, hi_dist - 0.12)), hi_len)
	return from_pos + dir_n * minf(maxf(0.45, hit_dist - 0.14), maxf(min_dist, wall_safe_d))


func _setup_handshake_shoulder_camera(qt_pos: Vector3, npc_pos: Vector3, focus_y: float, is_lying: bool) -> void:
	var to_npc := Vector3(npc_pos.x - qt_pos.x, 0.0, npc_pos.z - qt_pos.z)
	if to_npc.length_squared() < 0.0004:
		to_npc = Vector3(-sin(_player.rotation.y), 0.0, -cos(_player.rotation.y))
	else:
		to_npc = to_npc.normalized()
	# Commander's right vector: forward x UP = (-dz, 0, dx)
	var qt_right := Vector3(-to_npc.z, 0.0, to_npc.x)
	var mid_t: float = 0.46 if is_lying else 0.50
	var base_y: float = minf(qt_pos.y, npc_pos.y)
	var eff_focus_y: float = 1.18 if is_lying else focus_y
	var mid := Vector3(
		lerpf(qt_pos.x, npc_pos.x, mid_t),
		base_y + eff_focus_y,
		lerpf(qt_pos.z, npc_pos.z, mid_t)
	)

	var r_start_raw: Vector3
	var r_end_raw: Vector3
	var l_start_raw: Vector3
	var l_end_raw: Vector3
	if is_lying:
		# Wider 2.05m 3/4 bedside framing (FOV 48.0, target Y = base_floor_y + 1.18m) keeps full Colonel head + kepi + epaulettes + clasped hands + patient face inside frustum!
		r_start_raw = mid + qt_right * 1.85 - to_npc * 0.85 + Vector3(0.0, 0.30, 0.0)
		r_end_raw = mid + qt_right * 1.98 - to_npc * 0.45 + Vector3(0.0, 0.24, 0.0)
		l_start_raw = mid - qt_right * 1.85 - to_npc * 0.85 + Vector3(0.0, 0.30, 0.0)
		l_end_raw = mid - qt_right * 1.98 - to_npc * 0.45 + Vector3(0.0, 0.24, 0.0)
	else:
		# Prefer right-shoulder 3/4 view (showcases full Colonel kepi, 2 bars + 4 stars epaulette, clasped hands & NPC smile!)
		r_start_raw = mid + qt_right * 1.32 - to_npc * 0.82 + Vector3(0.0, 0.24, 0.0)
		r_end_raw = mid + qt_right * 1.44 - to_npc * 0.42 + Vector3(0.0, 0.16, 0.0)
		l_start_raw = mid - qt_right * 1.32 - to_npc * 0.82 + Vector3(0.0, 0.24, 0.0)
		l_end_raw = mid - qt_right * 1.44 - to_npc * 0.42 + Vector3(0.0, 0.16, 0.0)

	var r_start := _resolve_wall_safe_cam_pos_min(mid, r_start_raw, HANDSHAKE_CAM_MIN_DIST)
	var r_end := _resolve_wall_safe_cam_pos_min(mid, r_end_raw, HANDSHAKE_CAM_MIN_DIST)
	var l_start := _resolve_wall_safe_cam_pos_min(mid, l_start_raw, HANDSHAKE_CAM_MIN_DIST)
	var l_end := _resolve_wall_safe_cam_pos_min(mid, l_end_raw, HANDSHAKE_CAM_MIN_DIST)

	var r_min_d: float = minf(r_start.distance_to(mid), r_end.distance_to(mid))
	var l_min_d: float = minf(l_start.distance_to(mid), l_end.distance_to(mid))
	var prefer_d: float = 1.65 if is_lying else 1.15

	if r_min_d >= prefer_d or r_min_d >= l_min_d - 0.12:
		_cam_start = r_start
		_cam_end = r_end
	else:
		_cam_start = l_start
		_cam_end = l_end
	_cam_target = mid
	_cam_use_mid = false


func _is_spot_horiz_clear_for_actor(
	space: PhysicsDirectSpaceState3D,
	spot: Vector3,
	base_floor_y: float,
	half_extent: float = 0.28
) -> bool:
	_ray_query.collision_mask = 1
	_ray_query.hit_from_inside = true
	for h: float in [0.35, 0.60, 0.95]:
		var y_p: float = base_floor_y + h
		_ray_query.from = Vector3(spot.x - half_extent, y_p, spot.z)
		_ray_query.to = Vector3(spot.x + half_extent, y_p, spot.z)
		if not space.intersect_ray(_ray_query).is_empty():
			_ray_query.hit_from_inside = false
			return false
		_ray_query.from = Vector3(spot.x, y_p, spot.z - half_extent)
		_ray_query.to = Vector3(spot.x, y_p, spot.z + half_extent)
		if not space.intersect_ray(_ray_query).is_empty():
			_ray_query.hit_from_inside = false
			return false
	_ray_query.hit_from_inside = false
	return true


func _resolve_clear_stand_near_stationary_npc(
	p_pos: Vector3,
	npc_pos: Vector3,
	npc_fwd: Vector3,
	desired_dist: float,
	is_bed: bool,
	room_3d: Node3D
) -> Vector3:
	var space: PhysicsDirectSpaceState3D = null
	if _ray_query != null and _player != null and is_instance_valid(_player):
		var w3d := _player.get_world_3d()
		if w3d != null:
			space = w3d.direct_space_state

	var base_floor_y: float = p_pos.y
	if not is_bed and absf(npc_pos.y - p_pos.y) <= 0.25:
		base_floor_y = minf(p_pos.y, npc_pos.y)

	var fwd_2d := Vector2(npc_fwd.x, npc_fwd.z)
	if fwd_2d.length_squared() < 0.0004:
		fwd_2d = Vector2(0.0, -1.0)
	else:
		fwd_2d = fwd_2d.normalized()

	var approach_2d := Vector2(p_pos.x - npc_pos.x, p_pos.z - npc_pos.z)
	var has_approach := approach_2d.length_squared() > 0.01
	if has_approach:
		approach_2d = approach_2d.normalized()

	# Candidate directions:
	# - Bed patient: prefer patient's right bedside (+90 deg from fwd -> local +X), fallback clear left bedside
	# - Seated NPC: STRICTLY forbid standing behind backrest (dot(fwd_2d) < 0.08)! Prioritize intimate front-side angles (+/-1.05, +/-1.30, +/-0.70, 0.0)
	var cand_dirs: Array[Vector2] = []
	if is_bed:
		var bed_right := Vector2(-fwd_2d.y, fwd_2d.x)
		cand_dirs.append(bed_right)
		cand_dirs.append(bed_right.rotated(0.22))
		cand_dirs.append(bed_right.rotated(-0.22))
		cand_dirs.append(-bed_right)
		cand_dirs.append(-bed_right.rotated(0.22))
		cand_dirs.append(-bed_right.rotated(-0.22))
		cand_dirs.append(bed_right.rotated(0.45))
		cand_dirs.append(bed_right.rotated(-0.45))
		if has_approach:
			cand_dirs.append(approach_2d)
	else:
		# Prefer the player's approach side first within each front-side angular tier
		var pref_sgn: float = 1.0
		if has_approach:
			var side_cross: float = fwd_2d.x * approach_2d.y - fwd_2d.y * approach_2d.x
			if side_cross < 0.0:
				pref_sgn = -1.0
		cand_dirs.append(fwd_2d.rotated(pref_sgn * 1.05))
		cand_dirs.append(fwd_2d.rotated(-pref_sgn * 1.05))
		cand_dirs.append(fwd_2d.rotated(pref_sgn * 1.30))
		cand_dirs.append(fwd_2d.rotated(-pref_sgn * 1.30))
		cand_dirs.append(fwd_2d.rotated(pref_sgn * 0.70))
		cand_dirs.append(fwd_2d.rotated(-pref_sgn * 0.70))
		cand_dirs.append(fwd_2d)
		cand_dirs.append(fwd_2d.rotated(pref_sgn * 0.40))
		cand_dirs.append(fwd_2d.rotated(-pref_sgn * 0.40))
		cand_dirs.append(fwd_2d.rotated(pref_sgn * 1.44))
		cand_dirs.append(fwd_2d.rotated(-pref_sgn * 1.44))
		if has_approach and approach_2d.dot(fwd_2d) >= 0.08:
			cand_dirs.append(approach_2d)

	var dists: PackedFloat32Array
	if is_bed:
		dists = PackedFloat32Array([0.90, 0.86, 0.96, 1.04, 1.16, 1.26])
	else:
		dists = PackedFloat32Array([0.88, 0.96, 1.04, 1.10, 0.85])

	if space != null:
		for di in range(dists.size()):
			var d_try: float = dists[di]
			for ci in range(cand_dirs.size()):
				var dir_c: Vector2 = cand_dirs[ci].normalized()
				if not is_bed and dir_c.dot(fwd_2d) < 0.08:
					continue
				var raw_spot := Vector3(npc_pos.x + dir_c.x * d_try, base_floor_y, npc_pos.z + dir_c.y * d_try)
				var spot := _snap_y_to_ground(raw_spot)
				# Strict <= 0.18m floor tolerance blocks climbing onto desks (0.78m), tables (0.49m), chairs (0.50m) & beds (0.54m)!
				if absf(spot.y - base_floor_y) > 0.18:
					continue
				if not _is_standing_spot_clear(space, spot, room_3d):
					continue
				if not _is_spot_horiz_clear_for_actor(space, spot, base_floor_y, 0.28):
					continue
				# Check chest-level line-of-sight so Commander never stands on the other side of a solid wall!
				_ray_query.collision_mask = 1
				_ray_query.hit_from_inside = false
				_ray_query.from = Vector3(spot.x, spot.y + 1.22, spot.z)
				_ray_query.to = Vector3(npc_pos.x, maxf(spot.y + 0.95, npc_pos.y + 0.55), npc_pos.z)
				if not space.intersect_ray(_ray_query).is_empty():
					continue
				var perp := Vector3(-dir_c.y, 0.0, dir_c.x) * 0.22
				if not _is_horizontal_ray_clear_multi_height(space, spot - perp, spot + perp):
					continue
				return spot

		# Tight conference-row fallback (e.g. middle HQ Level-2 chairs spaced 1.0m apart with conference table 0.58m ahead):
		# Probe the clear aisle gap between adjacent chairs (r = 0.54..0.82m, side-front angles +/-1.15..+/-1.48 rad, half_extent = 0.16m)
		# while STRICTLY enforcing dot(fwd_2d) >= 0.08 and floor delta <= 0.18m so Commander NEVER falls back behind backrest!
		if not is_bed:
			var pref_t: float = 1.0
			if has_approach:
				var sc_t: float = fwd_2d.x * approach_2d.y - fwd_2d.y * approach_2d.x
				if sc_t < 0.0:
					pref_t = -1.0
			var tight_angles: PackedFloat32Array = PackedFloat32Array([
				pref_t * 1.15, -pref_t * 1.15,
				pref_t * 1.28, -pref_t * 1.28,
				pref_t * 1.40, -pref_t * 1.40,
				pref_t * 1.48, -pref_t * 1.48,
				pref_t * 1.02, -pref_t * 1.02,
				pref_t * 0.88, -pref_t * 0.88,
			])
			for d_tight: float in [0.58, 0.64, 0.54, 0.72, 0.82]:
				for tai in range(tight_angles.size()):
					var dir_t: Vector2 = fwd_2d.rotated(tight_angles[tai]).normalized()
					if dir_t.dot(fwd_2d) < 0.08:
						continue
					var raw_t := Vector3(npc_pos.x + dir_t.x * d_tight, base_floor_y, npc_pos.z + dir_t.y * d_tight)
					var spot_t := _snap_y_to_ground(raw_t)
					if absf(spot_t.y - base_floor_y) > 0.18:
						continue
					if not _is_standing_spot_clear(space, spot_t, room_3d):
						continue
					if not _is_spot_horiz_clear_for_actor(space, spot_t, base_floor_y, 0.16):
						continue
					_ray_query.collision_mask = 1
					_ray_query.hit_from_inside = false
					_ray_query.from = Vector3(spot_t.x, spot_t.y + 1.22, spot_t.z)
					_ray_query.to = Vector3(npc_pos.x, maxf(spot_t.y + 0.95, npc_pos.y + 0.55), npc_pos.z)
					if not space.intersect_ray(_ray_query).is_empty():
						continue
					return spot_t

			# Wide-corner seated fallback (1.18..1.28m) while STILL enforcing dot(fwd_2d) >= 0.08 & floor <= 0.18m!
			for d_wide: float in [1.18, 1.28]:
				for ci2 in range(cand_dirs.size()):
					var dir_w: Vector2 = cand_dirs[ci2].normalized()
					if dir_w.dot(fwd_2d) < 0.08:
						continue
					var raw_w := Vector3(npc_pos.x + dir_w.x * d_wide, base_floor_y, npc_pos.z + dir_w.y * d_wide)
					var spot_w := _snap_y_to_ground(raw_w)
					if absf(spot_w.y - base_floor_y) > 0.18:
						continue
					if _is_standing_spot_clear(space, spot_w, room_3d) and _is_spot_horiz_clear_for_actor(space, spot_w, base_floor_y, 0.22):
						return spot_w

	# Safe fallback: keep player's own guaranteed-clear standing spot (only if front-side for seated NPCs!)
	if has_approach and (is_bed or approach_2d.dot(fwd_2d) >= 0.08):
		var cur_d := Vector2(p_pos.x - npc_pos.x, p_pos.z - npc_pos.z).length()
		if cur_d > 1.35 and space != null:
			var closer := _snap_y_to_ground(Vector3(npc_pos.x + approach_2d.x * 1.02, base_floor_y, npc_pos.z + approach_2d.y * 1.02))
			if absf(closer.y - base_floor_y) <= 0.18 and _is_standing_spot_clear(space, closer, room_3d) and _is_spot_horiz_clear_for_actor(space, closer, base_floor_y):
				return closer
	return p_pos


func _is_horizontal_ray_clear_multi_height(space: PhysicsDirectSpaceState3D, p_from: Vector3, p_to: Vector3) -> bool:
	_ray_query.collision_mask = 1
	_ray_query.hit_from_inside = true
	# Probe Y = 0.35m (MainSofa 0.39m / MasterDoubleBed 0.46m), Y = 0.46m (TeaTable 0.495m),
	# Y = 0.76m (FamilyDiningTable 0.795m) AND Y = 1.05m (upper counters & internal partition walls!)
	for h: float in [0.35, 0.46, 0.76, 1.05]:
		_ray_query.from = Vector3(p_from.x, p_from.y + h, p_from.z)
		_ray_query.to = Vector3(p_to.x, p_to.y + h, p_to.z)
		if not space.intersect_ray(_ray_query).is_empty():
			_ray_query.hit_from_inside = false
			return false
	_ray_query.hit_from_inside = false
	return true


func _is_standing_spot_clear(space: PhysicsDirectSpaceState3D, spot: Vector3, room_3d: Node3D) -> bool:
	if not _is_world_pos_in_room(spot, room_3d):
		return false
	# Vertical drop probe from Y+1.15 -> Y+0.08 catches ANY tabletop, sofa seat, bed frame, or bench beneath actor!
	_ray_query.collision_mask = 1
	_ray_query.hit_from_inside = true
	_ray_query.from = Vector3(spot.x, spot.y + 1.15, spot.z)
	_ray_query.to = Vector3(spot.x, spot.y + 0.08, spot.z)
	if not space.intersect_ray(_ray_query).is_empty():
		_ray_query.hit_from_inside = false
		return false
	_ray_query.hit_from_inside = false
	return true


func _is_pair_direction_clear(
	space: PhysicsDirectSpaceState3D,
	anchor: Vector3,
	dir: Vector2,
	spacing: float,
	extra_buf: float,
	room_3d: Node3D
) -> bool:
	var partner := anchor + Vector3(dir.x, 0.0, dir.y) * spacing
	var probe_end := anchor + Vector3(dir.x, 0.0, dir.y) * (spacing + extra_buf)
	if not _is_standing_spot_clear(space, partner, room_3d):
		return false
	if not _is_horizontal_ray_clear_multi_height(space, anchor, probe_end):
		return false
	# Check compact +/-0.20m shoulder clearance around partner spot so arms/legs never clip adjacent furniture edge
	var perp := Vector3(-dir.y, 0.0, dir.x) * 0.20
	if not _is_horizontal_ray_clear_multi_height(space, partner - perp, partner + perp):
		return false
	return true


func _pick_clear_pair_direction(
	anchor: Vector3,
	preferred_dir: Vector2,
	probe_dist: float,
	room_3d: Node3D = null
) -> Vector2:
	if _ray_query == null or _player == null or not is_instance_valid(_player):
		return preferred_dir
	var w3d := _player.get_world_3d()
	if w3d == null:
		return preferred_dir
	var space := w3d.direct_space_state
	if space == null:
		return preferred_dir
	var angles: PackedFloat32Array = PackedFloat32Array([
		0.0, PI * 0.25, -PI * 0.25, PI * 0.5, -PI * 0.5, PI * 0.75, -PI * 0.75, PI
	])
	for i in range(angles.size()):
		var d := preferred_dir.rotated(angles[i]).normalized()
		var target_end := anchor + Vector3(d.x, 0.0, d.y) * probe_dist
		if not _is_world_pos_in_room(target_end, room_3d):
			continue
		if _is_horizontal_ray_clear_multi_height(space, anchor, target_end):
			return d
	return preferred_dir


func _resolve_clear_pair_positions(
	p_pos: Vector3,
	target_raw: Vector3,
	target_fwd: Vector3,
	spacing: float,
	prefer_player_anchor: bool,
	room_3d: Node3D
) -> Dictionary:
	var base_y := p_pos.y
	if not prefer_player_anchor and absf(p_pos.y - target_raw.y) < 0.45:
		base_y = minf(p_pos.y, target_raw.y)

	var pref_from_target := Vector2(p_pos.x - target_raw.x, p_pos.z - target_raw.z)
	if pref_from_target.length_squared() < 0.0004:
		pref_from_target = Vector2(target_fwd.x, target_fwd.z)
	if pref_from_target.length_squared() < 0.0004:
		pref_from_target = Vector2(0.0, 1.0)
	else:
		pref_from_target = pref_from_target.normalized()
	var pref_from_player := -pref_from_target

	var space: PhysicsDirectSpaceState3D = null
	if _ray_query != null and _player != null and is_instance_valid(_player):
		var w3d := _player.get_world_3d()
		if w3d != null:
			space = w3d.direct_space_state

	var p_anchor := _clamp_world_pos_to_room(Vector3(p_pos.x, p_pos.y, p_pos.z), room_3d)
	var t_anchor := _clamp_world_pos_to_room(Vector3(target_raw.x, base_y, target_raw.z), room_3d)

	var angles: PackedFloat32Array = PackedFloat32Array([
		0.0, PI * 0.25, -PI * 0.25, PI * 0.5, -PI * 0.5, PI * 0.75, -PI * 0.75, PI
	])

	if space != null:
		# 1. Seated/sleeping NPC (or target clipped inside furniture): anchor on player's guaranteed-clear standing spot!
		var try_player_first := prefer_player_anchor or (not _is_standing_spot_clear(space, t_anchor, room_3d))
		if try_player_first:
			for buf: float in [0.28, 0.12]:
				for i in range(angles.size()):
					var d_out := pref_from_player.rotated(angles[i]).normalized()
					if _is_pair_direction_clear(space, p_anchor, d_out, spacing, buf, room_3d):
						return {
							"qt_pos": p_anchor,
							"other_pos": p_anchor + Vector3(d_out.x, 0.0, d_out.y) * spacing,
							"dir_xz": -d_out,
						}
		else:
			# 2. Standing target on clear floor: keep target anchored and place player at exact spacing D in clear direction!
			for buf: float in [0.28, 0.14]:
				for i in range(angles.size()):
					var d_qt := pref_from_target.rotated(angles[i]).normalized()
					if _is_pair_direction_clear(space, t_anchor, d_qt, spacing, buf, room_3d):
						return {
							"qt_pos": t_anchor + Vector3(d_qt.x, 0.0, d_qt.y) * spacing,
							"other_pos": t_anchor,
							"dir_xz": d_qt,
						}
			# Fallback if target was cramped in a tight corner: re-anchor on player's clear standing spot!
			if absf(p_pos.y - target_raw.y) <= 0.45:
				for buf: float in [0.28, 0.12]:
					for i in range(angles.size()):
						var d_out := pref_from_player.rotated(angles[i]).normalized()
						if _is_pair_direction_clear(space, p_anchor, d_out, spacing, buf, room_3d):
							return {
								"qt_pos": p_anchor,
								"other_pos": p_anchor + Vector3(d_out.x, 0.0, d_out.y) * spacing,
								"dir_xz": -d_out,
							}

	# Final deterministic fallback preserving exact spacing D inside room bounds
	var fallback_anchor := p_anchor if prefer_player_anchor else t_anchor
	var fallback_pref := pref_from_player if prefer_player_anchor else pref_from_target
	var best_dir := _pick_clear_pair_direction(fallback_anchor, fallback_pref, spacing + 0.24, room_3d)
	var end_pos := _clamp_world_pos_to_room(fallback_anchor + Vector3(best_dir.x, 0.0, best_dir.y) * spacing, room_3d)
	var sep := Vector2(end_pos.x - fallback_anchor.x, end_pos.z - fallback_anchor.z)
	if sep.length() < spacing * 0.92:
		# Pull anchor back along best_dir so rigid pair distance D is strictly preserved!
		fallback_anchor = end_pos - Vector3(best_dir.x, 0.0, best_dir.y) * spacing
	elif sep.length_squared() > 0.0001:
		best_dir = sep.normalized()
		end_pos = fallback_anchor + Vector3(best_dir.x, 0.0, best_dir.y) * spacing
	if prefer_player_anchor:
		return {"qt_pos": fallback_anchor, "other_pos": end_pos, "dir_xz": -best_dir}
	return {"qt_pos": end_pos, "other_pos": fallback_anchor, "dir_xz": best_dir}


func _is_world_pos_in_room(world_pos: Vector3, room_3d: Node3D) -> bool:
	if not _is_indoor_scene or room_3d == null or not is_instance_valid(room_3d):
		return true
	if InteriorManager != null and InteriorManager.current_building_id != "commander_home":
		return true
	var loc := room_3d.to_local(world_pos)
	return absf(loc.x) <= ROOM_SAFE_HALF_X and absf(loc.z) <= ROOM_SAFE_HALF_Z


func _clamp_world_pos_to_room(world_pos: Vector3, room_3d: Node3D) -> Vector3:
	if not _is_indoor_scene or room_3d == null or not is_instance_valid(room_3d):
		return world_pos
	if InteriorManager != null and InteriorManager.current_building_id != "commander_home":
		return world_pos
	var loc := room_3d.to_local(world_pos)
	loc.x = clampf(loc.x, -ROOM_SAFE_HALF_X, ROOM_SAFE_HALF_X)
	loc.z = clampf(loc.z, -ROOM_SAFE_HALF_Z, ROOM_SAFE_HALF_Z)
	return room_3d.to_global(loc)


func _snap_y_to_ground(world_pos: Vector3) -> Vector3:
	if _ray_query == null or _player == null or not is_instance_valid(_player):
		return world_pos
	var w3d := _player.get_world_3d()
	if w3d == null:
		return world_pos
	var space := w3d.direct_space_state
	if space == null:
		return world_pos
	_ray_query.from = Vector3(world_pos.x, world_pos.y + 1.10, world_pos.z)
	_ray_query.to = Vector3(world_pos.x, world_pos.y - 1.50, world_pos.z)
	_ray_query.collision_mask = 1
	_ray_query.hit_from_inside = false
	var hit := space.intersect_ray(_ray_query)
	if not hit.is_empty():
		var hp: Vector3 = hit["position"] as Vector3
		return Vector3(world_pos.x, hp.y, world_pos.z)
	return world_pos


func _room_to_world(room_3d: Node3D, local_pos: Vector3) -> Vector3:
	if room_3d != null and is_instance_valid(room_3d):
		return room_3d.to_global(local_pos)
	return Vector3(0.0, -180.0, 0.0) + local_pos


func _resolve_active_room(room: Node) -> Node3D:
	if room is Node3D and is_instance_valid(room):
		return room as Node3D
	if InteriorManager != null and InteriorManager.current_room != null and is_instance_valid(InteriorManager.current_room):
		return InteriorManager.current_room
	return null


func _sync_actors_visual_layer() -> void:
	if not _used_live_layer2:
		return
	if _player != null and is_instance_valid(_player):
		var av := _player.get_node_or_null("AvatarRoot")
		if av != null:
			_set_visual_layers_recursive(av, 2)
	if _active_npc != null and is_instance_valid(_active_npc):
		_set_visual_layers_recursive(_active_npc, 2)
	if _active_wife_npc != null and is_instance_valid(_active_wife_npc):
		_set_visual_layers_recursive(_active_wife_npc, 2)
	for m_npc in _manual_staged_npcs:
		if m_npc != null and is_instance_valid(m_npc):
			_set_visual_layers_recursive(m_npc, 2)
	if _active_dog != null and is_instance_valid(_active_dog):
		if _active_dog.has_method("set_visual_layer_recursive"):
			_active_dog.call("set_visual_layer_recursive", 2)
		else:
			_set_visual_layers_recursive(_active_dog, 2)


func _set_visual_layers_recursive(node: Node, layer_mask: int) -> void:
	if node == null or not is_instance_valid(node) or node is SubViewport:
		return
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layer_mask
	for c: Node in node.get_children():
		_set_visual_layers_recursive(c, layer_mask)


# ==============================================================================
# ACTOR POSE, DIALOGUE, BOND & ROOM HELPERS
# ==============================================================================

func _enter_player_scene_pose(world_pos: Vector3, yaw: float, pose_name: String, prop_name: String, seat_h: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.has_method("enter_family_scene"):
		_player.call("enter_family_scene", world_pos, yaw, pose_name, prop_name, seat_h)
	elif _player.has_method("enter_sit_chill"):
		_player.call("enter_sit_chill", world_pos, yaw, seat_h, pose_name, prop_name)
	else:
		_player.global_position = world_pos
		_player.rotation.y = yaw


func _enter_npc_scene_pose(npc: Node3D, world_pos: Vector3, yaw: float, pose_name: String) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	if npc.has_method("clear_speech_bubble"):
		npc.call("clear_speech_bubble")
	if npc.has_method("enter_family_scene_pose"):
		npc.call("enter_family_scene_pose", world_pos, yaw, pose_name)
	else:
		npc.global_position = world_pos
		npc.rotation.y = yaw


func _exit_npc_scene_pose(npc: Node3D) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	if npc.has_method("exit_family_scene_pose"):
		npc.call("exit_family_scene_pose")


func _find_family_npc(target_id: String) -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	for n: Node in tree.get_nodes_in_group("island_npcs"):
		if n is Node3D and is_instance_valid(n) and str(n.get("npc_id")) == target_id:
			return n as Node3D
	return null


func _fallback_stage_family_for_dinner(room_3d: Node3D) -> void:
	var seats: Array[Array] = [
		["fam_wife", Vector3(-8.85, 0.0, 3.60), PI],
		["fam_son", Vector3(-7.85, 0.0, 3.60), PI],
		["fam_daughter", Vector3(-7.85, 0.0, 5.30), 0.0],
	]
	for s in seats:
		var npc := _find_family_npc(str(s[0]))
		if npc != null and bool(npc.get("_staged_indoors")):
			var wpos := _room_to_world(room_3d, s[1] as Vector3)
			_enter_npc_scene_pose(npc, wpos, float(s[2]), "eat_meal")
			_manual_staged_npcs.append(npc)


func _get_room_indoor_dog(room_3d: Node3D) -> Node3D:
	if room_3d != null and is_instance_valid(room_3d) and room_3d.has_method("get_indoor_pet_dog"):
		var d: Variant = room_3d.call("get_indoor_pet_dog")
		if d is Node3D and is_instance_valid(d):
			return d as Node3D
	return null


func _get_dog_name(dog: Node3D) -> String:
	if dog != null and is_instance_valid(dog):
		var dn: Variant = dog.get("dog_name")
		if dn != null and not str(dn).is_empty():
			return str(dn)
	return "Vàng"


func _set_room_bedroom_dim(dim_ratio: float) -> void:
	if _active_room != null and is_instance_valid(_active_room) and _active_room.has_method("set_bedroom_sleep_lighting"):
		_active_room.call("set_bedroom_sleep_lighting", clampf(dim_ratio, 0.0, 1.0))


func _set_fade_alpha(alpha_val: float) -> void:
	if _fade_rect == null:
		return
	var a := clampf(alpha_val, 0.0, 1.0)
	_fade_rect.color.a = a
	_fade_rect.visible = (a > 0.002)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP if a > 0.05 else Control.MOUSE_FILTER_IGNORE


func _set_dialogue_turn(idx: int) -> void:
	if idx < 0 or idx >= _cur_lines.size():
		return
	_turn_idx = idx
	var entry: Variant = _cur_lines[idx]
	if entry is Array and (entry as Array).size() >= 2:
		if _lbl_speaker != null:
			_lbl_speaker.text = str((entry as Array)[0])
		if _lbl_line != null:
			_lbl_line.text = str((entry as Array)[1])
	if _icon_rect != null and UIIcons != null and UIIcons.has_method("get_icon"):
		var tint := Color(1.0, 0.86, 0.44)
		if _cur_icon_id == "hug" or _cur_icon_id == "heart":
			tint = Color(1.0, 0.62, 0.68)
		elif _cur_icon_id == "sleep":
			tint = Color(0.68, 0.84, 1.0)
		elif _cur_icon_id == "dog":
			tint = Color(0.98, 0.82, 0.48)
		_icon_rect.texture = UIIcons.call("get_icon", _cur_icon_id, tint) as Texture2D


func _add_family_bond(delta_val: float) -> void:
	if GameState == null or absf(delta_val) < 0.001:
		return
	if GameState.has_method("add_family_bond"):
		GameState.call("add_family_bond", delta_val)
	elif GameState.get("family_bond") != null:
		GameState.set("family_bond", clampf(float(GameState.get("family_bond")) + delta_val, 0.0, 100.0))
		if GameState.has_signal("commander_stats_changed"):
			GameState.commander_stats_changed.emit()


func _add_pet_dog_bond(delta_val: float) -> void:
	if GameState == null or absf(delta_val) < 0.001:
		return
	if GameState.has_method("add_pet_dog_bond"):
		GameState.call("add_pet_dog_bond", delta_val)
	elif GameState.get("pet_dog_bond") != null:
		GameState.set("pet_dog_bond", clampf(float(GameState.get("pet_dog_bond")) + delta_val, 0.0, 100.0))
		if GameState.has_signal("commander_stats_changed"):
			GameState.commander_stats_changed.emit()


func _show_hud_toast(msg: String, duration: float, icon_id: String) -> void:
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("show_toast"):
		_hud.call("show_toast", msg, duration, icon_id, "family")


# ==============================================================================
# V12.0.0 HANDSHAKE CONTEXT & IDENTITY HELPERS
# ==============================================================================

func _safe_str_prop(obj: Object, prop_name: String) -> String:
	if obj == null or not is_instance_valid(obj):
		return ""
	var v: Variant = obj.get(prop_name)
	return str(v) if v != null else ""


func _safe_bool_prop(obj: Object, prop_name: String, default_val: bool = false) -> bool:
	if obj == null or not is_instance_valid(obj):
		return default_val
	var v: Variant = obj.get(prop_name)
	return bool(v) if v != null else default_val


func _safe_int_prop(obj: Object, prop_name: String, default_val: int = 0) -> int:
	if obj == null or not is_instance_valid(obj):
		return default_val
	var v: Variant = obj.get(prop_name)
	return int(v) if v != null else default_val


func _safe_float_prop(obj: Object, prop_name: String, default_val: float = 0.0) -> float:
	if obj == null or not is_instance_valid(obj):
		return default_val
	var v: Variant = obj.get(prop_name)
	return float(v) if v != null else default_val


func _is_npc_child(npc: Node3D) -> bool:
	if npc == null or not is_instance_valid(npc):
		return false
	if _safe_bool_prop(npc, "is_child"):
		return true
	return _safe_str_prop(npc, "body_type") == "child"


func _is_npc_wife(npc: Node3D) -> bool:
	if npc == null or not is_instance_valid(npc):
		return false
	return _safe_str_prop(npc, "npc_id") == "fam_wife"


func _is_npc_lying_in_bed(npc: Node3D) -> bool:
	if npc == null or not is_instance_valid(npc):
		return false
	var nm_lo: String = npc.name.to_lower()
	if nm_lo.contains("sar_patient") or nm_lo.contains("sarpatient") or _safe_bool_prop(npc, "is_sar_patient") or _safe_bool_prop(npc, "is_bed_patient"):
		return true
	var cur_anim: String = _safe_str_prop(npc, "_current_anim").to_lower()
	if cur_anim.begins_with("sleep_") or cur_anim == "bed_rest" or cur_anim == "bed_handshake":
		return true
	var act_prop: String = _safe_str_prop(npc, "action").to_lower()
	if act_prop.begins_with("sleep_") or act_prop == "bed_rest" or act_prop == "bed_handshake":
		return true
	var staged: bool = _safe_bool_prop(npc, "_staged_indoors")
	if staged and _safe_int_prop(npc, "_indoor_move_state", 0) == 0:
		var in_act: String = _safe_str_prop(npc, "_indoor_slot_activity").to_lower()
		var in_slot: String = _safe_str_prop(npc, "_indoor_current_slot_name").to_lower()
		if in_act.begins_with("sleep_") or in_act == "bed_rest" or in_slot.contains("bed") or in_slot == "exam_patient":
			return true
	return false


func _is_seated_action_str(act: String) -> bool:
	if act.is_empty():
		return false
	if HumanoidRigHelper.is_seated_activity(act):
		return true
	var lo: String = act.to_lower()
	if lo == "read_tactical_map":
		return false
	return (
		lo.contains("sit")
		or lo.contains("study")
		or lo.contains("eat")
		or lo.contains("drink")
		or lo.contains("type")
		or lo.contains("read")
		or lo.contains("steer")
	)


func _is_npc_seated(npc: Node3D) -> bool:
	if npc == null or not is_instance_valid(npc):
		return false
	if _is_npc_lying_in_bed(npc):
		return false
	if _safe_bool_prop(npc, "_reflex_seated"):
		return true
	var staged: bool = _safe_bool_prop(npc, "_staged_indoors")
	var slot_seated: bool = _safe_bool_prop(npc, "_current_slot_is_seated")
	if staged:
		if _safe_int_prop(npc, "_indoor_move_state", 0) == 0:
			if slot_seated:
				return true
			if _is_seated_action_str(_safe_str_prop(npc, "_indoor_slot_activity")):
				return true
	else:
		var spd: float = _safe_float_prop(npc, "_moving_speed", 0.0)
		if slot_seated and spd <= 0.25:
			var gp_v: Variant = npc.get("goal_pos")
			if gp_v is Vector3:
				if npc.global_position.distance_squared_to(gp_v as Vector3) <= 1.65 * 1.65:
					return true
			else:
				return true
	if _is_seated_action_str(_safe_str_prop(npc, "_current_anim")):
		return true
	if _is_seated_action_str(_safe_str_prop(npc, "action")):
		return true
	return false


func _get_commander_titled_name() -> String:
	if GameState != null:
		if GameState.has_method("get_commander_titled_name"):
			var titled: String = str(GameState.call("get_commander_titled_name")).strip_edges()
			if not titled.is_empty():
				return titled
		var cname: String = str(GameState.commander_name).strip_edges()
		if not cname.is_empty():
			return "Đại tá %s" % cname
	return "Đại tá Quốc Thông"


func _get_npc_display_name(npc: Node3D) -> String:
	if npc != null and is_instance_valid(npc):
		for key_name: String in ["display_name", "npc_name", "patient_name"]:
			var s: String = _safe_str_prop(npc, key_name).strip_edges()
			if not s.is_empty():
				return s
		var nm_lo: String = npc.name.to_lower()
		if (nm_lo.contains("sarpatient") or nm_lo.contains("sar_patient")) and _active_room != null and is_instance_valid(_active_room):
			var info_v: Variant = _active_room.get("_sar_patient_info")
			if info_v is Dictionary:
				var pname: String = str((info_v as Dictionary).get("name", "")).strip_edges()
				if not pname.is_empty():
					return "Ngư dân %s" % pname
			return "Ngư dân vừa cứu hộ"
		if not npc.name.is_empty():
			return npc.name
	return "Đồng chí"


# ==============================================================================
# V15.0.0 INTERACTIVE DINNER & EVENING HOME MOMENT HELPERS
# ==============================================================================

func _build_dinner_lines_from_script(script: Dictionary) -> Array:
	var lines: Array = []
	var raw_lines_v: Variant = script.get("lines", null)
	if raw_lines_v is Array and not (raw_lines_v as Array).is_empty():
		for item in (raw_lines_v as Array):
			if item is Array and (item as Array).size() >= 2:
				lines.append([str((item as Array)[0]), str((item as Array)[1])])
			elif item is Dictionary:
				var d := item as Dictionary
				var spk := str(d.get("speaker", "Phương Anh")).strip_edges()
				var txt := str(d.get("text", d.get("line", ""))).strip_edges()
				if not txt.is_empty():
					lines.append([spk if not spk.is_empty() else "Phương Anh", txt])
		if not lines.is_empty():
			return lines

	var open_spk: String = str(script.get("opening_speaker", "Phương Anh")).strip_edges()
	if open_spk.is_empty():
		open_spk = "Phương Anh"
	var open_line: String = str(script.get("opening_line", script.get("wife_line", ""))).strip_edges()
	var kids_line: String = str(script.get("kids_line", "")).strip_edges()
	if not open_line.is_empty():
		lines.append([open_spk, open_line])
	if not kids_line.is_empty():
		lines.append(["Quốc Minh - Minh Anh", kids_line])
	if not lines.is_empty():
		var closing: String = str(script.get("closing_line", "Bữa cơm gia đình giữa Trường Sa thật ấm cúng, chúc cả nhà mình luôn bình an!")).strip_edges()
		if not closing.is_empty():
			lines.append(["Quốc Thông", closing])
	return lines


func _emit_pending_interactive_dinner() -> void:
	if _dinner_interactive_emitted or _pending_dinner_script.is_empty():
		return
	var script_copy: Dictionary = _pending_dinner_script.duplicate(true)
	_pending_dinner_script.clear()
	_dinner_interactive_emitted = true
	if GameState != null:
		_last_interactive_dinner_day = GameState.day_count
	interactive_dinner_requested.emit(script_copy)


func _gently_frame_home_moment(focus_pos: Vector3, smile_npc_ids: Array[String], with_tea_prop: bool) -> void:
	if _player != null and is_instance_valid(_player) and not _safe_bool_prop(_player, "is_sitting_chill"):
		var dx: float = focus_pos.x - _player.global_position.x
		var dz: float = focus_pos.z - _player.global_position.z
		var dist_xz: float = sqrt(dx * dx + dz * dz)
		# Never hard-lock camera or jolt player when already standing close
		if dist_xz > 1.10 and dist_xz <= 5.50:
			var want_yaw: float = atan2(-dx, -dz)
			var yaw_diff: float = wrapf(want_yaw - _player.rotation.y, -PI, PI)
			if absf(yaw_diff) > 0.45:
				_player.rotation.y = wrapf(_player.rotation.y + yaw_diff * 0.55, -PI, PI)
		if with_tea_prop and _player.has_method("start_sit_tea"):
			_player.call("start_sit_tea", 4.0)

	for nid: String in smile_npc_ids:
		var npc := _find_family_npc(nid)
		if npc != null and is_instance_valid(npc) and _safe_bool_prop(npc, "_staged_indoors"):
			if npc.global_position.distance_squared_to(focus_pos) <= 36.0:
				var rig_v: Variant = npc.get("_rig")
				if rig_v is Dictionary and not (rig_v as Dictionary).is_empty():
					HumanoidRigHelper.set_face_expression(rig_v as Dictionary, 0.0, 1)

	if AudioManager != null and AudioManager.has_method("play_family_affection_chime"):
		AudioManager.call("play_family_affection_chime")
