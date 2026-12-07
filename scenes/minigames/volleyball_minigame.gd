extends Node3D
class_name VolleyballMinigame

## V3.0.0 Interactive 3v3 Volleyball Mini-Game (`scenes/minigames/volleyball_minigame.gd`)
## - Metal iOS 60 FPS Guardrails: 0 dynamic lights, cast_shadow = OFF on match players/ball/trail,
##   zero runtime allocations in _process(), 16-bit PCM procedural SFX (0 MB assets, 0 ObjectDB leaks).
## - 3v3 Court Match at Truong Sa Volleyball Court (-240.0, 2.52, -203.0), First-to-5 Set Format (45-60s):
##   * Team Thu Truong (West, facing East yaw = -PI/2): Live Thu Truong player avatar (3rd-person) + 2 Navy Teammates
##   * Team Lu Doan 147 (East, facing West yaw = +PI/2): 3 Brigade 147 Marine Opponents
## - True 3D parabolic ball arcs, animated jump-spikes, glowing 6-sphere golden-cyan spike trail,
##   ground contact shadow disc, broadcast Camera3D, Safe-Area Landscape HUD & Shrinking Timing Ring.

signal minigame_started()
signal minigame_finished(summary: Dictionary)

const DEFAULT_COURT_CENTER := Vector3(-240.0, 2.52, -203.0)
const TARGET_SCORE: int = 5
const BALL_RADIUS: float = 0.15
const TRAIL_COUNT: int = 6
const SAMPLE_RATE: int = 22050

# Relative court offsets (Net along local X = 0, top Y ~ +2.48m above court_center.y)
const PLAYER_SLOT_OFFSET := Vector3(-3.2, 0.0, 0.0) # (-243.2, 2.52, -203.0)
const TEAMMATE_OFFSETS: Array[Vector3] = [
	Vector3(-4.4, 0.0, -2.6), # Navy Teammate 1 (North-West Setter)
	Vector3(-5.8, 0.0, 2.4),  # Navy Teammate 2 (South-West Defender)
]
const OPPONENT_OFFSETS: Array[Vector3] = [
	Vector3(3.2, 0.0, -2.4),  # Marine Opponent 1 (Front-North)
	Vector3(5.8, 0.0, 0.0),   # Marine Opponent 2 (Back-Center Server)
	Vector3(3.2, 0.0, 2.4),   # Marine Opponent 3 (Front-South)
]

# Elevated scenic broadcast camera angled behind-and-above Team Thu Truong
const CAM_OFFSET := Vector3(-11.5, 4.28, 7.5)    # Default -> (-251.5, 6.80, -195.5)
const CAM_LOOK_OFFSET := Vector3(1.5, 1.08, 0.0) # Default -> (-238.5, 3.60, -203.0)

# Shrinking Timing Ring calibration (u in [0..1] along incoming flight toward Thu Truong)
const TARGET_U: float = 0.78
const PERFECT_HALF_WINDOW: float = 0.085
const GOOD_HALF_WINDOW: float = 0.195
const EARLY_MISS_MIN_U: float = 0.08

const TEAMMATE_APPEARANCES: Array[Dictionary] = [
	{
		"skin_tone": "medium",
		"uniform_style": "sailor_stripe",
		"shirt": Color.WHITE,
		"trousers": Color(0.10, 0.22, 0.42),
		"shoes": Color(0.92, 0.94, 0.96),
		"hair": Color(0.09, 0.08, 0.08),
		"accent": Color(0.14, 0.30, 0.56),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
	},
	{
		"skin_tone": "tanned",
		"uniform_style": "sailor_stripe",
		"shirt": Color.WHITE,
		"trousers": Color(0.12, 0.26, 0.46),
		"shoes": Color(0.90, 0.92, 0.95),
		"hair": Color(0.08, 0.07, 0.07),
		"accent": Color(0.16, 0.34, 0.60),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
	},
]

const OPPONENT_APPEARANCES: Array[Dictionary] = [
	{
		"skin_tone": "tanned",
		"uniform_style": "marine_camo",
		"shirt": Color(0.24, 0.36, 0.20),
		"trousers": Color(0.18, 0.28, 0.16),
		"shoes": Color(0.16, 0.18, 0.15),
		"hair": Color(0.08, 0.07, 0.07),
		"accent": Color(0.32, 0.40, 0.22),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
	},
	{
		"skin_tone": "deep",
		"uniform_style": "marine_camo",
		"shirt": Color(0.22, 0.34, 0.19),
		"trousers": Color(0.16, 0.26, 0.15),
		"shoes": Color(0.15, 0.17, 0.14),
		"hair": Color(0.07, 0.07, 0.07),
		"accent": Color(0.30, 0.38, 0.20),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
	},
	{
		"skin_tone": "medium",
		"uniform_style": "marine_camo",
		"shirt": Color(0.26, 0.38, 0.22),
		"trousers": Color(0.20, 0.30, 0.17),
		"shoes": Color(0.17, 0.19, 0.16),
		"hair": Color(0.09, 0.08, 0.08),
		"accent": Color(0.34, 0.42, 0.24),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
	},
]


## Custom 2D Shrinking Timing Ring ("Vòng Căn Nhịp") Control — zero runtime allocations in _draw()
class TimingRingOverlay extends Control:
	var ring_active: bool = false
	var ring_center: Vector2 = Vector2(640.0, 360.0)
	var current_u: float = 0.0
	var target_u: float = 0.78
	var perfect_half: float = 0.085
	var good_half: float = 0.195
	var pulse_time: float = 0.0
	var ripple_timer: float = 0.0
	var ripple_pos: Vector2 = Vector2(640.0, 360.0)
	var ripple_color: Color = Color(1.0, 0.88, 0.22)

	func trigger_ripple(screen_pos: Vector2, col: Color) -> void:
		ripple_pos = screen_pos
		ripple_color = col
		ripple_timer = 0.42
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		if ripple_timer > 0.0:
			var ru := 1.0 - clampf(ripple_timer / 0.42, 0.0, 1.0)
			var r_exp := lerpf(42.0, 132.0, ru)
			var r_col := Color(ripple_color.r, ripple_color.g, ripple_color.b, (1.0 - ru) * 0.88)
			draw_arc(ripple_pos, r_exp, 0.0, TAU, 40, r_col, lerpf(6.5, 1.5, ru), true)
			draw_arc(ripple_pos, r_exp * 0.72, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, (1.0 - ru) * 0.65), 2.2, true)

		if not ring_active:
			return

		var c := ring_center
		var target_r: float = 46.0
		var max_r: float = 112.0
		var min_r: float = 20.0
		var shrink_r: float
		if current_u <= target_u:
			var frac := clampf(current_u / maxf(target_u, 0.01), 0.0, 1.0)
			shrink_r = lerpf(max_r, target_r, frac)
		else:
			var over := clampf((current_u - target_u) / maxf(1.0 - target_u, 0.01), 0.0, 1.0)
			shrink_r = lerpf(target_r, min_r, over)

		var err := absf(current_u - target_u)
		var in_perfect := err <= perfect_half
		var in_good := (not in_perfect) and (err <= good_half)
		var is_late := current_u > target_u + good_half

		# Soft dark maritime glass disc behind target rings for strong sky/court contrast
		draw_circle(c, 68.0, Color(0.02, 0.08, 0.16, 0.48))

		# Emerald GOOD target band around target_r
		var good_band_col := Color(0.24, 0.94, 0.56, 0.42 if in_good else 0.24)
		draw_arc(c, target_r, 0.0, TAU, 48, good_band_col, 14.0, true)

		# Golden PERFECT target ring
		var pulse := 0.5 + 0.5 * sin(pulse_time * 12.0)
		var gold_col := Color(1.0, 0.90, 0.24, 0.98 if in_perfect else 0.82)
		draw_arc(c, target_r, 0.0, TAU, 48, gold_col, 4.8 if in_perfect else 3.2, true)
		if in_perfect:
			draw_arc(c, target_r + 6.0 + pulse * 3.0, 0.0, TAU, 48, Color(1.0, 0.94, 0.45, 0.55), 2.4, true)
			draw_circle(c, target_r - 2.0, Color(1.0, 0.86, 0.18, 0.18 + pulse * 0.10))

		# Shrinking outer approach ring
		var ring_col := Color(0.76, 0.94, 1.0, 0.94)
		var ring_w := 4.4
		var hint_txt := "CĂN NHỊP"
		var hint_col := Color(0.88, 0.96, 1.0, 0.96)
		if in_perfect:
			ring_col = Color(1.0, 0.92, 0.20, 1.0)
			ring_w = 6.2
			hint_txt = "ĐẬP NGAY!"
			hint_col = Color(1.0, 0.94, 0.34, 1.0)
		elif in_good:
			ring_col = Color(0.30, 0.98, 0.62, 0.98)
			ring_w = 5.2
			hint_txt = "ĐỠ BÓNG!"
			hint_col = Color(0.54, 1.0, 0.76, 1.0)
		elif is_late:
			ring_col = Color(1.0, 0.36, 0.30, 0.95)
			ring_w = 4.6
			hint_txt = "QUÁ MUỘN!"
			hint_col = Color(1.0, 0.52, 0.46, 1.0)

		draw_arc(c, shrink_r, 0.0, TAU, 56, ring_col, ring_w, true)
		# Subtle inner white highlight stroke on shrinking ring
		draw_arc(c, maxf(shrink_r - 2.5, 4.0), 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.55), 1.4, true)

		# Center dot + concise Vietnamese cue
		draw_circle(c, 4.5, gold_col)
		if font != null:
			var fsize := 14 if in_perfect else 13
			var tsize := font.get_string_size(hint_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var tx := c.x - tsize.x * 0.5
			var ty := c.y + target_r + 22.0
			draw_string(font, Vector2(tx + 1.0, ty + 1.0), hint_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.0, 0.0, 0.0, 0.85))
			draw_string(font, Vector2(tx, ty), hint_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, hint_col)


# --- Runtime State ---
var _active: bool = false
var _is_headless: bool = false
var _court_center: Vector3 = DEFAULT_COURT_CENTER
var _player_slot_pos: Vector3 = DEFAULT_COURT_CENTER + PLAYER_SLOT_OFFSET
var _player: Node3D = null
var _living_ai: Node = null
var _prev_camera: Camera3D = null
var _rng := RandomNumberGenerator.new()

# Saved player & LivingIslandAI state restored cleanly on stop_minigame()
var _saved_player_pos: Vector3 = Vector3.ZERO
var _saved_player_rot: Vector3 = Vector3.ZERO
var _saved_player_visible: bool = true
var _saved_player_was_active: bool = true
var _saved_player_tpp: bool = false
var _saved_avatar_visible: bool = false
var _saved_avatar_rot: Vector3 = Vector3.ZERO
var _saved_player_body_shadow: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
var _saved_player_prop: String = "none"
var _player_rig: Dictionary = {}
var _player_avatar_root: Node3D = null

var _saved_ai_vball_active: bool = false
var _paused_court_npcs: Array[Dictionary] = []
var _ai_pause_check_accum: float = 0.0

# 3D Stage & Visual Objects (all cast_shadow = OFF, 0 dynamic lights!)
var _match_stage_root: Node3D = null
var _broadcast_cam: Camera3D = null
var _ball_mesh: MeshInstance3D = null
var _ball_tex: ImageTexture = null
var _ball_mat: StandardMaterial3D = null
var _shadow_disc: MeshInstance3D = null
var _shadow_mat: StandardMaterial3D = null
var _target_ring_3d: MeshInstance3D = null
var _target_ring_mat: StandardMaterial3D = null
var _trail_nodes: Array[MeshInstance3D] = []
var _trail_mats: Array[StandardMaterial3D] = []
var _trail_positions: PackedVector3Array = PackedVector3Array()
var _trail_active: bool = false
var _trail_sample_accum: float = 0.0

# 5 AI Match Players (2 Navy Teammates + 3 Brigade 147 Marine Opponents)
var _ai_players_built: bool = false
var _ai_players: Array[Dictionary] = [] # {holder, rig, team, slot_pos, base_yaw, phase, jump_t, jumping, celeb}

# Player animation state during match
var _player_anim_phase: float = 0.0
var _player_jumping: bool = false
var _player_jump_t: float = 0.0
var _player_celeb_wave: bool = false

