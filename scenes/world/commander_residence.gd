extends Node3D
class_name CommanderResidence

## Exterior Naval Villa for the Island Commander ("Nhà Ở Riêng Đảo Trưởng")
## Placed at World (120.0, 2.40, -124.0), strictly inside reserved SE coastal plot:
##   world x in [108.0, 132.0], z in [-134.0, -114.0]  (local x in [-12, +12], z in [-10, +10])
## Metal 60 FPS Guardrail #1: STRICTLY 0 OmniLight3D / 0 SpotLight3D / 0 DirectionalLight3D!
## Night warmth is achieved via emissive windows + additive volumetric porch light cones
## synced smoothly to GameState.night_factor.

const DOOR_LOCAL_POS := Vector3(-4.15, 0.45, -1.20)

var occluder_boxes: Array[AABB] = []

var _game_state: Node = null
var _ocean_physics: Node = null
var _porch_beam_mat: ShaderMaterial = null
var _porch_bulb_mat: StandardMaterial3D = null
var _villa_window_mat: StandardMaterial3D = null
var _bollard_glow_mat: StandardMaterial3D = null
var _foliage_mats: Array[ShaderMaterial] = []
var _bang_vuong_flower_mat: ShaderMaterial = null
var _bang_vuong_flowers_mm: MultiMeshInstance3D = null

var _m_wood_deck: StandardMaterial3D = null
var _m_wood_dark: StandardMaterial3D = null
var _m_wood_trim: StandardMaterial3D = null
var _m_shutter_teal: StandardMaterial3D = null
var _m_stone_path: StandardMaterial3D = null
var _m_ceramic: StandardMaterial3D = null
var _m_hedge: StandardMaterial3D = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_init_villa_materials()
	_build_courtyard_and_walkway()
	_build_picket_fence_and_mailbox()
	_build_naval_villa_architecture()
	_build_sea_view_deck_and_tea_set()
	_build_porch_volumetric_lanterns()
	_build_corner_bang_vuong_tree()
	WorldBuilderUtils.batch_static_meshes(self, 150.0)
	_sync_night_and_wind()


func _process(_delta: float) -> void:
	_sync_night_and_wind()


func get_door_world_pos() -> Vector3:
	if is_inside_tree():
		return to_global(DOOR_LOCAL_POS)
	return position + DOOR_LOCAL_POS


func _init_villa_materials() -> void:
	_m_wood_deck = WorldBuilderUtils.get_mat("wood_deck")

	_m_wood_dark = StandardMaterial3D.new()
	_m_wood_dark.albedo_color = Color(0.62, 0.56, 0.52)
	WorldBuilderUtils.apply_pbr_set(_m_wood_dark, "wood_interior", Vector3(0.65, 0.65, 0.65), 0.90, 0.95)

	_m_wood_trim = StandardMaterial3D.new()
	_m_wood_trim.albedo_color = Color(0.90, 0.84, 0.78)
	WorldBuilderUtils.apply_pbr_set(_m_wood_trim, "wood_deck", Vector3(0.55, 0.55, 0.55), 0.95, 0.95)

	_m_shutter_teal = StandardMaterial3D.new()
	_m_shutter_teal.albedo_color = Color(0.14, 0.36, 0.42)
	_m_shutter_teal.roughness = 0.62

	_m_stone_path = WorldBuilderUtils.get_mat("plaza")

	_m_ceramic = StandardMaterial3D.new()
	_m_ceramic.albedo_color = Color(0.88, 0.89, 0.91)
	_m_ceramic.roughness = 0.24

	_m_hedge = WorldBuilderUtils.get_mat("crop_green")

	_villa_window_mat = StandardMaterial3D.new()
	_villa_window_mat.albedo_color = Color(0.24, 0.35, 0.44)
	_villa_window_mat.roughness = 0.22
	_villa_window_mat.metallic = 0.15
	_villa_window_mat.emission_enabled = true
	_villa_window_mat.emission = Color(1.0, 0.82, 0.48)
	_villa_window_mat.emission_energy_multiplier = 0.18

	_porch_bulb_mat = StandardMaterial3D.new()
	_porch_bulb_mat.albedo_color = Color(1.0, 0.94, 0.78)
	_porch_bulb_mat.emission_enabled = true
	_porch_bulb_mat.emission = Color(1.0, 0.84, 0.50)
	_porch_bulb_mat.emission_energy_multiplier = 0.45

	_bollard_glow_mat = StandardMaterial3D.new()
	_bollard_glow_mat.albedo_color = Color(1.0, 0.92, 0.72)
	_bollard_glow_mat.emission_enabled = true
	_bollard_glow_mat.emission = Color(1.0, 0.82, 0.45)
	_bollard_glow_mat.emission_energy_multiplier = 0.25


