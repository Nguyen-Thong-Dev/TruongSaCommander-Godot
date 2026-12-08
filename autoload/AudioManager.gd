extends Node

## V3.0 Wave 1 Spatial Ocean Surf + Island Environmental Ambience & 3D Audio System (Autoload: AudioManager)
## Ultra-lightweight pure-GDScript 16-bit PCM AudioStreamWAV synthesis (0 MB external audio bloat -> keeps .ipa << 150 MB!).
## Single-stage Master Bus attenuation (never double-attenuates!), phase-integrated FM synthesis (zero laser artifacts),
## and seamless 150ms cosine crossfade on every looping WAV (zero clicks/pops).
##
## Features:
## - Distance-Attenuated Ocean Surf (9.0s natural rolling loop): muted indoors (0.12 gentle coastal whisper in commander_home,
##   0.0 in closed interiors & submarine), smoothly attenuated inland via OceanPhysics.get_normalized_island_t()
## - Island Environmental Ambience Mixer (0.10s spatial evaluation, zero runtime allocations):
##   1. Foliage wind & tropical birdsong (island_t < 0.92, 05:30-18:00, calm weather)
##   2. Coastal seagulls calling (island_t > 0.78, daytime)
##   3. Night crickets & insects (island_t < 0.92, 18:30-05:00, calm weather)
##   4. Chua Truong Sa bronze bell (within 55m of (118, -192))
##   5. Town / Quan Nuoc daytime murmur (near town & cafe daytime)
##   6. Indoor Room Tones: home fan/TV, ops console/radar, submarine hull/sonar hum, cafe chatter/teacups
## - Spatial 3D Loops (AudioStreamPlayer3D): EC-225 Rotors, CASA-212 Twin Turboprops, Jeep UAZ-469 Engine, CQ-01 Twin Outboards
## - Naval, Life & Tactical One-Shots: Morning Flag Bugle, Ship Horn, UAZ-469 Horn, Underwater Sonar Ping,
##   Blue Whale Song, Guitar Strum, Combat Siren (debounced), Footsteps, Doors, UI Click, VLS, Torpedo, Volleyball.

const SAMPLE_RATE: int = 22050
const LOOP_CROSSFADE_SEC: float = 0.15
const AMB_EVAL_INTERVAL: float = 0.10
const MIX_LERP_INTERVAL: float = 0.05 # 20 Hz volume mix & 3D spatial parameter updates

const PAGODA_POS := Vector2(118.0, -192.0)
const PAGODA_BELL_RADIUS: float = 55.0
const TOWN_CENTER_POS := Vector2(-150.0, -195.0)
const TOWN_MURMUR_RADIUS: float = 68.0
const CAFE_POS := Vector2(-208.2, -172.0)
const CAFE_MURMUR_RADIUS: float = 42.0

const CINEMATIC_SCORE_GAIN_DB: float = -7.5
const CINEMATIC_XFADE_SEC: float = 0.80
const CINEMATIC_FADE_IN_SEC: float = 0.35
const CINE_SYNTH_RATE: int = 11025

var _surf_player: AudioStreamPlayer = null
var _wind_player: AudioStreamPlayer = null
var _rain_player: AudioStreamPlayer = null
var _guitar_loop_player: AudioStreamPlayer = null
var _foliage_birds_player: AudioStreamPlayer = null
var _seagull_player: AudioStreamPlayer = null
var _crickets_player: AudioStreamPlayer = null
var _pagoda_bell_player: AudioStreamPlayer = null
var _town_murmur_player: AudioStreamPlayer = null
var _indoor_tone_player: AudioStreamPlayer = null
var _marine_engine_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _sfx_secondary: AudioStreamPlayer = null
var _missile_sfx_player: AudioStreamPlayer = null
var _missile_sfx_player_2: AudioStreamPlayer = null
var _footstep_player: AudioStreamPlayer = null
var _ui_sfx_player: AudioStreamPlayer = null
var _cinematic_bgm_a: AudioStreamPlayer = null
var _cinematic_bgm_b: AudioStreamPlayer = null
var _cinematic_stinger_player: AudioStreamPlayer = null

# Cached procedural AudioStreamWAV assets (built once at startup, nulled cleanly in _exit_tree!)
var _wav_surf: AudioStreamWAV = null
var _wav_wind: AudioStreamWAV = null
var _wav_rain: AudioStreamWAV = null
var _wav_guitar_loop: AudioStreamWAV = null
var _wav_foliage_birds: AudioStreamWAV = null
var _wav_seagull: AudioStreamWAV = null
var _wav_crickets: AudioStreamWAV = null
var _wav_pagoda_bell: AudioStreamWAV = null
var _wav_town_murmur: AudioStreamWAV = null
var _wav_room_home: AudioStreamWAV = null
var _wav_room_ops: AudioStreamWAV = null
var _wav_room_sub: AudioStreamWAV = null
var _wav_room_cafe: AudioStreamWAV = null
var _wav_bugle: AudioStreamWAV = null
var _wav_ship_horn: AudioStreamWAV = null
var _wav_jeep_horn: AudioStreamWAV = null
var _wav_truck_horn: AudioStreamWAV = null
var _wav_sonar: AudioStreamWAV = null
var _wav_whale: AudioStreamWAV = null
var _wav_guitar_strum: AudioStreamWAV = null
var _wav_siren: AudioStreamWAV = null
var _wav_heli_rotor: AudioStreamWAV = null
var _wav_prop_engine: AudioStreamWAV = null
var _wav_jet_turbine: AudioStreamWAV = null
var _wav_jeep_engine: AudioStreamWAV = null
var _wav_kamaz_engine: AudioStreamWAV = null
var _wav_cq_engine: AudioStreamWAV = null
var _wav_marine_diesel: AudioStreamWAV = null
var _wav_step_grass: AudioStreamWAV = null
var _wav_step_concrete: AudioStreamWAV = null
var _wav_step_wood: AudioStreamWAV = null
var _wav_door_open: AudioStreamWAV = null
var _wav_door_close: AudioStreamWAV = null
var _wav_ui_click: AudioStreamWAV = null
var _wav_vls_launch: AudioStreamWAV = null
var _wav_torp_launch: AudioStreamWAV = null
var _wav_volleyball_hit: AudioStreamWAV = null
var _wav_curb_bump: AudioStreamWAV = null
var _wav_cannon_76mm: AudioStreamWAV = null
var _wav_cold_launch: AudioStreamWAV = null
var _wav_attitude_thruster: AudioStreamWAV = null
var _wav_ramjet_ignition: AudioStreamWAV = null
var _wav_radar_lock: AudioStreamWAV = null
var _wav_missile_explosion: AudioStreamWAV = null
var _wav_dog_bark: AudioStreamWAV = null
var _wav_dog_whimper: AudioStreamWAV = null
var _wav_family_affection_chime: AudioStreamWAV = null
var _wav_promotion_fanfare: AudioStreamWAV = null
var _wav_cctv_switch: AudioStreamWAV = null
var _wav_sleep_night_crickets: AudioStreamWAV = null
var _wav_oil_esd_alarm: AudioStreamWAV = null
var _wav_oil_valve_click: AudioStreamWAV = null

# Lazy 5-Movement Heroic Symphonic Soundtrack & Cinematic Stingers (0 MB at startup, 0 MB after stop!)
var _cinematic_wavs: Array[AudioStreamWAV] = [null, null, null, null, null]
var _wav_cine_chime_mil: AudioStreamWAV = null
var _wav_cine_chime_civ: AudioStreamWAV = null
var _wav_cine_turboprop: AudioStreamWAV = null
var _wav_cine_radar_alert: AudioStreamWAV = null
var _wav_cine_missile_thunder: AudioStreamWAV = null
var _wav_cine_volleyball_cheer: AudioStreamWAV = null
var _wav_cine_finale_hit: AudioStreamWAV = null

# Zero-allocation runtime state for CinematicHeroicScore dual-player crossfade & ambience ducking
var _cinematic_active: bool = false
var _cinematic_paused: bool = false
var _cinematic_stopping: bool = false
var _cinematic_active_slot: int = 0
var _cinematic_current_movement: int = 0
var _cinematic_outgoing_movement: int = 0
var _cinematic_xfading: bool = false
var _cinematic_xfade_t: float = 0.0
var _cinematic_xfade_out_start: float = 1.0
var _cinematic_fade_in_active: bool = false
var _cinematic_fade_in_t: float = 0.0
var _cinematic_fade_out_t: float = 0.0
var _cinematic_fade_out_dur: float = 0.5
var _cinematic_gain_a: float = 0.0
var _cinematic_gain_b: float = 0.0
var _cinematic_stop_start_a: float = 0.0
var _cinematic_stop_start_b: float = 0.0
var _cinematic_duck: float = 0.0
var _cine_gen: int = 0
var _cine_mutex := Mutex.new()
var _cine_bg_task_id: int = -1
var _cine_bg_movement: int = 0
var _cine_bg_gen: int = 0
var _cine_bg_result: AudioStreamWAV = null
var _cine_bg_stingers_task_id: int = -1
var _cine_bg_stingers_gen: int = 0
var _cine_bg_stingers_result: Dictionary = {}
var _cine_stingers_ready: bool = false
var _cine_pending_play_movement: int = 0
var _cine_pending_is_switch: bool = false

# Live 3D spatial sources attached to world vehicles/aircraft
var _jeep_ref: Node = null
var _jeep_audio_3d: AudioStreamPlayer3D = null
var _kamaz_ref: Node = null
var _kamaz_audio_3d: AudioStreamPlayer3D = null
var _heli_ref: Node = null
var _heli_audio_3d: AudioStreamPlayer3D = null
var _casa_ref: Node = null
var _casa_audio_3d: AudioStreamPlayer3D = null
var _cq_ref: Node = null
var _cq_audio_3d: AudioStreamPlayer3D = null
var _csb_ref: Node = null
var _sub_ref: Node = null

var _guitar_boost_timer: float = 0.0
var _last_siren_msec: int = -10000
var _last_oil_esd_msec: int = -10000
var _suppress_alert_siren: bool = false
var _master_limiter_effect: AudioEffectLimiter = null
var _step_rng := RandomNumberGenerator.new()
var _amb_rng := RandomNumberGenerator.new()
var _is_headless: bool = false
var _initialized: bool = false

# Spatial ambience mixer state (updated every 0.10s, mix lerps at 20 Hz, zero runtime allocations)
var _amb_eval_accum: float = 0.10
var _mix_lerp_accum: float = 0.05
var _amb_bg_mutex := Mutex.new()
var _amb_bg_task_id: int = -1
var _amb_bg_abort: bool = false
var _amb_bg_ready: Dictionary = {}
var _prev_in_interior: bool = false
var _prev_bldg_id: String = ""
var _ship_interior_active: bool = false
var _ship_interior_zone: String = "ops"
var _prev_ship_interior_active: bool = false
var _prev_ship_interior_zone: String = "ops"
var _target_surf_db: float = -72.0
var _target_foliage_db: float = -72.0
var _target_crickets_db: float = -72.0
var _target_town_db: float = -72.0
var _target_indoor_db: float = -72.0
var _seagull_timer: float = 6.5
var _pagoda_bell_timer: float = 4.0
var _was_near_pagoda: bool = false

# Read-only diagnostic snapshots of the spatial ambience mixer
var last_island_t: float = 0.0
var last_surf_gain: float = 0.0
var last_foliage_gain: float = 0.0
var last_seagull_gain: float = 0.0
var last_crickets_gain: float = 0.0
var last_pagoda_gain: float = 0.0
var last_town_gain: float = 0.0
var last_indoor_profile: String = "none"


func _ready() -> void:
	_step_rng.seed = 202607
	_amb_rng.seed = 300189
	_is_headless = (DisplayServer.get_name() == "headless")
	if not _is_headless:
		_ensure_master_bus_limiter()
	_build_audio_players()
	if not _is_headless:
		_synthesize_core_boot_streams()
		_start_bg_ambient_synth()
	_initialized = true


func _ensure_master_bus_limiter() -> void:
	if AudioServer.get_bus_count() <= 0:
		return
	var eff_count := AudioServer.get_bus_effect_count(0)
	for i in range(eff_count):
		var eff := AudioServer.get_bus_effect(0, i)
		if eff is AudioEffectLimiter:
			_master_limiter_effect = eff as AudioEffectLimiter
			_master_limiter_effect.ceiling_db = -0.8
			_master_limiter_effect.threshold_db = -2.0
			return
	var limiter := AudioEffectLimiter.new()
	limiter.ceiling_db = -0.8
	limiter.threshold_db = -2.0
	AudioServer.add_bus_effect(0, limiter)
	_master_limiter_effect = limiter


func _exit_tree() -> void:
	_suppress_alert_siren = false
	_amb_bg_mutex.lock()
	_amb_bg_abort = true
	_amb_bg_mutex.unlock()
	if _amb_bg_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_amb_bg_task_id)
		_amb_bg_task_id = -1
	_amb_bg_mutex.lock()
	_amb_bg_ready.clear()
	_amb_bg_mutex.unlock()
	if _master_limiter_effect != null:
		if AudioServer.get_bus_count() > 0:
			for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
				if AudioServer.get_bus_effect(0, i) == _master_limiter_effect:
					AudioServer.remove_bus_effect(0, i)
					break
		_master_limiter_effect = null
	_release_all_cinematic_audio(true)
	_cinematic_duck = 0.0
	for p in [
		_surf_player, _wind_player, _rain_player, _guitar_loop_player,
		_foliage_birds_player, _seagull_player, _crickets_player,
		_pagoda_bell_player, _town_murmur_player, _indoor_tone_player,
		_marine_engine_player, _sfx_player, _sfx_secondary, _missile_sfx_player,
		_missile_sfx_player_2, _footstep_player, _ui_sfx_player,
		_cinematic_bgm_a, _cinematic_bgm_b, _cinematic_stinger_player,
	]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p3 in [_jeep_audio_3d, _kamaz_audio_3d, _heli_audio_3d, _casa_audio_3d, _cq_audio_3d]:
		if is_instance_valid(p3):
			p3.stop()
			p3.stream = null
	_jeep_ref = null
	_jeep_audio_3d = null
	_kamaz_ref = null
	_kamaz_audio_3d = null
	_heli_ref = null
	_heli_audio_3d = null
	_casa_ref = null
	_casa_audio_3d = null
	_cq_ref = null
	_cq_audio_3d = null
	_csb_ref = null
	_sub_ref = null
	_wav_surf = null
	_wav_wind = null
	_wav_rain = null
	_wav_guitar_loop = null
	_wav_foliage_birds = null
	_wav_seagull = null
	_wav_crickets = null
	_wav_pagoda_bell = null
	_wav_town_murmur = null
	_wav_room_home = null
	_wav_room_ops = null
	_wav_room_sub = null
	_wav_room_cafe = null
	_wav_bugle = null
	_wav_ship_horn = null
	_wav_jeep_horn = null
	_wav_truck_horn = null
	_wav_sonar = null
	_wav_whale = null
	_wav_guitar_strum = null
	_wav_siren = null
	_wav_heli_rotor = null
	_wav_prop_engine = null
	_wav_jet_turbine = null
	_wav_jeep_engine = null
	_wav_kamaz_engine = null
	_wav_cq_engine = null
	_wav_marine_diesel = null
	_wav_step_grass = null
	_wav_step_concrete = null
	_wav_step_wood = null
	_wav_door_open = null
	_wav_door_close = null
	_wav_ui_click = null
	_wav_vls_launch = null
	_wav_torp_launch = null
	_wav_volleyball_hit = null
	_wav_curb_bump = null
	_wav_cannon_76mm = null
	_wav_cold_launch = null
	_wav_attitude_thruster = null
	_wav_ramjet_ignition = null
	_wav_radar_lock = null
	_wav_missile_explosion = null
	_wav_dog_bark = null
	_wav_dog_whimper = null
	_wav_family_affection_chime = null
	_wav_promotion_fanfare = null
	_wav_cctv_switch = null
	_wav_sleep_night_crickets = null
	_wav_oil_esd_alarm = null
	_wav_oil_valve_click = null
	_ship_interior_active = false
	_ship_interior_zone = "ops"


