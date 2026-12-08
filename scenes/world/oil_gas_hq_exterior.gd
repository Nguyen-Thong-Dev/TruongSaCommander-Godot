extends Node3D
class_name OilGasHQExterior

## v8.4.0 Wave 1 - Offshore Oil & Gas Operations HQ Exterior ("Tru So Dieu Hanh Dau Khi Bien Dong").
## Verified Rank #1 empty coastal plot: X[107.0..133.0], Z[-224.0..-206.0], Y = 2.40m (center (120.0, 2.40, -215.0)).
## Clearances: >= 3.6m North of Pagoda coping (Z = -203.0), >= 3.9m South of KamAZ North Corridor (Z = -229.1..-230.0),
## 42m South of Helipad H (128, -266), 0 tree overlaps (synced with FloraMultiMesh exclusions).
##
## Metal iOS 30/60 FPS Guardrails:
## - Pure-CPU WorldBuilderUtils geometry using shared WorldBuilderUtils.get_mat(...) PBR materials,
##   batched via WorldBuilderUtils.batch_static_meshes(_static_root, 0.0) -> merges into IslandMergedMajorBatches
##   in MainWorld for +0 net Major Draw Calls!
## - Exactly 1 crisp procedural Vietnamese signboard QuadMesh (512x128 LANCZOS-downsampled from 1024x256,
##   statically cached, cast_shadow = OFF, visibility_range_end = 155.0) -> +1 DC inside 155m, 0 DC beyond.
## - ONE combined StaticBody3D (collision_layer = 1, collision_mask = 0) with beveled apron curbs,
##   100% open front porch door_pos = (118.0, 2.48, -222.0), return_pos = (118.0, 2.48, -224.4),
##   and unobstructed KamAZ fuel pickup lane at (132.0, 2.48, -229.0).
## - Exposes occluder_boxes: Array[AABB] + get_occluder_boxes() -> Array[AABB] matching MainWorld._build_hardware_occluder().
## - STRICTLY 0 dynamic outdoor lights, 0 lightmaps, 0 subviewports, 0 _process overhead,
##   0 Unicode emojis / non-ASCII arrows, and complete _exit_tree() cleanup (0 ObjectDB leaks).

const GROUND_Y: float = 2.40
const APRON_Y: float = 2.48
const WALKWAY_Y: float = 2.465

const PLOT_CENTER := Vector3(120.0, GROUND_Y, -215.0)
const BLDG_CX: float = 118.0
const BLDG_CZ: float = -215.0
const BLDG_W: float = 19.0   # X[108.5..127.5]
const BLDG_D: float = 13.0   # Z[-221.5..-208.5]
const BLDG_TOP_Y: float = 10.20

const DOOR_WORLD_POS := Vector3(118.0, 2.48, -222.0)
const RETURN_WORLD_POS := Vector3(118.0, 2.48, -224.4)
const RETURN_YAW: float = 0.0
const KAMAZ_PICKUP_POS := Vector3(132.0, 2.48, -229.0)

const SIGN_SRC_W: int = 1024
const SIGN_SRC_H: int = 256
const SIGN_OUT_W: int = 512
const SIGN_OUT_H: int = 128

## Statically cached crisp procedural Vietnamese signboard texture (released cleanly in _exit_tree / clear_caches)
static var _cached_sign_tex: ImageTexture = null


static func clear_caches() -> void:
	_cached_sign_tex = null

## Hardware occluder AABBs in WORLD SPACE consumed by MainWorld._build_hardware_occluder()
var occluder_boxes: Array[AABB] = []

## Owned scene roots & signboard resources
var _static_root: Node3D = null
var _static_body: StaticBody3D = null
var _sign_mat: StandardMaterial3D = null
var _sign_mi: MeshInstance3D = null
var _static_batched_dc: int = 0


# ==============================================================================
# LIFECYCLE
# ==============================================================================

func _ready() -> void:
	add_to_group("oil_gas_hq_exterior")

	_static_body = StaticBody3D.new()
	_static_body.name = "OilGasHQStaticCollider"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 0
	add_child(_static_body)

	_static_root = Node3D.new()
	_static_root.name = "OilGasHQStaticArch"
	add_child(_static_root)

	# 1. Concrete Forecourt, Apron, Yellow Safety Curb Striping & North Entry Path
	_build_forecourt_apron_and_entry_path()

	# 2. 2-Story Modern Coastal Oil & Gas HQ Building (X[108.5..127.5], Z[-221.5..-208.5], Y=2.40..10.20m)
	_build_hq_building_shell_and_facades()

	# 3. Recessed Covered North Entrance Porch & Double Glass Automatic Doors (door_pos = (118.0, 2.48, -222.0))
	_build_north_entrance_porch_and_doors()

	# 4. Rooftop Satellite VSAT Dome, Corporate Oil-Flame Emblem Spire (Y=10.2..12.2m) & Mechanical Deck
	_build_rooftop_vsat_spire_and_deck()

	# 5. East Internal Fuel Transfer Skid (X[128.2..132.4], Z[-221.0..-211.0]) serving KamAZ lane (132, 2.48, -229)
	_build_east_fuel_transfer_skid()

	# 5b. North-East 1F Roof-Wall Electrical Service Cabinet, Ceramic Insulator Bracket & 22kV/0.4kV Service Drop
	_build_electrical_service_drop()

	# 6. Hardware Occluder AABB (center (118.0, 6.2, -215.0), size (18.2, 7.2, 12.2), strictly inside solid core)
	_populate_hardware_occluders()

	# 7. Batch all shared-material PBR geometry purely on CPU -> merges into IslandMergedMajorBatches (+0 Major DC!)
	var b_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_static_root, 0.0, true)
	_static_batched_dc = int(b_stats.get("after", 0))

	# 8. Crisp Vietnamese Fascia Signboard QuadMesh above entrance (1 DC, vis_end = 155m, cast_shadow = OFF)
	_build_entrance_signboard_quad()


func _exit_tree() -> void:
	if _sign_mat != null:
		_sign_mat.albedo_texture = null
	_sign_mat = null
	_sign_mi = null
	_cached_sign_tex = null
	_static_root = null
	_static_body = null
	occluder_boxes.clear()


# ==============================================================================
# PUBLIC API
# ==============================================================================

func get_occluder_boxes() -> Array[AABB]:
	return occluder_boxes


func get_door_world_pos() -> Vector3:
	return DOOR_WORLD_POS


func get_return_world_pos() -> Vector3:
	return RETURN_WORLD_POS


func get_kamaz_pickup_world_pos() -> Vector3:
	return KAMAZ_PICKUP_POS


func get_draw_call_estimate() -> Dictionary:
	# All _static_root shared-material batches merge into IslandMergedMajorBatches (+0 net island Major DC)
	return {
		"static_batched_local": _static_batched_dc,
		"signboard_quad_dc": 1,
		"estimated_net_island_dc": 1,
	}


# ==============================================================================
# 1. CONCRETE FORECOURT, APRON, YELLOW CURB STRIPING & NORTH PEDESTRIAN PATH
#    Apron: X[107.5..132.8], Z[-225.2..-206.6], top Y = 2.48m (center Y = 2.42m)
#    North Path: X[115.6..120.4], Z[-226.45..-225.20], top Y = 2.465m
# ==============================================================================

