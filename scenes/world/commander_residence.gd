extends Node3D
class_name CommanderResidence

## Exterior Naval Family Compound for Commander Quoc Thong ("Nha Cong Vu Chi Huy Truong")
## Placed at World (120.0, 2.40, -124.0), strictly inside reserved 32m x 30m SE coastal plot:
##   world X in [103.0, 135.0], Z in [-142.0, -112.0]  (local X in [-17.0, +15.0], Z in [-18.0, +12.0])
## Metal iOS 30 FPS Guardrails:
##   - STRICTLY 0 OmniLight3D / 0 SpotLight3D / 0 DirectionalLight3D outdoors!
##   - All static architecture uses shared WorldBuilderUtils.get_mat(...) so IslandMergedMajorBatches auto-batches cleanly!
##   - Night warmth via shared window_glow + emissive lanterns/LED bars + additive volumetric porch cones synced to GameState.night_factor.

const DOOR_LOCAL_POS := Vector3(-6.80, 0.45, -1.00) # World (113.20, 2.85, -125.00)

var occluder_boxes: Array[AABB] = []

var _game_state: Node = null
var _ocean_physics: Node = null
var _porch_beam_mat: ShaderMaterial = null
var _porch_bulb_mat: StandardMaterial3D = null
var _porch_lantern_cones: Array[MeshInstance3D] = []
var _last_glow_val: float = -1.0
var _last_wind_val: float = -1.0
var _last_wind_dir: Vector2 = Vector2.ZERO
var _last_bloom_val: float = -1.0
var _foliage_mats: Array[ShaderMaterial] = []
var _bang_vuong_flower_mat: ShaderMaterial = null
var _bang_vuong_flowers_mm: MultiMeshInstance3D = null
var _outdoor_pet_dog: Node3D = null

var _m_wood_deck: Material = null
var _m_wood_dark: Material = null
var _m_wood_trim: Material = null
var _m_shutter_green: Material = null
var _m_stone_path: Material = null
var _m_concrete: Material = null
var _m_white: Material = null
var _m_cream: Material = null
var _m_roof: Material = null
var _m_roof_metal: Material = null
var _m_navy: Material = null
var _m_steel: Material = null
var _m_gold: Material = null
var _m_red: Material = null
var _m_yellow: Material = null
var _m_window_glow: Material = null
var _m_hedge: Material = null
var _m_rubber: Material = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_init_villa_materials()
	_build_courtyard_and_walkways()
	_build_perimeter_fence_gates_and_mailbox()
	_build_jeep_carport_and_parking_bay()
	_build_two_wing_family_villa()
	_build_porch_veranda_and_rattan_tea_set()
	_build_garden_swing()
	_build_phu_quoc_doghouse()
	_build_porch_volumetric_lanterns()
	_build_se_corner_bang_vuong_tree()
	WorldBuilderUtils.batch_static_meshes(self, 95.0, true)
	_spawn_outdoor_pet_dog()
	_sync_night_and_wind(true)


func _exit_tree() -> void:
	_outdoor_pet_dog = null
	_game_state = null
	_ocean_physics = null
	_porch_beam_mat = null
	_porch_bulb_mat = null
	_porch_lantern_cones.clear()
	_foliage_mats.clear()
	_bang_vuong_flower_mat = null
	_bang_vuong_flowers_mm = null
	_m_wood_deck = null
	_m_wood_dark = null
	_m_wood_trim = null
	_m_shutter_green = null
	_m_stone_path = null
	_m_concrete = null
	_m_white = null
	_m_cream = null
	_m_roof = null
	_m_roof_metal = null
	_m_navy = null
	_m_steel = null
	_m_gold = null
	_m_red = null
	_m_yellow = null
	_m_window_glow = null
	_m_hedge = null
	_m_rubber = null
	occluder_boxes.clear()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sync_night_and_wind(false)


func get_door_world_pos() -> Vector3:
	if is_inside_tree():
		return to_global(DOOR_LOCAL_POS)
	return position + DOOR_LOCAL_POS


func get_outdoor_pet_dog() -> Node:
	return _outdoor_pet_dog


func _init_villa_materials() -> void:
	# Shared WorldBuilderUtils materials -> auto-merged cleanly into IslandMergedMajorBatches!
	_m_wood_deck = WorldBuilderUtils.get_mat("wood_deck")
	_m_wood_dark = WorldBuilderUtils.get_mat("wood_door")
	_m_wood_trim = WorldBuilderUtils.get_mat("wood_interior")
	_m_shutter_green = WorldBuilderUtils.get_mat("shutter_green")
	_m_stone_path = WorldBuilderUtils.get_mat("plaza")
	_m_concrete = WorldBuilderUtils.get_mat("concrete")
	_m_white = WorldBuilderUtils.get_mat("white_paint")
	_m_cream = WorldBuilderUtils.get_mat("stucco_cream")
	_m_roof = WorldBuilderUtils.get_mat("roof_red")
	_m_roof_metal = WorldBuilderUtils.get_mat("roof_metal")
	_m_navy = WorldBuilderUtils.get_mat("navy_steel")
	_m_steel = WorldBuilderUtils.get_mat("stainless")
	_m_gold = WorldBuilderUtils.get_mat("gold")
	_m_red = WorldBuilderUtils.get_mat("red_crimson")
	_m_yellow = WorldBuilderUtils.get_mat("yellow_paint")
	_m_window_glow = WorldBuilderUtils.get_mat("window_glow")
	_m_hedge = WorldBuilderUtils.get_mat("crop_green")
	_m_rubber = WorldBuilderUtils.get_mat("rubber_black")

	# Single shared night-reactive warm bulb/LED material for lanterns, carport bars & bollards (0 dynamic lights!)
	_porch_bulb_mat = StandardMaterial3D.new()
	_porch_bulb_mat.albedo_color = Color(1.0, 0.94, 0.78)
	_porch_bulb_mat.roughness = 0.25
	_porch_bulb_mat.emission_enabled = true
	_porch_bulb_mat.emission = Color(1.0, 0.84, 0.50)
	_porch_bulb_mat.emission_energy_multiplier = 0.45


func _add_sign_label(
	parent: Node3D,
	node_name: String,
	text_val: String,
	pos: Vector3,
	rot_y: float,
	font_sz: int,
	px_size: float,
	col: Color,
	outline_sz: int = 4,
	vis_end: float = 115.0
) -> Label3D:
	var lbl := Label3D.new()
	lbl.name = node_name
	lbl.text = text_val
	lbl.position = pos
	lbl.rotation.y = rot_y
	lbl.font_size = font_sz
	lbl.pixel_size = px_size
	lbl.outline_size = outline_sz
	lbl.modulate = col
	lbl.outline_modulate = Color(0.08, 0.04, 0.03, 0.92)
	lbl.shaded = false
	lbl.double_sided = false
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.visibility_range_end = vis_end
	lbl.visibility_range_end_margin = 14.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(lbl)
	return lbl


func _build_courtyard_and_walkways() -> void:
	var yard := Node3D.new()
	yard.name = "CourtyardAndWalkways"
	add_child(yard)

	# Manicured coastal lawn strictly inside compound [-16.8..+14.8, -17.8..+11.8] (top at local Y = +0.02)
	var lawn_mat := WorldBuilderUtils.get_mat("tropical_grass")
	WorldBuilderUtils.add_box(yard, Vector3(-1.0, -0.02, -3.0), Vector3(31.6, 0.08, 29.6), lawn_mat, false, false)

	# Main stone entry walkway connecting Pedestrian Gate (lx=-17.0, lz=-0.5 -> World (103.0, 2.48, -124.5))
	# cleanly to Front Porch Stairs & Return Point (lx=-9.8, lz=-1.0 -> World (110.2, 2.48, -125.0))
	WorldBuilderUtils.add_slab_with_beveled_curbs(yard, -17.0, -9.2, -2.35, 1.05, 0.08, 0.10, _m_stone_path, 0.0, 0.36, 14)

	# Stone footpath connecting South edge of Carport Pad (lx in [-11.4..-9.4], lz=-6.5) -> Main Entry Walkway (lz=-2.35)
	WorldBuilderUtils.add_slab_with_beveled_curbs(yard, -11.4, -9.2, -6.5, -2.35, 0.08, 0.10, _m_stone_path, 0.0, 0.32, 3)

	# Decorative stone stepping pavers curving from Entry Walkway -> SW Garden Swing -> Veranda Stairs -> SE Bang Vuong Tree
	var paver_mesh := BoxMesh.new()
	paver_mesh.size = Vector3(0.88, 0.06, 0.68)
	paver_mesh.material = _m_stone_path
	var paver_xf: Array[Transform3D] = []
	var paver_pts: Array[Vector2] = [
		Vector2(-12.6, 2.1), Vector2(-12.6, 3.2), Vector2(-12.6, 4.3), Vector2(-12.6, 5.35),
		Vector2(-10.1, 7.9), Vector2(-8.9, 8.7), Vector2(-7.7, 9.0),
		Vector2(-3.55, 9.5), Vector2(-2.6, 9.5), Vector2(-0.8, 9.5), Vector2(1.0, 9.6),
		Vector2(2.8, 9.6), Vector2(4.6, 9.6), Vector2(6.4, 9.6), Vector2(8.2, 9.6),
		Vector2(9.7, 9.5),
	]
	for i in range(paver_pts.size()):
		var pt := paver_pts[i]
		var rot_y := sin(float(i) * 0.45) * 0.14
		paver_xf.append(Transform3D(Basis(Vector3.UP, rot_y), Vector3(pt.x, 0.04, pt.y)))
	WorldBuilderUtils.create_multimesh(yard, "GardenSteppingStones", paver_mesh, paver_xf, false, 180.0)

	# Solar garden bollards flanking entry walkway & sea-view path (pure emissive cap, 0 dynamic lights!)
	var bollard_spots: Array[Vector3] = [
		Vector3(-15.5, 0.0, -2.95),
		Vector3(-15.5, 0.0,  1.65),
		Vector3(-12.4, 0.0, -2.95),
		Vector3(-12.4, 0.0,  1.65),
		Vector3(-14.6, 0.0,  9.20),
		Vector3( -4.2, 0.0,  9.95),
		Vector3(  3.8, 0.0, 10.10),
		Vector3(  9.4, 0.0, 10.20),
	]
	for bp in bollard_spots:
		WorldBuilderUtils.add_cylinder(yard, bp + Vector3(0.0, 0.30, 0.0), 0.065, 0.075, 0.60, _m_navy, false, false, 8)
		WorldBuilderUtils.add_cylinder(yard, bp + Vector3(0.0, 0.66, 0.0), 0.075, 0.075, 0.14, _porch_bulb_mat, false, false, 8)
		WorldBuilderUtils.add_cylinder(yard, bp + Vector3(0.0, 0.76, 0.0), 0.03, 0.095, 0.07, _m_navy, false, false, 8)

	# Trimmed coastal garden hedges inside North, East & SW perimeter fence edges
	WorldBuilderUtils.add_box(yard, Vector3(3.2, 0.42, -16.85), Vector3(20.6, 0.84, 0.90), _m_hedge, true, false)
	WorldBuilderUtils.add_box(yard, Vector3(13.85, 0.42, -6.2), Vector3(0.90, 0.84, 19.4), _m_hedge, true, false)
	WorldBuilderUtils.add_box(yard, Vector3(-15.85, 0.36, 7.2), Vector3(0.80, 0.72, 7.2), _m_hedge, true, false)