func _build_courtyard_and_walkway() -> void:
	var yard := Node3D.new()
	yard.name = "CourtyardAndWalkway"
	add_child(yard)

	# Subtle manicured coastal lawn bed keeping exact Y=0.02 cleanly above base terrain
	var lawn_mat := WorldBuilderUtils.get_mat("tropical_grass")
	WorldBuilderUtils.add_box(yard, Vector3(0.0, -0.02, 0.0), Vector3(22.4, 0.08, 18.4), lawn_mat, false, false)

	# Stone walkway connecting West Island Path (-11.8, -1.2) -> Villa Front Porch Steps (-6.4, -1.2) [z in -2.4..0.0]
	WorldBuilderUtils.add_box(yard, Vector3(-9.0, 0.04, -1.2), Vector3(5.6, 0.08, 2.4), _m_stone_path, false, false)

	# Stone driveway/footpath connecting North-West Jeep Gate (-8.6, -9.5) -> Front Walkway edge (-8.6, -2.4) [no Z-fighting overlap!]
	WorldBuilderUtils.add_box(yard, Vector3(-8.6, 0.04, -5.95), Vector3(2.8, 0.08, 7.1), _m_stone_path, false, false)

	# Decorative stone stepping pavers curving from porch down toward the sea-view lawn
	var paver_mesh := BoxMesh.new()
	paver_mesh.size = Vector3(0.85, 0.06, 0.65)
	paver_mesh.material = _m_stone_path
	var paver_xf: Array[Transform3D] = []
	var paver_pts: Array[Vector2] = [
		Vector2(-7.8, 1.4), Vector2(-7.5, 2.5), Vector2(-7.0, 3.6),
		Vector2(-6.4, 4.7), Vector2(-5.4, 5.6), Vector2(-4.1, 6.4),
		Vector2(-2.6, 7.1), Vector2(-1.1, 7.5), Vector2(0.5, 7.7),
		Vector2(2.2, 7.7), Vector2(3.9, 7.6), Vector2(5.5, 7.4),
	]
	for i in range(paver_pts.size()):
		var pt := paver_pts[i]
		var rot_y := float(i) * 0.08 - 0.35
		paver_xf.append(Transform3D(Basis(Vector3.UP, rot_y), Vector3(pt.x, 0.04, pt.y)))
	WorldBuilderUtils.create_multimesh(yard, "GardenSteppingStones", paver_mesh, paver_xf, false, 180.0)

	# Solar garden bollards flanking walkway (emissive glow cap only, 0 dynamic lights!)
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var bollard_spots: Array[Vector3] = [
		Vector3(-10.2, 0.0, -7.8),
		Vector3(-6.9, 0.0, -7.8),
		Vector3(-10.2, 0.0, -3.2),
		Vector3(-10.2, 0.0, 0.6),
		Vector3(-6.9, 0.0, 1.6),
		Vector3(5.6, 0.0, 8.1),
	]
	for bp in bollard_spots:
		WorldBuilderUtils.add_cylinder(yard, bp + Vector3(0.0, 0.30, 0.0), 0.065, 0.075, 0.60, m_steel, false, false, 8)
		WorldBuilderUtils.add_cylinder(yard, bp + Vector3(0.0, 0.66, 0.0), 0.075, 0.075, 0.14, _bollard_glow_mat, false, false, 8)
		WorldBuilderUtils.add_cylinder(yard, bp + Vector3(0.0, 0.76, 0.0), 0.03, 0.095, 0.07, m_steel, false, false, 8)

	# Trimmed coastal garden hedges inside North-East and East fence edges
	WorldBuilderUtils.add_box(yard, Vector3(4.5, 0.38, -8.55), Vector3(11.6, 0.76, 0.85), _m_hedge, true, false)
	WorldBuilderUtils.add_box(yard, Vector3(10.55, 0.38, -2.2), Vector3(0.85, 0.76, 11.4), _m_hedge, true, false)