# Match & Parabolic Ball State Machine
# States: "INACTIVE", "SERVE_READY", "OPPONENT_TO_TEAMMATE", "PLAYER_WINDOW",
#         "BALL_TO_OPPONENT", "PLAYER_SPIKE", "POINT_CELEBRATION", "MATCH_OVER"
var _match_state: String = "INACTIVE"
var _state_timer: float = 0.0
var _score_player: int = 0
var _score_opponent: int = 0
var _rally_hits: int = 0
var _max_rally: int = 0
var _perfect_count: int = 0
var _good_count: int = 0
var _miss_count: int = 0
var _serve_counter: int = 0
var _last_point_player: bool = true
var _rewards_granted: bool = false
var _last_stamina_reward: float = 0.0
var _last_prestige_reward: float = 0.0
var _last_morale_reward: float = 0.0
var _last_diary_unlocked: String = ""

var _ball_from: Vector3 = Vector3.ZERO
var _ball_to: Vector3 = Vector3.ZERO
var _ball_arc_h: float = 2.4
var _ball_duration: float = 1.45
var _ball_u: float = 0.0
var _ball_pos: Vector3 = Vector3.ZERO
var _ball_spin_speed: float = 5.5
var _active_ai_target_idx: int = -1
var _active_ai_jump_fired: bool = false
var _player_window_is_set: bool = false
var _cam_shake_t: float = 0.0
var _cam_look_smooth: Vector3 = Vector3.ZERO
var _match_elapsed: float = 0.0
var _banner_timer: float = 0.0
var _action_debounce_msec: int = -1000

# Procedural 16-bit PCM Audio Players & Cached Streams (synthesized once in _ready(), nulled in _exit_tree())
var _sfx_hit_player: AudioStreamPlayer = null
var _sfx_whistle_player: AudioStreamPlayer = null
var _sfx_crowd_player: AudioStreamPlayer = null
var _wav_whistle_short: AudioStreamWAV = null
var _wav_whistle_triple: AudioStreamWAV = null
var _wav_crowd_cheer: AudioStreamWAV = null
var _wav_spike_thwack: AudioStreamWAV = null

# Safe-Area Landscape HUD Nodes
var _ui_layer: CanvasLayer = null
var _safe_root: Control = null
var _scoreboard_panel: PanelContainer = null
var _lbl_score_player: Label = null
var _lbl_score_opponent: Label = null
var _status_pill: PanelContainer = null
var _lbl_status: Label = null
var _btn_exit: Button = null
var _banner_panel: PanelContainer = null
var _lbl_banner: Label = null
var _timing_overlay: TimingRingOverlay = null
var _hint_pill: PanelContainer = null
var _btn_action: Button = null
var _result_panel: PanelContainer = null
var _lbl_result_title: Label = null
var _lbl_result_score: Label = null
var _lbl_result_stats: Label = null
var _lbl_result_rewards: Label = null
var _btn_rematch: Button = null
var _btn_result_exit: Button = null

# Cached UI StyleBoxes (zero runtime allocations!)
var _style_scoreboard: StyleBoxFlat = null
var _style_score_badge_p: StyleBoxFlat = null
var _style_score_badge_o: StyleBoxFlat = null
var _style_pill: StyleBoxFlat = null
var _style_btn_exit: StyleBoxFlat = null
var _style_action_idle: StyleBoxFlat = null
var _style_action_good: StyleBoxFlat = null
var _style_action_perfect: StyleBoxFlat = null
var _style_action_pressed: StyleBoxFlat = null
var _style_banner_gold: StyleBoxFlat = null
var _style_banner_good: StyleBoxFlat = null
var _style_banner_miss: StyleBoxFlat = null
var _style_modal: StyleBoxFlat = null
var _style_btn_rematch: StyleBoxFlat = null
var _style_btn_modal_exit: StyleBoxFlat = null
var _current_action_style_mode: int = -1 # 0=idle, 1=good, 2=perfect
var _sfx_initialized: bool = false


func _ready() -> void:
	_rng.seed = 20260303
	_is_headless = (DisplayServer.get_name() == "headless")
	_build_3d_stage()
	_init_ui_styles()
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _ensure_sfx_ready() -> void:
	if _sfx_initialized:
		return
	_sfx_initialized = true
	_build_audio_system()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)

	if _active:
		_cleanup_active_session(false)

	for ap: AudioStreamPlayer in [_sfx_hit_player, _sfx_whistle_player, _sfx_crowd_player]:
		if ap != null and is_instance_valid(ap):
			ap.stop()
			ap.stream = null
	_sfx_hit_player = null
	_sfx_whistle_player = null
	_sfx_crowd_player = null

	_wav_whistle_short = null
	_wav_whistle_triple = null
	_wav_crowd_cheer = null
	_wav_spike_thwack = null
	_sfx_initialized = false

	_trail_nodes.clear()
	_trail_mats.clear()
	_trail_positions.clear()
	_ai_players.clear()
	_paused_court_npcs.clear()
	_player_rig = {}
	_player_avatar_root = null
	_player = null
	_living_ai = null
	_prev_camera = null
	_ball_tex = null
	_ball_mat = null
	_shadow_mat = null
	_target_ring_mat = null
	_style_scoreboard = null
	_style_score_badge_p = null
	_style_score_badge_o = null
	_style_pill = null
	_style_btn_exit = null
	_style_action_idle = null
	_style_action_good = null
	_style_action_perfect = null
	_style_action_pressed = null
	_style_banner_gold = null
	_style_banner_good = null
	_style_banner_miss = null
	_style_modal = null
	_style_btn_rematch = null
	_style_btn_modal_exit = null


# ==============================================================================
# PUBLIC UNIFORM CONTRACT API
# ==============================================================================
func is_active() -> bool:
	return _active


func start_minigame(player: Node3D, context: Dictionary = {}) -> void:
	_ensure_sfx_ready()
	var was_already_active := _active
	var court_v: Variant = context.get("court_center", DEFAULT_COURT_CENTER)
	_court_center = court_v as Vector3 if (court_v is Vector3) else DEFAULT_COURT_CENTER
	_player_slot_pos = _court_center + PLAYER_SLOT_OFFSET

	if not was_already_active:
		_player = player
		_living_ai = _resolve_living_ai(context)
		if GameState != null:
			GameState.minigame_active = true
			GameState.release_mouse_capture()
		var vp := get_viewport()
		if vp != null:
			_prev_camera = vp.get_camera_3d()
		_capture_and_stage_player()
		_pause_living_ai_volleyball()
	else:
		if _player != null and is_instance_valid(_player):
			_player.global_position = _player_slot_pos
			_player.rotation = Vector3(0.0, -PI * 0.5, 0.0)

	_ensure_ai_players_built()
	_position_ai_players_for_court()

	_active = true
	_match_stage_root.visible = true
	_ui_layer.visible = true
	_apply_safe_area()

	_activate_broadcast_camera()
	_reset_match_state()

	if not was_already_active:
		minigame_started.emit()


func stop_minigame() -> void:
	if not _active:
		return
	var summary := _build_summary_dict()
	_cleanup_active_session(true)
	minigame_finished.emit(summary)


# ==============================================================================
# DETERMINISTIC TEST & GAMEPLAY HELPERS
# ==============================================================================
func get_score() -> Vector2i:
	return Vector2i(_score_player, _score_opponent)


func get_match_state() -> String:
	return _match_state


func force_timing_window_ready() -> void:
	if not _active or _match_state == "MATCH_OVER":
		return
	_match_state = "PLAYER_WINDOW"
	_player_window_is_set = true
	_trail_active = false
	_hide_trail()
	_ball_from = _court_center + TEAMMATE_OFFSETS[0] + Vector3(0.0, 1.65, 0.0)
	_ball_to = _player_slot_pos + Vector3(0.0, 1.95, 0.0)
	_ball_arc_h = 2.15
	_ball_duration = 1.40
	_ball_u = TARGET_U
	_ball_spin_speed = 6.5
	_active_ai_target_idx = -1
	_active_ai_jump_fired = false
	_update_ball_parabolic_transform()
	_update_timing_overlay_position()
	_update_status_text("Đồng đội chuyền hai đẹp! Thủ Trưởng đập bóng ngay!")
	_update_action_button_visual()


func trigger_timing_action() -> String:
	if not _active or _match_state != "PLAYER_WINDOW":
		return "IDLE"

	var err := absf(_ball_u - TARGET_U)
	var ring_pos := _timing_overlay.ring_center if _timing_overlay != null else Vector2(640.0, 360.0)

	if err <= PERFECT_HALF_WINDOW:
		_perfect_count += 1
		_rally_hits += 1
		_max_rally = maxi(_max_rally, _rally_hits)
		_launch_player_perfect_spike(ring_pos)
		return "PERFECT"

	if err <= GOOD_HALF_WINDOW:
		_good_count += 1
		_rally_hits += 1
		_max_rally = maxi(_max_rally, _rally_hits)
		_launch_player_good_return(ring_pos)
		return "GOOD"

	if _ball_u >= EARLY_MISS_MIN_U:
		_miss_count += 1
		_handle_player_miss(ring_pos, _ball_u < TARGET_U)
		return "MISS"

	return "IDLE"


# ==============================================================================
# INPUT HANDLING (Consume Space / E / Esc cleanly while active)
# ==============================================================================
func _input(event: InputEvent) -> void:
	if not _active:
		return
	if GameState != null and (GameState.title_screen_open or GameState.tablet_open or GameState.cinematic_playing):
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			if ke.pressed and not ke.echo:
				_play_ui_click()
				stop_minigame()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_SPACE or ke.keycode == KEY_E:
			if ke.pressed and not ke.echo:
				if _match_state == "PLAYER_WINDOW":
					trigger_timing_action()
			get_viewport().set_input_as_handled()


# ==============================================================================
# MATCH LOOP & PARABOLIC 3D PHYSICS (ZERO RUNTIME ALLOCATIONS)
# ==============================================================================
func _process(delta: float) -> void:
	if not _active:
		return
	var dt := minf(delta, 0.05)
	_match_elapsed += dt

	# Keep LivingIslandAI idle volleyball suppressed if 24h schedule crosses 16:15 mid-match
	_ai_pause_check_accum += dt
	if _ai_pause_check_accum >= 0.35:
		_ai_pause_check_accum = 0.0
		_maintain_living_ai_pause()

	# Update feedback banner fade timer
	if _banner_timer > 0.0:
		_banner_timer = maxf(0.0, _banner_timer - dt)
		if _banner_panel != null:
			_banner_panel.visible = (_banner_timer > 0.0)
			if _banner_timer < 0.25:
				_banner_panel.modulate.a = clampf(_banner_timer / 0.25, 0.0, 1.0)
			else:
				_banner_panel.modulate.a = 1.0

	# Update TimingRing ripple animation
	if _timing_overlay != null:
		_timing_overlay.pulse_time = _match_elapsed
		if _timing_overlay.ripple_timer > 0.0:
			_timing_overlay.ripple_timer = maxf(0.0, _timing_overlay.ripple_timer - dt)
			_timing_overlay.queue_redraw()

	# Advance match state machine
	match _match_state:
		"SERVE_READY":
			_tick_serve_ready(dt)
		"OPPONENT_TO_TEAMMATE":
			_tick_opponent_to_teammate(dt)
		"PLAYER_WINDOW":
			_tick_player_window(dt)
		"BALL_TO_OPPONENT":
			_tick_ball_to_opponent(dt)
		"PLAYER_SPIKE":
			_tick_player_spike(dt)
		"POINT_CELEBRATION":
			_tick_point_celebration(dt)
		"MATCH_OVER":
			_tick_match_over(dt)

	# Animate all 6 articulated players (live Thu Truong + 5 AI match rigs)
	_animate_all_players(dt)
	# Update golden-cyan spike trail & subtle broadcast camera framing
	_update_spike_trail(dt)
	_update_broadcast_camera(dt)
	# Update Timing Ring screen projection & action button pulse
	if _match_state == "PLAYER_WINDOW":
		_update_timing_overlay_position()
		_update_action_button_visual()
	else:
		if _timing_overlay != null and _timing_overlay.ring_active:
			_timing_overlay.ring_active = false
			_timing_overlay.queue_redraw()
		_set_action_button_mode(0)


func _reset_match_state() -> void:
	_score_player = 0
	_score_opponent = 0
	_rally_hits = 0
	_max_rally = 0
	_perfect_count = 0
	_good_count = 0
	_miss_count = 0
	_serve_counter = 0
	_last_point_player = true
	_rewards_granted = false
	_last_stamina_reward = 0.0
	_last_prestige_reward = 0.0
	_last_morale_reward = 0.0
	_last_diary_unlocked = ""
	_player_jumping = false
	_player_jump_t = 0.0
	_player_celeb_wave = false
	_trail_active = false
	_hide_trail()
	_banner_timer = 0.0
	if _banner_panel != null:
		_banner_panel.visible = false
	if _result_panel != null:
		_result_panel.visible = false
	if _btn_action != null:
		_btn_action.visible = true
	if _hint_pill != null:
		_hint_pill.visible = true

	for i in range(_ai_players.size()):
		var ap: Dictionary = _ai_players[i]
		ap["jumping"] = false
		ap["jump_t"] = 0.0
		ap["celeb"] = false

	_refresh_scoreboard_ui()
	_begin_serve_ready(0.75)


