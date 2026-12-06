extends RefCounted
class_name HumanoidRigHelper

## V2.0 Phase 5 Smooth-Skinned 4-Variant Character Rig & 17-Bone Procedural Animation Helper
## - Loads 4 smooth multi-bone skinned GLB variants:
##     "male_adult"   -> res://assets/models/HumanoidRig.glb    (~1.76m, broad balanced shoulders, neat short hair)
##     "female_adult" -> res://assets/models/HumanoidFemale.glb (~1.65m, slimmer silhouette, ponytail + tunic hem)
##     "child"        -> res://assets/models/HumanoidChild.glb  (~1.24m, school child proportions + 3D backpack)
##     "monk_elder"   -> res://assets/models/HumanoidMonk.glb   (~1.71m, clean bald head + flowing monk robe & sash)
## - Maps high-res VRAM-compressed Vietnamese facial textures (4 skin tones + gender/age) onto Mat_Face (surface 8)
##   and crisp woven PBR uniform textures (with shared cloth normal + roughness maps) onto Mat_Shirt / Mat_Trousers!
## - Animates ALL 17 BONES (Hips, Spine, Chest, Neck, Head, UpperArmL/R, ForearmL/R, HandL/R, ThighL/R, ShinL/R, FootL/R)
##   with zero-allocation updates, exact FK salute (auto-slings rifle to back!), seat-grounded sitting (feet flat Y=0),
##   mattress-aligned sleeping, chest-cradled guitar, SphereMesh volleyball, dedicated profession animations,
##   organic breathing, and smooth <6m Head/Neck gaze tracking toward PlayerCommander!

const RIG_PATHS: Dictionary = {
	"male_adult": "res://assets/models/HumanoidRig.glb",
	"female_adult": "res://assets/models/HumanoidFemale.glb",
	"child": "res://assets/models/HumanoidChild.glb",
	"monk_elder": "res://assets/models/HumanoidMonk.glb",
	"teen_male": "res://assets/models/HumanoidRig.glb",
	"teen_female": "res://assets/models/HumanoidFemale.glb",
}

const RIG_SCALES: Dictionary = {
	"teen_male": 0.87,
	"teen_female": 0.89,
}

const CHAR_TEX_DIR: String = "res://assets/textures/characters/"

## 4 Natural Vietnamese Skin Tone Palettes (synced 1:1 with face_*.png base RGB!)
const SKIN_TONES: Dictionary = {
	"fair": Color(0.894, 0.722, 0.596),
	"medium": Color(0.831, 0.635, 0.494),
	"tanned": Color(0.753, 0.541, 0.400),
	"deep": Color(0.659, 0.447, 0.322),
	"female_fair": Color(0.918, 0.753, 0.635),
	"female_medium": Color(0.847, 0.659, 0.525),
	"child": Color(0.886, 0.698, 0.565),
	"monk": Color(0.800, 0.604, 0.463),
}

const BONE_NAMES: PackedStringArray = [
	"Hips", "Spine", "Chest", "Neck", "Head",
	"UpperArmL", "ForearmL", "HandL",
	"UpperArmR", "ForearmR", "HandR",
	"ThighL", "ShinL", "FootL",
	"ThighR", "ShinR", "FootR",
]

enum BoneSlot {
	HIPS = 0,
	SPINE = 1,
	CHEST = 2,
	NECK = 3,
	HEAD = 4,
	UPPER_ARM_L = 5,
	FOREARM_L = 6,
	HAND_L = 7,
	UPPER_ARM_R = 8,
	FOREARM_R = 9,
	HAND_R = 10,
	THIGH_L = 11,
	SHIN_L = 12,
	FOOT_L = 13,
	THIGH_R = 14,
	SHIN_R = 15,
	FOOT_R = 16,
	COUNT = 17,
}

static var _rig_scene_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _prop_mesh_cache: Dictionary = {}
static var _hat_mesh_cache: Dictionary = {}
static var _backpack_mesh_cache: Dictionary = {}
static var _umbrella_mesh_cache: Dictionary = {}
static var _poncho_cape_mesh_cache: ArrayMesh = null
static var _poncho_hood_mesh_cache: ArrayMesh = null

const UMBRELLA_COLORS: Array[Color] = [
	Color(0.14, 0.48, 0.90), # 0: Ocean Cobalt Blue
	Color(0.84, 0.16, 0.24), # 1: Crimson Red
	Color(0.95, 0.74, 0.14), # 2: Turmeric Golden Yellow
	Color(0.14, 0.66, 0.56), # 3: Coastal Teal Plaid
	Color(0.68, 0.48, 0.88), # 4: Pastel Lavender
]
static var _shared_mat_cache: Dictionary = {}


static func _load_char_tex(filename: String) -> Texture2D:
	if filename.is_empty():
		return null
	if _tex_cache.has(filename):
		return _tex_cache[filename] as Texture2D
	var full_path := CHAR_TEX_DIR + filename
	if not ResourceLoader.exists(full_path):
		_tex_cache[filename] = null
		return null
	var tex := ResourceLoader.load(full_path) as Texture2D
	_tex_cache[filename] = tex
	return tex


static func _get_rig_scene(body_type: String) -> PackedScene:
	var key := body_type if RIG_PATHS.has(body_type) else "male_adult"
	var path: String = str(RIG_PATHS[key])
	if _rig_scene_cache.has(path):
		return _rig_scene_cache[path] as PackedScene
	if ResourceLoader.exists(path):
		var sc := ResourceLoader.load(path) as PackedScene
		_rig_scene_cache[path] = sc
		return sc
	return null


static func build_character_rig(parent: Node3D, cast_shadow: bool = false, body_type: String = "male_adult") -> Dictionary:
	var btype := body_type if RIG_PATHS.has(body_type) else "male_adult"
	var scene := _get_rig_scene(btype)
	if scene == null:
		push_warning("[HumanoidRigHelper] Missing character GLB for body_type=%s!" % btype)
		return {}

	var root := scene.instantiate() as Node3D
	root.name = "HumanoidRigRoot"
	var rig_scale: float = float(RIG_SCALES.get(btype, 1.0))
	if not is_equal_approx(rig_scale, 1.0):
		root.scale = Vector3(rig_scale, rig_scale, rig_scale)
	parent.add_child(root)

	var skel := _find_first_skeleton(root)
	var body_mesh := _find_first_mesh_instance(root)
	if skel == null or body_mesh == null:
		push_warning("[HumanoidRigHelper] Could not locate Skeleton3D/MeshInstance3D inside %s!" % btype)
		return {}

	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_mesh.extra_cull_margin = 1.8

	var bones: Dictionary = {}
	var rest_rot: Dictionary = {}
	var rest_pos: Dictionary = {}
	var bone_ids := PackedInt32Array()
	bone_ids.resize(BoneSlot.COUNT)
	var rest_rots: Array[Quaternion] = []
	rest_rots.resize(BoneSlot.COUNT)
	var rest_positions := PackedVector3Array()
	rest_positions.resize(BoneSlot.COUNT)
	for bi in range(BoneSlot.COUNT):
		var bname := BONE_NAMES[bi]
		var idx := skel.find_bone(bname)
		bones[bname] = idx
		bone_ids[bi] = idx
		if idx >= 0:
			var rest := skel.get_bone_rest(idx)
			var rq := rest.basis.get_rotation_quaternion()
			var rp := rest.origin
			rest_rot[bname] = rq
			rest_pos[bname] = rp
			rest_rots[bi] = rq
			rest_positions[bi] = rp
		else:
			rest_rots[bi] = Quaternion.IDENTITY
			rest_positions[bi] = Vector3.ZERO

	# Compute exact skeleton leg/hip metrics calibrated by rig_scale so sitting/sleeping/walking fit EVERY body variant!
	var hips_rest_y: float = (rest_pos.get("Hips", Vector3(0.0, 0.93, 0.0)) as Vector3).y
	var thigh_dy: float = (rest_pos.get("ThighR", Vector3(0.0, -0.01, 0.0)) as Vector3).y
	var thigh_len: float = 0.43
	if rest_pos.has("ShinR"):
		thigh_len = maxf(0.24, (rest_pos["ShinR"] as Vector3).length())
	var shin_len: float = 0.40
	if rest_pos.has("FootR"):
		shin_len = maxf(0.22, (rest_pos["FootR"] as Vector3).length())
	var thigh_r: float = 0.072
	var foot_sole_h: float = 0.09
	match btype:
		"child":
			thigh_r = 0.060
			foot_sole_h = 0.06
		"female_adult", "teen_female":
			thigh_r = 0.066
			foot_sole_h = 0.08
		"monk_elder":
			thigh_r = 0.072
			foot_sole_h = 0.085
	hips_rest_y *= rig_scale
	thigh_dy *= rig_scale
	thigh_len *= rig_scale
	shin_len *= rig_scale
	thigh_r *= rig_scale
	foot_sole_h *= rig_scale

	# BoneAttachment3D slots: Head (hats), HandR (primary props), HandL (secondary props), Chest (guitar + slung rifle!)
	var head_attach := BoneAttachment3D.new()
	head_attach.name = "HeadAttach"
	head_attach.bone_name = "Head"
	skel.add_child(head_attach)

	var hat_holder := Node3D.new()
	hat_holder.name = "HatHolder"
	head_attach.add_child(hat_holder)

	var hand_r_attach := BoneAttachment3D.new()
	hand_r_attach.name = "HandRAttach"
	hand_r_attach.bone_name = "HandR"
	skel.add_child(hand_r_attach)

	var prop_holder := Node3D.new()
	prop_holder.name = "PropHolder"
	hand_r_attach.add_child(prop_holder)

	var hand_l_attach := BoneAttachment3D.new()
	hand_l_attach.name = "HandLAttach"
	hand_l_attach.bone_name = "HandL"
	skel.add_child(hand_l_attach)

	var prop_l_holder := Node3D.new()
	prop_l_holder.name = "PropLHolder"
	hand_l_attach.add_child(prop_l_holder)

	var chest_attach := BoneAttachment3D.new()
	chest_attach.name = "ChestAttach"
	chest_attach.bone_name = "Chest"
	skel.add_child(chest_attach)

	var chest_prop_holder := Node3D.new()
	chest_prop_holder.name = "ChestPropHolder"
	chest_attach.add_child(chest_prop_holder)

	var rifle_sling_holder := Node3D.new()
	rifle_sling_holder.name = "RifleSlingHolder"
	rifle_sling_holder.visible = false
	chest_attach.add_child(rifle_sling_holder)

	var backpack_holder := Node3D.new()
	backpack_holder.name = "BackpackHolder"
	backpack_holder.visible = false
	chest_attach.add_child(backpack_holder)

	# V3.0 Wave 4: Pre-attached weather gear holders (hidden by default -> 0 runtime allocations!)
	var umbrella_holder := Node3D.new()
	umbrella_holder.name = "UmbrellaHolder"
	umbrella_holder.visible = false
	hand_r_attach.add_child(umbrella_holder)

	var poncho_cape_holder := Node3D.new()
	poncho_cape_holder.name = "PonchoCapeHolder"
	poncho_cape_holder.visible = false
	chest_attach.add_child(poncho_cape_holder)

	var poncho_hood_holder := Node3D.new()
	poncho_hood_holder.name = "PonchoHoodHolder"
	poncho_hood_holder.visible = false
	head_attach.add_child(poncho_hood_holder)

	return {
		"root": root,
		"body_type": btype,
		"rig_scale": rig_scale,
		"skeleton": skel,
		"body_mesh": body_mesh,
		"bones": bones,
		"rest_rot": rest_rot,
		"rest_pos": rest_pos,
		"bone_ids": bone_ids,
		"rest_rots": rest_rots,
		"rest_positions": rest_positions,
		"hips_rest_y": hips_rest_y,
		"thigh_dy": thigh_dy,
		"thigh_r": thigh_r,
		"thigh_len": thigh_len,
		"shin_len": shin_len,
		"foot_sole_h": foot_sole_h,
		"hat_holder": hat_holder,
		"prop_holder": prop_holder,
		"prop_l_holder": prop_l_holder,
		"chest_prop_holder": chest_prop_holder,
		"rifle_sling_holder": rifle_sling_holder,
		"backpack_holder": backpack_holder,
		"umbrella_holder": umbrella_holder,
		"poncho_cape_holder": poncho_cape_holder,
		"poncho_hood_holder": poncho_hood_holder,
		"weather_gear": "none",
		"weather_gear_built": false,
		"backpack_allowed": false,
		"cast_shadow": cast_shadow,
		"active_prop": "none",
		"active_hat": "none",
		"active_backpack": "",
		"rifle_slung": false,
		"is_military": false,
		"look_yaw_smooth": 0.0,
		"look_pitch_smooth": 0.0,
	}


static func _find_first_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for c in node.get_children():
		var found := _find_first_skeleton(c)
		if found != null:
			return found
	return null


static func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for c in node.get_children():
		var found := _find_first_mesh_instance(c)
		if found != null:
			return found
	return null


# ==============================================================================
# FACE, SKIN, UNIFORM & HEADGEAR APPEARANCE SYSTEM
# ==============================================================================
static func _resolve_face_texture_name(body_type: String, skin_tone: String) -> String:
	if body_type == "child":
		return "face_child.png"
	if body_type == "monk_elder":
		return "face_monk.png"
	if body_type == "female_adult" or body_type == "teen_female":
		if skin_tone == "tanned" or skin_tone == "deep" or skin_tone == "medium" or skin_tone == "female_medium":
			return "face_female_medium.png"
		return "face_female_fair.png"
	match skin_tone:
		"fair":
			return "face_male_fair.png"
		"tanned":
			return "face_male_tanned.png"
		"deep":
			return "face_male_deep.png"
		_:
			return "face_male_medium.png"


static func _resolve_skin_color(body_type: String, skin_tone: String, explicit_skin: Variant) -> Color:
	if body_type == "child":
		return SKIN_TONES["child"]
	if body_type == "monk_elder":
		return SKIN_TONES["monk"]
	if body_type == "female_adult" or body_type == "teen_female":
		if skin_tone == "tanned" or skin_tone == "deep" or skin_tone == "medium" or skin_tone == "female_medium":
			return SKIN_TONES["female_medium"]
		return SKIN_TONES["female_fair"]
	if SKIN_TONES.has(skin_tone):
		return SKIN_TONES[skin_tone]
	if explicit_skin is Color:
		return explicit_skin as Color
	return SKIN_TONES["medium"]