func _build_forecourt_apron_and_entry_path() -> void:
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_grass := WorldBuilderUtils.get_mat("crop_green")

	# Main concrete apron slab (center Y = 2.42m, thickness = 0.12m, bottom = 2.36m embedded in 2.40m grass, top = 2.48m)
	WorldBuilderUtils.add_slab(_static_root, 107.5, 132.8, -225.2, -206.6, APRON_Y, 0.12, m_conc, false)
	_add_box_collider(Vector3(120.15, 2.42, -215.90), Vector3(25.30, 0.12, 18.60))

	# Smooth beveled grass-to-apron curb ramps on all 4 sides (zero 8cm step snag for player/vehicles!)
	_add_bevel_ramp_collider(Vector3(107.05, GROUND_Y, -215.90), Vector3(107.50, APRON_Y, -215.90), 18.60)
	_add_bevel_ramp_collider(Vector3(133.25, GROUND_Y, -215.90), Vector3(132.80, APRON_Y, -215.90), 18.60)
	_add_bevel_ramp_collider(Vector3(120.15, GROUND_Y, -206.15), Vector3(120.15, APRON_Y, -206.60), 25.30)
	_add_bevel_ramp_collider(Vector3(111.55, GROUND_Y, -225.65), Vector3(111.55, APRON_Y, -225.20), 8.10)
	_add_bevel_ramp_collider(Vector3(126.60, GROUND_Y, -225.65), Vector3(126.60, APRON_Y, -225.20), 12.40)

	# North pedestrian entry walkway connecting forecourt (Z = -225.2) toward North corridor (Z = -226.45, inside flora box!)
	WorldBuilderUtils.add_slab(_static_root, 115.6, 120.4, -226.45, -225.20, WALKWAY_Y, 0.10, m_plaza, false)
	# Subtle dark concrete edge curbs along entry path (flush, non-colliding, cast_shadow = OFF)
	WorldBuilderUtils.add_slab(_static_root, 115.36, 115.60, -226.45, -225.20, WALKWAY_Y + 0.012, 0.11, m_conc_dark, false)
	WorldBuilderUtils.add_slab(_static_root, 120.40, 120.64, -226.45, -225.20, WALKWAY_Y + 0.012, 0.11, m_conc_dark, false)
	_add_box_collider(Vector3(118.0, WALKWAY_Y - 0.05, -225.825), Vector3(4.80, 0.10, 1.25))
	_add_bevel_ramp_collider(Vector3(118.0, GROUND_Y, -226.90), Vector3(118.0, WALKWAY_Y, -226.45), 4.80)
	_add_bevel_ramp_collider(Vector3(118.0, WALKWAY_Y, -225.36), Vector3(118.0, APRON_Y, -225.18), 4.80)
	_add_bevel_ramp_collider(Vector3(115.18, GROUND_Y, -225.825), Vector3(115.60, WALKWAY_Y, -225.825), 1.25)
	_add_bevel_ramp_collider(Vector3(120.82, GROUND_Y, -225.825), Vector3(120.40, WALKWAY_Y, -225.825), 1.25)

	# Granite reception carpet running cleanly from entry path through return_pos (118, -224.4) to door_pos (118, -222.0)
	WorldBuilderUtils.add_slab(_static_root, 115.6, 120.4, -225.16, -221.50, APRON_Y + 0.008, 0.024, m_granite, false)

	# Perimeter Yellow Safety Curb Striping (all cast_shadow = OFF, 8mm proud -> 0 Z-fighting!)
	var sy: float = APRON_Y + 0.009
	# North curb left & right of pedestrian entry path
	WorldBuilderUtils.add_box(_static_root, Vector3(111.45, sy, -225.06), Vector3(7.60, 0.016, 0.16), m_yellow, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(124.25, sy, -225.06), Vector3(7.40, 0.016, 0.16), m_yellow, false, false)
	# West, South & East perimeter yellow safety lines
	WorldBuilderUtils.add_box(_static_root, Vector3(107.66, sy, -215.90), Vector3(0.16, 0.016, 18.28), m_yellow, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(120.15, sy, -206.76), Vector3(24.96, 0.016, 0.16), m_yellow, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(132.64, sy, -215.90), Vector3(0.16, 0.016, 18.28), m_yellow, false, false)

	# East Fuel Transfer Zone safety boundary box (X[128.0..132.5], Z[-225.0..-221.6]) facing KamAZ pickup (132, 2.48, -229)
	WorldBuilderUtils.add_box(_static_root, Vector3(130.25, sy, -225.02), Vector3(4.50, 0.016, 0.22), m_yellow, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(128.08, sy, -223.30), Vector3(0.16, 0.016, 3.40), m_yellow, false, false)
	# Crisp alternating yellow safety warning chevrons along North fuel transfer apron edge
	for ci in range(4):
		var cx_tick: float = 128.65 + float(ci) * 1.05
		WorldBuilderUtils.add_box(_static_root, Vector3(cx_tick, sy, -224.20), Vector3(0.55, 0.016, 0.16), m_yellow, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(cx_tick, sy, -223.25), Vector3(0.55, 0.016, 0.14), m_orange, false, false)

	# Subtle pedestrian entry path flanking accent stripes (100% flush & walkable)
	WorldBuilderUtils.add_box(_static_root, Vector3(115.72, APRON_Y + 0.014, -223.35), Vector3(0.10, 0.012, 3.60), m_orange, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(120.28, APRON_Y + 0.014, -223.35), Vector3(0.10, 0.012, 3.60), m_orange, false, false)

	# Flanking Low Architectural Coastal Planter Boxes on North Forecourt (strictly outside porch X[115.5..120.5]!)
	for px: float in [111.6, 124.4]:
		var pz: float = -223.60
		WorldBuilderUtils.add_box(_static_root, Vector3(px, APRON_Y + 0.24, pz), Vector3(2.40, 0.48, 0.86), m_white, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(px, APRON_Y + 0.50, pz), Vector3(2.50, 0.08, 0.94), m_granite, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(px, APRON_Y + 0.46, pz), Vector3(2.12, 0.08, 0.62), m_soil, false, false)
		# Neatly trimmed coastal ornamental hedge blocks inside planter
		WorldBuilderUtils.add_box(_static_root, Vector3(px, APRON_Y + 0.64, pz), Vector3(2.04, 0.30, 0.56), m_grass, false, false)
		# Subtle orange accent stripe along front of planter
		WorldBuilderUtils.add_box(_static_root, Vector3(px, APRON_Y + 0.24, pz - 0.44), Vector3(2.00, 0.08, 0.03), m_orange, false, false)
		_add_box_collider(Vector3(px, APRON_Y + 0.36, pz), Vector3(2.46, 0.72, 0.92))


# ==============================================================================
# 2. 2-STORY MODERN COASTAL OIL & GAS HQ BUILDING
#    Footprint: X[108.5..127.5] (19.0m), Z[-221.5..-208.5] (13.0m), Y = 2.40..10.20m
# ==============================================================================

