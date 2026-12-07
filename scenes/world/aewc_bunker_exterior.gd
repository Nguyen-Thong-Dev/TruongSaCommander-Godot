extends Node3D
class_name AEWCBunkerExterior

## V6.3.0 Wave 4 - Semi-Subterranean Earth-Bermed AEW&C & Air-Defense C4ISR Command Bunker (Plot P5).
## Location: Flat North Plateau centered at (-20.0, 2.40, -380.0), 10.5m South of North seawall,
## 7.2m North of Perimeter Jogging Track (Z = -356.0), symmetrically between S-400 NW and S-400 NE.
## Metal iOS 60 FPS Guardrails:
## - Static architectural concrete & grass earth-berm meshes batched via WorldBuilderUtils.batch_static_meshes(_static_root, 0.0)
##   using shared WorldBuilderUtils materials so MainWorld merges them into IslandMergedMajorBatches (+0 net DC).
## - Consolidated static Matte PBR vertex-color details (1 DC), static unshaded emissives (1 DC),
##   dynamic red aviation/alert beacons (1 DC), blast-door status LEDs (1 DC), ONE 1024x256 RGBA8 procedural
##   Vietnamese military signboard plaque (1 DC, cast_shadow = OFF, visibility_range_end = 220.0), and
##   2 motorized Link-T / SATCOM tracking dishes (1 DC each, no_batch = true, cast_shadow = OFF) -> ~7 net DC total!
## - ONE combined StaticBody3D (collision_layer = 1, collision_mask = 0) with South walkway X[-22.5..-17.5],
##   Z[-366.8..-357.8] & door landing (-20.0, 2.65, -363.2) 100% passable & obstacle-free.
## - Conservative world-space occluder_boxes: Array[AABB] inset >= 0.7m strictly inside solid core/berm wings.
## - STRICTLY 0 dynamic outdoor lights, 0 lightmaps, 0 subviewports, 0 Unicode emoji / non-ASCII arrows.
## - Zero per-frame allocations in _process(delta) and complete resource cleanup in _exit_tree().

const GROUND_Y: float = 2.40
const WALKWAY_Y: float = 2.50
const PORTAL_FLOOR_Y: float = 2.52
const SUMMIT_Y: float = 8.40

const BUNKER_CENTER := Vector3(-20.0, GROUND_Y, -380.0)
const DOOR_WORLD_POS := Vector3(-20.0, 2.52, -366.8)
const RETURN_WORLD_POS := Vector3(-20.0, 2.65, -363.2)

const CX: float = -20.0
const CZ: float = -380.0

const SIGN_TEX_W: int = 1024
const SIGN_TEX_H: int = 256

## Hardware occluder AABBs in WORLD SPACE consumed by MainWorld._build_hardware_occluder()
var occluder_boxes: Array[AABB] = []

## Runtime state (strictly zero allocations in _process)
var _game_state: Node = null
var _aewc_ref: Node = null
var _alert_mode: bool = false
var _anim_t: float = 0.0
var _last_beacon_mode: int = -1
var _last_led_mode: int = -1

## Scene roots & motorized SATCOM pivots
var _static_root: Node3D = null
var _static_body: StaticBody3D = null
var _satcom_az_pivots: Array[Node3D] = []
var _satcom_el_pivots: Array[Node3D] = []
var _satcom_dish_meshes: Array[MeshInstance3D] = []
var _satcom_base_yaws: PackedFloat32Array = PackedFloat32Array([0.55, -0.45])
var _satcom_phases: PackedFloat32Array = PackedFloat32Array([0.0, 1.85])

## Owned materials & procedural texture (released cleanly in _exit_tree)
var _sign_tex: ImageTexture = null
var _m_vc_static: StandardMaterial3D = null
var _m_emit_static: StandardMaterial3D = null
var _m_beacon_red: StandardMaterial3D = null
var _m_status_led: StandardMaterial3D = null
var _m_sign_plaque: StandardMaterial3D = null

## Diagnostic draw-call tally
var _static_batched_dc: int = 0


# ==============================================================================
# LIFECYCLE
# ==============================================================================

func _ready() -> void:
	add_to_group("aewc_bunker_exterior")
	_game_state = get_node_or_null("/root/GameState")

	_init_materials()

	_static_body = StaticBody3D.new()
	_static_body.name = "AEWCBunkerStaticCollider"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 0
	add_child(_static_body)

	_static_root = Node3D.new()
	_static_root.name = "AEWCBunkerStaticArch"
	add_child(_static_root)

	var st_vc := SurfaceTool.new()
	st_vc.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_emit := SurfaceTool.new()
	st_emit.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_beacon := SurfaceTool.new()
	st_beacon.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_led := SurfaceTool.new()
	st_led.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_sign := SurfaceTool.new()
	st_sign.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Semi-Subterranean 4-Sided Grass Earth Berm, Retaining Fascia, Blast Ribs & Summit Deck
	_build_earth_berm_and_concrete_shell(st_vc)

	# 2. Recessed South A-Frame Concrete Blast Portal, 1.2m Steel Blast Door, Signboard & Approach Walkway
	_build_south_portal_blast_door_and_walkway(st_vc, st_emit, st_beacon, st_led, st_sign)

	# 3. Security Gate Pillars, Compact Reinforced Guardhouse & Low Barbed-Wire Perimeter Fence
	_build_security_perimeter_and_guardhouse(st_vc, st_emit)

	# 4. Military Technical Details: 2 NBC Filtration Vent Stacks & West Backup Diesel Generator Shed
	_build_nbc_vents_and_generator_shed(st_vc, st_emit)

	# 5. Summit C4ISR Roof Deck: Geodesic Phased-Array Radome (R=3.2m), Obstruction Beacon & 2 SATCOM Dishes
	_build_summit_radome_and_satcom_array(st_vc, st_beacon)

	# 6. Conservative World-Space Hardware Occluder AABBs (inset >= 0.7m, strictly outside South tunnel recess)
	_populate_hardware_occluders()

	# Batch all static shared-material PBR geometry via pure-CPU WorldBuilderUtils (merges into island batches!)
	var b_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_static_root, 0.0, true)
	_static_batched_dc = int(b_stats.get("after", 0))

	# Commit consolidated Matte PBR vertex-color details (1 DC, cast_shadow = OFF)
	var mi_vc := _commit_st_mesh(st_vc, _m_vc_static, "AEWCBunkerStaticVC", false)
	mi_vc.set_meta("no_batch", true)
	add_child(mi_vc)

	# Commit consolidated static unshaded emissives (1 DC, 0 dynamic lights!)
	var mi_emit := _commit_st_mesh(st_emit, _m_emit_static, "AEWCBunkerEmissiveStatic", false)
	mi_emit.set_meta("no_batch", true)
	add_child(mi_emit)

	# Commit dynamic red aviation obstruction beacon & portal alert strobes (1 DC, cast_shadow = OFF)
	var mi_beacon := _commit_st_mesh(st_beacon, _m_beacon_red, "AEWCBunkerAlertBeacons", false)
	mi_beacon.set_meta("no_batch", true)
	add_child(mi_beacon)

	# Commit dynamic blast-door status LEDs (1 DC, green normal <-> amber/red alert, cast_shadow = OFF)
	var mi_led := _commit_st_mesh(st_led, _m_status_led, "AEWCBunkerDoorStatusLED", false)
	mi_led.set_meta("no_batch", true)
	add_child(mi_led)

	# Commit procedural 1024x256 Vietnamese Military Signboard Plaque (1 DC, cast_shadow = OFF, vis_end = 220m)
	var mi_sign := _commit_st_mesh(st_sign, _m_sign_plaque, "AEWCBunkerSignagePlaque", false)
	mi_sign.set_meta("no_batch", true)
	mi_sign.visibility_range_end = 220.0
	mi_sign.visibility_range_end_margin = 20.0
	mi_sign.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mi_sign)

	# Sync initial beacon/LED brightness & SATCOM dish poses
	_sync_beacons_and_leds(true)
	_update_satcom_tracking(0.0, true)


func _exit_tree() -> void:
	_game_state = null
	_aewc_ref = null
	_static_root = null
	_static_body = null
	_satcom_az_pivots.clear()
	_satcom_el_pivots.clear()
	_satcom_dish_meshes.clear()
	if _m_sign_plaque != null:
		_m_sign_plaque.albedo_texture = null
	_sign_tex = null
	_m_vc_static = null
	_m_emit_static = null
	_m_beacon_red = null
	_m_status_led = null
	_m_sign_plaque = null
	occluder_boxes.clear()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_update_satcom_tracking(dt, false)
	_sync_beacons_and_leds(false)


# ==============================================================================
# PUBLIC API
# ==============================================================================

func set_aewc_target(aewc_node: Node) -> void:
	_aewc_ref = aewc_node


func set_alert_mode(active: bool) -> void:
	if _alert_mode == active:
		return
	_alert_mode = active
	_sync_beacons_and_leds(true)


func is_alert_mode() -> bool:
	return _alert_mode


func get_occluder_boxes() -> Array[AABB]:
	return occluder_boxes


func get_door_world_pos() -> Vector3:
	return DOOR_WORLD_POS


func get_return_world_pos() -> Vector3:
	return RETURN_WORLD_POS


func get_draw_call_estimate() -> Dictionary:
	# _static_root batches merge into IslandMergedMajorBatches (+0 net island DC)
	return {
		"static_batched_local": _static_batched_dc,
		"consolidated_layers": 5,
		"motorized_satcom_dishes": _satcom_dish_meshes.size(),
		"estimated_net_island_dc": 5 + _satcom_dish_meshes.size(),
	}


# ==============================================================================
# RUNTIME ANIMATION: ZERO-ALLOCATION SATCOM TRACKING & EMISSIVE BEACONS
# ==============================================================================

func _update_satcom_tracking(dt: float, snap: bool) -> void:
	var n_dishes := _satcom_az_pivots.size()
	if n_dishes <= 0:
		return

	var has_live_target := false
	var target_pos := Vector3.ZERO
	if _aewc_ref != null:
		if not is_instance_valid(_aewc_ref):
			_aewc_ref = null
		elif _aewc_ref.has_method("get_aircraft_world_pos"):
			var airborne := false
			if _aewc_ref.has_method("is_airborne"):
				airborne = bool(_aewc_ref.call("is_airborne"))
			var pos_v: Variant = _aewc_ref.call("get_aircraft_world_pos")
			if pos_v is Vector3:
				target_pos = pos_v as Vector3
				if airborne or target_pos.y > 12.0:
					has_live_target = true

	var rate := 3.2 if _alert_mode else 1.85
	var blend := 1.0 if snap else clampf(dt * rate, 0.0, 1.0)
	var scan_speed := 0.52 if _alert_mode else 0.28

	for i in range(n_dishes):
		var az_piv := _satcom_az_pivots[i]
		var el_piv := _satcom_el_pivots[i]
		if az_piv == null or el_piv == null:
			continue

		var goal_yaw: float
		var goal_pitch: float
		if has_live_target:
			var piv_pos := az_piv.global_position if az_piv.is_inside_tree() else az_piv.position
			var dx := target_pos.x - piv_pos.x
			var dy := target_pos.y - piv_pos.y
			var dz := target_pos.z - piv_pos.z
			var horiz := sqrt(dx * dx + dz * dz)
			# Parabolic dish faces local +Z -> atan2(dx, dz) aims +Z at target; negative X pitch elevates +Z up
			goal_yaw = atan2(dx, dz)
			var elev := clampf(atan2(dy, maxf(horiz, 0.25)), 0.14, 1.36)
			goal_pitch = -elev
		else:
			# Smooth sinusoidal Link-T standby sky-search scan toward Truong Sa airspace
			var ph := _satcom_phases[i]
			goal_yaw = _satcom_base_yaws[i] + sin(_anim_t * scan_speed + ph) * 0.82
			var scan_elev := 0.56 + 0.18 * sin(_anim_t * (scan_speed * 0.72) + ph * 1.3)
			goal_pitch = -scan_elev

		if snap:
			az_piv.rotation.y = goal_yaw
			el_piv.rotation.x = goal_pitch
		else:
			az_piv.rotation.y = lerp_angle(az_piv.rotation.y, goal_yaw, blend)
			el_piv.rotation.x = lerp_angle(el_piv.rotation.x, goal_pitch, blend)


func _sync_beacons_and_leds(force: bool) -> void:
	var night_f := 0.0
	if _game_state != null:
		night_f = clampf(float(_game_state.get("night_factor")), 0.0, 1.0)

	# 1. Radome crown red aviation obstruction beacon & portal alert strobe
	if _m_beacon_red != null:
		if _alert_mode:
			var pulse := 0.5 + 0.5 * sin(_anim_t * TAU * 2.4)
			_m_beacon_red.emission_energy_multiplier = lerpf(0.85, 6.8, pulse)
			_last_beacon_mode = 1
		else:
			# Calm steady aviation pulse (1.0 Hz) brighter at dusk/night
			var slow_p := 0.5 + 0.5 * sin(_anim_t * TAU * 0.85)
			var lo := 0.45 + night_f * 0.65
			var hi := 2.40 + night_f * 2.20
			_m_beacon_red.emission_energy_multiplier = lerpf(lo, hi, slow_p)
			_last_beacon_mode = 0

	# 2. Blast-door status LEDs (emerald green normal watch <-> pulsing amber-red during alert)
	if _m_status_led != null:
		if _alert_mode:
			var ap := 0.5 + 0.5 * sin(_anim_t * TAU * 2.2)
			_m_status_led.albedo_color = Color(0.98, 0.58, 0.10)
			_m_status_led.emission = Color(1.0, 0.54, 0.08)
			_m_status_led.emission_energy_multiplier = lerpf(1.6, 5.2, ap)
			_last_led_mode = 1
		elif force or _last_led_mode != 0 or night_f > 0.02:
			_m_status_led.albedo_color = Color(0.18, 0.90, 0.42)
			_m_status_led.emission = Color(0.20, 0.96, 0.44)
			_m_status_led.emission_energy_multiplier = 1.45 + night_f * 0.85
			_last_led_mode = 0


