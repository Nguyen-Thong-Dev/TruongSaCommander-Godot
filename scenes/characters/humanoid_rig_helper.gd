extends RefCounted
class_name HumanoidRigHelper

## V10.0 Smooth-Skinned 5-Variant 25-Bone Character Rig, 10 Detached 1-DC GLB Accessories, Blink/Expression Shader & Procedural Animation Engine
## - Loads 5 smooth multi-bone skinned 25-bone GLB variants:
##     "male_adult"   -> res://assets/models/HumanoidRig.glb        (~1.72m, broad balanced shoulders, neat short hair)
##     "female_adult" -> res://assets/models/HumanoidFemale.glb     (~1.61m, slimmer silhouette, sleek base hair cap)
##     "phuong_anh"   -> res://assets/models/HumanoidPhuongAnh.glb  (~1.58m, hero sculpted silhouette + pearl jewelry)
##     "child"        -> res://assets/models/HumanoidChild.glb      (~1.22m, school child proportions + toggleable backpack)
##     "monk_elder"   -> res://assets/models/HumanoidMonk.glb       (~1.65m, clean bald head + flowing monk robe & sash)
## - Binds PBR materials by GLB surface name (Mat_SkinFace uses character_face_expr.gdshader +0 DC for blink & expressions;
##   Mat_Shirt, Mat_Forearm, Mat_Trousers, Mat_Shin, Mat_Shoes, Mat_Hair, Mat_Accent, Mat_Extra use Vertex-AO + 3x3 cloth normal).
## - Supports 13 Vietnamese face textures, 33+ faction/Phuong Anh/civilian uniform styles, 10 detached 1-DC GLB accessories
##   (HairFlow wind tail, SkirtFlow Ao Dai/Midi, Apron, Non La, SunHat, StrawBag, PressCamera), 4 gait profiles,
##   zero-allocation 25-bone Crossfade Slerp (~0.25-0.38s), Look-At (±42°), v9.0.0 global wind sway, and ~88 poses.

const RIG_PATHS: Dictionary = {
	"male_adult": "res://assets/models/HumanoidRig.glb",
	"female_adult": "res://assets/models/HumanoidFemale.glb",
	"phuong_anh": "res://assets/models/HumanoidPhuongAnh.glb",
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
const CHAR_ACC_DIR: String = "res://assets/models/characters/"
const FACE_SHADER_PATH: String = "res://shaders/character_face_expr.gdshader"
const GEAR_VISIBILITY_RANGE_END: float = 68.0
const PALM_CENTER_R := Vector3(0.042, 0.058, 0.012)
const PALM_CENTER_L := Vector3(-0.042, 0.058, 0.012)

const ACC_GLB_PATHS: Dictionary = {
	"Hair_PhuongAnh_Flowing": "res://assets/models/characters/Hair_PhuongAnh_Flowing.glb",
	"Hair_PhuongAnh_FlowTail": "res://assets/models/characters/Hair_PhuongAnh_FlowTail.glb",
	"Hair_PhuongAnh_UpdoBun": "res://assets/models/characters/Hair_PhuongAnh_UpdoBun.glb",
	"Gear_AoDai_PhuongAnh": "res://assets/models/characters/Gear_AoDai_PhuongAnh.glb",
	"Gear_AoDai_PhuongAnh_Back": "res://assets/models/characters/Gear_AoDai_PhuongAnh_Back.glb",
	"Gear_MidiDress_PhuongAnh": "res://assets/models/characters/Gear_MidiDress_PhuongAnh.glb",
	"Gear_KitchenApron_PhuongAnh": "res://assets/models/characters/Gear_KitchenApron_PhuongAnh.glb",
	"Accessory_PearlNecklace": "res://assets/models/characters/Accessory_PearlNecklace.glb",
	"Accessory_NonLa": "res://assets/models/characters/Accessory_NonLa.glb",
	"Accessory_SunHat_Wide": "res://assets/models/characters/Accessory_SunHat_Wide.glb",
	"Accessory_StrawBag": "res://assets/models/characters/Accessory_StrawBag.glb",
	"Accessory_PressCamera": "res://assets/models/characters/Accessory_PressCamera.glb",
}

const PARAM_FACE_TEX: StringName = &"u_face_tex"
const PARAM_BLINK: StringName = &"u_blink"
const PARAM_EXPR_MODE: StringName = &"u_expr_mode"
const PROP_WIND_STRENGTH: StringName = &"wind_strength"
const PROP_WIND_DIR_XZ: StringName = &"wind_dir_xz"

const FACE_KEYS: PackedStringArray = [
	"phuong_anh",
	"male_fair", "male_medium", "male_tanned", "male_deep",
	"female_fair", "female_medium",
	"teen_male", "teen_female",
	"child", "monk",
	"elder_male", "elder_female",
]

const HAIR_STYLE_KEYS: PackedStringArray = [
	"ponytail", "hair_bun", "long_flowing", "bob_cut", "pigtails",
	"pa_flowing_wave", "pa_updo_bun",
]

## 13 Natural Vietnamese Skin Tone Palettes (synced 1:1 with v10_face_uv_contract.json + legacy aliases!)
const SKIN_TONES: Dictionary = {
	"phuong_anh": Color(0.925, 0.768, 0.655),
	"fair": Color(0.894, 0.722, 0.596),
	"medium": Color(0.831, 0.635, 0.494),
	"tanned": Color(0.753, 0.541, 0.400),
	"deep": Color(0.659, 0.447, 0.322),
	"male_fair": Color(0.894, 0.722, 0.596),
	"male_medium": Color(0.831, 0.635, 0.494),
	"male_tanned": Color(0.753, 0.541, 0.400),
	"male_deep": Color(0.659, 0.447, 0.322),
	"female_fair": Color(0.918, 0.753, 0.635),
	"female_medium": Color(0.847, 0.659, 0.525),
	"teen_male": Color(0.855, 0.667, 0.533),
	"teen_female": Color(0.902, 0.729, 0.604),
	"child": Color(0.886, 0.698, 0.565),
	"monk": Color(0.800, 0.604, 0.463),
	"elder_male": Color(0.769, 0.573, 0.439),
	"elder_female": Color(0.839, 0.659, 0.533),
}

const BONE_NAMES: PackedStringArray = [
	"Hips", "Spine", "Chest", "Neck", "Head",
	"UpperArmL", "ForearmL", "HandL",
	"UpperArmR", "ForearmR", "HandR",
	"ThighL", "ShinL", "FootL",
	"ThighR", "ShinR", "FootR",
	"ShoulderL", "ShoulderR",
	"FingerGripL", "FingerGripR",
	"ToeL", "ToeR",
	"HairFlow", "SkirtFlow",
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
	SHOULDER_L = 17,
	SHOULDER_R = 18,
	FINGER_GRIP_L = 19,
	FINGER_GRIP_R = 20,
	TOE_L = 21,
	TOE_R = 22,
	HAIR_FLOW = 23,
	SKIRT_FLOW = 24,
	COUNT = 25,
}

static var _rig_scene_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _prop_mesh_cache: Dictionary = {}
static var _hat_mesh_cache: Dictionary = {}
static var _gear_mesh_cache: Dictionary = {}
static var _sar_vest_mesh_cache: Dictionary = {}
static var _backpack_mesh_cache: Dictionary = {}
static var _umbrella_mesh_cache: Dictionary = {}
static var _poncho_cape_mesh_cache: ArrayMesh = null
static var _poncho_hood_mesh_cache: ArrayMesh = null
static var _acc_mesh_cache: Dictionary = {}
static var _face_shader_cache: Shader = null
static var _cached_game_state: Node = null

const UMBRELLA_COLORS: Array[Color] = [
	Color(0.14, 0.48, 0.90), # 0: Ocean Cobalt Blue
	Color(0.84, 0.16, 0.24), # 1: Crimson Red
	Color(0.95, 0.74, 0.14), # 2: Turmeric Golden Yellow
	Color(0.14, 0.66, 0.56), # 3: Coastal Teal Plaid
	Color(0.68, 0.48, 0.88), # 4: Pastel Lavender
]
static var _shared_mat_cache: Dictionary = {}


static func clear_caches() -> void:
	_rig_scene_cache.clear()
	_tex_cache.clear()
	_prop_mesh_cache.clear()
	_hat_mesh_cache.clear()
	_gear_mesh_cache.clear()
	_sar_vest_mesh_cache.clear()
	_backpack_mesh_cache.clear()
	_umbrella_mesh_cache.clear()
	_poncho_cape_mesh_cache = null
	_poncho_hood_mesh_cache = null
	_acc_mesh_cache.clear()
	_face_shader_cache = null
	_cached_game_state = null
	_shared_mat_cache.clear()


static func _get_game_state() -> Node:
	if _cached_game_state != null and is_instance_valid(_cached_game_state):
		return _cached_game_state
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		_cached_game_state = tree.root.get_node_or_null("GameState")
	else:
		_cached_game_state = null
	return _cached_game_state


static func _get_face_shader() -> Shader:
	if _face_shader_cache != null:
		return _face_shader_cache
	if ResourceLoader.exists(FACE_SHADER_PATH):
		_face_shader_cache = ResourceLoader.load(FACE_SHADER_PATH) as Shader
	return _face_shader_cache


static func _get_acc_mesh(acc_key: String) -> Mesh:
	if _acc_mesh_cache.has(acc_key):
		return _acc_mesh_cache[acc_key] as Mesh
	var path: String = str(ACC_GLB_PATHS.get(acc_key, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		_acc_mesh_cache[acc_key] = null
		return null
	var sc := ResourceLoader.load(path) as PackedScene
	if sc == null:
		_acc_mesh_cache[acc_key] = null
		return null
	var inst := sc.instantiate()
	var found_mi := _find_first_mesh_instance(inst)
	var mesh_res: Mesh = found_mi.mesh if found_mi != null else null
	if inst != null:
		inst.free()
	_acc_mesh_cache[acc_key] = mesh_res
	return mesh_res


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
		"phuong_anh":
			thigh_r = 0.064
			foot_sole_h = 0.080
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

	# Pre-allocate 25-bone pose buffers (ZERO heap allocations per frame in apply_pose()!)
	var pose_curr: Array[Quaternion] = []
	pose_curr.resize(BoneSlot.COUNT)
	var pose_target: Array[Quaternion] = []
	pose_target.resize(BoneSlot.COUNT)
	for bi in range(BoneSlot.COUNT):
		pose_curr[bi] = rest_rots[bi]
		pose_target[bi] = rest_rots[bi]

	var default_gait: String = "military"
	match btype:
		"child":
			default_gait = "child"
		"female_adult", "teen_female", "phuong_anh":
			default_gait = "female"
		"monk_elder":
			default_gait = "elder"
		_:
			default_gait = "military"

	# Cache GLB surface names once for zero-index-brittleness surface-by-name material binding!
	var surface_names := PackedStringArray()
	if body_mesh.mesh != null:
		var m_scount := body_mesh.mesh.get_surface_count()
		surface_names.resize(m_scount)
		for si in range(m_scount):
			surface_names[si] = body_mesh.mesh.surface_get_name(si)

	# BoneAttachment3D slots: Head (hats/hair), HairFlow (wind tail), HandR/L (props), Chest (gear/apron/bag/camera/rifle), Hips/SkirtFlow (skirts/ao dai)
	var head_attach := BoneAttachment3D.new()
	head_attach.name = "HeadAttach"
	head_attach.bone_name = "Head"
	skel.add_child(head_attach)

	var hat_holder := Node3D.new()
	hat_holder.name = "HatHolder"
	head_attach.add_child(hat_holder)

	var head_glb_hair_holder := Node3D.new()
	head_glb_hair_holder.name = "HeadGLBHairHolder"
	head_attach.add_child(head_glb_hair_holder)

	var hair_flow_attach := BoneAttachment3D.new()
	hair_flow_attach.name = "HairFlowAttach"
	hair_flow_attach.bone_name = "HairFlow" if bone_ids[BoneSlot.HAIR_FLOW] >= 0 else "Head"
	skel.add_child(hair_flow_attach)

	var hair_flow_holder := Node3D.new()
	hair_flow_holder.name = "HairFlowHolder"
	hair_flow_attach.add_child(hair_flow_holder)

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

	var rifle_guard_holder := Node3D.new()
	rifle_guard_holder.name = "RifleGuardHolder"
	rifle_guard_holder.visible = false
	chest_attach.add_child(rifle_guard_holder)

	var rifle_sling_holder := Node3D.new()
	rifle_sling_holder.name = "RifleSlingHolder"
	rifle_sling_holder.visible = false
	chest_attach.add_child(rifle_sling_holder)

	var uniform_gear_holder := Node3D.new()
	uniform_gear_holder.name = "UniformGearHolder"
	chest_attach.add_child(uniform_gear_holder)

	var apron_holder := Node3D.new()
	apron_holder.name = "ApronHolder"
	apron_holder.visible = false
	chest_attach.add_child(apron_holder)

	var straw_bag_holder := Node3D.new()
	straw_bag_holder.name = "StrawBagHolder"
	straw_bag_holder.visible = false
	chest_attach.add_child(straw_bag_holder)

	var chest_glb_acc_holder := Node3D.new()
	chest_glb_acc_holder.name = "ChestGLBAccHolder"
	chest_attach.add_child(chest_glb_acc_holder)

	var necklace_holder := Node3D.new()
	necklace_holder.name = "NecklaceHolder"
	necklace_holder.visible = false
	chest_attach.add_child(necklace_holder)

	var backpack_holder := Node3D.new()
	backpack_holder.name = "BackpackHolder"
	backpack_holder.visible = false
	chest_attach.add_child(backpack_holder)

	var hips_attach := BoneAttachment3D.new()
	hips_attach.name = "HipsAttach"
	hips_attach.bone_name = "Hips"
	skel.add_child(hips_attach)

	var hips_gear_holder := Node3D.new()
	hips_gear_holder.name = "HipsGearHolder"
	hips_attach.add_child(hips_gear_holder)

	var hips_back_gear_holder := Node3D.new()
	hips_back_gear_holder.name = "HipsBackGearHolder"
	hips_attach.add_child(hips_back_gear_holder)

	var hips_back_glb_holder := Node3D.new()
	hips_back_glb_holder.name = "HipsBackGLBHolder"
	hips_attach.add_child(hips_back_glb_holder)

	var skirt_flow_attach := BoneAttachment3D.new()
	skirt_flow_attach.name = "SkirtFlowAttach"
	skirt_flow_attach.bone_name = "SkirtFlow" if bone_ids[BoneSlot.SKIRT_FLOW] >= 0 else "Hips"
	skel.add_child(skirt_flow_attach)

	var skirt_flow_holder := Node3D.new()
	skirt_flow_holder.name = "SkirtFlowHolder"
	skirt_flow_attach.add_child(skirt_flow_holder)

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

	var sar_vest_holder := Node3D.new()
	sar_vest_holder.name = "SarLifejacketHolder"
	sar_vest_holder.visible = false
	chest_attach.add_child(sar_vest_holder)

	return {
		"root": root,
		"body_type": btype,
		"rig_scale": rig_scale,
		"skeleton": skel,
		"body_mesh": body_mesh,
		"surface_names": surface_names,
		"bones": bones,
		"rest_rot": rest_rot,
		"rest_pos": rest_pos,
		"bone_ids": bone_ids,
		"rest_rots": rest_rots,
		"rest_positions": rest_positions,
		"pose_curr": pose_curr,
		"pose_target": pose_target,
		"pose_initialized": false,
		"hips_pos_curr": rest_positions[BoneSlot.HIPS],
		"gait_style": default_gait,
		"last_anim": "",
		"is_indoors": false,
		"hips_rest_y": hips_rest_y,
		"thigh_dy": thigh_dy,
		"thigh_r": thigh_r,
		"thigh_len": thigh_len,
		"shin_len": shin_len,
		"foot_sole_h": foot_sole_h,
		"hat_holder": hat_holder,
		"head_glb_hair_holder": head_glb_hair_holder,
		"hair_flow_attach": hair_flow_attach,
		"hair_flow_holder": hair_flow_holder,
		"hand_r_attach": hand_r_attach,
		"prop_holder": prop_holder,
		"prop_l_holder": prop_l_holder,
		"chest_prop_holder": chest_prop_holder,
		"rifle_guard_holder": rifle_guard_holder,
		"rifle_sling_holder": rifle_sling_holder,
		"uniform_gear_holder": uniform_gear_holder,
		"apron_holder": apron_holder,
		"straw_bag_holder": straw_bag_holder,
		"chest_glb_acc_holder": chest_glb_acc_holder,
		"necklace_holder": necklace_holder,
		"hips_attach": hips_attach,
		"hips_gear_holder": hips_gear_holder,
		"hips_back_gear_holder": hips_back_gear_holder,
		"hips_back_glb_holder": hips_back_glb_holder,
		"skirt_flow_attach": skirt_flow_attach,
		"skirt_flow_holder": skirt_flow_holder,
		"backpack_holder": backpack_holder,
		"umbrella_holder": umbrella_holder,
		"poncho_cape_holder": poncho_cape_holder,
		"poncho_hood_holder": poncho_hood_holder,
		"sar_vest_holder": sar_vest_holder,
		"sar_vest_built": false,
		"sar_vest_visible": false,
		"weather_gear": "none",
		"weather_gear_built": false,
		"backpack_allowed": false,
		"cast_shadow": cast_shadow,
		"active_prop": "none",
		"active_offhand_prop": "none",
		"offhand_auto_pose": "",
		"active_hat": "none",
		"wearing_hat": false,
		"wearing_wide_hat": false,
		"active_gear": "",
		"active_proc_hips_gear": "",
		"active_glb_hair": "",
		"active_skirt_glb": "",
		"active_back_glb": "",
		"active_chest_glb": "",
		"apron_built": false,
		"apron_visible": false,
		"straw_bag_built": false,
		"straw_bag_visible": false,
		"necklace_built": false,
		"necklace_visible": false,
		"cached_hat_col": Color(0.95, 0.96, 0.98),
		"cached_hair_col": Color(0.08, 0.07, 0.07),
		"cached_hair_style": "",
		"face_mat": null,
		"face_tex_name": "",
		"face_blink": 0.0,
		"face_expr_mode": 0,
		"active_backpack": "",
		"rifle_slung": false,
		"rifle_mode": 0,
		"salute_hiding_prop": false,
		"auto_camera_node": null,
		"press_shooting": false,
		"prev_act_hash": 0,
		"trans_t": 0.0,
		"idle_variant": -1,
		"is_military": false,
		"look_yaw_smooth": 0.0,
		"look_pitch_smooth": 0.0,
		"hair_sway_x": 0.0,
		"hair_sway_z": 0.0,
		"skirt_sway_x": 0.0,
		"skirt_sway_z": 0.0,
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


static func _get_rig_layers(rig: Dictionary) -> int:
	var bm: VisualInstance3D = rig.get("body_mesh") as VisualInstance3D
	return bm.layers if bm != null else 1


# ==============================================================================
# FACE, SKIN, UNIFORM & HEADGEAR APPEARANCE SYSTEM
# ==============================================================================
static func _resolve_face_key(body_type: String, face_style: String, skin_tone: String) -> String:
	if not face_style.is_empty() and FACE_KEYS.has(face_style):
		return face_style
	if not skin_tone.is_empty() and FACE_KEYS.has(skin_tone):
		return skin_tone
	if body_type == "phuong_anh":
		return "phuong_anh"
	if body_type == "child":
		return "child"
	if body_type == "monk_elder":
		return "monk"
	if body_type == "teen_male":
		return "teen_male"
	if body_type == "teen_female":
		return "teen_female"
	if body_type == "female_adult":
		if skin_tone == "tanned" or skin_tone == "deep" or skin_tone == "medium" or skin_tone == "female_medium":
			return "female_medium"
		return "female_fair"
	match skin_tone:
		"fair":
			return "male_fair"
		"tanned":
			return "male_tanned"
		"deep":
			return "male_deep"
		_:
			return "male_medium"


static func _resolve_face_texture_name(body_type: String, skin_tone: String, face_style: String = "") -> String:
	return "face_" + _resolve_face_key(body_type, face_style, skin_tone) + ".png"


static func _resolve_skin_color(body_type: String, skin_tone: String, explicit_skin: Variant, face_style: String = "") -> Color:
	if explicit_skin is Color:
		return explicit_skin as Color
	var fkey := _resolve_face_key(body_type, face_style, skin_tone)
	if SKIN_TONES.has(fkey):
		return SKIN_TONES[fkey] as Color
	if SKIN_TONES.has(skin_tone):
		return SKIN_TONES[skin_tone] as Color
	return SKIN_TONES["male_medium"] as Color


static func _get_uniform_tex_info(uniform_style: String, base_col: Color) -> Dictionary:
	# Returns {tex: filename, tint: Color, rough: float} for all 33+ V10 uniform/Phuong Anh/civilian styles
	var style_key := uniform_style
	if style_key.ends_with(".png"):
		style_key = style_key.substr(0, style_key.length() - 4)
	match style_key:
		# --- V10.0 Exclusive Phuong Anh 4-Outfit Wardrobe + Apron ---
		"outfit_pa_ao_dai", "pa_ao_dai":
			return {"tex": "outfit_pa_ao_dai.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.64}
		"outfit_pa_island_midi", "pa_island_midi":
			return {"tex": "outfit_pa_island_midi.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.72}
		"outfit_pa_home_chef", "pa_home_chef":
			return {"tex": "outfit_pa_home_chef.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		"outfit_pa_evening_silk", "pa_evening_silk":
			return {"tex": "outfit_pa_evening_silk.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.58}
		"prop_pa_apron_tex", "pa_apron":
			return {"tex": "prop_pa_apron_tex.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		# --- V10.0 14 Coastal Vietnamese Civilian & Volleyball Styles ---
		"civ_ao_ba_ba_pastel":
			return {"tex": "civ_ao_ba_ba_pastel.png", "tint": base_col.lerp(Color.WHITE, 0.16), "rough": 0.68}
		"civ_floral_midi":
			return {"tex": "civ_floral_midi.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.72}
		"civ_collar_blouse":
			return {"tex": "civ_collar_blouse.png", "tint": Color.WHITE.lerp(base_col, 0.32), "rough": 0.74}
		"civ_home_linen":
			return {"tex": "civ_home_linen.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.80}
		"civ_plaid_shirt":
			return {"tex": "civ_plaid_shirt.png", "tint": Color.WHITE.lerp(base_col, 0.32), "rough": 0.78}
		"civ_coastal_stripe":
			return {"tex": "civ_coastal_stripe.png", "tint": Color.WHITE.lerp(base_col, 0.32), "rough": 0.78}
		"civ_fisherman_sunshirt":
			return {"tex": "civ_fisherman_sunshirt.png", "tint": Color.WHITE.lerp(base_col, 0.32), "rough": 0.82}
		"civ_elder_linen_male":
			return {"tex": "civ_elder_linen_male.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.84}
		"civ_elder_baba_female":
			return {"tex": "civ_elder_baba_female.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.72}
		"civ_artist_aodai_red":
			return {"tex": "civ_artist_aodai_red.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.64}
		"civ_press_vest":
			return {"tex": "civ_press_vest.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.82}
		"civ_vendor_pattern":
			return {"tex": "civ_vendor_pattern.png", "tint": Color.WHITE.lerp(base_col, 0.32), "rough": 0.78}
		"civ_volleyball_red":
			return {"tex": "civ_volleyball_red.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.76}
		"civ_volleyball_blue":
			return {"tex": "civ_volleyball_blue.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.76}
		# --- Military, Service & Classic Uniform Styles ---
		"ceremonial_white":
			return {"tex": "uniform_ceremonial_white.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.72}
		"navy_k82", "navy":
			return {"tex": "uniform_navy_k82.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		"sailor_stripe":
			return {"tex": "uniform_sailor_stripe.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		"marine_camo":
			return {"tex": "uniform_marine_camo.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.86}
		"air_force":
			return {"tex": "uniform_air_force.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.76}
		"coast_guard":
			return {"tex": "uniform_coast_guard.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.76}
		"oil_engineer_orange":
			return {"tex": "uniform_oil_engineer_orange.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		"oil_ops_navy":
			return {"tex": "uniform_oil_ops_navy.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.78}
		"medical_blouse":
			return {"tex": "uniform_medical_blouse.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.74}
		"school_student":
			return {"tex": "uniform_school_student.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.76}
		"monk_robe":
			return {"tex": "uniform_monk_robe.png", "tint": Color(1.0, 1.0, 1.0), "rough": 0.88}
		"khaki":
			# Gentle tint modulation so custom olive/tan khaki tones render faithfully without forcing flat (1,1,1)
			var k_tint: Color = base_col.lerp(Color.WHITE, 0.72)
			return {"tex": "uniform_khaki.png", "tint": k_tint, "rough": 0.80}
		"ao_dai":
			return {"tex": "uniform_ao_dai.png", "tint": base_col.lerp(Color.WHITE, 0.12), "rough": 0.68}
		"casual_polo", "casual_island":
			return {"tex": "uniform_casual_polo.png", "tint": base_col.lerp(Color.WHITE, 0.12), "rough": 0.78}
		"civilian_shirt", "civilian", _:
			return {"tex": "uniform_civilian_shirt.png", "tint": base_col.lerp(Color.WHITE, 0.14), "rough": 0.80}


static func _make_cached_mat(
	key: String,
	col: Color,
	tex_name: String = "",
	use_cloth_pbr: bool = false,
	rough: float = 0.72,
	metal: float = 0.0,
	use_vertex_color: bool = false,
	uv_scale: Vector3 = Vector3.ONE
) -> StandardMaterial3D:
	if _shared_mat_cache.has(key):
		return _shared_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.vertex_color_use_as_albedo = use_vertex_color
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if uv_scale != Vector3.ONE:
		m.uv1_scale = uv_scale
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


static func _get_or_update_face_material(rig: Dictionary, face_tex: String) -> Material:
	var sh := _get_face_shader()
	if sh == null:
		var m_fb := _make_cached_mat("face_ao_" + face_tex, Color.WHITE, face_tex, false, 0.62, 0.0, true)
		m_fb.backlight_enabled = true
		m_fb.backlight = Color(0.28, 0.18, 0.13)
		return m_fb
	var fmat: ShaderMaterial = rig.get("face_mat") as ShaderMaterial
	if fmat == null or fmat.shader != sh:
		fmat = ShaderMaterial.new()
		fmat.shader = sh
		fmat.set_shader_parameter(PARAM_BLINK, float(rig.get("face_blink", 0.0)))
		fmat.set_shader_parameter(PARAM_EXPR_MODE, int(rig.get("face_expr_mode", 0)))
		rig["face_mat"] = fmat
		rig["face_tex_name"] = ""
	if str(rig.get("face_tex_name", "")) != face_tex:
		var tex := _load_char_tex(face_tex)
		if tex != null:
			fmat.set_shader_parameter(PARAM_FACE_TEX, tex)
		rig["face_tex_name"] = face_tex
	return fmat


static func _get_hidden_accent_mat() -> StandardMaterial3D:
	const HKEY := "acc_hidden_transparent"
	if _shared_mat_cache.has(HKEY):
		return _shared_mat_cache[HKEY] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	m.roughness = 1.0
	m.metallic = 0.0
	m.metallic_specular = 0.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shared_mat_cache[HKEY] = m
	return m


static func _attach_glb_accessory(
	holder: Node3D,
	acc_key: String,
	rig_layers: int,
	tex_name: String = "",
	rough: float = 0.72,
	metal: float = 0.0,
	specular: float = 0.28,
	pos: Vector3 = Vector3.ZERO,
	scale_v: Vector3 = Vector3.ONE,
	double_sided: bool = false
) -> MeshInstance3D:
	if holder == null:
		return null
	for c in holder.get_children():
		c.queue_free()
	var mres := _get_acc_mesh(acc_key)
	if mres == null:
		return null
	var mat_key := "glb_acc_%s_%s_%d_%d_%s" % [acc_key, tex_name, int(roundf(rough * 100.0)), int(roundf(metal * 100.0)), "ds" if double_sided else "ss"]
	var mat := _make_cached_mat(mat_key, Color.WHITE, tex_name, not tex_name.is_empty(), rough, metal, true, Vector3.ONE)
	mat.metallic_specular = specular
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "GLBAcc_" + acc_key
	mi.layers = rig_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
	mi.mesh = mres
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	holder.add_child(mi)
	return mi


static func _clear_holder_children(holder: Node3D) -> void:
	if holder == null:
		return
	for c in holder.get_children():
		c.queue_free()


static func _get_head_glb_fit(btype: String) -> Dictionary:
	match btype:
		"phuong_anh":
			return {"pos": Vector3.ZERO, "scale": Vector3.ONE}
		"female_adult", "teen_female":
			return {"pos": Vector3(0.0, 0.002, 0.0), "scale": Vector3(1.01, 1.01, 1.01)}
		"child":
			return {"pos": Vector3(0.0, -0.004, 0.0), "scale": Vector3(1.02, 1.00, 1.02)}
		_:
			return {"pos": Vector3(0.0, 0.008, 0.0), "scale": Vector3(1.07, 1.05, 1.07)}


static func apply_appearance(rig: Dictionary, spec: Dictionary) -> void:
	if rig.is_empty():
		return
	var mesh_inst: MeshInstance3D = rig["body_mesh"]
	var btype: String = str(rig.get("body_type", "male_adult"))
	var face_style: String = str(spec.get("face_style", ""))
	var skin_tone: String = str(spec.get("skin_tone", "medium"))
	var skin_col: Color = _resolve_skin_color(btype, skin_tone, spec.get("skin", null), face_style)
	var face_tex: String = _resolve_face_texture_name(btype, skin_tone, face_style)

	var shirt_col: Color = spec.get("shirt", Color(0.24, 0.46, 0.72))
	var trousers_col: Color = spec.get("trousers", Color(0.18, 0.24, 0.34))
	var shoes_col: Color = spec.get("shoes", Color(0.12, 0.12, 0.13))
	var hair_col: Color = spec.get("hair", Color(0.08, 0.07, 0.07))
	var accent_col: Color = spec.get("accent", Color(0.98, 0.95, 0.88) if btype == "phuong_anh" else Color(0.22, 0.16, 0.10))
	var short_sleeves: bool = bool(spec.get("short_sleeves", spec.get("short_sleeve", false)))
	var shorts: bool = bool(spec.get("shorts", false))
	var uniform_style: String = str(spec.get("uniform_style", ""))
	var hat_type: String = str(spec.get("hat", spec.get("headgear", "none")))
	if hat_type == "cap":
		hat_type = "field_cap"
	var hair_style: String = str(spec.get("hair_style", ""))
	var hat_col: Color = spec.get("hat_color", spec.get("cap_color", Color(0.95, 0.96, 0.98)))
	var gear_type: String = str(spec.get("gear", "none"))
	if (gear_type.is_empty() or gear_type == "none") and spec.has("apron_color"):
		gear_type = "vendor_apron"
	var use_rubber_boots: bool = (gear_type == "rubber_boots") or bool(spec.get("rubber_boots", false))
	var legacy_pat: String = str(spec.get("pattern", ""))

	# Optional explicit gait_style override (or auto-detect elder gait from elder face_style!)
	var spec_gait: String = str(spec.get("gait_style", ""))
	if not spec_gait.is_empty():
		set_gait_style(rig, spec_gait)
	elif face_style == "elder_male" or face_style == "elder_female" or btype == "monk_elder":
		rig["gait_style"] = "elder"

	# Normalize legacy uniform aliases & smart auto-inference for callers passing only colors/pattern
	if uniform_style == "navy":
		uniform_style = "navy_k82"
	elif uniform_style == "civilian":
		uniform_style = "civilian_shirt"
	elif uniform_style.is_empty():
		if btype == "phuong_anh":
			uniform_style = "outfit_pa_ao_dai"
		elif btype == "monk_elder":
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
			uniform_style = "civilian_shirt"

	# Deterministically seed idle_variant (0..4) if caller did not set it explicitly
	if int(rig.get("idle_variant", -1)) < 0:
		var root_node: Node = rig.get("root") as Node
		var seed_str: String = "%s_%s_%s_%s" % [
			root_node.get_parent().name if (root_node != null and root_node.get_parent() != null) else btype,
			uniform_style,
			face_tex,
			_col_key(shirt_col),
		]
		rig["idle_variant"] = absi(seed_str.hash()) % 5

	var uinfo := _get_uniform_tex_info(uniform_style, shirt_col)
	var u_tex: String = str(uinfo["tex"])
	var u_tint: Color = uinfo["tint"] as Color
	var u_rough: float = float(uinfo["rough"])
	var cloth_uv3 := Vector3(3.0, 3.0, 1.0)

	# All character body materials enable Vertex-AO (vertex_color_use_as_albedo = true)!
	# Bare skin for short-sleeve Forearm / shorts Shin (solid tone matching face_<key>.png)
	var m_bare_skin := _make_cached_mat("bskin_ao_" + _col_key(skin_col), skin_col, "", false, 0.64, 0.0, true)
	m_bare_skin.backlight_enabled = true
	m_bare_skin.backlight = Color(0.26, 0.16, 0.11)
	# Mat_SkinFace (V10 Blink & Expression ShaderMaterial +0 DC + Vertex-AO!)
	var m_face: Material = _get_or_update_face_material(rig, face_tex)
	# Mat_Shirt (UV-mapped garment sheet stays uv1_scale=(1,1,1) + cloth micro-weave normal + Vertex-AO)
	var m_shirt := _make_cached_mat("shirt_ao_%s_%s" % [uniform_style, _col_key(u_tint)], u_tint, u_tex, true, u_rough, 0.0, true, Vector3.ONE)
	# Mat_Forearm (bare skin for short sleeves OR matching uniform sleeve fabric)
	var m_forearm: StandardMaterial3D = m_bare_skin if short_sleeves else m_shirt
	# Mat_Trousers (3x3 micro-weave cloth normal tiling on trouser fabric + Vertex-AO; matching coverall legs for oil & camo!)
	var m_trousers: StandardMaterial3D
	if uniform_style == "marine_camo":
		m_trousers = _make_cached_mat("tr_ao_camo", Color(0.92, 0.94, 0.90), "uniform_marine_camo.png", true, 0.86, 0.0, true, Vector3.ONE)
	elif uniform_style == "oil_engineer_orange":
		m_trousers = _make_cached_mat("tr_ao_oil_orange", Color(1.0, 1.0, 1.0), "uniform_oil_engineer_orange.png", true, 0.78, 0.0, true, Vector3.ONE)
	elif uniform_style == "oil_ops_navy":
		m_trousers = _make_cached_mat("tr_ao_oil_navy", Color(1.0, 1.0, 1.0), "uniform_oil_ops_navy.png", true, 0.78, 0.0, true, Vector3.ONE)
	elif uniform_style == "monk_robe":
		m_trousers = _make_cached_mat("tr_ao_monk", Color(0.55, 0.38, 0.22), "trousers_fabric.png", true, 0.90, 0.0, true, cloth_uv3)
	else:
		m_trousers = _make_cached_mat("tr_ao_" + _col_key(trousers_col), trousers_col.lerp(Color.WHITE, 0.14), "trousers_fabric.png", true, 0.82, 0.0, true, cloth_uv3)
	# Mat_Shin & Mat_Shoes (supports waterproof fisherman rubber_boots styling!)
	var m_shoes: StandardMaterial3D
	var m_shin: StandardMaterial3D
	if use_rubber_boots:
		var boot_col: Color = spec.get("boot_color", Color(0.11, 0.22, 0.28))
		var m_rboot := _make_cached_mat("rboot_ao_" + _col_key(boot_col), boot_col, "", false, 0.26, 0.08, true)
		m_rboot.metallic_specular = 0.55
		m_shoes = m_rboot
		m_shin = m_rboot
	else:
		m_shin = m_bare_skin if (shorts or btype == "monk_elder") else m_trousers
		m_shoes = _make_cached_mat("shoe_ao_" + _col_key(shoes_col), shoes_col, "", false, 0.36, 0.10, true)
	# Mat_Hair (natural matte hair sheen + Vertex-AO)
	var m_hair := _make_cached_mat("hair_ao_" + _col_key(hair_col), hair_col, "", false, 0.72, 0.02, true)
	m_hair.metallic_specular = 0.18
	# Mat_Accent (belt / watch / earrings; hidden cleanly on athletic, casual & relaxed civilian/evening styles!)
	var spec_id: String = str(spec.get("id", ""))
	var hide_accent := (
		uniform_style == "civ_volleyball_red"
		or uniform_style == "civ_volleyball_blue"
		or uniform_style == "casual_island"
		or uniform_style == "casual_polo"
		or spec_id == "casual_island"
		or uniform_style == "civ_ao_ba_ba_pastel"
		or uniform_style == "civ_floral_midi"
		or uniform_style == "civ_home_linen"
		or uniform_style == "civ_artist_aodai_red"
		or uniform_style == "pa_evening_silk"
		or uniform_style == "outfit_pa_evening_silk"
	)
	var m_accent: StandardMaterial3D
	if hide_accent:
		m_accent = _get_hidden_accent_mat()
	else:
		var acc_rough: float = 0.18 if btype == "phuong_anh" else 0.42
		var acc_metal: float = 0.15 if btype == "phuong_anh" else 0.24
		m_accent = _make_cached_mat("acc_ao_%s_%d" % [_col_key(accent_col), int(roundf(acc_rough * 100.0))], accent_col, "", false, acc_rough, acc_metal, true)
	# Mat_Extra (Monk saffron kasaya sash / extra woven cloth + 3x3 cloth normal + Vertex-AO)
	var extra_col: Color = spec.get("backpack_color", Color(0.84, 0.56, 0.15) if btype == "monk_elder" else Color(0.20, 0.44, 0.78))
	var m_extra := _make_cached_mat("ext_ao_" + _col_key(extra_col), extra_col, "trousers_fabric.png", true, 0.78, 0.0, true, cloth_uv3)

	# Bind materials strictly by GLB surface name (safe fallback for legacy Mat_Skin / Mat_Face!)
	var mesh_res: Mesh = mesh_inst.mesh
	var s_names: PackedStringArray = rig.get("surface_names", PackedStringArray())
	var scount: int = mesh_res.get_surface_count() if mesh_res != null else mesh_inst.get_surface_override_material_count()
	var legacy_fallback: Array[Material] = [
		m_face, m_shirt, m_forearm, m_trousers, m_shin,
		m_shoes, m_hair, m_accent, m_face, m_extra,
	]
	for i in range(scount):
		var sname: String = s_names[i] if i < s_names.size() else (mesh_res.surface_get_name(i) if mesh_res != null else "")
		var chosen: Material = null
		if sname == "Mat_SkinFace" or sname == "Mat_Face" or sname == "Mat_Skin" or sname.begins_with("Mat_Skin"):
			chosen = m_face
		elif sname == "Mat_Shirt" or sname.begins_with("Mat_Shirt"):
			chosen = m_shirt
		elif sname == "Mat_Forearm" or sname.begins_with("Mat_Forearm"):
			chosen = m_forearm
		elif sname == "Mat_Trousers" or sname.begins_with("Mat_Trousers"):
			chosen = m_trousers
		elif sname == "Mat_Shin" or sname.begins_with("Mat_Shin"):
			chosen = m_shin
		elif sname == "Mat_Shoes" or sname.begins_with("Mat_Shoes"):
			chosen = m_shoes
		elif sname == "Mat_Hair" or sname.begins_with("Mat_Hair"):
			chosen = m_hair
		elif sname == "Mat_Accent" or sname.begins_with("Mat_Accent"):
			chosen = m_accent
		elif sname == "Mat_Extra" or sname.begins_with("Mat_Extra"):
			chosen = m_extra
		elif i < legacy_fallback.size():
			chosen = legacy_fallback[i]
		if chosen != null:
			mesh_inst.set_surface_override_material(i, chosen)

	# 1-DC 3D Uniform Gear (Procedural Chest/Hips OR V10 Detached GLB Accessories on SkirtFlow/Chest!)
	var gear_col: Color = trousers_col
	if gear_type == "ao_dai_panels":
		gear_col = shirt_col
	elif gear_type == "vendor_apron":
		gear_col = spec.get("apron_color", Color(0.22, 0.38, 0.30))
	elif gear_type == "safety_vest":
		gear_col = spec.get("vest_color", Color(0.76, 0.94, 0.14))
	elif gear_type == "school_skirt" or gear_type == "female_skirt":
		gear_col = spec.get("skirt_color", trousers_col)
	var rank_code: String = str(spec.get("rank_code", ""))
	var is_qncn: bool = bool(spec.get("is_qncn", false))
	_set_v10_body_accessories(rig, gear_type, spec, uniform_style)
	var proc_gear_type: String = "none" if _is_v10_glb_gear(gear_type) or gear_type == "rubber_boots" else gear_type
	_set_uniform_gear(rig, proc_gear_type, gear_col, accent_col, uniform_style, rank_code, is_qncn)

	# Headgear / Hair Accessories (1-DC GLB hats/hair OR combined procedural hat+hairstyle!)
	if btype == "monk_elder":
		hat_type = "none"
		hair_style = ""
	rig["cached_hat_col"] = hat_col
	rig["cached_hair_col"] = hair_col
	rig["cached_hair_style"] = hair_style
	_set_hat(rig, hat_type, hat_col, hair_col, hair_style)

	# Dynamic toggleable 3D school backpack for child & teen students (hidden automatically during eat_meal/sleep_lie!)
	if btype == "child" or btype == "teen_male" or btype == "teen_female":
		_set_child_backpack(rig, extra_col, accent_col)
	elif rig.has("backpack_holder"):
		(rig["backpack_holder"] as Node3D).visible = false


static func _is_v10_glb_gear(gear_type: String) -> bool:
	return (
		gear_type == "pa_ao_dai"
		or gear_type == "pa_island_midi"
		or gear_type == "pa_home_chef"
		or gear_type == "press_camera"
		or gear_type == "straw_bag"
	)


static func _set_v10_body_accessories(rig: Dictionary, gear_type: String, spec: Dictionary, uniform_style: String = "") -> void:
	var rig_layers := _get_rig_layers(rig)
	var skirt_h: Node3D = rig.get("skirt_flow_holder") as Node3D
	var hips_back_glb_h: Node3D = rig.get("hips_back_glb_holder") as Node3D
	var chest_acc_h: Node3D = rig.get("chest_glb_acc_holder") as Node3D
	var use_poncho := (str(rig.get("weather_gear", "none")) == "poncho")

	# 1. SkirtFlow detached GLB garments (Gear_AoDai_PhuongAnh front panel / Gear_MidiDress_PhuongAnh, CULL_DISABLED!)
	var want_skirt_glb: String = ""
	if gear_type == "pa_ao_dai":
		want_skirt_glb = "Gear_AoDai_PhuongAnh"
	elif gear_type == "pa_island_midi":
		want_skirt_glb = "Gear_MidiDress_PhuongAnh"
	if str(rig.get("active_skirt_glb", "")) != want_skirt_glb:
		rig["active_skirt_glb"] = want_skirt_glb
		if want_skirt_glb == "Gear_AoDai_PhuongAnh":
			_attach_glb_accessory(skirt_h, "Gear_AoDai_PhuongAnh", rig_layers, "outfit_pa_ao_dai.png", 0.62, 0.02, 0.28, Vector3.ZERO, Vector3.ONE, true)
		elif want_skirt_glb == "Gear_MidiDress_PhuongAnh":
			_attach_glb_accessory(skirt_h, "Gear_MidiDress_PhuongAnh", rig_layers, "outfit_pa_island_midi.png", 0.70, 0.0, 0.24, Vector3.ZERO, Vector3.ONE, true)
		else:
			_clear_holder_children(skirt_h)
	if skirt_h != null:
		skirt_h.visible = not want_skirt_glb.is_empty()
		if not skirt_h.visible:
			skirt_h.position = Vector3.ZERO

	# 1b. Independent Hips-mounted back Ao Dai panel (Gear_AoDai_PhuongAnh_Back, never pitches forward when seated!)
	var want_back_glb: String = "Gear_AoDai_PhuongAnh_Back" if gear_type == "pa_ao_dai" else ""
	if str(rig.get("active_back_glb", "")) != want_back_glb:
		rig["active_back_glb"] = want_back_glb
		if want_back_glb == "Gear_AoDai_PhuongAnh_Back":
			_attach_glb_accessory(hips_back_glb_h, "Gear_AoDai_PhuongAnh_Back", rig_layers, "outfit_pa_ao_dai.png", 0.62, 0.02, 0.28, Vector3.ZERO, Vector3.ONE, true)
		else:
			_clear_holder_children(hips_back_glb_h)
	if hips_back_glb_h != null:
		hips_back_glb_h.visible = not want_back_glb.is_empty()

	# 2. Chest detached GLB camera (Accessory_PressCamera)
	var want_chest_glb: String = "Accessory_PressCamera" if gear_type == "press_camera" else ""
	if str(rig.get("active_chest_glb", "")) != want_chest_glb:
		rig["active_chest_glb"] = want_chest_glb
		if want_chest_glb == "Accessory_PressCamera":
			_attach_glb_accessory(chest_acc_h, "Accessory_PressCamera", rig_layers, "", 0.36, 0.32, 0.42)
		else:
			_clear_holder_children(chest_acc_h)
	if chest_acc_h != null:
		var hide_chest_cam := (want_chest_glb == "Accessory_PressCamera") and (bool(rig.get("press_shooting", false)) or str(rig.get("active_prop", "none")) == "camera_dslr")
		chest_acc_h.visible = (not want_chest_glb.is_empty()) and (not use_poncho) and (not hide_chest_cam)

	# 3. Kitchen Apron (Gear_KitchenApron_PhuongAnh) toggled cleanly via set_apron_visible()
	var want_apron: bool = false
	if gear_type == "pa_home_chef":
		want_apron = bool(spec.get("apron_visible", true))
	elif spec.has("apron_visible"):
		want_apron = bool(spec.get("apron_visible", false))
	set_apron_visible(rig, want_apron)

	# 4. Straw Bag (Accessory_StrawBag) -- paired with pa_island_midi unless explicitly hidden, or standalone!
	var want_bag: bool = false
	if gear_type == "pa_island_midi":
		want_bag = bool(spec.get("straw_bag", true))
	elif gear_type == "straw_bag":
		want_bag = true
	elif spec.has("straw_bag"):
		want_bag = bool(spec.get("straw_bag", false))
	set_straw_bag_visible(rig, want_bag)

	# 5. Detached Pearl Necklace (Accessory_PearlNecklace on Chest): ONLY on Phuong Anh pa_island_midi / pa_evening_silk!
	var is_pa_rig: bool = (str(rig.get("body_type", "")) == "phuong_anh")
	var want_necklace: bool = is_pa_rig and (
		uniform_style == "pa_island_midi"
		or uniform_style == "outfit_pa_island_midi"
		or uniform_style == "pa_evening_silk"
		or uniform_style == "outfit_pa_evening_silk"
		or gear_type == "pa_island_midi"
	)
	set_pearl_necklace_visible(rig, want_necklace)


static func set_face_expression(rig: Dictionary, blink: float, expr_mode: int = 0) -> void:
	if rig.is_empty():
		return
	var fmat: ShaderMaterial = rig.get("face_mat") as ShaderMaterial
	if fmat == null:
		return
	var b := clampf(blink, 0.0, 1.0)
	var em := clampi(expr_mode, 0, 2)
	if absf(b - float(rig["face_blink"])) > 0.004:
		rig["face_blink"] = b
		fmat.set_shader_parameter(PARAM_BLINK, b)
	if em != int(rig["face_expr_mode"]):
		rig["face_expr_mode"] = em
		fmat.set_shader_parameter(PARAM_EXPR_MODE, em)


static func set_apron_visible(rig: Dictionary, visible: bool) -> void:
	if rig.is_empty():
		return
	var apron_h: Node3D = rig.get("apron_holder") as Node3D
	if apron_h == null:
		return
	rig["apron_visible"] = visible
	if visible and not bool(rig.get("apron_built", false)):
		rig["apron_built"] = true
		_attach_glb_accessory(apron_h, "Gear_KitchenApron_PhuongAnh", _get_rig_layers(rig), "prop_pa_apron_tex.png", 0.78, 0.0, 0.22, Vector3.ZERO, Vector3.ONE, true)
	var use_poncho := (str(rig.get("weather_gear", "none")) == "poncho")
	apron_h.visible = visible and (not use_poncho)


static func set_pearl_necklace_visible(rig: Dictionary, visible: bool) -> void:
	if rig.is_empty():
		return
	var neck_h: Node3D = rig.get("necklace_holder") as Node3D
	if neck_h == null:
		return
	rig["necklace_visible"] = visible
	if visible and not bool(rig.get("necklace_built", false)):
		rig["necklace_built"] = true
		_attach_glb_accessory(neck_h, "Accessory_PearlNecklace", _get_rig_layers(rig), "", 0.18, 0.12, 0.52)
	var use_poncho := (str(rig.get("weather_gear", "none")) == "poncho")
	neck_h.visible = visible and (not use_poncho)


static func set_straw_bag_visible(rig: Dictionary, visible: bool) -> void:
	if rig.is_empty():
		return
	var bag_h: Node3D = rig.get("straw_bag_holder") as Node3D
	if bag_h == null:
		return
	rig["straw_bag_visible"] = visible
	if visible and not bool(rig.get("straw_bag_built", false)):
		rig["straw_bag_built"] = true
		_attach_glb_accessory(bag_h, "Accessory_StrawBag", _get_rig_layers(rig), "", 0.80, 0.0, 0.22)
	var use_poncho := (str(rig.get("weather_gear", "none")) == "poncho")
	bag_h.visible = visible and (not use_poncho)


static func set_hat_override(rig: Dictionary, hat_type: String, hat_col: Color = Color(0.95, 0.96, 0.98)) -> void:
	if rig.is_empty():
		return
	rig["cached_hat_col"] = hat_col
	var hair_col: Color = rig.get("cached_hair_col", Color(0.08, 0.07, 0.07))
	var hair_style: String = str(rig.get("cached_hair_style", ""))
	_set_hat(rig, hat_type, hat_col, hair_col, hair_style)


## V14.0.0 Compact 1-DC SOLAS orange lifejacket vest with yellow-white reflective strips attached to torso (cast_shadow = OFF, 0 dynamic lights).
static func apply_sar_lifejacket_vest(rig: Dictionary, enabled: bool) -> void:
	if rig.is_empty():
		return
	var vest_h: Node3D = rig.get("sar_vest_holder") as Node3D
	if vest_h == null:
		var skel: Skeleton3D = rig.get("skeleton") as Skeleton3D
		if skel != null:
			var chest_att: Node3D = skel.get_node_or_null("ChestAttach") as Node3D
			if chest_att != null:
				vest_h = Node3D.new()
				vest_h.name = "SarLifejacketHolder"
				vest_h.visible = false
				chest_att.add_child(vest_h)
				rig["sar_vest_holder"] = vest_h
	if vest_h == null:
		return
	rig["sar_vest_visible"] = enabled
	if enabled and not bool(rig.get("sar_vest_built", false)):
		rig["sar_vest_built"] = true
		var btype: String = str(rig.get("body_type", "male_adult"))
		var body_key := "child" if btype == "child" else ("female" if (btype == "female_adult" or btype == "teen_female" or btype == "phuong_anh") else "male")
		var mi := MeshInstance3D.new()
		mi.name = "SarSolasLifejacketMesh"
		mi.layers = _get_rig_layers(rig)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 85.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		mi.mesh = _get_or_build_sar_vest_mesh(body_key)
		vest_h.add_child(mi)
	var use_poncho := (str(rig.get("weather_gear", "none")) == "poncho")
	vest_h.visible = enabled and (not use_poncho)


static func _get_or_build_sar_vest_mesh(body_key: String) -> ArrayMesh:
	if _sar_vest_mesh_cache.has(body_key):
		return _sar_vest_mesh_cache[body_key] as ArrayMesh
	var mesh := ArrayMesh.new()
	var is_fem := (body_key == "female")
	var is_child := (body_key == "child")
	var chest_rx: float = 0.124 if is_child else (0.150 if is_fem else 0.184)
	var chest_rz: float = 0.090 if is_child else (0.122 if is_fem else 0.120)
	var shld_x: float = 0.136 if is_child else (0.160 if is_fem else 0.195)
	var shld_dy: float = 0.106 if is_child else (0.142 if is_fem else 0.155)
	var neck_dy: float = 0.128 if is_child else (0.175 if is_fem else 0.190)
	var neck_r: float = 0.042 if is_child else (0.048 if is_fem else 0.058)

	var mat := _make_cached_mat("sar_solas_vest_vc", Color.WHITE, "", false, 0.58, 0.04, true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

	var c_solas := Color(0.98, 0.36, 0.05)
	var c_solas_d := Color(0.84, 0.27, 0.03)
	var c_refl_yw := Color(0.98, 0.96, 0.72)
	var c_refl_w := Color(0.96, 0.98, 1.00)
	var c_strap := Color(0.11, 0.12, 0.14)
	var c_buckle := Color(0.76, 0.80, 0.84)

	# Twin puffy SOLAS front buoyancy lobes + over-shoulder bolsters + side rib straps
	for sx: float in [-1.0, 1.0]:
		_append_box_colored(st, Vector3(sx * (chest_rx * 0.44), -0.025, -chest_rz - 0.028), Vector3(chest_rx * 0.76, 0.270, 0.052), c_solas)
		_append_box_colored(st, Vector3(sx * (chest_rx * 0.44), 0.112, -chest_rz - 0.018), Vector3(chest_rx * 0.64, 0.055, 0.042), c_solas_d, Vector3(0.28, 0.0, 0.0))
		_append_box_colored(st, Vector3(sx * (shld_x * 0.52), shld_dy + 0.020, 0.006), Vector3(0.072, 0.028, chest_rz * 1.88), c_solas)
		# Side black retention webbing connecting front & back foam blocks
		_append_box_colored(st, Vector3(sx * (chest_rx + 0.012), -0.068, 0.0), Vector3(0.018, 0.034, chest_rz * 2.28), c_strap)
		_append_box_colored(st, Vector3(sx * (chest_rx + 0.012), -0.132, 0.0), Vector3(0.018, 0.032, chest_rz * 2.28), c_strap)
		# High-visibility yellow-white reflective strips on front lobes & shoulders (+4mm proud -> 0 z-fighting!)
		_append_box_colored(st, Vector3(sx * (chest_rx * 0.44), 0.048, -chest_rz - 0.056), Vector3(chest_rx * 0.64, 0.032, 0.006), c_refl_yw)
		_append_box_colored(st, Vector3(sx * (chest_rx * 0.44), -0.105, -chest_rz - 0.056), Vector3(chest_rx * 0.64, 0.028, 0.006), c_refl_w)
		_append_box_colored(st, Vector3(sx * (shld_x * 0.52), shld_dy + 0.036, -0.010), Vector3(0.056, 0.006, 0.095), c_refl_yw)

	# Full back SOLAS foam buoyancy block + reflective band
	_append_box_colored(st, Vector3(0.0, -0.020, chest_rz + 0.026), Vector3(chest_rx * 1.54, 0.300, 0.048), c_solas)
	_append_box_colored(st, Vector3(0.0, 0.055, chest_rz + 0.052), Vector3(chest_rx * 1.32, 0.036, 0.006), c_refl_yw)
	_append_box_colored(st, Vector3(0.0, -0.095, chest_rz + 0.052), Vector3(chest_rx * 1.32, 0.032, 0.006), c_refl_w)

	# Classic SOLAS buoyant collar cushion behind & beside neck
	_append_box_colored(st, Vector3(0.0, neck_dy + 0.012, neck_r + 0.048), Vector3(chest_rx * 1.18, 0.088, 0.068), c_solas)
	_append_box_colored(st, Vector3(0.0, neck_dy + 0.058, neck_r + 0.052), Vector3(chest_rx * 0.96, 0.014, 0.052), c_refl_w)
	for sx_col: float in [-1.0, 1.0]:
		_append_box_colored(st, Vector3(sx_col * (neck_r + 0.044), neck_dy + 0.002, 0.012), Vector3(0.052, 0.072, 0.096), c_solas_d)

	# Front twin waist/chest webbing straps & center quick-release buckles + whistle
	for wy: float in [-0.068, -0.132]:
		_append_box_colored(st, Vector3(0.0, wy, -chest_rz - 0.056), Vector3(chest_rx * 1.56, 0.026, 0.010), c_strap)
		_append_box_colored(st, Vector3(0.0, wy, -chest_rz - 0.062), Vector3(0.048, 0.034, 0.012), c_buckle)
	_append_cyl_colored(st, Vector3(-chest_rx * 0.44, 0.085, -chest_rz - 0.060), 0.008, 0.008, 0.042, c_refl_yw, 8)

	st.commit(mesh)
	_sar_vest_mesh_cache[body_key] = mesh
	return mesh


## V14.0.0 Aviation flight helmet helper: "jet_helmet" (Su-30 dark visor + oxygen hose) or "heli_helmet" (white/blue + boom mic).
## Attached cleanly to Head of 25-bone rig (1 DC, cast_shadow = OFF, 0 dynamic lights).
static func apply_flight_helmet(rig: Dictionary, style: String) -> void:
	if rig.is_empty():
		return
	var norm_style := style.strip_edges().to_lower()
	var hat_key := "none"
	var helm_col := Color(0.95, 0.96, 0.98)
	match norm_style:
		"jet_helmet", "jet", "su30":
			hat_key = "jet_helmet"
			helm_col = Color(0.94, 0.95, 0.97)
		"heli_helmet", "heli", "aviation":
			hat_key = "heli_helmet"
			helm_col = Color(0.95, 0.96, 0.98)
		"", "none":
			hat_key = "none"
		_:
			hat_key = "heli_helmet"
			helm_col = Color(0.95, 0.96, 0.98)

	rig["cached_hat_col"] = helm_col
	var hair_col: Color = rig.get("cached_hair_col", Color(0.08, 0.07, 0.07))
	var hair_style: String = str(rig.get("cached_hair_style", ""))
	_set_hat(rig, hat_key, helm_col, hair_col, hair_style)
	var hat_h: Node3D = rig.get("hat_holder") as Node3D
	if hat_h != null:
		for c in hat_h.get_children():
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 85.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


static func set_gait_style(rig: Dictionary, gait_style: String) -> void:
	if rig.is_empty():
		return
	match gait_style:
		"military", "female", "elder", "child":
			rig["gait_style"] = gait_style
		_:
			rig["gait_style"] = "military"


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
	var is_child_rig := str(rig.get("body_type", "")) == "child"

	var rig_layers := _get_rig_layers(rig)
	if uses_poncho:
		var cape_h: Node3D = rig.get("poncho_cape_holder") as Node3D
		var hood_h: Node3D = rig.get("poncho_hood_holder") as Node3D
		if cape_h != null:
			var mi_c := MeshInstance3D.new()
			mi_c.name = "RainPonchoCape"
			mi_c.layers = rig_layers
			mi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_c.visibility_range_end = GEAR_VISIBILITY_RANGE_END
			mi_c.mesh = _get_or_build_poncho_cape_mesh()
			mi_c.position = Vector3(0.0, -0.06, 0.01)
			cape_h.add_child(mi_c)
			cape_h.visible = false
		if hood_h != null:
			var mi_h := MeshInstance3D.new()
			mi_h.name = "RainPonchoHood"
			mi_h.layers = rig_layers
			mi_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_h.visibility_range_end = GEAR_VISIBILITY_RANGE_END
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
			mi_u.layers = rig_layers
			mi_u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_u.visibility_range_end = GEAR_VISIBILITY_RANGE_END
			mi_u.mesh = _get_or_build_umbrella_mesh(cidx)
			# Exact HandR palm center (no 8.2cm floating gap!): +Y shaft stands strictly vertical when elbow bent!
			mi_u.position = Vector3(0.042, 0.055, 0.020)
			mi_u.rotation = Vector3(1.56, 0.0, -0.06)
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
	var gear_h: Node3D = rig.get("uniform_gear_holder") as Node3D
	var apron_h: Node3D = rig.get("apron_holder") as Node3D
	var bag_h: Node3D = rig.get("straw_bag_holder") as Node3D
	var chest_acc_h: Node3D = rig.get("chest_glb_acc_holder") as Node3D
	var neck_h: Node3D = rig.get("necklace_holder") as Node3D
	var hips_h: Node3D = rig.get("hips_gear_holder") as Node3D
	var use_umb := (m == "umbrella")
	var use_poncho := (m == "poncho")
	if umb_h != null:
		umb_h.visible = use_umb
	if cape_h != null:
		cape_h.visible = use_poncho
	if hood_h != null:
		hood_h.visible = use_poncho
	# Prevent right-hand props from clipping umbrella handle & caps/chest gear from clipping poncho
	if prop_h != null:
		var is_rifle := (str(rig.get("active_prop", "none")) == "rifle")
		if is_rifle:
			var g_h: Node3D = rig.get("rifle_guard_holder") as Node3D
			var s_h: Node3D = rig.get("rifle_sling_holder") as Node3D
			if use_umb:
				rig["rifle_mode"] = 2
				rig["rifle_slung"] = true
				prop_h.visible = false
				if g_h != null:
					g_h.visible = false
				if s_h != null:
					s_h.visible = true
			else:
				var rmode := int(rig.get("rifle_mode", 1))
				prop_h.visible = (rmode == 0)
				if g_h != null:
					g_h.visible = (rmode == 1)
				if s_h != null:
					s_h.visible = (rmode == 2)
		else:
			prop_h.visible = (not use_umb) and (not bool(rig.get("salute_hiding_prop", false)))
	if hat_h != null:
		hat_h.visible = not use_poncho
	if gear_h != null:
		gear_h.visible = not use_poncho
	if apron_h != null:
		apron_h.visible = bool(rig.get("apron_visible", false)) and (not use_poncho)
	if bag_h != null:
		bag_h.visible = bool(rig.get("straw_bag_visible", false)) and (not use_poncho)
	if chest_acc_h != null:
		var chest_glb_name: String = str(rig.get("active_chest_glb", ""))
		var hide_chest_cam := (chest_glb_name == "Accessory_PressCamera") and (bool(rig.get("press_shooting", false)) or str(rig.get("active_prop", "none")) == "camera_dslr")
		chest_acc_h.visible = (not chest_glb_name.is_empty()) and (not use_poncho) and (not hide_chest_cam)
	if neck_h != null:
		neck_h.visible = bool(rig.get("necklace_visible", false)) and (not use_poncho)
	var sar_vest_h: Node3D = rig.get("sar_vest_holder") as Node3D
	if sar_vest_h != null:
		sar_vest_h.visible = bool(rig.get("sar_vest_visible", false)) and (not use_poncho)
	if hips_h != null and str(rig.get("active_proc_hips_gear", "")) == "vendor_apron_skirt":
		hips_h.visible = not use_poncho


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
		or activity == "sit_handshake"
		or activity == "sit_phone"
		or activity == "sit_watch_tv"
		or activity == "sit_idle_relaxed"
		or activity == "drink_tea"
		or activity == "pour_tea_seated"
		or activity == "play_chess_seated"
		or activity == "raise_hand_class"
		or activity == "read_book"
		or activity == "read_book_2hand"
		or activity == "type_console"
		or activity == "type_radar"
		or activity == "eat_meal"
		or activity == "study_class"
		or activity == "study_write"
		or activity == "steer_wheel"
		or activity == "sit_pilot_stick"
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
	mi.layers = _get_rig_layers(rig)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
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


# ==============================================================================
# 1-DC 3D UNIFORM GEAR (CHEST & HIPS HOLDERS, CACHED IN _gear_mesh_cache)
# ==============================================================================
static func _is_hips_gear(gear_type: String) -> bool:
	return gear_type == "school_skirt" or gear_type == "female_skirt" or gear_type == "ao_dai_panels"


static func _resolve_rank_board_style(uniform_style: String, gear_type: String) -> String:
	if gear_type == "air_force" or uniform_style == "air_force":
		return "air_force"
	if uniform_style == "coast_guard":
		return "coast_guard"
	if gear_type == "medical_coat" or uniform_style == "medical_blouse" or uniform_style == "khaki":
		return "crimson"
	if gear_type == "marine_rig" or uniform_style == "marine_camo":
		return "marine"
	return "navy"


static func _set_uniform_gear(
	rig: Dictionary,
	gear_type: String,
	main_col: Color,
	accent_col: Color,
	uniform_style: String = "",
	rank_code: String = "",
	is_qncn: bool = false
) -> void:
	var chest_h: Node3D = rig.get("uniform_gear_holder") as Node3D
	var hips_h: Node3D = rig.get("hips_gear_holder") as Node3D
	var hips_back_h: Node3D = rig.get("hips_back_gear_holder") as Node3D
	if chest_h == null and hips_h == null:
		return
	var gtype := gear_type if not gear_type.is_empty() else "none"
	var btype: String = str(rig.get("body_type", "male_adult"))
	var body_key := "child" if btype == "child" else ("female" if (btype == "female_adult" or btype == "teen_female" or btype == "phuong_anh") else "male")
	var rcode := rank_code.strip_edges().to_lower()
	var board_style := _resolve_rank_board_style(uniform_style, gtype)
	var rank_key := rcode if not rcode.is_empty() else "std"
	var qncn_key := "q1" if is_qncn else "q0"
	var uses_main_col := (
		gtype == "safety_vest"
		or gtype == "ao_dai_panels"
		or gtype == "school_skirt"
		or gtype == "female_skirt"
		or gtype == "vendor_apron"
	)
	var main_col_key := _col_key(main_col) if uses_main_col else "na"
	var cache_key := "gear_%s_%s_%s_na_%s_%s_%s" % [
		body_key, gtype, main_col_key, board_style, rank_key, qncn_key
	]
	if str(rig.get("active_gear", "")) == cache_key:
		return
	rig["active_gear"] = cache_key
	rig["active_proc_hips_gear"] = ""

	if chest_h != null:
		for c in chest_h.get_children():
			c.queue_free()
	if hips_h != null:
		for c in hips_h.get_children():
			c.queue_free()
		hips_h.rotation = Vector3.ZERO
		hips_h.position = Vector3.ZERO
	if hips_back_h != null:
		for c in hips_back_h.get_children():
			c.queue_free()
		hips_back_h.visible = false

	if (gtype == "none" or gtype == "navy_k82" or gtype == "air_force" or gtype == "coast_guard") and rcode.is_empty():
		return

	var rig_layers := _get_rig_layers(rig)
	var use_poncho := (str(rig.get("weather_gear", "none")) == "poncho")
	var target_h: Node3D = hips_h if _is_hips_gear(gtype) else chest_h
	if target_h == null:
		return

	var mi := MeshInstance3D.new()
	mi.name = "UniformGearMesh_" + (gtype if gtype != "none" else ("rank_" + rcode))
	mi.layers = rig_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
	mi.mesh = _get_or_build_gear_mesh(cache_key, body_key, gtype, main_col, accent_col, board_style, rcode, is_qncn)
	target_h.add_child(mi)
	if target_h == chest_h:
		chest_h.visible = not use_poncho
	else:
		rig["active_proc_hips_gear"] = gtype
		target_h.visible = true

	# Split procedural Ao Dai back panel onto independent HipsBackGearHolder (never pitches with hips_gear_holder!)
	if gtype == "ao_dai_panels" and hips_back_h != null:
		var mi_back := MeshInstance3D.new()
		mi_back.name = "UniformGearMesh_ao_dai_panels_back"
		mi_back.layers = rig_layers
		mi_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_back.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi_back.mesh = _get_or_build_gear_mesh(cache_key + "_back", body_key, "ao_dai_panels_back", main_col, accent_col, board_style, rcode, is_qncn)
		hips_back_h.add_child(mi_back)
		hips_back_h.visible = true
	# Split vendor_apron lower skirt flap onto HipsGearHolder so crouching/running never clips thighs!
	elif gtype == "vendor_apron" and hips_h != null:
		var mi_askirt := MeshInstance3D.new()
		mi_askirt.name = "UniformGearMesh_vendor_apron_skirt"
		mi_askirt.layers = rig_layers
		mi_askirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_askirt.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi_askirt.mesh = _get_or_build_gear_mesh(cache_key + "_skirt", body_key, "vendor_apron_skirt", main_col, accent_col, board_style, rcode, is_qncn)
		hips_h.add_child(mi_askirt)
		rig["active_proc_hips_gear"] = "vendor_apron_skirt"
		hips_h.visible = not use_poncho


static func _append_vpa_shoulder_boards(
	st: SurfaceTool,
	shld_x: float,
	shld_dy: float,
	is_fem: bool,
	is_child: bool,
	board_style: String,
	rank_code: String,
	is_qncn: bool,
	compact: bool,
	x_mult: float = 0.68,
	y_ofs: float = 0.024
) -> void:
	var c_gold := Color(0.95, 0.78, 0.22)
	var c_gold_hi := Color(0.99, 0.84, 0.26)
	var c_red := Color(0.84, 0.14, 0.16)
	var c_qncn := Color(0.92, 0.30, 0.48)
	var c_board := Color(0.08, 0.14, 0.28)
	match board_style:
		"air_force":
			c_board = Color(0.11, 0.30, 0.58)
		"coast_guard":
			c_board = Color(0.09, 0.22, 0.44)
		"crimson":
			c_board = Color(0.68, 0.12, 0.14)
		"marine":
			c_board = Color(0.18, 0.24, 0.15)
		_:
			c_board = Color(0.08, 0.14, 0.28)

	var s_len: float = (0.86 if is_fem else (0.78 if is_child else 1.0)) * (0.93 if compact else 1.0)
	var board_len: float = 0.118 * s_len
	var board_w: float = 0.046 * s_len
	var is_enlisted := (rank_code == "binh_nhi" or rank_code == "binh_nhat")
	var is_nco := (rank_code == "ha_si" or rank_code == "trung_si" or rank_code == "thuong_si")
	var c_border := c_red if is_enlisted else c_gold

	for sx_e: float in [-1.0, 1.0]:
		var ex := sx_e * (shld_x * x_mult)
		var ey := shld_dy + y_ofs
		var tilt := -sx_e * (0.23 if compact else 0.22)
		var ep_xf := Transform3D(Basis.from_euler(Vector3(0.0, 0.0, tilt)), Vector3(ex, ey, 0.0))

		# Shoulder board base, perimeter trim & recessed cloth field (zero z-fighting!)
		_append_box_xform(st, ep_xf, Vector3(0.0, 0.0, 0.0), Vector3(board_len, 0.011, board_w), c_board)
		_append_box_xform(st, ep_xf, Vector3(0.0, 0.0042, 0.0), Vector3(board_len + 0.004, 0.0045, board_w + 0.004), c_border)
		_append_box_xform(st, ep_xf, Vector3(0.0, 0.0058, 0.0), Vector3(board_len - 0.008, 0.0042, board_w - 0.008), c_board)

		# Brass uniform button at collar end (-sx_e)
		_append_cyl_xform(st, ep_xf, Vector3(-sx_e * (board_len * 0.41), 0.0102, 0.0), 0.0058 * s_len, 0.0060 * s_len, 0.0052, c_gold_hi, 8)

		# QNCN (Quan nhan chuyen nghiep) subtle pink/crimson longitudinal center stripe
		if is_qncn:
			_append_box_xform(st, ep_xf, Vector3(0.0, 0.0088, 0.0), Vector3(board_len - 0.016, 0.0026, 0.0072 * s_len), c_qncn)

		if is_enlisted or is_nco:
			var chev_count: int = 1
			if rank_code == "binh_nhat" or rank_code == "trung_si":
				chev_count = 2
			elif rank_code == "thuong_si":
				chev_count = 3
			var chev_step: float = 0.0145 * s_len
			var start_x: float = sx_e * (board_len * 0.18)
			if chev_count == 2:
				start_x = sx_e * (board_len * 0.09)
			elif chev_count == 3:
				start_x = sx_e * (board_len * 0.02)
			var arm_len: float = 0.0185 * s_len
			var arm_thk: float = (0.0036 if is_enlisted else 0.0052) * s_len
			var z_half: float = 0.0074 * s_len
			for ci in range(chev_count):
				var cx: float = start_x + sx_e * (float(ci) * chev_step)
				if is_enlisted:
					# Thin red-gold V-chevron: red backing + fine gold top ridge
					_append_box_xform(st, ep_xf, Vector3(cx, 0.0094, -z_half), Vector3(arm_thk * 1.45, 0.0026, arm_len), c_red, Vector3(0.0, -sx_e * 0.55, 0.0))
					_append_box_xform(st, ep_xf, Vector3(cx, 0.0094,  z_half), Vector3(arm_thk * 1.45, 0.0026, arm_len), c_red, Vector3(0.0,  sx_e * 0.55, 0.0))
					_append_box_xform(st, ep_xf, Vector3(cx, 0.0110, -z_half), Vector3(arm_thk, 0.0028, arm_len * 0.94), c_gold, Vector3(0.0, -sx_e * 0.55, 0.0))
					_append_box_xform(st, ep_xf, Vector3(cx, 0.0110,  z_half), Vector3(arm_thk, 0.0028, arm_len * 0.94), c_gold, Vector3(0.0,  sx_e * 0.55, 0.0))
				else:
					_append_box_xform(st, ep_xf, Vector3(cx, 0.0104, -z_half), Vector3(arm_thk, 0.0038, arm_len), c_gold, Vector3(0.0, -sx_e * 0.55, 0.0))
					_append_box_xform(st, ep_xf, Vector3(cx, 0.0104,  z_half), Vector3(arm_thk, 0.0038, arm_len), c_gold, Vector3(0.0,  sx_e * 0.55, 0.0))
		else:
			# Officer ranks (Cap Uy: 1 bar + 1..4 stars; Cap Ta: 2 bars + 1..4 stars; default officer_k08: 2 bars + 2 stars)
			var bar_count: int = 2
			var star_count: int = 2
			match rank_code:
				"thieu_uy":
					bar_count = 1; star_count = 1
				"trung_uy":
					bar_count = 1; star_count = 2
				"thuong_uy":
					bar_count = 1; star_count = 3
				"dai_uy":
					bar_count = 1; star_count = 4
				"thieu_ta":
					bar_count = 2; star_count = 1
				"trung_ta":
					bar_count = 2; star_count = 2
				"thuong_ta":
					bar_count = 2; star_count = 3
				"dai_ta":
					bar_count = 2; star_count = 4
				"thieu_tuong", "chuan_do_doc":
					bar_count = 0; star_count = 1
				_:
					bar_count = 2; star_count = 2

			var bar_w: float = board_w - 0.008
			var bar_thk: float = (0.0056 if star_count == 4 else 0.0064) * s_len
			var bar_h: float = 0.0044
			if bar_count >= 1:
				_append_box_xform(st, ep_xf, Vector3(sx_e * (board_len * 0.36), 0.0108, 0.0), Vector3(bar_thk, bar_h, bar_w), c_gold_hi)
			if bar_count >= 2:
				_append_box_xform(st, ep_xf, Vector3(sx_e * (board_len * 0.255), 0.0108, 0.0), Vector3(bar_thk, bar_h, bar_w), c_gold_hi)

			var star_mid_x: float = -sx_e * (0.0095 if bar_count >= 2 else 0.002) * s_len
			var star_r: float = (0.0076 if bar_count == 0 else 0.0062) * s_len
			var star_y: float = 0.0114
			var star_h: float = 0.0052
			match star_count:
				1:
					_append_cyl_xform(st, ep_xf, Vector3(star_mid_x, star_y, 0.0), star_r * 0.90, star_r, star_h, c_gold_hi, 5)
				2:
					_append_cyl_xform(st, ep_xf, Vector3(star_mid_x - sx_e * 0.010 * s_len, star_y, 0.0), star_r * 0.90, star_r, star_h, c_gold_hi, 5)
					_append_cyl_xform(st, ep_xf, Vector3(star_mid_x + sx_e * 0.010 * s_len, star_y, 0.0), star_r * 0.90, star_r, star_h, c_gold_hi, 5)
				3:
					_append_cyl_xform(st, ep_xf, Vector3(star_mid_x - sx_e * 0.011 * s_len, star_y, 0.0), star_r * 0.88, star_r, star_h, c_gold_hi, 5)
					_append_cyl_xform(st, ep_xf, Vector3(star_mid_x + sx_e * 0.009 * s_len, star_y, -0.0085 * s_len), star_r * 0.88, star_r, star_h, c_gold_hi, 5)
					_append_cyl_xform(st, ep_xf, Vector3(star_mid_x + sx_e * 0.009 * s_len, star_y,  0.0085 * s_len), star_r * 0.88, star_r, star_h, c_gold_hi, 5)
				4:
					# Authentic QĐNDVN 4-star straight centerline layout (Dai Uy / Dai Ta: 2 parallel bars + 4 crisp inline stars!)
					var r4: float = star_r * 0.78
					var x0_4: float = sx_e * 0.0135 * s_len
					var step_4: float = -sx_e * 0.0160 * s_len
					for si_4 in range(4):
						var sx_4: float = x0_4 + float(si_4) * step_4
						_append_cyl_xform(st, ep_xf, Vector3(sx_4, star_y + 0.0002, 0.0), r4 * 0.86, r4, star_h + 0.0002, c_gold_hi, 5)


static func _append_marine_chest_rank_patch(
	st: SurfaceTool,
	chest_rz: float,
	rank_code: String,
	is_qncn: bool
) -> void:
	# Compact Velcro VPA rank patch mounted cleanly on upper chest admin panel (clear of straps & radio!)
	var c_patch := Color(0.14, 0.19, 0.12)
	var c_gold := Color(0.92, 0.76, 0.24)
	var c_gold_hi := Color(0.98, 0.83, 0.26)
	var c_red := Color(0.80, 0.16, 0.16)
	var c_qncn := Color(0.90, 0.30, 0.48)
	var px: float = 0.016
	var py: float = 0.078
	var pz: float = -chest_rz - 0.041
	var pw: float = 0.068
	var ph: float = 0.040

	_append_box_colored(st, Vector3(px, py, pz), Vector3(pw + 0.005, ph + 0.005, 0.004), c_gold)
	_append_box_colored(st, Vector3(px, py, pz - 0.0015), Vector3(pw, ph, 0.004), c_patch)
	if is_qncn:
		_append_box_colored(st, Vector3(px, py, pz - 0.0036), Vector3(pw - 0.006, 0.0055, 0.0022), c_qncn)

	var is_enlisted := (rank_code == "binh_nhi" or rank_code == "binh_nhat")
	var is_nco := (rank_code == "ha_si" or rank_code == "trung_si" or rank_code == "thuong_si")
	if is_enlisted or is_nco:
		var n_ch: int = 1
		if rank_code == "binh_nhat" or rank_code == "trung_si":
			n_ch = 2
		elif rank_code == "thuong_si":
			n_ch = 3
		var c_ch := c_red if is_enlisted else c_gold
		var step_x: float = 0.0115
		var x0: float = px - float(n_ch - 1) * step_x * 0.5
		for ci in range(n_ch):
			var cx: float = x0 + float(ci) * step_x
			_append_box_colored(st, Vector3(cx, py + 0.0055, pz - 0.0045), Vector3(0.0042, 0.013, 0.0026), c_ch, Vector3(0.0, 0.0, 0.52))
			_append_box_colored(st, Vector3(cx, py - 0.0055, pz - 0.0045), Vector3(0.0042, 0.013, 0.0026), c_ch, Vector3(0.0, 0.0, -0.52))
	else:
		var bars: int = 1
		var stars: int = 1
		match rank_code:
			"thieu_uy":
				bars = 1; stars = 1
			"trung_uy":
				bars = 1; stars = 2
			"thuong_uy":
				bars = 1; stars = 3
			"dai_uy":
				bars = 1; stars = 4
			"thieu_ta":
				bars = 2; stars = 1
			"trung_ta":
				bars = 2; stars = 2
			"thuong_ta":
				bars = 2; stars = 3
			"dai_ta":
				bars = 2; stars = 4
			"thieu_tuong", "chuan_do_doc":
				bars = 0; stars = 1
			_:
				bars = 2; stars = 2
		# Horizontal lower bars + crisp straight row of stars above (standard K20 Velcro rank tab)
		if bars == 1:
			_append_box_colored(st, Vector3(px, py - 0.0115, pz - 0.0045), Vector3(pw - 0.008, 0.0046, 0.0030), c_gold_hi)
		elif bars >= 2:
			_append_box_colored(st, Vector3(px, py - 0.0135, pz - 0.0045), Vector3(pw - 0.008, 0.0044, 0.0030), c_gold_hi)
			_append_box_colored(st, Vector3(px, py - 0.0055, pz - 0.0045), Vector3(pw - 0.008, 0.0044, 0.0030), c_gold_hi)
		var sy: float = py if bars == 0 else (py + (0.0082 if bars >= 2 else 0.0058))
		var sr: float = 0.0062 if bars == 0 else 0.0046
		var star_rot := Vector3(PI * 0.5, 0.0, 0.0)
		match stars:
			1:
				_append_cyl_colored(st, Vector3(px, sy, pz - 0.0050), sr, sr, 0.0036, c_gold_hi, 5, star_rot)
			2:
				_append_cyl_colored(st, Vector3(px - 0.0095, sy, pz - 0.0050), sr, sr, 0.0036, c_gold_hi, 5, star_rot)
				_append_cyl_colored(st, Vector3(px + 0.0095, sy, pz - 0.0050), sr, sr, 0.0036, c_gold_hi, 5, star_rot)
			3:
				_append_cyl_colored(st, Vector3(px - 0.0155, sy, pz - 0.0050), sr, sr, 0.0036, c_gold_hi, 5, star_rot)
				_append_cyl_colored(st, Vector3(px, sy, pz - 0.0050), sr, sr, 0.0036, c_gold_hi, 5, star_rot)
				_append_cyl_colored(st, Vector3(px + 0.0155, sy, pz - 0.0050), sr, sr, 0.0036, c_gold_hi, 5, star_rot)
			4:
				var sr4: float = sr * 0.96
				for si_p in range(4):
					var sx_p: float = px - 0.0216 + float(si_p) * 0.0144
					_append_cyl_colored(st, Vector3(sx_p, sy, pz - 0.0050), sr4, sr4, 0.0038, c_gold_hi, 5, star_rot)


static func _get_or_build_gear_mesh(
	key: String,
	body_key: String,
	gear_type: String,
	main_col: Color,
	_accent_col: Color,
	board_style: String = "navy",
	rank_code: String = "",
	is_qncn: bool = false
) -> ArrayMesh:
	if _gear_mesh_cache.has(key):
		return _gear_mesh_cache[key] as ArrayMesh

	var mesh := ArrayMesh.new()
	var is_fem := (body_key == "female")
	var is_child := (body_key == "child")

	# Exact body metrics matched to get_variant_spec() in local Chest / Hips bone space
	var chest_rx: float = 0.124 if is_child else (0.150 if is_fem else 0.184)
	var chest_rz: float = 0.090 if is_child else (0.122 if is_fem else 0.120)
	var waist_rx: float = 0.114 if is_child else (0.122 if is_fem else 0.152)
	var waist_rz: float = 0.086 if is_child else (0.094 if is_fem else 0.108)
	var hip_rx: float = 0.118 if is_child else (0.160 if is_fem else 0.164)
	var hip_rz: float = 0.088 if is_child else (0.116 if is_fem else 0.116)
	var shld_x: float = 0.136 if is_child else (0.160 if is_fem else 0.195)
	var shld_dy: float = 0.106 if is_child else (0.142 if is_fem else 0.155)
	var neck_dy: float = 0.128 if is_child else (0.175 if is_fem else 0.190)
	var neck_r: float = 0.042 if is_child else (0.048 if is_fem else 0.058)
	var belt_y_chest: float = -0.173 if is_child else (-0.248 if is_fem else -0.273)

	var use_cloth := (
		gear_type == "marine_rig"
		or gear_type == "safety_vest"
		or gear_type == "medical_coat"
		or gear_type == "ao_dai_panels"
		or gear_type == "ao_dai_panels_back"
		or gear_type == "school_skirt"
		or gear_type == "female_skirt"
		or gear_type == "khan_ran"
		or gear_type == "vendor_apron"
		or gear_type == "vendor_apron_skirt"
	)
	var is_double_sided := (
		gear_type == "ao_dai_panels"
		or gear_type == "ao_dai_panels_back"
		or gear_type == "school_skirt"
		or gear_type == "female_skirt"
		or gear_type == "medical_coat"
		or gear_type == "vendor_apron"
		or gear_type == "vendor_apron_skirt"
	)
	var mat_key := "gear_mat_%s_%s" % ["cloth" if use_cloth else "metal", "ds" if is_double_sided else "ss"]
	var mat := _make_cached_mat(
		mat_key,
		Color.WHITE,
		"trousers_fabric.png" if use_cloth else "",
		use_cloth,
		0.80 if use_cloth else 0.34,
		0.02 if use_cloth else 0.42,
		true,
		Vector3(3.0, 3.0, 1.0) if use_cloth else Vector3.ONE
	)
	if is_double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

	var c_gold := Color(0.95, 0.78, 0.22)
	var c_navy := Color(0.08, 0.14, 0.28)
	var c_white := Color(0.96, 0.97, 0.99)
	var c_dark := Color(0.12, 0.13, 0.15)
	var c_steel := Color(0.78, 0.82, 0.86)

	match gear_type:
		"marine_rig":
			# K20 tactical vest + 4 STV-380 magazine pouches + left-shoulder radio + compact shoulder pads
			var c_olive := Color(0.22, 0.29, 0.18)
			var c_olive_d := Color(0.16, 0.22, 0.14)
			var c_pouch := Color(0.25, 0.32, 0.20)
			var c_web := Color(0.14, 0.18, 0.12)
			# Front & rear ballistic plate panels hugging torso cleanly outside chest_rz
			_append_box_colored(st, Vector3(0.0, -0.02, -chest_rz - 0.014), Vector3(chest_rx * 1.48, 0.31, 0.032), c_olive)
			_append_box_colored(st, Vector3(0.0, -0.01, chest_rz + 0.014), Vector3(chest_rx * 1.44, 0.32, 0.032), c_olive)
			# Upper chest admin panel + MOLLE horizontal webbing bands
			_append_box_colored(st, Vector3(0.0, 0.078, -chest_rz - 0.032), Vector3(chest_rx * 1.15, 0.068, 0.014), c_olive_d)
			for wy: float in [0.025, -0.025, -0.075]:
				_append_box_colored(st, Vector3(0.0, wy, -chest_rz - 0.032), Vector3(chest_rx * 1.44, 0.014, 0.008), c_web)
			# Side cummerbund straps wrapping ribs
			for sx_c: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_c * (chest_rx + 0.008), -0.085, 0.0), Vector3(0.022, 0.125, chest_rz * 2.04), c_olive_d)
				# Padded vest shoulder straps over collarbones
				_append_box_colored(st, Vector3(sx_c * (shld_x * 0.56), shld_dy + 0.020, 0.0), Vector3(0.054, 0.022, chest_rz * 1.72), c_olive_d)
				# Compact angled ballistic shoulder pads
				_append_box_colored(st, Vector3(sx_c * (shld_x * 0.94), shld_dy + 0.002, 0.0), Vector3(0.056, 0.064, 0.105), c_olive, Vector3(0.0, 0.0, -sx_c * 0.38))
				_append_box_colored(st, Vector3(sx_c * (shld_x * 0.98), shld_dy - 0.010, 0.0), Vector3(0.014, 0.044, 0.088), c_web, Vector3(0.0, 0.0, -sx_c * 0.38))
			# 4 STV-380 Magazine Pouches lined across front chest with angled flap covers
			var mag_span: float = chest_rx * 0.56
			for mi_idx in range(4):
				var fx := -mag_span + (float(mi_idx) / 3.0) * (mag_span * 2.0)
				var fz_off := -chest_rz - 0.038 + absf(fx) * 0.10
				_append_box_colored(st, Vector3(fx, -0.095, fz_off), Vector3(0.046, 0.128, 0.032), c_pouch)
				_append_box_colored(st, Vector3(fx, -0.046, fz_off - 0.014), Vector3(0.048, 0.040, 0.014), c_olive_d)
				_append_box_colored(st, Vector3(fx, -0.068, fz_off - 0.020), Vector3(0.018, 0.016, 0.008), c_dark)
			# Left-shoulder tactical radio (-X side): body + speaker grille + flexible whip antenna + PTT mic
			var rx_rad := -chest_rx * 0.64
			var rz_rad := -chest_rz - 0.038
			_append_box_colored(st, Vector3(rx_rad, 0.062, rz_rad), Vector3(0.044, 0.096, 0.028), c_dark)
			_append_box_colored(st, Vector3(rx_rad, 0.072, rz_rad - 0.016), Vector3(0.032, 0.040, 0.006), c_steel)
			_append_cyl_colored(st, Vector3(rx_rad - 0.012, 0.185, rz_rad + 0.004), 0.0035, 0.0055, 0.18, c_dark, 6, Vector3(0.14, 0.0, 0.10))
			_append_box_colored(st, Vector3(rx_rad + 0.038, 0.108, rz_rad + 0.006), Vector3(0.026, 0.038, 0.018), c_dark)
			if not rank_code.is_empty():
				_append_marine_chest_rank_patch(st, chest_rz, rank_code, is_qncn)

		"safety_vest":
			# 1-DC Offshore Hi-Vis Safety Vest hugging chest_rx/chest_rz + 2 horiz & 2 vert silver reflective strips
			# + chest ID card (+X) + left-shoulder clip-on ATEX UHF radio (-X, matching marine_rig so hands stay free!)
			var c_vest := main_col if (main_col.get_luminance() > 0.35) else Color(0.76, 0.94, 0.14)
			var is_orange_vest := (c_vest.r > 0.85 and c_vest.g < 0.65)
			var c_trim := Color(0.78, 0.96, 0.16) if is_orange_vest else Color(0.96, 0.42, 0.08)
			var c_refl := Color(0.90, 0.94, 0.98)
			var c_atex_yel := Color(0.96, 0.78, 0.08)
			var c_led_grn := Color(0.14, 0.94, 0.36)
			var c_id_blue := Color(0.10, 0.36, 0.78)
			var c_id_red := Color(0.86, 0.16, 0.16)
			# Center front zipper placket
			_append_box_colored(st, Vector3(0.0, -0.055, -chest_rz - 0.017), Vector3(0.014, 0.255, 0.012), c_dark)
			# Left & right contoured front vest panels + upper shoulder extensions + shoulder bridges
			for sx_v: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_v * (chest_rx * 0.41), -0.045, -chest_rz - 0.012), Vector3(chest_rx * 0.78, 0.275, 0.020), c_vest)
				_append_box_colored(st, Vector3(sx_v * (shld_x * 0.50), 0.105, -chest_rz - 0.006), Vector3(0.064, 0.105, 0.018), c_vest, Vector3(0.18, 0.0, 0.0))
				_append_box_colored(st, Vector3(sx_v * (shld_x * 0.52), shld_dy + 0.014, 0.004), Vector3(0.064, 0.016, chest_rz * 1.66), c_vest)
				# Side waist panels hugging ribs cleanly
				_append_box_colored(st, Vector3(sx_v * (chest_rx + 0.006), -0.095, 0.0), Vector3(0.018, 0.170, chest_rz * 2.02), c_vest)
				# Contrast hi-vis piping along lower front hem & side hem
				_append_box_colored(st, Vector3(sx_v * (chest_rx * 0.41), -0.184, -chest_rz - 0.013), Vector3(chest_rx * 0.80, 0.014, 0.022), c_trim)
				_append_box_colored(st, Vector3(sx_v * (chest_rx + 0.007), -0.182, 0.0), Vector3(0.020, 0.014, chest_rz * 2.04), c_trim)
			# Full back vest panel + lower back hem piping
			_append_box_colored(st, Vector3(0.0, -0.025, chest_rz + 0.012), Vector3(chest_rx * 1.54, 0.320, 0.020), c_vest)
			_append_box_colored(st, Vector3(0.0, -0.184, chest_rz + 0.013), Vector3(chest_rx * 1.56, 0.014, 0.022), c_trim)
			# 2 Horizontal Retroreflective Silver Strips wrapping front, sides & back cleanly (+4mm proud -> zero z-fighting!)
			for hy: float in [-0.035, -0.125]:
				for sx_h: float in [-1.0, 1.0]:
					_append_box_colored(st, Vector3(sx_h * (chest_rx * 0.42), hy, -chest_rz - 0.023), Vector3(chest_rx * 0.76, 0.034, 0.006), c_refl)
					_append_box_colored(st, Vector3(sx_h * (chest_rx + 0.016), hy, 0.0), Vector3(0.006, 0.034, chest_rz * 2.06), c_refl)
				_append_box_colored(st, Vector3(0.0, hy, chest_rz + 0.023), Vector3(chest_rx * 1.54, 0.034, 0.006), c_refl)
			# 2 Vertical Retroreflective Silver Strips running front chest -> over shoulders -> down back
			for sx_s: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_s * (shld_x * 0.48), 0.038, -chest_rz - 0.023), Vector3(0.032, 0.165, 0.006), c_refl)
				_append_box_colored(st, Vector3(sx_s * (shld_x * 0.52), shld_dy + 0.023, 0.004), Vector3(0.032, 0.006, chest_rz * 1.68), c_refl)
				_append_box_colored(st, Vector3(sx_s * (shld_x * 0.48), 0.038, chest_rz + 0.023), Vector3(0.032, 0.165, 0.006), c_refl)
			# Clear-sleeved Chest ID Card on right upper chest (+X side)
			var id_x := chest_rx * 0.48
			var id_y := 0.045
			var id_z := -chest_rz - 0.027
			_append_box_colored(st, Vector3(id_x, id_y, id_z), Vector3(0.056, 0.072, 0.006), c_dark)
			_append_box_colored(st, Vector3(id_x, id_y, id_z - 0.003), Vector3(0.048, 0.062, 0.004), c_white)
			_append_box_colored(st, Vector3(id_x, id_y + 0.021, id_z - 0.005), Vector3(0.044, 0.012, 0.002), c_id_blue)
			_append_box_colored(st, Vector3(id_x - 0.010, id_y + 0.001, id_z - 0.005), Vector3(0.016, 0.020, 0.002), Color(0.24, 0.48, 0.68))
			_append_box_colored(st, Vector3(id_x, id_y - 0.021, id_z - 0.005), Vector3(0.040, 0.007, 0.002), c_id_red)
			# Left-shoulder clip-on ATEX UHF Radio (-X side, matching marine_rig placement so hands remain free!)
			var rx_atex := -chest_rx * 0.62
			var rz_atex := -chest_rz - 0.030
			_append_box_colored(st, Vector3(rx_atex, 0.058, rz_atex), Vector3(0.040, 0.088, 0.026), c_atex_yel)
			_append_box_colored(st, Vector3(rx_atex, 0.058, rz_atex + 0.002), Vector3(0.044, 0.076, 0.020), c_dark)
			_append_box_colored(st, Vector3(rx_atex, 0.068, rz_atex - 0.014), Vector3(0.028, 0.034, 0.005), c_steel)
			_append_sphere_colored(st, Vector3(rx_atex + 0.008, 0.104, rz_atex - 0.004), 0.0045, c_led_grn, 6, 5)
			_append_cyl_colored(st, Vector3(rx_atex - 0.011, 0.152, rz_atex + 0.003), 0.0035, 0.0055, 0.115, c_dark, 6, Vector3(0.12, 0.0, 0.10))
			_append_box_colored(st, Vector3(rx_atex + 0.034, 0.104, rz_atex + 0.006), Vector3(0.024, 0.034, 0.016), c_dark)
			_append_box_colored(st, Vector3(rx_atex + 0.034, 0.114, rz_atex - 0.003), Vector3(0.010, 0.008, 0.005), c_id_red)

		"officer_k08", "honor_guard":
			# Crisp 3D VPA Shoulder Epaulettes (exact rank_code + QNCN stripe) + Raised Brass Belt Buckle (+ Honor Guard kit!)
			var is_hg := (gear_type == "honor_guard")
			_append_vpa_shoulder_boards(st, shld_x, shld_dy, is_fem, is_child, board_style, rank_code, is_qncn, false, 0.68, 0.024)
			# Raised brass belt buckle at waist center
			var b_rz := (hip_rz + waist_rz) * 0.525
			_append_box_colored(st, Vector3(0.0, belt_y_chest, -b_rz - 0.012), Vector3(0.062, 0.048, 0.014), c_gold)
			_append_box_colored(st, Vector3(0.0, belt_y_chest, -b_rz - 0.018), Vector3(0.038, 0.028, 0.006), c_navy)
			_append_cyl_colored(st, Vector3(0.0, belt_y_chest, -b_rz - 0.021), 0.010, 0.010, 0.005, c_gold, 6, Vector3(PI * 0.5, 0.0, 0.0))
			if is_hg:
				# Crisp white ceremonial belt wrapping waist cleanly
				var b_rx := (hip_rx + waist_rx) * 0.535
				_append_box_colored(st, Vector3(0.0, belt_y_chest, -b_rz - 0.005), Vector3(b_rx * 1.98, 0.046, 0.014), c_white)
				_append_box_colored(st, Vector3(0.0, belt_y_chest, b_rz + 0.005), Vector3(b_rx * 1.98, 0.046, 0.014), c_white)
				for sx_b: float in [-1.0, 1.0]:
					_append_box_colored(st, Vector3(sx_b * (b_rx + 0.005), belt_y_chest, 0.0), Vector3(0.014, 0.046, b_rz * 2.04), c_white)
				# Gold braided aiguillette lanyard draping from right shoulder across upper right chest + 2 hanging aglets!
				var p0 := Vector3(shld_x * 0.66, shld_dy + 0.015, -0.020)
				var p1 := Vector3(shld_x * 0.72, shld_dy - 0.045, -chest_rz - 0.016)
				var p2 := Vector3(shld_x * 0.44, shld_dy - 0.118, -chest_rz - 0.022)
				var p3 := Vector3(0.032, shld_dy - 0.095, -chest_rz - 0.020)
				_append_tube_segment(st, p0, p1, 0.009, c_gold, 6)
				_append_tube_segment(st, p1, p2, 0.011, c_gold, 6)
				_append_tube_segment(st, p2, p3, 0.010, c_gold, 6)
				# Second graceful lower braided loop
				var p2b := Vector3(shld_x * 0.54, shld_dy - 0.165, -chest_rz - 0.022)
				var p3b := Vector3(0.036, shld_dy - 0.125, -chest_rz - 0.020)
				_append_tube_segment(st, p1, p2b, 0.008, c_gold, 6)
				_append_tube_segment(st, p2b, p3b, 0.008, c_gold, 6)
				# Twin brass aglet tips hanging neatly on right chest
				_append_cyl_colored(st, Vector3(0.046, shld_dy - 0.162, -chest_rz - 0.022), 0.005, 0.008, 0.042, c_gold, 6)
				_append_cyl_colored(st, Vector3(0.068, shld_dy - 0.172, -chest_rz - 0.022), 0.005, 0.008, 0.042, c_gold, 6)

		"medical_coat":
			# Tailored slim wrap-around white doctor lab coat hugging torso/hips (+-1.5cm clearance, open front!) + 3D Stethoscope!
			var c_coat := Color(0.95, 0.97, 0.99)
			var c_coat_sh := Color(0.86, 0.90, 0.94)
			var c_tube := Color(0.14, 0.17, 0.22)
			var mc_y: Array[float] = [
				-0.14 if is_fem else -0.16,
				-0.21 if is_fem else -0.23,
				-0.29 if is_fem else -0.32,
				-0.43 if is_fem else -0.46,
			]
			var mc_rx: Array[float] = [
				waist_rx + 0.012,
				(waist_rx + hip_rx) * 0.50 + 0.013,
				hip_rx + 0.015,
				hip_rx + 0.022,
			]
			var mc_rz: Array[float] = [
				waist_rz + 0.012,
				(waist_rz + hip_rz) * 0.50 + 0.013,
				hip_rz + 0.015,
				hip_rz + 0.022,
			]
			var mc_segs := 16
			var ang_open := 0.20
			for ri in range(3):
				var y0 := mc_y[ri]
				var y1 := mc_y[ri + 1]
				var rx0_c := mc_rx[ri]
				var rz0_c := mc_rz[ri]
				var rx1_c := mc_rx[ri + 1]
				var rz1_c := mc_rz[ri + 1]
				var v0_uv := float(ri) / 3.0
				var v1_uv := float(ri + 1) / 3.0
				for si in range(mc_segs):
					var f0 := float(si) / float(mc_segs)
					var f1 := float(si + 1) / float(mc_segs)
					var a0 := lerpf(ang_open, TAU - ang_open, f0)
					var a1 := lerpf(ang_open, TAU - ang_open, f1)
					var v00 := Vector3(sin(a0) * rx0_c, y0, -cos(a0) * rz0_c)
					var v01 := Vector3(sin(a1) * rx0_c, y0, -cos(a1) * rz0_c)
					var v10 := Vector3(sin(a0) * rx1_c, y1, -cos(a0) * rz1_c)
					var v11 := Vector3(sin(a1) * rx1_c, y1, -cos(a1) * rz1_c)
					var nrm := (v01 - v00).cross(v10 - v00).normalized()
					var col_c := c_coat if ri < 2 else c_coat.lerp(c_coat_sh, 0.25)
					st.set_color(col_c); st.set_normal(nrm); st.set_uv(Vector2(f0, v0_uv)); st.add_vertex(v00)
					st.set_color(col_c); st.set_normal(nrm); st.set_uv(Vector2(f0, v1_uv)); st.add_vertex(v10)
					st.set_color(col_c); st.set_normal(nrm); st.set_uv(Vector2(f1, v1_uv)); st.add_vertex(v11)
					st.set_color(col_c); st.set_normal(nrm); st.set_uv(Vector2(f0, v0_uv)); st.add_vertex(v00)
					st.set_color(col_c); st.set_normal(nrm); st.set_uv(Vector2(f1, v1_uv)); st.add_vertex(v11)
					st.set_color(col_c); st.set_normal(nrm); st.set_uv(Vector2(f1, v0_uv)); st.add_vertex(v01)
			# Fitted lower-front patch pockets seated flush on coat curve
			var pkt_y := mc_y[2] - 0.015
			for sx_m: float in [-1.0, 1.0]:
				var pkt_a := sx_m * 0.56
				var pkt_p := Vector3(sin(pkt_a) * (mc_rx[2] + 0.005), pkt_y, -cos(pkt_a) * (mc_rz[2] + 0.005))
				_append_box_colored(st, pkt_p, Vector3(0.072, 0.088, 0.007), c_coat_sh, Vector3(0.0, -pkt_a, 0.0))
			# 3D Medical Stethoscope draped naturally around neck (curved tubes behind neck + chestpiece & binaurals in front!)
			var st_y_nk := neck_dy - 0.006
			var st_y_sh := shld_dy + 0.018
			var st_z_bk := neck_r + 0.014
			var st_z_fr := -chest_rz - 0.016
			var st_x_nk := neck_r + 0.018
			var st_x_ch := chest_rx * 0.44
			# Behind-neck U-arc (5 smooth linked tube segments hugging nape & collarbones)
			var n0 := Vector3(-st_x_ch, st_y_sh - 0.045, st_z_fr)
			var n1 := Vector3(-st_x_nk, st_y_nk, -0.012)
			var n2 := Vector3(-st_x_nk * 0.72, st_y_nk + 0.004, st_z_bk)
			var n3 := Vector3(0.0, st_y_nk + 0.006, st_z_bk + 0.006)
			var n4 := Vector3(st_x_nk * 0.72, st_y_nk + 0.004, st_z_bk)
			var n5 := Vector3(st_x_nk, st_y_nk, -0.012)
			var n6 := Vector3(st_x_ch, st_y_sh - 0.045, st_z_fr)
			_append_tube_segment(st, n0, n1, 0.0075, c_tube, 6)
			_append_tube_segment(st, n1, n2, 0.0075, c_tube, 6)
			_append_tube_segment(st, n2, n3, 0.0075, c_tube, 6)
			_append_tube_segment(st, n3, n4, 0.0075, c_tube, 6)
			_append_tube_segment(st, n4, n5, 0.0075, c_tube, 6)
			_append_tube_segment(st, n5, n6, 0.0075, c_tube, 6)
			# Left hanging branch -> polished silver chestpiece bell & diaphragm on front left chest!
			var l_bot := Vector3(-st_x_ch * 0.92, -0.025, st_z_fr - 0.006)
			_append_tube_segment(st, n0, l_bot, 0.0072, c_tube, 6)
			_append_cyl_colored(st, l_bot + Vector3(0.0, -0.014, -0.006), 0.024, 0.024, 0.012, c_steel, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st, l_bot + Vector3(0.0, -0.014, -0.012), 0.018, 0.018, 0.005, c_dark, 10, Vector3(PI * 0.5, 0.0, 0.0))
			# Right hanging branch -> curved stainless binaurals + twin ear tips on front right chest!
			var r_mid := Vector3(st_x_ch * 0.95, 0.020, st_z_fr - 0.005)
			var r_ear_l := Vector3(st_x_ch * 0.72, -0.055, st_z_fr - 0.008)
			var r_ear_r := Vector3(st_x_ch * 1.18, -0.055, st_z_fr - 0.008)
			_append_tube_segment(st, n6, r_mid, 0.0072, c_tube, 6)
			_append_tube_segment(st, r_mid, r_ear_l, 0.0052, c_steel, 6)
			_append_tube_segment(st, r_mid, r_ear_r, 0.0052, c_steel, 6)
			_append_sphere_colored(st, r_ear_l, 0.009, c_dark, 8, 6)
			_append_sphere_colored(st, r_ear_r, 0.009, c_dark, 8, 6)
			if not rank_code.is_empty():
				# Fitted military doctor rank shoulder boards placed cleanly outside stethoscope neck tube!
				_append_vpa_shoulder_boards(st, shld_x, shld_dy, is_fem, is_child, board_style, rank_code, is_qncn, true, 0.72, 0.025)

		"none", "navy_k82", "air_force", "coast_guard":
			# Compact fitted VPA shoulder boards on duty/field uniforms (1 DC, zero shoulder clipping!)
			if not rank_code.is_empty():
				_append_vpa_shoulder_boards(st, shld_x, shld_dy, is_fem, is_child, board_style, rank_code, is_qncn, true, 0.68, 0.021)

		"ao_dai_panels":
			# Mounted on HipsGearHolder! Slim waist-fitted FRONT Vietnamese Ao Dai flap (exact main_col, zero pink washout!)
			var top_y := 0.045
			var bot_y := -0.39 if is_child else -0.56
			var top_w := hip_rx * 0.86
			var bot_w := hip_rx * 1.10
			var fz0 := -hip_rz - 0.002
			var fz1 := -hip_rz - 0.028
			_append_curved_panel(st, top_y, bot_y, top_w, bot_w, fz0, fz1, -1.0, main_col, main_col)

		"ao_dai_panels_back":
			# Mounted directly on HipsBackGearHolder! Independent BACK Ao Dai flap hanging naturally behind chair!
			var top_y := 0.045
			var bot_y := -0.39 if is_child else -0.56
			var top_w := hip_rx * 0.86
			var bot_w := hip_rx * 1.10
			var bz0 := hip_rz + 0.002
			var bz1 := hip_rz + 0.028
			_append_curved_panel(st, top_y, bot_y, top_w, bot_w, bz0, bz1, 1.0, main_col, main_col)

		"school_skirt", "female_skirt":
			# Mounted on HipsGearHolder! Clean pleated A-line skirt with zero thigh clipping!
			var c_sk := main_col.lerp(Color.WHITE, 0.08)
			var c_sk_sh := main_col.darkened(0.14)
			var top_y := 0.045
			var bot_y := -0.235 if is_child else (-0.315 if gear_type == "school_skirt" else -0.345)
			var rx0 := hip_rx * (1.14 if is_fem else 1.08)
			var rz0 := hip_rz * (1.18 if is_fem else 1.12)
			var rx1 := hip_rx * (1.46 if is_fem else 1.40)
			var rz1 := hip_rz * (1.60 if is_fem else 1.52)
			var segs := 18
			var rows := 4
			var pleat_amp := 0.011 if gear_type == "school_skirt" else 0.007
			for ri in range(rows):
				var f0 := float(ri) / float(rows)
				var f1 := float(ri + 1) / float(rows)
				var y0 := lerpf(top_y, bot_y, f0)
				var y1 := lerpf(top_y, bot_y, f1)
				var rx_a := lerpf(rx0, rx1, f0)
				var rz_a := lerpf(rz0, rz1, f0)
				var rx_b := lerpf(rx0, rx1, f1)
				var rz_b := lerpf(rz0, rz1, f1)
				for si in range(segs):
					var a0 := (float(si) / float(segs)) * TAU
					var a1 := (float(si + 1) / float(segs)) * TAU
					var p0_mod := 1.0 + pleat_amp * (1.0 if (si % 2 == 0) else -1.0) * f0 / maxf(rx0, 0.08)
					var p1_mod := 1.0 + pleat_amp * (1.0 if ((si + 1) % 2 == 0) else -1.0) * f0 / maxf(rx0, 0.08)
					var p0_b := 1.0 + pleat_amp * (1.0 if (si % 2 == 0) else -1.0) * f1 / maxf(rx0, 0.08)
					var p1_b := 1.0 + pleat_amp * (1.0 if ((si + 1) % 2 == 0) else -1.0) * f1 / maxf(rx0, 0.08)
					var v00 := Vector3(sin(a0) * rx_a * p0_mod, y0, -cos(a0) * rz_a * p0_mod)
					var v01 := Vector3(sin(a1) * rx_a * p1_mod, y0, -cos(a1) * rz_a * p1_mod)
					var v10 := Vector3(sin(a0) * rx_b * p0_b, y1, -cos(a0) * rz_b * p0_b)
					var v11 := Vector3(sin(a1) * rx_b * p1_b, y1, -cos(a1) * rz_b * p1_b)
					var col_seg := c_sk if (si % 2 == 0) else c_sk_sh
					var nrm := (v01 - v00).cross(v10 - v00).normalized()
					var u0 := float(si) / float(segs)
					var u1 := float(si + 1) / float(segs)
					st.set_color(col_seg); st.set_normal(nrm); st.set_uv(Vector2(u0, f0)); st.add_vertex(v00)
					st.set_color(col_seg); st.set_normal(nrm); st.set_uv(Vector2(u0, f1)); st.add_vertex(v10)
					st.set_color(col_seg); st.set_normal(nrm); st.set_uv(Vector2(u1, f1)); st.add_vertex(v11)
					st.set_color(col_seg); st.set_normal(nrm); st.set_uv(Vector2(u0, f0)); st.add_vertex(v00)
					st.set_color(col_seg); st.set_normal(nrm); st.set_uv(Vector2(u1, f1)); st.add_vertex(v11)
					st.set_color(col_seg); st.set_normal(nrm); st.set_uv(Vector2(u1, f0)); st.add_vertex(v01)
			# Crisp fitted elliptical waistband matching (rx0 * 1.01, rz0 * 1.01) -- zero front/back overhang!
			var wb_rx_t := rx0 * 1.01
			var wb_rz_t := rz0 * 1.01
			var wb_rx_b := rx0 * 1.02
			var wb_rz_b := rz0 * 1.02
			var wb_y_t := top_y + 0.002
			var wb_y_b := top_y - 0.030
			for si in range(segs):
				var a0 := (float(si) / float(segs)) * TAU
				var a1 := (float(si + 1) / float(segs)) * TAU
				var w00 := Vector3(sin(a0) * wb_rx_t, wb_y_t, -cos(a0) * wb_rz_t)
				var w01 := Vector3(sin(a1) * wb_rx_t, wb_y_t, -cos(a1) * wb_rz_t)
				var w10 := Vector3(sin(a0) * wb_rx_b, wb_y_b, -cos(a0) * wb_rz_b)
				var w11 := Vector3(sin(a1) * wb_rx_b, wb_y_b, -cos(a1) * wb_rz_b)
				var wnrm := (w01 - w00).cross(w10 - w00).normalized()
				var u0 := float(si) / float(segs)
				var u1 := float(si + 1) / float(segs)
				st.set_color(c_sk_sh); st.set_normal(wnrm); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(w00)
				st.set_color(c_sk_sh); st.set_normal(wnrm); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(w10)
				st.set_color(c_sk_sh); st.set_normal(wnrm); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(w11)
				st.set_color(c_sk_sh); st.set_normal(wnrm); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(w00)
				st.set_color(c_sk_sh); st.set_normal(wnrm); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(w11)
				st.set_color(c_sk_sh); st.set_normal(wnrm); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(w01)

		"khan_ran":
			# Authentic checkered Vietnamese fisherman scarf (Khan Ran) draped around neck!
			var c_blk := Color(0.10, 0.11, 0.13)
			var c_wht := Color(0.93, 0.92, 0.88)
			var nk_y := neck_dy - 0.012
			var nk_r := neck_r + 0.022
			var n_segs := 12
			for si in range(n_segs):
				var a0 := (float(si) / float(n_segs)) * TAU
				var a1 := (float(si + 1) / float(n_segs)) * TAU
				var p0 := Vector3(sin(a0) * nk_r, nk_y - (0.016 if cos(a0) > 0.2 else 0.0), -cos(a0) * nk_r)
				var p1 := Vector3(sin(a1) * nk_r, nk_y - (0.016 if cos(a1) > 0.2 else 0.0), -cos(a1) * nk_r)
				var sc_col := c_blk if (si % 2 == 0) else c_wht
				_append_tube_segment(st, p0, p1, 0.019, sc_col, 6)
			# Two hanging checkered scarf tails draping down front chest
			for tail_i in range(2):
				var side_t := -1.0 if tail_i == 0 else 1.0
				var base_x := side_t * (chest_rx * 0.26)
				for seg_j in range(5):
					var ty := nk_y - 0.042 - float(seg_j) * 0.044
					var tx := base_x + side_t * float(seg_j) * 0.008
					var tz := -chest_rz - 0.014 - (0.005 if seg_j == 0 else 0.0)
					var c_sq := c_blk if ((seg_j + tail_i) % 2 == 0) else c_wht
					_append_box_colored(st, Vector3(tx, ty, tz), Vector3(0.052, 0.046, 0.014), c_sq, Vector3(-0.04, 0.0, side_t * 0.06))

		"vendor_apron":
			# Upper cloth apron bib + curved neck strap + waist tie ending cleanly at waist (>= -0.24m -> zero thigh clip!)
			var c_ap := main_col
			var c_trim := main_col.lightened(0.18)
			var c_strap := main_col.darkened(0.16)
			var fz := -chest_rz - 0.014
			var bib_w := 0.20 if is_fem else 0.24
			# Contoured chest bib
			_append_box_colored(st, Vector3(0.0, 0.015, fz), Vector3(bib_w, 0.22, 0.014), c_ap)
			# Curved neck strap looping cleanly behind neck
			var ns_l := Vector3(-bib_w * 0.42, 0.120, fz + 0.004)
			var ns_r := Vector3(bib_w * 0.42, 0.120, fz + 0.004)
			var ns_bl := Vector3(-neck_r - 0.010, neck_dy - 0.008, neck_r + 0.010)
			var ns_br := Vector3(neck_r + 0.010, neck_dy - 0.008, neck_r + 0.010)
			_append_tube_segment(st, ns_l, ns_bl, 0.008, c_strap, 6)
			_append_tube_segment(st, ns_bl, ns_br, 0.008, c_strap, 6)
			_append_tube_segment(st, ns_br, ns_r, 0.008, c_strap, 6)
			# Fitted waist band + short waist hem (ends at Y=-0.205/-0.215m, strictly above -0.24m) + back tie knot
			var wy := -0.115 if is_fem else -0.125
			_append_box_colored(st, Vector3(0.0, wy, fz - 0.004), Vector3(waist_rx * 2.12, 0.034, 0.016), c_trim)
			_append_box_colored(st, Vector3(0.0, wy, waist_rz + 0.014), Vector3(waist_rx * 2.04, 0.032, 0.014), c_trim)
			for sx_a: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_a * (waist_rx + 0.014), wy, 0.0), Vector3(0.014, 0.032, waist_rz * 2.18), c_trim)
			_append_sphere_colored(st, Vector3(0.0, wy, waist_rz + 0.024), 0.018, c_trim, 8, 6)
			_append_box_colored(st, Vector3(0.0, wy - 0.048, -waist_rz - 0.020), Vector3(bib_w * 1.18, 0.074, 0.012), c_ap, Vector3(0.10, 0.0, 0.0))
			if not rank_code.is_empty():
				# Compact VPA shoulder boards on military cook uniform (fixes sub_4 rank promotion visual!)
				_append_vpa_shoulder_boards(st, shld_x, shld_dy, is_fem, is_child, board_style, rank_code, is_qncn, true, 0.68, 0.021)

		"vendor_apron_skirt":
			# Lower apron flap + center double pocket mounted on HipsGearHolder (pitches cleanly over thighs on crouch/run/sit!)
			var c_ap := main_col
			var c_trim := main_col.lightened(0.18)
			var top_y := 0.075 if is_fem else 0.095
			var bot_y := -0.220 if is_fem else -0.240
			var top_w := hip_rx * 0.92
			var bot_w := hip_rx * 1.08
			var fz0 := -hip_rz - 0.020
			var fz1 := -hip_rz - 0.044
			_append_curved_panel(st, top_y, bot_y, top_w, bot_w, fz0, fz1, -1.0, c_ap, c_ap)
			var pkt_w := (0.27 if is_fem else 0.31) * 0.62
			_append_box_colored(st, Vector3(0.0, top_y - 0.115, fz0 - 0.026), Vector3(pkt_w, 0.088, 0.010), c_trim, Vector3(0.08, 0.0, 0.0))
		_:
			pass

	st.commit(mesh)
	_gear_mesh_cache[key] = mesh
	return mesh


static func _append_tube_segment(st: SurfaceTool, p0: Vector3, p1: Vector3, rad: float, col: Color, segs: int = 6) -> void:
	var d := p1 - p0
	var ln := d.length()
	if ln < 0.0005:
		return
	var y_ax := d / ln
	var ref := Vector3.RIGHT if absf(y_ax.dot(Vector3.RIGHT)) < 0.92 else Vector3.FORWARD
	var x_ax := y_ax.cross(ref).normalized()
	var z_ax := x_ax.cross(y_ax).normalized()
	var b := Basis(x_ax, y_ax, z_ax)
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = ln
	cm.radial_segments = segs
	cm.rings = 1
	_append_prim_colored(st, cm, Transform3D(b, (p0 + p1) * 0.5), col)


static func _append_curved_panel(
	st: SurfaceTool,
	top_y: float,
	bot_y: float,
	top_w: float,
	bot_w: float,
	z_top: float,
	z_bot: float,
	z_sign: float,
	col_body: Color,
	col_hem: Color
) -> void:
	var rows := 4
	var cols := 6
	for ri in range(rows):
		var f0 := float(ri) / float(rows)
		var f1 := float(ri + 1) / float(rows)
		var y0 := lerpf(top_y, bot_y, f0)
		var y1 := lerpf(top_y, bot_y, f1)
		var w0 := lerpf(top_w, bot_w, f0)
		var w1 := lerpf(top_w, bot_w, f1)
		var z0 := lerpf(z_top, z_bot, f0)
		var z1 := lerpf(z_top, z_bot, f1)
		var row_col := col_hem if ri == (rows - 1) else col_body
		for ci in range(cols):
			var u0 := float(ci) / float(cols)
			var u1 := float(ci + 1) / float(cols)
			var a0 := (u0 - 0.5) * 2.0
			var a1 := (u1 - 0.5) * 2.0
			# Gentle arch curvature hugging waist/hips cleanly
			var arch0 := (1.0 - a0 * a0) * 0.016 * z_sign
			var arch1 := (1.0 - a1 * a1) * 0.016 * z_sign
			var v00 := Vector3(a0 * w0, y0, z0 + arch0)
			var v01 := Vector3(a1 * w0, y0, z0 + arch1)
			var v10 := Vector3(a0 * w1, y1, z1 + arch0)
			var v11 := Vector3(a1 * w1, y1, z1 + arch1)
			var nrm := Vector3(0.0, 0.0, z_sign)
			st.set_color(row_col); st.set_normal(nrm); st.set_uv(Vector2(u0, f0)); st.add_vertex(v00)
			st.set_color(row_col); st.set_normal(nrm); st.set_uv(Vector2(u0, f1)); st.add_vertex(v10)
			st.set_color(row_col); st.set_normal(nrm); st.set_uv(Vector2(u1, f1)); st.add_vertex(v11)
			st.set_color(row_col); st.set_normal(nrm); st.set_uv(Vector2(u0, f0)); st.add_vertex(v00)
			st.set_color(row_col); st.set_normal(nrm); st.set_uv(Vector2(u1, f1)); st.add_vertex(v11)
			st.set_color(row_col); st.set_normal(nrm); st.set_uv(Vector2(u1, f0)); st.add_vertex(v01)


static func _set_hat(
	rig: Dictionary,
	hat_type: String,
	hat_col: Color,
	hair_col: Color = Color(0.08, 0.07, 0.07),
	hair_style: String = ""
) -> void:
	var holder: Node3D = rig["hat_holder"]
	var head_hair_h: Node3D = rig.get("head_glb_hair_holder") as Node3D
	var flow_hair_h: Node3D = rig.get("hair_flow_holder") as Node3D
	var btype: String = str(rig.get("body_type", "male_adult"))
	var htype := hat_type if not hat_type.is_empty() else "none"
	if htype == "cap":
		htype = "field_cap"
	var hstyle := hair_style if (not hair_style.is_empty() and hair_style != "none") else ""
	# Support legacy callers passing hairstyle directly in `hat` (e.g. hat="pigtails" or hat="pa_flowing_wave")
	if hstyle.is_empty() and HAIR_STYLE_KEYS.has(htype):
		hstyle = htype
		htype = "none"
	# Female nurse wearing nurse_cap automatically gets neat low hair_bun baked into the same 1-DC mesh!
	if htype == "nurse_cap" and hstyle.is_empty() and (btype == "female_adult" or btype == "teen_female" or btype == "phuong_anh"):
		hstyle = "hair_bun"

	var is_glb_hair := (hstyle == "pa_flowing_wave" or hstyle == "pa_updo_bun")
	var is_glb_hat := (htype == "non_la" or htype == "sun_hat_wide")
	var rig_layers := _get_rig_layers(rig)
	var head_fit := _get_head_glb_fit(btype)
	var fit_pos: Vector3 = head_fit["pos"] as Vector3
	var fit_scale: Vector3 = head_fit["scale"] as Vector3

	# 1. Detached GLB Hair (Head crown + HairFlow wind-swaying tail!) kept independent of HatHolder
	#    so Phuong Anh can simultaneously wear pa_flowing_wave hair + sun_hat_wide & sleep without losing hair!
	var want_glb_hair_key := (btype + "_" + hstyle) if is_glb_hair else ""
	if is_glb_hat and (not hstyle.is_empty()) and (not is_glb_hair):
		# Procedural hair paired with a GLB hat (e.g., long_flowing + non_la) lives on head_glb_hair_holder!
		want_glb_hair_key = "proc_%s_%s_%s" % [btype, hstyle, _col_key(hair_col)]
	if str(rig.get("active_glb_hair", "")) != want_glb_hair_key:
		rig["active_glb_hair"] = want_glb_hair_key
		_clear_holder_children(head_hair_h)
		_clear_holder_children(flow_hair_h)
		if hstyle == "pa_flowing_wave":
			_attach_glb_accessory(head_hair_h, "Hair_PhuongAnh_Flowing", rig_layers, "", 0.72, 0.02, 0.16, fit_pos, fit_scale)
			_attach_glb_accessory(flow_hair_h, "Hair_PhuongAnh_FlowTail", rig_layers, "", 0.72, 0.02, 0.16, Vector3.ZERO, fit_scale)
		elif hstyle == "pa_updo_bun":
			_attach_glb_accessory(head_hair_h, "Hair_PhuongAnh_UpdoBun", rig_layers, "", 0.72, 0.02, 0.16, fit_pos, fit_scale)
		elif want_glb_hair_key.begins_with("proc_") and head_hair_h != null:
			var proc_h_key := "%s_none_%s_000000_%s" % [btype, hstyle, _col_key(hair_col)]
			var mi_ph := MeshInstance3D.new()
			mi_ph.name = "ProcHairMesh"
			mi_ph.layers = rig_layers
			mi_ph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_ph.visibility_range_end = GEAR_VISIBILITY_RANGE_END
			mi_ph.mesh = _get_or_build_hat_mesh(proc_h_key, "none", hat_col, hair_col, hstyle)
			match btype:
				"female_adult", "teen_female", "phuong_anh":
					mi_ph.position = Vector3(0.0, 0.140, 0.0)
					mi_ph.scale = Vector3(0.95, 0.95, 0.95)
				"child":
					mi_ph.position = Vector3(0.0, 0.130, 0.0)
					mi_ph.scale = Vector3(0.94, 0.94, 0.94)
				_:
					mi_ph.position = Vector3(0.0, 0.148, 0.0)
			head_hair_h.add_child(mi_ph)

	# 2. HatHolder (GLB hats Accessory_NonLa / Accessory_SunHat_Wide OR 1-DC procedural hat+hair combo)
	var proc_hstyle_in_hat := "" if (is_glb_hair or is_glb_hat) else hstyle
	var cache_key := "%s_%s_%s_%s_%s" % [btype, htype, proc_hstyle_in_hat, _col_key(hat_col), _col_key(hair_col)]
	rig["wearing_hat"] = (htype != "none")
	rig["wearing_wide_hat"] = (htype == "non_la" or htype == "sun_hat_wide" or htype == "fisherman_hat" or htype == "boonie_hat" or htype == "pith_helmet")
	if rig.get("active_hat", "") == cache_key:
		return
	rig["active_hat"] = cache_key

	for c in holder.get_children():
		c.queue_free()

	if htype == "none" and proc_hstyle_in_hat.is_empty():
		return

	if htype == "non_la":
		_attach_glb_accessory(holder, "Accessory_NonLa", rig_layers, "", 0.84, 0.0, 0.22, fit_pos, fit_scale)
		return
	if htype == "sun_hat_wide":
		_attach_glb_accessory(holder, "Accessory_SunHat_Wide", rig_layers, "", 0.80, 0.0, 0.22, fit_pos, fit_scale, true)
		return

	var mi := MeshInstance3D.new()
	mi.name = "HatMesh"
	mi.layers = rig_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 85.0 if (htype == "jet_helmet" or htype == "heli_helmet") else GEAR_VISIBILITY_RANGE_END
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.mesh = _get_or_build_hat_mesh(cache_key, htype, hat_col, hair_col, proc_hstyle_in_hat)
	# Scale & seat headgear/hair cleanly onto each body variant's head dimensions!
	match btype:
		"female_adult", "teen_female", "phuong_anh":
			mi.position = Vector3(0.0, 0.140, 0.0)
			mi.scale = Vector3(0.95, 0.95, 0.95)
		"child":
			mi.position = Vector3(0.0, 0.130, 0.0)
			mi.scale = Vector3(0.94, 0.94, 0.94)
		_:
			mi.position = Vector3(0.0, 0.148, 0.0)
	holder.add_child(mi)


static func _get_or_build_hat_mesh(
	key: String,
	hat_type: String,
	hat_col: Color,
	hair_col: Color,
	hair_style: String = ""
) -> ArrayMesh:
	if _hat_mesh_cache.has(key):
		return _hat_mesh_cache[key] as ArrayMesh

	var mesh := ArrayMesh.new()
	# Single-surface vertex-colored headgear + hairstyle combo (STRICTLY 1 DC per character!)
	var c_main := hat_col
	var c_visor := Color(0.05, 0.05, 0.07)
	var c_band := Color(0.07, 0.12, 0.26)
	var c_gold := Color(0.96, 0.78, 0.22)
	var c_red := Color(0.86, 0.14, 0.14)
	var c_white := Color(0.96, 0.97, 0.99)
	var c_steel := Color(0.70, 0.74, 0.78)

	var mat: StandardMaterial3D
	var ds_hat := (hat_type == "boonie_hat" or hat_type == "fisherman_hat" or hat_type == "pith_helmet")
	if hat_type == "helmet":
		mat = _make_cached_mat("hat_camo_helm_vc", Color.WHITE, "uniform_marine_camo.png", true, 0.72, 0.08, true)
	elif hat_type == "jet_helmet" or hat_type == "heli_helmet":
		mat = _make_cached_mat("hat_flight_helm_vc", Color.WHITE, "", false, 0.28, 0.16, true)
	elif hat_type == "hard_hat_white" or hat_type == "hard_hat_yellow" or hat_type == "hard_hat_red":
		mat = _make_cached_mat("hat_hardhat_vc", Color.WHITE, "", false, 0.28, 0.08, true)
	elif hat_type == "fisherman_hat" or hat_type == "boonie_hat":
		mat = _make_cached_mat("hat_cloth_vc_ds", Color.WHITE, "trousers_fabric.png", true, 0.82, 0.0, true, Vector3(3.0, 3.0, 1.0))
	elif ds_hat:
		mat = _make_cached_mat("hat_vc_std_ds", Color.WHITE, "", false, 0.50, 0.12, true)
	else:
		mat = _make_cached_mat("hat_vc_std", Color.WHITE, "", false, 0.50, 0.12, true)
	if ds_hat:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

	match hat_type:
		"none":
			pass
		"peaked_cap":
			# Authentic Vietnamese Navy/Officer Peaked Cap ("Mu Ke-Pi"):
			# Snug navy headband (r=0.103..0.105) + flared crown + curved gold chin cord + curved glossy visor + crisp gold star!
			_append_cyl_colored(st, Vector3(0.0, 0.024, 0.003), 0.105, 0.103, 0.048, c_band, 18)
			_append_cyl_colored(st, Vector3(0.0, 0.068, -0.002), 0.132, 0.106, 0.048, c_main, 20, Vector3(-0.06, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.093, -0.005), 0.117, 0.131, 0.015, c_main, 20, Vector3(-0.06, 0.0, 0.0))
			# Snug curved gold chin cord hugging front headband arc (5 linked segments, zero protruding ends!)
			for ci in range(5):
				var a0 := lerpf(-1.05, 1.05, float(ci) / 5.0)
				var a1 := lerpf(-1.05, 1.05, float(ci + 1) / 5.0)
				var r_c := 0.108
				_append_tube_segment(
					st,
					Vector3(sin(a0) * r_c, 0.015, 0.003 - cos(a0) * r_c),
					Vector3(sin(a1) * r_c, 0.015, 0.003 - cos(a1) * r_c),
					0.0065,
					c_gold,
					6
				)
			# Sculpted curved dark glossy visor hugging brow smoothly
			_append_box_colored(st, Vector3(0.0, 0.006, -0.118), Vector3(0.144, 0.010, 0.056), c_visor, Vector3(0.28, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, -0.003, -0.132), 0.072, 0.074, 0.010, c_visor, 16, Vector3(0.26, 0.0, 0.0))
			# Crisp Red-and-Gold Naval Star Emblem right above visor
			_append_cyl_colored(st, Vector3(0.0, 0.058, -0.109), 0.020, 0.020, 0.010, c_red, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.058, -0.114), 0.012, 0.012, 0.009, c_gold, 5, Vector3(PI * 0.5, 0.0, 0.0))

		"field_cap":
			# Sloped soft military patrol cap ("Mu Mem", +4mm rim & crown clearance for male/female hair) + curved visor + star
			_append_cyl_colored(st, Vector3(0.0, 0.038, 0.003), 0.106, 0.108, 0.068, c_main, 18, Vector3(-0.07, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.076, 0.005), 0.096, 0.106, 0.016, c_main.darkened(0.06), 18, Vector3(-0.07, 0.0, 0.0))
			# Curved visor (center bill + tapered outer flanks)
			_append_box_colored(st, Vector3(0.0, 0.012, -0.118), Vector3(0.130, 0.010, 0.058), c_main.darkened(0.08), Vector3(0.24, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.004, -0.130), 0.064, 0.066, 0.009, c_main.darkened(0.08), 14, Vector3(0.22, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.046, -0.107), 0.016, 0.016, 0.008, c_red, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.046, -0.111), 0.009, 0.009, 0.008, c_gold, 5, Vector3(PI * 0.5, 0.0, 0.0))

		"helmet":
			# Authentic PASGT / A2 Ballistic Helmet raised +0.028m (Y) with slightly upturned brow brim (NEVER covers eyes!)
			var c_camo := Color(0.84, 0.88, 0.80)
			var c_strap := Color(0.14, 0.17, 0.13)
			# Upper dome shell (+0.028m Y)
			_append_sphere_colored(st, Vector3(0.0, 0.050, 0.006), 0.114, c_camo, 18, 10)
			# Flared lower ear-guard & nape rim (+0.028m Y, front brim tilted gently up +0.18 rad -> +4.0cm clear over eyes!)
			_append_cyl_colored(st, Vector3(0.0, 0.010, 0.010), 0.114, 0.122, 0.056, c_camo, 18, Vector3(0.18, 0.0, 0.0))
			# Subtle upturned front brow lip visor above forehead
			_append_cyl_colored(st, Vector3(0.0, 0.022, -0.036), 0.102, 0.110, 0.016, c_camo.darkened(0.06), 14, Vector3(0.20, 0.0, 0.0))
			# Nape rear guard extension
			_append_box_colored(st, Vector3(0.0, -0.014, 0.108), Vector3(0.165, 0.044, 0.026), c_camo, Vector3(-0.22, 0.0, 0.0))
			# Snug elastic camo retention band wrapping around dome (+0.028m Y)
			_append_cyl_colored(st, Vector3(0.0, 0.052, 0.006), 0.116, 0.117, 0.016, c_strap, 18, Vector3(0.12, 0.0, 0.0))
			# V-shaped ballistic chinstrap anchored inside raised ear-guard and hugging cheeks cleanly under chin
			for sx_h: float in [-1.0, 1.0]:
				var ear_p := Vector3(sx_h * 0.104, -0.008, 0.008)
				var jaw_p := Vector3(sx_h * 0.072, -0.106, -0.026)
				var chn_p := Vector3(0.0, -0.132, -0.046)
				_append_tube_segment(st, ear_p, jaw_p, 0.0055, c_strap, 5)
				_append_tube_segment(st, jaw_p, chn_p, 0.0055, c_strap, 5)

		"sailor_cap":
			# Classic Vietnamese Navy White Sailor Cap ("Mu Hai Quan", r=0.104..0.106, cz=+0.004) + 2 trailing nape ribbons!
			_append_cyl_colored(st, Vector3(0.0, 0.018, 0.004), 0.106, 0.104, 0.038, c_band, 18)
			_append_cyl_colored(st, Vector3(0.0, 0.056, 0.004), 0.122, 0.106, 0.044, c_white, 20)
			_append_cyl_colored(st, Vector3(0.0, 0.080, 0.004), 0.112, 0.121, 0.012, c_white, 20)
			# Gold front naval headband lettering strip
			for ci in range(3):
				var a0 := lerpf(-0.62, 0.62, float(ci) / 3.0)
				var a1 := lerpf(-0.62, 0.62, float(ci + 1) / 3.0)
				_append_tube_segment(
					st,
					Vector3(sin(a0) * 0.107, 0.018, 0.004 - cos(a0) * 0.107),
					Vector3(sin(a1) * 0.107, 0.018, 0.004 - cos(a1) * 0.107),
					0.0042,
					c_gold,
					5
				)
			# 2 iconic trailing dark-navy silk ribbons cascading behind nape with gold anchor tips!
			for sx_r: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_r * 0.024, -0.042, 0.118), Vector3(0.022, 0.115, 0.006), c_band, Vector3(0.18, 0.0, sx_r * 0.16))
				_append_box_colored(st, Vector3(sx_r * 0.034, -0.096, 0.129), Vector3(0.020, 0.014, 0.007), c_gold, Vector3(0.18, 0.0, sx_r * 0.16))

		"pith_helmet":
			# Authentic QDNDVN Curved Pith Helmet ("Mu Coi") + military star insignia
			var c_pith := c_main if (c_main.g > c_main.b + 0.04 and c_main.r < 0.7) else Color(0.28, 0.39, 0.22)
			var c_pith_rim := c_pith.darkened(0.14)
			var c_leather := Color(0.18, 0.13, 0.09)
			# High rounded dome + apex ventilation cap
			_append_sphere_colored(st, Vector3(0.0, 0.042, 0.002), 0.110, c_pith, 18, 10)
			_append_cyl_colored(st, Vector3(0.0, 0.020, 0.002), 0.111, 0.114, 0.042, c_pith, 18)
			_append_cyl_colored(st, Vector3(0.0, 0.150, 0.002), 0.014, 0.018, 0.012, c_pith_rim, 10)
			# Wide sloping curved brim all around (slightly elongated front-to-back!)
			_append_cyl_colored(st, Vector3(0.0, -0.002, -0.004), 0.112, 0.172, 0.038, c_pith, 20)
			_append_cyl_colored(st, Vector3(0.0, -0.020, -0.004), 0.172, 0.174, 0.008, c_pith_rim, 20)
			# Leather band & front red-gold military star
			_append_cyl_colored(st, Vector3(0.0, 0.016, 0.002), 0.116, 0.116, 0.015, c_leather, 18)
			_append_cyl_colored(st, Vector3(0.0, 0.056, -0.106), 0.020, 0.020, 0.010, c_red, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.056, -0.111), 0.012, 0.012, 0.008, c_gold, 5, Vector3(PI * 0.5, 0.0, 0.0))

		"boonie_hat":
			# Fisherman / coastal soft boonie hat ("Mu Tai Beo", +4mm rim & crown clearance) + floppy brim + chin cord
			var c_boo := c_main if c_main.get_luminance() < 0.85 else Color(0.46, 0.42, 0.30)
			var c_boo_b := c_boo.darkened(0.20)
			_append_cyl_colored(st, Vector3(0.0, 0.048, 0.002), 0.102, 0.110, 0.074, c_boo, 18)
			_append_cyl_colored(st, Vector3(0.0, 0.018, 0.002), 0.111, 0.112, 0.018, c_boo_b, 18)
			# Sloping floppy circular brim
			_append_cyl_colored(st, Vector3(0.0, -0.004, 0.002), 0.110, 0.188, 0.032, c_boo, 20)
			# Relaxed hanging chin cord
			for sx_bc: float in [-1.0, 1.0]:
				_append_tube_segment(st, Vector3(sx_bc * 0.100, -0.016, -0.010), Vector3(sx_bc * 0.042, -0.145, -0.048), 0.0042, c_boo_b, 5)
			_append_sphere_colored(st, Vector3(0.0, -0.155, -0.056), 0.009, c_boo_b, 6, 5)

		"nurse_cap":
			# Crisp starched white folded nurse cap with red medical cross & navy upper trim!
			_append_box_colored(st, Vector3(0.0, 0.088, -0.010), Vector3(0.148, 0.064, 0.018), c_white, Vector3(-0.18, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.072, 0.022), Vector3(0.132, 0.042, 0.054), c_white.darkened(0.04), Vector3(-0.12, 0.0, 0.0))
			# Folded wing flaps on left & right
			for sx_n: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_n * 0.078, 0.082, 0.008), Vector3(0.018, 0.052, 0.056), c_white, Vector3(-0.14, sx_n * 0.25, -sx_n * 0.18))
			# Navy upper trim line & crisp Red Cross emblem on front face
			_append_box_colored(st, Vector3(0.0, 0.114, -0.015), Vector3(0.146, 0.009, 0.020), c_band, Vector3(-0.18, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.086, -0.022), Vector3(0.010, 0.030, 0.006), c_red, Vector3(-0.18, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.086, -0.022), Vector3(0.030, 0.010, 0.006), c_red, Vector3(-0.18, 0.0, 0.0))

		"comms_headset":
			# Dual cushioned earcups + padded top headband + boom mic for ATC / Radar / UAV operators!
			var c_hs := Color(0.14, 0.15, 0.18)
			var c_pad := Color(0.08, 0.09, 0.11)
			# Curved overhead headband (6 segments arching cleanly over crown)
			for hi in range(6):
				var a0 := lerpf(-1.42, 1.42, float(hi) / 6.0)
				var a1 := lerpf(-1.42, 1.42, float(hi + 1) / 6.0)
				var p0 := Vector3(sin(a0) * 0.106, -0.025 + cos(a0) * 0.112, 0.006)
				var p1 := Vector3(sin(a1) * 0.106, -0.025 + cos(a1) * 0.112, 0.006)
				_append_tube_segment(st, p0, p1, 0.0095, c_hs, 6)
			# Left & right cushioned earcups seated cleanly over ears
			for sx_c: float in [-1.0, 1.0]:
				_append_cyl_colored(st, Vector3(sx_c * 0.108, -0.048, 0.006), 0.032, 0.032, 0.024, c_pad, 12, Vector3(0.0, 0.0, PI * 0.5))
				_append_cyl_colored(st, Vector3(sx_c * 0.120, -0.048, 0.006), 0.026, 0.022, 0.016, c_hs, 12, Vector3(0.0, 0.0, PI * 0.5))
				_append_cyl_colored(st, Vector3(sx_c * 0.128, -0.048, 0.006), 0.012, 0.012, 0.006, c_steel, 8, Vector3(0.0, 0.0, PI * 0.5))
			# Curved left-side boom microphone + dark foam windscreen near corner of mouth
			var m0 := Vector3(-0.120, -0.056, -0.004)
			var m1 := Vector3(-0.104, -0.086, -0.072)
			var m2 := Vector3(-0.040, -0.098, -0.108)
			_append_tube_segment(st, m0, m1, 0.0042, c_steel, 5)
			_append_tube_segment(st, m1, m2, 0.0042, c_steel, 5)
			_append_sphere_colored(st, m2, 0.011, c_pad, 8, 6)

		"fisherman_hat":
			# Authentic Vietnamese Conical Hat ("Non La") with bamboo rim & silk chin strap!
			var c_leaf := Color(0.88, 0.79, 0.56)
			var c_rim := Color(0.72, 0.60, 0.36)
			_append_cyl_colored(st, Vector3(0.0, 0.088, 0.0), 0.014, 0.255, 0.165, c_leaf, 22)
			_append_cyl_colored(st, Vector3(0.0, 0.008, 0.0), 0.258, 0.258, 0.014, c_rim, 22)
			_append_box_colored(st, Vector3(-0.088, -0.068, -0.010), Vector3(0.009, 0.135, 0.010), c_red, Vector3(0.0, 0.0, 0.20))
			_append_box_colored(st, Vector3( 0.088, -0.068, -0.010), Vector3(0.009, 0.135, 0.010), c_red, Vector3(0.0, 0.0, -0.20))

		"hard_hat_white", "hard_hat_yellow", "hard_hat_red":
			# 1-DC Offshore Industrial Safety Hard Hat (EN 397 / MSA V-Gard style):
			# Dome shell + top structural ridge + curved front brim + rear nape lip + front hi-vis emblem + 4-pt chinstrap!
			# Clears eyes (+3.5cm) & female ponytail/hair_bun (rear rim seated at Y >= +0.002m!)
			var c_shell := Color(0.96, 0.97, 0.99)
			var c_rim_sh := Color(0.84, 0.87, 0.91)
			var c_emb_bg := Color(0.10, 0.34, 0.76)
			var c_emb_fg := c_gold
			if hat_type == "hard_hat_yellow":
				c_shell = Color(0.96, 0.78, 0.08)
				c_rim_sh = Color(0.84, 0.64, 0.04)
				c_emb_bg = Color(0.10, 0.16, 0.28)
				c_emb_fg = Color(0.96, 0.44, 0.08)
			elif hat_type == "hard_hat_red":
				c_shell = Color(0.86, 0.14, 0.14)
				c_rim_sh = Color(0.70, 0.10, 0.10)
				c_emb_bg = c_white
				c_emb_fg = Color(0.12, 0.74, 0.28)
			var c_strap := Color(0.14, 0.15, 0.18)
			var c_hivis := Color(0.84, 0.96, 0.22)
			# 1. Upper HDPE dome shell & lower cylindrical skirt
			_append_sphere_colored(st, Vector3(0.0, 0.048, 0.004), 0.116, c_shell, 18, 10)
			_append_cyl_colored(st, Vector3(0.0, 0.022, 0.004), 0.115, 0.118, 0.044, c_shell, 18)
			# 2. Iconic top structural spine ridge + tapered front/rear slopes + twin rain-trough flanking ribs
			_append_box_colored(st, Vector3(0.0, 0.156, 0.002), Vector3(0.030, 0.026, 0.155), c_shell)
			_append_box_colored(st, Vector3(0.0, 0.132, -0.072), Vector3(0.028, 0.022, 0.068), c_shell, Vector3(0.58, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.132, 0.078), Vector3(0.028, 0.022, 0.068), c_shell, Vector3(-0.58, 0.0, 0.0))
			for sx_rib: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_rib * 0.042, 0.138, 0.004), Vector3(0.010, 0.014, 0.130), c_rim_sh, Vector3(0.0, 0.0, -sx_rib * 0.34))
			# 3. Circumferential rain-gutter rim + curved front sun brim (-Z)
			_append_cyl_colored(st, Vector3(0.0, 0.005, 0.004), 0.118, 0.125, 0.012, c_rim_sh, 20)
			_append_box_colored(st, Vector3(0.0, 0.007, -0.116), Vector3(0.152, 0.011, 0.058), c_shell, Vector3(0.10, 0.0, 0.0))
			_append_cyl_colored(st, Vector3(0.0, 0.004, -0.132), 0.076, 0.078, 0.010, c_shell, 16, Vector3(0.08, 0.0, 0.0))
			# 4. Rear nape rain-drip lip + interior ratchet cradle (kept at Y >= +0.002 -> clears ponytail & hair_bun!)
			_append_box_colored(st, Vector3(0.0, 0.003, 0.118), Vector3(0.146, 0.012, 0.032), c_rim_sh, Vector3(-0.12, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.004, 0.106), Vector3(0.108, 0.014, 0.014), c_strap)
			_append_cyl_colored(st, Vector3(0.0, 0.004, 0.115), 0.010, 0.010, 0.008, c_steel, 8, Vector3(PI * 0.5, 0.0, 0.0))
			# 5. Front Hi-Vis Emblem Shield + Twin Temple Reflective Safety Decals
			_append_box_colored(st, Vector3(0.0, 0.064, -0.114), Vector3(0.044, 0.034, 0.007), c_hivis, Vector3(-0.26, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.064, -0.116), Vector3(0.034, 0.024, 0.008), c_emb_bg, Vector3(-0.26, 0.0, 0.0))
			if hat_type == "hard_hat_red":
				# HSE Safety Cross emblem on red fire/safety hard hat
				_append_box_colored(st, Vector3(0.0, 0.064, -0.119), Vector3(0.008, 0.018, 0.004), c_emb_fg, Vector3(-0.26, 0.0, 0.0))
				_append_box_colored(st, Vector3(0.0, 0.064, -0.119), Vector3(0.018, 0.008, 0.004), c_emb_fg, Vector3(-0.26, 0.0, 0.0))
			else:
				_append_box_colored(st, Vector3(0.0, 0.066, -0.119), Vector3(0.022, 0.008, 0.004), c_emb_fg, Vector3(-0.26, 0.0, 0.0))
				_append_box_colored(st, Vector3(0.0, 0.056, -0.117), Vector3(0.016, 0.006, 0.004), c_red, Vector3(-0.26, 0.0, 0.0))
			for sx_rf: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_rf * 0.116, 0.042, -0.016), Vector3(0.006, 0.016, 0.064), c_hivis, Vector3(0.0, sx_rf * 0.16, -sx_rf * 0.14))
			# 6. Offshore 4-Point Wind-Safe Chinstrap & Chin Cup hugging cheeks cleanly
			for sx_cs: float in [-1.0, 1.0]:
				var anc_f := Vector3(sx_cs * 0.106, 0.002, -0.012)
				var anc_b := Vector3(sx_cs * 0.106, 0.002, 0.034)
				var ear_j := Vector3(sx_cs * 0.098, -0.056, 0.002)
				var jaw_p := Vector3(sx_cs * 0.068, -0.110, -0.026)
				var chn_p := Vector3(0.0, -0.135, -0.046)
				_append_tube_segment(st, anc_f, ear_j, 0.0044, c_strap, 5)
				_append_tube_segment(st, anc_b, ear_j, 0.0044, c_strap, 5)
				_append_tube_segment(st, ear_j, jaw_p, 0.0048, c_strap, 5)
				_append_tube_segment(st, jaw_p, chn_p, 0.0048, c_strap, 5)
			_append_box_colored(st, Vector3(0.0, -0.137, -0.048), Vector3(0.034, 0.014, 0.022), c_strap)

		"jet_helmet":
			# V14.0.0 ZSh-7APN Fighter Flight Helmet (Su-30MK2): satin white shell, dark smoked visor, KM-34D oxygen mask & hose (1 DC!)
			var c_shell_j := Color(0.94, 0.95, 0.97)
			var c_shell_sh := Color(0.82, 0.85, 0.90)
			var c_dark_vis := Color(0.05, 0.08, 0.13)
			var c_mask := Color(0.11, 0.12, 0.14)
			var c_hose := Color(0.08, 0.09, 0.11)
			# Full-enclosure composite helmet dome + cheek/ear shells + brow visor cover
			_append_sphere_colored(st, Vector3(0.0, 0.024, 0.008), 0.122, c_shell_j, 18, 10)
			_append_cyl_colored(st, Vector3(0.0, -0.026, 0.014), 0.118, 0.116, 0.082, c_shell_j, 18)
			_append_box_colored(st, Vector3(0.0, 0.072, -0.044), Vector3(0.184, 0.068, 0.118), c_shell_sh, Vector3(-0.18, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.122, -0.018), Vector3(0.024, 0.016, 0.110), c_mask)
			# Dark curved anti-glare fighter visor across eyes
			_append_sphere_colored(st, Vector3(0.0, -0.004, -0.038), 0.106, c_dark_vis, 14, 8)
			_append_box_colored(st, Vector3(0.0, -0.004, -0.112), Vector3(0.168, 0.076, 0.036), c_dark_vis)
			# Earcup pods & cheek bayonet lock clips
			for sx_j: float in [-1.0, 1.0]:
				_append_cyl_colored(st, Vector3(sx_j * 0.118, -0.038, 0.006), 0.032, 0.034, 0.024, c_shell_sh, 10, Vector3(0.0, 0.0, PI * 0.5))
				_append_box_colored(st, Vector3(sx_j * 0.098, -0.072, -0.048), Vector3(0.024, 0.026, 0.056), c_steel, Vector3(0.0, -sx_j * 0.35, 0.0))
			# KM-34D oxygen mask covering nose/mouth + corrugated breathing hose curving down to chest
			_append_cyl_colored(st, Vector3(0.0, -0.082, -0.112), 0.034, 0.048, 0.076, c_mask, 10, Vector3(1.18, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, -0.086, -0.132), Vector3(0.064, 0.056, 0.042), c_mask)
			var h0 := Vector3(0.0, -0.108, -0.144)
			var h1 := Vector3(0.014, -0.148, -0.150)
			var h2 := Vector3(0.036, -0.188, -0.140)
			var h3 := Vector3(0.052, -0.228, -0.120)
			_append_tube_segment(st, h0, h1, 0.015, c_hose, 7)
			_append_tube_segment(st, h1, h2, 0.014, c_hose, 7)
			_append_tube_segment(st, h2, h3, 0.014, c_hose, 7)

		"heli_helmet":
			# V14.0.0 Aviation Helicopter / Maritime Patrol Helmet (EC-225 / VN-8618 / Ka-27PL / C-295): white/blue + visor + boom mic (1 DC!)
			var c_shell_h := Color(0.95, 0.96, 0.98)
			var c_blue_h := Color(0.11, 0.28, 0.58)
			var c_vis_h := Color(0.07, 0.10, 0.16)
			var c_pad_h := Color(0.10, 0.11, 0.14)
			# Crisp white dome + blue visor housing & twin naval-aviation side accent stripes
			_append_sphere_colored(st, Vector3(0.0, 0.028, 0.008), 0.120, c_shell_h, 18, 10)
			_append_cyl_colored(st, Vector3(0.0, -0.014, 0.014), 0.116, 0.116, 0.056, c_shell_h, 18)
			_append_box_colored(st, Vector3(0.0, 0.076, -0.040), Vector3(0.180, 0.062, 0.116), c_blue_h, Vector3(-0.18, 0.0, 0.0))
			_append_box_colored(st, Vector3(0.0, 0.122, -0.022), Vector3(0.026, 0.014, 0.105), c_shell_h)
			_append_box_colored(st, Vector3(0.0, 0.082, -0.098), Vector3(0.042, 0.014, 0.010), c_gold, Vector3(-0.22, 0.0, 0.0))
			# Tinted retractable half-visor across eyes (leaves lower face clear)
			_append_box_colored(st, Vector3(0.0, 0.004, -0.106), Vector3(0.162, 0.054, 0.036), c_vis_h)
			# Blue acoustic earcup housings + cushioned pads + side stripes + chinstrap
			for sx_h: float in [-1.0, 1.0]:
				_append_box_colored(st, Vector3(sx_h * 0.114, 0.024, 0.006), Vector3(0.010, 0.024, 0.128), c_blue_h)
				_append_cyl_colored(st, Vector3(sx_h * 0.112, -0.044, 0.008), 0.034, 0.034, 0.024, c_pad_h, 12, Vector3(0.0, 0.0, PI * 0.5))
				_append_cyl_colored(st, Vector3(sx_h * 0.124, -0.044, 0.008), 0.028, 0.024, 0.018, c_blue_h, 12, Vector3(0.0, 0.0, PI * 0.5))
				var ear_p := Vector3(sx_h * 0.104, -0.044, 0.004)
				var jaw_p := Vector3(sx_h * 0.068, -0.112, -0.028)
				var chn_p := Vector3(0.0, -0.136, -0.046)
				_append_tube_segment(st, ear_p, jaw_p, 0.0048, c_pad_h, 5)
				_append_tube_segment(st, jaw_p, chn_p, 0.0048, c_pad_h, 5)
			# Curved left-side flexible boom microphone + foam windscreen in front of mouth
			var bm0 := Vector3(-0.124, -0.054, -0.004)
			var bm1 := Vector3(-0.104, -0.086, -0.072)
			var bm2 := Vector3(-0.036, -0.098, -0.112)
			_append_tube_segment(st, bm0, bm1, 0.0045, c_steel, 5)
			_append_tube_segment(st, bm1, bm2, 0.0045, c_steel, 5)
			_append_sphere_colored(st, bm2, 0.012, c_pad_h, 8, 6)
		_:
			_append_cyl_colored(st, Vector3(0.0, 0.040, 0.0), 0.104, 0.104, 0.062, c_main, 14)

	# Append non-clipping female hairstyle into the SAME 1-DC mesh!
	if not hair_style.is_empty():
		var wearing_hat := (hat_type != "none")
		var c_hair := hair_col
		var c_hair_d := hair_col.darkened(0.14)
		match hair_style:
			"ponytail":
				# Sculpted arched tapered ponytail behind skull (seated lower at nape if wearing a cap!)
				var ty := -0.048 if wearing_hat else -0.008
				var tz := 0.106
				_append_cyl_colored(st, Vector3(0.0, ty, tz), 0.025, 0.025, 0.018, c_red, 10, Vector3(PI * 0.5, 0.0, 0.0))
				var pts_y: Array[float] = [ty, ty - 0.035, ty - 0.105, ty - 0.185, ty - 0.255]
				var pts_z: Array[float] = [tz + 0.012, tz + 0.052, tz + 0.068, tz + 0.060, tz + 0.048]
				var pts_r: Array[float] = [0.026, 0.034, 0.030, 0.022, 0.010]
				for pi in range(4):
					var p0 := Vector3(0.0, pts_y[pi], pts_z[pi])
					var p1 := Vector3(0.0, pts_y[pi + 1], pts_z[pi + 1])
					var d := p1 - p0
					var ln := d.length()
					if ln > 0.001:
						var y_ax := d / ln
						var x_ax := y_ax.cross(Vector3.FORWARD).normalized()
						var z_ax := x_ax.cross(y_ax).normalized()
						var cm := CylinderMesh.new()
						cm.top_radius = pts_r[pi + 1]
						cm.bottom_radius = pts_r[pi]
						cm.height = ln
						cm.radial_segments = 10
						cm.rings = 1
						_append_prim_colored(st, cm, Transform3D(Basis(x_ax, y_ax, z_ax), (p0 + p1) * 0.5), c_hair)
				_append_sphere_colored(st, Vector3(0.0, pts_y[4], pts_z[4]), 0.011, c_hair_d, 8, 6)

			"hair_bun":
				# Elegant low Vietnamese chignon ("toc bui thap") + gold hairclip -- clears nurse_cap & headsets cleanly!
				var by := -0.052 if wearing_hat else -0.040
				_append_sphere_colored(st, Vector3(0.0, by, 0.112), 0.046, c_hair, 14, 10)
				_append_cyl_colored(st, Vector3(0.0, by, 0.104), 0.048, 0.044, 0.024, c_hair_d, 12, Vector3(PI * 0.5, 0.0, 0.0))
				_append_box_colored(st, Vector3(0.0, by + 0.024, 0.146), Vector3(0.056, 0.011, 0.012), c_gold)

			"long_flowing":
				# Continuous softly curved solid back hair volume hugging V10 HumanoidFemale temples (rx ~ 0.080) + framing side locks!
				var lf_ys: Array[float] = [0.020, -0.052, -0.132, -0.212, -0.288]
				var lf_rxs: Array[float] = [0.081, 0.084, 0.087, 0.089, 0.084]
				var lf_rzs: Array[float] = [0.098, 0.108, 0.116, 0.124, 0.130]
				var lf_thk: Array[float] = [0.015, 0.020, 0.020, 0.017, 0.009]
				_append_curved_hair_shell(st, lf_ys, lf_rxs, lf_rzs, lf_thk, 1.28, 10, 0.048, c_hair, c_hair_d)
				# Two delicate curved tapered side locks hugging temples cleanly past ears down toward collarbone
				for sx_l: float in [-1.0, 1.0]:
					var sl_p0 := Vector3(sx_l * 0.080, -0.008, -0.002)
					var sl_p1 := Vector3(sx_l * 0.084, -0.068, -0.010)
					var sl_p2 := Vector3(sx_l * 0.086, -0.132, -0.014)
					var sl_p3 := Vector3(sx_l * 0.084, -0.184, -0.012)
					_append_tube_segment(st, sl_p0, sl_p1, 0.014, c_hair, 7)
					_append_tube_segment(st, sl_p1, sl_p2, 0.012, c_hair, 7)
					_append_tube_segment(st, sl_p2, sl_p3, 0.009, c_hair_d, 7)
					_append_sphere_colored(st, sl_p3, 0.009, c_hair_d, 7, 5)

			"bob_cut":
				# Modern chin-length Vietnamese bob hugging V10 female_adult & child temples snugly with open front face!
				var bb_ys: Array[float] = [0.022, -0.026, -0.076, -0.116]
				var bb_rxs: Array[float] = [0.087, 0.094, 0.092, 0.084]
				var bb_rzs: Array[float] = [0.098, 0.105, 0.103, 0.092]
				var bb_thk: Array[float] = [0.014, 0.018, 0.017, 0.011]
				_append_curved_hair_shell(st, bb_ys, bb_rxs, bb_rzs, bb_thk, 1.46, 10, 0.014, c_hair, c_hair_d)
				# Two soft tapered cheek-framing temple locks hugging outside cheekbones (z >= -0.022, never cutting cheeks/jaw!)
				for sx_b: float in [-1.0, 1.0]:
					var tl_p0 := Vector3(sx_b * 0.082, 0.004, -0.008)
					var tl_p1 := Vector3(sx_b * 0.086, -0.048, -0.018)
					var tl_p2 := Vector3(sx_b * 0.080, -0.100, -0.022)
					_append_tube_segment(st, tl_p0, tl_p1, 0.014, c_hair, 7)
					_append_tube_segment(st, tl_p1, tl_p2, 0.011, c_hair_d, 7)
					_append_sphere_colored(st, tl_p2, 0.010, c_hair_d, 7, 5)

			"pigtails":
				# Cute twin side hair buns / pigtails + crimson hair ribbons anchored flush to female_adult & child temples!
				var py := -0.036 if wearing_hat else -0.016
				for side_x: float in [-1.0, 1.0]:
					_append_sphere_colored(st, Vector3(side_x * 0.090, py, 0.024), 0.032, c_hair, 12, 8)
					_append_cyl_colored(st, Vector3(side_x * 0.098, py - 0.054, 0.032), 0.021, 0.012, 0.090, c_hair, 10, Vector3(0.0, 0.0, -side_x * 0.08))
					_append_cyl_colored(st, Vector3(side_x * 0.080, py + 0.008, 0.020), 0.021, 0.021, 0.015, c_red, 10, Vector3(0.0, 0.0, side_x * 0.6))

	st.commit(mesh)
	_hat_mesh_cache[key] = mesh
	return mesh


static func _append_hair_quad(st: SurfaceTool, v00: Vector3, v01: Vector3, v10: Vector3, v11: Vector3, col: Color) -> void:
	# Clockwise front-face winding in Godot: outward normal = (v11 - v00).cross(v10 - v00)
	var nrm := (v11 - v00).cross(v10 - v00)
	var nlen := nrm.length()
	nrm = (nrm / nlen) if nlen > 0.00001 else Vector3.BACK
	st.set_color(col); st.set_normal(nrm); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v00)
	st.set_color(col); st.set_normal(nrm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v10)
	st.set_color(col); st.set_normal(nrm); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v11)
	st.set_color(col); st.set_normal(nrm); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(v00)
	st.set_color(col); st.set_normal(nrm); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v11)
	st.set_color(col); st.set_normal(nrm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(v01)


static func _append_curved_hair_shell(
	st: SurfaceTool,
	ys: Array[float],
	rxs: Array[float],
	rzs: Array[float],
	thks: Array[float],
	ang_span: float,
	cols: int,
	edge_lift: float,
	c_hair: Color,
	c_hair_d: Color
) -> void:
	# Closed solid 3D curved back-and-sides hair shell (ang=0 is back +Z, +-ang_span stops at temples -> front face OPEN!)
	var n_rows := ys.size()
	if n_rows < 2 or cols < 2:
		return
	var outer: Array = []
	var inner: Array = []
	for ri in range(n_rows):
		var o_row: Array[Vector3] = []
		var i_row: Array[Vector3] = []
		var f_row := float(ri) / float(n_rows - 1)
		var y_base := ys[ri]
		var rx_o := rxs[ri]
		var rz_o := rzs[ri]
		var tk := thks[ri]
		var rx_i := maxf(0.055, rx_o - tk)
		var rz_i := maxf(0.055, rz_o - tk)
		for ci in range(cols + 1):
			var u := float(ci) / float(cols)
			var ang := lerpf(-ang_span, ang_span, u)
			var sa := sin(ang)
			var ca := cos(ang)
			# Graceful U/V lower hem taper: slightly shorter at outer sides than center back
			var side_t := absf(ang) / maxf(ang_span, 0.01)
			var y_here := y_base + edge_lift * (side_t * side_t) * f_row
			# Soft organic wave thickness fullness in back center
			var wave := 1.0 + 0.025 * cos(ang * 2.0) * sin(f_row * PI)
			o_row.append(Vector3(sa * rx_o * wave, y_here, ca * rz_o * wave))
			i_row.append(Vector3(sa * rx_i, y_here, ca * rz_i))
		outer.append(o_row)
		inner.append(i_row)

	# Outer surface (clockwise viewed from outside +Z -> v00, v10, v11 when ang increases - -> +)
	for ri in range(n_rows - 1):
		var f_mid := (float(ri) + 0.5) / float(n_rows - 1)
		var o0: Array = outer[ri]
		var o1: Array = outer[ri + 1]
		var i0: Array = inner[ri]
		var i1: Array = inner[ri + 1]
		var col_o := c_hair.lerp(c_hair_d, f_mid * 0.45)
		var col_i := c_hair_d
		for ci in range(cols):
			# At back (+Z), increasing ang goes -X -> +X (left -> right when viewed from +Z):
			# Outward normal = (o1[ci] - o0[ci]) x (o0[ci+1] - o0[ci]) -> pass (v00=o0[ci+1], v01=o0[ci], v10=o1[ci+1], v11=o1[ci])
			_append_hair_quad(st, o0[ci + 1], o0[ci], o1[ci + 1], o1[ci], col_o)
			# Inner surface (reversed winding so inward normal faces head/neck)
			_append_hair_quad(st, i0[ci], i0[ci + 1], i1[ci], i1[ci + 1], col_i)
		# Left side edge cap (ci = 0) & Right side edge cap (ci = cols)
		_append_hair_quad(st, o0[0], i0[0], o1[0], i1[0], col_i)
		_append_hair_quad(st, i0[cols], o0[cols], i1[cols], o1[cols], col_i)

	# Top cap (ri = 0) & Bottom hem cap (ri = n_rows - 1)
	var ot: Array = outer[0]
	var it: Array = inner[0]
	var ob: Array = outer[n_rows - 1]
	var ib: Array = inner[n_rows - 1]
	for ci in range(cols):
		_append_hair_quad(st, it[ci + 1], it[ci], ot[ci + 1], ot[ci], c_hair)
		_append_hair_quad(st, ob[ci + 1], ob[ci], ib[ci + 1], ib[ci], c_hair_d)


# ==============================================================================
# PROPS: MODERN STV-380 (3 FK MODES) & 30 CALIBRATED HANDHELD / DUAL-HAND PROPS
# ==============================================================================
static func set_hand_prop(rig: Dictionary, prop_type: String, offhand_prop: String = "") -> void:
	set_prop(rig, prop_type, offhand_prop)


static func _attach_offhand_mesh(l_holder: Node3D, off_type: String, rig_layers: int = 1) -> void:
	if l_holder == null or off_type.is_empty() or off_type == "none":
		return
	var mi := MeshInstance3D.new()
	mi.name = "PropLMesh_" + off_type
	mi.layers = rig_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
	match off_type:
		"open_book":
			mi.mesh = _get_or_build_prop_mesh("open_book")
			mi.position = PALM_CENTER_L
			mi.rotation = Vector3(0.75, 0.0, 0.0)
		"clipboard", "rugged_tablet":
			mi.mesh = _get_or_build_prop_mesh(off_type)
			mi.position = PALM_CENTER_L
			mi.rotation = Vector3(0.85, 0.0, 0.0)
		"marshalling_wands":
			mi.mesh = _get_or_build_prop_mesh("marshalling_wands")
			mi.position = PALM_CENTER_L
			mi.rotation = Vector3.ZERO
		_:
			mi.mesh = _get_or_build_prop_mesh(off_type)
			mi.position = PALM_CENTER_L
			mi.rotation = Vector3.ZERO
	l_holder.add_child(mi)


static func set_prop(rig: Dictionary, prop_type: String, offhand_prop: String = "") -> void:
	if rig.is_empty():
		return
	var p := prop_type if not prop_type.is_empty() else "none"
	var off_p := offhand_prop if not offhand_prop.is_empty() else "none"

	# Convenience single-string dual-prop aliases
	if p == "book_pen" or p == "study_kit":
		p = "pen"
		if off_p == "none":
			off_p = "open_book"
	elif p == "doctor_kit" or p == "clipboard_stethoscope":
		p = "stethoscope"
		if off_p == "none":
			off_p = "clipboard"

	if str(rig.get("active_prop", "")) == p and str(rig.get("active_offhand_prop", "none")) == off_p:
		return
	rig["active_prop"] = p
	rig["active_offhand_prop"] = off_p
	rig["offhand_auto_pose"] = ""
	rig["rifle_slung"] = false
	rig["rifle_mode"] = 0
	rig["salute_hiding_prop"] = false

	var r_holder: Node3D = rig["prop_holder"]
	var l_holder: Node3D = rig["prop_l_holder"]
	var c_holder: Node3D = rig["chest_prop_holder"]
	var g_holder: Node3D = rig.get("rifle_guard_holder") as Node3D
	var s_holder: Node3D = rig["rifle_sling_holder"]
	for h in [r_holder, l_holder, c_holder, g_holder, s_holder]:
		if h != null:
			for c in (h as Node3D).get_children():
				c.queue_free()
	if g_holder != null:
		g_holder.visible = false
	s_holder.visible = false
	l_holder.visible = false

	var umb_h: Node3D = rig.get("umbrella_holder") as Node3D
	var umb_open := (str(rig.get("weather_gear", "none")) == "umbrella") and (umb_h != null and umb_h.visible)
	r_holder.visible = not umb_open

	# Keep chest press camera & auto handheld DSLR strictly mutually exclusive (never 2 cameras at once!)
	var auto_cam_n: Node3D = rig.get("auto_camera_node") as Node3D
	if auto_cam_n != null and p == "camera_dslr":
		auto_cam_n.visible = false
	var chest_acc_p: Node3D = rig.get("chest_glb_acc_holder") as Node3D
	if chest_acc_p != null and str(rig.get("active_chest_glb", "")) == "Accessory_PressCamera":
		var use_poncho_p := (str(rig.get("weather_gear", "none")) == "poncho")
		var holding_dslr_p := (p == "camera_dslr") or bool(rig.get("press_shooting", false))
		chest_acc_p.visible = (not use_poncho_p) and (not holding_dslr_p)

	if p == "none" and off_p == "none":
		return

	var rig_layers := _get_rig_layers(rig)

	# Explicit offhand prop (e.g. set_prop(rig, "pen", "open_book") or set_prop(rig, "stethoscope", "clipboard"))
	if off_p != "none":
		_attach_offhand_mesh(l_holder, off_p, rig_layers)
		l_holder.visible = true
		rig["offhand_auto_pose"] = "always"

	if p == "none":
		return

	if p == "guitar":
		# Guitar mounted cleanly onto CHEST bone with neck angled UP-left (+12.6 deg)!
		var mi := MeshInstance3D.new()
		mi.name = "PropMesh_guitar"
		mi.layers = rig_layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi.mesh = _get_or_build_prop_mesh("guitar")
		mi.position = Vector3(0.02, -0.02, -0.175)
		mi.rotation = Vector3(0.08, 0.0, -0.22)
		c_holder.add_child(mi)
		return

	if p == "rifle":
		# Modern STV-380 Assault Rifle: 3 pre-attached carry modes (ONLY 1 DC visible at any instant!)
		var stv_mesh := _get_or_build_prop_mesh("rifle")
		# Mode 0: HandR patrol carry (walk / run / march -- +Z rail/optics UP & tilted gently forward!)
		var mi_hand := MeshInstance3D.new()
		mi_hand.name = "PropMesh_rifle_hand"
		mi_hand.layers = rig_layers
		mi_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_hand.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi_hand.mesh = stv_mesh
		mi_hand.position = PALM_CENTER_R
		mi_hand.rotation = Vector3(-0.1257, 0.8388, 1.6570)
		r_holder.add_child(mi_hand)

		# Mode 1: ChestAttach 2-hand chest-cross guard stance (left hip -> right shoulder)
		if g_holder != null:
			var mi_guard := MeshInstance3D.new()
			mi_guard.name = "PropMesh_rifle_guard"
			mi_guard.layers = rig_layers
			mi_guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_guard.visibility_range_end = GEAR_VISIBILITY_RANGE_END
			mi_guard.mesh = stv_mesh
			mi_guard.position = Vector3(-0.10, -0.17, -0.21)
			mi_guard.rotation = Vector3(-0.6987, -1.5708, 0.0153)
			g_holder.add_child(mi_guard)

		# Mode 2: ChestAttach back-slung rifle (+1.0cm off back + dark chest sling strap, 1 DC!)
		var mi_sling := MeshInstance3D.new()
		mi_sling.name = "PropMesh_rifle_sling"
		mi_sling.layers = rig_layers
		mi_sling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_sling.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi_sling.mesh = _get_or_build_prop_mesh("rifle_sling")
		mi_sling.position = Vector3.ZERO
		mi_sling.rotation = Vector3.ZERO
		s_holder.add_child(mi_sling)

		# Default to Mode 1 (guard) unless umbrella is open (Mode 2 sling)
		if umb_open:
			rig["rifle_mode"] = 2
			rig["rifle_slung"] = true
			r_holder.visible = false
			if g_holder != null:
				g_holder.visible = false
			s_holder.visible = true
		else:
			rig["rifle_mode"] = 1
			rig["rifle_slung"] = false
			r_holder.visible = false
			if g_holder != null:
				g_holder.visible = true
			s_holder.visible = false
		return

	if p == "open_book":
		# Open V-shaped book mounts cleanly on HandL for reading / studying!
		if off_p == "none":
			_attach_offhand_mesh(l_holder, "open_book", rig_layers)
			l_holder.visible = true
			rig["offhand_auto_pose"] = "always"
		return

	if p == "marshalling_wands":
		# Twin glowing orange aircraft marshalling wands mounted on BOTH HandR & HandL!
		var wand_mesh := _get_or_build_prop_mesh("marshalling_wands")
		var mi_wr := MeshInstance3D.new()
		mi_wr.name = "PropMesh_marshalling_wand_r"
		mi_wr.layers = rig_layers
		mi_wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_wr.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi_wr.mesh = wand_mesh
		mi_wr.position = PALM_CENTER_R
		mi_wr.rotation = Vector3.ZERO
		r_holder.add_child(mi_wr)
		if off_p == "none":
			_attach_offhand_mesh(l_holder, "marshalling_wands", rig_layers)
			l_holder.visible = true
			rig["offhand_auto_pose"] = "always"
		return

	if p == "umbrella":
		var mi_umb := MeshInstance3D.new()
		mi_umb.name = "PropMesh_umbrella"
		mi_umb.layers = rig_layers
		mi_umb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_umb.visibility_range_end = GEAR_VISIBILITY_RANGE_END
		mi_umb.mesh = _get_or_build_umbrella_mesh(0)
		mi_umb.position = Vector3(0.042, 0.055, 0.020)
		mi_umb.rotation = Vector3(1.56, 0.0, -0.06)
		r_holder.add_child(mi_umb)
		return

	# Standard HandR prop mounted at exact GLB palm center Vector3(+0.042, +0.058, +0.012)!
	var mi := MeshInstance3D.new()
	mi.name = "PropMesh_" + p
	mi.layers = rig_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
	mi.mesh = _get_or_build_prop_mesh(p)
	mi.position = PALM_CENTER_R

	match p:
		"tea_cup", "coffee_cup", "fish_tray", "watering_can", "mail_stamp", "stethoscope":
			mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		"walkie_talkie":
			mi.position = Vector3(0.042, 0.062, 0.016)
			mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		"clipboard", "rugged_tablet":
			mi.rotation = Vector3(0.85, 0.0, 0.0)
		"book":
			mi.rotation = Vector3(0.15, 0.0, 0.0)
		"smartphone":
			mi.position = Vector3(0.042, 0.065, 0.018)
			mi.rotation = Vector3(0.14, 0.0, 0.0)
		"cooking_pan":
			mi.rotation = Vector3(-0.45, 0.0, 0.0)
		"volleyball":
			mi.position = Vector3(0.042, 0.090, 0.012)
			mi.rotation = Vector3.ZERO
		"pen":
			mi.rotation = Vector3(1.245, 0.0, -0.838)
		"chalk":
			mi.rotation = Vector3(0.20, 0.0, 0.0)
		"broom":
			mi.rotation = Vector3(-0.648, 0.559, 1.836)
		"fishing_rod":
			mi.rotation = Vector3(0.58, 0.0, 0.0)
		"binoculars":
			mi.rotation = Vector3(0.158, 0.392, -0.671)
		"camera_dslr":
			mi.position = PALM_CENTER_R
			mi.rotation = Vector3(0.328, 0.380, -0.744)
		_:
			mi.rotation = Vector3.ZERO
	r_holder.add_child(mi)

	# Zero-alloc auto-pairing of offhand props for single-string callers ("pen" -> open_book, "stethoscope" -> clipboard)
	if off_p == "none":
		if p == "pen":
			_attach_offhand_mesh(l_holder, "open_book", rig_layers)
			l_holder.visible = false
			rig["offhand_auto_pose"] = "study"
		elif p == "stethoscope":
			_attach_offhand_mesh(l_holder, "clipboard", rig_layers)
			l_holder.visible = false
			rig["offhand_auto_pose"] = "doctor"


static func _append_stv380_geometry(st: SurfaceTool, root_xf: Transform3D = Transform3D.IDENTITY) -> void:
	# Modern Vietnamese STV-380 Assault Rifle (~340 tris, 1 DC):
	# Origin (0,0,0) = pistol grip center (rot_x=+0.32), +Y = barrel axis (0.87m total),
	# +Z = full-length top Picatinny rail, -Z = trigger guard & 3-segment curved 30-rd banana magazine!
	var c_steel := Color(0.11, 0.12, 0.14)
	var c_metal_hi := Color(0.19, 0.21, 0.24)
	var c_poly := Color(0.16, 0.19, 0.15)
	var c_mag := Color(0.13, 0.14, 0.15)
	var c_lens := Color(0.10, 0.24, 0.30)

	# 1. Ergonomic angled polymer pistol grip at origin (0,0,0)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.0, 0.0), Vector3(0.030, 0.102, 0.042), c_poly, Vector3(0.32, 0.0, 0.0))
	# 2. Trigger guard loop & curved trigger
	_append_box_xform(st, root_xf, Vector3(0.0, 0.056, -0.022), Vector3(0.016, 0.064, 0.007), c_steel)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.086, -0.002), Vector3(0.016, 0.008, 0.044), c_steel)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.048, -0.002), Vector3(0.006, 0.024, 0.010), c_metal_hi, Vector3(-0.30, 0.0, 0.0))
	# 3. Stamped steel receiver + dust top cover + full-length top Picatinny rail
	_append_box_xform(st, root_xf, Vector3(0.0, 0.095, 0.036), Vector3(0.040, 0.236, 0.056), c_steel)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.095, 0.072), Vector3(0.034, 0.226, 0.022), c_steel)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.188, 0.088), Vector3(0.022, 0.398, 0.011), c_metal_hi)
	# 4. Right-side upturned Galil/STV charging handle & fire selector lever
	_append_box_xform(st, root_xf, Vector3(0.026, 0.146, 0.056), Vector3(0.020, 0.014, 0.012), c_metal_hi)
	_append_box_xform(st, root_xf, Vector3(0.034, 0.146, 0.070), Vector3(0.010, 0.012, 0.022), c_metal_hi)
	_append_box_xform(st, root_xf, Vector3(0.023, 0.052, 0.036), Vector3(0.007, 0.044, 0.010), c_metal_hi, Vector3(0.18, 0.0, 0.0))
	# 5. Compact red-dot reflex optic + riser mount on top Picatinny rail
	_append_box_xform(st, root_xf, Vector3(0.0, 0.118, 0.100), Vector3(0.024, 0.046, 0.018), c_metal_hi)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.118, 0.118), Vector3(0.030, 0.068, 0.028), c_steel)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.153, 0.118), Vector3(0.022, 0.004, 0.020), c_lens)
	# 6. Modern folding skeleton polymer stock (hinge + upper/lower struts + rubber buttpad, ends y=-0.285!)
	_append_box_xform(st, root_xf, Vector3(0.0, -0.028, 0.046), Vector3(0.036, 0.026, 0.040), c_steel)
	_append_box_xform(st, root_xf, Vector3(0.0, -0.152, 0.054), Vector3(0.024, 0.236, 0.018), c_poly, Vector3(-0.04, 0.0, 0.0))
	_append_box_xform(st, root_xf, Vector3(0.0, -0.152, 0.012), Vector3(0.020, 0.244, 0.014), c_poly, Vector3(0.20, 0.0, 0.0))
	_append_box_xform(st, root_xf, Vector3(0.0, -0.274, 0.022), Vector3(0.034, 0.022, 0.112), c_mag)
	# 7. Vented olive polymer handguard + lower tactical rail + heat vent rib
	_append_box_xform(st, root_xf, Vector3(0.0, 0.305, 0.044), Vector3(0.044, 0.196, 0.056), c_poly)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.305, 0.074), Vector3(0.034, 0.186, 0.016), c_poly.darkened(0.12))
	_append_box_xform(st, root_xf, Vector3(0.0, 0.305, 0.012), Vector3(0.020, 0.168, 0.010), c_metal_hi)
	# 8. Steel barrel + gas tube + 45-deg AK/STV gas block + hooded front sight post + slotted flash hider (tip y=+0.585!)
	_append_cyl_xform(st, root_xf, Vector3(0.0, 0.482, 0.044), 0.010, 0.011, 0.184, c_steel, 8)
	_append_cyl_xform(st, root_xf, Vector3(0.0, 0.410, 0.070), 0.0085, 0.0085, 0.088, c_steel, 6)
	_append_box_xform(st, root_xf, Vector3(0.0, 0.448, 0.058), Vector3(0.022, 0.032, 0.038), c_steel, Vector3(-0.35, 0.0, 0.0))
	_append_box_xform(st, root_xf, Vector3(0.0, 0.456, 0.086), Vector3(0.018, 0.020, 0.026), c_metal_hi)
	_append_cyl_xform(st, root_xf, Vector3(0.0, 0.566, 0.044), 0.0125, 0.0125, 0.040, c_metal_hi, 8)
	# 9. 3-segment curved 30-round ribbed banana magazine + floorplate
	_append_box_xform(st, root_xf, Vector3(0.0, 0.165, -0.008), Vector3(0.028, 0.064, 0.072), c_mag, Vector3(0.06, 0.0, 0.0))
	_append_box_xform(st, root_xf, Vector3(0.0, 0.184, -0.068), Vector3(0.027, 0.062, 0.068), c_mag, Vector3(0.24, 0.0, 0.0))
	_append_box_xform(st, root_xf, Vector3(0.0, 0.214, -0.122), Vector3(0.026, 0.060, 0.066), c_mag, Vector3(0.42, 0.0, 0.0))
	_append_box_xform(st, root_xf, Vector3(0.0, 0.230, -0.154), Vector3(0.030, 0.064, 0.012), c_steel, Vector3(0.42, 0.0, 0.0))


static func _append_box_xform(st: SurfaceTool, root_xf: Transform3D, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_append_prim_colored(st, bm, root_xf * Transform3D(Basis.from_euler(rot_euler), pos), col)


static func _append_cyl_xform(st: SurfaceTool, root_xf: Transform3D, pos: Vector3, top_r: float, bot_r: float, h: float, col: Color, segs: int = 8, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	_append_prim_colored(st, cm, root_xf * Transform3D(Basis.from_euler(rot_euler), pos), col)


static func _get_or_build_prop_mesh(prop_type: String) -> ArrayMesh:
	if _prop_mesh_cache.has(prop_type):
		return _prop_mesh_cache[prop_type] as ArrayMesh

	var mesh := ArrayMesh.new()
	# Single-surface vertex-colored props (STRICTLY 1 DC per prop!)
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
		"rifle":
			var m_stv := _make_cached_mat("p_rifle_stv380_vc", Color.WHITE, "", false, 0.54, 0.20, true)
			var st_stv := SurfaceTool.new()
			st_stv.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_stv.set_material(m_stv)
			_append_stv380_geometry(st_stv, Transform3D.IDENTITY)
			st_stv.commit(mesh)

		"rifle_sling":
			# Back-slung STV-380 at pos=(0.02, 0.00, 0.168) clearing marine_rig back plate (Z_max=0.150),
			# rot=(0.52, -PI*0.5, 0.0) so charging handle (+X) faces OUTWARD (+Z), + proud chest sling strap at Z=-0.138 (1 DC!)
			var m_stv_s := _make_cached_mat("p_rifle_stv380_vc", Color.WHITE, "", false, 0.54, 0.20, true)
			var st_sl := SurfaceTool.new()
			st_sl.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_sl.set_material(m_stv_s)
			var sling_xf := Transform3D(Basis.from_euler(Vector3(0.52, -PI * 0.5, 0.0)), Vector3(0.02, 0.00, 0.168))
			_append_stv380_geometry(st_sl, sling_xf)
			# Dark canvas tactical sling strap wrapping cleanly over left shoulder across chest (Z=-0.138) to right waist!
			var c_strap := Color(0.14, 0.16, 0.12)
			var sp0 := Vector3(-0.140, 0.178, 0.125)
			var sp1 := Vector3(-0.125, 0.165, -0.138)
			var sp2 := Vector3(0.145, -0.175, -0.138)
			var sp3 := Vector3(0.160, -0.185, 0.125)
			_append_tube_segment(st_sl, sp0, sp1, 0.011, c_strap, 5)
			_append_tube_segment(st_sl, sp1, sp2, 0.012, c_strap, 5)
			_append_tube_segment(st_sl, sp2, sp3, 0.011, c_strap, 5)
			st_sl.commit(mesh)

		"coffee_cup":
			# Single-surface compact Vietnamese iced/hot coffee cup (1 DC, upright along +Y!)
			var m_cup := _make_cached_mat("p_coffee_cup_vc", Color.WHITE, "", false, 0.78, 0.0, true)
			m_cup.metallic_specular = 0.18
			var st_cup := SurfaceTool.new()
			st_cup.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_cup.set_material(m_cup)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.022, 0.0), 0.038, 0.028, 0.112, Color(0.92, 0.88, 0.80), 12)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.024, 0.0), 0.0365, 0.0325, 0.042, Color(0.58, 0.39, 0.24), 12)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.082, 0.0), 0.041, 0.040, 0.013, Color(0.18, 0.15, 0.14), 12)
			_append_cyl_colored(st_cup, Vector3(0.0, 0.092, 0.0), 0.035, 0.039, 0.010, Color(0.22, 0.19, 0.17), 12)
			_append_cyl_colored(st_cup, Vector3(0.009, 0.108, 0.0), 0.0038, 0.0038, 0.034, Color(0.20, 0.56, 0.36), 6, Vector3(0.0, 0.0, -0.18))
			st_cup.commit(mesh)

		"smartphone":
			# Single-surface compact dark handset + bright cyan/white screen face on +Z (1 DC)
			var m_phone := _make_cached_mat("p_smartphone_vc", Color.WHITE, "", false, 0.74, 0.08, true)
			m_phone.metallic_specular = 0.22
			var st_phone := SurfaceTool.new()
			st_phone.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_phone.set_material(m_phone)
			_append_box_colored(st_phone, Vector3.ZERO, Vector3(0.072, 0.146, 0.010), Color(0.11, 0.12, 0.15))
			_append_box_colored(st_phone, Vector3(-0.016, 0.048, -0.006), Vector3(0.026, 0.026, 0.004), Color(0.06, 0.07, 0.09))
			_append_box_colored(st_phone, Vector3(0.0, 0.0, 0.0055), Vector3(0.064, 0.132, 0.002), Color(0.76, 0.94, 1.0))
			_append_box_colored(st_phone, Vector3(0.0, 0.052, 0.0062), Vector3(0.060, 0.020, 0.002), Color(0.24, 0.56, 0.84))
			st_phone.commit(mesh)

		"marshalling_wands":
			# Luminous unshaded safety-orange flight-deck marshalling wand (dark grip + glowing orange baton, 1 DC, 0 dynamic lights!)
			var m_wand := _make_cached_mat("p_marshall_wand_unshaded", Color.WHITE, "", false, 0.30, 0.0, true)
			m_wand.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var st_w := SurfaceTool.new()
			st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_w.set_material(m_wand)
			_append_cyl_colored(st_w, Vector3(0.0, 0.015, 0.0), 0.016, 0.017, 0.125, Color(0.10, 0.11, 0.13), 10)
			_append_cyl_colored(st_w, Vector3(0.0, 0.082, 0.0), 0.020, 0.019, 0.016, Color(0.22, 0.24, 0.26), 10)
			_append_cyl_colored(st_w, Vector3(0.0, 0.235, 0.0), 0.017, 0.019, 0.295, Color(1.0, 0.42, 0.05), 10)
			_append_sphere_colored(st_w, Vector3(0.0, 0.382, 0.0), 0.017, Color(1.0, 0.58, 0.14), 10, 6)
			st_w.commit(mesh)

		"rugged_tablet":
			# 1-DC Yellow/Black Industrial SCADA Rugged Tablet (0.24 x 0.17 x 0.02m) with glowing cyan/amber chart screen on +Z!
			var m_tab := _make_cached_mat("p_rugged_tablet_vc", Color.WHITE, "", false, 0.42, 0.10, true)
			m_tab.metallic_specular = 0.28
			var st_tab := SurfaceTool.new()
			st_tab.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_tab.set_material(m_tab)
			var c_t_blk := Color(0.10, 0.11, 0.13)
			var c_t_yel := Color(0.96, 0.78, 0.08)
			var c_t_scr := Color(0.04, 0.10, 0.15)
			var c_t_cyn := Color(0.14, 0.94, 1.0)
			var c_t_amb := Color(1.0, 0.72, 0.12)
			var c_t_grn := Color(0.18, 0.96, 0.44)
			# Main ruggedized tablet body (0.24 x 0.17 x 0.02m) centered at Y=+0.075 so bottom rests cleanly in palm!
			_append_box_colored(st_tab, Vector3(0.0, 0.075, 0.0), Vector3(0.240, 0.170, 0.020), c_t_blk)
			# 4 heavy-duty yellow rubber corner bumpers + side grip rails
			for sx_t: float in [-1.0, 1.0]:
				for sy_t: float in [-1.0, 1.0]:
					_append_box_colored(st_tab, Vector3(sx_t * 0.106, 0.075 + sy_t * 0.071, 0.0), Vector3(0.032, 0.032, 0.024), c_t_yel)
				_append_box_colored(st_tab, Vector3(sx_t * 0.117, 0.075, 0.0), Vector3(0.012, 0.102, 0.022), c_t_yel)
			# Integrated top field carry handle
			_append_box_colored(st_tab, Vector3(0.0, 0.170, 0.0), Vector3(0.110, 0.012, 0.016), c_t_yel)
			for hx_t: float in [-0.048, 0.048]:
				_append_box_colored(st_tab, Vector3(hx_t, 0.161, 0.0), Vector3(0.012, 0.016, 0.016), c_t_blk)
			# Dark recessed SCADA LCD screen face on +Z (+Z faces operator's eyes, matching clipboard!)
			_append_box_colored(st_tab, Vector3(0.0, 0.076, 0.0105), Vector3(0.194, 0.128, 0.002), c_t_scr)
			# Glowing cyan SCADA top status header bar
			_append_box_colored(st_tab, Vector3(0.0, 0.128, 0.0118), Vector3(0.184, 0.016, 0.0018), c_t_cyn)
			# Left half: 6-well live production bar chart (alternating glowing cyan & amber bars)
			var bar_hs: Array[float] = [0.056, 0.072, 0.048, 0.068, 0.080, 0.062]
			for bi in range(6):
				var bx := -0.076 + float(bi) * 0.014
				var bh: float = bar_hs[bi]
				var bcol := c_t_cyn if (bi % 2 == 0) else c_t_amb
				_append_box_colored(st_tab, Vector3(bx, 0.026 + bh * 0.5, 0.0118), Vector3(0.009, bh, 0.0018), bcol)
			# Right half: glowing amber pressure gauge dial + cyan/green SCADA telemetry bars
			_append_cyl_colored(st_tab, Vector3(0.050, 0.084, 0.0118), 0.024, 0.024, 0.002, c_t_amb, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cyl_colored(st_tab, Vector3(0.050, 0.084, 0.0128), 0.016, 0.016, 0.0015, c_t_scr, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_append_box_colored(st_tab, Vector3(0.056, 0.088, 0.0135), Vector3(0.016, 0.003, 0.0015), c_t_cyn, Vector3(0.0, 0.0, 0.45))
			_append_box_colored(st_tab, Vector3(0.050, 0.045, 0.0118), Vector3(0.068, 0.010, 0.0018), c_t_cyn)
			_append_box_colored(st_tab, Vector3(0.050, 0.029, 0.0118), Vector3(0.068, 0.009, 0.0018), c_t_grn)
			# Rear ergonomic hand-strap pad on -Z face
			_append_box_colored(st_tab, Vector3(0.0, 0.075, -0.011), Vector3(0.128, 0.040, 0.005), Color(0.16, 0.17, 0.19))
			st_tab.commit(mesh)

		"walkie_talkie":
			# 1-DC Yellow/Black ATEX Offshore Handheld UHF Radio (upright along +Y, front speaker/LED on +Z!)
			var m_wt := _make_cached_mat("p_walkie_talkie_vc", Color.WHITE, "", false, 0.44, 0.12, true)
			m_wt.metallic_specular = 0.24
			var st_wt := SurfaceTool.new()
			st_wt.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_wt.set_material(m_wt)
			var c_w_yel := Color(0.96, 0.78, 0.08)
			var c_w_blk := Color(0.10, 0.11, 0.13)
			var c_w_ptt := Color(0.94, 0.36, 0.08)
			var c_w_cyn := Color(0.18, 0.88, 0.96)
			var c_w_led := Color(0.14, 0.98, 0.38)
			# Main ATEX safety-yellow rugged housing centered around palm grip (0,0,0)
			_append_box_colored(st_wt, Vector3(0.0, 0.012, 0.0), Vector3(0.056, 0.134, 0.032), c_w_yel)
			# Black rubberized side bumper rails, bottom battery heel & top control crown
			for sx_w: float in [-1.0, 1.0]:
				_append_box_colored(st_wt, Vector3(sx_w * 0.028, 0.008, 0.0), Vector3(0.008, 0.118, 0.035), c_w_blk)
			_append_box_colored(st_wt, Vector3(0.0, -0.052, 0.0), Vector3(0.058, 0.022, 0.035), c_w_blk)
			_append_box_colored(st_wt, Vector3(0.0, 0.082, 0.0), Vector3(0.056, 0.014, 0.032), c_w_blk)
			# Thumb-side orange ATEX Push-To-Talk (PTT) bar on -X side
			_append_box_colored(st_wt, Vector3(-0.033, 0.026, 0.004), Vector3(0.006, 0.038, 0.016), c_w_ptt)
			# Front +Z speaker grille recess + metallic steel louver bars
			_append_box_colored(st_wt, Vector3(0.0, 0.044, 0.0165), Vector3(0.042, 0.044, 0.003), c_w_blk)
			for gy_w: float in [0.032, 0.044, 0.056]:
				_append_box_colored(st_wt, Vector3(0.0, gy_w, 0.0185), Vector3(0.034, 0.004, 0.002), c_steel)
			# Backlit cyan channel readout strip + rugged keypad below speaker
			_append_box_colored(st_wt, Vector3(0.0, 0.008, 0.0168), Vector3(0.038, 0.016, 0.002), c_w_cyn)
			_append_box_colored(st_wt, Vector3(0.0, -0.020, 0.0165), Vector3(0.038, 0.032, 0.003), c_dark)
			# Top-right rotary channel knob + bright active green status LED on top-front corner!
			_append_cyl_colored(st_wt, Vector3(0.016, 0.097, 0.0), 0.008, 0.009, 0.018, c_dark, 8)
			_append_sphere_colored(st_wt, Vector3(0.016, 0.084, 0.0155), 0.0052, c_w_led, 8, 6)
			# Stubby UHF black rubber antenna rising from top-left (-X) with yellow UHF band tip
			_append_cyl_colored(st_wt, Vector3(-0.016, 0.095, 0.0), 0.0075, 0.009, 0.016, c_w_blk, 8)
			_append_cyl_colored(st_wt, Vector3(-0.016, 0.142, 0.0), 0.0045, 0.0068, 0.088, c_w_blk, 8)
			_append_sphere_colored(st_wt, Vector3(-0.016, 0.186, 0.0), 0.0048, c_w_yel, 6, 5)
			# Rear spring belt clip on -Z face
			_append_box_colored(st_wt, Vector3(0.0, 0.010, -0.019), Vector3(0.018, 0.072, 0.007), c_dark)
			st_wt.commit(mesh)

		_:
			var is_metallic_prop := (
				prop_type == "wrench"
				or prop_type == "cooking_pan"
				or prop_type == "fish_tray"
				or prop_type == "stethoscope"
				or prop_type == "binoculars"
			)
			var m_prop := _make_cached_mat(
				"p_prop_metal_vc" if is_metallic_prop else "p_prop_matte_vc",
				Color.WHITE,
				"",
				false,
				0.36 if is_metallic_prop else 0.56,
				0.42 if is_metallic_prop else 0.05,
				true
			)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(m_prop)

			match prop_type:
				"guitar":
					# Sculpted Horizontal Acoustic Guitar cradled across Chest (+X = lower bout, -X = neck/headstock)
					_append_cyl_colored(st, Vector3(0.14, -0.02, 0.0), 0.145, 0.145, 0.082, c_wood_l, 16, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.00, 0.01, 0.0), 0.108, 0.108, 0.080, c_wood_l, 16, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.04, 0.00, -0.043), 0.044, 0.044, 0.008, c_dark, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_box_colored(st, Vector3(0.15, -0.02, -0.044), Vector3(0.024, 0.085, 0.010), c_dark)
					_append_box_colored(st, Vector3(-0.24, 0.02, -0.012), Vector3(0.38, 0.044, 0.024), c_wood)
					_append_box_colored(st, Vector3(-0.46, 0.02, -0.016), Vector3(0.10, 0.066, 0.022), c_wood)
					_append_box_colored(st, Vector3(-0.08, 0.01, -0.036), Vector3(0.46, 0.026, 0.004), c_steel)

				"watering_can":
					# Upright (+Y) watering can with top carry handle at palm origin (0,0,0) + rear pour handle + forward (-Z) spout!
					var c_can := c_green
					var c_can_d := c_green.darkened(0.14)
					# Top carry handle arch centered right at origin (0,0,0) so palm grips cleanly!
					_append_cyl_colored(st, Vector3(0.0, 0.0, 0.0), 0.011, 0.011, 0.155, c_can_d, 8, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, -0.042, -0.072), 0.010, 0.010, 0.088, c_can_d, 8)
					_append_cyl_colored(st, Vector3(0.0, -0.042, 0.072), 0.010, 0.010, 0.088, c_can_d, 8)
					# Rear pour loop handle (+Z)
					_append_cyl_colored(st, Vector3(0.0, -0.145, 0.135), 0.010, 0.010, 0.120, c_can_d, 8)
					_append_cyl_colored(st, Vector3(0.0, -0.085, 0.105), 0.010, 0.010, 0.064, c_can_d, 8, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, -0.205, 0.105), 0.010, 0.010, 0.064, c_can_d, 8, Vector3(PI * 0.5, 0.0, 0.0))
					# Main cylindrical water tank hanging neatly below handle
					_append_cyl_colored(st, Vector3(0.0, -0.165, -0.010), 0.098, 0.108, 0.190, c_can, 14)
					# Forward angled pouring spout (-Z) + perforated steel rose sprinkler head
					_append_cyl_colored(st, Vector3(0.0, -0.135, -0.175), 0.014, 0.022, 0.220, c_can, 8, Vector3(-1.02, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, -0.078, -0.275), 0.040, 0.018, 0.046, c_steel, 10, Vector3(-1.02, 0.0, 0.0))

				"wrench":
					# Forged steel mechanic combination wrench: flat shaft + open U-jaw (+Y) + closed box-end ring (-Y)!
					_append_box_colored(st, Vector3(0.0, 0.06, 0.0), Vector3(0.024, 0.27, 0.010), c_steel)
					# Open U-jaw head at +Y
					_append_box_colored(st, Vector3(0.0, 0.205, 0.0), Vector3(0.064, 0.024, 0.014), c_steel)
					_append_box_colored(st, Vector3(-0.024, 0.236, 0.0), Vector3(0.016, 0.044, 0.014), c_steel, Vector3(0.0, 0.0, -0.14))
					_append_box_colored(st, Vector3( 0.024, 0.236, 0.0), Vector3(0.016, 0.044, 0.014), c_steel, Vector3(0.0, 0.0,  0.14))
					# Closed box-end ring at -Y
					_append_cyl_colored(st, Vector3(0.0, -0.092, 0.0), 0.026, 0.026, 0.014, c_steel, 12, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, -0.092, 0.0), 0.013, 0.013, 0.016, c_dark, 10, Vector3(PI * 0.5, 0.0, 0.0))

				"cooking_pan":
					# Stainless kitchen spatula / stirring ladle angled down into stove pot!
					_append_cyl_colored(st, Vector3(0.0, 0.12, 0.0), 0.010, 0.012, 0.28, c_wood, 8)
					_append_box_colored(st, Vector3(0.0, 0.28, -0.016), Vector3(0.076, 0.098, 0.010), c_steel, Vector3(0.28, 0.0, 0.0))

				"clipboard":
					# Wooden clipboard with crisp white paper, printed lines & metal clip on +Z face (faces reader's eyes!)
					_append_box_colored(st, Vector3(0.0, 0.08, 0.0), Vector3(0.21, 0.27, 0.014), c_wood)
					_append_box_colored(st, Vector3(0.0, 0.075, 0.009), Vector3(0.182, 0.232, 0.004), c_white)
					_append_box_colored(st, Vector3(0.0, 0.145, 0.012), Vector3(0.140, 0.010, 0.002), c_blue)
					_append_box_colored(st, Vector3(0.0, 0.110, 0.012), Vector3(0.140, 0.007, 0.002), c_dark)
					_append_box_colored(st, Vector3(0.0, 0.080, 0.012), Vector3(0.125, 0.007, 0.002), c_dark)
					_append_box_colored(st, Vector3(0.0, 0.200, 0.013), Vector3(0.076, 0.024, 0.014), c_steel)

				"book":
					# Neat closed hardcover book tucked cleanly at hip when walking!
					_append_box_colored(st, Vector3(0.0, 0.05, 0.0), Vector3(0.175, 0.230, 0.032), c_blue)
					_append_box_colored(st, Vector3(0.008, 0.05, 0.0), Vector3(0.162, 0.216, 0.026), c_white)
					_append_box_colored(st, Vector3(-0.082, 0.05, 0.0), Vector3(0.016, 0.232, 0.034), c_blue.darkened(0.18))

				"open_book":
					# Open V-shaped textbook/notebook mounted on HandL facing reader (+Z)!
					var c_cov := Color(0.16, 0.42, 0.72)
					# Left & right covers angled open in V
					_append_box_colored(st, Vector3(0.00, 0.06, -0.006), Vector3(0.022, 0.215, 0.010), c_cov.darkened(0.18))
					_append_box_colored(st, Vector3(-0.072, 0.06, 0.012), Vector3(0.142, 0.215, 0.010), c_cov, Vector3(0.0, 0.26, 0.0))
					_append_box_colored(st, Vector3( 0.072, 0.06, 0.012), Vector3(0.142, 0.215, 0.010), c_cov, Vector3(0.0, -0.26, 0.0))
					# Crisp white open pages + subtle text lines on +Z face
					_append_box_colored(st, Vector3(-0.068, 0.06, 0.018), Vector3(0.132, 0.202, 0.008), c_white, Vector3(0.0, 0.26, 0.0))
					_append_box_colored(st, Vector3( 0.068, 0.06, 0.018), Vector3(0.132, 0.202, 0.008), c_white, Vector3(0.0, -0.26, 0.0))
					_append_box_colored(st, Vector3(-0.068, 0.09, 0.024), Vector3(0.095, 0.008, 0.002), c_dark, Vector3(0.0, 0.26, 0.0))
					_append_box_colored(st, Vector3( 0.068, 0.09, 0.024), Vector3(0.095, 0.008, 0.002), c_dark, Vector3(0.0, -0.26, 0.0))

				"tea_cup":
					# Upright Vietnamese ceramic teacup along +Y with green tea liquid & ear handle!
					_append_cyl_colored(st, Vector3(0.0, 0.036, 0.0), 0.036, 0.028, 0.080, c_white, 12)
					_append_cyl_colored(st, Vector3(0.0, 0.070, 0.0), 0.032, 0.032, 0.009, Color(0.54, 0.62, 0.24), 10)
					_append_box_colored(st, Vector3(0.038, 0.040, 0.0), Vector3(0.016, 0.038, 0.010), c_white)

				"fish_tray":
					# Flat stainless seafood tray shifted x=-0.22 between BOTH hands, 2 sea fish resting ON TOP (+Y)!
					_append_box_colored(st, Vector3(-0.22, 0.00, -0.04), Vector3(0.46, 0.032, 0.30), c_steel)
					_append_box_colored(st, Vector3(-0.22, 0.018, -0.04), Vector3(0.42, 0.010, 0.26), Color(0.84, 0.92, 0.96))
					# Two fresh ocean fish resting cleanly ON TOP of tray (+Y = +0.046)
					_append_cyl_colored(st, Vector3(-0.28, 0.046, -0.02), 0.036, 0.020, 0.22, c_blue, 10, Vector3(0.0, 0.22, PI * 0.5))
					_append_cyl_colored(st, Vector3(-0.15, 0.046, -0.07), 0.034, 0.018, 0.20, Color(0.58, 0.72, 0.82), 10, Vector3(0.0, -0.20, PI * 0.5))

				"mail_stamp":
					# Wooden grip handle centered at origin (0,0,0), red rubber stamp face DOWN at y=-0.055!
					_append_cyl_colored(st, Vector3(0.0, 0.008, 0.0), 0.017, 0.022, 0.082, c_wood, 10)
					_append_sphere_colored(st, Vector3(0.0, 0.052, 0.0), 0.022, c_wood, 10, 6)
					_append_box_colored(st, Vector3(0.0, -0.042, 0.0), Vector3(0.068, 0.018, 0.048), c_wood_l)
					_append_box_colored(st, Vector3(0.0, -0.055, 0.0), Vector3(0.064, 0.010, 0.044), c_red)

				"volleyball":
					# TRUE SphereMesh Volleyball with crisp yellow/blue panels!
					_append_sphere_colored(st, Vector3(0.0, 0.0, 0.0), 0.110, c_yellow, 16, 12)
					_append_cyl_colored(st, Vector3(0.0, 0.0, 0.0), 0.112, 0.112, 0.040, c_blue, 16)

				"stethoscope":
					# Handheld clinical stethoscope: gripped near diaphragm stem, bell facing forward (-Z), tubing hanging naturally DOWN (-Y)!
					_append_cyl_colored(st, Vector3(0.0, 0.005, -0.028), 0.026, 0.028, 0.014, c_steel, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, Vector3(0.0, 0.005, -0.036), 0.020, 0.020, 0.006, c_dark, 12, Vector3(PI * 0.5, 0.0, 0.0))
					# Natural downward hanging acoustic rubber tubing loop (-Y)
					_append_tube_segment(st, Vector3(0.0, 0.005, -0.016), Vector3(0.0, -0.085, 0.012), 0.007, c_dark, 6)
					_append_tube_segment(st, Vector3(0.0, -0.085, 0.012), Vector3(-0.024, -0.195, 0.026), 0.0065, c_dark, 6)
					_append_tube_segment(st, Vector3(-0.024, -0.195, 0.026), Vector3(0.028, -0.225, 0.020), 0.0065, c_dark, 6)
					_append_tube_segment(st, Vector3(0.028, -0.225, 0.020), Vector3(0.042, -0.135, 0.008), 0.0055, c_steel, 6)

				"pen":
					# Sleek ballpoint pen (blue barrel + gold clip + writing tip pointing down-forward)
					_append_cyl_colored(st, Vector3(0.0, 0.010, 0.0), 0.0055, 0.0055, 0.138, c_blue, 8)
					_append_cyl_colored(st, Vector3(0.0, -0.068, 0.0), 0.0055, 0.0018, 0.022, c_steel, 8)
					_append_box_colored(st, Vector3(0.007, 0.045, 0.0), Vector3(0.004, 0.042, 0.004), c_yellow)

				"chalk":
					# Crisp white classroom chalk stick for blackboard teaching
					_append_cyl_colored(st, Vector3(0.0, 0.022, 0.0), 0.0065, 0.0065, 0.084, c_white, 8)

				"broom":
					# Long Vietnamese bamboo/wooden broom: handle passes from HandR (0,0,0) up through HandL (+0.24) & down to flared straw head (-0.98)!
					var c_straw := Color(0.76, 0.64, 0.34)
					var c_bind := Color(0.68, 0.22, 0.16)
					_append_cyl_colored(st, Vector3(0.0, -0.28, 0.0), 0.014, 0.015, 1.18, c_wood_l, 8)
					# Bound fan collar + flared sweeping bristles
					_append_cyl_colored(st, Vector3(0.0, -0.86, 0.0), 0.022, 0.036, 0.085, c_bind, 8)
					_append_box_colored(st, Vector3(0.0, -0.975, 0.0), Vector3(0.24, 0.165, 0.044), c_straw)
					_append_box_colored(st, Vector3(0.0, -1.035, 0.0), Vector3(0.27, 0.055, 0.048), c_straw.darkened(0.10))

				"fishing_rod":
					# Coastal pier fishing rod: cork grip at origin (0,0,0), spinning reel under grip, tapered carbon blank (+1.72m)!
					var c_cork := Color(0.74, 0.56, 0.34)
					var c_rod := Color(0.16, 0.20, 0.24)
					_append_cyl_colored(st, Vector3(0.0, -0.02, 0.0), 0.015, 0.016, 0.26, c_cork, 8)
					# Spinning reel housing + spool below grip
					_append_box_colored(st, Vector3(0.0, 0.06, -0.028), Vector3(0.026, 0.056, 0.046), c_dark)
					_append_cyl_colored(st, Vector3(0.0, 0.095, -0.058), 0.024, 0.024, 0.046, c_steel, 10, Vector3(0.35, 0.0, 0.0))
					# Slender tapered carbon rod shaft + guide rings
					_append_cyl_colored(st, Vector3(0.0, 0.52, 0.0), 0.008, 0.013, 0.84, c_rod, 6)
					_append_cyl_colored(st, Vector3(0.0, 1.32, 0.0), 0.003, 0.008, 0.78, c_rod.lightened(0.12), 6)
					for gy: float in [0.45, 0.85, 1.25, 1.62]:
						_append_cyl_colored(st, Vector3(0.0, gy, -0.014), 0.008, 0.008, 0.005, c_steel, 6)

				"binoculars":
					# Dual-barrel military field binoculars centered between eyes when raised in binoculars_look!
					# Shift center by (-0.078, +0.020, +0.025) from Right palm to exact nose-bridge center!
					var b_off := Vector3(-0.078, 0.020, 0.025)
					var c_bino := Color(0.14, 0.16, 0.15)
					var c_rub := Color(0.08, 0.09, 0.10)
					var c_glass := Color(0.14, 0.34, 0.44)
					# Twin objective barrels pointing along -Z (forward in world when aligned!)
					for sx_b: float in [-0.044, 0.044]:
						_append_cyl_colored(st, b_off + Vector3(sx_b, 0.0, -0.028), 0.027, 0.022, 0.118, c_bino, 12, Vector3(PI * 0.5, 0.0, 0.0))
						# Rubber eyepiece cup (+Z toward eyes)
						_append_cyl_colored(st, b_off + Vector3(sx_b, 0.0, 0.042), 0.017, 0.019, 0.024, c_rub, 10, Vector3(PI * 0.5, 0.0, 0.0))
						# Blue-tinted objective lens face (-Z forward)
						_append_cyl_colored(st, b_off + Vector3(sx_b, 0.0, -0.088), 0.023, 0.023, 0.006, c_glass, 10, Vector3(PI * 0.5, 0.0, 0.0))
					# Central hinge bridge + knurled focus wheel
					_append_box_colored(st, b_off + Vector3(0.0, 0.0, -0.018), Vector3(0.068, 0.022, 0.056), c_rub)
					_append_cyl_colored(st, b_off + Vector3(0.0, 0.016, 0.008), 0.012, 0.012, 0.024, c_steel, 10, Vector3(PI * 0.5, 0.0, 0.0))

				"camera_dslr":
					# 1-DC Matte-Black Press DSLR Camera + Cylindrical Zoom Lens aligned to HandR in press_camera_shoot!
					# Right palm grips ergonomic right handle at (-0.010, -0.002, -0.004); lens barrel aims level along -Z!
					var c_cam := Color(0.11, 0.115, 0.125)
					var c_grip := Color(0.075, 0.08, 0.09)
					var c_lcd := Color(0.15, 0.22, 0.28)
					var c_glass_c := Color(0.10, 0.26, 0.42)
					var c_ring_red := Color(0.84, 0.16, 0.14)
					var c_off := Vector3(-0.082, 0.004, -0.006)
					# Compact DSLR main body + right-hand sculpted rubber grip + silver shutter release
					_append_box_colored(st, c_off, Vector3(0.132, 0.086, 0.060), c_cam)
					_append_box_colored(st, Vector3(-0.010, -0.002, -0.008), Vector3(0.034, 0.084, 0.072), c_grip)
					_append_cyl_colored(st, Vector3(-0.010, 0.044, -0.024), 0.008, 0.009, 0.009, c_steel, 8)
					# Top mode dial + pentaprism viewfinder hump + hot-shoe plate + rear rubber eyepiece (+Z toward right eye)
					_append_cyl_colored(st, c_off + Vector3(0.044, 0.048, 0.004), 0.012, 0.012, 0.010, c_grip, 10)
					_append_box_colored(st, c_off + Vector3(0.0, 0.056, -0.002), Vector3(0.054, 0.028, 0.056), c_cam)
					_append_box_colored(st, c_off + Vector3(0.0, 0.072, 0.002), Vector3(0.024, 0.005, 0.024), c_steel)
					_append_box_colored(st, c_off + Vector3(0.0, 0.052, 0.032), Vector3(0.028, 0.022, 0.014), c_grip)
					# Rear dark LCD preview monitor (+Z face)
					_append_box_colored(st, c_off + Vector3(-0.006, -0.005, 0.0315), Vector3(0.074, 0.052, 0.003), c_lcd)
					# Cylindrical telephoto zoom lens barrel pointing straight forward (-Z) + knurled ring + red pro ring + front glass!
					_append_cyl_colored(st, c_off + Vector3(0.0, -0.002, -0.042), 0.034, 0.035, 0.026, c_grip, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, c_off + Vector3(0.0, -0.002, -0.092), 0.032, 0.033, 0.078, c_cam, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, c_off + Vector3(0.0, -0.002, -0.088), 0.0345, 0.0345, 0.032, c_grip, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, c_off + Vector3(0.0, -0.002, -0.124), 0.0335, 0.0335, 0.006, c_ring_red, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, c_off + Vector3(0.0, -0.002, -0.138), 0.036, 0.033, 0.020, c_grip, 14, Vector3(PI * 0.5, 0.0, 0.0))
					_append_cyl_colored(st, c_off + Vector3(0.0, -0.002, -0.145), 0.027, 0.027, 0.005, c_glass_c, 12, Vector3(PI * 0.5, 0.0, 0.0))

				_:
					_append_box_colored(st, Vector3(0.0, 0.08, 0.0), Vector3(0.07, 0.15, 0.07), c_wood)

			st.commit(mesh)

	_prop_mesh_cache[prop_type] = mesh
	return mesh


static func _get_or_attach_auto_camera_node(rig: Dictionary) -> MeshInstance3D:
	var existing: MeshInstance3D = rig["auto_camera_node"] as MeshInstance3D
	if existing != null and is_instance_valid(existing):
		return existing
	var hand_r_attach: Node3D = rig.get("hand_r_attach") as Node3D
	if hand_r_attach == null:
		var ph: Node3D = rig.get("prop_holder") as Node3D
		if ph != null:
			hand_r_attach = ph.get_parent() as Node3D
	if hand_r_attach == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "AutoPressCameraDSLR"
	mi.layers = _get_rig_layers(rig)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GEAR_VISIBILITY_RANGE_END
	mi.mesh = _get_or_build_prop_mesh("camera_dslr")
	mi.position = PALM_CENTER_R
	mi.rotation = Vector3(0.328, 0.380, -0.744)
	mi.visible = false
	hand_r_attach.add_child(mi)
	rig["auto_camera_node"] = mi
	return mi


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
# FULL 25-BONE PROCEDURAL POSE ENGINE (ZERO-ALLOCATION CROSSFADE SLERP + 4 GAITS + WIND)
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
	seat_height: float = 0.46,
	pose_dt: float = -1.0,
	is_lod_far: bool = false,
	gait_style_override: String = ""
) -> void:
	if rig.is_empty():
		return
	var skel: Skeleton3D = rig["skeleton"]
	var bone_ids: PackedInt32Array = rig["bone_ids"]
	var rest_rots: Array[Quaternion] = rig["rest_rots"]
	var rest_positions: PackedVector3Array = rig["rest_positions"]
	var pose_curr: Array[Quaternion] = rig["pose_curr"]
	var pose_target: Array[Quaternion] = rig["pose_target"]
	var thigh_len: float = float(rig["thigh_len"])
	var shin_len: float = float(rig["shin_len"])
	var rig_scale: float = float(rig["rig_scale"])
	var inv_scale: float = 1.0 / maxf(rig_scale, 0.1)
	var leg_ratio: float = clampf((thigh_len + shin_len) * inv_scale / 0.83, 0.55, 1.05)

	var active_prop_name: String = rig["active_prop"]
	var gait_style: String = gait_style_override if not gait_style_override.is_empty() else rig["gait_style"]
	var is_seated_act := is_seated_activity(activity)
	var is_bar_exercise := (activity == "pull_up" or activity == "pull_up_high" or activity == "parallel_dips")
	var is_swimming_act := (activity == "swim_tread" or activity == "swim_stroke" or activity == "victim_tread_water")
	var is_bed_handshake := (activity == "bed_handshake")
	var is_handshake_act := (
		activity == "handshake_giver"
		or activity == "handshake_receiver"
		or activity == "handshake_bow_seated"
		or activity == "sit_handshake"
		or is_bed_handshake
	)
	var is_sleep_act := (
		activity == "sleep_lie"
		or activity == "sleep_cuddle_husband"
		or activity == "sleep_cuddle_wife"
		or activity == "bed_rest"
		or is_bed_handshake
	)
	var is_affection_act := (
		activity == "kiss_forehead_giver"
		or activity == "kiss_forehead_receiver"
		or activity == "hug_wife_giver"
		or activity == "hug_wife_receiver"
		or activity == "pat_head_son"
		or activity == "pat_head_daughter"
		or activity == "pat_head_receive"
		or activity == "hug_kid_giver"
		or activity == "hug_kid_receiver"
		or activity == "pet_dog_crouch"
	)
	var is_mil_rig := bool(rig["is_military"])
	var is_salute_like := (activity == "salute") or (activity == "salute_relax") or (activity == "photo_pose" and is_mil_rig)

	var umb_node: Node3D = rig["umbrella_holder"]
	var weather_gear_str: String = rig["weather_gear"]
	var umb_vis: bool = (weather_gear_str == "umbrella") and (umb_node != null and umb_node.visible)
	var is_press_shoot := (activity == "press_camera_shoot")
	var holding_dslr := is_press_shoot or (active_prop_name == "camera_dslr")
	if bool(rig["press_shooting"]) != is_press_shoot:
		rig["press_shooting"] = is_press_shoot

	# 1. STV-380 3-Mode Carry Switcher (0 = HandR Patrol, 1 = Chest Guard Cross, 2 = Back Sling; ONLY 1 DC visible!)
	if active_prop_name == "rifle":
		var target_rmode: int = 2
		if not umb_vis:
			if activity == "walk" or activity == "run" or activity == "jog" or activity == "march" or activity == "squad_morning_jog" or activity == "walk_nod_greet":
				target_rmode = 0
			elif activity == "idle" or activity == "guard_stand" or activity == "rifle_guard_shift" or activity == "stand" or activity.is_empty():
				target_rmode = 1

		if int(rig["rifle_mode"]) != target_rmode:
			rig["rifle_mode"] = target_rmode
			rig["rifle_slung"] = (target_rmode == 2)
			var ph_r: Node3D = rig["prop_holder"]
			var gh_r: Node3D = rig["rifle_guard_holder"]
			var sh_r: Node3D = rig["rifle_sling_holder"]
			ph_r.visible = (target_rmode == 0) and (not umb_vis)
			if gh_r != null:
				gh_r.visible = (target_rmode == 1)
			sh_r.visible = (target_rmode == 2)
	elif active_prop_name != "none":
		# Protect salute, sleep, affection & empty-hand V10/V13 poses from handheld prop clipping!
		var is_empty_hand_v10_act := (
			activity == "arms_crossed_brief"
			or activity == "wife_greet_warm"
			or activity == "wife_tie_apron"
			or activity == "wind_hold_hat"
			or activity == "rain_dash_cover"
			or activity == "hand_fan_heat"
			or activity == "canteen_laugh_pat"
			or activity == "elder_taichi"
			or activity == "incense_bow"
			or activity == "laundry_hang"
			or activity == "pull_mooring_line"
			or activity == "crouch_sort_produce"
			or activity == "mend_fishing_net"
			or activity == "play_chess_seated"
			or activity == "wipe_brow_heat"
			or activity == "yawn_stretch_tired"
			or activity == "shoulder_pat_buddy"
			or activity == "admire_flower_night"
			or activity == "sar_hoist_rappel"
			or activity == "victim_tread_water"
		)
		var hide_r_prop := (
			is_salute_like
			or is_sleep_act
			or is_affection_act
			or is_handshake_act
			or is_empty_hand_v10_act
			or (is_press_shoot and active_prop_name != "camera_dslr")
			or (active_prop_name == "volleyball" and activity == "wave")
		)
		if bool(rig["salute_hiding_prop"]) != hide_r_prop:
			rig["salute_hiding_prop"] = hide_r_prop
			(rig["prop_holder"] as Node3D).visible = (not hide_r_prop) and (not umb_vis)

	# 1b. BUG-03: Automatic handheld 1-DC DSLR during press_camera_shoot + hide chest strap DSLR (0 duplicate cameras, 0 empty hands!)
	var want_auto_cam := is_press_shoot and (active_prop_name != "camera_dslr") and (not umb_vis)
	if want_auto_cam:
		var auto_cam := _get_or_attach_auto_camera_node(rig)
		if auto_cam != null and not auto_cam.visible:
			auto_cam.visible = true
	else:
		var auto_cam_existing: Node3D = rig["auto_camera_node"] as Node3D
		if auto_cam_existing != null and auto_cam_existing.visible:
			auto_cam_existing.visible = false
	var active_chest_glb: String = rig["active_chest_glb"]
	if active_chest_glb == "Accessory_PressCamera":
		var chest_acc_h: Node3D = rig["chest_glb_acc_holder"]
		if chest_acc_h != null:
			var want_chest_cam := (weather_gear_str != "poncho") and (not holding_dslr)
			if chest_acc_h.visible != want_chest_cam:
				chest_acc_h.visible = want_chest_cam

	# 2. Zero-alloc offhand prop visibility rule (open_book during study_write, clipboard during doctor_exam, wands always)
	var off_rule: String = rig["offhand_auto_pose"]
	if not off_rule.is_empty():
		var lh_node: Node3D = rig["prop_l_holder"]
		var show_l := false
		if off_rule == "always":
			var is_empty_l_act := (
				activity == "arms_crossed_brief"
				or activity == "wife_greet_warm"
				or activity == "wife_tie_apron"
				or activity == "wind_hold_hat"
				or activity == "rain_dash_cover"
				or activity == "hand_fan_heat"
				or activity == "canteen_laugh_pat"
				or activity == "elder_taichi"
				or activity == "incense_bow"
				or activity == "laundry_hang"
				or activity == "pull_mooring_line"
				or activity == "crouch_sort_produce"
				or activity == "mend_fishing_net"
				or activity == "play_chess_seated"
				or activity == "check_wristwatch"
				or activity == "yawn_stretch_tired"
				or activity == "sar_hoist_rappel"
				or activity == "victim_tread_water"
			)
			show_l = (not is_salute_like) and (not is_sleep_act) and (not is_affection_act) and (not is_handshake_act) and (not is_empty_l_act)
		elif off_rule == "study":
			show_l = (activity == "study_write" or activity == "study_class" or activity == "raise_hand_class")
		elif off_rule == "doctor":
			show_l = (activity == "doctor_exam" or activity == "examine_med")
		if lh_node.visible != show_l:
			lh_node.visible = show_l

	# 3. Dynamic 3D student backpack rule: ONLY shown during outdoor school commute & never seated/sleeping/playing/affection!
	var rig_btype: String = rig["body_type"]
	if rig_btype == "child" or rig_btype == "teen_male" or rig_btype == "teen_female":
		var bp_h: Node3D = rig["backpack_holder"]
		var show_bp := (
			bool(rig["backpack_allowed"])
			and (not is_seated_act)
			and (not is_sleep_act)
			and (not is_affection_act)
			and (activity != "volleyball_play")
			and (activity != "volleyball_dig")
			and (activity != "volleyball_set")
			and (activity != "kid_play_bounce")
		)
		if bp_h.visible != show_bp:
			bp_h.visible = show_bp

	# 3b. Hide actual hats/helmets during sleep & family affection poses (preserve GLB hair & pure hairstyles!)
	var hat_h: Node3D = rig["hat_holder"]
	if hat_h != null:
		var show_hat := (weather_gear_str != "poncho") and not (bool(rig["wearing_hat"]) and (is_sleep_act or is_affection_act))
		if hat_h.visible != show_hat:
			hat_h.visible = show_hat

	# Organic continuous breathing & subtle micro-life sway on ALL awake poses
	var breath := sin(t * 2.15)
	var slow_sway := sin(t * 1.15)

	var hips_off := Vector3.ZERO
	var hips_e := Vector3.ZERO
	var spine_e := Vector3(breath * 0.014, 0.0, slow_sway * 0.012)
	var chest_e := Vector3(breath * 0.022, 0.0, 0.0)
	var neck_e := Vector3.ZERO
	var head_e := Vector3(breath * 0.015, 0.0, 0.0)

	# 8 new V10 anatomical bones: Clavicle/ShoulderL-R, FingerGripL-R, ToeL-R, HairFlow, SkirtFlow
	# ShoulderL/R start at ZERO so scapular-humeral rhythm reliably detects untouched shoulders (breathing lift added after!).
	var shld_l_e := Vector3.ZERO
	var shld_r_e := Vector3.ZERO
	var finger_l_e := Vector3(0.04, 0.0, -0.16)
	var finger_r_e := Vector3(0.04, 0.0, 0.16)
	var toe_l_e := Vector3.ZERO
	var toe_r_e := Vector3.ZERO
	var hair_flow_e := Vector3.ZERO
	var skirt_flow_e := Vector3.ZERO
	var stride_move_amp: float = 0.0
	var stride_sin_val: float = 0.0
	var stride_is_fast: bool = false

	# Natural relaxed arm rest posture (slight elbow flexion & wrist ease -- NEVER mannequin stiff!)
	var arm_l_e := Vector3(0.05, 0.0, 0.05)
	var fore_l_e := Vector3(0.16, 0.0, 0.0)
	var hand_l_e := Vector3(0.06, 0.0, 0.04)

	var arm_r_e := Vector3(0.05, 0.0, -0.05)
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
	var hips_rest_y: float = float(rig["hips_rest_y"]) if (is_seated_act or is_sleep_act) else 0.0
	var seat_drop: float = 0.0
	var sit_thigh_x: float = 0.0
	var sit_shin_x: float = 0.0
	var sit_foot_x: float = 0.0
	if is_seated_act:
		var thigh_dy: float = float(rig["thigh_dy"])
		var thigh_r: float = float(rig["thigh_r"])
		var foot_sole_h: float = float(rig["foot_sole_h"])
		var eff_seat_h: float = seat_height if seat_height > 0.05 else 0.46
		seat_drop = ((eff_seat_h + thigh_r - thigh_dy) - hips_rest_y) * inv_scale
		var leg_clearance: float = (eff_seat_h + thigh_r) - (shin_len + foot_sole_h)
		sit_thigh_x = acos(clampf(leg_clearance / maxf(thigh_len, 0.24), -0.06, 0.28))
		sit_shin_x = -sit_thigh_x + clampf((leg_clearance - 0.05) * 0.35, -0.04, 0.12)
		sit_foot_x = -(sit_thigh_x + sit_shin_x) + 0.02

	match activity:
		"walk", "run", "jog", "march", "walk_nod_greet":
			var is_run := (activity == "run" or activity == "jog")
			var is_march := (activity == "march")
			var is_nod_greet := (activity == "walk_nod_greet")
			var amp := 0.0 if move_ratio < 0.08 else clampf(move_ratio, 0.25, 1.0)
			var s := sin(t)
			var c := cos(t)
			stride_move_amp = amp
			stride_sin_val = s
			stride_is_fast = is_run

			# 4 Distinct Gait Profiles ("military" | "female" | "elder" | "child")
			var leg_mul := 1.0
			var arm_mul := 1.0
			var hip_sway_mul := 1.0
			var hip_roll_mul := 1.0
			var bounce_mul := 1.0
			var spine_bias := 0.0
			var knee_bias := 0.06
			var knee_lift_mul := 1.0
			var arm_out_z := 0.06
			var elbow_base := 1.15 if is_run else 0.28
			if gait_style == "female":
				leg_mul = 0.88
				arm_mul = 0.78
				hip_sway_mul = 1.42
				hip_roll_mul = 1.48
				bounce_mul = 0.88
				spine_bias = 0.025
				arm_out_z = 0.045
				elbow_base = 1.08 if is_run else 0.36
			elif gait_style == "elder":
				leg_mul = 0.66
				arm_mul = 0.56
				hip_sway_mul = 1.38
				hip_roll_mul = 1.15
				bounce_mul = 0.52
				spine_bias = -0.14
				knee_bias = 0.18
				knee_lift_mul = 0.68
				arm_out_z = 0.08
				elbow_base = 0.82 if is_run else 0.34
			elif gait_style == "child":
				leg_mul = 1.04
				arm_mul = 1.28
				hip_sway_mul = 1.12
				hip_roll_mul = 1.10
				bounce_mul = 1.45
				spine_bias = -0.05
				knee_lift_mul = 1.18
				arm_out_z = 0.11
				elbow_base = 1.22 if is_run else 0.34
			else:
				# "military": crisp upright bearing, squared shoulders, disciplined stride
				leg_mul = 1.06
				arm_mul = 1.12
				hip_sway_mul = 0.70
				hip_roll_mul = 0.65
				bounce_mul = 0.96
				spine_bias = 0.015

			var swing_leg := (0.92 if is_run else (0.72 if is_march else 0.56)) * amp * leg_mul
			var swing_arm := (0.98 if is_run else (0.86 if is_march else 0.48)) * amp * arm_mul

			# Proportioned hip bounce scaled by leg_ratio + gait profile (zero elder floor sink!)
			var elder_crouch := 0.0
			hips_off.y = (((0.038 if is_run else 0.020) * absf(c) - (0.024 if is_run else 0.009)) * bounce_mul) * amp * leg_ratio + elder_crouch
			hips_off.x = -s * 0.013 * hip_sway_mul * amp * leg_ratio
			hips_e.y = s * (0.14 if is_run else 0.08) * (1.22 if gait_style == "female" else 1.0) * amp
			hips_e.z = s * 0.032 * hip_roll_mul * amp
			# NEGATIVE spine_e.x leans forward into stride (-Z)!
			spine_e.x = -(0.14 if is_run else 0.04) * amp + spine_bias
			spine_e.z = s * (0.028 if gait_style == "elder" else (0.014 if gait_style == "child" else 0.008)) * amp
			chest_e.y = -s * (0.20 if is_run else 0.12) * amp
			if gait_style == "elder":
				chest_e.x -= 0.05
				neck_e.x += 0.10
			elif gait_style == "child":
				head_e.z = s * 0.045 * amp
			neck_e.y = s * 0.06 * amp
			# Natural clavicle counter-swing with arm stride (same Y twist sign on L and R!)
			shld_l_e = Vector3(0.0, s * 0.075 * amp, -breath * 0.018 - maxf(0.0, -s) * 0.025 * amp)
			shld_r_e = Vector3(0.0, s * 0.075 * amp, breath * 0.018 + maxf(0.0, s) * 0.025 * amp)

			# Left & Right leg swing with realistic knee bend + flat mid-stance ankle pitch + ToeL/R push-off flex!
			thigh_l_e.x = s * swing_leg
			thigh_r_e.x = -s * swing_leg
			shin_l_e.x = -(knee_bias + maxf(0.0, -s * 0.45 + c * 0.72) * (1.25 if is_run else 0.78) * knee_lift_mul) * amp
			shin_r_e.x = -(knee_bias + maxf(0.0,  s * 0.45 - c * 0.72) * (1.25 if is_run else 0.78) * knee_lift_mul) * amp
			foot_l_e.x = clampf(maxf(0.0, s) * 0.20 - maxf(0.0, -s) * 0.28 + maxf(0.0, c) * 0.06, -0.34, 0.24) * amp
			foot_r_e.x = clampf(maxf(0.0, -s) * 0.20 - maxf(0.0, s) * 0.28 + maxf(0.0, -c) * 0.06, -0.34, 0.24) * amp
			var toe_push_gain := (0.48 if is_run else 0.32) * (0.65 if gait_style == "elder" else 1.0)
			toe_l_e.x = maxf(0.0, -s * 0.65 - c * 0.35) * toe_push_gain * amp
			toe_r_e.x = maxf(0.0,  s * 0.65 + c * 0.35) * toe_push_gain * amp

			# Walking Prop-Carry Layer: natural grip for rifle, cup, tray, clipboard/book, watering_can, volleyball, fishing_rod, broom!
			if active_prop_name == "rifle":
				# Modern STV-380 2-Hand Patrol Walk Carry (exact FK: +Z rail/optics UP & gently forward, never rolled into chest!)
				var bob := s * 0.04 * amp
				shld_l_e = Vector3(0.0, 0.0, -breath * 0.012)
				shld_r_e = Vector3(0.0, 0.0, breath * 0.012)
				arm_r_e = Vector3(0.28 + bob, 0.0, 0.04)
				fore_r_e = Vector3(1.16, 0.0, 0.16)
				hand_r_e = Vector3(-0.12, -0.18, -0.15)
				arm_l_e = Vector3(0.685 + bob, 0.0, 0.0)
				fore_l_e = Vector3(1.510, 0.0, -0.490)
				hand_l_e = Vector3.ZERO
			elif active_prop_name == "fish_tray":
				# Two-handed seafood tray carried flat & level at waist!
				var tb := s * 0.025 * amp
				arm_l_e = Vector3(0.30 + tb, 0.0, 0.08)
				fore_l_e = Vector3(1.24 - tb, 0.0, -0.14)
				hand_l_e = Vector3(0.08, 0.0, 0.0)
				arm_r_e = Vector3(0.30 - tb, 0.0, -0.08)
				fore_r_e = Vector3(1.24 + tb, 0.0, 0.14)
				hand_r_e = Vector3(0.08, 0.0, 0.0)
			elif active_prop_name == "tea_cup" or active_prop_name == "coffee_cup":
				# Right hand holds cup strictly upright (+-3 deg) at waist-chest height; left arm swings naturally!
				arm_l_e = Vector3(-s * swing_arm + (0.10 if is_run else 0.02), 0.0, arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				var cb := s * 0.02 * amp
				arm_r_e = Vector3(0.34 + cb, 0.0, -0.08)
				fore_r_e = Vector3(1.20 - cb, 0.0, 0.10)
				hand_r_e = Vector3(0.07, 0.0, 0.04)
			elif active_prop_name == "clipboard" or active_prop_name == "rugged_tablet" or active_prop_name == "book":
				# Tucked neatly at right hip/side while walking; left arm swings naturally!
				arm_l_e = Vector3(-s * swing_arm + (0.10 if is_run else 0.02), 0.0, arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				arm_r_e = Vector3(0.14 + s * 0.08 * amp, 0.0, -0.12)
				fore_r_e = Vector3(0.56, 0.0, 0.18)
				hand_r_e = Vector3(-0.10, 0.0, 0.08)
			elif active_prop_name == "walkie_talkie":
				# Held naturally upright at waist-chest height (antenna vertical); left arm swings freely!
				arm_l_e = Vector3(-s * swing_arm + (0.10 if is_run else 0.02), 0.0, arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				var wb := s * 0.03 * amp
				arm_r_e = Vector3(0.28 + wb, 0.0, -0.10)
				fore_r_e = Vector3(1.18 - wb, 0.0, 0.12)
				hand_r_e = Vector3(0.10, 0.0, 0.04)
			elif active_prop_name == "watering_can":
				# Held upright down at right side (arm+fore+hand ~= 1.55 rad keeps can upright & spout forward!)
				arm_l_e = Vector3(-s * swing_arm + 0.02, 0.0, 0.08)
				fore_l_e = Vector3(0.28 + maxf(0.0, -s) * 0.22 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.10 * amp, 0.0, 0.05)
				arm_r_e = Vector3(0.12 + s * 0.07 * amp, 0.0, -0.15)
				fore_r_e = Vector3(0.46, 0.0, 0.0)
				hand_r_e = Vector3(0.97 - s * 0.05 * amp, 0.0, 0.0)
			elif active_prop_name == "volleyball":
				# Cradled naturally under right arm/hip while walking!
				arm_l_e = Vector3(-s * swing_arm + 0.04, 0.0, arm_out_z)
				fore_l_e = Vector3(0.32 + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				arm_r_e = Vector3(0.18 + s * 0.06 * amp, 0.0, -0.16)
				fore_r_e = Vector3(0.92, 0.0, 0.30)
				hand_r_e = Vector3(0.12, 0.0, 0.0)
			elif active_prop_name == "fishing_rod":
				# Carried sloped over right shoulder with rod tip pointing high into sky (+Y/+Z, zero ground stab!)
				arm_l_e = Vector3(-s * swing_arm + (0.10 if is_run else 0.02), 0.0, arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				var rb := s * 0.03 * amp
				arm_r_e = Vector3(0.46 + rb, 0.0, -0.22)
				fore_r_e = Vector3(1.88 - rb * 0.5, 0.0, 0.08)
				hand_r_e = Vector3(0.92, 0.0, -0.36)
			elif active_prop_name == "broom":
				# Held neatly upright at right side (zero hip clipping, bristles cleanly above pavement!)
				arm_l_e = Vector3(-s * swing_arm + (0.10 if is_run else 0.02), 0.0, arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				var bb := s * 0.04 * amp
				arm_r_e = Vector3(0.38 + bb, 0.0, -0.15)
				fore_r_e = Vector3(1.68 - bb * 0.5, 0.0, -0.35)
				hand_r_e = Vector3(-0.160, 0.826, -0.884)
			elif active_prop_name == "camera_dslr":
				# DSLR camera carried steady at waist-chest height in right hand; left arm swings freely!
				arm_l_e = Vector3(-s * swing_arm + (0.10 if is_run else 0.02), 0.0, arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * 0.26 * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.12 * amp, 0.0, 0.05)
				var dcb := s * 0.025 * amp
				arm_r_e = Vector3(0.32 + dcb, 0.0, -0.10)
				fore_r_e = Vector3(1.18 - dcb, 0.0, 0.16)
				hand_r_e = Vector3(0.06, 0.0, 0.04)
			else:
				arm_l_e = Vector3(-s * swing_arm + (0.12 if is_run else 0.02), 0.0, arm_out_z)
				arm_r_e = Vector3( s * swing_arm + (0.12 if is_run else 0.02), 0.0, -arm_out_z)
				fore_l_e = Vector3(elbow_base + maxf(0.0, -s) * (0.45 if is_run else 0.26) * amp, 0.0, 0.0)
				fore_r_e = Vector3(elbow_base + maxf(0.0,  s) * (0.45 if is_run else 0.26) * amp, 0.0, 0.0)
				hand_l_e = Vector3(-s * 0.14 * amp, 0.0, 0.06)
				hand_r_e = Vector3( s * 0.14 * amp, 0.0, -0.06)
				if is_run:
					finger_l_e = Vector3(0.18, 0.0, -0.68)
					finger_r_e = Vector3(0.18, 0.0, 0.68)

			if is_nod_greet:
				# V13.0.0 Friendly nod + relaxed chest/shoulder-level right-hand wave (never blocks eyes/face; blocked when holding heavy/2-hand props!)
				var ng_nod: float = 0.5 + 0.5 * sin(t * 2.8)
				var ng_wave: float = sin(t * 5.6)
				neck_e.x -= 0.06 * ng_nod
				head_e.x -= 0.16 * ng_nod
				head_e.z += ng_wave * 0.03
				var block_greet_wave := (
					active_prop_name == "fish_tray"
					or active_prop_name == "rifle"
					or active_prop_name == "broom"
					or active_prop_name == "watering_can"
					or active_prop_name == "fishing_rod"
					or active_prop_name == "guitar"
					or active_prop_name == "camera_dslr"
					or active_prop_name == "meal_tray"
				)
				if not block_greet_wave:
					shld_r_e = Vector3(0.0, 0.03, 0.04)
					arm_r_e = Vector3(0.68 + ng_wave * 0.05, 0.04, -0.34 + ng_wave * 0.05)
					fore_r_e = Vector3(1.12, 0.0, 0.04 + ng_wave * 0.14)
					hand_r_e = Vector3(-0.08, 0.0, ng_wave * 0.18)
					finger_r_e = Vector3(0.04, 0.0, 0.12)

		"jump", "fall":
			# Athletic airborne pose for PlayerCommander TPP!
			var is_fall := (activity == "fall")
			hips_off.y = (0.06 if not is_fall else 0.02) * leg_ratio
			spine_e.x = -0.12 if not is_fall else -0.18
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
			var sp := clampf(move_ratio, 0.45, 1.15)
			var roll_b := sin(t) * 0.22 * sp
			var kick_f := sin(t * 2.5)
			hips_off = Vector3(0.0, 0.28 + sin(t * 2.0) * 0.025, 0.0)
			hips_e = Vector3(-1.24, 0.0, roll_b)
			spine_e = Vector3(0.08, 0.0, -roll_b * 0.25)
			chest_e = Vector3(0.06, sin(t) * 0.10, -roll_b * 0.20)
			neck_e = Vector3(0.24, 0.0, 0.0)
			head_e = Vector3(0.56, sin(t * 0.5) * 0.14, 0.0)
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
			thigh_l_e = Vector3(-0.14 + kick_f * 0.28 * sp, 0.0, 0.05)
			shin_l_e = Vector3(-0.26 - maxf(0.0, -kick_f) * 0.28 * sp, 0.0, 0.0)
			foot_l_e = Vector3(-0.56, 0.0, 0.0)
			thigh_r_e = Vector3(-0.14 - kick_f * 0.28 * sp, 0.0, -0.05)
			shin_r_e = Vector3(-0.26 - maxf(0.0, kick_f) * 0.28 * sp, 0.0, 0.0)
			foot_r_e = Vector3(-0.56, 0.0, 0.0)

		"salute":
			# EXACT FK-Verified Vietnamese Naval Salute (rifle auto-slung, non-rifle HandR prop hidden!)
			spine_e = Vector3(-0.02 + breath * 0.008, 0.0, 0.0)
			chest_e = Vector3(-0.02 + breath * 0.012, 0.0, 0.0)
			arm_r_e = Vector3(1.90, 0.80, -0.10)
			fore_r_e = Vector3(2.20, 0.0, 0.40)
			hand_r_e = Vector3(0.02, 0.0, 0.02)
			arm_l_e = Vector3(0.02, 0.0, 0.03)
			fore_l_e = Vector3(0.06, 0.0, 0.0)
			hand_l_e = Vector3.ZERO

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
			# Exact dynamic seat-grounded sit: thighs flush on seat_height, feet natural on floor!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(-0.03 + breath * 0.012, 0.0, 0.0)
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
			# Seated lively conversation (keeps character seated cleanly on chair!)
			var sg1 := sin(t * 2.9)
			var sg2 := sin(t * 2.1 + 0.9)
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(-0.05 + breath * 0.012, sg2 * 0.045, 0.0)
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

		"sit_phone":
			# NEW POSE: Seated 2-hand smartphone hold with relaxed thumb-scrolling!
			var thumb := sin(t * 3.8) * 0.03
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(-0.08 + breath * 0.010, 0.0, 0.0)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			arm_l_e = Vector3(0.46, 0.0, 0.28)
			fore_l_e = Vector3(1.78 - thumb * 0.4, 0.0, -0.90)
			hand_l_e = Vector3(0.12 + thumb, 0.0, -0.04)
			arm_r_e = Vector3(0.44, 0.0, -0.18)
			fore_r_e = Vector3(1.74 + thumb * 0.5, 0.0, 0.88)
			hand_r_e = Vector3(0.14 + thumb * 1.2, 0.0, 0.04)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.22 + breath * 0.012, sin(t * 0.75) * 0.05, 0.0)

		"steer_wheel":
			# Commander seated naturally in UAZ-469 / KamAZ-65224 gripping steering wheel!
			hips_off = Vector3(0.0, seat_drop + 0.02, 0.0)
			spine_e = Vector3(-0.08 + breath * 0.01, 0.0, 0.0)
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
			# Seated tea/coffee sipping: cup stays strictly upright at rest and brings rim smoothly to lips!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(-0.03 + breath * 0.010, 0.0, 0.0)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			var sip := clampf(sin(t * 0.85) * 1.35 - 0.15, 0.0, 1.0)
			arm_r_e = Vector3(lerpf(0.38, 0.98, sip), 0.0, lerpf(-0.12, -0.16, sip))
			fore_r_e = Vector3(lerpf(1.06, 2.26, sip), 0.0, lerpf(0.20, 0.72, sip))
			hand_r_e = Vector3(lerpf(0.14, -1.22, sip), lerpf(0.0, 0.12, sip), lerpf(-0.14, -0.55, sip))
			arm_l_e = Vector3(0.36, 0.0, 0.08)
			fore_l_e = Vector3(0.84, 0.0, -0.16)
			head_e = Vector3(lerpf(0.04, -0.08, sip), sin(t * 0.6) * 0.08, 0.0)

		"type_radar", "type_console":
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.11, 0.0, 0.0)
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
			spine_e = Vector3(-0.12, 0.0, 0.0)
			arm_l_e = Vector3(0.56, 0.0, 0.12)
			fore_l_e = Vector3(1.18, 0.0, -0.26)
			hand_l_e = Vector3(0.22, 0.0, 0.0)
			arm_r_e = Vector3(0.56, 0.0, -0.12)
			fore_r_e = Vector3(1.18, 0.0, 0.26)
			hand_r_e = Vector3(0.22, 0.0, 0.0)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.22, sin(t * 0.7) * 0.07, 0.0)

		"read_book_2hand":
			# NEW POSE: Seated 2-hand open_book reading with gentle periodic page-turn beat!
			var page_turn := clampf(sin(t * 0.55) * 4.2 - 3.2, 0.0, 1.0)
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.08 + breath * 0.010, 0.0, 0.0)
			arm_l_e = Vector3(0.31, 0.0, 0.065)
			fore_l_e = Vector3(1.70, 0.0, -0.55)
			hand_l_e = Vector3(0.16, 0.0, 0.0)
			arm_r_e = Vector3(0.31 + page_turn * 0.14, 0.0, -0.065)
			fore_r_e = Vector3(1.70 + page_turn * 0.18, 0.0, 0.55 + page_turn * 0.36)
			hand_r_e = Vector3(0.16 - page_turn * 0.24, 0.0, page_turn * 0.22)
			neck_e = Vector3(-0.12, 0.0, 0.0)
			head_e = Vector3(-0.20, sin(t * 0.9) * 0.09, 0.0)

		"study_class":
			# Primary/secondary school student seated neatly at desk writing in notebook!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.14, 0.0, 0.0)
			var scrib := sin(t * 5.8) * 0.08
			arm_l_e = Vector3(0.205, 0.0, 0.06)
			fore_l_e = Vector3(1.56, 0.0, -0.54)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(0.52 + scrib * 0.35, 0.0, -0.06)
			fore_r_e = Vector3(1.82 + scrib * 0.30, 0.0, 0.76 + scrib)
			hand_r_e = Vector3(0.25 + scrib * 1.1, 0.0, -0.10 + scrib)
			neck_e = Vector3(-0.12, 0.0, 0.0)
			head_e = Vector3(-0.18, sin(t * 0.85) * 0.08, 0.04)

		"study_write":
			# NEW POSE: Seated student holding open_book in left hand while writing cleanly with pen tip on open page!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.14 + breath * 0.008, 0.0, 0.0)
			var wr_s := sin(t * 6.4) * 0.06
			var wr_line := sin(t * 1.1) * 0.08
			arm_l_e = Vector3(0.205, 0.0, 0.06)
			fore_l_e = Vector3(1.56, 0.0, -0.54)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(0.52 + wr_s * 0.35, 0.0, -0.06)
			fore_r_e = Vector3(1.82 + wr_s * 0.30, 0.0, 0.76 + wr_line + wr_s * 0.8)
			hand_r_e = Vector3(0.25 + wr_s * 1.1, 0.0, -0.10 + wr_s * 0.9)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.20, wr_line * 0.5, 0.03)

		"eat_meal":
			# Seated at Vietnamese family dining table lifting rice/chopsticks!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.08, 0.0, 0.0)
			var bite := clampf(sin(t * 1.65) * 1.2, 0.0, 1.0)
			arm_l_e = Vector3(0.56, 0.0, 0.12)
			fore_l_e = Vector3(1.15, 0.0, -0.26)
			hand_l_e = Vector3(0.18, 0.0, 0.0)
			arm_r_e = Vector3(lerpf(0.54, 0.92, bite), 0.0, -0.10)
			fore_r_e = Vector3(lerpf(1.04, 1.82, bite), 0.0, 0.26)
			hand_r_e = Vector3(lerpf(0.18, -0.25, bite), 0.0, 0.0)
			head_e = Vector3(lerpf(-0.14, -0.02, bite), sin(t * 0.7) * 0.10, 0.0)

		"sit_watch_tv":
			# Relaxed sofa watch pose enjoying VTV1 with family
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(0.06 + breath * 0.010, 0.0, 0.0)
			chest_e = Vector3(0.02 + breath * 0.014, 0.0, 0.0)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.05)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.05)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			arm_l_e = Vector3(0.28, 0.0, 0.16)
			fore_l_e = Vector3(0.92, 0.0, -0.24)
			hand_l_e = Vector3(0.10, 0.0, 0.04)
			arm_r_e = Vector3(0.28, 0.0, -0.16)
			fore_r_e = Vector3(0.92, 0.0, 0.24)
			hand_r_e = Vector3(0.10, 0.0, -0.04)
			neck_e = Vector3(0.01, 0.02 * sin(t * 0.7), 0.0)
			head_e = Vector3(0.03, 0.05 * sin(t * 0.7), 0.0)

		"sleep_lie":
			# FIXED: +PI*0.5 pitch lies FACE-UP on back with head resting cleanly on pillow!
			hips_off = Vector3(0.0, (-hips_rest_y + 0.13 * rig_scale) * inv_scale, 0.0)
			hips_e = Vector3(PI * 0.5, 0.0, 0.0)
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

		"sleep_cuddle_husband", "sleep_cuddle_wife":
			# Face-up on mattress gently angled toward partner with slow rhythmic breathing
			var is_husb := (activity == "sleep_cuddle_husband")
			var sgn := 1.0 if is_husb else -1.0
			var sleep_b := sin(t * 1.1)
			hips_off = Vector3(0.0, (-hips_rest_y + 0.13 * rig_scale) * inv_scale, 0.0)
			hips_e = Vector3(PI * 0.5, 0.0, 0.16 * sgn)
			spine_e = Vector3(sleep_b * 0.016, 0.0, 0.0)
			chest_e = Vector3(sleep_b * 0.026, 0.0, 0.0)
			neck_e = Vector3(-0.04, 0.06 * sgn, 0.0)
			head_e = Vector3(-0.08, 0.20 * sgn, 0.05 * sgn)
			if is_husb:
				arm_l_e = Vector3(0.14, 0.0, 0.22)
				fore_l_e = Vector3(0.36, 0.0, -0.26)
				hand_l_e = Vector3(0.06, 0.0, 0.0)
				arm_r_e = Vector3(0.08, 0.0, -0.18)
				fore_r_e = Vector3(0.32, 0.0, 0.20)
				hand_r_e = Vector3(0.06, 0.0, 0.0)
			else:
				arm_l_e = Vector3(0.08, 0.0, 0.18)
				fore_l_e = Vector3(0.32, 0.0, -0.20)
				hand_l_e = Vector3(0.06, 0.0, 0.0)
				arm_r_e = Vector3(0.14, 0.0, -0.22)
				fore_r_e = Vector3(0.36, 0.0, 0.26)
				hand_r_e = Vector3(0.06, 0.0, 0.0)
			thigh_l_e = Vector3(0.08, 0.0, 0.04)
			shin_l_e = Vector3(-0.16, 0.0, 0.0)
			foot_l_e = Vector3(-0.22, 0.0, 0.0)
			thigh_r_e = Vector3(0.05, 0.0, -0.04)
			shin_r_e = Vector3(-0.10, 0.0, 0.0)
			foot_r_e = Vector3(-0.22, 0.0, 0.0)

		"kiss_forehead_giver":
			# Exact FK-solved gentle forehead kiss (D = 0.39m) with calm breathing
			var kf_b := 0.015 * sin(t * 1.6)
			spine_e = Vector3(-0.06 + kf_b * 0.4, 0.0, 0.0)
			chest_e = Vector3(-0.08 + kf_b, 0.0, 0.0)
			neck_e = Vector3(-0.10, 0.0, 0.0)
			head_e = Vector3(-0.14, 0.0, 0.0)
			arm_r_e = Vector3(0.242, 0.0, -0.086)
			fore_r_e = Vector3(1.664, 0.0, 0.152)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(0.242, 0.0, 0.086)
			fore_l_e = Vector3(1.664, 0.0, -0.152)
			hand_l_e = Vector3.ZERO

		"kiss_forehead_receiver":
			# Exact FK-solved forehead kiss partner pose
			var kfr_b := 0.012 * sin(t * 1.6)
			spine_e = Vector3(-0.06 + kfr_b * 0.4, 0.0, 0.0)
			chest_e = Vector3(-0.08 + kfr_b, 0.0, 0.0)
			neck_e = Vector3(-0.18, 0.0, 0.0)
			head_e = Vector3(-0.22, 0.0, 0.0)
			arm_r_e = Vector3(0.042, 0.0, 0.099)
			fore_r_e = Vector3(1.864, 0.0, 0.140)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(0.042, 0.0, -0.099)
			fore_l_e = Vector3(1.864, 0.0, -0.140)
			hand_l_e = Vector3.ZERO

		"hug_wife_giver":
			# Exact Python-FK-verified zero-clipping warm spouse embrace (D = 0.35m, min_ellip = 1.12)
			spine_e = Vector3(-0.05, 0.0, 0.015 * sin(t * 1.4))
			chest_e = Vector3(-0.06 + 0.010 * sin(t * 1.6), 0.0, 0.0)
			neck_e = Vector3(-0.08, -0.24, -0.15)
			head_e = Vector3(-0.08, -0.22, -0.14)
			arm_r_e = Vector3(0.791, 0.0, -0.320)
			fore_r_e = Vector3(1.152, -0.192, 0.550)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(0.791, 0.0, 0.320)
			fore_l_e = Vector3(1.152, 0.192, -0.550)
			hand_l_e = Vector3.ZERO

		"hug_wife_receiver":
			# Exact Python-FK-verified zero-clipping spouse embrace partner pose (min_ellip = 1.12)
			spine_e = Vector3(-0.06, 0.0, -0.015 * sin(t * 1.4))
			chest_e = Vector3(-0.06 + 0.010 * sin(t * 1.6), 0.0, 0.0)
			neck_e = Vector3(-0.04, -0.26, -0.16)
			head_e = Vector3(-0.04, -0.24, -0.15)
			arm_r_e = Vector3(1.075, 0.219, -0.320)
			fore_r_e = Vector3(0.925, -0.220, 0.770)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(1.075, -0.219, 0.320)
			fore_l_e = Vector3(0.925, 0.220, -0.770)
			hand_l_e = Vector3.ZERO

		"pat_head_son":
			# Exact FK-solved gentle head-pat for older son (D = 0.48m)
			spine_e = Vector3(-0.08, 0.0, 0.0)
			chest_e = Vector3(-0.06, 0.0, 0.0)
			neck_e = Vector3(-0.12, 0.0, 0.0)
			head_e = Vector3(-0.14, 0.0, 0.0)
			arm_r_e = Vector3(1.514, 0.0, 0.352 + 0.09 * sin(t * 5.5))
			fore_r_e = Vector3(0.648, 0.0, 0.072)
			hand_r_e = Vector3(-0.35, 0.0, 0.0)
			arm_l_e = Vector3(0.45, 0.0, -0.10)
			fore_l_e = Vector3(0.40, 0.0, -0.12)
			hand_l_e = Vector3.ZERO

		"pat_head_daughter":
			# Exact FK-solved half-kneel gentle head-pat for younger daughter (D = 0.50m)
			hips_off = Vector3(0.0, -0.20 * inv_scale, 0.0)
			thigh_l_e = Vector3(0.71, 0.0, 0.06)
			shin_l_e = Vector3(-1.42, 0.0, 0.0)
			foot_l_e = Vector3(0.71, 0.0, 0.0)
			thigh_r_e = Vector3(0.71, 0.0, -0.06)
			shin_r_e = Vector3(-1.42, 0.0, 0.0)
			foot_r_e = Vector3(0.71, 0.0, 0.0)
			spine_e = Vector3(-0.12, 0.0, 0.0)
			chest_e = Vector3(-0.10, 0.0, 0.0)
			neck_e = Vector3(-0.10, 0.0, 0.0)
			head_e = Vector3(-0.10, 0.0, 0.0)
			arm_r_e = Vector3(1.537, 0.0, 0.409 + 0.09 * sin(t * 5.5))
			fore_r_e = Vector3(0.617, 0.0, -0.033)
			hand_r_e = Vector3(-0.35, 0.0, 0.0)
			arm_l_e = Vector3(0.50, 0.0, -0.12)
			fore_l_e = Vector3(0.55, 0.0, -0.10)
			hand_l_e = Vector3.ZERO

		"pat_head_receive":
			# Cheerful kid enjoying head pat looking happily up at parent
			var pr_s := sin(t * 3.2)
			spine_e = Vector3(0.02, 0.0, 0.035 * pr_s)
			chest_e = Vector3(breath * 0.014, 0.0, 0.0)
			neck_e = Vector3(0.14, 0.0, 0.0)
			head_e = Vector3(0.15, 0.08 * pr_s, 0.05 * pr_s)
			arm_l_e = Vector3(0.18, 0.0, 0.10)
			fore_l_e = Vector3(0.45, 0.0, -0.12)
			hand_l_e = Vector3(0.06, 0.0, 0.04)
			arm_r_e = Vector3(0.18, 0.0, -0.10)
			fore_r_e = Vector3(0.45, 0.0, 0.12)
			hand_r_e = Vector3(0.06, 0.0, -0.04)

		"hug_kid_giver":
			# Exact Python-FK-verified zero-clipping crouched fatherly hug (D = 0.42m son / 0.38m daughter)
			hips_off = Vector3(0.0, -0.20 * inv_scale, 0.0)
			thigh_l_e = Vector3(0.71, 0.0, 0.12)
			shin_l_e = Vector3(-1.42, 0.0, 0.0)
			foot_l_e = Vector3(0.71, 0.0, 0.0)
			thigh_r_e = Vector3(0.71, 0.0, -0.12)
			shin_r_e = Vector3(-1.42, 0.0, 0.0)
			foot_r_e = Vector3(0.71, 0.0, 0.0)
			spine_e = Vector3(-0.12, 0.0, 0.0)
			chest_e = Vector3(-0.10, 0.0, 0.0)
			neck_e = Vector3(-0.08, -0.22, -0.14)
			head_e = Vector3(-0.08, -0.20, -0.12)
			arm_r_e = Vector3(1.047, 0.0, -0.320)
			fore_r_e = Vector3(1.000, -0.207, 0.550)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(1.047, 0.0, 0.320)
			fore_l_e = Vector3(1.000, 0.207, -0.550)
			hand_l_e = Vector3.ZERO

		"hug_kid_receiver":
			# Exact Python-FK-verified zero-clipping child hugging parent back warmly
			spine_e = Vector3(-0.06, 0.0, 0.0)
			chest_e = Vector3(-0.06, 0.0, 0.0)
			neck_e = Vector3(0.04, -0.24, -0.14)
			head_e = Vector3(0.04, -0.22, -0.12)
			arm_r_e = Vector3(0.734, 0.220, -0.320)
			fore_r_e = Vector3(1.218, -0.204, 0.582)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(0.734, -0.220, 0.320)
			fore_l_e = Vector3(1.218, 0.204, -0.582)
			hand_l_e = Vector3.ZERO

		"pet_dog_crouch":
			# Exact FK-solved low crouch petting Phu Quoc dog "Vang" (scaled by leg_ratio for zero foot sink across all rigs!)
			hips_off = Vector3(0.0, -0.39 * leg_ratio, 0.0)
			thigh_l_e = Vector3(1.026, 0.0, 0.14)
			shin_l_e = Vector3(-2.052, 0.0, 0.0)
			foot_l_e = Vector3(1.026, 0.0, 0.0)
			thigh_r_e = Vector3(1.026, 0.0, -0.14)
			shin_r_e = Vector3(-2.052, 0.0, 0.0)
			foot_r_e = Vector3(1.026, 0.0, 0.0)
			spine_e = Vector3(-0.22, 0.0, 0.0)
			chest_e = Vector3(-0.18, 0.0, 0.0)
			neck_e = Vector3(-0.18, 0.0, 0.0)
			head_e = Vector3(-0.18, 0.0, 0.0)
			arm_r_e = Vector3(1.047, 0.0, 0.273 + 0.08 * sin(t * 6.0))
			fore_r_e = Vector3(0.111, 0.0, 0.141)
			hand_r_e = Vector3(-0.35, 0.0, 0.0)
			arm_l_e = Vector3(0.42, 0.0, -0.14)
			fore_l_e = Vector3(0.70, 0.0, 0.12)
			hand_l_e = Vector3.ZERO

		"play_guitar":
			# FIXED: Exact FK-solved hands right onto neck fretboard (-0.229,1.299,-0.215) & strings (+0.079,1.210,-0.226)!
			var strum := sin(t * 8.2)
			var chord := sin(t * 1.4)
			spine_e = Vector3(-0.05, sin(t * 1.5) * 0.04, sin(t * 1.5) * 0.03)
			chest_e = Vector3(0.02, 0.04, 0.0)
			# Left hand gripping angled-up fretboard cleanly at Z ~= -0.215m!
			arm_l_e = Vector3(-0.10 + chord * 0.06, 0.0, 0.575)
			fore_l_e = Vector3(2.295 + chord * 0.08, 0.0, -0.22)
			hand_l_e = Vector3(-0.18, 0.0, 0.14)
			# Right hand resting right on guitar strings over soundhole (zero air-strumming!)
			arm_r_e = Vector3(-0.16, 0.0, -0.09)
			fore_r_e = Vector3(2.05 + strum * 0.12, 0.0, 0.55)
			hand_r_e = Vector3(strum * 0.28, 0.0, strum * 0.16)
			head_e = Vector3(-0.10 - absf(sin(t * 2.1)) * 0.05, -0.12, sin(t * 1.5) * 0.07)

		"meditate_pray":
			# Serene standing prayer at Chua Truong Sa Lon (EXACT FK palms clasped in front of chest!)
			spine_e = Vector3(-0.04 + breath * 0.015, 0.0, 0.0)
			chest_e = Vector3(-0.02 + breath * 0.02, 0.0, 0.0)
			neck_e = Vector3(-0.04, 0.0, 0.0)
			head_e = Vector3(-0.06 + breath * 0.015, 0.0, 0.0)
			arm_l_e = Vector3(0.30, 0.0, 0.10)
			fore_l_e = Vector3(2.05, 0.0, -0.72)
			hand_l_e = Vector3(0.15, 0.0, -0.22)
			arm_r_e = Vector3(0.30, 0.0, -0.10)
			fore_r_e = Vector3(2.05, 0.0, 0.72)
			hand_r_e = Vector3(0.15, 0.0, 0.22)

		"cook_stir", "cook_stir_2hand":
			# Standing at stove leaning slightly forward looking DOWN at steaming pot while stirring!
			var is_2h := (activity == "cook_stir_2hand")
			var stir_x := sin(t * (4.8 if is_2h else 4.4))
			var stir_z := cos(t * (4.8 if is_2h else 4.4))
			spine_e = Vector3(-0.10, stir_x * 0.04, 0.0)
			arm_l_e = Vector3(0.56 if is_2h else 0.48, 0.0, 0.10 if is_2h else 0.06)
			fore_l_e = Vector3(0.94 if is_2h else 0.86, 0.0, -0.18 if is_2h else -0.14)
			hand_l_e = Vector3(0.14, 0.0, 0.0)
			arm_r_e = Vector3(0.66 + stir_z * 0.12, 0.0, -0.12 + stir_x * 0.10)
			fore_r_e = Vector3(0.92 + stir_z * 0.14, 0.0, 0.22 + stir_x * 0.18)
			hand_r_e = Vector3(0.24 + stir_z * 0.22, 0.0, stir_x * 0.24)
			neck_e = Vector3(-0.10, 0.0, 0.0)
			head_e = Vector3(-0.18, stir_x * 0.05, 0.0)

		"sort_fish":
			# Leaning forward over seafood crate sorting fresh ocean catch with both hands!
			var sf := sin(t * 3.6)
			spine_e = Vector3(-0.18, sf * 0.06, 0.0)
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
			# Postal clerk leaning gently forward stamping & sorting letters/parcels!
			var stmp := maxf(0.0, sin(t * 4.2))
			spine_e = Vector3(-0.10, 0.0, 0.0)
			arm_l_e = Vector3(0.56, 0.0, 0.10)
			fore_l_e = Vector3(1.04, 0.0, -0.24)
			hand_l_e = Vector3(0.16, 0.0, 0.0)
			arm_r_e = Vector3(0.62 + stmp * 0.28, 0.0, -0.08)
			fore_r_e = Vector3(1.18 - stmp * 0.45, 0.0, 0.16)
			hand_r_e = Vector3(0.22 + stmp * 0.30, 0.0, 0.0)
			head_e = Vector3(-0.18, sin(t * 1.1) * 0.09, 0.0)

		"water_garden":
			var pour := sin(t * 2.2)
			spine_e = Vector3(-0.18, pour * 0.12, 0.0)
			arm_r_e = Vector3(0.78 + pour * 0.14, 0.0, -0.12)
			fore_r_e = Vector3(0.56, 0.0, 0.06)
			hand_r_e = Vector3(0.36 + pour * 0.20, 0.0, 0.0)
			arm_l_e = Vector3(0.18, 0.0, 0.12)
			fore_l_e = Vector3(0.36, 0.0, 0.0)
			head_e = Vector3(-0.20, pour * 0.12, 0.0)

		"repair_weld":
			var work := sin(t * 5.8)
			hips_off = Vector3(0.0, -0.025 * leg_ratio, 0.0)
			spine_e = Vector3(-0.24, 0.0, 0.0)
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

		"examine_med", "doctor_exam":
			# Doctor clinical exam: left hand holds clipboard facing eyes, right hand extends stethoscope chestpiece forward!
			var ex := sin(t * 1.55)
			var is_doc := (activity == "doctor_exam")
			spine_e = Vector3(-0.08, ex * 0.04, 0.0)
			arm_l_e = Vector3(0.34 if is_doc else 0.44, 0.0, 0.12)
			fore_l_e = Vector3(1.48 if is_doc else 1.18, 0.0, -0.28)
			hand_l_e = Vector3(0.14, 0.0, 0.0)
			arm_r_e = Vector3(0.76 + ex * 0.12, 0.0, -0.10)
			fore_r_e = Vector3(0.82 - ex * 0.08, 0.0, 0.22 + ex * 0.08)
			hand_r_e = Vector3(0.06 + ex * 0.06, 0.0, 0.0)
			neck_e = Vector3(-0.06, ex * 0.06, 0.0)
			head_e = Vector3(-0.10, ex * 0.14, 0.0)

		"inspect_cargo":
			# NEW POSE: Port/Warehouse logistics inspection leaning slightly forward checking cargo & manifest!
			var ins := sin(t * 1.8)
			spine_e = Vector3(-0.12 + breath * 0.010, ins * 0.07, 0.0)
			thigh_l_e = Vector3(0.08, 0.0, 0.05)
			shin_l_e = Vector3(-0.12, 0.0, 0.0)
			foot_l_e = Vector3(0.04, 0.0, 0.0)
			thigh_r_e = Vector3(0.06, 0.0, -0.05)
			shin_r_e = Vector3(-0.10, 0.0, 0.0)
			foot_r_e = Vector3(0.04, 0.0, 0.0)
			arm_l_e = Vector3(0.36, 0.0, 0.12)
			fore_l_e = Vector3(1.36, 0.0, -0.24)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(0.72 + ins * 0.22, 0.0, -0.14 + ins * 0.10)
			fore_r_e = Vector3(0.68 - ins * 0.24, 0.0, 0.20)
			hand_r_e = Vector3(0.10 + ins * 0.14, 0.0, 0.0)
			neck_e = Vector3(-0.08, ins * 0.08, 0.0)
			head_e = Vector3(-0.12, ins * 0.14, 0.0)

		"inspect_sandtable":
			# NEW POSE: Command HQ tactical briefing leaning over sandtable / sea chart pointing routes!
			var sw := sin(t * 1.65)
			spine_e = Vector3(-0.18 + breath * 0.010, sw * 0.06, 0.0)
			chest_e = Vector3(-0.06, sw * 0.04, 0.0)
			thigh_l_e = Vector3(0.06, 0.0, 0.06)
			thigh_r_e = Vector3(0.06, 0.0, -0.06)
			arm_l_e = Vector3(0.68, 0.0, 0.18)
			fore_l_e = Vector3(0.56, 0.0, -0.18)
			hand_l_e = Vector3(0.18, 0.0, 0.0)
			arm_r_e = Vector3(0.78 + sw * 0.14, 0.0, -0.16 + sw * 0.12)
			fore_r_e = Vector3(0.62 - sw * 0.12, 0.0, 0.28)
			hand_r_e = Vector3(0.08, 0.0, sw * 0.10)
			neck_e = Vector3(-0.14, sw * 0.06, 0.0)
			head_e = Vector3(-0.22, sw * 0.10, 0.0)

		"sweep_broom":
			# NEW POSE: 2-handed sweeping rhythm with broom handle passing cleanly from HandR through HandL to pavement!
			var swp := sin(t * 3.4)
			hips_off = Vector3(swp * 0.022, breath * 0.005, 0.0)
			spine_e = Vector3(-0.14, swp * 0.10, swp * 0.03)
			chest_e = Vector3(-0.04, swp * 0.08, 0.0)
			thigh_l_e = Vector3(0.08, 0.0, 0.06)
			shin_l_e = Vector3(-0.14, 0.0, 0.0)
			foot_l_e = Vector3(0.06, 0.0, 0.0)
			thigh_r_e = Vector3(-0.04, 0.0, -0.06)
			shin_r_e = Vector3(-0.06, 0.0, 0.0)
			foot_r_e = Vector3(0.06, 0.0, 0.0)
			arm_l_e = Vector3(0.20 + swp * 0.10, 0.0, 0.07 + swp * 0.05)
			fore_l_e = Vector3(1.735, 0.0, -0.705 + swp * 0.14)
			hand_l_e = Vector3(0.0, 0.0, 0.0)
			arm_r_e = Vector3(0.40 + swp * 0.18, 0.0, -0.06 + swp * 0.08)
			fore_r_e = Vector3(0.64 - swp * 0.14, 0.0, 0.68 + swp * 0.16)
			hand_r_e = Vector3(0.0, 0.0, swp * 0.08)
			neck_e = Vector3(-0.10, swp * 0.05, 0.0)
			head_e = Vector3(-0.18, swp * 0.08, 0.0)

		"fish_cast_reel":
			# NEW POSE: Coastal pier fishing -- right hand holds fishing_rod out over sea, left hand reels + periodic cast/tug!
			var cast_b := clampf(sin(t * 0.42) * 3.8 - 2.9, 0.0, 1.0)
			var rl_s := sin(t * 5.2)
			var rl_c := cos(t * 5.2)
			spine_e = Vector3(-0.04 + cast_b * 0.12, -cast_b * 0.08, 0.0)
			thigh_l_e = Vector3(0.06, 0.0, 0.07)
			thigh_r_e = Vector3(-0.04, 0.0, -0.07)
			arm_r_e = Vector3(lerpf(0.38, 1.08, cast_b) + sin(t * 1.4) * 0.03, 0.0, -0.08)
			fore_r_e = Vector3(lerpf(1.16, 0.62, cast_b), 0.0, 0.26)
			hand_r_e = Vector3(lerpf(-0.15, -0.35, cast_b), 0.0, 0.0)
			arm_l_e = Vector3(0.42 + rl_s * 0.05 * (1.0 - cast_b), 0.0, 0.08)
			fore_l_e = Vector3(1.28 + rl_c * 0.08 * (1.0 - cast_b), 0.0, -0.58 + rl_s * 0.06)
			hand_l_e = Vector3(0.10, 0.0, 0.0)
			head_e = Vector3(-0.04 + cast_b * 0.06, sin(t * 0.7) * 0.10, 0.0)

		"chalk_teach":
			# NEW POSE: Teacher writing on blackboard with chalk & smoothly gesturing toward students!
			var explain := clampf(sin(t * 0.65) * 1.6 - 0.3, 0.0, 1.0)
			var cx := sin(t * 5.4)
			var cy := cos(t * 3.8)
			spine_e = Vector3(-0.04, lerpf(-0.06, 0.16, explain), 0.0)
			chest_e = Vector3(0.0, lerpf(-0.08, 0.18, explain), 0.0)
			arm_l_e = Vector3(0.34, 0.0, 0.10)
			fore_l_e = Vector3(1.24, 0.0, -0.26)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(lerpf(1.38 + cy * 0.08, 0.62 + sin(t * 2.8) * 0.18, explain), 0.0, lerpf(-0.16 + cx * 0.10, -0.24, explain))
			fore_r_e = Vector3(lerpf(1.02 - cy * 0.08, 0.88, explain), 0.0, lerpf(0.24 + cx * 0.12, 0.16, explain))
			hand_r_e = Vector3(lerpf(-0.10 + cx * 0.12, 0.16, explain), 0.0, cx * 0.10)
			neck_e = Vector3(0.0, lerpf(0.0, 0.16, explain), 0.0)
			head_e = Vector3(lerpf(0.06, -0.02, explain), lerpf(cx * 0.04, 0.22 + sin(t * 1.6) * 0.08, explain), 0.0)

		"binoculars_look":
			# NEW POSE: Exact FK-solved 2-hand binoculars raised cleanly to eye level with steady naval horizon scan!
			var scan := sin(t * 0.72) * 0.22
			spine_e = Vector3(-0.03 + breath * 0.010, scan * 0.28, 0.0)
			chest_e = Vector3(breath * 0.014, scan * 0.42, 0.0)
			neck_e = Vector3(0.02, scan * 0.16, 0.0)
			head_e = Vector3(0.03, scan * 0.14, 0.0)
			arm_r_e = Vector3(1.34, 0.0, -0.235)
			fore_r_e = Vector3(2.18, 0.0, 0.66)
			hand_r_e = Vector3(-0.30, 0.0, 0.0)
			arm_l_e = Vector3(1.34, 0.0, 0.235)
			fore_l_e = Vector3(2.18, 0.0, -0.66)
			hand_l_e = Vector3(-0.30, 0.0, 0.0)
			thigh_l_e = Vector3(0.03, 0.0, 0.07)
			thigh_r_e = Vector3(-0.02, 0.0, -0.07)

		"marshall_dual_wave":
			# NEW POSE: Flight-deck / airfield marshaller waving twin luminous orange marshalling wands smoothly!
			var mw := sin(t * 3.6)
			hips_off = Vector3(0.0, -0.03 * leg_ratio + absf(mw) * 0.012, 0.0)
			spine_e = Vector3(0.04 + breath * 0.012, 0.0, 0.0)
			chest_e = Vector3(0.04, 0.0, 0.0)
			neck_e = Vector3(0.08, 0.0, 0.0)
			head_e = Vector3(0.16, sin(t * 0.9) * 0.08, 0.0)
			arm_r_e = Vector3(1.55 + mw * 0.22, 0.0, -0.78 + mw * 0.22)
			fore_r_e = Vector3(0.68 + mw * 0.34, 0.0, 0.36 + mw * 0.38)
			hand_r_e = Vector3(0.08, 0.0, mw * 0.18)
			arm_l_e = Vector3(1.55 + mw * 0.22, 0.0, 0.78 - mw * 0.22)
			fore_l_e = Vector3(0.68 + mw * 0.34, 0.0, -0.36 - mw * 0.38)
			hand_l_e = Vector3(0.08, 0.0, -mw * 0.18)
			thigh_l_e = Vector3(0.12, 0.0, 0.08)
			shin_l_e = Vector3(-0.20, 0.0, 0.0)
			foot_l_e = Vector3(0.08, 0.0, 0.0)
			thigh_r_e = Vector3(0.12, 0.0, -0.08)
			shin_r_e = Vector3(-0.20, 0.0, 0.0)
			foot_r_e = Vector3(0.08, 0.0, 0.0)

		"pull_up", "pull_up_high":
			# Exact FK-locked Military Pull-Up: palms fixed symmetrically at (+/-0.22m, bar_h, 0.0)!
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
			shld_l_e = Vector3.ZERO
			shld_r_e = Vector3.ZERO
			finger_l_e = Vector3(0.22, 0.0, -0.90)
			finger_r_e = Vector3(0.22, 0.0, 0.90)
			var palm_pos_pu := _compute_right_palm_fk(bone_ids, rest_positions, rest_rots, hips_e, spine_e, chest_e, shld_r_e, arm_r_e, fore_r_e, hand_r_e)
			hips_off = Vector3(0.0, bar_h * inv_scale - palm_pos_pu.y, -palm_pos_pu.z)
			thigh_l_e = Vector3(-0.14, 0.0, 0.05)
			shin_l_e = Vector3(-1.42, 0.0, 0.0)
			foot_l_e = Vector3(-0.28, 0.0, 0.0)
			thigh_r_e = Vector3(-0.14, 0.0, -0.05)
			shin_r_e = Vector3(-1.42, 0.0, 0.0)
			foot_r_e = Vector3(-0.28, 0.0, 0.0)
			head_e = Vector3(-0.14 + rep * 0.10, 0.0, 0.0)

		"parallel_dips":
			# Exact FK-locked Military Parallel Bar Dips (FIXED forward chest lean -0.08 - rep_d * 0.14)!
			var dip_bar_h: float = seat_height if seat_height > 0.9 else 1.38
			var raw_d := 0.5 - 0.5 * cos(t * 2.2)
			var rep_d := raw_d * raw_d * (3.0 - 2.0 * raw_d)
			spine_e = Vector3(-0.08 - rep_d * 0.14, 0.0, 0.0)
			chest_e = Vector3(-0.04 - rep_d * 0.08, 0.0, 0.0)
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
			shld_l_e = Vector3.ZERO
			shld_r_e = Vector3.ZERO
			finger_l_e = Vector3(0.22, 0.0, -0.90)
			finger_r_e = Vector3(0.22, 0.0, 0.90)
			var palm_pos_dip := _compute_right_palm_fk(bone_ids, rest_positions, rest_rots, hips_e, spine_e, chest_e, shld_r_e, arm_r_e, fore_r_e, hand_r_e)
			hips_off = Vector3(0.0, dip_bar_h * inv_scale - palm_pos_dip.y, -palm_pos_dip.z)
			thigh_l_e = Vector3(-0.12, 0.0, 0.04)
			shin_l_e = Vector3(-1.40, 0.0, 0.0)
			foot_l_e = Vector3(-0.26, 0.0, 0.0)
			thigh_r_e = Vector3(-0.12, 0.0, -0.04)
			shin_r_e = Vector3(-1.40, 0.0, 0.0)
			foot_r_e = Vector3(-0.26, 0.0, 0.0)
			head_e = Vector3(0.10 + rep_d * 0.08, 0.0, 0.0)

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
			shld_l_e = Vector3.ZERO
			shld_r_e = Vector3.ZERO
			toe_l_e = Vector3(0.48, 0.0, 0.0)
			toe_r_e = Vector3(0.48, 0.0, 0.0)
			var palm_pu := _compute_right_palm_fk(bone_ids, rest_positions, rest_rots, hips_e, spine_e, chest_e, shld_r_e, arm_r_e, fore_r_e, hand_r_e)
			hips_off = Vector3(0.0, 0.03 * inv_scale - palm_pu.y, -0.45 - palm_pu.z)
			thigh_l_e = Vector3(0.0, 0.0, 0.04)
			thigh_r_e = Vector3(0.0, 0.0, -0.04)
			foot_l_e = Vector3(0.10, 0.0, 0.0)
			foot_r_e = Vector3(0.10, 0.0, 0.0)
			head_e = Vector3(0.45, 0.0, 0.0)

		"climb_obstacle":
			var cl := sin(t * 4.5)
			hips_off = Vector3(0.0, (0.05 + absf(cl) * 0.14) * leg_ratio, 0.0)
			spine_e = Vector3(-0.18, 0.0, 0.0)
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
			# Athletic forward-crouched ready stance + explosive synchronized jump & overhead spike on jump_t!
			var ready := sin(t * 3.4) * 0.04
			if jump_t > 0.001:
				var arc := sin(clampf(jump_t, 0.0, 1.0) * PI)
				hips_off.y = arc * 0.56 * leg_ratio
				spine_e.x = (0.10 if jump_t < 0.48 else -0.14) * arc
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
				head_e.x = 0.18 * arc
			else:
				hips_off.y = (-0.042 + ready * 0.15) * leg_ratio
				spine_e.x = -0.22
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
				head_e = Vector3(0.16, sin(t * 2.0) * 0.14, 0.0)

		"volleyball_dig":
			# NEW POSE: Deep athletic forearm-bump volleyball dig crouch with locked straight arm platform!
			var dig_pop := sin(clampf(jump_t, 0.0, 1.0) * PI) if jump_t > 0.001 else maxf(0.0, sin(t * 3.8)) * 0.45
			hips_off.y = (-0.105 + dig_pop * 0.06) * leg_ratio
			spine_e = Vector3(-0.32 + dig_pop * 0.12, 0.0, 0.0)
			thigh_l_e = Vector3(0.58 - dig_pop * 0.18, 0.0, 0.09)
			shin_l_e = Vector3(-0.96 + dig_pop * 0.28, 0.0, 0.0)
			foot_l_e = Vector3(0.38 - dig_pop * 0.10, 0.0, 0.0)
			thigh_r_e = Vector3(0.58 - dig_pop * 0.18, 0.0, -0.09)
			shin_r_e = Vector3(-0.96 + dig_pop * 0.28, 0.0, 0.0)
			foot_r_e = Vector3(0.38 - dig_pop * 0.10, 0.0, 0.0)
			arm_l_e = Vector3(1.06 + dig_pop * 0.36, 0.0, -0.08)
			fore_l_e = Vector3(0.14, 0.0, -0.24)
			hand_l_e = Vector3(-0.22, 0.0, 0.0)
			arm_r_e = Vector3(1.06 + dig_pop * 0.36, 0.0, 0.08)
			fore_r_e = Vector3(0.14, 0.0, 0.24)
			hand_r_e = Vector3(-0.22, 0.0, 0.0)
			neck_e = Vector3(0.14, 0.0, 0.0)
			head_e = Vector3(0.22, sin(t * 1.6) * 0.08, 0.0)

		"volleyball_set":
			# NEW POSE: High fingertip overhead volleyball set looking upward at ball!
			var set_pop := sin(clampf(jump_t, 0.0, 1.0) * PI) if jump_t > 0.001 else maxf(0.0, sin(t * 3.4)) * 0.55
			hips_off.y = (-0.024 + set_pop * 0.18) * leg_ratio
			spine_e = Vector3(-0.08 + set_pop * 0.10, 0.0, 0.0)
			thigh_l_e = Vector3(0.26 - set_pop * 0.22, 0.0, 0.07)
			shin_l_e = Vector3(-0.46 + set_pop * 0.38, 0.0, 0.0)
			foot_l_e = Vector3(0.20 - set_pop * 0.30, 0.0, 0.0)
			thigh_r_e = Vector3(0.26 - set_pop * 0.22, 0.0, -0.07)
			shin_r_e = Vector3(-0.46 + set_pop * 0.38, 0.0, 0.0)
			foot_r_e = Vector3(0.20 - set_pop * 0.30, 0.0, 0.0)
			arm_l_e = Vector3(1.92 + set_pop * 0.42, 0.0, 0.32)
			fore_l_e = Vector3(1.42 - set_pop * 0.72, 0.0, -0.44)
			hand_l_e = Vector3(-0.45, 0.0, 0.0)
			arm_r_e = Vector3(1.92 + set_pop * 0.42, 0.0, -0.32)
			fore_r_e = Vector3(1.42 - set_pop * 0.72, 0.0, 0.44)
			hand_r_e = Vector3(-0.45, 0.0, 0.0)
			neck_e = Vector3(0.14, 0.0, 0.0)
			head_e = Vector3(0.24, sin(t * 1.4) * 0.06, 0.0)

		"kid_play_bounce":
			# NEW POSE: Playful kid dribbling/bouncing ball at waist level (NEVER waving ball overhead!)
			var db := sin(t * 5.2)
			var bounce_up := maxf(0.0, db)
			hips_off = Vector3(sin(t * 2.6) * 0.020 * leg_ratio, (-0.022 + bounce_up * 0.045) * leg_ratio, 0.0)
			spine_e = Vector3(-0.12 + bounce_up * 0.04, sin(t * 2.6) * 0.06, 0.0)
			thigh_l_e = Vector3(0.24 - bounce_up * 0.14, 0.0, 0.07)
			shin_l_e = Vector3(-0.42 + bounce_up * 0.24, 0.0, 0.0)
			foot_l_e = Vector3(0.18 - bounce_up * 0.10, 0.0, 0.0)
			thigh_r_e = Vector3(0.24 - bounce_up * 0.14, 0.0, -0.07)
			shin_r_e = Vector3(-0.42 + bounce_up * 0.24, 0.0, 0.0)
			foot_r_e = Vector3(0.18 - bounce_up * 0.10, 0.0, 0.0)
			arm_r_e = Vector3(0.56 - db * 0.24, 0.0, -0.14)
			fore_r_e = Vector3(0.82 + db * 0.38, 0.0, 0.12)
			hand_r_e = Vector3(0.24 - db * 0.30, 0.0, 0.0)
			arm_l_e = Vector3(0.32 + db * 0.12, 0.0, 0.34)
			fore_l_e = Vector3(0.62, 0.0, -0.18)
			hand_l_e = Vector3(0.08, 0.0, 0.06)
			neck_e = Vector3(-0.08, 0.0, 0.0)
			head_e = Vector3(-0.14 + bounce_up * 0.06, sin(t * 2.6) * 0.08, 0.0)

		"talk_pair", "patrol_talk":
			# Natural asymmetric Vietnamese speaker conversation gestures + expressive nodding!
			var g1 := sin(t * 3.1)
			var g2 := sin(t * 2.2 + 1.1)
			hips_off.x = slow_sway * 0.015 * leg_ratio
			spine_e = Vector3(-0.03, g2 * 0.05, slow_sway * 0.02)
			arm_r_e = Vector3(0.46 + maxf(0.0, g1) * 0.34, 0.0, -0.14 - g1 * 0.08)
			fore_r_e = Vector3(0.95 + g1 * 0.28, 0.0, 0.18)
			hand_r_e = Vector3(g1 * 0.24, 0.0, -g1 * 0.18)
			arm_l_e = Vector3(0.28 + maxf(0.0, -g2) * 0.22, 0.0, 0.10)
			fore_l_e = Vector3(0.72 - g2 * 0.18, 0.0, -0.16)
			hand_l_e = Vector3(-g2 * 0.16, 0.0, 0.12)
			neck_e = Vector3(sin(t * 2.6) * 0.05, g2 * 0.06, 0.0)
			head_e = Vector3(sin(t * 2.6) * 0.08, g2 * 0.10, g1 * 0.04)

		"listen_nod":
			# NEW POSE: Attentive listener in pair conversations -- gentle nodding & calm hands (distinct from talk_pair!)
			var nod := sin(t * 2.5)
			var nod_gate := clampf(sin(t * 0.72) * 1.8, 0.0, 1.0)
			hips_off = Vector3(slow_sway * 0.012 * leg_ratio, breath * 0.004, 0.0)
			spine_e = Vector3(-0.02 + breath * 0.010, slow_sway * 0.025, slow_sway * 0.015)
			arm_l_e = Vector3(0.18, 0.0, 0.08)
			fore_l_e = Vector3(0.68 + breath * 0.02, 0.0, -0.34)
			hand_l_e = Vector3(0.08, 0.0, 0.04)
			arm_r_e = Vector3(0.18, 0.0, -0.08)
			fore_r_e = Vector3(0.74 + breath * 0.02, 0.0, 0.34)
			hand_r_e = Vector3(0.08, 0.0, -0.04)
			neck_e = Vector3(-0.02 + nod * 0.06 * nod_gate, 0.0, slow_sway * 0.03)
			head_e = Vector3(-0.03 + nod * 0.11 * nod_gate, sin(t * 0.9) * 0.05, 0.05 + slow_sway * 0.03)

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
			hips_off = Vector3(stp * 0.035 * leg_ratio, -dodge_drop + absf(stp) * 0.012 * leg_ratio, 0.0)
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
			# Military -> crisp regulation naval salute (rifle auto-slung); Civilian -> warm cheerful wave/V-gesture!
			if is_mil_rig:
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
			var hop := maxf(0.0, clap_s) * lerpf(0.012, 0.036, cheer_mix) * leg_ratio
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

		# ======================================================================
		# V10.0 +25 NEW PROCEDURAL ANIMATIONS (CIVILIAN 12 + MILITARY 8 + FAMILY/WEATHER 5)
		# ======================================================================
		"market_bargain":
			# Animated lively Vietnamese market bargaining: expressive hand gestures, gentle lean & friendly nods!
			var bg1 := sin(t * 3.8)
			var bg2 := sin(t * 2.4 + 0.7)
			hips_off = Vector3(bg2 * 0.014 * leg_ratio, breath * 0.004, 0.0)
			spine_e = Vector3(-0.08 + breath * 0.010, bg2 * 0.06, bg2 * 0.025)
			chest_e = Vector3(-0.03 + breath * 0.014, bg1 * 0.05, 0.0)
			arm_r_e = Vector3(0.68 + maxf(0.0, bg1) * 0.32, 0.0, -0.18 - bg1 * 0.12)
			fore_r_e = Vector3(1.12 + bg1 * 0.28, 0.0, 0.24 + bg2 * 0.12)
			hand_r_e = Vector3(bg1 * 0.26, 0.0, -bg1 * 0.22)
			arm_l_e = Vector3(-0.12 + maxf(0.0, -bg2) * 0.26, 0.0, 0.34)
			fore_l_e = Vector3(0.76 + maxf(0.0, -bg2) * 0.32, 0.0, -0.46)
			hand_l_e = Vector3(0.08, 0.0, -0.08)
			neck_e = Vector3(-0.04 + sin(t * 3.1) * 0.05, bg2 * 0.06, 0.0)
			head_e = Vector3(-0.05 + sin(t * 3.1) * 0.08, bg2 * 0.10, bg1 * 0.04)
			thigh_l_e = Vector3(0.04, 0.0, 0.05)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"hand_over_bag":
			# Warm polite forward reach handing over a market bag or parcel with a gentle courteous nod!
			var pass_t := 0.5 + 0.5 * sin(t * 1.45)
			hips_off = Vector3(0.0, breath * 0.004, 0.0)
			spine_e = Vector3(-0.06 - pass_t * 0.08, 0.0, 0.0)
			chest_e = Vector3(-0.04 - pass_t * 0.04, -0.04 * pass_t, 0.0)
			shld_r_e = Vector3(0.0, pass_t * 0.09, breath * 0.015)
			arm_r_e = Vector3(lerpf(0.32, 0.94, pass_t), 0.0, lerpf(-0.10, -0.08, pass_t))
			fore_r_e = Vector3(lerpf(0.86, 0.42, pass_t), 0.0, lerpf(0.14, 0.18, pass_t))
			hand_r_e = Vector3(lerpf(0.14, 0.32, pass_t), 0.0, 0.0)
			arm_l_e = Vector3(lerpf(0.24, 0.68, pass_t), 0.0, 0.10)
			fore_l_e = Vector3(lerpf(0.72, 0.64, pass_t), 0.0, -0.18)
			hand_l_e = Vector3(0.14, 0.0, 0.0)
			finger_r_e = Vector3(0.20, 0.0, 0.78)
			finger_l_e = Vector3(0.16, 0.0, -0.52)
			neck_e = Vector3(-0.04 - pass_t * 0.06, 0.0, 0.0)
			head_e = Vector3(-0.05 - pass_t * 0.08, sin(t * 0.9) * 0.06, 0.0)
			thigh_l_e = Vector3(0.06, 0.0, 0.05)
			thigh_r_e = Vector3(-0.04, 0.0, -0.05)

		"crouch_sort_produce":
			# Balanced low market squat sorting fresh greens & seafood in baskets on the ground!
			var srt := sin(t * 3.4)
			hips_off = Vector3(srt * 0.014 * leg_ratio, -0.34 * leg_ratio, 0.0)
			spine_e = Vector3(-0.24, srt * 0.06, 0.0)
			chest_e = Vector3(-0.12 + breath * 0.015, srt * 0.05, 0.0)
			thigh_l_e = Vector3(0.94, 0.0, 0.15)
			shin_l_e = Vector3(-1.88, 0.0, 0.0)
			foot_l_e = Vector3(0.94, 0.0, 0.0)
			toe_l_e = Vector3(0.36, 0.0, 0.0)
			thigh_r_e = Vector3(0.94, 0.0, -0.15)
			shin_r_e = Vector3(-1.88, 0.0, 0.0)
			foot_r_e = Vector3(0.94, 0.0, 0.0)
			toe_r_e = Vector3(0.36, 0.0, 0.0)
			arm_l_e = Vector3(0.86 + srt * 0.14, 0.0, 0.14)
			fore_l_e = Vector3(0.56 - srt * 0.18, 0.0, -0.22)
			hand_l_e = Vector3(0.24, 0.0, 0.0)
			arm_r_e = Vector3(0.86 - srt * 0.14, 0.0, -0.14)
			fore_r_e = Vector3(0.56 + srt * 0.18, 0.0, 0.22)
			hand_r_e = Vector3(0.24, 0.0, 0.0)
			finger_l_e = Vector3(0.18, 0.0, -0.62)
			finger_r_e = Vector3(0.18, 0.0, 0.62)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.22, srt * 0.09, 0.0)

		"mend_fishing_net":
			# Coastal fisherman low braced stance weaving shuttle needle rhythmically through fishing net!
			var wv_x := sin(t * 4.2)
			var wv_y := cos(t * 2.1)
			hips_off = Vector3(0.0, -0.080 * leg_ratio, 0.0)
			spine_e = Vector3(-0.22, wv_y * 0.05, 0.0)
			chest_e = Vector3(-0.08 + breath * 0.014, 0.0, 0.0)
			thigh_l_e = Vector3(0.52, 0.0, 0.12)
			shin_l_e = Vector3(-0.92, 0.0, 0.0)
			foot_l_e = Vector3(0.40, 0.0, 0.0)
			thigh_r_e = Vector3(0.46, 0.0, -0.12)
			shin_r_e = Vector3(-0.84, 0.0, 0.0)
			foot_r_e = Vector3(0.38, 0.0, 0.0)
			# Left hand holds mesh taut; right hand loops netting needle in figure-8
			arm_l_e = Vector3(0.68, 0.0, 0.10)
			fore_l_e = Vector3(0.92, 0.0, -0.28)
			hand_l_e = Vector3(0.18, 0.0, 0.08)
			arm_r_e = Vector3(0.72 + wv_y * 0.14, 0.0, -0.12 + wv_x * 0.12)
			fore_r_e = Vector3(0.98 - wv_y * 0.22, 0.0, 0.30 + wv_x * 0.18)
			hand_r_e = Vector3(0.20 + wv_x * 0.24, 0.0, wv_y * 0.16)
			finger_l_e = Vector3(0.20, 0.0, -0.75)
			finger_r_e = Vector3(0.22, 0.0, 0.80)
			neck_e = Vector3(-0.14, 0.0, 0.0)
			head_e = Vector3(-0.22, wv_x * 0.06, 0.0)

		"carry_meal_tray":
			# Steady two-handed canteen meal tray carry (automatically couples gentle stride when moving!)
			var mt_amp := clampf(move_ratio, 0.0, 1.0)
			var mt_s := sin(t) if mt_amp > 0.10 else 0.0
			var mt_c := cos(t) if mt_amp > 0.10 else 1.0
			stride_move_amp = mt_amp if mt_amp > 0.10 else 0.0
			stride_sin_val = mt_s
			hips_off.y = (0.016 * absf(mt_c) - 0.008) * mt_amp * leg_ratio
			hips_off.x = -mt_s * 0.010 * mt_amp * leg_ratio
			spine_e = Vector3(-0.03 + breath * 0.010, 0.0, slow_sway * 0.008)
			thigh_l_e.x = mt_s * 0.48 * mt_amp
			thigh_r_e.x = -mt_s * 0.48 * mt_amp
			shin_l_e.x = -(0.04 + maxf(0.0, -mt_s * 0.45 + mt_c * 0.72) * 0.68) * mt_amp
			shin_r_e.x = -(0.04 + maxf(0.0,  mt_s * 0.45 - mt_c * 0.72) * 0.68) * mt_amp
			foot_l_e.x = clampf(maxf(0.0, mt_s) * 0.18 - maxf(0.0, -mt_s) * 0.24, -0.28, 0.20) * mt_amp
			foot_r_e.x = clampf(maxf(0.0, -mt_s) * 0.18 - maxf(0.0, mt_s) * 0.24, -0.28, 0.20) * mt_amp
			toe_l_e.x = maxf(0.0, -mt_s * 0.65 - mt_c * 0.35) * 0.28 * mt_amp
			toe_r_e.x = maxf(0.0,  mt_s * 0.65 + mt_c * 0.35) * 0.28 * mt_amp
			var tb_m := mt_s * 0.022 * mt_amp
			arm_l_e = Vector3(0.34 + tb_m, 0.0, 0.08)
			fore_l_e = Vector3(1.24 - tb_m, 0.0, -0.14)
			hand_l_e = Vector3(0.08, 0.0, 0.0)
			arm_r_e = Vector3(0.34 - tb_m, 0.0, -0.08)
			fore_r_e = Vector3(1.24 + tb_m, 0.0, 0.14)
			hand_r_e = Vector3(0.08, 0.0, 0.0)
			finger_l_e = Vector3(0.14, 0.0, -0.58)
			finger_r_e = Vector3(0.14, 0.0, 0.58)

		"canteen_laugh_pat":
			# Jovial hearty laugh + friendly right-hand shoulder pat toward companion!
			var chk := sin(t * 6.8)
			var pat := 0.5 + 0.5 * sin(t * 3.4)
			hips_off = Vector3(sin(t * 1.7) * 0.012, absf(chk) * 0.005, 0.0)
			spine_e = Vector3(0.05 + chk * 0.025, -0.05, sin(t * 1.7) * 0.025)
			chest_e = Vector3(0.05 + chk * 0.032, -0.06, 0.0)
			shld_l_e = Vector3(0.0, 0.0, -0.03 - absf(chk) * 0.03)
			shld_r_e = Vector3(0.0, 0.06, 0.04 + absf(chk) * 0.03)
			arm_r_e = Vector3(0.96 + pat * 0.20, 0.0, -0.16)
			fore_r_e = Vector3(0.68 - pat * 0.22, 0.0, 0.28)
			hand_r_e = Vector3(-0.18 + pat * 0.26, 0.0, 0.0)
			arm_l_e = Vector3(0.24, 0.0, 0.12)
			fore_l_e = Vector3(1.18 + chk * 0.05, 0.0, -0.46)
			hand_l_e = Vector3(0.10, 0.0, 0.0)
			neck_e = Vector3(0.06 + chk * 0.03, 0.04, 0.0)
			head_e = Vector3(0.10 + chk * 0.05, 0.08, sin(t * 1.7) * 0.06)
			thigh_l_e = Vector3(0.03, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.06)

		"hand_fan_heat":
			# Classic Truong Sa sunny afternoon fanning beside cheek with brisk wrist wave!
			var fan_s := sin(t * 8.2)
			hips_off = Vector3(slow_sway * 0.012, breath * 0.005, 0.0)
			spine_e = Vector3(0.02 + breath * 0.016, 0.0, slow_sway * 0.015)
			chest_e = Vector3(0.02 + breath * 0.020, 0.0, 0.0)
			arm_r_e = Vector3(0.84, 0.0, -0.26 + fan_s * 0.04)
			fore_r_e = Vector3(1.72 + fan_s * 0.12, 0.0, 0.34 + fan_s * 0.16)
			hand_r_e = Vector3(0.10 + fan_s * 0.36, 0.0, fan_s * 0.24)
			finger_r_e = Vector3(0.16, 0.0, 0.68)
			arm_l_e = Vector3(-0.14, 0.0, 0.36)
			fore_l_e = Vector3(0.74, 0.0, -0.50)
			hand_l_e = Vector3(0.06, 0.0, -0.08)
			neck_e = Vector3(0.03, -0.04, 0.0)
			head_e = Vector3(0.04 + breath * 0.018, sin(t * 0.7) * 0.08, -0.04)

		"hold_child_hand":
			# Warm parent/child hand-holding pose (supports gentle strolling stride when move_ratio > 0.1!)
			var hc_amp := clampf(move_ratio, 0.0, 1.0)
			var hc_s := sin(t) if hc_amp > 0.10 else 0.0
			var hc_c := cos(t) if hc_amp > 0.10 else 1.0
			stride_move_amp = hc_amp if hc_amp > 0.10 else 0.0
			stride_sin_val = hc_s
			var is_child_h := (gait_style == "child" or rig_btype == "child")
			hips_off.y = (0.016 * absf(hc_c) - 0.008) * hc_amp * leg_ratio
			hips_off.x = -hc_s * 0.010 * hc_amp * leg_ratio
			spine_e = Vector3(-0.02 + breath * 0.012, 0.0, -0.04 if not is_child_h else 0.04)
			thigh_l_e.x = hc_s * 0.46 * hc_amp
			thigh_r_e.x = -hc_s * 0.46 * hc_amp
			shin_l_e.x = -(0.04 + maxf(0.0, -hc_s * 0.45 + hc_c * 0.72) * 0.66) * hc_amp
			shin_r_e.x = -(0.04 + maxf(0.0,  hc_s * 0.45 - hc_c * 0.72) * 0.66) * hc_amp
			foot_l_e.x = clampf(maxf(0.0, hc_s) * 0.16 - maxf(0.0, -hc_s) * 0.22, -0.26, 0.18) * hc_amp
			foot_r_e.x = clampf(maxf(0.0, -hc_s) * 0.16 - maxf(0.0, hc_s) * 0.22, -0.26, 0.18) * hc_amp
			toe_l_e.x = maxf(0.0, -hc_s * 0.65 - hc_c * 0.35) * 0.28 * hc_amp
			toe_r_e.x = maxf(0.0,  hc_s * 0.65 + hc_c * 0.35) * 0.28 * hc_amp
			if is_child_h:
				# Child lifts left hand upward-outward to hold parent's hand!
				arm_l_e = Vector3(0.42 + hc_s * 0.10 * hc_amp, 0.0, 0.72)
				fore_l_e = Vector3(0.26, 0.0, -0.10)
				hand_l_e = Vector3(-0.12, 0.0, 0.08)
				finger_l_e = Vector3(0.18, 0.0, -0.68)
				arm_r_e = Vector3(hc_s * 0.42 * hc_amp + 0.04, 0.0, -0.08)
				fore_r_e = Vector3(0.28 + maxf(0.0, hc_s) * 0.20 * hc_amp, 0.0, 0.0)
				head_e = Vector3(0.10, -0.18, 0.05)
			else:
				# Parent lowers right hand gently outward-down to clasp child's hand!
				arm_r_e = Vector3(0.18 + hc_s * 0.08 * hc_amp, 0.0, -0.36)
				fore_r_e = Vector3(0.18, 0.0, 0.08)
				hand_r_e = Vector3(0.14, 0.0, -0.10)
				finger_r_e = Vector3(0.18, 0.0, 0.68)
				arm_l_e = Vector3(-hc_s * 0.40 * hc_amp + 0.04, 0.0, 0.06)
				fore_l_e = Vector3(0.24 + maxf(0.0, -hc_s) * 0.20 * hc_amp, 0.0, 0.0)
				head_e = Vector3(-0.10, 0.16, -0.04)

		"monument_selfie":
			# Cheerful souvenir selfie at Cot Moc Chu Quyen: extended phone arm + playful V-sign cheek tilt!
			var sf_b := sin(t * 2.2)
			hips_off = Vector3(0.016 + slow_sway * 0.010, breath * 0.005, 0.0)
			hips_e = Vector3(0.0, 0.08, 0.03)
			spine_e = Vector3(0.02 + breath * 0.012, 0.06, 0.04)
			chest_e = Vector3(0.03 + breath * 0.014, 0.05, 0.03)
			shld_r_e = Vector3(0.0, 0.08, 0.08)
			arm_r_e = Vector3(1.56 + sf_b * 0.03, 0.14, -0.24)
			fore_r_e = Vector3(0.32, 0.0, 0.10)
			hand_r_e = Vector3(-0.22, 0.0, 0.08)
			finger_r_e = Vector3(0.18, 0.0, 0.65)
			arm_l_e = Vector3(1.16 + sf_b * 0.04, 0.0, 0.46)
			fore_l_e = Vector3(1.66, 0.0, -0.28 + sf_b * 0.08)
			hand_l_e = Vector3(-0.16, 0.0, -0.10 + sf_b * 0.10)
			neck_e = Vector3(0.02, -0.06, 0.06)
			head_e = Vector3(0.04, -0.08 + sin(t * 1.3) * 0.05, 0.14 + sf_b * 0.03)
			thigh_l_e = Vector3(0.05, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"elder_taichi":
			# Serene sunrise Tai Chi ("Thai Cuc Quyen"): slow flowing weight transfer & synchronized curved palms!
			var tc := sin(t * 0.85)
			var tc_c := cos(t * 0.85)
			var tc_y := 0.5 + 0.5 * sin(t * 0.425)
			hips_off = Vector3(tc * 0.065 * leg_ratio, (-0.040 - 0.016 * tc_y) * leg_ratio, 0.0)
			hips_e = Vector3(0.0, tc * 0.14, tc * 0.02)
			spine_e = Vector3(-0.03 + breath * 0.015, tc * 0.16, -tc * 0.03)
			chest_e = Vector3(breath * 0.020, tc * 0.14, 0.0)
			shld_l_e = Vector3(0.0, tc * 0.05, -0.02)
			shld_r_e = Vector3(0.0, tc * 0.05, 0.02)
			thigh_l_e = Vector3(0.32 + maxf(0.0, tc) * 0.14, 0.0, 0.22)
			shin_l_e = Vector3(-0.56 - maxf(0.0, tc) * 0.18, 0.0, 0.0)
			foot_l_e = Vector3(0.24, 0.0, -0.08)
			thigh_r_e = Vector3(0.32 + maxf(0.0, -tc) * 0.14, 0.0, -0.22)
			shin_r_e = Vector3(-0.56 - maxf(0.0, -tc) * 0.18, 0.0, 0.0)
			foot_r_e = Vector3(0.24, 0.0, 0.08)
			arm_l_e = Vector3(0.92 + tc_c * 0.34, 0.0, 0.32 + tc * 0.24)
			fore_l_e = Vector3(0.86 - tc_c * 0.26, 0.0, -0.44 + tc * 0.16)
			hand_l_e = Vector3(-0.24 + tc_c * 0.16, 0.0, 0.12)
			arm_r_e = Vector3(0.92 - tc_c * 0.34, 0.0, -0.32 + tc * 0.24)
			fore_r_e = Vector3(0.86 + tc_c * 0.26, 0.0, 0.44 + tc * 0.16)
			hand_r_e = Vector3(-0.24 - tc_c * 0.16, 0.0, -0.12)
			finger_l_e = Vector3(0.02, 0.0, -0.08)
			finger_r_e = Vector3(0.02, 0.0, 0.08)
			neck_e = Vector3(0.0, tc * 0.08, 0.0)
			head_e = Vector3(0.02, tc * 0.12, 0.0)

		"incense_bow":
			# Reverent Vietnamese pagoda / memorial incense bow: clasped hands raised near brow & slow respectful bow!
			var bow_raw := clampf(sin(t * 0.95) * 1.45 - 0.15, 0.0, 1.0)
			var bow_s := bow_raw * bow_raw * (3.0 - 2.0 * bow_raw)
			hips_off = Vector3(0.0, -bow_s * 0.02 * leg_ratio, 0.0)
			spine_e = Vector3(-0.04 - bow_s * 0.24, 0.0, 0.0)
			chest_e = Vector3(-0.03 - bow_s * 0.12 + breath * 0.012, 0.0, 0.0)
			neck_e = Vector3(-0.05 - bow_s * 0.12, 0.0, 0.0)
			head_e = Vector3(-0.08 - bow_s * 0.16, 0.0, 0.0)
			arm_l_e = Vector3(0.46 + bow_s * 0.22, 0.0, 0.12)
			fore_l_e = Vector3(2.08, 0.0, -0.74)
			hand_l_e = Vector3(0.12, 0.0, -0.22)
			arm_r_e = Vector3(0.46 + bow_s * 0.22, 0.0, -0.12)
			fore_r_e = Vector3(2.08, 0.0, 0.74)
			hand_r_e = Vector3(0.12, 0.0, 0.22)
			finger_l_e = Vector3(0.08, 0.0, -0.45)
			finger_r_e = Vector3(0.08, 0.0, 0.45)
			thigh_l_e = Vector3(0.03 * bow_s, 0.0, 0.02)
			thigh_r_e = Vector3(0.03 * bow_s, 0.0, -0.02)

		"laundry_hang":
			# Domestic island life reaching overhead to pin freshly washed laundry on a line!
			var lr := sin(t * 1.65)
			var clip_t := 0.5 + 0.5 * sin(t * 3.3)
			hips_off = Vector3(lr * 0.018 * leg_ratio, clip_t * 0.018 * leg_ratio, 0.0)
			spine_e = Vector3(0.04 + clip_t * 0.04, lr * 0.08, lr * 0.03)
			chest_e = Vector3(0.04 + breath * 0.016, lr * 0.06, 0.0)
			shld_l_e = Vector3(0.0, 0.0, -0.12 - clip_t * 0.04)
			shld_r_e = Vector3(0.0, 0.0, 0.12 + clip_t * 0.04)
			arm_l_e = Vector3(2.08 + clip_t * 0.22, 0.0, 0.30 + lr * 0.08)
			fore_l_e = Vector3(0.76 - clip_t * 0.18, 0.0, -0.22)
			hand_l_e = Vector3(-0.16, 0.0, 0.0)
			arm_r_e = Vector3(2.14 + clip_t * 0.24, 0.0, -0.28 + lr * 0.08)
			fore_r_e = Vector3(0.72 - clip_t * 0.20, 0.0, 0.24)
			hand_r_e = Vector3(-0.18 + sin(t * 5.2) * 0.12, 0.0, 0.0)
			finger_l_e = Vector3(0.18, 0.0, -0.72)
			finger_r_e = Vector3(0.18, 0.0, 0.72)
			foot_l_e = Vector3(-0.14 * clip_t, 0.0, 0.0)
			foot_r_e = Vector3(-0.14 * clip_t, 0.0, 0.0)
			toe_l_e = Vector3(0.18 * clip_t, 0.0, 0.0)
			toe_r_e = Vector3(0.18 * clip_t, 0.0, 0.0)
			neck_e = Vector3(0.08, lr * 0.06, 0.0)
			head_e = Vector3(0.14, lr * 0.10, 0.0)

		"radio_shoulder_check":
			# Tactical officer pressing left-shoulder PTT radio mic & listening intently!
			var ptt := clampf(sin(t * 0.85) * 1.9 - 0.3, 0.0, 1.0)
			hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
			spine_e = Vector3(-0.02 + breath * 0.010, 0.0, 0.02 * ptt)
			chest_e = Vector3(0.01 + breath * 0.014, 0.04 * ptt, 0.0)
			shld_l_e = Vector3(0.0, 0.0, -0.05 * ptt)
			arm_l_e = Vector3(lerpf(0.18, 0.96, ptt), 0.0, lerpf(0.08, 0.18, ptt))
			fore_l_e = Vector3(lerpf(0.48, 2.02, ptt), 0.0, lerpf(-0.12, -0.64, ptt))
			hand_l_e = Vector3(lerpf(0.06, -0.18, ptt), 0.0, 0.10)
			finger_l_e = Vector3(0.20, 0.0, -0.72 * ptt - 0.16)
			arm_r_e = Vector3(-0.10, 0.0, -0.32)
			fore_r_e = Vector3(0.66, 0.0, 0.44)
			hand_r_e = Vector3(0.06, 0.0, 0.08)
			neck_e = Vector3(-0.04 * ptt, -0.10 * ptt, -0.08 * ptt)
			head_e = Vector3(-0.06 * ptt, -0.14 * ptt + sin(t * 0.6) * 0.06, -0.10 * ptt)
			thigh_l_e = Vector3(0.02, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.06)

		"read_tactical_map":
			# Holding unfolded tactical sea chart with both hands while tracing coordinates!
			var trc := sin(t * 1.8)
			hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
			spine_e = Vector3(-0.09 + breath * 0.010, trc * 0.03, 0.0)
			chest_e = Vector3(-0.04 + breath * 0.014, 0.0, 0.0)
			arm_l_e = Vector3(0.56, 0.0, 0.14)
			fore_l_e = Vector3(1.18, 0.0, -0.28)
			hand_l_e = Vector3(0.20, 0.0, 0.04)
			arm_r_e = Vector3(0.58 + trc * 0.08, 0.0, -0.14 + trc * 0.06)
			fore_r_e = Vector3(1.16 - trc * 0.08, 0.0, 0.32 + trc * 0.12)
			hand_r_e = Vector3(0.22, 0.0, -0.06)
			finger_l_e = Vector3(0.14, 0.0, -0.52)
			finger_r_e = Vector3(0.14, 0.0, 0.48)
			neck_e = Vector3(-0.14, trc * 0.06, 0.0)
			head_e = Vector3(-0.22, trc * 0.12, 0.0)
			thigh_l_e = Vector3(0.03, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.06)

		"squad_morning_jog":
			# Synchronized disciplined military PT morning jog (stands catching breath when move_ratio < 0.08!)
			var mj_amp := clampf(move_ratio, 0.0, 1.0)
			if mj_amp < 0.08:
				stride_move_amp = 0.0
				stride_sin_val = 0.0
				stride_is_fast = false
				hips_off = Vector3(0.0, breath * 0.005, 0.0)
				spine_e = Vector3(-0.04 + breath * 0.018, 0.0, slow_sway * 0.010)
				chest_e = Vector3(breath * 0.026, 0.0, 0.0)
				shld_l_e = Vector3(0.0, 0.0, -breath * 0.028)
				shld_r_e = Vector3(0.0, 0.0, breath * 0.028)
				thigh_l_e = Vector3(0.02, 0.0, 0.06)
				thigh_r_e = Vector3(-0.02, 0.0, -0.06)
				arm_l_e = Vector3(0.12, 0.0, 0.08)
				fore_l_e = Vector3(0.72 + breath * 0.04, 0.0, -0.10)
				hand_l_e = Vector3(0.04, 0.0, 0.06)
				arm_r_e = Vector3(0.12, 0.0, -0.08)
				fore_r_e = Vector3(0.72 + breath * 0.04, 0.0, 0.10)
				hand_r_e = Vector3(0.04, 0.0, -0.06)
				finger_l_e = Vector3(0.12, 0.0, -0.45)
				finger_r_e = Vector3(0.12, 0.0, 0.45)
			else:
				var mj_s := sin(t)
				var mj_c := cos(t)
				stride_move_amp = mj_amp
				stride_sin_val = mj_s
				stride_is_fast = true
				hips_off.y = (0.036 * absf(mj_c) - 0.022) * mj_amp * leg_ratio
				hips_off.x = -mj_s * 0.009 * mj_amp * leg_ratio
				hips_e.y = mj_s * 0.11 * mj_amp
				hips_e.z = mj_s * 0.022 * mj_amp
				spine_e.x = -0.12 * mj_amp
				chest_e.y = -mj_s * 0.16 * mj_amp
				neck_e.y = mj_s * 0.05 * mj_amp
				shld_l_e = Vector3(0.0, mj_s * 0.065 * mj_amp, -breath * 0.015)
				shld_r_e = Vector3(0.0, mj_s * 0.065 * mj_amp, breath * 0.015)
				thigh_l_e.x = mj_s * 0.84 * mj_amp
				thigh_r_e.x = -mj_s * 0.84 * mj_amp
				shin_l_e.x = -(0.08 + maxf(0.0, -mj_s * 0.45 + mj_c * 0.72) * 1.18) * mj_amp
				shin_r_e.x = -(0.08 + maxf(0.0,  mj_s * 0.45 - mj_c * 0.72) * 1.18) * mj_amp
				foot_l_e.x = clampf(maxf(0.0, mj_s) * 0.18 - maxf(0.0, -mj_s) * 0.26, -0.32, 0.22) * mj_amp
				foot_r_e.x = clampf(maxf(0.0, -mj_s) * 0.18 - maxf(0.0, mj_s) * 0.26, -0.32, 0.22) * mj_amp
				toe_l_e.x = maxf(0.0, -mj_s * 0.65 - mj_c * 0.35) * 0.46 * mj_amp
				toe_r_e.x = maxf(0.0,  mj_s * 0.65 + mj_c * 0.35) * 0.46 * mj_amp
				arm_l_e = Vector3(-mj_s * 0.78 * mj_amp + 0.14, 0.0, 0.06)
				arm_r_e = Vector3( mj_s * 0.78 * mj_amp + 0.14, 0.0, -0.06)
				fore_l_e = Vector3(1.52 + maxf(0.0, -mj_s) * 0.24 * mj_amp, 0.0, -0.12)
				fore_r_e = Vector3(1.52 + maxf(0.0,  mj_s) * 0.24 * mj_amp, 0.0, 0.12)
				hand_l_e = Vector3(0.04, 0.0, 0.08)
				hand_r_e = Vector3(0.04, 0.0, -0.08)
				finger_l_e = Vector3(0.20, 0.0, -0.82)
				finger_r_e = Vector3(0.20, 0.0, 0.82)

		"pull_mooring_line":
			# Sailor hauling heavy ship mooring hawser on the pier: wide braced stance + rhythmic hand-over-hand heave!
			var hve := sin(t * 2.6)
			var hve_c := cos(t * 2.6)
			hips_off = Vector3(0.0, (-0.045 + hve * 0.015) * leg_ratio, hve * 0.04)
			hips_e = Vector3(0.0, -0.18 + hve * 0.08, 0.0)
			spine_e = Vector3(0.04 + hve * 0.20, -0.12 + hve * 0.10, 0.0)
			chest_e = Vector3(0.04 + hve * 0.10, -0.10, 0.0)
			shld_l_e = Vector3(0.0, 0.08 * hve, -0.04)
			shld_r_e = Vector3(0.0, 0.08 * hve, 0.04)
			thigh_l_e = Vector3(0.46 - hve * 0.10, 0.0, 0.12)
			shin_l_e = Vector3(-0.76 + hve * 0.14, 0.0, 0.0)
			foot_l_e = Vector3(0.30, 0.0, 0.0)
			thigh_r_e = Vector3(-0.18 - hve * 0.08, 0.0, -0.14)
			shin_r_e = Vector3(-0.34, 0.0, 0.0)
			foot_r_e = Vector3(0.28, 0.0, 0.0)
			toe_r_e = Vector3(0.26, 0.0, 0.0)
			arm_l_e = Vector3(0.94 - hve * 0.42, 0.0, 0.10)
			fore_l_e = Vector3(0.56 + hve * 0.56 + maxf(0.0, hve_c) * 0.22, 0.0, -0.34)
			hand_l_e = Vector3(0.18, 0.0, 0.0)
			arm_r_e = Vector3(0.94 + hve * 0.42, 0.0, -0.10)
			fore_r_e = Vector3(0.56 - hve * 0.56 + maxf(0.0, -hve_c) * 0.22, 0.0, 0.34)
			hand_r_e = Vector3(0.18, 0.0, 0.0)
			finger_l_e = Vector3(0.24, 0.0, -0.92)
			finger_r_e = Vector3(0.24, 0.0, 0.92)
			head_e = Vector3(-0.08 - hve * 0.08, 0.14, 0.0)

		"rifle_guard_shift":
			# Vigilant sentry shifting stance weight & performing slow perimeter scan with STV-380 at chest cross!
			var shf := sin(t * 0.72)
			var scn := sin(t * 0.48)
			hips_off = Vector3(shf * 0.016, breath * 0.003, 0.0)
			hips_e = Vector3(0.0, scn * 0.04, shf * 0.018)
			spine_e = Vector3(breath * 0.008, scn * 0.04, -shf * 0.012)
			chest_e = Vector3(breath * 0.012, scn * 0.06, 0.0)
			shld_l_e = Vector3(0.0, 0.0, -breath * 0.014)
			shld_r_e = Vector3(0.0, 0.0, breath * 0.014)
			arm_r_e = Vector3(0.300, 0.0, -0.260)
			fore_r_e = Vector3(2.310, 0.0, 0.600)
			hand_r_e = Vector3.ZERO
			arm_l_e = Vector3(0.095, 0.0, 0.480)
			fore_l_e = Vector3(1.556, 0.0, -1.080)
			hand_l_e = Vector3.ZERO
			finger_l_e = Vector3(0.22, 0.0, -0.84)
			finger_r_e = Vector3(0.22, 0.0, 0.84)
			thigh_l_e = Vector3(0.03 + maxf(0.0, shf) * 0.04, 0.0, 0.07)
			shin_l_e = Vector3(-maxf(0.0, shf) * 0.06, 0.0, 0.0)
			thigh_r_e = Vector3(0.03 + maxf(0.0, -shf) * 0.04, 0.0, -0.07)
			shin_r_e = Vector3(-maxf(0.0, -shf) * 0.06, 0.0, 0.0)
			neck_e = Vector3(0.0, scn * 0.14, 0.0)
			head_e = Vector3(breath * 0.014, scn * 0.24, 0.0)

		"arms_crossed_brief":
			# Authoritative officer listening during tactical briefing: arms crossed firmly + deliberate nods!
			var bnod := clampf(sin(t * 1.15) * 2.2 - 1.1, 0.0, 1.0) * sin(t * 3.8)
			hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
			spine_e = Vector3(-0.03 + breath * 0.010, slow_sway * 0.02, 0.0)
			chest_e = Vector3(0.02 + breath * 0.015, 0.0, 0.0)
			arm_l_e = Vector3(0.42, 0.0, 0.08)
			fore_l_e = Vector3(1.72, 0.0, -1.36)
			hand_l_e = Vector3.ZERO
			arm_r_e = Vector3(0.52, 0.0, -0.08)
			fore_r_e = Vector3(1.88, 0.0, 1.36)
			hand_r_e = Vector3.ZERO
			thigh_l_e = Vector3(0.02, 0.0, 0.07)
			thigh_r_e = Vector3(-0.02, 0.0, -0.07)
			neck_e = Vector3(-0.02 + bnod * 0.06, 0.0, 0.0)
			head_e = Vector3(-0.03 + bnod * 0.10, sin(t * 0.65) * 0.09, 0.0)

		"binocular_sweep":
			# Wide panoramic 180-deg lookout horizon sweep with field binoculars (pauses gently at flanks!)
			var sw_raw := sin(t * 0.52)
			var sw_pan := clampf(sw_raw * 1.25, -1.0, 1.0) * 0.56
			hips_e = Vector3(0.0, sw_pan * 0.18, 0.0)
			spine_e = Vector3(-0.03 + breath * 0.010, sw_pan * 0.30, 0.0)
			chest_e = Vector3(breath * 0.014, sw_pan * 0.34, 0.0)
			neck_e = Vector3(0.02, sw_pan * 0.10, 0.0)
			head_e = Vector3(0.03, sw_pan * 0.08, 0.0)
			arm_r_e = Vector3(1.34, 0.0, -0.235)
			fore_r_e = Vector3(2.18, 0.0, 0.66)
			hand_r_e = Vector3(-0.30, 0.0, 0.0)
			arm_l_e = Vector3(1.34, 0.0, 0.235)
			fore_l_e = Vector3(2.18, 0.0, -0.66)
			hand_l_e = Vector3(-0.30, 0.0, 0.0)
			finger_l_e = Vector3(0.20, 0.0, -0.78)
			finger_r_e = Vector3(0.20, 0.0, 0.78)
			thigh_l_e = Vector3(0.04, 0.0, 0.08)
			thigh_r_e = Vector3(-0.02, 0.0, -0.08)

		"salute_relax":
			# Natural cyclic military greeting: crisp Vietnamese naval salute transitioning smoothly to parade rest!
			var cyc := fposmod(t * 0.45, 1.0)
			var sal_w: float = 1.0
			if cyc > 0.65:
				var dt_s := (cyc - 0.65) / 0.14
				sal_w = 1.0 - clampf(dt_s, 0.0, 1.0)
				if cyc > 0.88:
					sal_w = clampf((cyc - 0.88) / 0.12, 0.0, 1.0)
			sal_w = sal_w * sal_w * (3.0 - 2.0 * sal_w)
			spine_e = Vector3(-0.02 + breath * 0.008, 0.0, 0.0)
			chest_e = Vector3(lerpf(0.02, -0.02, sal_w) + breath * 0.012, 0.0, 0.0)
			arm_r_e = Vector3(lerpf(0.04, 1.90, sal_w), lerpf(0.0, 0.80, sal_w), lerpf(-0.05, -0.10, sal_w))
			fore_r_e = Vector3(lerpf(0.14, 2.20, sal_w), 0.0, lerpf(0.0, 0.40, sal_w))
			hand_r_e = Vector3(lerpf(0.05, 0.02, sal_w), 0.0, lerpf(-0.03, 0.02, sal_w))
			finger_r_e = Vector3(0.02, 0.0, lerpf(0.16, 0.02, sal_w))
			arm_l_e = Vector3(0.02, 0.0, 0.04)
			fore_l_e = Vector3(0.08, 0.0, 0.0)
			hand_l_e = Vector3.ZERO
			thigh_l_e = Vector3(0.0, 0.0, 0.05)
			thigh_r_e = Vector3(0.0, 0.0, -0.05)

		"wind_hold_hat":
			# V9.0.0 Beaufort 7+ gale reaction: leaning into strong sea wind while right hand holds hat brim steady!
			var wh_amp := clampf(move_ratio, 0.0, 1.0)
			var wh_s := sin(t) if wh_amp > 0.10 else 0.0
			var wh_c := cos(t) if wh_amp > 0.10 else 1.0
			var gust_b := sin(t * 4.6) * 0.03
			stride_move_amp = wh_amp if wh_amp > 0.10 else 0.0
			stride_sin_val = wh_s
			hips_off.y = ((0.016 * absf(wh_c) - 0.010) * wh_amp - 0.02) * leg_ratio
			spine_e = Vector3(-0.18 + gust_b, 0.0, gust_b * 0.8)
			chest_e = Vector3(-0.08 + breath * 0.016, 0.0, 0.0)
			shld_r_e = Vector3(0.0, 0.0, 0.08)
			# Right hand firmly holding hat brim against gale!
			arm_r_e = Vector3(1.88 + gust_b, 0.24, -0.34)
			fore_r_e = Vector3(1.92, 0.0, 0.52)
			hand_r_e = Vector3(-0.14, 0.0, 0.14)
			finger_r_e = Vector3(0.18, 0.0, 0.65)
			# Left arm braces coat/skirt or swings against wind when walking
			arm_l_e = Vector3(0.26 - wh_s * 0.34 * wh_amp, 0.0, 0.14)
			fore_l_e = Vector3(0.86 + maxf(0.0, -wh_s) * 0.20 * wh_amp, 0.0, -0.34)
			hand_l_e = Vector3(0.10, 0.0, -0.06)
			if wh_amp > 0.10:
				thigh_l_e.x = wh_s * 0.52 * wh_amp
				thigh_r_e.x = -wh_s * 0.52 * wh_amp
				shin_l_e.x = -(0.08 + maxf(0.0, -wh_s * 0.45 + wh_c * 0.72) * 0.72) * wh_amp
				shin_r_e.x = -(0.08 + maxf(0.0,  wh_s * 0.45 - wh_c * 0.72) * 0.72) * wh_amp
				foot_l_e.x = clampf(maxf(0.0, wh_s) * 0.18 - maxf(0.0, -wh_s) * 0.24, -0.28, 0.20) * wh_amp
				foot_r_e.x = clampf(maxf(0.0, -wh_s) * 0.18 - maxf(0.0, wh_s) * 0.24, -0.28, 0.20) * wh_amp
				toe_l_e.x = maxf(0.0, -wh_s * 0.65 - wh_c * 0.35) * 0.32 * wh_amp
				toe_r_e.x = maxf(0.0,  wh_s * 0.65 + wh_c * 0.35) * 0.32 * wh_amp
			else:
				thigh_l_e = Vector3(0.14, 0.0, 0.07)
				shin_l_e = Vector3(-0.20, 0.0, 0.0)
				foot_l_e = Vector3(0.06, 0.0, 0.0)
				thigh_r_e = Vector3(-0.08, 0.0, -0.07)
				shin_r_e = Vector3(-0.14, 0.0, 0.0)
				foot_r_e = Vector3(0.12, 0.0, 0.0)
			neck_e = Vector3(-0.10, 0.0, 0.0)
			head_e = Vector3(-0.12, sin(t * 1.1) * 0.06, 0.0)

		"rain_dash_cover":
			# Hurried sprint through tropical downpour (crouches stationary shielding head when move_ratio < 0.08!)
			var rd_amp := clampf(move_ratio, 0.0, 1.0)
			var rd_moving := (rd_amp >= 0.08)
			var rd_s := sin(t) if rd_moving else 0.0
			var rd_c := cos(t) if rd_moving else 1.0
			stride_move_amp = rd_amp if rd_moving else 0.0
			stride_sin_val = rd_s
			stride_is_fast = rd_moving
			if rd_moving:
				hips_off.y = (0.032 * absf(rd_c) - 0.042) * rd_amp * leg_ratio
				hips_off.x = -rd_s * 0.014 * rd_amp * leg_ratio
				hips_e.y = rd_s * 0.12 * rd_amp
				spine_e = Vector3(-0.28 * rd_amp - 0.06, 0.0, rd_s * 0.03)
				chest_e = Vector3(-0.10 + breath * 0.018, -rd_s * 0.14 * rd_amp, 0.0)
				arm_l_e = Vector3(-rd_s * 0.82 * rd_amp + 0.18, 0.0, 0.08)
				fore_l_e = Vector3(1.38 + maxf(0.0, -rd_s) * 0.30 * rd_amp, 0.0, -0.16)
				hand_l_e = Vector3(0.08, 0.0, 0.06)
				finger_l_e = Vector3(0.18, 0.0, -0.72)
				thigh_l_e.x = rd_s * 0.86 * rd_amp
				thigh_r_e.x = -rd_s * 0.86 * rd_amp
				shin_l_e.x = -(0.10 + maxf(0.0, -rd_s * 0.45 + rd_c * 0.72) * 1.18) * rd_amp
				shin_r_e.x = -(0.10 + maxf(0.0,  rd_s * 0.45 - rd_c * 0.72) * 1.18) * rd_amp
				foot_l_e.x = clampf(maxf(0.0, rd_s) * 0.18 - maxf(0.0, -rd_s) * 0.26, -0.32, 0.22) * rd_amp
				foot_r_e.x = clampf(maxf(0.0, -rd_s) * 0.18 - maxf(0.0, rd_s) * 0.26, -0.32, 0.22) * rd_amp
				toe_l_e.x = maxf(0.0, -rd_s * 0.65 - rd_c * 0.35) * 0.46 * rd_amp
				toe_r_e.x = maxf(0.0,  rd_s * 0.65 + rd_c * 0.35) * 0.46 * rd_amp
			else:
				hips_off = Vector3(slow_sway * 0.008, -0.006 * leg_ratio + breath * 0.004, 0.0)
				spine_e = Vector3(-0.20 + breath * 0.012, 0.0, slow_sway * 0.015)
				chest_e = Vector3(-0.08 + breath * 0.018, 0.0, 0.0)
				arm_l_e = Vector3(0.28, 0.0, 0.14)
				fore_l_e = Vector3(0.92, 0.0, -0.34)
				hand_l_e = Vector3(0.08, 0.0, 0.06)
				finger_l_e = Vector3(0.14, 0.0, -0.48)
				thigh_l_e = Vector3(0.14, 0.0, 0.07)
				shin_l_e = Vector3(-0.22, 0.0, 0.0)
				foot_l_e = Vector3(0.08, 0.0, 0.0)
				thigh_r_e = Vector3(-0.06, 0.0, -0.07)
				shin_r_e = Vector3(-0.10, 0.0, 0.0)
				foot_r_e = Vector3(0.10, 0.0, 0.0)
			shld_r_e = Vector3(0.0, 0.0, 0.10)
			# Right forearm shields eyes/forehead, or holds outer hat brim cleanly without piercing non_la/sun_hat_wide!
			if bool(rig["wearing_wide_hat"]):
				arm_r_e = Vector3(1.36 + rd_s * 0.05, -0.16, -0.52)
				fore_r_e = Vector3(1.48, 0.0, 0.26)
				hand_r_e = Vector3(-0.10, 0.0, 0.14)
			elif bool(rig["wearing_hat"]):
				arm_r_e = Vector3(1.62 + rd_s * 0.05, 0.14, -0.40)
				fore_r_e = Vector3(1.64, 0.0, 0.42)
				hand_r_e = Vector3(-0.06, 0.0, 0.12)
			else:
				arm_r_e = Vector3(1.94 + rd_s * 0.06, 0.26, -0.34)
				fore_r_e = Vector3(1.76, 0.0, 0.56)
				hand_r_e = Vector3(0.06, 0.0, 0.12)
			neck_e = Vector3(-0.08, 0.0, 0.0)
			head_e = Vector3(-0.10, sin(t * 1.4) * 0.05, 0.0)

		"wife_greet_warm":
			# Phuong Anh's signature warm affectionate greeting when Quoc Thong returns home!
			var wg_s := sin(t * 2.6)
			var wg_w := sin(t * 5.2)
			hips_off = Vector3(slow_sway * 0.014, breath * 0.005, 0.0)
			hips_e = Vector3(0.0, slow_sway * 0.03, slow_sway * 0.02)
			spine_e = Vector3(0.02 + breath * 0.012, wg_s * 0.04, slow_sway * 0.02)
			chest_e = Vector3(0.04 + breath * 0.016, wg_s * 0.03, 0.0)
			shld_r_e = Vector3(0.0, 0.0, 0.06)
			# Right hand offers a soft warm wave; left hand gently rests/welcomes near heart!
			arm_r_e = Vector3(1.52 + wg_s * 0.08, 0.16, -0.44 + wg_w * 0.08)
			fore_r_e = Vector3(0.92, 0.0, 0.28 + wg_w * 0.16)
			hand_r_e = Vector3(-0.08, 0.0, wg_w * 0.22)
			arm_l_e = Vector3(0.56 + wg_s * 0.05, 0.0, 0.16)
			fore_l_e = Vector3(1.36, 0.0, -0.58)
			hand_l_e = Vector3(0.10, 0.0, -0.10)
			neck_e = Vector3(0.02, 0.0, 0.04)
			head_e = Vector3(0.04, sin(t * 1.2) * 0.07, 0.09 + wg_s * 0.03)
			thigh_l_e = Vector3(0.03, 0.0, 0.04)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"wife_tie_apron":
			# Phuong Anh gracefully tying kitchen apron strings behind waist before cooking!
			var tie := sin(t * 4.4)
			var tie_c := cos(t * 2.2)
			hips_off = Vector3(tie_c * 0.010, breath * 0.004, 0.0)
			spine_e = Vector3(0.02 + breath * 0.012, tie_c * 0.05, 0.0)
			chest_e = Vector3(0.04 + breath * 0.016, tie_c * 0.04, 0.0)
			shld_l_e = Vector3(0.0, tie_c * 0.04, -0.03)
			shld_r_e = Vector3(0.0, tie_c * 0.04, 0.03)
			# Both arms reach smoothly behind waist tying the back bow!
			arm_l_e = Vector3(-0.42 + tie * 0.05, 0.0, 0.42)
			fore_l_e = Vector3(1.16 - tie * 0.08, 0.0, -1.04 + tie * 0.06)
			hand_l_e = Vector3(0.14, 0.0, -0.12 + tie * 0.14)
			arm_r_e = Vector3(-0.42 - tie * 0.05, 0.0, -0.42)
			fore_r_e = Vector3(1.16 + tie * 0.08, 0.0, 1.04 - tie * 0.06)
			hand_r_e = Vector3(0.14, 0.0, 0.12 - tie * 0.14)
			finger_l_e = Vector3(0.18, 0.0, -0.68)
			finger_r_e = Vector3(0.18, 0.0, 0.68)
			neck_e = Vector3(-0.04, 0.08, 0.0)
			head_e = Vector3(-0.06, 0.14 + tie_c * 0.08, 0.05)
			thigh_l_e = Vector3(0.02, 0.0, 0.04)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"handshake_giver":
			# V12.0.0 FK-verified bilateral standing handshake (Commander): straight palm at (+0.043, 1.098, -0.506) for actor_sep=1.03m
			var hs_shake := sin(t * 8.5) * 0.11
			spine_e = Vector3(-0.05 + breath * 0.008, 0.0, 0.0)
			chest_e = Vector3(-0.02 + breath * 0.012, 0.10, 0.0)
			shld_l_e = Vector3(0.0, -0.02, -breath * 0.015)
			shld_r_e = Vector3(0.0, 0.08, -0.02 + hs_shake * 0.15)
			arm_r_e = Vector3(0.88 - hs_shake * 0.50, 0.0, 0.02)
			fore_r_e = Vector3(0.40 + hs_shake * 1.65, 0.0, 0.16)
			hand_r_e = Vector3(-0.04 - hs_shake * 0.50, 0.0, -0.04)
			finger_r_e = Vector3(0.14, 0.0, 0.58)
			arm_l_e = Vector3(0.06, 0.0, 0.07)
			fore_l_e = Vector3(0.22, 0.0, -0.04)
			hand_l_e = Vector3(0.05, 0.0, 0.04)
			finger_l_e = Vector3(0.04, 0.0, -0.18)
			neck_e = Vector3(-0.02, -0.04, 0.0)
			head_e = Vector3(-0.03 + sin(t * 3.0) * 0.03, -0.05, 0.0)
			thigh_l_e = Vector3(0.02, 0.0, 0.04)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"handshake_receiver":
			# V12.0.0 FK-verified bilateral standing handshake (NPC facing Commander): synchronized straight clasp + respectful nod
			var hr_shake := sin(t * 8.5) * 0.11
			var hr_nod := sin(t * 3.2) * 0.04
			var is_fem_hr := (rig_btype == "female_adult" or rig_btype == "teen_female" or rig_btype == "phuong_anh")
			spine_e = Vector3(-0.05 + breath * 0.008, 0.0, 0.0)
			chest_e = Vector3(-0.02 + breath * 0.012, 0.10, 0.0)
			shld_l_e = Vector3(0.0, -0.02, -breath * 0.015)
			shld_r_e = Vector3(0.0, 0.08, -0.02 + hr_shake * 0.15)
			if is_fem_hr:
				arm_r_e = Vector3(0.96 - hr_shake * 0.50, 0.0, 0.01)
				fore_r_e = Vector3(0.38 + hr_shake * 1.65, 0.0, 0.10)
			else:
				arm_r_e = Vector3(0.88 - hr_shake * 0.50, 0.0, 0.02)
				fore_r_e = Vector3(0.40 + hr_shake * 1.65, 0.0, 0.16)
			hand_r_e = Vector3(-0.04 - hr_shake * 0.50, 0.0, -0.04)
			finger_r_e = Vector3(0.14, 0.0, 0.58)
			arm_l_e = Vector3(0.06, 0.0, 0.07)
			fore_l_e = Vector3(0.22, 0.0, -0.04)
			hand_l_e = Vector3(0.05, 0.0, 0.04)
			finger_l_e = Vector3(0.04, 0.0, -0.18)
			neck_e = Vector3(-0.03 + hr_nod * 0.4, -0.04, 0.0)
			head_e = Vector3(-0.06 + hr_nod, -0.05, 0.0)
			thigh_l_e = Vector3(0.02, 0.0, 0.04)
			thigh_r_e = Vector3(-0.02, 0.0, -0.04)

		"handshake_bow_seated":
			# V12.0.0 Commander warm slight bow shaking hand of seated or bedridden NPC (palm at Y ~= 0.97m, reach 0.44m!)
			var hb_shake := sin(t * 7.5) * 0.09
			spine_e = Vector3(-0.14 + breath * 0.008, 0.0, 0.0)
			chest_e = Vector3(-0.07 + breath * 0.010, 0.10, 0.0)
			shld_l_e = Vector3(0.0, -0.02, -breath * 0.012)
			shld_r_e = Vector3(0.0, 0.10, -0.02 + hb_shake * 0.14)
			arm_r_e = Vector3(0.76 + hb_shake * 0.55, 0.0, 0.02)
			fore_r_e = Vector3(0.36 + hb_shake * 0.80, 0.0, 0.18)
			hand_r_e = Vector3(-0.06 - hb_shake * 0.30, 0.0, -0.04)
			finger_r_e = Vector3(0.14, 0.0, 0.58)
			arm_l_e = Vector3(0.08, 0.0, 0.08)
			fore_l_e = Vector3(0.28, 0.0, -0.04)
			hand_l_e = Vector3(0.05, 0.0, 0.04)
			finger_l_e = Vector3(0.04, 0.0, -0.18)
			neck_e = Vector3(-0.06, -0.04, 0.0)
			head_e = Vector3(-0.16 + sin(t * 2.8) * 0.025, -0.05, 0.0)
			thigh_l_e = Vector3(0.04, 0.0, 0.05)
			thigh_r_e = Vector3(-0.02, 0.0, -0.05)

		"sit_handshake":
			# V12.0.0 Seated NPC reaching right hand warmly to Commander (exact sit_chair hips/legs -> 0mm chair clipping!)
			var sh_shake := sin(t * 7.5) * 0.09
			var is_fem_sh := (rig_btype == "female_adult" or rig_btype == "teen_female" or rig_btype == "phuong_anh")
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.10 + breath * 0.010, 0.0, 0.0)
			chest_e = Vector3(-0.04 + breath * 0.012, 0.10, 0.0)
			shld_l_e = Vector3(0.0, 0.0, -breath * 0.012)
			shld_r_e = Vector3(0.0, 0.08, 0.02 + sh_shake * 0.14)
			if is_fem_sh:
				arm_r_e = Vector3(1.12 + sh_shake * 0.55, 0.0, 0.01)
				fore_r_e = Vector3(0.70 + sh_shake * 0.80, 0.0, 0.14)
			else:
				arm_r_e = Vector3(1.00 + sh_shake * 0.55, 0.0, 0.02)
				fore_r_e = Vector3(0.76 + sh_shake * 0.80, 0.0, 0.24)
			hand_r_e = Vector3(-0.14 - sh_shake * 0.30, 0.0, -0.06)
			finger_r_e = Vector3(0.14, 0.0, 0.58)
			arm_l_e = Vector3(0.36, 0.0, 0.08)
			fore_l_e = Vector3(0.84, 0.0, -0.18)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			neck_e = Vector3(0.08, -0.04, 0.0)
			head_e = Vector3(0.12 + sin(t * 2.8) * 0.03, -0.05, 0.0)

		"bed_handshake":
			# V12.0.0 Bedridden/hospital patient lifting right arm upward toward Commander's bedside (supports right +1 & left -1 bedside -> <= 0.19m palm contact, exact sleep_lie hips/legs -> 0mm bed clip!)
			var bh_shake := sin(t * 7.5) * 0.08
			var bh_side: float = float(rig.get("bed_handshake_side", 1.0))
			var is_left_side: bool = bh_side < 0.0
			hips_off = Vector3(0.0, (-hips_rest_y + 0.13 * rig_scale) * inv_scale, 0.0)
			hips_e = Vector3(PI * 0.5, 0.0, 0.0)
			spine_e = Vector3(breath * 0.015, 0.0, 0.0)
			arm_l_e = Vector3(0.06, 0.0, 0.16)
			fore_l_e = Vector3(0.28, 0.0, -0.18)
			if is_left_side:
				chest_e = Vector3(breath * 0.022, -0.06, 0.0)
				neck_e = Vector3(0.05, 0.18, 0.06)
				head_e = Vector3(0.08 + sin(t * 2.6) * 0.03, 0.28, 0.10)
				shld_r_e = Vector3(0.0, 0.16, 0.04 + bh_shake * 0.14)
				arm_r_e = Vector3(1.18 + bh_shake * 0.55, -0.82, 0.05)
				fore_r_e = Vector3(0.35 + bh_shake * 0.85, 0.0, 0.40)
				hand_r_e = Vector3(-0.08 - bh_shake * 0.30, 0.0, 0.04)
			else:
				chest_e = Vector3(breath * 0.022, 0.04, 0.0)
				neck_e = Vector3(0.05, -0.18, -0.06)
				head_e = Vector3(0.08 + sin(t * 2.6) * 0.03, -0.28, -0.10)
				shld_r_e = Vector3(0.0, 0.06, 0.02 + bh_shake * 0.14)
				arm_r_e = Vector3(1.18 + bh_shake * 0.55, 0.74, -0.08)
				fore_r_e = Vector3(0.35 + bh_shake * 0.85, 0.0, -0.26)
				hand_r_e = Vector3(-0.08 - bh_shake * 0.30, 0.0, -0.04)
			finger_r_e = Vector3(0.14, 0.0, 0.58)
			thigh_l_e = Vector3(0.08, 0.0, 0.04)
			shin_l_e = Vector3(-0.16, 0.0, 0.0)
			foot_l_e = Vector3(-0.22, 0.0, 0.0)
			thigh_r_e = Vector3(0.05, 0.0, -0.04)
			shin_r_e = Vector3(-0.10, 0.0, 0.0)
			foot_r_e = Vector3(-0.22, 0.0, 0.0)

		"sit_idle_relaxed":
			# Comfortable relaxed seated idle on porch bench, living room sofa, or outdoor canteen!
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(0.07 + breath * 0.012, slow_sway * 0.025, slow_sway * 0.015)
			chest_e = Vector3(0.03 + breath * 0.016, 0.0, 0.0)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.07)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.07)
			shin_l_e = Vector3(sit_shin_x + 0.08, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x - 0.04, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x - 0.06, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x + 0.04, 0.0, 0.0)
			arm_l_e = Vector3(0.24, 0.0, 0.18)
			fore_l_e = Vector3(0.96, 0.0, -0.26)
			hand_l_e = Vector3(0.10, 0.0, 0.04)
			arm_r_e = Vector3(0.32, 0.0, -0.14)
			fore_r_e = Vector3(0.84, 0.0, 0.22)
			hand_r_e = Vector3(0.12, 0.0, -0.04)
			neck_e = Vector3(0.02, sin(t * 0.55) * 0.06, 0.0)
			head_e = Vector3(0.04 + breath * 0.014, sin(t * 0.55) * 0.12, slow_sway * 0.03)

		# ======================================================================
		# V13.0.0 +14 NEW PROCEDURAL POSES (4 INTERIOR/DUTY + 10 EVERYDAY/SOCIAL)
		# Note: walk_nod_greet is handled in the walk branch above (full 4-gait stride!).
		# ======================================================================
		"brief_tactical_map":
			# Authoritative tactical map / sandtable briefing: slight forward lean, left hand on hip or holding board, right hand pointing rhythmically!
			var bp: float = sin(t * 2.4)
			var bp_pan: float = sin(t * 1.15)
			hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
			spine_e = Vector3(-0.08 + breath * 0.010, bp_pan * 0.04, 0.0)
			chest_e = Vector3(-0.03 + breath * 0.014, bp_pan * 0.05, 0.0)
			shld_r_e = Vector3(0.0, 0.06 + bp * 0.03, 0.03)
			arm_r_e = Vector3(1.06 + bp * 0.16, 0.0, -0.14 - bp_pan * 0.08)
			fore_r_e = Vector3(0.38 - bp * 0.12, 0.0, 0.14 + bp_pan * 0.08)
			hand_r_e = Vector3(-0.08 + bp * 0.12, 0.0, 0.0)
			finger_r_e = Vector3(0.04, 0.0, 0.24)
			var off_prop_str: String = rig["active_offhand_prop"]
			var has_off_board: bool = (off_prop_str != "none")
			if has_off_board:
				arm_l_e = Vector3(0.36, 0.0, 0.12)
				fore_l_e = Vector3(1.24, 0.0, -0.26)
				hand_l_e = Vector3(0.12, 0.0, 0.0)
			else:
				arm_l_e = Vector3(-0.12, 0.0, 0.34)
				fore_l_e = Vector3(0.76, 0.0, -0.48)
				hand_l_e = Vector3(0.08, 0.0, -0.06)
			neck_e = Vector3(-0.06 + bp * 0.03, bp_pan * 0.06, 0.0)
			head_e = Vector3(-0.08 + bp * 0.05, bp_pan * 0.11, 0.0)
			thigh_l_e = Vector3(0.03, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.06)

		"sing":
			# Joyful cultural singing performance: right hand near mouth holding mic/beat, left arm gesturing expressively with melody!
			var sg: float = sin(t * 3.1)
			var sg_s: float = sin(t * 1.55)
			hips_off = Vector3(sg_s * 0.016 * leg_ratio, absf(sg) * 0.008 * leg_ratio + breath * 0.004, 0.0)
			hips_e = Vector3(0.0, sg_s * 0.05, sg_s * 0.025)
			spine_e = Vector3(0.02 + breath * 0.014, sg_s * 0.06, sg_s * 0.035)
			chest_e = Vector3(0.04 + breath * 0.020, sg * 0.04, 0.0)
			arm_r_e = Vector3(0.92 + sg * 0.06, 0.0, -0.18)
			fore_r_e = Vector3(1.96 - sg * 0.08, 0.0, 0.56)
			hand_r_e = Vector3(-0.18 + sg * 0.08, 0.0, 0.10)
			finger_r_e = Vector3(0.20, 0.0, 0.80)
			arm_l_e = Vector3(0.56 + sg * 0.22, 0.0, 0.24 + sg_s * 0.12)
			fore_l_e = Vector3(0.84 - sg * 0.20, 0.0, -0.18 + sg * 0.14)
			hand_l_e = Vector3(-0.06 + sg * 0.18, 0.0, 0.10)
			finger_l_e = Vector3(0.04, 0.0, -0.14)
			neck_e = Vector3(0.04, sg_s * 0.05, sg_s * 0.03)
			head_e = Vector3(0.06 + absf(sg) * 0.04, sg_s * 0.10, sg_s * 0.06)
			thigh_l_e = Vector3(0.04, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.06)

		"barista":
			# Counter tea/coffee preparation: smooth circular pouring/stirring at chest-belly height with attentive bowed head!
			var br_s: float = sin(t * 3.8)
			var br_c: float = cos(t * 3.8)
			hips_off = Vector3(br_c * 0.008 * leg_ratio, breath * 0.004, 0.0)
			spine_e = Vector3(-0.10 + breath * 0.010, br_s * 0.04, 0.0)
			chest_e = Vector3(-0.04 + breath * 0.014, br_c * 0.03, 0.0)
			arm_r_e = Vector3(0.68 + br_c * 0.10, 0.0, -0.14 + br_s * 0.08)
			fore_r_e = Vector3(1.12 - br_c * 0.12, 0.0, 0.28 + br_s * 0.16)
			hand_r_e = Vector3(0.18 + br_s * 0.18, 0.0, br_c * 0.14)
			finger_r_e = Vector3(0.20, 0.0, 0.76)
			arm_l_e = Vector3(0.56 - br_s * 0.06, 0.0, 0.12)
			fore_l_e = Vector3(1.16 + br_s * 0.08, 0.0, -0.32 - br_c * 0.08)
			hand_l_e = Vector3(0.16, 0.0, -0.06)
			finger_l_e = Vector3(0.18, 0.0, -0.68)
			neck_e = Vector3(-0.10, br_s * 0.04, 0.0)
			head_e = Vector3(-0.18, br_s * 0.06, 0.02)
			thigh_l_e = Vector3(0.03, 0.0, 0.05)
			thigh_r_e = Vector3(-0.02, 0.0, -0.05)

		"bed_rest":
			# Awake relaxed supine bed rest (exact sleep_lie mattress calibration -> 0mm sky-poke & 0mm mattress clip!): propped gaze & arms resting low along torso/lower belly!
			var br_b: float = sin(t * 1.45)
			hips_off = Vector3(0.0, (-hips_rest_y + 0.13 * rig_scale) * inv_scale, 0.0)
			hips_e = Vector3(PI * 0.5, 0.0, 0.0)
			spine_e = Vector3(br_b * 0.014, 0.0, 0.0)
			chest_e = Vector3(br_b * 0.024, 0.0, 0.0)
			neck_e = Vector3(-0.08, sin(t * 0.45) * 0.06, 0.0)
			head_e = Vector3(-0.14 + br_b * 0.015, sin(t * 0.45) * 0.14, 0.03)
			arm_l_e = Vector3(0.06, 0.0, 0.14)
			fore_l_e = Vector3(0.20, 0.0, -0.22)
			hand_l_e = Vector3(-0.08, 0.0, -0.04)
			arm_r_e = Vector3(0.08, 0.0, -0.15)
			fore_r_e = Vector3(0.24, 0.0, 0.24)
			hand_r_e = Vector3(-0.08, 0.0, 0.04)
			thigh_l_e = Vector3(0.10, 0.0, 0.05)
			shin_l_e = Vector3(-0.20, 0.0, 0.0)
			foot_l_e = Vector3(-0.18, 0.0, 0.0)
			thigh_r_e = Vector3(0.06, 0.0, -0.05)
			shin_r_e = Vector3(-0.12, 0.0, 0.0)
			foot_r_e = Vector3(-0.18, 0.0, 0.0)

		"pour_tea_seated":
			# Seated tea pouring (exact seat_height calibration -> 0mm chair clip!): right hand pours teapot in smooth arc, left hand steadies lid/cup!
			var pour_w: float = 0.5 + 0.5 * sin(t * 2.2)
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.10 - pour_w * 0.03 + breath * 0.010, -0.04 * pour_w, 0.0)
			chest_e = Vector3(-0.03 + breath * 0.012, -0.03 * pour_w, 0.0)
			arm_r_e = Vector3(lerpf(0.46, 0.84, pour_w), 0.0, lerpf(-0.12, -0.16, pour_w))
			fore_r_e = Vector3(lerpf(1.06, 0.96, pour_w), 0.0, lerpf(0.24, 0.38, pour_w))
			hand_r_e = Vector3(lerpf(0.08, 0.34, pour_w), 0.0, lerpf(0.0, 0.36, pour_w))
			finger_r_e = Vector3(0.20, 0.0, 0.78)
			arm_l_e = Vector3(lerpf(0.42, 0.70, pour_w), 0.0, 0.10)
			fore_l_e = Vector3(lerpf(1.02, 1.12, pour_w), 0.0, lerpf(-0.24, -0.44, pour_w))
			hand_l_e = Vector3(0.12, 0.0, -0.08)
			finger_l_e = Vector3(0.14, 0.0, -0.45)
			neck_e = Vector3(-0.12, 0.0, 0.0)
			head_e = Vector3(-0.18 + breath * 0.010, sin(t * 1.1) * 0.05, 0.0)

		"play_chess_seated":
			# Seated Xiangqi / chess match (exact seat_height calibration -> 0mm chair clip!): focused forward lean & slow deliberate piece placement!
			var mv_raw: float = sin(t * 1.4)
			var mv_reach: float = clampf(mv_raw * 1.5 - 0.15, 0.0, 1.0)
			var lift_arc: float = sin(mv_reach * PI)
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.05)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.05)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.14 - mv_reach * 0.04 + breath * 0.010, -mv_reach * 0.04, 0.0)
			chest_e = Vector3(-0.04 + breath * 0.012, 0.0, 0.0)
			arm_l_e = Vector3(0.40, 0.0, 0.08)
			fore_l_e = Vector3(0.92, 0.0, -0.20)
			hand_l_e = Vector3(0.14, 0.0, 0.0)
			arm_r_e = Vector3(lerpf(0.48, 0.94, mv_reach), 0.0, lerpf(-0.10, -0.06, mv_reach))
			fore_r_e = Vector3(lerpf(1.16, 0.56, mv_reach) + lift_arc * 0.18, 0.0, lerpf(0.28, 0.18, mv_reach))
			hand_r_e = Vector3(lerpf(0.12, 0.28, mv_reach) - lift_arc * 0.14, 0.0, 0.0)
			finger_r_e = Vector3(0.18, 0.0, lerpf(0.32, 0.72, mv_reach))
			neck_e = Vector3(-0.14, sin(t * 0.7) * 0.05, 0.0)
			head_e = Vector3(-0.22 + breath * 0.010, sin(t * 0.7) * 0.09, 0.03)

		"press_camera_shoot":
			# Braced photographer shooting stance: slight knee bend, both hands lifting camera/smartphone to right eye & rhythmic shutter click!
			var sht_s: float = sin(t * 2.6)
			var sht_click: float = clampf(sht_s * 3.0 - 2.0, 0.0, 1.0)
			hips_off = Vector3(slow_sway * 0.006, -0.026 * leg_ratio + breath * 0.003, 0.0)
			spine_e = Vector3(-0.08 + breath * 0.008, -0.06, 0.0)
			chest_e = Vector3(-0.02 + breath * 0.010, -0.06, 0.0)
			thigh_l_e = Vector3(0.24, 0.0, 0.07)
			shin_l_e = Vector3(-0.42, 0.0, 0.0)
			foot_l_e = Vector3(0.18, 0.0, 0.0)
			thigh_r_e = Vector3(0.14, 0.0, -0.07)
			shin_r_e = Vector3(-0.26, 0.0, 0.0)
			foot_r_e = Vector3(0.12, 0.0, 0.0)
			arm_r_e = Vector3(1.32 + sht_s * 0.015, 0.0, -0.26)
			fore_r_e = Vector3(2.10, 0.0, 0.62)
			hand_r_e = Vector3(-0.24 + sht_click * 0.07, 0.0, 0.04)
			finger_r_e = Vector3(0.22 + sht_click * 0.14, 0.0, 0.78)
			arm_l_e = Vector3(1.18 + sht_s * 0.015, 0.0, 0.20)
			fore_l_e = Vector3(1.94, 0.0, -0.58)
			hand_l_e = Vector3(-0.18, 0.0, -0.08)
			finger_l_e = Vector3(0.18, 0.0, -0.64)
			neck_e = Vector3(-0.03, -0.04, -0.05)
			head_e = Vector3(-0.04, -0.06, -0.10 + sht_click * 0.02)

		"raise_hand_class":
			# Seated student raising right hand high to answer in class (exact seat_height calibration -> 0mm chair clip!), left hand resting on desk/notebook!
			var rh_w: float = sin(t * 4.2)
			hips_off = Vector3(0.0, seat_drop, 0.02)
			thigh_l_e = Vector3(sit_thigh_x, 0.0, 0.04)
			thigh_r_e = Vector3(sit_thigh_x, 0.0, -0.04)
			shin_l_e = Vector3(sit_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(sit_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(sit_foot_x, 0.0, 0.0)
			foot_r_e = Vector3(sit_foot_x, 0.0, 0.0)
			spine_e = Vector3(-0.02 + breath * 0.010, -0.03, -0.03)
			chest_e = Vector3(0.02 + breath * 0.014, 0.0, -0.02)
			shld_r_e = Vector3(0.0, 0.0, 0.14)
			arm_r_e = Vector3(2.74 + rh_w * 0.05, 0.0, -0.14 + rh_w * 0.04)
			fore_r_e = Vector3(0.16 - rh_w * 0.06, 0.0, 0.08)
			hand_r_e = Vector3(-0.04 + rh_w * 0.10, 0.0, rh_w * 0.08)
			finger_r_e = Vector3(0.02, 0.0, 0.06)
			arm_l_e = Vector3(0.24, 0.0, 0.07)
			fore_l_e = Vector3(1.48, 0.0, -0.48)
			hand_l_e = Vector3(0.12, 0.0, 0.0)
			neck_e = Vector3(0.04, 0.0, 0.0)
			head_e = Vector3(0.06 + breath * 0.012, sin(t * 1.2) * 0.06, 0.02)

		"check_wristwatch":
			# Standing natural wristwatch check: left wrist lifted & rotated toward eyes, head pitched downward looking at dial, right arm relaxed!
			var cw_b: float = sin(t * 1.4) * 0.03
			hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
			spine_e = Vector3(-0.04 + breath * 0.010, 0.0, slow_sway * 0.010)
			chest_e = Vector3(-0.02 + breath * 0.012, -0.04, 0.0)
			arm_l_e = Vector3(0.34 + cw_b, 0.0, 0.12)
			fore_l_e = Vector3(1.82 - cw_b * 0.5, 0.0, -0.60)
			hand_l_e = Vector3(0.12, 0.56, 0.16)
			finger_l_e = Vector3(0.08, 0.0, -0.28)
			arm_r_e = Vector3(0.05 - breath * 0.02, 0.0, -0.05)
			fore_r_e = Vector3(0.20 + breath * 0.02, 0.0, 0.0)
			hand_r_e = Vector3(0.05, 0.0, -0.04)
			neck_e = Vector3(-0.10, -0.08, 0.0)
			head_e = Vector3(-0.18 + breath * 0.010, -0.14 + cw_b, 0.04)
			thigh_l_e = Vector3(0.02, 0.0, 0.05)
			thigh_r_e = Vector3(-0.02, 0.0, -0.05)

		"wipe_brow_heat":
			# Tropical midday sun sweat wipe across brow (hat-safe clearance when wearing wide hat!), torso gently exhaling!
			var wb: float = sin(t * 3.2)
			hips_off = Vector3(slow_sway * 0.010, breath * 0.005, 0.0)
			spine_e = Vector3(0.03 + breath * 0.016, 0.0, slow_sway * 0.015)
			chest_e = Vector3(0.03 + breath * 0.020, -0.04, 0.0)
			shld_r_e = Vector3(0.0, 0.0, 0.08)
			if bool(rig["wearing_wide_hat"]):
				arm_r_e = Vector3(1.36, -0.10 + wb * 0.10, -0.48)
				fore_r_e = Vector3(1.56, 0.0, 0.34 + wb * 0.16)
				hand_r_e = Vector3(-0.14, 0.0, 0.12 + wb * 0.12)
			else:
				arm_r_e = Vector3(1.74, 0.24 + wb * 0.14, -0.34 + wb * 0.08)
				fore_r_e = Vector3(1.86, 0.0, 0.62 + wb * 0.22)
				hand_r_e = Vector3(-0.16, 0.0, 0.14 + wb * 0.14)
			finger_r_e = Vector3(0.06, 0.0, 0.22)
			arm_l_e = Vector3(0.06, 0.0, 0.10)
			fore_l_e = Vector3(0.28, 0.0, -0.06)
			hand_l_e = Vector3(0.05, 0.0, 0.04)
			neck_e = Vector3(0.04, -wb * 0.04, 0.0)
			head_e = Vector3(0.06 + breath * 0.016, -wb * 0.08, -0.05)
			thigh_l_e = Vector3(0.03, 0.0, 0.06)
			thigh_r_e = Vector3(-0.02, 0.0, -0.05)

		"yawn_stretch_tired":
			# Late-evening tired full-body stretch: arms sweeping up and wide open on slow cycle with head gently tilting back!
			var ys: float = 0.5 + 0.5 * sin(t * 1.6)
			var ys_s: float = ys * ys * (3.0 - 2.0 * ys)
			hips_off = Vector3(slow_sway * 0.010, ys_s * 0.014 * leg_ratio + breath * 0.004, 0.0)
			spine_e = Vector3(0.03 + ys_s * 0.09, 0.0, slow_sway * 0.02)
			chest_e = Vector3(0.04 + ys_s * 0.10 + breath * 0.022, 0.0, 0.0)
			shld_l_e = Vector3(0.0, 0.0, -0.04 - ys_s * 0.12)
			shld_r_e = Vector3(0.0, 0.0, 0.04 + ys_s * 0.12)
			var ya_x: float = lerpf(1.45, 2.52, ys_s)
			var ya_z: float = lerpf(0.32, 0.88, ys_s)
			var yf_x: float = lerpf(1.18, 0.42, ys_s)
			var yf_z: float = lerpf(0.30, 0.12, ys_s)
			arm_l_e = Vector3(ya_x, 0.0, ya_z)
			fore_l_e = Vector3(yf_x, 0.0, -yf_z)
			hand_l_e = Vector3(-0.18 * ys_s, 0.0, 0.08)
			arm_r_e = Vector3(ya_x, 0.0, -ya_z)
			fore_r_e = Vector3(yf_x, 0.0, yf_z)
			hand_r_e = Vector3(-0.18 * ys_s, 0.0, -0.08)
			finger_l_e = Vector3(0.04, 0.0, -lerpf(0.35, 0.08, ys_s))
			finger_r_e = Vector3(0.04, 0.0, lerpf(0.35, 0.08, ys_s))
			neck_e = Vector3(0.05 + ys_s * 0.09, 0.0, 0.0)
			head_e = Vector3(0.08 + ys_s * 0.14, slow_sway * 0.05, slow_sway * 0.04)
			thigh_l_e = Vector3(0.02, 0.0, 0.06)
			thigh_r_e = Vector3(0.02, 0.0, -0.06)

		"shoulder_pat_buddy":
			# Warm camaraderie double-pat at opposing comrade's true shoulder height (~1.42..1.48m) with encouraging nod!
			var sp_pat: float = maxf(0.0, sin(t * 5.0))
			hips_off = Vector3(slow_sway * 0.010, breath * 0.004, 0.0)
			spine_e = Vector3(-0.05 + breath * 0.010, 0.05, 0.0)
			chest_e = Vector3(-0.01 + breath * 0.014, 0.08, 0.0)
			shld_r_e = Vector3(0.0, 0.12, 0.08 + sp_pat * 0.03)
			arm_r_e = Vector3(1.54 + sp_pat * 0.12, 0.0, -0.10)
			fore_r_e = Vector3(0.32 - sp_pat * 0.16, 0.0, 0.14)
			hand_r_e = Vector3(-0.22 + sp_pat * 0.26, 0.0, -0.04)
			finger_r_e = Vector3(0.04, 0.0, 0.14)
			arm_l_e = Vector3(0.10, 0.0, 0.10)
			fore_l_e = Vector3(0.36, 0.0, -0.08)
			hand_l_e = Vector3(0.06, 0.0, 0.04)
			neck_e = Vector3(-0.02 + sin(t * 2.5) * 0.04, -0.04, 0.0)
			head_e = Vector3(-0.04 + sin(t * 2.5) * 0.07, -0.06, 0.04)
			thigh_l_e = Vector3(0.04, 0.0, 0.06)
			thigh_r_e = Vector3(-0.03, 0.0, -0.06)

		"admire_flower_night":
			# Serene evening pose admiring night-blooming Bang Vuong canopy: gentle forward lean, right hand raised softly near chest, head tilted!
			var fl_s: float = sin(t * 1.35)
			hips_off = Vector3(slow_sway * 0.010, breath * 0.004, 0.0)
			spine_e = Vector3(-0.12 + breath * 0.014, fl_s * 0.03, slow_sway * 0.015)
			chest_e = Vector3(-0.03 + breath * 0.020, 0.0, 0.0)
			arm_r_e = Vector3(0.74 + fl_s * 0.05, 0.0, -0.14)
			fore_r_e = Vector3(1.22 - fl_s * 0.06, 0.0, 0.36)
			hand_r_e = Vector3(-0.16 + fl_s * 0.08, 0.0, -0.06)
			finger_r_e = Vector3(0.06, 0.0, 0.24)
			arm_l_e = Vector3(0.18, 0.0, 0.10)
			fore_l_e = Vector3(0.68, 0.0, -0.26)
			hand_l_e = Vector3(0.06, 0.0, 0.04)
			neck_e = Vector3(-0.04, fl_s * 0.05, 0.04)
			head_e = Vector3(-0.06 + breath * 0.018, fl_s * 0.09, 0.09 + fl_s * 0.03)
			thigh_l_e = Vector3(0.04, 0.0, 0.05)
			thigh_r_e = Vector3(-0.02, 0.0, -0.05)

		# ======================================================================
		# V14.0.0 +3 DEDICATED AVIATION & MARITIME SAR POSES (0 ALLOC!)
		# ======================================================================
		"sit_pilot_stick":
			# Realistic seated cockpit pilot pose: hips lowered by seat_drop, legs extended to rudder pedals,
			# right hand gripping center control stick with micro-correction sin(t * 1.4), left hand on throttle/collective,
			# head gently scanning forward view & instrument panel!
			var stick_corr: float = sin(t * 1.4)
			var stick_lat: float = cos(t * 1.05)
			var thr_adj: float = sin(t * 0.85) * 0.035
			var st_bias: float = clampf(steer_angle, -0.45, 0.45) * 0.25
			var scan_yaw: float = sin(t * 0.62) * 0.14
			var scan_pitch: float = -0.05 + sin(t * 0.95) * 0.06
			# Seat-height-aware leg FK: thigh rests flush on seat pan, shins reach forward so the soles land on rudder pedals at rig floor Y = 0!
			var p_thigh_r: float = float(rig["thigh_r"])
			var p_sole_h: float = float(rig["foot_sole_h"])
			var p_seat_h: float = seat_height if seat_height > 0.05 else 0.46
			var p_hip_h: float = p_seat_h + p_thigh_r - p_sole_h
			var p_thigh_ang: float = 1.40
			var p_drop: float = p_hip_h - thigh_len * cos(p_thigh_ang)
			var p_cos_shin: float = p_drop / maxf(shin_len, 0.20)
			if p_cos_shin > 0.98:
				# High seat: keep shin near vertical and lower the knee instead (thigh angles down)
				p_cos_shin = 0.98
				p_thigh_ang = acos(clampf((p_hip_h - shin_len * 0.98) / maxf(thigh_len, 0.24), -0.20, 0.98))
			p_cos_shin = clampf(p_cos_shin, 0.05, 0.98)
			var p_shin_abs: float = acos(p_cos_shin)
			var p_shin_x: float = p_shin_abs - p_thigh_ang
			var p_foot_x: float = -p_shin_abs + 0.14
			hips_off = Vector3(0.0, seat_drop, 0.02)
			spine_e = Vector3(0.06 + breath * 0.010, 0.0, 0.0)
			chest_e = Vector3(-0.03 + breath * 0.014, 0.0, 0.0)
			thigh_l_e = Vector3(p_thigh_ang, 0.0, 0.09)
			thigh_r_e = Vector3(p_thigh_ang, 0.0, -0.09)
			shin_l_e = Vector3(p_shin_x, 0.0, 0.0)
			shin_r_e = Vector3(p_shin_x, 0.0, 0.0)
			foot_l_e = Vector3(p_foot_x + stick_lat * 0.03, 0.0, 0.0)
			foot_r_e = Vector3(p_foot_x - stick_lat * 0.03, 0.0, 0.0)
			arm_r_e = Vector3(0.66 + stick_corr * 0.045, 0.0, -0.10 + stick_lat * 0.03 + st_bias)
			fore_r_e = Vector3(0.96 - stick_corr * 0.035, 0.0, 0.34 + stick_lat * 0.04 + st_bias)
			hand_r_e = Vector3(0.10 + stick_corr * 0.04, 0.0, -0.08 + stick_lat * 0.03)
			finger_r_e = Vector3(0.22, 0.0, 0.86)
			arm_l_e = Vector3(0.56 + thr_adj, 0.0, 0.22)
			fore_l_e = Vector3(0.78 - thr_adj * 0.6, 0.0, -0.12)
			hand_l_e = Vector3(0.14 + thr_adj * 0.5, 0.0, 0.06)
			finger_l_e = Vector3(0.22, 0.0, -0.84)
			neck_e = Vector3(scan_pitch * 0.4, scan_yaw * 0.35, 0.0)
			head_e = Vector3(scan_pitch * 0.6 + breath * 0.010, scan_yaw * 0.65, 0.0)

		"sar_hoist_rappel":
			# Rescue swimmer suspended on helicopter hoist cable: airborne bent knees, left hand gripping harness strap near shoulder,
			# right hand waving/steadying victim gently, smooth pendulum body sway sin(t * 2.1)!
			var rsw: float = sin(t * 2.1)
			var rsw_c: float = cos(t * 2.1)
			var rwave: float = sin(t * 4.2)
			hips_off = Vector3(rsw * 0.025 * leg_ratio, 0.06 * leg_ratio + rsw_c * 0.015, 0.0)
			hips_e = Vector3(0.08 + rsw_c * 0.03, rsw * 0.06, rsw * 0.07)
			spine_e = Vector3(-0.04 + breath * 0.012, -rsw * 0.04, -rsw * 0.04)
			chest_e = Vector3(0.02 + breath * 0.016, 0.0, -rsw * 0.03)
			shld_l_e = Vector3(0.0, 0.0, -0.06)
			arm_l_e = Vector3(1.12 + rsw * 0.03, 0.0, 0.22)
			fore_l_e = Vector3(1.88, 0.0, -0.68)
			hand_l_e = Vector3(-0.14, 0.0, 0.10)
			finger_l_e = Vector3(0.24, 0.0, -0.90)
			shld_r_e = Vector3(0.0, 0.04, 0.06)
			arm_r_e = Vector3(1.48 + rwave * 0.10, 0.08, -0.46 + rwave * 0.08)
			fore_r_e = Vector3(0.76 - rwave * 0.12, 0.0, 0.26 + rwave * 0.18)
			hand_r_e = Vector3(-0.08, 0.0, rwave * 0.24)
			finger_r_e = Vector3(0.06, 0.0, 0.22)
			thigh_l_e = Vector3(0.46 + rsw * 0.05, 0.0, 0.10)
			shin_l_e = Vector3(-0.88 - rsw * 0.06, 0.0, 0.0)
			foot_l_e = Vector3(-0.28, 0.0, 0.0)
			thigh_r_e = Vector3(0.34 - rsw * 0.05, 0.0, -0.10)
			shin_r_e = Vector3(-0.72 + rsw * 0.06, 0.0, 0.0)
			foot_r_e = Vector3(-0.26, 0.0, 0.0)
			neck_e = Vector3(-0.12, rsw * 0.05, 0.0)
			head_e = Vector3(-0.18 + breath * 0.012, rsw * 0.09, -rsw * 0.04)

		"victim_tread_water":
			# Survivor floating in sea: slightly reclined buoyant posture, legs treading water rhythmically,
			# both arms raised high waving clearly for helicopter & CSB ship rescuers!
			var vbob: float = sin(t * 2.2)
			var vkick: float = sin(t * 4.4)
			var vwave_r: float = sin(t * 6.8)
			var vwave_l: float = sin(t * 6.8 + 0.65)
			var vsway: float = sin(t * 1.7)
			hips_off = Vector3(0.0, vbob * 0.055, 0.0)
			hips_e = Vector3(0.26 + vbob * 0.04, 0.0, vsway * 0.045)
			spine_e = Vector3(-0.06 + breath * 0.016, 0.0, vsway * 0.03)
			chest_e = Vector3(0.04 + breath * 0.022, vwave_r * 0.04, 0.0)
			shld_r_e = Vector3(0.0, 0.0, 0.16)
			shld_l_e = Vector3(0.0, 0.0, -0.16)
			arm_r_e = Vector3(2.54 + vwave_r * 0.14, 0.0, -0.44 + vwave_r * 0.24)
			fore_r_e = Vector3(0.32 - vwave_r * 0.10, 0.0, 0.22 + vwave_r * 0.28)
			hand_r_e = Vector3(-0.08, 0.0, vwave_r * 0.32)
			finger_r_e = Vector3(0.02, 0.0, 0.08)
			arm_l_e = Vector3(2.48 + vwave_l * 0.14, 0.0, 0.44 - vwave_l * 0.24)
			fore_l_e = Vector3(0.34 - vwave_l * 0.10, 0.0, -0.22 - vwave_l * 0.28)
			hand_l_e = Vector3(-0.08, 0.0, -vwave_l * 0.32)
			finger_l_e = Vector3(0.02, 0.0, -0.08)
			thigh_l_e = Vector3(0.42 + vkick * 0.38, 0.0, 0.10)
			shin_l_e = Vector3(-0.68 - maxf(0.0, vkick) * 0.42, 0.0, 0.0)
			foot_l_e = Vector3(-0.46, 0.0, 0.0)
			thigh_r_e = Vector3(0.42 - vkick * 0.38, 0.0, -0.10)
			shin_r_e = Vector3(-0.68 - maxf(0.0, -vkick) * 0.42, 0.0, 0.0)
			foot_r_e = Vector3(-0.46, 0.0, 0.0)
			neck_e = Vector3(0.10, sin(t * 1.1) * 0.08, 0.0)
			head_e = Vector3(0.18 + breath * 0.015, sin(t * 1.1) * 0.14, vbob * 0.04)

		_:
			# Guard Stand / Alive 5-Variant Idle + V10 Rich Micro-Idle (breathing, weight shift, hair tuck / cap adjust)!
			if active_prop_name == "rifle":
				# Modern STV-380 2-Hand Chest-Cross Guard Stance (left hip -> right shoulder, exact FK!)
				hips_off = Vector3(0.0, breath * 0.003, 0.0)
				hips_e = Vector3.ZERO
				spine_e = Vector3(breath * 0.008, 0.0, 0.0)
				chest_e = Vector3(breath * 0.012, 0.0, 0.0)
				shld_l_e = Vector3(0.0, 0.0, -breath * 0.014)
				shld_r_e = Vector3(0.0, 0.0, breath * 0.014)
				arm_r_e = Vector3(0.300, 0.0, -0.260)
				fore_r_e = Vector3(2.310, 0.0, 0.600)
				hand_r_e = Vector3.ZERO
				arm_l_e = Vector3(0.095, 0.0, 0.480)
				fore_l_e = Vector3(1.556, 0.0, -1.080)
				hand_l_e = Vector3.ZERO
				thigh_l_e = Vector3(0.02, 0.0, 0.05)
				thigh_r_e = Vector3(-0.02, 0.0, -0.05)
				head_e = Vector3(breath * 0.015, sin(t * 0.45) * 0.08, 0.0)
			elif active_prop_name == "rugged_tablet":
				# Offshore SCADA Rugged Tablet standby hold: screen angled ~40 deg toward eyes, left hand supporting!
				var tab_tap := sin(t * 2.6) * 0.03
				hips_off = Vector3(slow_sway * 0.008, breath * 0.004, 0.0)
				spine_e = Vector3(-0.04 + breath * 0.010, 0.0, slow_sway * 0.010)
				chest_e = Vector3(-0.02 + breath * 0.014, 0.0, 0.0)
				arm_r_e = Vector3(0.34, 0.0, -0.10)
				fore_r_e = Vector3(1.18 + breath * 0.02, 0.0, 0.20)
				hand_r_e = Vector3(0.08, 0.0, 0.0)
				arm_l_e = Vector3(0.36, 0.0, 0.12)
				fore_l_e = Vector3(1.22 + tab_tap, 0.0, -0.28)
				hand_l_e = Vector3(0.10 + tab_tap * 1.4, 0.0, -0.04)
				neck_e = Vector3(-0.10, 0.0, 0.0)
				head_e = Vector3(-0.16 + breath * 0.012, sin(t * 0.65) * 0.08, 0.0)
				thigh_l_e = Vector3(0.02, 0.0, 0.05)
				thigh_r_e = Vector3(-0.02, 0.0, -0.05)
			elif active_prop_name == "walkie_talkie":
				# Offshore ATEX Radio Watch standby hold: upright radio at chest with periodic check-in lift toward mouth!
				var tx_lift := clampf(sin(t * 0.52) * 2.4 - 1.3, 0.0, 1.0)
				hips_off = Vector3(slow_sway * 0.010, breath * 0.004, 0.0)
				spine_e = Vector3(-0.02 + breath * 0.010, 0.0, slow_sway * 0.012)
				chest_e = Vector3(0.01 + breath * 0.014, 0.0, 0.0)
				arm_r_e = Vector3(lerpf(0.34, 0.68, tx_lift), 0.0, lerpf(-0.10, -0.14, tx_lift))
				fore_r_e = Vector3(lerpf(1.16, 1.56, tx_lift), 0.0, lerpf(0.14, 0.42, tx_lift))
				hand_r_e = Vector3(lerpf(0.08, -0.18, tx_lift), 0.0, 0.04)
				arm_l_e = Vector3(-0.12, 0.0, 0.34)
				fore_l_e = Vector3(0.70, 0.0, -0.46)
				hand_l_e = Vector3(0.06, 0.0, -0.08)
				neck_e = Vector3(lerpf(0.0, -0.06, tx_lift), lerpf(0.0, 0.08, tx_lift), 0.0)
				head_e = Vector3(lerpf(breath * 0.015, -0.08, tx_lift), sin(t * 0.55) * 0.12, 0.0)
				thigh_l_e = Vector3(0.03, 0.0, 0.05)
				thigh_r_e = Vector3(-0.02, 0.0, -0.05)
			else:
				# 5 Varied Idle Styles driven deterministically by rig["idle_variant"] (0..4) + rich Micro-Idle!
				var ivar: int = int(rig["idle_variant"])
				if ivar < 0:
					ivar = 0
				if activity == "guard_stand":
					ivar = 0
				var wt_shift := sin(t * 0.44 + float(ivar) * 1.1)
				shld_l_e = Vector3(0.0, 0.0, -breath * 0.028)
				shld_r_e = Vector3(0.0, 0.0, breath * 0.028)
				match ivar % 5:
					0:
						# Style 0: Military Parade Rest (hands clasped cleanly behind lower back, wide proud stance!)
						hips_off = Vector3(slow_sway * 0.007 + wt_shift * 0.008, breath * 0.004, 0.0)
						spine_e = Vector3(-0.01 + breath * 0.012, 0.0, slow_sway * 0.008)
						chest_e = Vector3(0.02 + breath * 0.016, 0.0, 0.0)
						arm_l_e = Vector3(-0.62, 0.0, 0.28)
						fore_l_e = Vector3(0.74, 0.0, -1.18)
						hand_l_e = Vector3.ZERO
						arm_r_e = Vector3(-0.62, 0.0, -0.28)
						fore_r_e = Vector3(0.74, 0.0, 1.18)
						hand_r_e = Vector3.ZERO
						thigh_l_e = Vector3(0.02 * maxf(0.0, wt_shift), 0.0, 0.06)
						shin_l_e = Vector3(-0.04 * maxf(0.0, wt_shift), 0.0, 0.0)
						thigh_r_e = Vector3(0.02 * maxf(0.0, -wt_shift), 0.0, -0.06)
						shin_r_e = Vector3(-0.04 * maxf(0.0, -wt_shift), 0.0, 0.0)
						head_e = Vector3(breath * 0.015, sin(t * 0.48) * 0.12, 0.0)
					1:
						# Style 1: Crossed Arms Relaxed Watch
						hips_off = Vector3(slow_sway * 0.012 + wt_shift * 0.010, breath * 0.005, 0.0)
						hips_e = Vector3(0.0, slow_sway * 0.020, slow_sway * 0.016 + wt_shift * 0.015)
						arm_l_e = Vector3(0.40, 0.0, 0.08)
						fore_l_e = Vector3(1.70, 0.0, -1.36)
						hand_l_e = Vector3.ZERO
						arm_r_e = Vector3(0.50, 0.0, -0.08)
						fore_r_e = Vector3(1.86, 0.0, 1.36)
						hand_r_e = Vector3.ZERO
						thigh_l_e = Vector3(0.03 + maxf(0.0, wt_shift) * 0.03, 0.0, 0.04)
						shin_l_e = Vector3(-maxf(0.0, wt_shift) * 0.05, 0.0, 0.0)
						thigh_r_e = Vector3(-0.02 + maxf(0.0, -wt_shift) * 0.03, 0.0, -0.04)
						shin_r_e = Vector3(-maxf(0.0, -wt_shift) * 0.05, 0.0, 0.0)
						head_e = Vector3(breath * 0.016, sin(t * 0.52) * 0.14, slow_sway * 0.02)
					2:
						# Style 2: Hip Weight-Shift Relaxed (left hand resting comfortably on hip)
						hips_off = Vector3(0.014 + slow_sway * 0.012 + wt_shift * 0.008, breath * 0.005, 0.0)
						hips_e = Vector3(0.0, 0.03 + slow_sway * 0.025, 0.025 + slow_sway * 0.015)
						arm_l_e = Vector3(-0.14, 0.0, 0.36)
						fore_l_e = Vector3(0.74, 0.0, -0.50)
						hand_l_e = Vector3(0.06, 0.0, -0.08)
						arm_r_e = Vector3(0.06 - breath * 0.02, 0.0, -0.06)
						fore_r_e = Vector3(0.22 + breath * 0.03, 0.0, 0.0)
						thigh_l_e = Vector3(0.04, 0.0, 0.05)
						shin_l_e = Vector3(-0.05, 0.0, 0.0)
						thigh_r_e = Vector3(-0.02, 0.0, -0.03)
						head_e = Vector3(breath * 0.018, sin(t * 0.56) * 0.15, slow_sway * 0.025)
					3:
						# Style 3: Periodic Wristwatch Glance
						var wg := clampf(sin(t * 0.46) * 2.4 - 1.2, 0.0, 1.0)
						hips_off = Vector3(slow_sway * 0.010, breath * 0.005, 0.0)
						spine_e = Vector3(lerpf(0.0, -0.04, wg) + breath * 0.012, 0.0, slow_sway * 0.010)
						arm_l_e = Vector3(lerpf(0.05, 0.29, wg), 0.0, lerpf(0.05, 0.12, wg))
						fore_l_e = Vector3(lerpf(0.18, 1.825, wg), 0.0, lerpf(0.0, -0.60, wg))
						hand_l_e = Vector3(lerpf(0.05, 0.12, wg), lerpf(0.0, 0.55, wg), lerpf(0.04, 0.15, wg))
						arm_r_e = Vector3(0.05 - breath * 0.02, 0.0, -0.05)
						fore_r_e = Vector3(0.18 + breath * 0.03, 0.0, 0.0)
						neck_e = Vector3(lerpf(0.0, -0.10, wg), lerpf(0.0, -0.08, wg), 0.0)
						head_e = Vector3(lerpf(breath * 0.018, -0.18, wg), lerpf(sin(t * 0.52) * 0.12, -0.14, wg), 0.0)
					_:
						# Style 4: Hand Shading Eyes / Horizon Lookout (hat-safe outer brim hold when wearing wide/regular hat!)
						var sh := clampf(sin(t * 0.42 + 0.8) * 2.2 - 1.0, 0.0, 1.0)
						hips_off = Vector3(slow_sway * 0.010, breath * 0.005, 0.0)
						spine_e = Vector3(lerpf(0.0, 0.03, sh) + breath * 0.012, 0.0, slow_sway * 0.010)
						if bool(rig["wearing_wide_hat"]):
							arm_r_e = Vector3(lerpf(0.05, 1.32, sh), lerpf(0.0, -0.14, sh), lerpf(-0.05, -0.52, sh))
							fore_r_e = Vector3(lerpf(0.18, 1.48, sh), 0.0, lerpf(0.0, 0.28, sh))
							hand_r_e = Vector3(lerpf(0.05, -0.12, sh), 0.0, lerpf(-0.04, 0.12, sh))
							shld_r_e.z += sh * 0.04
						elif bool(rig["wearing_hat"]):
							arm_r_e = Vector3(lerpf(0.05, 1.56, sh), lerpf(0.0, 0.20, sh), lerpf(-0.05, -0.38, sh))
							fore_r_e = Vector3(lerpf(0.18, 1.66, sh), 0.0, lerpf(0.0, 0.44, sh))
							hand_r_e = Vector3(lerpf(0.05, -0.16, sh), 0.0, lerpf(-0.04, 0.14, sh))
							shld_r_e.z += sh * 0.06
						else:
							arm_r_e = Vector3(lerpf(0.05, 1.76, sh), lerpf(0.0, 0.34, sh), lerpf(-0.05, -0.32, sh))
							fore_r_e = Vector3(lerpf(0.18, 1.82, sh), 0.0, lerpf(0.0, 0.58, sh))
							hand_r_e = Vector3(lerpf(0.05, -0.18, sh), 0.0, lerpf(-0.04, 0.16, sh))
							shld_r_e.z += sh * 0.07
						arm_l_e = Vector3(0.06 + breath * 0.02, 0.0, 0.06)
						fore_l_e = Vector3(0.22 + breath * 0.02, 0.0, 0.0)
						head_e = Vector3(lerpf(breath * 0.018, 0.05, sh), sin(t * 0.55) * 0.16, 0.0)

				# Subtle periodic human micro-gestures when standing idle with empty right hand!
				if active_prop_name == "none" and not is_lod_far and activity != "guard_stand":
					if gait_style == "female" or rig_btype == "phuong_anh":
						# Gentle periodic hair tuck behind right ear (~every 18s; phase -1.2 keeps t=0 neutral!)
						var tuck := clampf(sin(t * 0.34 - 1.2) * 5.2 - 4.2, 0.0, 1.0)
						if tuck > 0.005:
							var ts := tuck * tuck * (3.0 - 2.0 * tuck)
							arm_r_e = arm_r_e.lerp(Vector3(1.26, -0.22, -0.46), ts)
							fore_r_e = fore_r_e.lerp(Vector3(1.62, 0.0, 0.28), ts)
							hand_r_e = hand_r_e.lerp(Vector3(-0.12, 0.0, 0.12), ts)
							head_e.z += ts * 0.08
							shld_r_e.z += ts * 0.05
					elif is_mil_rig and bool(rig["wearing_hat"]):
						# Crisp periodic cap brim adjustment (~every 20s)
						var cap_t := clampf(sin(t * 0.31 + 0.5) * 5.5 - 4.5, 0.0, 1.0)
						if cap_t > 0.005:
							var cs := cap_t * cap_t * (3.0 - 2.0 * cap_t)
							arm_r_e = arm_r_e.lerp(Vector3(1.78, 0.26, -0.30), cs)
							fore_r_e = fore_r_e.lerp(Vector3(1.88, 0.0, 0.54), cs)
							hand_r_e = hand_r_e.lerp(Vector3(-0.14, 0.0, 0.12), cs)
							finger_r_e = finger_r_e.lerp(Vector3(0.18, 0.0, 0.62), cs)
							shld_r_e.z += cs * 0.05

	# Natural FingerGripL/R curl for held props/weapons/helm/salute (zero alloc!)
	if is_salute_like:
		finger_r_e = Vector3(0.02, 0.0, 0.02)
	elif active_prop_name == "rifle":
		if int(rig["rifle_mode"]) != 2:
			finger_r_e = Vector3(0.22, 0.0, 0.88)
			finger_l_e = Vector3(0.20, 0.0, -0.82)
	elif active_prop_name != "none" and not bool(rig["salute_hiding_prop"]) and not is_press_shoot:
		if active_prop_name == "clipboard" or active_prop_name == "rugged_tablet" or active_prop_name == "smartphone" or active_prop_name == "book":
			finger_r_e = Vector3(0.12, 0.0, 0.48)
		else:
			finger_r_e = Vector3(0.22, 0.0, 0.84)
	if activity == "steer_wheel" or activity == "sit_pilot_stick":
		finger_l_e = Vector3(0.22, 0.0, -0.86)
		finger_r_e = Vector3(0.22, 0.0, 0.86)
	else:
		var active_offhand_str: String = rig["active_offhand_prop"]
		if active_offhand_str != "none":
			finger_l_e = Vector3(0.18, 0.0, -0.70)

	# FPS-Independent Smooth Exponential Blend + 0.25-0.38s Crossfade Window (ZERO heap allocations!)
	var act_hash: int = activity.hash()
	var prev_hash: int = int(rig["prev_act_hash"])
	var act_changed := (prev_hash != 0 and prev_hash != act_hash)
	var trans_t: float = float(rig["trans_t"])
	var eff_dt: float
	var b_a: float
	if pose_dt > 0.0:
		eff_dt = pose_dt
		if act_changed:
			trans_t = 0.34
			rig["last_anim"] = activity
		else:
			trans_t = maxf(0.0, trans_t - pose_dt)
		rig["prev_act_hash"] = act_hash
		rig["trans_t"] = trans_t
		var k_stiff: float = 10.5 if trans_t > 0.0 else (16.0 if is_bar_exercise else 13.5)
		b_a = clampf(1.0 - exp(-k_stiff * pose_dt), 0.02, 1.0)
	elif blend_alpha >= 0.99:
		eff_dt = 0.033
		rig["prev_act_hash"] = act_hash
		var prev_last_anim: String = rig["last_anim"]
		if act_changed or prev_last_anim.is_empty():
			rig["last_anim"] = activity
		rig["trans_t"] = 0.0
		b_a = 1.0
	else:
		eff_dt = clampf(blend_alpha / 12.0, 0.008, 0.25)
		if act_changed:
			trans_t = 0.34
			rig["last_anim"] = activity
		else:
			trans_t = maxf(0.0, trans_t - eff_dt)
		rig["prev_act_hash"] = act_hash
		rig["trans_t"] = trans_t
		var k_stiff: float = 10.5 if trans_t > 0.0 else (16.0 if is_bar_exercise else 13.5)
		b_a = clampf(1.0 - exp(-k_stiff * eff_dt), 0.02, 1.0)

	# Smooth Head Look-At (clamped safely to ±42° = ±0.7330 rad, split 35% Neck + 65% Head!)
	if not is_lod_far and not is_sleep_act and not is_affection_act and not is_handshake_act and activity != "pushup" and activity != "binoculars_look" and activity != "binocular_sweep" and activity != "press_camera_shoot" and not is_bar_exercise and not is_swimming_act:
		var clamped_yaw := clampf(look_yaw, -0.7330, 0.7330)
		var clamped_pitch := clampf(look_pitch, -0.52, 0.65)
		var look_a := 1.0 if b_a >= 0.99 else clampf(1.0 - exp(-8.5 * eff_dt), 0.05, 1.0)
		var sm_yaw: float = lerpf(float(rig["look_yaw_smooth"]), clamped_yaw, look_a)
		var sm_pitch: float = lerpf(float(rig["look_pitch_smooth"]), clamped_pitch, look_a)
		rig["look_yaw_smooth"] = sm_yaw
		rig["look_pitch_smooth"] = sm_pitch
		neck_e.y += sm_yaw * 0.35
		head_e.y += sm_yaw * 0.65
		if sm_pitch > 0.25:
			var sky_t := (sm_pitch - 0.25) / 0.40
			var sky_smooth := sky_t * sky_t * (3.0 - 2.0 * sky_t)
			chest_e.x += sky_smooth * 0.10
		neck_e.x += sm_pitch * 0.35
		head_e.x += sm_pitch * 0.65

	# V3.0 Wave 4: Natural shoulder-level right-arm umbrella grip pose (NEVER open while seated/sleeping/affection/volleyball/bars/weather-dash!)
	if weather_gear_str == "umbrella":
		var allow_open := (
			(not is_seated_act)
			and (not is_sleep_act)
			and (not is_affection_act)
			and (not is_handshake_act)
			and activity != "volleyball_play"
			and activity != "volleyball_dig"
			and activity != "volleyball_set"
			and activity != "kid_play_bounce"
			and activity != "pushup"
			and activity != "shelter_huddle"
			and activity != "wind_hold_hat"
			and activity != "rain_dash_cover"
			and activity != "pull_mooring_line"
			and activity != "laundry_hang"
			and activity != "elder_taichi"
			and activity != "monument_selfie"
			and activity != "crouch_sort_produce"
			and activity != "mend_fishing_net"
			and activity != "wife_tie_apron"
			and activity != "binocular_sweep"
			and activity != "press_camera_shoot"
			and activity != "yawn_stretch_tired"
			and activity != "wipe_brow_heat"
			and activity != "shoulder_pat_buddy"
			and activity != "barista"
			and activity != "sing"
			and activity != "sar_hoist_rappel"
			and not is_bar_exercise
			and not is_swimming_act
		)
		if umb_node != null and umb_node.visible != allow_open:
			umb_node.visible = allow_open
			var prop_h: Node3D = rig["prop_holder"]
			if active_prop_name == "rifle":
				prop_h.visible = (not allow_open) and (int(rig["rifle_mode"]) == 0)
			else:
				prop_h.visible = (not allow_open) and (not bool(rig["salute_hiding_prop"]))
		if allow_open and not is_salute_like:
			var u_sway := sin(t * 2.2) * 0.03
			arm_r_e = Vector3(0.44 + u_sway, 0.0, -0.10)
			fore_r_e = Vector3(1.12 - u_sway * 0.5, 0.0, 0.08)
			hand_r_e = Vector3.ZERO
			finger_r_e = Vector3(0.22, 0.0, 0.86)

	# V10.0 HairFlow & SkirtFlow Secondary Motion: v9.0.0 Global Wind (GameState.wind_dir_xz / wind_strength) + Stride Inertia!
	var active_skirt_glb: String = rig["active_skirt_glb"]
	var skirt_flow_h: Node3D = rig["skirt_flow_holder"]
	var is_glb_aodai_front: bool = (active_skirt_glb == "Gear_AoDai_PhuongAnh")
	var target_sf_pos := Vector3.ZERO
	if is_seated_act:
		if is_glb_aodai_front:
			# Front Ao Dai panel drapes gracefully over lap (independent back panel hangs straight from Hips!)
			skirt_flow_e = Vector3(0.95, 0.0, 0.0)
		else:
			# 360-deg rigid midi skirt: gentle 0.32 rad tilt + seat shift (NEVER flips +78 deg exposing underwear!)
			skirt_flow_e = Vector3(0.32, 0.0, 0.0)
			target_sf_pos = Vector3(0.0, -0.022, -0.018)
	elif is_sleep_act:
		skirt_flow_e = Vector3(0.04, 0.0, 0.0)
		hair_flow_e = Vector3(-0.08, 0.0, 0.0)
	elif not is_lod_far:
		var root_n: Node3D = rig["root"]
		var is_indoors_now: bool = bool(rig["is_indoors"]) or (root_n != null and root_n.is_inside_tree() and root_n.global_position.y < -50.0)
		var local_wx: float = 0.0
		var local_wz: float = 0.0
		var w_norm: float = 0.0
		if not is_indoors_now and not is_swimming_act and root_n != null and root_n.is_inside_tree():
			var gs: Node = _get_game_state()
			if gs != null:
				var ws_v: Variant = gs.get(PROP_WIND_STRENGTH)
				var wd_v: Variant = gs.get(PROP_WIND_DIR_XZ)
				if ws_v != null and wd_v is Vector2:
					var w_str: float = clampf(float(ws_v), 0.0, 2.4)
					w_norm = clampf((w_str - 0.05) / 1.95, 0.0, 1.0)
					var w_dir: Vector2 = wd_v as Vector2
					var r_basis: Basis = root_n.global_transform.basis
					local_wx = (r_basis.x.x * w_dir.x + r_basis.x.z * w_dir.y) * inv_scale
					local_wz = (r_basis.z.x * w_dir.x + r_basis.z.z * w_dir.y) * inv_scale
		var phase_seed: float = float(int(rig["idle_variant"])) * 1.37
		var gust_f: float = 1.0 + 0.34 * sin(t * (2.6 + w_norm * 4.4) + phase_seed) + 0.16 * sin(t * (5.2 + w_norm * 5.8))
		var hair_trail: float = stride_move_amp * (0.14 if stride_is_fast else 0.06)
		var hair_side_step: float = -stride_sin_val * 0.045 * stride_move_amp
		# HairFlow (+Z is behind back; rot_x < 0 trails hair cleanly backward, clamp rot_x <= +0.06 so hair never clips neck!)
		var target_hx: float = clampf(-maxf(0.0, local_wz) * w_norm * 0.36 * gust_f + maxf(0.0, -local_wz) * w_norm * 0.04 - hair_trail, -0.44, 0.06)
		var target_hz: float = clampf(local_wx * w_norm * 0.30 * gust_f + hair_side_step, -0.34, 0.34)
		var target_hy: float = clampf(-local_wx * w_norm * 0.14 * gust_f, -0.20, 0.20)
		var sway_a: float = 1.0 if b_a >= 0.99 else clampf(1.0 - exp(-7.5 * eff_dt), 0.04, 1.0)
		var sm_hx: float = lerpf(float(rig["hair_sway_x"]), target_hx, sway_a)
		var sm_hz: float = lerpf(float(rig["hair_sway_z"]), target_hz, sway_a)
		rig["hair_sway_x"] = sm_hx
		rig["hair_sway_z"] = sm_hz
		hair_flow_e = Vector3(sm_hx, target_hy, sm_hz)

		# SkirtFlow: Ao Dai flaps & Midi skirt flutter smoothly with world wind + walking stride!
		var target_sx: float = clampf(-local_wz * w_norm * 0.28 * gust_f - absf(stride_sin_val) * 0.08 * stride_move_amp, -0.36, 0.24)
		var target_sz: float = clampf(local_wx * w_norm * 0.24 * gust_f + stride_sin_val * 0.05 * stride_move_amp, -0.28, 0.28)
		var sm_sx: float = lerpf(float(rig["skirt_sway_x"]), target_sx, sway_a)
		var sm_sz: float = lerpf(float(rig["skirt_sway_z"]), target_sz, sway_a)
		rig["skirt_sway_x"] = sm_sx
		rig["skirt_sway_z"] = sm_sz
		skirt_flow_e = Vector3(sm_sx, 0.0, sm_sz)

	var snap_now: bool = (b_a >= 0.99) or (not bool(rig["pose_initialized"]))
	var holder_a: float = 1.0 if snap_now else b_a
	if skirt_flow_h != null and skirt_flow_h.visible:
		skirt_flow_h.position = target_sf_pos if snap_now else skirt_flow_h.position.lerp(target_sf_pos, holder_a)

	# Smoothly pitch & shift procedural HipsGearHolder (front ao_dai / vendor_apron_skirt vs 360-deg female_skirt / school_skirt)
	var hips_gh: Node3D = rig["hips_gear_holder"]
	if hips_gh != null and hips_gh.visible:
		var proc_hips_gear: String = rig["active_proc_hips_gear"]
		var is_proc_aodai: bool = (proc_hips_gear == "ao_dai_panels")
		var is_proc_apron_skirt: bool = (proc_hips_gear == "vendor_apron_skirt")
		var target_skirt_x: float
		var target_skirt_pos: Vector3
		if is_seated_act:
			if is_proc_aodai or is_proc_apron_skirt:
				target_skirt_x = 0.95
				target_skirt_pos = Vector3(0.0, -0.010, -0.020)
			else:
				target_skirt_x = 0.32
				target_skirt_pos = Vector3(0.0, -0.022, -0.018)
		elif is_proc_apron_skirt:
			var max_thigh_fwd: float = maxf(0.0, maxf(thigh_l_e.x, thigh_r_e.x))
			target_skirt_x = maxf(skirt_flow_e.x, clampf(max_thigh_fwd * 0.85, 0.0, 1.05))
			target_skirt_pos = Vector3.ZERO
		elif is_proc_aodai:
			var max_thigh_fwd_ad: float = maxf(0.0, maxf(thigh_l_e.x, thigh_r_e.x))
			target_skirt_x = maxf(skirt_flow_e.x, clampf(max_thigh_fwd_ad * 0.55, 0.0, 0.85))
			target_skirt_pos = Vector3.ZERO
		else:
			target_skirt_x = skirt_flow_e.x
			target_skirt_pos = Vector3.ZERO
		if snap_now:
			hips_gh.rotation.x = target_skirt_x
			hips_gh.rotation.z = 0.0 if is_seated_act else skirt_flow_e.z
			hips_gh.position = target_skirt_pos
		else:
			hips_gh.rotation.x = lerpf(hips_gh.rotation.x, target_skirt_x, holder_a)
			hips_gh.rotation.z = lerpf(hips_gh.rotation.z, 0.0 if is_seated_act else skirt_flow_e.z, holder_a)
			hips_gh.position = hips_gh.position.lerp(target_skirt_pos, holder_a)

	# P0-2: FK-safe scapular-humeral rhythm for ShoulderL/R (strictly excludes bar/floor/salute/bino/swim/affection & custom shoulders!)
	var shld_r_untouched: bool = (absf(shld_r_e.z) < 0.001 and absf(shld_r_e.y) < 0.001)
	var shld_l_untouched: bool = (absf(shld_l_e.z) < 0.001 and absf(shld_l_e.y) < 0.001)
	var allow_scap := (
		(not is_bar_exercise)
		and (activity != "pushup")
		and (not is_salute_like)
		and (not is_affection_act)
		and (not is_handshake_act)
		and (activity != "binoculars_look")
		and (activity != "binocular_sweep")
		and (activity != "swim_stroke")
	)
	if allow_scap:
		if shld_r_untouched and arm_r_e.x > 0.85:
			shld_r_e.z += clampf((arm_r_e.x - 0.85) * 0.14, 0.0, 0.20)
		if shld_l_untouched and arm_l_e.x > 0.85:
			shld_l_e.z -= clampf((arm_l_e.x - 0.85) * 0.14, 0.0, 0.20)
	# Subtle clavicle breathing lift applied after scapular rhythm on non-FK poses that left shoulders untouched!
	if allow_scap and not is_sleep_act:
		if shld_l_untouched:
			shld_l_e.z -= breath * 0.020
		if shld_r_untouched:
			shld_r_e.z += breath * 0.020

	# Write ALL 25 Target Bone Rotations IN-PLACE into pre-allocated pose_target[0..24] (ZERO heap allocations!)
	_set_target_quat(rest_rots, pose_target, BoneSlot.HIPS, hips_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.SPINE, spine_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.CHEST, chest_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.NECK, neck_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.HEAD, head_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.UPPER_ARM_L, arm_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.FOREARM_L, fore_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.HAND_L, hand_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.UPPER_ARM_R, arm_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.FOREARM_R, fore_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.HAND_R, hand_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.THIGH_L, thigh_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.SHIN_L, shin_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.FOOT_L, foot_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.THIGH_R, thigh_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.SHIN_R, shin_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.FOOT_R, foot_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.SHOULDER_L, shld_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.SHOULDER_R, shld_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.FINGER_GRIP_L, finger_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.FINGER_GRIP_R, finger_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.TOE_L, toe_l_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.TOE_R, toe_r_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.HAIR_FLOW, hair_flow_e)
	_set_target_quat(rest_rots, pose_target, BoneSlot.SKIRT_FLOW, skirt_flow_e)

	# Hips root position interpolation (0-alloc cached hips_pos_curr)
	var hips_idx: int = bone_ids[BoneSlot.HIPS]
	if hips_idx >= 0:
		var target_p: Vector3 = rest_positions[BoneSlot.HIPS] + hips_off
		var next_p: Vector3 = target_p if snap_now else (rig["hips_pos_curr"] as Vector3).lerp(target_p, b_a)
		rig["hips_pos_curr"] = next_p
		skel.set_bone_pose_position(hips_idx, next_p)

	# Apply 25-Bone Crossfade Slerp from pose_curr[i] -> pose_target[i] to Skeleton3D!
	if snap_now:
		rig["pose_initialized"] = true
		for bi in range(BoneSlot.COUNT):
			var idx: int = bone_ids[bi]
			if idx < 0:
				continue
			var tq: Quaternion = pose_target[bi]
			pose_curr[bi] = tq
			skel.set_bone_pose_rotation(idx, tq)
	elif is_lod_far and not act_changed and trans_t <= 0.0:
		# Distant LOD (> 45m): slerp primary silhouette bones & skip subtle toes/fingers/hair/clavicles
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.HIPS, b_a)
		if spine_e.length_squared() > 0.04:
			_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.SPINE, b_a)
		if chest_e.length_squared() > 0.04:
			_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.CHEST, b_a)
		if head_e.length_squared() > 0.04:
			_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.HEAD, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.UPPER_ARM_L, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.FOREARM_L, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.UPPER_ARM_R, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.FOREARM_R, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.THIGH_L, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.SHIN_L, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.THIGH_R, b_a)
		_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.SHIN_R, b_a)
		if is_seated_act:
			_slerp_and_apply_slot(skel, bone_ids, pose_curr, pose_target, BoneSlot.SKIRT_FLOW, b_a)
	else:
		for bi in range(BoneSlot.COUNT):
			var idx: int = bone_ids[bi]
			if idx < 0:
				continue
			var cq: Quaternion = pose_curr[bi]
			var tq: Quaternion = pose_target[bi]
			if absf(cq.dot(tq)) > 0.99999:
				continue
			var nq: Quaternion = cq.slerp(tq, b_a)
			pose_curr[bi] = nq
			skel.set_bone_pose_rotation(idx, nq)


static func _set_target_quat(
	rest_rots: Array[Quaternion],
	pose_target: Array[Quaternion],
	slot: int,
	euler: Vector3
) -> void:
	var r: Quaternion = rest_rots[slot]
	pose_target[slot] = r if euler == Vector3.ZERO else (r * Quaternion.from_euler(euler))


static func _slerp_and_apply_slot(
	skel: Skeleton3D,
	bone_ids: PackedInt32Array,
	pose_curr: Array[Quaternion],
	pose_target: Array[Quaternion],
	slot: int,
	blend_a: float
) -> void:
	var idx: int = bone_ids[slot]
	if idx < 0:
		return
	var cq: Quaternion = pose_curr[slot]
	var tq: Quaternion = pose_target[slot]
	if absf(cq.dot(tq)) > 0.99999:
		return
	var nq: Quaternion = cq.slerp(tq, blend_a)
	pose_curr[slot] = nq
	skel.set_bone_pose_rotation(idx, nq)


static func _compute_right_palm_fk(
	bone_ids: PackedInt32Array,
	rest_positions: PackedVector3Array,
	rest_rots: Array[Quaternion],
	hips_e: Vector3,
	spine_e: Vector3,
	chest_e: Vector3,
	shld_r_e: Vector3,
	arm_r_e: Vector3,
	fore_r_e: Vector3,
	hand_r_e: Vector3
) -> Vector3:
	# Zero-allocation 25-bone Forward Kinematics from Hips to right palm grip center (0, 0.065, 0) in HandR!
	var p: Vector3 = rest_positions[BoneSlot.HIPS]
	var q: Quaternion = rest_rots[BoneSlot.HIPS] * Quaternion.from_euler(hips_e)
	p += q * rest_positions[BoneSlot.SPINE]
	q = q * rest_rots[BoneSlot.SPINE] * Quaternion.from_euler(spine_e)
	p += q * rest_positions[BoneSlot.CHEST]
	q = q * rest_rots[BoneSlot.CHEST] * Quaternion.from_euler(chest_e)
	if bone_ids[BoneSlot.SHOULDER_R] >= 0:
		p += q * rest_positions[BoneSlot.SHOULDER_R]
		q = q * rest_rots[BoneSlot.SHOULDER_R] * Quaternion.from_euler(shld_r_e)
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
	var target_q: Quaternion = r if euler == Vector3.ZERO else (r * Quaternion.from_euler(euler))
	if blend_alpha >= 0.99:
		skel.set_bone_pose_rotation(idx, target_q)
	else:
		var cur_q := skel.get_bone_pose_rotation(idx)
		if absf(cur_q.dot(target_q)) > 0.99999:
			return
		skel.set_bone_pose_rotation(idx, cur_q.slerp(target_q, blend_alpha))
