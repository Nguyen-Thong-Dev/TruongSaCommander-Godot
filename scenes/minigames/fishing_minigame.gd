extends Node3D
class_name FishingMinigame

## V3.0.0 Interactive 3D Pier & Fishing Lock Mini-Game (Metal iOS 60 FPS, 0 Dynamic Lights)
## - Strict single-file self-contained module: scenes/minigames/fishing_minigame.gd
## - 10-segment flexible tapered carbon/bamboo 3D fishing rod with real parabolic tension bend
## - 3D red-white spherical bobber locked 1:1 to Gerstner waves via OceanPhysics.sample_wave_height()
## - Camera-facing 3D translucent fishing line (ImmediateMesh ribbon) + concentric water ripples + splash crown
## - Authentic 5-state loop (READY -> CASTING -> WAITING -> BITE_WINDOW -> REELING -> CAUGHT)
## - 5 authentic Truong Sa seafood species with weighted rarity, distinct struggle profiles & Trophy Catch Card
## - Pure-GDScript 16-bit PCM procedural SFX (0 MB assets, 0 ObjectDB leaks in _exit_tree())
## - Safe-Area compliant Landscape CanvasLayer UI (16:9 1280x720 & 19.5:9 1560x720 / 844x390)

signal minigame_started()
signal minigame_finished(summary: Dictionary)

enum State {
	IDLE,
	READY,
	CASTING,
	WAITING,
	BITE_WINDOW,
	REELING,
	CAUGHT,
}

const STATE_NAMES: PackedStringArray = [
	"IDLE",
	"READY",
	"CASTING",
	"WAITING",
	"BITE_WINDOW",
	"REELING",
	"CAUGHT",
]

const SFX_SAMPLE_RATE: int = 22050
const ROD_SEGMENTS: int = 10
const ROD_TOTAL_LENGTH: float = 3.25
const CAST_DURATION: float = 0.85
const BITE_WINDOW_DURATION: float = 1.80
const RED_ZONE_THRESHOLD: float = 0.88
const RED_ZONE_SNAP_TIME: float = 2.50
const SLACK_THRESHOLD: float = 0.02
const SLACK_ESCAPE_TIME: float = 3.50
const RIPPLE_POOL_SIZE: int = 4
const SPLASH_DROP_COUNT: int = 6
const LINE_RIBBON_SEGMENTS: int = 12
const SAFE_PADDING: float = 12.0

## 5 Authentic Truong Sa Seafood Species (weighted rarity & distinct struggle profiles)
const SPECIES_CATALOG: Array[Dictionary] = [
	{
		"id": "ca_hong",
		"name": "Cá Hồng Trường Sa",
		"base_weight": 1.20,
		"min_weight": 0.92,
		"max_weight": 1.56,
		"prob_weight": 34.0,
		"rarity": "Phổ biến",
		"rarity_stars": "Hạng I · Phổ biến",
		"rarity_color": Color(0.26, 0.86, 0.68),
		"zone_hw": 0.220,
		"drift_speed": 0.72,
		"drift_range": 0.16,
		"thrash_amp": 0.08,
		"thrash_freq": 1.35,
		"progress_rate": 0.28,
		"stamina_bonus": 8.0,
		"morale_bonus": 2.0,
		"body_color": Color(0.92, 0.34, 0.28),
		"fin_color": Color(0.98, 0.68, 0.42),
		"body_scale": Vector3(0.14, 0.20, 0.48),
	},
	{
		"id": "muc_ong",
		"name": "Mực Ống Đại Dương",
		"base_weight": 0.90,
		"min_weight": 0.65,
		"max_weight": 1.24,
		"prob_weight": 28.0,
		"rarity": "Phổ biến",
		"rarity_stars": "Hạng I · Phổ biến",
		"rarity_color": Color(0.32, 0.82, 0.98),
		"zone_hw": 0.205,
		"drift_speed": 0.96,
		"drift_range": 0.18,
		"thrash_amp": 0.10,
		"thrash_freq": 1.85,
		"progress_rate": 0.27,
		"stamina_bonus": 8.0,
		"morale_bonus": 2.0,
		"body_color": Color(0.94, 0.86, 0.88),
		"fin_color": Color(0.86, 0.56, 0.66),
		"body_scale": Vector3(0.12, 0.14, 0.52),
	},
	{
		"id": "ca_mu_do",
		"name": "Cá Mú Đỏ",
		"base_weight": 2.80,
		"min_weight": 2.24,
		"max_weight": 3.48,
		"prob_weight": 20.0,
		"rarity": "Khá hiếm",
		"rarity_stars": "Hạng II · Khá hiếm",
		"rarity_color": Color(0.76, 0.56, 1.0),
		"zone_hw": 0.182,
		"drift_speed": 1.15,
		"drift_range": 0.20,
		"thrash_amp": 0.14,
		"thrash_freq": 2.10,
		"progress_rate": 0.23,
		"stamina_bonus": 10.0,
		"morale_bonus": 3.0,
		"body_color": Color(0.84, 0.18, 0.16),
		"fin_color": Color(0.96, 0.44, 0.22),
		"body_scale": Vector3(0.20, 0.28, 0.64),
	},
	{
		"id": "ca_bop",
		"name": "Cá Bớp Biển Đông",
		"base_weight": 4.50,
		"min_weight": 3.72,
		"max_weight": 5.38,
		"prob_weight": 12.0,
		"rarity": "Hiếm",
		"rarity_stars": "Hạng III · Hiếm",
		"rarity_color": Color(1.0, 0.78, 0.24),
		"zone_hw": 0.160,
		"drift_speed": 1.38,
		"drift_range": 0.22,
		"thrash_amp": 0.19,
		"thrash_freq": 2.45,
		"progress_rate": 0.20,
		"stamina_bonus": 12.0,
		"morale_bonus": 4.0,
		"body_color": Color(0.28, 0.36, 0.42),
		"fin_color": Color(0.78, 0.84, 0.88),
		"body_scale": Vector3(0.22, 0.26, 0.84),
	},
	{
		"id": "ca_ngu",
		"name": "Cá Ngừ Đại Dương",
		"base_weight": 8.20,
		"min_weight": 7.05,
		"max_weight": 9.85,
		"prob_weight": 6.0,
		"rarity": "Huyền thoại",
		"rarity_stars": "Hạng S · Huyền thoại",
		"rarity_color": Color(1.0, 0.46, 0.22),
		"zone_hw": 0.138,
		"drift_speed": 1.65,
		"drift_range": 0.24,
		"thrash_amp": 0.25,
		"thrash_freq": 2.90,
		"progress_rate": 0.17,
		"stamina_bonus": 16.0,
		"morale_bonus": 6.0,
		"body_color": Color(0.12, 0.30, 0.56),
		"fin_color": Color(0.98, 0.84, 0.22),
		"body_scale": Vector3(0.28, 0.38, 1.06),
	},
]


## Custom Crisp Tension Reel Bar Widget (Safe-Area, zero heap allocations per frame)
class TensionBarControl extends Control:
	var tension: float = 0.45
	var safe_center: float = 0.50
	var safe_half_width: float = 0.20
	var progress: float = 0.0
	var red_danger_ratio: float = 0.0
	var slack_danger_ratio: float = 0.0
	var is_reeling_active: bool = false
	var pulse_t: float = 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return

		var track_y := 8.0
		var track_h := maxf(18.0, h * 0.42)
		var track_rect := Rect2(0.0, track_y, w, track_h)

		# Deep maritime bar background
		draw_rect(track_rect, Color(0.04, 0.10, 0.18, 0.92), true)

		# Left slack zone (0.00 -> 0.08)
		var slack_w := w * 0.08
		var slack_flash := 0.25 + 0.45 * slack_danger_ratio * (0.5 + 0.5 * sin(pulse_t * 14.0))
		draw_rect(Rect2(0.0, track_y, slack_w, track_h), Color(0.28, 0.56, 0.86, slack_flash), true)

		# Right red over-tension snap zone (0.88 -> 1.00)
		var red_x := w * 0.88
		var red_w := w - red_x
		var red_alpha := 0.42 + 0.52 * red_danger_ratio * (0.5 + 0.5 * sin(pulse_t * 18.0))
		draw_rect(Rect2(red_x, track_y, red_w, track_h), Color(0.96, 0.20, 0.18, red_alpha), true)

		# Moving Green Safe Zone
		var z0 := clampf(safe_center - safe_half_width, 0.06, 0.86)
		var z1 := clampf(safe_center + safe_half_width, z0 + 0.08, 0.88)
		var zx := z0 * w
		var zw := (z1 - z0) * w
		var in_zone := (tension >= z0 and tension <= z1)
		var zone_fill := Color(0.14, 0.86, 0.48, 0.56 if in_zone else 0.34)
		var zone_border := Color(0.42, 1.0, 0.68, 0.95 if in_zone else 0.72)
		draw_rect(Rect2(zx, track_y + 1.0, zw, track_h - 2.0), zone_fill, true)
		draw_rect(Rect2(zx, track_y + 1.0, zw, track_h - 2.0), zone_border, false, 2.0)

		# Outer track border
		var border_col := Color(1.0, 0.34, 0.28, 0.95) if tension > 0.88 else Color(0.36, 0.84, 0.98, 0.72)
		draw_rect(track_rect, border_col, false, 1.8)

		# Live Tension Needle + Top Indicator Triangle
		var nx := clampf(tension, 0.0, 1.0) * w
		var needle_col := Color(1.0, 0.32, 0.24) if tension > 0.88 else (Color(0.62, 1.0, 0.72) if in_zone else Color(1.0, 0.94, 0.62))
		draw_line(Vector2(nx, track_y - 3.0), Vector2(nx, track_y + track_h + 3.0), Color(0.02, 0.05, 0.10, 0.95), 5.5, true)
		draw_line(Vector2(nx, track_y - 3.0), Vector2(nx, track_y + track_h + 3.0), needle_col, 3.0, true)

		var tri := PackedVector2Array([
			Vector2(nx, track_y + 1.0),
			Vector2(nx - 5.5, track_y - 6.5),
			Vector2(nx + 5.5, track_y - 6.5),
		])
		draw_colored_polygon(tri, needle_col)

		# Catch Progress Bar right underneath tension bar
		var prog_y := track_y + track_h + 9.0
		var prog_h := maxf(10.0, h - prog_y - 2.0)
		var prog_rect := Rect2(0.0, prog_y, w, prog_h)
		draw_rect(prog_rect, Color(0.05, 0.12, 0.20, 0.90), true)
		var pw := clampf(progress, 0.0, 1.0) * w
		if pw > 1.0:
			var pcol := Color(0.20, 0.88, 0.62, 0.95) if in_zone else Color(0.92, 0.76, 0.26, 0.88)
			draw_rect(Rect2(1.0, prog_y + 1.0, maxf(0.0, pw - 2.0), maxf(2.0, prog_h - 2.0)), pcol, true)
		draw_rect(prog_rect, Color(0.32, 0.78, 0.92, 0.55), false, 1.4)


# ==============================================================================
# RUNTIME STATE
# ==============================================================================
var _state: int = State.IDLE
var _is_active: bool = false
var _is_headless: bool = false
var _rng := RandomNumberGenerator.new()

# Context & player restore snapshot
var _player: Node3D = null
var _prev_camera: Camera3D = null
var _spot_id: String = "fishing_naval_pier"
var _spot_pos: Vector3 = Vector3(48.0, 2.85, 3.0)
var _sea_yaw: float = PI
var _fwd_dir: Vector3 = Vector3(0.0, 0.0, 1.0)
var _right_dir: Vector3 = Vector3(-1.0, 0.0, 0.0)

var _saved_player_pos: Vector3 = Vector3.ZERO
var _saved_player_yaw: float = 0.0
var _saved_player_visible: bool = true
var _saved_avatar_visible: bool = false
var _saved_was_active: bool = true

# Session summary counters
var _session_elapsed: float = 0.0
var _session_caught_count: int = 0
var _session_total_weight: float = 0.0
var _session_escaped_count: int = 0
var _session_catches: Array[Dictionary] = []
var _session_best_catch: Dictionary = {}

# Fishing state timers & physics
var _anim_phase: float = 0.0
var _state_timer: float = 0.0
var _cast_t: float = 0.0
var _cast_dist: float = 12.5
var _bobber_start_pos: Vector3 = Vector3.ZERO
var _bobber_land_pos: Vector3 = Vector3.ZERO
var _bobber_world_pos: Vector3 = Vector3.ZERO
var _rod_tip_world_pos: Vector3 = Vector3.ZERO

var _wait_duration: float = 4.5
var _nibble_times: PackedFloat32Array = PackedFloat32Array()
var _nibble_fired_count: int = 0
var _nibble_dip: float = 0.0
var _idle_ripple_timer: float = 1.2
var _bite_remaining: float = 0.0

# Hooked fish & tension reeling state
var _current_species: Dictionary = {}
var _current_weight_kg: float = 1.2
var _is_reeling: bool = false
var _space_reeling: bool = false
var _button_reeling: bool = false
var _pointer_reeling: bool = false
var _reel_touch_id: int = -1
var _line_tension: float = 0.0
var _bend_smooth: float = 0.0
var _catch_progress: float = 0.0
var _safe_zone_center: float = 0.50
var _safe_zone_hw: float = 0.20
var _red_zone_timer: float = 0.0
var _slack_timer: float = 0.0
var _fish_dist: float = 12.0
var _fish_lateral: float = 0.0
var _fish_fight_phase: float = 0.0
var _foam_ripple_timer: float = 0.0
var _reel_click_timer: float = 0.0
var _hook_yank_pulse: float = 0.0
var _caught_lift_t: float = 0.0

# Camera blend state
var _fishing_cam: Camera3D = null
var _cam_blend_t: float = 1.0
var _cam_blend_start: Transform3D = Transform3D.IDENTITY
const CAM_BLEND_DURATION: float = 0.45

# 3D Fishing Rig (all cast_shadow = OFF, 0 dynamic lights!)
var _rig_root: Node3D = null
var _rod_root: Node3D = null
var _reel_crank: Node3D = null
var _rod_seg_nodes: Array[MeshInstance3D] = []
var _rod_points: PackedVector3Array = PackedVector3Array()
var _bobber_root: Node3D = null
var _bobber_antenna_mat: StandardMaterial3D = null
var _fish_root: Node3D = null
var _fish_tail: Node3D = null
var _fish_body_mat: StandardMaterial3D = null
var _fish_fin_mat: StandardMaterial3D = null

var _line_mesh_inst: MeshInstance3D = null
var _line_mesh: ImmediateMesh = null
var _line_mat: StandardMaterial3D = null

