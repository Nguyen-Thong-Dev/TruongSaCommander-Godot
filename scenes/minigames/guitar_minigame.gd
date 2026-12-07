extends Node3D
class_name GuitarMinigame

## V3.0.0 Final Release — Interactive 4-Chord Acoustic Guitar Mini-Game ("Đêm Văn Nghệ Trường Sa")
## Song: "Nơi Đảo Xa · Khúc Hát Quân Dân" (88 BPM, ~39.3s, 24 melodic chord beats across C - G - Am - F)
##
## Features (Metal iOS 60 FPS Guardrails compliant):
## - Pure-GDScript Karplus-Strong 6-string Acoustic Guitar synthesis (0 MB external audio!) with
##   18ms sequential down-strum delay across strings, fractional-delay concert pitch tuning,
##   warm wooden body filtering, muted-string miss thump, rim-tap count-in & warm hall applause
## - 3D Cultural Night Stage Performance in Nhà Văn Hóa (library_hall):
##   * Thủ Trưởng seated naturally on a wooden stage stool facing South (+Z), holding & live-strumming
##     the sculpted 3D Acoustic Guitar (HumanoidRigHelper "guitar" + "play_guitar" + seated leg rig)
##   * 4–6 diverse swaying audience listeners on the crimson hall chairs who stand & wave/clap as Hype climbs
##   * Dedicated warm cinematic stage Camera3D + at most 1 unshadowed golden stage fill OmniLight3D
## - Responsive Safe-Area 4-lane rhythm highway + 4 ergonomic bottom thumb chord cards (16:9 & 19.5:9)
## - Clean deterministic test API, zero runtime allocations in hot paths, 0 ObjectDB leaks on exit

signal minigame_started()
signal minigame_finished(summary: Dictionary)

const SAMPLE_RATE: int = 22050
const STRUM_DELAY_SEC: float = 0.018
const BPM: float = 88.0
const BEAT_SEC: float = 60.0 / BPM # ~0.681818s
const INTRO_BEATS: int = 4
const OUTRO_SEC: float = 3.8
const LOOKAHEAD_SEC: float = 2.65
const PERFECT_WINDOW: float = 0.165
const GOOD_WINDOW: float = 0.340
const WRONG_CHORD_CONSUME_WINDOW: float = 0.240
const MISS_PASS_WINDOW: float = 0.360

const DEFAULT_STAGE_WORLD_POS := Vector3(0.0, -179.55, -3.55)
const DEFAULT_STAGE_YAW: float = PI
const STOOL_SEAT_HEIGHT: float = 0.52

const CHORD_NAMES: PackedStringArray = ["C", "G", "Am", "F"]
const CHORD_VI_NAMES: PackedStringArray = ["Đô trưởng", "Sol trưởng", "La thứ", "Fa trưởng"]
const CHORD_KEY_LABELS: PackedStringArray = ["[1]", "[2]", "[3]", "[4]"]
const CHORD_COLORS: Array[Color] = [
	Color(0.98, 0.78, 0.24), # 0: C  — Warm Gold
	Color(0.26, 0.76, 0.98), # 1: G  — Ocean Sky
	Color(0.96, 0.44, 0.52), # 2: Am — Coral Rose
	Color(0.24, 0.86, 0.58), # 3: F  — Sea Emerald
]

## Authentic open-position acoustic guitar string frequencies (Hz, low-to-high for down-strum)
const CHORD_STRING_FREQS: Array = [
	[130.81, 164.81, 196.00, 261.63, 329.63],         # 0: C  (C3-E3-G3-C4-E4)
	[98.00, 123.47, 146.83, 196.00, 246.94, 392.00],  # 1: G  (G2-B2-D3-G3-B3-G4)
	[110.00, 164.81, 220.00, 261.63, 329.63],         # 2: Am (A2-E3-A3-C4-E4)
	[87.31, 130.81, 174.61, 220.00, 261.63, 349.23],  # 3: F  (F2-C3-F3-A3-C4-F4)
]

## 24 Melodic Chord Beats — "Nơi Đảo Xa · Khúc Hát Quân Dân" (88 BPM, ~39.3s total)
## Format: [beat_number, chord_idx] (0=C, 1=G, 2=Am, 3=F)
const SONG_CHART_RAW: Array = [
	# Verse 1 — Đêm Trường Sa ấm áp
	[4, 0], [6, 1], [8, 2], [10, 3],
	[12, 0], [14, 1], [16, 2], [18, 3],
	# Verse 2 — Tình Quân Dân & Hải Đăng
	[20, 3], [22, 1], [24, 0], [26, 2],
	[28, 3], [30, 1], [32, 0], [34, 1],
	# (Beats 36..37: 2-beat warm vocal swell before Chorus!)
	# Chorus Finale — Khúc Hát Quân Dân Trường Sa
	[38, 0], [40, 1], [42, 2], [44, 3],
	[46, 0], [48, 1], [50, 3], [52, 0],
]

## Poetic Vietnamese Cultural Night subtitles synchronized to beat ranges [start_beat, text]
const SONG_LYRICS: Array = [
	[0.0, "Đêm Văn Nghệ Trường Sa — Khúc Hát Quân Dân (88 BPM) · Chuẩn bị..."],
	[3.5, "Nơi đảo xa trùng khơi, sóng vỗ bờ cát trắng đêm nay..."],
	[7.5, "Ánh đèn sân khấu ấm áp, nối tình đất liền với biển khơi..."],
	[11.5, "Tiếng đàn guitar mộc mạc, ngân vang dưới gió biển Trường Sa..."],
	[15.5, "Hoa bàng vuông nở trắng, tỏa hương dịu nhẹ khắp hiên nhà..."],
	[19.5, "Quân với dân một lòng, giữ từng tấc biển trời Tổ quốc..."],
	[23.5, "Tàu đất liền mang thư tới, gửi trọn niềm thương nhớ quê hương..."],
	[27.5, "Ngọn hải đăng soi sáng, dẫn lối tàu cá vượt trùng dương..."],
	[31.5, "Hát lên nào đồng đội ơi, đêm Trường Sa rạng rỡ nụ cười!"],
	[35.5, "Cả hội trường cùng vỗ tay hòa nhịp Khúc Hát Quân Dân!"],
	[37.5, "Trường Sa ơi, đảo xanh kiên cường giữa Biển Đông mênh mông..."],
	[41.5, "Tay trong tay quân dân hát, nhịp đàn hòa cùng tiếng sóng đêm..."],
	[45.5, "Gửi về đất liền yêu dấu, khúc ca bình yên nơi đầu sóng..."],
	[49.5, "Mãi trong tim người Việt Nam — Trường Sa thân yêu muôn đời!"],
	[53.5, "Khán phòng vang dội tiếng vỗ tay chúc mừng Thủ Trưởng!"],
]

## Front-row audience chair coordinates in library_hall (room-local, facing North -Z at yaw = 0.0)
const AUDIENCE_SEATS: Array[Dictionary] = [
	{
		"pos": Vector3(-1.75, 0.0, -0.55), "yaw": 0.0, "body_type": "male_adult",
		"spec": {"skin_tone": "fair", "uniform_style": "sailor_stripe", "shirt": Color.WHITE, "trousers": Color(0.14, 0.24, 0.42), "hat": "none"},
	},
	{
		"pos": Vector3(1.75, 0.0, -0.55), "yaw": 0.0, "body_type": "female_adult",
		"spec": {"skin_tone": "female_fair", "uniform_style": "ao_dai", "shirt": Color(0.88, 0.24, 0.30), "trousers": Color(0.96, 0.94, 0.92), "hat": "hair_bun"},
	},
	{
		"pos": Vector3(-2.67, 0.0, -0.55), "yaw": 0.0, "body_type": "male_adult",
		"spec": {"skin_tone": "tanned", "uniform_style": "khaki", "shirt": Color(0.74, 0.66, 0.46), "trousers": Color(0.52, 0.45, 0.30), "hat": "none"},
	},
	{
		"pos": Vector3(2.67, 0.0, -0.55), "yaw": 0.0, "body_type": "female_adult",
		"spec": {"skin_tone": "female_medium", "uniform_style": "civilian", "shirt": Color(0.26, 0.62, 0.68), "trousers": Color(0.18, 0.22, 0.30), "hat": "hair_bun"},
	},
	{
		"pos": Vector3(-1.75, 0.0, 1.25), "yaw": 0.0, "body_type": "child",
		"spec": {"skin_tone": "child", "uniform_style": "school_student", "shirt": Color(0.95, 0.96, 0.98), "trousers": Color(0.14, 0.24, 0.46), "hat": "pigtails"},
	},
	{
		"pos": Vector3(1.75, 0.0, 1.25), "yaw": 0.0, "body_type": "male_adult",
		"spec": {"skin_tone": "deep", "uniform_style": "civilian", "shirt": Color(0.24, 0.48, 0.72), "trousers": Color(0.22, 0.26, 0.32), "hat": "none"},
	},
]