func _build_picket_fence_and_mailbox() -> void:
	var fence := Node3D.new()
	fence.name = "PerimeterPicketFence"
	add_child(fence)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Fence segments [p0, p1] strictly inside [-11.3..+11.3, -9.3..+9.3]
	# Open NW Jeep gate: North edge x in [-11.3, -6.2] OPEN (5.1m wide facing Jeep at (108,-135))
	# Open West walkway gate: West edge z in [-4.2, +2.4] OPEN (6.6m wide meeting island concrete path)
	var segments: Array[Array] = [
		[Vector2(-6.2, -9.3), Vector2(11.3, -9.3)],   # North fence East of Jeep gate
		[Vector2(11.3, -9.3), Vector2(11.3, 9.3)],    # East fence
		[Vector2(11.3, 9.3), Vector2(-11.3, 9.3)],    # South sea-facing low picket fence
		[Vector2(-11.3, 9.3), Vector2(-11.3, 2.4)],   # West fence South wing
		[Vector2(-11.3, -4.2), Vector2(-11.3, -9.3)], # West fence North wing
	]

	var picket_mesh := BoxMesh.new()
	picket_mesh.size = Vector3(0.09, 0.94, 0.04)
	picket_mesh.material = m_white
	var picket_xf: Array[Transform3D] = []

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.18, 1.12, 0.18)
	post_mesh.material = m_white
	var post_xf: Array[Transform3D] = []

	for seg in segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var diff := b - a
		var length := diff.length()
		var mid := (a + b) * 0.5
		var yaw := atan2(diff.x, diff.y)
		var basis := Basis(Vector3.UP, yaw)

		# Horizontal rails + solid collider along segment (collision_layer = 1)
		var rail_body := StaticBody3D.new()
		rail_body.collision_layer = 1
		rail_body.collision_mask = 0
		rail_body.position = Vector3(mid.x, 0.50, mid.y)
		rail_body.rotation.y = yaw
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.22, 1.02, length)
		col.shape = shape
		rail_body.add_child(col)
		fence.add_child(rail_body)

		for ry in [0.24, 0.74]:
			var rm := BoxMesh.new()
			rm.size = Vector3(0.07, 0.07, length)
			rm.material = m_white
			var rmi := MeshInstance3D.new()
			rmi.mesh = rm
			rmi.position = Vector3(mid.x, ry, mid.y)
			rmi.rotation.y = yaw
			rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fence.add_child(rmi)

		# Fence posts every ~2.6m
		var n_posts := maxi(2, int(round(length / 2.6)) + 1)
		for pi in range(n_posts):
			var t := float(pi) / float(n_posts - 1)
			var pt := a.lerp(b, t)
			post_xf.append(Transform3D(Basis.IDENTITY, Vector3(pt.x, 0.56, pt.y)))

		# Vertical white pickets every 0.28m (1 MultiMesh draw call!)
		var n_pickets := maxi(2, int(floor(length / 0.28)))
		for ki in range(1, n_pickets):
			var t := float(ki) / float(n_pickets)
			var pt := a.lerp(b, t)
			picket_xf.append(Transform3D(basis, Vector3(pt.x, 0.50, pt.y)))

	WorldBuilderUtils.create_multimesh(fence, "PicketSlatsMultiMesh", picket_mesh, picket_xf, false, 260.0)
	WorldBuilderUtils.create_multimesh(fence, "FencePostsMultiMesh", post_mesh, post_xf, true, 300.0)

	# Tall White Gate Pillars with Red-Gold Naval Caps framing both openings
	var gate_pillars: Array[Vector2] = [
		Vector2(-11.3, -9.3),
		Vector2(-6.2, -9.3),
		Vector2(-11.3, -4.2),
		Vector2(-11.3, 2.4),
	]
	for gp in gate_pillars:
		WorldBuilderUtils.add_box(fence, Vector3(gp.x, 0.72, gp.y), Vector3(0.42, 1.44, 0.42), m_white, true, true)
		WorldBuilderUtils.add_box(fence, Vector3(gp.x, 1.49, gp.y), Vector3(0.52, 0.10, 0.52), m_red, false, false)
		WorldBuilderUtils.add_box(fence, Vector3(gp.x, 1.59, gp.y), Vector3(0.24, 0.12, 0.24), m_gold, false, false)

	# Red-White Naval Mailbox ("Hòm Thư Đảo Trưởng") next to NW Jeep Gate pillar
	var mb := Node3D.new()
	mb.name = "NavalMailbox"
	mb.position = Vector3(-5.65, 0.0, -8.85)
	fence.add_child(mb)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 0.55, 0.0), Vector3(0.11, 1.10, 0.11), m_white, true, false)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 1.16, 0.0), Vector3(0.32, 0.24, 0.44), m_red, false, true)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 1.29, 0.0), Vector3(0.34, 0.06, 0.46), m_white, false, false)
	WorldBuilderUtils.add_box(mb, Vector3(0.0, 1.16, -0.225), Vector3(0.24, 0.05, 0.02), m_white, false, false)
	WorldBuilderUtils.add_box(mb, Vector3(0.175, 1.22, -0.08), Vector3(0.03, 0.18, 0.04), m_gold, false, false)


