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

const PAGODA_POS := Vector2(118.0, -192.0)
const PAGODA_BELL_RADIUS: float = 55.0
const TOWN_CENTER_POS := Vector2(-150.0, -195.0)
const TOWN_MURMUR_RADIUS: float = 68.0
const CAFE_POS := Vector2(-208.2, -172.0)
const CAFE_MURMUR_RADIUS: float = 42.0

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
var _wav_sonar: AudioStreamWAV = null
var _wav_whale: AudioStreamWAV = null
var _wav_guitar_strum: AudioStreamWAV = null
var _wav_siren: AudioStreamWAV = null
var _wav_heli_rotor: AudioStreamWAV = null
var _wav_prop_engine: AudioStreamWAV = null
var _wav_jeep_engine: AudioStreamWAV = null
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

# Live 3D spatial sources attached to world vehicles/aircraft
var _jeep_ref: Node = null
var _jeep_audio_3d: AudioStreamPlayer3D = null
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
var _step_rng := RandomNumberGenerator.new()
var _amb_rng := RandomNumberGenerator.new()
var _is_headless: bool = false
var _initialized: bool = false

# Spatial ambience mixer state (updated every 0.10s, zero runtime allocations)
var _amb_eval_accum: float = 0.10
var _prev_in_interior: bool = false
var _prev_bldg_id: String = ""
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
	_build_audio_players()
	_synthesize_all_streams()
	_start_ambient_loops()
	_initialized = true


func _exit_tree() -> void:
	for p in [
		_surf_player, _wind_player, _rain_player, _guitar_loop_player,
		_foliage_birds_player, _seagull_player, _crickets_player,
		_pagoda_bell_player, _town_murmur_player, _indoor_tone_player,
		_marine_engine_player, _sfx_player, _sfx_secondary, _missile_sfx_player,
		_missile_sfx_player_2, _footstep_player, _ui_sfx_player,
	]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p3 in [_jeep_audio_3d, _heli_audio_3d, _casa_audio_3d, _cq_audio_3d]:
		if is_instance_valid(p3):
			p3.stop()
			p3.stream = null
	_jeep_ref = null
	_jeep_audio_3d = null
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
	_wav_sonar = null
	_wav_whale = null
	_wav_guitar_strum = null
	_wav_siren = null
	_wav_heli_rotor = null
	_wav_prop_engine = null
	_wav_jeep_engine = null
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


func _synthesize_all_streams() -> void:
	_wav_surf = _gen_ocean_surf_loop(9.0)
	_wav_wind = _gen_storm_wind_loop(3.2)
	_wav_rain = _gen_rain_loop(2.8)
	_wav_guitar_loop = _gen_acoustic_guitar_arpeggio(4.8)
	_wav_foliage_birds = _gen_foliage_birds_loop(9.6)
	_wav_seagull = _gen_seagull_call(1.25)
	_wav_crickets = _gen_night_crickets_loop(4.6)
	_wav_pagoda_bell = _gen_pagoda_bell(3.4)
	_wav_town_murmur = _gen_town_murmur_loop(5.4)
	_wav_room_home = _gen_indoor_room_tone_home(4.0)
	_wav_room_ops = _gen_indoor_room_tone_ops(4.4)
	_wav_room_sub = _gen_indoor_room_tone_sub(4.2)
	_wav_room_cafe = _gen_indoor_room_tone_cafe(4.6)
	_wav_bugle = _gen_flag_bugle_motif()
	_wav_ship_horn = _gen_ship_horn(2.1)
	_wav_jeep_horn = _gen_jeep_horn(0.36)
	_wav_sonar = _gen_sonar_ping(1.15)
	_wav_whale = _gen_blue_whale_song(2.6)
	_wav_guitar_strum = _gen_guitar_chord_strum(1.35)
	_wav_siren = _gen_naval_siren(1.4)
	_wav_heli_rotor = _gen_heli_rotor_loop(1.2)
	_wav_prop_engine = _gen_turboprop_loop(1.4)
	_wav_jeep_engine = _gen_jeep_engine_loop(1.1)
	_wav_cq_engine = _gen_cq_outboard_loop(1.2)
	_wav_marine_diesel = _gen_marine_diesel_loop(1.6)
	_wav_step_grass = _gen_footstep_wav("grass")
	_wav_step_concrete = _gen_footstep_wav("concrete")
	_wav_step_wood = _gen_footstep_wav("wood")
	_wav_door_open = _gen_door_wav(true)
	_wav_door_close = _gen_door_wav(false)
	_wav_curb_bump = _gen_curb_bump_wav()
	_wav_ui_click = _gen_ui_click_wav()
	_wav_vls_launch = _gen_vls_launch_wav(1.35)
	_wav_torp_launch = _gen_torpedo_launch_wav(0.95)
	_wav_volleyball_hit = _gen_volleyball_hit_wav()
	_wav_cannon_76mm = _gen_cannon_76mm_wav(0.95)
	_wav_cold_launch = _gen_cold_launch_thump_wav(0.55)
	_wav_attitude_thruster = _gen_attitude_thruster_wav(0.65)
	_wav_ramjet_ignition = _gen_ramjet_ignition_wav(2.40)
	_wav_radar_lock = _gen_radar_lock_tone_wav(0.38)
	_wav_missile_explosion = _gen_missile_explosion_wav(2.10)