func _build_perimeter_fence_gates_and_mailbox() -> void:
	var fence := Node3D.new()
	fence.name = "PerimeterPicketFence"
	add_child(fence)

	# Perimeter strictly inside compound X[103.2..134.8], Z[-141.8..-112.2] -> local [-16.8..+14.8, -17.8..+11.8]
	# West Fence openings:
	#   1. Carport Driveway Gate: local Z in [-14.5..-8.0] (6.5m clear opening, World Z[-138.5..-132.0])
	#   2. Main Pedestrian Gate:  local Z in [-2.4..+1.4]  (3.8m clear opening, centered World (103.0, 2.48, -124.5))
	var segments: Array[Array] = [
		[Vector2(-16.8, -17.8), Vector2(14.8, -17.8)],  # North perimeter fence
		[Vector2(14.8, -17.8), Vector2(14.8, 11.8)],    # East perimeter fence
		[Vector2(14.8, 11.8), Vector2(-16.8, 11.8)],    # South sea-facing low picket fence
		[Vector2(-16.8, -17.8), Vector2(-16.8, -14.7)], # West NW stub North of carport gate
		[Vector2(-16.8, -7.8), Vector2(-16.8, -2.6)],   # West divider between carport & pedestrian gates
		[Vector2(-16.8, 1.6), Vector2(-16.8, 11.8)],    # West SW wing South of pedestrian gate
	]

	var picket_mesh := BoxMesh.new()
	picket_mesh.size = Vector3(0.09, 0.96, 0.04)
	picket_mesh.material = _m_white
	var picket_xf: Array[Transform3D] = []

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.18, 1.14, 0.18)
	post_mesh.material = _m_white
	var post_xf: Array[Transform3D] = []

	for seg in segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var diff := b - a
		var length := diff.length()
		var mid := (a + b) * 0.5
		var yaw := atan2(diff.x, diff.y)
		var basis := Basis(Vector3.UP, yaw)

		# Solid fence collider on collision_layer = 1
		var rail_body := StaticBody3D.new()
		rail_body.collision_layer = 1
		rail_body.collision_mask = 0
		rail_body.position = Vector3(mid.x, 0.52, mid.y)
		rail_body.rotation.y = yaw
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.22, 1.04, length)
		col.shape = shape
		rail_body.add_child(col)
		fence.add_child(rail_body)

		for ry: float in [0.24, 0.76]:
			var rm := BoxMesh.new()
			rm.size = Vector3(0.07, 0.07, length)
			rm.material = _m_white
			var rmi := MeshInstance3D.new()
			rmi.mesh = rm
			rmi.position = Vector3(mid.x, ry, mid.y)
			rmi.rotation.y = yaw
			rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fence.add_child(rmi)

		var n_posts := maxi(2, int(round(length / 2.6)) + 1)
		for pi in range(n_posts):
			var t := float(pi) / float(n_posts - 1)
			var pt := a.lerp(b, t)
			post_xf.append(Transform3D(Basis.IDENTITY, Vector3(pt.x, 0.57, pt.y)))

		var n_pickets := maxi(2, int(floor(length / 0.28)))
		for ki in range(1, n_pickets):
			var t := float(ki) / float(n_pickets)
			var pt := a.lerp(b, t)
			picket_xf.append(Transform3D(basis, Vector3(pt.x, 0.51, pt.y)))

	WorldBuilderUtils.create_multimesh(fence, "PicketSlatsMultiMesh", picket_mesh, picket_xf, false, 260.0)
	WorldBuilderUtils.create_multimesh(fence, "FencePostsMultiMesh", post_mesh, post_xf, true, 300.0)

	# Carport Driveway Gate Pillars (clear 6.4m opening at X=103.2, Z[-138.7..-131.8])
	var carport_pillars: Array[Vector2] = [
		Vector2(-16.8, -14.7),
		Vector2(-16.8, -7.8),
	]
	for gp in carport_pillars:
		WorldBuilderUtils.add_box(fence, Vector3(gp.x, 0.85, gp.y), Vector3(0.46, 1.70, 0.46), _m_white, true, true)
		WorldBuilderUtils.add_box(fence, Vector3(gp.x, 1.76, gp.y), Vector3(0.56, 0.12, 0.56), _m_red, false, false)
		WorldBuilderUtils.add_box(fence, Vector3(gp.x, 1.88, gp.y), Vector3(0.24, 0.14, 0.24), _m_gold, false, false)

	# Main Pedestrian Gate Arch at World (103.0, 2.48, -124.5) -> local (-16.8, 0.0, -0.5)
	var ped_pillars: Array[Vector2] = [
		Vector2(-16.8, -2.6),
		Vector2(-16.8,  1.6),
	]
	for pp in ped_pillars:
		WorldBuilderUtils.add_box(fence, Vector3(pp.x, 1.48, pp.y), Vector3(0.48, 2.96, 0.48), _m_white, true, true)
		WorldBuilderUtils.add_box(fence, Vector3(pp.x, 0.20, pp.y), Vector3(0.56, 0.40, 0.56), _m_concrete, false, false)
		WorldBuilderUtils.add_box(fence, Vector3(pp.x, 3.02, pp.y), Vector3(0.58, 0.12, 0.58), _m_red, false, false)
		WorldBuilderUtils.add_box(fence, Vector3(pp.x, 3.17, pp.y), Vector3(0.20, 0.18, 0.20), _porch_bulb_mat, false, false)

	# Overhead Gate Signboard Arch Beam, Central Fascia & Elevated Roof Canopy (soffit Y=3.35, cleanly above Y=3.26 lamps!)
	WorldBuilderUtils.add_box(fence, Vector3(-16.80, 2.78, -0.50), Vector3(0.44, 0.36, 4.20), _m_white, false, true)
	WorldBuilderUtils.add_box(fence, Vector3(-16.86, 3.035, -0.50), Vector3(0.46, 0.63, 3.60), _m_white, false, true)
	WorldBuilderUtils.add_box(fence, Vector3(-16.84, 3.44, -0.50), Vector3(0.68, 0.18, 4.96), _m_roof, false, true)
	# Crimson signboard with gold border proudly in front of pillar cap West faces (X=-17.09), facing West (-X)
	WorldBuilderUtils.add_box(fence, Vector3(-17.12, 3.00, -0.50), Vector3(0.06, 0.56, 3.92), _m_gold, false, false)
	WorldBuilderUtils.add_box(fence, Vector3(-17.145, 3.00, -0.50), Vector3(0.03, 0.46, 3.80), _m_red, false, false)
	_add_sign_label(
		fence,
		"MainGateSignLabel",
		"NHÀ CÔNG VỤ CHỈ HUY TRƯỞNG · QUỐC THÔNG",
		Vector3(-17.17, 3.00, -0.50),
		-PI * 0.5,
		36,
		0.0036,
		Color(1.0, 0.92, 0.38),
		4,
		130.0
	)

	# Red-White Naval Mailbox ("Hom Thu Chi Huy Truong") on outside face of West fence beside South gate pillar
	var mb := Node3D.new()
	mb.name = "NavalMailbox"
	mb.position = Vector3(-17.05, 0.0, 2.35)
	fence.add_child(mb)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 0.56, 0.0), Vector3(0.12, 1.12, 0.12), _m_white, true, false)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 1.22, 0.0), Vector3(0.36, 0.30, 0.48), _m_red, false, true)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 1.39, 0.0), Vector3(0.40, 0.06, 0.52), _m_white, false, false)
	WorldBuilderUtils.add_box(mb, Vector3(-0.185, 1.295, 0.0), Vector3(0.02, 0.04, 0.28), _m_white, false, false)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 1.28, -0.255), Vector3(0.04, 0.18, 0.03), _m_gold, false, false)
	_add_sign_label(
		mb,
		"MailboxLabel",
		"HÒM THƯ\nCHỈ HUY TRƯỞNG\nQUỐC THÔNG",
		Vector3(-0.195, 1.155, 0.0),
		-PI * 0.5,
		20,
		0.0020,
		Color(1.0, 0.95, 0.72),
		3,
		48.0
	)


