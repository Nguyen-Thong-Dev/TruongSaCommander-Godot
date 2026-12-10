extends Node3D
class_name TruongSaCinematicDirector

## V6.4.0 AAA Real-Time In-Engine Cinematic Trailer Director ("Truong Sa: Mot Ngay Tren Dao Tien Tieu")
## Directs a ~180.0s, 12-Act, 29-Segment (26-Beat) live 3D showcase across Truong Sa Lon, 5 Isolated Interiors,
## Surface/Subsurface Fleet, Dual-Use Airfield 09/27, C4ISR Network, S-400 Cold Launch, and DK1/15 Platform.
##
## Metal iOS 60 FPS Guardrails:
## - Strictly 0 dynamic outdoor OmniLight3D / SpotLight3D, 0 LightmapGI, 0 external video/audio assets.
## - Strictly 0 Unicode emoji and 0 non-ASCII arrows (ASCII -> / <-> only; Vietnamese diacritics in UI text).
## - Zero per-frame allocations in _process(delta) (all act/shot/subtitle/stinger tables pre-allocated once).
## - cast_shadow = SHADOW_CASTING_SETTING_OFF on the 2 temporary HQ-571 bow actors; freed immediately after Act 1.
## - 100% non-destructive world snapshot & lossless restoration on stop_cinematic() / _exit_tree() -> 0 leaks.

signal cinematic_started(source: String)
signal cinematic_finished(source: String)
signal act_changed(act_idx: int, total_acts: int, time_label: String, title: String, location_tag: String)
signal subtitle_changed(speaker: String, role_tag: String, line: String, is_military: bool)
signal fade_requested(target_alpha: float, duration_sec: float)
signal finale_shown(visible_flag: bool)
signal progress_updated(elapsed_sec: float, total_sec: float, act_idx: int, act_boundaries: PackedFloat32Array)
signal pause_state_changed(is_paused: bool)

const TOTAL_DURATION: float = 180.0
const TOTAL_ACTS: int = 12
const INTERIOR_STAGE_ORIGIN := Vector3(0.0, -180.0, 0.0)
const HQ571_START_XZ := Vector2(-66.0, 95.0)
const HQ571_END_XZ := Vector2(-66.0, 20.0)
const C295M_STAND1_POS := Vector3(90.0, 2.585, -296.0)
const C295_AEWC_STAND2_POS := Vector3(142.0, 2.585, -296.0)
const DK1_WORLD_POS := Vector3(1555.0, 17.5, 1315.0)
const S400_NW_POS := Vector3(-221.0, 2.46, -280.0)
const CSB8002_BERTH_POS := Vector3(236.5, 0.0, 58.0)
const KILO_BERTH_POS := Vector3(133.5, 0.0, 58.0)

enum DynamicMode {
	STATIC_WORLD = 0,
	INTERIOR_LOCAL = 1,
	HQ571_BOW = 2,
	C295M_AND_ATC = 3,
	C295_AEWC_SHELTER = 4,
	UAV_CHASE = 5,
	S400_LAUNCH = 6,
	KILO_CQ = 7,
	CSB_DOCKYARD = 8,
	DK1_OFFSHORE = 9,
}

## Bound world references (injected via bind_world_context)
var _main_world: Node3D = null
var _player: Node3D = null
var _surface_fleet: Node3D = null
var _c295_transport: Node3D = null
var _c295_aewc: Node3D = null
var _airfield_uav: Node3D = null
var _airfield_expansion: Node3D = null
var _aewc_bunker_exterior: Node3D = null
var _c4isr_network: Node = null
var _missile_sim: Node3D = null
var _marine_base: Node3D = null
var _csb8002: Node3D = null
var _ssn189: Node3D = null
var _dk1_platform: Node3D = null
var _dk1_heli: Node3D = null
var _commander_jeep: Node3D = null
var _helicopter: Node3D = null
var _living_ai: Node = null
var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _ocean_mesh: Node3D = null

## Single dedicated cinematic camera
var _camera: Camera3D = null

## Playback state (zero allocations in _process)
var _is_playing: bool = false
var _is_paused: bool = false
var _source: String = "title"
var _session_token: int = 0
var _elapsed: float = 0.0
var _current_act_idx: int = -1
var _current_shot_idx: int = -1
var _current_subtitle_idx: int = -1
var _current_music_movement: int = -1
var _fade_out_emitted_for_shot: bool = false
var _finale_emitted: bool = false
var _finale_fade_emitted: bool = false
var _s400_demo_fired: bool = false
var _cinematic_adiz_triggered: bool = false
var _cinematic_missile_triggered: bool = false
var _act_time_anim: float = 0.0

## Pre-allocated timeline tables (initialized once in _ready)
var _act_boundaries: PackedFloat32Array = PackedFloat32Array()
var _acts: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _subtitles: Array[Dictionary] = []
var _stingers: Array[Dictionary] = []
var _stinger_fired: PackedByteArray = PackedByteArray()

## Temporary HQ-571 Act 1 bow deck actors (cast_shadow = OFF, freed after Act 1 or on stop)
var _bow_actor_1_root: Node3D = null
var _bow_actor_2_root: Node3D = null
var _bow_actor_1_rig: Dictionary = {}
var _bow_actor_2_rig: Dictionary = {}
var _bow_actor_phase: float = 0.0

## Pre-allocated scratch vectors for zero-alloc per-frame camera math
var _scratch_pos: Vector3 = Vector3.ZERO
var _scratch_look: Vector3 = Vector3.ZERO
var _scratch_right: Vector3 = Vector3.RIGHT
var _scratch_uav_pos: Vector3 = Vector3.ZERO
var _scratch_uav_fwd: Vector3 = Vector3.FORWARD
var _scratch_hq_pos2: Vector2 = Vector2.ZERO

## Non-destructive World Snapshot (captured on start_cinematic, restored on stop_cinematic)
var _has_snapshot: bool = false
var _snap_time_of_day: float = 6.75
var _snap_weather: String = "calm"
var _snap_wave_scale_level: int = 2
var _snap_wind_beaufort_level: int = 4
var _snap_wind_from_deg: float = 45.0
var _snap_wave_override_enabled: bool = false
var _snap_wind_auto_boosted_from: int = -1
var _snap_time_paused: bool = false
var _snap_time_speed: float = 1.0

var _snap_player_active: bool = false
var _snap_player_visible: bool = true
var _snap_player_pos: Vector3 = Vector3.ZERO
var _snap_player_yaw: float = 0.0
var _snap_prev_camera: Camera3D = null

var _snap_was_inside_interior: bool = false
var _snap_interior_building_id: String = ""
var _snap_interior_ext_pos: Vector3 = Vector3.ZERO
var _snap_interior_ext_yaw: float = 0.0
var _snap_radar_long_scan: float = 0.0

var _snap_fleet_valid: bool = false
var _snap_fleet_processing: bool = true
var _snap_hq_phase: String = "offshore_cruise"
var _snap_hq_pos: Vector2 = Vector2(-60.0, 680.0)
var _snap_hq_last_pos: Vector2 = Vector2(-60.0, 680.0)
var _snap_hq_yaw: float = -PI * 0.5
var _snap_hq_speed: float = 5.66
var _snap_hq_buoy: float = 1.0
var _snap_hq_gangway: float = 0.0
var _snap_hq_urgent: float = 0.0
var _snap_hq_last_clock: float = -1.0
var _snap_hq_patrol_ang: float = 0.35
var _snap_hq_has_leg0: bool = false
var _snap_hq_on_leg1: bool = false
var _snap_hq_app_dist: float = 0.0
var _snap_hq_dep_stage: int = 0
var _snap_hq_dep_stow: float = 0.0
var _snap_hq_dep_dist: float = 0.0
var _snap_hq_root_pos: Vector3 = Vector3.ZERO
var _snap_hq_root_rot: Vector3 = Vector3.ZERO
var _snap_hq_hull_rot: Vector3 = Vector3.ZERO

var _snap_c295m_morn_day: int = -1
var _snap_c295m_aft_day: int = -1
var _snap_aewc_shift1_day: int = -1
var _snap_aewc_shift2_day: int = -1
var _snap_dk1_morn_day: int = -1
var _snap_dk1_aft_day: int = -1
var _snap_uav_post_timer: float = 0.0

var _snap_marine_valid: bool = false
var _snap_marine_manual_alert: float = 0.0
var _snap_marine_alert_src: String = ""
var _snap_marine_alert_active: bool = false
var _snap_ov_s400_nw: bool = false
var _snap_ov_s400_ne: bool = false
var _snap_ov_bastion: bool = false
var _snap_el_s400_nw: float = 0.0
var _snap_el_s400_ne: float = 0.0
var _snap_el_bastion: float = 0.0

var _snap_garrison_order: String = ""
var _snap_garrison_timer: float = 0.0
var _snap_dk1_visible: bool = true
var _snap_jeep_valid: bool = false
var _snap_jeep_transform: Transform3D = Transform3D.IDENTITY
var _act1_prev_hq_pos2: Vector2 = HQ571_START_XZ
var _cinematic_adiz_track_id: String = ""

## Deferred interior/player restore when stop_cinematic() fires mid-InteriorManager transition
var _pending_interior_restore: bool = false
var _pending_restore_token: int = 0
var _pending_restore_target_id: String = ""
var _pending_restore_ext_pos: Vector3 = Vector3.ZERO
var _pending_restore_ext_yaw: float = 0.0
var _pending_restore_player_pos: Vector3 = Vector3.ZERO
var _pending_restore_player_yaw: float = 0.0
var _pending_restore_player_active: bool = true
var _pending_restore_player_visible: bool = true
var _pending_restore_prev_cam: Camera3D = null


func _ready() -> void:
	name = "TruongSaCinematicDirector"
	_ensure_camera()
	_init_timeline_data()
	set_process(false)


func _exit_tree() -> void:
	_pending_interior_restore = false
	_pending_restore_prev_cam = null
	if _is_playing:
		stop_cinematic()
	else:
		_destroy_bow_actors()
	_pending_interior_restore = false
	_pending_restore_prev_cam = null
	if _camera != null and is_instance_valid(_camera):
		_camera.current = false
		_camera.environment = null
	_camera = null
	_snap_prev_camera = null
	_main_world = null
	_player = null
	_surface_fleet = null
	_c295_transport = null
	_c295_aewc = null
	_airfield_uav = null
	_airfield_expansion = null
	_aewc_bunker_exterior = null
	_c4isr_network = null
	_missile_sim = null
	_marine_base = null
	_csb8002 = null
	_ssn189 = null
	_dk1_platform = null
	_dk1_heli = null
	_commander_jeep = null
	_helicopter = null
	_living_ai = null
	_sun_light = null
	_world_env = null
	_ocean_mesh = null
	_acts.clear()
	_shots.clear()
	_subtitles.clear()
	_stingers.clear()
	_stinger_fired.clear()
	_act_boundaries.clear()
	_bow_actor_1_rig.clear()
	_bow_actor_2_rig.clear()


# ==============================================================================
# PUBLIC API CONTRACT
# ==============================================================================

func bind_world_context(ctx: Dictionary) -> void:
	_main_world = ctx.get("main_world", _main_world) as Node3D
	_player = ctx.get("player", _player) as Node3D
	_surface_fleet = ctx.get("surface_fleet", _surface_fleet) as Node3D
	_c295_transport = ctx.get("c295_transport", _c295_transport) as Node3D
	_c295_aewc = ctx.get("c295_aewc", _c295_aewc) as Node3D
	_airfield_uav = ctx.get("airfield_uav", _airfield_uav) as Node3D
	_airfield_expansion = ctx.get("airfield_expansion", _airfield_expansion) as Node3D
	_aewc_bunker_exterior = ctx.get("aewc_bunker_exterior", _aewc_bunker_exterior) as Node3D
	_c4isr_network = ctx.get("c4isr_network", _c4isr_network) as Node
	_missile_sim = ctx.get("missile_sim", _missile_sim) as Node3D
	_marine_base = ctx.get("marine_base", _marine_base) as Node3D
	_csb8002 = ctx.get("csb8002", _csb8002) as Node3D
	_ssn189 = ctx.get("ssn189", _ssn189) as Node3D
	_dk1_platform = ctx.get("dk1_platform", _dk1_platform) as Node3D
	_dk1_heli = ctx.get("dk1_heli", _dk1_heli) as Node3D
	_commander_jeep = ctx.get("commander_jeep", _commander_jeep) as Node3D
	_helicopter = ctx.get("helicopter", _helicopter) as Node3D
	_living_ai = ctx.get("living_ai", _living_ai) as Node
	_sun_light = ctx.get("sun_light", _sun_light) as DirectionalLight3D
	_world_env = ctx.get("world_env", _world_env) as WorldEnvironment
	_ocean_mesh = ctx.get("ocean_mesh", _ocean_mesh) as Node3D


func start_cinematic(source: String = "title") -> void:
	if _is_playing:
		stop_cinematic()
	if InteriorManager != null and InteriorManager.is_transitioning:
		return
	if _pending_interior_restore:
		_complete_pending_interior_restore()

	_ensure_camera()
	_session_token += 1
	_source = source if not source.is_empty() else "title"
	_is_playing = true
	_is_paused = false
	_elapsed = 0.0
	_act_time_anim = 0.0
	_current_act_idx = -1
	_current_shot_idx = -1
	_current_subtitle_idx = -1
	_current_music_movement = -1
	_fade_out_emitted_for_shot = false
	_finale_emitted = false
	_finale_fade_emitted = false
	_s400_demo_fired = false
	_cinematic_adiz_triggered = false
	_cinematic_adiz_track_id = ""
	_cinematic_missile_triggered = false
	_stinger_fired.fill(0)

	_capture_world_snapshot()

	# Pause astronomical clock drift & lock player safely out of view
	if GameState != null:
		GameState.time_paused = true
		GameState.release_mouse_capture()
	if _player != null and is_instance_valid(_player):
		if _player.has_method("set_player_active"):
			_player.call("set_player_active", false)
		_player.visible = false
	_hide_door_threshold_markers()

	# If player started from inside an interior, step out cleanly onto island for Act 1
	_ensure_interior_state("")

	# Start dedicated 5-movement cinematic score (guarded)
	_audio_start_score(1)
	_current_music_movement = 1

	# Enter Act 1 / Shot 0 cleanly with immediate black curtain snap -> smooth 0.75s fade-in
	cinematic_started.emit(_source)
	finale_shown.emit(false)
	pause_state_changed.emit(false)
	fade_requested.emit(1.0, 0.0)

	_activate_time_state_for_elapsed(0.0, true)
	fade_requested.emit(0.0, 0.75)
	progress_updated.emit(0.0, TOTAL_DURATION, 1, _act_boundaries)
	set_process(true)