# ==============================================================================
# MATERIALS & PROCEDURAL 1024x256 VIETNAMESE MILITARY SIGNBOARD
# ==============================================================================

func _init_materials() -> void:
	# Matte PBR vertex-color material for military hardware, chevrons, geodesic radome, NBC ducts, fence & dishes
	_m_vc_static = StandardMaterial3D.new()
	_m_vc_static.vertex_color_use_as_albedo = true
	_m_vc_static.albedo_color = Color.WHITE
	_m_vc_static.roughness = 0.80
	_m_vc_static.metallic = 0.10
	_m_vc_static.metallic_specular = 0.20

	# Unshaded HDR emissive material for portal soffit light bars, guardhouse glow & gate globes (0 lights!)
	_m_emit_static = StandardMaterial3D.new()
	_m_emit_static.vertex_color_use_as_albedo = true
	_m_emit_static.albedo_color = Color(1.38, 1.38, 1.38)
	_m_emit_static.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Dynamic Red Aviation Obstruction Beacon & Alert Strobe material (0 dynamic lights!)
	_m_beacon_red = StandardMaterial3D.new()
	_m_beacon_red.albedo_color = Color(0.95, 0.14, 0.10)
	_m_beacon_red.roughness = 0.74
	_m_beacon_red.metallic_specular = 0.20
	_m_beacon_red.emission_enabled = true
	_m_beacon_red.emission = Color(1.0, 0.14, 0.08)
	_m_beacon_red.emission_energy_multiplier = 2.0

	# Dynamic Blast-Door Access Status LED material (emerald green normal <-> pulsing amber during alert)
	_m_status_led = StandardMaterial3D.new()
	_m_status_led.albedo_color = Color(0.18, 0.90, 0.42)
	_m_status_led.roughness = 0.74
	_m_status_led.metallic_specular = 0.20
	_m_status_led.emission_enabled = true
	_m_status_led.emission = Color(0.20, 0.96, 0.44)
	_m_status_led.emission_energy_multiplier = 1.5

	# Procedural 1024x256 RGBA8 Vietnamese military signboard plaque texture
	_sign_tex = _generate_military_sign_texture()
	_m_sign_plaque = StandardMaterial3D.new()
	_m_sign_plaque.albedo_color = Color(0.96, 0.96, 0.94)
	_m_sign_plaque.albedo_texture = _sign_tex
	_m_sign_plaque.roughness = 0.76
	_m_sign_plaque.metallic = 0.04
	_m_sign_plaque.metallic_specular = 0.18
	_m_sign_plaque.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# ==============================================================================
# 1. SEMI-SUBTERRANEAN GRASS EARTH BERM, CONCRETE RETAINING SHELL & BLAST RIBS
#    Base footprint: X[-44.0..+4.0] (48m) x Z[-392.0..-368.0] (24m), Y = 2.40
#    Summit deck:    X[-38.0..-2.0] (36m) x Z[-388.0..-372.0] (16m), Y = 8.40
# ==============================================================================

func _build_earth_berm_and_concrete_shell(st_vc: SurfaceTool) -> void:
	var m_grass := WorldBuilderUtils.get_mat("tropical_grass")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")

	var bx0: float = -44.0
	var bx1: float = 4.0
	var bz0: float = -392.0
	var bz1: float = -368.0

	var sx0: float = -38.0
	var sx1: float = -2.0
	var sz0: float = -388.0
	var sz1: float = -372.0

	# Portal recess cut across South berm slope: X[-24.2..-15.8]
	var px0: float = -24.2
	var px1: float = -15.8
	var spx0: float = -23.6
	var spx1: float = -16.4
	var brow_y: float = 7.42
	var brow_z: float = -368.55

	# ---- A. Sloped 4-Sided Grass-Camouflaged Earth Berm Mound (shared tropical_grass PBR -> +0 net DC!) ----
	var st_grass := SurfaceTool.new()
	st_grass.begin(Mesh.PRIMITIVE_TRIANGLES)

	var b_nw := Vector3(bx0, GROUND_Y, bz0)
	var b_ne := Vector3(bx1, GROUND_Y, bz0)
	var b_se := Vector3(bx1, GROUND_Y, bz1)
	var b_sw := Vector3(bx0, GROUND_Y, bz1)

	var t_nw := Vector3(sx0, SUMMIT_Y, sz0)
	var t_ne := Vector3(sx1, SUMMIT_Y, sz0)
	var t_se := Vector3(sx1, SUMMIT_Y, sz1)
	var t_sw := Vector3(sx0, SUMMIT_Y, sz1)

	# North sloped berm face (faces -Z and +Y)
	_st_add_world_uv_quad(st_grass, t_ne, t_nw, b_nw, b_ne, Vector3(0.0, 0.55, -0.84))
	# West sloped berm face (faces -X and +Y)
	_st_add_world_uv_quad(st_grass, t_nw, t_sw, b_sw, b_nw, Vector3(-0.71, 0.71, 0.0))
	# East sloped berm face (faces +X and +Y)
	_st_add_world_uv_quad(st_grass, t_se, t_ne, b_ne, b_se, Vector3(0.71, 0.71, 0.0))

	# South-West berm wing (West of portal cheek wall X = -24.2)
	var b_pw := Vector3(px0, GROUND_Y, bz1)
	var t_pw := Vector3(spx0, SUMMIT_Y, sz1)
	_st_add_world_uv_quad(st_grass, t_sw, t_pw, b_pw, b_sw, Vector3(0.0, 0.55, 0.84))

	# South-East berm wing (East of portal cheek wall X = -15.8)
	var b_pe := Vector3(px1, GROUND_Y, bz1)
	var t_pe := Vector3(spx1, SUMMIT_Y, sz1)
	_st_add_world_uv_quad(st_grass, t_pe, t_se, b_se, b_pe, Vector3(0.0, 0.55, 0.84))

	# Upper grass brow above portal concrete lintel (connects smoothly to summit deck!)
	var br_w := Vector3(px0 + 0.2, brow_y, brow_z)
	var br_e := Vector3(px1 - 0.2, brow_y, brow_z)
	_st_add_world_uv_quad(st_grass, t_pw, t_pe, br_e, br_w, Vector3(0.0, 0.86, 0.51))
	# Seal West & East triangular side cheeks between upper grass brow, sloped berm & portal lintel roof (+0 DC)
	var w_cheek_fb := Vector3(px0 - 0.22, brow_y - 0.10, brow_z)
	var w_cheek_bb := Vector3(px0 - 0.22, brow_y - 0.10, sz1 + 0.15)
	_st_add_world_uv_quad(st_grass, t_pw, w_cheek_bb, w_cheek_fb, br_w, Vector3(-0.92, 0.38, 0.0))
	var e_cheek_fb := Vector3(px1 + 0.22, brow_y - 0.10, brow_z)
	var e_cheek_bb := Vector3(px1 + 0.22, brow_y - 0.10, sz1 + 0.15)
	_st_add_world_uv_quad(st_grass, t_pe, br_e, e_cheek_fb, e_cheek_bb, Vector3(0.92, 0.38, 0.0))

	# Subtle turf apron border around concrete summit deck edge (Y = SUMMIT_Y - 0.02)
	_st_add_world_uv_quad(st_grass, t_nw, t_ne, t_se, t_sw, Vector3.UP)

	var grass_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_grass, m_grass)
	var grass_mi := MeshInstance3D.new()
	grass_mi.name = "BunkerEarthBermGrass"
	grass_mi.mesh = grass_mesh
	grass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_static_root.add_child(grass_mi)

	# ---- B. Reinforced Concrete Perimeter Toe Retaining Curb (0.85m tall around berm base) ----
	# North curb (X[-44.3..+4.3], Z = -392.15)
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, GROUND_Y + 0.42, bz0 - 0.12), Vector3(48.6, 0.84, 0.48), m_plinth, false, true)
	# West curb (X = -44.15, Z[-392.3..-367.7])
	WorldBuilderUtils.add_box(_static_root, Vector3(bx0 - 0.12, GROUND_Y + 0.42, CZ), Vector3(0.48, 0.84, 24.6), m_plinth, false, true)
	# East curb (X = +4.15, Z[-392.3..-367.7])
	WorldBuilderUtils.add_box(_static_root, Vector3(bx1 + 0.12, GROUND_Y + 0.42, CZ), Vector3(0.48, 0.84, 24.6), m_plinth, false, true)
	# South-West & South-East curbs (stopping strictly outside portal cheek walls X[-24.2..-15.8])
	WorldBuilderUtils.add_box(_static_root, Vector3(-34.2, GROUND_Y + 0.42, bz1 + 0.12), Vector3(19.9, 0.84, 0.48), m_plinth, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(-5.8, GROUND_Y + 0.42, bz1 + 0.12), Vector3(19.9, 0.84, 0.48), m_plinth, false, true)

	# ---- C. Heavy Angled Reinforced Concrete Blast Buttress Ribs climbing the Earth Berm ----
	var st_ribs := SurfaceTool.new()
	st_ribs.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 5 North blast ribs
	for rx_n: float in [-36.0, -28.0, -20.0, -12.0, -4.0]:
		_st_add_sloped_rib(st_ribs, Vector3(rx_n, GROUND_Y, bz0 - 0.08), Vector3(rx_n, SUMMIT_Y + 0.08, sz0 - 0.05), 0.72, 0.56, Vector3.RIGHT)
	# 3 West blast ribs (strictly North of generator shed at Z = -376.5)
	for rz_w: float in [-386.8, -382.2, -377.6]:
		_st_add_sloped_rib(st_ribs, Vector3(bx0 - 0.08, GROUND_Y, rz_w), Vector3(sx0 - 0.05, SUMMIT_Y + 0.08, rz_w), 0.72, 0.56, Vector3.BACK)
	# 3 East blast ribs
	for rz_e: float in [-386.5, -380.0, -373.5]:
		_st_add_sloped_rib(st_ribs, Vector3(bx1 + 0.08, GROUND_Y, rz_e), Vector3(sx1 + 0.05, SUMMIT_Y + 0.08, rz_e), 0.72, 0.56, Vector3.FORWARD)
	# 2 South-West & 2 South-East blast ribs flanking the South portal
	for rx_s: float in [-35.5, -28.8, -11.2, -4.5]:
		_st_add_sloped_rib(st_ribs, Vector3(rx_s, GROUND_Y, bz1 + 0.08), Vector3(rx_s, SUMMIT_Y + 0.08, sz1 + 0.05), 0.72, 0.56, Vector3.LEFT)

	var ribs_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_ribs, m_conc_dark)
	var ribs_mi := MeshInstance3D.new()
	ribs_mi.name = "BunkerConcreteBlastRibs"
	ribs_mi.mesh = ribs_mesh
	ribs_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_static_root.add_child(ribs_mi)

	# ---- D. Summit Reinforced Concrete C4ISR Deck (Y = 8.40) & Tactical Parapet ----
	WorldBuilderUtils.add_slab(_static_root, sx0 + 0.35, sx1 - 0.35, sz0 + 0.35, sz1 - 0.35, SUMMIT_Y + 0.04, 0.24, m_conc, false)
	# Low concrete roof parapet walls (H = 0.76m above summit deck)
	var py := SUMMIT_Y + 0.42
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, py, sz0 + 0.55), Vector3(35.2, 0.76, 0.46), m_conc_dark, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, py, sz1 - 0.55), Vector3(35.2, 0.76, 0.46), m_conc_dark, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(sx0 + 0.55, py, CZ), Vector3(0.46, 0.76, 15.2), m_conc_dark, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(sx1 - 0.55, py, CZ), Vector3(0.46, 0.76, 15.2), m_conc_dark, false, true)

	# Crisp safety yellow-black coping corner caps & maintenance walkway stencil on summit deck
	var c_yellow := Color(0.88, 0.70, 0.14)
	var c_dark_steel := Color(0.22, 0.25, 0.28)
	var c_silver := Color(0.70, 0.74, 0.78)
	for cx_p: float in [sx0 + 0.55, sx1 - 0.55]:
		for cz_p: float in [sz0 + 0.55, sz1 - 0.55]:
			_st_box(st_vc, Vector3(cx_p, SUMMIT_Y + 0.84, cz_p), Vector3(0.62, 0.12, 0.62), c_yellow)
	# Concrete roof access hatch bulkhead on North-center of summit deck (clear of radome!)
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, SUMMIT_Y + 0.92, -385.6), Vector3(3.4, 1.84, 2.4), m_conc_dark, false, true)
	_st_box(st_vc, Vector3(CX, SUMMIT_Y + 1.88, -385.6), Vector3(3.6, 0.14, 2.6), c_dark_steel)
	_st_box(st_vc, Vector3(CX, SUMMIT_Y + 0.95, -384.36), Vector3(1.10, 1.56, 0.08), c_dark_steel)
	_st_box(st_vc, Vector3(CX + 0.32, SUMMIT_Y + 0.95, -384.30), Vector3(0.08, 0.24, 0.06), c_silver)

	# ---- E. Solid Bunker Core & Stepped Berm Slope Colliders (strictly outside South portal X[-23.0..-17.0]!) ----
	# Main central summit core (X[-38..-2], Z[-388..-372], Y[2.4..8.4])
	_add_box_collider(Vector3(CX, 5.40, CZ), Vector3(36.0, 6.00, 16.0))
	# North berm slope 2-tier blockers (Z[-392..-388])
	_add_box_collider(Vector3(CX, 3.90, -390.0), Vector3(48.0, 3.00, 4.0))
	_add_box_collider(Vector3(CX, 6.40, -389.0), Vector3(42.0, 2.00, 2.0))
	# West berm slope 2-tier blockers (X[-44..-38])
	_add_box_collider(Vector3(-41.0, 3.90, CZ), Vector3(6.0, 3.00, 24.0))
	_add_box_collider(Vector3(-39.5, 6.40, CZ), Vector3(3.0, 2.00, 20.0))
	# East berm slope 2-tier blockers (X[-2..+4])
	_add_box_collider(Vector3(1.0, 3.90, CZ), Vector3(6.0, 3.00, 24.0))
	_add_box_collider(Vector3(-0.5, 6.40, CZ), Vector3(3.0, 2.00, 20.0))
	# South-West berm wing blockers (strictly X[-44.0..-24.4], Z[-372..-368])
	_add_box_collider(Vector3(-34.2, 3.90, -370.0), Vector3(19.6, 3.00, 4.0))
	_add_box_collider(Vector3(-31.8, 6.40, -371.0), Vector3(14.8, 2.00, 2.0))
	# South-East berm wing blockers (strictly X[-15.6..+4.0], Z[-372..-368])
	_add_box_collider(Vector3(-5.8, 3.90, -370.0), Vector3(19.6, 3.00, 4.0))
	_add_box_collider(Vector3(-8.2, 6.40, -371.0), Vector3(14.8, 2.00, 2.0))