func _start_ambient_loops() -> void:
	_surf_player.stream = _wav_surf
	_wind_player.stream = _wav_wind
	_rain_player.stream = _wav_rain
	_guitar_loop_player.stream = _wav_guitar_loop
	_foliage_birds_player.stream = _wav_foliage_birds
	_crickets_player.stream = _wav_crickets
	_town_murmur_player.stream = _wav_town_murmur
	_indoor_tone_player.stream = _wav_room_home
	_marine_engine_player.stream = _wav_marine_diesel
	if not _is_headless:
		_surf_player.play()
		_wind_player.play()
		_rain_player.play()
		_guitar_loop_player.play()
		_foliage_birds_player.play()
		_crickets_player.play()
		_town_murmur_player.play()
		_indoor_tone_player.play()
		_marine_engine_player.play()
		_sync_pause_2d(_surf_player)
		_sync_pause_2d(_wind_player)
		_sync_pause_2d(_rain_player)
		_sync_pause_2d(_guitar_loop_player)
		_sync_pause_2d(_foliage_birds_player)
		_sync_pause_2d(_crickets_player)
		_sync_pause_2d(_town_murmur_player)
		_sync_pause_2d(_indoor_tone_player)
		_sync_pause_2d(_marine_engine_player)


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


func attach_spatial_sources(jeep: Node, ec225: Node, casa212: Node, cq_boat: Node = null, csb8002: Node = null, ssn189: Node = null) -> void:
	_jeep_ref = jeep
	_heli_ref = ec225
	_casa_ref = casa212
	_cq_ref = cq_boat
	_csb_ref = csb8002
	_sub_ref = ssn189

	if is_instance_valid(_jeep_ref) and _jeep_audio_3d == null:
		_jeep_audio_3d = AudioStreamPlayer3D.new()
		_jeep_audio_3d.name = "JeepEngineAudio3D"
		_jeep_audio_3d.stream = _wav_jeep_engine
		_jeep_audio_3d.unit_size = 9.0
		_jeep_audio_3d.max_distance = 95.0
		_jeep_audio_3d.volume_db = -36.0
		_bind_3d_cleanup(_jeep_audio_3d)
		_jeep_ref.add_child(_jeep_audio_3d)
		if not _is_headless:
			_jeep_audio_3d.play()

	if is_instance_valid(_heli_ref) and _heli_audio_3d == null:
		_heli_audio_3d = AudioStreamPlayer3D.new()
		_heli_audio_3d.name = "EC225RotorAudio3D"
		_heli_audio_3d.stream = _wav_heli_rotor
		_heli_audio_3d.unit_size = 22.0
		_heli_audio_3d.max_distance = 320.0
		_heli_audio_3d.volume_db = -24.0
		_bind_3d_cleanup(_heli_audio_3d)
		_heli_ref.add_child(_heli_audio_3d)
		if not _is_headless:
			_heli_audio_3d.play()

	if is_instance_valid(_casa_ref) and _casa_audio_3d == null:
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
		if not _is_headless:
			_casa_audio_3d.play()

	if is_instance_valid(_cq_ref) and _cq_audio_3d == null:
		_cq_audio_3d = AudioStreamPlayer3D.new()
		_cq_audio_3d.name = "CQ01OutboardAudio3D"
		_cq_audio_3d.stream = _wav_cq_engine
		_cq_audio_3d.unit_size = 12.0
		_cq_audio_3d.max_distance = 160.0
		_cq_audio_3d.volume_db = -42.0
		_bind_3d_cleanup(_cq_audio_3d)
		_cq_ref.add_child(_cq_audio_3d)
		if not _is_headless:
			_cq_audio_3d.play()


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
		"hq_command", "commander_office", "radar_ops", "meteo_station", "mainland_terminal", "air_terminal", "aewc_bunker", "marine_barracks", "uav_ops", "bastion_ops", "s400_ops_nw", "s400_ops_ne":
			return "ops"
		"town_cafe", "seafood_house":
			return "cafe"
		"uav_barracks":
			return "home"
		_:
			return "home"