static func _get_uniform_tex_info(uniform_style: String, base_col: Color) -> Dictionary:
	# Returns {tex: filename, tint: Color, metallic: float, roughness: float}
	match uniform_style:
		"ceremonial_white":
			return {"tex": "uniform_ceremonial_white.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.72}
		"khaki":
			return {"tex": "uniform_khaki.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.80}
		"marine_camo":
			return {"tex": "uniform_marine_camo.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.86}
		"sailor_stripe":
			return {"tex": "uniform_sailor_stripe.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		"medical_blouse":
			return {"tex": "uniform_medical_blouse.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.74}
		"school_student":
			return {"tex": "uniform_school_student.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.76}
		"monk_robe":
			return {"tex": "uniform_monk_robe.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.88}
		"ao_dai":
			return {"tex": "uniform_ao_dai.png", "tint": base_col.lerp(Color.WHITE, 0.12), "rough": 0.68}
		_:
			return {"tex": "uniform_civilian_shirt.png", "tint": base_col.lerp(Color.WHITE, 0.14), "rough": 0.80}


static func _make_cached_mat(key: String, col: Color, tex_name: String = "", use_cloth_pbr: bool = false, rough: float = 0.72, metal: float = 0.0) -> StandardMaterial3D:
	if _shared_mat_cache.has(key):
		return _shared_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not tex_name.is_empty():
		var t := _load_char_tex(tex_name)
		if t != null:
			m.albedo_texture = t
	if use_cloth_pbr:
		var nrm := _load_char_tex("fabric_cloth_normal.png")
		if nrm != null:
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = 0.16
		var rtex := _load_char_tex("fabric_cloth_rough.png")
		if rtex != null:
			m.roughness_texture = rtex
	_shared_mat_cache[key] = m
	return m


static func _col_key(c: Color) -> String:
	return "%02x%02x%02x" % [int(clampf(c.r, 0.0, 1.0) * 255.0), int(clampf(c.g, 0.0, 1.0) * 255.0), int(clampf(c.b, 0.0, 1.0) * 255.0)]


static func apply_appearance(rig: Dictionary, spec: Dictionary) -> void:
	if rig.is_empty():
		return
	var mesh_inst: MeshInstance3D = rig["body_mesh"]
	var btype: String = str(rig.get("body_type", "male_adult"))
	var skin_tone: String = str(spec.get("skin_tone", "medium"))
	var skin_col: Color = _resolve_skin_color(btype, skin_tone, spec.get("skin", null))
	var face_tex: String = _resolve_face_texture_name(btype, skin_tone)

	var shirt_col: Color = spec.get("shirt", Color(0.24, 0.46, 0.72))
	var trousers_col: Color = spec.get("trousers", Color(0.18, 0.24, 0.34))
	var shoes_col: Color = spec.get("shoes", Color(0.12, 0.12, 0.13))
	var hair_col: Color = spec.get("hair", Color(0.08, 0.07, 0.07))
	var accent_col: Color = spec.get("accent", Color(0.22, 0.16, 0.10))
	var short_sleeves: bool = bool(spec.get("short_sleeves", spec.get("short_sleeve", false)))
	var shorts: bool = bool(spec.get("shorts", false))
	var uniform_style: String = str(spec.get("uniform_style", ""))
	var hat_type: String = str(spec.get("hat", spec.get("headgear", "none")))
	var hat_col: Color = spec.get("hat_color", spec.get("cap_color", Color(0.95, 0.96, 0.98)))
	var legacy_pat: String = str(spec.get("pattern", ""))

	# Smart auto-inference of uniform_style for legacy callers that only pass colors/pattern!
	if uniform_style.is_empty():
		if btype == "monk_elder":
			uniform_style = "monk_robe"
		elif btype == "child" or btype == "teen_male" or btype == "teen_female":
			uniform_style = "school_student"
		elif legacy_pat == "camo" or hat_type == "helmet":
			uniform_style = "marine_camo"
		elif legacy_pat == "sailor_stripe":
			uniform_style = "sailor_stripe"
		elif btype == "female_adult" and shirt_col.r > 0.85 and shirt_col.g > 0.85 and shirt_col.b > 0.85:
			uniform_style = "medical_blouse"
		elif btype == "female_adult":
			uniform_style = "ao_dai"
		elif hat_type == "peaked_cap" and shirt_col.r > 0.85 and shirt_col.g > 0.85:
			uniform_style = "ceremonial_white"
		elif hat_type == "field_cap" and shirt_col.r > 0.55 and shirt_col.g > 0.45 and shirt_col.b < 0.55:
			uniform_style = "khaki"
		else:
			uniform_style = "civilian"

	var uinfo := _get_uniform_tex_info(uniform_style, shirt_col)
	var u_tex: String = str(uinfo["tex"])
	var u_tint: Color = uinfo["tint"] as Color
	var u_rough: float = float(uinfo["rough"])

	# Surface 0: Skin (neck, ears, hands) — warm matte skin w/ soft wrap-lighting (zero muddy dark chin shadow!)
	var m_skin := _make_cached_mat("skin_" + _col_key(skin_col), skin_col, "", false, 0.68, 0.0)
	m_skin.backlight_enabled = true
	m_skin.backlight = Color(0.28, 0.18, 0.13)
	# Surface 1: Shirt / Tunic with crisp uniform texture + woven cloth normal/roughness
	var m_shirt := _make_cached_mat("shirt_%s_%s" % [uniform_style, _col_key(u_tint)], u_tint, u_tex, true, u_rough, 0.0)
	# Surface 2: Forearm (either bare skin for short sleeves OR matching uniform sleeve fabric!)
	var m_forearm: StandardMaterial3D = m_skin if short_sleeves else m_shirt
	# Surface 3: Trousers / Monk Robe skirt
	var m_trousers: StandardMaterial3D
	if uniform_style == "marine_camo":
		m_trousers = _make_cached_mat("tr_camo", Color(0.92, 0.94, 0.90), "uniform_marine_camo.png", true, 0.86, 0.0)
	elif uniform_style == "monk_robe":
		m_trousers = _make_cached_mat("tr_monk", Color(0.55, 0.38, 0.22), "trousers_fabric.png", true, 0.90, 0.0)
	else:
		m_trousers = _make_cached_mat("tr_" + _col_key(trousers_col), trousers_col.lerp(Color.WHITE, 0.14), "trousers_fabric.png", true, 0.82, 0.0)
	# Surface 4: Shin (bare calf for shorts, skin for monk lower ankle, or matching trousers!)
	var m_shin: StandardMaterial3D = m_skin if (shorts or btype == "monk_elder") else m_trousers
	# Surface 5: Sculpted Leather Shoes / Combat Boots / Sandals
	var m_shoes := _make_cached_mat("shoe_" + _col_key(shoes_col), shoes_col, "", false, 0.36, 0.10)
	# Surface 6: Hair (soft natural sheen, zero plastic specular glare)
	var m_hair := _make_cached_mat("hair_" + _col_key(hair_col), hair_col, "", false, 0.56, 0.06)
	# Surface 7: Belt / Straps / Hair tie / Accent
	var m_accent := _make_cached_mat("acc_" + _col_key(accent_col), accent_col, "", false, 0.42, 0.24)
	# Surface 8: Expressive High-Res Vietnamese Face w/ warm wrap-lighting SSS!
	var m_face := _make_cached_mat("face_" + face_tex, Color.WHITE, face_tex, false, 0.66, 0.0)
	m_face.backlight_enabled = true
	m_face.backlight = Color(0.28, 0.18, 0.13)
	# Surface 9: Extra (Child 3D School Backpack OR Monk Saffron Kasaya Sash!)
	var extra_col: Color = spec.get("backpack_color", Color(0.84, 0.56, 0.15) if btype == "monk_elder" else Color(0.20, 0.44, 0.78))
	var m_extra := _make_cached_mat("ext_" + _col_key(extra_col), extra_col, "trousers_fabric.png", true, 0.78, 0.0)

	var surf_mats: Array[StandardMaterial3D] = [
		m_skin, m_shirt, m_forearm, m_trousers, m_shin,
		m_shoes, m_hair, m_accent, m_face, m_extra,
	]
	var scount := mesh_inst.get_surface_override_material_count()
	for i in range(mini(surf_mats.size(), scount)):
		mesh_inst.set_surface_override_material(i, surf_mats[i])

	# Headgear / Hair Accessories (hat_type & hat_col already resolved above)
	if btype == "monk_elder":
		hat_type = "none" # Bald monk never wears a hat!
	_set_hat(rig, hat_type, hat_col, hair_col)

	# Dynamic toggleable 3D school backpack for child & teen students (hidden automatically during eat_meal/sleep_lie!)
	if btype == "child" or btype == "teen_male" or btype == "teen_female":
		_set_child_backpack(rig, extra_col, accent_col)
	elif rig.has("backpack_holder"):
		(rig["backpack_holder"] as Node3D).visible = false


static func should_child_wear_backpack(hour: float, is_outdoors: bool) -> bool:
	# Strictly show 3D backpack ONLY when student is outdoors commuting to school (06:15-07:10)
	# or walking home after school (11:15-11:45)! Hidden indoors, in class, at home & afternoon play!
	if not is_outdoors:
		return false
	var morning_commute := (hour >= 6.25 and hour <= (7.0 + 10.0 / 60.0))
	var noon_commute := (hour >= 11.25 and hour <= 11.75)
	return morning_commute or noon_commute


static func set_backpack_visible(rig: Dictionary, allowed: bool) -> void:
	if rig.is_empty():
		return
	rig["backpack_allowed"] = allowed
	if rig.has("backpack_holder"):
		(rig["backpack_holder"] as Node3D).visible = allowed


## V3.0 Wave 4: Pre-attach shared cached 3D umbrella or military olive rain poncho once at spawn (0 runtime allocs!).
static func prebuild_weather_gear(rig: Dictionary, umbrella_color_idx: int, uses_poncho: bool) -> void:
	if rig.is_empty() or bool(rig.get("weather_gear_built", false)):
		return
	rig["weather_gear_built"] = true
	var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(rig.get("cast_shadow", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var is_child_rig := str(rig.get("body_type", "")) == "child"

	if uses_poncho:
		var cape_h: Node3D = rig.get("poncho_cape_holder") as Node3D
		var hood_h: Node3D = rig.get("poncho_hood_holder") as Node3D
		if cape_h != null:
			var mi_c := MeshInstance3D.new()
			mi_c.name = "RainPonchoCape"
			mi_c.cast_shadow = shadow_mode
			mi_c.mesh = _get_or_build_poncho_cape_mesh()
			mi_c.position = Vector3(0.0, -0.06, 0.01)
			cape_h.add_child(mi_c)
			cape_h.visible = false
		if hood_h != null:
			var mi_h := MeshInstance3D.new()
			mi_h.name = "RainPonchoHood"
			mi_h.cast_shadow = shadow_mode
			mi_h.mesh = _get_or_build_poncho_hood_mesh()
			mi_h.position = Vector3(0.0, 0.095, 0.015)
			hood_h.add_child(mi_h)
			hood_h.visible = false
	else:
		var umb_h: Node3D = rig.get("umbrella_holder") as Node3D
		if umb_h != null:
			var cidx := posmod(umbrella_color_idx, UMBRELLA_COLORS.size())
			var mi_u := MeshInstance3D.new()
			mi_u.name = "RainUmbrella_%d" % cidx
			mi_u.cast_shadow = shadow_mode
			mi_u.mesh = _get_or_build_umbrella_mesh(cidx)
			# HandR +Y points forward (-Z) when elbow is bent +1.56 rad -> +PI/2 around X stands shaft strictly VERTICAL (+Y)!
			mi_u.position = Vector3(-0.04, 0.02, 0.04)
			mi_u.rotation = Vector3(1.56, 0.0, -0.10)
			if is_child_rig:
				mi_u.scale = Vector3(0.84, 0.84, 0.84)
			umb_h.add_child(mi_u)
			umb_h.visible = false


static func set_weather_gear(rig: Dictionary, mode: String) -> void:
	if rig.is_empty():
		return
	var m := mode if (mode == "umbrella" or mode == "poncho") else "none"
	if str(rig.get("weather_gear", "none")) == m:
		return
	rig["weather_gear"] = m
	var umb_h: Node3D = rig.get("umbrella_holder") as Node3D
	var cape_h: Node3D = rig.get("poncho_cape_holder") as Node3D
	var hood_h: Node3D = rig.get("poncho_hood_holder") as Node3D
	var prop_h: Node3D = rig.get("prop_holder") as Node3D
	var hat_h: Node3D = rig.get("hat_holder") as Node3D
	var use_umb := (m == "umbrella")
	var use_poncho := (m == "poncho")
	if umb_h != null:
		umb_h.visible = use_umb
	if cape_h != null:
		cape_h.visible = use_poncho
	if hood_h != null:
		hood_h.visible = use_poncho
	# Prevent right-hand props from clipping umbrella handle & caps/hats from clipping poncho hood
	if prop_h != null:
		prop_h.visible = (not use_umb) and (not bool(rig.get("rifle_slung", false)))
	if hat_h != null:
		hat_h.visible = not use_poncho


static func _get_or_build_umbrella_mesh(color_idx: int) -> ArrayMesh:
	var idx := posmod(color_idx, UMBRELLA_COLORS.size())
	if _umbrella_mesh_cache.has(idx):
		return _umbrella_mesh_cache[idx] as ArrayMesh

	var mesh := ArrayMesh.new()

	# Surface 0 (1 DC): Combined wooden handle grip + metal shaft + tip finial via vertex colors
	var m_shaft := _make_cached_mat("umb_shaft_vc", Color.WHITE, "", false, 0.40, 0.42)
	m_shaft.vertex_color_use_as_albedo = true
	var st_shaft := SurfaceTool.new()
	st_shaft.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_shaft.set_material(m_shaft)
	var c_handle := Color(0.38, 0.22, 0.12)
	var c_metal := Color(0.18, 0.20, 0.24)
	var cyl_handle := CylinderMesh.new()
	cyl_handle.top_radius = 0.016
	cyl_handle.bottom_radius = 0.016
	cyl_handle.height = 0.12
	cyl_handle.radial_segments = 8
	cyl_handle.rings = 1
	_append_prim_colored(st_shaft, cyl_handle, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.04, 0.0)), c_handle)
	var cyl_shaft := CylinderMesh.new()
	cyl_shaft.top_radius = 0.009
	cyl_shaft.bottom_radius = 0.009
	cyl_shaft.height = 0.78
	cyl_shaft.radial_segments = 8
	cyl_shaft.rings = 1
	_append_prim_colored(st_shaft, cyl_shaft, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.39, 0.0)), c_metal)
	var cyl_tip := CylinderMesh.new()
	cyl_tip.top_radius = 0.004
	cyl_tip.bottom_radius = 0.014
	cyl_tip.height = 0.09
	cyl_tip.radial_segments = 8
	cyl_tip.rings = 1
	_append_prim_colored(st_shaft, cyl_tip, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.88, 0.0)), c_metal)
	st_shaft.commit(mesh)

	# Surface 1 (1 DC): All 8 alternating canopy ribs merged into ONE surface via vertex colors (11 DC -> 2 DC/umbrella!)
	var base_c := UMBRELLA_COLORS[idx]
	var alt_c := base_c.lightened(0.32) if idx == 3 else base_c.darkened(0.10)
	var m_canopy := _make_cached_mat("umb_can_vc_%d" % idx, Color.WHITE, "", false, 0.32, 0.04)
	m_canopy.vertex_color_use_as_albedo = true
	m_canopy.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_canopy.backlight_enabled = true
	m_canopy.backlight = base_c * 0.55

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_canopy)
	var segs := 8
	var r_mid := 0.34
	var r_rim := 0.56
	var y_top := 0.84
	var y_mid := 0.77
	var y_rim := 0.65
	for si in range(segs):
		var a0 := (float(si) / float(segs)) * TAU
		var a1 := (float(si + 1) / float(segs)) * TAU
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var p_top := Vector3(0.0, y_top, 0.0)
		var p_m0 := Vector3(c0 * r_mid, y_mid, s0 * r_mid)
		var p_m1 := Vector3(c1 * r_mid, y_mid, s1 * r_mid)
		var p_r0 := Vector3(c0 * r_rim, y_rim, s0 * r_rim)
		var p_r1 := Vector3(c1 * r_rim, y_rim, s1 * r_rim)
		var seg_col := base_c if (si % 2 == 0) else alt_c
		# Upper dome wedge
		var n_up := (p_m1 - p_top).cross(p_m0 - p_top).normalized()
		st.set_color(seg_col)
		st.set_normal(n_up)
		st.add_vertex(p_top)
		st.set_color(seg_col)
		st.set_normal(n_up)
		st.add_vertex(p_m1)
		st.set_color(seg_col)
		st.set_normal(n_up)
		st.add_vertex(p_m0)
		# Lower skirt quad (2 tris)
		var n_lo := (p_r1 - p_m0).cross(p_r0 - p_m0).normalized()
		st.set_color(seg_col)
		st.set_normal(n_lo)
		st.add_vertex(p_m0)
		st.set_color(seg_col)
		st.set_normal(n_lo)
		st.add_vertex(p_m1)
		st.set_color(seg_col)
		st.set_normal(n_lo)
		st.add_vertex(p_r1)
		st.set_color(seg_col)
		st.set_normal(n_lo)
		st.add_vertex(p_m0)
		st.set_color(seg_col)
		st.set_normal(n_lo)
		st.add_vertex(p_r1)
		st.set_color(seg_col)
		st.set_normal(n_lo)
		st.add_vertex(p_r0)
	st.commit(mesh)

	_umbrella_mesh_cache[idx] = mesh
	return mesh


static func _get_or_build_poncho_cape_mesh() -> ArrayMesh:
	if _poncho_cape_mesh_cache != null:
		return _poncho_cape_mesh_cache
	var mesh := ArrayMesh.new()
	# Single-surface military olive-drab waterproof PVC rain poncho (3 DC -> 1 DC!)
	var m_poncho := _make_cached_mat("mil_poncho_vc", Color.WHITE, "", false, 0.36, 0.05)
	m_poncho.vertex_color_use_as_albedo = true
	m_poncho.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c_cloak := Color(0.22, 0.34, 0.19)
	var c_trim := Color(0.16, 0.25, 0.14)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_poncho)

	var cyl_up := CylinderMesh.new()
	cyl_up.top_radius = 0.23
	cyl_up.bottom_radius = 0.34
	cyl_up.height = 0.42
	cyl_up.radial_segments = 14
	cyl_up.rings = 1
	_append_prim_colored(st, cyl_up, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), c_cloak)

	var cyl_lo := CylinderMesh.new()
	cyl_lo.top_radius = 0.34
	cyl_lo.bottom_radius = 0.39
	cyl_lo.height = 0.30
	cyl_lo.radial_segments = 14
	cyl_lo.rings = 1
	_append_prim_colored(st, cyl_lo, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.34, 0.0)), c_cloak)

	var cyl_collar := CylinderMesh.new()
	cyl_collar.top_radius = 0.13
	cyl_collar.bottom_radius = 0.26
	cyl_collar.height = 0.12
	cyl_collar.radial_segments = 14
	cyl_collar.rings = 1
	_append_prim_colored(st, cyl_collar, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.0)), c_trim)

	st.commit(mesh)
	_poncho_cape_mesh_cache = mesh
	return mesh