func _build_naval_villa_architecture() -> void:
	var villa := Node3D.new()
	villa.name = "NavalVillaStructure"
	add_child(villa)

	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	# Villa center: x = +3.0, z = -2.1 -> footprint x in [-2.8, +8.8] (11.6m), z in [-6.8, +2.6] (9.4m)
	var vx := 3.0
	var vz := -2.1
	var vw := 11.6
	var vd := 9.4
	var plinth_h := 0.45
	var wall_h := 3.55
	var eave_y := plinth_h + wall_h # 4.00m

	# Concrete plinth foundation + subtle navy baseboard trim
	WorldBuilderUtils.add_box(villa, Vector3(vx, plinth_h * 0.5, vz), Vector3(vw + 0.3, plinth_h, vd + 0.3), m_conc, true, true, "VillaPlinth")
	WorldBuilderUtils.add_box(villa, Vector3(vx, plinth_h + 0.14, vz), Vector3(vw + 0.12, 0.28, vd + 0.12), m_navy, false, false)

	# Main Cream Stucco Villa Core (solid collider on collision_layer = 1)
	WorldBuilderUtils.add_box(villa, Vector3(vx, plinth_h + wall_h * 0.5, vz), Vector3(vw, wall_h, vd), m_cream, true, true, "VillaMainBody")

	# Crisp White Corner Pilasters & Top Cornice Band
	for cx in [vx - vw * 0.5, vx + vw * 0.5]:
		for cz in [vz - vd * 0.5, vz + vd * 0.5]:
			WorldBuilderUtils.add_box(villa, Vector3(cx, plinth_h + wall_h * 0.5, cz), Vector3(0.36, wall_h + 0.08, 0.36), m_white, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(vx, eave_y - 0.12, vz), Vector3(vw + 0.35, 0.24, vd + 0.35), m_white, false, false)

	# Pitched Red Vietnamese Tiled Roof (true pitched gable + overhangs + golden ridge cap!)
	var roof_overhang_x := vw + 1.8 # 13.4m E-W length
	var half_span_z := vd * 0.5 + 1.15 # 5.85m half span N-S
	var ridge_rise := 2.35
	var slope_len := sqrt(half_span_z * half_span_z + ridge_rise * ridge_rise)
	var slope_angle := atan2(ridge_rise, half_span_z)

	# North & South pitched tiled roof slopes
	for side_z in [-1.0, 1.0]:
		var slope_mesh := BoxMesh.new()
		slope_mesh.size = Vector3(roof_overhang_x, 0.22, slope_len + 0.20)
		slope_mesh.material = m_roof
		var smi := MeshInstance3D.new()
		smi.mesh = slope_mesh
		smi.position = Vector3(vx, eave_y + ridge_rise * 0.5, vz + side_z * (half_span_z * 0.5))
		smi.rotation.x = side_z * slope_angle
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		villa.add_child(smi)

	# Roof Ridge Beam & Vietnamese Terracotta Finial Trim
	WorldBuilderUtils.add_box(villa, Vector3(vx, eave_y + ridge_rise + 0.08, vz), Vector3(roof_overhang_x + 0.24, 0.26, 0.34), m_roof, false, true)
	WorldBuilderUtils.add_box(villa, Vector3(vx, eave_y + ridge_rise + 0.23, vz), Vector3(roof_overhang_x + 0.30, 0.08, 0.18), m_white, false, false)

	# Triangular Cream Gable End Walls (East & West ends closing the pitched roof cleanly!)
	var gable_mesh := _build_gable_prism_mesh(vd, ridge_rise, 0.24, m_cream)
	for side_x in [-1.0, 1.0]:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gable_mesh
		gmi.position = Vector3(vx + side_x * (vw * 0.5 - 0.10), eave_y, vz)
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		villa.add_child(gmi)
		# Decorative circular coastal attic louver vent on each gable
		WorldBuilderUtils.add_cylinder(
			villa,
			Vector3(vx + side_x * (vw * 0.5 + 0.04), eave_y + ridge_rise * 0.45, vz),
			0.44, 0.44, 0.10, m_white, false, false, 12
		).rotation.z = PI * 0.5
		WorldBuilderUtils.add_cylinder(
			villa,
			Vector3(vx + side_x * (vw * 0.5 + 0.07), eave_y + ridge_rise * 0.45, vz),
			0.34, 0.34, 0.08, _m_shutter_teal, false, false, 12
		).rotation.z = PI * 0.5

	# Front Entrance Door on West Facade (x = vx - vw*0.5 = -2.80, z = -1.20) facing West/SW
	var door_x := vx - vw * 0.5 - 0.05
	var door_z := -1.20
	# Crisp white doorframe + polished mahogany double door + brass handles + glass transom
	WorldBuilderUtils.add_box(villa, Vector3(door_x, plinth_h + 1.25, door_z), Vector3(0.18, 2.50, 1.92), m_white, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.03, plinth_h + 1.12, door_z - 0.42), Vector3(0.12, 2.22, 0.80), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.03, plinth_h + 1.12, door_z + 0.42), Vector3(0.12, 2.22, 0.80), _m_wood_dark, false, false)
	# Warm glowing glass panels in top half of doors & transom
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.06, plinth_h + 1.56, door_z - 0.42), Vector3(0.06, 0.78, 0.54), _villa_window_mat, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.06, plinth_h + 1.56, door_z + 0.42), Vector3(0.06, 0.78, 0.54), _villa_window_mat, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.05, plinth_h + 2.34, door_z), Vector3(0.08, 0.28, 1.66), _villa_window_mat, false, false)
	# Brass door handles & Commander House red-gold nameplate
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.11, plinth_h + 1.02, door_z - 0.10), Vector3(0.05, 0.22, 0.04), m_gold, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.11, plinth_h + 1.02, door_z + 0.10), Vector3(0.05, 0.22, 0.04), m_gold, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.04, plinth_h + 1.92, door_z + 1.32), Vector3(0.06, 0.34, 0.62), m_red, false, false)
	WorldBuilderUtils.add_box(villa, Vector3(door_x - 0.06, plinth_h + 1.92, door_z + 1.32), Vector3(0.04, 0.24, 0.52), m_gold, false, false)

	# Warm Night-Glowing Windows with White Frames & Coastal Teal Louvered Shutters
	# South sea-view facade (facing SSN-189!)
	for wx in [0.1, 3.0, 5.9]:
		_add_villa_window(villa, Vector3(wx, plinth_h + 1.92, vz + vd * 0.5 + 0.04), 0.0, 1.75, 1.45)
	# North facade (facing Jeep & island plaza)
	for wx in [-0.2, 3.0, 6.2]:
		_add_villa_window(villa, Vector3(wx, plinth_h + 1.92, vz - vd * 0.5 - 0.04), PI, 1.65, 1.35)
	# West facade North window (beside front door)
	_add_villa_window(villa, Vector3(vx - vw * 0.5 - 0.04, plinth_h + 1.92, -4.75), -PI * 0.5, 1.60, 1.35)
	# East facade windows
	for wz in [-4.2, 0.1]:
		_add_villa_window(villa, Vector3(vx + vw * 0.5 + 0.04, plinth_h + 1.92, wz), PI * 0.5, 1.60, 1.35)

	# Register villa core into hardware ArrayOccluder3D (world-space AABB!)
	occluder_boxes.append(AABB(
		global_position + Vector3(vx - vw * 0.5 + 0.2, 0.0, vz - vd * 0.5 + 0.2),
		Vector3(vw - 0.4, eave_y - 0.1, vd - 0.4)
	))


