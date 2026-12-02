extends RefCounted
class_name HumanoidRigHelper

## Shared 17-Bone Skeleton3D Procedural Animator, 10 BoneAttachment3D Props,
## Headgear Accessories & Procedural Camo/Sailor-Stripe PBR Materials (60 FPS Metal iOS).
## Zero per-frame allocations inside apply_pose().

const RIG_PATH: String = "res://assets/models/HumanoidRig.glb"

## Bone indices cached per rig dict (matches HumanoidRig.glb exact 17-bone hierarchy)
const BONE_NAMES: PackedStringArray = [
	"Hips", "Spine", "Chest", "Neck", "Head",
	"UpperArmL", "ForearmL", "HandL",
	"UpperArmR", "ForearmR", "HandR",
	"ThighL", "ShinL", "FootL",
	"ThighR", "ShinR", "FootR",
]

static var _rig_packed: PackedScene = null
static var _camo_tex: ImageTexture = null
static var _stripe_tex: ImageTexture = null
static var _prop_meshes: Dictionary = {}
static var _headgear_meshes: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func get_rig_scene() -> PackedScene:
	if _rig_packed == null:
		_rig_packed = load(RIG_PATH) as PackedScene
	return _rig_packed


static func get_camo_texture() -> ImageTexture:
	if _camo_tex != null:
		return _camo_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var c0 := Color(0.20, 0.30, 0.16) # Deep forest olive
	var c1 := Color(0.32, 0.42, 0.22) # Moss green
	var c2 := Color(0.14, 0.19, 0.12) # Shadow pine
	var c3 := Color(0.38, 0.33, 0.21) # Earth khaki blotch
	for y in range(64):
		for x in range(64):
			var fx := float(x) * 0.18
			var fy := float(y) * 0.18
			var n1 := sin(fx + cos(fy * 0.8)) + cos(fx * 0.6 - fy * 1.1)
			var n2 := sin(fx * 1.7 + fy * 1.3) * cos(fx * 0.9 - fy * 1.9)
			var v := n1 * 0.6 + n2 * 0.4
			var col := c0
			if v > 0.62:
				col = c1
			elif v < -0.58:
				col = c2
			elif v > 0.18 and n2 > 0.25:
				col = c3
			img.set_pixel(x, y, col)
	_camo_tex = ImageTexture.create_from_image(img)
	return _camo_tex


static func get_sailor_stripe_texture() -> ImageTexture:
	if _stripe_tex != null:
		return _stripe_tex
	var img := Image.create(32, 64, false, Image.FORMAT_RGB8)
	var c_white := Color(0.95, 0.97, 0.99)
	var c_navy := Color(0.08, 0.24, 0.48)
	for y in range(64):
		var col := c_navy if ((y / 5) % 2 == 0) else c_white
		for x in range(32):
			img.set_pixel(x, y, col)
	_stripe_tex = ImageTexture.create_from_image(img)
	return _stripe_tex


static func _shared_mat(key: String, col: Color, rough: float = 0.68, metal: float = 0.0, tex: Texture2D = null) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if tex != null:
		m.albedo_texture = tex
	_mat_cache[key] = m
	return m