func _begin_serve_ready(wait_sec: float) -> void:
	_match_state = "SERVE_READY"
	_state_timer = wait_sec
	_rally_hits = 0
	_player_celeb_wave = false
	_trail_active = false
	_hide_trail()
	_set_ball_glow(false)
	if _target_ring_3d != null:
		_target_ring_3d.visible = false

	for i in range(_ai_players.size()):
		_ai_players[i]["celeb"] = false

	# Position ball in Brigade 147 server's hand (East Back-Center, ai index 3)
	var server_pos := _court_center + OPPONENT_OFFSETS[1] + Vector3(-0.35, 1.55, 0.0)
	_ball_pos = server_pos
	_apply_ball_and_shadow_pos()

	var is_match_pt := (_score_player == TARGET_SCORE - 1) or (_score_opponent == TARGET_SCORE - 1)
	if is_match_pt:
		_update_status_text("[MATCH POINT] Trọng tài chuẩn bị thổi còi giao bóng!")
	else:
		_update_status_text("Lữ Đoàn 147 chuẩn bị giao bóng · Sẵn sàng đón nhịp!")


func _tick_serve_ready(dt: float) -> void:
	_state_timer -= dt
	# Gentle ball bounce bob in server's ready stance
	var bob := absf(sin(_match_elapsed * 5.2)) * 0.24
	_ball_pos = _court_center + OPPONENT_OFFSETS[1] + Vector3(-0.35, 1.35 + bob, 0.0)
	_apply_ball_and_shadow_pos(dt)

	if _state_timer <= 0.0:
		_serve_counter += 1
		_play_whistle_short()
		# Trigger server's jump serve (ai index 3 = OPPONENT_OFFSETS[1])
		_trigger_ai_jump(3)
		_play_court_hit_sfx(_ball_pos, false)

		# Alternate crisp direct serves to Thu Truong & 3v3 Teammate High-Set combos!
		var direct_to_player := ((_serve_counter % 2) == 1)
		if direct_to_player:
			_start_incoming_player_window(
				_court_center + OPPONENT_OFFSETS[1] + Vector3(-0.2, 2.25, 0.0),
				false,
				1.52,
				2.35
			)
		else:
			var tm_idx := _serve_counter % 2 # 0 or 1
			_start_opponent_to_teammate(
				_court_center + OPPONENT_OFFSETS[1] + Vector3(-0.2, 2.25, 0.0),
				tm_idx,
				1.18
			)


func _start_opponent_to_teammate(from_pos: Vector3, tm_idx: int, dur: float) -> void:
	_match_state = "OPPONENT_TO_TEAMMATE"
	_active_ai_target_idx = clampi(tm_idx, 0, 1)
	_active_ai_jump_fired = false
	_ball_from = from_pos
	_ball_to = _court_center + TEAMMATE_OFFSETS[_active_ai_target_idx] + Vector3(0.15, 1.68, 0.0)
	_ball_arc_h = 2.35
	_ball_duration = dur
	_ball_u = 0.0
	_ball_spin_speed = 5.4
	_set_ball_glow(false)
	if _target_ring_3d != null:
		_target_ring_3d.visible = false
	_update_status_text("Pha bóng thứ %d · Đồng đội Hải quân băng lên đỡ bước 1!" % (_rally_hits + 1))


func _tick_opponent_to_teammate(dt: float) -> void:
	_ball_u += dt / maxf(_ball_duration, 0.25)
	if not _active_ai_jump_fired and _ball_u >= 0.66:
		_active_ai_jump_fired = true
		_trigger_ai_jump(_active_ai_target_idx)
	_update_ball_parabolic_transform(dt)
	if _ball_u >= 1.0:
		_play_court_hit_sfx(_ball_to, false)
		# Teammate executes crisp high Chuyen Hai (Set) right into Thu Truong's spike zone!
		_start_incoming_player_window(_ball_to, true, 1.38, 2.15)


func _start_incoming_player_window(from_pos: Vector3, is_teammate_set: bool, dur: float, arc_h: float) -> void:
	_match_state = "PLAYER_WINDOW"
	_player_window_is_set = is_teammate_set
	_ball_from = from_pos
	_ball_to = _player_slot_pos + Vector3(0.0, 1.92, 0.0)
	_ball_arc_h = arc_h
	_ball_duration = dur
	_ball_u = 0.0
	_ball_spin_speed = 6.2 if is_teammate_set else 5.8
	_set_ball_glow(false)
	if _target_ring_3d != null:
		_target_ring_3d.visible = true
		_target_ring_3d.global_position = Vector3(_player_slot_pos.x, _court_center.y + 0.062, _player_slot_pos.z)

	if is_teammate_set:
		_update_status_text("Pha bóng thứ %d · Chuyền hai đẹp! Thủ Trưởng sẵn sàng ĐẬP BÓNG!" % (_rally_hits + 1))
	else:
		_update_status_text("Pha bóng thứ %d · Bóng bay sang! Căn Vòng Vàng ĐỠ / ĐẬP BÓNG!" % (_rally_hits + 1))
	_update_ball_parabolic_transform()
	_update_timing_overlay_position()


func _tick_player_window(dt: float) -> void:
	_ball_u += dt / maxf(_ball_duration, 0.25)
	_update_ball_parabolic_transform(dt)
	if _ball_u >= 1.0:
		_miss_count += 1
		var rpos := _timing_overlay.ring_center if _timing_overlay != null else Vector2(640.0, 360.0)
		_handle_player_miss(rpos, false)


func _launch_player_perfect_spike(ring_pos: Vector2) -> void:
	_player_jumping = true
	_player_jump_t = 0.01
	_cam_shake_t = 0.28
	if _target_ring_3d != null:
		_target_ring_3d.visible = false
	if _timing_overlay != null:
		_timing_overlay.ring_active = false
		_timing_overlay.trigger_ripple(ring_pos, Color(1.0, 0.88, 0.20))

	# Explosive diagonal thunder-spike across the net with blazing golden-cyan trail!
	var spike_origin := _player_slot_pos + Vector3(0.45, 2.48, 0.0)
	var corner_z := 3.1 if ((_perfect_count % 2) == 0) else -3.1
	_ball_from = spike_origin
	_ball_to = _court_center + Vector3(6.4, 0.24, corner_z)
	_ball_arc_h = 1.65
	_ball_duration = 0.58
	_ball_u = 0.0
	_ball_spin_speed = 16.5
	_ball_pos = spike_origin
	_apply_ball_and_shadow_pos()
	_set_ball_glow(true)
	_start_spike_trail(spike_origin)

	# Nearest Marine dives/jumps heroically trying to block
	_trigger_ai_jump(2 if corner_z < 0.0 else 4)

	# Audio + celebratory banner + immediate deterministic point award!
	_play_spike_thwack()
	_play_crowd_cheer()
	_show_banner("PERFECT! ĐẬP BÓNG ĂN ĐIỂM!", 0)
	_award_point(true, "Thủ Trưởng đập bóng chéo sân uy lực! +1 Điểm Đội Thủ Trưởng!", true)


func _launch_player_good_return(ring_pos: Vector2) -> void:
	_player_jumping = true
	_player_jump_t = 0.14
	if _target_ring_3d != null:
		_target_ring_3d.visible = false
	if _timing_overlay != null:
		_timing_overlay.ring_active = false
		_timing_overlay.trigger_ripple(ring_pos, Color(0.30, 0.98, 0.62))

	# Pick one of the 3 Brigade 147 Marine Opponents (ai indices 2, 3, 4)
	var opp_slot := _rng.randi_range(0, 2)
	_active_ai_target_idx = 2 + opp_slot
	_active_ai_jump_fired = false

	_match_state = "BALL_TO_OPPONENT"
	_ball_from = _player_slot_pos + Vector3(0.25, 2.05, 0.0)
	_ball_to = _court_center + OPPONENT_OFFSETS[opp_slot] + Vector3(-0.15, 1.85, 0.0)
	_ball_arc_h = 2.45
	_ball_duration = 1.18
	_ball_u = 0.0
	_ball_spin_speed = 7.4
	_set_ball_glow(false)
	_play_court_hit_sfx(_ball_from, true)
	_show_banner("TỐT! BÓNG QUA LƯỚI!", 1)
	_update_status_text("Pha bóng thứ %d · Bóng qua lưới sang sân Lữ Đoàn 147!" % _rally_hits)


func _tick_ball_to_opponent(dt: float) -> void:
	_ball_u += dt / maxf(_ball_duration, 0.25)
	if not _active_ai_jump_fired and _ball_u >= 0.64:
		_active_ai_jump_fired = true
		_trigger_ai_jump(_active_ai_target_idx)
	_update_ball_parabolic_transform(dt)

	if _ball_u >= 1.0:
		_play_court_hit_sfx(_ball_to, false)
		# Under sustained rally pressure (>=4 hits), Brigade 147 occasionally errors into the net!
		if _rally_hits >= 4 and _rng.randf() < 0.30:
			_play_crowd_cheer()
			_show_banner("ĐỐI PHƯƠNG ĐÁNH HỎNG! +1 ĐIỂM!", 1)
			_award_point(true, "Đối phương cứu bóng không qua lưới! +1 Điểm Đội Thủ Trưởng!", false)
			return

		# Dynamic counter-attack: either straight back to Thu Truong or to a Navy Teammate for a Set!
		var to_teammate := (_rng.randf() < 0.48)
		if to_teammate:
			var tm_idx := _rng.randi_range(0, 1)
			_start_opponent_to_teammate(_ball_to, tm_idx, 1.12)
		else:
			_start_incoming_player_window(_ball_to, false, 1.46, 2.35)


func _handle_player_miss(ring_pos: Vector2, was_early: bool) -> void:
	if _target_ring_3d != null:
		_target_ring_3d.visible = false
	if _timing_overlay != null:
		_timing_overlay.ring_active = false
		_timing_overlay.trigger_ripple(ring_pos, Color(1.0, 0.36, 0.30))

	_trail_active = false
	_hide_trail()
	_set_ball_glow(false)
	# Drop ball cleanly onto court sand near Thu Truong
	_ball_pos = Vector3(_player_slot_pos.x + 0.65, _court_center.y + 0.19, _player_slot_pos.z + 0.55)
	_apply_ball_and_shadow_pos()
	_play_whistle_short()

	var banner_txt := "ĐẬP SỚM! LỮ ĐOÀN 147 GHI ĐIỂM!" if was_early else "HỤT NHỊP! LỮ ĐOÀN 147 GHI ĐIỂM!"
	_show_banner(banner_txt, 2)
	_award_point(false, "Bóng chạm sân! +1 Điểm Lữ Đoàn 147 — Tập trung pha tiếp theo!", false)


func _award_point(player_scored: bool, status_msg: String, with_spike_flight: bool) -> void:
	_last_point_player = player_scored
	if player_scored:
		_score_player += 1
	else:
		_score_opponent += 1

	_refresh_scoreboard_ui()
	_update_status_text(status_msg)

	# Trigger joyful wave celebrations for scoring team
	_player_celeb_wave = player_scored
	for i in range(_ai_players.size()):
		var ap: Dictionary = _ai_players[i]
		var is_player_team: bool = (int(ap["team"]) == 0)
		ap["celeb"] = (is_player_team == player_scored)

	if _score_player >= TARGET_SCORE or _score_opponent >= TARGET_SCORE:
		_finish_match()
	elif with_spike_flight:
		_match_state = "PLAYER_SPIKE"
	else:
		_match_state = "POINT_CELEBRATION"
		_state_timer = 1.25


func _tick_player_spike(dt: float) -> void:
	_ball_u += dt / maxf(_ball_duration, 0.20)
	_update_ball_parabolic_transform(dt)
	if _ball_u >= 1.0:
		_play_court_hit_sfx(_ball_to, false)
		_trail_active = false
		_hide_trail()
		_set_ball_glow(false)
		_match_state = "POINT_CELEBRATION"
		_state_timer = 0.85


func _tick_point_celebration(dt: float) -> void:
	_state_timer -= dt
	if _state_timer <= 0.0:
		_begin_serve_ready(0.65)