func _build_jeep_carport_and_parking_bay() -> void:
	# NW Carport & Parking Bay: World X[103.0..113.0], Z[-140.5..-130.5] -> local X[-17.0..-7.0], Z[-16.5..-6.5]
	# Jeep UAZ-469 spawns at World (108.5, 2.65, -135.2) -> local (-11.5, 0.25, -11.2), facing straight West (-X).
	var cp := Node3D.new()
	cp.name = "JeepCarportBay"
	add_child(cp)

	var pad_y := 0.08 # Matches World Y = 2.48 concrete Jeep driveway height!

	# Reinforced concrete parking pad with flush West entry & beveled East/North/South edges
	WorldBuilderUtils.add_slab_with_beveled_curbs(cp, -17.0, -7.0, -16.5, -6.5, pad_y, 0.10, _m_concrete, 0.0, 0.42, 14)

	# Crisp painted white stall markings framing the UAZ-469 bay (center -11.5, -11.2)
	WorldBuilderUtils.add_box(cp, Vector3(-11.5, pad_y + 0.005, -13.15), Vector3(5.6, 0.01, 0.12), _m_white, false, false)
	WorldBuilderUtils.add_box(cp, Vector3(-11.5, pad_y + 0.005,  -9.25), Vector3(5.6, 0.01, 0.12), _m_white, false, false)
	WorldBuilderUtils.add_box(cp, Vector3( -8.7, pad_y + 0.005, -11.20), Vector3(0.12, 0.01, 4.02), _m_white, false, false)

	# Rear Wheel Stop strictly at World X = 110.9 -> local X = -9.10 (behind Jeep rear bumper at -9.56!)
	WorldBuilderUtils.add_box(cp, Vector3(-9.10, pad_y + 0.06, -11.20), Vector3(0.22, 0.12, 2.20), _m_rubber, true, false, "CarportWheelStop")
	for sz: float in [-0.75, -0.25, 0.25, 0.75]:
		WorldBuilderUtils.add_box(cp, Vector3(-9.10, pad_y + 0.124, -11.20 + sz), Vector3(0.225, 0.012, 0.22), _m_yellow, false, false)

	# 4 Corner Steel Canopy Columns placed strictly at outer bay corners (7.0m x 7.6m span -> NEVER blocks doors or turning!)
	# Bottom of lowest overhead beam sits at pad_y + 3.20m = 3.28m -> exact 3.20m clear headroom!
	var beam_bot_y := pad_y + 3.20 # 3.28m
	var beam_h := 0.24
	var beam_mid_y := beam_bot_y + beam_h * 0.5 # 3.40m
	var col_h := beam_bot_y + beam_h - pad_y # 3.44m
	var col_coords: Array[Vector2] = [
		Vector2(-15.0, -15.0), # NW
		Vector2( -8.0, -15.0), # NE
		Vector2(-15.0,  -7.4), # SW
		Vector2( -8.0,  -7.4), # SE
	]
	for cc in col_coords:
		# Concrete pedestal collar + painted naval steel I-post
		WorldBuilderUtils.add_box(cp, Vector3(cc.x, pad_y + 0.16, cc.y), Vector3(0.34, 0.32, 0.34), _m_white, false, false)
		WorldBuilderUtils.add_box(cp, Vector3(cc.x, pad_y + col_h * 0.5, cc.y), Vector3(0.20, col_h, 0.20), _m_navy, true, true)

	# Perimeter Steel Fascia Header Frame (bottom strictly at ly = 3.28m, top at ly = 3.52m, flush mitered corners)
	WorldBuilderUtils.add_box(cp, Vector3(-15.0, beam_mid_y, -11.20), Vector3(0.22, beam_h, 7.82), _m_navy, false, true)
	WorldBuilderUtils.add_box(cp, Vector3( -8.0, beam_mid_y, -11.20), Vector3(0.22, beam_h, 7.82), _m_navy, false, true)
	WorldBuilderUtils.add_box(cp, Vector3(-11.5, beam_mid_y, -15.00), Vector3(6.78, beam_h, 0.22), _m_navy, false, true)
	WorldBuilderUtils.add_box(cp, Vector3(-11.5, beam_mid_y,  -7.40), Vector3(6.78, beam_h, 0.22), _m_navy, false, true)

	# 9 Timber Purlin Slats (MultiMeshInstance3D = 1 DC) flush atop East/West/North/South beams (Y[3.52..3.68], X[-15.11..-7.89])
	var purlin_h := 0.16
	var purlin_top_y := beam_bot_y + beam_h + purlin_h # 3.68m
	var purlin_mesh := BoxMesh.new()
	purlin_mesh.size = Vector3(7.22, purlin_h, 0.12)
	purlin_mesh.material = _m_wood_trim
	var purlin_xf: Array[Transform3D] = []
	for pi in range(9):
		var pz := -15.00 + float(pi) * 0.95
		purlin_xf.append(Transform3D(Basis.IDENTITY, Vector3(-11.5, beam_bot_y + beam_h + purlin_h * 0.5, pz)))
	WorldBuilderUtils.create_multimesh(cp, "CarportTimberPurlins", purlin_mesh, purlin_xf, false, 220.0)

	# Solid Steel Backing Liner (Y[3.68..3.74], eliminates corrugated light-leak/moire, auto-batched into _m_navy = +0 DC!)
	var liner_h := 0.06
	WorldBuilderUtils.add_box(cp, Vector3(-11.5, purlin_top_y + liner_h * 0.5, -11.20), Vector3(7.78, liner_h, 8.28), _m_navy, false, true, "CarportCanopyLiner")

	# Level Weatherproof Metal Canopy Roof (Y[3.74..3.88], 100% flush with all 9 purlins & edge beams, clear above signboard!)
	var roof_h := 0.14
	var roof_slab := BoxMesh.new()
	roof_slab.size = Vector3(7.92, roof_h, 8.44)
	roof_slab.material = _m_roof_metal
	var roof_mi := MeshInstance3D.new()
	roof_mi.name = "CarportCanopyRoof"
	roof_mi.mesh = roof_slab
	roof_mi.position = Vector3(-11.5, purlin_top_y + liner_h + roof_h * 0.5, -11.20)
	roof_mi.rotation.x = 0.0
	roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	cp.add_child(roof_mi)

	# Emissive under-canopy LED light strips mounted flush beneath purlins #2 & #6 (0 dynamic lights!)
	for lz: float in [-13.10, -9.30]:
		WorldBuilderUtils.add_box(cp, Vector3(-11.5, beam_bot_y + beam_h - 0.025, lz), Vector3(4.6, 0.05, 0.10), _porch_bulb_mat, false, false)

	# Carport West Fascia Signboard: "BÃI ĐỖ XE CHỈ HUY · UAZ-469" (Y[3.18..3.62], +6cm cleanly clear below canopy liner Y=3.68!)
	WorldBuilderUtils.add_box(cp, Vector3(-15.14, beam_mid_y, -11.20), Vector3(0.06, 0.44, 3.60), _m_gold, false, false)
	WorldBuilderUtils.add_box(cp, Vector3(-15.17, beam_mid_y, -11.20), Vector3(0.03, 0.36, 3.48), _m_navy, false, false)
	_add_sign_label(
		cp,
		"CarportSignLabel",
		"BÃI ĐỖ XE CHỈ HUY · UAZ-469",
		Vector3(-15.20, beam_mid_y, -11.20),
		-PI * 0.5,
		40,
		0.0042,
		Color(1.0, 0.92, 0.40),
		4,
		135.0
	)