# Pooled water ripples & splash droplets (zero allocations at runtime!)
var _ripple_pool: Array[Dictionary] = []
var _ripple_next_idx: int = 0
var _splash_root: Node3D = null
var _splash_drops: Array[MeshInstance3D] = []
var _splash_vels: PackedVector3Array = PackedVector3Array()
var _splash_age: float = 99.0
const SPLASH_LIFE: float = 0.55

# Procedural 16-bit PCM Audio (lazy-synthesized once on first start_minigame, freed cleanly in _exit_tree)
var _sfx_initialized: bool = false
var _sfx_main: AudioStreamPlayer = null
var _sfx_reel: AudioStreamPlayer = null
var _wav_splash_plop: AudioStreamWAV = null
var _wav_nibble: AudioStreamWAV = null
var _wav_bite_yank: AudioStreamWAV = null
var _wav_reel_click: AudioStreamWAV = null
var _wav_line_snap: AudioStreamWAV = null
var _wav_victory_chime: AudioStreamWAV = null

# Safe-Area CanvasLayer UI
var _ui_layer: CanvasLayer = null
var _safe_root: Control = null
var _top_left_pill: PanelContainer = null
var _lbl_spot_status: Label = null
var _btn_exit: Button = null
var _bite_banner: PanelContainer = null
var _lbl_bite_title: Label = null
var _bite_timer_bar: ProgressBar = null
var _toast_panel: PanelContainer = null
var _lbl_toast: Label = null
var _toast_time_left: float = 0.0
var _hint_pill: PanelContainer = null
var _lbl_hint: Label = null
var _btn_action: Button = null
var _reel_panel: PanelContainer = null
var _lbl_reel_header: Label = null
var _lbl_reel_stats: Label = null
var _tension_bar: TensionBarControl = null
var _trophy_card: PanelContainer = null
var _lbl_trophy_rarity: Label = null
var _lbl_trophy_species: Label = null
var _lbl_trophy_weight: Label = null
var _lbl_trophy_note: Label = null
var _lbl_trophy_session: Label = null
var _btn_continue: Button = null
var _btn_trophy_exit: Button = null

# Reusable UI StyleBoxes
var _style_pill: StyleBoxFlat = null
var _style_card: StyleBoxFlat = null
var _style_btn_primary: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_reel: StyleBoxFlat = null
var _style_btn_exit: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
var _style_bite_banner: StyleBoxFlat = null
var _last_vp_size: Vector2 = Vector2.ZERO

# Cached autoload node references (resolved cleanly via /root/ for both game runtime & standalone --script tests!)
var _game_state_ref: Node = null
var _ocean_physics_ref: Node = null
var _life_events_ref: Node = null
var _audio_mgr_ref: Node = null


func _gs() -> Node:
	if _game_state_ref == null or not is_instance_valid(_game_state_ref):
		_game_state_ref = get_node_or_null("/root/GameState")
	return _game_state_ref


func _op() -> Node:
	if _ocean_physics_ref == null or not is_instance_valid(_ocean_physics_ref):
		_ocean_physics_ref = get_node_or_null("/root/OceanPhysics")
	return _ocean_physics_ref


func _ile() -> Node:
	if _life_events_ref == null or not is_instance_valid(_life_events_ref):
		_life_events_ref = get_node_or_null("/root/IslandLifeEvents")
	return _life_events_ref


func _am() -> Node:
	if _audio_mgr_ref == null or not is_instance_valid(_audio_mgr_ref):
		_audio_mgr_ref = get_node_or_null("/root/AudioManager")
	return _audio_mgr_ref


# ==============================================================================
# LIFECYCLE
# ==============================================================================
func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_rng.seed = 1892026
	_rod_points.resize(ROD_SEGMENTS + 1)
	_splash_vels.resize(SPLASH_DROP_COUNT)
	_game_state_ref = get_node_or_null("/root/GameState")
	_ocean_physics_ref = get_node_or_null("/root/OceanPhysics")
	_life_events_ref = get_node_or_null("/root/IslandLifeEvents")
	_audio_mgr_ref = get_node_or_null("/root/AudioManager")

	_build_3d_fishing_rig()
	_build_ui()

	_set_rig_visible(false)
	if _ui_layer != null:
		_ui_layer.visible = false
	set_process(false)


func _ensure_sfx_ready() -> void:
	if _sfx_initialized:
		return
	_sfx_initialized = true
	_build_audio_players_and_sfx()


func _exit_tree() -> void:
	var vp_exit := get_viewport()
	if vp_exit != null and vp_exit.size_changed.is_connected(_apply_safe_area):
		vp_exit.size_changed.disconnect(_apply_safe_area)
	if _is_active:
		stop_minigame()

	for p in [_sfx_main, _sfx_reel]:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_main = null
	_sfx_reel = null

	_wav_splash_plop = null
	_wav_nibble = null
	_wav_bite_yank = null
	_wav_reel_click = null
	_wav_line_snap = null
	_wav_victory_chime = null
	_sfx_initialized = false

	if _line_mesh != null:
		_line_mesh.clear_surfaces()
	if _line_mesh_inst != null and is_instance_valid(_line_mesh_inst):
		_line_mesh_inst.mesh = null
		_line_mesh_inst.material_override = null
	_line_mesh = null
	_line_mat = null
	_bobber_antenna_mat = null
	_fish_body_mat = null
	_fish_fin_mat = null

	_ripple_pool.clear()
	_rod_seg_nodes.clear()
	_splash_drops.clear()
	_player = null
	_prev_camera = null
	_game_state_ref = null
	_ocean_physics_ref = null
	_life_events_ref = null
	_audio_mgr_ref = null


# ==============================================================================
# UNIFORM PUBLIC API & DETERMINISTIC TEST HELPERS
# ==============================================================================
func is_active() -> bool:
	return _is_active


func get_state_name() -> String:
	return STATE_NAMES[clampi(_state, 0, STATE_NAMES.size() - 1)]


func get_bobber_world_pos() -> Vector3:
	return _bobber_world_pos


func get_rod_tip_world_pos() -> Vector3:
	return _rod_tip_world_pos


func get_line_tension() -> float:
	return _line_tension


func get_catch_progress() -> float:
	return _catch_progress


func get_safe_zone_center() -> float:
	return _safe_zone_center


func get_current_species() -> Dictionary:
	return _current_species.duplicate(true)


func get_safe_root() -> Control:
	return _safe_root


func start_minigame(player: Node3D, context: Dictionary = {}) -> void:
	_ensure_sfx_ready()
	if _is_active:
		stop_minigame()
	if player == null or not is_instance_valid(player):
		return

	_player = player
	_spot_id = str(context.get("spot_id", "fishing_naval_pier"))
	var default_pos := Vector3(-192.0, 2.65, -120.5) if _spot_id == "fishing_lock_pier" else Vector3(48.0, 2.85, 5.05)
	_spot_pos = context.get("spot_pos", default_pos) as Vector3
	if _spot_id == "fishing_naval_pier" and _spot_pos.z < 5.0:
		_spot_pos.z = 5.05
	_sea_yaw = float(context.get("sea_yaw", PI))
	_fwd_dir = Vector3(-sin(_sea_yaw), 0.0, -cos(_sea_yaw)).normalized()
	_right_dir = Vector3(cos(_sea_yaw), 0.0, -sin(_sea_yaw)).normalized()

	# Snapshot player state for clean restoration on stop_minigame()
	_saved_player_pos = _player.global_position
	_saved_player_yaw = _player.rotation.y
	_saved_player_visible = _player.visible
	_saved_was_active = bool(_player.call("is_player_active")) if _player.has_method("is_player_active") else true
	var avatar := _get_player_avatar(_player)
	_saved_avatar_visible = avatar.visible if avatar != null else false

	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()
		if _prev_camera != null and is_instance_valid(_prev_camera):
			_cam_blend_start = _prev_camera.global_transform
		else:
			_cam_blend_start = _compute_target_camera_transform()
	else:
		_cam_blend_start = _compute_target_camera_transform()

	# Disable walking control, keep Thủ Trưởng visible in 3rd-person standing cleanly at spot_pos facing sea_yaw
	if _player.has_method("set_player_active"):
		_player.call("set_player_active", false)
	_player.visible = true
	_player.global_position = _spot_pos
	_player.rotation = Vector3(0.0, _sea_yaw, 0.0)
	if avatar != null:
		avatar.visible = true
		avatar.rotation = Vector3.ZERO
	var gs_start := _gs()
	if gs_start != null:
		gs_start.set("minigame_active", true)
		if gs_start.has_method("release_mouse_capture"):
			gs_start.call("release_mouse_capture")

	# Reset session counters & state
	_is_active = true
	_session_elapsed = 0.0
	_session_caught_count = 0
	_session_total_weight = 0.0
	_session_escaped_count = 0
	_session_catches.clear()
	_session_best_catch.clear()
	_anim_phase = 0.0
	_toast_time_left = 0.0
	_line_tension = 0.0
	_bend_smooth = 0.0
	_catch_progress = 0.0
	_hook_yank_pulse = 0.0
	_reset_reeling_inputs()
	_hide_all_ripples_and_splash()

	# Activate cinematic over-the-shoulder camera
	_cam_blend_t = 0.0
	if _fishing_cam != null:
		_fishing_cam.global_transform = _cam_blend_start
		_fishing_cam.current = true
		_fishing_cam.make_current()

	_set_rig_visible(true)
	if _ui_layer != null:
		_ui_layer.visible = true
	_apply_safe_area()
	_enter_state(State.READY)
	_pose_commander_for_fishing(1.0)
	_update_rod_and_line(0.0)

	set_process(true)
	minigame_started.emit()


func stop_minigame() -> void:
	if not _is_active:
		return

	var summary := {
		"minigame": "fishing",
		"spot_id": _spot_id,
		"caught_count": _session_caught_count,
		"total_weight_kg": snappedf(_session_total_weight, 0.01),
		"catches": _session_catches.duplicate(true),
		"best_catch": _session_best_catch.duplicate(true),
		"escaped_count": _session_escaped_count,
		"duration_sec": snappedf(_session_elapsed, 0.01),
	}

	_is_active = false
	_state = State.IDLE
	_reset_reeling_inputs()
	set_process(false)

	if _sfx_main != null and is_instance_valid(_sfx_main):
		_sfx_main.stop()
	if _sfx_reel != null and is_instance_valid(_sfx_reel):
		_sfx_reel.stop()

	_set_rig_visible(false)
	_hide_all_ripples_and_splash()
	if _line_mesh != null:
		_line_mesh.clear_surfaces()
	if _ui_layer != null:
		_ui_layer.visible = false
	if _fishing_cam != null:
		_fishing_cam.current = false

	if _player != null and is_instance_valid(_player):
		var rig := _get_player_rig(_player)
		if not rig.is_empty():
			HumanoidRigHelper.apply_pose(rig, "idle", 0.0, 1.0, 1.0)
		_player.global_position = _saved_player_pos
		_player.rotation = Vector3(0.0, _saved_player_yaw, 0.0)
		if _player.has_method("set_player_active"):
			_player.call("set_player_active", _saved_was_active)
		else:
			_player.visible = _saved_player_visible
			var avatar := _get_player_avatar(_player)
			if avatar != null:
				avatar.visible = _saved_avatar_visible

	if _prev_camera != null and is_instance_valid(_prev_camera):
		_prev_camera.current = true
		_prev_camera.make_current()
	_prev_camera = null
	_player = null
	var gs_stop := _gs()
	if gs_stop != null:
		gs_stop.set("minigame_active", false)
		if gs_stop.has_method("release_mouse_capture"):
			gs_stop.call("release_mouse_capture")

	minigame_finished.emit(summary)


func cast_line() -> void:
	if not _is_active:
		return
	if _state == State.CAUGHT:
		_enter_state(State.READY)
	if _state != State.READY:
		return

	_cast_t = 0.0
	_cast_dist = _compute_safe_cast_distance()
	_bobber_start_pos = _rod_tip_world_pos
	var lateral_var := _rng.randf_range(-1.1, 1.1)
	var land_xz := _spot_pos + _fwd_dir * _cast_dist + _right_dir * lateral_var
	var wave_y := _sample_ocean_y(land_xz.x, land_xz.z)
	_bobber_land_pos = Vector3(land_xz.x, wave_y, land_xz.z)
	_fish_dist = _cast_dist
	_fish_lateral = lateral_var
	_enter_state(State.CASTING)
	_play_sfx(_wav_nibble, -13.0, false, 1.25)


func trigger_bite_now() -> void:
	if not _is_active:
		return
	if _state == State.READY:
		_cast_dist = _compute_safe_cast_distance()
		var land_xz := _spot_pos + _fwd_dir * _cast_dist
		_bobber_land_pos = Vector3(land_xz.x, _sample_ocean_y(land_xz.x, land_xz.z), land_xz.z)
		_bobber_world_pos = _bobber_land_pos
		_fish_dist = _cast_dist
		_fish_lateral = 0.0
		_roll_next_species()
		_enter_state(State.WAITING)
	elif _state == State.CASTING:
		_bobber_world_pos = _bobber_land_pos
		_enter_state(State.WAITING)

	if _state != State.WAITING:
		return
	_trigger_main_bite()


func hook_fish() -> void:
	if not _is_active or _state != State.BITE_WINDOW:
		return
	_hook_yank_pulse = 1.0
	_line_tension = 0.44
	_catch_progress = 0.14
	_safe_zone_center = 0.48
	_safe_zone_hw = float(_current_species.get("zone_hw", 0.20))
	_red_zone_timer = 0.0
	_slack_timer = 0.0
	_fish_fight_phase = _rng.randf_range(0.0, TAU)
	_foam_ripple_timer = 0.15
	_reel_click_timer = 0.0
	_apply_fish_species_visuals(_current_species)
	_enter_state(State.REELING)
	_spawn_ripple(_bobber_world_pos, 1.35)
	_trigger_splash(_bobber_world_pos, 1.15)
	_play_sfx(_wav_reel_click, -7.0, true, 1.12)


func set_reeling(holding: bool) -> void:
	if not _is_active:
		_reset_reeling_inputs()
		return
	_is_reeling = holding
	if not holding:
		_space_reeling = false
		_button_reeling = false
		_pointer_reeling = false
	_refresh_action_button_visual()