func _finish_match() -> void:
	_match_state = "MATCH_OVER"
	var won := (_score_player >= TARGET_SCORE)

	if _target_ring_3d != null:
		_target_ring_3d.visible = false
	if _timing_overlay != null:
		_timing_overlay.ring_active = false
		_timing_overlay.queue_redraw()
	if _btn_action != null:
		_btn_action.visible = false
	if _hint_pill != null:
		_hint_pill.visible = false

	_play_whistle_triple()
	_play_crowd_cheer()

	# Grant match completion rewards ONCE per set
	if not _rewards_granted:
		_rewards_granted = true
		_last_stamina_reward = 25.0
		_last_prestige_reward = 4.0 if won else 2.0
		_last_morale_reward = 4.0
		_last_diary_unlocked = "d24"
		if GameState != null:
			GameState.add_stamina(_last_stamina_reward)
			GameState.add_prestige(_last_prestige_reward)
			GameState.add_morale(_last_morale_reward)
		if IslandLifeEvents != null and IslandLifeEvents.has_method("unlock_diary"):
			IslandLifeEvents.call("unlock_diary", "d24")

	if _lbl_result_title != null:
		_lbl_result_title.text = "CHIẾN THẮNG! ĐỘI THỦ TRƯỞNG THẮNG SET!" if won else "KẾT THÚC TRẬN GIAO LƯU 3v3!"
		_lbl_result_title.modulate = Color(1.0, 0.90, 0.34) if won else Color(0.76, 0.92, 1.0)
	if _lbl_result_score != null:
		_lbl_result_score.text = "ĐỘI THỦ TRƯỞNG   %d — %d   LỮ ĐOÀN 147" % [_score_player, _score_opponent]
	if _lbl_result_stats != null:
		_lbl_result_stats.text = "Đập Perfect: %d   ·   Đỡ Tốt: %d   ·   Chuỗi dài nhất: %d pha" % [
			_perfect_count, _good_count, _max_rally
		]
	if _lbl_result_rewards != null:
		_lbl_result_rewards.text = "Thưởng: +%.0f Thể lực  ·  +%.0f Uy tín  ·  +%.0f Tình Quân Dân  ·  Nhật ký #24" % [
			_last_stamina_reward, _last_prestige_reward, _last_morale_reward
		]
	if _result_panel != null:
		_result_panel.visible = true

	if won:
		_update_status_text("Hoan hô! Đội Thủ Trưởng giành chiến thắng thuyết phục %d–%d!" % [_score_player, _score_opponent])
	else:
		_update_status_text("Trận giao lưu thể thao chiều Trường Sa kết thúc sôi nổi (%d–%d)!" % [_score_player, _score_opponent])


func _tick_match_over(dt: float) -> void:
	# Finish any active winning spike ball flight cleanly behind the Victory Modal!
	if _ball_u < 1.0 and _trail_active:
		_ball_u = minf(1.0, _ball_u + dt / maxf(_ball_duration, 0.25))
		_update_ball_parabolic_transform(dt)
		if _ball_u >= 1.0:
			_trail_active = false
			_hide_trail()
			_set_ball_glow(false)


# ==============================================================================
# 3D BALL, SHADOW, TRAIL & CAMERA UPDATES
# ==============================================================================
func _update_ball_parabolic_transform(dt: float = 0.0) -> void:
	var u := clampf(_ball_u, 0.0, 1.0)
	var arc_y := sin(u * PI) * _ball_arc_h
	_ball_pos = _ball_from.lerp(_ball_to, u)
	_ball_pos.y += arc_y
	_apply_ball_and_shadow_pos(dt)


func _apply_ball_and_shadow_pos(dt: float = 0.0) -> void:
	if _ball_mesh != null:
		_ball_mesh.global_position = _ball_pos
		if dt > 0.0:
			var spin_dt := dt * _ball_spin_speed
			_ball_mesh.rotate_x(spin_dt)
			_ball_mesh.rotate_z(spin_dt * 0.65)

	if _shadow_disc != null:
		# Track directly beneath ball at Y = court_center.y + 0.058 (cleanly above 2.56m blue court slab!)
		var shadow_y := _court_center.y + 0.058
		_shadow_disc.global_position = Vector3(_ball_pos.x, shadow_y, _ball_pos.z)
		var h_above := maxf(0.0, _ball_pos.y - shadow_y)
		var h_norm := clampf(h_above / 5.5, 0.0, 1.0)
		var sc := lerpf(1.22, 0.52, h_norm)
		_shadow_disc.scale = Vector3(sc, 1.0, sc)
		if _shadow_mat != null:
			_shadow_mat.albedo_color.a = lerpf(0.58, 0.16, h_norm)


func _start_spike_trail(origin: Vector3) -> void:
	_trail_active = true
	_trail_sample_accum = 0.0
	for i in range(TRAIL_COUNT):
		_trail_positions[i] = origin
		if i < _trail_nodes.size():
			_trail_nodes[i].global_position = origin
			_trail_nodes[i].visible = true


func _hide_trail() -> void:
	for i in range(_trail_nodes.size()):
		_trail_nodes[i].visible = false


func _update_spike_trail(dt: float) -> void:
	if not _trail_active:
		return
	_trail_sample_accum += dt
	if _trail_sample_accum >= 0.022:
		_trail_sample_accum = 0.0
		for i in range(TRAIL_COUNT - 1, 0, -1):
			_trail_positions[i] = _trail_positions[i - 1]
		_trail_positions[0] = _ball_pos
	for i in range(mini(TRAIL_COUNT, _trail_nodes.size())):
		_trail_nodes[i].global_position = _trail_positions[i]


func _set_ball_glow(glowing: bool) -> void:
	if _ball_mat == null:
		return
	_ball_mat.emission_enabled = glowing
	if glowing:
		_ball_mat.emission = Color(1.0, 0.86, 0.24)
		_ball_mat.emission_energy_multiplier = 1.65


func _activate_broadcast_camera() -> void:
	if _broadcast_cam == null:
		return
	var cam_pos := _court_center + CAM_OFFSET
	_cam_look_smooth = _court_center + CAM_LOOK_OFFSET
	_broadcast_cam.global_position = cam_pos
	_broadcast_cam.look_at(_cam_look_smooth, Vector3.UP)
	_broadcast_cam.current = true
	_broadcast_cam.make_current()


func _update_broadcast_camera(dt: float) -> void:
	if _broadcast_cam == null:
		return
	var base_cam := _court_center + CAM_OFFSET
	var base_look := _court_center + CAM_LOOK_OFFSET
	# Subtle dynamic framing subtly leaning toward ball action (clamped for comfort!)
	var ball_off := _ball_pos - _court_center
	var desired_look := base_look + Vector3(
		clampf(ball_off.x * 0.14, -1.2, 1.4),
		clampf((ball_off.y - 2.2) * 0.14, -0.35, 0.75),
		clampf(ball_off.z * 0.10, -0.65, 0.65)
	)
	_cam_look_smooth = _cam_look_smooth.lerp(desired_look, clampf(dt * 4.5, 0.0, 1.0))

	var shake_off := Vector3.ZERO
	if _cam_shake_t > 0.0:
		_cam_shake_t = maxf(0.0, _cam_shake_t - dt)
		var amp := (_cam_shake_t / 0.28) * 0.14
		shake_off = Vector3(sin(_match_elapsed * 68.0) * amp, cos(_match_elapsed * 82.0) * amp, 0.0)

	_broadcast_cam.global_position = base_cam + shake_off
	_broadcast_cam.look_at(_cam_look_smooth, Vector3.UP)


# ==============================================================================
# ARTICULATED 3v3 PLAYER RIGS & ANIMATIONS
# ==============================================================================
func _trigger_ai_jump(ai_idx: int) -> void:
	if ai_idx < 0 or ai_idx >= _ai_players.size():
		return
	_ai_players[ai_idx]["jumping"] = true
	_ai_players[ai_idx]["jump_t"] = 0.01


func _animate_all_players(dt: float) -> void:
	# 1. Live Thu Truong player avatar (front-attack slot on West side!)
	if _player_jumping:
		_player_jump_t += dt / 0.56
		if _player_jump_t >= 1.0:
			_player_jump_t = 0.0
			_player_jumping = false
	_player_anim_phase += dt * 3.0

	if _player != null and is_instance_valid(_player):
		_player.visible = true
		if _player_avatar_root != null and is_instance_valid(_player_avatar_root):
			_player_avatar_root.visible = true
			_player_avatar_root.rotation = Vector3.ZERO
		if not _player_rig.is_empty():
			var p_act := "wave" if (_player_celeb_wave and not _player_jumping) else "volleyball_play"
			var jt := _player_jump_t if _player_jumping else 0.0
			var look_yaw := _compute_ball_look_yaw(_player_slot_pos, -PI * 0.5)
			var look_pitch := _compute_ball_look_pitch(_player_slot_pos)
			HumanoidRigHelper.apply_pose(
				_player_rig,
				p_act,
				_player_anim_phase,
				1.0,
				clampf(dt * 16.0, 0.0, 1.0),
				jt,
				look_yaw,
				look_pitch
			)

	# 2. All 5 AI Match Players (2 Navy Teammates + 3 Brigade 147 Marine Opponents)
	for i in range(_ai_players.size()):
		var ap: Dictionary = _ai_players[i]
		var rig: Dictionary = ap["rig"]
		if rig.is_empty():
			continue
		var jumping: bool = bool(ap["jumping"])
		var jt: float = float(ap["jump_t"])
		if jumping:
			jt += dt / 0.58
			if jt >= 1.0:
				jt = 0.0
				jumping = false
			ap["jumping"] = jumping
			ap["jump_t"] = jt
		var ph: float = float(ap["phase"]) + dt * 2.85
		ap["phase"] = ph
		var celeb: bool = bool(ap["celeb"])
		var act := "wave" if (celeb and not jumping) else "volleyball_play"
		var slot_p: Vector3 = ap["slot_pos"]
		var byaw: float = float(ap["base_yaw"])
		var lyaw := _compute_ball_look_yaw(slot_p, byaw)
		var lpitch := _compute_ball_look_pitch(slot_p)
		HumanoidRigHelper.apply_pose(
			rig,
			act,
			ph,
			1.0,
			clampf(dt * 15.0, 0.0, 1.0),
			jt if jumping else 0.0,
			lyaw,
			lpitch
		)


func _compute_ball_look_yaw(origin: Vector3, base_yaw: float) -> float:
	var d := _ball_pos - origin
	if d.x * d.x + d.z * d.z < 0.04:
		return 0.0
	var target_yaw := atan2(-d.x, -d.z)
	return clampf(wrapf(target_yaw - base_yaw, -PI, PI), -0.68, 0.68)


func _compute_ball_look_pitch(origin: Vector3) -> float:
	var dx := _ball_pos.x - origin.x
	var dz := _ball_pos.z - origin.z
	var horiz := maxf(sqrt(dx * dx + dz * dz), 0.5)
	var dy := _ball_pos.y - (origin.y + 1.55)
	return clampf(atan2(dy, horiz), -0.20, 0.32)


# ==============================================================================
# PLAYER & LIVING ISLAND AI LIFECYCLE HANDOFF (100% RESTORABLE)
# ==============================================================================
func _capture_and_stage_player() -> void:
	_player_rig = {}
	_player_avatar_root = null
	if _player == null or not is_instance_valid(_player):
		return

	_saved_player_pos = _player.global_position
	_saved_player_rot = _player.rotation
	_saved_player_visible = _player.visible
	_saved_player_was_active = bool(_player.call("is_player_active")) if _player.has_method("is_player_active") else true
	_saved_player_tpp = bool(_player.get("is_third_person")) if _player.get("is_third_person") != null else false

	_player_avatar_root = _player.get_node_or_null("AvatarRoot") as Node3D
	if _player_avatar_root != null:
		_saved_avatar_visible = _player_avatar_root.visible
		_saved_avatar_rot = _player_avatar_root.rotation

	var rig_v: Variant = _player.get("_rig")
	if rig_v is Dictionary:
		_player_rig = rig_v as Dictionary
		_saved_player_prop = str(_player_rig.get("active_prop", "none"))
		var bm := _player_rig.get("body_mesh") as MeshInstance3D
		if bm != null and is_instance_valid(bm):
			_saved_player_body_shadow = bm.cast_shadow
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		HumanoidRigHelper.set_prop(_player_rig, "none")

	if _player.has_method("set_player_active"):
		_player.call("set_player_active", false)

	# Force Thu Truong visible in 3rd-person at West front-attack slot facing East (-PI/2)!
	_player.visible = true
	_player.global_position = _player_slot_pos
	_player.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	if _player_avatar_root != null:
		_player_avatar_root.visible = true
		_player_avatar_root.rotation = Vector3.ZERO
	if not _player_rig.is_empty():
		HumanoidRigHelper.apply_pose(_player_rig, "volleyball_play", 0.0, 1.0, 1.0)