func _build_audio_players() -> void:
	_surf_player = AudioStreamPlayer.new()
	_surf_player.name = "OceanSurfLoop"
	_surf_player.volume_db = -36.0
	add_child(_surf_player)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.name = "StormWindLoop"
	_wind_player.volume_db = -48.0
	add_child(_wind_player)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "TropicalRainLoop"
	_rain_player.volume_db = -60.0
	add_child(_rain_player)

	_guitar_loop_player = AudioStreamPlayer.new()
	_guitar_loop_player.name = "CulturalNightGuitarLoop"
	_guitar_loop_player.volume_db = -68.0
	add_child(_guitar_loop_player)

	_foliage_birds_player = AudioStreamPlayer.new()
	_foliage_birds_player.name = "IslandFoliageBirdsLoop"
	_foliage_birds_player.volume_db = -72.0
	add_child(_foliage_birds_player)

	_seagull_player = AudioStreamPlayer.new()
	_seagull_player.name = "CoastalSeagullPlayer"
	_seagull_player.volume_db = -24.0
	add_child(_seagull_player)

	_crickets_player = AudioStreamPlayer.new()
	_crickets_player.name = "IslandNightCricketsLoop"
	_crickets_player.volume_db = -72.0
	add_child(_crickets_player)

	_pagoda_bell_player = AudioStreamPlayer.new()
	_pagoda_bell_player.name = "PagodaBronzeBellPlayer"
	_pagoda_bell_player.volume_db = -24.0
	add_child(_pagoda_bell_player)

	_town_murmur_player = AudioStreamPlayer.new()
	_town_murmur_player.name = "TownCafeMurmurLoop"
	_town_murmur_player.volume_db = -72.0
	add_child(_town_murmur_player)

	_indoor_tone_player = AudioStreamPlayer.new()
	_indoor_tone_player.name = "IndoorRoomToneLoop"
	_indoor_tone_player.volume_db = -72.0
	add_child(_indoor_tone_player)

	_marine_engine_player = AudioStreamPlayer.new()
	_marine_engine_player.name = "MarineDieselEngineLoop"
	_marine_engine_player.volume_db = -72.0
	add_child(_marine_engine_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "PrimarySfxPlayer"
	add_child(_sfx_player)

	_sfx_secondary = AudioStreamPlayer.new()
	_sfx_secondary.name = "SecondarySfxPlayer"
	add_child(_sfx_secondary)

	_missile_sfx_player = AudioStreamPlayer.new()
	_missile_sfx_player.name = "MissileSfxPlayer"
	add_child(_missile_sfx_player)

	_missile_sfx_player_2 = AudioStreamPlayer.new()
	_missile_sfx_player_2.name = "MissileSfxPlayer2"
	add_child(_missile_sfx_player_2)

	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.name = "FootstepSfxPlayer"
	add_child(_footstep_player)

	_ui_sfx_player = AudioStreamPlayer.new()
	_ui_sfx_player.name = "UISfxPlayer"
	add_child(_ui_sfx_player)

	_cinematic_bgm_a = AudioStreamPlayer.new()
	_cinematic_bgm_a.name = "CinematicScoreA"
	_cinematic_bgm_a.volume_db = -72.0
	add_child(_cinematic_bgm_a)

	_cinematic_bgm_b = AudioStreamPlayer.new()
	_cinematic_bgm_b.name = "CinematicScoreB"
	_cinematic_bgm_b.volume_db = -72.0
	add_child(_cinematic_bgm_b)

	_cinematic_stinger_player = AudioStreamPlayer.new()
	_cinematic_stinger_player.name = "CinematicStingerPlayer"
	_cinematic_stinger_player.volume_db = -6.0
	add_child(_cinematic_stinger_player)


func _synthesize_core_boot_streams() -> void:
	# Core immediate-interaction SFX only (< 1.1s PCM total) -> 0.5-1.5s faster cold boot!
	# Ambient/vehicle loops offload to WorkerThreadPool; rare one-shots & room tones lazy-generate on first play.
	_wav_ui_click = _gen_ui_click_wav()
	_wav_step_grass = _gen_footstep_wav("grass")
	_wav_step_concrete = _gen_footstep_wav("concrete")
	_wav_step_wood = _gen_footstep_wav("wood")
	_wav_door_open = _gen_door_wav(true)
	_wav_door_close = _gen_door_wav(false)
	_wav_curb_bump = _gen_curb_bump_wav()


func _is_amb_bg_aborted() -> bool:
	_amb_bg_mutex.lock()
	var ab := _amb_bg_abort
	_amb_bg_mutex.unlock()
	return ab


func _publish_amb_bg(key: String, wav: AudioStreamWAV) -> void:
	if wav == null:
		return
	_amb_bg_mutex.lock()
	if not _amb_bg_abort:
		_amb_bg_ready[key] = wav
	_amb_bg_mutex.unlock()


func _start_bg_ambient_synth() -> void:
	if _is_headless or _amb_bg_task_id != -1:
		return
	_amb_bg_mutex.lock()
	_amb_bg_abort = false
	_amb_bg_ready.clear()
	_amb_bg_mutex.unlock()
	_amb_bg_task_id = WorkerThreadPool.add_task(func() -> void:
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("surf", _gen_ocean_surf_loop(9.0))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("wind", _gen_storm_wind_loop(3.2))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("rain", _gen_rain_loop(2.8))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("foliage_birds", _gen_foliage_birds_loop(9.6))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("crickets", _gen_night_crickets_loop(4.6))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("town_murmur", _gen_town_murmur_loop(5.4))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("guitar_loop", _gen_acoustic_guitar_arpeggio(4.8))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("marine_diesel", _gen_marine_diesel_loop(1.6))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("jeep_engine", _gen_jeep_engine_loop(1.1))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("kamaz_engine", _gen_kamaz_diesel_loop(1.4))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("heli_rotor", _gen_heli_rotor_loop(1.2))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("prop_engine", _gen_turboprop_loop(1.4))
		if _is_amb_bg_aborted(): return
		_publish_amb_bg("cq_engine", _gen_cq_outboard_loop(1.2))
	)


func _attach_and_start_2d(p: AudioStreamPlayer, wav: AudioStreamWAV) -> void:
	if not is_instance_valid(p) or wav == null:
		return
	p.stream = wav
	if not _is_headless:
		p.play()
		_sync_pause_2d(p)


func _attach_and_start_3d(p3: AudioStreamPlayer3D, wav: AudioStreamWAV) -> void:
	if not is_instance_valid(p3) or wav == null:
		return
	p3.stream = wav
	if not _is_headless:
		p3.play()
		_sync_pause_3d(p3)


func _commit_bg_ambient_pack(pack: Dictionary) -> void:
	for k: Variant in pack.keys():
		var key := str(k)
		var wav := pack[k] as AudioStreamWAV
		if wav == null:
			continue
		match key:
			"surf":
				_wav_surf = wav
				_attach_and_start_2d(_surf_player, wav)
			"wind":
				_wav_wind = wav
				_attach_and_start_2d(_wind_player, wav)
			"rain":
				_wav_rain = wav
				_attach_and_start_2d(_rain_player, wav)
			"foliage_birds":
				_wav_foliage_birds = wav
				_attach_and_start_2d(_foliage_birds_player, wav)
			"crickets":
				_wav_crickets = wav
				_attach_and_start_2d(_crickets_player, wav)
			"town_murmur":
				_wav_town_murmur = wav
				_attach_and_start_2d(_town_murmur_player, wav)
			"guitar_loop":
				_wav_guitar_loop = wav
				_attach_and_start_2d(_guitar_loop_player, wav)
			"marine_diesel":
				_wav_marine_diesel = wav
				_attach_and_start_2d(_marine_engine_player, wav)
			"jeep_engine":
				_wav_jeep_engine = wav
				_attach_and_start_3d(_jeep_audio_3d, wav)
			"kamaz_engine":
				_wav_kamaz_engine = wav
				_attach_and_start_3d(_kamaz_audio_3d, wav)
			"heli_rotor":
				_wav_heli_rotor = wav
				_attach_and_start_3d(_heli_audio_3d, wav)
			"prop_engine":
				_wav_prop_engine = wav
				_attach_and_start_3d(_casa_audio_3d, wav)
			"cq_engine":
				_wav_cq_engine = wav
				_attach_and_start_3d(_cq_audio_3d, wav)


func _poll_bg_ambient_synth() -> void:
	if _amb_bg_task_id == -1:
		return
	var done := WorkerThreadPool.is_task_completed(_amb_bg_task_id)
	if done:
		WorkerThreadPool.wait_for_task_completion(_amb_bg_task_id)
		_amb_bg_task_id = -1
	_amb_bg_mutex.lock()
	var has_ready := not _amb_bg_ready.is_empty()
	var pack: Dictionary = {}
	if has_ready:
		pack = _amb_bg_ready
		_amb_bg_ready = {}
	_amb_bg_mutex.unlock()
	if has_ready:
		_commit_bg_ambient_pack(pack)


func _sync_pause_2d(p: AudioStreamPlayer) -> void:
	if p == null or _is_headless:
		return
	var db := p.volume_db
	if not p.stream_paused:
		if db <= -60.0:
			p.stream_paused = true
	else:
		if db > -58.0:
			p.stream_paused = false
			if not p.playing and p.stream != null:
				p.play()


func _sync_pause_3d(p3: AudioStreamPlayer3D) -> void:
	if not is_instance_valid(p3) or _is_headless:
		return
	var db := p3.volume_db
	if not p3.stream_paused:
		if db <= -60.0:
			p3.stream_paused = true
	else:
		if db > -58.0:
			p3.stream_paused = false
			if not p3.playing and p3.stream != null:
				p3.play()


func _bind_3d_cleanup(p3: AudioStreamPlayer3D) -> void:
	p3.tree_exiting.connect(func() -> void:
		if is_instance_valid(p3):
			p3.stop()
			p3.stream = null
	)


func attach_spatial_sources(jeep: Node, ec225: Node, casa212: Node, cq_boat: Node = null, csb8002: Node = null, ssn189: Node = null, kamaz: Node = null) -> void:
	_jeep_ref = jeep
	_heli_ref = ec225
	_casa_ref = casa212
	_cq_ref = cq_boat
	_csb_ref = csb8002
	_sub_ref = ssn189
	if kamaz != null:
		set_kamaz_ref(kamaz)

	if is_instance_valid(_jeep_ref) and not is_instance_valid(_jeep_audio_3d):
		_jeep_audio_3d = AudioStreamPlayer3D.new()
		_jeep_audio_3d.name = "JeepEngineAudio3D"
		_jeep_audio_3d.stream = _wav_jeep_engine
		_jeep_audio_3d.unit_size = 9.0
		_jeep_audio_3d.max_distance = 95.0
		_jeep_audio_3d.volume_db = -36.0
		_bind_3d_cleanup(_jeep_audio_3d)
		_jeep_ref.add_child(_jeep_audio_3d)
		if not _is_headless and _jeep_audio_3d.stream != null:
			_jeep_audio_3d.play()

	if is_instance_valid(_heli_ref) and not is_instance_valid(_heli_audio_3d):
		_heli_audio_3d = AudioStreamPlayer3D.new()
		_heli_audio_3d.name = "EC225RotorAudio3D"
		_heli_audio_3d.stream = _wav_heli_rotor
		_heli_audio_3d.unit_size = 22.0
		_heli_audio_3d.max_distance = 320.0
		_heli_audio_3d.volume_db = -24.0
		_bind_3d_cleanup(_heli_audio_3d)
		_heli_ref.add_child(_heli_audio_3d)
		if not _is_headless and _heli_audio_3d.stream != null:
			_heli_audio_3d.play()

	if is_instance_valid(_casa_ref) and not is_instance_valid(_casa_audio_3d):
		var attach_parent: Node = _casa_ref
		var aircraft_root_v: Variant = _casa_ref.get("_aircraft_root")
		if aircraft_root_v is Node3D and is_instance_valid(aircraft_root_v):
			attach_parent = aircraft_root_v as Node3D
		_casa_audio_3d = AudioStreamPlayer3D.new()
		_casa_audio_3d.name = "Casa212PropAudio3D"
		_casa_audio_3d.stream = _wav_prop_engine
		_casa_audio_3d.unit_size = 24.0
		_casa_audio_3d.max_distance = 380.0
		_casa_audio_3d.volume_db = -26.0
		_bind_3d_cleanup(_casa_audio_3d)
		attach_parent.add_child(_casa_audio_3d)
		if not _is_headless and _casa_audio_3d.stream != null:
			_casa_audio_3d.play()

	if is_instance_valid(_cq_ref) and not is_instance_valid(_cq_audio_3d):
		_cq_audio_3d = AudioStreamPlayer3D.new()
		_cq_audio_3d.name = "CQ01OutboardAudio3D"
		_cq_audio_3d.stream = _wav_cq_engine
		_cq_audio_3d.unit_size = 12.0
		_cq_audio_3d.max_distance = 160.0
		_cq_audio_3d.volume_db = -42.0
		_bind_3d_cleanup(_cq_audio_3d)
		_cq_ref.add_child(_cq_audio_3d)
		if not _is_headless and _cq_audio_3d.stream != null:
			_cq_audio_3d.play()


func set_kamaz_ref(truck: Node) -> void:
	if _kamaz_ref == truck and is_instance_valid(_kamaz_audio_3d):
		return
	if is_instance_valid(_kamaz_audio_3d):
		_kamaz_audio_3d.stop()
		_kamaz_audio_3d.stream = null
		if _kamaz_audio_3d.get_parent() != null:
			_kamaz_audio_3d.get_parent().remove_child(_kamaz_audio_3d)
		_kamaz_audio_3d.queue_free()
	_kamaz_audio_3d = null
	_kamaz_ref = truck
	if is_instance_valid(_kamaz_ref):
		_kamaz_audio_3d = AudioStreamPlayer3D.new()
		_kamaz_audio_3d.name = "KamazDieselAudio3D"
		_kamaz_audio_3d.stream = _wav_kamaz_engine
		_kamaz_audio_3d.unit_size = 13.0
		_kamaz_audio_3d.max_distance = 125.0
		_kamaz_audio_3d.volume_db = -36.0
		_bind_3d_cleanup(_kamaz_audio_3d)
		_kamaz_ref.add_child(_kamaz_audio_3d)
		if not _is_headless and _kamaz_audio_3d.stream != null:
			_kamaz_audio_3d.play()


func _get_listener_pos() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam != null and is_instance_valid(cam):
		return cam.global_position
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		return (players[0] as Node3D).global_position
	return Vector3.ZERO


func _resolve_indoor_profile(bldg_id: String) -> String:
	match bldg_id:
		"submarine_interior":
			return "sub"
		"hq_command", "commander_office", "radar_ops", "meteo_station", "mainland_terminal", "air_terminal", "aewc_bunker", "marine_barracks", "uav_ops", "bastion_ops", "s400_ops_nw", "s400_ops_ne", "oil_gas_hq", "hq179_interior", "lighthouse_tower", "logistics_warehouse":
			return "ops"
		"medical_clinic", "school", "library_hall":
			return "civic"
		"town_cafe", "seafood_house":
			return "cafe"
		"uav_barracks":
			return "home"
		_:
			return "home"


func _apply_indoor_tone_stream(profile: String) -> void:
	if _indoor_tone_player == null or _is_headless:
		return
	var target_wav: AudioStreamWAV = null
	match profile:
		"sub":
			if _wav_room_sub == null:
				_wav_room_sub = _gen_indoor_room_tone_sub(4.2)
			target_wav = _wav_room_sub
		"ops", "civic":
			if _wav_room_ops == null:
				_wav_room_ops = _gen_indoor_room_tone_ops(4.4)
			target_wav = _wav_room_ops
		"cafe":
			if _wav_room_cafe == null:
				_wav_room_cafe = _gen_indoor_room_tone_cafe(4.6)
			target_wav = _wav_room_cafe
		_:
			if _wav_room_home == null:
				_wav_room_home = _gen_indoor_room_tone_home(4.0)
			target_wav = _wav_room_home
	if _indoor_tone_player.stream != target_wav:
		_indoor_tone_player.stream = target_wav
		if not _is_headless and target_wav != null:
			_indoor_tone_player.play()
			_sync_pause_2d(_indoor_tone_player)


func set_ship_interior_context(active: bool, zone: String = "ops") -> void:
	var clean_zone := zone if not zone.is_empty() else "ops"
	var changed := (_ship_interior_active != active) or (_ship_interior_zone != clean_zone)
	_ship_interior_active = active
	_ship_interior_zone = clean_zone
	if changed and _initialized:
		_amb_eval_accum = AMB_EVAL_INTERVAL


func _resolve_ship_interior_profile(zone: String) -> String:
	match zone:
		"engine", "codag", "machinery", "aux", "fuel", "sub":
			return "sub"
		"living", "home", "quarters", "wardroom", "sickbay", "galley", "mess", "cabin":
			return "home"
		"cafe":
			return "cafe"
		_:
			return "ops"


func _is_listener_underwater(pos: Vector3, in_interior: bool) -> bool:
	if in_interior or _ship_interior_active:
		return false
	if pos.y > 9.5:
		return false
	if pos.y < -10.5:
		return true
	var surf_y := OceanPhysics.sample_wave_height(pos.x, pos.z) if OceanPhysics != null else 0.0
	return pos.y < (surf_y - 0.85)


## Evaluates spatial ocean surf attenuation & all 6 Island Environmental Ambience channels.
## Called every 0.10s (and immediately on interior transitions); zero runtime allocations.
func update_spatial_ambience(listener_pos: Vector3, in_interior: bool, cur_bldg: String, underwater_override: int = -1) -> void:
	var cam_underwater := (underwater_override == 1) if underwater_override >= 0 else _is_listener_underwater(listener_pos, in_interior)
	var storm := clampf(GameState.storm_factor, 0.0, 1.0)
	var rain := clampf(GameState.rain_factor, 0.0, 1.0)
	var hr := fposmod(GameState.time_of_day, 24.0)
	var island_t := 0.0
	if OceanPhysics != null:
		island_t = OceanPhysics.get_normalized_island_t(listener_pos.x, listener_pos.z)
	last_island_t = island_t

	# 1. Distance-Attenuated Ocean Surf (V6.0 W1: lowered -7..-9 dB for clean iPhone balance!)
	# Calm coast ~ -18.5 dB, heavy storm max -12.5 dB, island interior (island_t < 0.68) ~ -39.8 dB
	var surf_gain := 0.0
	if in_interior:
		if cur_bldg == "commander_home":
			surf_gain = 0.08
		else:
			surf_gain = 0.0
	elif cam_underwater:
		surf_gain = 0.05
	else:
		var coast_t := smoothstep(0.68, 0.98, island_t)
		var storm_mul := lerpf(0.75, 1.45, storm)
		surf_gain = lerpf(0.085, 1.0, coast_t) * storm_mul
		if _ship_interior_active:
			surf_gain *= 0.14
	last_surf_gain = surf_gain
	if surf_gain <= 0.001:
		_target_surf_db = -72.0
	else:
		var surf_lin := surf_gain * (0.140 + clampf(GameState.wave_height * 0.032, 0.0, 0.075))
		_target_surf_db = clampf(linear_to_db(maxf(surf_lin, 0.0001)), -72.0, -12.5)

	# 2. Island Foliage Breeze & Ultra-Sparse Natural Birdsong (island_t < 0.92, daytime, calm, max -25.0 dB!)
	var foliage_gain := 0.0
	if not in_interior and not cam_underwater and island_t < 0.92:
		var day_fade := smoothstep(5.25, 5.75, hr) * (1.0 - smoothstep(17.75, 18.25, hr))
		var calm := (1.0 - storm) * (1.0 - rain * 0.75)
		var inland := 1.0 - smoothstep(0.76, 0.92, island_t)
		foliage_gain = clampf(day_fade * calm * inland, 0.0, 1.0)
		if _ship_interior_active:
			foliage_gain *= 0.14
	last_foliage_gain = foliage_gain
	_target_foliage_db = clampf(linear_to_db(maxf(foliage_gain * 0.056, 0.0001)), -72.0, -25.0) if foliage_gain > 0.01 else -72.0

	# 3. Coastal Seagull Eligibility (island_t > 0.78, daytime 05:30-18:00, non-storm)
	var seagull_gain := 0.0
	if not in_interior and not cam_underwater and island_t > 0.78 and hr >= 5.5 and hr <= 18.0 and storm < 0.55 and rain < 0.50:
		seagull_gain = smoothstep(0.78, 1.05, island_t) * (1.0 - storm)
		if _ship_interior_active:
			seagull_gain *= 0.14
	last_seagull_gain = seagull_gain

	# 4. Night Crickets & Tropical Insects (island_t < 0.92, night 18:30-05:00, calm, soft ceiling -24.0 dB!)
	var crickets_gain := 0.0
	if not in_interior and not cam_underwater and island_t < 0.92:
		var night_fade := 0.0
		if hr >= 18.2:
			night_fade = smoothstep(18.2, 18.8, hr)
		elif hr <= 5.3:
			night_fade = 1.0 - smoothstep(4.7, 5.3, hr)
		var calm_n := (1.0 - storm) * (1.0 - rain * 0.85)
		var inland_n := 1.0 - smoothstep(0.78, 0.92, island_t)
		crickets_gain = clampf(night_fade * calm_n * inland_n, 0.0, 1.0)
		if _ship_interior_active:
			crickets_gain *= 0.14
	last_crickets_gain = crickets_gain
	_target_crickets_db = clampf(linear_to_db(maxf(crickets_gain * 0.063, 0.0001)), -72.0, -24.0) if crickets_gain > 0.01 else -72.0

	# 5. Chua Truong Sa Bronze Bell proximity (within 55m of (118, -192))
	var pagoda_gain := 0.0
	if not in_interior and not cam_underwater:
		var pdx := listener_pos.x - PAGODA_POS.x
		var pdz := listener_pos.z - PAGODA_POS.y
		var pdist := sqrt(pdx * pdx + pdz * pdz)
		if pdist < PAGODA_BELL_RADIUS:
			pagoda_gain = (1.0 - clampf(pdist / PAGODA_BELL_RADIUS, 0.0, 1.0)) * (1.0 - storm * 0.45)
			if _ship_interior_active:
				pagoda_gain *= 0.14
	if pagoda_gain > 0.05 and not _was_near_pagoda:
		# Greet visitors shortly after stepping into the peaceful Pagoda grounds
		_pagoda_bell_timer = minf(_pagoda_bell_timer, _amb_rng.randf_range(2.2, 4.2))
	_was_near_pagoda = pagoda_gain > 0.05
	last_pagoda_gain = pagoda_gain

	# 6. Town & Quan Nuoc Daytime Activity Murmur (outdoors near Town/Cafe during daytime)
	var town_gain := 0.0
	if not in_interior and not cam_underwater and hr >= 6.5 and hr <= 20.5:
		var tdx := listener_pos.x - TOWN_CENTER_POS.x
		var tdz := listener_pos.z - TOWN_CENTER_POS.y
		var town_prox := 1.0 - smoothstep(18.0, TOWN_MURMUR_RADIUS, sqrt(tdx * tdx + tdz * tdz))
		var cdx := listener_pos.x - CAFE_POS.x
		var cdz := listener_pos.z - CAFE_POS.y
		var cafe_prox := 1.0 - smoothstep(8.0, CAFE_MURMUR_RADIUS, sqrt(cdx * cdx + cdz * cdz))
		var busy_day := smoothstep(6.5, 7.2, hr) * (1.0 - smoothstep(19.5, 20.5, hr))
		var calm_t := (1.0 - storm * 0.85) * (1.0 - rain * 0.70)
		town_gain = clampf(maxf(town_prox * 0.82, cafe_prox) * busy_day * calm_t, 0.0, 1.0)
		if _ship_interior_active:
			town_gain *= 0.14
	last_town_gain = town_gain
	_target_town_db = clampf(linear_to_db(maxf(town_gain * 0.17, 0.0001)), -72.0, -15.5) if town_gain > 0.01 else -72.0

	# 7. Indoor Room Tone (Ultra-soft HVAC/fan/hull warmth -25 dB, zero electronic beeps!)
	if in_interior:
		var prof := _resolve_indoor_profile(cur_bldg)
		last_indoor_profile = prof
		_apply_indoor_tone_stream(prof)
		match prof:
			"sub":
				_target_indoor_db = -25.0
			"cafe":
				_target_indoor_db = -20.5
			"ops":
				_target_indoor_db = -25.0
			"civic":
				_target_indoor_db = -26.0
			_:
				_target_indoor_db = -24.5
	elif _ship_interior_active:
		var ship_prof := _resolve_ship_interior_profile(_ship_interior_zone)
		last_indoor_profile = "ship_" + ship_prof
		_apply_indoor_tone_stream(ship_prof)
		match ship_prof:
			"sub":
				_target_indoor_db = -23.5
			"ops":
				_target_indoor_db = -24.5
			_:
				_target_indoor_db = -25.5
	else:
		last_indoor_profile = "none"
		_target_indoor_db = -72.0


func _tick_periodic_island_cues(dt: float) -> void:
	if _cinematic_active or _cinematic_duck > 0.05:
		return
	var ship_muffle_db := -16.0 if _ship_interior_active else 0.0
	if last_seagull_gain > 0.04:
		_seagull_timer -= dt
		if _seagull_timer <= 0.0:
			_seagull_timer = _amb_rng.randf_range(9.5, 17.5)
			if not _is_headless and _seagull_player != null:
				if _wav_seagull == null:
					_wav_seagull = _gen_seagull_call(1.25)
				if _wav_seagull != null:
					_seagull_player.stream = _wav_seagull
					_seagull_player.pitch_scale = _amb_rng.randf_range(0.90, 1.12)
					_seagull_player.volume_db = lerpf(-21.5, -12.0, clampf(last_seagull_gain, 0.0, 1.0)) + ship_muffle_db
					_seagull_player.play()
	else:
		_seagull_timer = maxf(_seagull_timer, 3.0)

	if last_pagoda_gain > 0.04:
		_pagoda_bell_timer -= dt
		if _pagoda_bell_timer <= 0.0:
			_pagoda_bell_timer = _amb_rng.randf_range(17.0, 26.0)
			if not _is_headless and _pagoda_bell_player != null:
				if _wav_pagoda_bell == null:
					_wav_pagoda_bell = _gen_pagoda_bell(3.4)
				if _wav_pagoda_bell != null:
					_pagoda_bell_player.stream = _wav_pagoda_bell
					_pagoda_bell_player.pitch_scale = _amb_rng.randf_range(0.985, 1.015)
					_pagoda_bell_player.volume_db = lerpf(-25.5, -7.5, clampf(last_pagoda_gain, 0.0, 1.0)) + ship_muffle_db
					_pagoda_bell_player.play()
	else:
		_pagoda_bell_timer = maxf(_pagoda_bell_timer, 3.5)


func _process(delta: float) -> void:
	if not _initialized:
		return
	var dt := minf(delta, 0.1)
	if _guitar_boost_timer > 0.0:
		_guitar_boost_timer = maxf(0.0, _guitar_boost_timer - dt)

	# 0. Drain background ambient loops & tick Cinematic Heroic Score every frame (zero alloc once done)
	_poll_bg_ambient_synth()
	_tick_cinematic_score(dt)

	# NOTE: Master volume is applied ONCE via AudioServer Master Bus (GameState.apply_master_volume)!
	var in_interior := InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active()
	var cur_bldg := InteriorManager.current_building_id if in_interior else ""
	var ctx_changed := (in_interior != _prev_in_interior) or (cur_bldg != _prev_bldg_id) or (_ship_interior_active != _prev_ship_interior_active) or (_ship_interior_zone != _prev_ship_interior_zone)

	# Throttle ambient volume mix lerps & 3D spatial updates to 20 Hz (instant on interior/hull transitions)
	_mix_lerp_accum += dt
	_amb_eval_accum += dt
	if not ctx_changed and _mix_lerp_accum < MIX_LERP_INTERVAL:
		return
	var mix_dt := minf(_mix_lerp_accum, 0.15)
	_mix_lerp_accum = 0.0

	var cine_duck_surf := -12.0 * _cinematic_duck
	var cine_duck_amb := -18.0 * _cinematic_duck
	var cine_duck_veh := -16.0 * _cinematic_duck
	var listener_pos := _get_listener_pos()
	var cam_underwater := _is_listener_underwater(listener_pos, in_interior)

	# Spatial ambience evaluation throttled to every 0.10s (plus instant update on building/ship-hull transitions)
	if _amb_eval_accum >= AMB_EVAL_INTERVAL or ctx_changed:
		_amb_eval_accum = 0.0
		_prev_in_interior = in_interior
		_prev_bldg_id = cur_bldg
		_prev_ship_interior_active = _ship_interior_active
		_prev_ship_interior_zone = _ship_interior_zone
		update_spatial_ambience(listener_pos, in_interior, cur_bldg, 1 if cam_underwater else 0)

	# Smoothly blend spatial surf & island ambience channels
	var fade_rate := minf(mix_dt * 4.5, 1.0)
	_surf_player.volume_db = lerpf(_surf_player.volume_db, maxf(_target_surf_db + cine_duck_surf, -72.0), fade_rate)
	_foliage_birds_player.volume_db = lerpf(_foliage_birds_player.volume_db, maxf(_target_foliage_db + cine_duck_amb, -72.0), minf(mix_dt * 3.2, 1.0))
	_crickets_player.volume_db = lerpf(_crickets_player.volume_db, maxf(_target_crickets_db + cine_duck_amb, -72.0), minf(mix_dt * 3.0, 1.0))
	_town_murmur_player.volume_db = lerpf(_town_murmur_player.volume_db, maxf(_target_town_db + cine_duck_amb, -72.0), minf(mix_dt * 3.5, 1.0))
	_indoor_tone_player.volume_db = lerpf(_indoor_tone_player.volume_db, maxf(_target_indoor_db + cine_duck_amb, -72.0), minf(mix_dt * 5.0, 1.0))
	_sync_pause_2d(_surf_player)
	_sync_pause_2d(_foliage_birds_player)
	_sync_pause_2d(_crickets_player)
	_sync_pause_2d(_town_murmur_player)
	_sync_pause_2d(_indoor_tone_player)
	_tick_periodic_island_cues(mix_dt)

	# 2. Storm Howling Wind Loop
	var wind_intensity := clampf(GameState.storm_factor * 0.85 + GameState.rain_factor * 0.35 + maxf(GameState.wind_strength - 0.55, 0.0) * 0.35, 0.0, 1.0)
	if in_interior:
		wind_intensity *= 0.10 if cur_bldg == "submarine_interior" else 0.22
	elif _ship_interior_active:
		wind_intensity *= 0.14
	elif cam_underwater:
		wind_intensity = 0.0
	var wind_db := linear_to_db(maxf(wind_intensity * 0.40, 0.0001)) if wind_intensity > 0.03 else -65.0
	_wind_player.volume_db = lerpf(_wind_player.volume_db, clampf(wind_db + cine_duck_amb, -65.0, -7.0), minf(mix_dt * 3.5, 1.0))
	_sync_pause_2d(_wind_player)

	# 3. Tropical Rain Patter Loop (driven by GameState.rain_factor)
	var rain_intensity := clampf(GameState.rain_factor, 0.0, 1.0)
	if in_interior:
		rain_intensity *= 0.0 if cur_bldg == "submarine_interior" else 0.26
	elif _ship_interior_active:
		rain_intensity *= 0.14
	elif cam_underwater:
		rain_intensity = 0.0
	var rain_db := linear_to_db(maxf(rain_intensity * 0.36, 0.0001)) if rain_intensity > 0.04 else -65.0
	_rain_player.volume_db = lerpf(_rain_player.volume_db, clampf(rain_db + cine_duck_amb, -65.0, -8.0), minf(mix_dt * 4.0, 1.0))
	_sync_pause_2d(_rain_player)

	# 4. Cultural Night Acoustic Guitar Loop inside Nhà Văn Hóa (library_hall)
	var cultural_night := GameState.time_of_day >= 18.25 and GameState.time_of_day <= 21.5
	var guitar_boost_ok := _guitar_boost_timer > 0.0 and not cam_underwater and (not in_interior or cur_bldg in ["library_hall", "commander_home"])
	var play_guitar_amb := (in_interior and cur_bldg == "library_hall" and cultural_night) or guitar_boost_ok
	var guitar_db := -10.5 if play_guitar_amb else -68.0
	_guitar_loop_player.volume_db = lerpf(_guitar_loop_player.volume_db, clampf(guitar_db + cine_duck_amb, -68.0, -6.0), minf(mix_dt * 3.0, 1.0))
	_sync_pause_2d(_guitar_loop_player)

	# 5. Update 3D Spatial Audio Sources (Jeep, EC-225, CASA-212, CQ-01 — boosted +2.5..+3.5 dB over surf!)
	var exterior_mute := in_interior or cam_underwater
	var ship_hull_atten := -16.0 if (_ship_interior_active and not in_interior) else 0.0
	if is_instance_valid(_jeep_audio_3d) and is_instance_valid(_jeep_ref):
		var jeep_active := bool(_jeep_ref.get("_is_controlled"))
		var speed := 0.0
		if _jeep_ref is RigidBody3D:
			speed = (_jeep_ref as RigidBody3D).linear_velocity.length()
		var target_db := -65.0 if exterior_mute or (not jeep_active and speed < 0.4) else clampf(-11.0 + minf(speed * 0.48, 5.5) + cine_duck_veh + ship_hull_atten, -65.0, -3.5)
		_jeep_audio_3d.volume_db = lerpf(_jeep_audio_3d.volume_db, target_db, minf(mix_dt * 6.0, 1.0))
		_jeep_audio_3d.pitch_scale = clampf(0.82 + speed * 0.048, 0.80, 1.95)
		_sync_pause_3d(_jeep_audio_3d)

	if is_instance_valid(_kamaz_audio_3d) and is_instance_valid(_kamaz_ref):
		var kamaz_active := bool(_kamaz_ref.get("_is_controlled"))
		var k_speed := 0.0
		if _kamaz_ref is RigidBody3D:
			k_speed = (_kamaz_ref as RigidBody3D).linear_velocity.length()
		var k_cabin_damp := -3.5 if bool(_kamaz_ref.get("_is_cabin_cam")) else 0.0
		var k_target_db := -65.0 if exterior_mute or (not kamaz_active and k_speed < 0.35) else clampf(-11.5 + minf(k_speed * 0.56, 6.2) + k_cabin_damp + cine_duck_veh + ship_hull_atten, -65.0, -3.2)
		_kamaz_audio_3d.volume_db = lerpf(_kamaz_audio_3d.volume_db, k_target_db, minf(mix_dt * 5.5, 1.0))
		_kamaz_audio_3d.pitch_scale = clampf(0.76 + k_speed * 0.052, 0.74, 1.58)
		_sync_pause_3d(_kamaz_audio_3d)

	if is_instance_valid(_heli_audio_3d) and is_instance_valid(_heli_ref):
		var rpm := float(_heli_ref.get("_rotor_rpm"))
		var target_db := -65.0 if exterior_mute or rpm < 0.06 else clampf(-19.0 + rpm * 16.0 + cine_duck_veh + ship_hull_atten, -65.0, -2.5)
		_heli_audio_3d.volume_db = lerpf(_heli_audio_3d.volume_db, target_db, minf(mix_dt * 4.5, 1.0))
		_heli_audio_3d.pitch_scale = clampf(0.55 + rpm * 0.72, 0.50, 1.35)
		_sync_pause_3d(_heli_audio_3d)

	if is_instance_valid(_casa_audio_3d) and is_instance_valid(_casa_ref):
		var prop_rpm := float(_casa_ref.get("_prop_rpm_norm"))
		var target_db := -65.0 if exterior_mute or prop_rpm < 0.12 else clampf(-21.0 + prop_rpm * 15.5 + cine_duck_veh + ship_hull_atten, -65.0, -3.0)
		_casa_audio_3d.volume_db = lerpf(_casa_audio_3d.volume_db, target_db, minf(mix_dt * 4.5, 1.0))
		_casa_audio_3d.pitch_scale = clampf(0.68 + prop_rpm * 0.65, 0.65, 1.42)
		_sync_pause_3d(_casa_audio_3d)

	if is_instance_valid(_cq_audio_3d) and is_instance_valid(_cq_ref):
		var cq_ctrl := bool(_cq_ref.get("_is_controlling"))
		var cq_spd := absf(float(_cq_ref.get("_speed_mps")))
		var cq_target_db := -65.0 if exterior_mute or (not cq_ctrl and cq_spd < 0.3) else clampf(-13.5 + minf(cq_spd * 0.58, 9.5) + cine_duck_veh + ship_hull_atten, -65.0, -3.5)
		_cq_audio_3d.volume_db = lerpf(_cq_audio_3d.volume_db, cq_target_db, minf(mix_dt * 5.5, 1.0))
		_cq_audio_3d.pitch_scale = clampf(0.76 + cq_spd * 0.055, 0.72, 1.85)
		_sync_pause_3d(_cq_audio_3d)

	# 6. Warm Low-Frequency Marine Diesel Engine Loop when piloting CSB 8002 or Kilo 636
	if is_instance_valid(_marine_engine_player):
		var marine_db := -72.0
		var marine_pitch := 0.80
		if not in_interior:
			var csb_ctrl := is_instance_valid(_csb_ref) and bool(_csb_ref.get("_is_controlling"))
			var sub_ctrl := is_instance_valid(_sub_ref) and bool(_sub_ref.get("_is_controlling"))
			if csb_ctrl:
				var csb_spd := absf(float(_csb_ref.get("_speed_mps")))
				var csb_moored := bool(_csb_ref.get("_is_moored_at_berth"))
				var csb_n := clampf(csb_spd / 14.5, 0.0, 1.0)
				var cabin_damp := -2.5 if (bool(_csb_ref.get("_is_walking_onboard")) or int(_csb_ref.get("_cam_mode")) == 1) else 0.0
				marine_db = (-27.0 if (csb_moored and csb_n < 0.015) else lerpf(-21.5, -9.5, sqrt(csb_n))) + cabin_damp
				marine_pitch = lerpf(0.78, 1.22, csb_n)
			elif sub_ctrl:
				var sub_spd := absf(float(_sub_ref.get("_speed_mps")))
				var sub_depth := float(_sub_ref.get("_current_depth"))
				var sub_moored := bool(_sub_ref.get("_is_moored_at_berth"))
				var sub_n := clampf(sub_spd / 16.5, 0.0, 1.0)
				if sub_depth > 12.0:
					# Stealth electric motor underwater: warm low purr (+5.0 dB vs V6.0)
					marine_db = lerpf(-26.0, -14.5, sqrt(sub_n))
					marine_pitch = lerpf(0.66, 1.02, sub_n)
				else:
					marine_db = -28.0 if (sub_moored and sub_n < 0.015) else lerpf(-22.5, -10.5, sqrt(sub_n))
					marine_pitch = lerpf(0.74, 1.16, sub_n)
		elif cur_bldg == "submarine_interior" and GameState.sub_speed > 0.4:
			# Muffled low diesel-electric propulsion hum inside Kilo 636 compartments while underway (-24..-18 dB)
			var sub_n := clampf(GameState.sub_speed / 16.5, 0.0, 1.0)
			marine_db = lerpf(-24.0, -18.0, sqrt(sub_n))
			marine_pitch = lerpf(0.64, 0.94, sub_n) if GameState.sub_depth > 12.0 else lerpf(0.70, 1.04, sub_n)
		_marine_engine_player.volume_db = lerpf(_marine_engine_player.volume_db, maxf(marine_db + cine_duck_veh, -72.0), minf(mix_dt * 4.5, 1.0))
		_marine_engine_player.pitch_scale = lerpf(_marine_engine_player.pitch_scale, marine_pitch, minf(mix_dt * 4.0, 1.0))
		_sync_pause_2d(_marine_engine_player)


# ==============================================================================
# PUBLIC ONE-SHOT AUDIO API (Single-stage Master Bus attenuation!)
# ==============================================================================
func _play_cue(wav: AudioStreamWAV, gain_db: float = -6.0, use_secondary: bool = false, pitch: float = 1.0) -> void:
	if wav == null or _is_headless:
		return
	var p := _sfx_secondary if use_secondary else _sfx_player
	if p == null:
		return
	p.stream = wav
	p.pitch_scale = pitch
	p.volume_db = clampf(gain_db, -40.0, 0.0)
	p.play()


func play_flag_bugle() -> void:
	if _is_headless:
		return
	if _wav_bugle == null:
		_wav_bugle = _gen_flag_bugle_motif()
	_play_cue(_wav_bugle, -5.0, false)


func play_ship_horn() -> void:
	if _is_headless:
		return
	if _wav_ship_horn == null:
		_wav_ship_horn = _gen_ship_horn(2.1)
	_play_cue(_wav_ship_horn, -3.0, false)


func play_jeep_horn() -> void:
	if _is_headless:
		return
	if _wav_jeep_horn == null:
		_wav_jeep_horn = _gen_jeep_horn(0.36)
	_play_cue(_wav_jeep_horn, -3.5, true)


func play_truck_horn() -> void:
	if _is_headless:
		return
	if _wav_truck_horn == null:
		_wav_truck_horn = _gen_truck_horn(0.72)
	_play_cue(_wav_truck_horn, -2.5, true)


func play_sonar_ping() -> void:
	if _is_headless:
		return
	if _wav_sonar == null:
		_wav_sonar = _gen_sonar_ping(1.45)
	_play_cue(_wav_sonar, -6.5, true)


func play_whale_song() -> void:
	if _is_headless:
		return
	if _wav_whale == null:
		_wav_whale = _gen_blue_whale_song(2.6)
	_play_cue(_wav_whale, -6.0, true)


func play_guitar_chord() -> void:
	_guitar_boost_timer = 16.0
	if _is_headless:
		return
	if _wav_guitar_strum == null:
		_wav_guitar_strum = _gen_guitar_chord_strum(1.35)
	_play_cue(_wav_guitar_strum, -6.5, true)


func play_alert_siren() -> void:
	if _suppress_alert_siren or _is_headless:
		return
	var now := Time.get_ticks_msec()
	if now - _last_siren_msec < 600:
		return
	_last_siren_msec = now
	if _wav_siren == null:
		_wav_siren = _gen_naval_siren(1.4)
	_play_cue(_wav_siren, -6.0, false)


func play_footstep(surface: String = "concrete") -> void:
	if _footstep_player == null or _is_headless:
		return
	var wav := _wav_step_concrete
	var gain := -12.5
	if surface == "grass":
		wav = _wav_step_grass
		gain = -13.5
	elif surface == "wood":
		wav = _wav_step_wood
		gain = -11.5
	if wav == null:
		return
	_footstep_player.stream = wav
	_footstep_player.pitch_scale = _step_rng.randf_range(0.92, 1.08)
	_footstep_player.volume_db = gain
	_footstep_player.play()


func play_door_sound(opening: bool = true) -> void:
	_play_cue(_wav_door_open if opening else _wav_door_close, -10.5, true, _step_rng.randf_range(0.96, 1.04))


func play_ui_click() -> void:
	if _ui_sfx_player == null or _wav_ui_click == null or _is_headless:
		return
	_ui_sfx_player.stream = _wav_ui_click
	_ui_sfx_player.pitch_scale = _step_rng.randf_range(0.97, 1.03)
	_ui_sfx_player.volume_db = -14.5
	_ui_sfx_player.play()


func play_vls_launch() -> void:
	if _is_headless:
		return
	if _wav_vls_launch == null:
		_wav_vls_launch = _gen_vls_launch_wav(1.35)
	_play_cue(_wav_vls_launch, -4.5, false)


func play_torpedo_launch() -> void:
	if _is_headless:
		return
	if _wav_torp_launch == null:
		_wav_torp_launch = _gen_torpedo_launch_wav(0.95)
	_play_cue(_wav_torp_launch, -5.5, true)


func _play_missile_cue(wav: AudioStreamWAV, gain_db: float = -4.0, pitch: float = 1.0, prefer_secondary: bool = false) -> void:
	if wav == null or _is_headless:
		return
	var p: AudioStreamPlayer = null
	if prefer_secondary:
		if _sfx_secondary != null and not _sfx_secondary.playing:
			p = _sfx_secondary
		elif _missile_sfx_player_2 != null and not _missile_sfx_player_2.playing:
			p = _missile_sfx_player_2
		else:
			p = _sfx_secondary if _sfx_secondary != null else _missile_sfx_player
	else:
		if _missile_sfx_player != null and not _missile_sfx_player.playing:
			p = _missile_sfx_player
		elif _missile_sfx_player_2 != null and not _missile_sfx_player_2.playing:
			p = _missile_sfx_player_2
		elif _sfx_player != null and not _sfx_player.playing:
			p = _sfx_player
		else:
			p = _missile_sfx_player_2 if _missile_sfx_player_2 != null else _missile_sfx_player
	if p == null:
		return
	p.stream = wav
	p.pitch_scale = pitch
	p.volume_db = clampf(gain_db, -40.0, 0.0)
	p.play()


func play_cannon_76mm() -> void:
	if _is_headless:
		return
	if _wav_cannon_76mm == null:
		_wav_cannon_76mm = _gen_cannon_76mm_wav(0.95)
	_play_missile_cue(_wav_cannon_76mm, -3.0, _step_rng.randf_range(0.96, 1.04), false)


func play_cold_launch_thump() -> void:
	if _is_headless:
		return
	if _wav_cold_launch == null:
		_wav_cold_launch = _gen_cold_launch_thump_wav(0.55)
	_play_missile_cue(_wav_cold_launch, -3.5, _step_rng.randf_range(0.97, 1.03), false)


func play_attitude_thruster() -> void:
	if _is_headless:
		return
	if _wav_attitude_thruster == null:
		_wav_attitude_thruster = _gen_attitude_thruster_wav(0.65)
	_play_missile_cue(_wav_attitude_thruster, -5.5, _step_rng.randf_range(0.97, 1.04), true)


func play_ramjet_ignition() -> void:
	if _is_headless:
		return
	if _wav_ramjet_ignition == null:
		_wav_ramjet_ignition = _gen_ramjet_ignition_wav(2.40)
	_play_missile_cue(_wav_ramjet_ignition, -3.2, _step_rng.randf_range(0.98, 1.03), false)


func play_radar_lock_tone() -> void:
	if _is_headless:
		return
	if _wav_radar_lock == null:
		_wav_radar_lock = _gen_radar_lock_tone_wav(0.38)
	_play_missile_cue(_wav_radar_lock, -8.0, 1.0, true)


func play_missile_explosion() -> void:
	if _is_headless:
		return
	if _wav_missile_explosion == null:
		_wav_missile_explosion = _gen_missile_explosion_wav(2.10)
	_play_missile_cue(_wav_missile_explosion, -2.5, _step_rng.randf_range(0.95, 1.05), false)


func play_curb_bump(intensity: float = 1.0) -> void:
	if _wav_curb_bump == null or _is_headless:
		return
	var gain_db := lerpf(-17.0, -9.5, clampf(intensity, 0.0, 1.0))
	_play_cue(_wav_curb_bump, gain_db, true, _step_rng.randf_range(0.92, 1.08))


func play_volleyball_hit(world_pos: Vector3 = Vector3.ZERO) -> void:
	if _is_headless:
		return
	var gain_db := -9.5
	if world_pos != Vector3.ZERO:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var dist := cam.global_position.distance_to(world_pos)
			if dist > 48.0:
				return
			gain_db = lerpf(-8.5, -28.0, clampf((dist - 5.0) / 43.0, 0.0, 1.0))
	if _wav_volleyball_hit == null:
		_wav_volleyball_hit = _gen_volleyball_hit_wav()
	_play_cue(_wav_volleyball_hit, gain_db, true, _step_rng.randf_range(0.94, 1.07))


func play_dog_bark(world_pos: Vector3 = Vector3.INF) -> void:
	if _is_headless:
		return
	var gain_db := -8.0
	if world_pos != Vector3.INF and world_pos.is_finite():
		var dist := _get_listener_pos().distance_to(world_pos)
		if dist > 45.0:
			return
		gain_db = lerpf(-6.5, -28.0, clampf((dist - 4.0) / 41.0, 0.0, 1.0))
	if _wav_dog_bark == null:
		_wav_dog_bark = _gen_dog_bark_wav()
	_play_cue(_wav_dog_bark, gain_db, true, _step_rng.randf_range(0.94, 1.08))


func play_dog_whimper(world_pos: Vector3 = Vector3.INF) -> void:
	if _is_headless:
		return
	var gain_db := -10.0
	if world_pos != Vector3.INF and world_pos.is_finite():
		var dist := _get_listener_pos().distance_to(world_pos)
		if dist > 45.0:
			return
		gain_db = lerpf(-8.5, -30.0, clampf((dist - 4.0) / 41.0, 0.0, 1.0))
	if _wav_dog_whimper == null:
		_wav_dog_whimper = _gen_dog_whimper_wav()
	_play_cue(_wav_dog_whimper, gain_db, true, _step_rng.randf_range(0.96, 1.06))


func play_family_affection_chime() -> void:
	if _is_headless:
		return
	if _wav_family_affection_chime == null:
		_wav_family_affection_chime = _gen_family_affection_chime_wav()
	_play_cue(_wav_family_affection_chime, -9.5, true, 1.0)


func play_promotion_fanfare() -> void:
	if _is_headless:
		return
	if _wav_promotion_fanfare == null:
		_wav_promotion_fanfare = _gen_promotion_fanfare_wav()
	_play_cue(_wav_promotion_fanfare, -4.5, false, 1.0)


func play_cctv_switch() -> void:
	if _ui_sfx_player == null or _is_headless:
		return
	if _wav_cctv_switch == null:
		_wav_cctv_switch = _gen_cctv_switch_wav()
	if _wav_cctv_switch == null:
		return
	_ui_sfx_player.stream = _wav_cctv_switch
	_ui_sfx_player.pitch_scale = _step_rng.randf_range(0.97, 1.03)
	_ui_sfx_player.volume_db = -11.0
	_ui_sfx_player.play()


func play_sleep_night_crickets() -> void:
	if _is_headless:
		return
	if _wav_sleep_night_crickets == null:
		_wav_sleep_night_crickets = _gen_sleep_night_crickets_wav()
	_play_cue(_wav_sleep_night_crickets, -12.0, true, 1.0)


func play_oil_esd_alarm() -> void:
	if _is_headless:
		return
	var now := Time.get_ticks_msec()
	if now - _last_oil_esd_msec < 450:
		return
	_last_oil_esd_msec = now
	if _wav_oil_esd_alarm == null:
		_wav_oil_esd_alarm = _gen_oil_esd_alarm_wav(1.30)
	_play_cue(_wav_oil_esd_alarm, -5.0, false, 1.0)


func play_oil_valve_click() -> void:
	if _is_headless:
		return
	if _wav_oil_valve_click == null:
		_wav_oil_valve_click = _gen_oil_valve_click_wav(0.18)
	_play_cue(_wav_oil_valve_click, -8.5, true, _step_rng.randf_range(0.96, 1.04))


## V8.8.0 Cached 2.0s seamless 16-bit PCM twin-turbofan jet turbine loop (0 external assets, cleaned in _exit_tree).
func get_jet_turbine_wav() -> AudioStreamWAV:
	if _wav_jet_turbine == null:
		_wav_jet_turbine = _gen_jet_turbine_loop(2.0)
	return _wav_jet_turbine


# ==============================================================================
# CINEMATIC HEROIC SYMPHONIC SCORE & STINGERS API (LAZY PCM, 0 MB AT STARTUP)
# ==============================================================================
func _cine_gain_to_db(gain: float) -> float:
	if gain <= 0.0005:
		return -72.0
	return clampf(CINEMATIC_SCORE_GAIN_DB + linear_to_db(gain), -72.0, 0.0)


func _get_or_gen_cinematic_movement(idx: int, check_gen: int = -1) -> AudioStreamWAV:
	var slot := clampi(idx, 1, 5) - 1
	if check_gen < 0 and _cinematic_wavs[slot] != null:
		return _cinematic_wavs[slot]
	var wav: AudioStreamWAV = null
	match slot + 1:
		1:
			wav = _gen_cinematic_movement_1(check_gen)
		2:
			wav = _gen_cinematic_movement_2(check_gen)
		3:
			wav = _gen_cinematic_movement_3(check_gen)
		4:
			wav = _gen_cinematic_movement_4(check_gen)
		5:
			wav = _gen_cinematic_movement_5(check_gen)
	if check_gen < 0:
		_cinematic_wavs[slot] = wav
	return wav


func _get_cine_gen() -> int:
	_cine_mutex.lock()
	var g := _cine_gen
	_cine_mutex.unlock()
	return g


func _bump_cine_gen() -> int:
	_cine_mutex.lock()
	_cine_gen += 1
	var g := _cine_gen
	_cine_mutex.unlock()
	return g


func _publish_cine_stinger(gen_snap: int, key: String, wav: AudioStreamWAV) -> void:
	if wav == null:
		return
	_cine_mutex.lock()
	if gen_snap == _cine_gen:
		_cine_bg_stingers_result[key] = wav
	_cine_mutex.unlock()


func _commit_cine_stinger_pack(pack: Dictionary) -> void:
	if pack.has("chime_mil") and _wav_cine_chime_mil == null:
		_wav_cine_chime_mil = pack["chime_mil"] as AudioStreamWAV
	if pack.has("chime_civ") and _wav_cine_chime_civ == null:
		_wav_cine_chime_civ = pack["chime_civ"] as AudioStreamWAV
	if pack.has("radar_alert") and _wav_cine_radar_alert == null:
		_wav_cine_radar_alert = pack["radar_alert"] as AudioStreamWAV
	if pack.has("turboprop") and _wav_cine_turboprop == null:
		_wav_cine_turboprop = pack["turboprop"] as AudioStreamWAV
	if pack.has("missile_thunder") and _wav_cine_missile_thunder == null:
		_wav_cine_missile_thunder = pack["missile_thunder"] as AudioStreamWAV
	if pack.has("volleyball_cheer") and _wav_cine_volleyball_cheer == null:
		_wav_cine_volleyball_cheer = pack["volleyball_cheer"] as AudioStreamWAV
	if pack.has("finale_hit") and _wav_cine_finale_hit == null:
		_wav_cine_finale_hit = pack["finale_hit"] as AudioStreamWAV


func _start_bg_cinematic_stingers() -> void:
	if _is_headless or _cine_stingers_ready or _cine_bg_stingers_task_id != -1:
		return
	var gen_snap := _get_cine_gen()
	_cine_bg_stingers_gen = gen_snap
	_cine_mutex.lock()
	_cine_bg_stingers_result.clear()
	_cine_mutex.unlock()
	# Publish each stinger incrementally so early chimes commit immediately without waiting on 3.4s finale_hit!
	_cine_bg_stingers_task_id = WorkerThreadPool.add_task(func() -> void:
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "chime_mil", _gen_cine_chime_mil())
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "chime_civ", _gen_cine_chime_civ())
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "radar_alert", _gen_cine_radar_alert())
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "turboprop", _gen_cine_turboprop())
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "missile_thunder", _gen_cine_missile_thunder())
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "volleyball_cheer", _gen_cine_volleyball_cheer())
		if gen_snap != _get_cine_gen():
			return
		_publish_cine_stinger(gen_snap, "finale_hit", _gen_cine_finale_hit())
	)


