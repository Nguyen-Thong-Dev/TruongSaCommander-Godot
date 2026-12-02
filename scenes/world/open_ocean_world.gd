extends Node3D
class_name OpenOceanWorld

## Wave 5 Open Ocean Archipelago & Deep Abyss World (`OpenOceanWorld.tscn`):
## Strictly Metal iOS 60 FPS (0 dynamic OmniLight3D/SpotLight3D, MultiMesh batching, distance culling):
## 1. 3 Interactive DK1/15 Soldiers stationed on DK1Platform working deck (1555, 12.0, 1315)
## 2. 3 Satellite Islands: Song Tu Tay (-720, -1650), Sinh Ton (1320, 340), Nam Yet (-1350, -280)
## 3. Shallow Coral Reef (-1275, -1515): 240 corals + 84 swimming reef fish (MultiMeshInstance3D)
## 4. 250m Deep Ocean Trench & Ancient Shipwreck (2260, -182, -2500) for SSN-189 floodlight exploration
## 5. Living Marine Wildlife: 28m Blue Whale (w/ procedural Sonar Whale Song), 3 Manta Rays,
##    6 Leaping Dolphins, and 18 Circling Seagulls (MultiMesh)!

const POS_DK1 := Vector3(1555.0, 0.0, 1315.0)
const POS_SONG_TU_TAY := Vector3(-720.0, 0.0, -1650.0)
const POS_SINH_TON := Vector3(1320.0, 0.0, 340.0)
const POS_NAM_YET := Vector3(-1350.0, 0.0, -280.0)
const POS_CORAL_REEF := Vector3(-1275.0, 0.0, -1515.0)
const POS_ABYSS_WRECK := Vector3(2260.0, -182.0, -2500.0)
const POS_WHALE_CENTER := Vector3(580.0, -4.5, 680.0)
const POS_DOLPHIN_CENTER := Vector3(340.0, 0.0, 260.0)

var _stream_zones: Array[Dictionary] = []
var _stream_timer: float = 0.0
var _anim_t: float = 0.0

# DK1/15 Garrison (3 articulated soldiers on Y = 12.02m working deck)
var _dk1_soldiers: Array[Node3D] = []

# Satellite island dynamic props (flags & Song Tu Tay lighthouse beam)
var _flags: Array[Node3D] = []
var _stt_beam_pivot: Node3D = null

# Reef Fish MultiMesh
var _reef_fish_mm: MultiMeshInstance3D = null
var _reef_fish_seeds: PackedFloat32Array = PackedFloat32Array()

# Blue Whale + Procedural Whale Song
var _whale_root: Node3D = null
var _whale_tail: Node3D = null
var _whale_spout: MeshInstance3D = null
var _whale_audio: AudioStreamPlayer = null
var _whale_song_cd: float = 6.0

# Manta Rays & Dolphins & Seagulls
var _manta_nodes: Array[Dictionary] = []
var _dolphin_nodes: Array[Dictionary] = []
var _seagulls_mm: MultiMeshInstance3D = null
var _seagull_centers: Array[Vector3] = []


class DK1Soldier extends Node3D:
	var soldier_name: String = ""
	var soldier_role: String = ""
	var gift_delivered: bool = false
	var _rig: Dictionary = {}
	var _phase: float = 0.0
	var _salute_timer: float = 0.0
	var _base_yaw: float = 0.0
	var _bubble: Label3D = null
	var _bubble_timer: float = 0.0

	func setup(s_name: String, s_role: String, world_pos: Vector3, yaw: float, palette: Dictionary, prop_id: String) -> void:
		soldier_name = s_name
		soldier_role = s_role
		name = "DK1Soldier_" + s_name.replace(" ", "_")
		global_position = world_pos
		rotation.y = yaw
		_base_yaw = yaw
		add_to_group("dk1_soldiers")
		_rig = HumanoidRigHelper.build_character_rig(self, false)
		HumanoidRigHelper.apply_appearance(_rig, palette)
		HumanoidRigHelper.set_hand_prop(_rig, prop_id)

		_bubble = Label3D.new()
		_bubble.position = Vector3(0.0, 2.08, 0.0)
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.font_size = 20
		_bubble.pixel_size = 0.0026
		_bubble.outline_size = 6
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble.width = 400.0
		_bubble.visible = false
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bubble)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_phase += delta * 2.2
		if _bubble_timer > 0.0:
			_bubble_timer -= delta
			if _bubble_timer <= 0.0 and _bubble != null:
				_bubble.visible = false
		if _salute_timer > 0.0:
			_salute_timer -= delta
			HumanoidRigHelper.apply_pose(_rig, "salute", _phase, clampf(delta * 10.0, 0.0, 1.0))
		else:
			rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(delta * 3.0, 0.0, 1.0))
			HumanoidRigHelper.apply_pose(_rig, "idle", _phase, clampf(delta * 6.0, 0.0, 1.0))

	func get_interact_world_pos() -> Vector3:
		return global_position + Vector3(0.0, 1.0, 0.0)

	func get_interact_radius() -> float:
		return 3.8

	func get_interact_prompt() -> String:
		if not gift_delivered and int(GameState.inventory.get("mainland_gifts", 0)) > 0:
			return "[E] 🎁 Thăm & Tặng Quà: %s" % soldier_name
		return "[E] 💬 Trò chuyện: %s (%s)" % [soldier_name, soldier_role]

	func interact_with_commander(player_pos: Vector3) -> String:
		var dir := player_pos - global_position
		rotation.y = atan2(-dir.x, -dir.z)
		_salute_timer = 3.8
		var line := ""
		if not gift_delivered and int(GameState.inventory.get("mainland_gifts", 0)) > 0:
			gift_delivered = true
			GameState.add_inventory("mainland_gifts", -1)
			GameState.add_morale(6.0)
			GameState.add_prestige(5.0)
			IslandCommandManager.complete_civic_task("visit_dk1")
			line = "Cảm ơn Đảo Trưởng mang quà đất liền ra tận Nhà Giàn DK1/15! Còn người còn Nhà Giàn, chúng tôi luôn vững tay súng!"
		else:
			line = "Báo cáo Đảo Trưởng! Nhà Giàn DK1/15 trực SSCĐ 24/7, sóng gió lớn đến đâu anh em vẫn kiên cường bám trụ!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [soldier_name, line]
			_bubble.visible = true
			_bubble_timer = 5.5
		return "%s (%s): \"%s\"" % [soldier_name, soldier_role, line]