# ==============================================================================
# 2. RECESSED SOUTH BLAST PORTAL, 1.2M STEEL BLAST DOOR, SIGNBOARD & WALKWAY
#    Portal Recess: X[-23.0..-17.0] (6.0m wide clear), Z[-369.5..-365.5] (4.0m deep)
#    Blast Door:    X[-22.0..-18.0] (4.0m x 3.2m x 1.2m thick), outer face Z = -367.4
#    Walkway:       X[-22.5..-17.5], Z[-367.4..-357.8] -> 100% open & walkable!
# ==============================================================================

func _build_south_portal_blast_door_and_walkway(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_beacon: SurfaceTool,
	st_led: SurfaceTool,
	st_sign: SurfaceTool
) -> void:
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	var c_gunmetal := Color(0.20, 0.24, 0.27)
	var c_steel_mid := Color(0.32, 0.37, 0.41)
	var c_steel_lt := Color(0.56, 0.61, 0.65)
	var c_olive := Color(0.30, 0.37, 0.24)
	var c_yellow := Color(0.92, 0.74, 0.14)
	var c_black := Color(0.11, 0.12, 0.14)
	var c_red := Color(0.72, 0.12, 0.10)
	var c_glow_cool := Color(0.86, 0.95, 1.0)

	# ---- A. Heavy Reinforced Concrete A-Frame / Trapezoidal Blast Portal Frame ----
	# West & East thick vertical interior cheek walls (X[-24.2..-23.0] and X[-17.0..-15.8], Z[-372.0..-365.4])
	WorldBuilderUtils.add_box(_static_root, Vector3(-23.60, 4.78, -368.70), Vector3(1.20, 4.76, 6.60), m_conc, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(-16.40, 4.78, -368.70), Vector3(1.20, 4.76, 6.60), m_conc, false, true)
	# Outward angled A-frame concrete buttress flanks framing portal mouth (X[-25.0..-24.2] & X[-15.8..-15.0])
	var st_portal := SurfaceTool.new()
	st_portal.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side_x: float in [-1.0, 1.0]:
		var x_in := CX + side_x * 4.20
		var x_out_bot := CX + side_x * 5.20
		var x_out_top := CX + side_x * 4.40
		var z_front := -365.25
		var z_back := -371.80
		var y_bot := GROUND_Y
		var y_top := 7.38
		# Trapezoidal outer battered cheek buttress
		_st_add_world_uv_quad(
			st_portal,
			Vector3(x_out_top, y_top, z_front),
			Vector3(x_out_top, y_top, z_back),
			Vector3(x_out_bot, y_bot, z_back),
			Vector3(x_out_bot, y_bot, z_front),
			Vector3(side_x, 0.18, 0.0)
		)
		# Top cap sealing battered flank edge cleanly against portal lintel & grass slope
		_st_add_world_uv_quad(
			st_portal,
			Vector3(x_in, y_top, z_front),
			Vector3(x_in, y_top, z_back),
			Vector3(x_out_top, y_top, z_back),
			Vector3(x_out_top, y_top, z_front),
			Vector3.UP
		)
		# South front battered edge face
		_st_add_world_uv_quad(
			st_portal,
			Vector3(x_in, y_top, z_front),
			Vector3(x_out_top, y_top, z_front),
			Vector3(x_out_bot, y_bot, z_front),
			Vector3(x_in, y_bot, z_front),
			Vector3(0.0, 0.0, 1.0)
		)
	var portal_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_portal, m_conc_dark)
	var portal_mi := MeshInstance3D.new()
	portal_mi.name = "BunkerPortalAFrameFlanks"
	portal_mi.mesh = portal_mesh
	portal_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_static_root.add_child(portal_mi)

	# Stepped South wing-walls extending slightly beside walkway mouth (X = -23.6 & -16.4, Z[-365.4..-364.7], clear of gate posts at Z=-364.20!)
	WorldBuilderUtils.add_box(_static_root, Vector3(-23.60, 3.25, -365.05), Vector3(1.16, 1.70, 0.70), m_conc_dark, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(-16.40, 3.25, -365.05), Vector3(1.16, 1.70, 0.70), m_conc_dark, false, true)

	# Monumental Overhead Concrete Blast Portal Lintel & Brow (Y = 6.00..7.45, Z[-372.0..-365.25])
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 6.72, -368.62), Vector3(8.90, 1.44, 6.76), m_conc, false, true)
	# Heavy projecting blast-deflector cornice overhang above signboard (Z = -365.05, Y = 7.50)
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 7.50, -366.80), Vector3(9.30, 0.28, 3.55), m_conc_dark, false, true)
	# Recessed blast-tunnel interior ceiling soffit lining & protective interior concrete ribs
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 6.02, -366.40), Vector3(6.00, 0.10, 2.20), m_conc_dark, false, false)
	for rib_z: float in [-365.70, -366.55]:
		_st_box(st_vc, Vector3(CX, 5.96, rib_z), Vector3(5.96, 0.14, 0.22), c_steel_mid)
		_st_box(st_vc, Vector3(-22.92, 4.25, rib_z), Vector3(0.14, 3.46, 0.22), c_steel_mid)
		_st_box(st_vc, Vector3(-17.08, 4.25, rib_z), Vector3(0.14, 3.46, 0.22), c_steel_mid)

	# Overhead recessed tunnel LED ceiling light troughs (unshaded HDR emissive, 0 dynamic lights!)
	_st_box(st_emit, Vector3(CX, 5.94, -366.12), Vector3(4.20, 0.05, 0.22), c_glow_cool)
	_st_box(st_emit, Vector3(CX, 5.94, -367.02), Vector3(4.20, 0.05, 0.22), c_glow_cool)

	# ---- B. Military Signage Plaque on South Concrete Portal Lintel (1024x256 RGBA8, vis_end=220m) ----
	# Lowered -0.12m (Y = 6.60) so gold bezel (top 7.26) & beacons (top 7.33) sit cleanly clear below cornice overhang (7.36)!
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 6.60, -365.20), Vector3(7.80, 1.32, 0.12), m_gold, false, false)
	_add_full_sign_quad(st_sign, Vector3(CX, 6.60, -365.12), Vector2(7.60, 1.22), 0.0)

	# Twin portal-brow red alert strobe lamps flanking the signboard (lowered -0.12m -> Y_top = 7.33 < 7.36 overhang!)
	for bx_s: float in [-24.15, -15.85]:
		_st_box(st_vc, Vector3(bx_s, 7.10, -365.22), Vector3(0.28, 0.14, 0.24), c_gunmetal)
		_st_cyl(st_beacon, Vector3(bx_s, 7.24, -365.22), 0.09, 0.11, 0.18, Color.WHITE, 8)

	# ---- C. Monumental 1.2m-Thick Steel Blast Door (X[-22.0..-18.0], H=3.2m, flush face Z = -367.40) ----
	# Solid rear concrete bulkhead wall sealing tunnel behind blast door (Z[-372.0..-368.55])
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 4.26, -370.28), Vector3(6.20, 3.52, 3.45), m_conc_dark, false, false)
	# Heavy armored gunmetal steel door casing surround (X[-23.0..-22.0], X[-18.0..-17.0], top Y[5.72..6.00])
	WorldBuilderUtils.add_box(_static_root, Vector3(-22.50, 4.26, -368.00), Vector3(1.00, 3.48, 1.32), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(-17.50, 4.26, -368.00), Vector3(1.00, 3.48, 1.32), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 5.86, -368.00), Vector3(6.00, 0.28, 1.32), m_steel, false, false)

	# Main 1.2m-thick monolithic naval-gunmetal Steel Blast Door Slab (X[-22.0..-18.0], Y[2.52..5.72], Z[-368.60..-367.40])
	WorldBuilderUtils.add_box(_static_root, Vector3(CX, 4.12, -368.00), Vector3(4.00, 3.20, 1.20), m_steel, false, false)

	# Detailed Steel Blast Door Armor Relief, Rivets, Chevrons, Locking Wheel & 4 Hydraulic Rams (st_vc)
	var dz: float = -367.38
	# Recessed gunmetal inner armor leaves + twin vertical stiffening ribs + central interlock seam
	_st_box(st_vc, Vector3(CX - 1.00, 4.16, dz), Vector3(1.82, 2.94, 0.06), c_gunmetal)
	_st_box(st_vc, Vector3(CX + 1.00, 4.16, dz), Vector3(1.82, 2.94, 0.06), c_gunmetal)
	_st_box(st_vc, Vector3(CX, 4.16, dz + 0.02), Vector3(0.14, 3.04, 0.08), c_black)
	# Upper & mid horizontal armored reinforcement channels
	_st_box(st_vc, Vector3(CX, 5.42, dz + 0.03), Vector3(3.86, 0.18, 0.08), c_steel_mid)
	_st_box(st_vc, Vector3(CX, 3.12, dz + 0.03), Vector3(3.86, 0.16, 0.08), c_steel_mid)
	# Embossed Red-Gold Air-Defense Star Crest plate centered on upper blast door
	_st_box(st_vc, Vector3(CX, 4.96, dz + 0.04), Vector3(0.92, 0.42, 0.05), c_red)
	_st_box(st_vc, Vector3(CX, 4.96, dz + 0.07), Vector3(0.26, 0.26, 0.03), c_yellow)

	# Crisp Yellow-Black Diagonal Hazard Warning Chevrons along bottom blast door strip (Y = 2.58..2.98)
	_st_box(st_vc, Vector3(CX, 2.78, dz + 0.02), Vector3(3.92, 0.36, 0.05), c_black)
	for ci in range(9):
		var ch_x := lerpf(CX - 1.72, CX + 1.72, float(ci) / 8.0)
		_st_box(st_vc, Vector3(ch_x, 2.78, dz + 0.05), Vector3(0.22, 0.34, 0.03), c_yellow, Vector3(0.0, 0.0, 0.46))

	# Flanking vertical yellow-black hazard jamb bumper columns on tunnel portal edges (X = -22.25 & -17.75)
	for jx: float in [-22.26, -17.74]:
		_st_box(st_vc, Vector3(jx, 3.85, dz + 0.05), Vector3(0.32, 2.50, 0.06), c_black)
		for ji in range(7):
			var jy := 2.80 + float(ji) * 0.35
			_st_box(st_vc, Vector3(jx, jy, dz + 0.08), Vector3(0.28, 0.16, 0.03), c_yellow, Vector3(0.0, 0.0, 0.44 if jx < CX else -0.44))

	# Heavy Spoked Steel Locking Handwheel + Hub Boss (right-center of blast door)
	var wx_h := CX + 0.62
	var wy_h := 3.92
	_st_cyl_z(st_vc, Vector3(wx_h, wy_h, dz + 0.10), 0.11, 0.18, c_steel_lt, 10)
	_st_cyl_z(st_vc, Vector3(wx_h, wy_h, dz + 0.18), 0.34, 0.06, c_yellow, 12)
	_st_cyl_z(st_vc, Vector3(wx_h, wy_h, dz + 0.20), 0.25, 0.07, c_gunmetal, 12)
	for sp_i in range(4):
		var sp_ang := float(sp_i) * (PI * 0.25)
		_st_box(st_vc, Vector3(wx_h, wy_h, dz + 0.18), Vector3(0.62, 0.06, 0.05), c_steel_lt, Vector3(0.0, 0.0, sp_ang))

	# 4 Horizontal Hydraulic Locking Rams (2 port, 2 starboard locking into armored jamb sockets)
	for ry: float in [3.44, 4.54]:
		for side_r: float in [-1.0, 1.0]:
			# Olive hydraulic cylinder housing
			_st_cyl_x(st_vc, Vector3(CX + side_r * 1.18, ry, dz + 0.10), 0.09, 0.72, c_olive, 8)
			# Bright steel locking piston ram extending into jamb
			_st_cyl_x(st_vc, Vector3(CX + side_r * 1.78, ry, dz + 0.10), 0.055, 0.64, c_steel_lt, 8)
			# Massive exterior steel hinge knuckles on outer jamb edge
			_st_box(st_vc, Vector3(CX + side_r * 2.02, ry, dz + 0.09), Vector3(0.24, 0.32, 0.18), c_steel_mid)

	# Biometric Access Control Stanchions & Dynamic Green/Amber Status LEDs (driven by _m_status_led)
	for lx_s: float in [-22.66, -17.34]:
		_st_box(st_vc, Vector3(lx_s, 3.74, dz + 0.12), Vector3(0.32, 0.56, 0.16), c_gunmetal)
		_st_box(st_led, Vector3(lx_s, 3.88, dz + 0.21), Vector3(0.22, 0.14, 0.03), Color.WHITE)
		_st_box(st_led, Vector3(lx_s, 5.86, dz + 0.14), Vector3(0.54, 0.10, 0.08), Color.WHITE)

	# ---- D. Walkable Concrete Portal Floor & South Approach Road (Z = -367.4 .. -357.8, 0 Z-Fighting!) ----
	# Portal vestibule floor slab (X[-23.0..-17.0], Z[-367.4..-364.2], top_y = 2.52 -> exact DOOR_WORLD_POS.y!)
	WorldBuilderUtils.add_slab(_static_root, -23.0, -17.0, -367.4, -364.2, PORTAL_FLOOR_Y, 0.14, m_granite, false)
	# South concrete approach road (X[-22.5..-17.5], Z[-364.2..-357.8], top_y = 2.50 -> butts cleanly at Jog Track Z = -357.8!)
	WorldBuilderUtils.add_slab(_static_root, -22.5, -17.5, -364.2, -357.8, WALKWAY_Y, 0.12, m_plaza, false)
	# Flanking low concrete road curbs along South approach walkway (visual trim only, 0.015m proud)
	WorldBuilderUtils.add_slab(_static_root, -22.78, -22.50, -364.2, -357.8, WALKWAY_Y + 0.015, 0.13, m_conc_dark, false)
	WorldBuilderUtils.add_slab(_static_root, -17.50, -17.22, -364.2, -357.8, WALKWAY_Y + 0.015, 0.13, m_conc_dark, false)
	# Subtle painted yellow lane border stripes & bunker threshold apron bar (flush, non-colliding)
	_st_box(st_vc, Vector3(-22.28, WALKWAY_Y + 0.008, -361.0), Vector3(0.14, 0.012, 6.10), c_yellow)
	_st_box(st_vc, Vector3(-17.72, WALKWAY_Y + 0.008, -361.0), Vector3(0.14, 0.012, 6.10), c_yellow)
	_st_box(st_vc, Vector3(CX, PORTAL_FLOOR_Y + 0.008, -365.45), Vector3(4.60, 0.012, 0.22), c_yellow)

	# ---- E. Portal & Walkway Colliders (STRICTLY 100% OPEN in X[-22.5..-17.5], Z[-366.8..-357.8]!) ----
	# West & East portal cheek walls (inner faces at X = -23.0 and X = -17.0 -> 6.0m clear opening!)
	_add_box_collider(Vector3(-23.70, 4.80, -368.60), Vector3(1.40, 4.80, 6.80))
	_add_box_collider(Vector3(-16.30, 4.80, -368.60), Vector3(1.40, 4.80, 6.80))
	# Overhead portal lintel collider (bottom at Y = 6.00 -> 3.48m headroom!)
	_add_box_collider(Vector3(CX, 7.20, -368.60), Vector3(9.20, 2.40, 6.80))
	# Blast door & rear vault bulkhead collider (South face strictly flush at Z = -367.40 -> 0.60m clear of DOOR_WORLD_POS!)
	_add_box_collider(Vector3(CX, 4.26, -369.70), Vector3(6.00, 3.52, 4.60))
	# Portal vestibule floor & South approach walkway flat walkable colliders + beveled curb ramps
	_add_box_collider(Vector3(CX, PORTAL_FLOOR_Y - 0.07, -365.80), Vector3(6.00, 0.14, 3.20))
	_add_box_collider(Vector3(CX, WALKWAY_Y - 0.06, -361.00), Vector3(5.00, 0.12, 6.40))
	# Smooth beveled transitions: Jog Track grass edge (Z=-357.35, Y=2.40) -> Walkway (Z=-357.8, Y=2.50) -> Portal Floor (Y=2.52)
	_add_bevel_ramp_collider(Vector3(CX, GROUND_Y, -357.35), Vector3(CX, WALKWAY_Y, -357.80), 5.00)
	_add_bevel_ramp_collider(Vector3(CX, WALKWAY_Y, -363.95), Vector3(CX, PORTAL_FLOOR_Y, -364.25), 5.00)
	_add_bevel_ramp_collider(Vector3(-22.95, GROUND_Y, -361.00), Vector3(-22.50, WALKWAY_Y, -361.00), 6.40)
	_add_bevel_ramp_collider(Vector3(-17.05, GROUND_Y, -361.00), Vector3(-17.50, WALKWAY_Y, -361.00), 6.40)