func _apply_indoor_tone_stream(profile: String) -> void:
	if _indoor_tone_player == null:
		return
	var target_wav: AudioStreamWAV = _wav_room_home
	match profile:
		"sub":
			target_wav = _wav_room_sub
		"ops":
			target_wav = _wav_room_ops
		"cafe":
			target_wav = _wav_room_cafe
		_:
			target_wav = _wav_room_home
	if _indoor_tone_player.stream != target_wav:
		_indoor_tone_player.stream = target_wav
		if not _is_headless:
			_indoor_tone_player.play()
			_sync_pause_2d(_indoor_tone_player)


func _is_listener_underwater(pos: Vector3, in_interior: bool) -> bool:
	if in_interior:
		return false
	var surf_y := OceanPhysics.sample_wave_height(pos.x, pos.z) if OceanPhysics != null else 0.0
	return pos.y < (surf_y - 0.85)


## Evaluates spatial ocean surf attenuation & all 6 Island Environmental Ambience channels.
## Called every 0.10s (and immediately on interior transitions); zero runtime allocations.
func update_spatial_ambience(listener_pos: Vector3, in_interior: bool, cur_bldg: String) -> void:
	var cam_underwater := _is_listener_underwater(listener_pos, in_interior)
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
	last_foliage_gain = foliage_gain
	_target_foliage_db = clampf(linear_to_db(maxf(foliage_gain * 0.056, 0.0001)), -72.0, -25.0) if foliage_gain > 0.01 else -72.0

	# 3. Coastal Seagull Eligibility (island_t > 0.78, daytime 05:30-18:00, non-storm)
	var seagull_gain := 0.0
	if not in_interior and not cam_underwater and island_t > 0.78 and hr >= 5.5 and hr <= 18.0 and storm < 0.55 and rain < 0.50:
		seagull_gain = smoothstep(0.78, 1.05, island_t) * (1.0 - storm)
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
			_:
				_target_indoor_db = -24.5
	else:
		last_indoor_profile = "none"
		_target_indoor_db = -72.0