# ==============================================================================
# INNER CLASS: Crisp Custom-Drawn 4-Lane Rhythm Highway (Zero-Allocation _draw!)
# ==============================================================================
class GuitarHighwayControl extends Control:
	var song_time: float = 0.0
	var lookahead_sec: float = LOOKAHEAD_SEC
	var beat_sec: float = BEAT_SEC
	var notes: Array[Dictionary] = []
	var lane_flash: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var lane_ripple: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var lane_ripple_col: Array[Color] = [
		Color(0.98, 0.78, 0.24),
		Color(0.26, 0.76, 0.98),
		Color(0.96, 0.44, 0.52),
		Color(0.24, 0.86, 0.58),
	]
	var feedback_text: String = ""
	var feedback_color: Color = Color(1.0, 0.90, 0.42)
	var feedback_timer: float = 0.0
	var count_in_text: String = ""
	var hype_pct: float = 22.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 10.0 or h <= 10.0:
			return
		var font := ThemeDB.fallback_font
		var lane_w := w * 0.25
		var hit_y := h - 26.0
		var top_y := 12.0
		var travel_h := maxf(40.0, hit_y - top_y)
		var hype_glow := clampf(hype_pct / 100.0, 0.0, 1.0)

		# Sleek dark warm-crimson glass highway backdrop (semi-transparent so 3D stage stays visible!)
		var bg_rect := Rect2(0.0, 0.0, w, h)
		draw_rect(bg_rect, Color(0.05, 0.07, 0.13, 0.56), true)
		var border_col := Color(0.96, 0.78, 0.34, 0.42 + hype_glow * 0.38)
		draw_rect(bg_rect, border_col, false, 2.0)

		# 4 subtly color-tinted lanes + vertical separators
		for li in range(4):
			var lx := float(li) * lane_w
			var c: Color = CHORD_COLORS[li]
			var flash_v := lane_flash[li]
			var lane_bg := Color(c.r, c.g, c.b, 0.06 + flash_v * 0.22)
			draw_rect(Rect2(lx + 2.0, 2.0, lane_w - 4.0, h - 4.0), lane_bg, true)
			if li > 0:
				draw_line(Vector2(lx, 6.0), Vector2(lx, h - 6.0), Color(1.0, 0.94, 0.82, 0.16), 1.0)

		# Scrolling gentle 88 BPM beat measure lines
		var first_beat := int(floor(song_time / beat_sec))
		var last_beat := int(ceil((song_time + lookahead_sec) / beat_sec))
		for b in range(maxi(0, first_beat), last_beat + 1):
			var bt := float(b) * beat_sec
			var dt := bt - song_time
			if dt < -0.15 or dt > lookahead_sec:
				continue
			var u := 1.0 - (dt / lookahead_sec)
			var by := top_y + u * travel_h
			if by >= top_y and by <= h - 6.0:
				var is_bar := (b % 4 == 0)
				var line_col := Color(1.0, 0.90, 0.62, 0.28 if is_bar else 0.11)
				draw_line(Vector2(6.0, by), Vector2(w - 6.0, by), line_col, 1.5 if is_bar else 1.0)

		# Glowing Golden Hit-Line across all 4 lanes
		var pulse := 0.5 + 0.5 * sin((song_time / beat_sec) * TAU)
		draw_line(
			Vector2(6.0, hit_y),
			Vector2(w - 6.0, hit_y),
			Color(1.0, 0.88, 0.42, 0.55 + pulse * 0.25 + hype_glow * 0.15),
			3.0
		)

		# 4 Fret Target Rings on Hit-Line + Expanding Hit Ripples
		for li in range(4):
			var cx := (float(li) + 0.5) * lane_w
			var c: Color = CHORD_COLORS[li]
			var flash_v := lane_flash[li]
			var ring_r := 15.0 + flash_v * 5.0
			draw_circle(Vector2(cx, hit_y), ring_r, Color(c.r, c.g, c.b, 0.18 + flash_v * 0.38))
			draw_arc(Vector2(cx, hit_y), ring_r, 0.0, TAU, 24, Color(c.r, c.g, c.b, 0.78 + flash_v * 0.22), 2.2, true)
			if lane_ripple[li] > 0.01:
				var rp := 1.0 - lane_ripple[li]
				var rc: Color = lane_ripple_col[li]
				draw_arc(
					Vector2(cx, hit_y),
					16.0 + rp * 34.0,
					0.0,
					TAU,
					24,
					Color(rc.r, rc.g, rc.b, lane_ripple[li] * 0.85),
					3.0 * lane_ripple[li],
					true
				)
			if font != null:
				var cname := CHORD_NAMES[li]
				var tw := font.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(
					font,
					Vector2(cx - tw * 0.5, hit_y + 5.0),
					cname,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					13,
					Color(1.0, 0.99, 0.94, 0.92)
				)

		# Gliding Glowing Chord Notes
		for i in range(notes.size()):
			var note: Dictionary = notes[i]
			var state: int = int(note["state"])
			if state != 0:
				continue
			var bt: float = float(note["time"])
			var dt := bt - song_time
			if dt > lookahead_sec or dt < -MISS_PASS_WINDOW:
				continue
			var u := 1.0 - (dt / lookahead_sec)
			var ny := top_y + u * travel_h
			var li: int = int(note["chord"])
			var cx := (float(li) + 0.5) * lane_w
			var c: Color = CHORD_COLORS[li]
			var near_hit := clampf(1.0 - absf(dt) / 0.35, 0.0, 1.0)
			var nw := minf(lane_w - 18.0, 96.0) + near_hit * 8.0
			var nh := 24.0 + near_hit * 4.0
			var alpha := clampf(u * 3.8, 0.15, 1.0)
			if dt < 0.0:
				alpha *= clampf(1.0 + dt / MISS_PASS_WINDOW, 0.25, 1.0)

			# Outer warm halo
			var halo_rect := Rect2(cx - nw * 0.5 - 4.0, ny - nh * 0.5 - 4.0, nw + 8.0, nh + 8.0)
			draw_rect(halo_rect, Color(c.r, c.g, c.b, (0.24 + near_hit * 0.28) * alpha), true)
			# Crisp luminous chord pill
			var pill_rect := Rect2(cx - nw * 0.5, ny - nh * 0.5, nw, nh)
			draw_rect(pill_rect, Color(c.r, c.g, c.b, 0.92 * alpha), true)
			draw_rect(pill_rect, Color(1.0, 0.99, 0.92, (0.78 + near_hit * 0.22) * alpha), false, 2.0)
			# Inner highlight bar
			draw_rect(
				Rect2(cx - nw * 0.42, ny - nh * 0.36, nw * 0.84, 5.0),
				Color(1.0, 1.0, 1.0, 0.36 * alpha),
				true
			)
			if font != null:
				var lbl := CHORD_NAMES[li]
				var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				draw_string(
					font,
					Vector2(cx - tw * 0.5, ny + 5.5),
					lbl,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					15,
					Color(0.06, 0.08, 0.12, alpha)
				)

		# Gentle count-in banner (first 4 beats)
		if not count_in_text.is_empty() and font != null:
			var c_sz := font.get_string_size(count_in_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			var c_pos := Vector2((w - c_sz.x) * 0.5, h * 0.42)
			draw_rect(
				Rect2(c_pos.x - 16.0, c_pos.y - 20.0, c_sz.x + 32.0, 30.0),
				Color(0.08, 0.10, 0.18, 0.78),
				true
			)
			draw_string(font, c_pos, count_in_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.90, 0.46))

		# Floating Hit/Miss feedback popup
		if feedback_timer > 0.0 and not feedback_text.is_empty() and font != null:
			var fa := clampf(feedback_timer / 0.25, 0.0, 1.0)
			var lift := (1.0 - clampf(feedback_timer / 0.85, 0.0, 1.0)) * 22.0
			var f_sz := font.get_string_size(feedback_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
			var f_pos := Vector2((w - f_sz.x) * 0.5, hit_y - 36.0 - lift)
			draw_string(
				font,
				f_pos + Vector2(1.5, 1.5),
				feedback_text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				18,
				Color(0.02, 0.03, 0.06, fa * 0.82)
			)
			draw_string(
				font,
				f_pos,
				feedback_text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				18,
				Color(feedback_color.r, feedback_color.g, feedback_color.b, fa)
			)


# ==============================================================================
# RUNTIME STATE
# ==============================================================================
var _active: bool = false
var _phase: String = "idle" # "idle" | "intro" | "playing" | "finished"
var _is_headless: bool = false

# Player & room restore state
var _player: Node3D = null
var _player_rig: Dictionary = {}
var _room_root: Node3D = null
var _stage_world_pos: Vector3 = DEFAULT_STAGE_WORLD_POS
var _stage_yaw: float = DEFAULT_STAGE_YAW
var _room_origin: Vector3 = Vector3(0.0, -180.0, 0.0)

var _saved_player_pos: Vector3 = Vector3.ZERO
var _saved_player_rot: Vector3 = Vector3.ZERO
var _saved_player_physics: bool = true
var _saved_player_visible: bool = true
var _saved_avatar_visible: bool = false
var _saved_avatar_rot: Vector3 = Vector3.ZERO
var _saved_collider_disabled: bool = false
var _saved_prev_prop: String = "none"
var _prev_camera: Camera3D = null
var _room_guitar_prop: Node3D = null
var _saved_room_guitar_vis: bool = true
var _paused_ambient_guitar: bool = false

# 3D Stage & Audience nodes (owned cleanly under _stage_root)
var _stage_root: Node3D = null
var _stage_cam: Camera3D = null
var _stage_fill_light: OmniLight3D = null
var _stage_glow_mat: StandardMaterial3D = null
var _audience_entries: Array[Dictionary] = []
var _hidden_stage_npcs: Array[Node3D] = []
var _hidden_stage_npcs_vis: Array[bool] = []

# Pure-GDScript Karplus-Strong Audio Bank
var _wav_chords: Array[AudioStreamWAV] = []
var _wav_miss: AudioStreamWAV = null
var _wav_applause: AudioStreamWAV = null
var _wav_cheer_short: AudioStreamWAV = null
var _wav_count_in: AudioStreamWAV = null

var _guitar_players: Array[AudioStreamPlayer] = []
var _guitar_voice_idx: int = 0
var _sfx_player: AudioStreamPlayer = null
var _applause_player: AudioStreamPlayer = null
var _metronome_player: AudioStreamPlayer = null

# Song & Score State
var _notes: Array[Dictionary] = []
var _song_time: float = 0.0
var _song_duration: float = 39.25
var _last_count_in_beat: int = -1
var _perfect_count: int = 0
var _good_count: int = 0
var _miss_count: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _score: int = 0
var _hype_pct: float = 22.0
var _last_hype_milestone: int = 0
var _song_completed: bool = false
var _rewards_awarded: bool = false
var _last_prestige_award: float = 0.0
var _last_morale_award: float = 0.0
var _last_stamina_award: float = 0.0
var _current_lyric: String = ""

# Live 3D Animation State (zero-allocation per frame)
var _guitar_anim_time: float = 0.0
var _strum_burst: float = 0.0
var _active_fret_chord: int = 0
var _cam_time: float = 0.0
var _light_pulse: float = 0.0
var _audience_cheer_burst: float = 0.0

# Safe-Area UI Tree
var _ui_layer: CanvasLayer = null
var _safe_root: Control = null
var _hud_container: Control = null
var _top_left_pill: PanelContainer = null
var _top_right_group: HBoxContainer = null
var _lbl_song_title: Label = null
var _lbl_song_clock: Label = null
var _song_progress_bar: ProgressBar = null
var _top_right_panel: PanelContainer = null
var _lbl_hype_value: Label = null
var _hype_bar: ProgressBar = null
var _lbl_combo: Label = null
var _btn_exit: Button = null
var _lyric_panel: PanelContainer = null
var _lbl_lyric: Label = null
var _highway: GuitarHighwayControl = null
var _chord_bar: HBoxContainer = null
var _chord_buttons: Array[Button] = []
var _chord_normal_styles: Array[StyleBoxFlat] = []
var _chord_flash_styles: Array[StyleBoxFlat] = []
var _chord_btn_flash_timers: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

# Performance Rank Summary Card
var _rank_dimmer: ColorRect = null
var _rank_panel: PanelContainer = null
var _lbl_rank_badge: Label = null
var _lbl_rank_tagline: Label = null
var _lbl_rank_stats: Label = null
var _lbl_rank_rewards: Label = null
var _btn_replay: Button = null
var _btn_rank_exit: Button = null

var _viewport_connected: bool = false
var _sfx_initialized: bool = false


# ==============================================================================
# LIFECYCLE
# ==============================================================================
func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_song_duration = float(SONG_CHART_RAW[SONG_CHART_RAW.size() - 1][0]) * BEAT_SEC + OUTRO_SEC
	_build_audio_players()
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
		_viewport_connected = true
	_apply_safe_area()


func _ensure_sfx_ready() -> void:
	if _sfx_initialized:
		return
	_sfx_initialized = true
	if _guitar_players.is_empty():
		_build_audio_players()
	_synthesize_all_audio()


func _exit_tree() -> void:
	var vp := get_viewport()
	if _viewport_connected and vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	_viewport_connected = false

	if _active:
		_cleanup_active_session(false)

	# Stop and null ALL AudioStreamPlayers & cached AudioStreamWAVs -> 0 ObjectDB leaks!
	for p: AudioStreamPlayer in _guitar_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_guitar_players.clear()

	for p: AudioStreamPlayer in [_sfx_player, _applause_player, _metronome_player]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_player = null
	_applause_player = null
	_metronome_player = null

	_wav_chords.clear()
	_wav_miss = null
	_wav_applause = null
	_wav_cheer_short = null
	_wav_count_in = null
	_sfx_initialized = false

	_teardown_stage_3d()
	_notes.clear()
	_chord_buttons.clear()
	_chord_normal_styles.clear()
	_chord_flash_styles.clear()
	_player = null
	_player_rig.clear()
	_room_root = null
	_prev_camera = null
	_room_guitar_prop = null


# ==============================================================================
# UNIFORM PUBLIC API CONTRACT
# ==============================================================================
func is_active() -> bool:
	return _active


func start_minigame(player: Node3D, context: Dictionary = {}) -> void:
	_ensure_sfx_ready()
	if _active:
		_cleanup_active_session(false)

	_player = player
	_room_root = context.get("room_root", null) as Node3D
	_stage_world_pos = context.get("stage_world_pos", DEFAULT_STAGE_WORLD_POS) as Vector3
	_stage_yaw = float(context.get("stage_yaw", DEFAULT_STAGE_YAW))

	if _room_root != null and is_instance_valid(_room_root):
		_room_origin = _room_root.global_position
	else:
		# Stage surface is +0.45m above room floor and z=-3.55 inside library_hall
		_room_origin = Vector3(_stage_world_pos.x, _stage_world_pos.y - 0.45, _stage_world_pos.z + 3.55)

	_active = true
	var gs := _get_game_state()
	if gs != null:
		gs.set("minigame_active", true)
		if gs.has_method("release_mouse_capture"):
			gs.call("release_mouse_capture")

	_duck_ambient_guitar(true)
	_capture_and_stage_player()
	_build_stage_3d()
	_reset_song_state()

	if _ui_layer != null:
		_ui_layer.visible = true
	if _hud_container != null:
		_hud_container.visible = true
	if _rank_dimmer != null:
		_rank_dimmer.visible = false
	if _rank_panel != null:
		_rank_panel.visible = false
	_apply_safe_area()
	_refresh_ui_labels()

	minigame_started.emit()


func stop_minigame() -> void:
	if not _active:
		return
	var summary := _build_summary_dict(_song_completed)
	_cleanup_active_session(true)
	minigame_finished.emit(summary)


## Deterministic chord input helper & live gameplay strum entry point.
## chord_idx: 0=C, 1=G, 2=Am, 3=F. Returns "PERFECT", "GOOD", or "MISS".
func press_chord(chord_idx: int) -> String:
	if not _active or _phase == "finished":
		return "MISS"
	var idx := clampi(chord_idx, 0, 3)
	_active_fret_chord = idx
	_trigger_chord_button_flash(idx)

	if _highway != null:
		_highway.lane_flash[idx] = 1.0

	# 1. Look for the nearest matching unresolved note within the generous hit window
	var best_match_i := -1
	var best_match_abs := INF
	var nearest_any_i := -1
	var nearest_any_abs := INF

	for i in range(_notes.size()):
		var note: Dictionary = _notes[i]
		if int(note["state"]) != 0:
			continue
		var dt := absf(_song_time - float(note["time"]))
		if dt < nearest_any_abs:
			nearest_any_abs = dt
			nearest_any_i = i
		if int(note["chord"]) == idx and dt < best_match_abs:
			best_match_abs = dt
			best_match_i = i

	# Tight PERFECT or generous GOOD match on the right chord
	if best_match_i >= 0 and best_match_abs <= GOOD_WINDOW:
		var is_perfect := best_match_abs <= PERFECT_WINDOW
		_notes[best_match_i]["state"] = 1 if is_perfect else 2
		_play_guitar_chord(idx)
		_strum_burst = 1.0
		_light_pulse = 1.0 if is_perfect else 0.65
		_combo += 1
		if _combo > _max_combo:
			_max_combo = _combo

		if is_perfect:
			_perfect_count += 1
			_score += 100 + mini(_combo, 12) * 10
			_adjust_hype(5.5)
			_audience_cheer_burst = 0.85
			_show_highway_feedback(idx, "TUYỆT VỜI!", Color(1.0, 0.90, 0.34), true)
			_refresh_ui_labels()
			return "PERFECT"
		else:
			_good_count += 1
			_score += 65 + mini(_combo, 10) * 5
			_adjust_hype(3.5)
			_audience_cheer_burst = 0.50
			_show_highway_feedback(idx, "ẤM ÁP!", Color(0.56, 0.96, 0.88), true)
			_refresh_ui_labels()
			return "GOOD"

	# Off-beat or wrong chord -> cozy soft muted string pluck (never harsh!)
	if nearest_any_i >= 0 and nearest_any_abs <= WRONG_CHORD_CONSUME_WINDOW:
		_notes[nearest_any_i]["state"] = 3
		_miss_count += 1
	_combo = 0
	_adjust_hype(-2.0)
	_play_muted_miss()
	_strum_burst = 0.38
	_show_highway_feedback(idx, "Chậm nhịp một chút...", Color(0.88, 0.82, 0.92), false)
	_refresh_ui_labels()
	return "MISS"


func get_song_progress() -> Dictionary:
	var total := _notes.size()
	var resolved := _perfect_count + _good_count + _miss_count
	var next_idx := -1
	var next_chord := -1
	var next_time := -1.0
	for i in range(total):
		if int(_notes[i]["state"]) == 0:
			next_idx = i
			next_chord = int(_notes[i]["chord"])
			next_time = float(_notes[i]["time"])
			break
	var acc := _compute_accuracy_pct()
	return {
		"active": _active,
		"phase": _phase,
		"song_time": _song_time,
		"song_duration": _song_duration,
		"bpm": BPM,
		"total_notes": total,
		"resolved_notes": resolved,
		"next_note_idx": next_idx,
		"next_chord_idx": next_chord,
		"next_beat_time": next_time,
		"perfect_count": _perfect_count,
		"good_count": _good_count,
		"miss_count": _miss_count,
		"combo": _combo,
		"max_combo": _max_combo,
		"score": _score,
		"accuracy_pct": acc,
		"hype_pct": _hype_pct,
		"rank": _compute_rank(acc, _hype_pct),
		"progress_ratio": clampf(_song_time / maxf(_song_duration, 0.1), 0.0, 1.0),
		"lyric": _current_lyric,
	}


func get_hype_pct() -> float:
	return _hype_pct


## Diagnostic / verification getter for pre-synthesized Karplus-Strong PCM audio clips.
func get_synthesized_audio_stats() -> Dictionary:
	var chord_bytes: Array[int] = []
	for wav: AudioStreamWAV in _wav_chords:
		chord_bytes.append(wav.data.size() if wav != null else 0)
	return {
		"sample_rate": SAMPLE_RATE,
		"chord_count": _wav_chords.size(),
		"chord_pcm_bytes": chord_bytes,
		"miss_pcm_bytes": _wav_miss.data.size() if _wav_miss != null else 0,
		"applause_pcm_bytes": _wav_applause.data.size() if _wav_applause != null else 0,
		"cheer_pcm_bytes": _wav_cheer_short.data.size() if _wav_cheer_short != null else 0,
		"count_in_pcm_bytes": _wav_count_in.data.size() if _wav_count_in != null else 0,
	}


# ==============================================================================
# INPUT HANDLING (Consumes 1/2/3/4 & Esc cleanly while active!)
# ==============================================================================
func _input(event: InputEvent) -> void:
	if not _active:
		return
	var gs := _get_game_state()
	if gs != null and (bool(gs.get("title_screen_open")) or bool(gs.get("tablet_open")) or bool(gs.get("cinematic_playing"))):
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		var vp := get_viewport()
		match ke.keycode:
			KEY_ESCAPE:
				if vp != null:
					vp.set_input_as_handled()
				stop_minigame()
			KEY_1, KEY_KP_1:
				if vp != null:
					vp.set_input_as_handled()
				press_chord(0)
			KEY_2, KEY_KP_2:
				if vp != null:
					vp.set_input_as_handled()
				press_chord(1)
			KEY_3, KEY_KP_3:
				if vp != null:
					vp.set_input_as_handled()
				press_chord(2)
			KEY_4, KEY_KP_4:
				if vp != null:
					vp.set_input_as_handled()
				press_chord(3)


# ==============================================================================
# MAIN FRAME LOOP (Zero per-frame allocations!)
# ==============================================================================
func _process(delta: float) -> void:
	if not _active:
		return
	var dt := minf(delta, 0.1)
	_cam_time += dt
	_light_pulse = move_toward(_light_pulse, 0.0, dt * 2.8)
	_strum_burst = move_toward(_strum_burst, 0.0, dt * 3.6)
	_audience_cheer_burst = move_toward(_audience_cheer_burst, 0.0, dt * 1.4)

	if _phase == "intro" or _phase == "playing":
		_song_time += dt
		_update_count_in()
		_update_expired_notes()
		_update_lyric_line()
		if _song_time >= float(INTRO_BEATS) * BEAT_SEC - 0.35 and _phase == "intro":
			_phase = "playing"
		if _song_time >= _song_duration:
			_complete_song()

	_update_player_guitar_pose(dt)
	_update_audience_animation(dt)
	_update_stage_camera_and_lighting(dt)
	_update_highway_visuals(dt)
	_update_button_flashes(dt)


func _reset_song_state() -> void:
	_notes.clear()
	for i in range(SONG_CHART_RAW.size()):
		var entry: Array = SONG_CHART_RAW[i]
		var beat_num := float(entry[0])
		var chord_idx := int(entry[1])
		_notes.append({
			"idx": i,
			"beat": beat_num,
			"time": beat_num * BEAT_SEC,
			"chord": chord_idx,
			"state": 0, # 0=pending, 1=perfect, 2=good, 3=miss
		})

	_song_time = 0.0
	_phase = "intro"
	_last_count_in_beat = -1
	_perfect_count = 0
	_good_count = 0
	_miss_count = 0
	_combo = 0
	_max_combo = 0
	_score = 0
	_hype_pct = 22.0
	_last_hype_milestone = 0
	_song_completed = false
	_rewards_awarded = false
	_last_prestige_award = 0.0
	_last_morale_award = 0.0
	_last_stamina_award = 0.0
	_strum_burst = 0.0
	_active_fret_chord = 0
	_light_pulse = 0.0
	_audience_cheer_burst = 0.0
	_current_lyric = str(SONG_LYRICS[0][1])

	if _highway != null:
		_highway.notes = _notes
		_highway.song_time = 0.0
		_highway.hype_pct = _hype_pct
		_highway.feedback_text = ""
		_highway.feedback_timer = 0.0
		_highway.count_in_text = "Chuẩn bị... 4"
		for li in range(4):
			_highway.lane_flash[li] = 0.0
			_highway.lane_ripple[li] = 0.0
		_highway.queue_redraw()

	if _rank_dimmer != null:
		_rank_dimmer.visible = false
	if _rank_panel != null:
		_rank_panel.visible = false
	if _hud_container != null:
		_hud_container.visible = true
	_refresh_ui_labels()


func _update_count_in() -> void:
	var beat_idx := int(floor(_song_time / BEAT_SEC))
	if beat_idx < INTRO_BEATS:
		if beat_idx != _last_count_in_beat:
			_last_count_in_beat = beat_idx
			_play_count_in_tap(beat_idx == 0)
		if _highway != null:
			var remain := INTRO_BEATS - beat_idx
			_highway.count_in_text = "Nhịp đếm vào bài... %d" % remain
	elif _highway != null and not _highway.count_in_text.is_empty():
		_highway.count_in_text = ""


func _update_expired_notes() -> void:
	var any_expired := false
	for i in range(_notes.size()):
		var note: Dictionary = _notes[i]
		if int(note["state"]) != 0:
			continue
		if _song_time - float(note["time"]) > MISS_PASS_WINDOW:
			note["state"] = 3
			_miss_count += 1
			_combo = 0
			_adjust_hype(-2.0)
			any_expired = true
			if _highway != null and _highway.feedback_timer <= 0.15:
				_highway.feedback_text = "Chậm nhịp một chút..."
				_highway.feedback_color = Color(0.88, 0.82, 0.92)
				_highway.feedback_timer = 0.65
	if any_expired:
		_refresh_ui_labels()


func _update_lyric_line() -> void:
	var cur_beat := _song_time / BEAT_SEC
	var chosen := str(SONG_LYRICS[0][1])
	for i in range(SONG_LYRICS.size()):
		var entry: Array = SONG_LYRICS[i]
		if cur_beat >= float(entry[0]):
			chosen = str(entry[1])
		else:
			break
	if chosen != _current_lyric:
		_current_lyric = chosen
		if _lbl_lyric != null:
			_lbl_lyric.text = _current_lyric


func _adjust_hype(delta_pct: float) -> void:
	_hype_pct = clampf(_hype_pct + delta_pct, 10.0, 100.0)
	var milestone := 0
	if _hype_pct >= 98.0:
		milestone = 3
	elif _hype_pct >= 78.0:
		milestone = 2
	elif _hype_pct >= 52.0:
		milestone = 1
	if milestone > _last_hype_milestone:
		_last_hype_milestone = milestone
		_play_short_cheer()


func _complete_song() -> void:
	if _phase == "finished":
		return
	# Mark any lingering unplayed notes cleanly
	for i in range(_notes.size()):
		if int(_notes[i]["state"]) == 0:
			_notes[i]["state"] = 3
			_miss_count += 1

	_phase = "finished"
	_song_completed = true
	_audience_cheer_burst = 1.0
	_light_pulse = 1.0
	_play_applause()

	var acc := _compute_accuracy_pct()
	var rank := _compute_rank(acc, _hype_pct)
	if not _rewards_awarded:
		_rewards_awarded = true
		_last_prestige_award = 5.0 if rank == "S" else 3.0
		_last_morale_award = 6.0
		_last_stamina_award = 25.0
		var gs := _get_game_state()
		if gs != null:
			if gs.has_method("add_prestige"):
				gs.call("add_prestige", _last_prestige_award)
			if gs.has_method("add_morale"):
				gs.call("add_morale", _last_morale_award)
			if gs.has_method("add_stamina"):
				gs.call("add_stamina", _last_stamina_award)
			if gs.has_method("apply_buff"):
				gs.call("apply_buff", "Khí thế văn nghệ", 120.0)
		var life_ev := _get_life_events()
		if life_ev != null and life_ev.has_method("unlock_diary"):
			life_ev.call("unlock_diary", "d21")

	_refresh_ui_labels()
	_show_rank_card(rank, acc)


func _compute_accuracy_pct() -> float:
	var total := _notes.size()
	if total <= 0:
		return 100.0
	var weighted := float(_perfect_count) * 1.0 + float(_good_count) * 0.75
	return clampf((weighted / float(total)) * 100.0, 0.0, 100.0)


func _compute_rank(acc_pct: float, hype: float) -> String:
	if acc_pct >= 82.0 and hype >= 78.0:
		return "S"
	if acc_pct >= 55.0:
		return "A"
	return "B"


func _build_summary_dict(completed: bool) -> Dictionary:
	var acc := _compute_accuracy_pct()
	var rank := _compute_rank(acc, _hype_pct)
	var toast_msg := ""
	if completed:
		toast_msg = "[VĂN NGHỆ] Đêm Văn Nghệ Trường Sa hoàn thành · Hạng %s (%.0f%% chính xác · Nhiệt huyết %.0f%%)! (+%.0f Uy tín · +%.0f Quân Dân · +%.0f Thể lực)" % [
			rank, acc, _hype_pct, _last_prestige_award, _last_morale_award, _last_stamina_award,
		]
	else:
		toast_msg = "[VĂN NGHỆ] Thủ Trưởng tạm rời sân khấu Nhà Văn Hóa."
	return {
		"minigame_id": "guitar",
		"song_title": "Nơi Đảo Xa · Khúc Hát Quân Dân",
		"completed": completed,
		"rank": rank,
		"score": _score,
		"perfect": _perfect_count,
		"good": _good_count,
		"miss": _miss_count,
		"total_notes": _notes.size(),
		"accuracy_pct": acc,
		"max_combo": _max_combo,
		"hype_pct": _hype_pct,
		"prestige_awarded": _last_prestige_award,
		"morale_awarded": _last_morale_award,
		"stamina_awarded": _last_stamina_award,
		"toast": toast_msg,
	}


# ==============================================================================
# PLAYER STAGING & CLEAN RESTORATION
# ==============================================================================
func _capture_and_stage_player() -> void:
	_player_rig.clear()
	_prev_camera = null
	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	# Temporarily hide room's static guitar-on-stand since Thủ Trưởng picked it up!
	_room_guitar_prop = null
	if _room_root != null and is_instance_valid(_room_root):
		var gnode := _room_root.find_child("AcousticGuitarProp", true, false) as Node3D
		if gnode != null:
			_room_guitar_prop = gnode
			_saved_room_guitar_vis = gnode.visible
			gnode.visible = false

	if _player == null or not is_instance_valid(_player):
		return

	_saved_player_pos = _player.global_position
	_saved_player_rot = _player.rotation
	_saved_player_physics = _player.is_physics_processing()
	_saved_player_visible = _player.visible

	_player.set_physics_process(false)
	if _player is CharacterBody3D:
		(_player as CharacterBody3D).velocity = Vector3.ZERO

	var col := _player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null:
		_saved_collider_disabled = col.disabled
		col.disabled = true

	var avatar_root := _player.get_node_or_null("AvatarRoot") as Node3D
	if avatar_root != null:
		_saved_avatar_visible = avatar_root.visible
		_saved_avatar_rot = avatar_root.rotation
		avatar_root.visible = true
		avatar_root.rotation = Vector3.ZERO

	var p_cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if p_cam != null:
		p_cam.current = false

	_player.global_position = _stage_world_pos
	_player.rotation = Vector3(0.0, _stage_yaw, 0.0)
	_player.visible = true

	var rig_v: Variant = _player.get("_rig")
	if rig_v is Dictionary and not (rig_v as Dictionary).is_empty():
		_player_rig = rig_v as Dictionary
		_saved_prev_prop = str(_player_rig.get("active_prop", "none"))
		HumanoidRigHelper.set_prop(_player_rig, "guitar")
		_apply_seated_guitar_pose(_player_rig, 0.0, 1.0, 0.0, 0)


func _cleanup_active_session(restore_camera: bool) -> void:
	_active = false
	_phase = "idle"

	for p: AudioStreamPlayer in _guitar_players:
		if is_instance_valid(p):
			p.stop()
	for p: AudioStreamPlayer in [_sfx_player, _applause_player, _metronome_player]:
		if is_instance_valid(p):
			p.stop()

	_duck_ambient_guitar(false)

	if _ui_layer != null and is_instance_valid(_ui_layer):
		_ui_layer.visible = false
	if _rank_dimmer != null and is_instance_valid(_rank_dimmer):
		_rank_dimmer.visible = false
	if _rank_panel != null and is_instance_valid(_rank_panel):
		_rank_panel.visible = false

	if _stage_cam != null and is_instance_valid(_stage_cam):
		_stage_cam.current = false

	if _room_guitar_prop != null and is_instance_valid(_room_guitar_prop):
		_room_guitar_prop.visible = _saved_room_guitar_vis
	_room_guitar_prop = null

	if _player != null and is_instance_valid(_player):
		if not _player_rig.is_empty():
			HumanoidRigHelper.set_prop(_player_rig, _saved_prev_prop)
			HumanoidRigHelper.apply_pose(_player_rig, "idle", 0.0, 1.0, 1.0)
		_player.global_position = _saved_player_pos
		_player.rotation = _saved_player_rot
		_player.visible = _saved_player_visible
		if _player is CharacterBody3D:
			(_player as CharacterBody3D).velocity = Vector3.ZERO
		var col := _player.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			col.disabled = _saved_collider_disabled
		var avatar_root := _player.get_node_or_null("AvatarRoot") as Node3D
		if avatar_root != null:
			avatar_root.visible = _saved_avatar_visible
			avatar_root.rotation = _saved_avatar_rot
		_player.set_physics_process(_saved_player_physics)

	if restore_camera:
		if _prev_camera != null and is_instance_valid(_prev_camera):
			_prev_camera.current = true
			_prev_camera.make_current()
		elif _player != null and is_instance_valid(_player):
			var p_cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
			if p_cam != null:
				p_cam.current = true
				p_cam.make_current()

	var gs := _get_game_state()
	if gs != null:
		gs.set("minigame_active", false)
		if gs.has_method("release_mouse_capture"):
			gs.call("release_mouse_capture")

	_teardown_stage_3d()
	_player = null
	_player_rig.clear()
	_prev_camera = null


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _get_life_events() -> Node:
	return get_node_or_null("/root/IslandLifeEvents")


func _get_audio_manager() -> Node:
	return get_node_or_null("/root/AudioManager")


func _duck_ambient_guitar(paused: bool) -> void:
	var am := _get_audio_manager()
	if am == null:
		return
	var loop_v: Variant = am.get("_guitar_loop_player")
	if loop_v is AudioStreamPlayer and is_instance_valid(loop_v):
		var ap := loop_v as AudioStreamPlayer
		if paused:
			if not ap.stream_paused:
				ap.stream_paused = true
				_paused_ambient_guitar = true
		elif _paused_ambient_guitar:
			ap.stream_paused = false
			_paused_ambient_guitar = false


# ==============================================================================
# 3D STAGE STOOL, GOLDEN GLOW, CINEMATIC CAMERA & SWAYING AUDIENCE
# ==============================================================================
func _build_stage_3d() -> void:
	_teardown_stage_3d()

	_stage_root = Node3D.new()
	_stage_root.name = "GuitarStageRuntime"
	_stage_root.top_level = true
	add_child(_stage_root)

	# Forward direction Thủ Trưởng faces (local -Z rotated by _stage_yaw)
	var fwd := Vector3(-sin(_stage_yaw), 0.0, -cos(_stage_yaw)).normalized()
	var right := Vector3(cos(_stage_yaw), 0.0, -sin(_stage_yaw)).normalized()

	# 1. Sculpted Wooden Musician Stool at stage_world_pos (cast_shadow = OFF, zero collider!)
	_build_musician_stool(_stage_world_pos - fwd * 0.05)

	# 2. Subtle Warm Golden Stage Floor Halo (emissive, unshadowed, breathes with beat & hype!)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.72
	ring_mesh.outer_radius = 0.80
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 8
	_stage_glow_mat = StandardMaterial3D.new()
	_stage_glow_mat.albedo_color = Color(1.0, 0.84, 0.36, 0.42)
	_stage_glow_mat.emission_enabled = true
	_stage_glow_mat.emission = Color(1.0, 0.80, 0.32)
	_stage_glow_mat.emission_energy_multiplier = 0.9
	_stage_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stage_glow_mat.roughness = 0.40
	ring_mesh.material = _stage_glow_mat

	var glow_mi := MeshInstance3D.new()
	glow_mi.name = "StageWarmHalo"
	glow_mi.mesh = ring_mesh
	glow_mi.position = _stage_world_pos + Vector3(0.0, 0.022, 0.0)
	glow_mi.scale = Vector3(1.0, 0.20, 1.0)
	glow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage_root.add_child(glow_mi)

	# 3. Single Unshadowed Warm Golden Stage Fill Light (ZERO dynamic shadows — Metal 60 FPS!)
	_stage_fill_light = OmniLight3D.new()
	_stage_fill_light.name = "StageWarmFillLight"
	_stage_fill_light.light_color = Color(1.0, 0.88, 0.62)
	_stage_fill_light.light_energy = 0.90
	_stage_fill_light.omni_range = 8.5
	_stage_fill_light.omni_attenuation = 1.2
	_stage_fill_light.shadow_enabled = false
	_stage_fill_light.position = _stage_world_pos + fwd * 1.45 + Vector3(0.0, 1.85, 0.0)
	_stage_root.add_child(_stage_fill_light)

	# 4. Warm Cinematic Stage Camera3D framing Thủ Trưởng + Guitar + Crimson Stage + Audience!
	_stage_cam = Camera3D.new()
	_stage_cam.name = "GuitarStageCamera"
	_stage_cam.fov = 56.0
	_stage_cam.near = 0.12
	_stage_cam.far = 60.0
	_stage_root.add_child(_stage_cam)

	var cam_pos := _stage_world_pos + fwd * 5.55 - right * 1.15 + Vector3(0.0, 1.62, 0.0)
	var look_target := _stage_world_pos + Vector3(0.0, 0.72, 0.65) + right * 0.08
	_stage_cam.global_position = cam_pos
	_stage_cam.look_at(look_target, Vector3.UP)
	_stage_cam.current = true
	_stage_cam.make_current()

	# 5. Stage 4–6 warm swaying/cheering audience listeners in library_hall front rows!
	_spawn_stage_audience()


func _build_musician_stool(world_pos: Vector3) -> void:
	var stool := Node3D.new()
	stool.name = "StageMusicianStool"
	stool.position = world_pos
	_stage_root.add_child(stool)

	var m_wood := StandardMaterial3D.new()
	m_wood.albedo_color = Color(0.46, 0.28, 0.15)
	m_wood.roughness = 0.54
	var m_cushion := StandardMaterial3D.new()
	m_cushion.albedo_color = Color(0.62, 0.12, 0.14)
	m_cushion.roughness = 0.82
	var m_brass := StandardMaterial3D.new()
	m_brass.albedo_color = Color(0.92, 0.74, 0.28)
	m_brass.roughness = 0.28
	m_brass.metallic = 0.72

	# Round velvet-padded top cushion at exact STOOL_SEAT_HEIGHT (0.52m)
	var top_cyl := CylinderMesh.new()
	top_cyl.top_radius = 0.21
	top_cyl.bottom_radius = 0.20
	top_cyl.height = 0.065
	top_cyl.radial_segments = 16
	top_cyl.material = m_cushion
	var top_mi := MeshInstance3D.new()
	top_mi.mesh = top_cyl
	top_mi.position = Vector3(0.0, STOOL_SEAT_HEIGHT - 0.032, 0.0)
	top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stool.add_child(top_mi)

	# 4 sturdy turned wooden legs
	var leg_cyl := CylinderMesh.new()
	leg_cyl.top_radius = 0.020
	leg_cyl.bottom_radius = 0.017
	leg_cyl.height = STOOL_SEAT_HEIGHT - 0.04
	leg_cyl.radial_segments = 8
	leg_cyl.material = m_wood
	for li in range(4):
		var ang := (float(li) + 0.5) * (PI * 0.5)
		var leg_mi := MeshInstance3D.new()
		leg_mi.mesh = leg_cyl
		leg_mi.position = Vector3(cos(ang) * 0.155, (STOOL_SEAT_HEIGHT - 0.04) * 0.5, sin(ang) * 0.155)
		leg_mi.rotation = Vector3(-sin(ang) * 0.09, 0.0, cos(ang) * 0.09)
		leg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stool.add_child(leg_mi)

	# Brass circular footrest ring
	var ring := TorusMesh.new()
	ring.inner_radius = 0.145
	ring.outer_radius = 0.165
	ring.rings = 16
	ring.ring_segments = 6
	ring.material = m_brass
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.position = Vector3(0.0, 0.19, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stool.add_child(ring_mi)


func _spawn_stage_audience() -> void:
	_audience_entries.clear()

	# Collect positions of any real IslandNPCs already staged inside library_hall so we never double-seat!
	# Also temporarily hide lib_guitar (or any performer standing on the stage spot) during Commander's performance!
	var existing_positions: Array[Vector3] = []
	var seated_in_front_rows := 0
	var tree := get_tree()
	if tree != null:
		for npc in tree.get_nodes_in_group("island_npcs"):
			if npc == null or not is_instance_valid(npc) or not (npc is Node3D):
				continue
			if bool(npc.get("_staged_indoors")):
				var n3 := npc as Node3D
				var np := n3.global_position
				var nid := str(npc.get("npc_id"))
				if nid == "lib_guitar" or np.distance_to(_stage_world_pos) < 1.85:
					_hidden_stage_npcs.append(n3)
					_hidden_stage_npcs_vis.append(n3.visible)
					n3.visible = false
					continue
				if np.distance_to(_stage_world_pos) < 12.0:
					existing_positions.append(np)
					var rel := np - _room_origin
					if rel.z >= -1.2 and rel.z <= 2.4 and absf(rel.x) <= 4.5:
						seated_in_front_rows += 1

	var desired_total := 6
	var needed := maxi(0, desired_total - seated_in_front_rows)
	if needed == 0:
		return

	var spawned := 0
	for si in range(AUDIENCE_SEATS.size()):
		if spawned >= needed:
			break
		var seat: Dictionary = AUDIENCE_SEATS[si]
		var seat_world := _room_origin + (seat["pos"] as Vector3)

		# Skip chair if an already-staged IslandNPC occupies it
		var occupied := false
		for ep: Vector3 in existing_positions:
			var dx := ep.x - seat_world.x
			var dz := ep.z - seat_world.z
			if dx * dx + dz * dz < 0.45:
				occupied = true
				break
		if occupied:
			continue

		var holder := Node3D.new()
		holder.name = "GuitarAudienceNPC_%d" % spawned
		holder.position = seat_world
		holder.rotation.y = float(seat["yaw"])
		_stage_root.add_child(holder)

		var rig := HumanoidRigHelper.build_character_rig(holder, false, str(seat["body_type"]))
		if rig.is_empty():
			holder.queue_free()
			continue
		HumanoidRigHelper.apply_appearance(rig, seat["spec"] as Dictionary)
		HumanoidRigHelper.set_prop(rig, "none")
		HumanoidRigHelper.apply_pose(rig, "sit_chair", float(spawned) * 1.1, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.47)

		_audience_entries.append({
			"node": holder,
			"rig": rig,
			"seat_world": seat_world,
			"stand_world": seat_world + Vector3(0.0, 0.0, -0.26), # Step gently forward of chair when standing!
			"yaw": float(seat["yaw"]),
			"phase_offset": float(spawned) * 0.72,
			"stand_threshold": 54.0 + float(spawned) * 6.5, # Gradual standing ovation wave as Hype climbs!
			"is_standing": false,
		})
		spawned += 1


func _teardown_stage_3d() -> void:
	for i in range(_hidden_stage_npcs.size()):
		var n3 := _hidden_stage_npcs[i]
		if n3 != null and is_instance_valid(n3):
			n3.visible = _hidden_stage_npcs_vis[i] if i < _hidden_stage_npcs_vis.size() else true
	_hidden_stage_npcs.clear()
	_hidden_stage_npcs_vis.clear()
	_audience_entries.clear()
	_stage_cam = null
	_stage_fill_light = null
	_stage_glow_mat = null
	if _stage_root != null and is_instance_valid(_stage_root):
		var p := _stage_root.get_parent()
		if p != null:
			p.remove_child(_stage_root)
		_stage_root.queue_free()
	_stage_root = null


# ==============================================================================
# LIVE 3D POSE & CINEMATIC CAMERA ANIMATION
# ==============================================================================
func _update_player_guitar_pose(dt: float) -> void:
	if _player_rig.is_empty():
		return
	var beat_phase := (_song_time / BEAT_SEC) * TAU
	_guitar_anim_time += dt * (1.35 + _strum_burst * 4.4)
	var blend_a := clampf(dt * 14.0, 0.0, 1.0)
	_apply_seated_guitar_pose(_player_rig, beat_phase, blend_a, _strum_burst, _active_fret_chord, dt)


func _apply_seated_guitar_pose(
	rig: Dictionary,
	beat_phase: float,
	blend_a: float,
	strum_burst: float,
	fret_chord: int,
	dt: float = -1.0
) -> void:
	if rig.is_empty():
		return
	var gaze_yaw := sin(beat_phase * 0.25) * 0.16
	var gaze_pitch := -0.05 + sin(beat_phase) * 0.045
	# Base sculpted guitar cradle & upper-body performance pose from HumanoidRigHelper
	HumanoidRigHelper.apply_pose(rig, "play_guitar", _guitar_anim_time, 1.0, blend_a, 0.0, gaze_yaw, gaze_pitch, 0.0, 0.46, dt)

	var skel := rig.get("skeleton", null) as Skeleton3D
	if skel == null:
		return
	var bones: Dictionary = rig["bones"]
	var rest_rot: Dictionary = rig["rest_rot"]
	var rest_pos: Dictionary = rig["rest_pos"]

	# Exact seated hips & leg angles on our wooden musician stool (seat_height = 0.52m)
	var hips_rest_y: float = float(rig.get("hips_rest_y", 0.93))
	var thigh_dy: float = float(rig.get("thigh_dy", -0.01))
	var thigh_r: float = float(rig.get("thigh_r", 0.072))
	var thigh_len: float = float(rig.get("thigh_len", 0.43))
	var shin_len: float = float(rig.get("shin_len", 0.40))
	var foot_sole_h: float = float(rig.get("foot_sole_h", 0.09))

	var seat_drop := (STOOL_SEAT_HEIGHT + thigh_r - thigh_dy) - hips_rest_y
	var leg_clearance := (STOOL_SEAT_HEIGHT + thigh_r) - (shin_len + foot_sole_h)
	var sit_thigh_x := acos(clampf(leg_clearance / maxf(thigh_len, 0.24), -0.06, 0.28))
	var sit_shin_x := -sit_thigh_x + clampf((leg_clearance - 0.05) * 0.35, -0.04, 0.12)
	var sit_foot_x := -(sit_thigh_x + sit_shin_x) + 0.04

	# Gentle beat-synced foot tap on right foot!
	var foot_tap := maxf(0.0, sin(beat_phase)) * 0.10

	var hips_idx: int = bones.get("Hips", -1)
	if hips_idx >= 0:
		var base_p: Vector3 = rest_pos.get("Hips", Vector3(0.0, 0.93, 0.0))
		var target_p := base_p + Vector3(0.0, seat_drop, 0.01)
		if blend_a >= 0.99:
			skel.set_bone_pose_position(hips_idx, target_p)
		else:
			skel.set_bone_pose_position(hips_idx, skel.get_bone_pose_position(hips_idx).lerp(target_p, blend_a))

	_pose_single_bone(skel, bones, rest_rot, "ThighL", Vector3(sit_thigh_x, 0.0, 0.07), blend_a)
	_pose_single_bone(skel, bones, rest_rot, "ThighR", Vector3(sit_thigh_x + 0.04, 0.0, -0.07), blend_a)
	_pose_single_bone(skel, bones, rest_rot, "ShinL", Vector3(sit_shin_x, 0.0, 0.0), blend_a)
	_pose_single_bone(skel, bones, rest_rot, "ShinR", Vector3(sit_shin_x - 0.05, 0.0, 0.0), blend_a)
	_pose_single_bone(skel, bones, rest_rot, "FootL", Vector3(sit_foot_x, 0.0, 0.0), blend_a)
	_pose_single_bone(skel, bones, rest_rot, "FootR", Vector3(sit_foot_x + foot_tap, 0.0, 0.0), blend_a)

	# Expressive left-hand fretboard chord shift (C / G / Am / F) & right-hand live strum sweep!
	var chord_shift := (float(fret_chord) - 1.5) * 0.065
	_pose_single_bone(skel, bones, rest_rot, "UpperArmL", Vector3(0.62 + chord_shift, 0.0, 0.12), blend_a)
	_pose_single_bone(skel, bones, rest_rot, "ForearmL", Vector3(1.22 + chord_shift * 1.4, 0.0, -0.18), blend_a)

	if strum_burst > 0.02:
		var downstroke := sin(strum_burst * PI) * 0.42
		_pose_single_bone(skel, bones, rest_rot, "ForearmR", Vector3(1.16 + downstroke, 0.0, 0.56), minf(1.0, blend_a * 1.6))
		_pose_single_bone(skel, bones, rest_rot, "HandR", Vector3(downstroke * 1.25, 0.0, downstroke * 0.55), minf(1.0, blend_a * 1.8))


static func _pose_single_bone(
	skel: Skeleton3D,
	bones: Dictionary,
	rest_rot: Dictionary,
	bname: String,
	euler: Vector3,
	blend_a: float
) -> void:
	var idx: int = bones.get(bname, -1)
	if idx < 0:
		return
	var r: Quaternion = rest_rot.get(bname, Quaternion.IDENTITY)
	var target_q := r * Quaternion.from_euler(euler)
	if blend_a >= 0.99:
		skel.set_bone_pose_rotation(idx, target_q)
	else:
		skel.set_bone_pose_rotation(idx, skel.get_bone_pose_rotation(idx).slerp(target_q, blend_a))


func _update_audience_animation(dt: float) -> void:
	if _audience_entries.is_empty():
		return
	var beat_rad := (_song_time / BEAT_SEC) * TAU
	var blend_a := clampf(dt * 8.0, 0.0, 1.0)
	var force_ovation := (_phase == "finished")

	for i in range(_audience_entries.size()):
		var entry: Dictionary = _audience_entries[i]
		var node := entry["node"] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var rig: Dictionary = entry["rig"]
		var po: float = float(entry["phase_offset"])
		var stand_th: float = float(entry["stand_threshold"])
		var should_stand := force_ovation or (_hype_pct >= stand_th)

		var target_pos: Vector3 = entry["stand_world"] if should_stand else entry["seat_world"]
		node.position = node.position.lerp(target_pos, clampf(dt * 5.0, 0.0, 1.0))
		entry["is_standing"] = should_stand

		var sway_t := beat_rad * 0.5 + po
		if should_stand:
			# Standing ovation: joyfully waving & clapping in rhythm!
			HumanoidRigHelper.apply_pose(rig, "wave", sway_t * 0.45, 1.0, blend_a, 0.0, sin(sway_t) * 0.12, 0.14, 0.0, 0.46, dt)
		elif _hype_pct >= 42.0 or _audience_cheer_burst > 0.25:
			# Warm enthusiastic seated swaying & lively clapping gestures
			HumanoidRigHelper.apply_pose(rig, "sit_talk", sway_t * 0.85, 1.0, blend_a, 0.0, sin(sway_t) * 0.14, 0.12, 0.0, 0.47, dt)
		else:
			# Cozy attentive seated swaying on the 88 BPM pulse
			HumanoidRigHelper.apply_pose(rig, "sit_chair", sway_t * 0.65, 1.0, blend_a, 0.0, sin(sway_t) * 0.12, 0.10, 0.0, 0.47, dt)


func _update_stage_camera_and_lighting(dt: float) -> void:
	var hype_n := clampf(_hype_pct / 100.0, 0.0, 1.0)
	var beat_pulse := 0.5 + 0.5 * sin((_song_time / BEAT_SEC) * TAU)

	if _stage_fill_light != null and is_instance_valid(_stage_fill_light):
		var target_energy := 0.88 + hype_n * 0.36 + _light_pulse * 0.38
		_stage_fill_light.light_energy = lerpf(_stage_fill_light.light_energy, target_energy, clampf(dt * 10.0, 0.0, 1.0))

	if _stage_glow_mat != null:
		_stage_glow_mat.emission_energy_multiplier = 0.75 + hype_n * 0.85 + _light_pulse * 0.75 + beat_pulse * 0.20

	if _stage_cam != null and is_instance_valid(_stage_cam):
		var fwd := Vector3(-sin(_stage_yaw), 0.0, -cos(_stage_yaw)).normalized()
		var right := Vector3(cos(_stage_yaw), 0.0, -sin(_stage_yaw)).normalized()
		# Gentle cinematic concert sway & slight warm push-in during high-hype Chorus
		var sway_x := sin(_cam_time * 0.28) * 0.42
		var sway_y := sin(_cam_time * 0.42 + 0.8) * 0.06
		var push_in := hype_n * 0.32
		var target_cam_pos := _stage_world_pos + fwd * (5.55 - push_in) - right * (1.10 - sway_x) + Vector3(0.0, 1.62 + sway_y, 0.0)
		var look_target := _stage_world_pos + Vector3(0.0, 0.72, 0.65) + right * 0.08
		_stage_cam.global_position = _stage_cam.global_position.lerp(target_cam_pos, clampf(dt * 3.5, 0.0, 1.0))
		_stage_cam.look_at(look_target, Vector3.UP)


# ==============================================================================
# PURE-GDSCRIPT KARPLUS-STRONG 6-STRING ACOUSTIC GUITAR SYNTHESIS (0 MB AUDIO!)
# ==============================================================================
func _build_audio_players() -> void:
	_guitar_players.clear()
	for i in range(3):
		var p := AudioStreamPlayer.new()
		p.name = "GuitarVoice_%d" % i
		p.volume_db = -5.5
		add_child(p)
		_guitar_players.append(p)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "GuitarMutedSfx"
	_sfx_player.volume_db = -9.5
	add_child(_sfx_player)

	_applause_player = AudioStreamPlayer.new()
	_applause_player.name = "GuitarAudienceApplause"
	_applause_player.volume_db = -7.5
	add_child(_applause_player)

	_metronome_player = AudioStreamPlayer.new()
	_metronome_player.name = "GuitarCountInTap"
	_metronome_player.volume_db = -12.0
	add_child(_metronome_player)


func _synthesize_all_audio() -> void:
	_wav_chords.clear()
	for ci in range(CHORD_STRING_FREQS.size()):
		var freqs: Array = CHORD_STRING_FREQS[ci]
		_wav_chords.append(_gen_karplus_strong_chord(freqs, 1.75, 70100 + ci * 97))
	_wav_miss = _gen_muted_string_miss(0.28)
	_wav_applause = _gen_warm_applause(2.55, 70901)
	_wav_cheer_short = _gen_warm_applause(0.95, 70943)
	_wav_count_in = _gen_wood_body_tap(0.095)


func _gen_karplus_strong_chord(freqs: Array, duration_sec: float, seed_val: int) -> AudioStreamWAV:
	## Authentic Karplus-Strong plucked-string acoustic guitar synthesis:
	## - Exact fractional-delay loop tuning (Jaffe-Smith 0.5-sample averaging compensation)
	## - Pick-position comb-shaped warm noise excitation (soundhole warmth, zero harsh buzz)
	## - 18ms sequential down-strum delay across all strings (low bass to sparkling high treble)
	## - Subtle acoustic wooden soundboard low-mid warmth & smooth click-free fade-out
	var total_n := int(duration_sec * float(SAMPLE_RATE))
	var mix := PackedFloat32Array()
	mix.resize(total_n)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var num_strings := freqs.size()

	for si in range(num_strings):
		var freq := float(freqs[si])
		var start_i := int(float(si) * STRUM_DELAY_SEC * float(SAMPLE_RATE))
		if start_i >= total_n - 32:
			break
		var str_n := total_n - start_i

		# Fractional delay length accounting for 0.5-sample delay of 2-point averaging filter
		var exact_p := (float(SAMPLE_RATE) / freq) - 0.5
		var p_int := maxi(4, int(floor(exact_p)))
		var frac := clampf(exact_p - float(p_int), 0.0, 0.999)
		var one_m_frac := 1.0 - frac
		var buf_len := p_int + 2

		# Initialize ring buffer with warm low-passed & pick-position-shaped pluck excitation
		var ring := PackedFloat32Array()
		ring.resize(buf_len)
		var lp_exc := 0.0
		var exc_alpha := clampf(0.32 + (float(si) / float(maxi(num_strings - 1, 1))) * 0.28, 0.30, 0.62)
		var sum_dc := 0.0
		for k in range(buf_len):
			var w := rng.randf_range(-1.0, 1.0)
			lp_exc += (w - lp_exc) * exc_alpha
			# Blend subtle fundamental body warmth with crisp plucked noise burst
			var warm_fund := sin(TAU * float(k) / float(p_int)) * 0.22
			var val := lp_exc * 0.85 + warm_fund
			ring[k] = val
			sum_dc += val

		# Remove DC offset + apply acoustic soundhole pick-position comb shaping
		var dc := sum_dc / float(buf_len)
		for k in range(buf_len):
			ring[k] -= dc
		var pick_off := maxi(1, int(roundf(float(p_int) * 0.24)))
		var shaped := PackedFloat32Array()
		shaped.resize(buf_len)
		for k in range(buf_len):
			var prev_k := k - pick_off
			if prev_k < 0:
				prev_k += buf_len
			shaped[k] = ring[k] - 0.32 * ring[prev_k]
		ring = shaped

		# Bass strings sustain slightly longer; treble strings shimmer brightly & mellow cleanly
		var string_frac := float(si) / float(maxi(num_strings - 1, 1))
		var decay := lerpf(0.9968, 0.9942, string_frac)
		var str_gain := lerpf(0.34, 0.25, string_frac)
		var prev_out := 0.0
		var read_idx := 0
		var write_idx := p_int
		var tail_start := maxi(0, str_n - int(0.14 * float(SAMPLE_RATE)))
		var inv_tail := 1.0 / float(maxi(1, str_n - tail_start))

		for k in range(str_n):
			var prev_idx := read_idx - 1
			if prev_idx < 0:
				prev_idx = buf_len - 1
			var delayed := ring[read_idx] * one_m_frac + ring[prev_idx] * frac
			var filtered := (delayed + prev_out) * 0.5 * decay
			prev_out = delayed
			ring[write_idx] = filtered

			var env := 1.0
			if k < 44:
				env = float(k) / 44.0
			elif k > tail_start:
				env = maxf(0.0, 1.0 - float(k - tail_start) * inv_tail)

			mix[start_i + k] += filtered * str_gain * env

			read_idx += 1
			if read_idx >= buf_len:
				read_idx = 0
			write_idx += 1
			if write_idx >= buf_len:
				write_idx = 0

	# Warm acoustic guitar body resonance (gentle wooden soundboard sheen) + peak normalization
	var body_lp := 0.0
	var peak := 0.001
	for i in range(total_n):
		var s := mix[i]
		body_lp += (s - body_lp) * 0.14
		var shaped_s := s * 0.82 + body_lp * 0.28
		mix[i] = shaped_s
		var a := absf(shaped_s)
		if a > peak:
			peak = a

	var norm := minf(0.86 / peak, 2.4)
	for i in range(total_n):
		mix[i] = clampf(mix[i] * norm, -0.92, 0.92)

	return _pack_pcm_wav(mix)


func _gen_muted_string_miss(duration_sec: float) -> AudioStreamWAV:
	# Soft, cozy palm-muted acoustic string "chk-thump" (never jarring!)
	var n := int(duration_sec * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70801
	var lp := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.22
		var env := minf(t / 0.005, 1.0) * exp(-t * 26.0)
		var wood_thump := (sin(TAU * 132.0 * t) * 0.50 + sin(TAU * 198.0 * t) * 0.24) * exp(-t * 20.0)
		var damp_brush := lp * 0.42 * exp(-t * 38.0)
		out[i] = clampf((wood_thump + damp_brush) * env * 0.72, -0.82, 0.82)
	return _pack_pcm_wav(out)


func _gen_wood_body_tap(duration_sec: float) -> AudioStreamWAV:
	# Gentle warm hollow wooden guitar-body tap for the 4-beat count-in
	var n := int(duration_sec * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70822
	var lp := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.25
		var env := minf(t / 0.003, 1.0) * exp(-t * 48.0)
		var tone := sin(TAU * 310.0 * t) * 0.55 + sin(TAU * 620.0 * t) * 0.22 + lp * 0.28
		out[i] = clampf(tone * env * 0.65, -0.80, 0.80)
	return _pack_pcm_wav(out)


func _gen_warm_applause(duration_sec: float, seed_val: int) -> AudioStreamWAV:
	# Warm acoustic hall audience applause & gentle cheer swell
	var n := int(duration_sec * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var dt := 1.0 / float(SAMPLE_RATE)

	# Layer 1: Soft continuous crowd warmth & hall applause wash
	var lp_hi := 0.0
	var lp_lo := 0.0
	for i in range(n):
		var t := float(i) * dt
		var u := t / duration_sec
		var swell := minf(u / 0.14, 1.0) * pow(clampf(1.0 - maxf(0.0, u - 0.55) / 0.45, 0.0, 1.0), 1.25)
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * 0.42
		lp_lo += (lp_hi - lp_lo) * 0.09
		var room_wash := (lp_hi - lp_lo) * 0.36 * swell
		out[i] = room_wash

	# Layer 2: Organic overlapping individual handclaps across the hall
	var clap_count := int(duration_sec * 42.0)
	for ci in range(clap_count):
		var t0 := rng.randf_range(0.04, maxf(0.08, duration_sec - 0.18))
		var u0 := t0 / duration_sec
		var env_macro := minf(u0 / 0.12, 1.0) * clampf(1.0 - maxf(0.0, u0 - 0.60) / 0.40, 0.0, 1.0)
		var amp := rng.randf_range(0.14, 0.32) * env_macro
		var start_i := int(t0 * float(SAMPLE_RATE))
		var seg_n := mini(int(0.065 * float(SAMPLE_RATE)), n - start_i)
		var clap_lp := 0.0
		var clap_hp := 0.0
		var cut := rng.randf_range(0.28, 0.52)
		for k in range(seg_n):
			var lt := float(k) * dt
			var w := rng.randf_range(-1.0, 1.0)
			clap_lp += (w - clap_lp) * cut
			clap_hp += (clap_lp - clap_hp) * 0.08
			var bp := clap_lp - clap_hp
			var c_env := minf(lt / 0.0025, 1.0) * exp(-lt * 62.0)
			out[start_i + k] = clampf(out[start_i + k] + bp * c_env * amp, -0.88, 0.88)

	return _pack_pcm_wav(out)


func _pack_pcm_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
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


func _play_guitar_chord(chord_idx: int) -> void:
	if _is_headless or chord_idx < 0 or chord_idx >= _wav_chords.size() or _guitar_players.is_empty():
		return
	var p := _guitar_players[_guitar_voice_idx % _guitar_players.size()]
	_guitar_voice_idx = (_guitar_voice_idx + 1) % _guitar_players.size()
	if p != null and is_instance_valid(p):
		p.stream = _wav_chords[chord_idx]
		p.pitch_scale = 1.0
		p.volume_db = -4.8
		p.play()


func _play_muted_miss() -> void:
	if _is_headless or _sfx_player == null or _wav_miss == null:
		return
	_sfx_player.stream = _wav_miss
	_sfx_player.volume_db = -10.0
	_sfx_player.play()


func _play_count_in_tap(is_downbeat: bool) -> void:
	if _is_headless or _metronome_player == null or _wav_count_in == null:
		return
	_metronome_player.stream = _wav_count_in
	_metronome_player.pitch_scale = 1.18 if is_downbeat else 0.96
	_metronome_player.volume_db = -10.5 if is_downbeat else -14.0
	_metronome_player.play()


func _play_short_cheer() -> void:
	if _is_headless or _applause_player == null or _wav_cheer_short == null:
		return
	_applause_player.stream = _wav_cheer_short
	_applause_player.volume_db = -11.5
	_applause_player.play()


func _play_applause() -> void:
	if _is_headless or _applause_player == null or _wav_applause == null:
		return
	_applause_player.stream = _wav_applause
	_applause_player.volume_db = -6.5
	_applause_player.play()


# ==============================================================================
# SAFE-AREA RESPONSIVE UI (16:9 & 19.5:9 iPhone Landscape)
# ==============================================================================
func _make_panel_style(bg: Color, border: Color, radius: int = 16, pad_x: float = 14.0, pad_y: float = 8.0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = border
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_right = radius
	st.corner_radius_bottom_left = radius
	st.content_margin_left = pad_x
	st.content_margin_top = pad_y
	st.content_margin_right = pad_x
	st.content_margin_bottom = pad_y
	return st


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "GuitarMinigameHUD"
	_ui_layer.layer = 35
	_ui_layer.visible = false
	add_child(_ui_layer)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_safe_root)

	_hud_container = Control.new()
	_hud_container.name = "LiveStageHUD"
	_hud_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_hud_container)

	# --- 1. Top-Left Song & Tempo Pill ---
	_top_left_pill = PanelContainer.new()
	_top_left_pill.name = "SongInfoPill"
	_top_left_pill.anchor_left = 0.0
	_top_left_pill.anchor_top = 0.0
	_top_left_pill.anchor_right = 0.0
	_top_left_pill.anchor_bottom = 0.0
	_top_left_pill.offset_left = 0.0
	_top_left_pill.offset_top = 0.0
	_top_left_pill.offset_right = 330.0
	_top_left_pill.offset_bottom = 66.0
	_top_left_pill.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.08, 0.06, 0.12, 0.80), Color(0.98, 0.80, 0.34, 0.68), 16, 14.0, 8.0)
	)
	_hud_container.add_child(_top_left_pill)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 4)
	_top_left_pill.add_child(tl_vb)

	var tl_row := HBoxContainer.new()
	tl_row.add_theme_constant_override("separation", 8)
	tl_vb.add_child(tl_row)

	_lbl_song_title = Label.new()
	_lbl_song_title.text = "Nơi Đảo Xa · Khúc Hát Quân Dân"
	_lbl_song_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_song_title.add_theme_font_size_override("font_size", 14)
	_lbl_song_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	tl_row.add_child(_lbl_song_title)

	_lbl_song_clock = Label.new()
	_lbl_song_clock.text = "0:00 / 0:39"
	_lbl_song_clock.add_theme_font_size_override("font_size", 12)
	_lbl_song_clock.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
	tl_row.add_child(_lbl_song_clock)

	_song_progress_bar = ProgressBar.new()
	_song_progress_bar.min_value = 0.0
	_song_progress_bar.max_value = 100.0
	_song_progress_bar.value = 0.0
	_song_progress_bar.show_percentage = false
	_song_progress_bar.custom_minimum_size = Vector2(0.0, 8.0)
	var sp_bg := _make_panel_style(Color(0.14, 0.14, 0.22, 0.85), Color(0.45, 0.40, 0.30, 0.35), 4, 0.0, 0.0)
	var sp_fill := _make_panel_style(Color(0.98, 0.78, 0.26, 0.95), Color(1.0, 0.92, 0.60, 0.8), 4, 0.0, 0.0)
	_song_progress_bar.add_theme_stylebox_override("background", sp_bg)
	_song_progress_bar.add_theme_stylebox_override("fill", sp_fill)
	tl_vb.add_child(_song_progress_bar)

	# --- 2. Top-Right Audience Hype Meter + Combo + Exit Button ---
	_top_right_group = HBoxContainer.new()
	_top_right_group.name = "TopRightGroup"
	_top_right_group.anchor_left = 1.0
	_top_right_group.anchor_top = 0.0
	_top_right_group.anchor_right = 1.0
	_top_right_group.anchor_bottom = 0.0
	_top_right_group.offset_left = -396.0
	_top_right_group.offset_top = 0.0
	_top_right_group.offset_right = 0.0
	_top_right_group.offset_bottom = 66.0
	_top_right_group.alignment = BoxContainer.ALIGNMENT_END
	_top_right_group.add_theme_constant_override("separation", 10)
	_hud_container.add_child(_top_right_group)

	_top_right_panel = PanelContainer.new()
	_top_right_panel.custom_minimum_size = Vector2(238.0, 62.0)
	_top_right_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.08, 0.06, 0.12, 0.80), Color(0.96, 0.56, 0.38, 0.72), 16, 12.0, 6.0)
	)
	_top_right_group.add_child(_top_right_panel)

	var hype_vb := VBoxContainer.new()
	hype_vb.add_theme_constant_override("separation", 4)
	_top_right_panel.add_child(hype_vb)

	var hype_hdr := HBoxContainer.new()
	hype_hdr.add_theme_constant_override("separation", 8)
	hype_vb.add_child(hype_hdr)

	_lbl_hype_value = Label.new()
	_lbl_hype_value.text = "Nhiệt Huyết: 22%"
	_lbl_hype_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_hype_value.add_theme_font_size_override("font_size", 13)
	_lbl_hype_value.add_theme_color_override("font_color", Color(1.0, 0.86, 0.54))
	hype_hdr.add_child(_lbl_hype_value)

	_lbl_combo = Label.new()
	_lbl_combo.text = "Combo x0"
	_lbl_combo.add_theme_font_size_override("font_size", 13)
	_lbl_combo.add_theme_color_override("font_color", Color(0.46, 0.94, 0.86))
	hype_hdr.add_child(_lbl_combo)

	_hype_bar = ProgressBar.new()
	_hype_bar.min_value = 0.0
	_hype_bar.max_value = 100.0
	_hype_bar.value = 22.0
	_hype_bar.show_percentage = false
	_hype_bar.custom_minimum_size = Vector2(0.0, 10.0)
	var hb_bg := _make_panel_style(Color(0.16, 0.10, 0.16, 0.85), Color(0.55, 0.35, 0.35, 0.40), 5, 0.0, 0.0)
	var hb_fill := _make_panel_style(Color(0.98, 0.52, 0.28, 0.95), Color(1.0, 0.88, 0.44, 0.85), 5, 0.0, 0.0)
	_hype_bar.add_theme_stylebox_override("background", hb_bg)
	_hype_bar.add_theme_stylebox_override("fill", hb_fill)
	hype_vb.add_child(_hype_bar)

	_btn_exit = Button.new()
	_btn_exit.name = "BtnExitStage"
	_btn_exit.text = "Rời Sân Khấu"
	_btn_exit.custom_minimum_size = Vector2(132.0, 48.0)
	_btn_exit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_btn_exit.focus_mode = Control.FOCUS_NONE
	_btn_exit.add_theme_font_size_override("font_size", 13)
	_btn_exit.add_theme_color_override("font_color", Color(1.0, 0.95, 0.92))
	var ui_ico_g := get_node_or_null("/root/UIIcons")
	if ui_ico_g != null and ui_ico_g.has_method("apply_button_icon"):
		ui_ico_g.call("apply_button_icon", _btn_exit, "close", 15, Color(1.0, 0.95, 0.92))
	var exit_st := _make_panel_style(Color(0.38, 0.10, 0.14, 0.88), Color(0.96, 0.48, 0.46, 0.82), 14, 12.0, 8.0)
	var exit_pr := _make_panel_style(Color(0.54, 0.14, 0.18, 0.96), Color(1.0, 0.72, 0.62, 0.95), 14, 12.0, 8.0)
	_btn_exit.add_theme_stylebox_override("normal", exit_st)
	_btn_exit.add_theme_stylebox_override("hover", exit_pr)
	_btn_exit.add_theme_stylebox_override("pressed", exit_pr)
	_btn_exit.pressed.connect(stop_minigame)
	_top_right_group.add_child(_btn_exit)

	# --- 3. Poetic Vietnamese Lyric Subtitle Ribbon above the Highway ---
	_lyric_panel = PanelContainer.new()
	_lyric_panel.name = "LyricSubtitlePanel"
	_lyric_panel.anchor_left = 0.5
	_lyric_panel.anchor_top = 1.0
	_lyric_panel.anchor_right = 0.5
	_lyric_panel.anchor_bottom = 1.0
	_lyric_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lyric_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.10, 0.06, 0.12, 0.72), Color(0.98, 0.82, 0.40, 0.55), 14, 16.0, 5.0)
	)
	_hud_container.add_child(_lyric_panel)

	_lbl_lyric = Label.new()
	_lbl_lyric.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_lyric.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_lyric.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_lyric.clip_text = true
	_lbl_lyric.add_theme_font_size_override("font_size", 15)
	_lbl_lyric.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_lbl_lyric.text = str(SONG_LYRICS[0][1])
	_lyric_panel.add_child(_lbl_lyric)

	# --- 4. 4-Lane Translucent Rhythm Highway ---
	_highway = GuitarHighwayControl.new()
	_highway.name = "GuitarRhythmHighway"
	_highway.anchor_left = 0.5
	_highway.anchor_top = 1.0
	_highway.anchor_right = 0.5
	_highway.anchor_bottom = 1.0
	_highway.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_container.add_child(_highway)

	# --- 5. 4 Large Ergonomic Thumb Chord Cards at Bottom Safe-Area ---
	_chord_bar = HBoxContainer.new()
	_chord_bar.name = "ChordButtonBar"
	_chord_bar.anchor_left = 0.5
	_chord_bar.anchor_top = 1.0
	_chord_bar.anchor_right = 0.5
	_chord_bar.anchor_bottom = 1.0
	_chord_bar.add_theme_constant_override("separation", 10)
	_hud_container.add_child(_chord_bar)

	_chord_buttons.clear()
	_chord_normal_styles.clear()
	_chord_flash_styles.clear()

	for ci in range(4):
		var col: Color = CHORD_COLORS[ci]
		var st_norm := _make_panel_style(
			Color(col.r * 0.24, col.g * 0.24, col.b * 0.24, 0.88),
			Color(col.r, col.g, col.b, 0.92),
			16, 8.0, 6.0
		)
		var st_flash := _make_panel_style(
			Color(col.r * 0.78, col.g * 0.78, col.b * 0.78, 0.96),
			Color(1.0, 0.99, 0.92, 1.0),
			16, 8.0, 6.0
		)
		_chord_normal_styles.append(st_norm)
		_chord_flash_styles.append(st_flash)

		var btn := Button.new()
		btn.name = "ChordBtn_%s" % CHORD_NAMES[ci]
		btn.text = "%s  %s\n%s" % [CHORD_KEY_LABELS[ci], CHORD_NAMES[ci], CHORD_VI_NAMES[ci]]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", Color(0.99, 0.99, 0.98))
		btn.add_theme_color_override("font_pressed_color", Color(0.05, 0.06, 0.09))
		btn.add_theme_stylebox_override("normal", st_norm)
		btn.add_theme_stylebox_override("hover", st_norm)
		btn.add_theme_stylebox_override("pressed", st_flash)
		# Instant zero-latency rhythmic trigger on touch-down / mouse-down!
		var captured_idx := ci
		btn.button_down.connect(func() -> void: press_chord(captured_idx))
		_chord_bar.add_child(btn)
		_chord_buttons.append(btn)

	# --- 6. Performance Rank Summary Card (S / A / B) ---
	_rank_dimmer = ColorRect.new()
	_rank_dimmer.name = "RankDimmer"
	_rank_dimmer.visible = false
	_rank_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rank_dimmer.color = Color(0.03, 0.02, 0.06, 0.52)
	_safe_root.add_child(_rank_dimmer)

	_rank_panel = PanelContainer.new()
	_rank_panel.name = "PerformanceRankCard"
	_rank_panel.visible = false
	_rank_panel.anchor_left = 0.5
	_rank_panel.anchor_top = 0.5
	_rank_panel.anchor_right = 0.5
	_rank_panel.anchor_bottom = 0.5
	_rank_panel.offset_left = -245.0
	_rank_panel.offset_top = -182.0
	_rank_panel.offset_right = 245.0
	_rank_panel.offset_bottom = 182.0
	_rank_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.08, 0.06, 0.14, 0.94), Color(0.98, 0.80, 0.34, 0.92), 20, 22.0, 18.0)
	)
	_safe_root.add_child(_rank_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	_rank_panel.add_child(rv)

	var lbl_hdr := Label.new()
	lbl_hdr.text = "ĐÊM VĂN NGHỆ TRƯỜNG SA · HOÀN THÀNH!"
	lbl_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hdr.add_theme_font_size_override("font_size", 16)
	lbl_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	rv.add_child(lbl_hdr)

	_lbl_rank_badge = Label.new()
	_lbl_rank_badge.text = "HẠNG S"
	_lbl_rank_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rank_badge.add_theme_font_size_override("font_size", 42)
	_lbl_rank_badge.add_theme_color_override("font_color", Color(1.0, 0.84, 0.24))
	rv.add_child(_lbl_rank_badge)

	_lbl_rank_tagline = Label.new()
	_lbl_rank_tagline.text = "Khán phòng bùng nổ tiếng vỗ tay cổ vũ Thủ Trưởng!"
	_lbl_rank_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rank_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rank_tagline.custom_minimum_size = Vector2(360.0, 0.0)
	_lbl_rank_tagline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rank_tagline.add_theme_font_size_override("font_size", 14)
	_lbl_rank_tagline.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98))
	rv.add_child(_lbl_rank_tagline)

	_lbl_rank_stats = Label.new()
	_lbl_rank_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rank_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rank_stats.custom_minimum_size = Vector2(360.0, 0.0)
	_lbl_rank_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rank_stats.add_theme_font_size_override("font_size", 14)
	_lbl_rank_stats.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	rv.add_child(_lbl_rank_stats)

	_lbl_rank_rewards = Label.new()
	_lbl_rank_rewards.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rank_rewards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rank_rewards.custom_minimum_size = Vector2(360.0, 0.0)
	_lbl_rank_rewards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rank_rewards.add_theme_font_size_override("font_size", 14)
	_lbl_rank_rewards.add_theme_color_override("font_color", Color(0.56, 0.98, 0.72))
	rv.add_child(_lbl_rank_rewards)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	btn_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(btn_row)

	_btn_replay = Button.new()
	_btn_replay.name = "BtnReplayGuitar"
	_btn_replay.text = "Chơi Lại"
	_btn_replay.custom_minimum_size = Vector2(0.0, 50.0)
	_btn_replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_replay.size_flags_vertical = Control.SIZE_SHRINK_END
	_btn_replay.focus_mode = Control.FOCUS_NONE
	_btn_replay.add_theme_font_size_override("font_size", 16)
	_btn_replay.add_theme_color_override("font_color", Color(0.08, 0.06, 0.04))
	if ui_ico_g != null and ui_ico_g.has_method("apply_button_icon"):
		ui_ico_g.call("apply_button_icon", _btn_replay, "guitar", 18, Color(0.08, 0.06, 0.04))
	var rep_norm := _make_panel_style(Color(0.98, 0.78, 0.24, 0.96), Color(1.0, 0.94, 0.68, 1.0), 14, 14.0, 10.0)
	var rep_hov := _make_panel_style(Color(1.0, 0.86, 0.36, 1.0), Color(1.0, 0.98, 0.82, 1.0), 14, 14.0, 10.0)
	_btn_replay.add_theme_stylebox_override("normal", rep_norm)
	_btn_replay.add_theme_stylebox_override("hover", rep_hov)
	_btn_replay.add_theme_stylebox_override("pressed", rep_hov)
	_btn_replay.pressed.connect(_on_replay_pressed)
	btn_row.add_child(_btn_replay)

	_btn_rank_exit = Button.new()
	_btn_rank_exit.name = "BtnRankExit"
	_btn_rank_exit.text = "Rời Sân Khấu"
	_btn_rank_exit.custom_minimum_size = Vector2(0.0, 50.0)
	_btn_rank_exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_rank_exit.size_flags_vertical = Control.SIZE_SHRINK_END
	_btn_rank_exit.focus_mode = Control.FOCUS_NONE
	_btn_rank_exit.add_theme_font_size_override("font_size", 16)
	_btn_rank_exit.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	var ex_norm := _make_panel_style(Color(0.14, 0.24, 0.38, 0.92), Color(0.46, 0.84, 0.98, 0.85), 14, 14.0, 10.0)
	var ex_hov := _make_panel_style(Color(0.20, 0.34, 0.52, 0.98), Color(0.66, 0.92, 1.0, 1.0), 14, 14.0, 10.0)
	_btn_rank_exit.add_theme_stylebox_override("normal", ex_norm)
	_btn_rank_exit.add_theme_stylebox_override("hover", ex_hov)
	_btn_rank_exit.add_theme_stylebox_override("pressed", ex_hov)
	_btn_rank_exit.pressed.connect(stop_minigame)
	btn_row.add_child(_btn_rank_exit)