func stop_cinematic() -> void:
	if not _is_playing:
		_destroy_bow_actors()
		return

	_session_token += 1
	_is_playing = false
	_is_paused = false

	var finished_source := _source
	_audio_stop_score(0.5)
	_destroy_bow_actors()

	# Clean up temporary combat/missile/ADIZ demos and restore complete snapshot
	_cleanup_cinematic_demos()
	_restore_world_snapshot()
	set_process(_pending_interior_restore)

	finale_shown.emit(false)
	subtitle_changed.emit("", "", "", false)
	fade_requested.emit(0.0, 0.30)
	pause_state_changed.emit(false)
	cinematic_finished.emit(finished_source)


func is_playing() -> bool:
	return _is_playing


func is_paused() -> bool:
	return _is_paused


func toggle_pause() -> void:
	if not _is_playing:
		return
	_is_paused = not _is_paused
	_audio_set_paused(_is_paused)
	pause_state_changed.emit(_is_paused)


func skip_to_next_act() -> void:
	if not _is_playing:
		return
	var next_act := _current_act_idx + 1
	if next_act > TOTAL_ACTS:
		stop_cinematic()
		return
	jump_to_act(next_act)


func jump_to_prev_act() -> void:
	if not _is_playing:
		return
	var target_act := maxi(1, _current_act_idx - 1)
	jump_to_act(target_act)


func jump_to_act(act_idx: int) -> void:
	if not _is_playing:
		return
	if InteriorManager != null and InteriorManager.is_transitioning:
		return
	var clamped_act := clampi(act_idx, 1, TOTAL_ACTS)
	var target_time: float = _act_boundaries[clamped_act - 1]
	_session_token += 1
	_elapsed = target_time
	_fade_out_emitted_for_shot = false
	if _finale_emitted:
		_finale_emitted = false
		finale_shown.emit(false)
	_finale_fade_emitted = false
	_s400_demo_fired = false

	# Reset stinger flags at/after target_time so skipped-to acts still play their stingers!
	for i: int in range(_stingers.size()):
		var st_t: float = float(_stingers[i]["time"])
		_stinger_fired[i] = 1 if st_t < target_time - 0.05 else 0

	# Snap curtain to black (0.0s) for seamless frame cut, then smoothly reveal jumped-to Act
	fade_requested.emit(1.0, 0.0)
	_activate_time_state_for_elapsed(target_time, true)
	fade_requested.emit(0.0, 0.32)
	progress_updated.emit(_elapsed, TOTAL_DURATION, _current_act_idx, _act_boundaries)


func get_camera() -> Camera3D:
	_ensure_camera()
	return _camera


func get_act_boundaries() -> PackedFloat32Array:
	return _act_boundaries


func get_total_duration() -> float:
	return TOTAL_DURATION


# ==============================================================================
# MAIN ZERO-ALLOCATION PER-FRAME DIRECTOR LOOP
# ==============================================================================

func _process(delta: float) -> void:
	if _pending_interior_restore:
		if InteriorManager == null or not InteriorManager.is_transitioning:
			_complete_pending_interior_restore()
		if not _is_playing:
			if not _pending_interior_restore:
				set_process(false)
			return

	if not _is_playing:
		return

	var dt := minf(delta, 0.05)

	# Keep HQ-571 bow deck actors breathing even if paused on Act 1, or freeze cleanly on pause
	if _is_paused:
		return

	_elapsed += dt
	_act_time_anim += dt

	if _elapsed >= TOTAL_DURATION:
		_elapsed = TOTAL_DURATION
		progress_updated.emit(_elapsed, TOTAL_DURATION, TOTAL_ACTS, _act_boundaries)
		stop_cinematic()
		return

	# 1. Advance act / shot transitions cleanly (zero coroutine race!)
	_activate_time_state_for_elapsed(_elapsed, false)

	# 2. Fire timed audio stingers (pre-allocated array, zero alloc)
	for i: int in range(_stingers.size()):
		if _stinger_fired[i] == 0 and _elapsed >= float(_stingers[i]["time"]):
			_stinger_fired[i] = 1
			_audio_play_stinger(str(_stingers[i]["id"]))

	# 3. Fire Act 7A live S-400 NW cold-launch interceptor once launchers reach >= 85 deg (~97.6s)
	if _current_act_idx == 7 and not _s400_demo_fired and _elapsed >= 97.4:
		_trigger_act7_s400_cold_launch()

	# 4. Grand Finale title card + stinger at 176.35s (after final subtitle clears cleanly -> 0px overlap on iPhone!)
	if not _finale_emitted and _elapsed >= 176.35:
		_finale_emitted = true
		finale_shown.emit(true)
		_audio_play_stinger("finale_hit")
	if not _finale_fade_emitted and _elapsed >= 179.25:
		_finale_fade_emitted = true
		fade_requested.emit(1.0, 0.72)

	# 5. Update active shot dynamics & dip-to-black lead-out trigger
	if _current_shot_idx >= 0 and _current_shot_idx < _shots.size():
		var shot: Dictionary = _shots[_current_shot_idx]
		var s_start: float = float(shot["start"])
		var s_end: float = float(shot["end"])
		var s_dur: float = maxf(s_end - s_start, 0.01)
		var u: float = clampf((_elapsed - s_start) / s_dur, 0.0, 1.0)
		var fade_lead: float = float(shot["fade_out_lead"])
		if fade_lead > 0.0 and not _fade_out_emitted_for_shot and (_elapsed >= s_end - fade_lead):
			_fade_out_emitted_for_shot = true
			fade_requested.emit(1.0, fade_lead)

		# Act 1 live HQ-571 glide + 2 bow actor animation
		if _current_act_idx == 1:
			_tick_act1_hq571_and_actors(dt)
		# Shot 5A gentle EL/W-2090 rotodome spin if parked at Stand 2
		elif int(shot["mode"]) == DynamicMode.C295_AEWC_SHELTER:
			_tick_act5a_rotodome_spin(dt)

		_evaluate_shot_camera(shot, u, dt)

	# 6. Update timed Vietnamese dialogue subtitles
	_sync_subtitle_for_elapsed(_elapsed)

	# 7. Report smooth timeline progress (0 allocations: scalar floats + cached PackedFloat32Array)
	progress_updated.emit(_elapsed, TOTAL_DURATION, _current_act_idx, _act_boundaries)


# ==============================================================================
# ACT & SHOT STATE TRANSITION ENGINE (SYNCHRONOUS & RACE-FREE)
# ==============================================================================

func _activate_time_state_for_elapsed(t_sec: float, is_jump: bool) -> void:
	var target_act_idx := _find_act_index_for_time(t_sec)
	if target_act_idx != _current_act_idx or is_jump:
		_enter_act(target_act_idx, is_jump)

	var target_shot_idx := _find_shot_index_for_time(t_sec)
	if target_shot_idx != _current_shot_idx or is_jump:
		_enter_shot(target_shot_idx, is_jump)

	if is_jump:
		_current_subtitle_idx = -2
		_sync_subtitle_for_elapsed(t_sec)


func _find_act_index_for_time(t_sec: float) -> int:
	for i: int in range(TOTAL_ACTS - 1, -1, -1):
		if t_sec >= _act_boundaries[i]:
			return i + 1
	return 1


func _find_shot_index_for_time(t_sec: float) -> int:
	for i: int in range(_shots.size()):
		var sh: Dictionary = _shots[i]
		if t_sec >= float(sh["start"]) and t_sec < float(sh["end"]):
			return i
	return maxi(0, _shots.size() - 1)


func _enter_act(act_idx: int, is_jump: bool) -> void:
	var prev_act := _current_act_idx
	_current_act_idx = act_idx
	var act: Dictionary = _acts[act_idx - 1]

	# Destroy temporary HQ-571 bow actors IMMEDIATELY when leaving Act 1!
	if prev_act == 1 and act_idx != 1:
		_destroy_bow_actors()
		_release_hq571_from_act1()

	# Stand down Act 6/7 combat/missile/ADIZ demos cleanly when outside Acts 6-8 or re-entering Act 6/7 via jump
	if act_idx >= 9 or act_idx <= 5 or (is_jump and (act_idx == 6 or act_idx == 7)):
		_cleanup_cinematic_demos()

	# Sync astronomical time, calm weather, and wave level (zero disk settings save!)
	_set_cinematic_atmosphere(
		float(act["hour"]),
		str(act["weather"]),
		int(act["wave_level"])
	)

	# Switch 5-movement orchestral score at movement boundaries
	var desired_mov: int = int(act["music_movement"])
	if desired_mov != _current_music_movement:
		_current_music_movement = desired_mov
		_audio_switch_movement(desired_mov)

	# Snap LivingIslandAI schedule for iconic outdoor crowd acts (Act 2 morning, Act 9 school, Act 10 3v3 Volleyball!)
	if bool(act["snap_ai_schedule"]) and _living_ai != null and is_instance_valid(_living_ai):
		if _living_ai.has_method("apply_schedule_for_hour"):
			var ai_hr: float = float(act.get("ai_hour", act["hour"]))
			_living_ai.call("apply_schedule_for_hour", ai_hr, true)

	# Act-specific world staging
	if act_idx == 1:
		_setup_act1_hq571_and_actors()
	elif act_idx == 5:
		_ensure_uav01_airborne_for_act5()
	elif act_idx == 7:
		_prepare_act7_missile_launchers(is_jump)
	elif act_idx == 8:
		if _dk1_platform != null and is_instance_valid(_dk1_platform):
			_dk1_platform.visible = true

	act_changed.emit(
		act_idx,
		TOTAL_ACTS,
		str(act["time_label"]),
		str(act["title"]),
		str(act["location"])
	)


func _enter_shot(shot_idx: int, is_jump: bool) -> void:
	_current_shot_idx = shot_idx
	_fade_out_emitted_for_shot = false
	var shot: Dictionary = _shots[shot_idx]
	var desired_interior: String = str(shot["interior_id"])
	var prev_in_interior: bool = (InteriorManager != null and bool(InteriorManager.is_inside_interior))

	# 1. Synchronous interior mount / transfer / exit
	_ensure_interior_state(desired_interior)

	# 2. Shot-specific live C4ISR & defense triggers inside Act 6 interiors
	var tag: String = str(shot["tag"])
	if tag == "6B":
		_trigger_act6b_bunker_adiz_drill()
	elif tag == "6C-1":
		_trigger_act6c_radar_pre_elevate()
	elif tag == "6C-2":
		_trigger_act6c_push_hq_packet()
	elif tag == "8C":
		if _dk1_platform != null and is_instance_valid(_dk1_platform):
			_dk1_platform.visible = true

	# 3. Re-assert camera ownership, cull mask & player hidden state after interior swap
	_enforce_director_camera(not desired_interior.is_empty())

	# 4. Snap initial frame pose FIRST so camera global_position is accurate before culling/atmosphere sync
	var s_start: float = float(shot["start"])
	var s_end: float = float(shot["end"])
	var u0: float = clampf((_elapsed - s_start) / maxf(s_end - s_start, 0.01), 0.0, 1.0)
	_evaluate_shot_camera(shot, u0, 0.0)

	# 5. Refresh outdoor atmosphere & far-island culling cleanly upon returning outdoors / changing regions
	if desired_interior.is_empty():
		_hide_door_threshold_markers()
		if prev_in_interior or tag == "8C" or tag == "9A" or is_jump:
			if _main_world != null and is_instance_valid(_main_world):
				if _main_world.has_method("_sync_atmosphere"):
					_main_world.call("_sync_atmosphere", true)
				if _main_world.has_method("_sync_far_island_detail_culling"):
					_main_world.call("_sync_far_island_detail_culling")

	# 6. Fade in from dip-to-black if entering/leaving interior or jumping offshore
	if not is_jump:
		var fin_dur: float = float(shot["fade_in_dur"])
		if fin_dur > 0.0:
			fade_requested.emit(0.0, fin_dur)


# ==============================================================================
# CAMERA EVALUATION & DYNAMIC TRACKING (ZERO ALLOCATIONS)
# ==============================================================================