func _build_two_wing_family_villa() -> void:
	# 2-Wing Family Villa strictly within World X[114..132], Z[-137..-123] -> local X[-6.0..+12.0], Z[-13.0..+1.0]
	var villa := Node3D.new()
	villa.name = "NavalVillaStructure"
	add_child(villa)

	var plinth_h := 0.45

	# --- WING A (South Main Wing: Living Room, Dining & Study) X[-6.0..+12.0] (18.0m), Z[-6.5..+1.0] (7.5m) ---
	var ax := 3.0
	var az := -2.75
	var aw := 18.0
	var ad := 7.5
	var aw_h := 3.60
	var a_eave_y := plinth_h + aw_h # 4.05m

	WorldBuilderUtils.add_box(villa, Vector3(ax, plinth_h * 0.5, az), Vector3(aw + 0.32, plinth_h, ad + 0.32), _m_concrete, true, true, "VillaPlinthMain")
	WorldBuilderUtils.add_box(villa, Vector3(ax, plinth_h + 0.14, az), Vector3(aw + 0.12, 0.28, ad + 0.12), _m_navy, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(ax, plinth_h + aw_h * 0.5, az), Vector3(aw, aw_h, ad), _m_cream, true, true, "VillaBodyMain")
	WorldBuilderUtils.add_box(villa, Vector3(ax, a_eave_y - 0.12, az + 0.095), Vector3(aw + 0.38, 0.24, ad + 0.19), _m_white, false, false)
	for cx: float in [ax - aw * 0.5, ax + aw * 0.5]:
		for cz: float in [az - ad * 0.5, az + ad * 0.5]:
			WorldBuilderUtils.add_box(villa, Vector3(cx, plinth_h + aw_h * 0.5, cz), Vector3(0.36, aw_h + 0.08, 0.36), _m_white, false, false)

	# Wing A Pitched Red Clay Tiled Roof (E-W ridge; North slope cleanly trimmed at valley Z=-6.50 so it never enters Wing B!)
	var a_over_x := aw + 1.8
	var a_half_z := ad * 0.5 + 1.05
	var a_rise := 2.20
	var a_slope_len := sqrt(a_half_z * a_half_z + a_rise * a_rise)
	var a_slope_ang := atan2(a_rise, a_half_z)
	# South outer roof slope with full 1.05m coastal eave overhang
	var sm_a_south := BoxMesh.new()
	sm_a_south.size = Vector3(a_over_x, 0.22, a_slope_len + 0.18)
	sm_a_south.material = _m_roof
	var smi_a_south := MeshInstance3D.new()
	smi_a_south.mesh = sm_a_south
	smi_a_south.position = Vector3(ax, a_eave_y + a_rise * 0.5, az + a_half_z * 0.5)
	smi_a_south.rotation.x = a_slope_ang
	smi_a_south.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	villa.add_child(smi_a_south)
	# North roof slope trimmed cleanly at Wing A / Wing B valley wall (Z_min = -6.499 >= -6.50)
	var a_north_run := ad * 0.5 - 0.05
	var a_north_drop := a_north_run * (a_rise / a_half_z)
	var a_north_len := sqrt(a_north_run * a_north_run + a_north_drop * a_north_drop) + 0.05
	var sm_a_north := BoxMesh.new()
	sm_a_north.size = Vector3(a_over_x, 0.22, a_north_len)
	sm_a_north.material = _m_roof
	var smi_a_north := MeshInstance3D.new()
	smi_a_north.mesh = sm_a_north
	smi_a_north.position = Vector3(ax, a_eave_y + a_rise - a_north_drop * 0.5 + 0.01, az - a_north_run * 0.5 + 0.02)
	smi_a_north.rotation.x = -a_slope_ang
	smi_a_north.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	villa.add_child(smi_a_north)
	# Wing A North eave frieze closing wall up to trimmed valley soffit
	WorldBuilderUtils.add_box(villa, Vector3(ax, a_eave_y + 0.20, az - ad * 0.5 + 0.03), Vector3(aw - 0.04, 0.44, 0.06), _m_cream, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(ax, a_eave_y + a_rise + 0.08, az), Vector3(a_over_x + 0.24, 0.26, 0.34), _m_roof, false, true)
	WorldBuilderUtils.add_box(villa, Vector3(ax, a_eave_y + a_rise + 0.23, az), Vector3(a_over_x + 0.30, 0.08, 0.18), _m_white, false, false)

	var gable_a := _build_gable_prism_mesh(ad, a_rise, 0.24, _m_cream)
	for side_x: float in [-1.0, 1.0]:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gable_a
		gmi.position = Vector3(ax + side_x * (aw * 0.5 - 0.10), a_eave_y, az)
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		villa.add_child(gmi)
		WorldBuilderUtils.add_cylinder(
			villa,
			Vector3(ax + side_x * (aw * 0.5 + 0.04), a_eave_y + a_rise * 0.46, az),
			0.44, 0.44, 0.10, _m_white, false, false, 12
		).rotation.z = PI * 0.5
		WorldBuilderUtils.add_cylinder(
			villa,
			Vector3(ax + side_x * (aw * 0.5 + 0.07), a_eave_y + a_rise * 0.46, az),
			0.34, 0.34, 0.08, _m_shutter_green, false, false, 12
		).rotation.z = PI * 0.5

	# --- WING B (North Bedroom Wing: Master, Kids & Bath) X[-5.4..+11.4] (16.8m), Z[-13.0..-6.5] (6.5m) ---
	var bx := 3.0
	var bz := -9.75
	var bw := 16.8
	var bd := 6.5
	var bw_h := 3.45
	var b_eave_y := plinth_h + bw_h # 3.90m

	WorldBuilderUtils.add_box(villa, Vector3(bx, plinth_h * 0.5, bz), Vector3(bw + 0.30, plinth_h, bd + 0.30), _m_concrete, true, true, "VillaPlinthNorth")
	WorldBuilderUtils.add_box(villa, Vector3(bx, plinth_h + 0.14, bz), Vector3(bw + 0.12, 0.28, bd + 0.12), _m_navy, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(bx, plinth_h + bw_h * 0.5, bz), Vector3(bw, bw_h, bd), _m_cream, true, true, "VillaBodyNorth")
	WorldBuilderUtils.add_box(villa, Vector3(bx, b_eave_y - 0.12, bz - 0.09), Vector3(bw + 0.36, 0.24, bd + 0.18), _m_white, false, false)
	for cx: float in [bx - bw * 0.5, bx + bw * 0.5]:
		WorldBuilderUtils.add_box(villa, Vector3(cx, plinth_h + bw_h * 0.5, bz - bd * 0.5), Vector3(0.34, bw_h + 0.08, 0.34), _m_white, false, false)

	# Wing B Pitched Red Clay Tiled Roof (South slope cleanly trimmed at valley Z=-6.50 so it never pokes into Wing A!)
	var b_over_x := bw + 1.6
	var b_half_z := bd * 0.5 + 1.00
	var b_rise := 2.00
	var b_slope_len := sqrt(b_half_z * b_half_z + b_rise * b_rise)
	var b_slope_ang := atan2(b_rise, b_half_z)
	# North outer roof slope with full 1.00m coastal eave overhang
	var sm_b_north := BoxMesh.new()
	sm_b_north.size = Vector3(b_over_x, 0.20, b_slope_len + 0.16)
	sm_b_north.material = _m_roof
	var smi_b_north := MeshInstance3D.new()
	smi_b_north.mesh = sm_b_north
	smi_b_north.position = Vector3(bx, b_eave_y + b_rise * 0.5, bz - b_half_z * 0.5)
	smi_b_north.rotation.x = -b_slope_ang
	smi_b_north.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	villa.add_child(smi_b_north)
	# South roof slope trimmed cleanly at Wing A / Wing B valley wall (Z_max = -6.505 <= -6.50)
	var b_south_run := bd * 0.5 - 0.05
	var b_south_drop := b_south_run * (b_rise / b_half_z)
	var b_south_len := sqrt(b_south_run * b_south_run + b_south_drop * b_south_drop)
	var sm_b_south := BoxMesh.new()
	sm_b_south.size = Vector3(b_over_x, 0.20, b_south_len)
	sm_b_south.material = _m_roof
	var smi_b_south := MeshInstance3D.new()
	smi_b_south.mesh = sm_b_south
	smi_b_south.position = Vector3(bx, b_eave_y + b_rise - b_south_drop * 0.5, bz + b_south_run * 0.5)
	smi_b_south.rotation.x = b_slope_ang
	smi_b_south.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	villa.add_child(smi_b_south)
	# Sealed metal valley gutter flashing along Z = -6.50 between Wing A & Wing B roofs
	WorldBuilderUtils.add_box(villa, Vector3(bx, 4.38, -6.50), Vector3(bw, 0.16, 0.24), _m_roof_metal, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(bx, b_eave_y + b_rise + 0.07, bz), Vector3(b_over_x + 0.22, 0.24, 0.32), _m_roof, false, true)
	WorldBuilderUtils.add_box(villa, Vector3(bx, b_eave_y + b_rise + 0.21, bz), Vector3(b_over_x + 0.28, 0.07, 0.16), _m_white, false, false)

	var gable_b := _build_gable_prism_mesh(bd, b_rise, 0.22, _m_cream)
	for side_x: float in [-1.0, 1.0]:
		var gmi2 := MeshInstance3D.new()
		gmi2.mesh = gable_b
		gmi2.position = Vector3(bx + side_x * (bw * 0.5 - 0.10), b_eave_y, bz)
		gmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		villa.add_child(gmi2)

	# Front Entrance Double Door on West Facade (lx = -6.0, lz = -1.0 -> aligns with InteriorManager (113.2, 2.85, -125.0)!)
	var door_x := ax - aw * 0.5 - 0.04
	var door_z := -1.00
	WorldBuilderUtils.add_box(villa, Vector3(door_x, plinth_h + 1.28, door_z), Vector3(0.18, 2.56, 2.00), _m_white, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.03, plinth_h + 1.14, door_z - 0.44), Vector3(0.12, 2.26, 0.84), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.03, plinth_h + 1.14, door_z + 0.44), Vector3(0.12, 2.26, 0.84), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.06, plinth_h + 1.58, door_z - 0.44), Vector3(0.06, 0.80, 0.56), _m_window_glow, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.06, plinth_h + 1.58, door_z + 0.44), Vector3(0.06, 0.80, 0.56), _m_window_glow, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.05, plinth_h + 2.38, door_z), Vector3(0.08, 0.28, 1.72), _m_window_glow, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.11, plinth_h + 1.04, door_z - 0.10), Vector3(0.05, 0.22, 0.04), _m_gold, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.11, plinth_h + 1.04, door_z + 0.10), Vector3(0.05, 0.22, 0.04), _m_gold, false, false)

	# Crisp Crimson-Gold Front Door Nameplate flush on West wall (X=-6.00), centered in clear Z[0.00..+0.82] gap (+7cm margin each side!)
	var plate_z := 0.41
	var wall_w_x := ax - aw * 0.5 # -6.00
	WorldBuilderUtils.add_box(villa, Vector3(wall_w_x - 0.025, plinth_h + 1.92, plate_z), Vector3(0.05, 0.40, 0.68), _m_gold, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(wall_w_x - 0.050, plinth_h + 1.92, plate_z), Vector3(0.02, 0.34, 0.62), _m_red, false, false)
	_add_sign_label(
		villa,
		"FrontDoorNameplateLabel",
		"NHÀ CÔNG VỤ\nCHỈ HUY TRƯỞNG\nQUỐC THÔNG",
		Vector3(wall_w_x - 0.070, plinth_h + 1.92, plate_z),
		-PI * 0.5,
		24,
		0.0020,
		Color(1.0, 0.94, 0.42),
		3,
		45.0
	)

	# Warm Night-Glowing Coastal Windows with White Frames & Green-Teal Shutters
	# South sea-view facade overlooking veranda & Kilo 636 naval harbor
	for wx: float in [-3.1, 0.9, 5.1, 9.2]:
		_add_villa_window(villa, Vector3(wx, plinth_h + 1.96, az + ad * 0.5 + 0.04), 0.0, 2.05, 1.52)
	# North facade (Master & Kids bedrooms + Bath)
	for wx: float in [-2.6, 1.2, 4.9, 8.8]:
		_add_villa_window(villa, Vector3(wx, plinth_h + 1.88, bz - bd * 0.5 - 0.04), PI, 1.75, 1.38)
	# West facade windows (Main wing beside door + North bedroom wing overlooking carport)
	_add_villa_window(villa, Vector3(ax - aw * 0.5 - 0.04, plinth_h + 1.92, -4.45), -PI * 0.5, 1.70, 1.38)
	_add_villa_window(villa, Vector3(bx - bw * 0.5 - 0.04, plinth_h + 1.88, -9.80), -PI * 0.5, 1.70, 1.35)
	# East facade windows
	_add_villa_window(villa, Vector3(ax + aw * 0.5 + 0.04, plinth_h + 1.92, -2.75), PI * 0.5, 1.80, 1.42)
	_add_villa_window(villa, Vector3(bx + bw * 0.5 + 0.04, plinth_h + 1.88, -9.75), PI * 0.5, 1.80, 1.38)

	# Split-AC outdoor units on North-East service wall (uses shared WorldBuilderUtils materials!)
	WorldBuilderUtils.add_ac_unit(villa, Vector3(6.8, plinth_h + 1.05, bz - bd * 0.5), PI)
	WorldBuilderUtils.add_ac_unit(villa, Vector3(-0.6, plinth_h + 1.05, bz - bd * 0.5), PI)

	# Register both villa wings into hardware ArrayOccluder3D (world-space AABBs!)
	occluder_boxes.append(AABB(
		global_position + Vector3(ax - aw * 0.5 + 0.25, 0.0, az - ad * 0.5 + 0.25),
		Vector3(aw - 0.50, a_eave_y - 0.10, ad - 0.50)
	))
	occluder_boxes.append(AABB(
		global_position + Vector3(bx - bw * 0.5 + 0.25, 0.0, bz - bd * 0.5 + 0.25),
		Vector3(bw - 0.50, b_eave_y - 0.10, bd - 0.50)
	))