## Instantiates HumanoidRig.glb under parent and wires BoneAttachment3D sockets for Headgear, Epaulettes & HandR Props.
static func build_character_rig(parent: Node3D, cast_shadow: bool = true) -> Dictionary:
	var ps := get_rig_scene()
	var root_inst := ps.instantiate() as Node3D
	root_inst.name = "RigInstance"
	parent.add_child(root_inst)

	var skel: Skeleton3D = null
	var body_mesh: MeshInstance3D = null
	var stack: Array[Node] = [root_inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			skel = n as Skeleton3D
		elif n is MeshInstance3D:
			body_mesh = n as MeshInstance3D
		for c in n.get_children():
			stack.push_back(c)

	if body_mesh != null:
		body_mesh.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if cast_shadow
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)

	var bone_ids: Dictionary = {}
	var rest_pos: Dictionary = {}
	if skel != null:
		for bn in BONE_NAMES:
			var bid := skel.find_bone(bn)
			bone_ids[bn] = bid
			if bid >= 0:
				rest_pos[bn] = skel.get_bone_rest(bid).origin

	# BoneAttachment3D sockets
	var head_attach := BoneAttachment3D.new()
	head_attach.name = "HeadAttach"
	head_attach.bone_name = "Head"
	var chest_attach := BoneAttachment3D.new()
	chest_attach.name = "ChestAttach"
	chest_attach.bone_name = "Chest"
	var hand_r_attach := BoneAttachment3D.new()
	hand_r_attach.name = "HandRAttach"
	hand_r_attach.bone_name = "HandR"

	if skel != null:
		skel.add_child(head_attach)
		skel.add_child(chest_attach)
		skel.add_child(hand_r_attach)

	# Shoulder epaulettes attached to Chest
	var ep_holder := Node3D.new()
	ep_holder.name = "Epaulettes"
	chest_attach.add_child(ep_holder)
	var ep_mesh := BoxMesh.new()
	ep_mesh.size = Vector3(0.11, 0.022, 0.052)
	var ep_l := MeshInstance3D.new()
	ep_l.mesh = ep_mesh
	ep_l.position = Vector3(-0.155, 0.21, 0.0)
	ep_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ep_r := MeshInstance3D.new()
	ep_r.mesh = ep_mesh
	ep_r.position = Vector3(0.155, 0.21, 0.0)
	ep_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ep_holder.add_child(ep_l)
	ep_holder.add_child(ep_r)

	# Headgear mesh container
	var headgear_mi := MeshInstance3D.new()
	headgear_mi.name = "HeadgearMesh"
	headgear_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_attach.add_child(headgear_mi)

	# Hand prop container (attached to HandR BoneAttachment3D!)
	var prop_holder := Node3D.new()
	prop_holder.name = "PropHolder"
	hand_r_attach.add_child(prop_holder)

	return {
		"root": root_inst,
		"skeleton": skel,
		"body_mesh": body_mesh,
		"bone_ids": bone_ids,
		"rest_pos": rest_pos,
		"head_attach": head_attach,
		"headgear_mi": headgear_mi,
		"ep_holder": ep_holder,
		"ep_l": ep_l,
		"ep_r": ep_r,
		"prop_holder": prop_holder,
		"current_prop": "none",
		"pose_rot": {}, # cached Quaternion per bone for zero-alloc slerp
		"hips_offset_y": 0.0,
	}


## Applies appearance / uniform palette cleanly onto the 8 surface slots of HumanoidBody + headgear + epaulettes
static func apply_appearance(rig: Dictionary, spec: Dictionary) -> void:
	var body_mesh := rig.get("body_mesh") as MeshInstance3D
	if body_mesh == null:
		return

	var key_prefix: String = str(spec.get("cache_key", "custom"))
	var c_skin: Color = spec.get("skin", Color(0.84, 0.65, 0.50))
	var c_shirt: Color = spec.get("shirt", Color(0.94, 0.96, 0.98))
	var c_trousers: Color = spec.get("trousers", Color(0.09, 0.16, 0.28))
	var c_shoes: Color = spec.get("shoes", Color(0.10, 0.11, 0.13))
	var c_hair: Color = spec.get("hair", Color(0.11, 0.09, 0.08))
	var c_accent: Color = spec.get("accent", Color(0.92, 0.76, 0.22))
	var short_sleeve: bool = bool(spec.get("short_sleeve", false))
	var shorts: bool = bool(spec.get("shorts", false))
	var pattern: String = str(spec.get("pattern", ""))

	var shirt_tex: Texture2D = null
	var trouser_tex: Texture2D = null
	if pattern == "camo":
		shirt_tex = get_camo_texture()
		trouser_tex = get_camo_texture()
		c_shirt = Color(0.94, 0.96, 0.92)
		c_trousers = Color(0.86, 0.90, 0.84)
	elif pattern == "sailor_stripe":
		shirt_tex = get_sailor_stripe_texture()
		c_shirt = Color.WHITE

	var m_skin := _shared_mat(key_prefix + "_skin", c_skin, 0.62)
	var m_shirt := _shared_mat(key_prefix + "_shirt", c_shirt, 0.66, 0.0, shirt_tex)
	var m_forearm := m_skin if short_sleeve else m_shirt
	var m_trousers := _shared_mat(key_prefix + "_trousers", c_trousers, 0.72, 0.0, trouser_tex)
	var m_shin := m_skin if shorts else m_trousers
	var m_shoes := _shared_mat(key_prefix + "_shoes", c_shoes, 0.48)
	var m_hair := _shared_mat(key_prefix + "_hair", c_hair, 0.76)
	var m_accent := _shared_mat(key_prefix + "_accent", c_accent, 0.36, 0.45)

	body_mesh.set_surface_override_material(0, m_skin)
	body_mesh.set_surface_override_material(1, m_shirt)
	body_mesh.set_surface_override_material(2, m_forearm)
	body_mesh.set_surface_override_material(3, m_trousers)
	body_mesh.set_surface_override_material(4, m_shin)
	body_mesh.set_surface_override_material(5, m_shoes)
	body_mesh.set_surface_override_material(6, m_hair)
	body_mesh.set_surface_override_material(7, m_accent)

	# Shoulder epaulettes
	var ep_holder := rig.get("ep_holder") as Node3D
	var show_ep: bool = bool(spec.get("epaulettes", false))
	if ep_holder != null:
		ep_holder.visible = show_ep
		if show_ep:
			var ep_l := rig.get("ep_l") as MeshInstance3D
			var ep_r := rig.get("ep_r") as MeshInstance3D
			if ep_l != null:
				ep_l.material_override = m_accent
			if ep_r != null:
				ep_r.material_override = m_accent

	# Headgear
	var headgear_mi := rig.get("headgear_mi") as MeshInstance3D
	if headgear_mi != null:
		var hg: String = str(spec.get("headgear", "none"))
		if hg == "none" or hg.is_empty():
			headgear_mi.visible = false
			headgear_mi.mesh = null
		else:
			headgear_mi.visible = true
			headgear_mi.mesh = _get_headgear_mesh(hg, spec.get("cap_color", c_shirt), key_prefix + "_hg_" + hg)
			headgear_mi.position = Vector3(0.0, 0.16, 0.0)


