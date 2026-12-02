extends Node3D
class_name MainlandPort

## Mainland Passenger & Cargo Port:
## Quay x in [-110,-18], z in [-48,-32] (Y=2.85m) + West Causeway x in [-29,-19], z in [-108,-48]
## + Passenger Terminal & Post Office (-56,-42) + Container Crane (-84,-39) + Cargo Containers.

var occluder_boxes: Array[AABB] = []
var _crane_pivot: Node3D = null
var _anim_t: float = 0.0


func _ready() -> void:
	_build_quay_and_causeway()
	_build_terminal_and_crane()


func _process(delta: float) -> void:
	_anim_t += delta
	if _crane_pivot != null:
		_crane_pivot.rotation.y = sin(_anim_t * 0.22 + 1.1) * 0.45


func _build_quay_and_causeway() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# Mainland Port Quay: x in [-110, -18], z in [-48, -32] (width=92, depth=16, Y=2.85)
	var deck_h := py + 4.5
	var deck_cy := py - deck_h * 0.5
	WorldBuilderUtils.add_box(self, Vector3(-64.0, deck_cy, -40.0), Vector3(92.0, deck_h, 16.0), m_conc, true, false, "MainlandQuay")

	# West Branch Causeway: x in [-29, -19], z in [-108, -48] (Y=2.47) + walkable ramp up to 2.85
	var c_h := OceanPhysics.ISLAND_PLAZA_Y + 4.0
	WorldBuilderUtils.add_box(self, Vector3(-24.0, OceanPhysics.ISLAND_PLAZA_Y - c_h * 0.5, -78.0), Vector3(10.0, c_h, 60.0), m_conc, true, false, "WestPortCauseway")
	WorldBuilderUtils.add_ramp(
		self,
		Vector3(-24.0, OceanPhysics.ISLAND_PLAZA_Y, -55.0),
		Vector3(-24.0, py, -47.5),
		10.0,
		m_conc
	)

	# Terminal front apron deck (-74..-38, -56..-48)
	WorldBuilderUtils.add_box(self, Vector3(-56.0, deck_cy, -52.0), Vector3(36.0, deck_h, 8.0), m_conc, true, false, "TerminalApron")

	# Yellow curbs
	WorldBuilderUtils.add_box(self, Vector3(-64.0, py + 0.07, -32.22), Vector3(91.6, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-109.78, py + 0.07, -40.0), Vector3(0.42, 0.14, 15.6), m_yellow, false, false)

	# MultiMeshInstance3D: Bollards + Fenders
	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.24
	bol_mesh.bottom_radius = 0.28
	bol_mesh.height = 0.68
	bol_mesh.radial_segments = 10
	bol_mesh.material = m_yellow
	var bol_xforms: Array[Transform3D] = []
	var fend_xforms: Array[Transform3D] = []
	for ix in range(-104, -20, 10):
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.34, -32.9)))
		fend_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), 1.5, -31.74)))
	WorldBuilderUtils.create_multimesh(self, "MainlandBollards", bol_mesh, bol_xforms, false, 340.0)

	var fend_mesh := BoxMesh.new()
	fend_mesh.size = Vector3(1.1, 1.8, 0.55)
	fend_mesh.material = m_rubber
	WorldBuilderUtils.create_multimesh(self, "MainlandFenders", fend_mesh, fend_xforms, false, 340.0)


func _build_terminal_and_crane() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_win := WorldBuilderUtils.get_mat("window_glow")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_cy := WorldBuilderUtils.get_mat("crane_yellow")
	var m_cb := WorldBuilderUtils.get_mat("crane_blue")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Passenger Terminal & Post Office at (-56, py, -42)
	var term := Node3D.new()
	term.name = "PassengerTerminal"
	term.position = Vector3(-56.0, py, -44.5)
	add_child(term)
	WorldBuilderUtils.add_box(term, Vector3(0, 2.8, 0), Vector3(24.0, 5.6, 9.2), m_cream, true, true)
	WorldBuilderUtils.add_box(term, Vector3(0, 6.1, 0), Vector3(26.5, 1.1, 11.4), m_roof_b, false, true)
	# Canopy overhang facing South berth (clear doorway at (-56, -36.5))
	WorldBuilderUtils.add_box(term, Vector3(0, 3.6, 5.8), Vector3(16.0, 0.35, 3.2), m_roof_b, false, false)
	WorldBuilderUtils.add_box(term, Vector3(0, 4.9, 4.66), Vector3(14.0, 0.75, 0.12), m_red, false, false)
	for wx in [-8.0, -4.2, 4.2, 8.0]:
		WorldBuilderUtils.add_box(term, Vector3(wx, 2.3, 4.65), Vector3(2.4, 1.8, 0.12), m_win, false, false)
	occluder_boxes.append(AABB(Vector3(-68.0, py, -49.0), Vector3(24.0, 5.6, 9.0)))

	# Container Crane at (-84, py, -39)
	var crane := Node3D.new()
	crane.name = "ContainerCrane"
	crane.position = Vector3(-84.0, py, -39.0)
	add_child(crane)
	WorldBuilderUtils.add_box(crane, Vector3(0, 2.5, 0), Vector3(4.2, 5.0, 4.2), m_cb, true, true)
	WorldBuilderUtils.add_cylinder(crane, Vector3(0, 6.6, 0), 1.1, 1.3, 3.4, m_cy, false, true, 10)
	var piv := Node3D.new()
	piv.position = Vector3(0, 8.5, 0)
	crane.add_child(piv)
	WorldBuilderUtils.add_box(piv, Vector3(0, 1.1, 0), Vector3(3.0, 2.2, 3.6), m_cy, false, true)
	var boom := WorldBuilderUtils.add_box(piv, Vector3(0, 4.8, 7.6), Vector3(0.9, 0.9, 17.5), m_cy, false, true)
	boom.rotation.x = -0.38
	_crane_pivot = piv

	# MultiMeshInstance3D: Stacked Cargo Containers on West staging pad
	var cont_mesh := BoxMesh.new()
	cont_mesh.size = Vector3(6.0, 2.5, 2.4)
	cont_mesh.material = WorldBuilderUtils.get_mat("container_orange")
	var c_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-98.0, py + 1.25, -43.5)),
		Transform3D(Basis.IDENTITY, Vector3(-98.0, py + 1.25, -40.6)),
		Transform3D(Basis.IDENTITY, Vector3(-98.0, py + 3.75, -43.5)),
		Transform3D(Basis.IDENTITY, Vector3(-104.5, py + 1.25, -43.5)),
	]
	WorldBuilderUtils.create_multimesh(self, "PortContainersMultiMesh", cont_mesh, c_xforms, true, 380.0)
	# Static collider box covering container stack
	WorldBuilderUtils.add_box(self, Vector3(-101.2, py + 2.5, -42.0), Vector3(13.0, 5.0, 5.6), m_white, true, false)
	get_child(get_child_count() - 1).get_child(0).visible = false