# ==============================================================================
# 3. SECURITY GATE PILLARS, REINFORCED GUARDHOUSE & PERIMETER BARBED-WIRE FENCE
#    Perimeter Fence: X[-45.6..+5.6], Z[-393.6..-365.2] (strictly within X[-46..+6], Z[-394..-365])
#    South Entrance Opening: X[-23.2..-16.8] (6.4m wide!)
#    Guardhouse: East side at X[-16.0..-13.2], Z[-367.5..-365.1] (strictly outside X[-23.5..-16.5]!)
# ==============================================================================

func _build_security_perimeter_and_guardhouse(st_vc: SurfaceTool, st_emit: SurfaceTool) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	var c_post := Color(0.32, 0.36, 0.31)
	var c_wire := Color(0.54, 0.58, 0.60)
	var c_glass_dark := Color(0.10, 0.20, 0.28)
	var c_olive := Color(0.30, 0.37, 0.24)
	var c_red := Color(0.76, 0.14, 0.12)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_glow_warm := Color(1.0, 0.92, 0.72)

	# ---- A. Flanking Security Gate Pillars at X = -23.55 & X = -16.45, Z = -364.20 ----
	# Positioned outward at Z = -364.20 (plinth back -364.68 -> clear of wing-walls -364.70 & A-frame flanks -365.25!)
	# Inner faces at X = -23.07 and X = -16.93 -> 6.14m wide clear passage!
	for side_p: float in [-1.0, 1.0]:
		var px := CX + side_p * 3.55
		var pz := -364.20
		WorldBuilderUtils.add_box(_static_root, Vector3(px, GROUND_Y + 0.36, pz), Vector3(0.96, 0.72, 0.96), m_granite, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(px, GROUND_Y + 1.56, pz), Vector3(0.78, 1.68, 0.78), m_white, false, true)
		WorldBuilderUtils.add_box(_static_root, Vector3(px, GROUND_Y + 2.34, pz), Vector3(0.84, 0.14, 0.84), m_red, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(px, GROUND_Y + 2.48, pz), Vector3(0.92, 0.14, 0.92), m_gold, false, false)
		# Emissive top security globe (0 dynamic lights!)
		_st_sphere(st_emit, Vector3(px, GROUND_Y + 2.74, pz), 0.18, c_glow_warm, 8, 5)
		_add_box_collider(Vector3(px, GROUND_Y + 1.45, pz), Vector3(0.90, 2.90, 0.90))

	# Raised open red-white steel security boom arm seated on West gate pillar hinge bracket (78 deg above horizontal -> skyward!)
	_st_box(st_vc, Vector3(-23.12, GROUND_Y + 1.15, -364.20), Vector3(0.18, 0.24, 0.22), c_olive)
	var boom_xf := Transform3D(Basis(Vector3.BACK, -0.21), Vector3(-23.04, GROUND_Y + 1.15, -364.20))
	_st_box_xf(st_vc, boom_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.12, 0.0)), Vector3(0.14, 0.24, 0.14), c_post)
	for bi in range(6):
		var col_b := c_red if (bi % 2 == 0) else c_white
		_st_box_xf(st_vc, boom_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24 + float(bi) * 0.48, 0.0)), Vector3(0.08, 0.48, 0.08), col_b)

	# ---- B. Compact Reinforced Guardhouse / Sentry Box (East side: X[-14.70..-11.90], Z[-367.48..-365.12]) ----
	# Shifted +1.30m East from -14.60 to -13.30 -> plinth (-14.78) & West window (-14.76) completely clear East buttress (-14.80)!
	var gh_x: float = -13.30
	var gh_z: float = -366.30
	WorldBuilderUtils.add_slab(_static_root, -14.78, -11.82, -367.65, -365.02, GROUND_Y + 0.10, 0.12, m_granite, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(gh_x, GROUND_Y + 1.56, gh_z), Vector3(2.80, 2.92, 2.36), m_conc, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(gh_x, GROUND_Y + 0.42, gh_z), Vector3(2.90, 0.64, 2.46), m_conc_dark, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(gh_x, GROUND_Y + 2.86, gh_z), Vector3(2.92, 0.16, 2.48), m_red, false, false)
	# Sloped armored overhanging concrete-steel sentry roof
	WorldBuilderUtils.add_box(_static_root, Vector3(gh_x, GROUND_Y + 3.12, gh_z), Vector3(3.30, 0.24, 2.86), m_steel, false, true)
	# Armored observation slit windows (South facing Jogging Track & West facing Entrance Walkway)
	_st_box(st_vc, Vector3(gh_x, GROUND_Y + 1.88, gh_z + 1.20), Vector3(2.05, 0.82, 0.08), c_post)
	_st_box(st_vc, Vector3(gh_x, GROUND_Y + 1.88, gh_z + 1.24), Vector3(1.86, 0.64, 0.04), c_glass_dark)
	_st_box(st_vc, Vector3(gh_x - 1.42, GROUND_Y + 1.88, gh_z), Vector3(0.08, 0.82, 1.56), c_post)
	_st_box(st_vc, Vector3(gh_x - 1.46, GROUND_Y + 1.88, gh_z), Vector3(0.04, 0.64, 1.38), c_glass_dark)
	# Subtle warm interior duty desk glow strip behind observation slit + comms whip antenna
	_st_box(st_emit, Vector3(gh_x, GROUND_Y + 2.12, gh_z + 1.25), Vector3(1.40, 0.05, 0.02), c_glow_warm)
	_st_cyl(st_vc, Vector3(gh_x + 1.05, GROUND_Y + 4.25, gh_z - 0.85), 0.02, 0.035, 2.10, c_wire, 6)
	# Guardhouse collider
	_add_box_collider(Vector3(gh_x, GROUND_Y + 1.62, gh_z), Vector3(2.90, 3.24, 2.46))

	# Compact West flank armored sentry bollard cluster at X = -25.0, Z = -366.2 (clear of walkway!)
	_st_box(st_vc, Vector3(-25.10, GROUND_Y + 0.56, -366.20), Vector3(1.10, 1.12, 1.10), c_olive)
	_st_box(st_vc, Vector3(-25.10, GROUND_Y + 1.16, -366.20), Vector3(1.18, 0.10, 1.18), c_post)
	_add_box_collider(Vector3(-25.10, GROUND_Y + 0.60, -366.20), Vector3(1.20, 1.20, 1.20))

	# ---- C. Low Perimeter Security Barbed-Wire / Steel Post Fence (X[-45.6..+5.6], Z[-393.6..-365.2]) ----
	var fx0: float = -45.6
	var fx1: float = 5.6
	var fz0: float = -393.6
	var fz1: float = -365.2

	# North fence run (Z = -393.6, X[-45.6..+5.6])
	_append_barbed_wire_fence_run(st_vc, Vector3(fx0, GROUND_Y, fz0), Vector3(fx1, GROUND_Y, fz0), Vector3(0.0, 0.0, -1.0), c_post, c_wire)
	# West fence run (X = -45.6, Z[-393.6..-365.2])
	_append_barbed_wire_fence_run(st_vc, Vector3(fx0, GROUND_Y, fz1), Vector3(fx0, GROUND_Y, fz0), Vector3(-1.0, 0.0, 0.0), c_post, c_wire)
	# East fence run (X = +5.6, Z[-393.6..-365.2])
	_append_barbed_wire_fence_run(st_vc, Vector3(fx1, GROUND_Y, fz0), Vector3(fx1, GROUND_Y, fz1), Vector3(1.0, 0.0, 0.0), c_post, c_wire)
	# South-West fence run (Z = -365.2, X[-45.6..-23.95] -> clean 6.4m+ South opening X[-23.2..-16.8]!)
	_append_barbed_wire_fence_run(st_vc, Vector3(-23.95, GROUND_Y, fz1), Vector3(fx0, GROUND_Y, fz1), Vector3(0.0, 0.0, 1.0), c_post, c_wire)
	# South-East fence run (Z = -365.2, X[-11.80..+5.6] -> joins cleanly to East side of shifted Guardhouse!)
	_append_barbed_wire_fence_run(st_vc, Vector3(fx1, GROUND_Y, fz1), Vector3(-11.80, GROUND_Y, fz1), Vector3(0.0, 0.0, 1.0), c_post, c_wire)

	# Combined fence perimeter colliders (strictly leaving South gate opening X[-23.2..-16.8] 100% open!)
	_add_box_collider(Vector3((fx0 + fx1) * 0.5, GROUND_Y + 1.20, fz0), Vector3(fx1 - fx0, 2.40, 0.36))
	_add_box_collider(Vector3(fx0, GROUND_Y + 1.20, (fz0 + fz1) * 0.5), Vector3(0.36, 2.40, fz1 - fz0))
	_add_box_collider(Vector3(fx1, GROUND_Y + 1.20, (fz0 + fz1) * 0.5), Vector3(0.36, 2.40, fz1 - fz0))
	_add_box_collider(Vector3((-45.6 + -23.95) * 0.5, GROUND_Y + 1.20, fz1), Vector3(21.65, 2.40, 0.36))
	_add_box_collider(Vector3((-11.80 + 5.6) * 0.5, GROUND_Y + 1.20, fz1), Vector3(17.40, 2.40, 0.36))


func _append_barbed_wire_fence_run(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	out_dir: Vector3,
	c_post: Color,
	c_wire: Color
) -> void:
	var seg := p1 - p0
	var length := seg.length()
	if length < 0.5:
		return
	var dir := seg / length
	var yaw := atan2(dir.x, dir.z)
	var mid := (p0 + p1) * 0.5
	var n_posts := maxi(int(round(length / 3.4)), 2)

	# Vertical steel fence posts + outward-angled 45-deg security razor-wire support arms
	for i in range(n_posts + 1):
		var u := float(i) / float(n_posts)
		var pp := p0.lerp(p1, u)
		_st_box(st, pp + Vector3(0.0, 1.00, 0.0), Vector3(0.09, 2.00, 0.09), c_post)
		# Outward top cantilever bracket arm (Y = 2.00 -> 2.38, tilted 42 deg outward)
		var arm_p := pp + Vector3(0.0, 2.16, 0.0) + out_dir * 0.16
		var arm_rot := Vector3(out_dir.z * 0.72, 0.0, -out_dir.x * 0.72)
		_st_box(st, arm_p, Vector3(0.06, 0.48, 0.06), c_post, arm_rot)

	# 3 Horizontal galvanized security rail / mesh tension bars + 3 top barbed-wire strands
	var rail_b := Basis(Vector3.UP, yaw)
	for ry: float in [0.55, 1.18, 1.88]:
		_st_box_xf(st, Transform3D(rail_b, mid + Vector3(0.0, ry, 0.0)), Vector3(0.04, 0.05, length), c_wire)
	for wi in range(3):
		var frac := float(wi + 1) / 3.0
		var wy := 2.02 + frac * 0.34
		var w_off := out_dir * (frac * 0.30)
		_st_box_xf(st, Transform3D(rail_b, mid + Vector3(0.0, wy, 0.0) + w_off), Vector3(0.03, 0.03, length), c_wire)