static func _get_headgear_mesh(hg_type: String, col: Color, cache_key: String) -> Mesh:
	if _headgear_meshes.has(cache_key):
		return _headgear_meshes[cache_key]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m_main := _shared_mat(cache_key + "_m", col, 0.56)

	match hg_type:
		"peaked_cap":
			# Classic white Naval Officer peaked cap (flared crown + visor pointing -Z)
			_append_cylinder(st, Vector3(0.0, 0.045, 0.0), 0.125, 0.102, 0.075, 12)
			_append_box(st, Vector3(0.0, 0.008, -0.095), Vector3(0.14, 0.016, 0.09))
		"field_cap":
			_append_cylinder(st, Vector3(0.0, 0.032, 0.0), 0.104, 0.106, 0.068, 12)
			_append_box(st, Vector3(0.0, 0.006, -0.095), Vector3(0.13, 0.014, 0.085))
		"helmet":
			# Rounded Brigade 147 Marine combat helmet
			_append_cylinder(st, Vector3(0.0, 0.030, 0.006), 0.105, 0.126, 0.105, 12)
		"fisherman_hat":
			# Broad Vietnamese conical/sun hat
			_append_cylinder(st, Vector3(0.0, 0.045, 0.0), 0.025, 0.24, 0.11, 14)
		_:
			_append_cylinder(st, Vector3(0.0, 0.03, 0.0), 0.10, 0.10, 0.06, 10)

	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, m_main)
	_headgear_meshes[cache_key] = mesh
	return mesh


## Attaches one of the 10 shared hand props onto HandR BoneAttachment3D
static func set_hand_prop(rig: Dictionary, prop_id: String) -> void:
	if str(rig.get("current_prop", "none")) == prop_id:
		return
	rig["current_prop"] = prop_id
	var holder := rig.get("prop_holder") as Node3D
	if holder == null:
		return
	for c in holder.get_children():
		holder.remove_child(c)
		c.queue_free()

	if prop_id == "none" or prop_id.is_empty():
		return

	var mi := MeshInstance3D.new()
	mi.mesh = _get_prop_mesh(prop_id)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Orient cleanly in HandR (+Y is along arm/hand, +Z is forward -Z world!)
	match prop_id:
		"rifle":
			mi.position = Vector3(-0.04, 0.06, 0.08)
			mi.rotation = Vector3(0.35, 0.0, 0.0)
		"guitar":
			mi.position = Vector3(-0.20, 0.02, 0.14)
			mi.rotation = Vector3(0.15, 1.48, 0.28)
		"fish_tray":
			mi.position = Vector3(-0.16, 0.05, 0.18)
		"watering_can":
			mi.position = Vector3(0.0, 0.12, 0.08)
			mi.rotation = Vector3(0.4, 0.0, 0.0)
		"volleyball":
			mi.position = Vector3(0.0, 0.12, 0.10)
		_:
			mi.position = Vector3(0.0, 0.08, 0.04)
	holder.add_child(mi)