func _on_replay_pressed() -> void:
	if not _active:
		return
	for p: AudioStreamPlayer in [_applause_player, _sfx_player, _metronome_player]:
		if is_instance_valid(p):
			p.stop()
	_reset_song_state()


func _show_rank_card(rank: String, acc_pct: float) -> void:
	if _rank_panel == null or _rank_dimmer == null:
		return
	var rank_col := Color(1.0, 0.84, 0.24)
	var tagline := "Nghệ Sĩ Đảo Xa · Cả hội trường đứng dậy vỗ tay vang dội!"
	if rank == "A":
		rank_col = Color(0.38, 0.88, 1.0)
		tagline = "Khúc Ca Ấm Áp · Giai điệu Trường Sa lay động lòng người!"
	elif rank == "B":
		rank_col = Color(0.46, 0.92, 0.66)
		tagline = "Tiếng Đàn Mộc Mạc · Gắn kết tình quân dân đầm ấm!"

	_lbl_rank_badge.text = "HẠNG %s" % rank
	_lbl_rank_badge.add_theme_color_override("font_color", rank_col)
	_lbl_rank_tagline.text = tagline
	_lbl_rank_stats.text = (
		"Độ chính xác: %.0f%%  (%d Tuyệt vời · %d Ấm áp · %d Lỡ nhịp)\n"
		+ "Combo cao nhất: x%d  ·  Nhiệt Huyết Khán Giả: %.0f%%  ·  Điểm: %d"
	) % [acc_pct, _perfect_count, _good_count, _miss_count, _max_combo, _hype_pct, _score]
	_lbl_rank_rewards.text = "Phần thưởng: +%.0f Uy tín · +%.0f Tình Quân Dân · +%.0f Thể lực · Nhật Ký #21" % [
		_last_prestige_award, _last_morale_award, _last_stamina_award,
	]

	_rank_dimmer.visible = true
	_rank_panel.visible = true
	_apply_safe_area()