func _build_hq_building_shell_and_facades() -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_glow := WorldBuilderUtils.get_mat("window_glow")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	# ---- A. Solid Building Core Collider (strictly Z[-221.5..-208.5], leaves door_pos Z=-222.0 0.50m clear!) ----
	_add_box_collider(Vector3(BLDG_CX, 6.34, BLDG_CZ), Vector3(BLDG_W, 7.72, BLDG_D))

	# ---- B. Structural White Concrete Core, Granite Plinth & Projecting Slab Cornices ----
	# Granite base plinth skirt around building (Y = 2.48..3.06m), split at North entrance X[115.6..120.4]
	WorldBuilderUtils.add_box(_static_root, Vector3(112.00, 2.77, -221.56), Vector3(7.24, 0.58, 0.24), m_granite, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(124.00, 2.77, -221.56), Vector3(7.24, 0.58, 0.24), m_granite, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 2.77, -208.44), Vector3(BLDG_W + 0.24, 0.58, 0.24), m_granite, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(108.44, 2.77, BLDG_CZ), Vector3(0.24, 0.58, BLDG_D + 0.12), m_granite, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(127.56, 2.77, BLDG_CZ), Vector3(0.24, 0.58, BLDG_D + 0.12), m_granite, false, false)

	# Main 2-story white concrete architectural volume (Y = 2.48..9.60m, cast_shadow = ON)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 6.04, BLDG_CZ), Vector3(BLDG_W, 7.12, BLDG_D), m_white, false, true)

	# Expressive Floor-2 horizontal concrete sun-shading belt course (Y = 5.96..6.22m, +0.42m overhang)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 6.09, BLDG_CZ), Vector3(BLDG_W + 0.84, 0.26, BLDG_D + 0.84), m_white, false, true)
	# Subtle recessed dark steel shadow reveal strip under 2F belt course
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 5.93, BLDG_CZ), Vector3(BLDG_W + 0.44, 0.08, BLDG_D + 0.44), m_steel, false, false)

	# Main roof cornice overhang slab (Y = 9.52..9.82m, +0.56m tropical rain overhang)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 9.67, BLDG_CZ), Vector3(BLDG_W + 1.12, 0.30, BLDG_D + 1.12), m_white, false, true)

	# Roofline architectural parapet walls (Y = 9.82..10.20m) enclosing mechanical deck
	var par_y: float = 10.01
	var par_h: float = 0.38
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, par_y, -221.33), Vector3(BLDG_W, par_h, 0.34), m_white, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, par_y, -208.67), Vector3(BLDG_W, par_h, 0.34), m_white, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(108.67, par_y, BLDG_CZ), Vector3(0.34, par_h, BLDG_D - 0.68), m_white, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(127.33, par_y, BLDG_CZ), Vector3(0.34, par_h, BLDG_D - 0.68), m_white, false, true)
	# Dark steel parapet coping caps (Y = 10.20..10.28m) + signature energy-orange upper frieze band (trimmed at 4 corners -> 0 Z-fighting!)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 10.24, -221.33), Vector3(BLDG_W + 0.14, 0.08, 0.42), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 10.24, -208.67), Vector3(BLDG_W + 0.14, 0.08, 0.42), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(108.67, 10.24, BLDG_CZ), Vector3(0.42, 0.08, BLDG_D - 0.76), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(127.33, 10.24, BLDG_CZ), Vector3(0.42, 0.08, BLDG_D - 0.76), m_steel, false, false)
	# Signature Energy-Orange horizontal corporate crown stripe wrapping upper cornice edge
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 9.96, -221.54), Vector3(BLDG_W + 0.14, 0.18, 0.06), m_orange, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 9.96, -208.46), Vector3(BLDG_W + 0.14, 0.18, 0.06), m_orange, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(108.46, 9.96, BLDG_CZ), Vector3(0.06, 0.18, BLDG_D + 0.02), m_orange, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(127.54, 9.96, BLDG_CZ), Vector3(0.06, 0.18, BLDG_D + 0.02), m_orange, false, false)

	# Flat dark concrete waterproof rooftop deck slab (Y = 9.54..9.66m)
	WorldBuilderUtils.add_slab(_static_root, 108.84, 127.16, -221.16, -208.84, 9.66, 0.12, m_conc_dark, false)

	# ---- C. Deep Ocean-Navy Reflective Window Ribbon Bands + Night-Synced Warm Glow Panes ----
	# North Front Facade (Z = -221.50, outward normal = -Z):
	# 1F West Wing (X[109.5..114.4]) & 1F East Wing (X[121.6..126.5]), Y = 3.55..5.45m
	_add_facade_window_ribbon_z(-221.50, -1.0, 109.50, 114.40, 3.55, 5.45, 3, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_z(-221.50, -1.0, 121.60, 126.50, 3.55, 5.45, 3, m_glass, m_glow, m_steel)
	# 2F Panoramic Command Ribbon (Y = 7.05..9.15m - cleanly above entrance fascia top 6.86m, mullions stacked 1:1 with 1F!)
	_add_facade_window_ribbon_z(-221.50, -1.0, 109.50, 114.40, 7.05, 9.15, 3, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_z(-221.50, -1.0, 115.20, 120.80, 7.05, 9.15, 4, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_z(-221.50, -1.0, 121.60, 126.50, 7.05, 9.15, 3, m_glass, m_glow, m_steel)

	# South Facade (Z = -208.50, facing Pagoda, outward normal = +Z, 1F/2F bays aligned 1:1 to intermediate fins!)
	_add_facade_window_ribbon_z(-208.50, 1.0, 109.50, 117.40, 3.55, 5.45, 4, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_z(-208.50, 1.0, 118.60, 126.50, 3.55, 5.45, 4, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_z(-208.50, 1.0, 109.50, 117.40, 6.75, 9.05, 4, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_z(-208.50, 1.0, 118.60, 126.50, 6.75, 9.05, 4, m_glass, m_glow, m_steel)

	# West Facade (X = 108.50, facing Central Plaza, outward normal = -X):
	_add_facade_window_ribbon_x(108.50, -1.0, -220.40, -209.60, 3.55, 5.45, 5, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_x(108.50, -1.0, -220.40, -209.60, 6.75, 9.05, 5, m_glass, m_glow, m_steel)

	# East Facade (X = 127.50, facing Fuel Skid & Brigade 147, outward normal = +X):
	_add_facade_window_ribbon_x(127.50, 1.0, -220.40, -209.60, 3.55, 5.45, 5, m_glass, m_glow, m_steel)
	_add_facade_window_ribbon_x(127.50, 1.0, -220.40, -209.60, 6.75, 9.05, 5, m_glass, m_glow, m_steel)

	# ---- D. Signature Energy-Orange Vertical Architectural Accent Fins (cast_shadow = OFF, 1:1 on piers/mullions!) ----
	# North Front Facade: 6 vertical energy-orange fins on corner piers, actual bay-1/2 mullions & entrance portal piers
	for fx_n: float in [109.00, 111.133, 114.69, 121.31, 124.867, 127.00]:
		var is_portal_n: bool = absf(fx_n - BLDG_CX) < 4.0
		var is_mullion_n: bool = absf(fx_n - 111.133) < 0.05 or absf(fx_n - 124.867) < 0.05
		var proj_z: float = 0.44 if is_portal_n else 0.36
		var fin_w_n: float = 0.18 if is_mullion_n else 0.22
		WorldBuilderUtils.add_box(
			_static_root,
			Vector3(fx_n, 6.42, -221.50 - proj_z * 0.5),
			Vector3(fin_w_n, 6.72, proj_z),
			m_orange,
			false,
			false
		)
	# South Rear Facade: 4 vertical energy-orange fins on corner piers & exact center mullions (113.45 / 122.55)
	for fx_s: float in [109.00, 113.45, 122.55, 127.00]:
		var fin_w_s: float = 0.18 if (absf(fx_s - BLDG_CX) < 6.0) else 0.22
		WorldBuilderUtils.add_box(_static_root, Vector3(fx_s, 6.42, -208.32), Vector3(fin_w_s, 6.72, 0.36), m_orange, false, false)
	# West & East Side Facades: twin vertical energy-orange accent fins aligned exactly to bay mullions
	for fz_side: float in [-218.24, -211.76]:
		WorldBuilderUtils.add_box(_static_root, Vector3(108.32, 6.42, fz_side), Vector3(0.36, 6.72, 0.18), m_orange, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(127.68, 6.42, fz_side), Vector3(0.36, 6.72, 0.18), m_orange, false, false)

	# Subtle wall-mounted coastal AC outdoor units on South rear service wall (strictly clear of walkways!)
	WorldBuilderUtils.add_ac_unit(_static_root, Vector3(111.2, 3.20, -208.50), 0.0)
	WorldBuilderUtils.add_ac_unit(_static_root, Vector3(124.8, 3.20, -208.50), 0.0)


# ==============================================================================
# 3. RECESSED COVERED NORTH ENTRANCE PORCH & DOUBLE GLASS AUTOMATIC DOORS
#    Clear porch: X[115.5..120.5], Z = -222.0, door_pos = (118.0, 2.48, -222.0)
#    return_pos = (118.0, 2.48, -224.4), 100% obstacle-free!
# ==============================================================================

func _build_north_entrance_porch_and_doors() -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_glow := WorldBuilderUtils.get_mat("window_glow")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_led_white := WorldBuilderUtils.get_mat("beacon_white")

	# ---- A. Overhead Covered Entrance Portico Canopy & Signboard Fascia Bulkhead ----
	# Headroom underneath = 2.90m (Y = 2.48..5.38m), canopy spans X[114.8..121.2], Z[-223.35..-221.50]
	# Main structural white concrete canopy box + signboard mounting header (Y = 5.38..6.86m)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 6.12, -222.425), Vector3(6.40, 1.48, 1.85), m_white, false, true)
	# Crisp dark steel soffit underside ceiling panel & energy-orange side edge cheeks cleanly clear of portal fins & canopy
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 5.36, -222.425), Vector3(6.16, 0.06, 1.72), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(114.69, 6.12, -222.655), Vector3(0.22, 1.48, 1.42), m_orange, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(121.31, 6.12, -222.655), Vector3(0.22, 1.48, 1.42), m_orange, false, false)
	# Metallic gold signboard mounting bezel frame on North portal fascia (batched into gold -> +0 DC!)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 6.12, -223.38), Vector3(5.60, 1.40, 0.06), m_gold, false, false)
	# Top dark steel flashing cap along canopy header (Y = 6.86..6.92m, cleanly below 2F windows at Y = 7.05m!)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 6.89, -222.425), Vector3(6.82, 0.08, 1.92), m_steel, false, false)

	# Recessed unshaded LED soffit light troughs under covered porch (0 dynamic lights!)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 5.32, -222.15), Vector3(4.20, 0.03, 0.16), m_led_white, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 5.32, -222.85), Vector3(4.20, 0.03, 0.16), m_led_white, false, false)

	# ---- B. Twin Architectural Canopy Columns strictly OUTSIDE clear opening X[115.5..120.5] ----
	for col_x: float in [115.10, 120.90]:
		var col_z: float = -223.12
		# Granite base collar
		WorldBuilderUtils.add_box(_static_root, Vector3(col_x, APRON_Y + 0.24, col_z), Vector3(0.46, 0.48, 0.46), m_granite, false, false)
		# Crisp white concrete shaft
		WorldBuilderUtils.add_box(_static_root, Vector3(col_x, 4.16, col_z), Vector3(0.36, 2.46, 0.36), m_white, false, true)
		# Signature vertical energy-orange inlay strip on North face of each column
		WorldBuilderUtils.add_box(_static_root, Vector3(col_x, 4.16, col_z - 0.19), Vector3(0.10, 2.34, 0.03), m_orange, false, false)
		# Column capital collar
		WorldBuilderUtils.add_box(_static_root, Vector3(col_x, 5.33, col_z), Vector3(0.44, 0.12, 0.44), m_steel, false, false)
		# Compact column collider (inner clearance between columns = 5.36m wide!)
		_add_box_collider(Vector3(col_x, 3.98, col_z), Vector3(0.44, 3.00, 0.44))

	# ---- C. Recessed Modern Corporate Glass Entrance Portal (flush at Z = -221.50, non-colliding trim!) ----
	# Flanking recessed reveal jamb pilasters creating a crisp shadowed portal frame (X = 115.40 & 120.60)
	for jx: float in [115.40, 120.60]:
		WorldBuilderUtils.add_box(_static_root, Vector3(jx, 3.93, -221.62), Vector3(0.34, 2.90, 0.28), m_white, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(jx, 3.93, -221.77), Vector3(0.10, 2.84, 0.03), m_orange, false, false)

	# Full-width anodized dark navy steel curtain-wall portal frame (X[115.65..120.35], Y[2.48..5.35])
	var dz: float = -221.54
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 5.30, dz), Vector3(4.74, 0.12, 0.14), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 4.78, dz), Vector3(4.74, 0.10, 0.12), m_steel, false, false)
	for mx: float in [115.68, 116.72, 118.00, 119.28, 120.32]:
		WorldBuilderUtils.add_box(_static_root, Vector3(mx, 3.90, dz), Vector3(0.09, 2.82, 0.12), m_steel, false, false)

	# Warm night-glowing transom fanlight across entire entrance head (Y = 4.84..5.24m)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, 5.04, dz + 0.02), Vector3(4.56, 0.38, 0.04), m_glow, false, false)

	# Flanking fixed sidelite glass panels (X[115.72..116.68] & X[119.32..120.28])
	for sx: float in [116.20, 119.80]:
		WorldBuilderUtils.add_box(_static_root, Vector3(sx, 3.63, dz + 0.02), Vector3(0.92, 2.24, 0.04), m_glass, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(sx, 3.70, dz + 0.005), Vector3(0.68, 1.72, 0.02), m_glow, false, false)

	# Twin sliding/double automatic corporate entrance door leaves (X[116.76..117.96] & X[118.04..119.24])
	for side_d: float in [-1.0, 1.0]:
		var lx: float = BLDG_CX + side_d * 0.62
		WorldBuilderUtils.add_box(_static_root, Vector3(lx, 3.62, dz + 0.01), Vector3(1.16, 2.24, 0.05), m_glass, false, false)
		# Interior warm reception glow visible through glass doors (8mm North of glass face -> 0 Z-fighting!)
		WorldBuilderUtils.add_box(_static_root, Vector3(lx, 3.68, dz - 0.013), Vector3(0.92, 1.80, 0.016), m_glow, false, false)
		# Lower brushed stainless kickplate & vertical push-pull bar handles
		WorldBuilderUtils.add_box(_static_root, Vector3(lx, 2.66, dz - 0.02), Vector3(1.12, 0.30, 0.02), m_stainless, false, false)
		WorldBuilderUtils.add_cylinder(_static_root, Vector3(BLDG_CX + side_d * 0.14, 3.55, dz - 0.07), 0.022, 0.022, 0.72, m_stainless, false, false, 8)
		# Subtle gold corporate door decal bar at eye level
		WorldBuilderUtils.add_box(_static_root, Vector3(lx, 3.82, dz - 0.02), Vector3(0.96, 0.045, 0.016), m_gold, false, false)

	# Sleek flush dark rubber welcome mat directly inside threshold (Z = -221.85, non-colliding)
	WorldBuilderUtils.add_box(_static_root, Vector3(BLDG_CX, APRON_Y + 0.014, -221.85), Vector3(2.60, 0.012, 0.56), WorldBuilderUtils.get_mat("rubber_black"), false, false)


# ==============================================================================
# 4. ROOFTOP SATELLITE VSAT DOME, CORPORATE OIL-FLAME SPIRE & MECHANICAL DECK
#    Height envelope: Y = 9.66..12.20m (cast_shadow = OFF on small rooftop details)
# ==============================================================================

func _build_rooftop_vsat_spire_and_deck() -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_solar := WorldBuilderUtils.get_mat("solar_panel")
	var m_ac := WorldBuilderUtils.get_mat("ac_offwhite")
	var m_grille := WorldBuilderUtils.get_mat("dark_grille")
	var m_beacon_red := WorldBuilderUtils.get_mat("beacon_red")

	var deck_y: float = 9.66

	# ---- A. Rooftop Maritime Satellite VSAT Radome (West-Center: X = 113.0, Z = -215.5, top Y = 12.15m) ----
	var vx: float = 113.0
	var vz: float = -215.5
	# Concrete equipment pad
	WorldBuilderUtils.add_box(_static_root, Vector3(vx, deck_y + 0.16, vz), Vector3(2.80, 0.32, 2.80), m_conc_dark, false, false)
	# Tapered steel radome pedestal tower + stainless collar flange
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(vx, deck_y + 0.72, vz), 0.72, 0.90, 0.80, m_steel, false, false, 12)
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(vx, deck_y + 1.15, vz), 0.96, 0.96, 0.12, m_stainless, false, false, 12)
	# Composite white VSAT geodesic/smooth spherical radome (SphereMesh natively CPU-batched into white_paint!)
	var radome_sm := SphereMesh.new()
	radome_sm.radius = 1.00
	radome_sm.height = 2.00
	radome_sm.radial_segments = 14
	radome_sm.rings = 8
	radome_sm.material = m_white
	var radome_mi := MeshInstance3D.new()
	radome_mi.name = "RooftopVSATRadome"
	radome_mi.mesh = radome_sm
	radome_mi.position = Vector3(vx, deck_y + 1.50, vz) # Top = 9.66 + 2.50 = 12.16m
	radome_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(radome_mi)
	# Signature energy-orange equatorial collar ring on VSAT radome
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(vx, deck_y + 1.50, vz), 1.015, 1.015, 0.08, m_orange, false, false, 14)

	# ---- B. Corporate Oil-Flame Emblem Spire (North-Center Rooftop Landmark: X = 118.0, Z = -220.4, Y = 10.20..12.20m) ----
	var sx: float = BLDG_CX
	var sz: float = -220.40
	# Stepped architectural plinth bridging roof deck & North parapet
	WorldBuilderUtils.add_box(_static_root, Vector3(sx, 10.02, sz), Vector3(2.60, 0.72, 1.50), m_white, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(sx, 10.42, sz), Vector3(2.20, 0.14, 1.24), m_stainless, false, false)
	# Sculptural 3D Energy-Orange & Gold Stylized Oil Flame + Ocean-Navy Wave Emblem (Y = 10.48..12.02m)
	_build_oil_flame_emblem_sculpture(Vector3(sx, 10.48, sz), m_orange, m_gold, m_glass, m_stainless)
	# Slender stainless finial mast rising cleanly to Y = 12.16m + red aviation obstruction tip at Y = 12.20m (0 lights!)
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(sx, 11.32, sz + 0.18), 0.022, 0.036, 1.66, m_stainless, false, false, 6)
	var b_sm := SphereMesh.new()
	b_sm.radius = 0.065
	b_sm.height = 0.13
	b_sm.radial_segments = 8
	b_sm.rings = 5
	b_sm.material = m_beacon_red
	var b_mi := MeshInstance3D.new()
	b_mi.name = "SpireAviationBeacon"
	b_mi.mesh = b_sm
	b_mi.position = Vector3(sx, 12.18, sz + 0.18)
	b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(b_mi)

	# ---- C. Rooftop Stair Bulkhead, HVAC Chillers & Solar Telemetry Rack (cast_shadow = OFF) ----
	# Compact rooftop stair/mechanical access penthouse (East-South quadrant: X = 123.6, Z = -212.8)
	WorldBuilderUtils.add_box(_static_root, Vector3(123.6, deck_y + 0.72, -212.8), Vector3(3.60, 1.44, 2.50), m_white, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(123.6, deck_y + 1.48, -212.8), Vector3(3.84, 0.10, 2.74), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(121.78, deck_y + 0.68, -212.8), Vector3(0.06, 1.30, 0.92), m_steel, false, false)
	# Twin industrial rooftop HVAC chillers (East-North quadrant: X = 123.0 & 125.1, Z = -217.5)
	for hx: float in [123.0, 125.1]:
		WorldBuilderUtils.add_box(_static_root, Vector3(hx, deck_y + 0.44, -217.5), Vector3(1.48, 0.88, 1.12), m_ac, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(hx, deck_y + 0.90, -217.5), Vector3(1.24, 0.06, 0.86), m_grille, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(hx, deck_y + 0.44, -218.08), Vector3(1.16, 0.56, 0.04), m_grille, false, false)
	# Compact South-West solar power & telemetry array (X = 113.4, Z = -211.0, tilted South)
	for sp_x: float in [111.8, 114.6]:
		var rack := Node3D.new()
		rack.position = Vector3(sp_x, deck_y + 0.46, -211.0)
		_static_root.add_child(rack)
		WorldBuilderUtils.add_box(rack, Vector3(-0.95, -0.22, 0.0), Vector3(0.08, 0.48, 1.15), m_stainless, false, false)
		WorldBuilderUtils.add_box(rack, Vector3( 0.95, -0.22, 0.0), Vector3(0.08, 0.48, 1.15), m_stainless, false, false)
		var panel := WorldBuilderUtils.add_box(rack, Vector3(0.0, 0.08, 0.0), Vector3(2.35, 0.07, 1.48), m_solar, false, false)
		panel.rotation.x = 0.24


