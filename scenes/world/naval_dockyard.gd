extends Node3D
class_name NavalDockyard

## Main Naval Pier x in [10,126], z in [-10,6] (live SSN189Submarine at (68,18), CQBoat at (106,-16.5) clear NE)
## + East Maintenance Dockyard x in [126,224], z in [-14,4] + SE Breakwater + Crane + Vaulted Workshop.

var occluder_boxes: Array[AABB] = []

var _crane_boom: Node3D = null
var _anim_t: float = 0.0


func _ready() -> void:
	_build_main_pier_and_east_dockyard()
	_build_se_breakwater_and_tetrapods()
	_build_crane_and_workshop()
	if _crane_boom != null:
		WorldBuilderUtils.batch_static_meshes(_crane_boom, 0.0)
		_crane_boom.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 95.0)


func _process(delta: float) -> void:
	_anim_t += delta
	if _crane_boom != null:
		_crane_boom.rotation.y = sin(_anim_t * 0.18) * 0.55


func _build_main_pier_and_east_dockyard() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")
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
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Pedestal Dockyard Crane at (162, py, -6) — Refined portal gantry, glazed cab & lattice jib
	var crane := Node3D.new()
	crane.name = "DockyardCrane"
	crane.position = Vector3(162.0, py, -6.0)
	add_child(crane)
	for lx in [-2.6, 2.6]:
		for lz in [-2.6, 2.6]:
			WorldBuilderUtils.add_box(crane, Vector3(lx, 2.2, lz), Vector3(0.9, 4.4, 0.9), m_cb, true, true)
	# Portal cross-beams & slewing ring platform
	WorldBuilderUtils.add_box(crane, Vector3(0, 4.7, 0), Vector3(6.4, 0.8, 6.4), m_cb, false, true)
	WorldBuilderUtils.add_box(crane, Vector3(0, 5.2, 0), Vector3(6.8, 0.22, 6.8), m_steel, false, false)
	WorldBuilderUtils.add_cylinder(crane, Vector3(0, 7.7, 0), 1.35, 1.6, 5.2, m_cy, false, true, 12)

	var boom_pivot := Node3D.new()
	boom_pivot.position = Vector3(0.0, 10.4, 0.0)
	crane.add_child(boom_pivot)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 1.3, -0.3), Vector3(3.6, 2.6, 4.6), m_cy, false, true)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 1.1, -2.9), Vector3(3.4, 1.6, 1.0), m_cb, false, false)
	# Glazed operator cab protruding right of turret
	WorldBuilderUtils.add_box(boom_pivot, Vector3(2.15, 1.35, 1.0), Vector3(1.25, 2.0, 2.0), m_cy, false, false)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(2.15, 1.50, 2.02), Vector3(1.05, 1.25, 0.08), m_glass, false, false)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(2.80, 1.50, 1.05), Vector3(0.08, 1.25, 1.45), m_glass, false, false)
	# Twin-chord lattice crane jib + A-frame mast + luffing stay + heavy hoist block
	for jx in [-0.55, 0.55]:
		var chord := WorldBuilderUtils.add_box(boom_pivot, Vector3(jx, 6.4, 9.5), Vector3(0.26, 0.30, 22.0), m_cy, false, true)
		chord.rotation.x = -0.44
	for ji in range(7):
		var u := 0.12 + float(ji) * 0.135
		WorldBuilderUtils.add_box(boom_pivot, Vector3(0.0, lerpf(1.8, 11.0, u), lerpf(1.2, 18.2, u)), Vector3(1.35, 0.20, 0.22), m_steel, false, false)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0.0, 4.1, -1.4), Vector3(2.0, 3.2, 0.28), m_steel, false, false)
	var stay := WorldBuilderUtils.add_box(boom_pivot, Vector3(0.0, 8.2, 8.4), Vector3(0.12, 0.12, 21.5), m_steel, false, false)
	stay.rotation.x = -0.26
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 6.0, 18.2), Vector3(0.16, 9.6, 0.16), m_steel, false, false)
	WorldBuilderUtils.add_box(boom_pivot, Vector3(0, 1.1, 18.2), Vector3(0.95, 0.65, 0.55), m_cy, false, false)
	_crane_boom = boom_pivot

	# Vaulted Maintenance Workshop at (198, py, -8.5) — Exterior steel structural ribs,
	# upper clerestory windows, framed steel personnel door, AC unit & sign_naval_workshop.png!
	var shop := Node3D.new()
	shop.name = "MaintenanceWorkshop"
	shop.position = Vector3(198.0, py, -8.5)
	add_child(shop)
	WorldBuilderUtils.add_box(shop, Vector3(0, 3.8, -4.6), Vector3(26.0, 7.6, 0.9), m_cream, true, true)
	WorldBuilderUtils.add_box(shop, Vector3(-12.6, 3.8, 0), Vector3(0.9, 7.6, 10.0), m_cream, true, true)
	WorldBuilderUtils.add_box(shop, Vector3( 12.6, 3.8, 0), Vector3(0.9, 7.6, 10.0), m_cream, true, true)
	# Plinth concrete skirts & exterior structural steel I-beam ribs along N/E/W facades
	WorldBuilderUtils.add_box(shop, Vector3(0.0, 0.35, -5.08), Vector3(26.4, 0.70, 0.22), WorldBuilderUtils.get_mat("plinth_base"), false, false)
	WorldBuilderUtils.add_box(shop, Vector3(-13.08, 0.35, 0.0), Vector3(0.22, 0.70, 10.2), WorldBuilderUtils.get_mat("plinth_base"), false, false)
	WorldBuilderUtils.add_box(shop, Vector3( 13.08, 0.35, 0.0), Vector3(0.22, 0.70, 10.2), WorldBuilderUtils.get_mat("plinth_base"), false, false)
	for rx in [-12.6, -7.6, -2.5, 2.5, 7.6, 12.6]:
		WorldBuilderUtils.add_box(shop, Vector3(rx, 3.8, -5.12), Vector3(0.42, 7.6, 0.36), m_steel, false, false)
	for rz in [-4.6, 0.0, 4.6]:
		WorldBuilderUtils.add_box(shop, Vector3(-13.12, 3.8, rz), Vector3(0.36, 7.6, 0.42), m_steel, false, false)
		WorldBuilderUtils.add_box(shop, Vector3( 13.12, 3.8, rz), Vector3(0.36, 7.6, 0.42), m_steel, false, false)
	# Upper industrial clerestory windows on North, East & West facades
	for wx in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		WorldBuilderUtils.add_recessed_window(shop, Vector3(wx, 5.55, -5.05), PI, 3.0, 1.35, false, false)
	for wz in [-2.3, 2.3]:
		WorldBuilderUtils.add_recessed_window(shop, Vector3(-13.05, 5.55, wz), -PI * 0.5, 3.0, 1.35, false, false)
		WorldBuilderUtils.add_recessed_window(shop, Vector3( 13.05, 5.55, wz),  PI * 0.5, 3.0, 1.35, false, false)
	# Framed industrial steel side personnel entrance doorway + AC unit on West dock facade
	WorldBuilderUtils.add_framed_doorway(shop, Vector3(-13.05, 0.0, 2.2), -PI * 0.5, 1.85, 2.55, true, "steel", true, true, 0.45)
	WorldBuilderUtils.add_ac_unit(shop, Vector3(-13.05, 3.0, -2.5), -PI * 0.5)
	# Vaulted semi-cylindrical steel roof + external curved steel arch ribs
	var vault := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.4
	cm.bottom_radius = 5.4
	cm.height = 27.0
	cm.radial_segments = 16
	cm.material = m_metal
	vault.mesh = cm
	vault.position = Vector3(0.0, 7.6, 0.0)
	vault.rotation = Vector3(0.0, 0.0, PI * 0.5)
	vault.scale = Vector3(0.65, 1.0, 1.0)
	shop.add_child(vault)
	for rx in [-13.2, -6.6, 0.0, 6.6, 13.2]:
		var rib := MeshInstance3D.new()
		var rcm := CylinderMesh.new()
		rcm.top_radius = 5.54
		rcm.bottom_radius = 5.54
		rcm.height = 0.28
		rcm.radial_segments = 16
		rcm.material = m_steel
		rib.mesh = rcm
		rib.position = Vector3(rx, 7.6, 0.0)
		rib.rotation = Vector3(0.0, 0.0, PI * 0.5)
		rib.scale = Vector3(0.65, 1.0, 1.0)
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shop.add_child(rib)
	# Overhead South bay fascia beam + crisp "XƯỞNG BẢO DƯỠNG TÀU HẢI QUÂN" signboard
	WorldBuilderUtils.add_box(shop, Vector3(0.0, 7.45, 4.95), Vector3(26.4, 0.72, 0.55), m_steel, false, false)
	WorldBuilderUtils.add_framed_sign(shop, Vector3(0.0, 8.55, 5.26), Vector2(8.8, 2.20), "signs/sign_naval_workshop.png", 0.0, m_gold)
	occluder_boxes.append(AABB(Vector3(185.0, py, -13.5), Vector3(26.0, 8.0, 10.0)))
