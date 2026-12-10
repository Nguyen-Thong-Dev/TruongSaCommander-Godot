extends CharacterBody3D
class_name PlayerCommander

## V10.0.0 Articulated 25-Bone Island Commander (`PlayerCommander.tscn`):
## - 25-bone Skeleton3D humanoid rig (`HumanoidRig.glb`) with crisp "military" gait (ToeL/R, ShoulderL/R, FingerGripL/R)
## - Smooth Crossfade Slerp across idle <-> walk <-> run <-> swim <-> steer <-> sit
## - Natural auto-blink & contextual face expressions (smile near family / alert on patrol, storm or SSCĐ)
## - Instant 4-outfit switching at 512x512:
##   0: ceremonial_white | 1: tactical_khaki | 2: marine_camo | 3: casual_island
## - Smooth wall-safe FPP <-> TPP SpringArm3D (auto-retracts cleanly indoors!)
## - Walk, Sprint, Jump, Military Salute (`F`), Sit/Tea pose, and seamless vehicle & interior handoff.

signal camera_mode_changed(is_tpp: bool)
signal commander_saluted(world_pos: Vector3)
signal swimming_changed(active: bool)

const OUTFIT_SPECS: Array[Dictionary] = [
	{
		# 0: ceremonial_white — Quân phục Lễ nghi Trắng K08
		"id": "ceremonial_white",
		"cache_key": "cmd_white",
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "ceremonial_white",
		"rank_code": "dai_ta",
		"gear": "officer_k08",
		"shirt": Color(0.96, 0.97, 0.99),
		"trousers": Color(0.08, 0.14, 0.26),
		"shoes": Color(0.08, 0.09, 0.11),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.94, 0.78, 0.22),
		"short_sleeves": false,
		"shorts": false,
		"hat": "peaked_cap",
		"hat_color": Color(0.96, 0.97, 0.99),
		"gait_style": "military",
	},
	{
		# 1: tactical_khaki — Quân phục Công tác Hải quân K82
		"id": "tactical_khaki",
		"cache_key": "cmd_k82_navy",
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "navy_k82",
		"rank_code": "dai_ta",
		"gear": "none",
		"shirt": Color(0.14, 0.24, 0.38),
		"trousers": Color(0.08, 0.14, 0.26),
		"shoes": Color(0.10, 0.10, 0.12),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.90, 0.76, 0.24),
		"short_sleeves": false,
		"shorts": false,
		"hat": "field_cap",
		"hat_color": Color(0.10, 0.18, 0.32),
		"gait_style": "military",
	},
	{
		# 2: marine_camo — Quân phục Dã chiến Rằn ri HQĐB K20
		"id": "marine_camo",
		"cache_key": "cmd_camo",
		"face_style": "male_tanned",
		"skin_tone": "tanned",
		"uniform_style": "marine_camo",
		"rank_code": "dai_ta",
		"gear": "marine_rig",
		"shirt": Color(0.24, 0.36, 0.20),
		"trousers": Color(0.20, 0.30, 0.17),
		"shoes": Color(0.13, 0.12, 0.10),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.32, 0.38, 0.22),
		"short_sleeves": false,
		"shorts": false,
		"hat": "helmet",
		"hat_color": Color(0.22, 0.32, 0.18),
		"gait_style": "military",
	},
	{
		# 3: casual_island — Thường phục Gia đình Áo Polo + Quần short
		"id": "casual_island",
		"cache_key": "cmd_casual",
		"face_style": "male_medium",
		"skin_tone": "medium",
		"uniform_style": "casual_polo",
		"gear": "none",
		"shirt": Color(0.24, 0.50, 0.78),
		"trousers": Color(0.72, 0.64, 0.48),
		"shoes": Color(0.92, 0.94, 0.96),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.14, 0.28, 0.52),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
		"hat_color": Color.WHITE,
		"gait_style": "military",
	},
]

const WALK_SPEED: float = 3.4
const SPRINT_SPEED: float = 6.8
const SWIM_SPEED: float = 2.6
const SWIM_SPRINT_SPEED: float = 4.0
const SWIM_ENTER_DEPTH: float = 1.05
const SWIM_EXIT_DEPTH: float = 0.80
const SWIM_FLOAT_OFFSET: float = 1.28
const FLOOR_COYOTE_GRACE_SEC: float = 0.25
const DECK_PROTECT_MIN_Y: float = 1.55

const STAMINA_SPRINT_START_MIN: float = 12.0
const STAMINA_SPRINT_RECOVER_MIN: float = 18.0
const STAMINA_SPRINT_EXHAUST_AT: float = 0.5
const STAMINA_SPRINT_DRAIN_LAND: float = 2.0
const STAMINA_SPRINT_DRAIN_SWIM: float = 2.4
const STAMINA_REGEN_DELAY_SEC: float = 1.5
const STAMINA_REGEN_IDLE_RATE: float = 4.0
const STAMINA_REGEN_WALK_RATE: float = 1.8
const SPRINT_FOV_BOOST_DEG: float = 5.5
const BASE_FOV_FPP: float = 72.0
const BASE_FOV_TPP: float = 68.0

const SWIM_PARAM_FOAM_TEX: StringName = &"u_foam_tex"
const SWIM_PARAM_TIME: StringName = &"u_time"
const SWIM_PARAM_SPEED_NORM: StringName = &"u_speed_norm"
const SWIM_PARAM_DAY_FACTOR: StringName = &"u_day_factor"
const SWIM_PARAM_SUN_COLOR: StringName = &"u_sun_color"
const SWIM_PARAM_HORIZON_COLOR: StringName = &"u_horizon_color"
const SWIM_PARAM_STORM_FACTOR: StringName = &"u_storm_factor"
const BLINK_DURATION_SEC: float = 0.14
const BLINK_INTERVAL_MIN: float = 3.2
const BLINK_INTERVAL_MAX: float = 6.5
const FAMILY_PROX_DIST_SQ: float = 7.0 * 7.0

@export var walk_speed: float = WALK_SPEED
@export var sprint_speed: float = SPRINT_SPEED
@export var jump_velocity: float = 5.4
@export var gravity: float = 16.0
@export var touch_look_sensitivity: float = 0.0048
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 68.0
@export var tpp_arm_length: float = 3.8
@export var respawn_position: Vector3 = Vector3(116.8, 2.95, -119.6)
@export var respawn_yaw_rad: float = 2.801

var is_third_person: bool = false
var is_sitting_chill: bool = false
var is_in_family_scene: bool = false
var is_chauffeur_passenger: bool = false
var is_inside_ship_hull: bool = false
var suppress_weather_hotkey_g: bool = false
var _is_active: bool = true
var _is_swimming: bool = false
var _pending_overboard_swim: bool = false
var _last_wave_y: float = 0.0
var _has_last_wave_y: bool = false
var _floor_coyote_timer: float = 0.0
var _deck_ray_query: PhysicsRayQueryParameters3D = null
var _swim_ripple_mesh: MeshInstance3D = null
var _swim_ripple_quad: QuadMesh = null
var _swim_ripple_shader: Shader = null
var _swim_ripple_mat: ShaderMaterial = null
var _swim_ripple_foam_tex: Texture2D = null
var _swim_ripple_t: float = 0.0
var _swim_speed_smooth: float = 0.0
var _splash_sfx_player: AudioStreamPlayer = null
var _wav_water_splash: AudioStreamWAV = null
var _base_cam_pivot_y: float = 1.62
var _virtual_move: Vector2 = Vector2.ZERO
var _jump_requested: bool = false
var _pitch_rad: float = -0.06
var _anim_phase: float = 0.0
var _emote_anim: String = ""
var _emote_timer: float = 0.0
var _sit_anim: String = "sit_chair"
var _sit_prop: String = "none"
var _sit_seat_height: float = 0.49
var _sit_steer_angle: float = 0.0
var _saved_tpp_before_sit: bool = false
var _family_scene_anim: String = "idle"
var _family_scene_prop: String = "none"
var _family_scene_seat_h: float = 0.47
var _pre_scene_tpp: bool = false
var _pre_scene_pos: Vector3 = Vector3.ZERO
var _pre_scene_yaw: float = 0.0
var _rig: Dictionary = {}
var _blink_rng_step: int = 18973
var _blink_timer: float = 3.8
var _blink_elapsed: float = -1.0
var _blink_value: float = 0.0
var _last_pushed_blink: float = -1.0
var _last_pushed_expr: int = -1
var _family_npc_refs: Array[IslandNPC] = []
var _family_cache_ready: bool = false
var _family_prox_accum: float = 0.0
var _near_family_cached: bool = false
var _rmb_looking: bool = false
var _step_dist_accum: float = 0.0
var _restore_tpp_after_sub: bool = false
var _touch_sprint_active: bool = false
var _is_sprinting_now: bool = false
var _sprint_exhausted: bool = false
var _time_since_sprint: float = STAMINA_REGEN_DELAY_SEC
var _has_sprint_action: bool = false
var _look_sens_mult: float = 1.0
var _binoculars_active: bool = false
var _bino_saved_tpp: bool = false
var _bino_saved_avatar_visible: bool = false
var _bino_saved_fov: float = BASE_FOV_FPP
var _bino_target_fov: float = 0.0

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _nav_obstacle: NavigationObstacle3D = get_node_or_null("PlayerNavObstacle") as NavigationObstacle3D
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _avatar_root: Node3D = $AvatarRoot