func _ready() -> void:
	_build_dk1_garrison()
	_build_satellite_island("SongTuTay", POS_SONG_TU_TAY, 92.0, 62.0, true)
	_build_satellite_island("SinhTon", POS_SINH_TON, 78.0, 50.0, false)
	_build_satellite_island("NamYet", POS_NAM_YET, 86.0, 56.0, false)
	_build_coral_reef()
	_build_abyss_trench_and_wreck()
	_build_blue_whale()
	_build_manta_rays()
	_build_leaping_dolphins()
	_build_seagulls()
	_update_distance_streaming(Vector3.ZERO, true)


func _process(delta: float) -> void:
	if InteriorManager.is_inside_interior:
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt

	var cam := get_viewport().get_camera_3d()
	var ref_pos := cam.global_position if cam != null else Vector3.ZERO

	_stream_timer += dt
	if _stream_timer >= 0.65:
		_stream_timer = 0.0
		_update_distance_streaming(ref_pos, false)

	# Animate flags & Song Tu Tay Lighthouse beam
	var wind := 0.8 + GameState.wind_strength * 1.4
	for fl in _flags:
		if fl != null and fl.is_visible_in_tree():
			fl.rotation.y = sin(_anim_t * 2.9 * wind) * 0.16
	if _stt_beam_pivot != null and _stt_beam_pivot.is_visible_in_tree():
		_stt_beam_pivot.visible = GameState.lighthouse_active
		if GameState.lighthouse_active:
			_stt_beam_pivot.rotation.y += dt * 0.58

	_update_blue_whale(dt, ref_pos)
	_update_manta_rays(dt)
	_update_dolphins(dt)
	_update_reef_fish(dt)
	_update_seagulls(dt)


func _register_stream_zone(node: Node3D, center: Vector3, max_dist: float) -> void:
	_stream_zones.append({
		"node": node,
		"center": center,
		"max_d2": max_dist * max_dist,
	})


func _update_distance_streaming(ref_pos: Vector3, force: bool) -> void:
	for z in _stream_zones:
		var n := z["node"] as Node3D
		if n == null:
			continue
		var c: Vector3 = z["center"]
		var d2 := Vector2(ref_pos.x - c.x, ref_pos.z - c.z).length_squared()
		var want_vis := d2 <= float(z["max_d2"])
		if force or n.visible != want_vis:
			n.visible = want_vis


# ==============================================================================
# 1. DK1/15 LIVING GARRISON (3 ARTICULATED SOLDIERS ON WORKING DECK Y = 12.02m)
# ==============================================================================
func _build_dk1_garrison() -> void:
	var root := Node3D.new()
	root.name = "DK1_Garrison"
	add_child(root)
	_register_stream_zone(root, POS_DK1, 650.0)

	var pal_off := {
		"cache_key": "dk1_off",
		"skin": Color(0.84, 0.65, 0.50),
		"shirt": Color(0.95, 0.96, 0.98),
		"trousers": Color(0.09, 0.16, 0.28),
		"shoes": Color(0.10, 0.11, 0.13),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.92, 0.76, 0.22),
		"epaulettes": true,
		"headgear": "peaked_cap",
		"cap_color": Color(0.96, 0.97, 0.99),
	}
	var pal_sailor := {
		"cache_key": "dk1_sailor",
		"skin": Color(0.84, 0.65, 0.50),
		"shirt": Color.WHITE,
		"trousers": Color(0.10, 0.18, 0.32),
		"shoes": Color(0.10, 0.11, 0.13),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.16, 0.38, 0.66),
		"short_sleeve": true,
		"pattern": "sailor_stripe",
		"headgear": "field_cap",
		"cap_color": Color(0.95, 0.96, 0.98),
	}

	var specs := [
		["Đại úy Lê Văn Hùng", "Chỉ huy trưởng DK1/15", Vector3(1552.0, 12.02, 1321.5), 0.1, pal_off, "clipboard"],
		["Thượng úy Nguyễn Minh Quân", "Sĩ quan Radar DK1/15", Vector3(1562.2, 12.02, 1314.5), -1.5, pal_sailor, "clipboard"],
		["Trung sĩ Trần Văn Nam", "Chiến sĩ Cảnh giới DK1", Vector3(1557.2, 12.02, 1322.0), -0.35, pal_sailor, "rifle"],
	]
	for sp in specs:
		var s := DK1Soldier.new()
		root.add_child(s)
		s.setup(sp[0], sp[1], sp[2], sp[3], sp[4], sp[5])
		_dk1_soldiers.append(s)