func _build_oil_flame_emblem_sculpture(
	base_pos: Vector3,
	m_orange: Material,
	m_gold: Material,
	m_glass: Material,
	m_stainless: Material
) -> void:
	# Stylized 3D faceted Vietnamese offshore oil-flame emblem (outer orange flame + inner gold core)
	# Built purely on CPU via _commit_with_cpu_arrays -> merges cleanly into shared material batches (+0 DC!)
	var outer_mesh := _make_teardrop_flame_mesh(0.58, 1.46, 0.24, m_orange)
	var outer_mi := MeshInstance3D.new()
	outer_mi.name = "OilFlameOuter"
	outer_mi.mesh = outer_mesh
	outer_mi.position = base_pos
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(outer_mi)

	var inner_mesh := _make_teardrop_flame_mesh(0.32, 0.92, 0.30, m_gold)
	var inner_mi := MeshInstance3D.new()
	inner_mi.name = "OilFlameInnerCore"
	inner_mi.mesh = inner_mesh
	inner_mi.position = base_pos + Vector3(0.0, 0.08, 0.0)
	inner_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(inner_mi)

	# Stylized flanking East Sea wave arcs cradling the oil flame base & resting solidly on plinth
	for side_w: float in [-1.0, 1.0]:
		var wing := WorldBuilderUtils.add_box(
			_static_root,
			base_pos + Vector3(side_w * 0.42, 0.10, 0.0),
			Vector3(0.68, 0.16, 0.22),
			m_glass,
			false,
			false
		)
		wing.rotation.z = side_w * 0.36
		var crest := WorldBuilderUtils.add_box(
			_static_root,
			base_pos + Vector3(side_w * 0.52, 0.24, 0.0),
			Vector3(0.46, 0.09, 0.16),
			m_stainless,
			false,
			false
		)
		crest.rotation.z = side_w * 0.48