func _ready() -> void:
	add_to_group("player")
	_has_sprint_action = InputMap.has_action(&"sprint")
	# Jolt Physics Layer Architecture: Player (Layer 2) collides with World(1) + Vehicles(2) + NPCs(4/bit8)
	collision_layer = 2
	collision_mask = 1 | 2 | 8
	# Smooth beveled-curb & causeway-ramp traversal (V5.0 Wave 2)
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.25
	if _camera_pivot != null:
		_base_cam_pivot_y = _camera_pivot.position.y
	# Keep TPP camera SpringArm strictly on Layer 1 (World) so walking near NPCs never jitters the camera!
	if _spring_arm != null:
		_spring_arm.collision_mask = 1
	_deck_ray_query = PhysicsRayQueryParameters3D.new()
	_deck_ray_query.collision_mask = 1
	_deck_ray_query.hit_from_inside = false
	_build_swim_ripple_ring()
	_build_water_splash_audio()
	if _nav_obstacle == null:
		_nav_obstacle = NavigationObstacle3D.new()
		_nav_obstacle.name = "PlayerNavObstacle"
		add_child(_nav_obstacle)
	_nav_obstacle.radius = 0.55
	_nav_obstacle.height = 1.8
	_nav_obstacle.avoidance_enabled = true
	_nav_obstacle.affect_navigation_mesh = false
	rotation.y = respawn_yaw_rad
	_camera_pivot.rotation.x = _pitch_rad

	_rig = HumanoidRigHelper.build_character_rig(_avatar_root, true, "male_adult")
	if not _rig.is_empty():
		_rig["is_military"] = true
		_rig["gait_style"] = "military"
		_rig["is_indoors"] = false
		HumanoidRigHelper.set_gait_style(_rig, "military")

	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	if InteriorManager != null:
		if not InteriorManager.interior_entered.is_connected(_on_interior_entered_cam):
			InteriorManager.interior_entered.connect(_on_interior_entered_cam)
		if not InteriorManager.interior_exited.is_connected(_on_interior_exited_cam):
			InteriorManager.interior_exited.connect(_on_interior_exited_cam)
	apply_outfit(GameState.current_outfit)
	_apply_camera_mode(true)


func _exit_tree() -> void:
	if _binoculars_active:
		set_binoculars_view(false)
	if GameState != null and GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.disconnect(_on_outfit_changed)
	if InteriorManager != null:
		if InteriorManager.interior_entered.is_connected(_on_interior_entered_cam):
			InteriorManager.interior_entered.disconnect(_on_interior_entered_cam)
		if InteriorManager.interior_exited.is_connected(_on_interior_exited_cam):
			InteriorManager.interior_exited.disconnect(_on_interior_exited_cam)
	if _swim_ripple_mat != null:
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_FOAM_TEX, null)
		_swim_ripple_mat.shader = null
	if _swim_ripple_quad != null:
		_swim_ripple_quad.material = null
	if _swim_ripple_mesh != null and is_instance_valid(_swim_ripple_mesh):
		_swim_ripple_mesh.mesh = null
		_swim_ripple_mesh.material_override = null
		_swim_ripple_mesh.queue_free()
	_swim_ripple_mesh = null
	_swim_ripple_quad = null
	_swim_ripple_mat = null
	_swim_ripple_shader = null
	_swim_ripple_foam_tex = null
	if _splash_sfx_player != null and is_instance_valid(_splash_sfx_player):
		_splash_sfx_player.stop()
		_splash_sfx_player.stream = null
	_splash_sfx_player = null
	_wav_water_splash = null
	_deck_ray_query = null
	_family_npc_refs.clear()
	_family_cache_ready = false


func _build_swim_ripple_ring() -> void:
	# v7.5.0 Wave 2: 3-layer RGBA swim foam ring (1 DC, cast_shadow = OFF, 0 per-frame allocs, atmospheric day/night lit)
	_swim_ripple_shader = Shader.new()
	_swim_ripple_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float u_time = 0.0;
