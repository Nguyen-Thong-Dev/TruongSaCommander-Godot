extends Node3D
class_name ShipBowWaveVFX

## 3D Vessel Bow-Wave Mustache, Hull Side Foam Collars & 2-Tier Bow Slam Spray (Metal iOS 30/60 FPS)
## - Attaches directly to a vessel's pitched/rolled hull node (_hull_root / _model_root):
##   local -Z = BOW (bow_z < 0.0), local +Z = STERN, +X = starboard, -X = port, +Y = up.
## - Strict <= 2 DC when moving & slamming (1 DC static ArrayMesh 132 tris + 1 DC GPUParticles3D <= 44);
##   strictly 0 DC when moored/stopped/submerged or beyond visibility range.
## - Zero per-frame heap allocations in update_vfx(); zero outdoor dynamic lights; cast_shadow = OFF.
## - Shares cached WorldBuilderUtils textures (ocean_foam.png & ocean_spray_puff.png) -> +0 MB extra VRAM.
## - Live GameState atmospheric lighting (sunlit cream day, golden sunset, cool silver-blue night + haze).

const WING_SEGS: int = 7
const WING_CROSS_PTS: int = 4
const COLLAR_SEGS: int = 6
const COLLAR_CROSS_PTS: int = 3
# Exact static triangle count: 2 * (7 * 3 * 2) + 2 * (6 * 2 * 2) = 84 + 48 = 132 triangles (106 verts)
const BOW_MESH_TRI_COUNT: int = 132

const PARAM_FOAM_TEX: StringName = &"u_foam_tex"
const PARAM_SCROLL: StringName = &"u_scroll"
const PARAM_SPEED_NORM: StringName = &"u_speed_norm"
const PARAM_DRIFT: StringName = &"u_drift"
const PARAM_SLAM: StringName = &"u_slam"
const PARAM_SUN_DIR: StringName = &"u_sun_dir"
const PARAM_SUN_COLOR: StringName = &"u_sun_color"
const PARAM_DAY_FACTOR: StringName = &"u_day_factor"
const PARAM_HORIZON_COLOR: StringName = &"u_horizon_color"
const PARAM_STORM_FACTOR: StringName = &"u_storm_factor"
const PARAM_ENCOUNTER: StringName = &"u_encounter"
const PARAM_WIND_SIDE: StringName = &"u_wind_side"
const PARAM_IDLE_SLAP: StringName = &"u_idle_slap"
const PARAM_CONTACT_FADE: StringName = &"u_contact_fade"
const PARAM_HULL_WAVE_PROFILE: StringName = &"u_hull_wave_profile"

# Shared compiled bow-wave shader across all vessels (prevents duplicate Metal PSOs at boot)
static var _shared_bow_shader: Shader = null


static func clear_caches() -> void:
	_shared_bow_shader = null

# Vessel configuration parameters
var _ship_length: float = 90.0
var _half_beam: float = 7.0
var _bow_z: float = -43.0
var _waterline_y: float = 0.15
var _is_submarine: bool = false
var _is_fast_craft: bool = false
var _spray_scale: float = 1.0
var _ref_speed_mps: float = 13.0
var _vel_scale: float = 1.0
var _spray_lifetime: float = 1.35
var _bow_mesh_vis_dist: float = 380.0
var _spray_vis_dist: float = 320.0
var _configured: bool = false

# Live runtime state (zero-alloc scalar fields)
var _scroll: float = 0.0
var _smooth_speed: float = 0.0
var _smooth_drift: float = 0.0
var _smooth_slam: float = 0.0
var _smooth_encounter: float = 0.5
var _smooth_wind_side: float = 0.0
var _smooth_idle_slap: float = 0.0
var _smooth_contact_fade: float = 1.0
var _prev_clearance: float = 0.0
var _airborne_peak_clearance: float = 0.0
var _landing_burst: float = 0.0
var _spray_fade_timer: float = 0.0
var _spray_needs_restart: bool = false

# Owned child nodes & GPU resources (cleaned completely in _exit_tree)
var _bow_wave_mi: MeshInstance3D = null
var _bow_wave_mesh: ArrayMesh = null
var _bow_wave_shader: Shader = null
var _bow_wave_mat: ShaderMaterial = null

var _spray_particles: GPUParticles3D = null
var _spray_pmat: ParticleProcessMaterial = null
var _spray_quad: QuadMesh = null
var _spray_mat: StandardMaterial3D = null
var _spray_color_ramp: GradientTexture1D = null
var _spray_scale_curve: CurveTexture = null

# Cached shared textures & autoload refs (cleared in _exit_tree)
var _foam_tex: Texture2D = null
var _spray_tex: Texture2D = null
var _game_state: Node = null
var _ocean_physics: Node = null


func _init() -> void:
	name = "ShipBowWaveVFX"


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	if _configured:
		_sync_bow_atmosphere_uniforms()
		_sync_spray_atmosphere_tint(0.0)


func _exit_tree() -> void:
	if _bow_wave_mi != null:
		_bow_wave_mi.visible = false
		_bow_wave_mi.mesh = null
		_bow_wave_mi.material_override = null
	if _bow_wave_mat != null:
		_bow_wave_mat.set_shader_parameter(PARAM_FOAM_TEX, null)
	if _bow_wave_mesh != null:
		_bow_wave_mesh.clear_surfaces()
	if _spray_particles != null:
		_spray_particles.emitting = false
		_spray_particles.visible = false
		_spray_particles.process_material = null
		_spray_particles.draw_pass_1 = null
	if _spray_quad != null:
		_spray_quad.material = null
	if _spray_mat != null:
		_spray_mat.albedo_texture = null
	if _spray_pmat != null:
		_spray_pmat.color_ramp = null
		_spray_pmat.scale_curve = null

	_bow_wave_mi = null
	_bow_wave_mesh = null
	_bow_wave_shader = null
	_bow_wave_mat = null
	_spray_particles = null
	_spray_pmat = null
	_spray_quad = null
	_spray_mat = null
	_spray_color_ramp = null
	_spray_scale_curve = null
	_foam_tex = null
	_spray_tex = null
	_game_state = null
	_ocean_physics = null
	_configured = false