static func _make_teardrop_flame_mesh(max_r: float, height: float, depth_z: float, mat: Material) -> ArrayMesh:
	# Faceted sculptural 3D diamond-teardrop flame silhouette centered at X=0, Z=0, base Y=0 -> tip Y=height
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array[Array] = [
		# [y_frac, radius_x, thickness_z, x_curve]
		[0.00, 0.18 * max_r, 0.40 * depth_z,  0.00],
		[0.24, 0.96 * max_r, 0.98 * depth_z, -0.04 * max_r],
		[0.52, 0.78 * max_r, 0.84 * depth_z,  0.08 * max_r],
		[0.78, 0.40 * max_r, 0.52 * depth_z, -0.05 * max_r],
	]
	var segs: int = 8
	var ring_pts: Array[Array] = []
	for rd in rings:
		var yf: float = float(rd[0]) * height
		var rx: float = float(rd[1])
		var rz: float = float(rd[2])
		var xc: float = float(rd[3])
		var pts: Array[Vector3] = []
		for si in range(segs):
			var a: float = (float(si) / float(segs)) * TAU
			pts.append(Vector3(xc + cos(a) * rx, yf, sin(a) * rz))
		ring_pts.append(pts)

	# Side bands between rings
	for ri in range(ring_pts.size() - 1):
		var r0: Array = ring_pts[ri]
		var r1: Array = ring_pts[ri + 1]
		var c0 := Vector3(0.0, float(rings[ri][0]) * height, 0.0)
		var c1 := Vector3(0.0, float(rings[ri + 1][0]) * height, 0.0)
		for si in range(segs):
			var sn: int = (si + 1) % segs
			var a0: Vector3 = r0[si]
			var a1: Vector3 = r0[sn]
			var b1: Vector3 = r1[sn]
			var b0: Vector3 = r1[si]
			var hint := ((a0 + a1 + b0 + b1) * 0.25 - (c0 + c1) * 0.5).normalized()
			_st_add_tri_outward(st, a0, a1, b1, hint)
			_st_add_tri_outward(st, a0, b1, b0, hint)

	# Tapered flame apex tip
	var tip := Vector3(0.06 * max_r, height, 0.0)
	var top_ring: Array = ring_pts[ring_pts.size() - 1]
	var top_c := Vector3(0.0, float(rings[rings.size() - 1][0]) * height, 0.0)
	for si in range(segs):
		var sn: int = (si + 1) % segs
		var a0: Vector3 = top_ring[si]
		var a1: Vector3 = top_ring[sn]
		var hint := ((a0 + a1) * 0.5 - top_c + Vector3(0.0, 0.25, 0.0)).normalized()
		_st_add_tri_outward(st, a0, a1, tip, hint)

	# Base cap
	var bot_c := Vector3(0.0, 0.0, 0.0)
	var bot_ring: Array = ring_pts[0]
	for si in range(segs):
		var sn: int = (si + 1) % segs
		_st_add_tri_outward(st, bot_c, bot_ring[sn], bot_ring[si], Vector3.DOWN)

	st.generate_normals()
	return WorldBuilderUtils._commit_with_cpu_arrays(st, mat)


# ==============================================================================
# 5. EAST INTERNAL FUEL TRANSFER SKID (X[128.2..132.4], Z[-221.0..-211.0])
#    Twin Horizontal Diesel & Jet-A1 Buffer Tanks on Concrete Saddles,
#    Steel Canopy Roof, Yellow Safety Bollards & North Pump Manifold serving
#    KamAZ Fuel Pickup Lane at (132.0, 2.48, -229.0)!
# ==============================================================================