uniform float u_speed_norm : hint_range(0.0, 1.0) = 0.0;
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform vec3 u_horizon_color : source_color = vec3(0.48, 0.68, 0.84);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float outer_fade = 1.0 - smoothstep(0.68, 0.96, r);
	vec2 r_dir = (r > 0.001) ? (p / r) : vec2(1.0, 0.0);
	float ang = (r > 0.001) ? atan(p.y, p.x) : 0.0;

	float spd = clamp(u_speed_norm, 0.0, 1.0);
	float drift = u_time * (0.14 + spd * 0.22);
	mat2 rot_a = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	mat2 rot_b = mat2(vec2(0.588, 0.809), vec2(-0.809, 0.588));
	vec2 uv_a = (rot_a * p) * 0.72 - r_dir * (drift * 0.45) + vec2(u_time * 0.035, -u_time * 0.024);
	vec2 uv_b = (rot_b * p) * 1.18 - r_dir * (drift * 0.72) + vec2(-u_time * 0.028, u_time * 0.032);
	vec4 fa = texture(u_foam_tex, uv_a);
	vec4 fb = texture(u_foam_tex, uv_b);

	float foam_thick = clamp(fa.r * 0.58 + fb.r * 0.42, 0.0, 1.0);
	float foam_lace = clamp(fa.g * 0.56 + fb.g * 0.44, 0.0, 1.0);
	float foam_sub = clamp(fa.b * 0.60 + fb.b * 0.40, 0.0, 1.0);
	float foam_h = clamp(fa.a * 0.58 + fb.a * 0.42, 0.0, 1.0);

	float r_warp = r + (foam_lace - 0.5) * (0.075 + spd * 0.045) + sin(ang * 3.0 + u_time * 1.9) * 0.018;

	float cycle = u_time * (0.58 + spd * 0.48);
	float age1 = fract(cycle);
	float age2 = fract(cycle + 0.5);
	float rad1 = mix(0.18, 0.88, age1);
	float rad2 = mix(0.18, 0.88, age2);
	float env1 = smoothstep(0.0, 0.14, age1) * (1.0 - smoothstep(0.55, 1.0, age1));
	float env2 = smoothstep(0.0, 0.14, age2) * (1.0 - smoothstep(0.55, 1.0, age2));
	float d1 = (r_warp - rad1) * 11.5;
	float d2 = (r_warp - rad2) * 10.5;
	float ring1 = exp(-(d1 * d1)) * env1;
	float ring2 = exp(-(d2 * d2)) * env2;
	float ripple_rings = clamp(ring1 + ring2, 0.0, 1.0);

	float inner_collar = (1.0 - smoothstep(0.18, 0.52 + spd * 0.14, r_warp))
		* smoothstep(0.03, 0.14, r) * (0.48 + spd * 0.52);
	float activity = clamp(0.45 + spd * 0.55, 0.45, 1.0);
	float total_env = clamp((ripple_rings * (0.72 + spd * 0.38) + inner_collar * 0.85) * outer_fade, 0.0, 1.0);

	float sub_halo = (1.0 - smoothstep(0.24, 0.84, r_warp)) * outer_fade * (0.38 + spd * 0.42);
	float sub_mask = clamp(max(total_env * 0.95, sub_halo) * (0.35 + 0.65 * foam_sub), 0.0, 0.88);

	float erode_t = mix(0.76, 0.16, total_env);
	float lace_mask = clamp(smoothstep(erode_t, erode_t + 0.16, foam_lace) * smoothstep(0.06, 0.28, total_env) * 0.88, 0.0, 0.88);

	float core_env = clamp((inner_collar * 0.95 + ripple_rings * 0.65) * activity * outer_fade, 0.0, 1.0);
	float thick_mask = clamp(smoothstep(0.28, 0.82, core_env) * smoothstep(0.24, 0.74, foam_thick) * 0.88, 0.0, 0.88);

	float df = clamp(u_day_factor, 0.0, 1.0);
	float sf = clamp(u_storm_factor, 0.0, 1.0);
	vec3 sub_day = mix(vec3(0.045, 0.31, 0.34), vec3(0.11, 0.48, 0.49), 0.55);
	vec3 sub_day_lit = sub_day * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 sub_night = vec3(0.008, 0.028, 0.052);
	vec3 sub_col = mix(sub_night, sub_day_lit, df) * (1.0 - sf * 0.28);

	vec3 day_lit = mix(vec3(0.76, 0.78, 0.77), u_sun_color * 0.88 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 night_lit = vec3(0.036, 0.062, 0.112) + u_sun_color * 0.022;
	vec3 foam_lit = mix(night_lit, day_lit, df);

	vec3 day_shadow = mix(vec3(0.24, 0.34, 0.44), u_horizon_color * 0.72 + vec3(0.05, 0.08, 0.11), 0.42);
	vec3 night_shadow = vec3(0.012, 0.024, 0.048);
	vec3 foam_shadow = mix(night_shadow, day_shadow, df);

	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), sf * 0.48);

	float height_shade = clamp(0.62 + (foam_h - 0.45) * 0.45, 0.25, 1.08);
	vec3 lace_col = mix(foam_shadow, foam_lit, clamp(height_shade * 0.88 + 0.12, 0.0, 1.0)) * storm_tint;
	vec3 thick_col = mix(foam_shadow, foam_lit * 1.05, clamp(height_shade, 0.0, 1.0)) * storm_tint;

	vec3 col = sub_col;
	col = mix(col, lace_col, clamp(lace_mask * 0.88, 0.0, 1.0));
	col = mix(col, thick_col, clamp(thick_mask, 0.0, 1.0));

	float alpha = clamp(max(sub_mask * 0.56, max(lace_mask * 0.82, thick_mask * 0.92)), 0.0, 0.86);
	alpha *= mix(0.68, 1.0, df);
	ALBEDO = col;
	ALPHA = alpha;
}
"""
	_swim_ripple_foam_tex = WorldBuilderUtils.load_tex("ocean_foam.png")
	_swim_ripple_mat = ShaderMaterial.new()
	_swim_ripple_mat.shader = _swim_ripple_shader
	_swim_ripple_mat.render_priority = 1
	_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_FOAM_TEX, _swim_ripple_foam_tex)
	_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_TIME, 0.0)
	_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_SPEED_NORM, 0.0)
	if GameState != null:
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_DAY_FACTOR, GameState.day_factor)
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_SUN_COLOR, GameState.light_color)
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_HORIZON_COLOR, GameState.horizon_color)
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_STORM_FACTOR, GameState.storm_factor)

	_swim_ripple_quad = QuadMesh.new()
	_swim_ripple_quad.size = Vector2(3.4, 3.4)
	_swim_ripple_quad.material = _swim_ripple_mat

	_swim_ripple_mesh = MeshInstance3D.new()
	_swim_ripple_mesh.name = "SwimRippleRing"
	_swim_ripple_mesh.top_level = true
	_swim_ripple_mesh.mesh = _swim_ripple_quad
	_swim_ripple_mesh.rotation.x = -PI * 0.5
	_swim_ripple_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swim_ripple_mesh.visibility_range_end = 90.0
	_swim_ripple_mesh.visible = false
	add_child(_swim_ripple_mesh)


func _update_swim_ripple_ring(delta: float, wave_y: float, horiz_spd: float) -> void:
	if _swim_ripple_mesh == null or not is_instance_valid(_swim_ripple_mesh):
		return
	var dt := maxf(delta, 0.0)
	_swim_ripple_t = fmod(_swim_ripple_t + dt, 10000.0)
	var target_spd_norm := clampf(horiz_spd / SWIM_SPRINT_SPEED, 0.0, 1.0)
	if dt > 0.0:
		_swim_speed_smooth = lerpf(_swim_speed_smooth, target_spd_norm, clampf(dt * 6.0, 0.0, 1.0))
	else:
		_swim_speed_smooth = target_spd_norm

	var gp := global_position
	_swim_ripple_mesh.global_position = Vector3(gp.x, wave_y + 0.055, gp.z)
	if OceanPhysics != null:
		var wn := OceanPhysics.sample_wave_normal(gp.x, gp.z)
		var by := wn.cross(Vector3.RIGHT)
		if by.length_squared() < 0.0001:
			by = Vector3.FORWARD
		else:
			by = by.normalized()
		var bx := by.cross(wn).normalized()
		_swim_ripple_mesh.global_basis = Basis(bx, by, wn)

	if _swim_ripple_mat != null:
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_TIME, _swim_ripple_t)
		_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_SPEED_NORM, _swim_speed_smooth)
		if GameState != null:
			_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_DAY_FACTOR, GameState.day_factor)
			_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_SUN_COLOR, GameState.light_color)
			_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_HORIZON_COLOR, GameState.horizon_color)
			_swim_ripple_mat.set_shader_parameter(SWIM_PARAM_STORM_FACTOR, GameState.storm_factor)


func _build_water_splash_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sample_rate: int = 22050
	var dur: float = 0.44
	var n: int = int(dur * float(sample_rate))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1890707
	var lp_low := 0.0
	var lp_mid := 0.0
	for i in range(n):
		var t: float = float(i) / float(sample_rate)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_low += (w - lp_low) * 0.06
		lp_mid += (w - lp_mid) * 0.28
		var plunge_env: float = exp(-t * 14.0) * minf(t / 0.014, 1.0)
		var spray_env: float = exp(-t * 6.2) * minf(t / 0.032, 1.0)
		var thump: float = sin(TAU * (98.0 * exp(-t * 7.5) + 38.0) * t) * plunge_env * 0.52
		var wash: float = ((lp_mid - lp_low) * 0.72 + lp_low * 0.46) * spray_env * 0.85
		var sig: float = clampf(thump + wash, -0.92, 0.92)
		var v: int = clampi(int(roundf(sig * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	_wav_water_splash = AudioStreamWAV.new()
	_wav_water_splash.format = AudioStreamWAV.FORMAT_16_BITS
	_wav_water_splash.mix_rate = sample_rate
	_wav_water_splash.stereo = false
	_wav_water_splash.data = buf
	_splash_sfx_player = AudioStreamPlayer.new()
	_splash_sfx_player.name = "WaterSplashSfxPlayer"
	_splash_sfx_player.stream = _wav_water_splash
	_splash_sfx_player.volume_db = -7.5
	add_child(_splash_sfx_player)


func _play_water_splash_if_swimming() -> void:
	if not _is_active or not _is_swimming:
		return
	if InteriorManager != null and InteriorManager.is_inside_interior:
		return
	if AudioManager != null:
		if AudioManager.has_method("play_water_splash"):
			AudioManager.call("play_water_splash")
			return
		if AudioManager.has_method("play_splash"):
			AudioManager.call("play_splash")
			return
	if _splash_sfx_player != null and is_instance_valid(_splash_sfx_player) and _wav_water_splash != null:
		_splash_sfx_player.pitch_scale = randf_range(0.94, 1.06)
		_splash_sfx_player.play()


func prepare_overboard_swim() -> void:
	_pending_overboard_swim = true
	_floor_coyote_timer = 0.0


func _has_solid_deck_below() -> bool:
	if is_on_floor() and global_position.y >= 1.50:
		return true
	if global_position.y >= DECK_PROTECT_MIN_Y:
		if _floor_coyote_timer > 0.0:
			return true
		if _deck_ray_query != null:
			var w3d := get_world_3d()
			if w3d != null:
				var space := w3d.direct_space_state
				if space != null:
					_deck_ray_query.from = Vector3(global_position.x, global_position.y + 0.35, global_position.z)
					_deck_ray_query.to = Vector3(global_position.x, global_position.y - 2.40, global_position.z)
					var hit := space.intersect_ray(_deck_ray_query)
					if not hit.is_empty() and (hit["position"] as Vector3).y >= 1.45:
						return true
	return false


func is_swimming() -> bool:
	return _is_swimming


func _set_swimming(active: bool) -> void:
	if _is_swimming == active:
		return
	_is_swimming = active
	_swim_speed_smooth = 0.0
	if _swim_ripple_mesh != null:
		_swim_ripple_mesh.visible = active
		if active and OceanPhysics != null:
			_last_wave_y = OceanPhysics.sample_wave_height(global_position.x, global_position.z)
			_has_last_wave_y = true
			_update_swim_ripple_ring(0.0, _last_wave_y, 0.0)
	if not active:
		_has_last_wave_y = false
	if active:
		_floor_coyote_timer = 0.0
		if _binoculars_active:
			set_binoculars_view(false)
		_emote_anim = ""
		_emote_timer = 0.0
		if not _rig.is_empty():
			HumanoidRigHelper.set_hand_prop(_rig, "none")
		call_deferred("_play_water_splash_if_swimming")
	else:
		if _camera_pivot != null:
			_camera_pivot.position.y = _base_cam_pivot_y
			_camera_pivot.rotation.x = _pitch_rad
		if _camera != null and _spring_arm != null and _spring_arm.spring_length <= 0.001:
			_camera.position = Vector3.ZERO
	swimming_changed.emit(active)


func _on_interior_entered_cam(building_id: String, _room_node: Node3D, _slots: Array) -> void:
	if not _rig.is_empty():
		_rig["is_indoors"] = true
	if _binoculars_active:
		set_binoculars_view(false)
	_touch_sprint_active = false
	_is_sprinting_now = false
	_set_swimming(false)
	if building_id == "submarine_interior":
		_restore_tpp_after_sub = is_third_person
		if is_third_person:
			set_camera_mode(false)
	else:
		_apply_camera_mode(true)


func _on_interior_exited_cam(building_id: String) -> void:
	if not _rig.is_empty():
		_rig["is_indoors"] = false
	if building_id == "submarine_interior" and _restore_tpp_after_sub:
		_restore_tpp_after_sub = false
		set_camera_mode(true)
	else:
		_apply_camera_mode(false)


func _on_outfit_changed(outfit_idx: int, _outfit_name: String) -> void:
	apply_outfit(outfit_idx)


func apply_outfit(outfit_idx: int) -> void:
	if _rig.is_empty():
		return
	var idx := clampi(outfit_idx, 0, OUTFIT_SPECS.size() - 1)
	HumanoidRigHelper.apply_appearance(_rig, OUTFIT_SPECS[idx])
	_rig["is_military"] = true
	_rig["gait_style"] = "military"
	HumanoidRigHelper.set_gait_style(_rig, "military")
	_last_pushed_blink = -1.0
	_last_pushed_expr = -1


func set_steer_angle(angle_rad: float) -> void:
	_sit_steer_angle = clampf(angle_rad, -0.75, 0.75)


func apply_outfit_by_id(outfit_id: String) -> void:
	for i in range(OUTFIT_SPECS.size()):
		if str(OUTFIT_SPECS[i]["id"]) == outfit_id:
			GameState.set_outfit(i)
			return
	GameState.set_outfit(0)


func trigger_salute() -> void:
	if not _is_active or _is_swimming or is_sitting_chill or is_in_family_scene or _binoculars_active:
		return
	_emote_anim = "salute"
	_emote_timer = 1.9
	HumanoidRigHelper.set_hand_prop(_rig, "none")
	commander_saluted.emit(global_position)
	var tree := get_tree()
	if tree != null:
		tree.call_group("island_npcs", "on_commander_salute", global_position, 18.0)


func start_sit_tea(duration_sec: float = 4.5) -> void:
	_emote_anim = "drink_tea"
	_emote_timer = duration_sec
	_apply_handheld_prop("tea_cup")


func enter_sit_chill(
	seat_pos: Vector3,
	seat_yaw: float,
	seat_height: float = 0.49,
	anim_name: String = "sit_chair",
	prop_name: String = "none"
) -> void:
	if _binoculars_active:
		set_binoculars_view(false)
	_set_swimming(false)
	is_sitting_chill = true
	_sit_anim = anim_name if not anim_name.is_empty() else "sit_chair"
	_sit_prop = prop_name if not prop_name.is_empty() else "none"
	_sit_seat_height = seat_height if seat_height > 0.05 else 0.49
	_saved_tpp_before_sit = is_third_person

	_virtual_move = Vector2.ZERO
	_touch_sprint_active = false
	_is_sprinting_now = false
	_jump_requested = false
	_rmb_looking = false
	_emote_anim = ""
	_emote_timer = 0.0
	velocity = Vector3.ZERO
	GameState.release_mouse_capture()

	global_position = seat_pos
	rotation = Vector3(0.0, seat_yaw, 0.0)
	visible = true
	if _collision_shape != null:
		_collision_shape.disabled = true
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if _avatar_root != null:
		_avatar_root.visible = true
		_avatar_root.rotation = Vector3.ZERO
	if _camera != null:
		_camera.current = false

	_apply_handheld_prop(_sit_prop)
	if not _rig.is_empty():
		var eff_seat_h := _get_scale_compensated_seat_height(_sit_seat_height)
		HumanoidRigHelper.apply_pose(_rig, _sit_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, _sit_steer_angle, eff_seat_h, 0.016)
		_update_commander_face_expression(0.016, _sit_anim)


func exit_sit_chill(stand_pos: Vector3, stand_yaw: float = NAN) -> void:
	is_sitting_chill = false
	_sit_anim = "sit_chair"
	_sit_prop = "none"
	_sit_steer_angle = 0.0
	_apply_handheld_prop("none")

	global_position = stand_pos
	velocity = Vector3.ZERO
	if not is_nan(stand_yaw):
		rotation.y = stand_yaw
	if _collision_shape != null:
		_collision_shape.disabled = not _is_active
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = _is_active and not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if not _rig.is_empty():
		HumanoidRigHelper.apply_pose(_rig, "idle", _anim_phase, 1.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.46, 0.016)

	is_third_person = _saved_tpp_before_sit
	_apply_camera_mode(true)
	if _is_active and _camera != null:
		_camera.current = true
		_camera.make_current()


func get_sit_chill_state() -> Dictionary:
	return {
		"sitting": is_sitting_chill,
		"anim": _sit_anim,
		"prop": _sit_prop,
		"seat_height": _sit_seat_height,
	}


func enter_family_scene(
	world_pos: Vector3,
	yaw: float,
	pose_name: String,
	prop_name: String = "",
	seat_h: float = 0.47
) -> void:
	if _binoculars_active:
		set_binoculars_view(false)
	_set_swimming(false)
	if is_sitting_chill:
		is_sitting_chill = false
	if not is_in_family_scene:
		_pre_scene_tpp = is_third_person
		_pre_scene_pos = global_position
		_pre_scene_yaw = rotation.y
	is_in_family_scene = true
	_family_scene_anim = pose_name if not pose_name.is_empty() else "idle"
	_family_scene_prop = prop_name if not prop_name.is_empty() else "none"
	_family_scene_seat_h = seat_h if seat_h > 0.05 else 0.47

	_virtual_move = Vector2.ZERO
	_touch_sprint_active = false
	_is_sprinting_now = false
	_jump_requested = false
	_rmb_looking = false
	_emote_anim = ""
	_emote_timer = 0.0
	velocity = Vector3.ZERO
	GameState.release_mouse_capture()

	global_position = world_pos
	rotation = Vector3(0.0, yaw, 0.0)
	visible = true
	if _collision_shape != null:
		_collision_shape.disabled = true
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = false
		_nav_obstacle.velocity = Vector3.ZERO
	if _avatar_root != null:
		_avatar_root.visible = true
		_avatar_root.rotation = Vector3.ZERO
	if _camera != null:
		_camera.current = false

	_apply_handheld_prop(_family_scene_prop)
	if _family_scene_anim == "handshake_giver" or _family_scene_anim == "handshake_bow_seated":
		_anim_phase = 0.0
	if not _rig.is_empty():
		var eff_scene_h := _get_scale_compensated_seat_height(_family_scene_seat_h)
		HumanoidRigHelper.apply_pose(_rig, _family_scene_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, eff_scene_h, 0.016)
		_last_pushed_expr = -1
		_update_commander_face_expression(0.016, _family_scene_anim)


func set_family_scene_pose(pose_name: String, prop_name: String = "") -> void:
	_family_scene_anim = pose_name if not pose_name.is_empty() else "idle"
	_family_scene_prop = prop_name if not prop_name.is_empty() else "none"
	if _avatar_root != null:
		_avatar_root.visible = true
		_avatar_root.rotation = Vector3.ZERO
	_apply_handheld_prop(_family_scene_prop)
	if _family_scene_anim == "handshake_giver" or _family_scene_anim == "handshake_bow_seated":
		_anim_phase = 0.0
	if not _rig.is_empty():
		var eff_scene_h := _get_scale_compensated_seat_height(_family_scene_seat_h)
		HumanoidRigHelper.apply_pose(_rig, _family_scene_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, eff_scene_h, 0.016)
		_last_pushed_expr = -1
		_update_commander_face_expression(0.016, _family_scene_anim)


func update_family_scene_pose(pose_name: String, prop_name: String = "") -> void:
	set_family_scene_pose(pose_name, prop_name)


func exit_family_scene(return_pos: Vector3 = Vector3.INF, return_yaw: float = NAN) -> void:
	if not is_in_family_scene:
		return
	is_in_family_scene = false
	_family_scene_anim = "idle"
	_family_scene_prop = "none"
	_apply_handheld_prop("none")

	if return_pos.is_finite():
		global_position = return_pos
	else:
		global_position = _pre_scene_pos
	velocity = Vector3.ZERO
	if not is_nan(return_yaw):
		rotation.y = return_yaw
	else:
		rotation.y = _pre_scene_yaw

	if _collision_shape != null:
		_collision_shape.disabled = not _is_active
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = _is_active and not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if not _rig.is_empty():
		HumanoidRigHelper.apply_pose(_rig, "idle", _anim_phase, 1.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.46, 0.016)
		_last_pushed_expr = -1
		_update_commander_face_expression(0.016, "idle")

	is_third_person = _pre_scene_tpp
	_apply_camera_mode(true)
	if _is_active and _camera != null:
		_camera.current = true
		_camera.make_current()


func set_chauffeur_passenger_state(active: bool) -> void:
	is_chauffeur_passenger = active
	if active:
		set_player_active(false)
		is_chauffeur_passenger = true


func is_in_chauffeur_mode() -> bool:
	return is_chauffeur_passenger


func _get_scale_compensated_seat_height(world_seat_h: float) -> float:
	var scale_y := _avatar_root.scale.y if _avatar_root != null else 1.0
	return world_seat_h / maxf(scale_y, 0.5)


func _apply_handheld_prop(prop_name: String) -> void:
	if _rig.is_empty():
		return
	HumanoidRigHelper.set_prop(_rig, prop_name)


func set_player_active(active: bool) -> void:
	if not active and _binoculars_active:
		set_binoculars_view(false)
	_is_active = active
	if active:
		is_chauffeur_passenger = false
	if is_sitting_chill and not active:
		is_sitting_chill = false
		_apply_handheld_prop("none")
	if is_in_family_scene and not active:
		is_in_family_scene = false
		_family_scene_anim = "idle"
		_family_scene_prop = "none"
		_apply_handheld_prop("none")
	_virtual_move = Vector2.ZERO
	_touch_sprint_active = false
	_is_sprinting_now = false
	_jump_requested = false
	_rmb_looking = false
	_step_dist_accum = 0.0
	_emote_anim = ""
	_emote_timer = 0.0
	velocity = Vector3.ZERO
	visible = active
	set_physics_process(active)
	set_process(active)
	_has_last_wave_y = false
	if not active:
		_pending_overboard_swim = false
		_set_swimming(false)
		GameState.release_mouse_capture()
	if _collision_shape != null:
		_collision_shape.disabled = not active
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = active and not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if _camera != null:
		_camera.current = active
		if active:
			_camera.make_current()
	if active:
		_apply_camera_mode(true)
		if _pending_overboard_swim:
			_pending_overboard_swim = false
			var in_int := InteriorManager != null and InteriorManager.is_inside_interior
			if not in_int and not is_inside_ship_hull:
				_set_swimming(true)
				velocity = Vector3(0.0, -1.2, 0.0)
				if OceanPhysics != null:
					var wy := OceanPhysics.sample_wave_height(global_position.x, global_position.z)
					_last_wave_y = wy
					_has_last_wave_y = true
					if _camera_pivot != null:
						_camera_pivot.position.y = maxf(_base_cam_pivot_y, (wy + 0.34) - global_position.y)
					_clamp_swim_tpp_camera(wy)


func is_player_active() -> bool:
	return _is_active


func set_virtual_move(move_vec: Vector2) -> void:
	if not _is_active or is_sitting_chill or is_in_family_scene or _binoculars_active:
		_virtual_move = Vector2.ZERO
		return
	_virtual_move = move_vec.limit_length(1.0)


func set_touch_sprint(active: bool) -> void:
	_touch_sprint_active = active and _is_active and not is_sitting_chill and not is_in_family_scene and not _binoculars_active


func is_sprinting() -> bool:
	return _is_sprinting_now


func set_look_sensitivity_mult(mult: float) -> void:
	_look_sens_mult = clampf(mult, 0.05, 2.0)


func get_look_sensitivity_mult() -> float:
	return _look_sens_mult


func get_binoculars_camera() -> Camera3D:
	return _camera


func is_binoculars_active() -> bool:
	return _binoculars_active


func set_binoculars_view(active: bool, target_fov: float = 0.0) -> void:
	if active:
		var had_rmb := _rmb_looking
		_rmb_looking = false
		if had_rmb or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if GameState != null:
				GameState.release_mouse_capture()
		if not _binoculars_active:
			_bino_saved_tpp = is_third_person
			_bino_saved_avatar_visible = (_avatar_root.visible if _avatar_root != null else false)
			_bino_saved_fov = _get_base_camera_fov()
			_binoculars_active = true
			_virtual_move = Vector2.ZERO
			_touch_sprint_active = false
			_is_sprinting_now = false
			_jump_requested = false
			is_third_person = false
			if _avatar_root != null:
				_avatar_root.visible = false
			if _spring_arm != null:
				_spring_arm.spring_length = 0.0
			if _camera != null:
				_camera.position = Vector3.ZERO
		_bino_target_fov = target_fov
		if target_fov > 1.0 and _camera != null:
			_camera.fov = target_fov
	else:
		_rmb_looking = false
		if not _binoculars_active:
			return
		_binoculars_active = false
		_bino_target_fov = 0.0
		_look_sens_mult = 1.0
		is_third_person = _bino_saved_tpp
		if _avatar_root != null:
			_avatar_root.visible = _bino_saved_avatar_visible or is_third_person or is_sitting_chill or is_in_family_scene
		if _spring_arm != null:
			_spring_arm.spring_length = _desired_spring_length()
			if _spring_arm.spring_length <= 0.001 and _camera != null:
				_camera.position = Vector3.ZERO
		if _camera != null:
			_camera.fov = _bino_saved_fov if _bino_saved_fov > 1.0 else _get_base_camera_fov()


func apply_look_delta(delta_px: Vector2) -> void:
	if not _is_active or is_sitting_chill or is_in_family_scene:
		return
	var eff_sens: float = touch_look_sensitivity * _look_sens_mult
	rotate_y(-delta_px.x * eff_sens)
	_pitch_rad = clampf(
		_pitch_rad - delta_px.y * eff_sens,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_camera_pivot.rotation.x = _pitch_rad
	if _is_swimming:
		if not _has_last_wave_y and OceanPhysics != null:
			_last_wave_y = OceanPhysics.sample_wave_height(global_position.x, global_position.z)
			_has_last_wave_y = true
		_clamp_swim_tpp_camera(_last_wave_y)


func apply_binoculars_look_delta(delta_px: Vector2, sens_mult: float = 1.0) -> void:
	if not _is_active or is_sitting_chill or is_in_family_scene:
		return
	var eff_sens: float = touch_look_sensitivity * clampf(sens_mult, 0.05, 2.0)
	rotate_y(-delta_px.x * eff_sens)
	_pitch_rad = clampf(
		_pitch_rad - delta_px.y * eff_sens,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	if _camera_pivot != null:
		_camera_pivot.rotation.x = _pitch_rad
	if _is_swimming:
		if not _has_last_wave_y and OceanPhysics != null:
			_last_wave_y = OceanPhysics.sample_wave_height(global_position.x, global_position.z)
			_has_last_wave_y = true
		_clamp_swim_tpp_camera(_last_wave_y)


func request_jump() -> void:
	if _is_active and not is_sitting_chill and not is_in_family_scene and not _binoculars_active:
		_jump_requested = true


func toggle_camera_mode() -> bool:
	if _binoculars_active:
		return is_third_person
	return set_camera_mode(not is_third_person)


func set_camera_mode(third_person: bool) -> bool:
	if _binoculars_active:
		_bino_saved_tpp = third_person
		return is_third_person
	if is_third_person == third_person:
		_apply_camera_mode(false)
		return is_third_person
	is_third_person = third_person
	_apply_camera_mode(false)
	camera_mode_changed.emit(is_third_person)
	return is_third_person


func teleport_to(world_pos: Vector3, yaw_rad: float = NAN) -> void:
	_pending_overboard_swim = false
	_set_swimming(false)
	global_position = world_pos
	velocity = Vector3.ZERO
	_emote_anim = ""
	_emote_timer = 0.0
	if not is_nan(yaw_rad):
		rotation.y = yaw_rad
	_pitch_rad = -0.06
	if _camera_pivot != null:
		_camera_pivot.rotation.x = _pitch_rad


func reset_to_pier() -> void:
	is_inside_ship_hull = false
	teleport_to(respawn_position, respawn_yaw_rad)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active or is_sitting_chill or is_in_family_scene or _binoculars_active or GameState.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.device != InputEvent.DEVICE_ID_EMULATION:
			_rmb_looking = mb.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mb.pressed else Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _rmb_looking or (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			apply_look_delta(mm.relative * GameState.touch_sensitivity)


func _unhandled_key_input(event: InputEvent) -> void:
	if GameState.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			GameState.advance_time_hours(2.0)
		elif event.keycode == KEY_Y:
			GameState.cycle_time_speed()
		elif event.keycode == KEY_G:
			if not suppress_weather_hotkey_g and not is_sitting_chill and not is_in_family_scene and not is_chauffeur_passenger:
				GameState.cycle_weather()
		elif _is_active and not is_sitting_chill and not is_in_family_scene and not _binoculars_active:
			if event.keycode == KEY_V:
				toggle_camera_mode()
			elif event.keycode == KEY_F:
				trigger_salute()
			elif event.keycode == KEY_R:
				if not InteriorManager.is_inside_interior:
					reset_to_pier()


func _get_base_camera_fov() -> float:
	return BASE_FOV_TPP if is_third_person else BASE_FOV_FPP


func _apply_camera_mode(immediate: bool) -> void:
	if _binoculars_active:
		if _avatar_root != null:
			_avatar_root.visible = false
		if _spring_arm != null:
			_spring_arm.spring_length = 0.0
		return
	if _avatar_root != null:
		_avatar_root.visible = is_third_person or is_sitting_chill or is_in_family_scene
	if _spring_arm != null and immediate:
		var target_arm := _desired_spring_length()
		_spring_arm.spring_length = target_arm
		if target_arm <= 0.001 and _camera != null:
			_camera.position = Vector3.ZERO
	if _camera != null:
		_camera.fov = _get_base_camera_fov()


func _desired_spring_length() -> float:
	if _binoculars_active or not is_third_person:
		return 0.0
	if InteriorManager.is_indoors:
		if InteriorManager.current_building_id == "submarine_interior":
			return 0.0
		if InteriorManager.current_building_id == "hq179_interior":
			return 0.95
		return 1.35
	return tpp_arm_length


func _physics_process(delta: float) -> void:
	if is_in_family_scene:
		velocity = Vector3.ZERO
		if _nav_obstacle != null:
			_nav_obstacle.velocity = Vector3.ZERO
		if _avatar_root != null:
			if not _avatar_root.visible:
				_avatar_root.visible = true
			_avatar_root.rotation.y = 0.0
		if not _rig.is_empty():
			var hs_rate: float = 1.35 if (_family_scene_anim == "handshake_giver" or _family_scene_anim == "handshake_bow_seated") else 1.0
			_anim_phase += delta * hs_rate
			var eff_scene_h := _get_scale_compensated_seat_height(_family_scene_seat_h)
			HumanoidRigHelper.apply_pose(
				_rig,
				_family_scene_anim,
				_anim_phase,
				1.0,
				clampf(delta * 12.0, 0.0, 1.0),
				0.0,
				0.0,
				0.0,
				0.0,
				eff_scene_h,
				delta
			)
			_update_commander_face_expression(delta, _family_scene_anim)
		return

	if is_sitting_chill:
		velocity = Vector3.ZERO
		if _nav_obstacle != null:
			_nav_obstacle.velocity = Vector3.ZERO
		if _avatar_root != null:
			if not _avatar_root.visible:
				_avatar_root.visible = true
			_avatar_root.rotation.y = 0.0
		if not _rig.is_empty():
			_anim_phase += delta * 1.55
			var eff_seat_h := _get_scale_compensated_seat_height(_sit_seat_height)
			HumanoidRigHelper.apply_pose(
				_rig,
				_sit_anim,
				_anim_phase,
				1.0,
				clampf(delta * 12.0, 0.0, 1.0),
				0.0,
				0.0,
				0.0,
				_sit_steer_angle,
				eff_seat_h,
				delta
			)
			_refresh_family_proximity(delta)
			_update_commander_face_expression(delta, _sit_anim)
		return

	var in_interior := InteriorManager != null and InteriorManager.is_inside_interior
	if not _is_swimming:
		if is_on_floor() and global_position.y >= 1.50:
			_floor_coyote_timer = FLOOR_COYOTE_GRACE_SEC
		else:
			_floor_coyote_timer = maxf(0.0, _floor_coyote_timer - delta)
	var blocked := GameState.is_gameplay_input_blocked()
	if blocked:
		_is_sprinting_now = false
		if _camera != null and not _binoculars_active:
			var base_b_fov: float = _get_base_camera_fov()
			if absf(_camera.fov - base_b_fov) > 0.02:
				_camera.fov = lerpf(_camera.fov, base_b_fov, clampf(delta * 8.0, 0.0, 1.0))
			else:
				_camera.fov = base_b_fov
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		_jump_requested = false
		if not in_interior and not is_inside_ship_hull and OceanPhysics != null:
			var b_wave_y := OceanPhysics.sample_wave_height(global_position.x, global_position.z)
			_last_wave_y = b_wave_y
			_has_last_wave_y = true
			var b_submerge := b_wave_y - global_position.y
			var b_on_solid_deck := _has_solid_deck_below()
			if not _is_swimming and not b_on_solid_deck and not is_on_floor():
				if b_submerge >= SWIM_EXIT_DEPTH or (b_submerge >= 0.0 and OceanPhysics.sample_seabed_depth(global_position.x, global_position.z) >= 1.5):
					_set_swimming(true)
			if _is_swimming:
				var target_y := b_wave_y - SWIM_FLOAT_OFFSET
				velocity = Vector3(0.0, clampf((target_y - global_position.y) * 10.0, -9.5, 9.5), 0.0)
				move_and_slide()
				velocity = Vector3.ZERO
				if _camera_pivot != null:
					var min_pivot_y := (b_wave_y + 0.34) - global_position.y
					var want_pivot_y := maxf(_base_cam_pivot_y, min_pivot_y)
					_camera_pivot.position.y = lerpf(_camera_pivot.position.y, want_pivot_y, clampf(delta * 12.0, 0.0, 1.0))
				_clamp_swim_tpp_camera(b_wave_y)
				_update_swim_ripple_ring(delta, b_wave_y, 0.0)
				if is_third_person and not _rig.is_empty():
					_anim_phase += delta * 2.2
					HumanoidRigHelper.apply_pose(_rig, "swim_tread", _anim_phase, 1.0, clampf(delta * 12.0, 0.0, 1.0), 0.0, 0.0, 0.0, 0.0, 0.46, delta)
					_update_commander_face_expression(delta, "swim_tread")
				if _nav_obstacle != null:
					_nav_obstacle.velocity = Vector3.ZERO
				return
		elif is_inside_ship_hull and _is_swimming:
			_set_swimming(false)
		if not is_on_floor():
			velocity.y -= gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
		move_and_slide()
		if _nav_obstacle != null:
			_nav_obstacle.velocity = Vector3.ZERO
		return

	# Live Ocean Wave Swimming Detection (outdoors only — interiors live at Y = -180.0 and dry warship hulls below waterline!)
	var wave_y := 0.0
	var submerge_depth := -10.0
	if not in_interior and not is_inside_ship_hull and OceanPhysics != null:
		wave_y = OceanPhysics.sample_wave_height(global_position.x, global_position.z)
		_last_wave_y = wave_y
		_has_last_wave_y = true
		submerge_depth = wave_y - global_position.y
		var on_solid_pier := is_on_floor() and global_position.y >= 2.50
		var on_solid_deck := _has_solid_deck_below()
		if not _is_swimming and not on_solid_deck and submerge_depth >= SWIM_ENTER_DEPTH:
			_set_swimming(true)
			velocity.y = maxf(velocity.y * 0.35, -2.4)
		elif _is_swimming and (on_solid_pier or (is_on_floor() and submerge_depth < SWIM_EXIT_DEPTH)):
			_set_swimming(false)
	elif _is_swimming:
		_set_swimming(false)

	var input_vec := Vector2.ZERO
	if not _binoculars_active:
		var kb_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var kb_y := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
			- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		var kb_active := absf(kb_x) > 0.01 or absf(kb_y) > 0.01
		input_vec = Vector2(kb_x, kb_y).limit_length(1.0) if kb_active else _virtual_move

		if Input.is_key_pressed(KEY_Q):
			rotate_y(1.8 * delta)
		elif Input.is_key_pressed(KEY_E) and not GameState.has_interact_prompt:
			rotate_y(-1.8 * delta)

	# Strictly separate Walk/Sprint on land vs Swim/Swim-Sprint in water with hysteresis latch
	var shift_pressed: bool = Input.is_key_pressed(KEY_SHIFT) or (_has_sprint_action and Input.is_action_pressed(&"sprint"))
	var is_moving_input: bool = input_vec.length_squared() > 0.01
	var wants_sprint: bool = is_moving_input and (not _binoculars_active) and (shift_pressed or _touch_sprint_active)
	var cur_stamina: float = GameState.stamina if GameState != null else 100.0
	if _sprint_exhausted and cur_stamina >= STAMINA_SPRINT_RECOVER_MIN:
		_sprint_exhausted = false
	var is_sprinting_now: bool = false
	if wants_sprint and not _sprint_exhausted:
		if _is_sprinting_now:
			if cur_stamina <= STAMINA_SPRINT_EXHAUST_AT:
				_sprint_exhausted = true
			else:
				is_sprinting_now = true
		elif cur_stamina >= STAMINA_SPRINT_START_MIN:
			is_sprinting_now = true
	_is_sprinting_now = is_sprinting_now
	var speed_mult := 1.15 if GameState.buff_timer > 0.0 else 1.0
	var target_speed := 0.0
	if _is_swimming:
		# Buoyant spring-damper floating along live Gerstner waves (eyes stay ~0.30m above 14m Force-12 crests!)
		var target_y := wave_y - SWIM_FLOAT_OFFSET
		var dy := target_y - global_position.y
		velocity.y += (dy * 18.0 - velocity.y * 6.8) * delta
		velocity.y = clampf(velocity.y, -9.5, 9.5)
		# [C2] Smooth ramp-climb assist so swimming onto submerged DK1/shore ramps glides straight onto dry stairs!
		if is_on_floor() and submerge_depth < 1.38 and velocity.y < -0.6:
			velocity.y = -0.6
		var wants_climb := (not _binoculars_active) and (_jump_requested or Input.is_key_pressed(KEY_SPACE))
		if wants_climb and is_on_floor() and submerge_depth < 1.35:
			velocity.y = 3.6
		_jump_requested = false
		target_speed = (SWIM_SPRINT_SPEED if is_sprinting_now else SWIM_SPEED) * speed_mult
	else:
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			var wants_jump := (not _binoculars_active) and (_jump_requested or Input.is_key_pressed(KEY_SPACE))
			if wants_jump:
				velocity.y = jump_velocity
				_emote_anim = ""
				_emote_timer = 0.0
		_jump_requested = false
		target_speed = (sprint_speed if is_sprinting_now else walk_speed) * speed_mult

	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	var accel_xz := 11.0 if _is_swimming else 28.0
	var decel_xz := 7.5 if _is_swimming else 24.0
	if move_dir.length_squared() > 0.0001:
		var strength := clampf(input_vec.length(), 0.0, 1.0)
		move_dir = move_dir.normalized() * (target_speed * strength)
		velocity.x = move_toward(velocity.x, move_dir.x, accel_xz * delta)
		velocity.z = move_toward(velocity.z, move_dir.z, accel_xz * delta)
		if _emote_anim == "drink_tea":
			_emote_anim = ""
			_emote_timer = 0.0
			HumanoidRigHelper.set_hand_prop(_rig, "none")
		if is_sprinting_now:
			_time_since_sprint = 0.0
			var drain_rate: float = STAMINA_SPRINT_DRAIN_SWIM if _is_swimming else STAMINA_SPRINT_DRAIN_LAND
			var next_stam: float = GameState.add_stamina(-drain_rate * delta)
			if next_stam <= STAMINA_SPRINT_EXHAUST_AT:
				_sprint_exhausted = true
				_is_sprinting_now = false
				is_sprinting_now = false
	else:
		_is_sprinting_now = false
		is_sprinting_now = false
		velocity.x = move_toward(velocity.x, 0.0, decel_xz * delta)
		velocity.z = move_toward(velocity.z, 0.0, decel_xz * delta)

	move_and_slide()
	if _nav_obstacle != null:
		var obs_active := _is_active and not in_interior
		if _nav_obstacle.avoidance_enabled != obs_active:
			_nav_obstacle.avoidance_enabled = obs_active
		if obs_active:
			var real_v := get_real_velocity()
			_nav_obstacle.velocity = Vector3(real_v.x, 0.0, real_v.z)

	var horiz_spd := Vector2(velocity.x, velocity.z).length()

	# Passive stamina regeneration after 1.5s without sprinting (ONLY on land/deck, NEVER while swimming!)
	if not _is_sprinting_now:
		if _is_swimming:
			_time_since_sprint = 0.0
		else:
			_time_since_sprint = minf(_time_since_sprint + delta, 10.0)
			if _time_since_sprint >= STAMINA_REGEN_DELAY_SEC and GameState != null and GameState.stamina < 100.0:
				var regen_rate: float = STAMINA_REGEN_WALK_RATE if horiz_spd > 0.35 else STAMINA_REGEN_IDLE_RATE
				GameState.add_stamina(regen_rate * delta)

	# Smooth FOV lerp +5.5 deg while sprinting (yields 100% whenever Binoculars are active!)
	if _camera != null and not _binoculars_active:
		var base_fov: float = _get_base_camera_fov()
		var target_fov: float = base_fov + (SPRINT_FOV_BOOST_DEG if (_is_sprinting_now and not _is_swimming and horiz_spd > 4.2) else 0.0)
		if absf(_camera.fov - target_fov) > 0.02:
			_camera.fov = lerpf(_camera.fov, target_fov, clampf(delta * 8.0, 0.0, 1.0))
		else:
			_camera.fov = target_fov

	# Keep FPP & TPP camera smoothly above wave crests + animate lightweight water-ripple ring while swimming!
	if _is_swimming:
		if _camera_pivot != null:
			var min_pivot_y := (wave_y + 0.34) - global_position.y
			var want_pivot_y := maxf(_base_cam_pivot_y, min_pivot_y)
			_camera_pivot.position.y = lerpf(_camera_pivot.position.y, want_pivot_y, clampf(delta * 12.0, 0.0, 1.0))
		_clamp_swim_tpp_camera(wave_y)
		_update_swim_ripple_ring(delta, wave_y, horiz_spd)
		_step_dist_accum = 0.0
	else:
		if _camera != null:
			if _spring_arm != null and _spring_arm.spring_length <= 0.001:
				if _camera.position != Vector3.ZERO:
					_camera.position = Vector3.ZERO
			elif _camera.position.x != 0.0 or _camera.position.y != 0.0:
				_camera.position.x = 0.0
				_camera.position.y = 0.0
		if _camera_pivot != null and absf(_camera_pivot.position.y - _base_cam_pivot_y) > 0.002:
			_camera_pivot.position.y = lerpf(_camera_pivot.position.y, _base_cam_pivot_y, clampf(delta * 10.0, 0.0, 1.0))
		# Footstep cadence audio (grass / concrete / wood)
		if is_on_floor() and horiz_spd > 0.65:
			_step_dist_accum += horiz_spd * delta
			var stride_m := 2.35 if _is_sprinting_now else 1.75
			if _step_dist_accum >= stride_m:
				_step_dist_accum = 0.0
				if AudioManager != null and AudioManager.has_method("play_footstep"):
					AudioManager.call("play_footstep", _detect_footstep_surface())
		else:
			_step_dist_accum = minf(_step_dist_accum, 1.1)

	# World-fall safety net only (swimming handles ocean surface smoothly; interiors live at Y = -180.0!)
	if not in_interior and global_position.y < -25.0:
		reset_to_pier()

	# Smooth wall-safe SpringArm3D transition (auto-retracts in tight indoor rooms!)
	if _binoculars_active:
		_spring_arm.spring_length = 0.0
	else:
		var desired_arm := _desired_spring_length()
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, desired_arm, clampf(delta * 10.0, 0.0, 1.0))

	if _emote_timer > 0.0:
		_emote_timer -= delta
		if _emote_timer <= 0.0:
			_emote_anim = ""
			HumanoidRigHelper.set_hand_prop(_rig, "none")

	# Update articulated 25-bone Skeleton3D animation (military gait, ToeL/R, ShoulderL/R, Slerp) & face expressions in TPP
	if is_third_person and not _rig.is_empty():
		var anim_name := "idle"
		var move_ratio := 1.0
		if _is_swimming:
			if horiz_spd > 0.35:
				anim_name = "swim_stroke"
				move_ratio = clampf(horiz_spd / SWIM_SPEED, 0.55, 1.25)
				_anim_phase += delta * (4.4 + horiz_spd * 0.90)
			else:
				anim_name = "swim_tread"
				_anim_phase += delta * 2.2
		elif not _emote_anim.is_empty():
			anim_name = _emote_anim
			_anim_phase += delta * 2.4
			_avatar_root.rotation.y = lerp_angle(_avatar_root.rotation.y, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		elif not is_on_floor():
			anim_name = "jump" if velocity.y > 0.25 else "fall"
			_anim_phase += delta * 2.5
		elif horiz_spd > 4.6:
			anim_name = "run"
			move_ratio = clampf(horiz_spd / sprint_speed, 0.55, 1.0)
			# Exact stride-coupled phase: 1.08m per half-stride -> ZERO foot skating!
			_anim_phase += (horiz_spd / 1.08) * PI * delta
		elif horiz_spd > 0.25:
			anim_name = "walk"
			move_ratio = clampf(horiz_spd / walk_speed, 0.30, 1.0)
			# Exact stride-coupled phase: 0.72m per half-stride -> ZERO foot skating!
			_anim_phase += (horiz_spd / 0.72) * PI * delta
		else:
			_anim_phase += delta * 1.4

		# Smoothly face horizontal movement direction in TPP (eliminates backward moonwalk!)
		if _emote_anim.is_empty() and horiz_spd > 0.35:
			var local_vel := global_transform.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
			if local_vel.length_squared() > 0.04:
				var desired_avatar_yaw := atan2(-local_vel.x, -local_vel.z)
				_avatar_root.rotation.y = lerp_angle(_avatar_root.rotation.y, desired_avatar_yaw, clampf(delta * 11.0, 0.0, 1.0))

		HumanoidRigHelper.apply_pose(_rig, anim_name, _anim_phase, move_ratio, clampf(delta * 12.0, 0.0, 1.0), 0.0, 0.0, 0.0, 0.0, 0.46, delta)
		_refresh_family_proximity(delta)
		_update_commander_face_expression(delta, anim_name)
	elif _avatar_root != null:
		_avatar_root.rotation.y = 0.0


func _refresh_family_proximity(delta: float) -> void:
	_family_prox_accum += delta
	if _family_prox_accum < 0.40:
		return
	_family_prox_accum = 0.0
	if not _family_cache_ready:
		var tree := get_tree()
		if tree != null:
			var npcs := tree.get_nodes_in_group("island_npcs")
			if not npcs.is_empty():
				_family_npc_refs.clear()
				for n in npcs:
					if n is IslandNPC and is_instance_valid(n) and (n as IslandNPC).faction_group == "commander_family":
						_family_npc_refs.append(n as IslandNPC)
				if not _family_npc_refs.is_empty():
					_family_cache_ready = true
	var near_any := false
	var my_pos := global_position
	var in_int := InteriorManager != null and InteriorManager.is_inside_interior
	for i in range(_family_npc_refs.size()):
		var fnode := _family_npc_refs[i]
		if fnode == null or not is_instance_valid(fnode):
			continue
		if in_int and not fnode._staged_indoors:
			continue
		if (not in_int) and fnode._staged_indoors:
			continue
		var dx := fnode.global_position.x - my_pos.x
		var dz := fnode.global_position.z - my_pos.z
		var dy := fnode.global_position.y - my_pos.y
		if absf(dy) < 2.2 and (dx * dx + dz * dz) <= FAMILY_PROX_DIST_SQ:
			near_any = true
			break
	_near_family_cached = near_any


func _next_commander_blink_interval() -> float:
	_blink_rng_step = (_blink_rng_step * 1103515245 + 12345) & 0x7fffffff
	return lerpf(BLINK_INTERVAL_MIN, BLINK_INTERVAL_MAX, float(_blink_rng_step % 1000) * 0.001)


func _is_commander_eyes_closed(anim_name: String) -> bool:
	return anim_name == "sleep_lie" or anim_name == "sleep_cuddle_husband" or anim_name == "sleep_cuddle_wife"


func _compute_commander_expr_mode(anim_name: String) -> int:
	if is_in_family_scene or anim_name == "handshake_giver" or anim_name == "handshake_bow_seated":
		return 1
	var is_combat_alert := IslandCommandManager != null and IslandCommandManager.active_garrison_order == "combat_alert"
	var is_storm := GameState != null and (GameState.weather == "storm" or GameState.wind_beaufort_level >= 9)
	if is_combat_alert or is_storm:
		return 2
	if _near_family_cached or _emote_anim == "drink_tea" or (is_sitting_chill and _sit_anim != "steer_wheel"):
		return 1
	var in_int := InteriorManager != null and InteriorManager.is_inside_interior
	if _emote_anim == "salute" or _is_sprinting_now or (is_sitting_chill and _sit_anim == "steer_wheel"):
		return 2
	if (not in_int) and GameState != null and GameState.current_outfit == 2:
		return 2
	return 0


func _update_commander_face_expression(delta: float, anim_name: String) -> void:
	if _rig.is_empty():
		return
	if _is_commander_eyes_closed(anim_name):
		_blink_value = 1.0
		_blink_elapsed = -1.0
	else:
		if _blink_elapsed >= 0.0:
			_blink_elapsed += delta
			if _blink_elapsed >= BLINK_DURATION_SEC:
				_blink_elapsed = -1.0
				_blink_value = 0.0
				_blink_timer = _next_commander_blink_interval()
			else:
				var half_d := BLINK_DURATION_SEC * 0.5
				var u := 1.0 - absf(_blink_elapsed - half_d) / half_d
				_blink_value = clampf(u * u * (3.0 - 2.0 * u), 0.0, 1.0)
		else:
			_blink_value = 0.0
			_blink_timer -= delta
			if _blink_timer <= 0.0:
				_blink_elapsed = 0.0

	var expr_mode := _compute_commander_expr_mode(anim_name)
	if absf(_blink_value - _last_pushed_blink) > 0.005 or expr_mode != _last_pushed_expr:
		_last_pushed_blink = _blink_value
		_last_pushed_expr = expr_mode
		HumanoidRigHelper.set_face_expression(_rig, _blink_value, expr_mode)


func _process(_delta: float) -> void:
	if _is_swimming and is_third_person:
		if not _has_last_wave_y and OceanPhysics != null:
			_last_wave_y = OceanPhysics.sample_wave_height(global_position.x, global_position.z)
			_has_last_wave_y = true
		_clamp_swim_tpp_camera(_last_wave_y)


func _clamp_swim_tpp_camera(wave_y: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	var zero_arm := (_spring_arm == null or _spring_arm.spring_length <= 0.001)
	if zero_arm:
		if _camera.position != Vector3.ZERO:
			_camera.position = Vector3.ZERO
	elif _camera.position.x != 0.0 or _camera.position.y != 0.0:
		_camera.position.x = 0.0
		_camera.position.y = 0.0
	if _camera_pivot == null or not is_instance_valid(_camera_pivot):
		return
	if not _is_swimming or not is_third_person:
		_camera_pivot.rotation.x = _pitch_rad
		return
	var min_cam_y := wave_y + 0.28
	var min_pivot_local_y := (min_cam_y + 0.06) - global_position.y
	if _camera_pivot.position.y < min_pivot_local_y:
		_camera_pivot.position.y = min_pivot_local_y
	var arm_len := _spring_arm.get_hit_length() if _spring_arm != null else 0.0
	if arm_len <= 0.05 and _spring_arm != null:
		arm_len = _spring_arm.spring_length
	if arm_len > 0.05:
		var pivot_world_y := global_position.y + _camera_pivot.position.y
		var max_sin := clampf((pivot_world_y - min_cam_y) / arm_len, -0.95, 0.95)
		var max_pitch := asin(max_sin)
		_camera_pivot.rotation.x = minf(_pitch_rad, max_pitch)
	else:
		_camera_pivot.rotation.x = _pitch_rad


func _detect_footstep_surface() -> String:
	if InteriorManager.is_inside_interior:
		var bid := InteriorManager.current_building_id
		if bid == "commander_home" or bid == "commander_office" or bid.begins_with("civilian_house_") or bid == "guest_house" or bid == "library_hall":
			return "wood"
		if bid == "hq_command":
			var room: Node3D = InteriorManager.current_room
			var loc: Vector3 = room.to_local(global_position) if (room != null and is_instance_valid(room)) else (global_position - Vector3(0.0, -180.0, 0.0))
			if (loc.x > 12.4 and loc.y < 3.5) or (absf(loc.x) > 7.2 and loc.y >= 4.4):
				return "wood"
		return "concrete"
	var p := global_position
	# Commander Residence wooden porch & sea-view deck
	if p.x >= 113.8 and p.x <= 129.0 and p.z >= -128.0 and p.z <= -117.0 and p.y >= 2.72:
		return "wood"
	# Concrete plazas, roads, airfield, piers, Marine Base, DK1
	if p.y >= 2.46 or p.z > -112.0:
		return "concrete"
	return "grass"
