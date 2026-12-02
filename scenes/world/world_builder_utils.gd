extends RefCounted
class_name WorldBuilderUtils

## Shared PBR Material Cache, Low-Poly Tetrapod Mesh, Ramp/Building Helpers & Metal GLB Normalizer.

static var _mats: Dictionary = {}


static func get_mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]

	var m := StandardMaterial3D.new()
	match key:
		"concrete":
			m.albedo_color = Color(0.76, 0.77, 0.75)
			m.roughness = 0.86
		"concrete_dark":
			m.albedo_color = Color(0.54, 0.56, 0.56)
			m.roughness = 0.90
		"plaza":
			m.albedo_color = Color(0.83, 0.82, 0.77)
			m.roughness = 0.82
		"road_asphalt":
			m.albedo_color = Color(0.24, 0.26, 0.29)
			m.roughness = 0.92
		"runway_asphalt":
			m.albedo_color = Color(0.20, 0.22, 0.25)
			m.roughness = 0.90
		"jog_track":
			m.albedo_color = Color(0.68, 0.30, 0.22)
			m.roughness = 0.88
		"white_paint":
			m.albedo_color = Color(0.95, 0.96, 0.97)
			m.roughness = 0.58
		"yellow_paint":
			m.albedo_color = Color(0.94, 0.77, 0.16)
			m.roughness = 0.56
		"stucco_cream":
			m.albedo_color = Color(0.93, 0.90, 0.82)
			m.roughness = 0.78
		"stucco_mint":
			m.albedo_color = Color(0.82, 0.90, 0.85)
			m.roughness = 0.78
		"stucco_sky":
			m.albedo_color = Color(0.83, 0.89, 0.95)
			m.roughness = 0.78
		"stucco_peach":
			m.albedo_color = Color(0.94, 0.86, 0.78)
			m.roughness = 0.78
		"roof_red":
			m.albedo_color = Color(0.71, 0.22, 0.16)
			m.roughness = 0.70
		"roof_pagoda":
			m.albedo_color = Color(0.62, 0.19, 0.13)
			m.roughness = 0.65
		"roof_blue":
			m.albedo_color = Color(0.16, 0.36, 0.58)
			m.roughness = 0.55
			m.metallic = 0.15
		"roof_metal":
			m.albedo_color = Color(0.48, 0.55, 0.62)
			m.roughness = 0.45
			m.metallic = 0.35
		"navy_steel":
			m.albedo_color = Color(0.20, 0.30, 0.42)
			m.roughness = 0.52
			m.metallic = 0.25
		"crane_yellow":
			m.albedo_color = Color(0.92, 0.68, 0.12)
			m.roughness = 0.48
			m.metallic = 0.20
		"crane_blue":
			m.albedo_color = Color(0.14, 0.42, 0.68)
			m.roughness = 0.50
			m.metallic = 0.20
		"red_crimson":
			m.albedo_color = Color(0.84, 0.12, 0.12)
			m.roughness = 0.62
		"gold":
			m.albedo_color = Color(0.96, 0.82, 0.18)
			m.roughness = 0.36
			m.metallic = 0.45
		"glass_navy":
			m.albedo_color = Color(0.14, 0.32, 0.46)
			m.roughness = 0.18
			m.metallic = 0.35
		"window_glow":
			m.albedo_color = Color(0.22, 0.34, 0.45)
			m.roughness = 0.25
			m.emission_enabled = true
			m.emission = Color(1.0, 0.85, 0.55)
			m.emission_energy_multiplier = 0.15
		"rubber_black":
			m.albedo_color = Color(0.13, 0.14, 0.16)
			m.roughness = 0.88
		"rock_breakwater":
			m.albedo_color = Color(0.46, 0.45, 0.42)
			m.roughness = 0.94
		"tetrapod":
			m.albedo_color = Color(0.68, 0.68, 0.65)
			m.roughness = 0.92
		"solar_panel":
			m.albedo_color = Color(0.08, 0.18, 0.42)
			m.roughness = 0.22
			m.metallic = 0.35
		"stainless":
			m.albedo_color = Color(0.80, 0.84, 0.88)
			m.roughness = 0.28
			m.metallic = 0.65
		"wood_brown":
			m.albedo_color = Color(0.46, 0.31, 0.19)
			m.roughness = 0.85
		"soil_dark":
			m.albedo_color = Color(0.32, 0.23, 0.16)
			m.roughness = 0.96
		"crop_green":
			m.albedo_color = Color(0.24, 0.58, 0.22)
			m.roughness = 0.85
		"court_blue":
			m.albedo_color = Color(0.18, 0.46, 0.68)
			m.roughness = 0.82
		"beacon_red":
			m.albedo_color = Color(0.95, 0.15, 0.12)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.18, 0.12)
			m.emission_energy_multiplier = 2.4
		"beacon_green":
			m.albedo_color = Color(0.12, 0.92, 0.38)
			m.emission_enabled = true
			m.emission = Color(0.15, 1.0, 0.42)
			m.emission_energy_multiplier = 2.4
		"beacon_white":
			m.albedo_color = Color(1.0, 0.98, 0.88)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.96, 0.80)
			m.emission_energy_multiplier = 2.6
		"container_orange":
			m.albedo_color = Color(0.84, 0.38, 0.14)
			m.roughness = 0.62
		"container_teal":
			m.albedo_color = Color(0.12, 0.50, 0.52)
			m.roughness = 0.62
		"fishing_net":
			m.albedo_color = Color(0.14, 0.46, 0.36)
			m.roughness = 0.92
		_:
			m.albedo_color = Color(0.75, 0.75, 0.75)
			m.roughness = 0.82

	_mats[key] = m
	return m