func _tick_periodic_island_cues(dt: float) -> void:
	if last_seagull_gain > 0.04:
		_seagull_timer -= dt
		if _seagull_timer <= 0.0:
			_seagull_timer = _amb_rng.randf_range(9.5, 17.5)
			if not _is_headless and _seagull_player != null and _wav_seagull != null:
				_seagull_player.stream = _wav_seagull
				_seagull_player.pitch_scale = _amb_rng.randf_range(0.90, 1.12)
				_seagull_player.volume_db = lerpf(-21.5, -12.0, clampf(last_seagull_gain, 0.0, 1.0))
				_seagull_player.play()
	else:
		_seagull_timer = maxf(_seagull_timer, 3.0)

	if last_pagoda_gain > 0.04:
		_pagoda_bell_timer -= dt
		if _pagoda_bell_timer <= 0.0:
			_pagoda_bell_timer = _amb_rng.randf_range(17.0, 26.0)
			if not _is_headless and _pagoda_bell_player != null and _wav_pagoda_bell != null:
				_pagoda_bell_player.stream = _wav_pagoda_bell
				_pagoda_bell_player.pitch_scale = _amb_rng.randf_range(0.985, 1.015)
				_pagoda_bell_player.volume_db = lerpf(-25.5, -7.5, clampf(last_pagoda_gain, 0.0, 1.0))
				_pagoda_bell_player.play()
	else:
		_pagoda_bell_timer = maxf(_pagoda_bell_timer, 3.5)