func configure(
	ship_length: float,
	half_beam: float,
	bow_z: float,
	waterline_y: float = 0.15,
	is_submarine: bool = false,
	spray_scale: float = 1.0
) -> void:
	_ship_length = maxf(ship_length, 3.0)
	_half_beam = maxf(half_beam, 0.5)
	_bow_z = bow_z
	_waterline_y = waterline_y
	_is_submarine = is_submarine
	_is_fast_craft = (_ship_length < 15.0 and not _is_submarine)
	_spray_scale = clampf(spray_scale, 0.25, 2.5)
	_ref_speed_mps = 14.5 if _is_fast_craft else (11.5 if _is_submarine else 13.0)
	_vel_scale = clampf(0.55 + _spray_scale * 0.48, 0.52, 1.38)
	_spray_lifetime = clampf(0.90 + _spray_scale * 0.36, 0.90, 1.55)

	if _game_state == null and is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")
	if _ocean_physics == null and is_inside_tree():
		_ocean_physics = get_node_or_null("/root/OceanPhysics")

	if _foam_tex == null:
		_foam_tex = WorldBuilderUtils.load_tex("ocean_foam.png")
	if _spray_tex == null:
		_spray_tex = WorldBuilderUtils.load_tex("ocean_spray_puff.png")

	_ensure_bow_wave_mesh_node()
	_ensure_spray_particles_node()
	_configured = true
	reset_vfx()
	_sync_bow_atmosphere_uniforms()
	_sync_spray_atmosphere_tint(0.0)


func set_visibility_range(bow_mesh_dist: float, spray_dist: float = 320.0) -> void:
	_bow_mesh_vis_dist = maxf(bow_mesh_dist, 60.0)
	_spray_vis_dist = maxf(spray_dist, 60.0)
	if _bow_wave_mi != null:
		_bow_wave_mi.visibility_range_end = _bow_mesh_vis_dist
	if _spray_particles != null:
		_spray_particles.visibility_range_end = _spray_vis_dist


func reset_vfx() -> void:
	_scroll = 0.0
	_smooth_speed = 0.0
	_smooth_drift = 0.0
	_smooth_slam = 0.0
	_smooth_encounter = 0.5
	_smooth_wind_side = 0.0
	_smooth_idle_slap = 0.0
	_smooth_contact_fade = 1.0
	_prev_clearance = 0.0
	_airborne_peak_clearance = 0.0
	_landing_burst = 0.0
	_spray_fade_timer = 0.0
	_spray_needs_restart = true

	if _bow_wave_mi != null:
		_bow_wave_mi.visible = false
	if _bow_wave_mat != null:
		_bow_wave_mat.set_shader_parameter(PARAM_SCROLL, 0.0)
		_bow_wave_mat.set_shader_parameter(PARAM_SPEED_NORM, 0.0)
		_bow_wave_mat.set_shader_parameter(PARAM_DRIFT, 0.0)
		_bow_wave_mat.set_shader_parameter(PARAM_SLAM, 0.0)
		_bow_wave_mat.set_shader_parameter(PARAM_ENCOUNTER, 0.5)
		_bow_wave_mat.set_shader_parameter(PARAM_WIND_SIDE, 0.0)
		_bow_wave_mat.set_shader_parameter(PARAM_IDLE_SLAP, 0.0)
		_bow_wave_mat.set_shader_parameter(PARAM_CONTACT_FADE, 1.0)
		_bow_wave_mat.set_shader_parameter(PARAM_HULL_WAVE_PROFILE, Vector4.ZERO)
	if _spray_particles != null:
		_spray_particles.emitting = false
		_spray_particles.visible = false