static func update_night_window_glow(night_factor: float) -> void:
	var wm := get_mat("window_glow")
	wm.emission_energy_multiplier = lerpf(0.05, 1.85, clampf(night_factor, 0.0, 1.0))


static func add_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	node_name: String = ""
) -> Node3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	if with_collider:
		var body := StaticBody3D.new()
		if not node_name.is_empty():
			body.name = node_name
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		if not node_name.is_empty():
			mi.name = node_name
		mi.position = pos
		parent.add_child(mi)
		return mi


static func add_cylinder(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	radial_segs: int = 12
) -> Node3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segs
	cm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	if with_collider:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bot_r)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		mi.position = pos
		parent.add_child(mi)
		return mi


static func add_slab(
	parent: Node3D,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	top_y: float,
	thickness: float,
	mat: Material,
	with_collider: bool = false
) -> Node3D:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var sx := absf(x1 - x0)
	var sz := absf(z1 - z0)
	return add_box(
		parent,
		Vector3(cx, top_y - thickness * 0.5, cz),
		Vector3(sx, thickness, sz),
		mat,
		with_collider,
		false
	)


static func add_ramp(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	mat: Material,
	thickness: float = 0.6
) -> StaticBody3D:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid - Vector3(0.0, thickness * 0.5, 0.0)
	body.rotation = Vector3(pitch, yaw, 0.0)

	var bm := BoxMesh.new()
	bm.size = Vector3(width, thickness, slope_len + 0.4)
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


## Procedural 4-legged coastal concrete Tetrapod ArrayMesh for MultiMeshInstance3D instancing
static func build_tetrapod_mesh(scale_r: float = 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var dirs: Array[Vector3] = [
		Vector3(0.0, 1.0, 0.0).normalized(),
		Vector3(0.9428, -0.3333, 0.0).normalized(),
		Vector3(-0.4714, -0.3333, 0.8165).normalized(),
		Vector3(-0.4714, -0.3333, -0.8165).normalized(),
	]

	var segs := 6
	var r_base := 0.44 * scale_r
	var r_tip := 0.24 * scale_r
	var leg_len := 1.18 * scale_r

	for d in dirs:
		var up_ref := Vector3.FORWARD if absf(d.y) > 0.9 else Vector3.UP
		var right := d.cross(up_ref).normalized()
		var fwd := right.cross(d).normalized()
		var tip_center := d * leg_len

		for s in range(segs):
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(s + 1) / float(segs)) * TAU
			var dir0 := right * cos(a0) + fwd * sin(a0)
			var dir1 := right * cos(a1) + fwd * sin(a1)

			var b0 := dir0 * r_base
			var b1 := dir1 * r_base
			var t0 := tip_center + dir0 * r_tip
			var t1 := tip_center + dir1 * r_tip

			# Side quad (CW viewed from outside)
			st.add_vertex(b0)
			st.add_vertex(t0)
			st.add_vertex(t1)

			st.add_vertex(b0)
			st.add_vertex(t1)
			st.add_vertex(b1)

			# Tip cap triangle
			st.add_vertex(tip_center + d * (0.06 * scale_r))
			st.add_vertex(t1)
			st.add_vertex(t0)

	st.generate_normals()
	var arr_mesh := st.commit()
	arr_mesh.surface_set_material(0, get_mat("tetrapod"))
	return arr_mesh