# ==============================================================================
# 3D RIG BUILDERS (ZERO DYNAMIC LIGHTS, ALL cast_shadow = OFF!)
# ==============================================================================
func _build_3d_fishing_rig() -> void:
	_rig_root = Node3D.new()
	_rig_root.name = "Fishing3DRig"
	_rig_root.top_level = true
	add_child(_rig_root)

	# Cinematic over-the-shoulder Camera3D
	_fishing_cam = Camera3D.new()
	_fishing_cam.name = "FishingShoulderCamera"
	_fishing_cam.top_level = true
	_fishing_cam.fov = 60.0
	_fishing_cam.near = 0.10
	_fishing_cam.far = 9000.0
	_fishing_cam.current = false
	_rig_root.add_child(_fishing_cam)

	# 1. 10-Segment Flexible Tapered Carbon/Bamboo Fishing Rod + Cork Grip + Spinning Reel
	_rod_root = Node3D.new()
	_rod_root.name = "FishingRodRoot"
	_rig_root.add_child(_rod_root)

	var mat_cork := _make_std_mat(Color(0.68, 0.50, 0.31), 0.85, 0.0)
	var mat_carbon := _make_std_mat(Color(0.14, 0.17, 0.21), 0.34, 0.35)
	var mat_bamboo := _make_std_mat(Color(0.76, 0.60, 0.30), 0.42, 0.15)
	var mat_metal := _make_std_mat(Color(0.76, 0.80, 0.86), 0.24, 0.82)
	var mat_gold := _make_std_mat(Color(0.92, 0.74, 0.24), 0.28, 0.72)

	# Cork butt handle & reel seat (anchored locally at _rod_root origin = right hand grip)
	var grip_mesh := CylinderMesh.new()
	grip_mesh.top_radius = 0.019
	grip_mesh.bottom_radius = 0.023
	grip_mesh.height = 0.42
	grip_mesh.radial_segments = 10
	grip_mesh.material = mat_cork
	var grip_mi := MeshInstance3D.new()
	grip_mi.name = "RodCorkGrip"
	grip_mi.mesh = grip_mesh
	grip_mi.position = Vector3(0.0, 0.0, 0.06)
	grip_mi.rotation.x = PI * 0.5
	grip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_root.add_child(grip_mi)

	# Metallic Spinning Reel mounted beneath grip
	var reel_seat := MeshInstance3D.new()
	reel_seat.name = "SpinningReel"
	var reel_cyl := CylinderMesh.new()
	reel_cyl.top_radius = 0.036
	reel_cyl.bottom_radius = 0.042
	reel_cyl.height = 0.075
	reel_cyl.radial_segments = 12
	reel_cyl.material = mat_metal
	reel_seat.mesh = reel_cyl
	reel_seat.position = Vector3(0.0, -0.055, -0.10)
	reel_seat.rotation.z = PI * 0.5
	reel_seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_root.add_child(reel_seat)

	var spool_mi := MeshInstance3D.new()
	var spool_cyl := CylinderMesh.new()
	spool_cyl.top_radius = 0.032
	spool_cyl.bottom_radius = 0.032
	spool_cyl.height = 0.062
	spool_cyl.radial_segments = 10
	spool_cyl.material = mat_gold
	spool_mi.mesh = spool_cyl
	spool_mi.position = Vector3(0.0, -0.055, -0.145)
	spool_mi.rotation.x = PI * 0.5
	spool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_root.add_child(spool_mi)

	_reel_crank = Node3D.new()
	_reel_crank.name = "ReelCrank"
	_reel_crank.position = Vector3(-0.045, -0.055, -0.10)
	_rod_root.add_child(_reel_crank)
	var crank_arm := MeshInstance3D.new()
	var arm_box := BoxMesh.new()
	arm_box.size = Vector3(0.012, 0.062, 0.012)
	arm_box.material = mat_metal
	crank_arm.mesh = arm_box
	crank_arm.position = Vector3(0.0, 0.028, 0.0)
	crank_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reel_crank.add_child(crank_arm)
	var crank_knob := MeshInstance3D.new()
	var knob_cyl := CylinderMesh.new()
	knob_cyl.top_radius = 0.011
	knob_cyl.bottom_radius = 0.011
	knob_cyl.height = 0.028
	knob_cyl.radial_segments = 8
	knob_cyl.material = mat_cork
	crank_knob.mesh = knob_cyl
	crank_knob.position = Vector3(-0.014, 0.055, 0.0)
	crank_knob.rotation.z = PI * 0.5
	crank_knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reel_crank.add_child(crank_knob)

	# 10 Tapered Flexible Rod Segments placed directly in world space under _rig_root for exact parabolic bend
	var seg_len := ROD_TOTAL_LENGTH / float(ROD_SEGMENTS)
	var guide_torus := TorusMesh.new()
	guide_torus.inner_radius = 0.008
	guide_torus.outer_radius = 0.014
	guide_torus.rings = 8
	guide_torus.ring_segments = 6
	guide_torus.material = mat_metal

	_rod_seg_nodes.clear()
	for i in range(ROD_SEGMENTS):
		var u0 := float(i) / float(ROD_SEGMENTS)
		var u1 := float(i + 1) / float(ROD_SEGMENTS)
		var r_bot := lerpf(0.0155, 0.0032, u0)
		var r_top := lerpf(0.0155, 0.0026, u1)

		var seg_mesh := CylinderMesh.new()
		seg_mesh.bottom_radius = r_bot
		seg_mesh.top_radius = r_top
		seg_mesh.height = seg_len * 1.03
		seg_mesh.radial_segments = 8
		seg_mesh.rings = 1
		seg_mesh.material = mat_bamboo if (i % 3 == 0 and i < 7) else mat_carbon

		var seg_mi := MeshInstance3D.new()
		seg_mi.name = "RodSegment_%02d" % i
		seg_mi.mesh = seg_mesh
		seg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rig_root.add_child(seg_mi)

		# Small chrome line-guide rings along underside of segments 2, 5, 8, 9
		if i == 2 or i == 5 or i == 8 or i == 9:
			var g_mi := MeshInstance3D.new()
			g_mi.mesh = guide_torus
			g_mi.position = Vector3(0.0, seg_len * 0.42, r_top + 0.014)
			g_mi.rotation.x = PI * 0.5
			g_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg_mi.add_child(g_mi)

		_rod_seg_nodes.append(seg_mi)

	# 2. Bright 3D Red-White Spherical Bobber (Phao Câu) + Antenna Tip
	_bobber_root = Node3D.new()
	_bobber_root.name = "FishingBobber"
	_rig_root.add_child(_bobber_root)

	var mat_bob_red := _make_std_mat(Color(0.96, 0.14, 0.12), 0.22, 0.05)
	mat_bob_red.emission_enabled = true
	mat_bob_red.emission = Color(0.95, 0.18, 0.12)
	mat_bob_red.emission_energy_multiplier = 0.22

	var mat_bob_white := _make_std_mat(Color(0.97, 0.98, 0.99), 0.26, 0.05)
	var mat_bob_band := _make_std_mat(Color(0.10, 0.12, 0.16), 0.40, 0.10)

	_bobber_antenna_mat = _make_std_mat(Color(1.0, 0.88, 0.18), 0.20, 0.0)
	_bobber_antenna_mat.emission_enabled = true
	_bobber_antenna_mat.emission = Color(1.0, 0.84, 0.14)
	_bobber_antenna_mat.emission_energy_multiplier = 0.55

	# Upper red hemisphere + lower white hemisphere (two overlapping offset spheres -> clean red/white split!)
	var top_sphere := SphereMesh.new()
	top_sphere.radius = 0.145
	top_sphere.height = 0.165
	top_sphere.radial_segments = 16
	top_sphere.rings = 8
	top_sphere.is_hemisphere = true
	top_sphere.material = mat_bob_red
	var bob_top := MeshInstance3D.new()
	bob_top.name = "BobberRedTop"
	bob_top.mesh = top_sphere
	bob_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bobber_root.add_child(bob_top)

	var bot_sphere := SphereMesh.new()
	bot_sphere.radius = 0.145
	bot_sphere.height = 0.165
	bot_sphere.radial_segments = 16
	bot_sphere.rings = 8
	bot_sphere.is_hemisphere = true
	bot_sphere.material = mat_bob_white
	var bob_bot := MeshInstance3D.new()
	bob_bot.name = "BobberWhiteBottom"
	bob_bot.mesh = bot_sphere
	bob_bot.rotation.x = PI
	bob_bot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bobber_root.add_child(bob_bot)

	var eq_band := MeshInstance3D.new()
	var eq_torus := TorusMesh.new()
	eq_torus.inner_radius = 0.132
	eq_torus.outer_radius = 0.152
	eq_torus.rings = 16
	eq_torus.ring_segments = 6
	eq_torus.material = mat_bob_band
	eq_band.mesh = eq_torus
	eq_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bobber_root.add_child(eq_band)

	# High-visibility antenna mast + glowing tip bead
	var ant_mi := MeshInstance3D.new()
	var ant_cyl := CylinderMesh.new()
	ant_cyl.top_radius = 0.012
	ant_cyl.bottom_radius = 0.018
	ant_cyl.height = 0.28
	ant_cyl.radial_segments = 8
	ant_cyl.material = mat_bob_white
	ant_mi.mesh = ant_cyl
	ant_mi.position = Vector3(0.0, 0.25, 0.0)
	ant_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bobber_root.add_child(ant_mi)

	var ant_tip := MeshInstance3D.new()
	var tip_sph := SphereMesh.new()
	tip_sph.radius = 0.032
	tip_sph.height = 0.064
	tip_sph.radial_segments = 10
	tip_sph.rings = 6
	tip_sph.material = _bobber_antenna_mat
	ant_tip.mesh = tip_sph
	ant_tip.position = Vector3(0.0, 0.40, 0.0)
	ant_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bobber_root.add_child(ant_tip)

	# 3. 3D Struggling / Caught Fish Mesh (shown in waves during REELING and lifted during CAUGHT!)
	_fish_root = Node3D.new()
	_fish_root.name = "HookedFish3D"
	_fish_root.visible = false
	_rig_root.add_child(_fish_root)

	_fish_body_mat = _make_std_mat(Color(0.92, 0.34, 0.28), 0.24, 0.28)
	_fish_fin_mat = _make_std_mat(Color(0.98, 0.68, 0.42), 0.34, 0.15)

	var fish_body := MeshInstance3D.new()
	var f_sph := SphereMesh.new()
	f_sph.radius = 0.50
	f_sph.height = 1.00
	f_sph.radial_segments = 14
	f_sph.rings = 10
	f_sph.material = _fish_body_mat
	fish_body.mesh = f_sph
	fish_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fish_root.add_child(fish_body)

	var dorsal := MeshInstance3D.new()
	var d_prism := PrismMesh.new()
	d_prism.size = Vector3(0.06, 0.34, 0.44)
	d_prism.material = _fish_fin_mat
	dorsal.mesh = d_prism
	dorsal.position = Vector3(0.0, 0.46, -0.02)
	dorsal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fish_root.add_child(dorsal)

	_fish_tail = Node3D.new()
	_fish_tail.position = Vector3(0.0, 0.0, 0.48)
	_fish_root.add_child(_fish_tail)
	var tail_mi := MeshInstance3D.new()
	var t_prism := PrismMesh.new()
	t_prism.size = Vector3(0.06, 0.56, 0.34)
	t_prism.material = _fish_fin_mat
	tail_mi.mesh = t_prism
	tail_mi.position = Vector3(0.0, 0.0, 0.16)
	tail_mi.rotation.x = -PI * 0.5
	tail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fish_tail.add_child(tail_mi)

	# 4. Dynamic Translucent Fishing Line (ImmediateMesh camera-facing ribbon -> 1 draw call!)
	_line_mesh = ImmediateMesh.new()
	_line_mat = StandardMaterial3D.new()
	_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line_mat.render_priority = 2
	_line_mat.albedo_color = Color(0.96, 0.99, 1.0, 0.85)

	_line_mesh_inst = MeshInstance3D.new()
	_line_mesh_inst.name = "FishingLineRibbon"
	_line_mesh_inst.mesh = _line_mesh
	_line_mesh_inst.material_override = _line_mat
	_line_mesh_inst.extra_cull_margin = 256.0
	_line_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig_root.add_child(_line_mesh_inst)

	# 5. Pooled Expanding Concentric Water Ripple Rings (zero runtime allocations!)
	var ripple_torus := TorusMesh.new()
	ripple_torus.inner_radius = 0.86
	ripple_torus.outer_radius = 1.00
	ripple_torus.rings = 22
	ripple_torus.ring_segments = 6

	_ripple_pool.clear()
	for i in range(RIPPLE_POOL_SIZE):
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmat.render_priority = 2
		rmat.albedo_color = Color(0.90, 0.98, 1.0, 0.0)

		var rmi := MeshInstance3D.new()
		rmi.name = "WaterRipple_%d" % i
		rmi.mesh = ripple_torus
		rmi.material_override = rmat
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rmi.visible = false
		_rig_root.add_child(rmi)

		_ripple_pool.append({
			"node": rmi,
			"mat": rmat,
			"age": 99.0,
			"duration": 1.15,
			"max_scale": 1.8,
			"xz": Vector2.ZERO,
		})

	# 6. Reusable 3D Water Splash Droplet Crown
	_splash_root = Node3D.new()
	_splash_root.name = "WaterSplashCrown"
	_splash_root.visible = false
	_rig_root.add_child(_splash_root)

	var drop_mat := StandardMaterial3D.new()
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.albedo_color = Color(0.94, 0.99, 1.0, 0.86)

	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.068
	drop_mesh.height = 0.14
	drop_mesh.radial_segments = 8
	drop_mesh.rings = 6
	drop_mesh.material = drop_mat

	_splash_drops.clear()
	for i in range(SPLASH_DROP_COUNT):
		var dmi := MeshInstance3D.new()
		dmi.mesh = drop_mesh
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_splash_root.add_child(dmi)
		_splash_drops.append(dmi)


func _make_std_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _set_rig_visible(vis: bool) -> void:
	if _rig_root != null:
		_rig_root.visible = vis


func _hide_all_ripples_and_splash() -> void:
	for r in _ripple_pool:
		r["age"] = 99.0
		var n := r["node"] as MeshInstance3D
		if n != null:
			n.visible = false
	_splash_age = 99.0
	if _splash_root != null:
		_splash_root.visible = false
	if _fish_root != null:
		_fish_root.visible = false


# ==============================================================================
# PURE-GDSCRIPT 16-BIT PCM PROCEDURAL SFX (0 MB ASSETS, 0 LEAKS)
# ==============================================================================
func _build_audio_players_and_sfx() -> void:
	_sfx_main = AudioStreamPlayer.new()
	_sfx_main.name = "FishingSfxMain"
	add_child(_sfx_main)

	_sfx_reel = AudioStreamPlayer.new()
	_sfx_reel.name = "FishingSfxReel"
	add_child(_sfx_reel)

	_wav_splash_plop = _gen_splash_plop_wav()
	_wav_nibble = _gen_nibble_wav()
	_wav_bite_yank = _gen_bite_yank_wav()
	_wav_reel_click = _gen_reel_click_wav()
	_wav_line_snap = _gen_line_snap_wav()
	_wav_victory_chime = _gen_victory_chime_wav()