func _build_east_fuel_transfer_skid() -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_metal")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_black := WorldBuilderUtils.get_mat("rubber_black")
	var m_led_white := WorldBuilderUtils.get_mat("beacon_white")

	var sx0: float = 128.20
	var sx1: float = 132.40
	var sz0: float = -221.00
	var sz1: float = -211.00
	var scx: float = (sx0 + sx1) * 0.5 # 130.30
	var scz: float = (sz0 + sz1) * 0.5 # -216.00

	# ---- A. Secondary Containment Concrete Bund Pad ----
	# Base bund deck (Y = 2.48..2.56m) + low 0.16m spill-containment perimeter curb (Y = 2.56..2.72m)
	WorldBuilderUtils.add_slab(_static_root, sx0, sx1, sz0, sz1, APRON_Y + 0.08, 0.10, m_conc_dark, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(scx, APRON_Y + 0.16, sz0 + 0.10), Vector3(4.20, 0.16, 0.20), m_conc_dark, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(scx, APRON_Y + 0.16, sz1 - 0.10), Vector3(4.20, 0.16, 0.20), m_conc_dark, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(sx0 + 0.10, APRON_Y + 0.16, scz), Vector3(0.20, 0.16, 9.60), m_conc_dark, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(sx1 - 0.10, APRON_Y + 0.16, scz), Vector3(0.20, 0.16, 9.60), m_conc_dark, false, false)

	# ---- B. Twin Horizontal White/Orange Steel Buffer Tanks (Diesel DO & Aviation Jet-A1) ----
	var tank_specs: Array[Array] = [
		# [center_x, accent_mat_primary, accent_mat_secondary]
		[129.38, m_orange, m_steel],  # West tank: Marine Diesel DO-0.05S
		[131.22, m_yellow, m_orange], # East tank: Aviation Jet-A1 buffer
	]
	var tank_cz: float = -215.20
	var tank_len: float = 5.60 # Z[-218.0..-212.4]
	var tank_r: float = 0.70
	var tank_y: float = APRON_Y + 1.24 # 3.72m

	for ts in tank_specs:
		var tx: float = float(ts[0])
		var m_band1: Material = ts[1] as Material
		var m_band2: Material = ts[2] as Material

		# 3 Reinforced concrete cradle saddles supporting the horizontal tank
		for sad_z: float in [-217.25, -215.20, -213.15]:
			WorldBuilderUtils.add_box(_static_root, Vector3(tx, APRON_Y + 0.44, sad_z), Vector3(1.26, 0.72, 0.34), m_conc_dark, false, false)

		# Horizontal white steel cylindrical pressure barrel (axis along Z -> rotation.x = PI * 0.5)
		var barrel := WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y, tank_cz), tank_r, tank_r, tank_len, m_white, false, true, 14)
		barrel.rotation.x = PI * 0.5
		# Tapered domed end bulkheads at North & South ends
		var cap_n := WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y, tank_cz - tank_len * 0.5 - 0.14), 0.48, tank_r, 0.28, m_white, false, false, 14)
		cap_n.rotation.x = -PI * 0.5
		var cap_s := WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y, tank_cz + tank_len * 0.5 + 0.14), 0.48, tank_r, 0.28, m_white, false, false, 14)
		cap_s.rotation.x = PI * 0.5

		# Signature orange/yellow fuel identification hazard bands & steel reinforcing ribs
		var band_c := WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y, tank_cz), tank_r + 0.018, tank_r + 0.018, 0.68, m_band1, false, false, 14)
		band_c.rotation.x = PI * 0.5
		for rz_rib: float in [-216.65, -213.75]:
			var rib := WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y, rz_rib), tank_r + 0.022, tank_r + 0.022, 0.12, m_band2, false, false, 14)
			rib.rotation.x = PI * 0.5

		# Top inspection manway hatch, breather vent & level gauge
		WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y + tank_r + 0.08, tank_cz - 0.90), 0.22, 0.24, 0.16, m_stainless, false, false, 10)
		WorldBuilderUtils.add_cylinder(_static_root, Vector3(tx, tank_y + tank_r + 0.30, tank_cz + 1.40), 0.04, 0.045, 0.58, m_stainless, false, false, 8)
		WorldBuilderUtils.add_box(_static_root, Vector3(tx, tank_y + tank_r + 0.60, tank_cz + 1.40), Vector3(0.16, 0.08, 0.12), m_orange, false, false)

	# ---- C. North Fuel Pump Manifold, Flow Meters & Loading Arm (Z[-220.6..-218.3]) ----
	# Elevated steel pump skid base & twin metering pump housings facing KamAZ pickup lane!
	WorldBuilderUtils.add_box(_static_root, Vector3(scx, APRON_Y + 0.16, -219.55), Vector3(3.30, 0.20, 1.85), m_steel, false, false)
	for px_p: float in [129.38, 131.22]:
		# Outlet feed pipe from tank North bulkhead down to metering pump
		var feed := WorldBuilderUtils.add_cylinder(_static_root, Vector3(px_p, APRON_Y + 0.96, -218.62), 0.065, 0.065, 1.32, m_stainless, false, false, 8)
		feed.rotation.x = PI * 0.5
		WorldBuilderUtils.add_cylinder(_static_root, Vector3(px_p, APRON_Y + 0.62, -219.24), 0.065, 0.065, 0.72, m_stainless, false, false, 8)
		# Metering dispenser cabinet (energy-orange housing + stainless gauge faceplate)
		WorldBuilderUtils.add_box(_static_root, Vector3(px_p, APRON_Y + 0.92, -219.72), Vector3(0.68, 1.32, 0.56), m_orange, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(px_p, APRON_Y + 1.18, -220.02), Vector3(0.50, 0.42, 0.04), m_stainless, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(px_p, APRON_Y + 1.18, -220.05), Vector3(0.38, 0.24, 0.02), m_black, false, false)
		# Yellow shutoff valve wheel on side of dispenser
		var vw := WorldBuilderUtils.add_cylinder(_static_root, Vector3(px_p + 0.36, APRON_Y + 0.76, -219.72), 0.11, 0.11, 0.04, m_yellow, false, false, 10)
		vw.rotation.z = PI * 0.5
	# Cross-connecting steel manifold header bar + overhead flexible hose loading boom anchored into pump skid base
	var hdr := WorldBuilderUtils.add_cylinder(_static_root, Vector3(scx, APRON_Y + 0.72, -219.24), 0.07, 0.07, 2.20, m_stainless, false, false, 8)
	hdr.rotation.z = PI * 0.5
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(130.30, APRON_Y + 1.54, -220.15), 0.055, 0.065, 2.62, m_stainless, false, false, 8)
	var boom := WorldBuilderUtils.add_cylinder(_static_root, Vector3(130.85, APRON_Y + 2.72, -220.15), 0.045, 0.045, 1.18, m_orange, false, false, 8)
	boom.rotation.z = PI * 0.5
	# Compact red Emergency Shut-Down (ESD) stop pedestal at NE corner of manifold
	WorldBuilderUtils.add_cylinder(_static_root, Vector3(132.02, APRON_Y + 0.60, -220.42), 0.045, 0.055, 1.05, m_steel, false, false, 8)
	WorldBuilderUtils.add_box(_static_root, Vector3(132.02, APRON_Y + 1.14, -220.42), Vector3(0.24, 0.28, 0.18), m_red, false, false)

	# Steel fuel/telemetry conduit bridge linking HQ East plinth zone (X=127.5) to fuel skid (X=128.25) strictly below 1F window sill (3.55m)!
	WorldBuilderUtils.add_box(_static_root, Vector3(127.88, 3.22, -215.20), Vector3(0.84, 0.16, 0.52), m_steel, false, false)
	# Safety closure rails across the narrow 0.7m maintenance gap between HQ East wall & fuel skid so player never wedges
	for gz_rail: float in [-220.80, -211.20]:
		WorldBuilderUtils.add_box(_static_root, Vector3(127.88, APRON_Y + 0.92, gz_rail), Vector3(0.76, 0.06, 0.06), m_yellow, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(127.88, APRON_Y + 0.48, gz_rail), Vector3(0.76, 0.06, 0.06), m_yellow, false, false)

	# ---- D. Protective Structural Steel Canopy Roof (Y = 5.65..6.05m) ----
	var col_h: float = 3.22
	var col_cy: float = APRON_Y + col_h * 0.5 # 4.09m
	for cx_c: float in [128.28, 132.32]:
		for cz_c: float in [-220.80, -216.00, -211.20]:
			WorldBuilderUtils.add_box(_static_root, Vector3(cx_c, col_cy, cz_c), Vector3(0.20, col_h, 0.20), m_steel, false, true)
			WorldBuilderUtils.add_box(_static_root, Vector3(cx_c, APRON_Y + 0.12, cz_c), Vector3(0.34, 0.24, 0.34), m_conc_dark, false, false)
		# Longitudinal roof eave beams
		WorldBuilderUtils.add_box(_static_root, Vector3(cx_c, APRON_Y + col_h, scz), Vector3(0.18, 0.22, 10.20), m_steel, false, false)
	# Transverse steel roof trusses
	for cz_tr: float in [-220.80, -218.40, -216.00, -213.60, -211.20]:
		WorldBuilderUtils.add_box(_static_root, Vector3(scx, APRON_Y + col_h + 0.08, cz_tr), Vector3(4.24, 0.16, 0.14), m_steel, false, false)

	# Gently sloped corrugated steel canopy roof (4.54m x 10.64m at X=130.40 -> West edge 128.13 clears HQ 2F ledge 127.92!)
	var roof_cx: float = 130.40
	var roof_slab := WorldBuilderUtils.add_box(_static_root, Vector3(roof_cx, APRON_Y + col_h + 0.28, scz), Vector3(4.54, 0.14, 10.64), m_roof, false, true)
	roof_slab.rotation.z = -0.055
	# Crisp energy-orange canopy fascia band wrapping North, South & East roof edges
	var fas_n := WorldBuilderUtils.add_box(_static_root, Vector3(roof_cx, APRON_Y + col_h + 0.28, -221.34), Vector3(4.58, 0.24, 0.08), m_orange, false, false)
	fas_n.rotation.z = -0.055
	var fas_s := WorldBuilderUtils.add_box(_static_root, Vector3(roof_cx, APRON_Y + col_h + 0.28, -210.66), Vector3(4.58, 0.24, 0.08), m_orange, false, false)
	fas_s.rotation.z = -0.055
	WorldBuilderUtils.add_box(_static_root, Vector3(132.70, APRON_Y + col_h + 0.15, scz), Vector3(0.08, 0.24, 10.72), m_orange, false, false)
	# Twin recessed unshaded LED work lights under fuel canopy (0 dynamic lights!)
	WorldBuilderUtils.add_box(_static_root, Vector3(scx, APRON_Y + col_h - 0.04, -219.50), Vector3(2.40, 0.04, 0.14), m_led_white, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(scx, APRON_Y + col_h - 0.04, -215.20), Vector3(2.40, 0.04, 0.14), m_led_white, false, false)

	# ---- E. Yellow Safety Bollards Guarding North Loading Face & East Perimeter ----
	# 5 North loading-face bollards (Z = -221.38)
	for bx_n: float in [128.30, 129.30, 130.30, 131.30, 132.30]:
		_add_safety_bollard(Vector3(bx_n, APRON_Y, -221.38), m_yellow, m_black)
	# 5 East side bollards (X = 132.56)
	for bz_e: float in [-220.20, -218.00, -215.80, -213.60, -211.40]:
		_add_safety_bollard(Vector3(132.56, APRON_Y, bz_e), m_yellow, m_black)

	# ---- F. Single Combined Collider for Fuel Skid, Bollards & Narrow Maintenance Gap ----
	# Bounds: X[127.50..132.66], Z[-221.50..-211.00], Y[2.48..6.00]
	# Strictly 7.50m South of KamAZ pickup lane (132.0, 2.48, -229.0)!
	_add_box_collider(Vector3(130.08, 4.24, -216.25), Vector3(5.16, 3.52, 10.50))


func _add_safety_bollard(base_pos: Vector3, m_yellow: Material, m_black: Material) -> void:
	WorldBuilderUtils.add_cylinder(_static_root, base_pos + Vector3(0.0, 0.46, 0.0), 0.09, 0.095, 0.92, m_yellow, false, false, 8)
	WorldBuilderUtils.add_cylinder(_static_root, base_pos + Vector3(0.0, 0.80, 0.0), 0.096, 0.096, 0.10, m_black, false, false, 8)
	WorldBuilderUtils.add_cylinder(_static_root, base_pos + Vector3(0.0, 0.04, 0.0), 0.13, 0.14, 0.08, m_black, false, false, 8)


# ==============================================================================
# 5B. ELECTRICAL SERVICE CABINET, ROOF-WALL CERAMIC INSULATOR BRACKET & DROP
#     Mounted on NE 1F roof-wall band near world (125.0, 5.6, -221.5),
#     receiving 1 clean twin-conductor catenary from East Line pole (120.0, -235.2).
#     100% shared PBR materials inside _static_root -> +0 net island DC!
# ==============================================================================