static func _get_prop_mesh(prop_id: String) -> Mesh:
	if _prop_meshes.has(prop_id):
		return _prop_meshes[prop_id]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat: StandardMaterial3D

	match prop_id:
		"rifle":
			# Naval rifle silhouette (stock + receiver + barrel + magazine)
			_append_box(st, Vector3(0, 0, -0.18), Vector3(0.045, 0.09, 0.28))
			_append_box(st, Vector3(0, 0.01, 0.10), Vector3(0.042, 0.075, 0.34))
			_append_box(st, Vector3(0, 0.02, 0.42), Vector3(0.024, 0.028, 0.36))
			_append_box(st, Vector3(0, -0.09, 0.16), Vector3(0.032, 0.16, 0.06))
			mat = _shared_mat("prop_rifle", Color(0.18, 0.20, 0.22), 0.55, 0.35)
		"clipboard":
			_append_box(st, Vector3(0, 0, 0), Vector3(0.24, 0.018, 0.32))
			_append_box(st, Vector3(0, 0.014, 0), Vector3(0.20, 0.008, 0.26))
			mat = _shared_mat("prop_clipboard", Color(0.76, 0.62, 0.42), 0.72)
		"wrench":
			_append_box(st, Vector3(0, 0, 0.10), Vector3(0.032, 0.018, 0.36))
			_append_box(st, Vector3(0, 0, 0.29), Vector3(0.085, 0.022, 0.065))
			mat = _shared_mat("prop_wrench", Color(0.68, 0.72, 0.76), 0.32, 0.75)
		"stethoscope":
			_append_cylinder(st, Vector3(0, 0, 0.08), 0.032, 0.032, 0.024, 10)
			_append_box(st, Vector3(0, 0, -0.05), Vector3(0.016, 0.016, 0.26))
			mat = _shared_mat("prop_steth", Color(0.16, 0.42, 0.62), 0.45, 0.30)
		"guitar":
			# Acoustic guitar body + neck + headstock
			_append_cylinder(st, Vector3(0, 0, 0), 0.18, 0.18, 0.085, 12)
			_append_cylinder(st, Vector3(0, 0, 0.18), 0.13, 0.13, 0.082, 10)
			_append_box(st, Vector3(0, 0, 0.46), Vector3(0.055, 0.035, 0.46))
			mat = _shared_mat("prop_guitar", Color(0.76, 0.48, 0.22), 0.46)
		"fish_tray":
			_append_box(st, Vector3(0, 0, 0), Vector3(0.46, 0.14, 0.32))
			mat = _shared_mat("prop_fishtray", Color(0.14, 0.48, 0.72), 0.52)
		"book":
			_append_box(st, Vector3(-0.08, 0, 0), Vector3(0.16, 0.024, 0.22))
			_append_box(st, Vector3( 0.08, 0, 0), Vector3(0.16, 0.024, 0.22))
			mat = _shared_mat("prop_book", Color(0.92, 0.89, 0.78), 0.80)
		"watering_can":
			_append_cylinder(st, Vector3(0, 0, 0), 0.11, 0.12, 0.22, 10)
			_append_box(st, Vector3(0, 0.02, 0.18), Vector3(0.035, 0.035, 0.24))
			mat = _shared_mat("prop_watercan", Color(0.20, 0.64, 0.30), 0.56)
		"tea_cup":
			_append_cylinder(st, Vector3(0, 0, 0), 0.044, 0.036, 0.09, 10)
			mat = _shared_mat("prop_teacup", Color(0.95, 0.94, 0.90), 0.32)
		"volleyball":
			_append_cylinder(st, Vector3(0, 0, 0), 0.11, 0.11, 0.20, 10)
			mat = _shared_mat("prop_vball", Color(0.96, 0.84, 0.18), 0.50)
		_:
			_append_box(st, Vector3.ZERO, Vector3(0.08, 0.08, 0.08))
			mat = _shared_mat("prop_default", Color(0.8, 0.8, 0.8), 0.6)

	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, mat)
	_prop_meshes[prop_id] = m
	return m