func update_vfx(
	dt: float,
	speed_mps: float,
	drift_rad: float,
	bow_slam_strength: float,
	is_surfaced: bool = true,
	bow_encounter: float = 0.5,
	bow_submerge: float = 0.0,
	wind_side_signed: float = 0.0,
	water_clearance: float = 0.0,
	hull_wave_profile: Vector4 = Vector4.ZERO
) -> void:
	if not _configured or dt <= 0.0:
		return
	if _game_state == null and is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")
	if _ocean_physics == null and is_inside_tree():
		_ocean_physics = get_node_or_null("/root/OceanPhysics")

	var dt_c: float = minf(dt, 0.1)
	var moving_fwd: bool = (speed_mps >= 0.0)
	var fwd_speed: float = maxf(speed_mps, 0.0)

	# 1. Submerged / Stowed / Stopped Gate -> strict 0 DC
	if not is_surfaced:
		_smooth_speed = 0.0
		_smooth_drift = 0.0
		_smooth_slam = 0.0
		_smooth_encounter = 0.5
		_smooth_wind_side = 0.0
		_smooth_idle_slap = 0.0
		_smooth_contact_fade = 1.0
		_prev_clearance = 0.0
		_airborne_peak_clearance = 0.0
		_landing_burst = 0.0
		_spray_fade_timer = 0.0
		_spray_needs_restart = true
		if _bow_wave_mi != null and _bow_wave_mi.visible:
			_bow_wave_mi.visible = false
		if _spray_particles != null:
			if _spray_particles.emitting:
				_spray_particles.emitting = false
			if _spray_particles.visible:
				_spray_particles.visible = false
		return

	# Airborne boat clearance fade & touchdown splashdown landing burst
	var clearance_c: float = maxf(water_clearance, 0.0)
	var contact_fade_raw: float = 1.0 - smoothstep(0.05, 0.25, clearance_c)
	if clearance_c > 0.22:
		_airborne_peak_clearance = maxf(_airborne_peak_clearance, clearance_c)
	if (_prev_clearance > 0.22 or _airborne_peak_clearance > 0.22) and clearance_c <= 0.08:
		var peak_c: float = maxf(_prev_clearance, _airborne_peak_clearance)
		_landing_burst = maxf(_landing_burst, clampf(0.75 + peak_c * 0.45, 0.75, 1.40))
		_airborne_peak_clearance = 0.0
	_prev_clearance = clearance_c
	if _landing_burst > 0.0:
		_landing_burst = maxf(0.0, _landing_burst - dt_c * 2.8)

	var cf_rate: float = 24.0 if contact_fade_raw > _smooth_contact_fade else 14.0
	_smooth_contact_fade = lerpf(_smooth_contact_fade, contact_fade_raw, clampf(dt_c * cf_rate, 0.0, 1.0))
	if contact_fade_raw >= 0.999 and _smooth_contact_fade > 0.98:
		_smooth_contact_fade = 1.0
	elif contact_fade_raw <= 0.001 and _smooth_contact_fade < 0.02:
		_smooth_contact_fade = 0.0

	var slam_base: float = maxf(bow_slam_strength, 0.0) if moving_fwd else 0.0
	var slam_in: float = clampf(slam_base + _landing_burst, 0.0, 1.5)
	var enc_c: float = clampf(bow_encounter, 0.0, 1.0)
	var submerge_c: float = clampf(bow_submerge, 0.0, 1.5)
	var wind_side_c: float = clampf(wind_side_signed, -1.0, 1.0)

	# Smooth response so bow wave & spray never pop across frames (reverse speed <= 0 fades smoothly toward 0)
	var spd_blend: float = clampf(dt_c * 6.5, 0.0, 1.0)
	var slam_rate: float = 11.0 if slam_in > _smooth_slam else 3.2
	_smooth_speed = lerpf(_smooth_speed, fwd_speed, spd_blend)
	_smooth_drift = lerpf(_smooth_drift, clampf(drift_rad, -0.8, 0.8), clampf(dt_c * 5.5, 0.0, 1.0))
	_smooth_slam = lerpf(_smooth_slam, slam_in, clampf(dt_c * slam_rate, 0.0, 1.0))
	_smooth_encounter = lerpf(_smooth_encounter, enc_c, clampf(dt_c * 5.0, 0.0, 1.0))
	_smooth_wind_side = lerpf(_smooth_wind_side, wind_side_c, clampf(dt_c * 4.5, 0.0, 1.0))

	var spd_norm: float = clampf(fwd_speed / _ref_speed_mps, 0.0, 1.35)
	var fwd_smooth: float = clampf(_smooth_speed / _ref_speed_mps, 0.0, 1.35)
	if fwd_speed <= 0.0 and fwd_smooth < 0.005:
		_smooth_speed = 0.0
		fwd_smooth = 0.0

	# Local wave & weather conditions (harbor-sheltered calm factor prevents false storm spray/slap in basins)
	var wave_h: float = 0.62
	var storm_f: float = 0.0
	var wind_str: float = 0.45
	if _game_state != null:
		wave_h = float(_game_state.wave_height)
		storm_f = float(_game_state.storm_factor)
		wind_str = float(_game_state.wind_strength)

	var local_calm: float = 1.0
	if is_inside_tree() and _ocean_physics != null:
		var gp: Vector3 = global_position
		local_calm = float(_ocean_physics.get_ocean_calm_factor(gp.x, gp.z))
	var local_wave_h: float = wave_h * local_calm

	# Idle / slow hull-slap collar intensity when stationary in rough sea (> 0.45m local waves)
	var idle_slap_target: float = 0.0
	if local_wave_h > 0.45 and fwd_smooth < 0.26:
		var wave_slap: float = clampf((local_wave_h - 0.45) / 1.4, 0.0, 1.0)
		var slow_mask: float = 1.0 - smoothstep(0.03, 0.26, fwd_smooth)
		idle_slap_target = wave_slap * slow_mask * _smooth_contact_fade
	var slap_blend: float = clampf(dt_c * (5.5 if idle_slap_target > _smooth_idle_slap else 4.0), 0.0, 1.0)
	_smooth_idle_slap = lerpf(_smooth_idle_slap, idle_slap_target, slap_blend)
	if idle_slap_target <= 0.0 and _smooth_idle_slap < 0.005:
		_smooth_idle_slap = 0.0

	# 2. Update Mesh 1: 3D Bow Wave Mustache + Hull Side Foam Collars (0 DC when calm-stopped or airborne)
	var show_bow_mesh: bool = (_smooth_contact_fade > 0.01) and ((fwd_smooth >= 0.03) or (_smooth_idle_slap > 0.02))
	if not show_bow_mesh:
		if _bow_wave_mi != null and _bow_wave_mi.visible:
			_bow_wave_mi.visible = false
	else:
		var scroll_rate: float = (
			(0.38 + clampf(_smooth_speed / maxf(_half_beam * 1.4, 2.2), 0.15, 3.8))
			if fwd_smooth >= 0.03
			else (0.24 + _smooth_idle_slap * 0.42)
		)
		_scroll = fposmod(_scroll + dt_c * scroll_rate, 1024.0)
		if _bow_wave_mi != null:
			if not _bow_wave_mi.visible:
				_bow_wave_mi.visible = true
		if _bow_wave_mat != null:
			_bow_wave_mat.set_shader_parameter(PARAM_SCROLL, _scroll)
			_bow_wave_mat.set_shader_parameter(PARAM_SPEED_NORM, fwd_smooth)
			_bow_wave_mat.set_shader_parameter(PARAM_DRIFT, _smooth_drift)
			_bow_wave_mat.set_shader_parameter(PARAM_SLAM, _smooth_slam)
			_bow_wave_mat.set_shader_parameter(PARAM_ENCOUNTER, _smooth_encounter)
			_bow_wave_mat.set_shader_parameter(PARAM_WIND_SIDE, _smooth_wind_side)
			_bow_wave_mat.set_shader_parameter(PARAM_IDLE_SLAP, _smooth_idle_slap)
			_bow_wave_mat.set_shader_parameter(PARAM_CONTACT_FADE, _smooth_contact_fade)
			_bow_wave_mat.set_shader_parameter(PARAM_HULL_WAVE_PROFILE, hull_wave_profile)
			_sync_bow_atmosphere_uniforms()

	# 3. Update Mesh 2: 2-Tier Bow Slam Spray GPUParticles3D (world-space local_coords = false, 0 DC when calm/idle)
	var sea_chop: float = clampf((local_wave_h - 0.55) / 2.6, 0.0, 1.0) * 0.85 + storm_f * local_calm * 0.35
	var high_spd_spray: float = clampf((spd_norm - 0.42) / 0.58, 0.0, 1.0) * clampf(
		sea_chop + (0.28 if _is_fast_craft else 0.08),
		0.0,
		1.0
	)
	high_spd_spray *= lerpf(0.28, 1.0, enc_c) * _smooth_contact_fade
	var submerge_sig: float = (
		clampf((submerge_c - 0.20) / 0.80, 0.0, 1.0) * _smooth_contact_fade
		if (moving_fwd and submerge_c > 0.20)
		else 0.0
	)
	var slam_sig: float = (
		clampf((slam_in - 0.15) / 0.85, 0.0, 1.0)
		if (slam_in > 0.15 and (moving_fwd or _landing_burst > 0.05))
		else 0.0
	)
	slam_sig = maxf(slam_sig, submerge_sig * lerpf(0.55, 1.0, enc_c))
	var want_spray: bool = (
		(slam_sig > 0.01 and (_smooth_contact_fade > 0.05 or _landing_burst > 0.05))
		or (moving_fwd and fwd_speed > 4.2 and high_spd_spray > 0.14)
	)
	var spray_intensity: float = clampf(maxf(slam_sig, high_spd_spray * 0.72), 0.0, 1.0)

	if _spray_particles != null and _spray_pmat != null:
		if want_spray:
			if not _spray_particles.visible:
				_spray_particles.visible = true
			if _spray_needs_restart:
				_spray_needs_restart = false
				_spray_particles.restart()
			if not _spray_particles.emitting:
				_spray_particles.emitting = true
			_spray_fade_timer = _spray_lifetime + 0.18
			_spray_particles.amount_ratio = clampf(0.24 + spray_intensity * 0.76, 0.24, 1.0)

			var wdir_x: float = -0.70710678
			var wdir_z: float = 0.70710678
			if _game_state != null:
				var wd: Vector2 = _game_state.wind_dir_xz
				wdir_x = wd.x
				wdir_z = wd.y
			elif _ocean_physics != null:
				var wd_fallback: Vector2 = _ocean_physics.wind_dir
				wdir_x = wd_fallback.x
				wdir_z = wd_fallback.y
			var wind_mps: float = float(_game_state.wind_speed_kmh) / 3.6 if _game_state != null else 0.0
			var wind_accel: float = clampf(maxf(0.0, wind_str - 0.05) * 6.5 + storm_f * 2.5, 0.0, 14.0)

			var drift_x: float = clampf(-_smooth_drift * 0.85, -0.45, 0.45)
			var dir_up: float = 0.78 + slam_sig * 0.34
			var dir_aft: float = 0.36 + clampf(spd_norm, 0.0, 1.1) * 0.46
			_spray_pmat.direction = Vector3(drift_x, dir_up, dir_aft).normalized()
			_spray_pmat.spread = 46.0 + slam_sig * 14.0 + clampf(wind_mps * 0.32, 0.0, 12.0)
			_spray_pmat.initial_velocity_min = (3.4 + fwd_speed * 0.32 + slam_sig * 5.2) * _vel_scale
			_spray_pmat.initial_velocity_max = (6.2 + fwd_speed * 0.54 + slam_sig * 9.8) * _vel_scale
			_spray_pmat.gravity = Vector3(wdir_x * wind_accel, -(10.2 + _spray_scale * 1.8), wdir_z * wind_accel)

			_sync_spray_atmosphere_tint(spray_intensity)
		else:
			if _spray_particles.emitting:
				_spray_particles.emitting = false
			if _spray_particles.visible:
				_spray_fade_timer = maxf(0.0, _spray_fade_timer - dt_c)
				if _spray_fade_timer <= 0.0:
					_spray_particles.visible = false
				else:
					_sync_spray_atmosphere_tint(0.0)