func _add_villa_window(parent: Node3D, pos: Vector3, rot_y: float, w: float, h: float) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var wn := Node3D.new()
	wn.position = pos
	wn.rotation.y = rot_y
	parent.add_child(wn)

	# Outer white frame & sill
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.0, 0.0), Vector3(w + 0.16, h + 0.16, 0.10), m_white, false, false)
	WorldBuilderUtils.add_box(wn, Vector3(0.0, -h * 0.5 - 0.10, 0.06), Vector3(w + 0.30, 0.10, 0.22), m_white, false, false)
	# Warm night-emissive window glass
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.0, 0.03), Vector3(w - 0.04, h - 0.04, 0.06), _villa_window_mat, false, false)
	# Cross mullions
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.0, 0.06), Vector3(0.06, h, 0.04), m_white, false, false)
	WorldBuilderUtils.add_box(wn, Vector3(0.0, 0.05, 0.06), Vector3(w, 0.06, 0.04), m_white, false, false)
	# Louvered teal wooden shutters flanking window
	var sh_w := w * 0.34
	WorldBuilderUtils.add_box(wn, Vector3(-w * 0.5 - sh_w * 0.5 - 0.08, 0.0, 0.04), Vector3(sh_w, h + 0.06, 0.06), _m_shutter_teal, false, false)
	WorldBuilderUtils.add_box(wn, Vector3( w * 0.5 + sh_w * 0.5 + 0.08, 0.0, 0.04), Vector3(sh_w, h + 0.06, 0.06), _m_shutter_teal, false, false)


func _build_gable_prism_mesh(base_width_z: float, peak_h: float, thick_x: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := thick_x * 0.5
	var hz := base_width_z * 0.5
	var n_north := Vector3(0.0, hz, -peak_h).normalized()
	var n_south := Vector3(0.0, hz,  peak_h).normalized()

	# East (+X) triangle — outward CW winding, crisp flat +X normal
	st.set_normal(Vector3.RIGHT)
	st.add_vertex(Vector3(hx, 0.0, hz))
	st.add_vertex(Vector3(hx, peak_h, 0.0))
	st.add_vertex(Vector3(hx, 0.0, -hz))

	# West (-X) triangle — outward CW winding, crisp flat -X normal
	st.set_normal(Vector3.LEFT)
	st.add_vertex(Vector3(-hx, 0.0, -hz))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))
	st.add_vertex(Vector3(-hx, 0.0, hz))

	# North (-Z, +Y) slope quad — outward CW winding
	st.set_normal(n_north)
	st.add_vertex(Vector3(-hx, 0.0, -hz))
	st.add_vertex(Vector3( hx, peak_h, 0.0))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))
	st.add_vertex(Vector3(-hx, 0.0, -hz))
	st.add_vertex(Vector3( hx, 0.0, -hz))
	st.add_vertex(Vector3( hx, peak_h, 0.0))

	# South (+Z, +Y) slope quad — outward CW winding
	st.set_normal(n_south)
	st.add_vertex(Vector3( hx, 0.0, hz))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))
	st.add_vertex(Vector3( hx, peak_h, 0.0))
	st.add_vertex(Vector3( hx, 0.0, hz))
	st.add_vertex(Vector3(-hx, 0.0, hz))
	st.add_vertex(Vector3(-hx, peak_h, 0.0))

	var am := st.commit()
	am.surface_set_material(0, mat)
	return am


