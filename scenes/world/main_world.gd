extends Node3D

## Wave 0 Main Scene Controller:
## - Normalizes TauNgam.glb (82m length, mobile-safe Metal PBR, gentle sea heave/roll at (68, 0, 18))
## - Instantiates pier bollards & Truong Sa tropical trees using MultiMeshInstance3D (Rule #3)
## - Connects TouchHUD <-> PlayerController cleanly

const SUBMARINE_TARGET_LENGTH: float = 82.0
const SUBMARINE_WATERLINE_Y: float = -8.6
const SUBMARINE_BERTH_POS: Vector3 = Vector3(68.0, 0.0, 18.0)

var _wave_time: float = 0.0
var _sub_base_y: float = 0.0

@onready var _submarine_anchor: Node3D = $SubmarineBerth
@onready var _submarine_model: Node3D = $SubmarineBerth/TauNgamModel
@onready var _flag_mesh: MeshInstance3D = $IslandRoot/Flagpole/FlagCloth
@onready var _player: PlayerController = $Player
@onready var _hud: TouchHUD = $TouchHUD


func _ready() -> void:
	_setup_submarine_berth()
	_build_pier_bollards_multimesh()
	_build_island_trees_multimesh()
	_connect_hud_and_player()


func _connect_hud_and_player() -> void:
	_hud.bind_player(_player)
	_hud.set_camera_mode_label(_player.is_third_person)
	_hud.move_changed.connect(_player.set_virtual_move)
	_hud.look_dragged.connect(_player.apply_look_delta)
	_hud.jump_pressed.connect(_player.request_jump)
	_hud.reset_pier_pressed.connect(_player.reset_to_pier)
	_hud.camera_toggle_pressed.connect(_on_toggle_camera)


func _on_toggle_camera() -> void:
	var is_tpp := _player.toggle_camera_mode()
	_hud.set_camera_mode_label(is_tpp)


func _setup_submarine_berth() -> void:
	if _submarine_anchor == null or _submarine_model == null:
		return

	_submarine_anchor.position = SUBMARINE_BERTH_POS

	# Compute raw model AABB so scale & waterline are exact regardless of GLB export units
	var bounds := _compute_local_aabb(_submarine_model)
	var longest_horiz := maxf(bounds.size.x, bounds.size.z)
	if longest_horiz > 0.001:
		var uniform_scale := SUBMARINE_TARGET_LENGTH / longest_horiz
		_submarine_model.scale = Vector3.ONE * uniform_scale
		var scaled_center := bounds.get_center() * uniform_scale
		var scaled_min_y := bounds.position.y * uniform_scale
		_submarine_model.position = Vector3(
			-scaled_center.x,
			SUBMARINE_WATERLINE_Y - scaled_min_y,
			-scaled_center.z
		)

	_sub_base_y = _submarine_anchor.position.y
	_optimize_glb_for_metal_mobile(_submarine_model)


func _compute_local_aabb(root: Node) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var mesh_aabb := mi.mesh.get_aabb()
				if not has_any:
					combined = mesh_aabb
					has_any = true
				else:
					combined = combined.merge(mesh_aabb)
		for child in node.get_children():
			stack.push_back(child)
	return combined


func _optimize_glb_for_metal_mobile(root: Node) -> void:
	# Guardrail #1: High-poly GLB ships never cast shadows into directional shadow map
	# Guardrail PBR: Clamp raw glTF metallic=1.0 so hull stays bright & readable on mobile Metal
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.mesh != null:
				for surf_idx in range(mi.mesh.get_surface_count()):
					var src_mat := mi.get_active_material(surf_idx)
					if src_mat is StandardMaterial3D:
						var mat := (src_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						mat.metallic = minf(mat.metallic, 0.22)
						mat.roughness = clampf(mat.roughness, 0.48, 0.85)
						mat.cull_mode = BaseMaterial3D.CULL_DISABLED
						# Gentle maritime fill so shadow side of hull remains legible
						mat.albedo_color = mat.albedo_color.lightened(0.14)
						mi.set_surface_override_material(surf_idx, mat)
		for child in node.get_children():
			stack.push_back(child)


func _build_pier_bollards_multimesh() -> void:
	# Guardrail #3: Batch repeating naval mooring bollards into 1 MultiMeshInstance3D draw call
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.26
	cyl.bottom_radius = 0.30
	cyl.height = 0.72
	cyl.radial_segments = 10

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.72, 0.14)
	mat.roughness = 0.55
	mat.metallic = 0.2
	cyl.material = mat
	mm.mesh = cyl

	var positions: Array[Vector3] = []
	for i in range(10):
		var bx := 24.0 + float(i) * 10.5
		positions.append(Vector3(bx, 3.21, 3.1))
		positions.append(Vector3(bx, 3.21, -13.1))

	mm.instance_count = positions.size()
	for idx in range(positions.size()):
		mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, positions[idx]))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "PierBollardsMultiMesh"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$IslandRoot.add_child(mmi)