func _sync_bow_atmosphere_uniforms() -> void:
	if _bow_wave_mat == null or _game_state == null:
		return
	var sun_dir: Vector3 = _game_state.active_light_direction
	var sun_col: Color = _game_state.light_color
	var day_f: float = float(_game_state.day_factor)
	var horiz_col: Color = _game_state.horizon_color
	var storm_f: float = float(_game_state.storm_factor)
	_bow_wave_mat.set_shader_parameter(PARAM_SUN_DIR, sun_dir)
	_bow_wave_mat.set_shader_parameter(PARAM_SUN_COLOR, sun_col)
	_bow_wave_mat.set_shader_parameter(PARAM_DAY_FACTOR, day_f)
	_bow_wave_mat.set_shader_parameter(PARAM_HORIZON_COLOR, horiz_col)
	_bow_wave_mat.set_shader_parameter(PARAM_STORM_FACTOR, storm_f)


func _sync_spray_atmosphere_tint(spray_intensity: float) -> void:
	if _spray_mat == null:
		return
	if _game_state == null:
		_spray_mat.albedo_color = Color(0.95, 0.97, 0.98, 0.72)
		return
	var day_f: float = clampf(float(_game_state.day_factor), 0.0, 1.0)
	var storm_f: float = clampf(float(_game_state.storm_factor), 0.0, 1.0)
	var lc: Color = _game_state.light_color
	var hc: Color = _game_state.horizon_color

	var day_r: float = lerpf(0.95, lc.r, 0.48)
	var day_g: float = lerpf(0.97, lc.g, 0.48)
	var day_b: float = lerpf(0.98, lc.b, 0.48)
	var night_r: float = clampf(0.18 + hc.r * 0.65, 0.14, 0.32)
	var night_g: float = clampf(0.24 + hc.g * 0.65, 0.20, 0.40)
	var night_b: float = clampf(0.34 + hc.b * 0.65, 0.28, 0.52)
	var storm_mul: float = lerpf(1.0, 0.86, storm_f)

	var tr: float = lerpf(night_r, day_r, day_f) * storm_mul
	var tg: float = lerpf(night_g, day_g, day_f) * storm_mul
	var tb: float = lerpf(night_b, day_b, day_f) * storm_mul
	var ta: float = lerpf(0.46, 0.78, day_f) * clampf(0.70 + spray_intensity * 0.30, 0.0, 1.0)
	_spray_mat.albedo_color = Color(tr, tg, tb, ta)


func _ensure_bow_wave_mesh_node() -> void:
	if _bow_wave_mesh == null:
		_bow_wave_mesh = ArrayMesh.new()
	else:
		_bow_wave_mesh.clear_surfaces()

	_populate_bow_wave_geometry(_bow_wave_mesh)

	if _shared_bow_shader == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float u_scroll = 0.0;
uniform float u_speed_norm = 0.0;
uniform float u_drift = 0.0;
uniform float u_slam = 0.0;
uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_horizon_color : source_color = vec3(0.48, 0.68, 0.84);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_encounter : hint_range(0.0, 1.0) = 0.5;
uniform float u_wind_side : hint_range(-1.0, 1.0) = 0.0;
uniform float u_idle_slap : hint_range(0.0, 1.0) = 0.0;
uniform float u_contact_fade : hint_range(0.0, 1.0) = 1.0;
uniform vec4 u_hull_wave_profile = vec4(0.0, 0.0, 0.0, 0.0);