func _build_sea_view_deck_and_tea_set() -> void:
	var deck := Node3D.new()
	deck.name = "SeaViewDeckAndPorch"
	add_child(deck)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var deck_y := 0.45

	# Wrap-around Elevated Wooden Deck:
	# 1. West Entry Porch: x in [-5.8, -2.8], z in [-3.4, +2.6] (top at y = 0.45)
	WorldBuilderUtils.add_box(deck, Vector3(-4.3, deck_y * 0.5, -0.4), Vector3(3.0, deck_y, 6.0), _m_wood_deck, true, true, "WestEntryPorch")
	# 2. South-West Sea-View Deck facing SSN-189: x in [-5.8, +8.4], z in [+2.6, +6.4] (top at y = 0.45)
	WorldBuilderUtils.add_box(deck, Vector3(1.3, deck_y * 0.5, 4.5), Vector3(14.2, deck_y, 3.8), _m_wood_deck, true, true, "SouthSeaViewDeck")

	# Smooth walkable front stairs + ramp on West porch leading down to stone walkway (x=-5.8 -> -6.8, z in [-2.6, +0.2])
	WorldBuilderUtils.add_box(deck, Vector3(-6.05, 0.15, -1.2), Vector3(0.50, 0.30, 2.8), _m_wood_trim, false, true)
	WorldBuilderUtils.add_box(deck, Vector3(-6.45, 0.08, -1.2), Vector3(0.45, 0.16, 2.8), _m_wood_trim, false, true)
	WorldBuilderUtils.add_ramp(deck, Vector3(-6.75, 0.02, -1.2), Vector3(-5.75, deck_y, -1.2), 2.8, _m_wood_trim, 0.18)

	# Second smooth garden step down from SW deck edge (x=-3.2, z=+6.4 -> +7.2)
	WorldBuilderUtils.add_box(deck, Vector3(-3.2, 0.14, 6.65), Vector3(2.4, 0.28, 0.48), _m_wood_trim, false, true)
	WorldBuilderUtils.add_ramp(deck, Vector3(-3.2, 0.02, 7.20), Vector3(-3.2, deck_y, 6.35), 2.4, _m_wood_trim, 0.18)

	# Crisp White Wooden Porch Columns supporting West Entry Awning & South Sea-View Pergola
	var col_pts: Array[Vector2] = [
		Vector2(-5.55, -3.15),
		Vector2(-5.55, 0.65),
		Vector2(-5.55, 6.15),
		Vector2(-1.40, 6.15),
		Vector2(3.40, 6.15),
		Vector2(8.15, 6.15),
	]
	for cp in col_pts:
		WorldBuilderUtils.add_box(deck, Vector3(cp.x, deck_y + 1.50, cp.y), Vector3(0.20, 3.00, 0.20), m_white, true, true)

	# Sloped Porch Roof Canopy over West Front Entrance
	var porch_roof := BoxMesh.new()
	porch_roof.size = Vector3(3.4, 0.14, 6.6)
	porch_roof.material = m_roof
	var pr_mi := MeshInstance3D.new()
	pr_mi.mesh = porch_roof
	pr_mi.position = Vector3(-4.35, deck_y + 3.22, -0.4)
	pr_mi.rotation.z = 0.17
	pr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	deck.add_child(pr_mi)

	# Wooden Sea-View Pergola Header & Rafters along South Deck (x in [-5.6, +8.3], z in [2.6, 6.3])
	WorldBuilderUtils.add_box(deck, Vector3(1.3, deck_y + 3.05, 6.15), Vector3(14.0, 0.18, 0.20), m_white, false, false)
	var rafter_mesh := BoxMesh.new()
	rafter_mesh.size = Vector3(0.11, 0.16, 4.0)
	rafter_mesh.material = _m_wood_trim
	var rafter_xf: Array[Transform3D] = []
	for rx_i in range(16):
		var rx := -5.4 + float(rx_i) * 0.90
		rafter_xf.append(Transform3D(Basis.IDENTITY, Vector3(rx, deck_y + 3.20, 4.45)))
	WorldBuilderUtils.create_multimesh(deck, "DeckPergolaRafters", rafter_mesh, rafter_xf, false, 200.0)

	# Wooden Deck Safety Railings (leaving stairs open at West z in [-2.6, 0.2] and South x in [-4.4, -2.0])
	_add_deck_railing(deck, Vector3(-5.60, deck_y, 3.40), Vector3(0.14, 0.90, 5.60), m_white)
	_add_deck_railing(deck, Vector3(3.20, deck_y, 6.22), Vector3(10.20, 0.90, 0.14), m_white)
	_add_deck_railing(deck, Vector3(8.22, deck_y, 4.45), Vector3(0.14, 0.90, 3.60), m_white)

	# Porch Tea Table & 2 Wooden Chairs angled South-West directly toward SSN-189 Submarine!
	var tea := Node3D.new()
	tea.name = "SeaViewTeaSet"
	tea.position = Vector3(2.2, deck_y, 4.55)
	tea.rotation.y = -0.35 # Angled SW toward SSN-189 at (68, 0, 18)
	deck.add_child(tea)

	# Round wooden tea table
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.64, 0.0), 0.56, 0.56, 0.06, _m_wood_dark, true, true, 14)
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.32, 0.0), 0.08, 0.11, 0.62, _m_wood_dark, false, false, 8)
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.03, 0.0), 0.34, 0.38, 0.06, _m_wood_dark, false, false, 10)
	# Ceramic teapot & 2 teacups on tray
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.0, 0.685, 0.0), 0.24, 0.24, 0.02, _m_wood_trim, false, false, 12)
	WorldBuilderUtils.add_cylinder(tea, Vector3(-0.04, 0.77, -0.02), 0.08, 0.10, 0.14, _m_ceramic, false, false, 10)
	WorldBuilderUtils.add_cylinder(tea, Vector3(0.13, 0.73, 0.06), 0.038, 0.032, 0.07, _m_ceramic, false, false, 8)
	WorldBuilderUtils.add_cylinder(tea, Vector3(-0.14, 0.73, 0.11), 0.038, 0.032, 0.07, _m_ceramic, false, false, 8)

	# Two Wooden Deck Chairs flanking tea table facing SW sea
	for side_c in [-1.0, 1.0]:
		var ch := Node3D.new()
		ch.position = Vector3(side_c * 1.05, 0.0, -0.15)
		ch.rotation.y = side_c * -0.42
		tea.add_child(ch)
		# Seat, backrest, armrests & legs
		WorldBuilderUtils.add_box(ch, Vector3(0.0, 0.44, 0.0), Vector3(0.58, 0.06, 0.56), _m_wood_trim, true, false)
		WorldBuilderUtils.add_box(ch, Vector3(0.0, 0.76, -0.25), Vector3(0.58, 0.58, 0.06), _m_wood_trim, false, false)
		WorldBuilderUtils.add_box(ch, Vector3(-0.27, 0.60, 0.0), Vector3(0.06, 0.05, 0.54), _m_wood_dark, false, false)
		WorldBuilderUtils.add_box(ch, Vector3( 0.27, 0.60, 0.0), Vector3(0.06, 0.05, 0.54), _m_wood_dark, false, false)
		for lx in [-0.24, 0.24]:
			for lz in [-0.23, 0.23]:
				WorldBuilderUtils.add_box(ch, Vector3(lx, 0.22, lz), Vector3(0.055, 0.44, 0.055), _m_wood_dark, false, false)