func _start_bg_cinematic_synth(idx: int) -> void:
	var target := clampi(idx, 1, 5)
	if _cinematic_wavs[target - 1] != null:
		return
	var cur_gen := _get_cine_gen()
	if _cine_bg_task_id != -1:
		if _cine_bg_movement == target and _cine_bg_gen == cur_gen:
			return
		return
	_cine_bg_movement = target
	_cine_bg_gen = cur_gen
	_cine_mutex.lock()
	_cine_bg_result = null
	_cine_mutex.unlock()
	var gen_snap := cur_gen
	_cine_bg_task_id = WorkerThreadPool.add_task(func() -> void:
		var built := _get_or_gen_cinematic_movement(target, gen_snap)
		if gen_snap == _get_cine_gen():
			_cine_mutex.lock()
			_cine_bg_result = built
			_cine_mutex.unlock()
	)


func _poll_bg_cinematic_synth() -> void:
	# 1. Drain incrementally published stingers every frame (early chimes commit immediately without waiting on finale_hit!)
	if _cine_bg_stingers_task_id != -1:
		var st_done := WorkerThreadPool.is_task_completed(_cine_bg_stingers_task_id)
		if st_done:
			WorkerThreadPool.wait_for_task_completion(_cine_bg_stingers_task_id)
			_cine_bg_stingers_task_id = -1
		var st_gen := _cine_bg_stingers_gen
		_cine_mutex.lock()
		var has_st := not _cine_bg_stingers_result.is_empty()
		var pack: Dictionary = {}
		if has_st:
			pack = _cine_bg_stingers_result
			_cine_bg_stingers_result = {}
		_cine_mutex.unlock()
		var gen_ok := (st_gen == _get_cine_gen()) and _cinematic_active and not _cinematic_stopping
		if gen_ok and has_st:
			_commit_cine_stinger_pack(pack)
		if st_done:
			if gen_ok:
				_cine_stingers_ready = true
			elif _cinematic_active and not _cinematic_stopping and not _cine_stingers_ready:
				_start_bg_cinematic_stingers()

	# 2. Reap completed background orchestral movement task
	if _cine_bg_task_id == -1:
		return
	if not WorkerThreadPool.is_task_completed(_cine_bg_task_id):
		return
	WorkerThreadPool.wait_for_task_completion(_cine_bg_task_id)
	_cine_bg_task_id = -1
	_cine_mutex.lock()
	var built := _cine_bg_result
	_cine_bg_result = null
	_cine_mutex.unlock()
	var built_idx := _cine_bg_movement
	var built_gen := _cine_bg_gen
	_cine_bg_movement = 0
	if built == null or built_gen != _get_cine_gen() or not _cinematic_active or _cinematic_stopping:
		# Stale or cancelled synthesis -> drop immediately (0 MB retained)
		if _cinematic_active and not _cinematic_stopping:
			if _cine_pending_play_movement > 0:
				_start_bg_cinematic_synth(_cine_pending_play_movement)
			elif _cinematic_current_movement > 0:
				_maybe_prewarm_next_movement(_cinematic_current_movement)
		return
	if built_idx >= 1 and built_idx <= 5:
		_cinematic_wavs[built_idx - 1] = built
	# If playback or crossfade was waiting on this exact movement, launch seamlessly now!
	if _cine_pending_play_movement == built_idx:
		var do_switch := _cine_pending_is_switch
		_cine_pending_play_movement = 0
		_cine_pending_is_switch = false
		if do_switch and _cinematic_current_movement > 0:
			_begin_cinematic_crossfade(built_idx, built)
		else:
			_begin_cinematic_playback(built_idx, built)
	elif _cine_pending_play_movement > 0:
		_start_bg_cinematic_synth(_cine_pending_play_movement)


func _wait_and_clear_bg_cinematic_synth(blocking_wait: bool = false) -> void:
	_bump_cine_gen()
	_cine_pending_play_movement = 0
	_cine_pending_is_switch = false
	if blocking_wait:
		if _cine_bg_task_id != -1:
			WorkerThreadPool.wait_for_task_completion(_cine_bg_task_id)
			_cine_bg_task_id = -1
		if _cine_bg_stingers_task_id != -1:
			WorkerThreadPool.wait_for_task_completion(_cine_bg_stingers_task_id)
			_cine_bg_stingers_task_id = -1
		_cine_bg_movement = 0
	_cine_mutex.lock()
	_cine_bg_result = null
	_cine_bg_stingers_result = {}
	_cine_mutex.unlock()


func _maybe_prewarm_next_movement(current_idx: int) -> void:
	if _is_headless or not _cinematic_active or _cinematic_stopping or _cinematic_xfading:
		return
	var next_idx := current_idx + 1
	if next_idx <= 5 and _cinematic_wavs[next_idx - 1] == null:
		_start_bg_cinematic_synth(next_idx)


func _begin_cinematic_playback(idx: int, wav: AudioStreamWAV) -> void:
	_prune_unused_cinematic_movements(idx, 0)
	_cinematic_active = true
	_cinematic_active_slot = 0
	_cinematic_current_movement = idx
	_cinematic_outgoing_movement = 0
	_cinematic_xfading = false
	_cinematic_fade_in_active = true
	_cinematic_fade_in_t = 0.0
	_cinematic_gain_a = 0.0
	_cinematic_gain_b = 0.0
	if is_instance_valid(_cinematic_bgm_b):
		_cinematic_bgm_b.stop()
		_cinematic_bgm_b.stream_paused = false
		_cinematic_bgm_b.stream = null
		_cinematic_bgm_b.volume_db = -72.0
	if is_instance_valid(_cinematic_bgm_a):
		_cinematic_bgm_a.stop()
		_cinematic_bgm_a.stream_paused = false
		_cinematic_bgm_a.stream = wav
		_cinematic_bgm_a.pitch_scale = 1.0
		_cinematic_bgm_a.volume_db = -72.0
		if not _is_headless and wav != null:
			_cinematic_bgm_a.play()
			if _cinematic_paused:
				_cinematic_bgm_a.stream_paused = true
	_maybe_prewarm_next_movement(idx)


func _begin_cinematic_crossfade(idx: int, next_wav: AudioStreamWAV) -> void:
	var old_slot := _cinematic_active_slot
	var new_slot := 1 - old_slot
	var old_gain := _cinematic_gain_a if old_slot == 0 else _cinematic_gain_b
	var in_player := _cinematic_bgm_a if new_slot == 0 else _cinematic_bgm_b
	if is_instance_valid(in_player):
		in_player.stop()
		in_player.stream_paused = false
		in_player.stream = next_wav
		in_player.pitch_scale = 1.0
		in_player.volume_db = -72.0
		if not _is_headless and next_wav != null:
			in_player.play()
			if _cinematic_paused:
				in_player.stream_paused = true
	_cinematic_outgoing_movement = _cinematic_current_movement
	_cinematic_current_movement = idx
	_cinematic_active_slot = new_slot
	_cinematic_fade_in_active = false
	_cinematic_xfading = true
	_cinematic_xfade_t = 0.0
	_cinematic_xfade_out_start = maxf(old_gain, 0.05)
	if new_slot == 0:
		_cinematic_gain_a = 0.0
	else:
		_cinematic_gain_b = 0.0
	_prune_unused_cinematic_movements(_cinematic_current_movement, _cinematic_outgoing_movement)


func _prune_unused_cinematic_movements(keep_primary: int, keep_secondary: int = 0) -> void:
	for i in range(_cinematic_wavs.size()):
		var m_idx := i + 1
		if m_idx != keep_primary and m_idx != keep_secondary:
			_cinematic_wavs[i] = null


func _release_all_cinematic_audio(blocking_wait: bool = false) -> void:
	_wait_and_clear_bg_cinematic_synth(blocking_wait)
	_cine_stingers_ready = false
	for p in [_cinematic_bgm_a, _cinematic_bgm_b, _cinematic_stinger_player]:
		if is_instance_valid(p):
			p.stop()
			p.stream_paused = false
			p.stream = null
	if is_instance_valid(_cinematic_bgm_a):
		_cinematic_bgm_a.volume_db = -72.0
	if is_instance_valid(_cinematic_bgm_b):
		_cinematic_bgm_b.volume_db = -72.0
	if is_instance_valid(_cinematic_stinger_player):
		_cinematic_stinger_player.volume_db = -6.0
	if is_instance_valid(_ui_sfx_player) and (_ui_sfx_player.stream == _wav_cine_chime_mil or _ui_sfx_player.stream == _wav_cine_chime_civ):
		_ui_sfx_player.stop()
		_ui_sfx_player.stream = null
	for i in range(_cinematic_wavs.size()):
		_cinematic_wavs[i] = null
	_wav_cine_chime_mil = null
	_wav_cine_chime_civ = null
	_wav_cine_turboprop = null
	_wav_cine_radar_alert = null
	_wav_cine_missile_thunder = null
	_wav_cine_volleyball_cheer = null
	_wav_cine_finale_hit = null
	_cinematic_active = false
	_cinematic_paused = false
	_cinematic_stopping = false
	_cinematic_xfading = false
	_cinematic_xfade_t = 0.0
	_cinematic_xfade_out_start = 1.0
	_cinematic_fade_in_active = false
	_cinematic_fade_in_t = 0.0
	_cinematic_fade_out_t = 0.0
	_cinematic_current_movement = 0
	_cinematic_outgoing_movement = 0
	_cinematic_gain_a = 0.0
	_cinematic_gain_b = 0.0
	_cinematic_stop_start_a = 0.0
	_cinematic_stop_start_b = 0.0


func _apply_cinematic_volumes() -> void:
	if is_instance_valid(_cinematic_bgm_a):
		_cinematic_bgm_a.volume_db = _cine_gain_to_db(_cinematic_gain_a)
	if is_instance_valid(_cinematic_bgm_b):
		_cinematic_bgm_b.volume_db = _cine_gain_to_db(_cinematic_gain_b)


func _tick_cinematic_score(dt: float) -> void:
	# 0. Reap any completed non-blocking background synthesis task (0 ms main-thread stall)
	_poll_bg_cinematic_synth()

	# 1. Smooth ambience ducking factor (0.0 = normal gameplay, 1.0 = full cinematic trailer duck)
	var target_duck := 0.0
	if _cinematic_stopping:
		var rem := 1.0 - clampf(_cinematic_fade_out_t / maxf(_cinematic_fade_out_dur, 0.001), 0.0, 1.0)
		target_duck = rem
	elif _cinematic_active:
		target_duck = 1.0
	_cinematic_duck = move_toward(_cinematic_duck, target_duck, dt * 2.4)
	if _cinematic_duck < 0.0005 and target_duck <= 0.0:
		_cinematic_duck = 0.0

	if not _cinematic_active and not _cinematic_stopping:
		return

	# 2. Fade-out and complete RAM release on stop_cinematic_score()
	if _cinematic_stopping:
		_cinematic_fade_out_t += dt
		var rem := 1.0 - clampf(_cinematic_fade_out_t / maxf(_cinematic_fade_out_dur, 0.001), 0.0, 1.0)
		var env := 0.5 - 0.5 * cos(rem * PI)
		_cinematic_gain_a = _cinematic_stop_start_a * env
		_cinematic_gain_b = _cinematic_stop_start_b * env
		_apply_cinematic_volumes()
		if _cinematic_fade_out_t >= _cinematic_fade_out_dur:
			_release_all_cinematic_audio()
		return

	if _cinematic_paused:
		return

	# 3. Initial gentle fade-in (0.35s)
	if _cinematic_fade_in_active:
		_cinematic_fade_in_t += dt
		var u := clampf(_cinematic_fade_in_t / CINEMATIC_FADE_IN_SEC, 0.0, 1.0)
		var g := sin(u * PI * 0.5)
		if _cinematic_active_slot == 0:
			_cinematic_gain_a = g
			_cinematic_gain_b = 0.0
		else:
			_cinematic_gain_b = g
			_cinematic_gain_a = 0.0
		_apply_cinematic_volumes()
		if u >= 1.0:
			_cinematic_fade_in_active = false
		return

	# 4. Dual-player equal-power 0.80s crossfade between movements
	if _cinematic_xfading:
		_cinematic_xfade_t += dt
		var u := clampf(_cinematic_xfade_t / CINEMATIC_XFADE_SEC, 0.0, 1.0)
		var g_in := sin(u * PI * 0.5)
		var g_out := cos(u * PI * 0.5) * _cinematic_xfade_out_start
		if _cinematic_active_slot == 0:
			_cinematic_gain_a = g_in
			_cinematic_gain_b = g_out
		else:
			_cinematic_gain_b = g_in
			_cinematic_gain_a = g_out
		_apply_cinematic_volumes()
		if u >= 1.0:
			_cinematic_xfading = false
			var out_player := _cinematic_bgm_b if _cinematic_active_slot == 0 else _cinematic_bgm_a
			if is_instance_valid(out_player):
				out_player.stop()
				out_player.stream_paused = false
				out_player.stream = null
				out_player.volume_db = -72.0
			if _cinematic_active_slot == 0:
				_cinematic_gain_b = 0.0
			else:
				_cinematic_gain_a = 0.0
			_cinematic_outgoing_movement = 0
			_prune_unused_cinematic_movements(_cinematic_current_movement, 0)
			_maybe_prewarm_next_movement(_cinematic_current_movement)