func _restore_player() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = null
		_player_rig = {}
		_player_avatar_root = null
		return

	if not _player_rig.is_empty():
		var bm := _player_rig.get("body_mesh") as MeshInstance3D
		if bm != null and is_instance_valid(bm):
			bm.cast_shadow = _saved_player_body_shadow as GeometryInstance3D.ShadowCastingSetting
		HumanoidRigHelper.set_prop(_player_rig, _saved_player_prop)
		HumanoidRigHelper.apply_pose(_player_rig, "idle", 0.0, 1.0, 1.0)

	if _player_avatar_root != null and is_instance_valid(_player_avatar_root):
		_player_avatar_root.rotation = _saved_avatar_rot
		_player_avatar_root.visible = _saved_avatar_visible

	_player.global_position = _saved_player_pos
	_player.rotation = _saved_player_rot
	_player.visible = _saved_player_visible

	if _saved_player_was_active and _player.has_method("set_player_active"):
		_player.call("set_player_active", true)
		if _player.has_method("set_camera_mode"):
			_player.call("set_camera_mode", _saved_player_tpp)

	_player_rig = {}
	_player_avatar_root = null
	_player = null


func _resolve_living_ai(context: Dictionary) -> Node:
	var lai_v: Variant = context.get("living_ai", null)
	if lai_v is Node and is_instance_valid(lai_v):
		return lai_v as Node
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		var found := tree.current_scene.find_child("LivingIslandAI", true, false)
		if found != null:
			return found
	return null


func _pause_living_ai_volleyball() -> void:
	_paused_court_npcs.clear()
	if _living_ai == null or not is_instance_valid(_living_ai):
		return
	var cur_act: Variant = _living_ai.get("_vball_active")
	_saved_ai_vball_active = bool(cur_act) if cur_act != null else false
	_living_ai.set("_vball_active", false)
	var vmesh: Variant = _living_ai.get("_vball_mesh")
	if vmesh is Node3D and is_instance_valid(vmesh):
		(vmesh as Node3D).visible = false
	_hide_overlapping_court_npcs()


func _maintain_living_ai_pause() -> void:
	if _living_ai == null or not is_instance_valid(_living_ai):
		return
	if bool(_living_ai.get("_vball_active")):
		_living_ai.set("_vball_active", false)
	var vmesh: Variant = _living_ai.get("_vball_mesh")
	if vmesh is Node3D and is_instance_valid(vmesh) and (vmesh as Node3D).visible:
		(vmesh as Node3D).visible = false
	_hide_overlapping_court_npcs()


func _hide_overlapping_court_npcs() -> void:
	if _living_ai == null or not is_instance_valid(_living_ai):
		return
	var npcs_v: Variant = _living_ai.get("npcs")
	if not (npcs_v is Array):
		return
	var npcs_arr: Array = npcs_v as Array
	for i in range(npcs_arr.size()):
		var n: Variant = npcs_arr[i]
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var npc := n as Node3D
		var is_vball_npc := str(npc.get("goal_mode")) == "volleyball"
		var on_court := (
			absf(npc.global_position.x - _court_center.x) <= 10.5
			and absf(npc.global_position.z - _court_center.z) <= 6.2
		)
		var blocks_cam := (
			npc.global_position.x >= _court_center.x - 14.5
			and npc.global_position.x <= _court_center.x - 4.0
			and npc.global_position.z >= _court_center.z + 2.5
			and npc.global_position.z <= _court_center.z + 10.5
		)
		if not is_vball_npc and not on_court and not blocks_cam:
			continue
		if _is_npc_already_paused(npc):
			continue
		_paused_court_npcs.append({
			"npc": npc,
			"visible": npc.visible,
			"physics": npc.is_physics_processing(),
			"process": npc.is_processing(),
		})
		npc.visible = false
		npc.set_physics_process(false)
		npc.set_process(false)


func _is_npc_already_paused(npc: Node3D) -> bool:
	for i in range(_paused_court_npcs.size()):
		if _paused_court_npcs[i]["npc"] == npc:
			return true
	return false


func _restore_living_ai_volleyball() -> void:
	for i in range(_paused_court_npcs.size()):
		var rec: Dictionary = _paused_court_npcs[i]
		var npc: Node3D = rec.get("npc") as Node3D
		if npc != null and is_instance_valid(npc):
			npc.visible = bool(rec.get("visible", true))
			npc.set_physics_process(bool(rec.get("physics", true)))
			npc.set_process(bool(rec.get("process", true)))
	_paused_court_npcs.clear()

	if _living_ai != null and is_instance_valid(_living_ai):
		_living_ai.set("_vball_active", _saved_ai_vball_active)
		_living_ai.set("_last_phase_key", "")
		var npcs_v: Variant = _living_ai.get("npcs")
		if npcs_v is Array and not (npcs_v as Array).is_empty() and _living_ai.has_method("apply_schedule_for_hour") and GameState != null:
			_living_ai.call("apply_schedule_for_hour", GameState.time_of_day, false)
	_living_ai = null


func _cleanup_active_session(restore_camera: bool) -> void:
	_active = false
	_match_state = "INACTIVE"
	_trail_active = false
	_hide_trail()

	for ap: AudioStreamPlayer in [_sfx_hit_player, _sfx_whistle_player, _sfx_crowd_player]:
		if ap != null and is_instance_valid(ap):
			ap.stop()

	if _broadcast_cam != null and is_instance_valid(_broadcast_cam):
		_broadcast_cam.current = false
	if _match_stage_root != null and is_instance_valid(_match_stage_root):
		_match_stage_root.visible = false
	if _ui_layer != null and is_instance_valid(_ui_layer):
		_ui_layer.visible = false
	if _timing_overlay != null:
		_timing_overlay.ring_active = false
		_timing_overlay.ripple_timer = 0.0

	if GameState != null:
		GameState.minigame_active = false
		GameState.release_mouse_capture()

	_restore_living_ai_volleyball()
	_restore_player()

	if restore_camera and _prev_camera != null and is_instance_valid(_prev_camera):
		var vp := get_viewport()
		var cur_cam := vp.get_camera_3d() if vp != null else null
		if cur_cam == null or cur_cam == _broadcast_cam:
			_prev_camera.current = true
			_prev_camera.make_current()
	_prev_camera = null


func _build_summary_dict() -> Dictionary:
	var completed := (_score_player >= TARGET_SCORE or _score_opponent >= TARGET_SCORE)
	var won := (_score_player >= TARGET_SCORE)
	return {
		"minigame": "volleyball",
		"completed": completed,
		"won": won,
		"player_score": _score_player,
		"opponent_score": _score_opponent,
		"score": Vector2i(_score_player, _score_opponent),
		"perfect_hits": _perfect_count,
		"good_hits": _good_count,
		"misses": _miss_count,
		"max_rally": _max_rally,
		"stamina_reward": _last_stamina_reward,
		"prestige_reward": _last_prestige_reward,
		"morale_reward": _last_morale_reward,
		"diary_unlocked": _last_diary_unlocked,
	}


# ==============================================================================
# 3D STAGE CONSTRUCTION (BALL, SHADOW, SPIKE TRAIL, CAMERA, 5 AI RIGS)
# ==============================================================================
func _build_3d_stage() -> void:
	_match_stage_root = Node3D.new()
	_match_stage_root.name = "VolleyballMatchStage"
	_match_stage_root.visible = false
	add_child(_match_stage_root)

	# 1. Dedicated Elevated Scenic Broadcast Camera3D
	_broadcast_cam = Camera3D.new()
	_broadcast_cam.name = "VolleyballBroadcastCamera"
	_broadcast_cam.fov = 52.0
	_broadcast_cam.near = 0.15
	_broadcast_cam.far = 9000.0
	_broadcast_cam.current = false
	_match_stage_root.add_child(_broadcast_cam)

	# 2. Crisp 3D Yellow-Blue-White Volleyball (SphereMesh radius = 0.15m, cast_shadow = OFF)
	_ball_tex = _build_volleyball_panel_texture()
	_ball_mat = StandardMaterial3D.new()
	_ball_mat.albedo_texture = _ball_tex
	_ball_mat.albedo_color = Color.WHITE
	_ball_mat.roughness = 0.38
	_ball_mat.metallic = 0.04
	_ball_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var ball_sph := SphereMesh.new()
	ball_sph.radius = BALL_RADIUS
	ball_sph.height = BALL_RADIUS * 2.0
	ball_sph.radial_segments = 20
	ball_sph.rings = 12
	ball_sph.material = _ball_mat

	_ball_mesh = MeshInstance3D.new()
	_ball_mesh.name = "MatchVolleyball3D"
	_ball_mesh.mesh = ball_sph
	_ball_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_match_stage_root.add_child(_ball_mesh)

	# 3. Soft Dark Ground Contact Shadow Disc tracking directly beneath the ball
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.albedo_color = Color(0.02, 0.04, 0.08, 0.50)
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var shadow_cyl := CylinderMesh.new()
	shadow_cyl.top_radius = 0.34
	shadow_cyl.bottom_radius = 0.34
	shadow_cyl.height = 0.008
	shadow_cyl.radial_segments = 20
	shadow_cyl.rings = 1
	shadow_cyl.material = _shadow_mat

	_shadow_disc = MeshInstance3D.new()
	_shadow_disc.name = "BallContactShadowDisc"
	_shadow_disc.mesh = shadow_cyl
	_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_match_stage_root.add_child(_shadow_disc)

	# 4. Subtle 3D Golden Landing Ring at Thu Truong's receiving spot during PLAYER_WINDOW
	_target_ring_mat = StandardMaterial3D.new()
	_target_ring_mat.albedo_color = Color(1.0, 0.88, 0.24, 0.44)
	_target_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_target_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var tring := TorusMesh.new()
	tring.inner_radius = 0.52
	tring.outer_radius = 0.64
	tring.rings = 24
	tring.ring_segments = 8
	tring.material = _target_ring_mat

	_target_ring_3d = MeshInstance3D.new()
	_target_ring_3d.name = "PlayerTargetRing3D"
	_target_ring_3d.mesh = tring
	_target_ring_3d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target_ring_3d.visible = false
	_match_stage_root.add_child(_target_ring_3d)

	# 5. Pooled 6-Sphere Glowing Golden-Cyan Spike Trail (zero runtime allocations!)
	_trail_nodes.clear()
	_trail_mats.clear()
	_trail_positions.resize(TRAIL_COUNT)
	var base_trail_mesh := SphereMesh.new()
	base_trail_mesh.radius = 0.135
	base_trail_mesh.height = 0.27
	base_trail_mesh.radial_segments = 10
	base_trail_mesh.rings = 6

	for i in range(TRAIL_COUNT):
		var frac := float(i) / float(maxi(TRAIL_COUNT - 1, 1))
		var tmat := StandardMaterial3D.new()
		var col := Color(1.0, 0.90, 0.28).lerp(Color(0.22, 0.92, 1.0), frac)
		col.a = lerpf(0.78, 0.16, frac)
		tmat.albedo_color = col
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_trail_mats.append(tmat)

		var mi := MeshInstance3D.new()
		mi.name = "SpikeTrail_%d" % i
		mi.mesh = base_trail_mesh
		mi.material_override = tmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sc := lerpf(0.96, 0.28, frac)
		mi.scale = Vector3(sc, sc, sc)
		mi.visible = false
		_match_stage_root.add_child(mi)
		_trail_nodes.append(mi)
		_trail_positions[i] = DEFAULT_COURT_CENTER