# ==============================================================================
# 2. 3 SATELLITE ISLANDS: SONG TU TAY, SINH TON, NAM YET
# ==============================================================================
func _build_satellite_island(island_name: String, center: Vector3, rx: float, rz: float, has_lighthouse: bool) -> void:
	var root := Node3D.new()
	root.name = "Island_" + island_name
	root.position = center
	add_child(root)
	_register_stream_zone(root, center, 4200.0)

	# 1. Turquoise shallow reef halo just below sea level (Y = -0.35m)
	var m_reef := StandardMaterial3D.new()
	m_reef.albedo_color = Color(0.14, 0.68, 0.68, 0.62)
	m_reef.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_reef.roughness = 0.6
	var reef_cyl := CylinderMesh.new()
	reef_cyl.top_radius = rx * 1.42
	reef_cyl.bottom_radius = rx * 1.55
	reef_cyl.height = 0.6
	reef_cyl.radial_segments = 24
	reef_cyl.material = m_reef
	var reef_mi := MeshInstance3D.new()
	reef_mi.mesh = reef_cyl
	reef_mi.scale = Vector3(1.0, 1.0, rz / rx)
	reef_mi.position = Vector3(0.0, -0.45, 0.0)
	reef_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(reef_mi)

	# 2. Coral Sand Beach & Elevated Grass Core (non-uniform visual oval + uniform BoxShape3D collider for Jolt Physics!)
	var m_sand := WorldBuilderUtils.get_mat("sand_beach")
	var m_grass := WorldBuilderUtils.get_mat("crop_green")
	var sand_cyl := WorldBuilderUtils.add_cylinder(root, Vector3(0.0, 0.75, 0.0), rx * 0.96, rx * 1.12, 3.2, m_sand, false, false, 20)
	sand_cyl.scale = Vector3(1.0, 1.0, rz / rx)
	var grass_cyl := WorldBuilderUtils.add_cylinder(root, Vector3(0.0, 2.38, 0.0), rx * 0.76, rx * 0.82, 0.48, m_grass, false, false, 18)
	grass_cyl.scale = Vector3(1.0, 1.0, rz / rx)
	# Walkable Jolt-friendly uniform collider deck at Y = 2.62m
	var deck_body := StaticBody3D.new()
	deck_body.position = Vector3(0.0, 1.31, 0.0)
	var deck_col := CollisionShape3D.new()
	var deck_box := BoxShape3D.new()
	deck_box.size = Vector3(rx * 1.65, 2.62, rz * 1.65)
	deck_col.shape = deck_box
	deck_body.add_child(deck_col)
	root.add_child(deck_body)

	# 3. Island Naval Headquarters, Pier & Sovereignty Flagpole
	var m_cream := WorldBuilderUtils.get_mat("wall_cream")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("flag_red")
	var m_gold := WorldBuilderUtils.get_mat("gold_star")

	WorldBuilderUtils.add_box(root, Vector3(0.0, 5.2, -6.0), Vector3(18.0, 5.4, 12.0), m_cream, true, false)
	WorldBuilderUtils.add_box(root, Vector3(0.0, 8.3, -6.0), Vector3(20.0, 1.0, 14.0), m_roof, false, false)
	WorldBuilderUtils.add_box(root, Vector3(0.0, 2.6, rz * 0.82), Vector3(10.0, 1.8, 22.0), m_conc, true, false)

	# Sovereignty Stele & Flagpole
	WorldBuilderUtils.add_box(root, Vector3(-12.0, 5.2, 8.0), Vector3(2.2, 5.4, 2.2), m_white, true, false)
	WorldBuilderUtils.add_cylinder(root, Vector3(10.0, 10.5, 8.0), 0.14, 0.22, 16.0, m_white, false, false, 8)
	var flag_piv := Node3D.new()
	flag_piv.position = Vector3(10.0, 17.5, 8.0)
	root.add_child(flag_piv)
	WorldBuilderUtils.add_box(flag_piv, Vector3(2.2, 0.0, 0.0), Vector3(4.4, 2.8, 0.08), m_red, false, false)
	WorldBuilderUtils.add_box(flag_piv, Vector3(2.2, 0.0, 0.06), Vector3(0.95, 0.95, 0.06), m_gold, false, false)
	_flags.append(flag_piv)

	# 4. Song Tu Tay 36m White-Red Lighthouse + Night Rotating Volumetric Beam (0 dynamic lights!)
	if has_lighthouse:
		WorldBuilderUtils.add_cylinder(root, Vector3(24.0, 18.5, -14.0), 2.2, 3.6, 33.0, m_white, true, false, 14)
		WorldBuilderUtils.add_cylinder(root, Vector3(24.0, 14.0, -14.0), 2.9, 3.2, 6.0, m_roof, false, false, 14)
		WorldBuilderUtils.add_cylinder(root, Vector3(24.0, 26.0, -14.0), 2.4, 2.6, 5.5, m_roof, false, false, 14)
		var lantern := WorldBuilderUtils.get_mat("beacon_white")
		WorldBuilderUtils.add_cylinder(root, Vector3(24.0, 36.2, -14.0), 1.9, 1.9, 3.2, lantern, false, false, 12)
		WorldBuilderUtils.add_cylinder(root, Vector3(24.0, 39.2, -14.0), 0.2, 2.4, 2.8, m_roof, false, false, 12)

		_stt_beam_pivot = Node3D.new()
		_stt_beam_pivot.position = Vector3(24.0, 36.2, -14.0)
		root.add_child(_stt_beam_pivot)
		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color(1.0, 0.94, 0.72, 0.22)
		b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var b_cone := CylinderMesh.new()
		b_cone.top_radius = 0.8
		b_cone.bottom_radius = 12.0
		b_cone.height = 140.0
		b_cone.radial_segments = 10
		b_cone.material = b_mat
		var b_mi := MeshInstance3D.new()
		b_mi.mesh = b_cone
		b_mi.position = Vector3(0.0, -4.0, -70.0)
		b_mi.rotation.x = PI * 0.5
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stt_beam_pivot.add_child(b_mi)

	# 5. Batched MultiMesh Tropical Trees (2 draw calls for 34 trees!)
	var trunk_xforms: Array[Transform3D] = []
	var crown_xforms: Array[Transform3D] = []
	for ti in range(34):
		var ang := float(ti) * 2.39996 # Golden angle distribution
		var rr := 0.28 + 0.44 * sqrt(float(ti) / 34.0)
		var tx := cos(ang) * rx * rr
		var tz := sin(ang) * rz * rr
		if absf(tx) < 15.0 and absf(tz + 4.0) < 14.0:
			continue
		if has_lighthouse and Vector2(tx - 24.0, tz + 14.0).length() < 9.0:
			continue
		var h := 4.8 + float(ti % 4) * 1.1
		trunk_xforms.append(Transform3D(Basis().scaled(Vector3(1.0, h / 5.0, 1.0)), Vector3(tx, 2.6 + h * 0.5, tz)))
		var cr := 2.4 + float(ti % 3) * 0.55
		crown_xforms.append(Transform3D(Basis().scaled(Vector3(cr, cr * 0.72, cr)), Vector3(tx, 2.6 + h + 0.6, tz)))

	var trunk_m := CylinderMesh.new()
	trunk_m.top_radius = 0.20
	trunk_m.bottom_radius = 0.34
	trunk_m.height = 5.0
	trunk_m.radial_segments = 6
	trunk_m.material = WorldBuilderUtils.get_mat("wood")
	WorldBuilderUtils.create_multimesh(root, "TreeTrunks", trunk_m, trunk_xforms, false, 2400.0)

	var crown_m := SphereMesh.new()
	crown_m.radius = 1.0
	crown_m.height = 1.8
	crown_m.radial_segments = 8
	crown_m.rings = 5
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color(0.14, 0.44, 0.16)
	c_mat.roughness = 0.86
	crown_m.material = c_mat
	WorldBuilderUtils.create_multimesh(root, "TreeCrowns", crown_m, crown_xforms, false, 2400.0)