func _add_deck_railing(parent: Node3D, base_center: Vector3, dims: Vector3, mat: Material) -> void:
	# Top cap rail + mid rail + collider on collision_layer = 1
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

	WorldBuilderUtils.add_box(parent, base_center + Vector3(0.0, dims.y - 0.04, 0.0), Vector3(dims.x, 0.08, dims.z), mat, false, false)
	WorldBuilderUtils.add_box(parent, base_center + Vector3(0.0, 0.16, 0.0), Vector3(dims.x * 0.85, 0.06, dims.z * 0.85), mat, false, false)


func _build_porch_volumetric_lanterns() -> void:
	# Strictly 0 OmniLight3D/SpotLight3D! Emissive brass lanterns + additive volumetric light cones.
	var lanterns := Node3D.new()
	lanterns.name = "PorchVolumetricLanterns"
	add_child(lanterns)

	var m_navy := WorldBuilderUtils.get_mat("navy_steel")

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

	# 1. Front Entry Door Lantern + 2. Sea-View Tea Deck Lantern
	var spots: Array[Vector3] = [
		Vector3(-4.15, 3.25, -1.20),
		Vector3(2.20, 3.35, 4.55),
	]
	for sp in spots:
		WorldBuilderUtils.add_cylinder(lanterns, sp + Vector3(0.0, 0.22, 0.0), 0.025, 0.025, 0.36, m_navy, false, false, 6)
		WorldBuilderUtils.add_cylinder(lanterns, sp + Vector3(0.0, 0.04, 0.0), 0.12, 0.22, 0.10, m_navy, false, false, 10)
		WorldBuilderUtils.add_cylinder(lanterns, sp - Vector3(0.0, 0.09, 0.0), 0.11, 0.10, 0.20, _porch_bulb_mat, false, false, 10)

		var cone := CylinderMesh.new()
		cone.top_radius = 0.14
		cone.bottom_radius = 2.25
		cone.height = 2.75
		cone.radial_segments = 16
		cone.rings = 3
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = _porch_beam_mat
		var cmi := MeshInstance3D.new()
		cmi.mesh = cone
		cmi.position = sp - Vector3(0.0, 1.50, 0.0)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lanterns.add_child(cmi)