func _process(delta: float) -> void:
	if not _initialized:
		return
	var dt := minf(delta, 0.1)
	if _guitar_boost_timer > 0.0:
		_guitar_boost_timer = maxf(0.0, _guitar_boost_timer - dt)

	# NOTE: Master volume is applied ONCE via AudioServer Master Bus (GameState.apply_master_volume)!
	var in_interior := InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active()
	var cur_bldg := InteriorManager.current_building_id if in_interior else ""
	var listener_pos := _get_listener_pos()
	var cam_underwater := _is_listener_underwater(listener_pos, in_interior)

	# Spatial ambience evaluation throttled to every 0.10s (plus instant update on building transitions)
	_amb_eval_accum += dt
	if _amb_eval_accum >= AMB_EVAL_INTERVAL or in_interior != _prev_in_interior or cur_bldg != _prev_bldg_id:
		_amb_eval_accum = 0.0
		_prev_in_interior = in_interior
		_prev_bldg_id = cur_bldg
		update_spatial_ambience(listener_pos, in_interior, cur_bldg)

	# Smoothly blend spatial surf & island ambience channels
	var fade_rate := dt * 4.5
	_surf_player.volume_db = lerpf(_surf_player.volume_db, _target_surf_db, fade_rate)
	_foliage_birds_player.volume_db = lerpf(_foliage_birds_player.volume_db, _target_foliage_db, dt * 3.2)
	_crickets_player.volume_db = lerpf(_crickets_player.volume_db, _target_crickets_db, dt * 3.0)
	_town_murmur_player.volume_db = lerpf(_town_murmur_player.volume_db, _target_town_db, dt * 3.5)
	_indoor_tone_player.volume_db = lerpf(_indoor_tone_player.volume_db, _target_indoor_db, dt * 5.0)
	_sync_pause_2d(_surf_player)
	_sync_pause_2d(_foliage_birds_player)
	_sync_pause_2d(_crickets_player)
	_sync_pause_2d(_town_murmur_player)
	_sync_pause_2d(_indoor_tone_player)
	_tick_periodic_island_cues(dt)

	# 2. Storm Howling Wind Loop
	var wind_intensity := clampf(GameState.storm_factor * 0.85 + GameState.rain_factor * 0.35 + maxf(GameState.wind_strength - 0.55, 0.0) * 0.35, 0.0, 1.0)
	if in_interior:
		wind_intensity *= 0.10 if cur_bldg == "submarine_interior" else 0.22
	elif cam_underwater:
		wind_intensity = 0.0
	var wind_db := linear_to_db(maxf(wind_intensity * 0.40, 0.0001)) if wind_intensity > 0.03 else -65.0
	_wind_player.volume_db = lerpf(_wind_player.volume_db, clampf(wind_db, -65.0, -7.0), dt * 3.5)
	_sync_pause_2d(_wind_player)

	# 3. Tropical Rain Patter Loop (driven by GameState.rain_factor)
	var rain_intensity := clampf(GameState.rain_factor, 0.0, 1.0)
	if in_interior:
		rain_intensity *= 0.0 if cur_bldg == "submarine_interior" else 0.26
	elif cam_underwater:
		rain_intensity = 0.0
	var rain_db := linear_to_db(maxf(rain_intensity * 0.36, 0.0001)) if rain_intensity > 0.04 else -65.0
	_rain_player.volume_db = lerpf(_rain_player.volume_db, clampf(rain_db, -65.0, -8.0), dt * 4.0)
	_sync_pause_2d(_rain_player)

	# 4. Cultural Night Acoustic Guitar Loop inside Nhà Văn Hóa (library_hall)
	var cultural_night := GameState.time_of_day >= 18.25 and GameState.time_of_day <= 21.5
	var play_guitar_amb := (in_interior and cur_bldg == "library_hall" and (cultural_night or _guitar_boost_timer > 0.0)) or _guitar_boost_timer > 0.0
	var guitar_db := -10.5 if play_guitar_amb else -68.0
	_guitar_loop_player.volume_db = lerpf(_guitar_loop_player.volume_db, clampf(guitar_db, -68.0, -6.0), dt * 3.0)
	_sync_pause_2d(_guitar_loop_player)

	# 5. Update 3D Spatial Audio Sources (Jeep, EC-225, CASA-212, CQ-01 — boosted +2.5..+3.5 dB over surf!)
	var exterior_mute := in_interior or cam_underwater
	if is_instance_valid(_jeep_audio_3d) and is_instance_valid(_jeep_ref):
		var jeep_active := bool(_jeep_ref.get("_is_controlled"))
		var speed := 0.0
		if _jeep_ref is RigidBody3D:
			speed = (_jeep_ref as RigidBody3D).linear_velocity.length()
		var target_db := -65.0 if exterior_mute or (not jeep_active and speed < 0.4) else clampf(-11.0 + minf(speed * 0.48, 5.5), -38.0, -3.5)
		_jeep_audio_3d.volume_db = lerpf(_jeep_audio_3d.volume_db, target_db, dt * 6.0)
		_jeep_audio_3d.pitch_scale = clampf(0.82 + speed * 0.048, 0.80, 1.95)
		_sync_pause_3d(_jeep_audio_3d)

	if is_instance_valid(_heli_audio_3d) and is_instance_valid(_heli_ref):
		var rpm := float(_heli_ref.get("_rotor_rpm"))
		var target_db := -65.0 if exterior_mute or rpm < 0.06 else clampf(-19.0 + rpm * 16.0, -42.0, -2.5)
		_heli_audio_3d.volume_db = lerpf(_heli_audio_3d.volume_db, target_db, dt * 4.5)
		_heli_audio_3d.pitch_scale = clampf(0.55 + rpm * 0.72, 0.50, 1.35)
		_sync_pause_3d(_heli_audio_3d)

	if is_instance_valid(_casa_audio_3d) and is_instance_valid(_casa_ref):
		var prop_rpm := float(_casa_ref.get("_prop_rpm_norm"))
		var target_db := -65.0 if exterior_mute or prop_rpm < 0.12 else clampf(-21.0 + prop_rpm * 15.5, -42.0, -3.0)
		_casa_audio_3d.volume_db = lerpf(_casa_audio_3d.volume_db, target_db, dt * 4.5)
		_casa_audio_3d.pitch_scale = clampf(0.68 + prop_rpm * 0.65, 0.65, 1.42)
		_sync_pause_3d(_casa_audio_3d)

	if is_instance_valid(_cq_audio_3d) and is_instance_valid(_cq_ref):
		var cq_ctrl := bool(_cq_ref.get("_is_controlling"))
		var cq_spd := absf(float(_cq_ref.get("_speed_mps")))
		var cq_target_db := -65.0 if exterior_mute or (not cq_ctrl and cq_spd < 0.3) else clampf(-13.5 + minf(cq_spd * 0.58, 9.5), -38.0, -3.5)
		_cq_audio_3d.volume_db = lerpf(_cq_audio_3d.volume_db, cq_target_db, dt * 5.5)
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
		_marine_engine_player.volume_db = lerpf(_marine_engine_player.volume_db, marine_db, dt * 4.5)
		_marine_engine_player.pitch_scale = lerpf(_marine_engine_player.pitch_scale, marine_pitch, dt * 4.0)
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
	_play_cue(_wav_bugle, -5.0, false)