# ==============================================================================
# 3. SHALLOW CORAL REEF (-1275, -1515): 240 CORALS + 84 SWIMMING REEF FISH
# ==============================================================================
func _build_coral_reef() -> void:
	var root := Node3D.new()
	root.name = "ShallowCoralReef"
	root.position = POS_CORAL_REEF
	add_child(root)
	_register_stream_zone(root, POS_CORAL_REEF, 1500.0)

	# Luminous shallow turquoise coral sand bed (visible right through Gerstner ocean!)
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color(0.28, 0.78, 0.72)
	bed_mat.roughness = 0.85
	bed_mat.emission_enabled = true
	bed_mat.emission = Color(0.10, 0.46, 0.48)
	bed_mat.emission_energy_multiplier = 0.45
	var bed_mesh := CylinderMesh.new()
	bed_mesh.top_radius = 74.0
	bed_mesh.bottom_radius = 96.0
	bed_mesh.height = 3.2
	bed_mesh.radial_segments = 24
	bed_mesh.material = bed_mat
	var bed_mi := MeshInstance3D.new()
	bed_mi.mesh = bed_mesh
	bed_mi.position = Vector3(0.0, -5.8, 0.0)
	bed_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed_mi)

	# 240 Vibrant Corals batched in 2 MultiMeshInstance3D (with per-instance vivid colors!)
	var coral_colors := [
		Color(0.96, 0.34, 0.56), Color(0.98, 0.56, 0.18),
		Color(0.22, 0.88, 0.78), Color(0.95, 0.84, 0.22),
		Color(0.68, 0.32, 0.92),
	]
	var brain_mesh := SphereMesh.new()
	brain_mesh.radius = 1.0
	brain_mesh.height = 1.4
	brain_mesh.radial_segments = 8
	brain_mesh.rings = 5
	var coral_mat := StandardMaterial3D.new()
	coral_mat.vertex_color_use_as_albedo = true
	coral_mat.roughness = 0.65
	brain_mesh.material = coral_mat

	var brain_mm := MultiMesh.new()
	brain_mm.transform_format = MultiMesh.TRANSFORM_3D
	brain_mm.use_colors = true
	brain_mm.mesh = brain_mesh
	brain_mm.instance_count = 140
	for i in range(140):
		var a := float(i) * 2.39996
		var r := 6.0 + 58.0 * sqrt(float(i) / 140.0)
		var s := 0.85 + float(i % 5) * 0.42
		brain_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s * 0.7, s)), Vector3(cos(a) * r, -4.2 + float(i % 3) * 0.35, sin(a) * r)))
		brain_mm.set_instance_color(i, coral_colors[i % coral_colors.size()])
	var brain_mmi := MultiMeshInstance3D.new()
	brain_mmi.name = "BrainCoralsMM"
	brain_mmi.multimesh = brain_mm
	brain_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(brain_mmi)

	var stag_mesh := CylinderMesh.new()
	stag_mesh.top_radius = 0.55
	stag_mesh.bottom_radius = 0.18
	stag_mesh.height = 2.4
	stag_mesh.radial_segments = 6
	stag_mesh.material = coral_mat

	var stag_mm := MultiMesh.new()
	stag_mm.transform_format = MultiMesh.TRANSFORM_3D
	stag_mm.use_colors = true
	stag_mm.mesh = stag_mesh
	stag_mm.instance_count = 100
	for i in range(100):
		var a := float(i + 20) * 2.39996
		var r := 8.0 + 52.0 * sqrt(float(i) / 100.0)
		var tilt := Basis(Vector3.RIGHT, (float(i % 7) - 3.0) * 0.12) * Basis(Vector3.UP, a)
		stag_mm.set_instance_transform(i, Transform3D(tilt, Vector3(cos(a) * r, -3.5, sin(a) * r)))
		stag_mm.set_instance_color(i, coral_colors[(i + 2) % coral_colors.size()])
	var stag_mmi := MultiMeshInstance3D.new()
	stag_mmi.name = "StaghornCoralsMM"
	stag_mmi.multimesh = stag_mm
	stag_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stag_mmi)

	# 84 Colorful Reef Fish in 1 MultiMeshInstance3D!
	var fish_mesh := BoxMesh.new()
	fish_mesh.size = Vector3(0.18, 0.24, 0.62)
	var fish_mat := StandardMaterial3D.new()
	fish_mat.vertex_color_use_as_albedo = true
	fish_mat.roughness = 0.35
	fish_mat.emission_enabled = true
	fish_mat.emission = Color(0.95, 0.72, 0.20)
	fish_mat.emission_energy_multiplier = 0.35
	fish_mesh.material = fish_mat

	var fmm := MultiMesh.new()
	fmm.transform_format = MultiMesh.TRANSFORM_3D
	fmm.use_colors = true
	fmm.mesh = fish_mesh
	fmm.instance_count = 84
	_reef_fish_seeds.resize(84)
	var f_cols := [Color(1.0, 0.85, 0.14), Color(0.18, 0.82, 1.0), Color(1.0, 0.45, 0.16)]
	for i in range(84):
		_reef_fish_seeds[i] = float(i) * 0.73
		fmm.set_instance_color(i, f_cols[i % f_cols.size()])

	_reef_fish_mm = MultiMeshInstance3D.new()
	_reef_fish_mm.name = "ReefFishSchoolMM"
	_reef_fish_mm.multimesh = fmm
	_reef_fish_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_reef_fish_mm)