func _build_corner_bang_vuong_tree() -> void:
	# Corner Bang Vuong tree in SE courtyard wooden planter at local (8.6, 0.0, 7.0)
	# -> world (128.6, 2.40, -117.0), strictly inside [108..132, -134..-114] and 27m from Jeep!
	var tree := Node3D.new()
	tree.name = "CornerBangVuongPlanter"
	tree.position = Vector3(8.6, 0.0, 7.0)
	add_child(tree)

	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_bark := WorldBuilderUtils.get_mat("wood_brown")

	# Raised coastal teak planter box (2.1m x 0.56m x 2.1m, solid collider on collision_layer = 1)
	WorldBuilderUtils.add_box(tree, Vector3(0.0, 0.28, 0.0), Vector3(2.10, 0.56, 2.10), _m_wood_trim, true, true, "BangVuongPlanterBox")
	WorldBuilderUtils.add_box(tree, Vector3(0.0, 0.56, 0.0), Vector3(2.24, 0.08, 2.24), _m_wood_dark, false, false)
	WorldBuilderUtils.add_box(tree, Vector3(0.0, 0.53, 0.0), Vector3(1.86, 0.06, 1.86), m_soil, false, false)

	# Sculpted Bang Vuong trunk & 4 angled primary bark boughs visible naturally under the airy umbrella canopy
	WorldBuilderUtils.add_cylinder(tree, Vector3(0.0, 1.75, 0.0), 0.18, 0.29, 2.50, m_bark, true, true, 10)
	var br1 := WorldBuilderUtils.add_cylinder(tree, Vector3(-0.56, 3.05, -0.22), 0.08, 0.14, 1.38, m_bark, false, true, 8)
	br1.rotation = Vector3(0.18, 0.0, 0.56)
	var br2 := WorldBuilderUtils.add_cylinder(tree, Vector3(0.52, 3.12, 0.28), 0.08, 0.13, 1.34, m_bark, false, true, 8)
	br2.rotation = Vector3(-0.22, 0.0, -0.54)
	var br3 := WorldBuilderUtils.add_cylinder(tree, Vector3(-0.20, 3.08, 0.52), 0.075, 0.12, 1.28, m_bark, false, true, 8)
	br3.rotation = Vector3(-0.52, 0.0, 0.18)
	var br4 := WorldBuilderUtils.add_cylinder(tree, Vector3(0.24, 3.10, -0.50), 0.075, 0.12, 1.26, m_bark, false, true, 8)
	br4.rotation = Vector3(0.50, 0.0, -0.20)

	# Glossy GPU-swaying alpha-cutout Bang Vuong 24-card umbrella canopy (radius <= 2.05m, cleanly inside plot!)
	var leaf_mat := _make_foliage_wind_mat(Color(1.0, 1.0, 1.0), Color(0.42, 0.76, 0.30), 0.09, 1.4, 0.46, 0.36)
	var leaf_tex := FloraMultiMesh.load_foliage_tex("bang_vuong_leaf.png")
	if leaf_tex != null:
		leaf_mat.set_shader_parameter("u_albedo_tex", leaf_tex)
		leaf_mat.set_shader_parameter("u_use_texture", true)
		leaf_mat.set_shader_parameter("u_alpha_scissor", 0.44)
	var canopy_mesh := FloraMultiMesh.build_bang_vuong_canopy_mesh(0.58, 3.72)
	canopy_mesh.surface_set_material(0, leaf_mat)
	var canopy_xf: Array[Transform3D] = [Transform3D.IDENTITY]
	WorldBuilderUtils.create_multimesh(tree, "BangVuongCanopy", canopy_mesh, canopy_xf, true, 260.0)

	# Hanging 4-sided lantern square Qua Bang Vuong fruits
	var fruit_mat := _make_foliage_wind_mat(Color(0.44, 0.64, 0.22), Color(0.56, 0.74, 0.28), 0.12, 1.7, 0.56, 0.24)
	var fruit_mesh := FloraMultiMesh.build_bang_vuong_fruit_mesh(0.84)
	fruit_mesh.surface_set_material(0, fruit_mat)
	var fruit_xf: Array[Transform3D] = []
	for fi in range(6):
		var ang := (float(fi) / 6.0) * TAU + 0.3
		fruit_xf.append(Transform3D(Basis(Vector3.UP, ang), Vector3(cos(ang) * 1.12, 3.02, sin(ang) * 1.12)))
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
	var flower_mesh := FloraMultiMesh.build_bang_vuong_flower_mesh(0.28)
	flower_mesh.surface_set_material(0, _bang_vuong_flower_mat)
	var flower_xf: Array[Transform3D] = []
	for fli in range(10):
		var ang := (float(fli) / 10.0) * TAU + 0.15
		var rad := 1.42 if (fli % 2 == 0) else 1.18
		var fy := 3.68 + sin(float(fli) * 1.7) * 0.34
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
	mat.set_shader_parameter("u_roughness", rough)
	mat.set_shader_parameter("u_bloom_scale_boost", bloom_boost)
	mat.set_shader_parameter("u_bloom_emission", bloom_emit)
	mat.set_shader_parameter("u_bloom_color", bloom_col)
	_foliage_mats.append(mat)
	return mat


func _sync_night_and_wind() -> void:
	var night_f: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var storm_f: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var wind_f: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
	var bloom_f: float = float(_game_state.get("bang_vuong_bloom")) if _game_state != null else 0.0
	var o_time: float = float(_ocean_physics.get("ocean_time")) if _ocean_physics != null else 0.0

	var glow := clampf(night_f * 1.15 + storm_f * 0.35, 0.0, 1.0)
	if _villa_window_mat != null:
		_villa_window_mat.emission_energy_multiplier = lerpf(0.06, 1.95, glow)
	if _porch_bulb_mat != null:
		_porch_bulb_mat.emission_energy_multiplier = lerpf(0.18, 3.40, glow)
	if _porch_beam_mat != null:
		_porch_beam_mat.set_shader_parameter("u_intensity", smoothstep(0.15, 0.85, glow))
	if _bollard_glow_mat != null:
		_bollard_glow_mat.emission_energy_multiplier = lerpf(0.08, 2.60, glow)

	for fm in _foliage_mats:
		fm.set_shader_parameter("u_time", o_time)
		fm.set_shader_parameter("u_wind_strength", wind_f)
	if _bang_vuong_flower_mat != null:
		_bang_vuong_flower_mat.set_shader_parameter("u_night_bloom", bloom_f)
	if _bang_vuong_flowers_mm != null:
		_bang_vuong_flowers_mm.visible = (bloom_f > 0.01)
