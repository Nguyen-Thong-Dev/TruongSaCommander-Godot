extends Node3D
class_name NavalDockyard

## Main Naval Pier x in [10,126], z in [-10,6] (SSN-189 at (68,18), CQ-01 at (106,-16.5) clear NE)
## + East Maintenance Dockyard x in [126,224], z in [-14,4] + SE Breakwater + Crane + Vaulted Workshop.

const SUB_BERTH := Vector2(68.0, 18.0)
const CQ_BERTH := Vector2(106.0, -16.5)

var occluder_boxes: Array[AABB] = []

var _sub_anchor: Node3D = null
var _cq_anchor: Node3D = null
var _crane_boom: Node3D = null
var _anim_t: float = 0.0


func _ready() -> void:
	_build_main_pier_and_east_dockyard()
	_build_se_breakwater_and_tetrapods()
	_build_crane_and_workshop()
	_build_moored_vessels()


func _process(delta: float) -> void:
	_anim_t += delta

	# Sync moored SSN-189 with exact 6-wave Gerstner ocean height & normal (zero alloc)
	if _sub_anchor != null:
		var wy := OceanPhysics.sample_wave_height(SUB_BERTH.x, SUB_BERTH.y)
		var wn := OceanPhysics.sample_wave_normal(SUB_BERTH.x, SUB_BERTH.y)
		_sub_anchor.position.y = wy
		_sub_anchor.rotation.x = clampf(wn.z * 0.28, -0.05, 0.05)
		_sub_anchor.rotation.z = clampf(-wn.x * 0.28, -0.05, 0.05)
		GameState.sub_pos = SUB_BERTH
		GameState.sub_dir = Vector2(1.0, 0.0)
		GameState.sub_speed = 0.0
		GameState.sub_surf = 1.0

	# Sync moored CQ-01 patrol boat with 6-wave Gerstner surface
	if _cq_anchor != null:
		var cy := OceanPhysics.sample_wave_height(CQ_BERTH.x, CQ_BERTH.y)
		var cn := OceanPhysics.sample_wave_normal(CQ_BERTH.x, CQ_BERTH.y)
		_cq_anchor.position.y = cy
		_cq_anchor.rotation.x = clampf(cn.z * 0.55, -0.14, 0.14)
		_cq_anchor.rotation.z = clampf(-cn.x * 0.55, -0.14, 0.14)
		GameState.aux_pos = CQ_BERTH
		GameState.aux_dir = Vector2(0.707, -0.707)
		GameState.aux_speed = 0.0

	if _crane_boom != null:
		_crane_boom.rotation.y = sin(_anim_t * 0.18) * 0.55


func _build_main_pier_and_east_dockyard() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# Main Naval Pier: x in [10, 126], z in [-10, 6] (width=116, depth=16, top Y=2.85, base down to -4.5)
	var deck_h := py + 4.5
	var deck_cy := py - deck_h * 0.5
	WorldBuilderUtils.add_box(self, Vector3(68.0, deck_cy, -2.0), Vector3(116.0, deck_h, 16.0), m_conc, true, false, "MainNavalPier")

	# East Maintenance Extension: x in [126, 224], z in [-14, 4] (width=98, depth=18, top Y=2.85)
	WorldBuilderUtils.add_box(self, Vector3(175.0, deck_cy, -5.0), Vector3(98.0, deck_h, 18.0), m_dark, true, false, "EastDockyardQuay")

	# Safety yellow curbs along pier edges (leaving ramp opening at x in [6, 22], z=-10 clear!)
	WorldBuilderUtils.add_box(self, Vector3(68.0, py + 0.07, 5.78), Vector3(115.6, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(74.0, py + 0.07, -9.78), Vector3(103.0, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(175.0, py + 0.07, 3.78), Vector3(97.6, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(175.0, py + 0.07, -13.78), Vector3(97.6, 0.14, 0.42), m_yellow, false, false)

	# MultiMeshInstance3D: Mooring Bollards across Main Pier + East Dockyard
	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.25
	bol_mesh.bottom_radius = 0.29
	bol_mesh.height = 0.72
	bol_mesh.radial_segments = 10
	bol_mesh.material = m_yellow
	var bol_xforms: Array[Transform3D] = []
	for ix in range(18, 124, 11):
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, 5.1)))
		if ix >= 28:
			bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, -9.1)))
	for ix in range(132, 222, 12):
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, 3.1)))
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, -13.1)))
	WorldBuilderUtils.create_multimesh(self, "NavalPierBollardsMultiMesh", bol_mesh, bol_xforms, false, 360.0)

	# MultiMeshInstance3D: Black Rubber Marine Fenders along South berth face
	var fend_mesh := BoxMesh.new()
	fend_mesh.size = Vector3(1.1, 1.8, 0.55)
	fend_mesh.material = m_rubber
	var fend_xforms: Array[Transform3D] = []
	for ix in range(26, 118, 9):
		fend_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), 1.5, 6.26)))
	for ix in range(136, 214, 10):
		fend_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), 1.5, 4.26)))
	WorldBuilderUtils.create_multimesh(self, "NavalPierFendersMultiMesh", fend_mesh, fend_xforms, false, 340.0)

	# Compact low boarding jetty step for CQ-01 berth at (106, -11.5) keeping NE water corridor open!
	WorldBuilderUtils.add_box(self, Vector3(106.0, 0.85, -11.4), Vector3(10.0, 1.7, 2.6), m_rubber, true, false, "CQBoardingStep")