func start_cinematic_score(movement_idx: int = 1) -> void:
	var idx := clampi(movement_idx, 1, 5)
	if _cinematic_active and not _cinematic_stopping:
		set_cinematic_score_paused(false)
		if idx != _cinematic_current_movement:
			switch_cinematic_movement(idx)
		return
	if _cinematic_stopping:
		# Cleanly silence fading-out players before restarting so old movement never bleeds through
		for p in [_cinematic_bgm_a, _cinematic_bgm_b]:
			if is_instance_valid(p):
				p.stop()
				p.stream_paused = false
				p.stream = null
				p.volume_db = -72.0
		_cinematic_current_movement = 0
		_cinematic_outgoing_movement = 0
		_cinematic_gain_a = 0.0
		_cinematic_gain_b = 0.0
		_cinematic_xfading = false
		_cinematic_fade_in_active = false
	_cinematic_stopping = false
	_cinematic_paused = false
	_cinematic_active = true
	if not _is_headless:
		_start_bg_cinematic_stingers()
	if _cinematic_wavs[idx - 1] != null:
		_begin_cinematic_playback(idx, _cinematic_wavs[idx - 1])
		return
	if _is_headless:
		# Headless-safe lightweight path: avoid blocking background threads on headless smoke tests
		_cinematic_current_movement = idx
		_cinematic_active_slot = 0
		_cinematic_fade_in_active = true
		_cinematic_fade_in_t = 0.0
		return
	# Non-blocking background synthesis on WorkerThreadPool (0 ms main-thread freeze!)
	_cine_pending_play_movement = idx
	_cine_pending_is_switch = false
	_start_bg_cinematic_synth(idx)


func switch_cinematic_movement(movement_idx: int) -> void:
	var idx := clampi(movement_idx, 1, 5)
	if not _cinematic_active or _cinematic_stopping:
		start_cinematic_score(idx)
		return
	if idx == _cinematic_current_movement:
		# Already playing this exact movement -> cancel any pending skip-ahead cleanly (never self-crossfade!)
		if _cine_pending_play_movement != 0:
			_cine_pending_play_movement = 0
			_cine_pending_is_switch = false
			if _cine_bg_task_id != -1 and _cine_bg_movement != idx:
				_bump_cine_gen()
		return
	if _cinematic_wavs[idx - 1] != null:
		_cine_pending_play_movement = 0
		_cine_pending_is_switch = false
		if _cinematic_current_movement == 0:
			_begin_cinematic_playback(idx, _cinematic_wavs[idx - 1])
		else:
			_begin_cinematic_crossfade(idx, _cinematic_wavs[idx - 1])
		return
	if _is_headless:
		_cinematic_outgoing_movement = _cinematic_current_movement
		_cinematic_current_movement = idx
		_cinematic_active_slot = 1 - _cinematic_active_slot
		_cinematic_fade_in_active = false
		_cinematic_xfading = true
		_cinematic_xfade_t = 0.0
		_cinematic_xfade_out_start = 1.0
		return
	# Non-blocking fallback if user rapidly skips ahead of lookahead pre-warm
	_cine_pending_play_movement = idx
	_cine_pending_is_switch = (_cinematic_current_movement > 0)
	if _cine_bg_task_id != -1 and _cine_bg_movement != idx:
		_bump_cine_gen() # Signal current bg task to abort cleanly within ~5-10 ms
	else:
		_start_bg_cinematic_synth(idx)


func stop_cinematic_score(fade_sec: float = 0.5) -> void:
	if _cinematic_stopping:
		if fade_sec <= 0.0:
			_release_all_cinematic_audio(false)
		return
	_bump_cine_gen()
	_cine_pending_play_movement = 0
	_cine_pending_is_switch = false
	if fade_sec <= 0.0 or not _cinematic_active or _cinematic_paused or _is_headless:
		_release_all_cinematic_audio(false)
		return
	_cinematic_stopping = true
	_cinematic_xfading = false
	_cinematic_fade_in_active = false
	_cinematic_fade_out_dur = fade_sec
	_cinematic_fade_out_t = 0.0
	_cinematic_stop_start_a = _cinematic_gain_a
	_cinematic_stop_start_b = _cinematic_gain_b


func set_cinematic_score_paused(paused: bool) -> void:
	_cinematic_paused = paused
	if not _cinematic_active or _cinematic_stopping or _is_headless:
		return
	if is_instance_valid(_cinematic_bgm_a) and _cinematic_bgm_a.stream != null:
		_cinematic_bgm_a.stream_paused = paused
	if is_instance_valid(_cinematic_bgm_b) and _cinematic_bgm_b.stream != null:
		_cinematic_bgm_b.stream_paused = paused
	if is_instance_valid(_cinematic_stinger_player) and _cinematic_stinger_player.stream != null:
		if paused and _cinematic_stinger_player.playing:
			_cinematic_stinger_player.stream_paused = true
		elif not paused and _cinematic_stinger_player.stream_paused:
			_cinematic_stinger_player.stream_paused = false


func play_cinematic_dialogue_chime(is_military: bool = true) -> void:
	if _is_headless:
		return
	var wav: AudioStreamWAV = null
	if is_military:
		if _wav_cine_chime_mil == null:
			_wav_cine_chime_mil = _gen_cine_chime_mil()
		wav = _wav_cine_chime_mil
	else:
		if _wav_cine_chime_civ == null:
			_wav_cine_chime_civ = _gen_cine_chime_civ()
		wav = _wav_cine_chime_civ
	if wav == null:
		return
	# Use dedicated stinger player when idle; fallback to UI player if a dramatic stinger is currently sounding
	var target_p := _cinematic_stinger_player
	if is_instance_valid(_cinematic_stinger_player) and _cinematic_stinger_player.playing and is_instance_valid(_ui_sfx_player):
		target_p = _ui_sfx_player
	if not is_instance_valid(target_p):
		return
	target_p.stop()
	target_p.stream_paused = false
	target_p.stream = wav
	target_p.pitch_scale = 1.0
	target_p.volume_db = -13.5 if is_military else -14.0
	target_p.play()


func play_cinematic_stinger(stinger_id: String) -> void:
	if _is_headless or not is_instance_valid(_cinematic_stinger_player):
		return
	var wav: AudioStreamWAV = null
	var gain_db := -5.5
	var pitch := 1.0
	match stinger_id:
		"ship_horn":
			if _wav_ship_horn == null:
				_wav_ship_horn = _gen_ship_horn(2.1)
			wav = _wav_ship_horn
			gain_db = -4.5
			pitch = 0.94
		"bugle":
			if _wav_bugle == null:
				_wav_bugle = _gen_flag_bugle_motif()
			wav = _wav_bugle
			gain_db = -5.5
			pitch = 1.0
		"turboprop":
			if _wav_cine_turboprop == null:
				_wav_cine_turboprop = _gen_cine_turboprop()
			wav = _wav_cine_turboprop
			gain_db = -5.0
		"radar_alert":
			if _wav_cine_radar_alert == null:
				_wav_cine_radar_alert = _gen_cine_radar_alert()
			wav = _wav_cine_radar_alert
			gain_db = -7.5
		"missile_thunder":
			if _wav_cine_missile_thunder == null:
				_wav_cine_missile_thunder = _gen_cine_missile_thunder()
			wav = _wav_cine_missile_thunder
			gain_db = -3.8
		"pagoda_bell":
			if _wav_pagoda_bell == null:
				_wav_pagoda_bell = _gen_pagoda_bell(3.4)
			wav = _wav_pagoda_bell
			gain_db = -5.0
			pitch = 0.98
		"volleyball_cheer":
			if _wav_cine_volleyball_cheer == null:
				_wav_cine_volleyball_cheer = _gen_cine_volleyball_cheer()
			wav = _wav_cine_volleyball_cheer
			gain_db = -6.0
		"finale_hit":
			if _wav_cine_finale_hit == null:
				_wav_cine_finale_hit = _gen_cine_finale_hit()
			wav = _wav_cine_finale_hit
			gain_db = -3.5
		_:
			return
	if wav == null:
		return
	_cinematic_stinger_player.stop()
	_cinematic_stinger_player.stream_paused = false
	_cinematic_stinger_player.stream = wav
	_cinematic_stinger_player.pitch_scale = pitch
	_cinematic_stinger_player.volume_db = clampf(gain_db, -40.0, 0.0)
	_cinematic_stinger_player.play()


# ==============================================================================
# PURE GDSCRIPT 16-BIT PCM PROCEDURAL WAVEFORM SYNTHESIZERS
# ==============================================================================
func _apply_loop_crossfade(samples: PackedFloat32Array, fade_sec: float = LOOP_CROSSFADE_SEC) -> PackedFloat32Array:
	var n := samples.size()
	var fade_n := mini(int(fade_sec * float(SAMPLE_RATE)), n / 4)
	if fade_n < 16 or n <= fade_n * 2:
		return samples
	var out_n := n - fade_n
	var out := PackedFloat32Array()
	out.resize(out_n)
	for i in range(out_n):
		out[i] = samples[i]
	# Cosine equal-smooth crossfade blending tail [out_n..n-1] seamlessly onto head [0..fade_n-1]
	for k in range(fade_n):
		var u := float(k) / float(fade_n)
		var w_in := 0.5 - 0.5 * cos(PI * u)
		var w_out := 1.0 - w_in
		out[k] = clampf(samples[k] * w_in + samples[out_n + k] * w_out, -0.95, 0.95)
	return out