func _update_reef_fish(_dt: float) -> void:
	if _reef_fish_mm == null or not _reef_fish_mm.is_visible_in_tree():
		return
	var mm := _reef_fish_mm.multimesh
	for i in range(_reef_fish_seeds.size()):
		var sd := _reef_fish_seeds[i]
		var orbit_r := 10.0 + float(i % 7) * 5.2
		var ang := _anim_t * (0.28 + float(i % 4) * 0.05) + sd
		var px := cos(ang) * orbit_r
		var pz := sin(ang) * orbit_r
		var py := -2.6 + sin(_anim_t * 1.4 + sd) * 0.75
		var yaw := -ang
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), Vector3(px, py, pz)))


# ==============================================================================
# 4. 250M DEEP OCEAN TRENCH & ANCIENT SHIPWRECK (2260, -182, -2500)
# ==============================================================================
func _build_abyss_trench_and_wreck() -> void:
	var root := Node3D.new()
	root.name = "AbyssalTrenchAndWreck"
	root.position = POS_ABYSS_WRECK
	add_child(root)
	_register_stream_zone(root, POS_ABYSS_WRECK, 1750.0)

	var m_rock := StandardMaterial3D.new()
	m_rock.albedo_color = Color(0.11, 0.13, 0.16)
	m_rock.roughness = 0.94

	# Rocky abyssal shelf at Y = 0 (world -182m) + canyon walls dropping down to -68m (world -250m)
	WorldBuilderUtils.add_box(root, Vector3(0.0, -2.5, 0.0), Vector3(88.0, 5.0, 66.0), m_rock, true, false)
	WorldBuilderUtils.add_box(root, Vector3(0.0, -68.0, 0.0), Vector3(260.0, 6.0, 260.0), m_rock, false, false)
	WorldBuilderUtils.add_box(root, Vector3(-72.0, -24.0, 0.0), Vector3(36.0, 92.0, 180.0), m_rock, false, false)
	WorldBuilderUtils.add_box(root, Vector3( 78.0, -24.0, 0.0), Vector3(36.0, 92.0, 180.0), m_rock, false, false)

	# Ancient Shipwreck (tilted 24 deg on the -182m rocky ledge!)
	var wreck := Node3D.new()
	wreck.name = "AncientShipwreck"
	wreck.position = Vector3(0.0, 1.4, 0.0)
	wreck.rotation = Vector3(0.08, 0.42, 0.36)
	root.add_child(wreck)

	var m_hull := StandardMaterial3D.new()
	m_hull.albedo_color = Color(0.28, 0.21, 0.15)
	m_hull.roughness = 0.90
	var m_brass := StandardMaterial3D.new()
	m_brass.albedo_color = Color(0.84, 0.68, 0.26)
	m_brass.metallic = 0.72
	m_brass.roughness = 0.38
	var m_bio := StandardMaterial3D.new()
	m_bio.albedo_color = Color(0.22, 0.94, 0.98)
	m_bio.emission_enabled = true
	m_bio.emission = Color(0.18, 0.88, 0.98)
	m_bio.emission_energy_multiplier = 2.6

	# Wooden galleon/merchant hull silhouette (~36m long!)
	WorldBuilderUtils.add_box(wreck, Vector3(0.0, 2.2, 0.0), Vector3(8.5, 4.4, 28.0), m_hull, true, false)
	WorldBuilderUtils.add_box(wreck, Vector3(0.0, 4.6, 10.5), Vector3(7.6, 3.2, 8.2), m_hull, false, false) # Stern castle
	WorldBuilderUtils.add_cylinder(wreck, Vector3(0.0, 2.4, -17.5), 0.3, 4.2, 8.5, m_hull, false, false, 8) # Pointed bow
	var bow_m := wreck.get_child(wreck.get_child_count() - 1) as Node3D
	bow_m.rotation.x = -PI * 0.5
	# Broken main mast + yardarm
	WorldBuilderUtils.add_cylinder(wreck, Vector3(0.0, 10.5, -2.0), 0.32, 0.46, 15.0, m_hull, false, false, 8)
	WorldBuilderUtils.add_cylinder(wreck, Vector3(0.0, 13.5, -2.0), 0.20, 0.20, 11.5, m_hull, false, false, 8)
	var yard := wreck.get_child(wreck.get_child_count() - 1) as Node3D
	yard.rotation.z = PI * 0.42
	# Brass treasure chests & bioluminescent deep-sea corals around wreck (0 dynamic lights!)
	WorldBuilderUtils.add_box(wreck, Vector3(1.6, 4.9, 1.5), Vector3(1.8, 1.2, 1.2), m_brass, false, false)
	WorldBuilderUtils.add_box(wreck, Vector3(-1.8, 4.9, -1.2), Vector3(1.6, 1.1, 1.1), m_brass, false, false)
	for vi in range(8):
		var va := float(vi) * TAU / 8.0
		WorldBuilderUtils.add_cylinder(root, Vector3(cos(va) * 19.0, 0.8, sin(va) * 19.0), 0.45, 0.9, 2.2, m_bio, false, false, 8)