func _play_sfx(wav: AudioStreamWAV, volume_db: float = -8.0, use_reel_channel: bool = false, pitch: float = 1.0) -> void:
	if _is_headless or wav == null:
		return
	var p := _sfx_reel if use_reel_channel else _sfx_main
	if p == null or not is_instance_valid(p):
		return
	p.stream = wav
	p.volume_db = clampf(volume_db, -40.0, 0.0)
	p.pitch_scale = pitch
	p.play()


func _pack_pcm_16(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n := samples.size()
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in range(n):
		var v := clampi(int(roundf(clampf(samples[i], -0.96, 0.96) * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SFX_SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav


func _gen_splash_plop_wav() -> AudioStreamWAV:
	var dur := 0.36
	var n := int(dur * float(SFX_SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40101
	var phase := 0.0
	var lp := 0.0
	var dt := 1.0 / float(SFX_SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		# Classic water bubble plop rising pitch + filtered splash spray
		var freq := lerpf(165.0, 520.0, clampf(t / 0.14, 0.0, 1.0))
		phase += TAU * freq * dt
		var plop_env := exp(-t * 24.0) * smoothstep(0.0, 0.008, t)
		var splash_env := exp(-maxf(0.0, t - 0.02) * 11.5) * smoothstep(0.012, 0.045, t)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.26
		out[i] = sin(phase) * plop_env * 0.56 + (white - lp * 0.65) * splash_env * 0.38
	return _pack_pcm_16(out)


func _gen_nibble_wav() -> AudioStreamWAV:
	var dur := 0.16
	var n := int(dur * float(SFX_SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var dt := 1.0 / float(SFX_SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var freq := lerpf(280.0, 620.0, clampf(t / 0.09, 0.0, 1.0))
		phase += TAU * freq * dt
		var env := exp(-t * 28.0) * smoothstep(0.0, 0.006, t)
		out[i] = sin(phase) * env * 0.46
	return _pack_pcm_16(out)


func _gen_bite_yank_wav() -> AudioStreamWAV:
	var dur := 0.38
	var n := int(dur * float(SFX_SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40102
	var ph_low := 0.0
	var ph_hi := 0.0
	var lp := 0.0
	var dt := 1.0 / float(SFX_SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var f_low := lerpf(220.0, 92.0, clampf(t / 0.20, 0.0, 1.0))
		var f_hi := lerpf(780.0, 1180.0, clampf(t / 0.15, 0.0, 1.0))
		ph_low += TAU * f_low * dt
		ph_hi += TAU * f_hi * dt
		var env_low := exp(-t * 10.5) * smoothstep(0.0, 0.005, t)
		var env_hi := exp(-t * 16.0) * smoothstep(0.0, 0.010, t)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.30
		out[i] = sin(ph_low) * env_low * 0.48 + sin(ph_hi) * env_hi * 0.24 + lp * exp(-t * 14.0) * 0.34
	return _pack_pcm_16(out)


func _gen_reel_click_wav() -> AudioStreamWAV:
	var dur := 0.055
	var n := int(dur * float(SFX_SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var dt := 1.0 / float(SFX_SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		ph += TAU * 1950.0 * dt
		var env := exp(-t * 95.0) * smoothstep(0.0, 0.0015, t)
		out[i] = (sin(ph) * 0.65 + sin(ph * 2.15) * 0.35) * env * 0.42
	return _pack_pcm_16(out)


func _gen_line_snap_wav() -> AudioStreamWAV:
	var dur := 0.22
	var n := int(dur * float(SFX_SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var dt := 1.0 / float(SFX_SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var freq := lerpf(1350.0, 240.0, clampf(t / 0.16, 0.0, 1.0))
		ph += TAU * freq * dt
		var env := exp(-t * 18.0) * smoothstep(0.0, 0.002, t)
		out[i] = sin(ph) * env * 0.62
	return _pack_pcm_16(out)


func _gen_victory_chime_wav() -> AudioStreamWAV:
	var dur := 0.80
	var n := int(dur * float(SFX_SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var notes := [523.25, 659.25, 783.99, 1046.50] # C5 -> E5 -> G5 -> C6 bright maritime victory arpeggio
	var starts := [0.00, 0.11, 0.22, 0.34]
	var dt := 1.0 / float(SFX_SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var s := 0.0
		for k in range(notes.size()):
			var lt := t - float(starts[k])
			if lt >= 0.0:
				var f := float(notes[k])
				var env := exp(-lt * 6.2) * smoothstep(0.0, 0.008, lt)
				s += (sin(TAU * f * lt) * 0.72 + sin(TAU * f * 2.0 * lt) * 0.22) * env
		out[i] = clampf(s * 0.38, -0.92, 0.92)
	return _pack_pcm_16(out)


# ==============================================================================
# SAFE-AREA LANDSCAPE CANVASLAYER UI (16:9 & 19.5:9)
# ==============================================================================
func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "FishingMinigameHUD"
	_ui_layer.layer = 18
	add_child(_ui_layer)

	_build_ui_styles()

	_safe_root = Control.new()
	_safe_root.name = "FishingSafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_safe_root)

	# 1. Top-Left Compact Status Pill
	_top_left_pill = PanelContainer.new()
	_top_left_pill.name = "FishingStatusPill"
	_top_left_pill.anchor_left = 0.0
	_top_left_pill.anchor_top = 0.0
	_top_left_pill.anchor_right = 0.0
	_top_left_pill.anchor_bottom = 0.0
	_top_left_pill.offset_left = 0.0
	_top_left_pill.offset_top = 0.0
	_top_left_pill.offset_right = 360.0
	_top_left_pill.offset_bottom = 44.0
	_top_left_pill.add_theme_stylebox_override("panel", _style_pill)
	_top_left_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_left_pill)

	_lbl_spot_status = Label.new()
	_lbl_spot_status.name = "LblFishingSpot"
	_lbl_spot_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_spot_status.clip_text = true
	_lbl_spot_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_spot_status.add_theme_font_size_override("font_size", 14)
	_lbl_spot_status.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	_top_left_pill.add_child(_lbl_spot_status)

	# 2. Top-Right Exit Button [Thu Cần (Esc)]
	_btn_exit = _make_button("Thu Cần (Esc)", Vector2(148, 44), _style_btn_exit, Color(1.0, 0.94, 0.92))
	_btn_exit.name = "BtnFishingExit"
	_btn_exit.anchor_left = 1.0
	_btn_exit.anchor_top = 0.0
	_btn_exit.anchor_right = 1.0
	_btn_exit.anchor_bottom = 0.0
	_btn_exit.offset_left = -152.0
	_btn_exit.offset_top = 0.0
	_btn_exit.offset_right = 0.0
	_btn_exit.offset_bottom = 44.0
	_btn_exit.pressed.connect(_on_exit_pressed)
	_safe_root.add_child(_btn_exit)

	# 3. Upper-Center Bite Alert Banner (! CÁ CẮN CÂU !)
	_bite_banner = PanelContainer.new()
	_bite_banner.name = "BiteAlertBanner"
	_bite_banner.anchor_left = 0.5
	_bite_banner.anchor_top = 0.0
	_bite_banner.anchor_right = 0.5
	_bite_banner.anchor_bottom = 0.0
	_bite_banner.offset_left = -165.0
	_bite_banner.offset_top = 52.0
	_bite_banner.offset_right = 165.0
	_bite_banner.offset_bottom = 114.0
	_bite_banner.add_theme_stylebox_override("panel", _style_bite_banner)
	_bite_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bite_banner.visible = false
	_safe_root.add_child(_bite_banner)

	var bite_vbox := VBoxContainer.new()
	bite_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bite_vbox.add_theme_constant_override("separation", 4)
	_bite_banner.add_child(bite_vbox)

	_lbl_bite_title = Label.new()
	_lbl_bite_title.text = "! CÁ CẮN CÂU !"
	_lbl_bite_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_bite_title.add_theme_font_size_override("font_size", 20)
	_lbl_bite_title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.36))
	bite_vbox.add_child(_lbl_bite_title)

	_bite_timer_bar = ProgressBar.new()
	_bite_timer_bar.min_value = 0.0
	_bite_timer_bar.max_value = 100.0
	_bite_timer_bar.value = 100.0
	_bite_timer_bar.show_percentage = false
	_bite_timer_bar.custom_minimum_size = Vector2(0.0, 8.0)
	bite_vbox.add_child(_bite_timer_bar)

	# 4. Upper-Center Toast Panel (miss / snap / escape feedback)
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "FishingToastPanel"
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -240.0
	_toast_panel.offset_top = 54.0
	_toast_panel.offset_right = 240.0
	_toast_panel.offset_bottom = 98.0
	_toast_panel.add_theme_stylebox_override("panel", _style_pill)
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_safe_root.add_child(_toast_panel)

	_lbl_toast = Label.new()
	_lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_toast.clip_text = true
	_lbl_toast.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_toast.add_theme_font_size_override("font_size", 14)
	_lbl_toast.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54))
	_toast_panel.add_child(_lbl_toast)

	# 5. Bottom-Center Hint Pill (READY / WAITING guidance)
	_hint_pill = PanelContainer.new()
	_hint_pill.name = "FishingHintPill"
	_hint_pill.anchor_left = 0.0
	_hint_pill.anchor_top = 1.0
	_hint_pill.anchor_right = 0.0
	_hint_pill.anchor_bottom = 1.0
	_hint_pill.offset_left = 6.0
	_hint_pill.offset_top = -50.0
	_hint_pill.offset_right = 440.0
	_hint_pill.offset_bottom = -8.0
	_hint_pill.add_theme_stylebox_override("panel", _style_pill)
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_hint_pill)

	_lbl_hint = Label.new()
	_lbl_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_hint.clip_text = true
	_lbl_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_hint.add_theme_font_size_override("font_size", 13)
	_lbl_hint.add_theme_color_override("font_color", Color(0.90, 0.97, 1.0))
	_hint_pill.add_child(_lbl_hint)

	# 6. Bottom-Right Large Safe-Area Thumb Action Button (QUĂNG CẦN / GIẬT CẦN / KÉO DÂY)
	_btn_action = _make_button("QUĂNG CẦN", Vector2(184, 72), _style_btn_primary, Color(0.96, 1.0, 1.0), "fish", 20)
	_btn_action.name = "BtnFishingAction"
	_btn_action.anchor_left = 1.0
	_btn_action.anchor_top = 1.0
	_btn_action.anchor_right = 1.0
	_btn_action.anchor_bottom = 1.0
	_btn_action.offset_left = -192.0
	_btn_action.offset_top = -82.0
	_btn_action.offset_right = -6.0
	_btn_action.offset_bottom = -8.0
	_btn_action.add_theme_font_size_override("font_size", 17)
	_btn_action.button_down.connect(_on_action_button_down)
	_btn_action.button_up.connect(_on_action_button_up)
	_safe_root.add_child(_btn_action)

	# 7. Bottom Reeling Tension Bar Panel
	_reel_panel = PanelContainer.new()
	_reel_panel.name = "FishingReelPanel"
	_reel_panel.anchor_left = 0.0
	_reel_panel.anchor_top = 1.0
	_reel_panel.anchor_right = 0.0
	_reel_panel.anchor_bottom = 1.0
	_reel_panel.offset_left = 120.0
	_reel_panel.offset_top = -120.0
	_reel_panel.offset_right = 600.0
	_reel_panel.offset_bottom = -8.0
	_reel_panel.add_theme_stylebox_override("panel", _style_card)
	_reel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel_panel.visible = false
	_safe_root.add_child(_reel_panel)

	var reel_vbox := VBoxContainer.new()
	reel_vbox.add_theme_constant_override("separation", 4)
	_reel_panel.add_child(reel_vbox)

	var reel_top := HBoxContainer.new()
	reel_top.add_theme_constant_override("separation", 8)
	reel_vbox.add_child(reel_top)

	_lbl_reel_header = Label.new()
	_lbl_reel_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_reel_header.clip_text = true
	_lbl_reel_header.add_theme_font_size_override("font_size", 13)
	_lbl_reel_header.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	_lbl_reel_header.text = "GIỮ KÉO DÂY trong vùng xanh!"
	reel_top.add_child(_lbl_reel_header)

	_lbl_reel_stats = Label.new()
	_lbl_reel_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_reel_stats.add_theme_font_size_override("font_size", 13)
	_lbl_reel_stats.add_theme_color_override("font_color", Color(0.42, 0.98, 0.72))
	_lbl_reel_stats.text = "Tiến độ: 0%"
	reel_top.add_child(_lbl_reel_stats)

	_tension_bar = TensionBarControl.new()
	_tension_bar.name = "TensionBarControl"
	_tension_bar.custom_minimum_size = Vector2(200.0, 52.0)
	_tension_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tension_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tension_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reel_vbox.add_child(_tension_bar)

	# 8. Trophy Catch Card (Centered inside Safe-Area)
	_trophy_card = PanelContainer.new()
	_trophy_card.name = "FishingTrophyCard"
	_trophy_card.anchor_left = 0.5
	_trophy_card.anchor_top = 0.5
	_trophy_card.anchor_right = 0.5
	_trophy_card.anchor_bottom = 0.5
	_trophy_card.offset_left = -225.0
	_trophy_card.offset_top = -142.0
	_trophy_card.offset_right = 225.0
	_trophy_card.offset_bottom = 142.0
	_trophy_card.add_theme_stylebox_override("panel", _style_card)
	_trophy_card.visible = false
	_safe_root.add_child(_trophy_card)

	var t_vbox := VBoxContainer.new()
	t_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	t_vbox.add_theme_constant_override("separation", 6)
	_trophy_card.add_child(t_vbox)

	var lbl_t_title := Label.new()
	lbl_t_title.text = "CHIẾN LỢI PHẨM TRƯỜNG SA"
	lbl_t_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t_title.add_theme_font_size_override("font_size", 14)
	lbl_t_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	t_vbox.add_child(lbl_t_title)

	_lbl_trophy_rarity = Label.new()
	_lbl_trophy_rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_trophy_rarity.add_theme_font_size_override("font_size", 13)
	t_vbox.add_child(_lbl_trophy_rarity)

	_lbl_trophy_species = Label.new()
	_lbl_trophy_species.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_trophy_species.add_theme_font_size_override("font_size", 24)
	_lbl_trophy_species.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	t_vbox.add_child(_lbl_trophy_species)

	_lbl_trophy_weight = Label.new()
	_lbl_trophy_weight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_trophy_weight.add_theme_font_size_override("font_size", 14)
	_lbl_trophy_weight.add_theme_color_override("font_color", Color(0.56, 0.96, 0.82))
	t_vbox.add_child(_lbl_trophy_weight)

	_lbl_trophy_note = Label.new()
	_lbl_trophy_note.text = "Có thể mang về Bếp Nhà Riêng Thủ Trưởng nấu liên hoan!"
	_lbl_trophy_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_trophy_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_trophy_note.custom_minimum_size = Vector2(360.0, 32.0)
	_lbl_trophy_note.add_theme_font_size_override("font_size", 13)
	_lbl_trophy_note.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0))
	t_vbox.add_child(_lbl_trophy_note)

	_lbl_trophy_session = Label.new()
	_lbl_trophy_session.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_trophy_session.add_theme_font_size_override("font_size", 12)
	_lbl_trophy_session.add_theme_color_override("font_color", Color(0.72, 0.86, 0.96))
	t_vbox.add_child(_lbl_trophy_session)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	t_vbox.add_child(btn_row)

	_btn_continue = _make_button("Câu Tiếp", Vector2(156, 46), _style_btn_gold, Color(0.10, 0.08, 0.02), "fish", 18)
	_btn_continue.name = "BtnFishingContinue"
	_btn_continue.add_theme_font_size_override("font_size", 15)
	_btn_continue.pressed.connect(_on_continue_pressed)
	btn_row.add_child(_btn_continue)

	_btn_trophy_exit = _make_button("Thu Cần", Vector2(128, 46), _style_btn_exit, Color(1.0, 0.94, 0.92))
	_btn_trophy_exit.name = "BtnFishingTrophyExit"
	_btn_trophy_exit.add_theme_font_size_override("font_size", 15)
	_btn_trophy_exit.pressed.connect(_on_exit_pressed)
	btn_row.add_child(_btn_trophy_exit)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _build_ui_styles() -> void:
	_style_pill = StyleBoxFlat.new()
	_style_pill.bg_color = Color(0.03, 0.11, 0.21, 0.84)
	_style_pill.border_color = Color(0.32, 0.82, 0.98, 0.72)
	_style_pill.set_border_width_all(2)
	_style_pill.set_corner_radius_all(12)
	_style_pill.content_margin_left = 14.0
	_style_pill.content_margin_right = 14.0
	_style_pill.content_margin_top = 6.0
	_style_pill.content_margin_bottom = 6.0

	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.03, 0.10, 0.19, 0.92)
	_style_card.border_color = Color(0.96, 0.80, 0.28, 0.88)
	_style_card.set_border_width_all(2)
	_style_card.set_corner_radius_all(14)
	_style_card.content_margin_left = 16.0
	_style_card.content_margin_right = 16.0
	_style_card.content_margin_top = 12.0
	_style_card.content_margin_bottom = 12.0

	_style_btn_primary = StyleBoxFlat.new()
	_style_btn_primary.bg_color = Color(0.08, 0.44, 0.68, 0.94)
	_style_btn_primary.border_color = Color(0.46, 0.92, 1.0, 0.92)
	_style_btn_primary.set_border_width_all(2)
	_style_btn_primary.set_corner_radius_all(14)

	_style_btn_gold = StyleBoxFlat.new()
	_style_btn_gold.bg_color = Color(0.98, 0.78, 0.20, 0.96)
	_style_btn_gold.border_color = Color(1.0, 0.96, 0.72, 0.98)
	_style_btn_gold.set_border_width_all(2)
	_style_btn_gold.set_corner_radius_all(14)

	_style_btn_reel = StyleBoxFlat.new()
	_style_btn_reel.bg_color = Color(0.10, 0.62, 0.42, 0.96)
	_style_btn_reel.border_color = Color(0.48, 1.0, 0.76, 0.96)
	_style_btn_reel.set_border_width_all(2)
	_style_btn_reel.set_corner_radius_all(14)

	_style_btn_exit = StyleBoxFlat.new()
	_style_btn_exit.bg_color = Color(0.54, 0.14, 0.16, 0.90)
	_style_btn_exit.border_color = Color(1.0, 0.56, 0.52, 0.85)
	_style_btn_exit.set_border_width_all(2)
	_style_btn_exit.set_corner_radius_all(12)

	_style_btn_pressed = StyleBoxFlat.new()
	_style_btn_pressed.bg_color = Color(0.18, 0.72, 0.88, 0.98)
	_style_btn_pressed.border_color = Color(1.0, 1.0, 1.0, 0.95)
	_style_btn_pressed.set_border_width_all(2)
	_style_btn_pressed.set_corner_radius_all(14)

	_style_bite_banner = StyleBoxFlat.new()
	_style_bite_banner.bg_color = Color(0.56, 0.28, 0.04, 0.94)
	_style_bite_banner.border_color = Color(1.0, 0.90, 0.26, 0.98)
	_style_bite_banner.set_border_width_all(3)
	_style_bite_banner.set_corner_radius_all(14)
	_style_bite_banner.content_margin_left = 14.0
	_style_bite_banner.content_margin_right = 14.0
	_style_bite_banner.content_margin_top = 6.0
	_style_bite_banner.content_margin_bottom = 8.0


func _make_button(label_text: String, min_sz: Vector2, style: StyleBox, font_col: Color, icon_id: String = "", icon_sz: int = 18) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = label_text
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty():
		var ui_ico := get_node_or_null("/root/UIIcons")
		if ui_ico != null and ui_ico.has_method("apply_button_icon"):
			ui_ico.call("apply_button_icon", b, icon_id, icon_sz, font_col)
	return b


func _apply_safe_area() -> void:
	if _safe_root == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	_last_vp_size = vp_size

	var win := get_window()
	var win_size := Vector2(win.size) if win != null else vp_size
	var inset_l := SAFE_PADDING
	var inset_t := SAFE_PADDING
	var inset_r := SAFE_PADDING
	var inset_b := SAFE_PADDING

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

	var safe_w := maxf(320.0, vp_size.x - inset_l - inset_r)
	var safe_h := maxf(240.0, vp_size.y - inset_t - inset_b)
	var compact := (safe_h < 480.0 or safe_w < 900.0)

	# Top-Left Status Pill clamped cleanly clear of Top-Right Exit Button
	var exit_w := 144.0 if compact else 156.0
	if _btn_exit != null:
		_btn_exit.offset_left = -exit_w
		_btn_exit.offset_bottom = 44.0
	if _top_left_pill != null:
		_top_left_pill.offset_right = clampf(safe_w - exit_w - 16.0, 210.0, 420.0)
		_top_left_pill.offset_bottom = 44.0

	# Bottom-Right Thumb Action Button (always >= 44pt height, responsive width)
	var act_w := 162.0 if compact else 196.0
	var act_h := 62.0 if compact else 76.0
	if _btn_action != null:
		_btn_action.offset_left = -(act_w + 6.0)
		_btn_action.offset_top = -(act_h + 8.0)
		_btn_action.offset_right = -6.0
		_btn_action.offset_bottom = -8.0
		_btn_action.add_theme_font_size_override("font_size", 15 if compact else 17)

	# Bottom Reeling Panel: centered nicely, strictly guaranteed left of _btn_action with >= 14px gap!
	var avail_left_w := maxf(220.0, safe_w - act_w - 26.0)
	if _reel_panel != null:
		var rp_w := minf(490.0, avail_left_w)
		var rp_h := 96.0 if compact else 116.0
		var rp_x := clampf((safe_w - rp_w) * 0.5, 6.0, maxf(6.0, safe_w - act_w - rp_w - 20.0))
		_reel_panel.offset_left = rp_x
		_reel_panel.offset_right = rp_x + rp_w
		_reel_panel.offset_top = -(rp_h + 8.0)
		_reel_panel.offset_bottom = -8.0

	# Bottom Hint Pill: also strictly left of _btn_action
	if _hint_pill != null:
		var hp_w := minf(470.0, avail_left_w)
		var hp_x := clampf((safe_w - hp_w) * 0.5, 6.0, maxf(6.0, safe_w - act_w - hp_w - 20.0))
		_hint_pill.offset_left = hp_x
		_hint_pill.offset_right = hp_x + hp_w
		_hint_pill.offset_top = -50.0
		_hint_pill.offset_bottom = -8.0

	# Upper-Center Bite Banner & Toast
	if _bite_banner != null:
		var bw := minf(340.0, safe_w * 0.48)
		_bite_banner.offset_left = -bw * 0.5
		_bite_banner.offset_right = bw * 0.5
		_bite_banner.offset_top = 50.0
		_bite_banner.offset_bottom = 110.0
	if _toast_panel != null:
		var tw := minf(500.0, safe_w * 0.72)
		_toast_panel.offset_left = -tw * 0.5
		_toast_panel.offset_right = tw * 0.5
		_toast_panel.offset_top = 52.0
		_toast_panel.offset_bottom = 98.0

	# Trophy Catch Card strictly inside Safe-Area
	if _trophy_card != null:
		var cw := minf(460.0, safe_w - 32.0)
		var ch := minf(280.0, safe_h - 24.0)
		if _lbl_trophy_note != null:
			_lbl_trophy_note.custom_minimum_size = Vector2(maxf(240.0, cw - 36.0), 32.0)
		_trophy_card.offset_left = -cw * 0.5
		_trophy_card.offset_right = cw * 0.5
		_trophy_card.offset_top = -ch * 0.5
		_trophy_card.offset_bottom = ch * 0.5
		_trophy_card.reset_size()


# ==============================================================================
# INPUT HANDLING (CONSUME SPACE / E / ESC CLEANLY WHEN ACTIVE)
# ==============================================================================
func _input(event: InputEvent) -> void:
	if not _is_active:
		return
	var gs_in := _gs()
	if gs_in != null and (bool(gs_in.get("title_screen_open")) or bool(gs_in.get("tablet_open")) or bool(gs_in.get("cinematic_playing"))):
		return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			if ke.pressed and not ke.echo:
				stop_minigame()
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode == KEY_SPACE:
			if ke.pressed and not ke.echo:
				match _state:
					State.READY:
						cast_line()
					State.BITE_WINDOW:
						hook_fish()
					State.REELING:
						_space_reeling = true
						_sync_reeling_state()
					State.CAUGHT:
						_on_continue_pressed()
			elif not ke.pressed:
				if _space_reeling:
					_space_reeling = false
					_sync_reeling_state()
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_Q, KEY_V, KEY_F, KEY_R]:
			get_viewport().set_input_as_handled()
			return

	# Optional open-screen LMB / multi-touch hold while REELING (respecting Exit button & avoiding emulated mouse!)
	if _state == State.REELING:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if not _is_point_on_control(_btn_exit, mb.position) and not _is_point_on_control(_btn_action, mb.position):
						_pointer_reeling = true
						_sync_reeling_state()
						get_viewport().set_input_as_handled()
				elif _pointer_reeling:
					_pointer_reeling = false
					_sync_reeling_state()
					get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if st.pressed:
				if _reel_touch_id == -1 and not _is_point_on_control(_btn_exit, st.position) and not _is_point_on_control(_btn_action, st.position):
					_reel_touch_id = st.index
					_pointer_reeling = true
					_sync_reeling_state()
			elif st.index == _reel_touch_id:
				_reel_touch_id = -1
				_pointer_reeling = false
				_sync_reeling_state()


func _is_point_on_control(ctrl: Control, pt: Vector2) -> bool:
	return ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pt)


func _reset_reeling_inputs() -> void:
	_is_reeling = false
	_space_reeling = false
	_button_reeling = false
	_pointer_reeling = false
	_reel_touch_id = -1


func _sync_reeling_state() -> void:
	_is_reeling = _space_reeling or _button_reeling or _pointer_reeling
	_refresh_action_button_visual()


func _on_action_button_down() -> void:
	if not _is_active:
		return
	match _state:
		State.READY:
			var am := _am()
			if am != null and am.has_method("play_ui_click"):
				am.call("play_ui_click")
			cast_line()
		State.BITE_WINDOW:
			hook_fish()
		State.REELING:
			_button_reeling = true
			_sync_reeling_state()


func _on_action_button_up() -> void:
	if _button_reeling:
		_button_reeling = false
		_sync_reeling_state()


func _on_continue_pressed() -> void:
	if not _is_active or _state != State.CAUGHT:
		return
	var am := _am()
	if am != null and am.has_method("play_ui_click"):
		am.call("play_ui_click")
	_enter_state(State.READY)


func _on_exit_pressed() -> void:
	var am := _am()
	if am != null and am.has_method("play_ui_click"):
		am.call("play_ui_click")
	stop_minigame()


# ==============================================================================
# STATE MACHINE & GAMEPLAY LOOP
# ==============================================================================
func _enter_state(new_state: int) -> void:
	_state = new_state
	_state_timer = 0.0

	match new_state:
		State.READY:
			_reset_reeling_inputs()
			_line_tension = 0.0
			_catch_progress = 0.0
			_nibble_dip = 0.0
			if _fish_root != null:
				_fish_root.visible = false
		State.CASTING:
			_reset_reeling_inputs()
			_line_tension = 0.06
			if _fish_root != null:
				_fish_root.visible = false
		State.WAITING:
			_reset_reeling_inputs()
			_line_tension = 0.04
			_roll_next_species()
			_wait_duration = _rng.randf_range(3.0, 7.5)
			_schedule_nibbles(_wait_duration)
			_nibble_dip = 0.0
			_idle_ripple_timer = 1.1
			if _fish_root != null:
				_fish_root.visible = false
		State.BITE_WINDOW:
			_bite_remaining = BITE_WINDOW_DURATION
			_line_tension = 0.34
		State.REELING:
			if _fish_root != null:
				_fish_root.visible = true
		State.CAUGHT:
			_reset_reeling_inputs()
			_caught_lift_t = 0.0
			_line_tension = 0.18
			if _fish_root != null:
				_fish_root.visible = true

	_refresh_ui_for_state()


func _refresh_ui_for_state() -> void:
	if _lbl_spot_status != null:
		var spot_label := "Âu Tàu Trường Sa" if _spot_id == "fishing_lock_pier" else "Cầu Cảng Quân Sự"
		_lbl_spot_status.text = "%s  ·  %d con" % [spot_label, _session_caught_count]

	if _bite_banner != null:
		_bite_banner.visible = (_state == State.BITE_WINDOW)
	if _reel_panel != null:
		_reel_panel.visible = (_state == State.REELING)
	if _trophy_card != null:
		_trophy_card.visible = (_state == State.CAUGHT)
	if _hint_pill != null:
		_hint_pill.visible = (_state == State.READY or _state == State.CASTING or _state == State.WAITING)
	if _btn_action != null:
		_btn_action.visible = (_state == State.READY or _state == State.CASTING or _state == State.WAITING or _state == State.BITE_WINDOW or _state == State.REELING)

	match _state:
		State.READY:
			if _lbl_hint != null:
				_lbl_hint.text = "Nhấn [Space] hoặc chạm QUĂNG CẦN để thả mồi ra biển Trường Sa"
		State.CASTING:
			if _lbl_hint != null:
				_lbl_hint.text = "Đang quăng cần ra khơi..."
		State.WAITING:
			if _lbl_hint != null:
				_lbl_hint.text = "Quan sát phao câu trên sóng biển — sẵn sàng GIẬT CẦN khi cá cắn!"
		State.BITE_WINDOW:
			if _bite_timer_bar != null:
				_bite_timer_bar.value = 100.0
		State.REELING:
			if _lbl_reel_header != null:
				_lbl_reel_header.text = "GIỮ KÉO DÂY trong vùng Xanh! Nhả ra nếu dây căng Đỏ!"

	_refresh_action_button_visual()


func _refresh_action_button_visual() -> void:
	if _btn_action == null:
		return
	var ui_ico := get_node_or_null("/root/UIIcons")
	match _state:
		State.READY:
			_btn_action.disabled = false
			_btn_action.text = "QUĂNG CẦN"
			_btn_action.add_theme_stylebox_override("normal", _style_btn_primary)
			_btn_action.add_theme_stylebox_override("hover", _style_btn_primary)
			_btn_action.add_theme_color_override("font_color", Color(0.96, 1.0, 1.0))
			if ui_ico != null and ui_ico.has_method("apply_button_icon"):
				ui_ico.call("apply_button_icon", _btn_action, "fish", 20, Color(0.96, 1.0, 1.0))
		State.CASTING:
			_btn_action.disabled = true
			_btn_action.text = "Đang Quăng..."
			_btn_action.add_theme_stylebox_override("normal", _style_pill)
			_btn_action.add_theme_color_override("font_color", Color(0.75, 0.86, 0.94))
			if ui_ico != null and ui_ico.has_method("apply_button_icon"):
				ui_ico.call("apply_button_icon", _btn_action, "water_cannon", 18, Color(0.75, 0.86, 0.94))
		State.WAITING:
			_btn_action.disabled = true
			_btn_action.text = "Đợi Cá Cắn..."
			_btn_action.add_theme_stylebox_override("normal", _style_pill)
			_btn_action.add_theme_color_override("font_color", Color(0.78, 0.90, 0.96))
			if ui_ico != null and ui_ico.has_method("apply_button_icon"):
				ui_ico.call("apply_button_icon", _btn_action, "clock", 18, Color(0.78, 0.90, 0.96))
		State.BITE_WINDOW:
			_btn_action.disabled = false
			_btn_action.text = "GIẬT CẦN!"
			_btn_action.add_theme_stylebox_override("normal", _style_btn_gold)
			_btn_action.add_theme_stylebox_override("hover", _style_btn_gold)
			_btn_action.add_theme_color_override("font_color", Color(0.12, 0.06, 0.02))
			if ui_ico != null and ui_ico.has_method("apply_button_icon"):
				ui_ico.call("apply_button_icon", _btn_action, "bolt", 20, Color(0.12, 0.06, 0.02))
		State.REELING:
			_btn_action.disabled = false
			_btn_action.text = "ĐANG KÉO!" if _is_reeling else "KÉO DÂY"
			var st := _style_btn_pressed if _is_reeling else _style_btn_reel
			_btn_action.add_theme_stylebox_override("normal", st)
			_btn_action.add_theme_stylebox_override("hover", st)
			_btn_action.add_theme_color_override("font_color", Color.WHITE)
			if ui_ico != null and ui_ico.has_method("apply_button_icon"):
				ui_ico.call("apply_button_icon", _btn_action, "fish", 20, Color.WHITE)


func _show_toast(msg: String, duration: float = 3.2) -> void:
	if _lbl_toast == null or _toast_panel == null:
		return
	_lbl_toast.text = msg
	_toast_panel.visible = true
	_toast_time_left = duration


func _process(delta: float) -> void:
	if not _is_active:
		return

	var dt := minf(delta, 0.05)
	_session_elapsed += dt
	_anim_phase += dt
	_state_timer += dt
	_hook_yank_pulse = maxf(0.0, _hook_yank_pulse - dt * 3.4)

	# Keep Safe-Area responsive if viewport resizes dynamically
	var vp := get_viewport()
	if vp != null and vp.get_visible_rect().size != _last_vp_size:
		_apply_safe_area()

	# Fade toast banner cleanly
	if _toast_time_left > 0.0:
		_toast_time_left -= dt
		if _toast_time_left <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	# Keep player anchored cleanly at spot_pos facing sea_yaw
	if _player != null and is_instance_valid(_player):
		_player.global_position = _spot_pos
		_player.rotation = Vector3(0.0, _sea_yaw, 0.0)
		_pose_commander_for_fishing(clampf(dt * 12.0, 0.0, 1.0))

	# Tick state machine
	match _state:
		State.READY:
			_tick_ready(dt)
		State.CASTING:
			_tick_casting(dt)
		State.WAITING:
			_tick_waiting(dt)
		State.BITE_WINDOW:
			_tick_bite_window(dt)
		State.REELING:
			_tick_reeling(dt)
		State.CAUGHT:
			_tick_caught(dt)

	# Update 3D rod parabolic curve, line ribbon, ripples, splash droplets & shoulder camera
	_update_rod_and_line(dt)
	_update_ripples_and_splash(dt)
	_update_camera(dt)


func _tick_ready(_dt: float) -> void:
	# Bobber dangles gently 0.65m below live rod tip
	var sway_x := sin(_anim_phase * 2.1) * 0.035
	var sway_z := cos(_anim_phase * 1.7) * 0.025
	_bobber_world_pos = _rod_tip_world_pos + Vector3(sway_x, -0.66, sway_z)
	if _bobber_root != null:
		_bobber_root.global_position = _bobber_world_pos
		_bobber_root.rotation = Vector3(sway_z * 2.2, _sea_yaw, -sway_x * 2.2)


func _tick_casting(dt: float) -> void:
	_cast_t += dt / CAST_DURATION
	var u := clampf(_cast_t, 0.0, 1.0)
	var live_land_y := _sample_ocean_y(_bobber_land_pos.x, _bobber_land_pos.z)
	_bobber_land_pos.y = live_land_y

	# Smooth 3D parabolic launch arc (start -> apex +3.35m -> sea surface!)
	var p := _bobber_start_pos.lerp(_bobber_land_pos, u)
	p.y += sin(u * PI) * 3.35
	_bobber_world_pos = p
	if _bobber_root != null:
		_bobber_root.global_position = _bobber_world_pos
		_bobber_root.rotation = Vector3((0.5 - u) * 0.7, _sea_yaw, 0.0)

	if _cast_t >= 1.0:
		_bobber_world_pos = _bobber_land_pos
		_spawn_ripple(_bobber_world_pos, 1.45)
		_spawn_ripple(_bobber_world_pos, 0.95)
		_trigger_splash(_bobber_world_pos, 1.0)
		_play_sfx(_wav_splash_plop, -6.5, false, _rng.randf_range(0.95, 1.06))
		_enter_state(State.WAITING)


func _tick_waiting(dt: float) -> void:
	# Check scheduled gentle nibbles before the main bite
	while _nibble_fired_count < _nibble_times.size() and _state_timer >= _nibble_times[_nibble_fired_count]:
		_nibble_fired_count += 1
		_nibble_dip = -0.11
		_spawn_ripple(_bobber_world_pos, 0.85)
		_play_sfx(_wav_nibble, -11.5, false, _rng.randf_range(0.92, 1.10))

	_nibble_dip = move_toward(_nibble_dip, 0.0, dt * 0.42)

	# Periodic subtle floating ripples
	_idle_ripple_timer -= dt
	if _idle_ripple_timer <= 0.0:
		_idle_ripple_timer = 1.85
		_spawn_ripple(_bobber_world_pos, 0.72)

	# Lock bobber 100% to real Gerstner waves via OceanPhysics.sample_wave_height / sample_wave_normal!
	var bx := _bobber_land_pos.x + sin(_anim_phase * 0.7) * 0.06
	var bz := _bobber_land_pos.z + cos(_anim_phase * 0.55) * 0.05
	var wave_y := _sample_ocean_y(bx, bz)
	var bob_buoy := sin(_anim_phase * 3.1) * 0.028 + _nibble_dip
	_bobber_world_pos = Vector3(bx, wave_y + bob_buoy, bz)
	_orient_bobber_on_wave(_bobber_world_pos, bx, bz, 0.0)

	if _state_timer >= _wait_duration:
		_trigger_main_bite()


func _trigger_main_bite() -> void:
	var wave_y := _sample_ocean_y(_bobber_land_pos.x, _bobber_land_pos.z)
	_bobber_world_pos = Vector3(_bobber_land_pos.x, wave_y - 0.35, _bobber_land_pos.z)
	_orient_bobber_on_wave(_bobber_world_pos, _bobber_world_pos.x, _bobber_world_pos.z, 0.35)
	_spawn_ripple(_bobber_world_pos, 1.75)
	_spawn_ripple(_bobber_world_pos, 1.10)
	_trigger_splash(_bobber_world_pos, 1.25)
	_play_sfx(_wav_bite_yank, -5.5, false, _rng.randf_range(0.96, 1.05))
	if not _is_headless:
		Input.vibrate_handheld(80)
	_enter_state(State.BITE_WINDOW)


func _tick_bite_window(dt: float) -> void:
	_bite_remaining -= dt
	var bx := _bobber_land_pos.x + sin(_anim_phase * 22.0) * 0.09
	var bz := _bobber_land_pos.z + cos(_anim_phase * 19.0) * 0.09
	var wave_y := _sample_ocean_y(bx, bz)
	# Bobber plunged sharply underwater (-0.35m) with urgent tugs
	_bobber_world_pos = Vector3(bx, wave_y - 0.35 + sin(_anim_phase * 26.0) * 0.04, bz)
	_orient_bobber_on_wave(_bobber_world_pos, bx, bz, 0.45)

	if _bite_timer_bar != null:
		_bite_timer_bar.value = clampf((_bite_remaining / BITE_WINDOW_DURATION) * 100.0, 0.0, 100.0)
	if _lbl_bite_title != null:
		var pulse := 0.78 + 0.22 * sin(_anim_phase * 18.0)
		_lbl_bite_title.modulate = Color(1.0, pulse, 0.35 + pulse * 0.35, 1.0)
	if _bobber_antenna_mat != null:
		_bobber_antenna_mat.emission_energy_multiplier = 1.15 + 0.65 * sin(_anim_phase * 20.0)

	if _bite_remaining <= 0.0:
		if _bobber_antenna_mat != null:
			_bobber_antenna_mat.emission_energy_multiplier = 0.55
		_session_escaped_count += 1
		_show_toast("Cá vừa nhả mồi, quăng lại nhé Thủ Trưởng!", 3.2)
		_play_sfx(_wav_nibble, -12.0, false, 0.80)
		_enter_state(State.READY)


func _tick_reeling(dt: float) -> void:
	if _bobber_antenna_mat != null:
		_bobber_antenna_mat.emission_energy_multiplier = 0.55

	var drift_spd := float(_current_species.get("drift_speed", 0.95))
	var drift_rng := float(_current_species.get("drift_range", 0.18))
	var thrash_amp := float(_current_species.get("thrash_amp", 0.12))
	var thrash_freq := float(_current_species.get("thrash_freq", 1.8))
	var prog_rate := float(_current_species.get("progress_rate", 0.24))

	_fish_fight_phase += dt * drift_spd

	# Moving Green Safe Zone drifting organically like a live fighting fish
	var drift_wave := sin(_fish_fight_phase * 1.15) * 0.68 + sin(_fish_fight_phase * 2.55 + 1.3) * 0.32
	_safe_zone_center = clampf(0.50 + drift_wave * drift_rng, 0.26, 0.74)

	# Periodic fish thrash surge
	var thrash_burst := maxf(0.0, sin(_anim_phase * thrash_freq) * 0.65 + cos(_anim_phase * thrash_freq * 1.73) * 0.35)
	var fish_pull := thrash_burst * thrash_amp

	# Line Tension Dynamics
	if _is_reeling:
		_line_tension = clampf(_line_tension + (0.48 + fish_pull * 0.90) * dt, 0.0, 1.0)
		_reel_click_timer -= dt
		if _reel_click_timer <= 0.0:
			_reel_click_timer = 0.145
			_play_sfx(_wav_reel_click, -12.5, true, _rng.randf_range(0.95, 1.12))
	else:
		var slack_rate := maxf(0.22, 0.45 - fish_pull * 0.55)
		_line_tension = clampf(_line_tension - slack_rate * dt, 0.0, 1.0)

	# Check whether needle is inside Green Safe Zone
	var in_safe_zone := absf(_line_tension - _safe_zone_center) <= _safe_zone_hw
	if in_safe_zone:
		var pull_bonus := 1.18 if _is_reeling else 0.88
		_catch_progress = clampf(_catch_progress + prog_rate * pull_bonus * dt, 0.0, 1.0)
	else:
		_catch_progress = clampf(_catch_progress - 0.045 * dt, 0.0, 1.0)

	# Over-tension Red Zone (> 0.88 for > 2.5s) -> Snap!
	if _line_tension > RED_ZONE_THRESHOLD:
		_red_zone_timer += dt
		if _red_zone_timer >= RED_ZONE_SNAP_TIME:
			_session_escaped_count += 1
			_play_sfx(_wav_line_snap, -5.0, false, 1.0)
			_show_toast("Đứt dây câu mất rồi! Lần sau nhả tay khi dây căng đỏ nhé Thủ Trưởng!", 3.6)
			_enter_state(State.READY)
			return
	else:
		_red_zone_timer = maxf(0.0, _red_zone_timer - dt * 1.45)

	# Slack at 0.0 for > 3.5s -> Escape!
	if _line_tension <= SLACK_THRESHOLD:
		_slack_timer += dt
		if _slack_timer >= SLACK_ESCAPE_TIME:
			_session_escaped_count += 1
			_play_sfx(_wav_nibble, -11.0, false, 0.72)
			_show_toast("Dây chùng quá lâu, cá đã tuột mất rồi Thủ Trưởng!", 3.4)
			_enter_state(State.READY)
			return
	else:
		_slack_timer = maxf(0.0, _slack_timer - dt * 1.65)

	# Update 3D darting bobber & submerged struggling fish silhouette locked to Gerstner waves!
	var min_pull_dist := 3.6 if _spot_id == "fishing_naval_pier" else 4.4
	var target_dist := lerpf(_cast_dist, min_pull_dist, _catch_progress)
	_fish_dist = lerpf(_fish_dist, target_dist, clampf(dt * 4.5, 0.0, 1.0))

	var dart_amp := lerpf(2.35, 0.75, _catch_progress)
	var target_lat := sin(_fish_fight_phase * 1.9) * dart_amp + cos(_fish_fight_phase * 3.2) * (dart_amp * 0.25)
	_fish_lateral = lerpf(_fish_lateral, target_lat, clampf(dt * 5.2, 0.0, 1.0))

	var world_xz := _spot_pos + _fwd_dir * _fish_dist + _right_dir * _fish_lateral
	var wave_y := _sample_ocean_y(world_xz.x, world_xz.z)
	var bob_skim := -0.08 + sin(_anim_phase * 15.0) * 0.06
	_bobber_world_pos = Vector3(world_xz.x, wave_y + bob_skim, world_xz.z)
	_orient_bobber_on_wave(_bobber_world_pos, world_xz.x, world_xz.z, 0.28 + thrash_burst * 0.35)

	# Position struggling 3D fish silhouette darting in the waves near the bobber
	if _fish_root != null:
		var prev_lat := sin((_fish_fight_phase - 0.06) * 1.9) * dart_amp
		var swim_sign := 1.0 if (_fish_lateral >= prev_lat) else -1.0
		_fish_root.global_position = Vector3(world_xz.x, wave_y - 0.22 + thrash_burst * 0.14, world_xz.z)
		_fish_root.rotation = Vector3(0.08 * sin(_anim_phase * 10.0), _sea_yaw + swim_sign * 1.25, 0.15 * swim_sign)
		if _fish_tail != null:
			_fish_tail.rotation.y = sin(_anim_phase * 22.0) * 0.55

	# Trailing white foam ripples as the fish darts across the waves
	_foam_ripple_timer -= dt
	if _foam_ripple_timer <= 0.0:
		_foam_ripple_timer = 0.28
		_spawn_ripple(_bobber_world_pos, 1.05 + thrash_burst * 0.55)
		if thrash_burst > 0.62 and _splash_age >= SPLASH_LIFE:
			_trigger_splash(_bobber_world_pos, 0.72)

	# Update TensionBarControl & labels
	if _tension_bar != null:
		_tension_bar.tension = _line_tension
		_tension_bar.safe_center = _safe_zone_center
		_tension_bar.safe_half_width = _safe_zone_hw
		_tension_bar.progress = _catch_progress
		_tension_bar.red_danger_ratio = clampf(_red_zone_timer / RED_ZONE_SNAP_TIME, 0.0, 1.0)
		_tension_bar.slack_danger_ratio = clampf(_slack_timer / SLACK_ESCAPE_TIME, 0.0, 1.0)
		_tension_bar.is_reeling_active = _is_reeling
		_tension_bar.pulse_t = _anim_phase
		_tension_bar.queue_redraw()

	if _lbl_reel_stats != null:
		_lbl_reel_stats.text = "Tiến độ: %d%%  ·  %.1fm" % [int(roundf(_catch_progress * 100.0)), _fish_dist]
	if _lbl_reel_header != null:
		if _line_tension > RED_ZONE_THRESHOLD:
			_lbl_reel_header.text = "[CẢNH BÁO] DÂY CĂNG ĐỎ! Nhả tay ngay kẻo đứt dây!"
			_lbl_reel_header.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
		elif _line_tension <= SLACK_THRESHOLD:
			_lbl_reel_header.text = "[CHÚ Ý] Dây chùng! Giữ KÉO DÂY ngay!"
			_lbl_reel_header.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
		elif in_safe_zone:
			_lbl_reel_header.text = "[TỐT] Tuyệt vời Thủ Trưởng! Cá đang vào gần!"
			_lbl_reel_header.add_theme_color_override("font_color", Color(0.46, 1.0, 0.72))
		else:
			_lbl_reel_header.text = "Giữ KÉO DÂY đưa kim vào vùng Xanh!"
			_lbl_reel_header.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))

	# Full Catch!
	if _catch_progress >= 1.0:
		_complete_catch()


func _complete_catch() -> void:
	var sp_name := str(_current_species.get("name", "Cá Hồng Trường Sa"))
	var weight_kg := snappedf(_current_weight_kg, 0.02)
	var rarity_stars := str(_current_species.get("rarity_stars", "Hạng I · Phổ biến"))
	var rarity_col: Color = _current_species.get("rarity_color", Color(0.32, 0.88, 0.72))
	var stam_bonus := float(_current_species.get("stamina_bonus", 8.0))
	var mor_bonus := float(_current_species.get("morale_bonus", 2.0))

	_session_caught_count += 1
	_session_total_weight += weight_kg
	var catch_rec := {
		"id": str(_current_species.get("id", "ca_hong")),
		"species": sp_name,
		"weight_kg": weight_kg,
		"rarity": str(_current_species.get("rarity", "Phổ biến")),
	}
	_session_catches.append(catch_rec)
	if _session_best_catch.is_empty() or weight_kg > float(_session_best_catch.get("weight_kg", 0.0)):
		_session_best_catch = catch_rec.duplicate(true)

	# Defensive integration hooks with IslandLifeEvents & GameState
	var handed_to_life_events := false
	var ile := _ile()
	if ile != null:
		if ile.has_method("add_caught_fish"):
			ile.call("add_caught_fish", sp_name, weight_kg, _spot_id)
			handed_to_life_events = true
		if ile.has_method("unlock_diary"):
			ile.call("unlock_diary", "d23")
	var gs_catch := _gs()
	if gs_catch != null:
		if not handed_to_life_events and gs_catch.has_method("add_inventory"):
			gs_catch.call("add_inventory", "seafood", 1)
		if gs_catch.has_method("add_stamina"):
			gs_catch.call("add_stamina", stam_bonus)
		if gs_catch.has_method("add_morale"):
			gs_catch.call("add_morale", mor_bonus)

	# Populate Trophy Card UI
	if _lbl_trophy_rarity != null:
		_lbl_trophy_rarity.text = rarity_stars
		_lbl_trophy_rarity.add_theme_color_override("font_color", rarity_col)
	if _lbl_trophy_species != null:
		_lbl_trophy_species.text = "%s" % sp_name
	if _lbl_trophy_weight != null:
		_lbl_trophy_weight.text = "%.2f kg   ·   +%.0f Thể lực   ·   +%.0f Tinh thần" % [weight_kg, stam_bonus, mor_bonus]
	if _lbl_trophy_session != null:
		_lbl_trophy_session.text = "Tổng buổi câu: %d con (%.2f kg)" % [_session_caught_count, _session_total_weight]

	_play_sfx(_wav_victory_chime, -5.0, false, 1.0)
	_trigger_splash(_bobber_world_pos, 1.15)
	if not _is_headless:
		Input.vibrate_handheld(120)

	_enter_state(State.CAUGHT)


func _tick_caught(dt: float) -> void:
	_caught_lift_t = minf(1.0, _caught_lift_t + dt * 2.2)
	var ease_u := 1.0 - pow(1.0 - _caught_lift_t, 3.0)
	# Lift caught fish & bobber proudly gleaming in the air beneath the rod tip!
	var target_bob := _rod_tip_world_pos + Vector3(0.0, -0.58, 0.0)
	_bobber_world_pos = _bobber_world_pos.lerp(target_bob, clampf(dt * 6.0 + ease_u * 0.25, 0.0, 1.0))
	if _bobber_root != null:
		_bobber_root.global_position = _bobber_world_pos
		_bobber_root.rotation = Vector3(0.0, _sea_yaw, sin(_anim_phase * 5.0) * 0.08)
	if _fish_root != null:
		_fish_root.global_position = _bobber_world_pos + Vector3(0.0, -0.42, 0.0)
		_fish_root.rotation = Vector3(PI * 0.42, _sea_yaw + sin(_anim_phase * 3.5) * 0.22, sin(_anim_phase * 7.5) * 0.14)
		if _fish_tail != null:
			_fish_tail.rotation.y = sin(_anim_phase * 14.0) * 0.42


# ==============================================================================
# SPECIES ROLLING, WAVE SAMPLING & CAST SAFETY
# ==============================================================================
func _roll_next_species() -> void:
	var total_w := 0.0
	for sp in SPECIES_CATALOG:
		total_w += float(sp["prob_weight"])
	var pick := _rng.randf_range(0.0, total_w)
	var accum := 0.0
	var chosen: Dictionary = SPECIES_CATALOG[0]
	for sp in SPECIES_CATALOG:
		accum += float(sp["prob_weight"])
		if pick <= accum:
			chosen = sp
			break
	_current_species = chosen
	_current_weight_kg = _rng.randf_range(float(chosen["min_weight"]), float(chosen["max_weight"]))


func _apply_fish_species_visuals(sp: Dictionary) -> void:
	if _fish_root == null:
		return
	var sc: Vector3 = sp.get("body_scale", Vector3(0.16, 0.22, 0.56))
	_fish_root.scale = sc
	if _fish_body_mat != null:
		_fish_body_mat.albedo_color = sp.get("body_color", Color(0.92, 0.34, 0.28))
	if _fish_fin_mat != null:
		_fish_fin_mat.albedo_color = sp.get("fin_color", Color(0.98, 0.68, 0.42))


func _schedule_nibbles(wait_sec: float) -> void:
	var count := _rng.randi_range(1, 2)
	_nibble_times.resize(count)
	_nibble_fired_count = 0
	if count == 1:
		_nibble_times[0] = clampf(wait_sec - _rng.randf_range(1.0, 1.8), 0.7, maxf(0.8, wait_sec - 0.55))
	else:
		var t1 := clampf(wait_sec * 0.46, 0.7, maxf(0.9, wait_sec - 1.5))
		var t2 := clampf(wait_sec - _rng.randf_range(0.85, 1.35), t1 + 0.55, maxf(t1 + 0.6, wait_sec - 0.45))
		_nibble_times[0] = t1
		_nibble_times[1] = t2


func _compute_safe_cast_distance() -> float:
	var dist := _rng.randf_range(11.0, 15.0)
	# If SSN-189 submarine is surfaced/moored directly along cast path (e.g. naval pier berth),
	# stop the bobber cleanly on open turquoise water 1.6m before the hull so it never clips inside!
	var gs_cast := _gs()
	if gs_cast != null and float(gs_cast.get("sub_surf")) > 0.25:
		var sub_p: Vector2 = gs_cast.get("sub_pos") as Vector2
		var raw_dir: Vector2 = gs_cast.get("sub_dir") as Vector2
		var sub_f: Vector2 = raw_dir.normalized() if raw_dir.length_squared() > 0.01 else Vector2(-1.0, 0.0)
		var sub_r := Vector2(-sub_f.y, sub_f.x)
		var cand := _spot_pos + _fwd_dir * dist
		var rel := Vector2(cand.x - sub_p.x, cand.z - sub_p.y)
		var along := rel.dot(sub_f)
		var across := rel.dot(sub_r)
		if absf(along) <= 42.5 and absf(across) <= 7.0:
			# Step back along forward ray until safely in the clear turquoise channel in front of SSN-189
			var safe_d := dist
			var min_safe := 4.6 if _spot_id == "fishing_naval_pier" else 7.4
			while safe_d > min_safe:
				safe_d -= 0.35
				var test_p := _spot_pos + _fwd_dir * safe_d
				var trel := Vector2(test_p.x - sub_p.x, test_p.z - sub_p.y)
				if absf(trel.dot(sub_f)) > 42.5 or absf(trel.dot(sub_r)) > 7.8:
					break
			dist = clampf(safe_d, min_safe, 5.8 if _spot_id == "fishing_naval_pier" else 11.4)
	return dist


func _sample_ocean_y(wx: float, wz: float) -> float:
	var op := _op()
	if op != null and op.has_method("sample_wave_height"):
		return float(op.call("sample_wave_height", wx, wz))
	return 0.0


func _sample_ocean_normal(wx: float, wz: float) -> Vector3:
	var op := _op()
	if op != null and op.has_method("sample_wave_normal"):
		return op.call("sample_wave_normal", wx, wz) as Vector3
	return Vector3.UP


func _orient_bobber_on_wave(pos: Vector3, wx: float, wz: float, extra_tilt: float) -> void:
	if _bobber_root == null:
		return
	_bobber_root.global_position = pos
	# Project world wave normal into bobber's local frame (_fwd_dir = -Z, _right_dir = +X) so tilt is exact at any _sea_yaw (including PI)!
	var n := _sample_ocean_normal(wx, wz)
	var pitch := clampf(-n.dot(_fwd_dir) * 0.55 - extra_tilt, -0.75, 0.75)
	var roll := clampf(-n.dot(_right_dir) * 0.55, -0.55, 0.55)
	_bobber_root.rotation = Vector3(pitch, _sea_yaw, roll)


# ==============================================================================
# 3D ROD PARABOLIC CURVE, FISHING LINE RIBBON, RIPPLES, SPLASH & CAMERA
# ==============================================================================
func _update_rod_and_line(dt: float) -> void:
	if _rod_root == null:
		return

	# Anchor rod grip smoothly near Thủ Trưởng's right hand (or fallback offset for mock player)
	var grip_pos := _compute_rod_grip_world_pos()
	var target_bend := 0.04
	var base_pitch_deg := 34.0
	var lateral_bend := 0.0

	match _state:
		State.READY:
			base_pitch_deg = 32.0 + sin(_anim_phase * 1.6) * 1.4
			target_bend = 0.05
		State.CASTING:
			var u := clampf(_cast_t, 0.0, 1.0)
			if u < 0.28:
				var w := u / 0.28
				base_pitch_deg = lerpf(32.0, 74.0, sin(w * PI * 0.5))
				target_bend = -0.18 * w
			else:
				var f := (u - 0.28) / 0.72
				base_pitch_deg = lerpf(74.0, 26.0, 1.0 - pow(1.0 - f, 3.0))
				target_bend = 0.22 * sin(f * PI)
		State.WAITING:
			base_pitch_deg = 31.0 + sin(_anim_phase * 1.3) * 1.0
			target_bend = 0.08 + absf(_nibble_dip) * 1.6
		State.BITE_WINDOW:
			base_pitch_deg = 25.0 + sin(_anim_phase * 22.0) * 2.5
			target_bend = 0.36 + sin(_anim_phase * 26.0) * 0.10
		State.REELING:
			var yank := _hook_yank_pulse * 16.0
			base_pitch_deg = lerpf(34.0, 42.0, _line_tension) + yank
			var shake := (sin(_anim_phase * 34.0) * 0.065) if _line_tension > RED_ZONE_THRESHOLD else (sin(_anim_phase * 16.0) * 0.025)
			target_bend = clampf(_line_tension * 0.96 + shake, 0.08, 1.0)
			lateral_bend = clampf(_fish_lateral * 0.14, -0.42, 0.42)
		State.CAUGHT:
			base_pitch_deg = 44.0 + sin(_anim_phase * 2.4) * 1.5
			target_bend = 0.28

	var bend_rate := 16.0 if dt > 0.0 else 1.0
	_bend_smooth = lerpf(_bend_smooth, target_bend, clampf(dt * bend_rate, 0.0, 1.0)) if dt > 0.0 else target_bend

	# Orient cork grip & spinning reel at hand
	var base_pitch := deg_to_rad(base_pitch_deg)
	var rod_yaw := _sea_yaw - lateral_bend * 0.32
	var grip_basis := Basis(Vector3.UP, rod_yaw) * Basis(Vector3.RIGHT, base_pitch)
	_rod_root.global_transform = Transform3D(grip_basis, grip_pos)

	# Spin reel crank handle smoothly when actively reeling!
	if _reel_crank != null and _state == State.REELING and _is_reeling:
		_reel_crank.rotation.x += dt * 13.5

	# Evaluate true parabolic cantilever beam curve across 10 segments (P[0] -> P[10])
	var seg_len := ROD_TOTAL_LENGTH / float(ROD_SEGMENTS)
	var start_pt := grip_pos + (-grip_basis.z) * 0.15
	_rod_points[0] = start_pt

	var cur_pos := start_pt
	var rod_fwd_flat := Vector3(-sin(rod_yaw), 0.0, -cos(rod_yaw)).normalized()
	var rod_right_flat := Vector3(cos(rod_yaw), 0.0, -sin(rod_yaw)).normalized()
	var max_bend_rad := _bend_smooth * deg_to_rad(106.0)

	for i in range(ROD_SEGMENTS):
		var u := (float(i) + 0.5) / float(ROD_SEGMENTS)
		var u_curve := pow(u, 1.85) # True cantilever stiffness curve: stiff butt, whip-flexible tip!
		var local_pitch := base_pitch - max_bend_rad * u_curve
		var lat_ang := lateral_bend * u_curve * 0.65
		var seg_dir := (
			rod_fwd_flat * (cos(local_pitch) * cos(lat_ang))
			+ rod_right_flat * (cos(local_pitch) * sin(lat_ang))
			+ Vector3.UP * sin(local_pitch)
		).normalized()

		var next_pos := cur_pos + seg_dir * seg_len
		_rod_points[i + 1] = next_pos

		if i < _rod_seg_nodes.size():
			var seg_mi := _rod_seg_nodes[i]
			var mid := (cur_pos + next_pos) * 0.5
			var seg_basis := _basis_y_aligned(seg_dir, rod_right_flat)
			seg_mi.global_transform = Transform3D(seg_basis, mid)
		cur_pos = next_pos

	_rod_tip_world_pos = _rod_points[ROD_SEGMENTS]
	if _state == State.READY:
		_tick_ready(0.0)

	# Rebuild translucent camera-facing 3D fishing line ribbon (rod tip -> bobber)
	_rebuild_fishing_line_ribbon()


func _basis_y_aligned(y_dir: Vector3, ref_right: Vector3) -> Basis:
	var up := y_dir.normalized()
	var x := ref_right
	if absf(up.dot(x)) > 0.96:
		x = Vector3.FORWARD
	var z := x.cross(up).normalized()
	x = up.cross(z).normalized()
	return Basis(x, up, z)


func _rebuild_fishing_line_ribbon() -> void:
	if _line_mesh == null or _fishing_cam == null:
		return
	_line_mesh.clear_surfaces()
	var a := _rod_tip_world_pos
	var b := _bobber_world_pos + Vector3(0.0, 0.36, 0.0)
	if a.distance_squared_to(b) < 0.002:
		return

	var cam_pos := _fishing_cam.global_position
	var sag := 0.0
	match _state:
		State.CASTING:
			sag = 0.45 * sin(clampf(_cast_t, 0.0, 1.0) * PI)
		State.WAITING:
			sag = 0.55
		State.BITE_WINDOW:
			sag = 0.12
		State.REELING:
			sag = lerpf(0.32, 0.01, clampf(_line_tension, 0.0, 1.0))
		_:
			sag = 0.02

	var half_w := 0.011
	_line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO

	for i in range(LINE_RIBBON_SEGMENTS + 1):
		var u := float(i) / float(LINE_RIBBON_SEGMENTS)
		var pt := a.lerp(b, u)
		pt.y -= 4.0 * u * (1.0 - u) * sag

		var tang := (b - a).normalized()
		var to_cam := (cam_pos - pt)
		var side := tang.cross(to_cam)
		if side.length_squared() < 1e-6:
			side = _right_dir
		else:
			side = side.normalized()
		var cur_l := pt - side * half_w
		var cur_r := pt + side * half_w

		if i > 0:
			_line_mesh.surface_add_vertex(prev_l)
			_line_mesh.surface_add_vertex(prev_r)
			_line_mesh.surface_add_vertex(cur_r)
			_line_mesh.surface_add_vertex(prev_l)
			_line_mesh.surface_add_vertex(cur_r)
			_line_mesh.surface_add_vertex(cur_l)

		prev_l = cur_l
		prev_r = cur_r

	_line_mesh.surface_end()


func _spawn_ripple(world_pos: Vector3, max_scale: float = 1.6) -> void:
	if _ripple_pool.is_empty():
		return
	var entry: Dictionary = _ripple_pool[_ripple_next_idx % _ripple_pool.size()]
	_ripple_next_idx += 1
	entry["age"] = 0.0
	entry["duration"] = 1.15
	entry["max_scale"] = max_scale
	entry["xz"] = Vector2(world_pos.x, world_pos.z)
	var n := entry["node"] as MeshInstance3D
	if n != null:
		n.visible = true
		n.global_position = Vector3(world_pos.x, _sample_ocean_y(world_pos.x, world_pos.z) + 0.04, world_pos.z)
		n.scale = Vector3(0.22, 0.05, 0.22)


func _trigger_splash(world_pos: Vector3, intensity: float = 1.0) -> void:
	if _splash_root == null:
		return
	_splash_age = 0.0
	_splash_root.visible = true
	var wy := _sample_ocean_y(world_pos.x, world_pos.z)
	_splash_root.global_position = Vector3(world_pos.x, wy + 0.04, world_pos.z)
	for i in range(SPLASH_DROP_COUNT):
		var ang := (float(i) / float(SPLASH_DROP_COUNT)) * TAU + _rng.randf_range(-0.22, 0.22)
		var spd := _rng.randf_range(0.9, 1.65) * intensity
		var vy := _rng.randf_range(2.3, 3.6) * intensity
		_splash_vels[i] = Vector3(cos(ang) * spd, vy, sin(ang) * spd)
		if i < _splash_drops.size():
			_splash_drops[i].position = Vector3.ZERO
			_splash_drops[i].scale = Vector3.ONE * (0.85 * intensity)


func _update_ripples_and_splash(dt: float) -> void:
	for entry in _ripple_pool:
		var age: float = float(entry["age"])
		var dur: float = float(entry["duration"])
		var n := entry["node"] as MeshInstance3D
		if age >= dur:
			if n != null and n.visible:
				n.visible = false
			continue
		age += dt
		entry["age"] = age
		var u := clampf(age / dur, 0.0, 1.0)
		var xz: Vector2 = entry["xz"]
		var wy := _sample_ocean_y(xz.x, xz.y)
		var rad := lerpf(0.22, float(entry["max_scale"]), 1.0 - pow(1.0 - u, 2.0))
		if n != null:
			n.visible = (u < 1.0)
			n.global_position = Vector3(xz.x, wy + 0.045, xz.y)
			n.scale = Vector3(rad, 0.05, rad)
		var mat := entry["mat"] as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = (1.0 - u) * (1.0 - u) * 0.78

	if _splash_root != null and _splash_root.visible:
		_splash_age += dt
		if _splash_age >= SPLASH_LIFE:
			_splash_root.visible = false
		else:
			var t := _splash_age
			var sc := clampf(1.0 - (t / SPLASH_LIFE), 0.1, 1.0)
			for i in range(mini(SPLASH_DROP_COUNT, _splash_drops.size())):
				var v := _splash_vels[i]
				_splash_drops[i].position = Vector3(v.x * t, v.y * t - 4.9 * t * t, v.z * t)
				_splash_drops[i].scale = Vector3.ONE * sc


func _compute_target_camera_transform() -> Transform3D:
	# Cinematic over-the-shoulder view: Thủ Trưởng + bending rod framed cleanly in left foreground,
	# sparkling open sea + bobber clear above pier edge in right-center!
	var cam_pos := _spot_pos - _fwd_dir * 1.55 + _right_dir * 1.20 + Vector3(0.0, 2.55, 0.0)
	var base_look := _spot_pos + _fwd_dir * 7.8 + Vector3(0.0, 0.45, 0.0)
	if _state == State.CASTING or _state == State.WAITING or _state == State.BITE_WINDOW or _state == State.REELING:
		var track_w := 0.44 if _state == State.REELING else 0.28
		base_look = base_look.lerp(Vector3(_bobber_world_pos.x, maxf(0.15, _bobber_world_pos.y + 0.35), _bobber_world_pos.z), track_w)
	elif _state == State.CAUGHT:
		base_look = base_look.lerp(_rod_tip_world_pos + Vector3(0.0, -0.5, 0.0), 0.25)

	if _hook_yank_pulse > 0.01:
		cam_pos.y += _hook_yank_pulse * 0.08
	return Transform3D(Basis.IDENTITY, cam_pos).looking_at(base_look, Vector3.UP)


func _update_camera(dt: float) -> void:
	if _fishing_cam == null:
		return
	var target_xf := _compute_target_camera_transform()
	if _cam_blend_t < 1.0:
		_cam_blend_t = minf(1.0, _cam_blend_t + dt / CAM_BLEND_DURATION)
		var ease_u := 1.0 - pow(1.0 - _cam_blend_t, 3.0)
		_fishing_cam.global_transform = _cam_blend_start.interpolate_with(target_xf, ease_u)
	else:
		_fishing_cam.global_transform = _fishing_cam.global_transform.interpolate_with(target_xf, clampf(dt * 6.5, 0.0, 1.0))


# ==============================================================================
# PLAYER RIG ALIGNMENT & NATURAL FISHING POSE
# ==============================================================================
func _get_player_avatar(p: Node3D) -> Node3D:
	if p == null:
		return null
	var av: Variant = p.get("_avatar_root")
	if av is Node3D and is_instance_valid(av):
		return av as Node3D
	return p.get_node_or_null("AvatarRoot") as Node3D


func _get_player_rig(p: Node3D) -> Dictionary:
	if p == null:
		return {}
	var r: Variant = p.get("_rig")
	if r is Dictionary:
		return r as Dictionary
	return {}


func _compute_rod_grip_world_pos() -> Vector3:
	var fallback := _spot_pos + _fwd_dir * 0.34 + _right_dir * 0.22 + Vector3(0.0, 1.12, 0.0)
	if _player == null or not is_instance_valid(_player):
		return fallback
	var rig := _get_player_rig(_player)
	if not rig.is_empty():
		var holder := rig.get("prop_holder", null) as Node3D
		if holder != null and is_instance_valid(holder):
			var hp := holder.to_global(Vector3(0.042, 0.058, 0.012))
			# Guard against pre-update skeleton origin frames
			if hp.distance_squared_to(fallback) < 0.72:
				return hp
	return fallback


func _pose_commander_for_fishing(blend: float) -> void:
	var rig := _get_player_rig(_player)
	if rig.is_empty():
		return
	# Base organic breathing idle pose, then blend natural two-handed rod grip & reeling motion onto arms/torso!
	HumanoidRigHelper.apply_pose(rig, "idle", _anim_phase * 1.4, 1.0, blend)
	var skel: Skeleton3D = rig.get("skeleton", null) as Skeleton3D
	var bones: Dictionary = rig.get("bones", {})
	var rest_rot: Dictionary = rig.get("rest_rot", {})
	if skel == null:
		return

	var cast_lift := 0.0
	if _state == State.CASTING:
		var u := clampf(_cast_t, 0.0, 1.0)
		cast_lift = sin(u * PI) * 0.85 if u < 0.32 else lerpf(0.85, -0.15, (u - 0.32) / 0.68)
	var yank_lift := _hook_yank_pulse * 0.45 + _bend_smooth * 0.28
	var crank := sin(_anim_phase * 12.0) * (0.22 if (_state == State.REELING and _is_reeling) else 0.0)

	# Right hand holds fishing rod firmly forward; left hand supports reel handle
	var spine_e := Vector3(-0.04 - _bend_smooth * 0.10, 0.06, 0.0)
	var arm_r_e := Vector3(0.68 + cast_lift + yank_lift, 0.0, -0.12)
	var fore_r_e := Vector3(0.86 - cast_lift * 0.30, 0.0, 0.14)
	var hand_r_e := Vector3(0.18, 0.0, 0.0)

	var arm_l_e := Vector3(0.56 + yank_lift * 0.45, 0.0, 0.16)
	var fore_l_e := Vector3(1.12 + crank, 0.0, -0.34)
	var hand_l_e := Vector3(0.10 + crank * 0.5, 0.0, 0.0)

	_apply_bone_euler(skel, bones, rest_rot, "Spine", spine_e, blend)
	_apply_bone_euler(skel, bones, rest_rot, "UpperArmR", arm_r_e, blend)
	_apply_bone_euler(skel, bones, rest_rot, "ForearmR", fore_r_e, blend)
	_apply_bone_euler(skel, bones, rest_rot, "HandR", hand_r_e, blend)
	_apply_bone_euler(skel, bones, rest_rot, "UpperArmL", arm_l_e, blend)
	_apply_bone_euler(skel, bones, rest_rot, "ForearmL", fore_l_e, blend)
	_apply_bone_euler(skel, bones, rest_rot, "HandL", hand_l_e, blend)


func _apply_bone_euler(skel: Skeleton3D, bones: Dictionary, rest_rot: Dictionary, bname: String, euler: Vector3, blend: float) -> void:
	var idx: int = int(bones.get(bname, -1))
	if idx < 0:
		return
	var r: Quaternion = rest_rot.get(bname, Quaternion.IDENTITY)
	var target_q := r * Quaternion.from_euler(euler)
	if blend >= 0.99:
		skel.set_bone_pose_rotation(idx, target_q)
	else:
		skel.set_bone_pose_rotation(idx, skel.get_bone_pose_rotation(idx).slerp(target_q, blend))