# ==============================================================================
# 4. MILITARY TECHNICAL DETAILS:
#    - 2 NBC Armored Air-Intake / Filtration Vent Stacks (East & West Shoulder Decks)
#    - Backup Diesel Generator Shed on West Flank (strictly inside X[-46..-38], Z[-378..-368])
# ==============================================================================

func _build_nbc_vents_and_generator_shed(st_vc: SurfaceTool, st_emit: SurfaceTool) -> void:
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_camo := WorldBuilderUtils.get_mat("camo_military")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	var c_olive := Color(0.30, 0.38, 0.24)
	var c_olive_dk := Color(0.21, 0.27, 0.18)
	var c_steel_dk := Color(0.20, 0.23, 0.26)
	var c_steel_lt := Color(0.56, 0.60, 0.64)
	var c_yellow := Color(0.92, 0.74, 0.14)
	var c_black := Color(0.11, 0.12, 0.14)
	var c_amber := Color(0.98, 0.68, 0.14)

	# ---- A. 2 NBC Armored Air-Intake / Filtration Vent Stacks on East & West Shoulder Decks ----
	# Positioned at X = -35.4 (West shoulder) and X = -4.6 (East shoulder), Z = -384.8, summit deck Y = 8.40
	for side_n: float in [-1.0, 1.0]:
		var nx := CX + side_n * 15.4
		var nz := -384.8
		# Reinforced concrete NBC plenum base plinth
		WorldBuilderUtils.add_box(_static_root, Vector3(nx, SUMMIT_Y + 0.45, nz), Vector3(3.10, 0.90, 2.70), m_conc_dark, false, true)
		# Armored military-camo NBC filter housing tower
		WorldBuilderUtils.add_box(_static_root, Vector3(nx, SUMMIT_Y + 1.65, nz), Vector3(2.45, 1.56, 2.05), m_camo, false, true)
		# Sloped armored blast-hood overhang protecting louvers from blast overpressure & tropical rain
		_st_box(st_vc, Vector3(nx, SUMMIT_Y + 2.52, nz), Vector3(2.84, 0.26, 2.44), c_olive_dk)
		_st_box(st_vc, Vector3(nx, SUMMIT_Y + 2.68, nz), Vector3(2.50, 0.12, 2.10), c_olive)
		# Heavy louvered blast-damper intake grilles on South & North faces
		for fz_off: float in [-1.04, 1.04]:
			_st_box(st_vc, Vector3(nx, SUMMIT_Y + 1.68, nz + fz_off), Vector3(1.85, 0.92, 0.08), c_steel_dk)
			for li in range(5):
				_st_box(st_vc, Vector3(nx, SUMMIT_Y + 1.34 + float(li) * 0.17, nz + fz_off * 1.04), Vector3(1.76, 0.05, 0.08), c_olive)
		# Twin cylindrical NBC cyclone pre-filter drums + gooseneck exhaust snorkels on roof of stack
		for dx_f: float in [-0.62, 0.62]:
			_st_cyl(st_vc, Vector3(nx + dx_f, SUMMIT_Y + 3.04, nz - 0.18), 0.26, 0.28, 0.72, c_olive, 10)
			_st_cyl(st_vc, Vector3(nx + dx_f, SUMMIT_Y + 3.42, nz - 0.18), 0.34, 0.30, 0.10, c_steel_dk, 10)
			_st_cyl(st_vc, Vector3(nx + dx_f, SUMMIT_Y + 2.98, nz + 0.56), 0.16, 0.18, 0.58, c_steel_lt, 8)
		# Yellow-black NBC hazard stripe trim around filter plinth
		_st_box(st_vc, Vector3(nx, SUMMIT_Y + 0.92, nz + 1.36), Vector3(2.40, 0.10, 0.04), c_yellow)

	# Secondary East flank armored electrical / fiber-optic cable vault doghouse (X = +3.2, Z = -380.0 -> inside X <= +5.6)
	WorldBuilderUtils.add_box(_static_root, Vector3(3.10, GROUND_Y + 0.95, -380.0), Vector3(2.10, 1.90, 3.20), m_conc_dark, false, true)
	_st_box(st_vc, Vector3(3.10, GROUND_Y + 1.94, -380.0), Vector3(2.30, 0.14, 3.40), c_olive_dk)
	_st_box(st_vc, Vector3(4.18, GROUND_Y + 0.92, -380.0), Vector3(0.08, 1.48, 1.05), c_steel_dk)
	_st_box(st_vc, Vector3(4.18, GROUND_Y + 0.20, -380.0), Vector3(0.10, 0.16, 2.90), c_yellow)
	_add_box_collider(Vector3(3.10, GROUND_Y + 0.98, -380.0), Vector3(2.20, 1.96, 3.30))

	# ---- B. Backup Diesel Generator Shed on West Flank (strictly inside X[-46..-38], Z[-378..-368]) ----
	# Positioned at X[-45.0..-40.6] (4.4m) x Z[-376.2..-369.0] (7.2m), roof Y = 5.56 -> meets West 45-deg berm cleanly!
	var gx: float = -42.80
	var gz: float = -372.60
	WorldBuilderUtils.add_slab(_static_root, -45.25, -40.40, -377.70, -368.75, GROUND_Y + 0.10, 0.12, m_conc, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(gx, GROUND_Y + 1.56, gz), Vector3(4.40, 2.96, 7.20), m_conc_dark, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(gx, GROUND_Y + 3.10, gz), Vector3(4.64, 0.24, 7.46), m_steel, false, true)
	# Military olive-camo armored radiator intake louvers & twin industrial steel access doors on West face (X = -45.0)
	_st_box(st_vc, Vector3(-45.03, GROUND_Y + 1.62, -371.10), Vector3(0.10, 2.26, 2.15), c_steel_dk)
	_st_box(st_vc, Vector3(-45.06, GROUND_Y + 1.62, -371.10), Vector3(0.06, 2.08, 0.06), c_black)
	_st_box(st_vc, Vector3(-45.03, GROUND_Y + 1.72, -374.35), Vector3(0.10, 1.68, 2.20), c_olive_dk)
	for l_g in range(6):
		_st_box(st_vc, Vector3(-45.08, GROUND_Y + 1.06 + float(l_g) * 0.25, -374.35), Vector3(0.06, 0.08, 2.05), c_olive)
	# Crisp yellow-black hazard warning stripe wrapping West & South generator shed fascia
	_st_box(st_vc, Vector3(-45.05, GROUND_Y + 0.36, gz), Vector3(0.08, 0.28, 7.16), c_black)
	for gi in range(11):
		var gy_z := lerpf(-375.8, -369.4, float(gi) / 10.0)
		_st_box(st_vc, Vector3(-45.09, GROUND_Y + 0.36, gy_z), Vector3(0.04, 0.26, 0.28), c_yellow, Vector3(0.46, 0.0, 0.0))
	_st_box(st_vc, Vector3(gx, GROUND_Y + 0.36, -368.96), Vector3(4.36, 0.28, 0.08), c_black)
	for gj in range(7):
		var gx_s := lerpf(-44.7, -40.9, float(gj) / 6.0)
		_st_box(st_vc, Vector3(gx_s, GROUND_Y + 0.36, -368.92), Vector3(0.28, 0.26, 0.04), c_yellow, Vector3(0.0, 0.0, 0.46))

	# Twin Heavy Cylindrical Industrial Exhaust Mufflers + Vertical Rain-Capped Exhaust Stacks on roof & North flank
	for mz_off: float in [-1.15, 1.15]:
		# Horizontal cylindrical silencer drum mounted atop generator roof
		_st_cyl_x(st_vc, Vector3(gx - 0.80, GROUND_Y + 3.68, gz + mz_off), 0.34, 2.10, c_steel_dk, 10)
		# Support saddle cradles
		_st_box(st_vc, Vector3(gx - 1.35, GROUND_Y + 3.36, gz + mz_off), Vector3(0.12, 0.36, 0.56), c_steel_lt)
		_st_box(st_vc, Vector3(gx - 0.25, GROUND_Y + 3.36, gz + mz_off), Vector3(0.12, 0.36, 0.56), c_steel_lt)
		# Vertical exhaust riser stack + angled rain flap cap (rises to Y = 7.45m!)
		_st_cyl(st_vc, Vector3(gx - 1.72, GROUND_Y + 4.38, gz + mz_off), 0.13, 0.15, 1.38, c_steel_lt, 8)
		_st_box(st_vc, Vector3(gx - 1.72, GROUND_Y + 5.10, gz + mz_off), Vector3(0.32, 0.06, 0.32), c_steel_dk, Vector3(0.0, 0.0, 0.28))

	# Auxiliary Horizontal Cylindrical Diesel Day-Tank in Concrete Spill-Containment Bund (strictly Z >= -377.7!)
	WorldBuilderUtils.add_box(_static_root, Vector3(-43.20, GROUND_Y + 0.34, -377.05), Vector3(3.40, 0.54, 1.35), m_conc, false, false)
	_st_cyl_x(st_vc, Vector3(-43.20, GROUND_Y + 0.94, -377.05), 0.48, 2.65, c_olive, 10)
	_st_box(st_vc, Vector3(-43.20, GROUND_Y + 0.94, -376.55), Vector3(2.40, 0.14, 0.04), c_yellow)
	# Subtle amber power-ready indicator lamp beside generator door (0 dynamic lights!)
	_st_box(st_emit, Vector3(-45.08, GROUND_Y + 2.86, -371.10), Vector3(0.08, 0.14, 0.24), c_amber)

	# Solid collider for Generator Shed + Diesel Day-Tank Bund
	_add_box_collider(Vector3(-42.85, GROUND_Y + 1.65, -373.20), Vector3(4.60, 3.30, 8.80))


# ==============================================================================
# 5. SUMMIT C4ISR ROOF DECK (Y = 8.40m):
#    - 1 Large White Geodesic Phased-Array Radome (R = 3.2m, center Y = 11.00, crown ~14.2m)
#    - Red Emissive Aviation Obstruction Beacon on crown (~14.8m)
#    - 2 Motorized Link-T / SATCOM Tracking Dishes (East & West pedestals, 1 DC each, no_batch=true)
# ==============================================================================

func _build_summit_radome_and_satcom_array(st_vc: SurfaceTool, st_beacon: SurfaceTool) -> void:
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	var c_radome_base := Color(0.92, 0.93, 0.94)
	var c_steel_dk := Color(0.24, 0.28, 0.32)
	var c_steel_lt := Color(0.64, 0.68, 0.72)
	var c_yellow := Color(0.90, 0.72, 0.14)

	# ---- A. Central Geodesic Phased-Array Radar Radome (X = -20.0, Z = -380.0) ----
	# Concrete cylindrical/octagonal pedestal base: Y = 8.40..10.80 (H = 2.40m)
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(CX, SUMMIT_Y + 0.30, CZ), 3.65, 3.80, 0.60, m_conc_dark, false, true, 12)
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(CX, SUMMIT_Y + 1.50, CZ), 3.12, 3.42, 1.80, m_conc, false, true, 12)
	# Steel radome mounting collar flange at Y = 10.75 + service catwalk ring railing
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(CX, SUMMIT_Y + 2.38, CZ), 3.22, 3.22, 0.18, m_steel, false, false, 16)
	# Pedestal maintenance access door silhouette on South face
	_st_box(st_vc, Vector3(CX, SUMMIT_Y + 1.05, CZ + 3.36), Vector3(0.92, 1.62, 0.12), c_steel_dk)
	_st_box(st_vc, Vector3(CX + 0.28, SUMMIT_Y + 1.05, CZ + 3.43), Vector3(0.08, 0.22, 0.06), c_steel_lt)

	# Faceted White Geodesic Phased-Array Radome Sphere (center Y = 11.00, R = 3.20m -> crown Y = 14.20m!)
	var radome_center := Vector3(CX, 11.00, CZ)
	_append_geodesic_radome(st_vc, radome_center, 3.20, 2, c_radome_base)

	# Slim crown lightning-arrester mast + Red Emissive Aviation Obstruction Beacon (Y = 14.20..15.05)
	_st_cyl(st_vc, Vector3(CX, 14.56, CZ), 0.04, 0.07, 0.72, c_steel_lt, 8)
	_st_cyl(st_vc, Vector3(CX, 14.28, CZ), 0.32, 0.44, 0.18, c_steel_dk, 10)
	_st_sphere(st_beacon, Vector3(CX, 14.98, CZ), 0.22, Color.WHITE, 10, 6)

	# Summit radome collider (prevents drones/helicopters clipping through the 14.2m dome)
	_add_box_collider(Vector3(CX, 11.30, CZ), Vector3(6.60, 5.80, 6.60))

	# ---- B. Tactical VHF/UHF/Link-T Whip & Lattice Comms Masts on Summit Corners ----
	for mx: float in [CX - 15.8, CX + 15.8]:
		var mz := -373.8
		_st_box(st_vc, Vector3(mx, SUMMIT_Y + 0.30, mz), Vector3(0.75, 0.60, 0.75), c_steel_dk)
		_st_cyl(st_vc, Vector3(mx, SUMMIT_Y + 2.80, mz), 0.04, 0.11, 4.80, c_steel_lt, 8)
		_st_box(st_vc, Vector3(mx, SUMMIT_Y + 4.30, mz), Vector3(1.50, 0.06, 0.06), c_steel_lt)
		_st_box(st_vc, Vector3(mx, SUMMIT_Y + 4.85, mz), Vector3(0.06, 0.06, 1.30), c_steel_lt)
		# Tiny red tip aviation marker on summit comms masts
		_st_sphere(st_beacon, Vector3(mx, SUMMIT_Y + 5.26, mz), 0.10, Color.WHITE, 6, 4)

	# ---- C. 2 Motorized Link-T / SATCOM Tracking Dishes Flanking West & East of Radome ----
	# West pedestal at (-30.5, 8.40, -378.8), East pedestal at (-9.5, 8.40, -378.8)
	var satcom_positions: Array[Vector3] = [
		Vector3(CX - 10.5, SUMMIT_Y, -378.8),
		Vector3(CX + 10.5, SUMMIT_Y, -378.8),
	]
	var dish_mesh := _build_satcom_dish_mesh()
	for si in range(satcom_positions.size()):
		var spos := satcom_positions[si]
		# Static concrete pedestal & azimuth turret column (batched in _static_root -> +0 DC!)
		WorldBuilderUtils.add_box(_static_root, spos + Vector3(0.0, 0.34, 0.0), Vector3(2.40, 0.68, 2.40), m_conc_dark, false, true)
		WorldBuilderUtils.add_cylinder(_static_root, spos + Vector3(0.0, 1.38, 0.0), 0.44, 0.58, 1.44, m_conc, false, true, 10)
		WorldBuilderUtils.add_cylinder(_static_root, spos + Vector3(0.0, 2.22, 0.0), 0.38, 0.46, 0.28, m_steel, false, false, 10)
		_st_box(st_vc, spos + Vector3(0.0, 0.70, 0.0), Vector3(2.48, 0.08, 2.48), c_yellow)
		_add_box_collider(spos + Vector3(0.0, 1.80, 0.0), Vector3(2.60, 3.60, 2.60))

		# 2-Axis Motorized Gimbal Hierarchy (strictly no_batch = true, 1 DC per dish, cast_shadow = OFF!)
		var az_piv := Node3D.new()
		az_piv.name = "SATCOM_Azimuth_%d" % si
		az_piv.position = spos + Vector3(0.0, 2.95, 0.0) # World Y = 11.35m (0 pedestal clip at 8..78 deg!)
		az_piv.set_meta("no_batch", true)
		add_child(az_piv)

		var el_piv := Node3D.new()
		el_piv.name = "SATCOM_Elevation_%d" % si
		el_piv.position = Vector3.ZERO
		el_piv.set_meta("no_batch", true)
		az_piv.add_child(el_piv)

		var dish_mi := MeshInstance3D.new()
		dish_mi.name = "AEWCSatcomDish_%s" % ("West" if si == 0 else "East")
		dish_mi.mesh = dish_mesh
		dish_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dish_mi.set_meta("no_batch", true)
		el_piv.add_child(dish_mi)

		_satcom_az_pivots.append(az_piv)
		_satcom_el_pivots.append(el_piv)
		_satcom_dish_meshes.append(dish_mi)