func _add_villa_window(parent: Node3D, pos: Vector3, rot_y: float, w: float, h: float) -> void:
	var wn := Node3D.new()
	wn.position = pos
	wn.rotation.y = rot_y
	parent.add_child(wn)

	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.0, 0.0), Vector3(w + 0.16, h + 0.16, 0.10), _m_white, false, false)
	WorldBuilderUtils.add_box(wn, Vector3(0.0, -h * 0.5 - 0.10, 0.06), Vector3(w + 0.30, 0.10, 0.22), _m_white, false, false)
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.0, 0.03), Vector3(w - 0.04, h - 0.04, 0.06), _m_window_glow, false, false)
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.0, 0.06), Vector3(0.06, h, 0.04), _m_white, false, false)
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.05, 0.06), Vector3(w, 0.06, 0.04), _m_white, false, false)
	var sh_w := w * 0.32
	WorldBuilderUtils.add_box(wn, Vector3(-w * 0.5 - sh_w * 0.5 - 0.08, 0.0, 0.04), Vector3(sh_w, h + 0.06, 0.06), _m_shutter_green, false, false)
	WorldBuilderUtils.add_box(wn, Vector3( w * 0.5 + sh_w * 0.5 + 0.08, 0.0, 0.04), Vector3(sh_w, h + 0.06, 0.06), _m_shutter_green, false, false)


func _build_gable_prism_mesh(base_width_z: float, peak_h: float, thick_x: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := thick_x * 0.5
	var hz := base_width_z * 0.5
	var n_north := Vector3(0.0, hz, -peak_h).normalized()
	var n_south := Vector3(0.0, hz,  peak_h).normalized()

	st.set_normal(Vector3.RIGHT)
	st.add_vertex(Vector3(hx, 0.0, hz))
	st.add_vertex(Vector3(hx, peak_h, 0.0))
	st.add_vertex(Vector3(hx, 0.0, -hz))

	st.set_normal(Vector3.LEFT)
	st.add_vertex(Vector3(-hx, 0.0, -hz))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))
	st.add_vertex(Vector3(-hx, 0.0, hz))

	st.set_normal(n_north)
	st.add_vertex(Vector3(-hx, 0.0, -hz))
	st.add_vertex(Vector3( hx, peak_h, 0.0))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))
	st.add_vertex(Vector3(-hx, 0.0, -hz))
	st.add_vertex(Vector3( hx, 0.0, -hz))
	st.add_vertex(Vector3( hx, peak_h, 0.0))

	st.set_normal(n_south)
	st.add_vertex(Vector3( hx, 0.0, hz))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))
	st.add_vertex(Vector3( hx, peak_h, 0.0))
	st.add_vertex(Vector3( hx, 0.0, hz))
	st.add_vertex(Vector3(-hx, 0.0, hz))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))

	var arrs := st.commit_to_arrays()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	am.surface_set_material(0, mat)
	am.set_meta("cpu_arrays", arrs)
	return am