varying float v_cam_dist;

void vertex() {
	float u = COLOR.r;
	float v = COLOR.g;
	float is_wing = COLOR.b;
	float side_sign = COLOR.a * 2.0 - 1.0;

	float spd = clamp(u_speed_norm, 0.0, 1.35);
	float spd_c = clamp(spd, 0.0, 1.0);
	float slam = clamp(u_slam, 0.0, 1.5);
	float drift_boost = clamp(-side_sign * u_drift * 0.42, -0.22, 0.35);
	float height_fade = smoothstep(0.03, 0.24, spd);
	float enc = clamp(u_encounter, 0.0, 1.0);
	float head_k = smoothstep(0.45, 0.95, enc);
	float surf_k = 1.0 - smoothstep(0.10, 0.45, enc);
	float wind_bias = clamp(side_sign * u_wind_side, -1.0, 1.0);
	float wind_geom = 1.0 + 0.14 * wind_bias;
	float idle_slap = clamp(u_idle_slap, 0.0, 1.0);

	if (is_wing > 0.5) {
		float arch_scale = mix(0.0, 1.08, spd_c) + (slam * 0.58 + drift_boost * 0.25) * height_fade;
		arch_scale = arch_scale * (1.0 - 0.22 * surf_k) * wind_geom + (0.35 + 0.30 * slam) * head_k * height_fade;
		float flare_scale = mix(0.35, 1.06, spd_c) + (slam * 0.28 + drift_boost * 0.32) * height_fade;
		float ripple = sin(u * 11.0 - u_scroll * 3.4 + side_sign * 1.1) * 0.08 * spd_c * v;
		if (VERTEX.y > 0.0) {
			VERTEX.y = VERTEX.y * max(arch_scale, 0.0) + ripple * max(VERTEX.y, 0.25) * height_fade;
		}
		VERTEX.x += side_sign * abs(VERTEX.x) * (flare_scale - 1.0) * v * 0.50;
		VERTEX.x *= 1.0 + 0.30 * surf_k * v * height_fade;
	} else {
		float collar_expand = (mix(0.60, 1.14, spd_c) + slam * 0.16 * height_fade + idle_slap * 0.32) * wind_geom;
		VERTEX.x += side_sign * (collar_expand - 1.0) * v * max(abs(VERTEX.x) * 0.18, 0.25);
		float fwd_third = 1.0 - smoothstep(0.10, 0.48, u);
		VERTEX.x *= 1.0 + 0.14 * surf_k * v * fwd_third * height_fade;
		float slap_wave = 0.70 + 0.30 * sin(u * 8.5 - u_scroll * 2.4 + side_sign * 1.57);
		VERTEX.y += (0.04 * spd_c + 0.08 * slam * height_fade + 0.11 * idle_slap * slap_wave) * sin(v * 3.14159265);
	}

	// Conform to live Gerstner wave slope along hull length & beam roll
	float h_front = mix(u_hull_wave_profile.x, u_hull_wave_profile.y, clamp(u * 2.0, 0.0, 1.0));
	float h_collar = mix(h_front, u_hull_wave_profile.z, clamp((u - 0.5) * 2.0, 0.0, 1.0));
	float h_wing = mix(u_hull_wave_profile.x, u_hull_wave_profile.y, clamp(u, 0.0, 1.0));
	float h_wave = mix(h_collar, h_wing, is_wing);
	VERTEX.y += clamp(h_wave + side_sign * u_hull_wave_profile.w * abs(VERTEX.x), -8.0, 8.0);

	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	v_cam_dist = length(cam_pos - wp);
}