func _build_satcom_dish_mesh() -> ArrayMesh:
	# Parabolic Cassegrain Link-T / SATCOM tracking dish pointing along local +Z (R = 2.05m, 1 DC!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_dish_face := Color(0.91, 0.92, 0.93)
	var c_dish_rim := Color(0.76, 0.79, 0.82)
	var c_dish_back := Color(0.36, 0.41, 0.45)
	var c_yoke := Color(0.24, 0.28, 0.32)
	var c_olive := Color(0.30, 0.37, 0.24)
	var c_feed := Color(0.18, 0.21, 0.24)
	var c_gold := Color(0.86, 0.70, 0.20)

	# Rear elevation gimbal housing, compact counterweight & backing truss
	_st_box(st, Vector3(0.0, 0.0, -0.26), Vector3(0.70, 0.64, 0.54), c_yoke)
	_st_box(st, Vector3(0.0, -0.14, -0.52), Vector3(0.88, 0.32, 0.24), c_olive)
	_st_cyl_z(st, Vector3(0.0, 0.0, 0.06), 0.74, 0.20, c_dish_back, 12)

	# Parabolic reflector bowl (14 radial sectors x 3 concentric rings, concave front facing +Z!)
	var segs: int = 14
	var radii: PackedFloat32Array = PackedFloat32Array([0.0, 0.72, 1.42, 2.05])
	var depths: PackedFloat32Array = PackedFloat32Array([0.16, 0.25, 0.50, 0.86])
	var thick: float = 0.07

	for ri in range(radii.size() - 1):
		var r0 := radii[ri]
		var r1 := radii[ri + 1]
		var z0 := depths[ri]
		var z1 := depths[ri + 1]
		var face_col := c_dish_rim if (ri == radii.size() - 2) else c_dish_face
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var c0 := cos(a0); var s0 := sin(a0)
			var c1 := cos(a1); var s1 := sin(a1)

			var f00 := Vector3(r0 * c0, r0 * s0, z0)
			var f01 := Vector3(r0 * c1, r0 * s1, z0)
			var f10 := Vector3(r1 * c0, r1 * s0, z1)
			var f11 := Vector3(r1 * c1, r1 * s1, z1)

			var b00 := Vector3(r0 * c0, r0 * s0, z0 - thick)
			var b01 := Vector3(r0 * c1, r0 * s1, z0 - thick)
			var b10 := Vector3(r1 * c0, r1 * s0, z1 - thick)
			var b11 := Vector3(r1 * c1, r1 * s1, z1 - thick)

			var mid_a := (a0 + a1) * 0.5
			var rad_dir := Vector3(cos(mid_a), sin(mid_a), 0.0)
			var front_hint := (Vector3(0.0, 0.0, 1.0) - rad_dir * 0.35).normalized()
			var back_hint := -front_hint

			if ri == 0:
				_st_add_color_tri(st, f00, f10, f11, front_hint, face_col)
				_st_add_color_tri(st, b00, b11, b10, back_hint, c_dish_back)
			else:
				_st_add_color_quad(st, f00, f10, f11, f01, front_hint, face_col)
				_st_add_color_quad(st, b00, b01, b11, b10, back_hint, c_dish_back)

			if ri == radii.size() - 2:
				# Outer parabolic rim edge closing front to back
				_st_add_color_quad(st, f10, b10, b11, f11, rad_dir, c_yoke)

	# 4 Radial rear structural backing ribs + 4 front tripod feed-horn struts converging at focal point (0, 0, 1.48)
	var focal_pt := Vector3(0.0, 0.0, 1.48)
	for ki in range(4):
		var ka := float(ki) * (PI * 0.5) + PI * 0.25
		var anchor := Vector3(cos(ka) * 1.44, sin(ka) * 1.44, 0.50)
		_st_add_beam_between(st, anchor, focal_pt, 0.045, c_yoke)
		var back_a := Vector3(cos(ka) * 1.70, sin(ka) * 1.70, 0.54)
		var back_hub := Vector3(cos(ka) * 0.35, sin(ka) * 0.35, -0.22)
		_st_add_beam_between(st, back_a, back_hub, 0.07, c_yoke)

	# Cassegrain Link-T sub-reflector & golden microwave waveguide horn at focal point
	_st_cyl_z(st, Vector3(0.0, 0.0, 0.34), 0.16, 0.34, c_feed, 8)
	_st_cyl_z(st, focal_pt, 0.28, 0.14, c_feed, 10)
	_st_cyl_z(st, focal_pt + Vector3(0.0, 0.0, 0.09), 0.12, 0.08, c_gold, 8)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _m_vc_static)
	return mesh


# ==============================================================================
# 6. HARDWARE OCCLUDER AABBS (CONSERVATIVE, WORLD SPACE, >= 0.7M INSET!)
#    NEVER covers South blast-door tunnel recess X[-24.4..-15.6], Z[-370..-365]!
# ==============================================================================

func _populate_hardware_occluders() -> void:
	occluder_boxes.clear()
	# 1. Rear solid bunker core strictly North of blast-door tunnel (X[-37.2..-2.8], Y[2.40..7.80], Z[-387.2..-372.8])
	occluder_boxes.append(AABB(Vector3(-37.2, GROUND_Y, -387.2), Vector3(34.4, 5.40, 14.4)))
	# 2. Lower South-West solid berm wing (strictly West of portal cheek wall X = -24.4)
	occluder_boxes.append(AABB(Vector3(-40.5, GROUND_Y, -372.8), Vector3(15.2, 2.50, 2.4)))
	# 3. Lower South-East solid berm wing (strictly East of portal cheek wall X = -15.6)
	occluder_boxes.append(AABB(Vector3(-14.7, GROUND_Y, -372.8), Vector3(15.2, 2.50, 2.4)))


# ==============================================================================
# COMBINED STATICBODY3D COLLIDER HELPERS (LAYER 1, MASK 0)
# ==============================================================================

func _add_box_collider(center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	if _static_body == null:
		return
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	col.position = center
	if absf(yaw) > 0.0001:
		col.rotation.y = yaw
	_static_body.add_child(col)


func _add_bevel_ramp_collider(low_pos: Vector3, high_pos: Vector3, width: float) -> void:
	if _static_body == null:
		return
	var diff := high_pos - low_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02 or width < 0.05:
		return
	var mid := (low_pos + high_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)
	var thickness: float = 0.14
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))

	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(width, thickness, slope_len + 0.08)
	col.shape = shp
	col.basis = b
	col.position = mid - b.y * (thickness * 0.5)
	_static_body.add_child(col)


# ==============================================================================
# PROCEDURAL 1024x256 VIETNAMESE MILITARY SIGNBOARD TEXTURE GENERATOR
# ==============================================================================

func _add_full_sign_quad(st: SurfaceTool, center: Vector3, panel_size: Vector2, rot_y: float) -> void:
	var b := Basis(Vector3.UP, rot_y)
	var hw := panel_size.x * 0.5
	var hh := panel_size.y * 0.5
	var p_tl := center + b * Vector3(-hw,  hh, 0.0)
	var p_tr := center + b * Vector3( hw,  hh, 0.0)
	var p_br := center + b * Vector3( hw, -hh, 0.0)
	var p_bl := center + b * Vector3(-hw, -hh, 0.0)
	var n := (b * Vector3(0.0, 0.0, 1.0)).normalized()
	_st_add_uv_quad(
		st,
		p_tl, p_tr, p_br, p_bl,
		n,
		Vector2(0.002, 0.006), Vector2(0.998, 0.006),
		Vector2(0.998, 0.994), Vector2(0.002, 0.994)
	)


static func _generate_military_sign_texture() -> ImageTexture:
	var img := Image.create(SIGN_TEX_W, SIGN_TEX_H, false, Image.FORMAT_RGBA8)
	var c_crimson := Color(0.64, 0.08, 0.08, 1.0)
	var c_crimson_dk := Color(0.46, 0.05, 0.05, 1.0)
	var c_gold := Color(0.98, 0.84, 0.22, 1.0)
	var c_ivory := Color(0.98, 0.97, 0.92, 1.0)

	img.fill(c_crimson)

	# Outer & inner formal Vietnamese military crimson-and-gold double border
	img.fill_rect(Rect2i(0, 0, SIGN_TEX_W, 14), c_gold)
	img.fill_rect(Rect2i(0, SIGN_TEX_H - 14, SIGN_TEX_W, 14), c_gold)
	img.fill_rect(Rect2i(0, 0, 14, SIGN_TEX_H), c_gold)
	img.fill_rect(Rect2i(SIGN_TEX_W - 14, 0, 14, SIGN_TEX_H), c_gold)

	img.fill_rect(Rect2i(18, 18, SIGN_TEX_W - 36, 4), c_crimson_dk)
	img.fill_rect(Rect2i(18, SIGN_TEX_H - 22, SIGN_TEX_W - 36, 4), c_crimson_dk)
	img.fill_rect(Rect2i(22, 24, SIGN_TEX_W - 44, 3), c_gold)
	img.fill_rect(Rect2i(22, SIGN_TEX_H - 27, SIGN_TEX_W - 44, 3), c_gold)
	img.fill_rect(Rect2i(22, 24, 3, SIGN_TEX_H - 48), c_gold)
	img.fill_rect(Rect2i(SIGN_TEX_W - 25, 24, 3, SIGN_TEX_H - 48), c_gold)

	# Flanking 5-pointed Vietnamese Military Gold Stars
	_px_fill_star5(img, 66.0, 128.0, 28.0, 11.5, c_gold)
	_px_fill_star5(img, 958.0, 128.0, 28.0, 11.5, c_gold)

	# Subtle divider rule between title and subtitle
	img.fill_rect(Rect2i(136, 146, SIGN_TEX_W - 272, 3), Color(0.92, 0.74, 0.18, 1.0))

	# Full-diacritic Vietnamese Military Uppercase Title & Subtitle
	_px_draw_text_fit(
		img,
		"HẦM CHỈ HUY CẢNH BÁO SỚM & PHÒNG KHÔNG",
		512.0, 60.0, 816.0, 22.0, 54.0, 5.2, 5.6, c_gold
	)
	_px_draw_text_fit(
		img,
		"TRUNG TÂM TÁC CHIẾN AEW&C · C4ISR TRƯỜNG SA",
		512.0, 178.0, 810.0, 14.5, 34.0, 3.8, 3.4, c_ivory
	)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# PURE-CPU SURFACETOOL GEOMETRY HELPERS (OUTWARD CW WINDING GUARANTEED!)
# ==============================================================================

static func _commit_st_mesh(st: SurfaceTool, mat: Material, node_name: String, cast_shadow: bool) -> MeshInstance3D:
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	return mi


static func _st_add_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	out_normal: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv3: Vector2
) -> void:
	var n := out_normal.normalized()
	if (p1 - p0).cross(p2 - p0).dot(n) < 0.0:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
	else:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)