## Zero-allocation procedural Skeleton3D pose blender supporting 19 animations!
static func apply_pose(rig: Dictionary, anim: String, phase: float, blend: float) -> void:
	var skel := rig.get("skeleton") as Skeleton3D
	if skel == null:
		return

	var bone_ids: Dictionary = rig["bone_ids"]
	var rest_pos: Dictionary = rig["rest_pos"]
	var pose_rot: Dictionary = rig["pose_rot"]
	var k := clampf(blend, 0.0, 1.0)

	# Target Euler angles (local bone axes verified from HumanoidRig.glb):
	# Spine/Chest/Head: -X = lean forward, +Y = turn left
	# UpperArmL/R: +X = raise forward, -Z = Right outward (+Z = Left outward)
	# ForearmL/R: +X = elbow bend forward/up
	# ThighL/R: +X = leg forward, ShinL/R: -X = knee bend backward
	var hips_y := 0.0
	var hips_e := Vector3.ZERO
	var spine_e := Vector3.ZERO
	var chest_e := Vector3.ZERO
	var head_e := Vector3.ZERO
	var ua_l := Vector3.ZERO
	var fa_l := Vector3.ZERO
	var ua_r := Vector3.ZERO
	var fa_r := Vector3.ZERO
	var th_l := Vector3.ZERO
	var sh_l := Vector3.ZERO
	var th_r := Vector3.ZERO
	var sh_r := Vector3.ZERO

	var s := sin(phase)
	var c := cos(phase)

	match anim:
		"walk":
			hips_y = absf(s) * 0.025
			spine_e = Vector3(-0.04, s * 0.06, 0.0)
			th_l = Vector3(s * 0.52, 0.0, 0.0)
			sh_l = Vector3(-maxf(0.0, -c) * 0.55, 0.0, 0.0)
			th_r = Vector3(-s * 0.52, 0.0, 0.0)
			sh_r = Vector3(-maxf(0.0, c) * 0.55, 0.0, 0.0)
			ua_l = Vector3(-s * 0.42, 0.0, 0.06)
			fa_l = Vector3(0.22 + maxf(0.0, -s) * 0.25, 0.0, 0.0)
			ua_r = Vector3(s * 0.42, 0.0, -0.06)
			fa_r = Vector3(0.22 + maxf(0.0, s) * 0.25, 0.0, 0.0)
		"run":
			hips_y = absf(s) * 0.065 - 0.03
			spine_e = Vector3(-0.18, s * 0.12, 0.0)
			th_l = Vector3(s * 0.88, 0.0, 0.0)
			sh_l = Vector3(-maxf(0.0, -c) * 1.15 - 0.15, 0.0, 0.0)
			th_r = Vector3(-s * 0.88, 0.0, 0.0)
			sh_r = Vector3(-maxf(0.0, c) * 1.15 - 0.15, 0.0, 0.0)
			ua_l = Vector3(-s * 0.85, 0.0, 0.10)
			fa_l = Vector3(1.25, 0.0, 0.0)
			ua_r = Vector3(s * 0.85, 0.0, -0.10)
			fa_r = Vector3(1.25, 0.0, 0.0)
		"march":
			hips_y = absf(s) * 0.03
			chest_e = Vector3(0.04, s * 0.05, 0.0)
			th_l = Vector3(s * 0.68, 0.0, 0.0)
			sh_l = Vector3(-maxf(0.0, -c) * 0.45, 0.0, 0.0)
			th_r = Vector3(-s * 0.68, 0.0, 0.0)
			sh_r = Vector3(-maxf(0.0, c) * 0.45, 0.0, 0.0)
			ua_l = Vector3(-s * 0.72, 0.0, 0.04)
			fa_l = Vector3(0.18, 0.0, 0.0)
			ua_r = Vector3(s * 0.72, 0.0, -0.04)
			fa_r = Vector3(0.18, 0.0, 0.0)
		"salute":
			# Crisp Vietnamese military salute: right upper arm out & up, forearm folded sharply inward to temple/cap visor
			chest_e = Vector3(0.03, 0.0, 0.0)
			ua_l = Vector3(0.0, 0.0, 0.05)
			fa_l = Vector3(0.08, 0.0, 0.0)
			ua_r = Vector3(1.18, 0.0, -0.82)
			fa_r = Vector3(2.12, 0.0, 0.72)
		"wave":
			head_e = Vector3(0.04, sin(phase * 0.5) * 0.12, 0.0)
			ua_r = Vector3(2.15, 0.0, -0.45 + s * 0.30)
			fa_r = Vector3(0.45 + s * 0.32, 0.0, 0.0)
			ua_l = Vector3(0.05, 0.0, 0.08)
		"sit_chair":
			hips_y = -0.22
			spine_e = Vector3(-0.04, 0.0, 0.0)
			head_e = Vector3(0.0, sin(phase * 0.4) * 0.18, 0.0)
			th_l = Vector3(1.42, 0.0, 0.08)
			sh_l = Vector3(-1.42, 0.0, 0.0)
			th_r = Vector3(1.42, 0.0, -0.08)
			sh_r = Vector3(-1.42, 0.0, 0.0)
			ua_l = Vector3(0.42, 0.0, 0.10)
			fa_l = Vector3(0.65, 0.0, 0.0)
			ua_r = Vector3(0.42, 0.0, -0.10)
			fa_r = Vector3(0.65, 0.0, 0.0)
		"drink_tea":
			hips_y = -0.22
			th_l = Vector3(1.42, 0.0, 0.06)
			sh_l = Vector3(-1.40, 0.0, 0.0)
			th_r = Vector3(1.42, 0.0, -0.06)
			sh_r = Vector3(-1.40, 0.0, 0.0)
			var sip := clampf(sin(phase * 0.55) * 0.5 + 0.5, 0.0, 1.0)
			ua_l = Vector3(0.45, 0.0, 0.08)
			fa_l = Vector3(0.75, 0.0, 0.0)
			ua_r = Vector3(0.62 + sip * 0.45, 0.0, -0.18)
			fa_r = Vector3(0.85 + sip * 0.85, 0.0, 0.20)
			head_e = Vector3(-0.05 + sip * 0.08, 0.0, 0.0)
		"type_radar":
			hips_y = -0.20
			spine_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.10, sin(phase * 0.45) * 0.14, 0.0)
			th_l = Vector3(1.36, 0.0, 0.05)
			sh_l = Vector3(-1.34, 0.0, 0.0)
			th_r = Vector3(1.36, 0.0, -0.05)
			sh_r = Vector3(-1.34, 0.0, 0.0)
			ua_l = Vector3(0.68 + s * 0.08, 0.0, 0.12)
			fa_l = Vector3(0.95 + c * 0.14, 0.0, 0.0)
			ua_r = Vector3(0.68 - s * 0.08, 0.0, -0.12)
			fa_r = Vector3(0.95 - c * 0.14, 0.0, 0.0)
		"examine_med":
			spine_e = Vector3(-0.22, 0.0, 0.0)
			head_e = Vector3(-0.18, sin(phase * 0.5) * 0.12, 0.0)
			ua_l = Vector3(0.48, 0.0, 0.15)
			fa_l = Vector3(0.82, 0.0, 0.0)
			ua_r = Vector3(0.88 + s * 0.12, 0.0, -0.14)
			fa_r = Vector3(0.65 + c * 0.15, 0.0, 0.0)
		"play_guitar":
			hips_y = -0.12
			spine_e = Vector3(-0.06, sin(phase * 0.5) * 0.08, 0.0)
			head_e = Vector3(-0.12, sin(phase * 0.65) * 0.12, 0.0)
			th_l = Vector3(0.52, 0.0, 0.10)
			sh_l = Vector3(-0.52, 0.0, 0.0)
			th_r = Vector3(0.52, 0.0, -0.10)
			sh_r = Vector3(-0.52, 0.0, 0.0)
			ua_l = Vector3(0.68, 0.0, -0.22)
			fa_l = Vector3(1.15 + sin(phase * 0.7) * 0.12, 0.0, 0.0)
			ua_r = Vector3(0.55, 0.0, -0.18)
			fa_r = Vector3(1.08 + sin(phase * 2.8) * 0.36, 0.0, 0.25)
		"read_book":
			hips_y = -0.20
			head_e = Vector3(-0.24, sin(phase * 0.35) * 0.10, 0.0)
			th_l = Vector3(1.38, 0.0, 0.06)
			sh_l = Vector3(-1.36, 0.0, 0.0)
			th_r = Vector3(1.38, 0.0, -0.06)
			sh_r = Vector3(-1.36, 0.0, 0.0)
			ua_l = Vector3(0.65, 0.0, -0.16)
			fa_l = Vector3(1.12, 0.0, 0.0)
			ua_r = Vector3(0.65, 0.0, 0.16)
			fa_r = Vector3(1.12, 0.0, 0.0)
		"repair_weld":
			hips_y = -0.26
			spine_e = Vector3(-0.42, 0.0, 0.0)
			head_e = Vector3(-0.22, 0.0, 0.0)
			th_l = Vector3(0.92, 0.0, 0.10)
			sh_l = Vector3(-1.18, 0.0, 0.0)
			th_r = Vector3(0.62, 0.0, -0.10)
			sh_r = Vector3(-0.92, 0.0, 0.0)
			ua_l = Vector3(0.85, 0.0, 0.18)
			fa_l = Vector3(0.62, 0.0, 0.0)
			ua_r = Vector3(1.05 + s * 0.22, 0.0, -0.15)
			fa_r = Vector3(0.75 + c * 0.32, 0.0, 0.0)
		"climb_obstacle":
			hips_y = 0.05 + absf(s) * 0.14
			spine_e = Vector3(-0.15, 0.0, 0.0)
			th_l = Vector3(0.55 + s * 0.55, 0.0, 0.08)
			sh_l = Vector3(-0.75 - maxf(0.0, s) * 0.55, 0.0, 0.0)
			th_r = Vector3(0.55 - s * 0.55, 0.0, -0.08)
			sh_r = Vector3(-0.75 - maxf(0.0, -s) * 0.55, 0.0, 0.0)
			ua_l = Vector3(1.55 - s * 0.65, 0.0, 0.14)
			fa_l = Vector3(0.85, 0.0, 0.0)
			ua_r = Vector3(1.55 + s * 0.65, 0.0, -0.14)
			fa_r = Vector3(0.85, 0.0, 0.0)
		"pushup":
			var dip := 0.5 + 0.5 * s
			hips_y = -0.66 + dip * 0.24
			hips_e = Vector3(-1.42 + dip * 0.14, 0.0, 0.0)
			head_e = Vector3(0.45, 0.0, 0.0)
			ua_l = Vector3(1.38 - dip * 0.35, 0.0, 0.38 - dip * 0.18)
			fa_l = Vector3(1.15 - dip * 0.95, 0.0, 0.0)
			ua_r = Vector3(1.38 - dip * 0.35, 0.0, -0.38 + dip * 0.18)
			fa_r = Vector3(1.15 - dip * 0.95, 0.0, 0.0)
		"volleyball_play":
			var hop := maxf(0.0, sin(phase * 1.3))
			hips_y = -0.14 + hop * 0.28
			spine_e = Vector3(-0.16 + hop * 0.14, 0.0, 0.0)
			th_l = Vector3(0.42 - hop * 0.35, 0.0, 0.10)
			sh_l = Vector3(-0.62 + hop * 0.52, 0.0, 0.0)
			th_r = Vector3(0.42 - hop * 0.35, 0.0, -0.10)
			sh_r = Vector3(-0.62 + hop * 0.52, 0.0, 0.0)
			ua_l = Vector3(1.15 + hop * 1.25, 0.0, 0.18)
			fa_l = Vector3(0.42 - hop * 0.25, 0.0, 0.0)
			ua_r = Vector3(1.15 + hop * 1.35, 0.0, -0.18)
			fa_r = Vector3(0.42 - hop * 0.25, 0.0, 0.0)
		"eat_meal":
			hips_y = -0.38
			spine_e = Vector3(-0.10, 0.0, 0.0)
			th_l = Vector3(1.48, 0.0, 0.06)
			sh_l = Vector3(-1.46, 0.0, 0.0)
			th_r = Vector3(1.48, 0.0, -0.06)
			sh_r = Vector3(-1.46, 0.0, 0.0)
			var bite := 0.5 + 0.5 * sin(phase * 1.1)
			ua_l = Vector3(0.65, 0.0, -0.15)
			fa_l = Vector3(1.15, 0.0, 0.0)
			ua_r = Vector3(0.72 + bite * 0.32, 0.0, 0.12)
			fa_r = Vector3(0.95 + bite * 0.65, 0.0, 0.0)
		"sleep_lie":
			hips_y = -0.56
			hips_e = Vector3(1.52, 0.0, 0.0)
			ua_l = Vector3(0.05, 0.0, 0.14)
			ua_r = Vector3(0.05, 0.0, -0.14)
			chest_e = Vector3(sin(phase * 0.4) * 0.02, 0.0, 0.0)
		"talk_pair":
			spine_e = Vector3(-0.04, sin(phase * 0.6) * 0.09, 0.0)
			head_e = Vector3(sin(phase * 0.9) * 0.08, cos(phase * 0.5) * 0.12, 0.0)
			ua_l = Vector3(0.45 + s * 0.22, 0.0, 0.12)
			fa_l = Vector3(0.85 + c * 0.25, 0.0, 0.0)
			ua_r = Vector3(0.52 - s * 0.25, 0.0, -0.12)
			fa_r = Vector3(0.92 - c * 0.25, 0.0, 0.0)
		"water_garden":
			spine_e = Vector3(-0.22, sin(phase * 0.7) * 0.18, 0.0)
			head_e = Vector3(-0.20, 0.0, 0.0)
			ua_l = Vector3(0.25, 0.0, 0.10)
			ua_r = Vector3(0.82 + s * 0.16, 0.0, -0.12)
			fa_r = Vector3(0.48 + c * 0.14, 0.0, 0.0)
		_:
			# Natural breathing idle + occasional head glance
			chest_e = Vector3(sin(phase * 0.7) * 0.02, 0.0, 0.0)
			head_e = Vector3(0.0, sin(phase * 0.35) * 0.16, 0.0)
			ua_l = Vector3(0.04 + sin(phase * 0.6) * 0.03, 0.0, 0.06)
			fa_l = Vector3(0.14, 0.0, 0.0)
			ua_r = Vector3(0.04 - sin(phase * 0.6) * 0.03, 0.0, -0.06)
			fa_r = Vector3(0.14, 0.0, 0.0)

	# Smoothly blend Hips vertical offset
	var cur_hy: float = float(rig.get("hips_offset_y", 0.0))
	cur_hy = lerpf(cur_hy, hips_y, k)
	rig["hips_offset_y"] = cur_hy
	var hips_id: int = int(bone_ids.get("Hips", -1))
	if hips_id >= 0:
		var base_p: Vector3 = rest_pos["Hips"]
		skel.set_bone_pose_position(hips_id, Vector3(base_p.x, base_p.y + cur_hy, base_p.z))

	_slerp_bone(skel, bone_ids, pose_rot, "Hips", hips_e, k)
	_slerp_bone(skel, bone_ids, pose_rot, "Spine", spine_e, k)
	_slerp_bone(skel, bone_ids, pose_rot, "Chest", chest_e, k)
	_slerp_bone(skel, bone_ids, pose_rot, "Head", head_e, k)
	_slerp_bone(skel, bone_ids, pose_rot, "UpperArmL", ua_l, k)
	_slerp_bone(skel, bone_ids, pose_rot, "ForearmL", fa_l, k)
	_slerp_bone(skel, bone_ids, pose_rot, "UpperArmR", ua_r, k)
	_slerp_bone(skel, bone_ids, pose_rot, "ForearmR", fa_r, k)
	_slerp_bone(skel, bone_ids, pose_rot, "ThighL", th_l, k)
	_slerp_bone(skel, bone_ids, pose_rot, "ShinL", sh_l, k)
	_slerp_bone(skel, bone_ids, pose_rot, "ThighR", th_r, k)
	_slerp_bone(skel, bone_ids, pose_rot, "ShinR", sh_r, k)