func _build_volleyball_panel_texture() -> ImageTexture:
	# Crisp 128x64 procedural Yellow-Blue-White FIVB curved panel volleyball texture (zero external files!)
	var w := 128
	var h := 64
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var c_yellow := Color(0.98, 0.84, 0.14)
	var c_blue := Color(0.08, 0.36, 0.78)
	var c_white := Color(0.96, 0.97, 0.99)
	var c_seam := Color(0.14, 0.18, 0.24)

	for y in range(h):
		var v := float(y) / float(h) # 0..1 latitude
		var lat := (v - 0.5) * PI
		var curve := sin(lat * 2.0) * 0.14
		for x in range(w):
			var u := float(x) / float(w)
			var u_shift := fposmod(u + curve, 1.0)
			var band_f := u_shift * 6.0
			var band := int(floor(band_f)) % 6
			var edge_u := absf(fposmod(band_f, 1.0) - 0.5)
			var edge_v := absf(fposmod(v * 2.0, 1.0) - 0.5)
			var col: Color
			if edge_u > 0.465 or (edge_v > 0.47 and absf(lat) < 1.15):
				col = c_seam
			elif band == 0 or band == 3:
				col = c_yellow
			elif band == 1 or band == 4:
				col = c_blue
			else:
				col = c_white
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _ensure_ai_players_built() -> void:
	if _ai_players_built:
		return
	_ai_players_built = true
	_ai_players.clear()

	# 2 Navy Teammates (indices 0, 1 — Team 0 West facing East yaw = -PI/2)
	for i in range(TEAMMATE_OFFSETS.size()):
		var holder := Node3D.new()
		holder.name = "NavyTeammate_%d" % (i + 1)
		_match_stage_root.add_child(holder)
		var rig := HumanoidRigHelper.build_character_rig(holder, false, "male_adult")
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, TEAMMATE_APPEARANCES[i])
			HumanoidRigHelper.apply_pose(rig, "volleyball_play", float(i) * 1.1, 1.0, 1.0)
		_ai_players.append({
			"holder": holder,
			"rig": rig,
			"team": 0,
			"offset": TEAMMATE_OFFSETS[i],
			"slot_pos": _court_center + TEAMMATE_OFFSETS[i],
			"base_yaw": -PI * 0.5,
			"phase": float(i) * 1.15,
			"jump_t": 0.0,
			"jumping": false,
			"celeb": false,
		})

	# 3 Brigade 147 Marine Opponents (indices 2, 3, 4 — Team 1 East facing West yaw = +PI/2)
	for j in range(OPPONENT_OFFSETS.size()):
		var holder := Node3D.new()
		holder.name = "MarineOpponent_%d" % (j + 1)
		_match_stage_root.add_child(holder)
		var rig := HumanoidRigHelper.build_character_rig(holder, false, "male_adult")
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, OPPONENT_APPEARANCES[j])
			HumanoidRigHelper.apply_pose(rig, "volleyball_play", float(j) * 0.9 + 0.5, 1.0, 1.0)
		_ai_players.append({
			"holder": holder,
			"rig": rig,
			"team": 1,
			"offset": OPPONENT_OFFSETS[j],
			"slot_pos": _court_center + OPPONENT_OFFSETS[j],
			"base_yaw": PI * 0.5,
			"phase": float(j) * 0.95 + 0.4,
			"jump_t": 0.0,
			"jumping": false,
			"celeb": false,
		})


func _position_ai_players_for_court() -> void:
	for i in range(_ai_players.size()):
		var ap: Dictionary = _ai_players[i]
		var slot_p := _court_center + (ap["offset"] as Vector3)
		ap["slot_pos"] = slot_p
		var holder := ap["holder"] as Node3D
		if holder != null and is_instance_valid(holder):
			holder.global_position = slot_p
			holder.rotation = Vector3(0.0, float(ap["base_yaw"]), 0.0)


# ==============================================================================
# PURE-GDSCRIPT 16-BIT PCM PROCEDURAL SFX (0 MB ASSETS, 0 OBJECTDB LEAKS)
# ==============================================================================
func _build_audio_system() -> void:
	_sfx_hit_player = AudioStreamPlayer.new()
	_sfx_hit_player.name = "VolleyballSpikeSfx"
	add_child(_sfx_hit_player)

	_sfx_whistle_player = AudioStreamPlayer.new()
	_sfx_whistle_player.name = "VolleyballWhistleSfx"
	add_child(_sfx_whistle_player)

	_sfx_crowd_player = AudioStreamPlayer.new()
	_sfx_crowd_player.name = "VolleyballCrowdSfx"
	add_child(_sfx_crowd_player)

	_wav_whistle_short = _gen_referee_whistle_wav(0.32, false)
	_wav_whistle_triple = _gen_referee_whistle_wav(1.06, true)
	_wav_crowd_cheer = _gen_crowd_cheer_wav(1.42)
	_wav_spike_thwack = _gen_spike_thwack_wav(0.24)


func _play_wav(player: AudioStreamPlayer, wav: AudioStreamWAV, vol_db: float, pitch: float = 1.0) -> void:
	if _is_headless or player == null or wav == null:
		return
	player.stream = wav
	player.volume_db = clampf(vol_db, -40.0, 0.0)
	player.pitch_scale = pitch
	player.play()


func _play_whistle_short() -> void:
	_play_wav(_sfx_whistle_player, _wav_whistle_short, -9.5, _rng.randf_range(0.98, 1.03))


func _play_whistle_triple() -> void:
	_play_wav(_sfx_whistle_player, _wav_whistle_triple, -8.0, 1.0)


func _play_crowd_cheer() -> void:
	_play_wav(_sfx_crowd_player, _wav_crowd_cheer, -8.5, _rng.randf_range(0.95, 1.06))


func _play_spike_thwack() -> void:
	_play_wav(_sfx_hit_player, _wav_spike_thwack, -4.5, _rng.randf_range(0.96, 1.05))


func _play_court_hit_sfx(world_pos: Vector3, strong: bool) -> void:
	if strong:
		_play_wav(_sfx_hit_player, _wav_spike_thwack, -7.5, _rng.randf_range(1.04, 1.12))
	elif AudioManager != null and AudioManager.has_method("play_volleyball_hit"):
		AudioManager.call("play_volleyball_hit", world_pos)
	else:
		_play_wav(_sfx_hit_player, _wav_spike_thwack, -11.5, _rng.randf_range(1.06, 1.16))


func _play_ui_click() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")