static func _get_or_build_poncho_hood_mesh() -> ArrayMesh:
	if _poncho_hood_mesh_cache != null:
		return _poncho_hood_mesh_cache
	var mesh := ArrayMesh.new()
	# Single-surface draped waterproof rain hood + visor brim (2 DC -> 1 DC!)
	var m_hood := _make_cached_mat("mil_poncho_hood", Color(0.22, 0.34, 0.19), "", false, 0.34, 0.06)
	m_hood.cull_mode = BaseMaterial3D.CULL_DISABLED

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_hood)

	var sm := SphereMesh.new()
	sm.radius = 0.152
	sm.height = 0.304
	sm.radial_segments = 12
	sm.rings = 8
	st.append_from(sm, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.025)))

	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.022, 0.11)
	st.append_from(bm, 0, Transform3D(Basis.from_euler(Vector3(0.18, 0.0, 0.0)), Vector3(0.0, 0.12, -0.085)))

	st.commit(mesh)
	_poncho_hood_mesh_cache = mesh
	return mesh


static func is_seated_activity(activity: String) -> bool:
	return (
		activity == "sit_chair"
		or activity == "sit_talk"
		or activity == "drink_tea"
		or activity == "read_book"
		or activity == "type_console"
		or activity == "type_radar"
		or activity == "eat_meal"
		or activity == "study_class"
		or activity == "steer_wheel"
	)