func _show_highway_feedback(chord_idx: int, text: String, col: Color, with_ripple: bool) -> void:
	if _highway == null:
		return
	_highway.feedback_text = text
	_highway.feedback_color = col
	_highway.feedback_timer = 0.85
	if with_ripple and chord_idx >= 0 and chord_idx < 4:
		_highway.lane_ripple[chord_idx] = 1.0
		_highway.lane_ripple_col[chord_idx] = col


func _trigger_chord_button_flash(chord_idx: int) -> void:
	if chord_idx < 0 or chord_idx >= _chord_buttons.size():
		return
	_chord_btn_flash_timers[chord_idx] = 0.16
	var btn := _chord_buttons[chord_idx]
	if btn != null:
		btn.add_theme_stylebox_override("normal", _chord_flash_styles[chord_idx])


func _update_button_flashes(dt: float) -> void:
	for ci in range(4):
		if _chord_btn_flash_timers[ci] > 0.0:
			_chord_btn_flash_timers[ci] = maxf(0.0, _chord_btn_flash_timers[ci] - dt)
			if _chord_btn_flash_timers[ci] <= 0.0 and ci < _chord_buttons.size():
				var btn := _chord_buttons[ci]
				if btn != null:
					btn.add_theme_stylebox_override("normal", _chord_normal_styles[ci])