func _build_electrical_service_drop() -> void:
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_black := WorldBuilderUtils.get_mat("rubber_black")

	# Convert world coordinates safely to local frame in case root origin ever shifts
	var p_bracket := to_local(Vector3(125.38, 5.64, -221.62))
	var p_ins_a := to_local(Vector3(125.18, 5.74, -221.90))
	var p_ins_b := to_local(Vector3(125.58, 5.74, -221.90))
	var p_pole_a := to_local(Vector3(120.00, 9.85, -234.62))
	var p_pole_b := to_local(Vector3(120.00, 9.85, -235.78))

	# 1. Galvanized steel wall mounting bracket & weatherhead rack at NE 1F roof-wall (clears orange fin X=124.867!)
	WorldBuilderUtils.add_box(_static_root, p_bracket, Vector3(0.84, 0.16, 0.22), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, p_bracket + Vector3(0.0, 0.02, -0.18), Vector3(0.76, 0.08, 0.24), m_stainless, false, false)
	# Twin white ceramic spool insulators mounted horizontally on bracket arms
	for ins_p: Vector3 in [p_ins_a, p_ins_b]:
		WorldBuilderUtils.add_cylinder(_static_root, ins_p + Vector3(0.0, -0.05, 0.0), 0.024, 0.024, 0.12, m_steel, false, false, 6)
		WorldBuilderUtils.add_cylinder(_static_root, ins_p, 0.048, 0.062, 0.09, m_white, false, false, 8)
		WorldBuilderUtils.add_cylinder(_static_root, ins_p + Vector3(0.0, 0.075, 0.0), 0.060, 0.044, 0.08, m_white, false, false, 8)
	# Weatherhead gooseneck entry cap on East side of bracket -> feeds conduit down corner pier X=126.68
	var p_conduit_top := to_local(Vector3(126.68, 5.64, -221.58))
	var bus_horiz := WorldBuilderUtils.add_cylinder(_static_root, (p_bracket + p_conduit_top) * 0.5, 0.036, 0.036, 1.34, m_stainless, false, false, 8)
	bus_horiz.rotation.z = PI * 0.5
	# Vertical galvanized steel riser conduit hugging solid NE corner pier (X=126.68, enters cabinet above 3.06m granite plinth!)
	var p_conduit_mid := to_local(Vector3(126.68, 4.38, -221.58))
	WorldBuilderUtils.add_cylinder(_static_root, p_conduit_mid, 0.038, 0.038, 2.54, m_stainless, false, false, 8)
	var p_conduit_bot := to_local(Vector3(126.12, 3.12, -221.58))
	var bus_bot := WorldBuilderUtils.add_cylinder(_static_root, p_conduit_bot, 0.036, 0.036, 1.16, m_stainless, false, false, 8)
	bus_bot.rotation.z = PI * 0.5

	# 2. Weatherproof Main Electrical Distribution Cabinet mounted cleanly below 1F window sill (Y=2.56..3.44m)
	var p_cab := to_local(Vector3(125.55, 3.00, -221.68))
	WorldBuilderUtils.add_box(_static_root, p_cab, Vector3(0.74, 0.88, 0.34), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, p_cab + Vector3(0.0, 0.45, -0.02), Vector3(0.80, 0.05, 0.40), m_stainless, false, false)
	WorldBuilderUtils.add_box(_static_root, p_cab + Vector3(0.0, 0.16, -0.175), Vector3(0.58, 0.14, 0.02), m_yellow, false, false)
	WorldBuilderUtils.add_box(_static_root, p_cab + Vector3(0.24, -0.06, -0.18), Vector3(0.05, 0.16, 0.04), m_stainless, false, false)
	WorldBuilderUtils.add_box(_static_root, p_cab + Vector3(0.0, -0.24, -0.175), Vector3(0.52, 0.18, 0.02), m_black, false, false)

	# 3. Clean Service Drop Catenary Cable from East Line pole (120.0, -235.2) into roof ceramic insulators
	#    Built purely on CPU with _commit_with_cpu_arrays -> folds into rubber_black batch (+0 DC!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_service_drop_wire(st, p_pole_a, p_ins_a, 0.44, 0.022)
	_append_service_drop_wire(st, p_pole_b, p_ins_b, 0.44, 0.020)
	st.generate_normals()
	var drop_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st, m_black)
	var drop_mi := MeshInstance3D.new()
	drop_mi.name = "OilGasHQServiceDropCable"
	drop_mi.mesh = drop_mesh
	drop_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(drop_mi)


static func _append_service_drop_wire(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	sag: float,
	radius: float
) -> void:
	var segs: int = 10
	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var t: float = float(i) / float(segs)
		var pt: Vector3 = p0.lerp(p1, t)
		pt.y -= sag * 4.0 * t * (1.0 - t)
		pts.append(pt)

	var sides: int = 4
	for i in range(segs):
		var a: Vector3 = pts[i]
		var b_pt: Vector3 = pts[i + 1]
		var fwd: Vector3 = (b_pt - a).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP)
		if right.length_squared() < 0.0001:
			right = Vector3.RIGHT
		else:
			right = right.normalized()
		var up: Vector3 = right.cross(fwd).normalized()
		for s in range(sides):
			var ang0: float = (float(s) / float(sides)) * TAU
			var ang1: float = (float(s + 1) / float(sides)) * TAU
			var off0: Vector3 = (right * cos(ang0) + up * sin(ang0)) * radius
			var off1: Vector3 = (right * cos(ang1) + up * sin(ang1)) * radius
			var v0: Vector3 = a + off0
			var v1: Vector3 = a + off1
			var v2: Vector3 = b_pt + off1
			var v3: Vector3 = b_pt + off0
			var hint: Vector3 = (off0 + off1).normalized()
			_st_add_tri_outward(st, v0, v1, v2, hint)
			_st_add_tri_outward(st, v0, v2, v3, hint)


# ==============================================================================
# 6. HARDWARE OCCLUDER REGISTRATION (MATCHES MAINWORLD._BUILD_HARDWARE_OCCLUDER)
# ==============================================================================

func _populate_hardware_occluders() -> void:
	occluder_boxes.clear()
	# Solid building core box: center = (118.0, 6.2, -215.0), size = (18.2, 7.2, 12.2)
	# Inset >= 0.40m inside exterior walls X[108.5..127.5], Y[2.40..10.20], Z[-221.5..-208.5]
	occluder_boxes.append(AABB(Vector3(108.9, 2.6, -221.1), Vector3(18.2, 7.2, 12.2)))


# ==============================================================================
# 7. PROCEDURAL CRISP VIETNAMESE SIGNBOARD QUADMESH (1 DC, VIS_END = 155m)
#    Text: "TRỤ SỞ ĐIỀU HÀNH DẦU KHÍ BIỂN ĐÔNG · CHI NHÁNH TRƯỜNG SA"
#    Supersampled at 1024x256 -> Lanczos downscale 512x128 (v8.2.0 Metal VRAM rule)
# ==============================================================================

func _build_entrance_signboard_quad() -> void:
	var tex := _get_signboard_texture()
	_sign_mat = StandardMaterial3D.new()
	_sign_mat.albedo_color = Color(0.96, 0.96, 0.95)
	_sign_mat.albedo_texture = tex
	_sign_mat.roughness = 0.72
	_sign_mat.metallic = 0.06
	_sign_mat.metallic_specular = 0.20
	_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# QuadMesh facing North (-Z via rotation.y = PI), 15mm proud of gold bezel face (Z = -223.41 -> -223.425, 0 Z-fighting!)
	# Aspect ratio 5.44 / 1.28 = 4.25 (~4:1 matching 512x128 crisp Lanczos-downscaled texture!)
	var qm := QuadMesh.new()
	qm.size = Vector2(5.44, 1.28)
	qm.material = _sign_mat

	_sign_mi = MeshInstance3D.new()
	_sign_mi.name = "OilGasHQSignboardQuad"
	_sign_mi.mesh = qm
	_sign_mi.position = Vector3(BLDG_CX, 6.12, -223.425)
	_sign_mi.rotation.y = PI
	_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sign_mi.visibility_range_end = 155.0
	_sign_mi.visibility_range_end_margin = 16.0
	_sign_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_sign_mi.set_meta("no_batch", true)
	add_child(_sign_mi)