# ==============================================================================
# 5. MARINE WILDLIFE: BLUE WHALE (+ SONAR SONG), MANTA RAYS, DOLPHINS, SEAGULLS
# ==============================================================================
func _build_blue_whale() -> void:
	_whale_root = Node3D.new()
	_whale_root.name = "BlueWhale"
	_whale_root.position = POS_WHALE_CENTER
	add_child(_whale_root)

	var m_whale := StandardMaterial3D.new()
	m_whale.albedo_color = Color(0.14, 0.30, 0.46)
	m_whale.roughness = 0.36
	var m_belly := StandardMaterial3D.new()
	m_belly.albedo_color = Color(0.66, 0.78, 0.86)
	m_belly.roughness = 0.48

	# Sleek 28m Blue Whale body (bow points -Z)
	var torso := WorldBuilderUtils.add_cylinder(_whale_root, Vector3(0.0, 0.0, 0.0), 2.1, 2.6, 16.0, m_whale, false, false, 12)
	torso.rotation.x = PI * 0.5
	var head := WorldBuilderUtils.add_cylinder(_whale_root, Vector3(0.0, -0.2, -11.5), 0.85, 2.1, 7.5, m_whale, false, false, 10)
	head.rotation.x = PI * 0.5
	WorldBuilderUtils.add_box(_whale_root, Vector3(0.0, -1.4, -2.0), Vector3(3.4, 1.0, 14.0), m_belly, false, false)
	# Pectoral fins
	WorldBuilderUtils.add_box(_whale_root, Vector3(-3.8, -0.8, -3.5), Vector3(4.6, 0.35, 1.9), m_whale, false, false)
	WorldBuilderUtils.add_box(_whale_root, Vector3( 3.8, -0.8, -3.5), Vector3(4.6, 0.35, 1.9), m_whale, false, false)

	# Articulated tail stock & fluke
	_whale_tail = Node3D.new()
	_whale_tail.position = Vector3(0.0, 0.0, 8.0)
	_whale_root.add_child(_whale_tail)
	var stock := WorldBuilderUtils.add_cylinder(_whale_tail, Vector3(0.0, 0.0, 4.2), 1.8, 0.55, 8.4, m_whale, false, false, 10)
	stock.rotation.x = PI * 0.5
	WorldBuilderUtils.add_box(_whale_tail, Vector3(0.0, 0.0, 8.4), Vector3(7.2, 0.28, 2.4), m_whale, false, false)

	# Surfacing blowhole mist spout
	var sp_mat := StandardMaterial3D.new()
	sp_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.52)
	sp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_whale_spout = WorldBuilderUtils.add_cylinder(_whale_root, Vector3(0.0, 5.2, -7.8), 1.5, 0.25, 8.2, sp_mat, false, false, 10)
	_whale_spout.visible = false

	# Procedural Blue Whale Song AudioStreamPlayer
	_whale_audio = AudioStreamPlayer.new()
	_whale_audio.name = "WhaleSongPlayer"
	_whale_audio.stream = _build_whale_song_wav()
	add_child(_whale_audio)