## Helper to build a MultiMeshInstance3D from an array of Transform3D
static func create_multimesh(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	transforms: Array[Transform3D],
	cast_shadow: bool = false,
	vis_end: float = 0.0,
	colors: PackedColorArray = PackedColorArray()
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if colors.size() == transforms.size() and colors.size() > 0:
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	if vis_end > 0.0:
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_end_margin = vis_end * 0.12
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi


## Computes combined local AABB of all MeshInstance3D descendants
static func compute_local_aabb(root: Node) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				if not has_any:
					combined = aabb
					has_any = true
				else:
					combined = combined.merge(aabb)
		for child in node.get_children():
			stack.push_back(child)
	return combined


## Normalizes imported ship GLB (scale, waterline, Metal-safe PBR, shadow off, optional LOD distance)
static func normalize_ship_glb(
	model_node: Node3D,
	target_length: float,
	waterline_y: float,
	rot_y: float = 0.0,
	visibility_end: float = 0.0
) -> void:
	model_node.rotation.y = rot_y
	var bounds := compute_local_aabb(model_node)
	var longest := maxf(bounds.size.x, bounds.size.z)
	if longest > 0.001:
		var s := target_length / longest
		model_node.scale = Vector3.ONE * s
		var center := bounds.get_center() * s
		var min_y := bounds.position.y * s
		var rotated_center := center.rotated(Vector3.UP, rot_y)
		model_node.position = Vector3(
			-rotated_center.x,
			waterline_y - min_y,
			-rotated_center.z
		)

	var stack: Array[Node] = [model_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if visibility_end > 0.0:
				mi.visibility_range_end = visibility_end
				mi.visibility_range_end_margin = visibility_end * 0.12
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var src := mi.get_active_material(si)
					if src is StandardMaterial3D:
						var dup := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.metallic = minf(dup.metallic, 0.22)
						dup.roughness = clampf(dup.roughness, 0.48, 0.86)
						dup.cull_mode = BaseMaterial3D.CULL_DISABLED
						dup.albedo_color = dup.albedo_color.lightened(0.15)
						mi.set_surface_override_material(si, dup)
		for child in node.get_children():
			stack.push_back(child)


## Appends an opaque box into ArrayOccluder3D vertex/index buffers for hardware occlusion culling
static func append_occluder_box(
	verts: PackedVector3Array,
	indices: PackedInt32Array,
	center: Vector3,
	size: Vector3
) -> void:
	var base := verts.size()
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5

	verts.append(center + Vector3(-hx, -hy, -hz))
	verts.append(center + Vector3( hx, -hy, -hz))
	verts.append(center + Vector3( hx,  hy, -hz))
	verts.append(center + Vector3(-hx,  hy, -hz))
	verts.append(center + Vector3(-hx, -hy,  hz))
	verts.append(center + Vector3( hx, -hy,  hz))
	verts.append(center + Vector3( hx,  hy,  hz))
	verts.append(center + Vector3(-hx,  hy,  hz))

	var box_tris: PackedInt32Array = [
		0, 2, 1, 0, 3, 2, # -Z
		4, 5, 6, 4, 6, 7, # +Z
		0, 1, 5, 0, 5, 4, # -Y
		3, 7, 6, 3, 6, 2, # +Y
		0, 4, 7, 0, 7, 3, # -X
		1, 2, 6, 1, 6, 5, # +X
	]
	for idx in box_tris:
		indices.append(base + idx)