func _pack_pcm_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var final_samples := _apply_loop_crossfade(samples, LOOP_CROSSFADE_SEC) if loop else samples
	var n := final_samples.size()
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in range(n):
		buf.encode_s16(i * 2, clampi(int(roundf(final_samples[i] * 32767.0)), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _gen_ocean_surf_loop(duration: float) -> AudioStreamWAV:
	# Natural 8-10s multi-crest rolling ocean surf (deep swell rumble + frothy receding foam hiss)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp_low := 0.0
	var lp_mid := 0.0
	var lp_foam := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 18901
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var w1 := pow(0.5 + 0.5 * sin(TAU * frac - PI * 0.45), 1.8)
		var w2 := pow(0.5 + 0.5 * sin(TAU * 2.0 * frac + 0.85), 2.2) * 0.52
		var w3 := (0.5 + 0.5 * sin(TAU * 3.0 * frac + 2.1)) * 0.16
		var swell := clampf(0.28 + 0.54 * w1 + 0.24 * w2 + w3, 0.22, 1.0)
		var white := rng.randf_range(-1.0, 1.0)
		lp_low += (white - lp_low) * (0.024 + swell * 0.044)
		lp_mid += (white - lp_mid) * (0.085 + swell * 0.115)
		lp_foam += (white - lp_foam) * 0.24
		var foam_wash := (lp_foam - lp_mid) * swell * swell * 0.52
		var body := lp_low * (0.85 + swell * 0.85) + lp_mid * swell * 0.48
		out[i] = clampf((body + foam_wash) * 0.88, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_foliage_birds_loop(duration: float) -> AudioStreamWAV:
	# V6.0 Wave 1: Gentle pink-filtered island canopy breeze + ultra-sparse soft natural birdsong (ZERO electronic beeping!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30101
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var lp_leaf := 0.0
	var lp_cut := 0.0
	var inv_base := 1.0 / float(base_n)
	# Layer 1: Warm pink-filtered tropical breeze whispering through Bang Vuong / Phi Lao canopy
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var breeze := 0.42 + 0.34 * sin(TAU * frac + 0.4) + 0.24 * sin(TAU * 2.0 * frac + 2.1)
		var w := rng.randf_range(-1.0, 1.0)
		b0 = 0.996 * b0 + w * 0.032
		b1 = 0.982 * b1 + w * 0.038
		b2 = 0.942 * b2 + w * 0.052
		var pink := (b0 + b1 + b2) * 0.68
		lp_leaf += (pink - lp_leaf) * (0.12 + breeze * 0.08)
		lp_cut += (lp_leaf - lp_cut) * 0.038
		out[i] = clampf((lp_leaf - lp_cut * 0.72) * breeze * 0.65, -0.75, 0.75)
	# Layer 2: Only 2 ultra-sparse, soft distant songbird glides across 9.6s (warm low-amplitude natural sweep!)
	var bird_starts: PackedFloat32Array = PackedFloat32Array([2.15, 6.85])
	var bird_f0: PackedFloat32Array = PackedFloat32Array([1880.0, 1740.0])
	var bird_sweep: PackedFloat32Array = PackedFloat32Array([310.0, -260.0])
	var dt := 1.0 / float(SAMPLE_RATE)
	for bi in range(bird_starts.size()):
		var t0 := bird_starts[bi]
		var f0 := bird_f0[bi]
		var sw := bird_sweep[bi]
		var note_dur := 0.14
		var start_i := int(t0 * float(SAMPLE_RATE))
		var seg_n := int(note_dur * float(SAMPLE_RATE))
		var phase := 0.0
		var b_lp := 0.0
		for k in range(seg_n):
			var idx := (start_i + k) % base_n
			var lt := float(k) * dt
			var u := lt / note_dur
			var env := sin(u * PI) * pow(1.0 - 0.45 * u, 1.4)
			var freq := f0 + sw * sin(u * PI * 0.75) + 18.0 * sin(TAU * 16.0 * lt)
			phase += TAU * freq * dt
			var breath := rng.randf_range(-1.0, 1.0)
			b_lp += (breath - b_lp) * 0.16
			var chirp := (sin(phase) * 0.72 + b_lp * 0.18) * env * 0.065
			out[idx] = clampf(out[idx] + chirp, -0.80, 0.80)
			if idx < fade_n:
				out[base_n + idx] = out[idx]
	return _pack_pcm_wav(out, true)


func _gen_seagull_call(duration: float) -> AudioStreamWAV:
	# Distant two-syllable coastal gull cry ("keee-aaah") with phase-integrated vocal glide
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30102
	var lp := 0.0
	var cries := [
		[0.04, 0.44, 1520.0, 2180.0, 1220.0, 0.44],
		[0.56, 0.52, 1740.0, 2020.0, 1080.0, 0.36],
	]
	for cry in cries:
		var t_start := float(cry[0])
		var dur_c := float(cry[1])
		var f_a := float(cry[2])
		var f_peak := float(cry[3])
		var f_end := float(cry[4])
		var amp := float(cry[5])
		var start_i := int(t_start * float(SAMPLE_RATE))
		var seg_n := mini(int(dur_c * float(SAMPLE_RATE)), n - start_i)
		var phase := 0.0
		for k in range(seg_n):
			var u := float(k) / float(max(seg_n, 1))
			var freq := lerpf(f_a, f_peak, u / 0.28) if u < 0.28 else lerpf(f_peak, f_end, (u - 0.28) / 0.72)
			freq += 28.0 * sin(TAU * 18.0 * u * dur_c)
			phase += TAU * freq * dt
			var env := minf(u / 0.09, 1.0) * pow(clampf(1.0 - u, 0.0, 1.0), 0.72)
			var w := rng.randf_range(-1.0, 1.0)
			lp += (w - lp) * 0.22
			var nasal := sin(phase) * 0.56 + sin(phase * 2.0) * 0.28 + sin(phase * 3.0) * 0.14 + lp * 0.10
			out[start_i + k] = clampf(out[start_i + k] + nasal * env * amp, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_night_crickets_loop(duration: float) -> AudioStreamWAV:
	# V6.0 Wave 1: Soft low-pass-mellowed tropical night crickets (zero piercing high-freq whine on iPhone!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30103
	var lp := 0.0
	var lp_soft := 0.0
	var p1 := 0.0
	var p2 := 0.0
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var t := float(i) * dt
		var gate_a := smoothstep(0.24, 0.50, sin(TAU * 2.0 * frac))
		var pulse_a := pow(0.5 + 0.5 * sin(TAU * 19.0 * t), 2.8)
		var gate_b := smoothstep(0.32, 0.60, sin(TAU * 3.0 * frac + 1.95))
		var pulse_b := pow(0.5 + 0.5 * sin(TAU * 16.0 * t + 0.7), 2.8)
		p1 += TAU * 3280.0 * dt
		p2 += TAU * 3620.0 * dt
		var c_a := sin(p1) * gate_a * pulse_a * 0.13
		var c_b := sin(p2) * gate_b * pulse_b * 0.095
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.055
		var raw := c_a + c_b + lp * 0.08
		lp_soft += (raw - lp_soft) * 0.34
		out[i] = clampf(lp_soft, -0.78, 0.78)
	return _pack_pcm_wav(out, true)


func _gen_pagoda_bell(duration: float) -> AudioStreamWAV:
	# Resonant warm Vietnamese bronze temple bell (Dai Hong Chung) with organic acoustic shimmer
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var attack := minf(t / 0.018, 1.0)
		var tail := minf((duration - t) / 0.28, 1.0)
		var shimmer := 0.88 + 0.12 * sin(TAU * 1.35 * t)
		var hum := sin(TAU * 156.0 * t) * exp(-t * 0.72) * 0.46
		var prime := sin(TAU * 312.0 * t) * exp(-t * 1.15) * 0.34
		var third := sin(TAU * 374.0 * t) * exp(-t * 1.65) * 0.18
		var fifth := sin(TAU * 468.0 * t) * exp(-t * 2.15) * 0.13
		var nom := sin(TAU * 628.0 * t) * exp(-t * 3.20) * 0.09
		var mallet := sin(TAU * 118.0 * t) * exp(-t * 28.0) * 0.28
		out[i] = clampf((hum + prime + third + fifth + nom) * shimmer * attack * tail + mallet, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_town_murmur_loop(duration: float) -> AudioStreamWAV:
	# Soft distant tropical island town & street chatter warmth (low-passed formant babble)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30105
	var lp1 := 0.0
	var lp2 := 0.0
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.10
		lp2 += (lp1 - lp2) * 0.045
		var syl1 := 0.5 + 0.5 * sin(TAU * 7.0 * frac + sin(TAU * 2.0 * frac) * 1.4)
		var syl2 := 0.5 + 0.5 * sin(TAU * 11.0 * frac + 1.2)
		var syl3 := 0.5 + 0.5 * sin(TAU * 5.0 * frac + 2.5)
		p1 += TAU * (215.0 + 38.0 * sin(TAU * 3.0 * frac)) * dt
		p2 += TAU * (340.0 + 52.0 * sin(TAU * 4.0 * frac + 0.9)) * dt
		p3 += TAU * (510.0 + 64.0 * sin(TAU * 5.0 * frac + 2.0)) * dt
		var voices := (sin(p1) * syl1 * 0.14 + sin(p2) * syl2 * 0.10 + sin(p3) * syl3 * 0.07) * (0.65 + 0.35 * sin(TAU * 1.0 * frac))
		var crowd_air := (lp1 - lp2) * (0.42 + 0.25 * syl2)
		out[i] = clampf((voices + crowd_air) * 0.72, -0.82, 0.82)
	return _pack_pcm_wav(out, true)


func _gen_indoor_room_tone_home(duration: float) -> AudioStreamWAV:
	# Cozy residential / guest house tone: soft ceiling fan hum + ultra-gentle distant TV room presence
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30201
	var lp := 0.0
	var tv_lp := 0.0
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.055
		tv_lp += (w - tv_lp) * 0.14
		var fan_blade := 0.78 + 0.22 * sin(TAU * 12.0 * frac)
		var motor := (sin(TAU * 50.0 * t) * 0.14 + sin(TAU * 100.0 * t) * 0.08) * fan_blade
		var air := lp * 0.42 * fan_blade
		var tv_cadence := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TAU * 6.0 * frac + sin(TAU * 2.0 * frac)), 2.0)
		var distant_tv := (tv_lp - lp) * tv_cadence * 0.14
		out[i] = clampf(motor + air + distant_tv, -0.78, 0.78)
	return _pack_pcm_wav(out, true)


func _gen_indoor_room_tone_ops(duration: float) -> AudioStreamWAV:
	# V6.0 Wave 1: Pure warm HVAC & equipment airflow hum (ZERO 1180/1460 Hz electronic beeps!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30202
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.060
		lp2 += (lp1 - lp2) * 0.040
		var hum := sin(TAU * 55.0 * t) * 0.12 + sin(TAU * 110.0 * t) * 0.06
		out[i] = clampf(hum + lp2 * 0.42, -0.75, 0.75)
	return _pack_pcm_wav(out, true)


func _gen_indoor_room_tone_sub(duration: float) -> AudioStreamWAV:
	# V6.0.1: Pure deep warm submarine hull & ventilation hum (integer fundamental cycles -> seamless loop!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var fund_cycles := maxi(1, int(round(duration * 46.0)))
	var base_n := int(round((float(fund_cycles) / 46.0) * float(SAMPLE_RATE)))
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30203
	var lp1 := 0.0
	var lp2 := 0.0
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var base_ph := TAU * float(fund_cycles) * frac
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.045
		lp2 += (lp1 - lp2) * 0.035
		var thrum := 0.90 + 0.10 * sin(TAU * 2.0 * frac)
		var engine := (sin(base_ph) * 0.22 + sin(base_ph * 2.0) * 0.10) * thrum
		out[i] = clampf(engine + lp2 * 0.38, -0.75, 0.75)
	return _pack_pcm_wav(out, true)


func _gen_indoor_room_tone_cafe(duration: float) -> AudioStreamWAV:
	# Cozy Quan Nuoc Quan Dan indoor ambience: warm tea-shop chatter + delicate porcelain cup clinks
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30204
	var lp1 := 0.0
	var lp2 := 0.0
	var p1 := 0.0
	var p2 := 0.0
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.11
		lp2 += (lp1 - lp2) * 0.045
		var s1 := 0.5 + 0.5 * sin(TAU * 6.0 * frac + 0.4)
		var s2 := 0.5 + 0.5 * sin(TAU * 9.0 * frac + 2.1)
		p1 += TAU * (245.0 + 42.0 * sin(TAU * 2.0 * frac)) * dt
		p2 += TAU * (385.0 + 48.0 * sin(TAU * 3.0 * frac + 1.1)) * dt
		var murmur := sin(p1) * s1 * 0.13 + sin(p2) * s2 * 0.09 + (lp1 - lp2) * 0.42
		out[i] = clampf(murmur * 0.72, -0.80, 0.80)
	# Two delicate ceramic teacup clinks + gentle tea pour swish
	var clink_times: PackedFloat32Array = PackedFloat32Array([1.15, 3.25])
	for ci in range(clink_times.size()):
		var start_i := int(clink_times[ci] * float(SAMPLE_RATE))
		var seg_n := int(0.14 * float(SAMPLE_RATE))
		for k in range(seg_n):
			var idx := (start_i + k) % base_n
			var lt := float(k) * dt
			var env := minf(lt / 0.002, 1.0) * exp(-lt * 34.0)
			var clink := (sin(TAU * 2420.0 * lt) * 0.55 + sin(TAU * 3890.0 * lt) * 0.32) * env * 0.065
			out[idx] = clampf(out[idx] + clink, -0.80, 0.80)
			if idx < fade_n:
				out[base_n + idx] = out[idx]
	return _pack_pcm_wav(out, true)


func _gen_storm_wind_loop(duration: float) -> AudioStreamWAV:
	# Proper phase-integrated wind whistle (zero FM laser chirp!) + seamless 150ms crossfade
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var whistle_phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 18902
	for i in range(n):
		var frac := float(i % base_n) / float(base_n)
		var gust := 0.48 + 0.52 * sin(TAU * frac) * sin(TAU * frac)
		var white := rng.randf_range(-1.0, 1.0)
		lp1 += (white - lp1) * (0.03 + gust * 0.06)
		lp2 += (lp1 - lp2) * 0.09
		var whistle_freq := 215.0 + 75.0 * sin(TAU * frac)
		whistle_phase += TAU * whistle_freq * dt
		var whistle := sin(whistle_phase) * 0.10 * gust
		out[i] = clampf((lp2 * 1.85 + whistle) * (0.55 + 0.45 * gust), -0.88, 0.88)
	return _pack_pcm_wav(out, true)


func _gen_rain_loop(duration: float) -> AudioStreamWAV:
	# V6.0.1: Natural tropical sea rain — pink-filtered sheet noise + bandpass/highpass noise droplets (ZERO sine pings!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var hp_drop := 0.0
	var bp_drop := 0.0
	var drop_env := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 18907
	for i in range(n):
		var w := rng.randf_range(-1.0, 1.0)
		b0 = 0.997 * b0 + w * 0.029
		b1 = 0.985 * b1 + w * 0.032
		b2 = 0.950 * b2 + w * 0.048
		var sheet := (b0 + b1 + b2 + w * 0.09) * 0.85
		if rng.randf() < 0.0028:
			drop_env = rng.randf_range(0.14, 0.34)
		drop_env *= 0.978
		var w2 := rng.randf_range(-1.0, 1.0)
		hp_drop = 0.62 * hp_drop + 0.38 * w2
		bp_drop = 0.86 * bp_drop + 0.14 * (w2 - hp_drop)
		var droplet := bp_drop * drop_env * 2.2
		out[i] = clampf(sheet + droplet, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_acoustic_guitar_arpeggio(duration: float) -> AudioStreamWAV:
	# Warm Am -> F -> C -> G fingerpicked acoustic guitar progression (seamless loop + 150ms crossfade)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(duration * SAMPLE_RATE)
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: PackedFloat32Array = PackedFloat32Array([
		220.0, 329.63, 440.0, 523.25,  # Am
		174.61, 261.63, 349.23, 440.0, # F
		261.63, 329.63, 392.0, 523.25, # C
		196.0, 293.66, 392.0, 493.88,  # G
	])
	var step_sec := duration / float(notes.size())
	for ni in range(notes.size()):
		var freq := notes[ni]
		var start_i := int(float(ni) * step_sec * SAMPLE_RATE)
		var note_len := int(minf(step_sec * 2.6, 0.85) * SAMPLE_RATE)
		for k in range(note_len):
			var idx := (start_i + k) % base_n
			var lt := float(k) / float(SAMPLE_RATE)
			var env := minf(lt / 0.012, 1.0) * exp(-lt * 4.2)
			var tone := (
				sin(TAU * freq * lt) * 0.62
				+ sin(TAU * freq * 2.0 * lt) * 0.25 * exp(-lt * 3.0)
				+ sin(TAU * freq * 3.0 * lt) * 0.10 * exp(-lt * 5.0)
			)
			var val := tone * env * 0.34
			out[idx] = clampf(out[idx] + val, -0.85, 0.85)
			if idx < fade_n:
				out[base_n + idx] = out[idx]
	return _pack_pcm_wav(out, true)


func _gen_flag_bugle_motif() -> AudioStreamWAV:
	# Stirring 6-note naval Morning Flag Ceremony brass bugle motif with TRUE phase-integrated vibrato!
	var freqs: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5])
	var durs: PackedFloat32Array = PackedFloat32Array([0.24, 0.22, 0.28, 0.42, 0.22, 0.72])
	var total := 0.0
	for d in durs:
		total += d
	var n := int(total * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var cursor := 0
	for ni in range(freqs.size()):
		var f := freqs[ni]
		var seg := int(durs[ni] * SAMPLE_RATE)
		var phase := 0.0
		for k in range(seg):
			if cursor + k >= n:
				break
			var lt := float(k) * dt
			var frac := float(k) / float(max(seg, 1))
			var env := minf(lt / 0.025, 1.0) * minf((durs[ni] - lt) / 0.045, 1.0)
			var vibr := 1.0 + 0.0055 * sin(TAU * 5.5 * lt)
			phase += TAU * f * vibr * dt
			var brass := (
				sin(phase) * 0.55
				+ sin(phase * 2.0) * 0.28
				+ sin(phase * 3.0) * 0.14
				+ sin(phase * 4.0) * 0.06
			)
			out[cursor + k] = clampf(brass * env * (0.42 if frac < 0.92 else 0.32), -0.85, 0.85)
		cursor += seg
	return _pack_pcm_wav(out, false)


func _gen_ship_horn(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := minf(t / 0.18, 1.0) * minf((duration - t) / 0.35, 1.0)
		var s := (
			sin(TAU * 98.0 * t) * 0.46
			+ sin(TAU * 146.8 * t) * 0.32
			+ sin(TAU * 196.0 * t) * 0.18
			+ sin(TAU * 293.6 * t) * 0.10
		)
		out[i] = clampf(s * env * 0.62, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_jeep_horn(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := minf(t / 0.015, 1.0) * minf((duration - t) / 0.04, 1.0)
		var raw := sin(TAU * 415.0 * t) * 0.48 + sin(TAU * 523.25 * t) * 0.42 + sin(TAU * 830.0 * t) * 0.16
		out[i] = clampf(tanh(raw * 1.45) * env * 0.52, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_truck_horn(duration: float) -> AudioStreamWAV:
	# Deep Russian military KamAZ-65224 dual-tone pneumatic air horn (185 Hz F#3 + 233 Hz Bb3 + brass overtones)
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 65224
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var attack := minf(t / 0.035, 1.0)
		var release := minf((duration - t) / 0.095, 1.0)
		var env := attack * release
		var air_burst := exp(-t * 18.0) * 0.14
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.22
		var f1 := 185.0
		var f2 := 233.08
		var horn := (
			sin(TAU * f1 * t) * 0.44
			+ sin(TAU * f2 * t) * 0.40
			+ sin(TAU * (f1 * 2.0) * t) * 0.20
			+ sin(TAU * (f2 * 2.0) * t) * 0.16
			+ sin(TAU * (f1 * 3.0) * t) * 0.09
			+ lp * air_burst
		)
		out[i] = clampf(tanh(horn * 1.55) * env * 0.62, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_sonar_ping(duration: float) -> AudioStreamWAV:
	# V8.3.0: Crisp 2.4 kHz active Zarya-M naval sonar ping with gentle submarine-hull metallic reverb tail (22050 Hz mono PCM)
	var n := int(duration * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var ph_main := 0.0
	var ph_h2 := 0.0
	var ph_hull := 0.0
	for i in range(n):
		var t := float(i) * dt
		var tail_fade := clampf((duration - t) / 0.12, 0.0, 1.0)
		var f_main := 2400.0 + 3.5 * sin(TAU * 5.5 * t)
		ph_main += TAU * f_main * dt
		ph_h2 += TAU * (f_main * 2.0) * dt
		ph_hull += TAU * 1912.0 * dt
		var att := minf(t / 0.005, 1.0)
		var p_main := (
			sin(ph_main) * 0.56
			+ sin(ph_h2) * 0.09 * exp(-t * 18.0)
			+ sin(ph_main * 0.5) * 0.11 * exp(-t * 10.5)
		) * att * exp(-t * 7.6)
		var rev := 0.0
		if t > 0.095:
			var t1 := t - 0.095
			rev += (sin(TAU * 2392.0 * t1) * 0.78 + sin(ph_hull) * 0.22) * minf(t1 / 0.010, 1.0) * exp(-t1 * 6.2) * 0.16
		if t > 0.245:
			var t2 := t - 0.245
			rev += (sin(TAU * 2384.0 * t2) * 0.80 + sin(ph_hull * 0.995) * 0.20) * minf(t2 / 0.014, 1.0) * exp(-t2 * 4.8) * 0.14
		if t > 0.460:
			var t3 := t - 0.460
			rev += sin(TAU * 2372.0 * t3) * minf(t3 / 0.018, 1.0) * exp(-t3 * 4.2) * 0.18
		var hull_ring := (sin(TAU * 2388.0 * t) * 0.65 + sin(ph_hull) * 0.35) * minf(t / 0.04, 1.0) * exp(-t * 3.1) * 0.075
		out[i] = clampf(tanh((p_main + rev + hull_ring) * 1.08) * tail_fade * 0.82, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_blue_whale_song(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var frac := t / duration
		var freq := 165.0 - 78.0 * pow(frac, 0.72) + 12.0 * sin(frac * PI * 3.0)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(frac * PI) * (0.72 + 0.28 * sin(frac * PI * 2.0))
		out[i] = clampf((sin(phase) * 0.68 + sin(phase * 2.0) * 0.24 + sin(phase * 3.0) * 0.08) * env * 0.56, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_guitar_chord_strum(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var chord: PackedFloat32Array = PackedFloat32Array([196.0, 246.94, 293.66, 392.0, 493.88, 587.33])
	for ci in range(chord.size()):
		var f := chord[ci]
		var offset_i := int(float(ci) * 0.024 * SAMPLE_RATE)
		for i in range(offset_i, n):
			var lt := float(i - offset_i) / float(SAMPLE_RATE)
			var env := minf(lt / 0.008, 1.0) * exp(-lt * 3.1)
			var s := (sin(TAU * f * lt) * 0.65 + sin(TAU * f * 2.0 * lt) * 0.24 + sin(TAU * f * 3.0 * lt) * 0.08) * env * 0.24
			out[i] = clampf(out[i] + s, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_naval_siren(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var frac := t / duration
		var freq := 460.0 + 280.0 * (0.5 - 0.5 * cos(TAU * frac * 2.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := minf(t / 0.04, 1.0) * minf((duration - t) / 0.06, 1.0)
		out[i] = clampf((sin(phase) * 0.62 + sin(phase * 2.0) * 0.22) * env * 0.50, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_heli_rotor_loop(duration: float) -> AudioStreamWAV:
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var n := int(duration * SAMPLE_RATE) + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 22501
	var blade_hz := 15.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var pulse := pow(maxf(0.0, sin(TAU * blade_hz * t)), 3.0)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.14
		var thump := (sin(TAU * 55.0 * t) * 0.42 + lp * 0.78) * (0.35 + 0.65 * pulse)
		var turbine := sin(TAU * 340.0 * t) * 0.08
		out[i] = clampf((thump + turbine) * 0.65, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_turboprop_loop(duration: float) -> AudioStreamWAV:
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var n := int(duration * SAMPLE_RATE) + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 21201
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.10
		var prop := sin(TAU * 85.0 * t) * 0.34 + sin(TAU * 170.0 * t) * 0.24 + sin(TAU * 255.0 * t) * 0.12
		var beat := 0.82 + 0.18 * sin(TAU * (5.0 / duration) * t)
		out[i] = clampf((prop + lp * 0.38) * beat * 0.56, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_jet_turbine_loop(duration: float = 2.0) -> AudioStreamWAV:
	# Seamless 2.0s 16-bit PCM twin AL-31FP jet turbine loop: compressor whine + warm aerodynamic low rumble
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var base_n := int(round(duration * float(SAMPLE_RATE)))
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp_low := 0.0
	var lp_mid := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 308581
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * inv_sr
		var white := rng.randf_range(-1.0, 1.0)
		lp_low += (white - lp_low) * 0.048
		lp_mid += (white - lp_mid) * 0.22
		var low_body := (
			sin(TAU * 118.0 * t) * 0.14
			+ sin(TAU * 236.0 * t + 0.35) * 0.09
		)
		var whine := (
			sin(TAU * 680.0 * t) * 0.085
			+ sin(TAU * 1360.0 * t + 0.50) * 0.055
			+ sin(TAU * 2240.0 * t + 1.20) * 0.032
			+ sin(TAU * 3120.0 * t + 2.10) * 0.016
		)
		var shimmer := 0.92 + 0.05 * sin(TAU * (2.0 / duration) * t) + 0.03 * sin(TAU * (3.0 / duration) * t + 0.70)
		out[i] = clampf((lp_low * 0.66 + lp_mid * 0.32 + low_body * 0.42 + whine) * shimmer, -0.84, 0.84)
	return _pack_pcm_wav(out, true)


func _gen_jeep_engine_loop(duration: float) -> AudioStreamWAV:
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var n := int(duration * SAMPLE_RATE) + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 46901
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.12
		var cyl := sin(TAU * 50.0 * t) * 0.42 + sin(TAU * 100.0 * t) * 0.28 + sin(TAU * 150.0 * t) * 0.14
		out[i] = clampf((cyl + lp * 0.25) * 0.52, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_kamaz_diesel_loop(duration: float) -> AudioStreamWAV:
	# Deep KamAZ-740 V8 turbodiesel engine rumble (exact integer 34 Hz cycles for seamless zero-click loop!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var fund_cycles := maxi(2, int(round(duration * 17.0)) * 2)
	var base_n := int(round((float(fund_cycles) / 34.0) * float(SAMPLE_RATE)))
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 6522401
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var base_ph := TAU * float(fund_cycles) * frac
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.11
		lp2 += (lp1 - lp2) * 0.07
		var chug := 0.84 + 0.16 * sin(base_ph * 0.5)
		var diesel := (
			sin(base_ph) * 0.44
			+ sin(base_ph * 2.0) * 0.28
			+ sin(base_ph * 3.0) * 0.16
			+ sin(base_ph * 4.0) * 0.08
			+ sin(base_ph * 8.0) * 0.04
		)
		out[i] = clampf(tanh((diesel * chug + lp2 * 0.42) * 1.15) * 0.58, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_cq_outboard_loop(duration: float) -> AudioStreamWAV:
	# V6.0.1: Twin 250HP CQ-01 outboard engine thrum + propeller water churn (exact integer 4Hz/68Hz/12Hz cycles!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var gcd_cycles := maxi(1, int(round(duration * 4.0)))
	var base_n := int(round((float(gcd_cycles) / 4.0) * float(SAMPLE_RATE)))
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 90101
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var p4 := TAU * float(gcd_cycles) * frac
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.15
		var motor := sin(p4 * 17.0) * 0.38 + sin(p4 * 34.0) * 0.26 + sin(p4 * 51.0) * 0.14
		var churn := lp * (0.34 + 0.12 * sin(p4 * 3.0))
		out[i] = clampf((motor + churn) * 0.58, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_marine_diesel_loop(duration: float) -> AudioStreamWAV:
	# V6.0.1: Warm deep marine diesel-electric engine thrum for CSB 8002 & Kilo 636 (exact integer 42Hz cycles!)
	var fade_n := int(LOOP_CROSSFADE_SEC * SAMPLE_RATE)
	var fund_cycles := maxi(1, int(round(duration * 42.0)))
	var base_n := int(round((float(fund_cycles) / 42.0) * float(SAMPLE_RATE)))
	var n := base_n + fade_n
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 8002182
	var inv_base := 1.0 / float(base_n)
	for i in range(n):
		var frac := float(i % base_n) * inv_base
		var base_ph := TAU * float(fund_cycles) * frac
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.065
		lp2 += (lp1 - lp2) * 0.045
		var shaft_beat := 0.88 + 0.12 * sin(TAU * 4.0 * frac)
		var diesel := (
			sin(base_ph) * 0.42
			+ sin(base_ph * 2.0) * 0.24
			+ sin(base_ph * 3.0) * 0.10
		) * shaft_beat
		var hull_rumble := lp2 * (0.52 + 0.16 * sin(TAU * 2.0 * frac))
		out[i] = clampf((diesel + hull_rumble) * 0.62, -0.82, 0.82)
	return _pack_pcm_wav(out, true)


func _gen_footstep_wav(surface: String) -> AudioStreamWAV:
	# V6.0 Wave 1: 100% filtered broadband impact noise + micro-grit (ZERO sine oscillators -> 0% electronic beep!)
	var dur := 0.065 if surface == "concrete" else (0.072 if surface == "wood" else 0.075)
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3101 if surface == "grass" else (3102 if surface == "wood" else 3103)
	var lp_sub1 := 0.0
	var lp_sub2 := 0.0
	var lp_mid := 0.0
	var lp_lo := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var u := t / dur
		var w := rng.randf_range(-1.0, 1.0)
		var tail_fade := clampf((dur - t) / 0.010, 0.0, 1.0)
		if surface == "grass":
			# Soft muted earth impact + gentle dry grass/sand blade brush
			lp_sub1 += (w - lp_sub1) * 0.055
			lp_sub2 += (lp_sub1 - lp_sub2) * 0.065
			lp_mid += (w - lp_mid) * 0.24
			lp_lo += (w - lp_lo) * 0.095
			var thud_env := minf(t / 0.008, 1.0) * exp(-t * 42.0)
			var brush_env := sin(u * PI) * pow(1.0 - u, 0.65)
			var sig := lp_sub2 * 2.4 * thud_env + (lp_mid - lp_lo) * 0.72 * brush_env
			out[i] = clampf(sig * tail_fade * 0.85, -0.85, 0.85)
		elif surface == "wood":
			# Warm dull deck/plank footfall (2-pole low-pass noise + soft dry sole scuff)
			lp_sub1 += (w - lp_sub1) * 0.068
			lp_sub2 += (lp_sub1 - lp_sub2) * 0.075
			lp_mid += (w - lp_mid) * 0.20
			lp_lo += (w - lp_lo) * 0.085
			var heel_env := minf(t / 0.004, 1.0) * exp(-t * 48.0)
			var scuff_env := minf(t / 0.010, 1.0) * exp(-t * 62.0)
			var sig := lp_sub2 * 2.8 * heel_env + (lp_mid - lp_lo) * 0.68 * scuff_env
			out[i] = clampf(sig * tail_fade * 0.88, -0.85, 0.85)
		else: # concrete
			# Natural rubber-boot sole on concrete: dull low-pass thump + tiny crisp 55-65ms gravel/grit transient
			lp_sub1 += (w - lp_sub1) * 0.078
			lp_sub2 += (lp_sub1 - lp_sub2) * 0.085
			lp_mid += (w - lp_mid) * 0.30
			lp_lo += (w - lp_lo) * 0.115
			var heel_env := minf(t / 0.003, 1.0) * exp(-t * 58.0)
			var toe_t := maxf(t - 0.018, 0.0)
			var toe_env := (minf(toe_t / 0.004, 1.0) * exp(-toe_t * 85.0)) if t >= 0.018 else 0.0
			var grit_env := minf(t / 0.002, 1.0) * exp(-t * 95.0)
			var sig := lp_sub2 * 2.6 * (heel_env + toe_env * 0.52) + (lp_mid - lp_lo) * (0.85 * grit_env + 0.42 * toe_env)
			out[i] = clampf(sig * tail_fade * 0.88, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_door_wav(opening: bool) -> AudioStreamWAV:
	# Authentic wooden door latch click + low resonant swing thud
	var dur := 0.28
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201 if opening else 4202
	var lp := 0.0
	var phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.20
		var sig := 0.0
		if opening:
			# Crisp latch release at 0.01s + gentle wood swing creak
			var latch := exp(-absf(t - 0.025) * 140.0) * (sin(TAU * 680.0 * t) * 0.35 + lp * 0.45)
			phase += TAU * (165.0 + 45.0 * sin(t * 22.0)) * dt
			var wood := sin(phase) * 0.28 * minf(t / 0.03, 1.0) * exp(-t * 9.5)
			sig = latch + wood
		else:
			# Soft door close thud at 0.07s + subtle latch seat
			var tc := maxf(t - 0.055, 0.0)
			var thud_env := (minf(tc / 0.008, 1.0) * exp(-tc * 24.0)) if t >= 0.055 else 0.0
			phase += TAU * (112.0 - 28.0 * minf(tc * 5.0, 1.0)) * dt
			var thud := (sin(phase) * 0.62 + lp * 0.35) * thud_env
			var latch := exp(-absf(t - 0.14) * 160.0) * sin(TAU * 540.0 * t) * 0.22
			sig = thud + latch
		out[i] = clampf(sig * 0.78, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_ui_click_wav() -> AudioStreamWAV:
	# Gentle, non-fatiguing marimba-glass UI tap (45ms)
	var dur := 0.048
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	for i in range(n):
		var t := float(i) * dt
		var env := minf(t / 0.003, 1.0) * exp(-t * 78.0)
		var freq := lerpf(820.0, 540.0, clampf(t / dur, 0.0, 1.0))
		phase += TAU * freq * dt
		out[i] = clampf((sin(phase) * 0.72 + sin(phase * 2.0) * 0.18) * env * 0.45, -0.85, 0.85)
	return _pack_pcm_wav(out, false)


func _gen_vls_launch_wav(duration: float) -> AudioStreamWAV:
	# Supersonic VLS vertical launch: silo ignition thump + ascending rocket roar
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55101
	for i in range(n):
		var t := float(i) * dt
		var u := t / duration
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * (0.08 + u * 0.22)
		lp2 += (lp1 - lp2) * 0.14
		var pop := sin(TAU * 72.0 * t) * exp(-t * 14.0) * 0.65
		phase += TAU * lerpf(95.0, 290.0, u) * dt
		var roar_env := minf(t / 0.06, 1.0) * pow(clampf(1.0 - u, 0.0, 1.0), 0.75)
		var roar := (lp2 * 1.45 + sin(phase) * 0.18) * roar_env
		out[i] = clampf((pop + roar) * 0.72, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_torpedo_launch_wav(duration: float) -> AudioStreamWAV:
	# Heavyweight bow torpedo launch: pneumatic tube impulse + metallic clunk + underwater bubble trail
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55202
	for i in range(n):
		var t := float(i) * dt
		var u := t / duration
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * (0.20 - u * 0.11)
		phase += TAU * lerpf(160.0, 58.0, clampf(t / 0.22, 0.0, 1.0)) * dt
		var impulse := sin(phase) * exp(-t * 12.0) * 0.62
		var bubble_env := minf(t / 0.05, 1.0) * exp(-t * 2.8)
		var bubbles := lp * (0.75 + 0.25 * sin(TAU * 19.0 * t)) * bubble_env
		out[i] = clampf((impulse + bubbles) * 0.76, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_volleyball_hit_wav() -> AudioStreamWAV:
	# Crisp hollow leather volleyball spike/bump thwack
	var dur := 0.16
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 66101
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.36
		var slap := lp * exp(-t * 68.0) * 0.52
		phase += TAU * lerpf(210.0, 118.0, clampf(t / 0.09, 0.0, 1.0)) * dt
		var drum := (sin(phase) * 0.68 + sin(phase * 1.92) * 0.22) * minf(t / 0.004, 1.0) * exp(-t * 24.0)
		out[i] = clampf((slap + drum) * 0.80, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_curb_bump_wav() -> AudioStreamWAV:
	# Damped off-road rubber tire curb-step thump + chassis suspension bounce (0.15s)
	var dur := 0.15
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77301
	for i in range(n):
		var t := float(i) * dt
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.22
		var gravel := lp * exp(-t * 52.0) * 0.34
		phase += TAU * lerpf(112.0, 56.0, clampf(t / 0.10, 0.0, 1.0)) * dt
		var thump := sin(phase) * minf(t / 0.005, 1.0) * exp(-t * 22.0) * 0.78
		out[i] = clampf((gravel + thump) * 0.85, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_cannon_76mm_wav(duration: float) -> AudioStreamWAV:
	# Deep punchy 76mm naval gun blast: muzzle shock crack + low breech thump + sea-horizon boom decay
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 76001
	var lp_boom := 0.0
	var lp_tail := 0.0
	var lp_crack := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) * dt
		var tail_fade := clampf((duration - t) / 0.12, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_crack += (w - lp_crack) * 0.42
		lp_boom += (w - lp_boom) * 0.095
		lp_tail += (lp_boom - lp_tail) * 0.055
		var crack := lp_crack * minf(t / 0.002, 1.0) * exp(-t * 62.0) * 0.82
		var freq := lerpf(135.0, 36.0, clampf(t / 0.24, 0.0, 1.0))
		phase += TAU * freq * dt
		var punch := tanh(sin(phase) * 1.65) * minf(t / 0.004, 1.0) * exp(-t * 8.8) * 0.78
		var blast := (lp_boom * 0.85 + lp_tail * 1.15) * minf(t / 0.012, 1.0) * exp(-t * 3.6)
		out[i] = clampf(tanh((crack + punch + blast) * 1.05) * tail_fade * 0.86, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_cold_launch_thump_wav(duration: float) -> AudioStreamWAV:
	# 0.55s authentic VLS/TEL pneumatic cold-launch thump (90 -> 34 Hz) + pressurized ejection gas burst
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80001
	var lp_air := 0.0
	var lp_low := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) * dt
		var u := clampf(t / duration, 0.0, 1.0)
		var tail_fade := clampf((duration - t) / 0.08, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_air += (w - lp_air) * (0.28 - u * 0.14)
		lp_low += (w - lp_low) * 0.075
		var freq := lerpf(90.0, 34.0, pow(u, 0.72))
		phase += TAU * freq * dt
		var piston := (sin(phase) * 0.74 + sin(phase * 2.0) * 0.18) * minf(t / 0.008, 1.0) * exp(-t * 6.4)
		var gas_env := minf(t / 0.018, 1.0) * exp(-t * 4.5)
		var air_burst := (lp_air * 0.72 + lp_low * 0.95) * gas_env
		var valve_pop := lp_air * minf(t / 0.0015, 1.0) * exp(-t * 85.0) * 0.45
		out[i] = clampf(tanh((piston + air_burst + valve_pop) * 1.18) * tail_fade * 0.86, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_attitude_thruster_wav(duration: float) -> AudioStreamWAV:
	# 0.65s 3 sharp gas-dynamic nose attitude thruster hiss pulses (pitchover steering jets)
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80002
	var lp_hi := 0.0
	var lp_lo := 0.0
	var lp_sub := 0.0
	var pulses := [
		[0.015, 0.155, 1.00],
		[0.215, 0.165, 0.92],
		[0.430, 0.195, 0.80],
	]
	for i in range(n):
		var t := float(i) * dt
		var env := 0.0
		for p in pulses:
			var t0 := float(p[0])
			var pd := float(p[1])
			var amp := float(p[2])
			if t >= t0 and t <= t0 + pd:
				var lt := t - t0
				var pe := minf(lt / 0.010, 1.0) * minf((pd - lt) / 0.028, 1.0)
				env = maxf(env, pe * amp)
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * 0.56
		lp_lo += (w - lp_lo) * 0.14
		lp_sub += (w - lp_sub) * 0.055
		var hiss := (lp_hi - lp_lo) * 1.15 + lp_sub * 0.55
		out[i] = clampf(hiss * env * 0.84, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_ramjet_ignition_wav(duration: float) -> AudioStreamWAV:
	# 2.40s explosive main-stage ignition boom + sustained supersonic ramjet/booster roar
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80003
	var lp_sub := 0.0
	var lp_mid := 0.0
	var lp_hi := 0.0
	var ign_phase := 0.0
	var core_phase := 0.0
	for i in range(n):
		var t := float(i) * dt
		var u := clampf(t / duration, 0.0, 1.0)
		var tail_fade := clampf((duration - t) / 0.42, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_sub += (w - lp_sub) * 0.065
		lp_mid += (w - lp_mid) * (0.20 + 0.12 * minf(t / 0.55, 1.0))
		lp_hi += (w - lp_hi) * 0.48
		# Initial explosive stage ignition punch (0..0.28s)
		ign_phase += TAU * lerpf(118.0, 38.0, clampf(t / 0.28, 0.0, 1.0)) * dt
		var ign_boom := sin(ign_phase) * minf(t / 0.006, 1.0) * exp(-t * 7.8) * 0.72
		# Sustained supersonic ramjet/rocket rumble + crackle
		var roar_env := minf(t / 0.08, 1.0) * pow(clampf(1.0 - maxf(u - 0.55, 0.0) / 0.45, 0.0, 1.0), 0.85)
		var crackle_mod := 0.82 + 0.18 * sin(TAU * 23.0 * t + sin(TAU * 7.0 * t))
		core_phase += TAU * lerpf(125.0, 210.0, minf(t / 1.4, 1.0)) * dt
		var jet_body := (lp_sub * 1.25 + lp_mid * 0.82 + (lp_hi - lp_mid) * 0.54) * crackle_mod
		var core_hum := sin(core_phase) * 0.12 * roar_env
		var mixed := ign_boom + (jet_body * roar_env + core_hum) * 0.78
		out[i] = clampf(tanh(mixed * 1.15) * tail_fade * 0.86, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


func _gen_radar_lock_tone_wav(duration: float) -> AudioStreamWAV:
	# 0.38s warm dual tactical fire-control radar lock confirmation chime (non-piercing on iPhone!)
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(n):
		var t := float(i) * dt
		var sig := 0.0
		if t >= 0.005 and t < 0.145:
			var lt := t - 0.005
			var env := minf(lt / 0.012, 1.0) * minf((0.140 - lt) / 0.024, 1.0)
			p1 += TAU * 880.0 * dt
			sig = (sin(p1) * 0.68 + sin(p1 * 1.5) * 0.16) * env * 0.52
		elif t >= 0.195 and t < 0.370:
			var lt := t - 0.195
			var env := minf(lt / 0.012, 1.0) * minf((0.175 - lt) / 0.032, 1.0)
			p2 += TAU * 1174.66 * dt
			sig = (sin(p2) * 0.68 + sin(p2 * 1.5) * 0.14) * env * 0.56
		out[i] = clampf(sig, -0.82, 0.82)
	return _pack_pcm_wav(out, false)


func _gen_missile_explosion_wav(duration: float) -> AudioStreamWAV:
	# 2.10s deep sub-bass warhead shockwave + towering water-plume / fireball blast
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80005
	var lp_sub := 0.0
	var lp_mid := 0.0
	var lp_spray := 0.0
	var shock_phase := 0.0
	for i in range(n):
		var t := float(i) * dt
		var tail_fade := clampf((duration - t) / 0.35, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_sub += (w - lp_sub) * 0.048
		lp_mid += (w - lp_mid) * 0.14
		lp_spray += (w - lp_spray) * 0.34
		# Initial detonation crack (0..0.06s)
		var snap := lp_spray * minf(t / 0.002, 1.0) * exp(-t * 48.0) * 0.85
		# Deep chest-rattling sub-bass shockwave (85 -> 24 Hz)
		shock_phase += TAU * lerpf(86.0, 24.0, clampf(t / 0.55, 0.0, 1.0)) * dt
		var sub_wave := tanh(sin(shock_phase) * 1.55) * minf(t / 0.006, 1.0) * exp(-t * 3.4) * 0.82
		# Fireball rumble & 32m water plume splash wash
		var rumble := lp_sub * 1.55 * minf(t / 0.025, 1.0) * exp(-t * 1.45)
		var splash_t := maxf(t - 0.10, 0.0)
		var splash_env := (minf(splash_t / 0.12, 1.0) * exp(-splash_t * 1.35)) if t >= 0.10 else 0.0
		var splash := (lp_spray - lp_mid * 0.65) * splash_env * 0.78
		out[i] = clampf(tanh((snap + sub_wave + rumble + splash) * 1.05) * tail_fade * 0.88, -0.88, 0.88)
	return _pack_pcm_wav(out, false)


# ==============================================================================
# CINEMATIC HEROIC SYMPHONIC SCORE (5 MOVEMENTS) & STINGER SYNTHESIZERS
# Pure GDScript: 11025 Hz internal orchestral render -> 2x upsampled 16-bit PCM @ 22050 Hz
# Block-rate vibrato, unrolled 4-voice chord phasors, warm damped hall reverb, instant cancel
# ==============================================================================
func _cine_add_string_chord(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	freqs: PackedFloat32Array,
	amp: float,
	attack: float = 0.32,
	release: float = 0.48,
	detune: float = 0.0030
) -> void:
	var base_n := buf.size()
	var n_voices := freqs.size()
	if base_n <= 0 or n_voices <= 0:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var total_dur := dur + release
	var seg_n := int(total_dur * float(CINE_SYNTH_RATE))
	if seg_n <= 0:
		return
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var per_voice_amp := amp / sqrt(float(n_voices))
	var inv_att := 1.0 / maxf(attack, 0.01)
	var inv_rel := 1.0 / maxf(release, 0.02)
	var inv_tot := 1.0 / maxf(total_dur, 0.05)

	# Process up to 4 chord tones in ONE single tight phasor loop (zero sin/cos inside loop!)
	var offset := 0
	while offset < n_voices:
		var count := mini(4, n_voices - offset)
		var f0 := freqs[offset] * (1.0 - detune * 0.5)
		var f1 := freqs[offset + 1] * (1.0 + detune * 0.5) if count > 1 else 0.0
		var f2 := freqs[offset + 2] * (1.0 - detune * 0.35) if count > 2 else 0.0
		var f3 := freqs[offset + 3] * (1.0 + detune * 0.40) if count > 3 else 0.0
		var dc0 := cos(TAU * f0 * dt)
		var ds0 := sin(TAU * f0 * dt)
		var dc1 := cos(TAU * f1 * dt)
		var ds1 := sin(TAU * f1 * dt)
		var dc2 := cos(TAU * f2 * dt)
		var ds2 := sin(TAU * f2 * dt)
		var dc3 := cos(TAU * f3 * dt)
		var ds3 := sin(TAU * f3 * dt)
		var c0 := 1.0
		var s0 := 0.0
		var c1 := 0.87758
		var s1 := 0.47943
		var c2 := 0.54030
		var s2 := 0.84147
		var c3 := -0.41615
		var s3 := 0.90930
		var lp := 0.0
		var idx := start_i
		for k in range(seg_n):
			var lt := float(k) * dt
			var env := 1.0
			if lt < attack:
				var u := lt * inv_att
				env = u * u * (3.0 - 2.0 * u)
			elif lt > dur:
				var u_r := clampf((total_dur - lt) * inv_rel, 0.0, 1.0)
				env = u_r * u_r * (3.0 - 2.0 * u_r)
			var ut := lt * inv_tot
			var swell := 0.88 + 0.48 * ut * (1.0 - ut)
			var nc0 := c0 * dc0 - s0 * ds0
			s0 = s0 * dc0 + c0 * ds0
			c0 = nc0
			var acc := s0 * 0.58 + (2.0 * s0 * c0) * 0.24 + s0 * (3.0 - 4.0 * s0 * s0) * 0.09
			if count > 1:
				var nc1 := c1 * dc1 - s1 * ds1
				s1 = s1 * dc1 + c1 * ds1
				c1 = nc1
				acc += s1 * 0.58 + (2.0 * s1 * c1) * 0.24 + s1 * (3.0 - 4.0 * s1 * s1) * 0.09
			if count > 2:
				var nc2 := c2 * dc2 - s2 * ds2
				s2 = s2 * dc2 + c2 * ds2
				c2 = nc2
				acc += s2 * 0.58 + (2.0 * s2 * c2) * 0.24 + s2 * (3.0 - 4.0 * s2 * s2) * 0.09
			if count > 3:
				var nc3 := c3 * dc3 - s3 * ds3
				s3 = s3 * dc3 + c3 * ds3
				c3 = nc3
				acc += s3 * 0.58 + (2.0 * s3 * c3) * 0.24 + s3 * (3.0 - 4.0 * s3 * s3) * 0.09
			lp += (acc - lp) * 0.40
			buf[idx] += lp * env * swell * per_voice_amp
			idx += 1
			if idx == base_n:
				idx = 0
		offset += 4


func _cine_add_horn_note(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	freq: float,
	amp: float,
	vib_depth: float = 0.0042
) -> void:
	var base_n := buf.size()
	if base_n <= 0 or dur <= 0.01:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var release := 0.20
	var total_dur := dur + release
	var seg_n := int(total_dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var c := 1.0
	var s := 0.0
	var dc := cos(TAU * freq * dt)
	var ds := sin(TAU * freq * dt)
	var lp := 0.0
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		if (k & 63) == 0:
			var vib_env := clampf((lt - 0.12) / 0.22, 0.0, 1.0)
			var dph := TAU * freq * (1.0 + vib_depth * vib_env * sin(TAU * 5.0 * lt)) * dt
			dc = cos(dph)
			ds = sin(dph)
		var env := 1.0
		if lt < 0.068:
			var u := lt / 0.068
			env = u * u * (3.0 - 2.0 * u)
		elif lt > dur:
			var u_r := clampf((total_dur - lt) / release, 0.0, 1.0)
			env = u_r * u_r
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		var s2 := 2.0 * s * c
		var s3 := s * (3.0 - 4.0 * s * s)
		var s4 := 2.0 * s2 * (2.0 * c * c - 1.0)
		var bloom := clampf(lt * 6.6, 0.24, 1.0)
		var raw := s * 0.54 + s2 * (0.29 * bloom) + s3 * (0.14 * bloom) + s4 * (0.05 * bloom)
		lp += (raw - lp) * 0.42
		buf[idx] += lp * env * amp
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_trumpet_note(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	freq: float,
	amp: float
) -> void:
	var base_n := buf.size()
	if base_n <= 0 or dur <= 0.01:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var release := 0.17
	var total_dur := dur + release
	var seg_n := int(total_dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var c := 1.0
	var s := 0.0
	var dc := cos(TAU * freq * dt)
	var ds := sin(TAU * freq * dt)
	var lp := 0.0
	var tongue_env := 0.25
	var tongue_mul := exp(-22.0 * dt)
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		if (k & 63) == 0:
			var vib_env := clampf((lt - 0.10) / 0.18, 0.0, 1.0)
			var dph := TAU * freq * (1.0 + 0.0046 * vib_env * sin(TAU * 5.6 * lt)) * dt
			dc = cos(dph)
			ds = sin(dph)
		var env := 1.0
		if lt < 0.024:
			env = lt / 0.024
		elif lt > dur:
			var u_r := clampf((total_dur - lt) / release, 0.0, 1.0)
			env = u_r * u_r
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		var s2 := 2.0 * s * c
		var s3 := s * (3.0 - 4.0 * s * s)
		var s4 := 2.0 * s2 * (2.0 * c * c - 1.0)
		var tongue := 1.0 + tongue_env
		tongue_env *= tongue_mul
		var raw := s * 0.42 + s2 * 0.33 + s3 * (0.19 * tongue) + s4 * (0.09 * tongue)
		lp += (raw - lp) * 0.62
		buf[idx] += lp * env * amp
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_low_brass(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	freq: float,
	amp: float,
	attack: float = 0.032,
	release: float = 0.16
) -> void:
	var base_n := buf.size()
	if base_n <= 0 or dur <= 0.01:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var total_dur := dur + release
	var seg_n := int(total_dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var dph := TAU * freq * dt
	var dc := cos(dph)
	var ds := sin(dph)
	var c := 1.0
	var s := 0.0
	var lp := 0.0
	var inv_att := 1.0 / maxf(attack, 0.008)
	var inv_rel := 1.0 / maxf(release, 0.02)
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		var env := 1.0
		if lt < attack:
			env = lt * inv_att
		elif lt > dur:
			var u_r := clampf((total_dur - lt) * inv_rel, 0.0, 1.0)
			env = u_r * u_r
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		var s2 := 2.0 * s * c
		var s3 := s * (3.0 - 4.0 * s * s)
		var raw := s * 0.56 + s2 * 0.28 + s3 * 0.12
		lp += (raw - lp) * 0.38
		buf[idx] += lp * env * amp
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_staccato_string(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	freq: float,
	amp: float
) -> void:
	var base_n := buf.size()
	if base_n <= 0:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var seg_n := int(dur * float(CINE_SYNTH_RATE))
	if seg_n <= 8:
		return
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var dph := TAU * freq * dt
	var dc := cos(dph)
	var ds := sin(dph)
	var c := 1.0
	var s := 0.0
	var dec_mul := exp(-7.2 * dt)
	var dec_env := 1.0
	var lp := 0.0
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		var att := minf(lt / 0.012, 1.0)
		var tail := minf((dur - lt) / 0.035, 1.0)
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		var s2 := 2.0 * s * c
		var s3 := s * (3.0 - 4.0 * s * s)
		var raw := s * 0.54 + s2 * 0.28 + s3 * 0.14
		lp += (raw - lp) * 0.52
		buf[idx] += lp * att * tail * dec_env * amp
		dec_env *= dec_mul
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_timpani(
	buf: PackedFloat32Array,
	t_start: float,
	freq: float,
	amp: float,
	decay: float = 3.2
) -> void:
	var base_n := buf.size()
	if base_n <= 0:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var dur := clampf(4.2 / maxf(decay, 1.0), 0.40, 1.85)
	var seg_n := int(dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var c1 := 1.0
	var s1 := 0.0
	var c5 := 1.0
	var s5 := 0.0
	var dc1 := cos(TAU * freq * 1.16 * dt)
	var ds1 := sin(TAU * freq * 1.16 * dt)
	var dc5 := cos(TAU * freq * 1.74 * dt)
	var ds5 := sin(TAU * freq * 1.74 * dt)
	var dec_mul := exp(-decay * dt)
	var dec_hi_mul := exp(-(decay * 2.4) * dt)
	var mal_mul := exp(-46.0 * dt)
	var dec_env := 1.0
	var dec_hi := 1.0
	var mal_env := 0.32
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		if (k & 31) == 0 and lt < 0.22:
			var f_now := freq * (1.0 + 0.16 * exp(-lt * 34.0))
			dc1 = cos(TAU * f_now * dt)
			ds1 = sin(TAU * f_now * dt)
			dc5 = cos(TAU * f_now * 1.50 * dt)
			ds5 = sin(TAU * f_now * 1.50 * dt)
		var att := minf(lt / 0.008, 1.0)
		var tail := minf((dur - lt) / 0.08, 1.0)
		var nc1 := c1 * dc1 - s1 * ds1
		s1 = s1 * dc1 + c1 * ds1
		c1 = nc1
		var nc5 := c5 * dc5 - s5 * ds5
		s5 = s5 * dc5 + c5 * ds5
		c5 = nc5
		var s2 := 2.0 * s1 * c1
		var drum := s1 * (0.66 * dec_env + mal_env) + s5 * (0.22 * dec_hi) + s2 * (0.10 * dec_hi)
		buf[idx] += drum * att * tail * amp
		dec_env *= dec_mul
		dec_hi *= dec_hi_mul
		mal_env *= mal_mul
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_snare(
	buf: PackedFloat32Array,
	t_start: float,
	amp: float,
	accent: float,
	rng: RandomNumberGenerator
) -> void:
	var base_n := buf.size()
	if base_n <= 0:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var dur := 0.14
	var seg_n := int(dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var c := 1.0
	var s := 0.0
	var dc := cos(TAU * 192.0 * dt)
	var ds := sin(TAU * 192.0 * dt)
	var lp_hi := 0.0
	var lp_lo := 0.0
	var shell_env := 1.0
	var wire_env := 1.0
	var shell_mul := exp(-32.0 * dt)
	var wire_mul := exp(-(20.0 + (1.0 - accent) * 8.0) * dt)
	var shell_g := 0.42 + 0.18 * accent
	var wire_g := 0.66 + 0.24 * accent
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		if (k & 31) == 0 and lt < 0.06:
			var f_shell := lerpf(196.0, 154.0, minf(lt / 0.045, 1.0))
			dc = cos(TAU * f_shell * dt)
			ds = sin(TAU * f_shell * dt)
		var att := minf(lt / 0.002, 1.0)
		var tail := minf((dur - lt) / 0.022, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * 0.72
		lp_lo += (w - lp_lo) * 0.20
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		buf[idx] += (s * shell_env * shell_g + (lp_hi - lp_lo) * wire_env * wire_g) * att * tail * amp
		shell_env *= shell_mul
		wire_env *= wire_mul
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_guitar_pluck(
	buf: PackedFloat32Array,
	t_start: float,
	freq: float,
	amp: float,
	ring_sec: float = 1.65
) -> void:
	var base_n := buf.size()
	if base_n <= 0:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var seg_n := int(ring_sec * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var dph := TAU * freq * dt
	var dc := cos(dph)
	var ds := sin(dph)
	var c := 1.0
	var s := 0.0
	var bc := 1.0
	var bs := 0.0
	var bdc := cos(TAU * 112.0 * dt)
	var bds := sin(TAU * 112.0 * dt)
	var e1 := 1.0
	var e2 := 1.0
	var e3 := 1.0
	var eb := 0.12
	var m1 := exp(-2.35 * dt)
	var m2 := exp(-4.80 * dt)
	var m3 := exp(-8.60 * dt)
	var mb := exp(-65.0 * dt)
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		var att := minf(lt / 0.006, 1.0)
		var tail := minf((ring_sec - lt) / 0.08, 1.0)
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		var s2 := 2.0 * s * c
		var s3 := s * (3.0 - 4.0 * s * s)
		var wood := 0.0
		if eb > 0.002:
			var nbc := bc * bdc - bs * bds
			bs = bs * bdc + bc * bds
			bc = nbc
			wood = bs * eb
			eb *= mb
		var tone := s * 0.60 * e1 + s2 * 0.26 * e2 + s3 * 0.11 * e3 + wood
		buf[idx] += tone * att * tail * amp
		e1 *= m1
		e2 *= m2
		e3 *= m3
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_flute_note(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	freq: float,
	amp: float,
	rng: RandomNumberGenerator
) -> void:
	var base_n := buf.size()
	if base_n <= 0 or dur <= 0.01:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var release := 0.20
	var total_dur := dur + release
	var seg_n := int(total_dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var c := 1.0
	var s := 0.0
	var dc := cos(TAU * freq * dt)
	var ds := sin(TAU * freq * dt)
	var lp_air := 0.0
	var air_env := 0.14
	var air_mul := exp(-22.0 * dt)
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		if (k & 63) == 0:
			var vib_env := clampf((lt - 0.14) / 0.24, 0.0, 1.0)
			var dph := TAU * freq * (1.0 + 0.0052 * vib_env * sin(TAU * 5.2 * lt)) * dt
			dc = cos(dph)
			ds = sin(dph)
		var env := 1.0
		if lt < 0.075:
			var u := lt / 0.075
			env = u * u * (3.0 - 2.0 * u)
		elif lt > dur:
			var u_r := clampf((total_dur - lt) / release, 0.0, 1.0)
			env = u_r * u_r
		var nc := c * dc - s * ds
		s = s * dc + c * ds
		c = nc
		var s2 := 2.0 * s * c
		var s3 := s * (3.0 - 4.0 * s * s)
		var chiff := 0.0
		if air_env > 0.003:
			var w := rng.randf_range(-1.0, 1.0)
			lp_air += (w - lp_air) * 0.36
			chiff = lp_air * air_env
			air_env *= air_mul
		buf[idx] += (s * 0.78 + s2 * 0.16 + s3 * 0.04 + chiff) * env * amp
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_add_cymbal_swell(
	buf: PackedFloat32Array,
	t_start: float,
	dur: float,
	amp: float,
	rng: RandomNumberGenerator
) -> void:
	var base_n := buf.size()
	if base_n <= 0 or dur <= 0.1:
		return
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var seg_n := int(dur * float(CINE_SYNTH_RATE))
	var start_i := posmod(int(round(t_start * float(CINE_SYNTH_RATE))), base_n)
	var lp_hi := 0.0
	var lp_lo := 0.0
	var lp_soft := 0.0
	var peak_t := dur * 0.62
	var inv_pk := 1.0 / maxf(peak_t, 0.05)
	var inv_dn := 1.0 / maxf(dur - peak_t, 0.05)
	var idx := start_i
	for k in range(seg_n):
		var lt := float(k) * dt
		var env := 0.0
		if lt < peak_t:
			var u := lt * inv_pk
			env = u * u
		else:
			var u_d := clampf((dur - lt) * inv_dn, 0.0, 1.0)
			env = u_d * u_d
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * 0.72
		lp_lo += (w - lp_lo) * 0.24
		lp_soft += ((lp_hi - lp_lo) - lp_soft) * 0.62
		buf[idx] += lp_soft * env * amp
		idx += 1
		if idx == base_n:
			idx = 0


func _cine_master_and_pack(
	buf: PackedFloat32Array,
	reverb_wet: float = 0.28,
	warmth_lp: float = 0.76,
	drive: float = 1.38,
	check_gen: int = -1
) -> AudioStreamWAV:
	# Damped 2-tap concert-hall reverb (11025 Hz, pre-primed across loop boundary)
	# + cosine seamless loop crossfade + soft tanh limiter + crisp 2x linear upsample to 22050 Hz 16-bit PCM WAV!
	var base_n := buf.size()
	var fade_n := mini(int(LOOP_CROSSFADE_SEC * float(CINE_SYNTH_RATE)), base_n / 4)
	var wet_n := base_n + fade_n
	var wet_buf := PackedFloat32Array()
	wet_buf.resize(wet_n)

	const D1: int = 461
	const D2: int = 743
	var dly1 := PackedFloat32Array()
	dly1.resize(D1)
	var dly2 := PackedFloat32Array()
	dly2.resize(D2)
	var p1 := 0
	var p2 := 0
	var lp1 := 0.0
	var lp2 := 0.0
	var lp_out := 0.0
	var dry_w := 1.0 - reverb_wet * 0.40
	var wet_half := reverb_wet * 0.5

	# Pre-prime hall reverb from final 1.0s of ring buffer
	var prime_n := mini(CINE_SYNTH_RATE, base_n)
	var prime_start := base_n - prime_n
	for k in range(prime_n):
		var x := buf[prime_start + k]
		var t1 := dly1[p1]
		var t2 := dly2[p2]
		lp1 += (t1 - lp1) * 0.56
		lp2 += (t2 - lp2) * 0.48
		dly1[p1] = x + lp2 * 0.36
		dly2[p2] = x + lp1 * 0.32
		p1 += 1
		if p1 == D1:
			p1 = 0
		p2 += 1
		if p2 == D2:
			p2 = 0
		lp_out += ((x * dry_w + (lp1 + lp2) * wet_half) - lp_out) * warmth_lp

	# Main hall pass + continuation tail
	var peak_abs := 0.001
	var src_i := 0
	for i in range(wet_n):
		if check_gen >= 0 and (i & 4095) == 0 and check_gen != _get_cine_gen():
			return null
		var x := buf[src_i]
		src_i += 1
		if src_i == base_n:
			src_i = 0
		var t1 := dly1[p1]
		var t2 := dly2[p2]
		lp1 += (t1 - lp1) * 0.56
		lp2 += (t2 - lp2) * 0.48
		dly1[p1] = x + lp2 * 0.36
		dly2[p2] = x + lp1 * 0.32
		p1 += 1
		if p1 == D1:
			p1 = 0
		p2 += 1
		if p2 == D2:
			p2 = 0
		lp_out += ((x * dry_w + (lp1 + lp2) * wet_half) - lp_out) * warmth_lp
		wet_buf[i] = lp_out
		var a := absf(lp_out)
		if a > peak_abs:
			peak_abs = a

	# Seamless cosine loop crossfade across [0..fade_n-1]
	var inv_fade := PI / float(maxi(fade_n, 1))
	for k in range(fade_n):
		var w_in := 0.5 - 0.5 * cos(float(k) * inv_fade)
		wet_buf[k] = wet_buf[k] * w_in + wet_buf[base_n + k] * (1.0 - w_in)

	# Single-pass soft tanh mastering + 2x linear upsample (11025 -> 22050 Hz) directly into 16-bit PCM bytes!
	var norm_gain := clampf(drive / maxf(peak_abs, 0.72), 0.65, 1.55)
	var out_samples := base_n * 2
	var pcm := PackedByteArray()
	pcm.resize(out_samples * 2)
	var y_curr := clampf(tanh(wet_buf[0] * norm_gain) * 0.88, -0.90, 0.90)
	var y_first := y_curr
	var byte_pos := 0
	for i in range(base_n):
		if check_gen >= 0 and (i & 4095) == 0 and check_gen != _get_cine_gen():
			return null
		var y_next := y_first if (i + 1 == base_n) else clampf(tanh(wet_buf[i + 1] * norm_gain) * 0.88, -0.90, 0.90)
		var v0 := clampi(int(roundf(y_curr * 32767.0)), -32767, 32767)
		var v1 := clampi(int(roundf((y_curr + y_next) * 16383.5)), -32767, 32767)
		pcm.encode_s16(byte_pos, v0)
		pcm.encode_s16(byte_pos + 2, v1)
		byte_pos += 4
		y_curr = y_next

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = out_samples
	return wav


func _gen_cinematic_movement_1(check_gen: int = -1) -> AudioStreamWAV:
	# Movement 1 (32.00s, 90 BPM, 12 bars): "Binh Minh Bien Khoi" (Acts 1-3)
	# D Major / Vietnamese pentatonic (D-E-F#-A-B): lush String Pads + expressive Solo French Horn + soft Timpani swells
	var beat := 60.0 / 90.0
	var bar := beat * 4.0
	var duration := bar * 12.0 # 32.00s exact
	var base_n := int(round(duration * float(CINE_SYNTH_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(base_n)

	# 12-bar D Major uplifting progression: D - Bm7 - Gmaj7 - A (x2) -> Bm7 - Gmaj7 - D/A - A
	var chords: Array[PackedFloat32Array] = [
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99]), # Bar 0: D
		PackedFloat32Array([123.47, 185.00, 220.00, 293.66]), # Bar 1: Bm7
		PackedFloat32Array([196.00, 246.94, 293.66, 369.99]), # Bar 2: Gmaj7
		PackedFloat32Array([110.00, 164.81, 220.00, 277.18]), # Bar 3: A
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99, 440.00]), # Bar 4: D (richer swell)
		PackedFloat32Array([123.47, 185.00, 246.94, 293.66, 369.99]), # Bar 5: Bm
		PackedFloat32Array([196.00, 246.94, 293.66, 392.00, 493.88]), # Bar 6: G
		PackedFloat32Array([110.00, 164.81, 220.00, 329.63, 440.00]), # Bar 7: A(add4)->A
		PackedFloat32Array([123.47, 185.00, 246.94, 369.99, 440.00]), # Bar 8: Bm7
		PackedFloat32Array([196.00, 246.94, 293.66, 369.99, 440.00]), # Bar 9: Gmaj7
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99, 587.33]), # Bar 10: D/A soaring
		PackedFloat32Array([110.00, 164.81, 220.00, 277.18, 329.63]), # Bar 11: A resolve -> D
	]
	var roots := PackedFloat32Array([
		73.42, 123.47, 98.00, 110.00,
		73.42, 123.47, 98.00, 110.00,
		123.47, 98.00, 73.42, 110.00,
	])
	for b in range(12):
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		var t_bar := float(b) * bar
		var pad_amp := 0.25 if b < 4 else (0.30 if b < 8 else 0.32)
		_cine_add_string_chord(buf, t_bar, bar * 0.98, chords[b], pad_amp, 0.38, 0.56, 0.0034)
		_cine_add_low_brass(buf, t_bar, bar * 0.92, roots[b], 0.24 if b < 4 else 0.28, 0.14, 0.28)
		if b >= 4:
			_cine_add_timpani(buf, t_bar, roots[b], 0.18 if b < 8 else 0.22, 2.8)

	# Gentle timpani swells leading into major phrases (Bars 3->4, 7->8, 11->0)
	for sb in [3, 7, 11]:
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		var t_sw := float(sb) * bar + beat * 2.5
		for r in range(6):
			var u := float(r) / 5.0
			_cine_add_timpani(buf, t_sw + float(r) * beat * 0.25, 110.0 if r < 5 else 73.42, lerpf(0.06, 0.20, u), 4.2)

	# Expressive Solo French Horn maritime horizon motif (start_beat, dur_beats, freq, amp)
	var horn_melody := [
		# Phrase A (Bars 0-3): Sunrise unfolding over Truong Sa horizon
		[0.5, 2.0, 293.66, 0.34], [2.5, 0.75, 329.63, 0.32], [3.25, 0.75, 369.99, 0.35],
		[4.0, 2.2, 440.00, 0.38], [6.25, 0.75, 369.99, 0.33], [7.0, 1.0, 329.63, 0.31],
		[8.0, 1.75, 293.66, 0.34], [9.75, 0.75, 246.94, 0.30], [10.5, 1.5, 293.66, 0.33],
		[12.0, 2.5, 329.63, 0.35], [14.75, 1.0, 369.99, 0.34],
		# Phrase B (Bars 4-7): Proud climb to D5 horizon crest
		[16.0, 1.5, 369.99, 0.36], [17.5, 1.5, 440.00, 0.38], [19.0, 1.0, 493.88, 0.38],
		[20.0, 1.5, 440.00, 0.36], [21.5, 1.0, 369.99, 0.34], [22.5, 1.5, 440.00, 0.37],
		[24.0, 2.5, 587.33, 0.42], [26.5, 0.75, 493.88, 0.37], [27.25, 0.75, 440.00, 0.36],
		[28.0, 1.5, 369.99, 0.35], [29.5, 2.2, 329.63, 0.35],
		# Phrase C (Bars 8-11): Noble sovereign resolution back to Bar 0
		[32.0, 1.5, 493.88, 0.39], [33.5, 1.5, 440.00, 0.37], [35.0, 1.0, 369.99, 0.35],
		[36.0, 1.5, 329.63, 0.34], [37.5, 1.0, 293.66, 0.34], [38.5, 1.5, 329.63, 0.34],
		[40.0, 2.0, 369.99, 0.38], [42.0, 1.75, 440.00, 0.39],
		[44.0, 1.5, 369.99, 0.35], [45.5, 2.2, 329.63, 0.33],
	]
	for note in horn_melody:
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		_cine_add_horn_note(buf, float(note[0]) * beat, float(note[1]) * beat, float(note[2]), float(note[3]))

	return _cine_master_and_pack(buf, 0.32, 0.72, 1.38, check_gen)


func _gen_cinematic_movement_2(check_gen: int = -1) -> AudioStreamWAV:
	# Movement 2 (33.10s, 116 BPM, 16 bars): "Nhip Trong San Sang" (Acts 4-6)
	# Military snare drum march cadence (116 BPM) + driving low brass ostinato + tactical string pulse
	var beat := 60.0 / 116.0
	var bar := beat * 4.0
	var duration := bar * 16.0 # 33.103s exact
	var base_n := int(round(duration * float(CINE_SYNTH_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(base_n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64002

	var bar_roots := PackedFloat32Array([
		73.42, 65.41, 98.00, 110.00,
		73.42, 123.47, 98.00, 110.00,
		123.47, 98.00, 73.42, 110.00,
		98.00, 110.00, 123.47, 110.00,
	])
	var pulse_hi := PackedFloat32Array([
		440.00, 392.00, 392.00, 440.00,
		440.00, 369.99, 392.00, 440.00,
		493.88, 440.00, 440.00, 440.00,
		493.88, 554.37, 493.88, 554.37,
	])
	var pulse_mid := PackedFloat32Array([
		293.66, 261.63, 293.66, 329.63,
		293.66, 246.94, 293.66, 329.63,
		293.66, 293.66, 293.66, 329.63,
		293.66, 329.63, 369.99, 329.63,
	])

	for b in range(16):
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		var t_bar := float(b) * bar
		var r_hz := bar_roots[b]
		var energy := 0.85 if b < 8 else 1.05

		# 1. Crisp Military Snare March Cadence at 116 BPM
		_cine_add_snare(buf, t_bar + beat * 0.0, 0.25 * energy, 1.0, rng)
		_cine_add_snare(buf, t_bar + beat * 1.0, 0.16 * energy, 0.45, rng)
		_cine_add_snare(buf, t_bar + beat * 2.0, 0.24 * energy, 0.92, rng)
		_cine_add_snare(buf, t_bar + beat * 2.75, 0.14 * energy, 0.35, rng)
		_cine_add_snare(buf, t_bar + beat * 3.0, 0.22 * energy, 0.85, rng)
		_cine_add_snare(buf, t_bar + beat * 3.5, 0.17 * energy, 0.55, rng)
		# Crisp parade crescendo rolls on Bars 7 and 15
		if b == 7 or b == 15:
			for step in range(8):
				var u := float(step) / 7.0
				_cine_add_snare(buf, t_bar + beat * (2.0 + float(step) * 0.25), lerpf(0.12, 0.28, u), lerpf(0.4, 1.0, u), rng)

		# 2. Driving Low Brass / Double-Bass Ostinato
		_cine_add_low_brass(buf, t_bar + beat * 0.0, beat * 0.85, r_hz, 0.32 * energy, 0.022, 0.10)
		_cine_add_low_brass(buf, t_bar + beat * 1.0, beat * 0.42, r_hz, 0.24 * energy, 0.018, 0.08)
		_cine_add_low_brass(buf, t_bar + beat * 1.5, beat * 0.42, r_hz * 1.5, 0.22 * energy, 0.018, 0.08)
		_cine_add_low_brass(buf, t_bar + beat * 2.0, beat * 0.85, r_hz, 0.30 * energy, 0.022, 0.10)
		_cine_add_low_brass(buf, t_bar + beat * 3.0, beat * 0.45, r_hz * 1.5, 0.24 * energy, 0.018, 0.08)
		_cine_add_low_brass(buf, t_bar + beat * 3.5, beat * 0.42, r_hz, 0.25 * energy, 0.018, 0.08)

		# 3. Focused Radar-Tactical Staccato String Pulse (8th-note drive)
		var f_lo := pulse_mid[b]
		var f_hi := pulse_hi[b]
		for eighth in range(8):
			var accent_s := 1.0 if (eighth % 2 == 0) else 0.72
			var f_s := f_lo if (eighth % 2 == 0) else f_hi
			_cine_add_staccato_string(buf, t_bar + float(eighth) * beat * 0.5, beat * 0.42, f_s, 0.16 * accent_s * energy)

		# 4. Tuned Timpani accents on strong downbeats
		if b % 2 == 0 or b >= 12:
			_cine_add_timpani(buf, t_bar, r_hz, 0.26 * energy, 3.6)
		if b >= 8:
			_cine_add_timpani(buf, t_bar + beat * 2.0, r_hz, 0.19, 3.8)
			_cine_add_string_chord(buf, t_bar, bar * 0.96, PackedFloat32Array([f_lo, f_hi]), 0.17, 0.22, 0.30, 0.0028)

	# 5. Determined French Horn tactical counter-theme entering in Section B (Bars 8-15)
	var horn_march := [
		[32.0, 1.5, 293.66, 0.34], [33.5, 0.5, 369.99, 0.32], [34.0, 2.0, 440.00, 0.38],
		[36.0, 1.5, 493.88, 0.38], [37.5, 0.5, 440.00, 0.35], [38.0, 1.5, 369.99, 0.35], [39.5, 0.5, 329.63, 0.32],
		[40.0, 1.5, 293.66, 0.35], [41.5, 0.5, 329.63, 0.33], [42.0, 1.0, 369.99, 0.36], [43.0, 1.0, 440.00, 0.38],
		[44.0, 3.2, 329.63, 0.37],
		[48.0, 1.5, 392.00, 0.38], [49.5, 0.5, 440.00, 0.36], [50.0, 2.0, 493.88, 0.40],
		[52.0, 1.5, 440.00, 0.38], [53.5, 0.5, 369.99, 0.36], [54.0, 2.0, 440.00, 0.40],
		[56.0, 1.5, 493.88, 0.41], [57.5, 0.5, 554.37, 0.38], [58.0, 2.0, 587.33, 0.43],
		[60.0, 3.5, 440.00, 0.42],
	]
	for note in horn_march:
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		_cine_add_horn_note(buf, float(note[0]) * beat, float(note[1]) * beat, float(note[2]), float(note[3]))

	return _cine_master_and_pack(buf, 0.22, 0.80, 1.42, check_gen)


func _gen_cinematic_movement_3(check_gen: int = -1) -> AudioStreamWAV:
	# Movement 3 (34.29s, 112 BPM, 16 bars): "Cao Trao Hao Hung Khi Tai" (Acts 7-8)
	# Bold triumphant Trumpet & Brass Fanfare (D5-A5-B5-A5-F#5-A5-D6!) + thunderous Timpani + full orchestral strings
	var beat := 60.0 / 112.0
	var bar := beat * 4.0
	var duration := bar * 16.0 # 34.286s exact
	var base_n := int(round(duration * float(CINE_SYNTH_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(base_n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64003

	var chords: Array[PackedFloat32Array] = [
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99]), # Bar 0: D
		PackedFloat32Array([138.59, 220.00, 277.18, 329.63]), # Bar 1: A/C#
		PackedFloat32Array([123.47, 185.00, 246.94, 369.99]), # Bar 2: Bm
		PackedFloat32Array([196.00, 246.94, 329.63, 440.00]), # Bar 3: G -> A
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99]), # Bar 4: D
		PackedFloat32Array([196.00, 246.94, 293.66, 392.00]), # Bar 5: G
		PackedFloat32Array([164.81, 220.00, 277.18, 329.63]), # Bar 6: Em7 -> A
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99]), # Bar 7: D
		PackedFloat32Array([123.47, 185.00, 246.94, 369.99]), # Bar 8: Bm
		PackedFloat32Array([196.00, 246.94, 293.66, 392.00]), # Bar 9: G
		PackedFloat32Array([185.00, 220.00, 293.66, 369.99]), # Bar 10: D/F#
		PackedFloat32Array([110.00, 164.81, 220.00, 277.18]), # Bar 11: A
		PackedFloat32Array([196.00, 246.94, 293.66, 392.00]), # Bar 12: G
		PackedFloat32Array([110.00, 164.81, 220.00, 329.63]), # Bar 13: A
		PackedFloat32Array([123.47, 185.00, 246.94, 392.00]), # Bar 14: Bm -> G
		PackedFloat32Array([110.00, 164.81, 220.00, 277.18]), # Bar 15: A climax -> D
	]
	var roots := PackedFloat32Array([
		73.42, 110.00, 123.47, 98.00,
		73.42, 98.00, 110.00, 73.42,
		123.47, 98.00, 92.50, 110.00,
		98.00, 110.00, 123.47, 110.00,
	])

	for b in range(16):
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		var t_bar := float(b) * bar
		var r_hz := roots[b]
		# Lush symphonic string canopy
		_cine_add_string_chord(buf, t_bar, bar * 0.98, chords[b], 0.28, 0.24, 0.36, 0.0036)
		# Full symphonic brass bass (Tuba + Trombones)
		_cine_add_low_brass(buf, t_bar, beat * 1.85, r_hz, 0.34, 0.028, 0.14)
		_cine_add_low_brass(buf, t_bar + beat * 2.0, beat * 0.90, r_hz * 1.5, 0.26, 0.025, 0.12)
		_cine_add_low_brass(buf, t_bar + beat * 3.0, beat * 0.90, r_hz * 2.0, 0.25, 0.025, 0.12)
		# Thunderous Timpani hits + ceremonial snare punctuation
		_cine_add_timpani(buf, t_bar, r_hz, 0.34, 2.8)
		_cine_add_timpani(buf, t_bar + beat * 2.0, r_hz, 0.24, 3.2)
		_cine_add_snare(buf, t_bar + beat * 1.0, 0.18, 0.70, rng)
		_cine_add_snare(buf, t_bar + beat * 3.0, 0.21, 0.88, rng)
		_cine_add_snare(buf, t_bar + beat * 3.5, 0.15, 0.50, rng)
		if b == 3 or b == 7 or b == 11 or b == 15:
			for step in range(8):
				var u := float(step) / 7.0
				_cine_add_timpani(buf, t_bar + beat * (2.0 + float(step) * 0.25), 110.0 if step < 7 else 73.42, lerpf(0.11, 0.34, u), 4.2)

	# Golden orchestral cymbal swells on Bars 0, 4, 12
	_cine_add_cymbal_swell(buf, bar * 15.2, bar * 1.4, 0.19, rng)
	_cine_add_cymbal_swell(buf, bar * 3.3, bar * 1.2, 0.17, rng)
	_cine_add_cymbal_swell(buf, bar * 11.3, bar * 1.2, 0.18, rng)

	# Heroic French Horn bass/mid harmonies & answers
	var horn_support := [
		[0.0, 2.0, 293.66, 0.26], [2.0, 2.0, 440.00, 0.26],
		[4.0, 2.0, 329.63, 0.26], [6.0, 2.0, 440.00, 0.26],
		[8.0, 2.0, 369.99, 0.26], [10.0, 2.0, 440.00, 0.26],
		[12.0, 2.0, 392.00, 0.28], [14.0, 2.0, 440.00, 0.30],
		[32.0, 1.5, 293.66, 0.34], [33.5, 0.5, 369.99, 0.32], [34.0, 2.0, 440.00, 0.36],
		[36.0, 1.5, 493.88, 0.36], [37.5, 0.5, 440.00, 0.34], [38.0, 2.0, 392.00, 0.34],
		[40.0, 2.0, 369.99, 0.35], [42.0, 2.0, 440.00, 0.36],
		[44.0, 3.6, 329.63, 0.36],
		[48.0, 2.0, 392.00, 0.32], [50.0, 2.0, 493.88, 0.34],
		[52.0, 2.0, 440.00, 0.34], [54.0, 2.0, 554.37, 0.34],
		[56.0, 2.0, 493.88, 0.35], [58.0, 2.0, 392.00, 0.33],
		[60.0, 3.6, 440.00, 0.36],
	]
	for hn in horn_support:
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		_cine_add_horn_note(buf, float(hn[0]) * beat, float(hn[1]) * beat, float(hn[2]), float(hn[3]))

	# Signature Triumphant Trumpet Fanfare: D5-A5-B5-A5-F#5-A5-D6!
	var trumpet_fanfare := [
		[0.0, 1.5, 587.33, 0.34], [1.5, 0.5, 587.33, 0.29], [2.0, 1.5, 880.00, 0.37], [3.5, 0.5, 987.77, 0.36],
		[4.0, 1.5, 880.00, 0.36], [5.5, 0.5, 739.99, 0.34], [6.0, 2.0, 880.00, 0.38],
		[8.0, 3.2, 1174.66, 0.40], [11.25, 0.75, 987.77, 0.35],
		[12.0, 1.5, 880.00, 0.36], [13.5, 0.5, 739.99, 0.34], [14.0, 1.8, 880.00, 0.37],
		[16.0, 1.5, 987.77, 0.38], [17.5, 0.5, 880.00, 0.35], [18.0, 1.5, 739.99, 0.35], [19.5, 0.5, 659.25, 0.33],
		[20.0, 1.0, 739.99, 0.35], [21.0, 1.0, 880.00, 0.37], [22.0, 2.0, 987.77, 0.39],
		[24.0, 1.5, 880.00, 0.37], [25.5, 0.5, 987.77, 0.37], [26.0, 2.0, 1174.66, 0.41],
		[28.0, 3.4, 880.00, 0.38],
		[34.0, 1.0, 987.77, 0.35], [35.0, 1.0, 880.00, 0.34],
		[38.0, 1.5, 739.99, 0.35], [39.5, 0.5, 587.33, 0.32],
		[40.0, 1.5, 659.25, 0.34], [41.5, 0.5, 739.99, 0.35], [42.0, 2.0, 880.00, 0.38],
		[44.5, 0.5, 739.99, 0.33], [45.0, 1.0, 880.00, 0.36], [46.0, 1.8, 987.77, 0.38],
		[48.0, 1.0, 783.99, 0.36], [49.0, 1.0, 880.00, 0.38], [50.0, 1.5, 987.77, 0.39], [51.5, 0.5, 880.00, 0.36],
		[52.0, 2.0, 1174.66, 0.42], [54.0, 1.0, 987.77, 0.38], [55.0, 1.0, 880.00, 0.37],
		[56.0, 1.5, 739.99, 0.36], [57.5, 0.5, 880.00, 0.37], [58.0, 2.0, 987.77, 0.39],
		[60.0, 2.5, 1174.66, 0.42], [62.5, 1.3, 880.00, 0.36],
	]
	for tn in trumpet_fanfare:
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		_cine_add_trumpet_note(buf, float(tn[0]) * beat, float(tn[1]) * beat, float(tn[2]), float(tn[3]))

	return _cine_master_and_pack(buf, 0.28, 0.78, 1.42, check_gen)


func _gen_cinematic_movement_4(check_gen: int = -1) -> AudioStreamWAV:
	# Movement 4 (30.00s, 80 BPM, 10 bars): "Am Ap Quan Dan" (Acts 9-10)
	# Warm acoustic guitar fingerpicked arpeggios + tender lyrical strings + Vietnamese pentatonic flute
	var beat := 60.0 / 80.0 # 0.75s
	var bar := beat * 4.0 # 3.00s
	var duration := bar * 10.0 # 30.00s exact
	var base_n := int(round(duration * float(CINE_SYNTH_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(base_n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64004

	var arps: Array[PackedFloat32Array] = [
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99, 440.00, 369.99, 293.66, 220.00]), # Bar 0: D
		PackedFloat32Array([123.47, 185.00, 246.94, 293.66, 369.99, 293.66, 246.94, 185.00]), # Bar 1: Bm7
		PackedFloat32Array([98.00, 146.83, 246.94, 293.66, 369.99, 293.66, 246.94, 146.83]),  # Bar 2: Gmaj7
		PackedFloat32Array([110.00, 164.81, 220.00, 277.18, 329.63, 277.18, 220.00, 164.81]), # Bar 3: A6
		PackedFloat32Array([146.83, 220.00, 293.66, 369.99, 440.00, 369.99, 293.66, 220.00]), # Bar 4: D
		PackedFloat32Array([92.50, 185.00, 220.00, 277.18, 369.99, 277.18, 220.00, 185.00]),  # Bar 5: F#m7
		PackedFloat32Array([98.00, 146.83, 246.94, 293.66, 369.99, 293.66, 246.94, 146.83]),  # Bar 6: Gmaj7
		PackedFloat32Array([164.81, 246.94, 293.66, 369.99, 110.00, 220.00, 277.18, 329.63]), # Bar 7: Em7 -> A
		PackedFloat32Array([98.00, 196.00, 246.94, 369.99, 146.83, 220.00, 293.66, 369.99]),  # Bar 8: Gmaj7 -> D/F#
		PackedFloat32Array([164.81, 246.94, 293.66, 329.63, 110.00, 220.00, 329.63, 277.18]), # Bar 9: Em7 -> A9
	]
	var pad_chords: Array[PackedFloat32Array] = [
		PackedFloat32Array([146.83, 293.66, 369.99]),
		PackedFloat32Array([123.47, 246.94, 369.99]),
		PackedFloat32Array([196.00, 293.66, 369.99]),
		PackedFloat32Array([110.00, 220.00, 329.63]),
		PackedFloat32Array([146.83, 293.66, 440.00]),
		PackedFloat32Array([185.00, 277.18, 369.99]),
		PackedFloat32Array([196.00, 293.66, 493.88]),
		PackedFloat32Array([164.81, 246.94, 329.63]),
		PackedFloat32Array([196.00, 293.66, 369.99]),
		PackedFloat32Array([110.00, 220.00, 329.63]),
	]

	for b in range(10):
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		var t_bar := float(b) * bar
		var arp := arps[b]
		for s in range(8):
			var accent := 0.30 if s == 0 else (0.24 if s == 4 else 0.19)
			var ring := 2.15 if (s == 0 or s == 4) else 1.45
			_cine_add_guitar_pluck(buf, t_bar + float(s) * beat * 0.5, arp[s], accent, ring)
		_cine_add_string_chord(buf, t_bar, bar * 0.96, pad_chords[b], 0.21, 0.55, 0.65, 0.0030)

	# Soft Vietnamese Pentatonic Flute melody (warm golden sunset coastal phrasing)
	var flute_melody := [
		[1.0, 1.5, 587.33, 0.24], [2.5, 0.5, 659.25, 0.22], [3.0, 1.0, 739.99, 0.25],
		[4.0, 2.0, 880.00, 0.27], [6.0, 1.0, 739.99, 0.24], [7.0, 1.0, 659.25, 0.22],
		[8.0, 2.2, 587.33, 0.25], [10.5, 0.75, 493.88, 0.21], [11.25, 0.75, 587.33, 0.23],
		[12.0, 2.5, 659.25, 0.25],
		[16.5, 1.0, 739.99, 0.25], [17.5, 0.5, 880.00, 0.25], [18.0, 2.0, 987.77, 0.28],
		[20.0, 1.5, 880.00, 0.26], [21.5, 0.5, 739.99, 0.24], [22.0, 2.0, 659.25, 0.24],
		[24.0, 1.5, 739.99, 0.26], [25.5, 0.5, 880.00, 0.26], [26.0, 2.0, 1174.66, 0.29],
		[28.0, 1.5, 987.77, 0.27], [29.5, 2.2, 880.00, 0.26],
		[32.0, 1.5, 739.99, 0.25], [33.5, 0.5, 659.25, 0.23], [34.0, 2.0, 587.33, 0.25],
		[36.0, 1.5, 659.25, 0.24], [37.5, 2.0, 739.99, 0.23],
	]
	for fn in flute_melody:
		if check_gen >= 0 and check_gen != _get_cine_gen():
			return null
		_cine_add_flute_note(buf, float(fn[0]) * beat, float(fn[1]) * beat, float(fn[2]), float(fn[3]), rng)

	return _cine_master_and_pack(buf, 0.30, 0.70, 1.32, check_gen)


func _gen_cinematic_movement_5(check_gen: int = -1) -> AudioStreamWAV:
	# Movement 5 (28.00s, bar = 3.50s, 8 bars): "Dem Truong Sa & Finale Trang Le" (Acts 11-12)
	# Nocturnal shimmer -> gathering timpani & horn swell -> grand D Major add9 Finale -> serene ocean stillness
	var beat := 0.875
	var bar := 3.50
	var duration := bar * 8.0 # 28.00s exact
	var base_n := int(round(duration * float(CINE_SYNTH_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(base_n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64005

	# Bars 0-2: Nocturnal Shimmer over starlit Truong Sa night sea
	_cine_add_string_chord(buf, bar * 0.0, bar * 1.05, PackedFloat32Array([146.83, 293.66, 440.00, 659.25, 739.99]), 0.22, 0.70, 0.85, 0.0038)
	_cine_add_string_chord(buf, bar * 1.0, bar * 1.05, PackedFloat32Array([123.47, 246.94, 369.99, 587.33, 659.25]), 0.22, 0.65, 0.85, 0.0038)
	_cine_add_string_chord(buf, bar * 2.0, bar * 1.05, PackedFloat32Array([98.00, 196.00, 293.66, 440.00, 587.33]), 0.24, 0.60, 0.80, 0.0036)
	if check_gen >= 0 and check_gen != _get_cine_gen():
		return null
	_cine_add_flute_note(buf, beat * 1.0, beat * 2.2, 587.33, 0.20, rng)
	_cine_add_flute_note(buf, beat * 3.2, beat * 1.6, 880.00, 0.21, rng)
	_cine_add_flute_note(buf, beat * 5.0, beat * 2.4, 739.99, 0.20, rng)
	_cine_add_horn_note(buf, beat * 8.0, beat * 2.0, 293.66, 0.24, 0.0038)
	_cine_add_horn_note(buf, beat * 10.0, beat * 1.8, 329.63, 0.25, 0.0038)

	# Bars 3-4: Majestic Gathering Swell (G -> A -> Bm -> A/C#)
	if check_gen >= 0 and check_gen != _get_cine_gen():
		return null
	_cine_add_string_chord(buf, bar * 3.0, bar * 1.02, PackedFloat32Array([196.00, 246.94, 293.66, 392.00, 493.88]), 0.28, 0.45, 0.60, 0.0035)
	_cine_add_string_chord(buf, bar * 4.0, bar * 1.02, PackedFloat32Array([110.00, 220.00, 277.18, 329.63, 440.00]), 0.34, 0.35, 0.55, 0.0035)
	_cine_add_low_brass(buf, bar * 3.0, bar * 0.96, 98.00, 0.26, 0.20, 0.25)
	_cine_add_low_brass(buf, bar * 4.0, bar * 0.96, 110.00, 0.32, 0.14, 0.22)
	_cine_add_horn_note(buf, beat * 12.0, beat * 1.8, 392.00, 0.30)
	_cine_add_horn_note(buf, beat * 13.8, beat * 2.0, 440.00, 0.34)
	_cine_add_horn_note(buf, beat * 16.0, beat * 1.8, 493.88, 0.38)
	_cine_add_horn_note(buf, beat * 17.8, beat * 2.2, 554.37, 0.40)
	for r in range(14):
		var u := float(r) / 13.0
		_cine_add_timpani(buf, bar * 4.0 + float(r) * (bar / 14.0), 110.0, lerpf(0.08, 0.34, u * u), 4.0)
	_cine_add_cymbal_swell(buf, bar * 4.1, bar * 1.5, 0.22, rng)

	# Bars 5-6: GRAND MAJESTIC FINALE -- Full Brass + Strings D Major add9 Chord!
	if check_gen >= 0 and check_gen != _get_cine_gen():
		return null
	var d_maj_add9 := PackedFloat32Array([146.83, 220.00, 293.66, 329.63, 369.99, 440.00, 587.33, 659.25])
	_cine_add_string_chord(buf, bar * 5.0, bar * 2.05, d_maj_add9, 0.42, 0.32, 1.35, 0.0038)
	_cine_add_low_brass(buf, bar * 5.0, bar * 1.85, 73.42, 0.42, 0.06, 0.65)
	_cine_add_low_brass(buf, bar * 5.0, bar * 1.80, 146.83, 0.30, 0.08, 0.60)
	_cine_add_timpani(buf, bar * 5.0, 73.42, 0.44, 2.1)
	_cine_add_timpani(buf, bar * 6.0, 73.42, 0.32, 2.3)
	_cine_add_horn_note(buf, bar * 5.0, bar * 1.75, 440.00, 0.34)
	_cine_add_horn_note(buf, bar * 5.0, bar * 1.75, 369.99, 0.30)
	_cine_add_trumpet_note(buf, beat * 20.0, beat * 1.5, 587.33, 0.34)
	_cine_add_trumpet_note(buf, beat * 21.5, beat * 1.0, 659.25, 0.35)
	_cine_add_trumpet_note(buf, beat * 22.5, beat * 1.5, 739.99, 0.37)
	_cine_add_trumpet_note(buf, beat * 24.0, beat * 1.5, 880.00, 0.40)
	_cine_add_trumpet_note(buf, beat * 25.5, beat * 2.6, 1174.66, 0.38)

	# Bar 7: Gentle resolution into warm D add9 string shimmer & soft ocean stillness
	if check_gen >= 0 and check_gen != _get_cine_gen():
		return null
	_cine_add_string_chord(buf, bar * 7.0, bar * 0.95, PackedFloat32Array([146.83, 293.66, 329.63, 440.00]), 0.18, 0.45, 0.95, 0.0036)
	var ocean_start := int(round(bar * 6.7 * float(CINE_SYNTH_RATE)))
	var ocean_n := int(round(bar * 1.3 * float(CINE_SYNTH_RATE)))
	var lp_sea := 0.0
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var o_idx := posmod(ocean_start, base_n)
	for k in range(ocean_n):
		var u := float(k) / float(max(ocean_n, 1))
		var env := sin(u * PI)
		var w := rng.randf_range(-1.0, 1.0)
		lp_sea += (w - lp_sea) * 0.068
		buf[o_idx] += lp_sea * env * 0.16 * (0.8 + 0.2 * sin(TAU * 0.35 * float(k) * dt))
		o_idx += 1
		if o_idx == base_n:
			o_idx = 0

	return _cine_master_and_pack(buf, 0.35, 0.72, 1.38, check_gen)


func _gen_cine_chime_mil() -> AudioStreamWAV:
	# Crisp dignified naval command dialogue chime (D5 -> A5 warm marimba-brass pulse, 0.34s)
	var dur := 0.34
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(n):
		var t := float(i) * dt
		var s := 0.0
		if t >= 0.004 and t < 0.16:
			var lt := t - 0.004
			var env := minf(lt / 0.008, 1.0) * exp(-lt * 19.0)
			p1 += TAU * 587.33 * dt
			s += (sin(p1) * 0.68 + sin(p1 * 2.0) * 0.22) * env * 0.48
		if t >= 0.115:
			var lt := t - 0.115
			var env := minf(lt / 0.008, 1.0) * exp(-lt * 13.5) * minf((dur - t) / 0.04, 1.0)
			p2 += TAU * 880.00 * dt
			s += (sin(p2) * 0.66 + sin(p2 * 2.0) * 0.20 + sin(p2 * 3.0) * 0.08) * env * 0.54
		out[i] = clampf(s, -0.82, 0.82)
	return _pack_pcm_wav(out, false)


func _gen_cine_chime_civ() -> AudioStreamWAV:
	# Warm gentle coastal narrative dialogue chime (F#5 -> A5 soft harmonic harp, 0.40s)
	var dur := 0.40
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(n):
		var t := float(i) * dt
		var s := 0.0
		if t >= 0.005 and t < 0.24:
			var lt := t - 0.005
			var env := minf(lt / 0.014, 1.0) * exp(-lt * 11.5)
			p1 += TAU * 739.99 * dt
			s += (sin(p1) * 0.76 + sin(p1 * 2.0) * 0.14) * env * 0.42
		if t >= 0.125:
			var lt := t - 0.125
			var env := minf(lt / 0.014, 1.0) * exp(-lt * 9.5) * minf((dur - t) / 0.05, 1.0)
			p2 += TAU * 880.00 * dt
			s += (sin(p2) * 0.76 + sin(p2 * 2.0) * 0.14) * env * 0.46
		out[i] = clampf(s, -0.82, 0.82)
	return _pack_pcm_wav(out, false)


func _pack_cine_stinger_2x(buf: PackedFloat32Array) -> AudioStreamWAV:
	# 2x linear upsample (11025 -> 22050 Hz) directly into 16-bit signed mono PCM WAV
	var base_n := buf.size()
	if base_n <= 0:
		return null
	var out_samples := base_n * 2
	var pcm := PackedByteArray()
	pcm.resize(out_samples * 2)
	var y_curr := clampf(buf[0], -0.90, 0.90)
	var byte_pos := 0
	for i in range(base_n):
		var y_next := 0.0 if (i + 1 >= base_n) else clampf(buf[i + 1], -0.90, 0.90)
		var v0 := clampi(int(roundf(y_curr * 32767.0)), -32767, 32767)
		var v1 := clampi(int(roundf((y_curr + y_next) * 16383.5)), -32767, 32767)
		pcm.encode_s16(byte_pos, v0)
		pcm.encode_s16(byte_pos + 2, v1)
		byte_pos += 4
		y_curr = y_next
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav


func _gen_cine_turboprop() -> AudioStreamWAV:
	# 2.60s smooth twin-turboprop flyby whoosh (11025 Hz -> 2x upsampled 22050 Hz)
	var dur := 2.60
	var n := int(dur * float(CINE_SYNTH_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64103
	var ph := 0.0
	var lp_hi := 0.0
	var lp_lo := 0.0
	var lp_sub := 0.0
	for i in range(n):
		var t := float(i) * dt
		var u := t / dur
		var swell := sin(u * PI)
		var env := swell * swell
		var doppler := lerpf(112.0, 72.0, smoothstep(0.18, 0.85, u))
		ph += TAU * doppler * dt
		var twin_beat := 0.84 + 0.16 * sin(TAU * 5.4 * t)
		var prop := (sin(ph) * 0.42 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.14) * twin_beat
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * lerpf(0.24, 0.62, swell)
		lp_lo += (w - lp_lo) * 0.15
		lp_sub += (w - lp_sub) * 0.085
		var air_wash := (lp_hi - lp_lo) * 0.95 + lp_sub * 0.75
		out[i] = clampf(tanh((prop * 0.72 + air_wash * 0.68) * env * 1.12) * 0.84, -0.86, 0.86)
	return _pack_cine_stinger_2x(out)


func _gen_cine_radar_alert() -> AudioStreamWAV:
	# 0.72s crisp warm C4ISR tactical triple-pulse chime (11025 Hz -> 2x upsampled)
	var dur := 0.72
	var n := int(dur * float(CINE_SYNTH_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var pulses := [
		[0.010, 0.165, 587.33, 0.48],
		[0.210, 0.165, 739.99, 0.52],
		[0.415, 0.280, 880.00, 0.58],
	]
	for p in pulses:
		var t0 := float(p[0])
		var pd := float(p[1])
		var freq := float(p[2])
		var amp := float(p[3])
		var start_i := int(t0 * float(CINE_SYNTH_RATE))
		var seg_n := mini(int(pd * float(CINE_SYNTH_RATE)), n - start_i)
		var ph := 0.0
		var dec_mul := exp(-4.2 * dt)
		var dec := 1.0
		for k in range(seg_n):
			var lt := float(k) * dt
			var env := minf(lt / 0.010, 1.0) * minf((pd - lt) / 0.036, 1.0) * dec
			dec *= dec_mul
			ph += TAU * freq * dt
			var tone := sin(ph) * 0.72 + sin(ph * 1.5) * 0.16 + sin(ph * 2.0) * 0.10
			out[start_i + k] = clampf(out[start_i + k] + tone * env * amp, -0.84, 0.84)
	return _pack_cine_stinger_2x(out)


func _gen_cine_missile_thunder() -> AudioStreamWAV:
	# 2.60s dramatic VLS/Bastion cold-launch thump + attitude hiss + supersonic ramjet roar (11025 Hz -> 2x)
	var dur := 2.60
	var n := int(dur * float(CINE_SYNTH_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64105
	var lp_sub := 0.0
	var lp_mid := 0.0
	var lp_hi := 0.0
	var cold_ph := 0.0
	var ign_ph := 0.0
	var cold_dec := 1.0
	var cold_mul := exp(-6.2 * dt)
	var ign_dec := 1.0
	var ign_mul := exp(-7.2 * dt)
	for i in range(n):
		var t := float(i) * dt
		var tail_fade := clampf((dur - t) / 0.48, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_sub += (w - lp_sub) * 0.115
		lp_mid += (w - lp_mid) * 0.42
		lp_hi += (w - lp_hi) * 0.76
		# Stage 1: Pneumatic cold-launch thump (0.00..0.38s)
		cold_ph += TAU * lerpf(92.0, 32.0, clampf(t / 0.34, 0.0, 1.0)) * dt
		var cold := (sin(cold_ph) * 0.75 + lp_sub * 0.80) * minf(t / 0.008, 1.0) * cold_dec * 0.72
		cold_dec *= cold_mul
		# Stage 2: Attitude thruster hiss (0.28..0.56s)
		var hiss := 0.0
		if t >= 0.28 and t <= 0.56:
			var ht := t - 0.28
			var h_env := minf(ht / 0.015, 1.0) * minf((0.28 - ht) / 0.04, 1.0)
			hiss = (lp_hi - lp_mid) * h_env * 0.65
		# Stage 3: Main ramjet ignition boom + roaring ascent (0.48..2.60s)
		var roar := 0.0
		if t >= 0.48:
			var rt := t - 0.48
			var ru := rt / (dur - 0.48)
			ign_ph += TAU * lerpf(124.0, 36.0, clampf(rt / 0.32, 0.0, 1.0)) * dt
			var boom := sin(ign_ph) * minf(rt / 0.006, 1.0) * ign_dec * 0.78
			ign_dec *= ign_mul
			var jet_env := minf(rt / 0.09, 1.0) * clampf(1.0 - maxf(ru - 0.45, 0.0) / 0.55, 0.0, 1.0)
			var crackle := 0.84 + 0.16 * sin(TAU * 21.0 * rt)
			roar = boom + (lp_sub * 1.30 + lp_mid * 0.85 + (lp_hi - lp_mid) * 0.48) * crackle * jet_env * 0.78
		out[i] = clampf(tanh((cold + hiss + roar) * 1.15) * tail_fade * 0.86, -0.88, 0.88)
	return _pack_cine_stinger_2x(out)


func _gen_cine_volleyball_cheer() -> AudioStreamWAV:
	# 1.85s bright coastal referee whistle trill + volleyball spike thwack + crowd cheer (11025 Hz -> 2x)
	var dur := 1.85
	var n := int(dur * float(CINE_SYNTH_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(CINE_SYNTH_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64107
	var w_ph := 0.0
	var sp_ph := 0.0
	var lp_hi := 0.0
	var lp_mid := 0.0
	var lp_lo := 0.0
	var c1 := 0.0
	var c2 := 0.0
	var c_dec := 1.0
	var c_mul := exp(-0.95 * dt)
	for i in range(n):
		var t := float(i) * dt
		var tail_fade := clampf((dur - t) / 0.34, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * 0.68
		lp_mid += (w - lp_mid) * 0.29
		lp_lo += (w - lp_lo) * 0.105
		var sig := 0.0
		if t >= 0.02 and t < 0.30:
			var wt := t - 0.02
			var w_env := minf(wt / 0.015, 1.0) * minf((0.28 - wt) / 0.035, 1.0)
			var trill := 0.72 + 0.28 * sin(TAU * 34.0 * wt)
			w_ph += TAU * (2480.0 + 95.0 * sin(TAU * 34.0 * wt)) * dt
			sig += sin(w_ph) * trill * w_env * 0.24
		if t >= 0.33 and t < 0.54:
			var st := t - 0.33
			sp_ph += TAU * lerpf(215.0, 114.0, clampf(st / 0.09, 0.0, 1.0)) * dt
			var slap := lp_hi * exp(-st * 64.0) * 0.45
			var drum := (sin(sp_ph) * 0.68 + sin(sp_ph * 1.92) * 0.20) * minf(st / 0.004, 1.0) * exp(-st * 22.0) * 0.65
			sig += slap + drum
		if t >= 0.42:
			var ct := t - 0.42
			var c_env := minf(ct / 0.18, 1.0) * c_dec
			c_dec *= c_mul
			c1 += TAU * (310.0 + 55.0 * sin(TAU * 2.4 * ct)) * dt
			c2 += TAU * (490.0 + 70.0 * sin(TAU * 3.1 * ct + 0.9)) * dt
			var clp := 0.5 + 0.5 * sin(TAU * 9.5 * ct)
			var clap_mod := 0.74 + 0.26 * clp * clp
			var voices := (sin(c1) * 0.16 + sin(c2) * 0.12) * c_env
			var applause := (lp_hi - lp_mid) * clap_mod * 0.68 + (lp_mid - lp_lo) * 0.55
			sig += (voices + applause * c_env) * 0.78
		out[i] = clampf(tanh(sig * 1.08) * tail_fade * 0.84, -0.86, 0.86)
	return _pack_cine_stinger_2x(out)


func _gen_cine_finale_hit() -> AudioStreamWAV:
	# 3.40s Grand Finale logo impact (11025 Hz -> 2x upsampled, batched voices + multiplicative decay -> 20x faster!)
	var dur := 3.40
	var n := int(dur * float(CINE_SYNTH_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 64108
	var dt := 1.0 / float(CINE_SYNTH_RATE)

	# 1. Deep orchestral timpani & sub-bass impact + batched 9-voice D Major add9 brass/string chord in 1 pass!
	var freqs := PackedFloat32Array([73.42, 146.83, 220.00, 293.66, 329.63, 369.99, 440.00, 587.33, 659.25])
	var vc := PackedFloat64Array()
	var vs := PackedFloat64Array()
	var vdc := PackedFloat64Array()
	var vds := PackedFloat64Array()
	vc.resize(9)
	vs.resize(9)
	vdc.resize(9)
	vds.resize(9)
	for fi in range(9):
		var dph := TAU * freqs[fi] * dt
		vc[fi] = 1.0
		vs[fi] = 0.0
		vdc[fi] = cos(dph)
		vds[fi] = sin(dph)

	var sub_ph := 0.0
	var timp_ph := 0.0
	var sub_dec := 1.0
	var sub_mul := exp(-2.2 * dt)
	var timp_dec := 1.0
	var timp_mul := exp(-2.5 * dt)
	var timp_bend := 1.0
	var timp_bend_mul := exp(-30.0 * dt)
	var chord_dec := 1.0
	var chord_mul := exp(-0.92 * dt)
	var cym_dec := 1.0
	var cym_mul := exp(-1.15 * dt)
	var chord_lp := 0.0
	var lp_hi := 0.0
	var lp_lo := 0.0
	var timp_end := mini(int(2.2 * float(CINE_SYNTH_RATE)), n)
	var chord_dec_start := int(0.35 * float(CINE_SYNTH_RATE))
	var inv_att := 1.0 / 0.085
	var inv_rel := 1.0 / 0.55

	for i in range(n):
		var t := float(i) * dt
		var acc := 0.0
		if i < timp_end:
			var att := minf(t * 125.0, 1.0)
			var f_sub := lerpf(58.0, 36.71, clampf(t * 5.555, 0.0, 1.0))
			sub_ph += TAU * f_sub * dt
			timp_ph += TAU * (73.42 * (1.0 + 0.15 * timp_bend)) * dt
			acc += (sin(sub_ph) * sub_dec * 0.42 + (sin(timp_ph) * 0.55 + sin(timp_ph * 1.5) * 0.20) * timp_dec * 0.48) * att
			sub_dec *= sub_mul
			timp_dec *= timp_mul
			timp_bend *= timp_bend_mul

		if i >= chord_dec_start:
			chord_dec *= chord_mul
		var c_env := minf(t * inv_att, 1.0) * chord_dec * minf((dur - t) * inv_rel, 1.0)
		var chord_raw := 0.0
		for fi in range(9):
			var c_val := vc[fi]
			var s_val := vs[fi]
			var dc_val := vdc[fi]
			var ds_val := vds[fi]
			var nc := c_val * dc_val - s_val * ds_val
			var ns := s_val * dc_val + c_val * ds_val
			vc[fi] = nc
			vs[fi] = ns
			var s2 := 2.0 * ns * nc
			var s3 := ns * (3.0 - 4.0 * ns * ns)
			chord_raw += (ns * 0.50 + s2 * 0.28 + s3 * 0.14) * (0.14 if fi < 3 else 0.11)
		chord_lp += (chord_raw - chord_lp) * 0.54
		acc += chord_lp * c_env

		var cym_env := minf(t * 25.0, 1.0) * cym_dec * minf((dur - t) * 2.0, 1.0)
		cym_dec *= cym_mul
		var w := rng.randf_range(-1.0, 1.0)
		lp_hi += (w - lp_hi) * 0.76
		lp_lo += (w - lp_lo) * 0.29
		acc += (lp_hi - lp_lo) * cym_env * 0.22
		buf[i] = clampf(tanh(acc * 1.18) * 0.84, -0.88, 0.88)

	return _pack_cine_stinger_2x(buf)


# ==============================================================================
# V8.2.0 PROCEDURAL CUES (DOG BARK/WHIMPER, FAMILY CHIME, PROMOTION, CCTV, LULLABY)
# ==============================================================================
func _gen_dog_bark_wav() -> AudioStreamWAV:
	# Crisp 2-burst Vietnamese island dog bark (420->210 Hz glottal pulse + 650/1350 Hz formants)
	var dur := 0.56
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82001

	# 2-pole vocal tract formant resonators: F1 = 650 Hz (BW 190 Hz), F2 = 1350 Hz (BW 280 Hz)
	var r1 := exp(-PI * 190.0 * dt)
	var w1 := TAU * 650.0 * dt
	var a11 := -2.0 * r1 * cos(w1)
	var a12 := r1 * r1
	var g1 := (1.0 - r1) * sin(w1) * 1.9

	var r2 := exp(-PI * 280.0 * dt)
	var w2 := TAU * 1350.0 * dt
	var a21 := -2.0 * r2 * cos(w2)
	var a22 := r2 * r2
	var g2 := (1.0 - r2) * sin(w2) * 1.4

	var f1_y1 := 0.0
	var f1_y2 := 0.0
	var f2_y1 := 0.0
	var f2_y2 := 0.0
	var ph := 0.0
	var breath_lp := 0.0

	var bursts: Array[Vector3] = [
		Vector3(0.012, 0.165, 1.00), # start_sec, length_sec, amp
		Vector3(0.245, 0.210, 0.94),
	]

	for i in range(n):
		var t := float(i) * dt
		var exc := 0.0
		for bi in range(bursts.size()):
			var b := bursts[bi]
			var lt := t - b.x
			if lt >= 0.0 and lt < b.y:
				var u := lt / b.y
				# Sharp glottal rise then crisp chesty release
				var env := minf(lt / 0.011, 1.0) * pow(maxf(0.0, 1.0 - u), 1.35) * b.z
				var f_start := 420.0 if bi == 0 else 438.0
				var f_end := 210.0 if bi == 0 else 204.0
				var f0 := lerpf(f_start, f_end, pow(u, 0.68))
				ph = fmod(ph + f0 * dt, 1.0)
				# Asymmetric glottal pulse with subtle chesty subharmonic rasp
				var glottal := sin(TAU * ph) * 0.56 + sin(TAU * 2.0 * ph) * 0.34 + sin(TAU * 3.0 * ph) * 0.22 + sin(TAU * 4.0 * ph) * 0.12
				if ph < 0.28:
					glottal += (0.28 - ph) * 1.45
				var noise_w := rng.randf_range(-1.0, 1.0)
				breath_lp += (noise_w - breath_lp) * 0.32
				var attack_chuff := exp(-lt * 42.0) * breath_lp * 0.65
				exc += (glottal * 0.85 + attack_chuff + breath_lp * 0.16) * env

		var y1 := g1 * exc - a11 * f1_y1 - a12 * f1_y2
		f1_y2 = f1_y1
		f1_y1 = y1
		var y2 := g2 * exc - a21 * f2_y1 - a22 * f2_y2
		f2_y2 = f2_y1
		f2_y1 = y2

		var tail_fade := minf((dur - t) / 0.035, 1.0)
		var mix := (y1 * 0.88 + y2 * 0.62 + exc * 0.14) * tail_fade
		out[i] = clampf(tanh(mix * 1.28) * 0.86, -0.90, 0.90)

	return _pack_pcm_wav(out, false)


func _gen_dog_whimper_wav() -> AudioStreamWAV:
	# Gentle affectionate happy whimper/pant glide (580->880->620 Hz soft vibrato)
	var dur := 0.72
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82002
	var ph := 0.0
	var lp_hi := 0.0
	var lp_lo := 0.0

	for i in range(n):
		var t := float(i) * dt
		var acc := 0.0

		# Soft rising-then-falling affectionate whimper contour (0.02..0.46s)
		if t >= 0.02 and t < 0.46:
			var u := (t - 0.02) / 0.44
			var freq: float
			if u < 0.48:
				var u1 := u / 0.48
				freq = lerpf(580.0, 880.0, 0.5 - 0.5 * cos(PI * u1))
			else:
				var u2 := (u - 0.48) / 0.52
				freq = lerpf(880.0, 620.0, 0.5 - 0.5 * cos(PI * u2))
			# Soft affectionate vibrato
			freq += sin(TAU * 6.8 * t) * 14.0 * sin(PI * u)
			ph += TAU * freq * dt
			var env := minf((t - 0.02) / 0.055, 1.0) * minf((0.46 - t) / 0.095, 1.0)
			var voice := sin(ph) * 0.66 + sin(ph * 2.0) * 0.22 + sin(ph * 3.0) * 0.07
			acc += voice * env * 0.62

		# Gentle happy breathy pant puff (0.48..0.68s)
		if t >= 0.48 and t < 0.68:
			var pu := (t - 0.48) / 0.20
			var p_env := sin(PI * pu) * 0.26
			var w := rng.randf_range(-1.0, 1.0)
			lp_hi += (w - lp_hi) * 0.38
			lp_lo += (w - lp_lo) * 0.11
			acc += (lp_hi - lp_lo) * p_env

		var fade_out := minf((dur - t) / 0.04, 1.0)
		out[i] = clampf(acc * fade_out, -0.82, 0.82)

	return _pack_pcm_wav(out, false)


func _gen_family_affection_chime_wav() -> AudioStreamWAV:
	# Warm 4-note harp/celesta major arpeggio (C5 -> E5 -> G5 -> B5)
	var dur := 1.48
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var freqs: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 987.77])
	var starts: PackedFloat32Array = PackedFloat32Array([0.00, 0.125, 0.250, 0.375])

	for ni in range(freqs.size()):
		var f := freqs[ni]
		var s_idx := int(starts[ni] * float(SAMPLE_RATE))
		var note_dur := minf(1.05, dur - starts[ni])
		var note_n := mini(int(note_dur * float(SAMPLE_RATE)), n - s_idx)
		var decay_rate := 3.1 if ni < 3 else 2.35
		for k in range(note_n):
			var lt := float(k) * dt
			var att := minf(lt / 0.008, 1.0)
			var env := att * exp(-lt * decay_rate)
			# Celesta bell sparkle + warm harp fundamental
			var celesta_ping := sin(TAU * f * 4.0 * lt) * exp(-lt * 16.0) * 0.10
			var body := (
				sin(TAU * f * lt) * 0.64
				+ sin(TAU * f * 2.0 * lt) * 0.22 * exp(-lt * 2.2)
				+ sin(TAU * f * 3.0 * lt) * 0.08 * exp(-lt * 4.5)
				+ celesta_ping
			)
			var idx := s_idx + k
			out[idx] = out[idx] + body * env * 0.34

	var fade_n := int(0.12 * float(SAMPLE_RATE))
	for i in range(n):
		var tail := 1.0
		if i > n - fade_n:
			tail = float(n - i) / float(fade_n)
		out[i] = clampf(tanh(out[i] * 1.08) * 0.85 * tail, -0.86, 0.86)

	return _pack_pcm_wav(out, false)


func _gen_promotion_fanfare_wav() -> AudioStreamWAV:
	# Formal VPA military bugle cadence + crescendo snare roll + timpani finale (~2.45s)
	var dur := 2.45
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82004

	# Bugle phrase timings & frequencies (G4, C5, E5, G5, E5, G5, C6)
	var note_starts: PackedFloat32Array = PackedFloat32Array([0.52, 0.70, 0.88, 1.08, 1.32, 1.48, 1.64])
	var note_durs: PackedFloat32Array = PackedFloat32Array([0.16, 0.16, 0.18, 0.22, 0.14, 0.14, 0.72])
	var note_freqs: PackedFloat32Array = PackedFloat32Array([392.00, 523.25, 659.25, 783.99, 659.25, 783.99, 1046.50])

	var snare_hi := 0.0
	var snare_lo := 0.0
	var bugle_ph := 0.0
	var bugle_lp := 0.0
	var timp_ph := 0.0
	var cym_hi := 0.0
	var cym_lo := 0.0
	var cur_note := -1

	for i in range(n):
		var t := float(i) * dt
		var acc := 0.0

		# 1. Crescendo snare roll (0.00..0.64s) + crisp ceremonial accent at 1.64s
		if t < 0.64:
			var ru := t / 0.64
			var roll_gain := lerpf(0.08, 0.44, ru * ru) * minf(t / 0.03, 1.0) * minf((0.64 - t) / 0.05, 1.0)
			var stroke_t := fmod(t * 17.5, 1.0)
			var stick := exp(-stroke_t * 11.0)
			var w := rng.randf_range(-1.0, 1.0)
			snare_hi += (w - snare_hi) * 0.62
			snare_lo += (w - snare_lo) * 0.16
			var wire := (snare_hi - snare_lo) * (0.45 + 0.55 * stick)
			var shell := sin(TAU * 195.0 * t) * stick * 0.28
			acc += (wire + shell) * roll_gain

		# 2. VPA military bugle cadence (0.52..2.36s)
		var active_idx := -1
		for ni in range(note_starts.size()):
			if t >= note_starts[ni] and t < note_starts[ni] + note_durs[ni]:
				active_idx = ni
				break
		if active_idx >= 0:
			if active_idx != cur_note:
				cur_note = active_idx
				bugle_ph = 0.0
			var lt := t - note_starts[active_idx]
			var nd := note_durs[active_idx]
			var f := note_freqs[active_idx]
			var vib_depth := 5.5 if active_idx == 6 else 2.2
			var vib := sin(TAU * 5.6 * lt) * vib_depth * clampf((lt - 0.08) * 4.5, 0.0, 1.0)
			bugle_ph += TAU * (f + vib) * dt
			var att := minf(lt / 0.018, 1.0)
			var rel := minf((nd - lt) / (0.14 if active_idx == 6 else 0.035), 1.0)
			var raw_brass := (
				sin(bugle_ph) * 0.52
				+ sin(bugle_ph * 2.0) * 0.32
				+ sin(bugle_ph * 3.0) * 0.18
				+ sin(bugle_ph * 4.0) * 0.09
				+ sin(bugle_ph * 5.0) * 0.04
			)
			bugle_lp += (raw_brass - bugle_lp) * 0.42
			acc += bugle_lp * att * rel * 0.56

		# 3. Ceremonial timpani boom & bright cymbal swell on finale (1.62..2.45s)
		if t >= 1.62:
			var ft := t - 1.62
			var timp_att := minf(ft / 0.008, 1.0)
			var timp_env := timp_att * exp(-ft * 3.6)
			var timp_f := lerpf(118.0, 65.41, clampf(ft * 6.5, 0.0, 1.0))
			timp_ph += TAU * timp_f * dt
			var timp := (sin(timp_ph) * 0.68 + sin(timp_ph * 1.5) * 0.24) * timp_env * 0.54

			var cym_env := minf(ft / 0.025, 1.0) * exp(-ft * 2.4)
			var cw := rng.randf_range(-1.0, 1.0)
			cym_hi += (cw - cym_hi) * 0.78
			cym_lo += (cw - cym_lo) * 0.30
			var cym := (cym_hi - cym_lo) * cym_env * 0.20
			acc += timp + cym

		var master_fade := minf((dur - t) / 0.09, 1.0)
		out[i] = clampf(tanh(acc * 1.15) * 0.86 * master_fade, -0.90, 0.90)

	return _pack_pcm_wav(out, false)


func _gen_cctv_switch_wav() -> AudioStreamWAV:
	# Crisp 8ms mechanical relay click + 120ms band-limited white-noise static burst
	var dur := 0.145
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82005
	var lp_hi := 0.0
	var lp_lo := 0.0

	for i in range(n):
		var t := float(i) * dt
		var acc := 0.0

		# 0..8ms crisp mechanical relay solenoid click
		if t < 0.008:
			var cu := t / 0.008
			var c_env := minf(t / 0.0006, 1.0) * exp(-cu * 5.2)
			var click := sin(TAU * 1850.0 * t) * 0.50 + sin(TAU * 3420.0 * t) * 0.34 + sin(TAU * 420.0 * t) * 0.38
			acc += click * c_env * 0.88

		# 8..128ms band-limited video-switch white-noise static burst
		if t >= 0.008 and t < 0.128:
			var st := t - 0.008
			var s_env := minf(st / 0.004, 1.0) * exp(-st * 22.0) * minf((0.128 - t) / 0.015, 1.0)
			var w := rng.randf_range(-1.0, 1.0)
			lp_hi += (w - lp_hi) * 0.68
			lp_lo += (w - lp_lo) * 0.18
			var scan_mod := 0.85 + 0.15 * sin(TAU * 60.0 * st)
			acc += (lp_hi - lp_lo) * s_env * scan_mod * 0.68

		out[i] = clampf(acc, -0.88, 0.88)

	return _pack_pcm_wav(out, false)


func _gen_sleep_night_crickets_wav() -> AudioStreamWAV:
	# Warm 2.2s fading night-cricket lullaby cue
	var dur := 2.20
	var n := int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82006
	var breeze_lp := 0.0

	for i in range(n):
		var t := float(i) * dt
		var fade_in := minf(t / 0.22, 1.0)
		var fade_out := clampf((dur - t) / 0.90, 0.0, 1.0)
		var macro_env := fade_in * (fade_out * fade_out)

		# Cricket voice A (~4180 Hz gentle chirps)
		var cyc_a := fmod(t, 0.56)
		var env_a := 0.0
		if cyc_a < 0.24:
			env_a = sin(PI * (cyc_a / 0.24)) * (0.5 + 0.5 * sin(TAU * 28.0 * cyc_a))
		var cr_a := (sin(TAU * 4180.0 * t) * 0.72 + sin(TAU * 8360.0 * t) * 0.14) * env_a * 0.18

		# Cricket voice B (~4620 Hz staggered counterpoint)
		var cyc_b := fmod(t + 0.27, 0.68)
		var env_b := 0.0
		if cyc_b < 0.21:
			env_b = sin(PI * (cyc_b / 0.21)) * (0.5 + 0.5 * sin(TAU * 32.0 * cyc_b))
		var cr_b := sin(TAU * 4620.0 * t) * env_b * 0.13

		# Soft night ocean breeze whisper + warm faint C4/G4 lullaby pad
		var w := rng.randf_range(-1.0, 1.0)
		breeze_lp += (w - breeze_lp) * 0.032
		var lullaby := (sin(TAU * 261.63 * t) * 0.12 + sin(TAU * 392.00 * t) * 0.09) * exp(-t * 0.75)

		out[i] = clampf((cr_a + cr_b + breeze_lp * 0.36 + lullaby) * macro_env, -0.78, 0.78)

	return _pack_pcm_wav(out, false)


# ==============================================================================
# V8.4.0 OFFSHORE OIL & GAS PROCEDURAL CUES (ESD KLAXON & CHOKE VALVE LATCH)
# ==============================================================================
func _gen_oil_esd_alarm_wav(duration: float = 1.30) -> AudioStreamWAV:
	# Distinct industrial dual-tone offshore Emergency Shut-Down (ESD) klaxon (22050 Hz mono PCM)
	var n := int(duration * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var ph1 := 0.0
	var ph2 := 0.0
	var ph_sub := 0.0
	var lp := 0.0

	# 3 urgent offshore platform ESD klaxon pulses across 1.30s
	var pulses: Array[Vector2] = [
		Vector2(0.00, 0.34),
		Vector2(0.44, 0.34),
		Vector2(0.88, 0.36),
	]

	for i in range(n):
		var t := float(i) * dt
		var tail_fade := clampf((duration - t) / 0.06, 0.0, 1.0)
		var pulse_env := 0.0
		var shift := 0.0
		for pi in range(pulses.size()):
			var p := pulses[pi]
			var lt := t - p.x
			if lt >= 0.0 and lt < p.y:
				var u := lt / p.y
				var att := minf(lt / 0.010, 1.0)
				var rel := minf((p.y - lt) / 0.028, 1.0)
				pulse_env = maxf(pulse_env, att * rel)
				# Slight industrial pneumatic horn pitch-step mid-pulse
				shift = 1.0 if u > 0.42 else 0.0
				break

		var f1 := 615.0 + 48.0 * shift + 4.0 * sin(TAU * 14.0 * t)
		var f2 := 822.0 + 62.0 * shift
		ph1 += TAU * f1 * dt
		ph2 += TAU * f2 * dt
		ph_sub += TAU * 308.0 * dt

		var horn_a := sin(ph1) * 0.44 + sin(ph1 * 2.0) * 0.24 + sin(ph1 * 3.0) * 0.14
		var horn_b := sin(ph2) * 0.38 + sin(ph2 * 2.0) * 0.18 + sin(ph2 * 3.0) * 0.10
		var body := sin(ph_sub) * 0.16
		var raw := (horn_a + horn_b + body) * pulse_env
		# Subtle metallic rig deck resonance tail between bursts
		lp += (raw - lp) * 0.18
		var mix := raw * 0.78 + lp * 0.22
		out[i] = clampf(tanh(mix * 1.45) * 0.84 * tail_fade, -0.88, 0.88)

	return _pack_pcm_wav(out, false)


func _gen_oil_valve_click_wav(duration: float = 0.18) -> AudioStreamWAV:
	# Crisp heavy steel choke-valve detent latch click + brief pneumatic release (22050 Hz mono PCM)
	var n := int(duration * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt := 1.0 / float(SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 84002
	var lp_hi := 0.0
	var lp_lo := 0.0

	for i in range(n):
		var t := float(i) * dt
		var acc := 0.0

		# Stage 1 (0..18ms): Heavy metallic valve detent clack
		if t < 0.018:
			var env1 := minf(t / 0.0012, 1.0) * exp(-t * 210.0)
			var thud := sin(TAU * 285.0 * t) * 0.48 + sin(TAU * 740.0 * t) * 0.28
			var ping := sin(TAU * 1720.0 * t) * 0.42 + sin(TAU * 3140.0 * t) * 0.26
			acc += (thud + ping) * env1 * 0.92

		# Stage 2 (22..72ms): Secondary spring latch lock snap
		if t >= 0.022 and t < 0.072:
			var lt := t - 0.022
			var env2 := minf(lt / 0.0015, 1.0) * exp(-lt * 115.0)
			var snap := sin(TAU * 2260.0 * lt) * 0.48 + sin(TAU * 3680.0 * lt) * 0.28 + sin(TAU * 920.0 * lt) * 0.24
			acc += snap * env2 * 0.74

		# Stage 3 (12..165ms): Brief band-limited pneumatic bleed hiss
		if t >= 0.012:
			var ht := t - 0.012
			var h_env := minf(ht / 0.006, 1.0) * exp(-ht * 24.0)
			var w := rng.randf_range(-1.0, 1.0)
			lp_hi += (w - lp_hi) * 0.64
			lp_lo += (w - lp_lo) * 0.16
			acc += (lp_hi - lp_lo) * h_env * 0.34

		var tail_fade := clampf((duration - t) / 0.025, 0.0, 1.0)
		out[i] = clampf(tanh(acc * 1.15) * 0.85 * tail_fade, -0.88, 0.88)

	return _pack_pcm_wav(out, false)