func _update_blue_whale(dt: float, ref_pos: Vector3) -> void:
	if _whale_root == null:
		return
	var orbit_ang := _anim_t * 0.042
	var wx := POS_WHALE_CENTER.x + cos(orbit_ang) * 185.0
	var wz := POS_WHALE_CENTER.z + sin(orbit_ang) * 145.0
	# Periodic breaching / surfacing cycle every ~28s
	var surf_wave := sin(_anim_t * 0.22)
	var wy := lerpf(-9.5, -0.4, clampf(surf_wave * 0.5 + 0.5, 0.0, 1.0))
	var yaw := atan2(sin(orbit_ang) * 185.0, -cos(orbit_ang) * 145.0)

	_whale_root.position = Vector3(wx, wy, wz)
	_whale_root.rotation = Vector3(cos(_anim_t * 0.22) * 0.14, yaw, 0.0)
	if _whale_tail != null:
		_whale_tail.rotation.x = sin(_anim_t * 1.65) * 0.28
	if _whale_spout != null:
		_whale_spout.visible = wy > -1.8
	GameState.whale_world_pos = _whale_root.global_position

	# Play haunting Whale Song when player/SSN-189 is within 420m!
	_whale_song_cd = maxf(0.0, _whale_song_cd - dt)
	if _whale_song_cd <= 0.0 and ref_pos.distance_to(_whale_root.global_position) < 420.0:
		_whale_song_cd = 18.0
		if _whale_audio != null and not _whale_audio.playing:
			_whale_audio.play()


func _build_manta_rays() -> void:
	var root := Node3D.new()
	root.name = "MantaRays"
	add_child(root)
	_register_stream_zone(root, POS_CORAL_REEF, 1200.0)

	var m_manta := StandardMaterial3D.new()
	m_manta.albedo_color = Color(0.10, 0.14, 0.22)
	m_manta.roughness = 0.38

	for i in range(3):
		var m := Node3D.new()
		root.add_child(m)
		WorldBuilderUtils.add_box(m, Vector3.ZERO, Vector3(1.6, 0.22, 2.4), m_manta, false, false)
		WorldBuilderUtils.add_cylinder(m, Vector3(0.0, 0.0, 2.4), 0.04, 0.08, 3.0, m_manta, false, false, 6)
		var tail_mi := m.get_child(m.get_child_count() - 1) as Node3D
		tail_mi.rotation.x = PI * 0.5
		var wl := Node3D.new()
		wl.position = Vector3(-0.7, 0.0, 0.0)
		m.add_child(wl)
		WorldBuilderUtils.add_box(wl, Vector3(-1.3, 0.0, 0.1), Vector3(2.6, 0.12, 1.8), m_manta, false, false)
		var wr := Node3D.new()
		wr.position = Vector3(0.7, 0.0, 0.0)
		m.add_child(wr)
		WorldBuilderUtils.add_box(wr, Vector3( 1.3, 0.0, 0.1), Vector3(2.6, 0.12, 1.8), m_manta, false, false)
		_manta_nodes.append({"root": m, "wl": wl, "wr": wr, "phase": float(i) * 2.1, "radius": 26.0 + float(i) * 14.0})