func _build_porch_veranda_and_rattan_tea_set() -> void:
	# West Entry Porch + Grand Ocean-View Timber Veranda:
	#   West Entry Porch: local X[-8.6..-6.0], Z[-3.4..+1.0] (World X[111.4..114.0], Z[-127.4..-123.0])
	#   Ocean-View Timber Veranda: local X[-9.0..+11.5], Z[+1.0..+7.5] (World X[111.0..131.5], Z[-123.0..-116.5])
	#   Keeps World (118.0, 2.95, -118.5) -> local (-2.0, 0.55, +5.5) and (116.8, 2.95, -119.6) 100% CLEAR for Player spawn!
	var deck := Node3D.new()
	deck.name = "SeaViewDeckAndPorch"
	add_child(deck)

	var deck_y := 0.45

	# 1. West Entry Porch (top Y = 0.45 -> World 2.85m, meets DOOR_LOCAL_POS (-6.80, 0.45, -1.00))
	WorldBuilderUtils.add_box(deck, Vector3(-7.30, deck_y * 0.5, -1.20), Vector3(2.60, deck_y, 4.40), _m_wood_deck, true, true, "WestEntryPorch")
	# 2. Grand Ocean-View Timber Veranda (20.5m x 6.5m, top Y = 0.45 -> World 2.85m)
	WorldBuilderUtils.add_box(deck, Vector3(1.25, deck_y * 0.5, 4.25), Vector3(20.50, deck_y, 6.50), _m_wood_deck, true, true, "SouthSeaViewVeranda")

	# Smooth walkable front stairs + invisible physics ramp on West Entry Porch down to Stone Landing (lx = -8.6 -> -9.5, lz = -1.0)
	WorldBuilderUtils.add_box(deck, Vector3(-8.82, 0.16, -1.00), Vector3(0.46, 0.32, 3.00), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(deck, Vector3(-9.20, 0.09, -1.00), Vector3(0.42, 0.18, 3.00), _m_wood_trim, false, true)
	WorldBuilderUtils.add_collider_ramp(deck, Vector3(-9.48, 0.08, -1.00), Vector3(-8.58, deck_y, -1.00), 3.00, 0.16)

	# Wide South garden stairs + invisible physics ramp descending from Veranda center-west (lx = -2.0, lz = +7.5 -> +8.4)
	WorldBuilderUtils.add_box(deck, Vector3(-2.00, 0.15, 7.72), Vector3(3.00, 0.30, 0.46), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(deck, Vector3(-2.00, 0.08, 8.12), Vector3(3.00, 0.16, 0.42), _m_wood_trim, false, true)
	WorldBuilderUtils.add_collider_ramp(deck, Vector3(-2.00, 0.02, 8.38), Vector3(-2.00, deck_y, 7.48), 3.00, 0.16)

	# White Porch & Veranda Columns (carefully spaced clear of Player spawn (-2.0, +5.5) and Port-View Cam (+3.0, +7.8)!)
	var col_pts: Array[Vector2] = [
		Vector2(-8.40, -3.20),
		Vector2(-8.40,  0.80),
		Vector2(-8.75,  1.08),
		Vector2(-8.75,  7.22),
		Vector2(-4.60,  7.22),
		Vector2( 1.40,  7.22),
		Vector2( 6.40,  7.22),
		Vector2(11.25,  7.22),
	]
	for cp in col_pts:
		WorldBuilderUtils.add_box(deck, Vector3(cp.x, deck_y + 1.52, cp.y), Vector3(0.20, 3.04, 0.20), _m_white, true, true)

	# Sloped Red Tiled Awning over West Entry Porch (trimmed Z[-3.65..+0.95] <= +1.05 so it NEVER slices pergola rafters!)
	var porch_roof := BoxMesh.new()
	porch_roof.size = Vector3(3.15, 0.14, 4.60)
	porch_roof.material = _m_roof
	var pr_mi := MeshInstance3D.new()
	pr_mi.mesh = porch_roof
	pr_mi.position = Vector3(-7.35, deck_y + 3.24, -1.35)
	pr_mi.rotation.z = 0.17
	pr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	deck.add_child(pr_mi)

	# Wooden Sea-View Pergola South Header, North Wall Ledger Beam (Z=+1.08 flush on Wing A wall) & Rafters (Z[+1.00..+7.36]!)
	WorldBuilderUtils.add_box(deck, Vector3(1.25, deck_y + 3.08, 7.22), Vector3(20.30, 0.18, 0.20), _m_white, false, false)
	WorldBuilderUtils.add_box(deck, Vector3(1.25, deck_y + 3.08, 1.08), Vector3(20.30, 0.18, 0.18), _m_white, false, false)
	var rafter_mesh := BoxMesh.new()
	rafter_mesh.size = Vector3(0.11, 0.16, 6.36)
	rafter_mesh.material = _m_wood_trim
	var rafter_xf: Array[Transform3D] = []
	for rx_i in range(22):
		var rx := -8.60 + float(rx_i) * 0.94
		rafter_xf.append(Transform3D(Basis.IDENTITY, Vector3(rx, deck_y + 3.24, 4.18)))
	WorldBuilderUtils.create_multimesh(deck, "VerandaPergolaRafters", rafter_mesh, rafter_xf, false, 200.0)

	# Veranda Safety Railings (leaving West entry stairs & South center-west stairs wide open!)
	_add_deck_railing(deck, Vector3(-8.85, deck_y, 4.25), Vector3(0.14, 0.90, 6.20), _m_white)
	_add_deck_railing(deck, Vector3(11.35, deck_y, 4.25), Vector3(0.14, 0.90, 6.20), _m_white)
	_add_deck_railing(deck, Vector3(-6.20, deck_y, 7.30), Vector3(5.20, 0.90, 0.14), _m_white)
	_add_deck_railing(deck, Vector3( 5.45, deck_y, 7.30), Vector3(11.80, 0.90, 0.14), _m_white)

	# Woven Rattan Tea Set on East-Center Veranda facing Kilo 636 Naval Harbor (Local (+5.4, 0.45, +4.3))
	var tea := Node3D.new()
	tea.name = "SeaViewRattanTeaSet"
	tea.position = Vector3(5.40, deck_y, 4.30)
	tea.rotation.y = -0.32 # Angled SW toward Kilo 636 Naval Harbor
	deck.add_child(tea)

	# Round rattan-framed tea table with slatted wood top & woven skirt
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.62, 0.0), 0.66, 0.66, 0.07, _m_wood_trim, true, true, 14)
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.56, 0.0), 0.60, 0.56, 0.08, _m_wood_dark, false, false, 12)
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.28, 0.0), 0.18, 0.24, 0.54, _m_wood_trim, false, false, 10)
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.03, 0.0), 0.40, 0.44, 0.06, _m_wood_dark, false, false, 10)
	# Porcelain teapot, 4 teacups & tropical fruit tray
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.67, 0.0), 0.30, 0.30, 0.02, _m_wood_dark, false, false, 12)
	WorldBuilderUtils.add_cylinder(tea, Vector3(-0.05, 0.76, -0.03), 0.085, 0.105, 0.15, _m_white, false, false, 10)
	WorldBuilderUtils.add_cylinder(tea, Vector3(-0.05, 0.84, -0.03), 0.035, 0.04, 0.03, _m_gold, false, false, 8)
	var cup_pts: Array[Vector2] = [Vector2(0.14, 0.08), Vector2(-0.14, 0.12), Vector2(0.12, -0.13), Vector2(-0.16, -0.10)]
	for cp_t in cup_pts:
		WorldBuilderUtils.add_cylinder(tea, Vector3(cp_t.x, 0.715, cp_t.y), 0.038, 0.032, 0.07, _m_white, false, false, 8)

	# 2-Seat Rattan Loveseat behind table facing SW toward harbor
	var love := Node3D.new()
	love.position = Vector3(0.0, 0.0, -1.32)
	tea.add_child(love)
	WorldBuilderUtils.add_box(love, Vector3(0.0, 0.24, 0.0), Vector3(1.62, 0.32, 0.72), _m_wood_trim, true, true)
	WorldBuilderUtils.add_box(love, Vector3(0.0, 0.46, 0.02), Vector3(1.48, 0.14, 0.64), _m_cream, false, false)
	WorldBuilderUtils.add_box(love, Vector3(0.0, 0.66, -0.32), Vector3(1.62, 0.64, 0.10), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(love, Vector3(0.0, 0.68, -0.22), Vector3(1.46, 0.44, 0.12), _m_cream, false, false)
	for ax_r: float in [-0.77, 0.77]:
		WorldBuilderUtils.add_box(love, Vector3(ax_r, 0.48, 0.0), Vector3(0.10, 0.48, 0.72), _m_wood_dark, false, false)

	# 2 Matching Rattan Armchairs flanking tea table facing sea harbor
	for side_c: float in [-1.0, 1.0]:
		var ch := Node3D.new()
		ch.position = Vector3(side_c * 1.28, 0.0, 0.12)
		ch.rotation.y = side_c * -0.58
		tea.add_child(ch)
		WorldBuilderUtils.add_box(ch, Vector3(0.0, 0.24, 0.0), Vector3(0.68, 0.32, 0.66), _m_wood_trim, true, true)
		WorldBuilderUtils.add_box(ch, Vector3(0.0, 0.45, 0.02), Vector3(0.58, 0.12, 0.56), _m_cream, false, false)
		WorldBuilderUtils.add_box(ch, Vector3(0.0, 0.66, -0.29), Vector3(0.68, 0.62, 0.09), _m_wood_trim, false, true)
		WorldBuilderUtils.add_box(ch, Vector3(0.0, 0.68, -0.20), Vector3(0.54, 0.42, 0.10), _m_cream, false, false)
		WorldBuilderUtils.add_box(ch, Vector3(-0.31, 0.48, 0.0), Vector3(0.08, 0.46, 0.64), _m_wood_dark, false, false)
		WorldBuilderUtils.add_box(ch, Vector3( 0.31, 0.48, 0.0), Vector3(0.08, 0.46, 0.64), _m_wood_dark, false, false)


func _build_garden_swing() -> void:
	# Sculpted Wooden Garden Swing ("Xich Du Go Vuon Bien") in SW lawn overlooking Naval Harbor!
	# Local (-12.6, 0.0, +7.2) -> World (107.4, 2.40, -116.8), inside fence & clear of walkway/stairs.
	var sw := Node3D.new()
	sw.name = "WoodenGardenSwing"
	sw.position = Vector3(-12.60, 0.0, 7.20)
	sw.rotation.y = 0.28 # Faces SSE toward sea & Kilo 636 harbor
	add_child(sw)

	# Compact stone patio pad under swing
	WorldBuilderUtils.add_box(sw, Vector3(0.0, 0.03, 0.0), Vector3(3.10, 0.06, 2.20), _m_stone_path, false, false)

	# A-Frame Teak Timber Support Legs (left & right) + Overhead Crossbeam + Slatted Shade Trellis
	for side_x: float in [-1.18, 1.18]:
		var leg_f := WorldBuilderUtils.add_box(sw, Vector3(side_x, 1.15, 0.38), Vector3(0.13, 2.38, 0.13), _m_wood_dark, true, true)
		leg_f.rotation.x = -0.28
		var leg_b := WorldBuilderUtils.add_box(sw, Vector3(side_x, 1.15, -0.38), Vector3(0.13, 2.38, 0.13), _m_wood_dark, true, true)
		leg_b.rotation.x = 0.28
		# Side tie-bar brace
		WorldBuilderUtils.add_box(sw, Vector3(side_x, 0.92, 0.0), Vector3(0.10, 0.10, 0.96), _m_wood_trim, false, false)

	# Top ridge beam + slatted pergola shade canopy
	WorldBuilderUtils.add_box(sw, Vector3(0.0, 2.26, 0.0), Vector3(2.84, 0.16, 0.16), _m_wood_dark, false, true)
	for rz: float in [-0.46, -0.23, 0.0, 0.23, 0.46]:
		WorldBuilderUtils.add_box(sw, Vector3(0.0, 2.40, rz), Vector3(2.96, 0.07, 0.10), _m_wood_trim, false, false)
	for rx: float in [-1.18, 0.0, 1.18]:
		WorldBuilderUtils.add_box(sw, Vector3(rx, 2.34, 0.0), Vector3(0.10, 0.09, 1.24), _m_wood_dark, false, false)

	# Twin Steel Suspension Chains holding the Suspended Teak Swing Bench
	for cx: float in [-0.78, 0.78]:
		WorldBuilderUtils.add_cylinder(sw, Vector3(cx, 1.42, -0.14), 0.018, 0.018, 1.62, _m_steel, false, false, 6)
		WorldBuilderUtils.add_cylinder(sw, Vector3(cx, 1.42,  0.22), 0.018, 0.018, 1.62, _m_steel, false, false, 6)

	# Suspended Slatted Wooden Bench Seat, Backrest, Armrests & Cushion
	WorldBuilderUtils.add_box(sw, Vector3(0.0, 0.56, 0.04), Vector3(1.66, 0.09, 0.58), _m_wood_deck, true, true, "GardenSwingBench")
	WorldBuilderUtils.add_box(sw, Vector3(0.0, 0.64, 0.04), Vector3(1.52, 0.08, 0.48), _m_cream, false, false)
	var back := WorldBuilderUtils.add_box(sw, Vector3(0.0, 0.92, -0.24), Vector3(1.66, 0.56, 0.08), _m_wood_deck, false, true)
	back.rotation.x = -0.16
	for ax_s: float in [-0.80, 0.80]:
		WorldBuilderUtils.add_box(sw, Vector3(ax_s, 0.76, 0.04), Vector3(0.08, 0.08, 0.58), _m_wood_dark, false, false)
		WorldBuilderUtils.add_box(sw, Vector3(ax_s, 0.66, 0.24), Vector3(0.07, 0.22, 0.07), _m_wood_dark, false, false)


func _build_phu_quoc_doghouse() -> void:
	# Charming Vietnamese wooden Phu Quoc Doghouse ("Chuong Cho Phu Quoc - Vang") on SW lawn
	# Local (-5.20, 0.0, 8.85), rot_y = PI - 0.35 -> arched entrance, "VANG" nameplate & bowls face OUT toward green lawn!
	# ZERO dynamic lights; all static parts use shared palette materials -> auto-batched cleanly!
	var dh := Node3D.new()
	dh.name = "PhuQuocDoghouse"
	dh.position = Vector3(-5.20, 0.0, 8.85)
	dh.rotation.y = PI - 0.35
	add_child(dh)

	# Compact stone base pad flush with lawn (lawn top Y=0.02 -> pad top Y=0.06)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.04, 0.04), Vector3(1.34, 0.04, 1.48), _m_stone_path, false, false)

	# 4 moisture-guard timber feet + raised wooden floor deck with front porch stoop (top Y=0.20)
	for fx: float in [-0.46, 0.46]:
		for fz: float in [-0.46, 0.52]:
			WorldBuilderUtils.add_box(dh, Vector3(fx, 0.10, fz), Vector3(0.09, 0.08, 0.09), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.17, 0.04), Vector3(1.12, 0.06, 1.24), _m_wood_deck, false, true)

	# Single clean physics collider around doghouse cabin body (Layer 1)
	var dh_body := StaticBody3D.new()
	dh_body.name = "PhuQuocDoghouseCollider"
	dh_body.collision_layer = 1
	dh_body.collision_mask = 0
	dh_body.position = Vector3(0.0, 0.72, 0.10)
	var dh_col := CollisionShape3D.new()
	var dh_shape := BoxShape3D.new()
	dh_shape.size = Vector3(1.10, 1.16, 1.04)
	dh_col.shape = dh_shape
	dh_body.add_child(dh_col)
	dh.add_child(dh_body)

	# Timber cabin walls (Y in [0.20..0.94], entrance cutout width 0.44m x height 0.54m facing local -Z toward yard/veranda)
	var eave_y := 0.94
	var wall_h := 0.74
	var wall_cy := 0.20 + wall_h * 0.5 # 0.57
	WorldBuilderUtils.add_box(dh, Vector3(0.0, wall_cy, 0.56), Vector3(1.04, wall_h, 0.08), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(dh, Vector3(-0.48, wall_cy, 0.10), Vector3(0.08, wall_h, 0.96), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(dh, Vector3( 0.48, wall_cy, 0.10), Vector3(0.08, wall_h, 0.96), _m_wood_trim, false, true)
	# Front wall cheeks + upper doorway header
	WorldBuilderUtils.add_box(dh, Vector3(-0.37, wall_cy, -0.36), Vector3(0.30, wall_h, 0.08), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(dh, Vector3( 0.37, wall_cy, -0.36), Vector3(0.30, wall_h, 0.08), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(dh, Vector3( 0.00, 0.84,    -0.36), Vector3(0.46, 0.20,   0.08), _m_wood_trim, false, true)

	# Shaded dark interior recess (cozy warm depth visible through entrance)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.215, 0.10), Vector3(0.86, 0.03, 0.84), _m_rubber, false, false)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.56,  0.50), Vector3(0.86, 0.68, 0.03), _m_rubber, false, false)
	WorldBuilderUtils.add_box(dh, Vector3(-0.42, 0.56, 0.10), Vector3(0.03, 0.68, 0.82), _m_rubber, false, false)
	WorldBuilderUtils.add_box(dh, Vector3( 0.42, 0.56, 0.10), Vector3(0.03, 0.68, 0.82), _m_rubber, false, false)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.91, 0.10), Vector3(0.86, 0.03, 0.82), _m_rubber, false, false)

	# White coastal corner trim posts, front porch awning posts & dark-wood entrance frame
	for cx: float in [-0.50, 0.50]:
		for cz: float in [-0.36, 0.56]:
			WorldBuilderUtils.add_box(dh, Vector3(cx, 0.58, cz), Vector3(0.09, 0.76, 0.09), _m_white, false, false)
	for px: float in [-0.48, 0.48]:
		WorldBuilderUtils.add_box(dh, Vector3(px, 0.55, -0.54), Vector3(0.06, 0.70, 0.06), _m_white, false, false)
	WorldBuilderUtils.add_box(dh, Vector3(-0.23, 0.48, -0.37), Vector3(0.05, 0.56, 0.11), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(dh, Vector3( 0.23, 0.48, -0.37), Vector3(0.05, 0.56, 0.11), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(dh, Vector3( 0.00, 0.76, -0.37), Vector3(0.52, 0.05, 0.11), _m_wood_dark, false, false)

	# Front & back triangular gables matching villa cream stucco
	var peak_h := 0.40
	var gable_dh := _build_gable_prism_mesh(1.04, peak_h, 0.09, _m_cream)
	for gz: float in [-0.36, 0.56]:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gable_dh
		gmi.position = Vector3(0.0, eave_y, gz)
		gmi.rotation.y = PI * 0.5
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dh.add_child(gmi)

	# Pitched terracotta red clay tile gable roof matching the main Naval Villa
	var hw := 0.52
	var run_x := hw + 0.20
	var drop_y := run_x * (peak_h / hw)
	var slope_len := sqrt(run_x * run_x + drop_y * drop_y) + 0.06
	var slope_ang := atan2(peak_h, hw)
	var roof_y := eave_y + peak_h - drop_y * 0.5 + 0.03
	for side_s: float in [-1.0, 1.0]:
		var rmesh := BoxMesh.new()
		rmesh.size = Vector3(slope_len, 0.07, 1.44)
		rmesh.material = _m_roof
		var rmi := MeshInstance3D.new()
		rmi.mesh = rmesh
		rmi.position = Vector3(side_s * run_x * 0.5, roof_y, 0.02)
		rmi.rotation.z = -side_s * slope_ang
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dh.add_child(rmi)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, eave_y + peak_h + 0.055, 0.02), Vector3(0.14, 0.08, 1.48), _m_roof, false, true)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, eave_y + peak_h + 0.105, 0.02), Vector3(0.07, 0.03, 1.50), _m_white, false, false)

	# Wooden bone-shaped nameplate "VANG" above front entrance facing local -Z
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.86, -0.408), Vector3(0.38, 0.14, 0.018), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(dh, Vector3(0.0, 0.86, -0.420), Vector3(0.34, 0.11, 0.024), _m_cream, false, false)
	for bx_n: float in [-0.165, 0.165]:
		for by_n: float in [-0.036, 0.036]:
			var knob := WorldBuilderUtils.add_cylinder(dh, Vector3(bx_n, 0.86 + by_n, -0.420), 0.044, 0.044, 0.024, _m_cream, false, false, 10)
			knob.rotation.x = PI * 0.5
	_add_sign_label(
		dh,
		"DoghouseNameplateLabel",
		"VÀNG",
		Vector3(0.0, 0.86, -0.438),
		PI,
		26,
		0.0022,
		Color(0.98, 0.86, 0.30),
		4,
		48.0
	)

	# Stainless steel food & water bowls on wooden mat beside front-west corner of doghouse
	var m_water_bowl := WorldBuilderUtils.get_mat("glass_navy")
	WorldBuilderUtils.add_box(dh, Vector3(-0.82, 0.045, -0.22), Vector3(0.36, 0.03, 0.74), _m_wood_deck, false, false)
	# Food bowl (front)
	WorldBuilderUtils.add_cylinder(dh, Vector3(-0.82, 0.10, -0.40), 0.125, 0.148, 0.085, _m_steel, false, false, 12)
	WorldBuilderUtils.add_cylinder(dh, Vector3(-0.82, 0.132, -0.40), 0.095, 0.110, 0.034, _m_wood_dark, false, false, 10)
	# Water bowl (rear)
	WorldBuilderUtils.add_cylinder(dh, Vector3(-0.82, 0.10, -0.04), 0.125, 0.148, 0.085, _m_steel, false, false, 12)
	WorldBuilderUtils.add_cylinder(dh, Vector3(-0.82, 0.130, -0.04), 0.108, 0.108, 0.014, m_water_bowl, false, false, 10)