func _build_se_breakwater_and_tetrapods() -> void:
	var m_rock := WorldBuilderUtils.get_mat("rock_breakwater")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# SE Breakwater: x in [220, 236], z in [-14, 36]
	WorldBuilderUtils.add_box(self, Vector3(228.0, -0.4, 11.0), Vector3(16.0, 7.2, 50.0), m_rock, true, false, "SEBreakwaterCore")
	WorldBuilderUtils.add_box(self, Vector3(228.0, 3.35, 11.0), Vector3(10.0, 0.35, 48.0), m_conc, true, false, "SEBreakwaterCap")

	# Harbor Entrance Green Beacon Tower at (228, 34)
	WorldBuilderUtils.add_cylinder(self, Vector3(228.0, 6.2, 34.0), 0.75, 1.0, 5.4, m_white, true, false, 10)
	WorldBuilderUtils.add_cylinder(self, Vector3(228.0, 9.2, 34.0), 0.55, 0.55, 0.9, WorldBuilderUtils.get_mat("beacon_green"), false, false, 10)

	# MultiMeshInstance3D Tetrapod armor shielding East & South breakwater slopes
	var tetra := WorldBuilderUtils.build_tetrapod_mesh(1.1)
	var xforms: Array[Transform3D] = []
	for iz in range(-12, 38, 3):
		var zf := float(iz)
		var b := Basis.from_euler(Vector3(sin(zf) * 0.3, zf * 0.7, cos(zf) * 0.3))
		xforms.append(Transform3D(b, Vector3(236.8, 1.15, zf)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.2), Vector3(238.2, 0.25, zf + 1.2)))
	for ix in range(220, 238, 3):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(cos(xf) * 0.3, xf * 0.8, sin(xf) * 0.3))
		xforms.append(Transform3D(b, Vector3(xf, 1.05, 37.2)))
	WorldBuilderUtils.create_multimesh(self, "SEBreakwaterTetrapods", tetra, xforms, false, 450.0)