func _update_manta_rays(_dt: float) -> void:
	for entry in _manta_nodes:
		var m := entry["root"] as Node3D
		if not m.is_visible_in_tree():
			continue
		var ph: float = entry["phase"]
		var r: float = entry["radius"]
		var ang := _anim_t * 0.18 + ph
		m.position = POS_CORAL_REEF + Vector3(cos(ang) * r, -3.2 + sin(_anim_t * 0.6 + ph) * 0.6, sin(ang) * r)
		m.rotation.y = -ang
		var flap := sin(_anim_t * 2.4 + ph) * 0.34
		(entry["wl"] as Node3D).rotation.z = -flap
		(entry["wr"] as Node3D).rotation.z = flap


func _build_leaping_dolphins() -> void:
	var root := Node3D.new()
	root.name = "LeapingDolphins"
	add_child(root)
	_register_stream_zone(root, POS_DOLPHIN_CENTER, 1200.0)

	var m_dol := StandardMaterial3D.new()
	m_dol.albedo_color = Color(0.32, 0.46, 0.58)
	m_dol.roughness = 0.28

	for i in range(6):
		var d := Node3D.new()
		root.add_child(d)
		var body := WorldBuilderUtils.add_cylinder(d, Vector3.ZERO, 0.22, 0.28, 2.4, m_dol, false, false, 8)
		body.rotation.x = PI * 0.5
		WorldBuilderUtils.add_box(d, Vector3(0.0, 0.32, 0.1), Vector3(0.08, 0.45, 0.38), m_dol, false, false)
		WorldBuilderUtils.add_box(d, Vector3(0.0, 0.0, 1.35), Vector3(0.85, 0.08, 0.36), m_dol, false, false)
		_dolphin_nodes.append({"root": d, "phase": float(i) * 1.05, "radius": 34.0 + float(i % 3) * 9.0})


func _update_dolphins(_dt: float) -> void:
	for entry in _dolphin_nodes:
		var d := entry["root"] as Node3D
		if not d.is_visible_in_tree():
			continue
		var ph: float = entry["phase"]
		var r: float = entry["radius"]
		var ang := _anim_t * 0.34 + ph * 0.35
		var leap_u := fposmod(_anim_t * 0.42 + ph, 1.0)
		var y_arc := -1.2 + maxf(0.0, sin(leap_u * PI * 2.0)) * 3.6
		var pitch := cos(leap_u * PI * 2.0) * 0.55 if y_arc > -0.6 else 0.0
		d.position = POS_DOLPHIN_CENTER + Vector3(cos(ang) * r, y_arc, sin(ang) * r)
		d.rotation = Vector3(pitch, -ang, 0.0)


func _build_seagulls() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Crisp V-wing seagull silhouette (6 triangles!)
	var pts := [
		Vector3(0.0, 0.0, -0.35), Vector3(-0.75, 0.14, 0.10), Vector3(0.0, 0.0, 0.28),
		Vector3(0.0, 0.0, -0.35), Vector3(0.0, 0.0, 0.28), Vector3(0.75, 0.14, 0.10),
	]
	for p in pts:
		st.add_vertex(p)
	st.generate_normals()
	var g_mesh := st.commit()
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.96, 0.97, 0.99)
	g_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	g_mat.roughness = 0.72
	g_mesh.surface_set_material(0, g_mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = g_mesh
	mm.instance_count = 18
	_seagull_centers = [
		Vector3(-175.0, 26.0, -110.0), # Fishing Lock
		Vector3(45.0, 32.0, -40.0),    # Naval Pier
		Vector3(0.0, 36.0, -155.0),    # Plaza
	]
	_seagulls_mm = MultiMeshInstance3D.new()
	_seagulls_mm.name = "SeagullsMM"
	_seagulls_mm.multimesh = mm
	_seagulls_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_seagulls_mm)


func _update_seagulls(_dt: float) -> void:
	if _seagulls_mm == null:
		return
	var mm := _seagulls_mm.multimesh
	for i in range(18):
		var c := _seagull_centers[i % _seagull_centers.size()]
		var r := 28.0 + float(i % 6) * 9.5
		var ang := _anim_t * (0.24 + float(i % 3) * 0.04) + float(i) * 1.12
		var pos := c + Vector3(cos(ang) * r, sin(_anim_t * 0.9 + float(i)) * 3.5, sin(ang) * r)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -ang) * Basis(Vector3.FORWARD, -0.22), pos))


static func _build_whale_song_wav() -> AudioStreamWAV:
	var rate := 16000
	var dur := 3.2
	var count := int(rate * dur)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(rate)
		var u := t / dur
		var env := sin(u * PI) * (0.65 + 0.35 * sin(u * TAU * 2.0))
		var freq := 135.0 + 62.0 * sin(u * PI * 1.4) - 40.0 * u
		phase += (TAU * freq) / float(rate)
		var sig := (sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.10) * env * 0.34
		var sample := int(clampf(sig, -1.0, 1.0) * 32767.0)
		bytes[i * 2] = sample & 0xFF
		bytes[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav
