extends Node

## Wave 6 Procedural 3D Spatial Audio System (Autoload: AudioManager)
## Ultra-lightweight pure-GDScript 16-bit PCM AudioStreamWAV synthesis (0 MB external audio bloat -> keeps .ipa << 150 MB!).
## Features:
## - Dynamic Ambient Loops: Ocean Shore Surf, Storm Howling Wind, Cultural Night Acoustic Guitar (library_hall)
## - Spatial 3D Loops (AudioStreamPlayer3D): EC-225 Helicopter Rotors, CASA-212 Twin Turboprops, Jeep UAZ-469 Engine
## - Musical & Naval One-Shots: Morning Flag Bugle, Deep Ship Horn (SSN-189/HQ-561), UAZ-469 Horn,
##   Underwater Sonar Ping + Echo, Blue Whale Harmonic Song, Acoustic Guitar Strum, Naval Combat Siren.

const SAMPLE_RATE: int = 22050

var _surf_player: AudioStreamPlayer = null
var _wind_player: AudioStreamPlayer = null
var _guitar_loop_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _sfx_secondary: AudioStreamPlayer = null

# Cached procedural AudioStreamWAV assets (built once at startup in ~30ms)
var _wav_surf: AudioStreamWAV = null
var _wav_wind: AudioStreamWAV = null
var _wav_guitar_loop: AudioStreamWAV = null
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

# Live 3D spatial sources attached to world vehicles/aircraft
var _jeep_ref: Node = null
var _jeep_audio_3d: AudioStreamPlayer3D = null
var _heli_ref: Node = null
var _heli_audio_3d: AudioStreamPlayer3D = null
var _casa_ref: Node = null
var _casa_audio_3d: AudioStreamPlayer3D = null

var _guitar_boost_timer: float = 0.0
var _initialized: bool = false


func _ready() -> void:
	_build_audio_players()
	_synthesize_all_streams()
	_start_ambient_loops()
	_initialized = true


func _exit_tree() -> void:
	for p in [_surf_player, _wind_player, _guitar_loop_player, _sfx_player, _sfx_secondary]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p3 in [_jeep_audio_3d, _heli_audio_3d, _casa_audio_3d]:
		if is_instance_valid(p3):
			p3.stop()
			p3.stream = null
	_wav_surf = null
	_wav_wind = null
	_wav_guitar_loop = null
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


func _build_audio_players() -> void:
	_surf_player = AudioStreamPlayer.new()
	_surf_player.name = "OceanSurfLoop"
	_surf_player.volume_db = -18.0
	add_child(_surf_player)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.name = "StormWindLoop"
	_wind_player.volume_db = -42.0
	add_child(_wind_player)

	_guitar_loop_player = AudioStreamPlayer.new()
	_guitar_loop_player.name = "CulturalNightGuitarLoop"
	_guitar_loop_player.volume_db = -50.0
	add_child(_guitar_loop_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "PrimarySfxPlayer"
	add_child(_sfx_player)

	_sfx_secondary = AudioStreamPlayer.new()
	_sfx_secondary.name = "SecondarySfxPlayer"
	add_child(_sfx_secondary)


func _synthesize_all_streams() -> void:
	_wav_surf = _gen_ocean_surf_loop(3.6)
	_wav_wind = _gen_storm_wind_loop(3.2)
	_wav_guitar_loop = _gen_acoustic_guitar_arpeggio(4.8)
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


func _start_ambient_loops() -> void:
	_surf_player.stream = _wav_surf
	_surf_player.play()
	_wind_player.stream = _wav_wind
	_wind_player.play()
	_guitar_loop_player.stream = _wav_guitar_loop
	_guitar_loop_player.play()


func attach_spatial_sources(jeep: Node, ec225: Node, casa212: Node) -> void:
	_jeep_ref = jeep
	_heli_ref = ec225
	_casa_ref = casa212

	if is_instance_valid(_jeep_ref) and _jeep_audio_3d == null:
		_jeep_audio_3d = AudioStreamPlayer3D.new()
		_jeep_audio_3d.name = "JeepEngineAudio3D"
		_jeep_audio_3d.stream = _wav_jeep_engine
		_jeep_audio_3d.unit_size = 9.0
		_jeep_audio_3d.max_distance = 95.0
		_jeep_audio_3d.volume_db = -36.0
		_jeep_ref.add_child(_jeep_audio_3d)
		_jeep_audio_3d.play()

	if is_instance_valid(_heli_ref) and _heli_audio_3d == null:
		_heli_audio_3d = AudioStreamPlayer3D.new()
		_heli_audio_3d.name = "EC225RotorAudio3D"
		_heli_audio_3d.stream = _wav_heli_rotor
		_heli_audio_3d.unit_size = 22.0
		_heli_audio_3d.max_distance = 320.0
		_heli_audio_3d.volume_db = -24.0
		_heli_ref.add_child(_heli_audio_3d)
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
		attach_parent.add_child(_casa_audio_3d)
		_casa_audio_3d.play()


func _process(delta: float) -> void:
	if not _initialized:
		return
	var dt := minf(delta, 0.1)
	if _guitar_boost_timer > 0.0:
		_guitar_boost_timer = maxf(0.0, _guitar_boost_timer - dt)

	var master_lin := clampf(GameState.master_volume, 0.0, 1.0)
	var master_db := linear_to_db(maxf(master_lin, 0.0001)) if master_lin > 0.005 else -80.0

	var in_interior := InteriorManager != null and InteriorManager.is_inside_interior
	var cur_bldg := InteriorManager.current_building_id if in_interior else ""
	var cam := get_viewport().get_camera_3d()
	var cam_underwater := cam != null and cam.global_position.y < -1.2

	# 1. Ocean Shore Surf Loop (soft outdoors, muffled indoors, muted deep underwater)
	var surf_target_lin := 0.24 + clampf(GameState.wave_height * 0.14, 0.0, 0.26)
	if in_interior:
		surf_target_lin *= 0.16
	elif cam_underwater:
		surf_target_lin *= 0.10
	var surf_db := linear_to_db(maxf(surf_target_lin * master_lin, 0.0001)) if master_lin > 0.005 else -80.0
	_surf_player.volume_db = lerpf(_surf_player.volume_db, clampf(surf_db, -60.0, -6.0), dt * 4.0)

	# 2. Storm Howling Wind Loop
	var wind_intensity := clampf(GameState.storm_factor * 0.85 + GameState.rain_factor * 0.35 + maxf(GameState.wind_strength - 0.55, 0.0) * 0.35, 0.0, 1.0)
	if in_interior:
		wind_intensity *= 0.22
	elif cam_underwater:
		wind_intensity = 0.0
	var wind_db := linear_to_db(maxf(wind_intensity * 0.42 * master_lin, 0.0001)) if wind_intensity > 0.03 and master_lin > 0.005 else -65.0
	_wind_player.volume_db = lerpf(_wind_player.volume_db, clampf(wind_db, -65.0, -7.0), dt * 3.5)

	# 3. Cultural Night Acoustic Guitar Loop inside Nhà Văn Hóa (library_hall)
	var cultural_night := GameState.time_of_day >= 18.25 and GameState.time_of_day <= 21.5
	var play_guitar_amb := (in_interior and cur_bldg == "library_hall" and (cultural_night or _guitar_boost_timer > 0.0)) or _guitar_boost_timer > 0.0
	var guitar_db := (master_db - 10.5) if play_guitar_amb and master_lin > 0.005 else -68.0
	_guitar_loop_player.volume_db = lerpf(_guitar_loop_player.volume_db, clampf(guitar_db, -68.0, -6.0), dt * 3.0)

	# 4. Update 3D Spatial Audio Sources (Jeep, EC-225, CASA-212)
	var exterior_mute := in_interior or cam_underwater or master_lin <= 0.005
	if is_instance_valid(_jeep_audio_3d) and is_instance_valid(_jeep_ref):
		var jeep_active := bool(_jeep_ref.get("_is_controlled"))
		var speed := 0.0
		if _jeep_ref is RigidBody3D:
			speed = (_jeep_ref as RigidBody3D).linear_velocity.length()
		var target_db := -65.0 if exterior_mute or (not jeep_active and speed < 0.4) else clampf(master_db - 14.0 + minf(speed * 0.45, 5.0), -40.0, -6.0)
		_jeep_audio_3d.volume_db = lerpf(_jeep_audio_3d.volume_db, target_db, dt * 6.0)
		_jeep_audio_3d.pitch_scale = clampf(0.82 + speed * 0.048, 0.80, 1.95)

	if is_instance_valid(_heli_audio_3d) and is_instance_valid(_heli_ref):
		var rpm := float(_heli_ref.get("_rotor_rpm"))
		var target_db := -65.0 if exterior_mute or rpm < 0.06 else clampf(master_db - 22.0 + rpm * 16.0, -45.0, -4.0)
		_heli_audio_3d.volume_db = lerpf(_heli_audio_3d.volume_db, target_db, dt * 4.5)
		_heli_audio_3d.pitch_scale = clampf(0.55 + rpm * 0.72, 0.50, 1.35)

	if is_instance_valid(_casa_audio_3d) and is_instance_valid(_casa_ref):
		var prop_rpm := float(_casa_ref.get("_prop_rpm_norm"))
		var target_db := -65.0 if exterior_mute or prop_rpm < 0.12 else clampf(master_db - 24.0 + prop_rpm * 15.0, -45.0, -5.0)
		_casa_audio_3d.volume_db = lerpf(_casa_audio_3d.volume_db, target_db, dt * 4.5)
		_casa_audio_3d.pitch_scale = clampf(0.68 + prop_rpm * 0.65, 0.65, 1.42)


# ==============================================================================
# PUBLIC ONE-SHOT AUDIO API
# ==============================================================================
func _play_cue(wav: AudioStreamWAV, gain_offset_db: float = -6.0, use_secondary: bool = false) -> void:
	if wav == null or GameState.master_volume <= 0.005:
		return
	var p := _sfx_secondary if use_secondary else _sfx_player
	if p == null:
		return
	p.stream = wav
	p.volume_db = clampf(linear_to_db(maxf(GameState.master_volume, 0.01)) + gain_offset_db, -40.0, 0.0)
	p.play()


func play_flag_bugle() -> void:
	_play_cue(_wav_bugle, -5.0, false)


func play_ship_horn() -> void:
	_play_cue(_wav_ship_horn, -5.5, false)


func play_jeep_horn() -> void:
	_play_cue(_wav_jeep_horn, -6.0, true)


func play_sonar_ping() -> void:
	_play_cue(_wav_sonar, -5.0, true)


func play_whale_song() -> void:
	_play_cue(_wav_whale, -6.0, true)


func play_guitar_chord() -> void:
	_guitar_boost_timer = 16.0
	_play_cue(_wav_guitar_strum, -6.5, true)


func play_alert_siren() -> void:
	_play_cue(_wav_siren, -6.0, false)


# ==============================================================================
# PURE GDSCRIPT 16-BIT PCM PROCEDURAL WAVEFORM SYNTHESIZERS
# ==============================================================================
func _pack_pcm_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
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
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _gen_ocean_surf_loop(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 18901
	for i in range(n):
		var frac := float(i) / float(n)
		# Smooth cyclic tidal swell envelope (seamless loop!)
		var swell := 0.42 + 0.58 * pow(0.5 + 0.5 * sin(TAU * frac - PI * 0.5), 1.6)
		var white := rng.randf_range(-1.0, 1.0)
		var cutoff := 0.045 + swell * 0.095
		lp += (white - lp) * cutoff
		out[i] = clampf(lp * swell * 1.45, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_storm_wind_loop(duration: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 18902
	for i in range(n):
		var frac := float(i) / float(n)
		var t := float(i) / float(SAMPLE_RATE)
		var gust := 0.48 + 0.52 * sin(TAU * frac) * sin(TAU * frac)
		var white := rng.randf_range(-1.0, 1.0)
		lp1 += (white - lp1) * (0.03 + gust * 0.06)
		lp2 += (lp1 - lp2) * 0.09
		var whistle := sin(TAU * (240.0 + 115.0 * sin(TAU * frac)) * t) * 0.14 * gust
		out[i] = clampf((lp2 * 1.85 + whistle) * (0.55 + 0.45 * gust), -0.88, 0.88)
	return _pack_pcm_wav(out, true)


func _gen_acoustic_guitar_arpeggio(duration: float) -> AudioStreamWAV:
	# Warm Am -> F -> C -> G fingerpicked acoustic guitar progression (seamless 4.8s loop)
	var n := int(duration * SAMPLE_RATE)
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
			var idx := (start_i + k) % n
			var lt := float(k) / float(SAMPLE_RATE)
			var env := minf(lt / 0.012, 1.0) * exp(-lt * 4.2)
			var tone := (
				sin(TAU * freq * lt) * 0.62
				+ sin(TAU * freq * 2.0 * lt) * 0.25 * exp(-lt * 3.0)
				+ sin(TAU * freq * 3.0 * lt) * 0.10 * exp(-lt * 5.0)
			)
			out[idx] = clampf(out[idx] + tone * env * 0.34, -0.85, 0.85)
	return _pack_pcm_wav(out, true)


func _gen_flag_bugle_motif() -> AudioStreamWAV:
	# Stirring 5-note naval Morning Flag Ceremony brass bugle motif (C5 -> E5 -> G5 -> C6 -> G5 -> C6)
	var freqs: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5])
	var durs: PackedFloat32Array = PackedFloat32Array([0.24, 0.22, 0.28, 0.42, 0.22, 0.72])
	var total := 0.0
	for d in durs:
		total += d
	var n := int(total * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var cursor := 0
	for ni in range(freqs.size()):
		var f := freqs[ni]
		var seg := int(durs[ni] * SAMPLE_RATE)
		for k in range(seg):
			if cursor + k >= n:
				break
			var lt := float(k) / float(SAMPLE_RATE)
			var frac := float(k) / float(max(seg, 1))
			var env := minf(lt / 0.025, 1.0) * minf((durs[ni] - lt) / 0.045, 1.0)
			var vibr := 1.0 + 0.006 * sin(TAU * 5.5 * lt)
			var brass := (
				sin(TAU * f * vibr * lt) * 0.55
				+ sin(TAU * f * 2.0 * vibr * lt) * 0.28
				+ sin(TAU * f * 3.0 * vibr * lt) * 0.14
				+ sin(TAU * f * 4.0 * vibr * lt) * 0.06
			)
			out[cursor + k] = clampf(brass * env * (0.42 if frac < 0.92 else 0.32), -0.85, 0.85)
		cursor += seg
	return _pack_pcm_wav(out, false)


func _gen_ship_horn(duration: float) -> AudioStreamWAV:
	# Deep resonant dual-frequency naval ship horn (98 Hz + 146.8 Hz fifth + warm harmonics)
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
	# Crisp dual-tone UAZ-469 vehicle horn (415 Hz + 523 Hz)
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
	# Crisp metallic underwater sonar ping + 0.42s attenuated echo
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
	# Rhythmic 5-blade EC-225 Super Puma rotor thump + turbine whine (seamless 1.2s loop)
	var n := int(duration * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 22501
	var blade_hz := 15.0 # 18 beats over 1.2s -> exact integer cycle!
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
	# CASA-212 twin turboprop harmonic hum (seamless 1.4s loop)
	var n := int(duration * SAMPLE_RATE)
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
	# Classic UAZ-469 4-cylinder off-road jeep rumble (seamless 1.1s loop)
	var n := int(duration * SAMPLE_RATE)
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