void fragment() {
	float u = clamp(COLOR.r, 0.0, 1.0);
	float v = clamp(COLOR.g, 0.0, 1.0);
	float is_wing = COLOR.b;
	float side_sign = COLOR.a * 2.0 - 1.0;

	float spd = clamp(u_speed_norm, 0.0, 1.35);
	float spd_c = clamp(spd, 0.0, 1.0);
	float slam = clamp(u_slam, 0.0, 1.5);
	float drift_boost = clamp(-side_sign * u_drift * 0.35, -0.18, 0.30);
	float enc = clamp(u_encounter, 0.0, 1.0);
	float head_k = smoothstep(0.45, 0.95, enc);
	float surf_k = 1.0 - smoothstep(0.10, 0.45, enc);
	float wind_bias = clamp(side_sign * u_wind_side, -1.0, 1.0);
	float wind_asym = (wind_bias >= 0.0) ? (1.0 + 0.35 * wind_bias) : (1.0 + 0.25 * wind_bias);
	float idle_slap = clamp(u_idle_slap, 0.0, 1.0);
	float contact_fade = clamp(u_contact_fade, 0.0, 1.0);

	// Aft-scrolling dual rotated 4-channel foam atlas samples (bow -> stern)
	mat2 rot_b = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	vec2 uv_a = vec2(UV.x * 1.45, UV.y * 1.15 - u_scroll * 0.56);
	vec2 base_b = vec2(UV.x * 2.90, UV.y * 2.30 - u_scroll * 0.92);
	vec2 uv_b = rot_b * base_b + vec2(0.41, -0.27);

	vec4 f_a = texture(u_foam_tex, uv_a);
	vec4 f_b = texture(u_foam_tex, uv_b);

	float foam_thick_tex = clamp(f_a.r * 0.58 + f_b.r * 0.42, 0.0, 1.0);
	float foam_lace_tex = clamp(f_a.g * 0.54 + f_b.g * 0.46, 0.0, 1.0);
	float foam_sub_tex = clamp(f_a.b * 0.62 + f_b.b * 0.38, 0.0, 1.0);
	float foam_h_tex = clamp(f_a.a * 0.56 + f_b.a * 0.44, 0.0, 1.0);

	float speed_fade = smoothstep(0.03, 0.24, spd);
	float slap_pulse = 0.72 + 0.28 * sin(u * 8.5 - u_scroll * 2.4 + side_sign * 1.57);
	float slap_alpha = smoothstep(0.02, 0.18, idle_slap) * (0.48 + 0.52 * idle_slap) * slap_pulse;
	float mesh_visibility = mix(max(speed_fade, slap_alpha), speed_fade, is_wing);
	float energy = clamp(
		0.42 + spd_c * 0.58 + slam * 0.32 + drift_boost
		+ idle_slap * (1.0 - is_wing) * 0.45
		+ head_k * is_wing * 0.16
		- surf_k * is_wing * 0.08,
		0.20,
		1.35
	);

	// Wing envelopes vs hull side collar envelopes (smoothly blended via is_wing)
	float w_head = smoothstep(0.0, 0.07, u);
	float w_tail = 1.0 - smoothstep(0.55, 1.0, u);
	float w_outer = 1.0 - smoothstep(0.66, 1.0, v + (foam_lace_tex - 0.5) * 0.14);
	float w_inner = smoothstep(0.0, 0.08, v);

	float w_sub_env = (1.0 - smoothstep(0.28, 0.92, v)) * w_head * (1.0 - smoothstep(0.52, 1.0, u)) * 0.86;
	float d_crest = (v - 0.56) / 0.26;
	float w_crest_band = exp(-(d_crest * d_crest)) * w_head * (1.0 - smoothstep(0.32, 0.96, u));
	float w_lace_env = clamp((w_crest_band * 0.95 + (1.0 - smoothstep(0.18, 0.96, v)) * w_tail * 0.72) * w_head * w_outer, 0.0, 1.0);
	float w_thick_env = clamp(w_crest_band * (0.78 + 0.35 * slam) * w_inner * w_outer, 0.0, 1.0);

	float c_head = smoothstep(0.0, 0.12, u);
	float c_tail = 1.0 - smoothstep(0.72, 1.0, u);
	float c_outer = 1.0 - smoothstep(0.62, 1.0, v + (foam_lace_tex - 0.5) * 0.16);
	float c_sub_env = (1.0 - smoothstep(0.24, 0.95, v)) * c_head * c_tail * 0.78;
	float c_lace_env = (1.0 - smoothstep(0.18, 0.92, v)) * c_head * c_tail * c_outer * 0.82;
	float c_thick_env = (1.0 - smoothstep(0.08, 0.54, v)) * c_head * c_tail * (0.48 + 0.25 * slam + 0.28 * idle_slap);

	float sub_env = clamp(mix(c_sub_env, w_sub_env, is_wing) * energy * mix(1.0, wind_asym, 0.45), 0.0, 1.0);
	float lace_env = clamp(mix(c_lace_env, w_lace_env, is_wing) * energy * mix(1.0, wind_asym, 0.72), 0.0, 1.0);
	float thick_env = clamp(mix(c_thick_env, w_thick_env, is_wing) * energy * wind_asym, 0.0, 1.0);

	// 3 physical layers from ocean_foam.png
	float layer_sub = clamp(sub_env * (0.38 + 0.62 * foam_sub_tex), 0.0, 0.92);
	float erode_t = clamp(mix(0.76, 0.16, lace_env) + u * 0.14, 0.12, 0.84);
	float layer_lace = smoothstep(erode_t, erode_t + 0.16, foam_lace_tex) * smoothstep(0.05, 0.22, lace_env);
	float thick_thresh = mix(0.66, 0.16, thick_env);
	float layer_thick = smoothstep(thick_thresh, thick_thresh + 0.25, foam_thick_tex * 0.76 + foam_h_tex * 0.24) * smoothstep(0.10, 0.36, thick_env);

	// Directional micro-relief shading from u_sun_dir & foam.a (uniform control flow!)
	vec3 active_l_world = (dot(u_sun_dir, u_sun_dir) > 1e-6) ? normalize(u_sun_dir) : vec3(0.85, 0.28, -0.44);
	active_l_world = normalize(vec3(active_l_world.x, max(active_l_world.y, 0.16), active_l_world.z));
	vec3 active_l_view = normalize((VIEW_MATRIX * vec4(active_l_world, 0.0)).xyz);
	float foam_elev = foam_h_tex * (layer_thick * 0.90 + layer_lace * 0.28);
	float bevel_fade = 1.0 - smoothstep(20.0, 110.0, v_cam_dist);
	float df_x = dFdx(foam_elev);
	float df_y = dFdy(foam_elev);
	float bevel_dot = clamp((-df_x * active_l_view.x + df_y * active_l_view.y) * (18.0 * bevel_fade), -0.34, 0.34);
	float sun_elev_lit = clamp(active_l_world.y * 0.55 + 0.45, 0.36, 1.0);
	float foam_shade = clamp(sun_elev_lit * 0.62 + (0.58 + bevel_dot) * 0.38 + (foam_h_tex - 0.5) * 0.18 * layer_thick, 0.22, 1.12);

	// Linear-calibrated atmospheric lighting (matches CurvedWakeTrail & Wave 1 PBR ocean!)
	vec3 sub_day = mix(vec3(0.045, 0.32, 0.35), vec3(0.12, 0.50, 0.51), 0.45 + 0.35 * spd_c);
	vec3 sub_day_lit = sub_day * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 sub_night = vec3(0.008, 0.028, 0.052);
	vec3 sub_col = mix(sub_night, sub_day_lit, u_day_factor) * (1.0 - u_storm_factor * 0.26);

	vec3 day_lit = mix(vec3(0.78, 0.80, 0.79), u_sun_color * 0.90 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 night_lit = vec3(0.038, 0.064, 0.116) + u_sun_color * 0.022;
	vec3 foam_lit = mix(night_lit, day_lit, u_day_factor);

	vec3 day_shadow = mix(vec3(0.24, 0.34, 0.44), u_horizon_color * 0.72 + vec3(0.05, 0.08, 0.11), 0.42);
	vec3 night_shadow = vec3(0.012, 0.024, 0.048);
	vec3 foam_shadow = mix(night_shadow, day_shadow, u_day_factor);

	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), u_storm_factor * 0.48);
	vec3 lace_col = mix(foam_shadow, foam_lit, clamp(foam_shade * 0.82 + 0.14, 0.0, 1.0)) * storm_tint * mix(1.0, wind_asym, 0.75);
	vec3 thick_col = mix(foam_shadow, foam_lit * 1.08, clamp(foam_shade, 0.0, 1.0)) * storm_tint * wind_asym;

	float a_sub = layer_sub * 0.62;
	float a_lace = layer_lace * 0.82;
	float a_thick = layer_thick * 0.94;

	vec3 col = sub_col;
	float lace_blend = clamp(a_lace * 0.88 + (a_lace / max(a_sub + a_lace, 1e-4)) * 0.22, 0.0, 1.0);
	col = mix(col, lace_col, lace_blend * smoothstep(0.01, 0.08, a_lace));
	col = mix(col, thick_col, clamp(a_thick * 1.06, 0.0, 1.0));

	// Smooth distance haze toward u_horizon_color
	float dist_haze = smoothstep(200.0, 1600.0, v_cam_dist) * 0.42 + smoothstep(2600.0, 10800.0, v_cam_dist) * 0.55;
	float storm_haze = smoothstep(160.0, 1400.0, v_cam_dist) * u_storm_factor * 0.46;
	float total_haze = clamp(max(dist_haze, storm_haze), 0.0, 0.92);
	col = mix(col, u_horizon_color, total_haze);

	float combined_alpha = clamp(max(a_thick, max(a_lace, a_sub)), 0.0, 0.94);
	float night_alpha_mul = mix(0.78, 1.0, u_day_factor);
	ALBEDO = col;
	ALPHA = clamp(combined_alpha * mesh_visibility * contact_fade * night_alpha_mul * (1.0 - total_haze * 0.50), 0.0, 0.92);
}
"""
		_shared_bow_shader = sh
	_bow_wave_shader = _shared_bow_shader

	if _bow_wave_mat == null:
		_bow_wave_mat = ShaderMaterial.new()
		_bow_wave_mat.shader = _bow_wave_shader
		_bow_wave_mat.render_priority = 1
	if _foam_tex != null:
		_bow_wave_mat.set_shader_parameter(PARAM_FOAM_TEX, _foam_tex)

	if _bow_wave_mi == null:
		_bow_wave_mi = MeshInstance3D.new()
		_bow_wave_mi.name = "BowWaveMustacheMesh"
		_bow_wave_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bow_wave_mi.extra_cull_margin = 10.0
		_bow_wave_mi.visible = false
		add_child(_bow_wave_mi)

	_bow_wave_mi.position = Vector3(0.0, _waterline_y, 0.0)
	_bow_wave_mi.mesh = _bow_wave_mesh
	_bow_wave_mi.material_override = _bow_wave_mat
	_bow_wave_mi.visibility_range_end = _bow_mesh_vis_dist


func _populate_bow_wave_geometry(target_mesh: ArrayMesh) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()

	var L: float = _ship_length
	var B: float = _half_beam
	var uv_z_scale: float = 1.0 / maxf(B * 2.1, 4.2)

	# 1. Two 3D curved curling bow-wave mustache wings (Port = -1, Starboard = +1): 84 triangles total
	var wing_len_frac: float = 0.40 if _is_submarine else (0.52 if _is_fast_craft else 0.36)
	var z_start: float = _bow_z - L * (0.018 if _is_submarine else 0.010)
	var z_end: float = _bow_z + L * wing_len_frac
	var max_flare: float = B * (1.08 if _is_submarine else (1.35 if _is_fast_craft else 0.95))
	var crest_h: float = (
		clampf(B * 0.36, 0.95, 2.05) if _is_submarine
		else (clampf(B * 0.52, 0.50, 1.15) if _is_fast_craft else clampf(B * 0.34, 1.15, 3.10))
	)
	var bow_stem_x: float = B * (0.24 if _is_submarine else 0.06)
	var shoulder_exp: float = 0.36 if _is_submarine else (0.52 if _is_fast_craft else 0.58)
	var shoulder_scale: float = 1.02 if _is_submarine else (0.94 if _is_fast_craft else 0.96)

	for side_idx in range(2):
		var side_sign: float = -1.0 if side_idx == 0 else 1.0
		var side_col_a: float = 0.0 if side_idx == 0 else 1.0
		var base_vert: int = verts.size()

		for i in range(WING_SEGS + 1):
			var u: float = float(i) / float(WING_SEGS)
			var z_base: float = lerpf(z_start, z_end, pow(u, 1.08))
			var hull_x: float = lerpf(bow_stem_x, B * shoulder_scale, pow(u, shoulder_exp))
			var wing_span: float = max_flare * (0.14 + 0.86 * pow(u, 0.68))
			var sin_u: float = sin(clampf(u, 0.0, 1.0) * PI)
			var h_env: float = (0.16 * (1.0 - u) + 0.92 * pow(maxf(sin_u, 0.0), 0.78)) * (1.0 - 0.52 * u * u)

			for j in range(WING_CROSS_PTS):
				var v: float = float(j) / float(WING_CROSS_PTS - 1)
				var x_out: float = 0.0
				var y_pt: float = 0.0
				var z_sweep: float = 0.0
				if j == 0:
					x_out = hull_x - B * 0.05
					y_pt = -0.10 * crest_h
					z_sweep = 0.0
				elif j == 1:
					x_out = hull_x + wing_span * 0.28
					y_pt = h_env * crest_h * 0.86
					z_sweep = wing_span * 0.16
				elif j == 2:
					x_out = hull_x + wing_span * 0.72
					y_pt = h_env * crest_h * 0.96
					z_sweep = wing_span * 0.42
				else:
					x_out = hull_x + wing_span * 1.18
					y_pt = -0.06 * crest_h
					z_sweep = wing_span * 0.76

				var vx: float = side_sign * x_out
				var vz: float = z_base + z_sweep
				verts.append(Vector3(vx, y_pt, vz))
				uvs.append(Vector2(v, (vz - _bow_z) * uv_z_scale))
				cols.append(Color(u, v, 1.0, side_col_a))

		for i in range(WING_SEGS):
			for j in range(WING_CROSS_PTS - 1):
				var v0: int = base_vert + i * WING_CROSS_PTS + j
				var v1: int = v0 + 1
				var v2: int = v0 + WING_CROSS_PTS
				var v3: int = v2 + 1
				indices.append(v0)
				indices.append(v1)
				indices.append(v2)
				indices.append(v1)
				indices.append(v3)
				indices.append(v2)

	# 2. Two hull-hugging waterline foam collar strips (Port = -1, Starboard = +1): 48 triangles total
	var col_z0: float = _bow_z + L * 0.14
	var col_z1: float = _bow_z + L * 0.88
	var col_mid_y: float = 0.22 if L > 30.0 else 0.12

	for side_idx in range(2):
		var side_sign: float = -1.0 if side_idx == 0 else 1.0
		var side_col_a: float = 0.0 if side_idx == 0 else 1.0
		var base_vert: int = verts.size()

		for i in range(COLLAR_SEGS + 1):
			var u: float = float(i) / float(COLLAR_SEGS)
			var z_pt: float = lerpf(col_z0, col_z1, u)
			var bow_taper: float = smoothstep(0.0, 0.28, u)
			var aft_taper: float = 1.0 - smoothstep(0.68, 1.0, u)
			var bow_f: float = lerpf(0.80 if _is_submarine else 0.68, 0.98, bow_taper)
			var aft_f: float = lerpf(0.68 if _is_submarine else 0.86, 0.98, aft_taper)
			var flank_x: float = B * minf(bow_f, aft_f)
			var collar_w: float = B * (0.28 + 0.34 * u)

			for j in range(COLLAR_CROSS_PTS):
				var v: float = float(j) / float(COLLAR_CROSS_PTS - 1)
				var x_out: float = 0.0
				var y_pt: float = 0.0
				if j == 0:
					x_out = flank_x - B * 0.06
					y_pt = 0.04
				elif j == 1:
					x_out = flank_x + collar_w * 0.42
					y_pt = col_mid_y
				else:
					x_out = flank_x + collar_w * 1.05
					y_pt = -0.04

				verts.append(Vector3(side_sign * x_out, y_pt, z_pt))
				uvs.append(Vector2(v, (z_pt - _bow_z) * uv_z_scale))
				cols.append(Color(u, v, 0.0, side_col_a))

		for i in range(COLLAR_SEGS):
			for j in range(COLLAR_CROSS_PTS - 1):
				var v0: int = base_vert + i * COLLAR_CROSS_PTS + j
				var v1: int = v0 + 1
				var v2: int = v0 + COLLAR_CROSS_PTS
				var v3: int = v2 + 1
				indices.append(v0)
				indices.append(v1)
				indices.append(v2)
				indices.append(v1)
				indices.append(v3)
				indices.append(v2)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	target_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	# Generous static AABB accounting for vertex-shader dynamic arch/flare & Gerstner wave profile
	var pad_x: float = B * 3.8 + 5.0
	var pad_y: float = maxf(crest_h * 2.8, 6.0)
	target_mesh.custom_aabb = AABB(
		Vector3(-pad_x, -6.5, z_start - 5.0),
		Vector3(pad_x * 2.0, pad_y + 12.0, (col_z1 - z_start) + 14.0)
	)


func _ensure_spray_particles_node() -> void:
	if _spray_color_ramp == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.14, 0.50, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.92),
			Color(1.0, 1.0, 1.0, 0.58),
			Color(1.0, 1.0, 1.0, 0.0),
		])
		_spray_color_ramp = GradientTexture1D.new()
		_spray_color_ramp.width = 32
		_spray_color_ramp.gradient = grad

	if _spray_scale_curve == null:
		var curve := Curve.new()
		curve.add_point(Vector2(0.0, 0.30))
		curve.add_point(Vector2(0.45, 0.78))
		curve.add_point(Vector2(1.0, 1.00))
		_spray_scale_curve = CurveTexture.new()
		_spray_scale_curve.width = 32
		_spray_scale_curve.curve = curve

	if _spray_pmat == null:
		_spray_pmat = ParticleProcessMaterial.new()
		_spray_pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		_spray_pmat.angle_min = -180.0
		_spray_pmat.angle_max = 180.0
		_spray_pmat.angular_velocity_min = -28.0
		_spray_pmat.angular_velocity_max = 28.0
		_spray_pmat.damping_min = 0.65
		_spray_pmat.damping_max = 1.45
		_spray_pmat.scale_min = 1.08
		_spray_pmat.scale_max = 2.38
		_spray_pmat.color = Color(1.0, 1.0, 1.0, 1.0)
		_spray_pmat.color_ramp = _spray_color_ramp
		_spray_pmat.scale_curve = _spray_scale_curve

	_spray_pmat.emission_box_extents = Vector3(
		maxf(_half_beam * 0.48, 0.55),
		0.28 * _spray_scale,
		maxf(_ship_length * 0.055, 0.55)
	)
	_spray_pmat.direction = Vector3(0.0, 0.86, 0.48).normalized()
	_spray_pmat.spread = 50.0
	_spray_pmat.initial_velocity_min = 5.5 * _vel_scale
	_spray_pmat.initial_velocity_max = 11.5 * _vel_scale
	_spray_pmat.gravity = Vector3(0.0, -(10.2 + _spray_scale * 1.8), 0.0)

	if _spray_mat == null:
		_spray_mat = StandardMaterial3D.new()
		_spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_spray_mat.billboard_keep_scale = true
		_spray_mat.particles_anim_h_frames = 1
		_spray_mat.particles_anim_v_frames = 1
		_spray_mat.particles_anim_loop = false
		_spray_mat.vertex_color_use_as_albedo = true
		_spray_mat.render_priority = 2
		_spray_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if _spray_tex != null:
		_spray_mat.albedo_texture = _spray_tex

	if _spray_quad == null:
		_spray_quad = QuadMesh.new()
	var quad_sz: float = clampf(1.12 * _spray_scale, 0.48, 1.85)
	_spray_quad.size = Vector2(quad_sz, quad_sz)
	_spray_quad.material = _spray_mat

	if _spray_particles == null:
		_spray_particles = GPUParticles3D.new()
		_spray_particles.name = "BowSlamSprayParticles"
		_spray_particles.local_coords = false
		_spray_particles.explosiveness = 0.22
		_spray_particles.randomness = 0.35
		_spray_particles.emitting = false
		_spray_particles.visible = false
		_spray_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_spray_particles)

	var p_amount: int = clampi(int(roundf(28.0 + _spray_scale * 11.0)), 24, 44)
	_spray_particles.position = Vector3(0.0, _waterline_y + 0.55 * _spray_scale, _bow_z + _ship_length * 0.06)
	_spray_particles.amount = p_amount
	_spray_particles.lifetime = _spray_lifetime
	_spray_particles.process_material = _spray_pmat
	_spray_particles.draw_pass_1 = _spray_quad
	_spray_particles.visibility_range_end = _spray_vis_dist
	var r_xy: float = maxf(24.0, 26.0 * _spray_scale)
	var z_aft: float = maxf(34.0, 42.0 * _spray_scale)
	_spray_particles.visibility_aabb = AABB(
		Vector3(-r_xy, -8.0, -r_xy * 0.6),
		Vector3(r_xy * 2.0, r_xy * 1.4 + 14.0, z_aft + r_xy * 0.6)
	)