func _update_highway_visuals(dt: float) -> void:
	if _highway == null:
		return
	_highway.song_time = _song_time
	_highway.hype_pct = _hype_pct
	if _highway.feedback_timer > 0.0:
		_highway.feedback_timer = maxf(0.0, _highway.feedback_timer - dt)
	for li in range(4):
		if _highway.lane_flash[li] > 0.0:
			_highway.lane_flash[li] = maxf(0.0, _highway.lane_flash[li] - dt * 4.5)
		if _highway.lane_ripple[li] > 0.0:
			_highway.lane_ripple[li] = maxf(0.0, _highway.lane_ripple[li] - dt * 2.6)
	_highway.queue_redraw()

	# Keep clock & progress bar smooth
	if _song_progress_bar != null:
		_song_progress_bar.value = clampf((_song_time / maxf(_song_duration, 0.1)) * 100.0, 0.0, 100.0)
	if _lbl_song_clock != null:
		var cur_s := int(clampf(_song_time, 0.0, _song_duration))
		var tot_s := int(ceil(_song_duration))
		_lbl_song_clock.text = "%d:%02d / %d:%02d" % [cur_s / 60, cur_s % 60, tot_s / 60, tot_s % 60]


func _refresh_ui_labels() -> void:
	if _lbl_hype_value != null:
		_lbl_hype_value.text = "Nhiệt Huyết: %.0f%%" % _hype_pct
	if _hype_bar != null:
		_hype_bar.value = _hype_pct
	if _lbl_combo != null:
		_lbl_combo.text = "Combo x%d" % _combo
	if _lbl_lyric != null:
		_lbl_lyric.text = _current_lyric