static func _set_child_backpack(rig: Dictionary, body_col: Color, accent_col: Color) -> void:
	if not rig.has("backpack_holder"):
		return
	var holder: Node3D = rig["backpack_holder"]
	var allow_now := bool(rig.get("backpack_allowed", false))
	var btype: String = str(rig.get("body_type", "child"))
	var bp_variant := "teen_male" if btype == "teen_male" else ("teen_female" if btype == "teen_female" else "child")
	var key := "bp_%s_%s_%s" % [bp_variant, _col_key(body_col), _col_key(accent_col)]
	if str(rig.get("active_backpack", "")) == key:
		holder.visible = allow_now
		return
	rig["active_backpack"] = key
	for c in holder.get_children():
		c.queue_free()

	var mi := MeshInstance3D.new()
	mi.name = "ChildBackpackMesh"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(rig.get("cast_shadow", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = _get_or_build_backpack_mesh(key, body_col, accent_col, bp_variant)
	holder.add_child(mi)
	holder.visible = allow_now


static func _get_or_build_backpack_mesh(key: String, body_col: Color, accent_col: Color, bp_variant: String = "child") -> ArrayMesh:
	if _backpack_mesh_cache.has(key):
		return _backpack_mesh_cache[key] as ArrayMesh
	var mesh := ArrayMesh.new()
	# Single-surface vertex-colored woven fabric backpack (9 DC -> 1 DC!)
	var m_bp := _make_cached_mat("bp_vc_fabric", Color.WHITE, "trousers_fabric.png", true, 0.76, 0.04)
	m_bp.vertex_color_use_as_albedo = true
	var c_clip := Color(0.76, 0.80, 0.84)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_bp)

	if bp_variant == "teen_male" or bp_variant == "teen_female":
		# Dedicated teen_male / teen_female geometry calibrated to scaled adult Chest bone:
		# wraps cleanly outside chest (front_z = -0.128, sx = +-0.112, bp_z = 0.185; teen_male top_y = 0.182, teen_female top_y = 0.162)!
		var is_tm := (bp_variant == "teen_male")
		var bp_z := 0.185
		var bp_y := 0.012
		var top_y := 0.182 if is_tm else 0.162
		var front_z := -0.128
		var front_y := (bp_y + 0.032) if is_tm else (bp_y + 0.022)
		var front_h := 0.285 if is_tm else 0.265
		# Main padded school backpack body & rounded top flap
		_append_box_colored(st, Vector3(0.0, bp_y, bp_z), Vector3(0.24, 0.28, 0.115), body_col)
		_append_box_colored(st, Vector3(0.0, bp_y + 0.140, bp_z - 0.006), Vector3(0.21, 0.042, 0.100), body_col)
		# Contrasting zippered front pocket, metallic zipper tab & top carry loop
		_append_box_colored(st, Vector3(0.0, bp_y - 0.050, bp_z + 0.062), Vector3(0.185, 0.135, 0.030), accent_col)
		_append_box_colored(st, Vector3(0.0, bp_y + 0.018, bp_z + 0.079), Vector3(0.125, 0.011, 0.009), c_clip)
		_append_box_colored(st, Vector3(0.0, bp_y + 0.172, bp_z - 0.016), Vector3(0.076, 0.026, 0.022), accent_col)
		# Dual padded shoulder straps wrapping cleanly outside teen shoulders & chest
		for sx_s: float in [-0.112, 0.112]:
			_append_box_colored(st, Vector3(sx_s, top_y, 0.004), Vector3(0.036, 0.022, 0.272), accent_col)
			_append_box_colored(st, Vector3(sx_s, front_y, front_z), Vector3(0.034, front_h, 0.020), accent_col)
	else:
		# Local Chest coordinates on child (Chest origin = Y 0.830, +Z = back, -Z = front, shoulder_dy = +0.106, chest_rz = 0.090)
		var bp_z := 0.156
		var bp_y := -0.004
		# Main padded school backpack body & rounded top flap
		_append_box_colored(st, Vector3(0.0, bp_y, bp_z), Vector3(0.21, 0.25, 0.105), body_col)
		_append_box_colored(st, Vector3(0.0, bp_y + 0.125, bp_z - 0.006), Vector3(0.185, 0.038, 0.092), body_col)
		# Contrasting zippered front pocket, metallic zipper tab & top carry loop
		_append_box_colored(st, Vector3(0.0, bp_y - 0.045, bp_z + 0.056), Vector3(0.165, 0.12, 0.028), accent_col)
		_append_box_colored(st, Vector3(0.0, bp_y + 0.015, bp_z + 0.072), Vector3(0.11, 0.010, 0.008), c_clip)
		_append_box_colored(st, Vector3(0.0, bp_y + 0.155, bp_z - 0.015), Vector3(0.068, 0.024, 0.020), accent_col)
		# Dual padded shoulder straps wrapping cleanly over shoulders onto chest
		for sx_s: float in [-0.088, 0.088]:
			_append_box_colored(st, Vector3(sx_s, 0.126, 0.010), Vector3(0.032, 0.020, 0.190), accent_col)
			_append_box_colored(st, Vector3(sx_s, bp_y + 0.016, -0.098), Vector3(0.030, 0.21, 0.018), accent_col)

	st.commit(mesh)
	_backpack_mesh_cache[key] = mesh
	return mesh


static func _set_hat(rig: Dictionary, hat_type: String, hat_col: Color, hair_col: Color = Color(0.08, 0.07, 0.07)) -> void:
	var holder: Node3D = rig["hat_holder"]
	var btype: String = str(rig.get("body_type", "male_adult"))
	var cache_key := "%s_%s_%s_%s" % [btype, hat_type, _col_key(hat_col), _col_key(hair_col)]
	if rig.get("active_hat", "") == cache_key:
		return
	rig["active_hat"] = cache_key

	for c in holder.get_children():
		c.queue_free()

	if hat_type.is_empty() or hat_type == "none":
		return

	var mi := MeshInstance3D.new()
	mi.name = "HatMesh"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(rig.get("cast_shadow", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = _get_or_build_hat_mesh(cache_key, hat_type, hat_col, hair_col)
	# Scale & seat hat cleanly onto each body variant's head dimensions!
	match btype:
		"female_adult", "teen_female":
			mi.position = Vector3(0.0, 0.140, 0.0)
			mi.scale = Vector3(0.93, 0.93, 0.93)
		"child":
			mi.position = Vector3(0.0, 0.130, 0.0)
			mi.scale = Vector3(0.94, 0.94, 0.94)
		_:
			mi.position = Vector3(0.0, 0.148, 0.0)
	holder.add_child(mi)


static func _get_or_build_hat_mesh(key: String, hat_type: String, hat_col: Color, hair_col: Color) -> ArrayMesh:
	if _hat_mesh_cache.has(key):
		return _hat_mesh_cache[key] as ArrayMesh

	var mesh := ArrayMesh.new()
	# Single-surface vertex-colored headgear (2..8 DC -> 1 DC per character!)
	var c_main := hat_col
	var c_visor := Color(0.05, 0.05, 0.07)
	var c_band := Color(0.08, 0.14, 0.28)
	var c_gold := Color(0.96, 0.78, 0.22)
	var c_red := Color(0.86, 0.14, 0.14)

	var mat: StandardMaterial3D
	if hat_type == "helmet":
		mat = _make_cached_mat("hat_camo_helm_vc", Color.WHITE, "uniform_marine_camo.png", true, 0.72, 0.08)
	elif hat_type == "fisherman_hat":
		mat = _make_cached_mat("hat_nonla_vc", Color.WHITE, "trousers_fabric.png", true, 0.82, 0.0)
	else:
		mat = _make_cached_mat("hat_vc_std", Color.WHITE, "", false, 0.48, 0.14)
	mat.vertex_color_use_as_albedo = true

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

	match hat_type:
		"peaked_cap":
			# Authentic Vietnamese Navy Peaked Cap ("Mu Ke-Pi Hai Quan"):
			# Flared oval white/khaki crown + navy headband + golden cord + dark visor + Red-Gold Star!
			_append_cyl_colored(st, Vector3(0.0, 0.025, 0.0), 0.102, 0.098, 0.045, c_band, 16)
			_append_cyl_colored(st, Vector3(0.0, 0.068, -0.006), 0.128, 0.102, 0.048, c_main, 18)
			_append_cyl_colored(st, Vector3(0.0, 0.093, -0.008), 0.112, 0.126, 0.016, c_main, 18)
			# Gold chin-cord band across front
			_append_box_colored(st, Vector3(0.0, 0.024, -0.100), Vector3(0.145, 0.014, 0.016), c_gold)
			# Sculpted dark visor angled smoothly over brow
			_append_box_colored(st, Vector3(0.0, 0.012, -0.124), Vector3(0.158, 0.014, 0.072), c_visor, Vector3(0.24, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.005, -0.142), 0.076, 0.078, 0.012, c_visor, 14)
			# Crisp Red-and-Gold Naval Star Emblem right above visor!
			_append_cyl_colored(st, Vector3(0.0, 0.056, -0.108), 0.022, 0.022, 0.012, c_red, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.056, -0.114), 0.013, 0.013, 0.010, c_gold, 5, Vector3(PI * 0.5, 0.0, 0.0))
		"field_cap":
			_append_cyl_colored(st, Vector3(0.0, 0.040, 0.0), 0.104, 0.104, 0.068, c_main, 16)
			_append_box_colored(st, Vector3(0.0, 0.016, -0.118), Vector3(0.144, 0.013, 0.068), c_main, Vector3(0.18, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.044, -0.104), 0.017, 0.017, 0.008, c_red, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.044, -0.108), 0.009, 0.009, 0.008, c_gold, 5, Vector3(PI * 0.5, 0.0, 0.0))
		"helmet":
			var c_camo := Color(0.84, 0.88, 0.80)
			_append_sphere_colored(st, Vector3(0.0, 0.025, 0.004), 0.116, c_camo, 16, 10)
			_append_cyl_colored(st, Vector3(0.0, -0.008, 0.004), 0.118, 0.122, 0.042, c_camo, 16)
			_append_box_colored(st, Vector3(0.0, 0.028, -0.098), Vector3(0.188, 0.018, 0.014), c_visor)
		"fisherman_hat":
			# Authentic Vietnamese Conical Hat ("Non La") with bamboo rim & silk chin strap!
			var c_leaf := Color(0.88, 0.79, 0.56)
			var c_rim := Color(0.72, 0.60, 0.36)
			_append_cyl_colored(st, Vector3(0.0, 0.088, 0.0), 0.014, 0.255, 0.165, c_leaf, 22)
			_append_cyl_colored(st, Vector3(0.0, 0.008, 0.0), 0.258, 0.258, 0.014, c_rim, 22)
			# Delicate crimson silk chin strap hugging cheeks
			_append_box_colored(st, Vector3(-0.088, -0.068, -0.010), Vector3(0.009, 0.135, 0.010), c_red, Vector3(0.0, 0.0, 0.20))
			_append_box_colored(st, Vector3( 0.088, -0.068, -0.010), Vector3(0.009, 0.135, 0.010), c_red, Vector3(0.0, 0.0, -0.20))
		"pigtails":
			# Cute twin side hair buns / pigtails + crimson hair ribbons for school girls!
			for side_x: float in [-1.0, 1.0]:
				_append_sphere_colored(st, Vector3(side_x * 0.112, -0.015, 0.025), 0.036, hair_col, 12, 8)
				_append_cyl_colored(st, Vector3(side_x * 0.122, -0.068, 0.032), 0.022, 0.014, 0.088, hair_col, 10)
				_append_cyl_colored(st, Vector3(side_x * 0.098, -0.006, 0.022), 0.024, 0.024, 0.016, c_red, 10, Vector3(0.0, 0.0, side_x * 0.6))
		"hair_bun":
			# Elegant low Vietnamese hair bun ("toc bui thap") + gold hairclip for female officers/nurses/artists!
			_append_sphere_colored(st, Vector3(0.0, -0.035, 0.112), 0.048, hair_col, 14, 10)
			_append_box_colored(st, Vector3(0.0, -0.010, 0.148), Vector3(0.058, 0.012, 0.014), c_gold)
		_:
			_append_cyl_colored(st, Vector3(0.0, 0.040, 0.0), 0.104, 0.104, 0.062, c_main, 14)

	st.commit(mesh)
	_hat_mesh_cache[key] = mesh
	return mesh


# ==============================================================================
# PROPS & AUTO-SLUNG RIFLE / CHEST-CRADLED GUITAR / SPHEREMESH VOLLEYBALL
# ==============================================================================
static func set_hand_prop(rig: Dictionary, prop_type: String) -> void:
	set_prop(rig, prop_type)


static func set_prop(rig: Dictionary, prop_type: String) -> void:
	if rig.is_empty():
		return
	var p := prop_type if not prop_type.is_empty() else "none"
	if rig.get("active_prop", "") == p:
		return
	rig["active_prop"] = p
	rig["rifle_slung"] = false

	var r_holder: Node3D = rig["prop_holder"]
	var l_holder: Node3D = rig["prop_l_holder"]
	var c_holder: Node3D = rig["chest_prop_holder"]
	var s_holder: Node3D = rig["rifle_sling_holder"]
	for h: Node3D in [r_holder, l_holder, c_holder, s_holder]:
		for c in h.get_children():
			c.queue_free()
	s_holder.visible = false
	var umb_h: Node3D = rig.get("umbrella_holder") as Node3D
	var umb_open := (str(rig.get("weather_gear", "none")) == "umbrella") and (umb_h != null and umb_h.visible)
	r_holder.visible = not umb_open

	if p == "none":
		return

	var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(rig.get("cast_shadow", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if p == "guitar":
		# Guitar mounted cleanly onto CHEST bone (cradled horizontally across chest!)
		var mi := MeshInstance3D.new()
		mi.name = "PropMesh_guitar"
		mi.cast_shadow = shadow_mode
		mi.mesh = _get_or_build_prop_mesh("guitar")
		# Local Chest: +Y up, -Z forward, +X right -> cradle guitar body under right forearm, neck angled up-left!
		mi.position = Vector3(0.02, -0.02, -0.175)
		mi.rotation = Vector3(0.08, 0.0, 0.24)
		c_holder.add_child(mi)
		return

	if p == "rifle":
		# Primary rifle held in right hand: +Y barrel points straight UP when forearm is horizontal, magazine forward!
		var mi_hand := MeshInstance3D.new()
		mi_hand.name = "PropMesh_rifle"
		mi_hand.cast_shadow = shadow_mode
		mi_hand.mesh = _get_or_build_prop_mesh("rifle")
		mi_hand.position = Vector3(0.0, 0.05, 0.03)
		mi_hand.rotation = Vector3(1.55, 0.0, 0.0)
		r_holder.add_child(mi_hand)

		# ...AND pre-attach a back-slung rifle on ChestAttach so saluting instantly slings the rifle behind back!
		var mi_sling := MeshInstance3D.new()
		mi_sling.name = "PropMesh_rifle_sling"
		mi_sling.cast_shadow = shadow_mode
		mi_sling.mesh = _get_or_build_prop_mesh("rifle")
		mi_sling.position = Vector3(0.02, 0.04, 0.145)
		mi_sling.rotation = Vector3(0.06, 0.0, 0.56)
		s_holder.add_child(mi_sling)
		return

	if p == "coffee_cup":
		var mi_cup := MeshInstance3D.new()
		mi_cup.name = "PropMesh_coffee_cup"
		mi_cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_cup.mesh = _get_or_build_prop_mesh("coffee_cup")
		mi_cup.position = Vector3(0.0, 0.055, -0.018)
		r_holder.add_child(mi_cup)
		return

	if p == "smartphone":
		var mi_phone := MeshInstance3D.new()
		mi_phone.name = "PropMesh_smartphone"
		mi_phone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_phone.mesh = _get_or_build_prop_mesh("smartphone")
		mi_phone.position = Vector3(0.0, 0.065, 0.016)
		mi_phone.rotation = Vector3(0.14, 0.0, 0.0)
		r_holder.add_child(mi_phone)
		return

	var mi := MeshInstance3D.new()
	mi.name = "PropMesh_" + p
	mi.cast_shadow = shadow_mode
	mi.mesh = _get_or_build_prop_mesh(p)
	mi.position = Vector3(0.0, 0.06, -0.02)
	r_holder.add_child(mi)


static func _get_or_build_prop_mesh(prop_type: String) -> ArrayMesh:
	if _prop_mesh_cache.has(prop_type):
		return _prop_mesh_cache[prop_type] as ArrayMesh

	var mesh := ArrayMesh.new()
	# Single-surface vertex-colored props (2..9 DC -> 1 DC per prop!)
	var c_wood := Color(0.56, 0.34, 0.18)
	var c_wood_l := Color(0.84, 0.60, 0.30)
	var c_dark := Color(0.14, 0.15, 0.17)
	var c_steel := Color(0.76, 0.80, 0.84)
	var c_white := Color(0.95, 0.96, 0.98)
	var c_green := Color(0.18, 0.58, 0.30)
	var c_blue := Color(0.16, 0.48, 0.82)
	var c_yellow := Color(0.96, 0.82, 0.22)
	var c_red := Color(0.86, 0.20, 0.18)

	match prop_type:
		"coffee_cup":
			# Single-surface compact Vietnamese iced/hot coffee cup (1 DC, matte PBR via vertex colors)
			var m_cup := _make_cached_mat("p_coffee_cup_vc", Color.WHITE, "", false, 0.78, 0.0)
			m_cup.vertex_color_use_as_albedo = true
			m_cup.metallic_specular = 0.18
			var st_cup := SurfaceTool.new()
			st_cup.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_cup.set_material(m_cup)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.044, 0.0), 0.038, 0.028, 0.112, Color(0.92, 0.88, 0.80), 12)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.046, 0.0), 0.0365, 0.0325, 0.042, Color(0.58, 0.39, 0.24), 12)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.104, 0.0), 0.041, 0.040, 0.013, Color(0.18, 0.15, 0.14), 12)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.114, 0.0), 0.035, 0.039, 0.010, Color(0.22, 0.19, 0.17), 12)
			_append_cyl_colored(st_cup, Vector3(0.009, 0.130, 0.0), 0.0038, 0.0038, 0.034, Color(0.20, 0.56, 0.36), 6, Vector3(0.0, 0.0, -0.18))
			st_cup.commit(mesh)
		"smartphone":
			# Single-surface compact dark handset + bright cyan/white screen face on +Z (1 DC, matte PBR)
			var m_phone := _make_cached_mat("p_smartphone_vc", Color.WHITE, "", false, 0.74, 0.08)
			m_phone.vertex_color_use_as_albedo = true
			m_phone.metallic_specular = 0.22
			var st_phone := SurfaceTool.new()
			st_phone.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_phone.set_material(m_phone)
			_append_box_colored(st_phone, Vector3.ZERO, Vector3(0.072, 0.146, 0.010), Color(0.11, 0.12, 0.15))
			_append_box_colored(st_phone, Vector3(-0.016, 0.048, -0.006), Vector3(0.026, 0.026, 0.004), Color(0.06, 0.07, 0.09))
			_append_box_colored(st_phone, Vector3(0.0, 0.0, 0.0055), Vector3(0.064, 0.132, 0.002), Color(0.76, 0.94, 1.0))
			_append_box_colored(st_phone, Vector3(0.0, 0.052, 0.0062), Vector3(0.060, 0.020, 0.002), Color(0.24, 0.56, 0.84))
			st_phone.commit(mesh)
		_:
			var is_metallic_prop := (
				prop_type == "rifle"
				or prop_type == "wrench"
				or prop_type == "cooking_pan"
				or prop_type == "fish_tray"
				or prop_type == "stethoscope"
			)
			var m_prop := _make_cached_mat(
				"p_prop_metal_vc" if is_metallic_prop else "p_prop_matte_vc",
				Color.WHITE,
				"",
				false,
				0.36 if is_metallic_prop else 0.56,
				0.42 if is_metallic_prop else 0.05
			)
			m_prop.vertex_color_use_as_albedo = true
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(m_prop)

			match prop_type:
				"rifle":
					# Detailed compact AK-style naval infantry rifle
					_append_box_colored(st, Vector3(0.0, -0.18, 0.0), Vector3(0.046, 0.26, 0.072), c_wood)
					_append_box_colored(st, Vector3(0.0, 0.08, 0.0), Vector3(0.048, 0.30, 0.072), c_dark)
					_append_box_colored(st, Vector3(0.0, 0.28, 0.0), Vector3(0.044, 0.18, 0.062), c_wood)
					_append_cyl_colored(st, Vector3(0.0, 0.49, 0.0), 0.013, 0.015, 0.32, c_dark, 10)
					_append_box_colored(st, Vector3(0.0, 0.12, -0.095), Vector3(0.032, 0.17, 0.056), c_dark, Vector3(-0.34, 0.0, 0.0))
					_append_box_colored(st, Vector3(0.0, -0.04, -0.062), Vector3(0.028, 0.095, 0.036), c_wood, Vector3(0.28, 0.0, 0.0))
				"guitar":
					# Sculpted Horizontal Acoustic Guitar cradled across Chest! (+X = lower bout, -X = neck/headstock)
					_append_cyl_colored(st, Vector3(0.14, -0.02, 0.0), 0.145, 0.145, 0.082, c_wood_l, 16, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.00, 0.01, 0.0), 0.108, 0.108, 0.080, c_wood_l, 16, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.04, 0.00, -0.043), 0.044, 0.044, 0.008, c_dark, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_box_colored(st, Vector3(0.15, -0.02, -0.044), Vector3(0.024, 0.085, 0.010), c_dark)
					# Long mahogany neck & headstock extending cleanly to player's left hand (-X)!
					_append_box_colored(st, Vector3(-0.24, 0.02, -0.012), Vector3(0.38, 0.044, 0.024), c_wood)
					_append_box_colored(st, Vector3(-0.46, 0.02, -0.016), Vector3(0.10, 0.066, 0.022), c_wood)
					# Crisp steel strings along neck
					_append_box_colored(st, Vector3(-0.08, 0.01, -0.036), Vector3(0.46, 0.026, 0.004), c_steel)
				"watering_can":
					_append_cyl_colored(st, Vector3(0.0, 0.08, -0.02), 0.115, 0.125, 0.21, c_green, 12)
					_append_cyl_colored(st, Vector3(0.0, 0.12, -0.22), 0.018, 0.026, 0.25, c_green, 8, Vector3(1.12, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, 0.17, -0.34), 0.044, 0.022, 0.05, c_steel, 10, Vector3(1.12, 0.0, 0.0))
				"wrench":
					_append_box_colored(st, Vector3(0.0, 0.12, 0.0), Vector3(0.026, 0.30, 0.014), c_steel)
					_append_box_colored(st, Vector3(0.0, 0.28, 0.0), Vector3(0.072, 0.055, 0.018), c_steel)
				"cooking_pan":
					# Stainless spatula/ladle for stirring stove pot!
					_append_cyl_colored(st, Vector3(0.0, 0.12, 0.0), 0.010, 0.012, 0.28, c_wood, 8)
					_append_box_colored(st, Vector3(0.0, 0.28, -0.02), Vector3(0.075, 0.095, 0.012), c_steel, Vector3(0.32, 0.0, 0.0))
				"clipboard":
					_append_box_colored(st, Vector3(0.0, 0.08, -0.04), Vector3(0.21, 0.27, 0.016), c_wood)
					_append_box_colored(st, Vector3(0.0, 0.08, -0.050), Vector3(0.18, 0.23, 0.006), c_white)
					_append_box_colored(st, Vector3(0.0, 0.20, -0.054), Vector3(0.075, 0.024, 0.014), c_steel)
				"book":
					_append_box_colored(st, Vector3(0.0, 0.06, -0.04), Vector3(0.18, 0.23, 0.034), c_blue)
					_append_box_colored(st, Vector3(0.010, 0.06, -0.04), Vector3(0.165, 0.215, 0.028), c_white)
				"tea_cup":
					_append_cyl_colored(st, Vector3(0.0, 0.04, -0.02), 0.036, 0.028, 0.080, c_white, 12)
					_append_cyl_colored(st, Vector3(0.0, 0.075, -0.02), 0.032, 0.032, 0.010, c_wood, 10)
				"fish_tray":
					_append_box_colored(st, Vector3(-0.14, 0.04, -0.14), Vector3(0.42, 0.045, 0.30), c_steel)
					_append_cyl_colored(st, Vector3(-0.20, 0.078, -0.14), 0.045, 0.028, 0.22, c_blue, 10, Vector3(0.0, 0.25, PI * 0.5))
					_append_cyl_colored(st, Vector3(-0.08, 0.078, -0.16), 0.042, 0.026, 0.20, c_steel, 10, Vector3(0.0, -0.20, PI * 0.5))
				"mail_stamp":
					_append_box_colored(st, Vector3(0.0, 0.05, -0.02), Vector3(0.065, 0.022, 0.048), c_red)
					_append_cyl_colored(st, Vector3(0.0, 0.095, -0.02), 0.016, 0.022, 0.075, c_wood, 10)
				"volleyball":
					# TRUE SphereMesh Volleyball with crisp yellow/blue panels (NO cylinder!)
					_append_sphere_colored(st, Vector3(0.0, 0.11, -0.02), 0.112, c_yellow, 16, 12)
					_append_cyl_colored(st, Vector3(0.0, 0.11, -0.02), 0.114, 0.114, 0.042, c_blue, 16)
				"stethoscope":
					# Sculpted silver-black clinical stethoscope (bell chestpiece + diaphragm + acoustic tubing + binaurals!)
					_append_cyl_colored(st, Vector3(0.0, 0.015, -0.035), 0.026, 0.028, 0.016, c_steel, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, 0.015, -0.044), 0.020, 0.020, 0.008, c_dark, 12, Vector3(PI * 0.5, 0.0, 0.0))
					# Flexible dark rubber Y-tubing curving upward from chestpiece to binaural headset
					_append_cyl_colored(st, Vector3(0.0, 0.085, -0.020), 0.007, 0.007, 0.135, c_dark, 8, Vector3(0.18, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(-0.028, 0.175, -0.006), 0.006, 0.006, 0.095, c_dark, 8, Vector3(0.0, 0.0, 0.42))
					_append_cyl_colored(st, Vector3( 0.028, 0.175, -0.006), 0.006, 0.006, 0.095, c_dark, 8, Vector3(0.0, 0.0, -0.42))
					# Metallic curved stainless ear tubes + dark soft ear tips
					_append_cyl_colored(st, Vector3(-0.048, 0.242, -0.004), 0.005, 0.005, 0.068, c_steel, 8, Vector3(0.0, 0.0, -0.22))
					_append_cyl_colored(st, Vector3( 0.048, 0.242, -0.004), 0.005, 0.005, 0.068, c_steel, 8, Vector3(0.0, 0.0,  0.22))
					_append_sphere_colored(st, Vector3(-0.040, 0.276, -0.004), 0.010, c_dark, 8, 6)
					_append_sphere_colored(st, Vector3( 0.040, 0.276, -0.004), 0.010, c_dark, 8, 6)
				_:
					_append_box_colored(st, Vector3(0.0, 0.08, 0.0), Vector3(0.07, 0.15, 0.07), c_wood)

			st.commit(mesh)

	_prop_mesh_cache[prop_type] = mesh
	return mesh


static func _append_box_colored(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_append_prim_colored(st, bm, Transform3D(Basis.from_euler(rot_euler), pos), col)


static func _append_cyl_colored(st: SurfaceTool, pos: Vector3, top_r: float, bot_r: float, h: float, col: Color, segs: int = 12, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	_append_prim_colored(st, cm, Transform3D(Basis.from_euler(rot_euler), pos), col)


static func _append_sphere_colored(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 14, rings: int = 10) -> void:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = segs
	sm.rings = rings
	_append_prim_colored(st, sm, Transform3D(Basis.IDENTITY, pos), col)


static func _append_prim_colored(st: SurfaceTool, prim: PrimitiveMesh, xform: Transform3D, col: Color) -> void:
	var arrs := prim.get_mesh_arrays()
	if arrs.size() < Mesh.ARRAY_MAX:
		return
	var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
	if not (verts_v is PackedVector3Array):
		return
	var verts := verts_v as PackedVector3Array
	var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
	var has_nrm := (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == verts.size()
	var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()
	var uvs_v: Variant = arrs[Mesh.ARRAY_TEX_UV]
	var has_uv := (uvs_v is PackedVector2Array) and (uvs_v as PackedVector2Array).size() == verts.size()
	var uvs: PackedVector2Array = (uvs_v as PackedVector2Array) if has_uv else PackedVector2Array()
	var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
	var has_idx := (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
	var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()
	var norm_basis := xform.basis.inverse().transposed()
	if has_idx:
		for k in range(idxs.size()):
			var vi := idxs[k]
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			if has_uv:
				st.set_uv(uvs[vi])
			st.add_vertex(xform * verts[vi])
	else:
		for vi in range(verts.size()):
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			if has_uv:
				st.set_uv(uvs[vi])
			st.add_vertex(xform * verts[vi])


# ==============================================================================
# FULL 17-BONE PROCEDURAL POSE ENGINE (ZERO-ALLOCATION)
# ==============================================================================
static func apply_pose(
	rig: Dictionary,
	activity: String,
	t: float,
	move_ratio: float = 1.0,
	blend_alpha: float = 0.28,
	jump_t: float = 0.0,
	look_yaw: float = 0.0,
	look_pitch: float = 0.0,
	steer_angle: float = 0.0,
	seat_height: float = 0.46
) -> void:
	if rig.is_empty():
		return
	var skel: Skeleton3D = rig["skeleton"]
	var bone_ids: PackedInt32Array = rig["bone_ids"]
	var rest_rots: Array[Quaternion] = rig["rest_rots"]
	var rest_positions: PackedVector3Array = rig["rest_positions"]
	var thigh_len: float = float(rig.get("thigh_len", 0.43))
	var thigh_dy: float = float(rig.get("thigh_dy", -0.01))
	var thigh_r: float = float(rig.get("thigh_r", 0.072))
	var shin_len: float = float(rig.get("shin_len", 0.40))
	var foot_sole_h: float = float(rig.get("foot_sole_h", 0.09))
	var hips_rest_y: float = float(rig.get("hips_rest_y", 0.93))
	var rig_scale: float = float(rig.get("rig_scale", 1.0))
	var inv_scale: float = 1.0 / maxf(rig_scale, 0.1)

	# Auto-sling rifle onto back during Salute, Wave, Conversation, Sitting, Sleeping, Praying, or Exercises!
	if str(rig.get("active_prop", "none")) == "rifle":
		var should_sling := (
			is_seated_activity(activity)
			or activity == "salute"
			or activity == "wave"
			or activity == "sleep_lie"
			or activity == "meditate_pray"
			or activity == "talk_pair"
			or activity == "patrol_talk"
			or activity == "pull_up"
			or activity == "pull_up_high"
			or activity == "parallel_dips"
			or activity == "pushup"
			or activity == "swim_tread"
			or activity == "swim_stroke"
			or activity == "watch_sky"
			or activity == "point_sky"
			or activity == "dodge_sidestep"
			or activity == "photo_pose"
			or activity == "check_phone"
			or activity == "stretch_relax"
			or activity == "shelter_huddle"
			or activity == "cheer_clap"
		)
		if bool(rig.get("rifle_slung", false)) != should_sling:
			rig["rifle_slung"] = should_sling
			var umb_node: Node3D = rig.get("umbrella_holder") as Node3D
			var umb_vis := (str(rig.get("weather_gear", "none")) == "umbrella") and (umb_node != null and umb_node.visible)
			(rig["prop_holder"] as Node3D).visible = (not should_sling) and (not umb_vis)
			(rig["rifle_sling_holder"] as Node3D).visible = should_sling

	# Dynamic 3D student backpack rule: ONLY shown when backpack_allowed (outdoor school commute) AND not seated/sleeping/playing!
	var rig_btype: String = str(rig.get("body_type", ""))
	if (rig_btype == "child" or rig_btype == "teen_male" or rig_btype == "teen_female") and rig.has("backpack_holder"):
		var bp_h: Node3D = rig["backpack_holder"]
		var show_bp := bool(rig.get("backpack_allowed", false)) and (not is_seated_activity(activity)) and (activity != "sleep_lie") and (activity != "volleyball_play")
		if bp_h.visible != show_bp:
			bp_h.visible = show_bp

	# Organic continuous breathing & subtle micro-life sway on ALL awake poses
	var breath := sin(t * 2.15)
	var slow_sway := sin(t * 1.15)

	var hips_off := Vector3.ZERO
	var hips_e := Vector3.ZERO
	var spine_e := Vector3(breath * 0.014, 0.0, slow_sway * 0.012)
	var chest_e := Vector3(breath * 0.022, 0.0, 0.0)
	var neck_e := Vector3.ZERO
	var head_e := Vector3(breath * 0.015, 0.0, 0.0)

	# Natural relaxed arm rest posture (slight elbow flexion & wrist ease — NEVER mannequin stiff!)
	var arm_l_e := Vector3(0.05, 0.0, 0.04)
	var fore_l_e := Vector3(0.16, 0.0, 0.0)
	var hand_l_e := Vector3(0.06, 0.0, 0.04)

	var arm_r_e := Vector3(0.05, 0.0, -0.04)
	var fore_r_e := Vector3(0.16, 0.0, 0.0)
	var hand_r_e := Vector3(0.06, 0.0, -0.04)

	var thigh_l_e := Vector3.ZERO
	var shin_l_e := Vector3.ZERO
	var foot_l_e := Vector3.ZERO

	var thigh_r_e := Vector3.ZERO
	var shin_r_e := Vector3.ZERO
	var foot_r_e := Vector3.ZERO

	# Exact dynamic seat drop by actual seat_height & calibrated bone metrics (child/teen/adult):
	# Thigh underside lands flush at seat_height while feet rest naturally on floor Y = 0.00!
	var eff_seat_h: float = seat_height if seat_height > 0.05 else 0.46
	var seat_drop: float = ((eff_seat_h + thigh_r - thigh_dy) - hips_rest_y) * inv_scale
	var leg_clearance: float = (eff_seat_h + thigh_r) - (shin_len + foot_sole_h)
	var sit_thigh_x: float = acos(clampf(leg_clearance / maxf(thigh_len, 0.24), -0.06, 0.28))
	var sit_shin_x: float = -sit_thigh_x + clampf((leg_clearance - 0.05) * 0.35, -0.04, 0.12)
	var sit_foot_x: float = -(sit_thigh_x + sit_shin_x) + 0.02

	match activity:
		"walk", "run", "jog", "march":
			var is_run := (activity == "run" or activity == "jog")
			var is_march := (activity == "march")
			# Phase `t` is stride-coupled by caller (rad) when moving; clamp intensity cleanly by move_ratio
			var amp := clampf(move_ratio, 0.25, 1.0)
			var swing_leg := (0.92 if is_run else (0.72 if is_march else 0.56)) * amp
			var swing_arm := (0.98 if is_run else (0.86 if is_march else 0.48)) * amp
			var s := sin(t)
			var c := cos(t)

			# Double-frequency vertical hip bounce (lowest at heel strike, peak at mid-stance!) + slight pelvic roll
			hips_off.y = (0.042 if is_run else 0.022) * absf(c) * amp - (0.028 if is_run else 0.010) * amp
			hips_off.x = -s * 0.014 * amp
			hips_e.y = s * (0.14 if is_run else 0.08) * amp
			hips_e.z = s * 0.032 * amp
			spine_e.x = (0.14 if is_run else 0.04) * amp
			chest_e.y = -s * (0.20 if is_run else 0.12) * amp
			neck_e.y = s * 0.06 * amp

			# Left & Right leg swing with realistic knee bend during recovery + ankle dorsi/plantar-flexion!
			thigh_l_e.x = s * swing_leg
			thigh_r_e.x = -s * swing_leg
			# Knee bends sharply as leg swings forward (cos > 0 for L when sin rising? Wait: behind->forward is c > 0!)
			shin_l_e.x = -(0.06 + maxf(0.0, -s * 0.45 + c * 0.72) * (1.25 if is_run else 0.78)) * amp
			shin_r_e.x = -(0.06 + maxf(0.0,  s * 0.45 - c * 0.72) * (1.25 if is_run else 0.78)) * amp
			# Active FootL / FootR ankle pitch: heel-strike dorsiflexion (+) & toe-off plantarflexion (-)
			foot_l_e.x = clampf(s * 0.34 - c * 0.18, -0.38, 0.36) * amp
			foot_r_e.x = clampf(-s * 0.34 + c * 0.18, -0.38, 0.36) * amp

			# Counter-swinging arms (or carrying rifle across chest if armed!)
			var active_prop_name: String = str(rig.get("active_prop", "none"))
			var has_rifle: bool = (active_prop_name == "rifle")
			var has_tray: bool = (active_prop_name == "fish_tray")
			if has_rifle:
				# Pose B — Vietnamese Army Patrol / March Diagonal Across-Chest Rifle Carry (FK verified +53 deg!)
				var bob := s * 0.04 * amp
				arm_r_e = Vector3(0.22 + bob, 0.0, 0.08)
				fore_r_e = Vector3(1.32, 0.0, 0.14)
				hand_r_e = Vector3(-0.06, -0.72, 0.0)
				arm_l_e = Vector3(0.80 + bob, 0.0, -0.20)
				fore_l_e = Vector3(1.50, 0.0, -0.35)
				hand_l_e = Vector3.ZERO
			elif has_tray:
				# Two-handed seafood tray carry steady in front of waist!
				arm_l_e = Vector3(0.32, 0.0, 0.08)
				fore_l_e = Vector3(1.22, 0.0, -0.14)
				hand_l_e = Vector3(0.18, 0.0, 0.0)
				arm_r_e = Vector3(0.32, 0.0, -0.08)
				fore_r_e = Vector3(1.22, 0.0, 0.14)
				hand_r_e = Vector3(0.18, 0.0, 0.0)
			else:
				arm_l_e = Vector3(-s * swing_arm + (0.12 if is_run else 0.02), 0.0, 0.06)
				arm_r_e = Vector3( s * swing_arm + (0.12 if is_run else 0.02), 0.0, -0.06)
				fore_l_e = Vector3((1.15 if is_run else 0.28) + maxf(0.0, -s) * (0.45 if is_run else 0.26) * amp, 0.0, 0.0)
				fore_r_e = Vector3((1.15 if is_run else 0.28) + maxf(0.0,  s) * (0.45 if is_run else 0.26) * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.14 * amp, 0.0, 0.06)
				hand_r_e = Vector3( s * 0.14 * amp, 0.0, -0.06)

		"jump", "fall":
			# Athletic airborne pose for PlayerCommander TPP!
			var is_fall := (activity == "fall")
			hips_off.y = 0.06 if not is_fall else 0.02
			spine_e.x = 0.12 if not is_fall else 0.18
			arm_l_e = Vector3(0.85 if is_fall else 1.25, 0.0, 0.42)
			fore_l_e = Vector3(0.85, 0.0, 0.0)
			hand_l_e = Vector3(-0.20, 0.0, 0.0)
			arm_r_e = Vector3(0.75 if is_fall else 1.15, 0.0, -0.42)
			fore_r_e = Vector3(0.85, 0.0, 0.0)
			hand_r_e = Vector3(-0.20, 0.0, 0.0)
			thigh_l_e = Vector3(0.62, 0.0, 0.04)
			shin_l_e = Vector3(-1.05, 0.0, 0.0)
			foot_l_e = Vector3(-0.28, 0.0, 0.0)
			thigh_r_e = Vector3(0.28, 0.0, -0.04)
			shin_r_e = Vector3(-0.62, 0.0, 0.0)
			foot_r_e = Vector3(-0.22, 0.0, 0.0)

		"swim_tread":
			# Upright relaxed water treading: horizontal sculling arms + gentle submerged flutter/bicycle kick
			var scull := sin(t * 2.6)
			var scull_c := cos(t * 2.6)
			var kick := sin(t * 3.8)
			hips_off = Vector3(0.0, sin(t * 2.0) * 0.045, 0.0)
			hips_e = Vector3(-0.18, 0.0, scull * 0.035)
			spine_e = Vector3(0.06 + breath * 0.015, 0.0, 0.0)
			chest_e = Vector3(0.04, scull * 0.04, 0.0)
			neck_e = Vector3(0.08, 0.0, 0.0)
			head_e = Vector3(0.10, sin(t * 0.7) * 0.10, 0.0)
			arm_l_e = Vector3(0.68 + scull * 0.22, 0.0, 0.76 + scull_c * 0.28)
			fore_l_e = Vector3(0.64 + scull_c * 0.18, 0.0, -0.34)
			hand_l_e = Vector3(0.22, 0.0, scull * 0.25)
			arm_r_e = Vector3(0.68 - scull * 0.22, 0.0, -0.76 - scull_c * 0.28)
			fore_r_e = Vector3(0.64 - scull_c * 0.18, 0.0, 0.34)
			hand_r_e = Vector3(0.22, 0.0, -scull * 0.25)
			thigh_l_e = Vector3(0.32 + kick * 0.34, 0.0, 0.08)
			shin_l_e = Vector3(-0.62 - maxf(0.0, kick) * 0.36, 0.0, 0.0)
			foot_l_e = Vector3(-0.48, 0.0, 0.0)
			thigh_r_e = Vector3(0.32 - kick * 0.34, 0.0, -0.08)
			shin_r_e = Vector3(-0.62 - maxf(0.0, -kick) * 0.36, 0.0, 0.0)
			foot_r_e = Vector3(-0.48, 0.0, 0.0)

		"swim_stroke":
			# Prone freestyle crawl parallel to ocean surface (negative hips_e.x = face-down toward -Z!)
			# Lifted hips_off.y keeps chest skimming waterline & head cleanly above wave crests!
			var sp := clampf(move_ratio, 0.45, 1.15)
			var roll_b := sin(t) * 0.22 * sp
			var kick_f := sin(t * 2.5)
			hips_off = Vector3(0.0, 0.28 + sin(t * 2.0) * 0.025, 0.0)
			hips_e = Vector3(-1.24, 0.0, roll_b)
			spine_e = Vector3(0.08, 0.0, -roll_b * 0.25)
			chest_e = Vector3(0.06, sin(t) * 0.10, -roll_b * 0.20)
			neck_e = Vector3(0.24, 0.0, 0.0)
			head_e = Vector3(0.56, sin(t * 0.5) * 0.14, 0.0)
			# Alternating 360-deg freestyle arm cycle (Left phase = t, Right phase = t + PI)
			var sl := sin(t)
			var cl := cos(t)
			var sr := -sl
			var cr := -cl
			arm_l_e = Vector3(1.58 + sl * 1.32, 0.0, 0.26 + maxf(0.0, cl) * 0.46)
			fore_l_e = Vector3(0.35 + maxf(0.0, -cl) * 0.72 + maxf(0.0, cl) * 0.38, 0.0, -0.14)
			hand_l_e = Vector3(0.18, 0.0, 0.0)
			arm_r_e = Vector3(1.58 + sr * 1.32, 0.0, -0.26 - maxf(0.0, cr) * 0.46)
			fore_r_e = Vector3(0.35 + maxf(0.0, -cr) * 0.72 + maxf(0.0, cr) * 0.38, 0.0, 0.14)
			hand_r_e = Vector3(0.18, 0.0, 0.0)
			# Fast flutter kicks with pointed swimmer toes
			thigh_l_e = Vector3(-0.14 + kick_f * 0.28 * sp, 0.0, 0.05)
			shin_l_e = Vector3(-0.26 - maxf(0.0, -kick_f) * 0.28 * sp, 0.0, 0.0)
			foot_l_e = Vector3(-0.56, 0.0, 0.0)
			thigh_r_e = Vector3(-0.14 - kick_f * 0.28 * sp, 0.0, -0.05)
			shin_r_e = Vector3(-0.26 - maxf(0.0, kick_f) * 0.28 * sp, 0.0, 0.0)
			foot_r_e = Vector3(-0.56, 0.0, 0.0)

		"salute":
			# EXACT Python-FK Verified Vietnamese Naval Salute:
			# Right elbow crisp out at 45 deg, fingertips touching right temple / cap visor, rifle auto-slung to back!
			spine_e = Vector3(-0.02 + breath * 0.008, 0.0, 0.0)
			chest_e = Vector3(-0.02 + breath * 0.012, 0.0, 0.0)
			arm_r_e = Vector3(1.90, 0.80, -0.10)
			fore_r_e = Vector3(2.20, 0.0, 0.40)
			hand_r_e = Vector3(0.02, 0.0, 0.02)
			# Left arm crisp straight down at attention
			arm_l_e = Vector3(0.02, 0.0, 0.03)
			fore_l_e = Vector3(0.06, 0.0, 0.0)
			hand_l_e = Vector3(0.0, 0.0, 0.0)

		"wave":
			var wv := sin(t * 7.2)
			spine_e = Vector3(0.0, 0.0, wv * 0.04)
			arm_r_e = Vector3(2.38, 0.12, -0.48 + wv * 0.14)
			fore_r_e = Vector3(0.32, 0.0, 0.34 + wv * 0.24)
			hand_r_e = Vector3(0.0, 0.0, wv * 0.32)
			arm_l_e = Vector3(0.08, 0.0, 0.08)
			fore_l_e = Vector3(0.24, 0.0, 0.0)
			head_e = Vector3(-0.04, sin(t * 2.2) * 0.08, wv * 0.05)

		"sit_chair":
			# Exact dynamic seat-grounded sit: buttocks/thighs flush on seat_height, feet natural on floor!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(0.04 + breath * 0.012, 0.0, 0.0)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			arm_l_e = Vector3(0.38, 0.0, 0.08)
			fore_l_e = Vector3(0.86, 0.0, -0.18)
			hand_l_e = Vector3(0.14, 0.0, 0.0)
			arm_r_e = Vector3(0.38, 0.0, -0.08)
			fore_r_e = Vector3(0.86, 0.0, 0.18)
			hand_r_e = Vector3(0.14, 0.0, 0.0)
			head_e = Vector3(0.04, sin(t * 0.8) * 0.12, 0.0)

		"sit_talk":
			# Seated lively conversation (keeps character seated cleanly on chair — NEVER stands up inside furniture!)
			var sg1 := sin(t * 2.9)
			var sg2 := sin(t * 2.1 + 0.9)
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(0.05 + breath * 0.012, sg2 * 0.045, 0.0)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.05)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.05)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			arm_r_e = Vector3(0.46 + maxf(0.0, sg1) * 0.28, 0.0, -0.12 - sg1 * 0.06)
			fore_r_e = Vector3(0.94 + sg1 * 0.24, 0.0, 0.18)
			hand_r_e = Vector3(sg1 * 0.20, 0.0, -sg1 * 0.14)
			arm_l_e = Vector3(0.36 + maxf(0.0, -sg2) * 0.18, 0.0, 0.10)
			fore_l_e = Vector3(0.82 - sg2 * 0.14, 0.0, -0.16)
			hand_l_e = Vector3(-sg2 * 0.12, 0.0, 0.08)
			neck_e = Vector3(sin(t * 2.4) * 0.04, sg2 * 0.05, 0.0)
			head_e = Vector3(sin(t * 2.4) * 0.06, sg2 * 0.09, sg1 * 0.03)

		"steer_wheel":
			# Commander seated naturally in UAZ-469 Jeep gripping steering wheel!
			hips_off = Vector3(0.0, seat_drop + 0.02, 0.0)
			spine_e = Vector3(0.08 + breath * 0.01, 0.0, 0.0)
			thigh_l_e = Vector3(1.42, 0.0, 0.06)
			thigh_r_e = Vector3(1.42, 0.0, -0.06)
			shin_l_e = Vector3(-1.26, 0.0, 0.0)
			shin_r_e = Vector3(-1.26, 0.0, 0.0)
			foot_l_e = Vector3(-0.14, 0.0, 0.0)
			foot_r_e = Vector3(-0.18, 0.0, 0.0)
			var st_c := clampf(steer_angle, -0.65, 0.65)
			arm_l_e = Vector3(0.92 - st_c * 0.25, 0.0, 0.12)
			fore_l_e = Vector3(0.64, 0.0, -0.22)
			hand_l_e = Vector3(0.10, 0.0, 0.0)
			arm_r_e = Vector3(0.92 + st_c * 0.25, 0.0, -0.12)
			fore_r_e = Vector3(0.64, 0.0, 0.22)
			hand_r_e = Vector3(0.10, 0.0, 0.0)
			head_e = Vector3(0.0, st_c * 0.24, 0.0)

		"drink_tea":
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			var sip := clampf(sin(t * 0.85) * 1.35 - 0.15, 0.0, 1.0)
			arm_r_e = Vector3(lerpf(0.42, 0.96, sip), 0.0, -0.14)
			fore_r_e = Vector3(lerpf(0.92, 1.88, sip), 0.0, 0.28)
			hand_r_e = Vector3(lerpf(0.12, -0.35, sip), 0.0, 0.0)
			arm_l_e = Vector3(0.36, 0.0, 0.08)
			fore_l_e = Vector3(0.84, 0.0, -0.16)
			head_e = Vector3(lerpf(0.05, -0.06, sip), sin(t * 0.6) * 0.10, 0.0)

		"type_radar", "type_console":
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(0.11, 0.0, 0.0)
			var tap := sin(t * 8.5) * 0.07
			arm_l_e = Vector3(0.70 + tap, 0.0, 0.08)
			fore_l_e = Vector3(0.95 - tap * 1.4, 0.0, -0.18)
			hand_l_e = Vector3(0.24 + tap * 2.0, 0.0, 0.0)
			arm_r_e = Vector3(0.70 - tap, 0.0, -0.08)
			fore_r_e = Vector3(0.95 + tap * 1.4, 0.0, 0.18)
			hand_r_e = Vector3(0.24 - tap * 2.0, 0.0, 0.0)
			neck_e = Vector3(-0.04, sin(t * 1.1) * 0.08, 0.0)
			head_e = Vector3(0.04, sin(t * 1.1) * 0.12, 0.0)

		"read_book":
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(0.12, 0.0, 0.0)
			arm_l_e = Vector3(0.56, 0.0, 0.12)
			fore_l_e = Vector3(1.18, 0.0, -0.26)
			hand_l_e = Vector3(0.22, 0.0, 0.0)
			arm_r_e = Vector3(0.56, 0.0, -0.12)
			fore_r_e = Vector3(1.18, 0.0, 0.26)
			hand_r_e = Vector3(0.22, 0.0, 0.0)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.22, sin(t * 0.7) * 0.07, 0.0)

		"study_class":
			# Primary school student seated neatly at desk writing in notebook!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(0.14, 0.0, 0.0)
			var scrib := sin(t * 5.8) * 0.08
			arm_l_e = Vector3(0.62, 0.0, 0.10)
			fore_l_e = Vector3(1.06, 0.0, -0.28)
			hand_l_e = Vector3(0.16, 0.0, 0.0)
			arm_r_e = Vector3(0.66 + scrib * 0.5, 0.0, -0.08)
			fore_r_e = Vector3(1.12, 0.0, 0.22 + scrib)
			hand_r_e = Vector3(0.28 + scrib * 1.4, 0.0, scrib)
			neck_e = Vector3(-0.12, 0.0, 0.0)
			head_e = Vector3(-0.18, sin(t * 0.85) * 0.08, 0.04)

		"eat_meal":
			# Seated at Vietnamese family dining table lifting rice/chopsticks!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(0.08, 0.0, 0.0)
			var bite := clampf(sin(t * 1.65) * 1.2, 0.0, 1.0)
			arm_l_e = Vector3(0.56, 0.0, 0.12)
			fore_l_e = Vector3(1.15, 0.0, -0.26)
			hand_l_e = Vector3(0.18, 0.0, 0.0)
			arm_r_e = Vector3(lerpf(0.54, 0.92, bite), 0.0, -0.10)
			fore_r_e = Vector3(lerpf(1.04, 1.82, bite), 0.0, 0.26)
			hand_r_e = Vector3(lerpf(0.18, -0.25, bite), 0.0, 0.0)
			head_e = Vector3(lerpf(-0.14, -0.02, bite), sin(t * 0.7) * 0.10, 0.0)

		"sleep_lie":
			# Cleanly aligned ON mattress top (ActivitySlot.y = mattress top Y!):
			# Lying relaxed on back (-PI*0.5 pitch), head resting on pillow, chest rising softly!
			hips_off = Vector3(0.0, (-hips_rest_y + 0.13 * rig_scale) * inv_scale, 0.0)
			hips_e = Vector3(-PI * 0.5, 0.0, 0.0)
			spine_e = Vector3(breath * 0.015, 0.0, 0.0)
			chest_e = Vector3(breath * 0.025, 0.0, 0.0)
			head_e = Vector3(-0.08, 0.16, 0.06)
			arm_l_e = Vector3(0.06, 0.0, 0.16)
			fore_l_e = Vector3(0.28, 0.0, -0.18)
			arm_r_e = Vector3(0.12, 0.0, -0.20)
			fore_r_e = Vector3(0.36, 0.0, 0.22)
			thigh_l_e = Vector3(0.08, 0.0, 0.04)
			shin_l_e = Vector3(-0.16, 0.0, 0.0)
			foot_l_e = Vector3(-0.22, 0.0, 0.0)
			thigh_r_e = Vector3(0.05, 0.0, -0.04)
			shin_r_e = Vector3(-0.10, 0.0, 0.0)
			foot_r_e = Vector3(-0.22, 0.0, 0.0)

		"play_guitar":
			# Guitar is mounted to ChestAttach! Left hand frets the neck, ONLY right wrist/forearm strums!
			var strum := sin(t * 8.2)
			var chord := sin(t * 1.4)
			spine_e = Vector3(0.05, sin(t * 1.5) * 0.05, sin(t * 1.5) * 0.04)
			chest_e = Vector3(0.02, 0.04, 0.0)
			# Left hand gripping fretboard on the left side (-X)
			arm_l_e = Vector3(0.62 + chord * 0.08, 0.0, 0.12)
			fore_l_e = Vector3(1.22 + chord * 0.12, 0.0, -0.18)
			hand_l_e = Vector3(-0.22, 0.0, 0.18)
			# Right upper arm resting over guitar bout; forearm & wrist strumming cleanly!
			arm_r_e = Vector3(0.42, 0.0, -0.22)
			fore_r_e = Vector3(1.16 + strum * 0.14, 0.0, 0.56)
			hand_r_e = Vector3(strum * 0.34, 0.0, strum * 0.18)
			head_e = Vector3(-0.10 - absf(sin(t * 2.1)) * 0.05, -0.12, sin(t * 1.5) * 0.07)

		"meditate_pray":
			# Serene standing prayer at Chùa Trường Sa Lớn (EXACT FK palms clasped in front of chest!)
			spine_e = Vector3(0.04 + breath * 0.015, 0.0, 0.0)
			chest_e = Vector3(0.02 + breath * 0.02, 0.0, 0.0)
			neck_e = Vector3(-0.04, 0.0, 0.0)
			head_e = Vector3(-0.06 + breath * 0.015, 0.0, 0.0)
			arm_l_e = Vector3(0.30, 0.0, 0.10)
			fore_l_e = Vector3(2.05, 0.0, -0.72)
			hand_l_e = Vector3(0.15, 0.0, -0.22)
			arm_r_e = Vector3(0.30, 0.0, -0.10)
			fore_r_e = Vector3(2.05, 0.0, 0.72)
			hand_r_e = Vector3(0.15, 0.0, 0.22)

		"cook_stir":
			# Standing at stove looking DOWN at steaming pot while stirring!
			var stir_x := sin(t * 4.4)
			var stir_z := cos(t * 4.4)
			spine_e = Vector3(0.08, stir_x * 0.04, 0.0)
			arm_l_e = Vector3(0.55, 0.0, 0.06)
			fore_l_e = Vector3(0.92, 0.0, -0.16)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(0.68 + stir_z * 0.12, 0.0, -0.14 + stir_x * 0.10)
			fore_r_e = Vector3(0.88 + stir_z * 0.14, 0.0, 0.18 + stir_x * 0.16)
			hand_r_e = Vector3(0.24 + stir_z * 0.22, 0.0, stir_x * 0.24)
			neck_e = Vector3(-0.10, 0.0, 0.0)
			head_e = Vector3(-0.18, stir_x * 0.05, 0.0)

		"sort_fish":
			# Leaning slightly over seafood crate sorting fresh ocean catch with both hands!
			var sf := sin(t * 3.6)
			spine_e = Vector3(0.18, sf * 0.06, 0.0)
			thigh_l_e = Vector3(0.12, 0.0, 0.04)
			shin_l_e = Vector3(-0.18, 0.0, 0.0)
			thigh_r_e = Vector3(0.12, 0.0, -0.04)
			shin_r_e = Vector3(-0.18, 0.0, 0.0)
			arm_l_e = Vector3(0.76 + sf * 0.16, 0.0, 0.10)
			fore_l_e = Vector3(0.66 - sf * 0.18, 0.0, -0.22)
			hand_l_e = Vector3(0.24, 0.0, 0.0)
			arm_r_e = Vector3(0.76 - sf * 0.16, 0.0, -0.10)
			fore_r_e = Vector3(0.66 + sf * 0.18, 0.0, 0.22)
			hand_r_e = Vector3(0.24, 0.0, 0.0)
			head_e = Vector3(-0.24, sf * 0.10, 0.0)

		"sort_mail":
			# Postal clerk stamping & sorting letters/parcels from mainland!
			var stmp := maxf(0.0, sin(t * 4.2))
			spine_e = Vector3(0.08, 0.0, 0.0)
			arm_l_e = Vector3(0.56, 0.0, 0.10)
			fore_l_e = Vector3(1.04, 0.0, -0.24)
			hand_l_e = Vector3(0.16, 0.0, 0.0)
			arm_r_e = Vector3(0.62 + stmp * 0.28, 0.0, -0.08)
			fore_r_e = Vector3(1.18 - stmp * 0.45, 0.0, 0.16)
			hand_r_e = Vector3(0.22 + stmp * 0.30, 0.0, 0.0)
			head_e = Vector3(-0.18, sin(t * 1.1) * 0.09, 0.0)

		"water_garden":
			var pour := sin(t * 2.2)
			spine_e = Vector3(0.18, pour * 0.12, 0.0)
			arm_r_e = Vector3(0.84 + pour * 0.14, 0.0, -0.10)
			fore_r_e = Vector3(0.42, 0.0, 0.0)
			hand_r_e = Vector3(0.32 + pour * 0.22, 0.0, 0.0)
			arm_l_e = Vector3(0.18, 0.0, 0.12)
			fore_l_e = Vector3(0.36, 0.0, 0.0)
			head_e = Vector3(-0.20, pour * 0.12, 0.0)

		"repair_weld":
			var work := sin(t * 5.8)
			hips_off = Vector3(0.0, -0.12, 0.0)
			spine_e = Vector3(0.24, 0.0, 0.0)
			thigh_l_e = Vector3(0.40, 0.0, 0.05)
			shin_l_e = Vector3(-0.62, 0.0, 0.0)
			foot_l_e = Vector3(0.22, 0.0, 0.0)
			thigh_r_e = Vector3(0.22, 0.0, -0.05)
			shin_r_e = Vector3(-0.34, 0.0, 0.0)
			foot_r_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(0.95 + work * 0.18, 0.0, -0.14)
			fore_r_e = Vector3(0.88 - work * 0.24, 0.0, 0.14)
			hand_r_e = Vector3(work * 0.32, 0.0, 0.0)
			arm_l_e = Vector3(0.68, 0.0, 0.12)
			fore_l_e = Vector3(0.74, 0.0, -0.18)
			head_e = Vector3(-0.22, work * 0.06, 0.0)

		"examine_med":
			var ex := sin(t * 1.9)
			spine_e = Vector3(0.06, 0.0, 0.0)
			arm_l_e = Vector3(0.54, 0.0, 0.10)
			fore_l_e = Vector3(1.12, 0.0, -0.22)
			arm_r_e = Vector3(0.64 + ex * 0.16, 0.0, -0.10)
			fore_r_e = Vector3(0.92 + ex * 0.12, 0.0, 0.18)
			hand_r_e = Vector3(0.18 + ex * 0.14, 0.0, 0.0)
			head_e = Vector3(-0.10, ex * 0.12, 0.0)

		"pull_up", "pull_up_high":
			# Exact FK-locked Military Pull-Up: palms fixed symmetrically at (+/-0.22m, bar_h, 0.0) with 0mm vertical drift!
			var bar_h: float = seat_height if seat_height > 1.2 else (2.30 if activity == "pull_up_high" else 2.10)
			var raw_p := 0.5 - 0.5 * cos(t * 2.1)
			var rep := raw_p * raw_p * (3.0 - 2.0 * raw_p)
			spine_e = Vector3(-0.02 - rep * 0.04, 0.0, 0.0)
			chest_e = Vector3(-0.02 - rep * 0.04, 0.0, 0.0)
			var arm_x := 3.04 - rep * 2.12
			var arm_z := -0.045 - rep * 0.56
			var fore_x := 0.14 + rep * 2.14
			var fore_z := 0.31 * sin(rep * PI) + 0.025 * rep
			arm_r_e = Vector3(arm_x, 0.0, arm_z)
			fore_r_e = Vector3(fore_x, 0.0, fore_z)
			hand_r_e = Vector3(0.35, 0.0, 0.0)
			arm_l_e = Vector3(arm_x, 0.0, -arm_z)
			fore_l_e = Vector3(fore_x, 0.0, -fore_z)
			hand_l_e = Vector3(0.35, 0.0, 0.0)
			var palm_pos_pu := _compute_right_palm_fk(rest_positions, rest_rots, hips_e, spine_e, chest_e, arm_r_e, fore_r_e, hand_r_e)
			hips_off = Vector3(0.0, bar_h * inv_scale - palm_pos_pu.y, -palm_pos_pu.z)
			# Knees tucked neatly behind & clear of sand pit!
			thigh_l_e = Vector3(-0.14, 0.0, 0.05)
			shin_l_e = Vector3(-1.42, 0.0, 0.0)
			foot_l_e = Vector3(-0.28, 0.0, 0.0)
			thigh_r_e = Vector3(-0.14, 0.0, -0.05)
			shin_r_e = Vector3(-1.42, 0.0, 0.0)
			foot_r_e = Vector3(-0.28, 0.0, 0.0)
			head_e = Vector3(-0.14 + rep * 0.10, 0.0, 0.0)

		"parallel_dips":
			# Exact FK-locked Military Parallel Bar Dips: palms fixed at (+/-0.28m, bar_h=1.38m, 0.0) with 0mm vertical drift!
			var dip_bar_h: float = seat_height if seat_height > 0.9 else 1.38
			var raw_d := 0.5 - 0.5 * cos(t * 2.2)
			var rep_d := raw_d * raw_d * (3.0 - 2.0 * raw_d)
			spine_e = Vector3(0.08 + rep_d * 0.14, 0.0, 0.0)
			chest_e = Vector3(0.04 + rep_d * 0.08, 0.0, 0.0)
			var d_arm_x := -0.04 - rep_d * 1.66
			var d_arm_z := -0.155 - rep_d * 0.20
			var d_fore_x := 0.08 + rep_d * 1.76
			var d_fore_z := 0.01 + 0.085 * sin(rep_d * PI) - 0.070 * rep_d
			arm_r_e = Vector3(d_arm_x, 0.0, d_arm_z)
			fore_r_e = Vector3(d_fore_x, 0.0, d_fore_z)
			hand_r_e = Vector3(-0.30, 0.0, 0.0)
			arm_l_e = Vector3(d_arm_x, 0.0, -d_arm_z)
			fore_l_e = Vector3(d_fore_x, 0.0, -d_fore_z)
			hand_l_e = Vector3(-0.30, 0.0, 0.0)
			var palm_pos_dip := _compute_right_palm_fk(rest_positions, rest_rots, hips_e, spine_e, chest_e, arm_r_e, fore_r_e, hand_r_e)
			hips_off = Vector3(0.0, dip_bar_h * inv_scale - palm_pos_dip.y, -palm_pos_dip.z)
			# Legs suspended & neatly folded behind above sand!
			thigh_l_e = Vector3(-0.12, 0.0, 0.04)
			shin_l_e = Vector3(-1.40, 0.0, 0.0)
			foot_l_e = Vector3(-0.26, 0.0, 0.0)
			thigh_r_e = Vector3(-0.12, 0.0, -0.04)
			shin_r_e = Vector3(-1.40, 0.0, 0.0)
			foot_r_e = Vector3(-0.26, 0.0, 0.0)
			head_e = Vector3(-0.10 - rep_d * 0.08, 0.0, 0.0)

		"pushup":
			# Exact FK-locked face-down military pushup: palms planted flat at Y=0.03m on sand, toes grounded!
			var raw_pu := 0.5 - 0.5 * cos(t * 2.4)
			var rep_pu := raw_pu * raw_pu * (3.0 - 2.0 * raw_pu)
			hips_e = Vector3(-1.26 - rep_pu * 0.22, 0.0, 0.0)
			spine_e = Vector3(0.04, 0.0, 0.0)
			chest_e = Vector3(0.02, 0.0, 0.0)
			var p_arm_x := 1.30 - rep_pu * 1.12
			var p_arm_z := -0.18 - rep_pu * 0.44
			var p_fore_x := 0.14 + rep_pu * 1.46
			var p_fore_z := 0.14 + rep_pu * 0.36
			arm_r_e = Vector3(p_arm_x, 0.0, p_arm_z)
			fore_r_e = Vector3(p_fore_x, 0.0, p_fore_z)
			hand_r_e = Vector3(-1.15, 0.0, 0.0)
			arm_l_e = Vector3(p_arm_x, 0.0, -p_arm_z)
			fore_l_e = Vector3(p_fore_x, 0.0, -p_fore_z)
			hand_l_e = Vector3(-1.15, 0.0, 0.0)
			var palm_pu := _compute_right_palm_fk(rest_positions, rest_rots, hips_e, spine_e, chest_e, arm_r_e, fore_r_e, hand_r_e)
			hips_off = Vector3(0.0, 0.03 * inv_scale - palm_pu.y, -0.45 - palm_pu.z)
			thigh_l_e = Vector3(0.0, 0.0, 0.04)
			thigh_r_e = Vector3(0.0, 0.0, -0.04)
			foot_l_e = Vector3(0.10, 0.0, 0.0)
			foot_r_e = Vector3(0.10, 0.0, 0.0)
			head_e = Vector3(0.45, 0.0, 0.0)

		"climb_obstacle":
			var cl := sin(t * 4.5)
			hips_off = Vector3(0.0, 0.05 + absf(cl) * 0.14, 0.0)
			spine_e = Vector3(0.18, 0.0, 0.0)
			arm_l_e = Vector3(1.68 + cl * 0.42, 0.0, 0.16)
			fore_l_e = Vector3(0.68 - cl * 0.24, 0.0, 0.0)
			arm_r_e = Vector3(1.68 - cl * 0.42, 0.0, -0.16)
			fore_r_e = Vector3(0.68 + cl * 0.24, 0.0, 0.0)
			thigh_l_e = Vector3(0.72 - cl * 0.48, 0.0, 0.0)
			shin_l_e = Vector3(-0.98 + cl * 0.34, 0.0, 0.0)
			foot_l_e = Vector3(0.20, 0.0, 0.0)
			thigh_r_e = Vector3(0.72 + cl * 0.48, 0.0, 0.0)
			shin_r_e = Vector3(-0.98 - cl * 0.34, 0.0, 0.0)
			foot_r_e = Vector3(0.20, 0.0, 0.0)

		"volleyball_play":
			# Athletic crouched ready stance + explosive synchronized jump & overhead spike on jump_t!
			var ready := sin(t * 3.4) * 0.04
			if jump_t > 0.001:
				var arc := sin(clampf(jump_t, 0.0, 1.0) * PI)
				hips_off.y = arc * 0.56
				spine_e.x = -arc * 0.14
				# Right arm swings powerfully overhead to spike, left arm balances!
				var spike_swing := sin(clampf(jump_t, 0.0, 1.0) * PI * 1.35)
				arm_r_e = Vector3(2.45 - maxf(0.0, jump_t - 0.52) * 2.2, 0.0, -0.24)
				fore_r_e = Vector3(0.35 + (1.0 - spike_swing) * 0.45, 0.0, 0.0)
				hand_r_e = Vector3(0.35 * spike_swing, 0.0, 0.0)
				arm_l_e = Vector3(1.65 * arc, 0.0, 0.32)
				fore_l_e = Vector3(0.45, 0.0, 0.0)
				thigh_l_e = Vector3(0.28 * arc, 0.0, 0.05)
				shin_l_e = Vector3(-0.68 * arc, 0.0, 0.0)
				foot_l_e = Vector3(-0.35 * arc, 0.0, 0.0)
				thigh_r_e = Vector3(0.22 * arc, 0.0, -0.05)
				shin_r_e = Vector3(-0.56 * arc, 0.0, 0.0)
				foot_r_e = Vector3(-0.35 * arc, 0.0, 0.0)
				head_e.x = -0.26 * arc
			else:
				hips_off.y = -0.10 + ready * 0.5
				spine_e.x = 0.22
				thigh_l_e = Vector3(0.38, 0.0, 0.08)
				shin_l_e = Vector3(-0.62, 0.0, 0.0)
				foot_l_e = Vector3(0.24, 0.0, 0.0)
				thigh_r_e = Vector3(0.38, 0.0, -0.08)
				shin_r_e = Vector3(-0.62, 0.0, 0.0)
				foot_r_e = Vector3(0.24, 0.0, 0.0)
				arm_l_e = Vector3(0.76 + ready, 0.0, 0.24)
				fore_l_e = Vector3(0.64, 0.0, -0.28)
				arm_r_e = Vector3(0.76 - ready, 0.0, -0.24)
				fore_r_e = Vector3(0.64, 0.0, 0.28)
				head_e = Vector3(-0.16, sin(t * 2.0) * 0.14, 0.0)

		"talk_pair", "patrol_talk":
			# Natural asymmetric Vietnamese conversation gestures + expressive nodding!
			var g1 := sin(t * 3.1)
			var g2 := sin(t * 2.2 + 1.1)
			hips_off.x = slow_sway * 0.015
			spine_e = Vector3(0.03, g2 * 0.05, slow_sway * 0.02)
			arm_r_e = Vector3(0.46 + maxf(0.0, g1) * 0.34, 0.0, -0.14 - g1 * 0.08)
			fore_r_e = Vector3(0.95 + g1 * 0.28, 0.0, 0.18)
			hand_r_e = Vector3(g1 * 0.24, 0.0, -g1 * 0.18)
			arm_l_e = Vector3(0.28 + maxf(0.0, -g2) * 0.22, 0.0, 0.10)
			fore_l_e = Vector3(0.72 - g2 * 0.18, 0.0, -0.16)
			hand_l_e = Vector3(-g2 * 0.16, 0.0, 0.12)
			neck_e = Vector3(sin(t * 2.6) * 0.05, g2 * 0.06, 0.0)
			head_e = Vector3(sin(t * 2.6) * 0.08, g2 * 0.10, g1 * 0.04)

		"watch_sky":
			# Hand raised shading forehead/brow against tropical glare while gazing skyward!
			var visor_bob := sin(t * 1.8) * 0.025
			hips_off = Vector3(slow_sway * 0.010, breath * 0.005, 0.0)
			spine_e = Vector3(0.03 + breath * 0.014, 0.0, slow_sway * 0.012)
			chest_e = Vector3(0.04 + breath * 0.018, -0.04, 0.0)
			neck_e = Vector3(0.04, 0.0, 0.0)
			head_e = Vector3(0.06 + breath * 0.012, sin(t * 0.65) * 0.05, 0.0)
			arm_r_e = Vector3(1.76 + visor_bob, 0.34, -0.32)
			fore_r_e = Vector3(1.82 - visor_bob * 0.5, 0.0, 0.58)
			hand_r_e = Vector3(-0.18, 0.0, 0.16)
			arm_l_e = Vector3(0.06 + breath * 0.02, 0.0, 0.08)
			fore_l_e = Vector3(0.24, 0.0, -0.06)
			hand_l_e = Vector3(0.04, 0.0, 0.04)
			thigh_l_e = Vector3(0.02, 0.0, 0.03)
			thigh_r_e = Vector3(-0.02, 0.0, -0.03)

		"point_sky":
			# Right arm extended cleanly upward/forward pointing at sky target, left hand relaxed on hip/side!
			var pt_bob := sin(t * 2.8) * 0.035
			hips_off = Vector3(slow_sway * 0.010, breath * 0.005, 0.0)
			spine_e = Vector3(0.03 + breath * 0.014, -0.05, slow_sway * 0.012)
			chest_e = Vector3(0.04 + breath * 0.018, -0.07, 0.0)
			neck_e = Vector3(0.05, 0.04, 0.0)
			head_e = Vector3(0.08 + breath * 0.012, 0.06 + sin(t * 0.9) * 0.04, 0.0)
			arm_r_e = Vector3(2.28 + pt_bob, 0.0, -0.14)
			fore_r_e = Vector3(0.14 - pt_bob * 0.4, 0.0, 0.05)
			hand_r_e = Vector3(-0.06, 0.0, 0.0)
			arm_l_e = Vector3(-0.14, 0.0, 0.38)
			fore_l_e = Vector3(0.74, 0.0, -0.52)
			hand_l_e = Vector3(0.06, 0.0, -0.10)
			thigh_l_e = Vector3(0.03, 0.0, 0.04)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"dodge_sidestep":
			# Athletic slight crouch + brisk lateral sidestep stride with balanced arms (0mm foot sinking across all 6 rigs!)
			var stp := sin(t * 2.8)
			var dodge_drop := (thigh_len * 0.0827 + shin_len * 0.0528) * inv_scale
			hips_off = Vector3(stp * 0.035, -dodge_drop + absf(stp) * 0.012, 0.0)
			hips_e = Vector3(0.0, stp * 0.08, -stp * 0.04)
			spine_e = Vector3(-0.16, stp * 0.06, -stp * 0.04)
			chest_e = Vector3(-0.06 + breath * 0.014, -stp * 0.08, 0.0)
			neck_e = Vector3(0.10, 0.0, 0.0)
			head_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(0.42 + stp * 0.22, 0.0, -0.38)
			fore_r_e = Vector3(0.95 - stp * 0.12, 0.0, 0.18)
			hand_r_e = Vector3(-0.10, 0.0, 0.0)
			arm_l_e = Vector3(0.42 - stp * 0.22, 0.0, 0.38)
			fore_l_e = Vector3(0.95 + stp * 0.12, 0.0, -0.18)
			hand_l_e = Vector3(-0.10, 0.0, 0.0)
			thigh_l_e = Vector3(0.36 + stp * 0.16, 0.0, 0.20 + maxf(0.0, stp) * 0.14)
			shin_l_e = Vector3(-0.62 - maxf(0.0, stp) * 0.24, 0.0, 0.0)
			foot_l_e = Vector3(0.24, 0.0, -0.08)
			thigh_r_e = Vector3(0.36 - stp * 0.16, 0.0, -0.20 - maxf(0.0, -stp) * 0.14)
			shin_r_e = Vector3(-0.62 - maxf(0.0, -stp) * 0.24, 0.0, 0.0)
			foot_r_e = Vector3(0.24, 0.0, 0.08)

		"photo_pose":
			# Military -> crisp regulation naval salute (rifle auto-slung); Civilian -> warm cheerful head tilt & raised wave/V-gesture!
			if bool(rig.get("is_military", false)):
				spine_e = Vector3(-0.02 + breath * 0.008, 0.0, 0.0)
				chest_e = Vector3(-0.02 + breath * 0.012, 0.0, 0.0)
				arm_r_e = Vector3(1.90, 0.80, -0.10)
				fore_r_e = Vector3(2.20, 0.0, 0.40)
				hand_r_e = Vector3(0.02, 0.0, 0.02)
				arm_l_e = Vector3(0.02, 0.0, 0.03)
				fore_l_e = Vector3(0.06, 0.0, 0.0)
				hand_l_e = Vector3.ZERO
			else:
				var pw := sin(t * 3.2)
				hips_off = Vector3(slow_sway * 0.012, breath * 0.005, 0.0)
				spine_e = Vector3(0.02 + breath * 0.012, 0.05, 0.03)
				chest_e = Vector3(0.02 + breath * 0.015, 0.04, 0.02)
				neck_e = Vector3(0.0, 0.02, 0.04)
				head_e = Vector3(0.03, sin(t * 1.4) * 0.05, 0.12 + sin(t * 1.8) * 0.03)
				arm_r_e = Vector3(1.35 + pw * 0.05, 0.18, -0.56 + pw * 0.06)
				fore_r_e = Vector3(1.55, 0.0, 0.18 + pw * 0.12)
				hand_r_e = Vector3(-0.18, 0.0, 0.10 + pw * 0.16)
				arm_l_e = Vector3(-0.14, 0.0, 0.36)
				fore_l_e = Vector3(0.74, 0.0, -0.50)
				hand_l_e = Vector3(0.06, 0.0, -0.10)
				thigh_l_e = Vector3(0.04, 0.0, 0.05)
				thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"check_phone":
			# Holding smartphone at chest height (+Z screen aimed directly at eyes across all 4 variants!)
			var scroll_t := sin(t * 3.8) * 0.025
			hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
			spine_e = Vector3(-0.05 + breath * 0.012, 0.0, slow_sway * 0.010)
			chest_e = Vector3(-0.04 + breath * 0.016, 0.0, 0.0)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.22 + breath * 0.012, sin(t * 0.9) * 0.04, 0.0)
			arm_r_e = Vector3(0.42 + breath * 0.015, 0.0, -0.06)
			fore_r_e = Vector3(1.46 + scroll_t * 0.5, 0.0, 0.38)
			hand_r_e = Vector3(0.12 + scroll_t, 0.0, 0.06)
			arm_l_e = Vector3(0.36, 0.0, 0.08)
			fore_l_e = Vector3(1.34 - scroll_t * 0.8, 0.0, -0.34)
			hand_l_e = Vector3(0.10 + scroll_t * 1.2, 0.0, -0.06)

		"stretch_relax":
			# Relaxed post-jog/post-work shoulder & overhead arm stretch with deep torso breathing!
			var st_p := 0.5 - 0.5 * cos(t * 1.2)
			var st_sway := sin(t * 0.85)
			hips_off = Vector3(st_sway * 0.012, breath * 0.006 + st_p * 0.010, 0.0)
			spine_e = Vector3(0.04 + st_p * 0.05, 0.0, st_sway * 0.04)
			chest_e = Vector3(0.05 + st_p * 0.06 + breath * 0.022, 0.0, st_sway * 0.03)
			neck_e = Vector3(0.04 + st_p * 0.04, 0.0, 0.0)
			head_e = Vector3(0.06 + st_p * 0.06, st_sway * 0.06, st_sway * 0.05)
			var sa_x := lerpf(2.42, 2.82, st_p)
			var sa_z := lerpf(0.42, 0.26, st_p)
			var sf_x := lerpf(0.56, 0.30, st_p)
			var sf_z := lerpf(0.24, 0.20, st_p)
			arm_r_e = Vector3(sa_x, 0.0, -sa_z)
			fore_r_e = Vector3(sf_x, 0.0, sf_z)
			hand_r_e = Vector3(-0.11, 0.0, 0.0)
			arm_l_e = Vector3(sa_x, 0.0, sa_z)
			fore_l_e = Vector3(sf_x, 0.0, -sf_z)
			hand_l_e = Vector3(-0.11, 0.0, 0.0)
			thigh_l_e = Vector3(0.02, 0.0, 0.05)
			thigh_r_e = Vector3(0.02, 0.0, -0.05)

		"shelter_huddle":
			# Hunched protective crouch, right forearm shielding brow/head & left arm bracing chest against storm/alert!
			var shiv := sin(t * 4.2)
			var huddle_drop := (thigh_len * 0.1152 + shin_len * 0.0360) * inv_scale
			hips_off = Vector3(shiv * 0.010, -huddle_drop + breath * 0.004, 0.0)
			spine_e = Vector3(-0.24, 0.0, shiv * 0.025)
			chest_e = Vector3(-0.16 + breath * 0.020, 0.0, shiv * 0.015)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.12, sin(t * 1.6) * 0.08, 0.0)
			arm_r_e = Vector3(1.86 + shiv * 0.03, 0.30, -0.36)
			fore_r_e = Vector3(1.76, 0.0, 0.46)
			hand_r_e = Vector3(0.08, 0.0, 0.10)
			arm_l_e = Vector3(0.58, 0.0, 0.16)
			fore_l_e = Vector3(1.74 + shiv * 0.03, 0.0, -0.70)
			hand_l_e = Vector3(0.14, 0.0, -0.14)
			thigh_l_e = Vector3(0.48, 0.0, 0.07)
			shin_l_e = Vector3(-0.74, 0.0, 0.0)
			foot_l_e = Vector3(0.26, 0.0, 0.0)
			thigh_r_e = Vector3(0.48, 0.0, -0.07)
			shin_r_e = Vector3(-0.74, 0.0, 0.0)
			foot_r_e = Vector3(0.26, 0.0, 0.0)

		"cheer_clap":
			# Energetic rhythmic clapping blended smoothly with joyful upward V-cheer & upbeat bounce!
			var clap_s := sin(t * 5.6)
			var clap_t := 0.5 + 0.5 * clap_s
			var cheer_mix := clampf(sin(t * 1.15) * 1.4 - 0.15, 0.0, 1.0)
			var hop := maxf(0.0, clap_s) * lerpf(0.012, 0.036, cheer_mix)
			hips_off = Vector3(sin(t * 2.8) * 0.014, hop, 0.0)
			spine_e = Vector3(lerpf(0.02, 0.05, cheer_mix), sin(t * 2.8) * 0.04, sin(t * 2.8) * 0.03)
			chest_e = Vector3(lerpf(0.03, 0.06, cheer_mix) + breath * 0.018, 0.0, 0.0)
			neck_e = Vector3(lerpf(0.02, 0.05, cheer_mix), 0.0, 0.0)
			head_e = Vector3(lerpf(0.04, 0.10, cheer_mix), sin(t * 2.4) * 0.08, sin(t * 2.8) * 0.04)
			var clap_ax := 0.66
			var clap_az := lerpf(0.28, 0.08, clap_t)
			var clap_fx := lerpf(1.34, 1.50, clap_t)
			var clap_fz := lerpf(0.22, 0.58, clap_t)
			var up_ax := 2.58 + clap_s * 0.14
			var up_az := 0.44 - clap_s * 0.06
			var up_fx := 0.42 - clap_s * 0.10
			var up_fz := 0.18
			var ca_x := lerpf(clap_ax, up_ax, cheer_mix)
			var ca_z := lerpf(clap_az, up_az, cheer_mix)
			var cf_x := lerpf(clap_fx, up_fx, cheer_mix)
			var cf_z := lerpf(clap_fz, up_fz, cheer_mix)
			var ch_x := lerpf(lerpf(0.06, 0.10, clap_t), 0.0, cheer_mix)
			var ch_z := lerpf(lerpf(0.06, 0.14, clap_t), 0.0, cheer_mix)
			arm_r_e = Vector3(ca_x, 0.0, -ca_z)
			fore_r_e = Vector3(cf_x, 0.0, cf_z)
			hand_r_e = Vector3(ch_x, 0.0, ch_z)
			arm_l_e = Vector3(ca_x, 0.0, ca_z)
			fore_l_e = Vector3(cf_x, 0.0, -cf_z)
			hand_l_e = Vector3(ch_x, 0.0, -ch_z)
			thigh_l_e = Vector3(0.03, 0.0, 0.04)
			thigh_r_e = Vector3(0.03, 0.0, -0.04)

		_:
			# Alive relaxed standing idle (or Pose A Vietnamese Army Guard Stand with rifle vertical beside right shoulder!)
			if str(rig.get("active_prop", "none")) == "rifle":
				# Pose A — Crisp Guard Attention: barrel +87 deg straight up beside right shoulder!
				hips_off = Vector3(0.0, breath * 0.003, 0.0)
				hips_e = Vector3.ZERO
				spine_e = Vector3(breath * 0.008, 0.0, 0.0)
				chest_e = Vector3(breath * 0.012, 0.0, 0.0)
				arm_r_e = Vector3(0.08, 0.0, 0.04)
				fore_r_e = Vector3(1.46, 0.0, -0.04)
				hand_r_e = Vector3(0.02, 0.0, 0.0)
				arm_l_e = Vector3(0.06, 0.0, -0.05)
				fore_l_e = Vector3(0.18, 0.0, 0.0)
				hand_l_e = Vector3.ZERO
				head_e = Vector3(breath * 0.015, sin(t * 0.45) * 0.08, 0.0)
			else:
				hips_off = Vector3(slow_sway * 0.014, breath * 0.006, 0.0)
				hips_e = Vector3(0.0, slow_sway * 0.025, slow_sway * 0.018)
				arm_l_e = Vector3(0.05 + breath * 0.02, 0.0, 0.05)
				fore_l_e = Vector3(0.18 + breath * 0.03, 0.0, 0.0)
				arm_r_e = Vector3(0.05 - breath * 0.02, 0.0, -0.05)
				fore_r_e = Vector3(0.18 + breath * 0.03, 0.0, 0.0)
				head_e = Vector3(breath * 0.02, sin(t * 0.55) * 0.14, slow_sway * 0.025)

	# Additive Multi-Target Gaze Look-At split naturally across Chest (18% yaw + skyward lean-back) + Neck + Head when awake!
	var is_bar_exercise := (activity == "pull_up" or activity == "pull_up_high" or activity == "parallel_dips")
	var is_swimming_act := (activity == "swim_tread" or activity == "swim_stroke")
	if activity != "sleep_lie" and activity != "pushup" and not is_bar_exercise and not is_swimming_act:
		var clamped_yaw := clampf(look_yaw, -0.88, 0.88)
		var clamped_pitch := clampf(look_pitch, -0.35, 0.65)
		var turn_shoulders := (
			is_seated_activity(activity)
			or activity == "idle"
			or activity == "guard_stand"
			or activity == "salute"
			or activity == "wave"
			or activity == "talk_pair"
			or activity == "patrol_talk"
			or activity == "watch_sky"
			or activity == "point_sky"
			or activity == "photo_pose"
			or activity == "cheer_clap"
		)
		if turn_shoulders:
			chest_e.y += clamped_yaw * 0.18
			neck_e.y += clamped_yaw * 0.28
			head_e.y += clamped_yaw * 0.54
		else:
			neck_e.y += clamped_yaw * 0.35
			head_e.y += clamped_yaw * 0.65
		if clamped_pitch > 0.25:
			var sky_t := (clamped_pitch - 0.25) / 0.40
			var sky_smooth := sky_t * sky_t * (3.0 - 2.0 * sky_t)
			chest_e.x += sky_smooth * 0.12
		neck_e.x += clamped_pitch * 0.35
		head_e.x += clamped_pitch * 0.65

	# V3.0 Wave 4: Natural shoulder-level right-arm umbrella grip pose (NEVER open while seated/sleeping/volleyball/bars/huddling!)
	if str(rig.get("weather_gear", "none")) == "umbrella":
		var umb_holder: Node3D = rig.get("umbrella_holder") as Node3D
		var allow_open := (not is_seated_activity(activity)) and activity != "sleep_lie" and activity != "volleyball_play" and activity != "pushup" and activity != "shelter_huddle" and not is_bar_exercise and not is_swimming_act
		if umb_holder != null and umb_holder.visible != allow_open:
			umb_holder.visible = allow_open
			var prop_h: Node3D = rig.get("prop_holder") as Node3D
			if prop_h != null:
				prop_h.visible = (not allow_open) and (not bool(rig.get("rifle_slung", false)))
		if allow_open and activity != "salute" and not (activity == "photo_pose" and bool(rig.get("is_military", false))):
			var u_sway := sin(t * 2.2) * 0.03
			arm_r_e = Vector3(0.44 + u_sway, 0.0, -0.10)
			fore_r_e = Vector3(1.12 - u_sway * 0.5, 0.0, 0.08)
			hand_r_e = Vector3(0.0, 0.0, 0.0)

	# Apply ALL 17 BONES cleanly with cached bone-index array (zero Dictionary string lookups!)
	var b_a := 1.0 if is_bar_exercise else clampf(blend_alpha, 0.02, 1.0)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.HIPS, hips_e, b_a)
	var hips_idx: int = bone_ids[BoneSlot.HIPS]
	if hips_idx >= 0:
		var base_p: Vector3 = rest_positions[BoneSlot.HIPS]
		var target_p := base_p + hips_off
		if b_a >= 0.99:
			skel.set_bone_pose_position(hips_idx, target_p)
		else:
			var cur_p := skel.get_bone_pose_position(hips_idx)
			skel.set_bone_pose_position(hips_idx, cur_p.lerp(target_p, b_a))

	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.SPINE, spine_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.CHEST, chest_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.NECK, neck_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.HEAD, head_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.UPPER_ARM_L, arm_l_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.FOREARM_L, fore_l_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.HAND_L, hand_l_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.UPPER_ARM_R, arm_r_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.FOREARM_R, fore_r_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.HAND_R, hand_r_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.THIGH_L, thigh_l_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.SHIN_L, shin_l_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.FOOT_L, foot_l_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.THIGH_R, thigh_r_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.SHIN_R, shin_r_e, b_a)
	_pose_bone(skel, bone_ids, rest_rots, BoneSlot.FOOT_R, foot_r_e, b_a)