static func _st_add_world_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	hint_normal: Vector3
) -> void:
	var g_norm := (p2 - p0).cross(p1 - p0)
	if g_norm.length_squared() < 1e-8:
		g_norm = hint_normal
	if g_norm.dot(hint_normal) < 0.0:
		g_norm = -g_norm
	var n := g_norm.normalized()
	var s := 0.22
	var uv0 := Vector2(p0.x * s, (p0.z + p0.y) * s)
	var uv1 := Vector2(p1.x * s, (p1.z + p1.y) * s)
	var uv2 := Vector2(p2.x * s, (p2.z + p2.y) * s)
	var uv3 := Vector2(p3.x * s, (p3.z + p3.y) * s)
	_st_add_uv_quad(st, p0, p1, p2, p3, n, uv0, uv1, uv2, uv3)


static func _st_add_sloped_rib(
	st: SurfaceTool,
	p_bot: Vector3,
	p_top: Vector3,
	width: float,
	depth: float,
	side_axis: Vector3
) -> void:
	var along := (p_top - p_bot).normalized()
	var side := side_axis.normalized()
	var out_n := side.cross(along).normalized()
	if out_n.y < 0.0:
		out_n = -out_n
	var hw := width * 0.5
	var b_l0 := p_bot - side * hw
	var b_r0 := p_bot + side * hw
	var b_l1 := b_l0 + out_n * depth
	var b_r1 := b_r0 + out_n * depth
	var t_l0 := p_top - side * hw
	var t_r0 := p_top + side * hw
	var t_l1 := t_l0 + out_n * depth
	var t_r1 := t_r0 + out_n * depth
	# Front face, left cheek, right cheek, top cap
	_st_add_world_uv_quad(st, t_l1, t_r1, b_r1, b_l1, out_n)
	_st_add_world_uv_quad(st, t_l0, t_l1, b_l1, b_l0, -side)
	_st_add_world_uv_quad(st, t_r1, t_r0, b_r0, b_r1, side)
	_st_add_world_uv_quad(st, t_l0, t_r0, t_r1, t_l1, along)


static func _st_add_color_tri(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	hint_normal: Vector3,
	col: Color
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	if n.dot(hint_normal) < 0.0:
		n = -n
	n = n.normalized()
	if (p1 - p0).cross(p2 - p0).dot(n) < 0.0:
		st.set_color(col); st.set_normal(n); st.add_vertex(p0)
		st.set_color(col); st.set_normal(n); st.add_vertex(p1)
		st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	else:
		st.set_color(col); st.set_normal(n); st.add_vertex(p0)
		st.set_color(col); st.set_normal(n); st.add_vertex(p2)
		st.set_color(col); st.set_normal(n); st.add_vertex(p1)


static func _st_add_color_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	hint_normal: Vector3,
	col: Color
) -> void:
	_st_add_color_tri(st, p0, p1, p2, hint_normal, col)
	_st_add_color_tri(st, p0, p2, p3, hint_normal, col)


static func _st_add_beam_between(st: SurfaceTool, a: Vector3, b: Vector3, thickness: float, col: Color) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.005:
		return
	var fwd := diff / length
	var up_ref := Vector3.RIGHT if absf(fwd.y) > 0.94 else Vector3.UP
	var right := up_ref.cross(fwd).normalized()
	var up := fwd.cross(right).normalized()
	var xf := Transform3D(Basis(right, up, fwd), (a + b) * 0.5)
	_st_box_xf(st, xf, Vector3(thickness, thickness, length), col)


static func _append_geodesic_radome(
	st: SurfaceTool,
	center: Vector3,
	radius: float,
	subdiv: int,
	base_col: Color
) -> void:
	# Faceted frequency-2 geodesic icosphere radome (320 crisp triangular composite panels!)
	var t := (1.0 + sqrt(5.0)) * 0.5
	var raw_v: Array[Vector3] = [
		Vector3(-1,  t,  0).normalized(), Vector3( 1,  t,  0).normalized(),
		Vector3(-1, -t,  0).normalized(), Vector3( 1, -t,  0).normalized(),
		Vector3( 0, -1,  t).normalized(), Vector3( 0,  1,  t).normalized(),
		Vector3( 0, -1, -t).normalized(), Vector3( 0,  1, -t).normalized(),
		Vector3( t,  0, -1).normalized(), Vector3( t,  0,  1).normalized(),
		Vector3(-t,  0, -1).normalized(), Vector3(-t,  0,  1).normalized(),
	]
	var tris: Array[Array] = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	var cur_tris: Array[Array] = []
	for tr: Array in tris:
		cur_tris.append([raw_v[int(tr[0])], raw_v[int(tr[1])], raw_v[int(tr[2])]])

	for _s in range(maxi(subdiv, 1)):
		var next_tris: Array[Array] = []
		for tr: Array in cur_tris:
			var a: Vector3 = tr[0]
			var b: Vector3 = tr[1]
			var c: Vector3 = tr[2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			next_tris.append([a, ab, ca])
			next_tris.append([b, bc, ab])
			next_tris.append([c, ca, bc])
			next_tris.append([ab, bc, ca])
		cur_tris = next_tris

	for ti in range(cur_tris.size()):
		var tr: Array = cur_tris[ti]
		var d0: Vector3 = tr[0]
		var d1: Vector3 = tr[1]
		var d2: Vector3 = tr[2]
		# Trim lowest cap cleanly inside concrete collar (radome sits into pedestal at Y = 10.75)
		var avg_y := (d0.y + d1.y + d2.y) / 3.0
		if avg_y < -0.58:
			continue
		var p0 := center + d0 * radius
		var p1 := center + d1 * radius
		var p2 := center + d2 * radius
		var out_n := ((d0 + d1 + d2) / 3.0).normalized()
		# Subtle deterministic composite fiberglass panel tone modulation for crisp geodesic facets
		var shade := 0.965 + float((ti * 37) % 7) * 0.009
		var col := Color(
			clampf(base_col.r * shade, 0.0, 1.0),
			clampf(base_col.g * shade, 0.0, 1.0),
			clampf(base_col.b * shade, 0.0, 1.0)
		)
		_st_add_color_tri(st, p0, p1, p2, out_n, col)


static func _st_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_box_xf(st, Transform3D(Basis.from_euler(rot_euler), pos), sz, col)


static func _st_box_xf(st: SurfaceTool, xf: Transform3D, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var b := xf.basis
	var o := xf.origin
	var faces: Array[Array] = [
		[Vector3(-hx,  hy,  hz), Vector3( hx,  hy,  hz), Vector3( hx, -hy,  hz), Vector3(-hx, -hy,  hz), Vector3( 0,  0,  1)],
		[Vector3( hx,  hy, -hz), Vector3(-hx,  hy, -hz), Vector3(-hx, -hy, -hz), Vector3( hx, -hy, -hz), Vector3( 0,  0, -1)],
		[Vector3( hx,  hy,  hz), Vector3( hx,  hy, -hz), Vector3( hx, -hy, -hz), Vector3( hx, -hy,  hz), Vector3( 1,  0,  0)],
		[Vector3(-hx,  hy, -hz), Vector3(-hx,  hy,  hz), Vector3(-hx, -hy,  hz), Vector3(-hx, -hy, -hz), Vector3(-1,  0,  0)],
		[Vector3(-hx,  hy, -hz), Vector3( hx,  hy, -hz), Vector3( hx,  hy,  hz), Vector3(-hx,  hy,  hz), Vector3( 0,  1,  0)],
		[Vector3(-hx, -hy,  hz), Vector3( hx, -hy,  hz), Vector3( hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3( 0, -1,  0)],
	]
	for f: Array in faces:
		var v0 := o + b * (f[0] as Vector3)
		var v1 := o + b * (f[1] as Vector3)
		var v2 := o + b * (f[2] as Vector3)
		var v3 := o + b * (f[3] as Vector3)
		var n := (b * (f[4] as Vector3)).normalized()
		st.set_color(col); st.set_normal(n); st.add_vertex(v0)
		st.set_color(col); st.set_normal(n); st.add_vertex(v1)
		st.set_color(col); st.set_normal(n); st.add_vertex(v2)
		st.set_color(col); st.set_normal(n); st.add_vertex(v0)
		st.set_color(col); st.set_normal(n); st.add_vertex(v2)
		st.set_color(col); st.set_normal(n); st.add_vertex(v3)


static func _st_cyl(st: SurfaceTool, pos: Vector3, top_r: float, bot_r: float, h: float, col: Color, segs: int = 8) -> void:
	_st_cyl_xf(st, Transform3D(Basis.IDENTITY, pos), top_r, bot_r, h, col, segs)


static func _st_cyl_x(st: SurfaceTool, pos: Vector3, radius: float, length: float, col: Color, segs: int = 10) -> void:
	_st_cyl_xf(st, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), pos), radius, radius, length, col, segs)


static func _st_cyl_z(st: SurfaceTool, pos: Vector3, radius: float, length: float, col: Color, segs: int = 10) -> void:
	_st_cyl_xf(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos), radius, radius, length, col, segs)


static func _st_cyl_xf(
	st: SurfaceTool,
	xf: Transform3D,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 8
) -> void:
	var s := maxi(segs, 4)
	var hh := h * 0.5
	var b := xf.basis
	var o := xf.origin
	var slope_y := (bot_r - top_r) / maxf(h, 0.001)
	var top_c := o + b * Vector3(0.0, hh, 0.0)
	var bot_c := o + b * Vector3(0.0, -hh, 0.0)
	var n_up := (b * Vector3.UP).normalized()
	var n_dn := (b * Vector3.DOWN).normalized()

	for i in range(s):
		var a0 := (float(i) / float(s)) * TAU
		var a1 := (float(i + 1) / float(s)) * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var t0 := o + b * Vector3(top_r * c0,  hh, top_r * s0)
		var t1 := o + b * Vector3(top_r * c1,  hh, top_r * s1)
		var b0 := o + b * Vector3(bot_r * c0, -hh, bot_r * s0)
		var b1 := o + b * Vector3(bot_r * c1, -hh, bot_r * s1)
		var n0 := (b * Vector3(c0, slope_y, s0)).normalized()
		var n1 := (b * Vector3(c1, slope_y, s1)).normalized()
		st.set_color(col); st.set_normal(n0); st.add_vertex(t0)
		st.set_color(col); st.set_normal(n0); st.add_vertex(b0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(t1)
		st.set_color(col); st.set_normal(n1); st.add_vertex(t1)
		st.set_color(col); st.set_normal(n0); st.add_vertex(b0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(b1)
		if top_r > 0.001:
			st.set_color(col); st.set_normal(n_up); st.add_vertex(top_c)
			st.set_color(col); st.set_normal(n_up); st.add_vertex(t0)
			st.set_color(col); st.set_normal(n_up); st.add_vertex(t1)
		if bot_r > 0.001:
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(bot_c)
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(b1)
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(b0)


static func _st_sphere(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	var s := maxi(segs, 6)
	var r := maxi(rings, 3)
	for yi in range(r):
		var phi0 := (float(yi) / float(r)) * PI
		var phi1 := (float(yi + 1) / float(r)) * PI
		var sp0 := sin(phi0); var cp0 := cos(phi0)
		var sp1 := sin(phi1); var cp1 := cos(phi1)
		for xi in range(s):
			var a0 := (float(xi) / float(s)) * TAU
			var a1 := (float(xi + 1) / float(s)) * TAU
			var d00 := Vector3(cos(a0) * sp0, cp0, sin(a0) * sp0)
			var d10 := Vector3(cos(a1) * sp0, cp0, sin(a1) * sp0)
			var d01 := Vector3(cos(a0) * sp1, cp1, sin(a0) * sp1)
			var d11 := Vector3(cos(a1) * sp1, cp1, sin(a1) * sp1)
			if yi > 0:
				st.set_color(col); st.set_normal(d00); st.add_vertex(pos + d00 * rad)
				st.set_color(col); st.set_normal(d01); st.add_vertex(pos + d01 * rad)
				st.set_color(col); st.set_normal(d10); st.add_vertex(pos + d10 * rad)
			if yi < r - 1:
				st.set_color(col); st.set_normal(d10); st.add_vertex(pos + d10 * rad)
				st.set_color(col); st.set_normal(d01); st.add_vertex(pos + d01 * rad)
				st.set_color(col); st.set_normal(d11); st.add_vertex(pos + d11 * rad)


# ==============================================================================
# ANTI-ALIASED VIETNAMESE UPPERCASE STROKE FONT RENDERER (FULL DIACRITICS + '&')
# ==============================================================================

static func _px_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a := clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.01:
		return
	if a >= 0.98:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(Color(col.r, col.g, col.b, 1.0), a))


static func _px_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + 1.0)))
	var max_d := r + 0.65
	var max_d2 := max_d * max_d
	for y in range(iy0, iy1 + 1):
		var dy := float(y) - cy
		var dy2 := dy * dy
		for x in range(ix0, ix1 + 1):
			var dx := float(x) - cx
			var d2 := dx * dx + dy2
			if d2 < max_d2:
				_px_blend(img, x, y, col, clampf(max_d - sqrt(d2), 0.0, 1.0))


static func _px_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var abx := x1 - x0
	var aby := y1 - y0
	var inv_len_sq := 1.0 / maxf(abx * abx + aby * aby, 0.0001)
	var rad := half_t + 0.55
	var rad2 := rad * rad
	var pad := half_t + 1.2
	var ix0 := maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0 := maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y in range(iy0, iy1 + 1):
		var py := float(y) - y0
		for x in range(ix0, ix1 + 1):
			var px := float(x) - x0
			var t := clampf((px * abx + py * aby) * inv_len_sq, 0.0, 1.0)
			var dx := px - abx * t
			var dy := py - aby * t
			var d2 := dx * dx + dy * dy
			if d2 < rad2:
				_px_blend(img, x, y, col, clampf(rad - sqrt(d2), 0.0, 1.0))


static func _px_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var rr := r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * rr, cy + sin(ang) * rr))
	var ix0 := maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