func _apply_safe_area() -> void:
	if _safe_root == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var pad := 12.0
	var inset_l := pad
	var inset_t := pad
	var inset_r := pad
	var inset_b := pad

	if OS.has_feature("mobile"):
		var win := get_window()
		var win_size := Vector2(win.size) if win != null else vp_size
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

	var safe_w := maxf(360.0, vp_size.x - inset_l - inset_r)
	var safe_h := maxf(260.0, vp_size.y - inset_t - inset_b)

	# Responsive clamping for 16:9 AND 19.5:9 iPhone Landscape Safe-Area (ZERO overlap!)
	var highway_w := clampf(safe_w * 0.52, 420.0, minf(580.0, safe_w - 24.0))
	var highway_hw := highway_w * 0.5
	var chord_h := clampf(safe_h * 0.125, 64.0, 84.0)
	var highway_h := clampf(safe_h * 0.285, 132.0, 198.0)
	var lyric_h := 36.0
	var lyric_w := minf(maxf(highway_w + 60.0, 520.0), safe_w - 24.0)
	var lyric_hw := lyric_w * 0.5

	if _top_left_pill != null:
		_top_left_pill.offset_right = clampf(safe_w * 0.34, 220.0, 355.0)
	if _top_right_group != null:
		var tr_w := clampf(safe_w * 0.44, 310.0, 396.0)
		_top_right_group.offset_left = -tr_w
		if _top_right_panel != null:
			_top_right_panel.custom_minimum_size = Vector2(clampf(tr_w - 144.0, 170.0, 246.0), 62.0)

	if _chord_bar != null:
		_chord_bar.offset_left = -highway_hw
		_chord_bar.offset_right = highway_hw
		_chord_bar.offset_bottom = -2.0
		_chord_bar.offset_top = -(2.0 + chord_h)

	if _highway != null:
		var hw_bot := -(chord_h + 10.0)
		_highway.offset_left = -highway_hw
		_highway.offset_right = highway_hw
		_highway.offset_bottom = hw_bot
		_highway.offset_top = hw_bot - highway_h

	if _lyric_panel != null:
		var lyr_bot := -(chord_h + 10.0 + highway_h + 8.0)
		_lyric_panel.offset_left = -lyric_hw
		_lyric_panel.offset_right = lyric_hw
		_lyric_panel.offset_bottom = lyr_bot
		_lyric_panel.offset_top = lyr_bot - lyric_h

	if _rank_panel != null:
		var r_hw := minf(265.0, (safe_w - 28.0) * 0.5)
		var r_hh := minf(188.0, (safe_h - 28.0) * 0.5)
		var inner_w := maxf(240.0, r_hw * 2.0 - 52.0)
		for rl: Label in [_lbl_rank_tagline, _lbl_rank_stats, _lbl_rank_rewards]:
			if rl != null:
				rl.custom_minimum_size = Vector2(inner_w, 0.0)
		_rank_panel.offset_left = -r_hw
		_rank_panel.offset_right = r_hw
		_rank_panel.offset_top = -r_hh
		_rank_panel.offset_bottom = r_hh
		_rank_panel.size = Vector2(r_hw * 2.0, r_hh * 2.0)