func play_ship_horn() -> void:
	_play_cue(_wav_ship_horn, -3.0, false)


func play_jeep_horn() -> void:
	_play_cue(_wav_jeep_horn, -3.5, true)


func play_sonar_ping() -> void:
	_play_cue(_wav_sonar, -5.0, true)


func play_whale_song() -> void:
	_play_cue(_wav_whale, -6.0, true)


func play_guitar_chord() -> void:
	_guitar_boost_timer = 16.0
	_play_cue(_wav_guitar_strum, -6.5, true)


func play_alert_siren() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_siren_msec < 600:
		return
	_last_siren_msec = now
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
	_play_cue(_wav_vls_launch, -4.5, false)


func play_torpedo_launch() -> void:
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
	_play_missile_cue(_wav_cannon_76mm, -3.0, _step_rng.randf_range(0.96, 1.04), false)


func play_cold_launch_thump() -> void:
	_play_missile_cue(_wav_cold_launch, -3.5, _step_rng.randf_range(0.97, 1.03), false)


func play_attitude_thruster() -> void:
	_play_missile_cue(_wav_attitude_thruster, -5.5, _step_rng.randf_range(0.97, 1.04), true)


func play_ramjet_ignition() -> void:
	_play_missile_cue(_wav_ramjet_ignition, -3.2, _step_rng.randf_range(0.98, 1.03), false)


func play_radar_lock_tone() -> void:
	_play_missile_cue(_wav_radar_lock, -8.0, 1.0, true)


func play_missile_explosion() -> void:
	_play_missile_cue(_wav_missile_explosion, -2.5, _step_rng.randf_range(0.95, 1.05), false)


func play_curb_bump(intensity: float = 1.0) -> void:
	if _wav_curb_bump == null or _is_headless:
		return
	var gain_db := lerpf(-17.0, -9.5, clampf(intensity, 0.0, 1.0))
	_play_cue(_wav_curb_bump, gain_db, true, _step_rng.randf_range(0.92, 1.08))


func play_volleyball_hit(world_pos: Vector3 = Vector3.ZERO) -> void:
	if _wav_volleyball_hit == null:
		return
	var gain_db := -9.5
	if world_pos != Vector3.ZERO:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var dist := cam.global_position.distance_to(world_pos)
			if dist > 48.0:
				return
			gain_db = lerpf(-8.5, -28.0, clampf((dist - 5.0) / 43.0, 0.0, 1.0))
	_play_cue(_wav_volleyball_hit, gain_db, true, _step_rng.randf_range(0.94, 1.07))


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
		var v := clampi(int(roundf(final_samples[i] * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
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


func _gen_sonar_ping(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var p1 := sin(TAU * 1420.0 * t) * minf(t / 0.008, 1.0) * exp(-t * 6.5) * 0.55
		var p2 := 0.0
		if t > 0.42:
			var te := t - 0.42
			p2 = sin(TAU * 1395.0 * te) * minf(te / 0.012, 1.0) * exp(-te * 7.2) * 0.24
		out[i] = clampf(p1 + p2, -0.85, 0.85)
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