func _pack_pcm16_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n := samples.size()
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in range(n):
		var v := clampi(int(roundf(samples[i] * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav


func _gen_referee_whistle_wav(duration: float, triple: bool) -> AudioStreamWAV:
	# Authentic sports pea-whistle: dual high carrier + 38Hz pea trill + crisp air breath!
	var n := int(duration * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var p1 := 0.0
	var p2 := 0.0
	var bp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 90311 if triple else 90301

	for i in range(n):
		var t := float(i) * dt
		var gate := 0.0
		if triple:
			if t >= 0.0 and t < 0.18:
				gate = minf(t / 0.012, 1.0) * minf((0.18 - t) / 0.02, 1.0)
			elif t >= 0.24 and t < 0.42:
				gate = minf((t - 0.24) / 0.012, 1.0) * minf((0.42 - t) / 0.02, 1.0)
			elif t >= 0.50 and t < duration:
				gate = minf((t - 0.50) / 0.015, 1.0) * minf((duration - t) / 0.06, 1.0)
		else:
			gate = minf(t / 0.012, 1.0) * minf((duration - t) / 0.045, 1.0)

		var trill := sin(TAU * 38.0 * t)
		var f1 := 2840.0 + trill * 115.0
		var f2 := 3190.0 - trill * 90.0
		p1 += TAU * f1 * dt
		p2 += TAU * f2 * dt
		var air := rng.randf_range(-1.0, 1.0)
		bp += (air - bp) * 0.32
		var am := 0.72 + 0.28 * trill
		var tone := (sin(p1) * 0.58 + sin(p2) * 0.30 + (air - bp) * 0.14) * am
		out[i] = clampf(tone * gate * 0.58, -0.88, 0.88)
	return _pack_pcm16_wav(out)


func _gen_crowd_cheer_wav(duration: float) -> AudioStreamWAV:
	# Lively Truong Sa island crowd cheer + rhythmic hand-claps applause!
	var n := int(duration * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90422

	# Pre-generate 26 staggered hand-clap timestamps across applause window
	var claps: PackedFloat32Array = PackedFloat32Array()
	claps.resize(26)
	for ci in range(26):
		claps[ci] = 0.04 + float(ci) * 0.048 + rng.randf_range(-0.016, 0.016)

	var lp1 := 0.0
	var lp2 := 0.0
	var lp_clap := 0.0
	var p_f1 := 0.0
	var p_f2 := 0.0
	for i in range(n):
		var t := float(i) * dt
		var u := t / maxf(duration, 0.01)
		var env := minf(t / 0.10, 1.0) * pow(clampf(1.0 - maxf(0.0, u - 0.45) / 0.55, 0.0, 1.0), 1.3)
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.14
		lp2 += (lp1 - lp2) * 0.18
		lp_clap += (w - lp_clap) * 0.42

		p_f1 += TAU * (440.0 + sin(TAU * 3.8 * t) * 42.0) * dt
		p_f2 += TAU * (820.0 + sin(TAU * 5.2 * t + 1.1) * 75.0) * dt
		var roar := (lp2 * 1.45 + (sin(p_f1) * 0.12 + sin(p_f2) * 0.09) * (0.6 + 0.4 * absf(lp1))) * env

		var clap_sum := 0.0
		for ci in range(claps.size()):
			var dc := t - claps[ci]
			if dc >= 0.0 and dc < 0.055:
				clap_sum += exp(-dc * 72.0)
		var claps_sig := (w - lp_clap) * minf(clap_sum, 2.2) * 0.46
		out[i] = clampf((roar * 0.72 + claps_sig * 0.65) * 0.82, -0.88, 0.88)
	return _pack_pcm16_wav(out)


func _gen_spike_thwack_wav(duration: float) -> AudioStreamWAV:
	# Explosive leather volleyball spike thwack: crisp palm transient + hollow resonance sweep!
	var n := int(duration * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90555
	var lp := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.48
		var palm_slap := (w * 0.65 + lp * 0.35) * exp(-t * 92.0) * 0.78
		var freq := lerpf(310.0, 108.0, clampf(t / 0.11, 0.0, 1.0))
		phase += TAU * freq * dt
		var hollow := (sin(phase) * 0.74 + sin(phase * 2.08) * 0.24) * minf(t / 0.0025, 1.0) * exp(-t * 21.0)
		var whoosh := lp * minf(t / 0.02, 1.0) * exp(-t * 14.0) * 0.22
		out[i] = clampf((palm_slap + hollow * 0.86 + whoosh) * 0.88, -0.92, 0.92)
	return _pack_pcm16_wav(out)


# ==============================================================================
# SAFE-AREA LANDSCAPE HUD (16:9 & 19.5:9 IPHONE SAFE-AREA ZERO-OVERLAP!)
# ==============================================================================
func _init_ui_styles() -> void:
	_style_scoreboard = StyleBoxFlat.new()
	_style_scoreboard.bg_color = Color(0.03, 0.10, 0.20, 0.86)
	_style_scoreboard.border_width_left = 2
	_style_scoreboard.border_width_top = 2
	_style_scoreboard.border_width_right = 2
	_style_scoreboard.border_width_bottom = 2
	_style_scoreboard.border_color = Color(0.95, 0.78, 0.28, 0.85)
	_style_scoreboard.set_corner_radius_all(18)
	_style_scoreboard.content_margin_left = 18.0
	_style_scoreboard.content_margin_top = 8.0
	_style_scoreboard.content_margin_right = 18.0
	_style_scoreboard.content_margin_bottom = 8.0

	_style_score_badge_p = StyleBoxFlat.new()
	_style_score_badge_p.bg_color = Color(0.08, 0.30, 0.52, 0.95)
	_style_score_badge_p.border_width_left = 2
	_style_score_badge_p.border_width_top = 2
	_style_score_badge_p.border_width_right = 2
	_style_score_badge_p.border_width_bottom = 2
	_style_score_badge_p.border_color = Color(0.98, 0.84, 0.28, 0.95)
	_style_score_badge_p.set_corner_radius_all(10)
	_style_score_badge_p.content_margin_left = 12.0
	_style_score_badge_p.content_margin_top = 2.0
	_style_score_badge_p.content_margin_right = 12.0
	_style_score_badge_p.content_margin_bottom = 2.0

	_style_score_badge_o = _style_score_badge_p.duplicate() as StyleBoxFlat
	_style_score_badge_o.bg_color = Color(0.18, 0.28, 0.14, 0.95)
	_style_score_badge_o.border_color = Color(0.68, 0.84, 0.42, 0.92)

	_style_pill = StyleBoxFlat.new()
	_style_pill.bg_color = Color(0.03, 0.10, 0.19, 0.80)
	_style_pill.border_width_left = 1
	_style_pill.border_width_top = 1
	_style_pill.border_width_right = 1
	_style_pill.border_width_bottom = 1
	_style_pill.border_color = Color(0.32, 0.82, 0.96, 0.62)
	_style_pill.set_corner_radius_all(16)
	_style_pill.content_margin_left = 16.0
	_style_pill.content_margin_top = 6.0
	_style_pill.content_margin_right = 16.0
	_style_pill.content_margin_bottom = 6.0

	_style_btn_exit = StyleBoxFlat.new()
	_style_btn_exit.bg_color = Color(0.34, 0.10, 0.12, 0.90)
	_style_btn_exit.border_width_left = 2
	_style_btn_exit.border_width_top = 2
	_style_btn_exit.border_width_right = 2
	_style_btn_exit.border_width_bottom = 2
	_style_btn_exit.border_color = Color(1.0, 0.56, 0.48, 0.90)
	_style_btn_exit.set_corner_radius_all(14)
	_style_btn_exit.content_margin_left = 14.0
	_style_btn_exit.content_margin_top = 8.0
	_style_btn_exit.content_margin_right = 14.0
	_style_btn_exit.content_margin_bottom = 8.0

	_style_action_idle = StyleBoxFlat.new()
	_style_action_idle.bg_color = Color(0.05, 0.16, 0.28, 0.88)
	_style_action_idle.border_width_left = 2
	_style_action_idle.border_width_top = 2
	_style_action_idle.border_width_right = 2
	_style_action_idle.border_width_bottom = 2
	_style_action_idle.border_color = Color(0.36, 0.86, 0.98, 0.78)
	_style_action_idle.set_corner_radius_all(20)
	_style_action_idle.content_margin_left = 16.0
	_style_action_idle.content_margin_top = 12.0
	_style_action_idle.content_margin_right = 16.0
	_style_action_idle.content_margin_bottom = 12.0

	_style_action_good = _style_action_idle.duplicate() as StyleBoxFlat
	_style_action_good.bg_color = Color(0.06, 0.34, 0.22, 0.94)
	_style_action_good.border_width_left = 3
	_style_action_good.border_width_top = 3
	_style_action_good.border_width_right = 3
	_style_action_good.border_width_bottom = 3
	_style_action_good.border_color = Color(0.32, 0.98, 0.64, 0.98)

	_style_action_perfect = _style_action_good.duplicate() as StyleBoxFlat
	_style_action_perfect.bg_color = Color(0.42, 0.28, 0.04, 0.96)
	_style_action_perfect.border_color = Color(1.0, 0.90, 0.24, 1.0)

	_style_action_pressed = _style_action_perfect.duplicate() as StyleBoxFlat
	_style_action_pressed.bg_color = Color(0.62, 0.44, 0.08, 0.98)
	_style_action_pressed.border_color = Color(1.0, 0.98, 0.72, 1.0)

	_style_banner_gold = StyleBoxFlat.new()
	_style_banner_gold.bg_color = Color(0.24, 0.16, 0.02, 0.92)
	_style_banner_gold.border_width_left = 2
	_style_banner_gold.border_width_top = 2
	_style_banner_gold.border_width_right = 2
	_style_banner_gold.border_width_bottom = 2
	_style_banner_gold.border_color = Color(1.0, 0.88, 0.24, 0.98)
	_style_banner_gold.set_corner_radius_all(18)
	_style_banner_gold.content_margin_left = 22.0
	_style_banner_gold.content_margin_top = 8.0
	_style_banner_gold.content_margin_right = 22.0
	_style_banner_gold.content_margin_bottom = 8.0

	_style_banner_good = _style_banner_gold.duplicate() as StyleBoxFlat
	_style_banner_good.bg_color = Color(0.05, 0.24, 0.18, 0.92)
	_style_banner_good.border_color = Color(0.36, 0.96, 0.66, 0.96)

	_style_banner_miss = _style_banner_gold.duplicate() as StyleBoxFlat
	_style_banner_miss.bg_color = Color(0.30, 0.08, 0.08, 0.92)
	_style_banner_miss.border_color = Color(1.0, 0.44, 0.36, 0.96)

	_style_modal = StyleBoxFlat.new()
	_style_modal.bg_color = Color(0.03, 0.09, 0.17, 0.94)
	_style_modal.border_width_left = 2
	_style_modal.border_width_top = 2
	_style_modal.border_width_right = 2
	_style_modal.border_width_bottom = 2
	_style_modal.border_color = Color(0.96, 0.80, 0.28, 0.94)
	_style_modal.set_corner_radius_all(20)
	_style_modal.content_margin_left = 24.0
	_style_modal.content_margin_top = 20.0
	_style_modal.content_margin_right = 24.0
	_style_modal.content_margin_bottom = 20.0

	_style_btn_rematch = _style_action_good.duplicate() as StyleBoxFlat
	_style_btn_rematch.set_corner_radius_all(14)
	_style_btn_rematch.content_margin_left = 18.0
	_style_btn_rematch.content_margin_top = 10.0
	_style_btn_rematch.content_margin_right = 18.0
	_style_btn_rematch.content_margin_bottom = 10.0

	_style_btn_modal_exit = _style_btn_exit.duplicate() as StyleBoxFlat
	_style_btn_modal_exit.content_margin_left = 18.0
	_style_btn_modal_exit.content_margin_top = 10.0
	_style_btn_modal_exit.content_margin_right = 18.0
	_style_btn_modal_exit.content_margin_bottom = 10.0


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "VolleyballMinigameUI"
	_ui_layer.layer = 22
	_ui_layer.visible = false
	add_child(_ui_layer)

	_safe_root = Control.new()
	_safe_root.name = "SafeAreaRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_safe_root)

	# 1. Shrinking Timing Ring Overlay (drawn cleanly behind HUD panels, mouse_filter = IGNORE)
	_timing_overlay = TimingRingOverlay.new()
	_timing_overlay.name = "TimingRingOverlay"
	_timing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_timing_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timing_overlay.target_u = TARGET_U
	_timing_overlay.perfect_half = PERFECT_HALF_WINDOW
	_timing_overlay.good_half = GOOD_HALF_WINDOW
	_safe_root.add_child(_timing_overlay)

	# 2. Top-Center Live Scoreboard
	_scoreboard_panel = PanelContainer.new()
	_scoreboard_panel.name = "LiveScoreboard"
	_scoreboard_panel.add_theme_stylebox_override("panel", _style_scoreboard)
	_scoreboard_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scoreboard_panel.anchor_left = 0.5
	_scoreboard_panel.anchor_right = 0.5
	_scoreboard_panel.anchor_top = 0.0
	_scoreboard_panel.anchor_bottom = 0.0
	_scoreboard_panel.offset_left = -290.0
	_scoreboard_panel.offset_right = 290.0
	_scoreboard_panel.offset_top = 4.0
	_scoreboard_panel.offset_bottom = 58.0
	_safe_root.add_child(_scoreboard_panel)

	var sb_hbox := HBoxContainer.new()
	sb_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	sb_hbox.add_theme_constant_override("separation", 12)
	sb_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scoreboard_panel.add_child(sb_hbox)

	var lbl_team_p := Label.new()
	lbl_team_p.text = "ĐỘI THỦ TRƯỞNG"
	lbl_team_p.add_theme_font_size_override("font_size", 17)
	lbl_team_p.add_theme_color_override("font_color", Color(0.98, 0.94, 0.72))
	sb_hbox.add_child(lbl_team_p)

	var badge_p := PanelContainer.new()
	badge_p.add_theme_stylebox_override("panel", _style_score_badge_p)
	sb_hbox.add_child(badge_p)
	_lbl_score_player = Label.new()
	_lbl_score_player.text = "0"
	_lbl_score_player.add_theme_font_size_override("font_size", 22)
	_lbl_score_player.add_theme_color_override("font_color", Color(1.0, 0.94, 0.38))
	badge_p.add_child(_lbl_score_player)

	var lbl_dash := Label.new()
	lbl_dash.text = "—"
	lbl_dash.add_theme_font_size_override("font_size", 20)
	lbl_dash.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	sb_hbox.add_child(lbl_dash)

	var badge_o := PanelContainer.new()
	badge_o.add_theme_stylebox_override("panel", _style_score_badge_o)
	sb_hbox.add_child(badge_o)
	_lbl_score_opponent = Label.new()
	_lbl_score_opponent.text = "0"
	_lbl_score_opponent.add_theme_font_size_override("font_size", 22)
	_lbl_score_opponent.add_theme_color_override("font_color", Color(0.86, 0.98, 0.66))
	badge_o.add_child(_lbl_score_opponent)

	var lbl_team_o := Label.new()
	lbl_team_o.text = "LỮ ĐOÀN 147"
	lbl_team_o.add_theme_font_size_override("font_size", 17)
	lbl_team_o.add_theme_color_override("font_color", Color(0.84, 0.96, 0.76))
	sb_hbox.add_child(lbl_team_o)

	# 3. Top-Center Rally Status Pill (cleanly below Scoreboard)
	_status_pill = PanelContainer.new()
	_status_pill.name = "RallyStatusPill"
	_status_pill.add_theme_stylebox_override("panel", _style_pill)
	_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_pill.anchor_left = 0.5
	_status_pill.anchor_right = 0.5
	_status_pill.anchor_top = 0.0
	_status_pill.anchor_bottom = 0.0
	_status_pill.offset_left = -255.0
	_status_pill.offset_right = 255.0
	_status_pill.offset_top = 64.0
	_status_pill.offset_bottom = 98.0
	_safe_root.add_child(_status_pill)

	_lbl_status = Label.new()
	_lbl_status.text = "Chạm 5 điểm thắng Set · Sẵn sàng giao bóng!"
	_lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_status.add_theme_font_size_override("font_size", 14)
	_lbl_status.add_theme_color_override("font_color", Color(0.90, 0.97, 1.0))
	_status_pill.add_child(_lbl_status)

	# 4. Top-Right Exit Button ([Rời Sân (Esc)])
	var ui_ico_v := get_node_or_null("/root/UIIcons")
	_btn_exit = Button.new()
	_btn_exit.name = "ExitCourtButton"
	_btn_exit.text = "Rời Sân (Esc)"
	_btn_exit.focus_mode = Control.FOCUS_NONE
	_btn_exit.custom_minimum_size = Vector2(148.0, 44.0)
	_btn_exit.add_theme_font_size_override("font_size", 14)
	if ui_ico_v != null and ui_ico_v.has_method("apply_button_icon"):
		ui_ico_v.call("apply_button_icon", _btn_exit, "close", 15, Color(1.0, 0.95, 0.92))
	_btn_exit.add_theme_stylebox_override("normal", _style_btn_exit)
	_btn_exit.add_theme_stylebox_override("hover", _style_btn_exit)
	_btn_exit.add_theme_stylebox_override("pressed", _style_btn_exit)
	_btn_exit.anchor_left = 1.0
	_btn_exit.anchor_right = 1.0
	_btn_exit.anchor_top = 0.0
	_btn_exit.anchor_bottom = 0.0
	_btn_exit.offset_left = -158.0
	_btn_exit.offset_right = -6.0
	_btn_exit.offset_top = 6.0
	_btn_exit.offset_bottom = 52.0
	_btn_exit.pressed.connect(_on_exit_pressed)
	_safe_root.add_child(_btn_exit)

	# 5. Center-Top Hit Feedback Banner (PERFECT / GOOD / MISS)
	_banner_panel = PanelContainer.new()
	_banner_panel.name = "ActionBannerPanel"
	_banner_panel.add_theme_stylebox_override("panel", _style_banner_gold)
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	_banner_panel.anchor_left = 0.5
	_banner_panel.anchor_right = 0.5
	_banner_panel.anchor_top = 0.0
	_banner_panel.anchor_bottom = 0.0
	_banner_panel.offset_left = -225.0
	_banner_panel.offset_right = 225.0
	_banner_panel.offset_top = 108.0
	_banner_panel.offset_bottom = 152.0
	_safe_root.add_child(_banner_panel)

	_lbl_banner = Label.new()
	_lbl_banner.text = "PERFECT! ĐẬP BÓNG ĂN ĐIỂM!"
	_lbl_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_banner.add_theme_font_size_override("font_size", 18)
	_lbl_banner.add_theme_color_override("font_color", Color(1.0, 0.94, 0.34))
	_banner_panel.add_child(_lbl_banner)

	# 6. Bottom-Left Compact Control Hint Pill
	_hint_pill = PanelContainer.new()
	_hint_pill.name = "ControlHintPill"
	_hint_pill.add_theme_stylebox_override("panel", _style_pill)
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_pill.anchor_left = 0.0
	_hint_pill.anchor_right = 0.0
	_hint_pill.anchor_top = 1.0
	_hint_pill.anchor_bottom = 1.0
	_hint_pill.offset_left = 8.0
	_hint_pill.offset_right = 456.0
	_hint_pill.offset_top = -50.0
	_hint_pill.offset_bottom = -10.0
	_safe_root.add_child(_hint_pill)

	var lbl_hint := Label.new()
	lbl_hint.text = "Chạm nút hoặc [Space] khi Vòng Căn Nhịp khớp Vòng Vàng!"
	lbl_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_hint.add_theme_font_size_override("font_size", 13)
	lbl_hint.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	_hint_pill.add_child(lbl_hint)

	# 7. Bottom-Right Big Thumb Action Button (ĐỠ / ĐẬP BÓNG!)
	_btn_action = Button.new()
	_btn_action.name = "VolleyballActionButton"
	_btn_action.text = "ĐỠ / ĐẬP BÓNG!\n[Space / Chạm]"
	_btn_action.focus_mode = Control.FOCUS_NONE
	_btn_action.custom_minimum_size = Vector2(236.0, 74.0)
	_btn_action.add_theme_font_size_override("font_size", 17)
	if ui_ico_v != null and ui_ico_v.has_method("apply_button_icon"):
		ui_ico_v.call("apply_button_icon", _btn_action, "volleyball", 22, Color.WHITE)
	_btn_action.add_theme_stylebox_override("normal", _style_action_idle)
	_btn_action.add_theme_stylebox_override("hover", _style_action_idle)
	_btn_action.add_theme_stylebox_override("pressed", _style_action_pressed)
	_btn_action.anchor_left = 1.0
	_btn_action.anchor_right = 1.0
	_btn_action.anchor_top = 1.0
	_btn_action.anchor_bottom = 1.0
	_btn_action.offset_left = -252.0
	_btn_action.offset_right = -10.0
	_btn_action.offset_top = -88.0
	_btn_action.offset_bottom = -10.0
	_btn_action.button_down.connect(_on_action_button_down)
	_safe_root.add_child(_btn_action)

	# 8. Match Victory / Completion Modal (hidden until 5 points reached!)
	_result_panel = PanelContainer.new()
	_result_panel.name = "MatchResultModal"
	_result_panel.add_theme_stylebox_override("panel", _style_modal)
	_result_panel.visible = false
	_result_panel.anchor_left = 0.5
	_result_panel.anchor_right = 0.5
	_result_panel.anchor_top = 0.5
	_result_panel.anchor_bottom = 0.5
	_result_panel.offset_left = -265.0
	_result_panel.offset_right = 265.0
	_result_panel.offset_top = -142.0
	_result_panel.offset_bottom = 148.0
	_safe_root.add_child(_result_panel)

	var rvbox := VBoxContainer.new()
	rvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rvbox.add_theme_constant_override("separation", 12)
	_result_panel.add_child(rvbox)

	_lbl_result_title = Label.new()
	_lbl_result_title.text = "CHIẾN THẮNG! ĐỘI THỦ TRƯỞNG THẮNG SET!"
	_lbl_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_result_title.add_theme_font_size_override("font_size", 20)
	rvbox.add_child(_lbl_result_title)

	_lbl_result_score = Label.new()
	_lbl_result_score.text = "ĐỘI THỦ TRƯỞNG   5 — 0   LỮ ĐOÀN 147"
	_lbl_result_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_result_score.add_theme_font_size_override("font_size", 18)
	_lbl_result_score.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	rvbox.add_child(_lbl_result_score)

	_lbl_result_stats = Label.new()
	_lbl_result_stats.text = "Đập Perfect: 0   ·   Đỡ Tốt: 0   ·   Chuỗi dài nhất: 0 pha"
	_lbl_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_result_stats.add_theme_font_size_override("font_size", 14)
	_lbl_result_stats.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0))
	rvbox.add_child(_lbl_result_stats)

	_lbl_result_rewards = Label.new()
	_lbl_result_rewards.text = "Thưởng: +25 Thể lực  ·  +4 Uy tín  ·  +4 Tình Quân Dân  ·  Nhật ký #24"
	_lbl_result_rewards.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_result_rewards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_result_rewards.add_theme_font_size_override("font_size", 14)
	_lbl_result_rewards.add_theme_color_override("font_color", Color(0.56, 1.0, 0.74))
	rvbox.add_child(_lbl_result_rewards)

	var rbtns := HBoxContainer.new()
	rbtns.alignment = BoxContainer.ALIGNMENT_CENTER
	rbtns.add_theme_constant_override("separation", 18)
	rvbox.add_child(rbtns)

	_btn_rematch = Button.new()
	_btn_rematch.name = "RematchButton"
	_btn_rematch.text = "Đấu Lại"
	_btn_rematch.focus_mode = Control.FOCUS_NONE
	_btn_rematch.custom_minimum_size = Vector2(168.0, 48.0)
	_btn_rematch.add_theme_font_size_override("font_size", 16)
	if ui_ico_v != null and ui_ico_v.has_method("apply_button_icon"):
		ui_ico_v.call("apply_button_icon", _btn_rematch, "volleyball", 18, Color.WHITE)
	_btn_rematch.add_theme_stylebox_override("normal", _style_btn_rematch)
	_btn_rematch.add_theme_stylebox_override("hover", _style_btn_rematch)
	_btn_rematch.add_theme_stylebox_override("pressed", _style_action_pressed)
	_btn_rematch.pressed.connect(_on_rematch_pressed)
	rbtns.add_child(_btn_rematch)

	_btn_result_exit = Button.new()
	_btn_result_exit.name = "ResultExitButton"
	_btn_result_exit.text = "Rời Sân"
	_btn_result_exit.focus_mode = Control.FOCUS_NONE
	_btn_result_exit.custom_minimum_size = Vector2(148.0, 48.0)
	_btn_result_exit.add_theme_font_size_override("font_size", 16)
	_btn_result_exit.add_theme_stylebox_override("normal", _style_btn_modal_exit)
	_btn_result_exit.add_theme_stylebox_override("hover", _style_btn_modal_exit)
	_btn_result_exit.add_theme_stylebox_override("pressed", _style_btn_modal_exit)
	_btn_result_exit.pressed.connect(_on_exit_pressed)
	rbtns.add_child(_btn_result_exit)


func _apply_safe_area() -> void:
	if _safe_root == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var win := get_window()
	var win_size := Vector2(win.size) if win != null else vp_size
	var pad := 12.0
	var inset_l := pad
	var inset_t := pad
	var inset_r := pad
	var inset_b := pad

	if OS.has_feature("mobile"):
		var screen_size := Vector2(DisplayServer.screen_get_size())
		var ref_size := screen_size if (screen_size.x > 0.0 and screen_size.y > 0.0) else win_size
		var safe := DisplayServer.get_display_safe_area()
		if ref_size.x > 0.0 and ref_size.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_size.x / ref_size.x
			var sy := vp_size.y / ref_size.y
			inset_l += clampf(float(safe.position.x) * sx, 0.0, vp_size.x * 0.22)
			inset_t += clampf(float(safe.position.y) * sy, 0.0, vp_size.y * 0.22)
			inset_r += clampf((ref_size.x - float(safe.end.x)) * sx, 0.0, vp_size.x * 0.22)
			inset_b += clampf((ref_size.y - float(safe.end.y)) * sy, 0.0, vp_size.y * 0.22)

	_safe_root.offset_left = inset_l
	_safe_root.offset_top = inset_t
	_safe_root.offset_right = -inset_r
	_safe_root.offset_bottom = -inset_b

	# Responsive clamp for narrow or ultrawide (19.5:9, e.g. iPhone 844x390) viewports -> >= 12px gap to Exit button!
	var safe_w := maxf(320.0, vp_size.x - inset_l - inset_r)
	if _scoreboard_panel != null:
		var max_sb_half := clampf((safe_w - 344.0) * 0.5, 150.0, 290.0)
		_scoreboard_panel.offset_left = -max_sb_half
		_scoreboard_panel.offset_right = max_sb_half
		if _scoreboard_panel.get_child_count() > 0:
			var sb_hb := _scoreboard_panel.get_child(0) as HBoxContainer
			if sb_hb != null:
				var compact := (safe_w < 820.0)
				sb_hb.add_theme_constant_override("separation", 6 if compact else 12)
				for ch in sb_hb.get_children():
					if ch is Label:
						(ch as Label).add_theme_font_size_override("font_size", 13 if compact else 17)
	if _hint_pill != null:
		var max_hint_w := clampf(safe_w - 286.0, 220.0, 456.0)
		_hint_pill.offset_right = 8.0 + max_hint_w


func _update_timing_overlay_position() -> void:
	if _timing_overlay == null:
		return
	var safe_size := _safe_root.size if _safe_root != null else Vector2(1256.0, 696.0)
	if safe_size.x < 100.0 or safe_size.y < 100.0:
		var vp := get_viewport()
		safe_size = vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)

	var screen_pt := Vector2(safe_size.x * 0.44, safe_size.y * 0.50)
	if _broadcast_cam != null and _broadcast_cam.is_inside_tree():
		var target_3d := _player_slot_pos + Vector3(0.0, 2.22, 0.0)
		if not _broadcast_cam.is_position_behind(target_3d):
			var unproj := _broadcast_cam.unproject_position(target_3d)
			var local_pt := unproj - (_safe_root.position if _safe_root != null else Vector2.ZERO)
			screen_pt = Vector2(
				clampf(local_pt.x, 140.0, maxf(140.0, safe_size.x - 310.0)),
				clampf(local_pt.y, 216.0, maxf(216.0, safe_size.y - 165.0))
			)

	_timing_overlay.ring_active = true
	_timing_overlay.ring_center = screen_pt
	_timing_overlay.current_u = clampf(_ball_u, 0.0, 1.0)
	_timing_overlay.queue_redraw()


func _update_action_button_visual() -> void:
	if _btn_action == null:
		return
	var err := absf(_ball_u - TARGET_U)
	if err <= PERFECT_HALF_WINDOW:
		_set_action_button_mode(2)
	elif err <= GOOD_HALF_WINDOW:
		_set_action_button_mode(1)
	else:
		_set_action_button_mode(0)


func _set_action_button_mode(mode: int) -> void:
	if _btn_action == null or _current_action_style_mode == mode:
		return
	_current_action_style_mode = mode
	var ui_ico_m := get_node_or_null("/root/UIIcons")
	match mode:
		2:
			_btn_action.add_theme_stylebox_override("normal", _style_action_perfect)
			_btn_action.add_theme_stylebox_override("hover", _style_action_perfect)
			_btn_action.text = "ĐẬP BÓNG NGAY!\n[PERFECT ZONE!]"
			if ui_ico_m != null and ui_ico_m.has_method("apply_button_icon"):
				ui_ico_m.call("apply_button_icon", _btn_action, "bolt", 22, Color(1.0, 0.94, 0.34))
		1:
			_btn_action.add_theme_stylebox_override("normal", _style_action_good)
			_btn_action.add_theme_stylebox_override("hover", _style_action_good)
			_btn_action.text = "ĐỠ / ĐẬP BÓNG!\n[Space / Chạm]"
			if ui_ico_m != null and ui_ico_m.has_method("apply_button_icon"):
				ui_ico_m.call("apply_button_icon", _btn_action, "volleyball", 22, Color.WHITE)
		_:
			_btn_action.add_theme_stylebox_override("normal", _style_action_idle)
			_btn_action.add_theme_stylebox_override("hover", _style_action_idle)
			_btn_action.text = "ĐỠ / ĐẬP BÓNG!\n[Space / Chạm]"
			if ui_ico_m != null and ui_ico_m.has_method("apply_button_icon"):
				ui_ico_m.call("apply_button_icon", _btn_action, "volleyball", 22, Color.WHITE)


func _refresh_scoreboard_ui() -> void:
	if _lbl_score_player != null:
		_lbl_score_player.text = str(_score_player)
	if _lbl_score_opponent != null:
		_lbl_score_opponent.text = str(_score_opponent)


func _update_status_text(msg: String) -> void:
	if _lbl_status != null:
		_lbl_status.text = msg


func _show_banner(msg: String, style_idx: int) -> void:
	if _banner_panel == null or _lbl_banner == null:
		return
	_lbl_banner.text = msg
	match style_idx:
		0:
			_banner_panel.add_theme_stylebox_override("panel", _style_banner_gold)
			_lbl_banner.add_theme_color_override("font_color", Color(1.0, 0.94, 0.34))
		1:
			_banner_panel.add_theme_stylebox_override("panel", _style_banner_good)
			_lbl_banner.add_theme_color_override("font_color", Color(0.62, 1.0, 0.78))
		_:
			_banner_panel.add_theme_stylebox_override("panel", _style_banner_miss)
			_lbl_banner.add_theme_color_override("font_color", Color(1.0, 0.72, 0.66))
	_banner_panel.visible = true
	_banner_panel.modulate.a = 1.0
	_banner_timer = 1.35


func _on_action_button_down() -> void:
	var now := Time.get_ticks_msec()
	if now - _action_debounce_msec < 120:
		return
	_action_debounce_msec = now
	if _active and _match_state == "PLAYER_WINDOW":
		trigger_timing_action()


func _on_rematch_pressed() -> void:
	_play_ui_click()
	if _active:
		_reset_match_state()


func _on_exit_pressed() -> void:
	_play_ui_click()
	stop_minigame()