static func _get_signboard_texture() -> ImageTexture:
	if _cached_sign_tex != null:
		return _cached_sign_tex

	var img := Image.create(SIGN_SRC_W, SIGN_SRC_H, false, Image.FORMAT_RGBA8)

	var c_navy := Color(0.06, 0.16, 0.30, 1.0)
	var c_navy_deep := Color(0.04, 0.11, 0.22, 1.0)
	var c_orange := Color(0.92, 0.40, 0.08, 1.0)
	var c_gold := Color(0.98, 0.84, 0.22, 1.0)
	var c_white := Color(0.97, 0.98, 0.99, 1.0)
	var c_wave := Color(0.24, 0.68, 0.86, 1.0)

	img.fill(c_navy)

	# Outer corporate gold bezel & top/bottom signature energy-orange accent bars
	img.fill_rect(Rect2i(0, 0, SIGN_SRC_W, 8), c_gold)
	img.fill_rect(Rect2i(0, SIGN_SRC_H - 8, SIGN_SRC_W, 8), c_gold)
	img.fill_rect(Rect2i(0, 0, 8, SIGN_SRC_H), c_gold)
	img.fill_rect(Rect2i(SIGN_SRC_W - 8, 0, 8, SIGN_SRC_H), c_gold)

	img.fill_rect(Rect2i(8, 8, SIGN_SRC_W - 16, 14), c_orange)
	img.fill_rect(Rect2i(8, SIGN_SRC_H - 22, SIGN_SRC_W - 16, 14), c_orange)

	# Subtle recessed dark-navy inner band behind main title for maximum contrast
	img.fill_rect(Rect2i(16, 26, SIGN_SRC_W - 32, SIGN_SRC_H - 52), c_navy_deep)
	img.fill_rect(Rect2i(18, 28, SIGN_SRC_W - 36, 3), c_gold)
	img.fill_rect(Rect2i(18, SIGN_SRC_H - 31, SIGN_SRC_W - 36, 3), c_gold)
	img.fill_rect(Rect2i(18, 28, 3, SIGN_SRC_H - 56), c_gold)
	img.fill_rect(Rect2i(SIGN_SRC_W - 21, 28, 3, SIGN_SRC_H - 56), c_gold)

	# Flanking corporate Oil-Flame & East Sea Wave emblems on left (x=68) & right (x=956)
	for ex: float in [68.0, 956.0]:
		_px_draw_oil_emblem(img, ex, 128.0, c_gold, c_navy, c_orange, c_wave)

	# Subtle gold horizontal divider rule between main title & branch line
	img.fill_rect(Rect2i(138, 146, SIGN_SRC_W - 276, 3), c_orange)

	# Crisp Full-Diacritic Vietnamese Uppercase Title & Branch Subtitle
	_px_draw_text_fit(
		img,
		"TRỤ SỞ ĐIỀU HÀNH DẦU KHÍ BIỂN ĐÔNG",
		512.0, 56.0, 792.0, 22.0, 56.0, 4.8, 5.4, c_gold
	)
	_px_draw_text_fit(
		img,
		"· CHI NHÁNH TRƯỜNG SA ·",
		512.0, 174.0, 740.0, 17.5, 36.0, 4.4, 3.8, c_white
	)

	# v8.2.0 Metal VRAM Guardrail: 2x supersampled Lanczos downscale 1024x256 -> 512x128 (~348 KB VRAM!)
	img.resize(SIGN_OUT_W, SIGN_OUT_H, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_cached_sign_tex = ImageTexture.create_from_image(img)
	return _cached_sign_tex


static func _px_draw_oil_emblem(
	img: Image,
	cx: float,
	cy: float,
	c_gold: Color,
	c_navy: Color,
	c_orange: Color,
	c_wave: Color
) -> void:
	# Circular gold emblem ring with dark ocean core, cyan sea wave & soaring orange-gold oil flame
	_px_fill_circle(img, cx, cy, 34.0, c_gold)
	_px_fill_circle(img, cx, cy, 29.0, c_navy)
	# Ocean wave horizon arc across lower third
	_px_thick_line(img, cx - 20.0, cy + 12.0, cx - 6.0, cy + 8.0, 2.8, c_wave)
	_px_thick_line(img, cx - 6.0, cy + 8.0, cx + 6.0, cy + 14.0, 2.8, c_wave)
	_px_thick_line(img, cx + 6.0, cy + 14.0, cx + 20.0, cy + 10.0, 2.8, c_wave)
	# Stylized teardrop oil flame rising above waves
	_px_fill_circle(img, cx, cy + 1.0, 11.5, c_orange)
	var flame_poly := PackedVector2Array([
		Vector2(cx - 11.0, cy + 1.0),
		Vector2(cx + 11.0, cy + 1.0),
		Vector2(cx + 2.0, cy - 23.0),
	])
	_px_fill_polygon(img, flame_poly, c_orange)
	_px_fill_circle(img, cx, cy + 2.0, 5.5, c_gold)
	var inner_poly := PackedVector2Array([
		Vector2(cx - 5.2, cy + 2.0),
		Vector2(cx + 5.2, cy + 2.0),
		Vector2(cx + 1.0, cy - 11.5),
	])
	_px_fill_polygon(img, inner_poly, c_gold)


# ==============================================================================
# ARCHITECTURAL WINDOW RIBBON & COLLIDER HELPERS
# ==============================================================================

func _add_facade_window_ribbon_z(
	wall_z: float,
	out_dir_z: float,
	x0: float,
	x1: float,
	y0: float,
	y1: float,
	bays: int,
	m_glass: Material,
	m_glow: Material,
	m_steel: Material
) -> void:
	var w: float = absf(x1 - x0)
	var h: float = absf(y1 - y0)
	var cx: float = (x0 + x1) * 0.5
	var cy: float = (y0 + y1) * 0.5
	var gz: float = wall_z + out_dir_z * 0.04
	var glow_z: float = wall_z + out_dir_z * 0.068
	var frame_z: float = wall_z + out_dir_z * 0.088

	# Continuous deep ocean-navy reflective spandrel & glass ribbon backing
	WorldBuilderUtils.add_box(_static_root, Vector3(cx, cy, gz), Vector3(w, h, 0.06), m_glass, false, false)
	# Top & bottom dark anodized aluminum ribbon headers/sills
	WorldBuilderUtils.add_box(_static_root, Vector3(cx, y1 + 0.04, frame_z), Vector3(w + 0.16, 0.10, 0.12), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(cx, y0 - 0.04, frame_z), Vector3(w + 0.16, 0.10, 0.14), m_steel, false, false)
	# Subtle mid-height horizontal transom rail
	WorldBuilderUtils.add_box(_static_root, Vector3(cx, y0 + h * 0.68, frame_z), Vector3(w, 0.055, 0.06), m_steel, false, false)

	var n_bays: int = maxi(bays, 1)
	var bay_w: float = w / float(n_bays)
	for bi in range(n_bays + 1):
		var mx: float = lerpf(x0, x1, float(bi) / float(n_bays))
		WorldBuilderUtils.add_box(_static_root, Vector3(mx, cy, frame_z), Vector3(0.08, h + 0.08, 0.09), m_steel, false, false)
		if bi < n_bays:
			var bx: float = x0 + (float(bi) + 0.5) * bay_w
			# Night-synced warm office glow panes inside alternating/core command bays (driven by WorldBuilderUtils!)
			WorldBuilderUtils.add_box(
				_static_root,
				Vector3(bx, cy, glow_z),
				Vector3(bay_w - 0.18, h - 0.22, 0.024),
				m_glow,
				false,
				false
			)


func _add_facade_window_ribbon_x(
	wall_x: float,
	out_dir_x: float,
	z0: float,
	z1: float,
	y0: float,
	y1: float,
	bays: int,
	m_glass: Material,
	m_glow: Material,
	m_steel: Material
) -> void:
	var d: float = absf(z1 - z0)
	var h: float = absf(y1 - y0)
	var cz: float = (z0 + z1) * 0.5
	var cy: float = (y0 + y1) * 0.5
	var gx: float = wall_x + out_dir_x * 0.04
	var glow_x: float = wall_x + out_dir_x * 0.068
	var frame_x: float = wall_x + out_dir_x * 0.088

	WorldBuilderUtils.add_box(_static_root, Vector3(gx, cy, cz), Vector3(0.06, h, d), m_glass, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(frame_x, y1 + 0.04, cz), Vector3(0.12, 0.10, d + 0.16), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(frame_x, y0 - 0.04, cz), Vector3(0.14, 0.10, d + 0.16), m_steel, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(frame_x, y0 + h * 0.68, cz), Vector3(0.06, 0.055, d), m_steel, false, false)

	var n_bays: int = maxi(bays, 1)
	var bay_d: float = d / float(n_bays)
	for bi in range(n_bays + 1):
		var mz: float = lerpf(z0, z1, float(bi) / float(n_bays))
		WorldBuilderUtils.add_box(_static_root, Vector3(frame_x, cy, mz), Vector3(0.09, h + 0.08, 0.08), m_steel, false, false)
		if bi < n_bays:
			var bz: float = z0 + (float(bi) + 0.5) * bay_d
			WorldBuilderUtils.add_box(
				_static_root,
				Vector3(glow_x, cy, bz),
				Vector3(0.024, h - 0.22, bay_d - 0.18),
				m_glow,
				false,
				false
			)


func _add_box_collider(center: Vector3, sz: Vector3) -> void:
	if _static_body == null:
		return
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	col.position = center
	_static_body.add_child(col)


func _add_bevel_ramp_collider(start_pos: Vector3, end_pos: Vector3, width: float, thickness: float = 0.14) -> void:
	if _static_body == null:
		return
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02 or width < 0.05:
		return
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thickness, slope_len + 0.08)
	col.shape = shape
	col.transform = Transform3D(b, mid - b.y * (thickness * 0.5))
	_static_body.add_child(col)


static func _st_add_tri_outward(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	outward_hint: Vector3
) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(outward_hint) >= 0.0:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c)
	else:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)


# ==============================================================================
# ANTI-ALIASED VIETNAMESE UPPERCASE STROKE FONT RENDERER (FULL DIACRITICS)
# Matches AEWCBunkerExterior / AirfieldExpansionBuilder / TruongSaIsland convention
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


static func _px_fill_polygon(img: Image, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() < 3:
		return
	var min_x: float = poly[0].x
	var max_x: float = poly[0].x
	var min_y: float = poly[0].y
	var max_y: float = poly[0].y
	for pt in poly:
		min_x = minf(min_x, pt.x)
		max_x = maxf(max_x, pt.x)
		min_y = minf(min_y, pt.y)
		max_y = maxf(max_y, pt.y)
	var ix0 := maxi(0, int(floorf(min_x - 1.0)))
	var iy0 := maxi(0, int(floorf(min_y - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(max_x + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(max_y + 1.0)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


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
		"k":
			segs = [[0.10, 0.24, 0.10, 1.0], [0.88, 0.44, 0.14, 0.74], [0.34, 0.65, 0.92, 1.0]]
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
		"-":
			segs = [[0.14, 0.50, 0.86, 0.50]]
		"/":
			segs = [[0.88, 0.0, 0.12, 1.0]]
	for sg: Array in segs:
		_px_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)