static func _slerp_bone(
	skel: Skeleton3D,
	bone_ids: Dictionary,
	pose_rot: Dictionary,
	bname: String,
	euler: Vector3,
	k: float
) -> void:
	var bid: int = int(bone_ids.get(bname, -1))
	if bid < 0:
		return
	var rest_q := skel.get_bone_rest(bid).basis.get_rotation_quaternion()
	var target_q := rest_q * Quaternion.from_euler(euler)
	var cur_q: Quaternion = pose_rot.get(bname, rest_q)
	cur_q = cur_q.slerp(target_q, k)
	pose_rot[bname] = cur_q
	skel.set_bone_pose_rotation(bid, cur_q)


static func _append_box(st: SurfaceTool, center: Vector3, sz: Vector3) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var p := [
		center + Vector3(-hx, -hy, -hz), center + Vector3( hx, -hy, -hz),
		center + Vector3( hx,  hy, -hz), center + Vector3(-hx,  hy, -hz),
		center + Vector3(-hx, -hy,  hz), center + Vector3( hx, -hy,  hz),
		center + Vector3( hx,  hy,  hz), center + Vector3(-hx,  hy,  hz),
	]
	var tris := [
		0, 2, 1, 0, 3, 2,
		4, 5, 6, 4, 6, 7,
		0, 1, 5, 0, 5, 4,
		3, 7, 6, 3, 6, 2,
		0, 4, 7, 0, 7, 3,
		1, 2, 6, 1, 6, 5,
	]
	for idx in tris:
		st.add_vertex(p[idx])


static func _append_cylinder(st: SurfaceTool, center: Vector3, r_top: float, r_bot: float, h: float, segs: int) -> void:
	var y0 := center.y - h * 0.5
	var y1 := center.y + h * 0.5
	var cb := Vector3(center.x, y0, center.z)
	var ct := Vector3(center.x, y1, center.z)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var b0 := Vector3(center.x + cos(a0) * r_bot, y0, center.z + sin(a0) * r_bot)
		var b1 := Vector3(center.x + cos(a1) * r_bot, y0, center.z + sin(a1) * r_bot)
		var t0 := Vector3(center.x + cos(a0) * r_top, y1, center.z + sin(a0) * r_top)
		var t1 := Vector3(center.x + cos(a1) * r_top, y1, center.z + sin(a1) * r_top)
		st.add_vertex(b0)
		st.add_vertex(t0)
		st.add_vertex(t1)
		st.add_vertex(b0)
		st.add_vertex(t1)
		st.add_vertex(b1)
		st.add_vertex(ct)
		st.add_vertex(t1)
		st.add_vertex(t0)
		st.add_vertex(cb)
		st.add_vertex(b0)
		st.add_vertex(b1)