static func _px_decompose_vn_char(ch: String) -> Array:
	match ch:
		"Á": return ["A", "", "acute"]
		"À": return ["A", "", "grave"]
		"Ả": return ["A", "", "hook"]
		"Ã": return ["A", "", "tilde"]
		"Ạ": return ["A", "", "dot"]
		"Ă": return ["A", "breve", ""]
		"Ắ": return ["A", "breve", "acute"]
		"Ằ": return ["A", "breve", "grave"]
		"Ẳ": return ["A", "breve", "hook"]
		"Ẵ": return ["A", "breve", "tilde"]
		"Ặ": return ["A", "breve", "dot"]
		"Â": return ["A", "circ", ""]
		"Ấ": return ["A", "circ", "acute"]
		"Ầ": return ["A", "circ", "grave"]
		"Ẩ": return ["A", "circ", "hook"]
		"Ẫ": return ["A", "circ", "tilde"]
		"Ậ": return ["A", "circ", "dot"]
		"Đ": return ["D", "bar", ""]
		"É": return ["E", "", "acute"]
		"È": return ["E", "", "grave"]
		"Ẻ": return ["E", "", "hook"]
		"Ẽ": return ["E", "", "tilde"]
		"Ẹ": return ["E", "", "dot"]
		"Ê": return ["E", "circ", ""]
		"Ế": return ["E", "circ", "acute"]
		"Ề": return ["E", "circ", "grave"]
		"Ể": return ["E", "circ", "hook"]
		"Ễ": return ["E", "circ", "tilde"]
		"Ệ": return ["E", "circ", "dot"]
		"Í": return ["I", "", "acute"]
		"Ì": return ["I", "", "grave"]
		"Ỉ": return ["I", "", "hook"]
		"Ĩ": return ["I", "", "tilde"]
		"Ị": return ["I", "", "dot"]
		"Ó": return ["O", "", "acute"]
		"Ò": return ["O", "", "grave"]
		"Ỏ": return ["O", "", "hook"]
		"Õ": return ["O", "", "tilde"]
		"Ọ": return ["O", "", "dot"]
		"Ô": return ["O", "circ", ""]
		"Ố": return ["O", "circ", "acute"]
		"Ồ": return ["O", "circ", "grave"]
		"Ổ": return ["O", "circ", "hook"]
		"Ỗ": return ["O", "circ", "tilde"]
		"Ộ": return ["O", "circ", "dot"]
		"Ơ": return ["O", "horn", ""]
		"Ớ": return ["O", "horn", "acute"]
		"Ờ": return ["O", "horn", "grave"]
		"Ở": return ["O", "horn", "hook"]
		"Ỡ": return ["O", "horn", "tilde"]
		"Ợ": return ["O", "horn", "dot"]
		"Ú": return ["U", "", "acute"]
		"Ù": return ["U", "", "grave"]
		"Ủ": return ["U", "", "hook"]
		"Ũ": return ["U", "", "tilde"]
		"Ụ": return ["U", "", "dot"]
		"Ư": return ["U", "horn", ""]
		"Ứ": return ["U", "horn", "acute"]
		"Ừ": return ["U", "horn", "grave"]
		"Ử": return ["U", "horn", "hook"]
		"Ữ": return ["U", "horn", "tilde"]
		"Ự": return ["U", "horn", "dot"]
		"Ý": return ["Y", "", "acute"]
		"Ỳ": return ["Y", "", "grave"]
		"Ỷ": return ["Y", "", "hook"]
		"Ỹ": return ["Y", "", "tilde"]
		"Ỵ": return ["Y", "", "dot"]
		_: return [ch, "", ""]


static func _px_char_width_scale(base_ch: String) -> float:
	if base_ch == "I" or base_ch == ":" or base_ch == "." or base_ch == "·":
		return 0.42
	if base_ch == "(" or base_ch == ")" or base_ch == "/" or base_ch == "-":
		return 0.65
	if base_ch == "1":
		return 0.68
	if base_ch == "&":
		return 1.05
	return 1.0


static func _px_measure_text_width(text: String, char_w: float, gap: float) -> float:
	var total := 0.0
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			total += char_w * 0.56
			continue
		var info := _px_decompose_vn_char(ch)
		total += char_w * _px_char_width_scale(str(info[0])) + gap
	return maxf(0.0, total - gap)


static func _px_draw_text_fit(
	img: Image,
	text: String,
	center_x: float,
	start_y: float,
	max_w: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var tw := _px_measure_text_width(text, char_w, gap)
	var cw := char_w
	var gp := gap
	var sw := stroke_w
	if tw > max_w and tw > 1.0:
		var ratio := max_w / tw
		cw *= ratio
		gp *= ratio
		sw = maxf(stroke_w * sqrt(ratio), 1.8)
		tw = _px_measure_text_width(text, cw, gp)
	_px_draw_text_left(img, text, center_x - tw * 0.5, start_y, cw, char_h, gp, sw, col)


static func _px_draw_text_left(
	img: Image,
	text: String,
	start_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var cx := start_x
	var ht := stroke_w * 0.5
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var info := _px_decompose_vn_char(ch)
		var base_ch := str(info[0])
		var mod := str(info[1])
		var tone := str(info[2])
		var w := char_w * _px_char_width_scale(base_ch)

		_px_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)

		var mx := cx + w * 0.5
		var ah := char_h * 0.19
		var tone_y := start_y - ah * 0.35

		if mod == "bar":
			_px_thick_line(img, cx - w * 0.14, start_y + char_h * 0.50, cx + w * 0.54, start_y + char_h * 0.50, ht * 0.85, col)
		elif mod == "circ":
			_px_thick_line(img, mx - w * 0.28, start_y - ah * 0.28, mx, start_y - ah * 1.05, ht * 0.72, col)
			_px_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.28, start_y - ah * 0.28, ht * 0.72, col)
			tone_y = start_y - ah * 1.18
		elif mod == "breve":
			_px_thick_line(img, mx - w * 0.26, start_y - ah * 0.92, mx, start_y - ah * 0.30, ht * 0.72, col)
			_px_thick_line(img, mx, start_y - ah * 0.30, mx + w * 0.26, start_y - ah * 0.92, ht * 0.72, col)
			tone_y = start_y - ah * 1.12
		elif mod == "horn":
			_px_thick_line(img, cx + w * 0.88, start_y + char_h * 0.10, cx + w * 1.12, start_y - ah * 0.25, ht * 0.72, col)
			_px_thick_line(img, cx + w * 1.12, start_y - ah * 0.25, cx + w * 1.04, start_y + char_h * 0.24, ht * 0.65, col)

		if tone == "acute":
			var tx := mx + (w * 0.20 if mod == "circ" else 0.0)
			_px_thick_line(img, tx - w * 0.10, tone_y, tx + w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "grave":
			var tx := mx - (w * 0.20 if mod == "circ" else 0.0)
			_px_thick_line(img, tx + w * 0.10, tone_y, tx - w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "hook":
			var tx := mx + (w * 0.18 if mod == "circ" else 0.0)
			_px_thick_line(img, tx - w * 0.12, tone_y - ah * 0.85, tx + w * 0.14, tone_y - ah * 0.95, ht * 0.65, col)
			_px_thick_line(img, tx + w * 0.14, tone_y - ah * 0.95, tx + w * 0.04, tone_y - ah * 0.10, ht * 0.65, col)
		elif tone == "tilde":
			var tx := mx
			_px_thick_line(img, tx - w * 0.26, tone_y - ah * 0.20, tx - w * 0.06, tone_y - ah * 0.78, ht * 0.66, col)
			_px_thick_line(img, tx - w * 0.06, tone_y - ah * 0.78, tx + w * 0.08, tone_y - ah * 0.26, ht * 0.66, col)
			_px_thick_line(img, tx + w * 0.08, tone_y - ah * 0.26, tx + w * 0.26, tone_y - ah * 0.82, ht * 0.66, col)
		elif tone == "dot":
			_px_fill_circle(img, mx, start_y + char_h + ah * 0.72, ht * 0.92, col)

		cx += w + gap


static func _px_draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	if ch == "·":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.50, ht * 1.45, col)
		return
	if ch == ":":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.30, ht * 1.15, col)
		_px_fill_circle(img, x + w * 0.5, y + h * 0.74, ht * 1.15, col)
		return
	if ch == ".":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.92, ht * 1.15, col)
		return

	var segs: Array[Array] = []
	match ch:
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"B":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.76, 0.0], [0.76, 0.0, 0.94, 0.16], [0.94, 0.16, 0.94, 0.36],
				[0.94, 0.36, 0.76, 0.48], [0.0, 0.48, 0.82, 0.48], [0.82, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.86],
				[1.0, 0.86, 0.82, 1.0], [0.82, 1.0, 0.0, 1.0]]
		"C":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0], [0.78, 1.0, 0.96, 0.82]]
		"D":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.68, 0.0], [0.68, 0.0, 1.0, 0.24], [1.0, 0.24, 1.0, 0.76],
				[1.0, 0.76, 0.68, 1.0], [0.68, 1.0, 0.0, 1.0]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.82, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"F":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"J":
			segs = [[0.84, 0.0, 0.84, 0.80], [0.84, 0.80, 0.64, 1.0], [0.64, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.82]]
		"K":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.96, 0.0, 0.06, 0.52], [0.28, 0.42, 1.0, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.68], [0.50, 0.68, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.54], [0.78, 0.54, 0.0, 0.54]]
		"Q":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0],
				[0.64, 0.72, 1.04, 1.04]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"U":
			segs = [[0.0, 0.0, 0.0, 0.80], [0.0, 0.80, 0.20, 1.0], [0.20, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.80], [1.0, 0.80, 1.0, 0.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"W":
			segs = [[0.0, 0.0, 0.22, 1.0], [0.22, 1.0, 0.50, 0.38], [0.50, 0.38, 0.78, 1.0], [0.78, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"Z":
			segs = [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.0, 1.0], [0.0, 1.0, 1.0, 1.0]]
		"0":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"1":
			segs = [[0.18, 0.22, 0.55, 0.0], [0.55, 0.0, 0.55, 1.0], [0.15, 1.0, 0.92, 1.0]]
		"2":
			segs = [[0.06, 0.22, 0.24, 0.0], [0.24, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.38],
				[0.98, 0.38, 0.04, 1.0], [0.04, 1.0, 1.0, 1.0]]
		"3":
			segs = [[0.08, 0.14, 0.26, 0.0], [0.26, 0.0, 0.80, 0.0], [0.80, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.36],
				[0.98, 0.36, 0.76, 0.48], [0.36, 0.48, 0.78, 0.48], [0.78, 0.48, 1.0, 0.64], [1.0, 0.64, 1.0, 0.84],
				[1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.84]]
		"4":
			segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.04, 0.68], [0.04, 0.68, 1.0, 0.68]]
		"5":
			segs = [[0.94, 0.0, 0.08, 0.0], [0.08, 0.0, 0.06, 0.44], [0.06, 0.44, 0.78, 0.44], [0.78, 0.44, 0.98, 0.60],
				[0.98, 0.60, 0.98, 0.84], [0.98, 0.84, 0.78, 1.0], [0.78, 1.0, 0.20, 1.0], [0.20, 1.0, 0.04, 0.84]]
		"6":
			segs = [[0.90, 0.12, 0.72, 0.0], [0.72, 0.0, 0.24, 0.0], [0.24, 0.0, 0.04, 0.22], [0.04, 0.22, 0.04, 0.82],
				[0.04, 0.82, 0.24, 1.0], [0.24, 1.0, 0.78, 1.0], [0.78, 1.0, 0.98, 0.82], [0.98, 0.82, 0.98, 0.60],
				[0.98, 0.60, 0.78, 0.46], [0.78, 0.46, 0.04, 0.46]]
		"7":
			segs = [[0.04, 0.0, 0.98, 0.0], [0.98, 0.0, 0.34, 1.0]]
		"8":
			segs = [[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.16], [0.96, 0.16, 0.96, 0.34], [0.96, 0.34, 0.78, 0.48],
				[0.78, 0.48, 0.22, 0.48], [0.22, 0.48, 0.04, 0.34], [0.04, 0.34, 0.04, 0.16], [0.04, 0.16, 0.22, 0.0],
				[0.22, 0.48, 0.02, 0.64], [0.02, 0.64, 0.02, 0.84], [0.02, 0.84, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0],
				[0.78, 1.0, 0.98, 0.84], [0.98, 0.84, 0.98, 0.64], [0.98, 0.64, 0.78, 0.48]]
		"9":
			segs = [[0.96, 0.52, 0.22, 0.52], [0.22, 0.52, 0.02, 0.36], [0.02, 0.36, 0.02, 0.16], [0.02, 0.16, 0.22, 0.0],
				[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.18], [0.96, 0.18, 0.96, 0.82], [0.96, 0.82, 0.76, 1.0],
				[0.76, 1.0, 0.16, 1.0]]
		"&":
			segs = [
				[0.64, 0.22, 0.58, 0.04], [0.58, 0.04, 0.32, 0.04], [0.32, 0.04, 0.20, 0.16],
				[0.20, 0.16, 0.22, 0.34], [0.22, 0.34, 0.42, 0.48], [0.64, 0.22, 0.42, 0.48],
				[0.42, 0.48, 0.96, 1.00], [0.42, 0.48, 0.10, 0.62], [0.10, 0.62, 0.04, 0.80],
				[0.04, 0.80, 0.18, 0.98], [0.18, 0.98, 0.46, 1.00], [0.46, 1.00, 0.72, 0.86],
				[0.72, 0.86, 0.94, 0.54],
			]
		"-":
			segs = [[0.14, 0.50, 0.86, 0.50]]
		"/":
			segs = [[0.88, 0.0, 0.12, 1.0]]
		"(":
			segs = [[0.76, 0.0, 0.32, 0.26], [0.32, 0.26, 0.32, 0.74], [0.32, 0.74, 0.76, 1.0]]
		")":
			segs = [[0.24, 0.0, 0.68, 0.26], [0.68, 0.26, 0.68, 0.74], [0.68, 0.74, 0.24, 1.0]]
	for sg: Array in segs:
		_px_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)