static func _compute_right_palm_fk(
	rest_positions: PackedVector3Array,
	rest_rots: Array[Quaternion],
	hips_e: Vector3,
	spine_e: Vector3,
	chest_e: Vector3,
	arm_r_e: Vector3,
	fore_r_e: Vector3,
	hand_r_e: Vector3
) -> Vector3:
	# Zero-allocation Forward Kinematics from Hips (at rest origin) to right palm grip center (0, 0.065, 0) in HandR!
	var p: Vector3 = rest_positions[BoneSlot.HIPS]
	var q: Quaternion = rest_rots[BoneSlot.HIPS] * Quaternion.from_euler(hips_e)
	p += q * rest_positions[BoneSlot.SPINE]
	q = q * rest_rots[BoneSlot.SPINE] * Quaternion.from_euler(spine_e)
	p += q * rest_positions[BoneSlot.CHEST]
	q = q * rest_rots[BoneSlot.CHEST] * Quaternion.from_euler(chest_e)
	p += q * rest_positions[BoneSlot.UPPER_ARM_R]
	q = q * rest_rots[BoneSlot.UPPER_ARM_R] * Quaternion.from_euler(arm_r_e)
	p += q * rest_positions[BoneSlot.FOREARM_R]
	q = q * rest_rots[BoneSlot.FOREARM_R] * Quaternion.from_euler(fore_r_e)
	p += q * rest_positions[BoneSlot.HAND_R]
	q = q * rest_rots[BoneSlot.HAND_R] * Quaternion.from_euler(hand_r_e)
	p += q * Vector3(0.0, 0.065, 0.0)
	return p


static func _pose_bone(
	skel: Skeleton3D,
	bone_ids: PackedInt32Array,
	rest_rots: Array[Quaternion],
	slot: int,
	euler: Vector3,
	blend_alpha: float = 1.0
) -> void:
	var idx: int = bone_ids[slot]
	if idx < 0:
		return
	var r: Quaternion = rest_rots[slot]
	var target_q := r * Quaternion.from_euler(euler)
	if blend_alpha >= 0.99:
		skel.set_bone_pose_rotation(idx, target_q)
	else:
		var cur_q := skel.get_bone_pose_rotation(idx)
		skel.set_bone_pose_rotation(idx, cur_q.slerp(target_q, blend_alpha))