func _evaluate_shot_camera(shot: Dictionary, raw_u: float, _dt: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return

	var ease_kind: int = int(shot["ease"])
	var u: float = _apply_easing(raw_u, ease_kind)
	var mode: int = int(shot["mode"])
	var sway_amp: float = float(shot["sway"])
	var fov0: float = float(shot["fov_start"])
	var fov1: float = float(shot["fov_end"])
	_camera.fov = lerpf(fov0, fov1, u)

	match mode:
		DynamicMode.INTERIOR_LOCAL:
			var p0: Vector3 = shot["pos_start"] as Vector3
			var p1: Vector3 = shot["pos_end"] as Vector3
			var l0: Vector3 = shot["look_start"] as Vector3
			var l1: Vector3 = shot["look_end"] as Vector3
			_scratch_pos = INTERIOR_STAGE_ORIGIN + p0.lerp(p1, u)
			_scratch_look = INTERIOR_STAGE_ORIGIN + l0.lerp(l1, u)

		DynamicMode.HQ571_BOW:
			_eval_hq571_bow_camera(shot, u)

		DynamicMode.C295M_AND_ATC:
			_eval_c295m_and_atc_camera(shot, u)

		DynamicMode.C295_AEWC_SHELTER:
			_eval_c295_aewc_camera(shot, u)

		DynamicMode.UAV_CHASE:
			_eval_uav_chase_camera(shot, raw_u, u)

		DynamicMode.S400_LAUNCH:
			_eval_s400_launch_camera(shot, u)

		DynamicMode.KILO_CQ:
			_eval_kilo_cq_camera(shot, u)

		DynamicMode.CSB_DOCKYARD:
			_eval_csb_dockyard_camera(shot, u)

		DynamicMode.DK1_OFFSHORE:
			_eval_dk1_offshore_camera(u)

		_:
			var wp0: Vector3 = shot["pos_start"] as Vector3
			var wp1: Vector3 = shot["pos_end"] as Vector3
			var wl0: Vector3 = shot["look_start"] as Vector3
			var wl1: Vector3 = shot["look_end"] as Vector3
			_scratch_pos = wp0.lerp(wp1, u)
			_scratch_look = wl0.lerp(wl1, u)

	# Subtle procedural micro handheld / ocean / shockwave camera sway
	if sway_amp > 0.001:
		var sx := sin(_act_time_anim * 2.1) * 0.14 * sway_amp
		var sy := cos(_act_time_anim * 1.65) * 0.11 * sway_amp
		var sz := sin(_act_time_anim * 1.35 + 0.7) * 0.09 * sway_amp
		_scratch_pos.x += sx
		_scratch_pos.y += sy
		_scratch_pos.z += sz

	# Guard against degenerate look_at
	if _scratch_pos.distance_squared_to(_scratch_look) < 0.0025:
		_scratch_look = _scratch_pos + Vector3(0.0, 0.0, -10.0)

	_camera.look_at_from_position(_scratch_pos, _scratch_look, Vector3.UP)


func _eval_hq571_bow_camera(shot: Dictionary, u: float) -> void:
	var lp0: Vector3 = shot["pos_start"] as Vector3
	var lp1: Vector3 = shot["pos_end"] as Vector3
	var ll0: Vector3 = shot["look_start"] as Vector3
	var ll1: Vector3 = shot["look_end"] as Vector3
	var hull := _get_hq571_hull_node()
	if hull != null and is_instance_valid(hull):
		var xf: Transform3D = hull.global_transform
		_scratch_pos = xf * lp0.lerp(lp1, u)
		_scratch_look = xf * ll0.lerp(ll1, u)
	else:
		# Graceful fallback if SurfaceFleet not yet bound
		var z_ship := lerpf(HQ571_START_XZ.y, HQ571_END_XZ.y, clampf(_elapsed / 16.0, 0.0, 1.0))
		_scratch_pos = Vector3(-66.0, 0.0, z_ship) + lp0.lerp(lp1, u)
		_scratch_look = Vector3(-66.0, 0.0, z_ship) + ll0.lerp(ll1, u)


func _eval_c295m_and_atc_camera(shot: Dictionary, u: float) -> void:
	var wp0: Vector3 = shot["pos_start"] as Vector3
	var wp1: Vector3 = shot["pos_end"] as Vector3
	var wl0: Vector3 = shot["look_start"] as Vector3
	var wl1: Vector3 = shot["look_end"] as Vector3
	if _c295_transport != null and is_instance_valid(_c295_transport) and _c295_transport.has_method("get_aircraft_world_pos"):
		var ap: Vector3 = _c295_transport.call("get_aircraft_world_pos") as Vector3
		if ap.distance_squared_to(C295M_STAND1_POS) > 35.0 * 35.0:
			# Airborne replay fallback: dynamic tracking of C-295M in flight -> pan to ATC
			var chase_p := ap + Vector3(18.0, 7.0, 20.0)
			_scratch_pos = chase_p.lerp(wp1, u)
			_scratch_look = (ap + Vector3(0.0, 2.0, 0.0)).lerp(wl1, u)
			return
	_scratch_pos = wp0.lerp(wp1, u)
	_scratch_look = wl0.lerp(wl1, u)


func _eval_c295_aewc_camera(shot: Dictionary, u: float) -> void:
	var wp0: Vector3 = shot["pos_start"] as Vector3
	var wp1: Vector3 = shot["pos_end"] as Vector3
	var wl0: Vector3 = shot["look_start"] as Vector3
	var wl1: Vector3 = shot["look_end"] as Vector3
	if _c295_aewc != null and is_instance_valid(_c295_aewc) and _c295_aewc.has_method("get_aircraft_world_pos"):
		var ap: Vector3 = _c295_aewc.call("get_aircraft_world_pos") as Vector3
		if ap.distance_squared_to(C295_AEWC_STAND2_POS) > 32.0 * 32.0:
			# Airborne on-station fallback: sweeping wingman orbit around live AEW&C 8904 + spinning Rotodome!
			var ang := lerpf(-0.55, 0.85, u)
			_scratch_pos = ap + Vector3(cos(ang) * 26.0, 6.5 + u * 4.0, sin(ang) * 26.0)
			_scratch_look = ap + Vector3(0.0, 3.5, 0.0)
			return
	_scratch_pos = wp0.lerp(wp1, u)
	_scratch_look = wl0.lerp(wl1, u)


func _eval_uav_chase_camera(shot: Dictionary, raw_u: float, u: float) -> void:
	# First 32% glides over UAV Battalion & parked MALE UAVs, then transitions cleanly into live UAV-01 wingman chase!
	var wp0: Vector3 = shot["pos_start"] as Vector3
	var wp1: Vector3 = shot["pos_end"] as Vector3
	var wl0: Vector3 = shot["look_start"] as Vector3
	var wl1: Vector3 = shot["look_end"] as Vector3

	var has_live_uav := false
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		var uroot_v: Variant = _airfield_uav.get("_uav01_root")
		if uroot_v is Node3D and is_instance_valid(uroot_v):
			var uroot := uroot_v as Node3D
			var upos := uroot.global_position
			if upos.y > 14.0:
				has_live_uav = true
				_scratch_uav_pos = upos
				_scratch_uav_fwd = uroot.global_transform.basis.z
				_scratch_uav_fwd.y = 0.0
				if _scratch_uav_fwd.length_squared() < 0.01:
					_scratch_uav_fwd = Vector3.FORWARD
				else:
					_scratch_uav_fwd = _scratch_uav_fwd.normalized()

	if not has_live_uav:
		_scratch_pos = wp0.lerp(wp1, u)
		_scratch_look = wl0.lerp(wl1, u)
		return

	# Blend smoothly from UAV Battalion apron overview -> tight aerial wingman chase on live UAV-01!
	var chase_blend := _smoothstep(0.22, 0.56, raw_u)
	_scratch_right = _scratch_uav_fwd.cross(Vector3.UP).normalized()
	var side_sweep := lerpf(11.5, -9.5, clampf((raw_u - 0.30) / 0.70, 0.0, 1.0))
	var wingman_pos := _scratch_uav_pos - _scratch_uav_fwd * 14.5 + _scratch_right * side_sweep + Vector3(0.0, 4.2, 0.0)
	var wingman_look := _scratch_uav_pos + _scratch_uav_fwd * 6.0 + Vector3(0.0, -0.6, 0.0)

	var base_p := wp0.lerp(wp1, minf(raw_u * 2.2, 1.0))
	var base_l := wl0.lerp(wl1, minf(raw_u * 2.2, 1.0))
	_scratch_pos = base_p.lerp(wingman_pos, chase_blend)
	_scratch_look = base_l.lerp(wingman_look, chase_blend)


func _eval_s400_launch_camera(shot: Dictionary, u: float) -> void:
	var wp0: Vector3 = shot["pos_start"] as Vector3
	var wp1: Vector3 = shot["pos_end"] as Vector3
	var wl0: Vector3 = shot["look_start"] as Vector3
	var wl1: Vector3 = shot["look_end"] as Vector3
	_scratch_pos = wp0.lerp(wp1, u)
	_scratch_look = wl0.lerp(wl1, u)

	# Gently track the live cold-launched S-400 interceptor as it rockets skyward while keeping launchers framed!
	if _s400_demo_fired and _missile_sim != null and is_instance_valid(_missile_sim):
		var m_arr_v: Variant = _missile_sim.get("_missiles")
		if m_arr_v is Array:
			var m_arr := m_arr_v as Array
			for i: int in range(10, m_arr.size()):
				var mv: Variant = m_arr[i]
				if mv is Dictionary:
					var md := mv as Dictionary
					if not bool(md.get("active", false)):
						continue
					var mkind := str(md.get("kind", md.get("system", md.get("profile", "")))).to_lower()
					if not mkind.is_empty() and mkind != "s400":
						continue
					var mpos: Vector3 = md.get("pos", _scratch_look) as Vector3
					var clamped_m := Vector3(
						clampf(mpos.x, -380.0, -80.0),
						clampf(mpos.y, 10.0, 130.0),
						clampf(mpos.z, -520.0, -240.0)
					)
					_scratch_look = _scratch_look.lerp(clamped_m, 0.58)
					break


func _eval_kilo_cq_camera(shot: Dictionary, u: float) -> void:
	var wp0: Vector3 = shot["pos_start"] as Vector3
	var wp1: Vector3 = shot["pos_end"] as Vector3
	var wl0: Vector3 = shot["look_start"] as Vector3
	var wl1: Vector3 = shot["look_end"] as Vector3
	if _ssn189 != null and is_instance_valid(_ssn189):
		var sp := _ssn189.global_position
		if sp.distance_squared_to(KILO_BERTH_POS) > 38.0 * 38.0:
			var ang := lerpf(2.35, 0.45, u)
			_scratch_pos = Vector3(sp.x + cos(ang) * 38.0, maxf(sp.y + 6.5, 5.2), sp.z + sin(ang) * 38.0)
			_scratch_look = Vector3(sp.x, maxf(sp.y + 2.5, 2.0), sp.z)
			return
	_scratch_pos = wp0.lerp(wp1, u)
	_scratch_look = wl0.lerp(wl1, u)


func _eval_csb_dockyard_camera(shot: Dictionary, u: float) -> void:
	var wp0: Vector3 = shot["pos_start"] as Vector3
	var wp1: Vector3 = shot["pos_end"] as Vector3
	var wl0: Vector3 = shot["look_start"] as Vector3
	var wl1: Vector3 = shot["look_end"] as Vector3
	if _csb8002 != null and is_instance_valid(_csb8002):
		var cp := _csb8002.global_position
		if cp.distance_squared_to(CSB8002_BERTH_POS) > 42.0 * 42.0:
			var ang := lerpf(0.65, -1.10, u)
			_scratch_pos = Vector3(cp.x + cos(ang) * 52.0, 9.5 + u * 8.5, cp.z + sin(ang) * 52.0)
			_scratch_look = Vector3(cp.x, 6.2, cp.z)
			return
	_scratch_pos = wp0.lerp(wp1, u)
	_scratch_look = wl0.lerp(wl1, u)


func _eval_dk1_offshore_camera(u: float) -> void:
	# Sweeping offshore orbital arc around DK1/15 Platform (1555, 17.5, 1315)
	var ang := lerpf(2.42, 0.58, u)
	var rad := lerpf(62.0, 48.0, u)
	var cam_y := lerpf(16.5, 27.5, u)
	_scratch_pos = Vector3(
		DK1_WORLD_POS.x + cos(ang) * rad,
		cam_y,
		DK1_WORLD_POS.z + sin(ang) * rad
	)
	_scratch_look = Vector3(DK1_WORLD_POS.x, lerpf(14.8, 17.2, u), DK1_WORLD_POS.z - 5.0)


# ==============================================================================
# ACT 1 HQ-571 GLIDE & 2 TEMPORARY BOW DECK ACTORS (ZERO SHADOWS, CLEAN FREE)
# ==============================================================================

func _get_hq571_root_node() -> Node3D:
	if _surface_fleet == null or not is_instance_valid(_surface_fleet):
		return null
	var r: Variant = _surface_fleet.get("_hq561_root")
	return r as Node3D if (r is Node3D and is_instance_valid(r)) else null


func _get_hq571_hull_node() -> Node3D:
	if _surface_fleet == null or not is_instance_valid(_surface_fleet):
		return null
	var h: Variant = _surface_fleet.get("_hq561_hull")
	return h as Node3D if (h is Node3D and is_instance_valid(h)) else null


func _setup_act1_hq571_and_actors() -> void:
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		_surface_fleet.set_process(false)
		# Hide berthed-only ropes/gangway/thruster foam while HQ-571 glides underway
		var ropes: Variant = _surface_fleet.get("_hq561_mooring_lines")
		if ropes is Node3D and is_instance_valid(ropes):
			(ropes as Node3D).visible = false
		var gw: Variant = _surface_fleet.get("_hq561_gangway")
		if gw is Node3D and is_instance_valid(gw):
			(gw as Node3D).visible = false
		var tp: Variant = _surface_fleet.get("_hq561_thruster_port")
		if tp is Node3D and is_instance_valid(tp):
			(tp as Node3D).visible = false
		var ts: Variant = _surface_fleet.get("_hq561_thruster_stbd")
		if ts is Node3D and is_instance_valid(ts):
			(ts as Node3D).visible = false
		_apply_act1_hq571_transform(0.0, true)

	_spawn_bow_actors()


func _spawn_bow_actors() -> void:
	_destroy_bow_actors()
	var hull := _get_hq571_hull_node()
	if hull == null or not is_instance_valid(hull):
		return

	_bow_actor_phase = 0.0

	# Actor 1: Young Naval Officer (ceremonial white + peaked cap, cast_shadow = OFF!)
	_bow_actor_1_root = Node3D.new()
	_bow_actor_1_root.name = "CinematicBowActor_Officer"
	_bow_actor_1_root.position = Vector3(-0.92, 5.33, -30.55)
	_bow_actor_1_root.rotation.y = -0.34
	hull.add_child(_bow_actor_1_root)
	_bow_actor_1_rig = HumanoidRigHelper.build_character_rig(_bow_actor_1_root, false, "male_adult")
	if not _bow_actor_1_rig.is_empty():
		HumanoidRigHelper.apply_appearance(_bow_actor_1_rig, {
			"skin_tone": "tanned",
			"uniform_style": "ceremonial_white",
			"shirt": Color(0.96, 0.97, 0.99),
			"trousers": Color(0.08, 0.14, 0.26),
			"shoes": Color(0.08, 0.09, 0.11),
			"hair": Color(0.08, 0.07, 0.07),
			"accent": Color(0.94, 0.78, 0.22),
			"hat": "peaked_cap",
			"hat_color": Color(0.96, 0.97, 0.99),
		})
		_force_shadows_off_recursive(_bow_actor_1_root)
		HumanoidRigHelper.apply_pose(_bow_actor_1_rig, "talk_pair", 0.2, 1.0, 1.0, 0.0, 0.24, -0.04)

	# Actor 2: Mainland Delegation Journalist (civilian azure shirt, cast_shadow = OFF!)
	_bow_actor_2_root = Node3D.new()
	_bow_actor_2_root.name = "CinematicBowActor_Reporter"
	_bow_actor_2_root.position = Vector3(0.88, 5.33, -30.65)
	_bow_actor_2_root.rotation.y = 0.36
	hull.add_child(_bow_actor_2_root)
	_bow_actor_2_rig = HumanoidRigHelper.build_character_rig(_bow_actor_2_root, false, "male_adult")
	if not _bow_actor_2_rig.is_empty():
		HumanoidRigHelper.apply_appearance(_bow_actor_2_rig, {
			"skin_tone": "medium",
			"uniform_style": "civilian",
			"shirt": Color(0.22, 0.48, 0.76),
			"trousers": Color(0.24, 0.26, 0.30),
			"shoes": Color(0.14, 0.12, 0.11),
			"hair": Color(0.09, 0.08, 0.08),
			"accent": Color(0.22, 0.18, 0.14),
			"short_sleeves": true,
			"hat": "none",
		})
		_force_shadows_off_recursive(_bow_actor_2_root)
		HumanoidRigHelper.apply_pose(_bow_actor_2_rig, "talk_pair", 1.7, 1.0, 1.0, 0.0, -0.26, -0.02)


func _destroy_bow_actors() -> void:
	if _bow_actor_1_root != null and is_instance_valid(_bow_actor_1_root):
		var p1 := _bow_actor_1_root.get_parent()
		if p1 != null:
			p1.remove_child(_bow_actor_1_root)
		_bow_actor_1_root.queue_free()
	_bow_actor_1_root = null
	_bow_actor_1_rig.clear()

	if _bow_actor_2_root != null and is_instance_valid(_bow_actor_2_root):
		var p2 := _bow_actor_2_root.get_parent()
		if p2 != null:
			p2.remove_child(_bow_actor_2_root)
		_bow_actor_2_root.queue_free()
	_bow_actor_2_root = null
	_bow_actor_2_rig.clear()


func _tick_act1_hq571_and_actors(dt: float) -> void:
	var prog := clampf(_elapsed / 16.0, 0.0, 1.0)
	_apply_act1_hq571_transform(prog, false, dt)

	# Spin HQ-571 radar bar & keep bow actors naturally conversing
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		var rad_v: Variant = _surface_fleet.get("_hq561_radar")
		if rad_v is Node3D and is_instance_valid(rad_v):
			(rad_v as Node3D).rotation.y += dt * 2.1

	_bow_actor_phase += dt
	if not _bow_actor_1_rig.is_empty():
		var act1_mode := "talk_pair" if _elapsed >= 5.0 else "idle"
		HumanoidRigHelper.apply_pose(_bow_actor_1_rig, act1_mode, _bow_actor_phase * 1.05, 1.0, clampf(dt * 8.0, 0.08, 1.0), 0.0, 0.25, -0.04, 0.0, 0.46, dt)
	if not _bow_actor_2_rig.is_empty():
		var act2_mode := "talk_pair" if _elapsed < 5.2 else "idle"
		HumanoidRigHelper.apply_pose(_bow_actor_2_rig, act2_mode, _bow_actor_phase * 1.12 + 1.4, 1.0, clampf(dt * 8.0, 0.08, 1.0), 0.0, -0.25, -0.02, 0.0, 0.46, dt)


func _apply_act1_hq571_transform(prog: float, immediate: bool, dt: float = 0.0) -> void:
	var root := _get_hq571_root_node()
	var hull := _get_hq571_hull_node()
	if root == null or hull == null:
		return

	var s := _apply_easing(prog, 1)
	_scratch_hq_pos2.x = lerpf(HQ571_START_XZ.x, HQ571_END_XZ.x, s)
	_scratch_hq_pos2.y = lerpf(HQ571_START_XZ.y, HQ571_END_XZ.y, s)
	var ship_yaw := 0.0 # Local -Z bow faces straight North toward Truong Sa Island!

	var b4 := Vector4.ZERO
	if OceanPhysics != null and OceanPhysics.has_method("sample_vessel_buoyancy_4pt"):
		b4 = OceanPhysics.sample_vessel_buoyancy_4pt(_scratch_hq_pos2, Vector2(0.0, -1.0), Vector2(1.0, 0.0), 26.5, 5.8)

	var target_y := b4.x
	var target_pitch := clampf(b4.y * 0.45, -0.06, 0.06)
	var target_roll := clampf(b4.z * 0.42, -0.07, 0.07)
	var alpha := 1.0 if immediate else 0.14

	root.position = Vector3(_scratch_hq_pos2.x, lerpf(root.position.y, target_y, alpha), _scratch_hq_pos2.y)
	root.rotation = Vector3(0.0, ship_yaw, 0.0)
	hull.rotation.x = lerpf(hull.rotation.x, target_pitch, alpha)
	hull.rotation.z = lerpf(hull.rotation.z, target_roll, alpha)

	# Feed live CurvedWakeTrail while HQ-571 glides North toward Mainland Port (stern at +33.2m along +Z)
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		_surface_fleet.set("_hq561_pos", _scratch_hq_pos2)
		_surface_fleet.set("_hq561_last_pos", _scratch_hq_pos2)
		_surface_fleet.set("_hq561_yaw", ship_yaw)
		var wake_n: Variant = _surface_fleet.get("_hq561_wake")
		if wake_n != null and is_instance_valid(wake_n):
			if immediate or dt <= 0.0001:
				_act1_prev_hq_pos2 = _scratch_hq_pos2
				if wake_n.has_method("clear_trail"):
					wake_n.call("clear_trail")
			elif wake_n.has_method("update_trail"):
				var wake_spd := clampf(_scratch_hq_pos2.distance_to(_act1_prev_hq_pos2) / maxf(dt, 0.001), 4.5, 14.0)
				_act1_prev_hq_pos2 = _scratch_hq_pos2
				var stern_xz := Vector2(_scratch_hq_pos2.x, _scratch_hq_pos2.y + 33.2)
				wake_n.call("update_trail", dt, stern_xz, Vector2(0.0, -1.0), Vector2(1.0, 0.0), wake_spd, 0.0, 0.85, true)


func _release_hq571_from_act1() -> void:
	# Clear cinematic Act 1 CurvedWakeTrail cleanly until stop_cinematic() restores original snapshot
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		var wake_n: Variant = _surface_fleet.get("_hq561_wake")
		if wake_n != null and is_instance_valid(wake_n):
			if wake_n.has_method("clear_trail"):
				wake_n.call("clear_trail")
			elif wake_n is Node3D:
				(wake_n as Node3D).visible = false


# ==============================================================================
# LIVE WORLD STAGING HELPERS (ACTS 5, 6, 7, 9)
# ==============================================================================

func _tick_act5a_rotodome_spin(dt: float) -> void:
	if _c295_aewc == null or not is_instance_valid(_c295_aewc):
		return
	var dome_v: Variant = _c295_aewc.get("_rotodome_pivot")
	if dome_v is Node3D and is_instance_valid(dome_v):
		(dome_v as Node3D).rotation.y = wrapf((dome_v as Node3D).rotation.y + dt * 1.85, 0.0, TAU)


func _ensure_uav01_airborne_for_act5() -> void:
	if _airfield_uav == null or not is_instance_valid(_airfield_uav):
		return
	_airfield_uav.set("_post_manual_patrol_timer", 22.0)
	if _airfield_uav.has_method("sync_uav01_state_immediate"):
		_airfield_uav.call("sync_uav01_state_immediate")


func _trigger_act6b_bunker_adiz_drill() -> void:
	if _c4isr_network == null or not is_instance_valid(_c4isr_network):
		return
	_cinematic_adiz_triggered = true
	var tid := ""
	if _c4isr_network.has_method("trigger_adiz_drill"):
		var res_v: Variant = _c4isr_network.call("trigger_adiz_drill", "BOGEY-AIR", false)
		if res_v is Dictionary:
			tid = str((res_v as Dictionary).get("track_id", ""))
	if not tid.is_empty():
		_cinematic_adiz_track_id = tid
		if _c4isr_network.has_method("mark_track_cinematic"):
			_c4isr_network.call("mark_track_cinematic", tid)
	if _c4isr_network.has_method("classify_track_at_bunker"):
		_c4isr_network.call("classify_track_at_bunker", tid, "HOSTILE")


func _trigger_act6c_radar_pre_elevate() -> void:
	# Silently start raising S-400 & Bastion-P launchers during 6C so they are vertical at 90 deg for Act 7A!
	if _marine_base != null and is_instance_valid(_marine_base) and _marine_base.has_method("set_site_combat_override"):
		_marine_base.call("set_site_combat_override", "s400_nw", true)
		_marine_base.call("set_site_combat_override", "s400_ne", true)
		_marine_base.call("set_site_combat_override", "bastion_se", true)
	if _c4isr_network != null and is_instance_valid(_c4isr_network) and _c4isr_network.has_method("boost_ground_radar_scan"):
		_cinematic_adiz_triggered = true
		_c4isr_network.call("boost_ground_radar_scan", 30.0)


func _trigger_act6c_push_hq_packet() -> void:
	if _c4isr_network == null or not is_instance_valid(_c4isr_network):
		return
	_cinematic_adiz_triggered = true
	if _c4isr_network.has_method("push_intel_packet_to_hq"):
		var pkt_res_v: Variant = _c4isr_network.call("push_intel_packet_to_hq", _cinematic_adiz_track_id, false, true)
		if pkt_res_v is Dictionary:
			var pr := pkt_res_v as Dictionary
			var pkt_tid := str(pr.get("track_id", ""))
			if not pkt_tid.is_empty() and (bool(pr.get("auto_spawned", false)) or pkt_tid == _cinematic_adiz_track_id):
				_cinematic_adiz_track_id = pkt_tid
				if _c4isr_network.has_method("mark_track_cinematic"):
					_c4isr_network.call("mark_track_cinematic", pkt_tid)


func _prepare_act7_missile_launchers(is_jump: bool) -> void:
	_s400_demo_fired = false
	if _marine_base != null and is_instance_valid(_marine_base):
		if _marine_base.has_method("set_site_combat_override"):
			_marine_base.call("set_site_combat_override", "s400_nw", true)
			_marine_base.call("set_site_combat_override", "s400_ne", true)
			_marine_base.call("set_site_combat_override", "bastion_se", true)
		if is_jump:
			# Start near 80 deg when jumping directly to Act 7 so launchers finish locking to 90 deg dramatically
			var elev_v: Variant = _marine_base.get("_site_elev_deg")
			if elev_v is Dictionary:
				var ed := elev_v as Dictionary
				ed["s400_nw"] = maxf(float(ed.get("s400_nw", 0.0)), 80.0)
				ed["s400_ne"] = maxf(float(ed.get("s400_ne", 0.0)), 80.0)
				ed["bastion_se"] = maxf(float(ed.get("bastion_se", 0.0)), 80.0)


func _trigger_act7_s400_cold_launch() -> void:
	_s400_demo_fired = true
	if _missile_sim == null or not is_instance_valid(_missile_sim):
		return
	_cinematic_missile_triggered = true
	if _missile_sim.has_method("assign_c4isr_air_target"):
		_missile_sim.call("assign_c4isr_air_target", Vector3(-160.0, 220.0, -1080.0), 90.0, "ADIZ-DRILL", true)
	if _missile_sim.has_method("fire_s400"):
		_missile_sim.call("fire_s400", "s400_nw")


func _cleanup_cinematic_demos() -> void:
	if _cinematic_missile_triggered:
		_cinematic_missile_triggered = false
		if _missile_sim != null and is_instance_valid(_missile_sim) and _missile_sim.has_method("reset_active_engagements"):
			_missile_sim.call("reset_active_engagements", true)
	if _cinematic_adiz_triggered:
		_cinematic_adiz_triggered = false
		_cinematic_adiz_track_id = ""
		if _c4isr_network != null and is_instance_valid(_c4isr_network) and _c4isr_network.has_method("clear_cinematic_tracks"):
			_c4isr_network.call("clear_cinematic_tracks")
	if _marine_base != null and is_instance_valid(_marine_base):
		if _marine_base.has_method("set_site_combat_override"):
			_marine_base.call("set_site_combat_override", "s400_nw", false)
			_marine_base.call("set_site_combat_override", "s400_ne", false)
			_marine_base.call("set_site_combat_override", "bastion_se", false)
		_marine_base.set("_manual_alert_remaining", 0.0)


# ==============================================================================
# INTERIOR & CAMERA ISOLATION HELPERS
# ==============================================================================

func _ensure_camera() -> void:
	if _camera != null and is_instance_valid(_camera):
		return
	_camera = Camera3D.new()
	_camera.name = "CinematicDirectorCamera"
	_camera.near = 0.25
	_camera.far = 6500.0
	_camera.fov = 50.0
	_camera.cull_mask = 1
	_camera.current = false
	add_child(_camera)


func _ensure_interior_state(desired_id: String) -> void:
	if InteriorManager == null:
		return
	if InteriorManager.is_transitioning:
		return

	var cur_inside: bool = InteriorManager.is_inside_interior
	var cur_id: String = InteriorManager.current_building_id

	if desired_id.is_empty():
		if cur_inside:
			InteriorManager.suppress_next_exit_autosave = true
			InteriorManager.exit_to_island(true)
			InteriorManager.suppress_next_exit_autosave = false
	else:
		if cur_inside and cur_id == desired_id:
			return
		if cur_inside:
			InteriorManager.transfer_to_interior(desired_id, true)
		else:
			InteriorManager.enter_building(desired_id, true)


func _enforce_director_camera(is_interior: bool) -> void:
	_ensure_camera()
	if _player != null and is_instance_valid(_player):
		_player.visible = false
		var pcam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if pcam != null:
			pcam.current = false

	if is_interior and InteriorManager != null and InteriorManager.is_live_layer_isolation_active():
		_camera.cull_mask = 2
		var room: Node = InteriorManager.current_room
		if room != null and is_instance_valid(room) and room.has_method("get_camera_environment"):
			_camera.environment = room.call("get_camera_environment") as Environment
		else:
			_camera.environment = null
	else:
		_camera.cull_mask = 1
		_camera.environment = null

	_camera.near = 0.25
	_camera.far = 6500.0
	_camera.current = true
	_camera.make_current()


func _hide_door_threshold_markers() -> void:
	if _main_world == null or not is_instance_valid(_main_world):
		return
	var dm_v: Variant = _main_world.get("_door_markers_mm")
	if dm_v is Node3D and is_instance_valid(dm_v):
		(dm_v as Node3D).visible = false


func _set_cinematic_atmosphere(hour: float, weather_name: String, wave_lvl: int) -> void:
	if GameState == null:
		return
	var w_norm := weather_name.to_lower()
	var target_beaufort := 3
	match w_norm:
		"storm":
			target_beaufort = clampi(maxi(10, wave_lvl * 2), 0, 12)
		"rain":
			target_beaufort = clampi(maxi(6, wave_lvl * 2), 0, 12)
		_:
			if wave_lvl <= 0:
				target_beaufort = 1
			elif wave_lvl == 1:
				target_beaufort = 3
			elif wave_lvl == 2:
				target_beaufort = 4
			else:
				target_beaufort = clampi(wave_lvl * 2, 0, 12)

	GameState.set_time_hours(hour)
	GameState.wave_override_enabled = false
	GameState.set_weather(w_norm, true)
	# Update Beaufort wind & auto-derived wave height WITHOUT touching user://truongsa_settings.json!
	GameState.set_wind_beaufort_level(target_beaufort, true, false)
	if OceanPhysics != null and OceanPhysics.has_method("snap_wind_to_target"):
		OceanPhysics.snap_wind_to_target()

	if _main_world != null and is_instance_valid(_main_world) and _main_world.has_method("_sync_atmosphere"):
		_main_world.call("_sync_atmosphere", true)


# ==============================================================================
# NON-DESTRUCTIVE SNAPSHOT & LOSSLESS RESTORE
# ==============================================================================

func _capture_world_snapshot() -> void:
	_has_snapshot = true

	# 1. GameState
	if GameState != null:
		_snap_time_of_day = GameState.time_of_day
		_snap_weather = GameState.weather
		_snap_wave_scale_level = GameState.wave_scale_level
		_snap_wind_beaufort_level = GameState.wind_beaufort_level
		_snap_wind_from_deg = GameState._target_wind_from_deg
		_snap_wave_override_enabled = GameState.wave_override_enabled
		_snap_wind_auto_boosted_from = GameState.get_wind_auto_boosted_from()
		_snap_time_paused = GameState.time_paused
		_snap_time_speed = GameState.time_speed_minutes_per_sec

	# 2. Active camera & Player
	var vp := get_viewport()
	if vp != null:
		var active_cam := vp.get_camera_3d()
		_snap_prev_camera = active_cam if (active_cam != null and active_cam != _camera) else null
	else:
		_snap_prev_camera = null

	if _player != null and is_instance_valid(_player):
		_snap_player_active = bool(_player.call("is_player_active")) if _player.has_method("is_player_active") else true
		_snap_player_visible = _player.visible
		_snap_player_pos = _player.global_position
		_snap_player_yaw = _player.rotation.y

	# 3. InteriorManager (preserve saved_exterior_pos/yaw so submarine_interior at sea restores losslessly!)
	if InteriorManager != null:
		_snap_was_inside_interior = InteriorManager.is_inside_interior
		_snap_interior_building_id = InteriorManager.current_building_id
		_snap_interior_ext_pos = InteriorManager.saved_exterior_pos
		_snap_interior_ext_yaw = InteriorManager.saved_exterior_yaw
	else:
		_snap_was_inside_interior = false
		_snap_interior_building_id = ""
	if GameState != null:
		_snap_radar_long_scan = float(GameState.get("radar_long_scan_timer"))

	# 4. SurfaceFleet HQ-571
	_snap_fleet_valid = (_surface_fleet != null and is_instance_valid(_surface_fleet))
	if _snap_fleet_valid:
		_snap_fleet_processing = _surface_fleet.is_processing()
		_snap_hq_phase = str(_surface_fleet.get("_hq561_phase"))
		_snap_hq_pos = _surface_fleet.get("_hq561_pos") as Vector2
		_snap_hq_last_pos = _surface_fleet.get("_hq561_last_pos") as Vector2
		_snap_hq_yaw = float(_surface_fleet.get("_hq561_yaw"))
		_snap_hq_speed = float(_surface_fleet.get("_hq561_speed"))
		_snap_hq_buoy = float(_surface_fleet.get("_hq561_buoyancy_blend"))
		_snap_hq_gangway = float(_surface_fleet.get("_hq561_gangway_deploy"))
		_snap_hq_urgent = float(_surface_fleet.get("_hq561_urgent_timer"))
		_snap_hq_last_clock = float(_surface_fleet.get("_last_clock_h"))
		_snap_hq_patrol_ang = float(_surface_fleet.get("_offshore_patrol_angle"))
		_snap_hq_has_leg0 = bool(_surface_fleet.get("_approach_has_leg0"))
		_snap_hq_on_leg1 = bool(_surface_fleet.get("_approach_on_leg1"))
		_snap_hq_app_dist = float(_surface_fleet.get("_approach_dist"))
		_snap_hq_dep_stage = int(_surface_fleet.get("_depart_stage"))
		_snap_hq_dep_stow = float(_surface_fleet.get("_depart_stow_timer"))
		_snap_hq_dep_dist = float(_surface_fleet.get("_depart_dist"))
		var r_n := _get_hq571_root_node()
		if r_n != null:
			_snap_hq_root_pos = r_n.position
			_snap_hq_root_rot = r_n.rotation
		var h_n := _get_hq571_hull_node()
		if h_n != null:
			_snap_hq_hull_rot = h_n.rotation

	# 5. Aviation & UAV daily shift suppression (so Act 4/5 time jumps don't trigger unexpected auto sorties)
	var cur_day: int = GameState.day_count if GameState != null else 1
	if _c295_transport != null and is_instance_valid(_c295_transport):
		_snap_c295m_morn_day = int(_c295_transport.get("_last_morning_sortie_day"))
		_snap_c295m_aft_day = int(_c295_transport.get("_last_afternoon_sortie_day"))
		_c295_transport.set("_last_morning_sortie_day", cur_day)
		_c295_transport.set("_last_afternoon_sortie_day", cur_day)
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		_snap_aewc_shift1_day = int(_c295_aewc.get("_last_shift1_day"))
		_snap_aewc_shift2_day = int(_c295_aewc.get("_last_shift2_day"))
		_c295_aewc.set("_last_shift1_day", cur_day)
		_c295_aewc.set("_last_shift2_day", cur_day)
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		_snap_dk1_morn_day = int(_dk1_heli.get("_last_morning_sortie_day"))
		_snap_dk1_aft_day = int(_dk1_heli.get("_last_afternoon_sortie_day"))
		_dk1_heli.set("_last_morning_sortie_day", cur_day)
		_dk1_heli.set("_last_afternoon_sortie_day", cur_day)
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		_snap_uav_post_timer = float(_airfield_uav.get("_post_manual_patrol_timer"))

	# 6. MarineBaseAndDefense & IslandCommandManager
	_snap_marine_valid = (_marine_base != null and is_instance_valid(_marine_base))
	if _snap_marine_valid:
		_snap_marine_manual_alert = float(_marine_base.get("_manual_alert_remaining"))
		_snap_marine_alert_src = str(_marine_base.get("_alert_source"))
		_snap_marine_alert_active = bool(_marine_base.get("_alert_active"))
		var ov_v: Variant = _marine_base.get("_site_overrides")
		if ov_v is Dictionary:
			var ov := ov_v as Dictionary
			_snap_ov_s400_nw = bool(ov.get("s400_nw", false))
			_snap_ov_s400_ne = bool(ov.get("s400_ne", false))
			_snap_ov_bastion = bool(ov.get("bastion_se", false))
		var el_v: Variant = _marine_base.get("_site_elev_deg")
		if el_v is Dictionary:
			var el := el_v as Dictionary
			_snap_el_s400_nw = float(el.get("s400_nw", 0.0))
			_snap_el_s400_ne = float(el.get("s400_ne", 0.0))
			_snap_el_bastion = float(el.get("bastion_se", 0.0))

	if IslandCommandManager != null:
		_snap_garrison_order = IslandCommandManager.active_garrison_order
		_snap_garrison_timer = IslandCommandManager.active_garrison_timer

	if _dk1_platform != null and is_instance_valid(_dk1_platform):
		_snap_dk1_visible = _dk1_platform.visible

	# 7. CommanderJeep UAZ-469 snapshot & freeze so trucks / cinematic transitions never displace or hide it!
	_snap_jeep_valid = (_commander_jeep != null and is_instance_valid(_commander_jeep))
	if _snap_jeep_valid:
		var jx := _commander_jeep.global_transform
		if jx.is_finite():
			_snap_jeep_transform = jx
		else:
			_snap_jeep_transform = Transform3D(Basis.from_euler(Vector3(0.0, CommanderJeep.SPAWN_YAW, 0.0)), CommanderJeep.SPAWN_POS)
		if _commander_jeep.has_method("cancel_orderly") and not (_commander_jeep.has_method("is_player_controlling") and bool(_commander_jeep.call("is_player_controlling"))):
			_commander_jeep.call("cancel_orderly")
		if _commander_jeep is RigidBody3D:
			var jrb := _commander_jeep as RigidBody3D
			jrb.linear_velocity = Vector3.ZERO
			jrb.angular_velocity = Vector3.ZERO
			jrb.freeze = true


func _restore_world_snapshot() -> void:
	if not _has_snapshot:
		return
	_has_snapshot = false

	var mid_transition := (InteriorManager != null and InteriorManager.is_transitioning)

	# 1. Exit any cinematic interior cleanly first (or defer if mid-InteriorManager transition!)
	if not mid_transition:
		_ensure_interior_state("")

	# 2. Release cinematic camera
	if _camera != null and is_instance_valid(_camera):
		_camera.current = false
		_camera.environment = null
		_camera.cull_mask = 1

	# 3. Restore GameState (zero settings disk write!)
	if GameState != null:
		GameState.time_paused = _snap_time_paused
		GameState.time_speed_minutes_per_sec = _snap_time_speed
		GameState.set_time_hours(_snap_time_of_day)
		GameState.set_weather(_snap_weather, true)
		GameState.wave_override_enabled = _snap_wave_override_enabled
		GameState.set_wind_from_deg(_snap_wind_from_deg, true, false)
		GameState.set_wind_beaufort_level(_snap_wind_beaufort_level, true, false)
		if _snap_wave_override_enabled:
			var prev_loading: bool = bool(GameState.get("_loading_settings"))
			GameState.set("_loading_settings", true)
			GameState.set_wave_scale_level(_snap_wave_scale_level, true, true)
			GameState.set("_loading_settings", prev_loading)
		GameState.set_wind_auto_boosted_from(_snap_wind_auto_boosted_from)
		if OceanPhysics != null and OceanPhysics.has_method("snap_wind_to_target"):
			OceanPhysics.snap_wind_to_target()

	# 4. Restore SurfaceFleet HQ-571 losslessly
	if _snap_fleet_valid and _surface_fleet != null and is_instance_valid(_surface_fleet):
		_surface_fleet.set("_hq561_phase", _snap_hq_phase)
		_surface_fleet.set("_hq561_pos", _snap_hq_pos)
		_surface_fleet.set("_hq561_last_pos", _snap_hq_last_pos)
		_surface_fleet.set("_hq561_yaw", _snap_hq_yaw)
		_surface_fleet.set("_hq561_speed", _snap_hq_speed)
		_surface_fleet.set("_hq561_buoyancy_blend", _snap_hq_buoy)
		_surface_fleet.set("_hq561_gangway_deploy", _snap_hq_gangway)
		_surface_fleet.set("_hq561_urgent_timer", _snap_hq_urgent)
		_surface_fleet.set("_last_clock_h", _snap_time_of_day)
		_surface_fleet.set("_offshore_patrol_angle", _snap_hq_patrol_ang)
		_surface_fleet.set("_approach_has_leg0", _snap_hq_has_leg0)
		_surface_fleet.set("_approach_on_leg1", _snap_hq_on_leg1)
		_surface_fleet.set("_approach_dist", _snap_hq_app_dist)
		_surface_fleet.set("_depart_stage", _snap_hq_dep_stage)
		_surface_fleet.set("_depart_stow_timer", _snap_hq_dep_stow)
		_surface_fleet.set("_depart_dist", _snap_hq_dep_dist)
		var r_n := _get_hq571_root_node()
		if r_n != null:
			r_n.position = _snap_hq_root_pos
			r_n.rotation = _snap_hq_root_rot
		var h_n := _get_hq571_hull_node()
		if h_n != null:
			h_n.rotation = _snap_hq_hull_rot
		var is_berthed_snap := (_snap_hq_phase == "berthed")
		var ropes_v: Variant = _surface_fleet.get("_hq561_mooring_lines")
		if ropes_v is Node3D and is_instance_valid(ropes_v):
			(ropes_v as Node3D).visible = is_berthed_snap
		var gw_v: Variant = _surface_fleet.get("_hq561_gangway")
		if gw_v is Node3D and is_instance_valid(gw_v):
			(gw_v as Node3D).visible = (_snap_hq_gangway > 0.01)
		var wake_v: Variant = _surface_fleet.get("_hq561_wake")
		if wake_v != null and is_instance_valid(wake_v):
			if wake_v.has_method("clear_trail"):
				wake_v.call("clear_trail")
			elif wake_v is Node3D and is_berthed_snap:
				(wake_v as Node3D).visible = false
		_surface_fleet.set_process(_snap_fleet_processing)

	# 5. Restore Aviation & UAV timers
	if _c295_transport != null and is_instance_valid(_c295_transport):
		_c295_transport.set("_last_morning_sortie_day", _snap_c295m_morn_day)
		_c295_transport.set("_last_afternoon_sortie_day", _snap_c295m_aft_day)
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		_c295_aewc.set("_last_shift1_day", _snap_aewc_shift1_day)
		_c295_aewc.set("_last_shift2_day", _snap_aewc_shift2_day)
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		_dk1_heli.set("_last_morning_sortie_day", _snap_dk1_morn_day)
		_dk1_heli.set("_last_afternoon_sortie_day", _snap_dk1_aft_day)
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		if _airfield_uav.has_method("sync_uav01_state_immediate"):
			_airfield_uav.call("sync_uav01_state_immediate")
		# Restore post-manual patrol timer AFTER sync_uav01_state_immediate (which zeroes it on force_snap)
		_airfield_uav.set("_post_manual_patrol_timer", _snap_uav_post_timer)
	if GameState != null:
		GameState.set("radar_long_scan_timer", _snap_radar_long_scan)

	# 6. Restore MarineBaseAndDefense & IslandCommandManager
	if _snap_marine_valid and _marine_base != null and is_instance_valid(_marine_base):
		_marine_base.set("_manual_alert_remaining", _snap_marine_manual_alert)
		_marine_base.set("_alert_source", _snap_marine_alert_src)
		_marine_base.set("_alert_active", _snap_marine_alert_active)
		if _marine_base.has_method("set_site_combat_override"):
			_marine_base.call("set_site_combat_override", "s400_nw", _snap_ov_s400_nw)
			_marine_base.call("set_site_combat_override", "s400_ne", _snap_ov_s400_ne)
			_marine_base.call("set_site_combat_override", "bastion_se", _snap_ov_bastion)
		var el_v: Variant = _marine_base.get("_site_elev_deg")
		if el_v is Dictionary:
			var el := el_v as Dictionary
			el["s400_nw"] = _snap_el_s400_nw
			el["s400_ne"] = _snap_el_s400_ne
			el["bastion_se"] = _snap_el_bastion
		if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_combat_alert_active"):
			_living_ai.call("set_combat_alert_active", _snap_marine_alert_active)
		if _airfield_expansion != null and is_instance_valid(_airfield_expansion) and _airfield_expansion.has_method("set_alert_mode"):
			_airfield_expansion.call("set_alert_mode", _snap_marine_alert_active)
		if _aewc_bunker_exterior != null and is_instance_valid(_aewc_bunker_exterior) and _aewc_bunker_exterior.has_method("set_alert_mode"):
			_aewc_bunker_exterior.call("set_alert_mode", _snap_marine_alert_active)

	if IslandCommandManager != null and IslandCommandManager.has_method("restore_garrison_order"):
		if _snap_garrison_order != IslandCommandManager.active_garrison_order:
			IslandCommandManager.call("restore_garrison_order", _snap_garrison_order, _snap_garrison_timer)

	if _dk1_platform != null and is_instance_valid(_dk1_platform):
		_dk1_platform.visible = _snap_dk1_visible

	# 7. Restore LivingIslandAI to exact original hour
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("apply_schedule_for_hour"):
		_living_ai.call("apply_schedule_for_hour", _snap_time_of_day, true)

	# 7B. Restore CommanderJeep UAZ-469 transform, visibility & unfreeze cleanly (BEFORE any interior re-entry!)
	if _snap_jeep_valid and _commander_jeep != null and is_instance_valid(_commander_jeep):
		var restore_xform := _snap_jeep_transform
		if not restore_xform.is_finite():
			restore_xform = Transform3D(Basis.from_euler(Vector3(0.0, CommanderJeep.SPAWN_YAW, 0.0)), CommanderJeep.SPAWN_POS)
		if _commander_jeep is RigidBody3D:
			var jrb := _commander_jeep as RigidBody3D
			jrb.freeze = false
			jrb.sleeping = false
			jrb.linear_velocity = Vector3.ZERO
			jrb.angular_velocity = Vector3.ZERO
		_commander_jeep.global_transform = restore_xform
		_commander_jeep.visible = true
	_snap_jeep_valid = false

	# 8. Restore original Interior (if player was indoors) & Player transform/visibility/camera
	# If stop_cinematic() occurred mid-InteriorManager transition, defer interior + player restore cleanly until transition ends!
	if mid_transition or (InteriorManager != null and InteriorManager.is_transitioning):
		_pending_interior_restore = true
		_pending_restore_token = _session_token
		_pending_restore_target_id = _snap_interior_building_id if _snap_was_inside_interior else ""
		_pending_restore_ext_pos = _snap_interior_ext_pos
		_pending_restore_ext_yaw = _snap_interior_ext_yaw
		_pending_restore_player_pos = _snap_player_pos
		_pending_restore_player_yaw = _snap_player_yaw
		_pending_restore_player_active = _snap_player_active
		_pending_restore_player_visible = _snap_player_visible
		_pending_restore_prev_cam = _snap_prev_camera
		_snap_prev_camera = null
		return

	_finalize_interior_and_player_restore(
		_snap_interior_building_id if _snap_was_inside_interior else "",
		_snap_interior_ext_pos,
		_snap_interior_ext_yaw,
		_snap_player_pos,
		_snap_player_yaw,
		_snap_player_active,
		_snap_player_visible,
		_snap_prev_camera
	)
	_snap_prev_camera = null


func _complete_pending_interior_restore() -> void:
	if not _pending_interior_restore:
		return
	var tok := _pending_restore_token
	var target_id := _pending_restore_target_id
	var ext_pos := _pending_restore_ext_pos
	var ext_yaw := _pending_restore_ext_yaw
	var p_pos := _pending_restore_player_pos
	var p_yaw := _pending_restore_player_yaw
	var p_act := _pending_restore_player_active
	var p_vis := _pending_restore_player_visible
	var p_cam := _pending_restore_prev_cam
	_pending_interior_restore = false
	_pending_restore_prev_cam = null
	if tok != _session_token:
		return
	_ensure_interior_state("")
	_finalize_interior_and_player_restore(target_id, ext_pos, ext_yaw, p_pos, p_yaw, p_act, p_vis, p_cam)


func _finalize_interior_and_player_restore(
	target_interior_id: String,
	ext_pos: Vector3,
	ext_yaw: float,
	player_pos: Vector3,
	player_yaw: float,
	player_active: bool,
	player_visible: bool,
	prev_cam: Camera3D
) -> void:
	if not target_interior_id.is_empty():
		_ensure_interior_state(target_interior_id)
		if InteriorManager != null:
			InteriorManager.saved_exterior_pos = ext_pos
			InteriorManager.saved_exterior_yaw = ext_yaw

	if _player != null and is_instance_valid(_player):
		if _player.has_method("teleport_to"):
			_player.call("teleport_to", player_pos, player_yaw)
		else:
			_player.global_position = player_pos
			_player.rotation.y = player_yaw
		if _player.has_method("set_player_active"):
			_player.call("set_player_active", player_active)
		_player.visible = player_visible

	if not player_active and prev_cam != null and is_instance_valid(prev_cam):
		prev_cam.current = true
		prev_cam.make_current()

	# 9. Sync atmosphere & far-island detail culling cleanly
	if _main_world != null and is_instance_valid(_main_world):
		if _main_world.has_method("_sync_atmosphere"):
			_main_world.call("_sync_atmosphere", true)
		if _main_world.has_method("_sync_far_island_detail_culling"):
			_main_world.call("_sync_far_island_detail_culling")


# ==============================================================================
# SUBTITLE & AUDIO HELPERS
# ==============================================================================

func _sync_subtitle_for_elapsed(t_sec: float) -> void:
	var found_idx := -1
	for i: int in range(_subtitles.size()):
		var sub: Dictionary = _subtitles[i]
		if t_sec >= float(sub["start"]) and t_sec < float(sub["end"]):
			found_idx = i
			break

	if found_idx == _current_subtitle_idx:
		return
	_current_subtitle_idx = found_idx
	if found_idx < 0:
		subtitle_changed.emit("", "", "", false)
	else:
		var s: Dictionary = _subtitles[found_idx]
		var spk: String = str(s["speaker"])
		var role: String = str(s["role"])
		var line: String = str(s["line"])
		var is_mil: bool = bool(s["is_military"])
		subtitle_changed.emit(spk, role, line, is_mil)
		_audio_play_dialogue_chime(is_mil)


func _audio_start_score(movement_idx: int) -> void:
	if AudioManager != null and AudioManager.has_method("start_cinematic_score"):
		AudioManager.call("start_cinematic_score", movement_idx)


func _audio_switch_movement(movement_idx: int) -> void:
	if AudioManager != null and AudioManager.has_method("switch_cinematic_movement"):
		AudioManager.call("switch_cinematic_movement", movement_idx)


func _audio_stop_score(fade_sec: float) -> void:
	if AudioManager != null and AudioManager.has_method("stop_cinematic_score"):
		AudioManager.call("stop_cinematic_score", fade_sec)


func _audio_set_paused(paused_flag: bool) -> void:
	if AudioManager != null and AudioManager.has_method("set_cinematic_score_paused"):
		AudioManager.call("set_cinematic_score_paused", paused_flag)


func _audio_play_dialogue_chime(is_military: bool) -> void:
	if AudioManager != null and AudioManager.has_method("play_cinematic_dialogue_chime"):
		AudioManager.call("play_cinematic_dialogue_chime", is_military)


func _audio_play_stinger(stinger_id: String) -> void:
	if AudioManager != null and AudioManager.has_method("play_cinematic_stinger"):
		AudioManager.call("play_cinematic_stinger", stinger_id)


# ==============================================================================
# MATH & SHADOW UTILITIES
# ==============================================================================

static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(edge1 - edge0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _apply_easing(u: float, ease_kind: int) -> float:
	var t := clampf(u, 0.0, 1.0)
	match ease_kind:
		1: # Smoothstep
			return t * t * (3.0 - 2.0 * t)
		2: # Cubic ease-out (heroic ascent / reveal)
			var inv := 1.0 - t
			return 1.0 - inv * inv * inv
		3: # Cubic ease-in-out (majestic crane / orbit)
			return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5
		_: # Linear steady tracking
			return t


static func _force_shadows_off_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_force_shadows_off_recursive(c)


# ==============================================================================
# PRE-ALLOCATED 12 ACTS, 29 CAMERA SEGMENTS, SUBTITLES & STINGERS (180.0s)
# ==============================================================================

func _init_timeline_data() -> void:
	_act_boundaries = PackedFloat32Array([
		0.0,    # Act 1 (05:45)
		16.0,   # Act 2 (06:30)
		30.0,   # Act 3 (06:45)
		44.0,   # Act 4 (08:30)
		62.0,   # Act 5 (09:30)
		78.0,   # Act 6 (10:30)
		96.0,   # Act 7 (14:00)
		114.0,  # Act 8 (15:00)
		134.0,  # Act 9 (14:30)
		150.0,  # Act 10 (16:45)
		164.0,  # Act 11 (19:30)
		173.0,  # Act 12 (20:00)
	])

	_acts = [
		{
			"idx": 1, "start": 0.0, "end": 16.0, "time_label": "06:08",
			"title": "Bình Minh Trên Con Tàu HQ-571", "location": "Vùng Biển Nam Trường Sa -> Cảng Đất Liền",
			"hour": 6.14, "weather": "calm", "wave_level": 2, "music_movement": 1, "snap_ai_schedule": false,
		},
		{
			"idx": 2, "start": 16.0, "end": 30.0, "time_label": "06:30",
			"title": "Nhịp Sống Sớm Mai Đảo Tiền Tiêu", "location": "Vườn Tăng Gia Trường Sa & Nhà Công Vụ Chỉ Huy Trưởng",
			"hour": 6.50, "ai_hour": 6.08, "weather": "calm", "wave_level": 2, "music_movement": 1, "snap_ai_schedule": true,
		},
		{
			"idx": 3, "start": 30.0, "end": 44.0, "time_label": "06:45",
			"title": "Thiêng Liêng Cột Mốc Chủ Quyền", "location": "Quảng Trường Trung Tâm & Sở Chỉ Huy",
			"hour": 6.75, "weather": "calm", "wave_level": 2, "music_movement": 1, "snap_ai_schedule": false,
		},
		{
			"idx": 4, "start": 44.0, "end": 62.0, "time_label": "08:30",
			"title": "Cảng Hàng Không Lưỡng Dụng 09/27", "location": "Đường Băng 09/27 · Nhà Ga · Đài ATC",
			"hour": 8.50, "weather": "calm", "wave_level": 2, "music_movement": 2, "snap_ai_schedule": false,
		},
		{
			"idx": 5, "start": 62.0, "end": 78.0, "time_label": "09:30",
			"title": "Mắt Thần Canh Trời Biển Đông", "location": "Nhà Vòm S2 AEW&C · Tiểu Đoàn UAV",
			"hour": 9.50, "weather": "calm", "wave_level": 2, "music_movement": 2, "snap_ai_schedule": false,
		},
		{
			"idx": 6, "start": 78.0, "end": 96.0, "time_label": "10:30",
			"title": "Bộ Não C4ISR Liên Kết Toàn Đảo", "location": "Hầm P5 -> Trạm Radar -> Sở Chỉ Huy HQ",
			"hour": 10.50, "weather": "calm", "wave_level": 2, "music_movement": 2, "snap_ai_schedule": false,
		},
		{
			"idx": 7, "start": 96.0, "end": 114.0, "time_label": "14:00",
			"title": "Lá Chắn Thép & Lữ Đoàn HQĐB 147", "location": "Trận Địa S-400 · Bastion-P · Lữ Đoàn 147",
			"hour": 13.80, "weather": "calm", "wave_level": 2, "music_movement": 3, "snap_ai_schedule": false,
		},
		{
			"idx": 8, "start": 114.0, "end": 134.0, "time_label": "15:00",
			"title": "Hạm Đội Biển Đông & Nhà Giàn DK1/15", "location": "Quân Cảng Trường Sa -> Nhà Giàn DK1/15",
			"hour": 15.00, "weather": "calm", "wave_level": 2, "music_movement": 3, "snap_ai_schedule": false,
		},
		{
			"idx": 9, "start": 134.0, "end": 150.0, "time_label": "14:30",
			"title": "Hơi Ấm Quân Dân & Tiếng Chuông Chùa Đảo", "location": "Trường Tiểu - Trung Học Trường Sa · Thị Trấn · Âu Tàu · Chùa Đảo",
			"hour": 14.52, "weather": "calm", "wave_level": 1, "music_movement": 4, "snap_ai_schedule": true,
		},
		{
			"idx": 10, "start": 150.0, "end": 164.0, "time_label": "16:45",
			"title": "Hoàng Hôn Rực Lửa Sân Bóng Chuyền", "location": "Sân Bóng Chuyền · Quán Nước & Nhà Văn Hóa · Đại Lộ Nam",
			"hour": 16.75, "weather": "calm", "wave_level": 1, "music_movement": 4, "snap_ai_schedule": true,
		},
		{
			"idx": 11, "start": 164.0, "end": 173.0, "time_label": "19:30",
			"title": "Đêm Trường Sa & Ngọn Hải Đăng Bất Tử", "location": "Đường Băng Đêm · Hải Đăng Mũi Đông Nam",
			"hour": 19.50, "weather": "calm", "wave_level": 1, "music_movement": 5, "snap_ai_schedule": false,
		},
		{
			"idx": 12, "start": 173.0, "end": 180.0, "time_label": "20:00",
			"title": "Trường Sa — Tổ Quốc Nơi Đầu Sóng", "location": "Quần Đảo Trường Sa · Việt Nam",
			"hour": 20.00, "weather": "calm", "wave_level": 1, "music_movement": 5, "snap_ai_schedule": false,
		},
	]

	_shots = [
		# --- ACT 1 (0..16s) ---
		{
			"tag": "1A", "start": 0.0, "end": 9.5, "mode": DynamicMode.HQ571_BOW, "interior_id": "",
			"pos_start": Vector3(-2.55, 7.22, -25.85), "pos_end": Vector3(-1.05, 7.45, -26.75),
			"look_start": Vector3(-0.35, 6.25, -68.0), "look_end": Vector3(0.45, 7.00, -78.0),
			"fov_start": 48.0, "fov_end": 45.0, "ease": 1, "sway": 0.22, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "1B", "start": 9.5, "end": 16.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-56.0, 12.0, 8.0), "pos_end": Vector3(-42.0, 15.5, -52.0),
			"look_start": Vector3(-56.0, 4.5, -38.0), "look_end": Vector3(-24.0, 5.8, -106.0),
			"fov_start": 50.0, "fov_end": 52.0, "ease": 1, "sway": 0.08, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 2 (16..30s) ---
		{
			"tag": "2A", "start": 16.0, "end": 23.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-201.5, 7.6, -224.0), "pos_end": Vector3(-169.0, 8.4, -226.0),
			"look_start": Vector3(-187.0, 3.2, -234.0), "look_end": Vector3(-184.0, 3.6, -236.0),
			"fov_start": 48.0, "fov_end": 46.0, "ease": 1, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "2B", "start": 23.0, "end": 30.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(92.0, 7.4, -144.0), "pos_end": Vector3(124.0, 8.2, -108.0),
			"look_start": Vector3(114.0, 4.4, -130.0), "look_end": Vector3(106.0, 3.4, -22.0),
			"fov_start": 50.0, "fov_end": 52.0, "ease": 1, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 3 (30..44s) ---
		{
			"tag": "3A", "start": 30.0, "end": 36.2, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-19.5, 4.8, -121.0), "pos_end": Vector3(21.5, 11.2, -126.0),
			"look_start": Vector3(0.0, 8.2, -138.0), "look_end": Vector3(0.0, 15.6, -155.0),
			"fov_start": 48.0, "fov_end": 46.0, "ease": 3, "sway": 0.05, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "3B-1", "start": 36.2, "end": 40.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-10.5, 4.6, -184.5), "pos_end": Vector3(7.5, 5.2, -191.5),
			"look_start": Vector3(0.0, 4.6, -206.0), "look_end": Vector3(0.0, 5.6, -210.0),
			"fov_start": 46.0, "fov_end": 44.0, "ease": 1, "sway": 0.05, "fade_in_dur": 0.0, "fade_out_lead": 0.32,
		},
		{
			"tag": "3B-2", "start": 40.0, "end": 44.0, "mode": DynamicMode.INTERIOR_LOCAL, "interior_id": "commander_office",
			"pos_start": Vector3(15.80, 2.10, 5.10), "pos_end": Vector3(19.15, 1.86, 3.15),
			"look_start": Vector3(18.40, 1.52, 0.55), "look_end": Vector3(18.40, 1.85, -1.85),
			"fov_start": 46.0, "fov_end": 42.0, "ease": 1, "sway": 0.03, "fade_in_dur": 0.34, "fade_out_lead": 0.32,
		},
		# --- ACT 4 (44..62s) ---
		{
			"tag": "4A", "start": 44.0, "end": 50.5, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-188.0, 19.0, -310.0), "pos_end": Vector3(38.0, 16.5, -296.0),
			"look_start": Vector3(-110.0, 4.0, -322.0), "look_end": Vector3(65.0, 5.5, -278.0),
			"fov_start": 54.0, "fov_end": 50.0, "ease": 1, "sway": 0.08, "fade_in_dur": 0.35, "fade_out_lead": 0.32,
		},
		{
			"tag": "4B", "start": 50.5, "end": 55.5, "mode": DynamicMode.INTERIOR_LOCAL, "interior_id": "air_terminal",
			"pos_start": Vector3(-3.80, 2.45, 3.60), "pos_end": Vector3(2.80, 2.65, 1.60),
			"look_start": Vector3(-0.30, 2.65, -4.35), "look_end": Vector3(0.20, 2.95, -4.35),
			"fov_start": 48.0, "fov_end": 44.0, "ease": 1, "sway": 0.03, "fade_in_dur": 0.34, "fade_out_lead": 0.32,
		},
		{
			"tag": "4C", "start": 55.5, "end": 62.0, "mode": DynamicMode.C295M_AND_ATC, "interior_id": "",
			"pos_start": Vector3(101.5, 5.4, -279.0), "pos_end": Vector3(60.0, 15.8, -286.0),
			"look_start": Vector3(90.0, 4.8, -294.5), "look_end": Vector3(46.0, 14.5, -274.0),
			"fov_start": 46.0, "fov_end": 48.0, "ease": 3, "sway": 0.08, "fade_in_dur": 0.35, "fade_out_lead": 0.0,
		},
		# --- ACT 5 (62..78s) ---
		{
			"tag": "5A", "start": 62.0, "end": 70.5, "mode": DynamicMode.C295_AEWC_SHELTER, "interior_id": "",
			"pos_start": Vector3(131.5, 5.2, -317.5), "pos_end": Vector3(154.5, 8.8, -317.5),
			"look_start": Vector3(142.0, 5.4, -296.5), "look_end": Vector3(142.0, 6.4, -296.0),
			"fov_start": 48.0, "fov_end": 46.0, "ease": 3, "sway": 0.10, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "5B", "start": 70.5, "end": 78.0, "mode": DynamicMode.UAV_CHASE, "interior_id": "",
			"pos_start": Vector3(-86.0, 13.5, -276.0), "pos_end": Vector3(-130.0, 18.0, -292.0),
			"look_start": Vector3(-116.0, 4.0, -292.0), "look_end": Vector3(-116.0, 4.8, -296.0),
			"fov_start": 52.0, "fov_end": 48.0, "ease": 1, "sway": 0.16, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 6 (78..96s) ---
		{
			"tag": "6A", "start": 78.0, "end": 83.2, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-36.0, 14.5, -352.0), "pos_end": Vector3(-20.0, 4.4, -359.5),
			"look_start": Vector3(-20.0, 10.2, -380.0), "look_end": Vector3(-20.0, 4.3, -367.5),
			"fov_start": 48.0, "fov_end": 44.0, "ease": 1, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.32,
		},
		{
			"tag": "6B", "start": 83.2, "end": 89.2, "mode": DynamicMode.INTERIOR_LOCAL, "interior_id": "aewc_bunker",
			"pos_start": Vector3(-3.20, 3.55, 4.90), "pos_end": Vector3(2.80, 2.75, 1.95),
			"look_start": Vector3(-0.40, 2.55, -6.80), "look_end": Vector3(0.40, 2.65, -7.10),
			"fov_start": 52.0, "fov_end": 48.0, "ease": 1, "sway": 0.04, "fade_in_dur": 0.34, "fade_out_lead": 0.32,
		},
		{
			"tag": "6C-1", "start": 89.2, "end": 92.4, "mode": DynamicMode.INTERIOR_LOCAL, "interior_id": "radar_ops",
			"pos_start": Vector3(-2.10, 2.25, 2.55), "pos_end": Vector3(2.10, 2.05, 1.95),
			"look_start": Vector3(-0.40, 1.55, -3.10), "look_end": Vector3(0.50, 1.65, -3.10),
			"fov_start": 50.0, "fov_end": 46.0, "ease": 1, "sway": 0.04, "fade_in_dur": 0.32, "fade_out_lead": 0.30,
		},
		{
			"tag": "6C-2", "start": 92.4, "end": 96.0, "mode": DynamicMode.INTERIOR_LOCAL, "interior_id": "hq_command",
			"pos_start": Vector3(-3.80, 2.95, 4.45), "pos_end": Vector3(3.20, 2.55, 2.85),
			"look_start": Vector3(-0.20, 1.48, -1.50), "look_end": Vector3(0.30, 2.25, -5.20),
			"fov_start": 50.0, "fov_end": 48.0, "ease": 1, "sway": 0.04, "fade_in_dur": 0.32, "fade_out_lead": 0.32,
		},
		# --- ACT 7 (96..114s) ---
		{
			"tag": "7A", "start": 96.0, "end": 104.5, "mode": DynamicMode.S400_LAUNCH, "interior_id": "",
			"pos_start": Vector3(-196.0, 6.4, -258.0), "pos_end": Vector3(-190.0, 12.2, -264.0),
			"look_start": Vector3(-223.0, 9.0, -281.0), "look_end": Vector3(-222.0, 18.5, -286.0),
			"fov_start": 50.0, "fov_end": 54.0, "ease": 2, "sway": 0.28, "fade_in_dur": 0.35, "fade_out_lead": 0.0,
		},
		{
			"tag": "7B", "start": 104.5, "end": 114.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(150.0, 7.5, -118.0), "pos_end": Vector3(208.0, 22.0, -196.0),
			"look_start": Vector3(171.0, 7.5, -134.0), "look_end": Vector3(188.0, 5.5, -208.0),
			"fov_start": 48.0, "fov_end": 52.0, "ease": 3, "sway": 0.14, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 8 (114..134s) ---
		{
			"tag": "8A", "start": 114.0, "end": 120.5, "mode": DynamicMode.KILO_CQ, "interior_id": "",
			"pos_start": Vector3(106.0, 5.4, 102.0), "pos_end": Vector3(114.0, 9.8, 30.0),
			"look_start": Vector3(133.5, 3.6, 68.0), "look_end": Vector3(135.5, 3.2, 52.0),
			"fov_start": 48.0, "fov_end": 50.0, "ease": 1, "sway": 0.16, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "8B", "start": 120.5, "end": 127.0, "mode": DynamicMode.CSB_DOCKYARD, "interior_id": "",
			"pos_start": Vector3(252.0, 5.6, 98.0), "pos_end": Vector3(268.0, 18.5, 22.0),
			"look_start": Vector3(236.5, 6.2, 66.0), "look_end": Vector3(262.0, 6.5, 54.0),
			"fov_start": 46.0, "fov_end": 52.0, "ease": 3, "sway": 0.14, "fade_in_dur": 0.0, "fade_out_lead": 0.28,
		},
		{
			"tag": "8C", "start": 127.0, "end": 134.0, "mode": DynamicMode.DK1_OFFSHORE, "interior_id": "",
			"pos_start": Vector3(1504.0, 16.5, 1358.0), "pos_end": Vector3(1606.0, 26.5, 1298.0),
			"look_start": Vector3(1555.0, 15.8, 1312.0), "look_end": Vector3(1555.0, 16.5, 1306.0),
			"fov_start": 48.0, "fov_end": 50.0, "ease": 1, "sway": 0.14, "fade_in_dur": 0.30, "fade_out_lead": 0.28,
		},
		# --- ACT 9 (134..150s) ---
		{
			"tag": "9A", "start": 134.0, "end": 139.2, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-162.0, 5.8, -222.0), "pos_end": Vector3(-124.0, 6.6, -225.0),
			"look_start": Vector3(-142.0, 4.2, -236.0), "look_end": Vector3(-142.0, 4.5, -236.0),
			"fov_start": 48.0, "fov_end": 46.0, "ease": 1, "sway": 0.05, "fade_in_dur": 0.30, "fade_out_lead": 0.0,
		},
		{
			"tag": "9B", "start": 139.2, "end": 144.4, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-188.0, 12.5, -104.0), "pos_end": Vector3(-106.0, 14.0, -206.0),
			"look_start": Vector3(-166.0, 4.2, -124.0), "look_end": Vector3(-124.0, 4.6, -184.0),
			"fov_start": 52.0, "fov_end": 50.0, "ease": 1, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "9C", "start": 144.4, "end": 150.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(100.5, 6.2, -174.0), "pos_end": Vector3(126.0, 9.8, -172.0),
			"look_start": Vector3(118.0, 6.5, -192.0), "look_end": Vector3(118.0, 7.2, -192.0),
			"fov_start": 48.0, "fov_end": 45.0, "ease": 3, "sway": 0.04, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 10 (150..164s) ---
		{
			"tag": "10A", "start": 150.0, "end": 157.5, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-254.0, 7.2, -188.0), "pos_end": Vector3(-206.0, 8.6, -187.5),
			"look_start": Vector3(-238.0, 3.8, -203.5), "look_end": Vector3(-219.5, 4.4, -210.0),
			"fov_start": 48.0, "fov_end": 46.0, "ease": 1, "sway": 0.10, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "10B", "start": 157.5, "end": 164.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-76.0, 4.8, -115.0), "pos_end": Vector3(28.0, 6.8, -116.0),
			"look_start": Vector3(-40.0, 3.6, -104.0), "look_end": Vector3(45.0, 3.4, -70.0),
			"fov_start": 52.0, "fov_end": 54.0, "ease": 1, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 11 (164..173s) ---
		{
			"tag": "11A", "start": 164.0, "end": 168.5, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(-145.0, 26.0, -290.0), "pos_end": Vector3(-42.0, 24.0, -238.0),
			"look_start": Vector3(-40.0, 4.0, -320.0), "look_end": Vector3(-10.0, 5.0, -210.0),
			"fov_start": 54.0, "fov_end": 52.0, "ease": 1, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		{
			"tag": "11B", "start": 168.5, "end": 173.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(244.0, 14.5, -108.0), "pos_end": Vector3(204.0, 37.5, -106.0),
			"look_start": Vector3(216.0, 20.5, -138.0), "look_end": Vector3(216.0, 31.8, -138.0),
			"fov_start": 48.0, "fov_end": 50.0, "ease": 3, "sway": 0.06, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
		# --- ACT 12 (173..180s) ---
		{
			"tag": "12A", "start": 173.0, "end": 180.0, "mode": DynamicMode.STATIC_WORLD, "interior_id": "",
			"pos_start": Vector3(0.0, 18.0, -96.0), "pos_end": Vector3(12.0, 122.0, 108.0),
			"look_start": Vector3(0.0, 6.0, -155.0), "look_end": Vector3(0.0, 4.0, -214.0),
			"fov_start": 50.0, "fov_end": 56.0, "ease": 2, "sway": 0.04, "fade_in_dur": 0.0, "fade_out_lead": 0.0,
		},
	]

	_subtitles = [
		# Act 1
		{
			"start": 0.8, "end": 5.0, "speaker": "Nhà báo Trần Thanh Tùng", "role": "Đoàn Công Tác Đất Liền", "is_military": false,
			"line": "Kìa Trung úy... qua làn sương bình minh phía trước mũi tàu, có phải Đảo Trường Sa Lớn đang hiện ra rồi không?",
		},
		{
			"start": 5.2, "end": 9.4, "speaker": "Trung úy Nguyễn Văn Hải", "role": "Tàu Vận Tải HQ-571", "is_military": true,
			"line": "Đúng rồi anh ạ! Sau hai ngày đêm vượt sóng Biển Đông, trái tim của quần đảo Trường Sa đã ở ngay trước mắt chúng ta.",
		},
		{
			"start": 9.8, "end": 15.3, "speaker": "Thuyết Minh", "role": "Cảng Đất Liền · 05:45", "is_military": false,
			"line": "Chuyến tàu HQ-571 mang theo thư tay, rau xanh và hơi ấm đất liền cập bến, mở đầu một ngày mới nơi đảo tiền tiêu.",
		},
		# Act 2
		{
			"start": 16.4, "end": 22.3, "speaker": "Thuyết Minh", "role": "Đường Ven Biển · 06:30", "is_military": false,
			"line": "Nắng sớm vừa lên, đường chạy ven biển rộn rã bước chân rèn luyện; vườn tăng gia vẫn xanh mướt giữa nắng gió mặn mòi.",
		},
		{
			"start": 23.4, "end": 29.4, "speaker": "Thiếu tá Nguyễn Quang Hùng", "role": "Tham Mưu Trưởng Đảo", "is_military": true,
			"line": "Báo cáo Thủ Trưởng Quốc Thông! Toàn đảo đã bước vào ngày trực mới, xe chỉ huy UAZ-469 sẵn sàng đón Thủ Trưởng đi kiểm tra đơn vị!",
		},
		# Act 3
		{
			"start": 30.4, "end": 35.8, "speaker": "Thuyết Minh", "role": "Quảng Trường Chủ Quyền", "is_military": false,
			"line": "08 độ 38 phút 30 giây vĩ Bắc, 111 độ 55 phút 55 giây kinh Đông — Cột mốc chủ quyền và lá Quốc kỳ tung bay kiêu hãnh.",
		},
		{
			"start": 36.4, "end": 39.8, "speaker": "Chiến sĩ Vệ Binh", "role": "Cổng Sở Chỉ Huy", "is_military": true,
			"line": "Nghiêm! Kính chào Thủ Trưởng Quốc Thông về Sở Chỉ Huy chủ trì giao ban tác chiến sáng!",
		},
		{
			"start": 40.3, "end": 43.7, "speaker": "Thuyết Minh", "role": "Phòng Làm Việc Thủ Trưởng", "is_military": false,
			"line": "Dưới tượng Bác Hồ kính yêu, mọi quyết sách giữ đảo và chăm lo đời sống quân dân đều khởi nguồn từ nơi đây.",
		},
		# Act 4
		{
			"start": 44.4, "end": 50.1, "speaker": "Thuyết Minh", "role": "Cảng Hàng Không 09/27", "is_military": false,
			"line": "Đường băng lưỡng dụng 09/27 rực sáng hệ thống đèn PAPI-4, sẵn sàng kết nối bầu trời Trường Sa với đất liền thân yêu.",
		},
		{
			"start": 50.8, "end": 55.2, "speaker": "Nhân viên Điều Phối Bay", "role": "Nhà Ga Hàng Không", "is_military": false,
			"line": "Bảng điện tử FIDS cập nhật trực tuyến sáu tuyến bay: vận tải quân sự, dân sinh và trực cấp cứu MEDEVAC 24/24.",
		},
		{
			"start": 55.8, "end": 61.6, "speaker": "Kiểm Soát Viên Không Lưu", "role": "Đài Chỉ Huy ATC 09/27", "is_military": true,
			"line": "C-295M 8901 mở cửa khoang hàng tại Stand 1! Gió biển ổn định, đường băng 09 thông thoáng, sẵn sàng nhận lệnh bay!",
		},
		# Act 5
		{
			"start": 62.4, "end": 69.8, "speaker": "Cơ Trưởng AEW&C 8904", "role": "Phi Đội Cảnh Báo Sớm", "is_military": true,
			"line": "Nhà vòm trực chiến S2 báo cáo: Đĩa radar 360 độ C-295 AEW&C 8904 hoạt động hoàn hảo, mở rộng tầm quét gấp đôi radar đảo!",
		},
		{
			"start": 71.0, "end": 77.4, "speaker": "Kíp Điều Khiển UAV-01", "role": "Tiểu Đoàn Trinh Sát UAV", "is_military": true,
			"line": "UAV-01 đang tuần tra bầu trời Trường Sa ở độ cao 160 mét, truyền hình ảnh quang điện tử trực tiếp về sở chỉ huy!",
		},
		# Act 6
		{
			"start": 78.4, "end": 82.9, "speaker": "Thuyết Minh", "role": "Hầm Chỉ Huy P5 · Bờ Bắc", "is_military": false,
			"line": "Ẩn sâu dưới lớp đất gia cố bờ Bắc là Hầm Chỉ Huy Cảnh Báo Sớm P5 — trái tim mạng lưới phòng không liên hợp.",
		},
		{
			"start": 83.6, "end": 88.9, "speaker": "Sĩ Quan Trực Ban C4ISR", "role": "Hầm Cảnh Báo Sớm P5", "is_military": true,
			"line": "Báo cáo! Mạng Link-T phát hiện mục tiêu bay lạ vùng ADIZ phía Bắc! Đã phân loại IFF và chuyển khẩn gói tin về HQ!",
		},
		{
			"start": 89.5, "end": 92.2, "speaker": "Trắc Thủ Trạm Radar", "role": "Phòng Điều Hành Radar", "is_military": true,
			"line": "Ba đài PPI đã khóa bám mục tiêu 360 độ, đồng bộ toàn bộ tham số về Sở Chỉ Huy đảo!",
		},
		{
			"start": 92.7, "end": 95.7, "speaker": "Chỉ Huy Trưởng Đảo", "role": "Sảnh Đài Chỉ Huy HQ", "is_military": true,
			"line": "Gói tin mật từ Hầm P5 đã sáng trên Sa bàn 3D! Lệnh chuyển cấp SSCĐ, bàn giao tọa độ cho các trận địa tên lửa!",
		},
		# Act 7
		{
			"start": 96.4, "end": 103.8, "speaker": "Tiểu Đoàn Trưởng S-400", "role": "Trận Địa S-400 Tây Bắc", "is_military": true,
			"line": "Ống phóng S-400 dựng thẳng 90 độ! Radar 92N6E khóa chặt mục tiêu diễn tập... PHÓNG! Bảo vệ vững chắc bầu trời Trường Sa!",
		},
		{
			"start": 105.0, "end": 113.4, "speaker": "Lữ Đoàn Trưởng HQĐB 147", "role": "Bastion-P & Lữ Đoàn 147", "is_military": true,
			"line": "Trận địa Bastion-P Đông Nam sẵn sàng khóa biển! Toàn thể cán bộ chiến sĩ Lữ đoàn 147 và xe BTR-60PB kiên cường giữ đảo!",
		},
		# Act 8
		{
			"start": 114.4, "end": 120.0, "speaker": "Thuyền Trưởng HQ-182", "role": "Tàu Ngầm Kilo 636 Hà Nội", "is_military": true,
			"line": "Tại Quân Cảng Trường Sa, tàu ngầm Kilo 636 HQ-182 cùng xuồng CQ-01 luôn sẵn sàng lặn sâu tuần tra thềm lục địa.",
		},
		{
			"start": 121.0, "end": 126.6, "speaker": "Thuyền Trưởng CSB 8002", "role": "Cảnh Sát Biển & Xưởng Molniya", "is_military": true,
			"line": "Tàu đa năng CSB 8002, tàu tuần tra CSB 8005 (Damen OPV 1800) cùng tàu tên lửa Molniya 375 ngày đêm bảo vệ ngư dân và thực thi pháp luật trên biển.",
		},
		{
			"start": 127.6, "end": 133.5, "speaker": "Đại úy Lê Văn Hùng", "role": "Nhà Giàn DK1/15 Trùng Khơi", "is_military": true,
			"line": "Giữa mênh mông sóng nước thềm lục địa phía Nam, cán bộ chiến sĩ Nhà Giàn DK1/15 xin hứa: Còn người, còn Nhà Giàn!",
		},
		# Act 9
		{
			"start": 134.4, "end": 139.0, "speaker": "Cô giáo Nguyễn Minh Thư", "role": "Trường Tiểu - Trung Học Trường Sa", "is_military": false,
			"line": "Dưới tán phượng vĩ đỏ rực giữa trùng khơi, tiếng trẻ thơ đọc bài và vui đùa là niềm tin tươi sáng nhất của đảo xa.",
		},
		{
			"start": 139.6, "end": 144.2, "speaker": "Bác sĩ Bệnh Viện Quân Dân Y", "role": "Thị Trấn & Âu Tàu Trường Sa", "is_military": false,
			"line": "Bệnh Viện Quân Dân Y, chợ thị trấn và Âu tàu tránh bão luôn rộng mở vòng tay chở che mọi tàu cá ngư dân bám biển.",
		},
		{
			"start": 144.8, "end": 149.6, "speaker": "Thuyết Minh", "role": "Chùa Trường Sa Lớn", "is_military": false,
			"line": "Dưới mái đao cong thanh tịnh, tiếng chuông Chùa Trường Sa ngân vang cầu cho quốc thái dân an, sóng yên biển lặng.",
		},
		# Act 10
		{
			"start": 150.5, "end": 157.0, "speaker": "Chiến sĩ & Thanh Niên Đảo", "role": "Sân Bóng Chuyền · Quán Nước & Nhà Văn Hóa", "is_military": false,
			"line": "Đập bóng đi đồng đội ơi! Chiều hoàng hôn rực lửa trên sân bóng chuyền 3v3 bên Quán Nước & Nhà Văn Hóa Quân Dân!",
		},
		{
			"start": 157.9, "end": 163.5, "speaker": "Thuyết Minh", "role": "Đại Lộ Ven Biển Nam · 16:45", "is_military": false,
			"line": "Nắng vàng dịu dần trên hàng ghế đá ven biển, khép lại một buổi chiều bình yên giữa biển trời Tổ quốc.",
		},
		# Act 11
		{
			"start": 164.4, "end": 168.2, "speaker": "Thuyết Minh", "role": "Đêm Trường Sa · 19:30", "is_military": false,
			"line": "Khi màn đêm buông xuống Biển Đông, Trường Sa bừng sáng ánh đèn đường băng, doanh trại và tiếng đàn ghi-ta ấm áp.",
		},
		{
			"start": 168.8, "end": 172.8, "speaker": "Trạm Trưởng Hải Đăng", "role": "Ngọn Hải Đăng Trường Sa 30m", "is_military": false,
			"line": "Ánh sáng Hải Đăng Trường Sa xoay tròn suốt đêm thâu, soi đường cho muôn vạn con tàu Việt Nam tìm về bến đỗ bình an.",
		},
		# Act 12
		{
			"start": 173.1, "end": 176.2, "speaker": "Thuyết Minh", "role": "Trường Sa: Chỉ Huy Trưởng", "is_military": false,
			"line": "Mỗi ngày mới nơi đầu sóng là một khúc tráng ca bất tử. Chào mừng Thủ Trưởng Quốc Thông nhận nhiệm vụ tại Đảo Trường Sa Lớn!",
		},
	]

	_stingers = [
		{"time": 1.2,   "id": "ship_horn"},
		{"time": 30.6,  "id": "bugle"},
		{"time": 56.2,  "id": "turboprop"},
		{"time": 63.0,  "id": "turboprop"},
		{"time": 83.9,  "id": "radar_alert"},
		{"time": 97.6,  "id": "missile_thunder"},
		{"time": 145.5, "id": "pagoda_bell"},
		{"time": 151.2, "id": "volleyball_cheer"},
	]
	_stinger_fired.resize(_stingers.size())
	_stinger_fired.fill(0)