func _build_island_trees_multimesh() -> void:
	# Guardrail #3: Batch Truong Sa Bang Vuong / Phong Ba trees into 2 MultiMeshInstance3D draw calls
	var tree_coords: Array[Vector3] = [
		Vector3(-42.0, 2.4, -26.0), Vector3(-28.0, 2.4, -26.0), Vector3(-14.0, 2.4, -26.0),
		Vector3(34.0, 2.4, -26.0), Vector3(50.0, 2.4, -26.0), Vector3(72.0, 2.4, -26.0),
		Vector3(92.0, 2.4, -26.0), Vector3(-56.0, 2.4, -46.0), Vector3(-34.0, 2.4, -64.0),
		Vector3(-18.0, 2.4, -84.0), Vector3(14.0, 2.4, -82.0), Vector3(36.0, 2.4, -76.0),
		Vector3(78.0, 2.4, -54.0), Vector3(96.0, 2.4, -68.0), Vector3(-72.0, 2.4, -78.0),
		Vector3(-88.0, 2.4, -48.0), Vector3(62.0, 2.4, -92.0), Vector3(-48.0, 2.4, -104.0),
	]

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.2
	trunk_mesh.radial_segments = 8
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.42, 0.30, 0.20)
	trunk_mat.roughness = 0.88
	trunk_mesh.material = trunk_mat

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.6
	crown_mesh.height = 3.4
	crown_mesh.radial_segments = 12
	crown_mesh.rings = 6
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color(0.18, 0.50, 0.24)
	crown_mat.roughness = 0.82
	crown_mesh.material = crown_mat

	var mm_trunks := MultiMesh.new()
	mm_trunks.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunks.mesh = trunk_mesh
	mm_trunks.instance_count = tree_coords.size()

	var mm_crowns := MultiMesh.new()
	mm_crowns.transform_format = MultiMesh.TRANSFORM_3D
	mm_crowns.mesh = crown_mesh
	mm_crowns.instance_count = tree_coords.size()

	for i in range(tree_coords.size()):
		var p := tree_coords[i]
		var s := 0.85 + float(i % 4) * 0.12
		var trunk_xf := Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), p + Vector3(0.0, 1.6 * s, 0.0))
		var crown_xf := Transform3D(Basis.IDENTITY.scaled(Vector3(s * 1.1, s * 0.85, s * 1.1)), p + Vector3(0.0, 3.6 * s, 0.0))
		mm_trunks.set_instance_transform(i, trunk_xf)
		mm_crowns.set_instance_transform(i, crown_xf)

	var mmi_trunks := MultiMeshInstance3D.new()
	mmi_trunks.name = "TreesTrunksMultiMesh"
	mmi_trunks.multimesh = mm_trunks
	$IslandRoot.add_child(mmi_trunks)

	var mmi_crowns := MultiMeshInstance3D.new()
	mmi_crowns.name = "TreesCrownsMultiMesh"
	mmi_crowns.multimesh = mm_crowns
	$IslandRoot.add_child(mmi_crowns)


func _process(delta: float) -> void:
	_wave_time += delta

	# Zero-alloc gentle sea swell bobbing & roll for moored SSN-189 submarine
	if _submarine_anchor != null:
		_submarine_anchor.position.y = _sub_base_y + sin(_wave_time * 0.95) * 0.16
		_submarine_anchor.rotation.x = sin(_wave_time * 0.72) * 0.014
		_submarine_anchor.rotation.z = cos(_wave_time * 0.58) * 0.008

	# Gentle sea-breeze flutter on the national flag
	if _flag_mesh != null:
		_flag_mesh.rotation.y = sin(_wave_time * 2.8) * 0.14