func _build_crane_and_workshop() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_cy := WorldBuilderUtils.get_mat("crane_yellow")
	var m_cb := WorldBuilderUtils.get_mat("crane_blue")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	# Pedestal Dockyard Crane at (162, py, -6)
	var crane := Node3D.new()
	crane.name = "DockyardCrane"
	crane.position = Vector3(162.0, py, -6.0)
	add_child(crane)
	WorldBuilderUtils.add_box(crane, Vector3(-2.6, 2.2, -2.6), Vector3(0.9, 4.4, 0.9), m_cb, true, true)
	WorldBuilderUtils.add_box(crane, Vector3( 2.6, 2.2, -2.6), Vector3(0.9, 4.4, 0.9), m_cb, true, true)
	WorldBuilderUtils.add_box(crane, Vector3(-2.6, 2.2,  2.6), Vector3(0.9, 4.4, 0.9), m_cb, true, true)
	WorldBuilderUtils.add_box(crane, Vector3( 2.6, 2.2,  2.6), Vector3(0.9, 4.4, 0.9), m_cb, true, true)
	WorldBuilderUtils.add_box(crane, Vector3(0, 4.7, 0), Vector3(6.4, 0.8, 6.4), m_cb, false, true)
	WorldBuilderUtils.add_cylinder(crane, Vector3(0, 7.6, 0), 1.4, 1.6, 5.2, m_cy, false, true, 12)

	var boom_pivot := Node3D.new()
	boom_pivot.position = Vector3(0.0, 10.4, 0.0)
	crane.add_child(boom_pivot)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 1.3, 0), Vector3(3.6, 2.6, 4.4), m_cy, false, true)
	var jib := WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 6.4, 9.5), Vector3(1.1, 1.1, 22.0), m_cy, false, true)
	jib.rotation.x = -0.44
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 5.4, 18.2), Vector3(0.16, 8.6, 0.16), m_steel, false, false)
	_crane_boom = boom_pivot

	# Vaulted Maintenance Workshop at (198, py, -8.5)
	var shop := Node3D.new()
	shop.name = "MaintenanceWorkshop"
	shop.position = Vector3(198.0, py, -8.5)
	add_child(shop)
	WorldBuilderUtils.add_box(shop, Vector3(0, 3.8, -4.6), Vector3(26.0, 7.6, 0.9), m_cream, true, true)
	WorldBuilderUtils.add_box(shop, Vector3(-12.6, 3.8, 0), Vector3(0.9, 7.6, 10.0), m_cream, true, true)
	WorldBuilderUtils.add_box(shop, Vector3( 12.6, 3.8, 0), Vector3(0.9, 7.6, 10.0), m_cream, true, true)
	# Vaulted semi-cylindrical steel roof
	var vault := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.4
	cm.bottom_radius = 5.4
	cm.height = 27.0
	cm.radial_segments = 14
	cm.material = m_metal
	vault.mesh = cm
	vault.position = Vector3(0.0, 7.6, 0.0)
	vault.rotation = Vector3(0.0, 0.0, PI * 0.5)
	vault.scale = Vector3(0.65, 1.0, 1.0)
	shop.add_child(vault)
	occluder_boxes.append(AABB(Vector3(185.0, py, -13.5), Vector3(26.0, 8.0, 10.0)))


func _build_moored_vessels() -> void:
	# 1. SSN-189 Bach Dang Submarine (TauNgam.glb) moored at (68, 0, 18)
	_sub_anchor = Node3D.new()
	_sub_anchor.name = "SSN189Berth"
	_sub_anchor.position = Vector3(SUB_BERTH.x, 0.0, SUB_BERTH.y)
	add_child(_sub_anchor)

	var sub_packed := load("res://assets/models/TauNgam.glb") as PackedScene
	if sub_packed != null:
		var sub_inst := sub_packed.instantiate() as Node3D
		sub_inst.name = "TauNgamModel"
		_sub_anchor.add_child(sub_inst)
		WorldBuilderUtils.normalize_ship_glb(sub_inst, 82.0, -8.6, 0.0, 0.0)

	# 2. CQ-01 High-Speed Patrol Boat moored cleanly at (106, 0, -16.5), bow facing open NE (+X/-Z)
	_cq_anchor = Node3D.new()
	_cq_anchor.name = "CQ01Berth"
	_cq_anchor.position = Vector3(CQ_BERTH.x, 0.0, CQ_BERTH.y)
	_cq_anchor.rotation.y = -PI * 0.25
	add_child(_cq_anchor)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	WorldBuilderUtils.add_box(_cq_anchor, Vector3(0, 0.35, 0), Vector3(2.8, 0.9, 8.4), m_white, false, false)
	WorldBuilderUtils.add_box(_cq_anchor, Vector3(0, 0.65, -0.4), Vector3(3.1, 0.38, 8.8), m_rubber, false, false)
	WorldBuilderUtils.add_box(_cq_anchor, Vector3(0, 0.55, -2.5), Vector3(2.88, 0.22, 1.2), m_red, false, false)
	WorldBuilderUtils.add_box(_cq_anchor, Vector3(0, 1.35, 0.4), Vector3(1.9, 1.15, 2.8), m_navy, false, false)
	WorldBuilderUtils.add_box(_cq_anchor, Vector3(0, 1.50, -1.04), Vector3(1.7, 0.65, 0.08), m_glass, false, false)
	# Twin outboard engines at stern
	WorldBuilderUtils.add_box(_cq_anchor, Vector3(-0.55, 0.55, 4.45), Vector3(0.42, 1.1, 0.62), m_rubber, false, false)
	WorldBuilderUtils.add_box(_cq_anchor, Vector3( 0.55, 0.55, 4.45), Vector3(0.42, 1.1, 0.62), m_rubber, false, false)