func _spawn_outdoor_pet_dog() -> void:
	if not ResourceLoader.exists("res://scenes/characters/island_pet_dog.gd"):
		return
	var dog_script := load("res://scenes/characters/island_pet_dog.gd") as Script
	if dog_script == null:
		return
	var dog_node: Node = dog_script.new()
	if dog_node == null or not (dog_node is Node3D):
		return
	dog_node.name = "PhuQuocDogOutdoor"
	dog_node.set_meta("no_batch", true)
	add_child(dog_node)
	_outdoor_pet_dog = dog_node as Node3D
	if dog_node.has_method("setup"):
		dog_node.call(
			"setup",
			"outdoor",
			global_position + Vector3(-5.25, 0.02, 10.25),
			global_position + Vector3(-15.5, 0.0, -4.0),
			global_position + Vector3(10.0, 0.0, 11.0),
			1
		)


func _add_deck_railing(parent: Node3D, base_center: Vector3, dims: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = base_center + Vector3(0.0, dims.y * 0.5, 0.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

	var along_x: bool = dims.x >= dims.z
	var span: float = dims.x if along_x else dims.z
	var rail_thick: float = dims.z if along_x else dims.x
	var bot_size: Vector3 = Vector3(span, 0.06, rail_thick * 0.78) if along_x else Vector3(rail_thick * 0.78, 0.06, span)
	WorldBuilderUtils.add_box(parent, base_center + Vector3(0.0, dims.y - 0.04, 0.0), Vector3(dims.x, 0.08, dims.z), mat, false, false)
	WorldBuilderUtils.add_box(parent, base_center + Vector3(0.0, 0.16, 0.0), bot_size, mat, false, false)

	# Deck-seated end & intermediate newel posts + vertical balusters (auto-batched into shared mat bucket = +0 DC!)
	var post_w: float = minf(rail_thick * 0.86, 0.11)
	var n_bays: int = maxi(1, int(ceil(span / 3.2)))
	for pi in range(n_bays + 1):
		var pt_t: float = float(pi) / float(n_bays)
		var ofs: float = lerpf(-span * 0.5 + post_w * 0.5, span * 0.5 - post_w * 0.5, pt_t)
		var p_pos: Vector3 = base_center + (Vector3(ofs, dims.y * 0.5, 0.0) if along_x else Vector3(0.0, dims.y * 0.5, ofs))
		WorldBuilderUtils.add_box(parent, p_pos, Vector3(post_w, dims.y, post_w), mat, false, false)

	var bal_h: float = maxf(dims.y - 0.20, 0.20)
	var bal_y: float = base_center.y + 0.16 + bal_h * 0.5
	var inner_span: float = maxf(span - 0.24, 0.20)
	var n_bal: int = maxi(2, int(round(inner_span / 0.24)))
	for bi in range(n_bal + 1):
		var bt: float = float(bi) / float(n_bal)
		var b_ofs: float = lerpf(-inner_span * 0.5, inner_span * 0.5, bt)
		var b_pos: Vector3 = (
			Vector3(base_center.x + b_ofs, bal_y, base_center.z)
			if along_x
			else Vector3(base_center.x, bal_y, base_center.z + b_ofs)
		)
		WorldBuilderUtils.add_box(parent, b_pos, Vector3(0.045, bal_h, 0.045), mat, false, false)


func _build_porch_volumetric_lanterns() -> void:
	# Strictly 0 OmniLight3D/SpotLight3D! Emissive brass lanterns + additive volumetric light cones.
	var lanterns := Node3D.new()
	lanterns.name = "PorchVolumetricLanterns"
	add_child(lanterns)

	var cone_shader := Shader.new()
	cone_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 u_color : source_color = vec4(1.0, 0.86, 0.52, 0.17);
uniform float u_intensity = 0.0;
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.55) * smoothstep(0.0, 0.10, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = u_color.rgb;
	ALPHA = u_color.a * u_intensity * len_fade * edge_fade;
}
"""
	_porch_beam_mat = ShaderMaterial.new()
	_porch_beam_mat.shader = cone_shader
	_porch_beam_mat.set_shader_parameter("u_intensity", 0.0)

	# 1. West Front Entry Lantern, 2. Veranda Center-West Lantern (Rafter #7 X=-2.02), 3. Rattan Tea Veranda Lantern (Rafter #15 X=+5.50)
	var spots: Array[Vector3] = [
		Vector3(-7.30, 3.28, -1.00),
		Vector3(-2.02, 3.38,  4.30),
		Vector3( 5.50, 3.38,  4.30),
	]
	for sp in spots:
		WorldBuilderUtils.add_cylinder(lanterns, sp + Vector3(0.0, 0.20, 0.0), 0.025, 0.025, 0.34, _m_navy, false, false, 6)
		WorldBuilderUtils.add_cylinder(lanterns, sp + Vector3(0.0, 0.04, 0.0), 0.12, 0.22, 0.10, _m_navy, false, false, 10)
		WorldBuilderUtils.add_cylinder(lanterns, sp - Vector3(0.0, 0.09, 0.0), 0.11, 0.10, 0.20, _porch_bulb_mat, false, false, 10)

		var cone := CylinderMesh.new()
		cone.top_radius = 0.14
		cone.bottom_radius = 2.35
		cone.height = 2.80
		cone.radial_segments = 16
		cone.rings = 3
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = _porch_beam_mat
		var cmi := MeshInstance3D.new()
		cmi.mesh = cone
		cmi.position = sp - Vector3(0.0, 1.52, 0.0)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmi.visibility_range_end = 110.0
		cmi.visibility_range_end_margin = 14.0
		cmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		cmi.visible = false
		lanterns.add_child(cmi)
		_porch_lantern_cones.append(cmi)


func _build_se_corner_bang_vuong_tree() -> void:
	# Large Barringtonia ("Bang Vuong") Tree inside SE yard corner:
	# World (131.5, 2.40, -114.5) -> local (+11.5, 0.0, +9.5), strictly inside compound X[103..135], Z[-142..-112]!
	var tree := Node3D.new()
	tree.name = "CornerBangVuongPlanter"
	tree.position = Vector3(11.50, 0.0, 9.50)
	add_child(tree)

	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_bark := WorldBuilderUtils.get_mat("wood_brown")

	# Raised coastal teak planter box (2.30m x 0.56m x 2.30m, solid collider on collision_layer = 1)
	WorldBuilderUtils.add_box(tree, Vector3(0.0, 0.28, 0.0), Vector3(2.30, 0.56, 2.30), _m_wood_trim, true, true, "BangVuongPlanterBox")
	WorldBuilderUtils.add_box(tree, Vector3(0.0, 0.56, 0.0), Vector3(2.46, 0.08, 2.46), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(tree, Vector3(0.0, 0.53, 0.0), Vector3(2.04, 0.06, 2.04), m_soil, false, false)

	# Sculpted grand Bang Vuong trunk & 5 spreading primary bark boughs
	WorldBuilderUtils.add_cylinder(tree, Vector3(0.0, 1.95, 0.0), 0.22, 0.34, 2.90, m_bark, true, true, 10)
	var bough_specs: Array[Array] = [
		[Vector3(-0.68, 3.45, -0.26), Vector3( 0.18, 0.0,  0.58), 1.62],
		[Vector3( 0.64, 3.52,  0.30), Vector3(-0.22, 0.0, -0.56), 1.56],
		[Vector3(-0.24, 3.48,  0.64), Vector3(-0.54, 0.0,  0.18), 1.50],
		[Vector3( 0.28, 3.50, -0.60), Vector3( 0.52, 0.0, -0.20), 1.48],
		[Vector3( 0.04, 3.68,  0.08), Vector3(-0.10, 0.0,  0.12), 1.32],
	]
	for bs in bough_specs:
		var br := WorldBuilderUtils.add_cylinder(tree, bs[0] as Vector3, 0.09, 0.16, float(bs[2]), m_bark, false, true, 8)
		br.rotation = bs[1] as Vector3

	# Grand GPU-swaying alpha-cutout Bang Vuong umbrella canopy (24-card lush coastal crown)
	var leaf_mat := _make_foliage_wind_mat(Color(1.0, 1.0, 1.0), Color(0.36, 0.62, 0.26), 0.09, 1.4, 0.74, 0.18)
	var leaf_tex := FloraMultiMesh.load_foliage_tex("bang_vuong_leaf.png")
	if leaf_tex != null:
		leaf_mat.set_shader_parameter("u_albedo_tex", leaf_tex)
		leaf_mat.set_shader_parameter("u_use_texture", true)
		leaf_mat.set_shader_parameter("u_alpha_scissor", 0.44)
	var canopy_mesh := FloraMultiMesh.build_bang_vuong_canopy_mesh(0.76, 4.18)
	canopy_mesh.surface_set_material(0, leaf_mat)
	var canopy_xf: Array[Transform3D] = [Transform3D.IDENTITY]
	WorldBuilderUtils.create_multimesh(tree, "BangVuongCanopy", canopy_mesh, canopy_xf, false, 260.0)

	# Hanging 4-sided lantern square Qua Bang Vuong fruits
	var fruit_mat := _make_foliage_wind_mat(Color(0.42, 0.58, 0.24), Color(0.50, 0.64, 0.28), 0.12, 1.7, 0.74, 0.16)
	var fruit_mesh := FloraMultiMesh.build_bang_vuong_fruit_mesh(0.92)
	fruit_mesh.surface_set_material(0, fruit_mat)
	var fruit_xf: Array[Transform3D] = []
	for fi in range(8):
		var ang := (float(fi) / 8.0) * TAU + 0.25
		fruit_xf.append(Transform3D(Basis(Vector3.UP, ang), Vector3(cos(ang) * 1.42, 3.38, sin(ang) * 1.42)))
	WorldBuilderUtils.create_multimesh(tree, "BangVuongFruits", fruit_mesh, fruit_xf, false, 180.0)

	# Night-blooming Hoa Bang Vuong crossed star-burst blossom cards (open & glow 18:30 - 05:30!)
	_bang_vuong_flower_mat = _make_foliage_wind_mat(
		Color(1.0, 1.0, 1.0), Color(1.0, 0.80, 0.92),
		0.13, 1.85, 0.42, 0.28, 0.28, 1.35, Color(1.0, 0.80, 0.94)
	)
	var flower_tex := FloraMultiMesh.load_foliage_tex("bang_vuong_flower.png")
	if flower_tex != null:
		_bang_vuong_flower_mat.set_shader_parameter("u_albedo_tex", flower_tex)
		_bang_vuong_flower_mat.set_shader_parameter("u_use_texture", true)
		_bang_vuong_flower_mat.set_shader_parameter("u_alpha_scissor", 0.34)
	var flower_mesh := FloraMultiMesh.build_bang_vuong_flower_mesh(0.32)
	flower_mesh.surface_set_material(0, _bang_vuong_flower_mat)
	var flower_xf: Array[Transform3D] = []
	for fli in range(12):
		var ang := (float(fli) / 12.0) * TAU + 0.15
		var rad := 1.76 if (fli % 2 == 0) else 1.44
		var fy := 4.10 + sin(float(fli) * 1.7) * 0.36
		flower_xf.append(Transform3D(
			Basis.from_euler(Vector3(0.18 * sin(float(fli)), ang, 0.18 * cos(float(fli)))),
			Vector3(cos(ang) * rad, fy, sin(ang) * rad)
		))
	_bang_vuong_flowers_mm = WorldBuilderUtils.create_multimesh(tree, "BangVuongFlowers", flower_mesh, flower_xf, false, 200.0)
	_bang_vuong_flowers_mm.visible = false


func _make_foliage_wind_mat(
	base_col: Color,
	under_col: Color,
	sway_amp: float,
	sway_freq: float,
	rough: float,
	under_amt: float,
	bloom_boost: float = 0.0,
	bloom_emit: float = 0.0,
	bloom_col: Color = Color(1.0, 0.90, 0.94)
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/foliage_wind.gdshader")
	mat.set_shader_parameter("u_base_color", base_col)
	mat.set_shader_parameter("u_under_bounce_color", under_col)
	mat.set_shader_parameter("u_under_bounce_amount", under_amt)
	mat.set_shader_parameter("u_sway_amp", sway_amp)
	mat.set_shader_parameter("u_sway_freq", sway_freq)
	if OceanPhysics != null:
		mat.set_shader_parameter("u_foliage_phase", OceanPhysics.foliage_phase)
		mat.set_shader_parameter("u_foliage_flutter_phase", OceanPhysics.foliage_flutter_phase)
	mat.set_shader_parameter("u_roughness", rough)
	mat.set_shader_parameter("u_bloom_scale_boost", bloom_boost)
	mat.set_shader_parameter("u_bloom_emission", bloom_emit)
	mat.set_shader_parameter("u_bloom_color", bloom_col)
	_foliage_mats.append(mat)
	return mat


func _sync_night_and_wind(force: bool = false) -> void:
	var night_f: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var storm_f: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var wind_f: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
	var wd_v: Variant = _game_state.get("wind_dir_xz") if _game_state != null else Vector2(-0.70710678, 0.70710678)
	var wind_dir: Vector2 = wd_v if (wd_v is Vector2 and (wd_v as Vector2).is_finite() and (wd_v as Vector2).length_squared() > 1e-6) else Vector2(-0.70710678, 0.70710678)
	var bloom_f: float = float(_game_state.get("bang_vuong_bloom")) if _game_state != null else 0.0

	var glow := clampf(night_f * 1.15 + storm_f * 0.35, 0.0, 1.0)
	if force or absf(glow - _last_glow_val) > 0.005:
		_last_glow_val = glow
		if _porch_bulb_mat != null:
			_porch_bulb_mat.emission_energy_multiplier = lerpf(0.18, 3.40, glow)
		var show_cones := (glow > 0.15)
		for cone_mi in _porch_lantern_cones:
			if cone_mi != null and cone_mi.visible != show_cones:
				cone_mi.visible = show_cones
		if _porch_beam_mat != null and show_cones:
			_porch_beam_mat.set_shader_parameter("u_intensity", smoothstep(0.15, 0.85, glow))

	var wind_dirty := force or absf(wind_f - _last_wind_val) > 0.004 or wind_dir.distance_squared_to(_last_wind_dir) > 0.0001
	if wind_dirty:
		_last_wind_val = wind_f
		_last_wind_dir = wind_dir
	var fol_phase: float = OceanPhysics.foliage_phase if OceanPhysics != null else (float(_ocean_physics.get("foliage_phase")) if _ocean_physics != null else 0.0)
	var flt_phase: float = OceanPhysics.foliage_flutter_phase if OceanPhysics != null else (float(_ocean_physics.get("foliage_flutter_phase")) if _ocean_physics != null else 0.0)
	for fm in _foliage_mats:
		if wind_dirty:
			fm.set_shader_parameter("u_wind_strength", wind_f)
			fm.set_shader_parameter("u_wind_dir", wind_dir)
		fm.set_shader_parameter("u_foliage_phase", fol_phase)
		fm.set_shader_parameter("u_foliage_flutter_phase", flt_phase)
	if force or absf(bloom_f - _last_bloom_val) > 0.004:
		_last_bloom_val = bloom_f
		if _bang_vuong_flower_mat != null:
			_bang_vuong_flower_mat.set_shader_parameter("u_night_bloom", bloom_f)
		if _bang_vuong_flowers_mm != null:
			_bang_vuong_flowers_mm.visible = (bloom_f > 0.01)
