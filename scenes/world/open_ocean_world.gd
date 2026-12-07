extends Node3D
class_name OpenOceanWorld

## V7.1.0 Wave 2 Open Ocean Archipelago & Deep Abyss World (`OpenOceanWorld.tscn`):
## Strictly Metal iOS 30/60 FPS (0 dynamic OmniLight3D/SpotLight3D, MultiMesh batching, distance culling):
## 1. Legacy DK1/15 Garrison hook (Wave 6: DK1Platform now owns all 5 living DK1/15 soldiers in "dk1_soldiers")
## 2. 6 Offshore Islands:
##    - 3 Satellite Islands: Song Tu Tay (-720, -1650), Sinh Ton (1320, 340), Nam Yet (-1350, -280)
##    - 3 Outer/Training Islands: Dao Da Lon (2850, -2450), Dao Da Tay (-2950, 1450), Dao An Bang (3250, 2150)
## 3. Shallow Coral Reef (-1275, -1515): 240 corals + 84 swimming reef fish (MultiMeshInstance3D)
## 4. 250m Deep Ocean Trench & Ancient Shipwreck (2260, -182, -2500) for SSN-189 floodlight exploration
## 5. Living Marine Wildlife: 28m Blue Whale (w/ procedural Sonar Whale Song), 3 Manta Rays,
##    6 Leaping Dolphins, and 18 Circling Seagulls (MultiMesh)!

const POS_DK1 := Vector3(1555.0, 0.0, 1315.0)
const POS_SONG_TU_TAY := Vector3(-720.0, 0.0, -1650.0)
const POS_SINH_TON := Vector3(1320.0, 0.0, 340.0)
const POS_NAM_YET := Vector3(-1350.0, 0.0, -280.0)
const POS_DA_LON := Vector3(2850.0, 0.0, -2450.0)
const POS_DA_TAY := Vector3(-2950.0, 0.0, 1450.0)
const POS_AN_BANG := Vector3(3250.0, 0.0, 2150.0)
const POS_CORAL_REEF := Vector3(-1275.0, 0.0, -1515.0)
const POS_ABYSS_WRECK := Vector3(2260.0, -182.0, -2500.0)
const POS_WHALE_CENTER := Vector3(580.0, -4.5, 680.0)
const POS_DOLPHIN_CENTER := Vector3(340.0, 0.0, 260.0)

var _stream_zones: Array[Dictionary] = []
var _stream_timer: float = 0.0
var _anim_t: float = 0.0

# Legacy DK1/15 Garrison array (empty in Wave 6 — DK1Platform now owns all 5 living DK1/15 soldiers)
var _dk1_soldiers: Array[Node3D] = []

# Offshore island dynamic props (flags, foliage wind materials & Song Tu Tay / An Bang lighthouse beams)
var _flags: Array[Node3D] = []
var _stt_beam_pivot: Node3D = null
var _an_bang_beam_pivot: Node3D = null
var _sat_bang_vuong_mat: ShaderMaterial = null
var _sat_palm_mat: ShaderMaterial = null
var _landing_islands: Array[Dictionary] = []
var _training_shore_anchors: Array[Dictionary] = []

# Reef Fish MultiMesh & GPU swimming shader
var _reef_fish_mm: MultiMeshInstance3D = null
var _reef_fish_mat: ShaderMaterial = null
var _reef_fish_seeds: PackedFloat32Array = PackedFloat32Array()

# Blue Whale + Procedural Whale Song (via AudioManager)
var _whale_root: Node3D = null
var _whale_tail: Node3D = null
var _whale_spout: Node3D = null
var _whale_song_cd: float = 6.0

# Manta Rays & Dolphins & Seagulls
var _manta_nodes: Array[Dictionary] = []
var _dolphin_nodes: Array[Dictionary] = []
var _seagulls_mm: MultiMeshInstance3D = null
var _seagull_mat: ShaderMaterial = null
var _seagull_centers: Array[Vector3] = []
var _last_sat_wind: float = -1.0


class DK1Soldier extends Node3D:
	var soldier_name: String = ""
	var soldier_role: String = ""
	var display_name: String = ""
	var role_title: String = ""
	var gift_delivered: bool = false
	var _encouraged_day: int = -1
	var _rig: Dictionary = {}
	var _base_prop: String = "none"
	var _phase: float = 0.0
	var _salute_timer: float = 0.0
	var _base_yaw: float = 0.0
	var _bubble: Label3D = null
	var _bubble_timer: float = 0.0

	func setup(s_name: String, s_role: String, world_pos: Vector3, yaw: float, palette: Dictionary, prop_id: String) -> void:
		soldier_name = s_name
		soldier_role = s_role
		display_name = s_name
		role_title = s_role
		_base_prop = prop_id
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
		var saluting := _salute_timer > 0.0
		if saluting:
			_salute_timer -= delta
			HumanoidRigHelper.apply_pose(_rig, "salute", _phase, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		else:
			rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(delta * 3.0, 0.0, 1.0))
			HumanoidRigHelper.apply_pose(_rig, "idle", _phase, 1.0, clampf(delta * 6.0, 0.0, 1.0))
		if _base_prop != "rifle" and _base_prop != "none":
			var prop_h := _rig.get("prop_holder") as Node3D
			if prop_h != null:
				var want_vis := not saluting
				if prop_h.visible != want_vis:
					prop_h.visible = want_vis

	func get_interact_world_pos() -> Vector3:
		return global_position + Vector3(0.0, 1.0, 0.0)

	func get_interact_radius() -> float:
		return 3.8

	func get_interact_prompt() -> String:
		var dk1_done := false
		if IslandLifeEvents != null and IslandLifeEvents.gift_parcels.has("dk1_platform"):
			dk1_done = bool(IslandLifeEvents.gift_parcels["dk1_platform"].get("delivered", false))
		if not dk1_done and int(GameState.inventory.get("mainland_gifts", 0)) > 0:
			return "[E] Thăm & Tặng Quà: %s" % soldier_name
		return "[E] Trò chuyện: %s (%s)" % [soldier_name, soldier_role]

	func interact_with_commander(player_pos: Vector3) -> String:
		var dir := player_pos - global_position
		rotation.y = atan2(-dir.x, -dir.z)
		_salute_timer = 3.8
		# Suppress duplicate civic-task completion toast on the same frame as opening NPC dialogue
		var tree := get_tree()
		var mw: Node = tree.current_scene if tree != null else null
		if mw == null or not ("_suppress_life_event_toast_in_interact" in mw):
			var p: Node = get_parent()
			while p != null:
				if "_suppress_life_event_toast_in_interact" in p:
					mw = p
					break
				p = p.get_parent()
		var had_suppress := false
		var prev_suppress := false
		if mw != null and "_suppress_life_event_toast_in_interact" in mw:
			had_suppress = true
			prev_suppress = bool(mw.get("_suppress_life_event_toast_in_interact"))
			mw.set("_suppress_life_event_toast_in_interact", true)
		var hud := mw.get_node_or_null("ExplorationHUD") if mw != null else null
		if hud != null and hud.has_method("suppress_toasts_this_frame"):
			hud.call("suppress_toasts_this_frame")
		if IslandCommandManager != null:
			IslandCommandManager.complete_civic_task("visit_dk1")
		if had_suppress:
			mw.set("_suppress_life_event_toast_in_interact", prev_suppress)
		var dk1_done := false
		if IslandLifeEvents != null and IslandLifeEvents.gift_parcels.has("dk1_platform"):
			dk1_done = bool(IslandLifeEvents.gift_parcels["dk1_platform"].get("delivered", false))
		var line := ""
		if not dk1_done and int(GameState.inventory.get("mainland_gifts", 0)) > 0:
			gift_delivered = true
			# Actual inventory deduction (-1) & reward (+4 Uy tín, +5 Quân Dân) handled once by main_world -> IslandLifeEvents.deliver_gift_parcel("dk1_platform")
			line = "Cảm ơn Thủ Trưởng mang quà đất liền ra tận Nhà Giàn DK1/15! Còn người còn Nhà Giàn, chúng tôi luôn vững tay súng!"
		else:
			line = "Báo cáo Thủ Trưởng! Nhà Giàn DK1/15 trực SSCĐ 24/7, sóng gió lớn đến đâu anh em vẫn kiên cường bám trụ!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [soldier_name, line]
			_bubble.visible = true
			_bubble_timer = 5.5
		return line

	func respond_encourage() -> Dictionary:
		_salute_timer = 3.8
		var awarded := false
		if _encouraged_day != GameState.day_count:
			_encouraged_day = GameState.day_count
			GameState.add_prestige(1.0)
			GameState.add_morale(2.0)
			awarded = true
		var reply := "Rõ! Cảm ơn Thủ Trưởng vượt sóng ra thăm động viên! Anh em Nhà Giàn DK1/15 quyết tâm giữ vững chủ quyền thềm lục địa!"
		if _bubble != null:
			_bubble.text = "%s:\n\"%s\"" % [soldier_name, reply]
			_bubble.visible = true
			_bubble_timer = 4.8
		return {
			"reply": reply,
			"awarded": awarded,
			"toast": "[NHÀ GIÀN DK1] +1 Uy tín · +2 Tinh thần — %s nghiêm chào cảm ơn Thủ Trưởng!" % soldier_name if awarded else "[NHÀ GIÀN DK1] %s nghiêm chào Thủ Trưởng!" % soldier_name,
		}

	func respond_area_report() -> String:
		return "Báo cáo Thủ Trưởng: Nhà Giàn DK1/15 duy trì trực canh 24/7, sân đỗ trực thăng EC-225 & radar biển hoạt động 100%, vùng biển thềm lục địa phía Nam an toàn tuyệt đối!"


func _ready() -> void:
	add_to_group("open_ocean_world")
	_build_dk1_garrison()
	_build_satellite_island("SongTuTay", POS_SONG_TU_TAY, 92.0, 62.0, true)
	_build_satellite_island("SinhTon", POS_SINH_TON, 78.0, 50.0, false)
	_build_satellite_island("NamYet", POS_NAM_YET, 86.0, 56.0, false)
	_register_existing_satellite_landing_islands()
	_build_rugged_and_outer_islands()
	_build_coral_reef()
	_build_abyss_trench_and_wreck()
	_build_blue_whale()
	_build_manta_rays()
	_build_leaping_dolphins()
	_build_seagulls()
	_update_distance_streaming(Vector3.ZERO, true)


func get_all_landing_islands() -> Array[Dictionary]:
	return _landing_islands


func get_training_shore_anchors() -> Array[Dictionary]:
	return _training_shore_anchors


func _exit_tree() -> void:
	_stream_zones.clear()
	_dk1_soldiers.clear()
	_flags.clear()
	_stt_beam_pivot = null
	_an_bang_beam_pivot = null
	_sat_bang_vuong_mat = null
	_sat_palm_mat = null
	_landing_islands.clear()
	_training_shore_anchors.clear()
	_reef_fish_mm = null
	_reef_fish_mat = null
	_reef_fish_seeds.clear()
	_whale_root = null
	_whale_tail = null
	_whale_spout = null
	_manta_nodes.clear()
	_dolphin_nodes.clear()
	_seagulls_mm = null
	_seagull_mat = null
	_seagull_centers.clear()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active():
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt

	var cam := get_viewport().get_camera_3d()
	var ref_pos := cam.global_position if cam != null else Vector3.ZERO

	_stream_timer += dt
	if _stream_timer >= 0.65:
		_stream_timer = 0.0
		_update_distance_streaming(ref_pos, false)

	# Animate flags & Song Tu Tay / An Bang Lighthouse beams
	var wind := 0.8 + GameState.wind_strength * 1.4
	for fl in _flags:
		if fl != null and fl.is_visible_in_tree():
			fl.rotation.y = sin(_anim_t * 2.9 * wind) * 0.16
	if _stt_beam_pivot != null:
		if _stt_beam_pivot.visible != GameState.lighthouse_active:
			_stt_beam_pivot.visible = GameState.lighthouse_active
		if GameState.lighthouse_active and _stt_beam_pivot.is_visible_in_tree():
			_stt_beam_pivot.rotation.y += dt * 0.58
	if _an_bang_beam_pivot != null:
		if _an_bang_beam_pivot.visible != GameState.lighthouse_active:
			_an_bang_beam_pivot.visible = GameState.lighthouse_active
		if GameState.lighthouse_active and _an_bang_beam_pivot.is_visible_in_tree():
			_an_bang_beam_pivot.rotation.y += dt * 0.48

	# Sync satellite foliage wind (dirty-checked; foliage_wind.gdshader uses built-in TIME!) + wildlife GPU shaders
	var wind_s := GameState.wind_strength
	if absf(wind_s - _last_sat_wind) > 0.004:
		_last_sat_wind = wind_s
		if _sat_bang_vuong_mat != null:
			_sat_bang_vuong_mat.set_shader_parameter("u_wind_strength", wind_s)
		if _sat_palm_mat != null:
			_sat_palm_mat.set_shader_parameter("u_wind_strength", wind_s)
	if _seagull_mat != null and _seagulls_mm != null and _seagulls_mm.is_visible_in_tree():
		_seagull_mat.set_shader_parameter("u_time", _anim_t)
	if _reef_fish_mat != null and _reef_fish_mm != null and _reef_fish_mm.is_visible_in_tree():
		_reef_fish_mat.set_shader_parameter("u_time", _anim_t)

	_update_blue_whale(dt, ref_pos)
	_update_manta_rays(dt)
	_update_dolphins(dt)
	_update_reef_fish(dt)
	_update_seagulls(dt, ref_pos)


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
# 1. DK1/15 LIVING GARRISON (LEGACY NO-OP — OWNED BY DK1Platform IN WAVE 6)
# ==============================================================================
func _build_dk1_garrison() -> void:
	# Wave 6: DK1Platform now owns all 5 living DK1/15 soldiers in group "dk1_soldiers".
	# Keep this method signature as a clean no-op so strictly 5 soldiers exist with zero duplicates.
	return


# ==============================================================================
# 2. 3 SATELLITE ISLANDS: SONG TU TAY, SINH TON, NAM YET
# ==============================================================================
func _build_satellite_island(island_name: String, center: Vector3, rx: float, rz: float, has_lighthouse: bool) -> void:
	var root := Node3D.new()
	root.name = "Island_" + island_name
	root.position = center
	add_child(root)
	_register_stream_zone(root, center, 2600.0)

	# 1-4. Organic 3-layer splatted island terrain, stone revetment + Tetrapods, pier, 2-story HQ,
	# stepped Sovereignty Stele, waving 16x10 GPU cloth Vietnam flag & Song Tu Tay 36m Lighthouse
	var built := SatelliteIslandsBuilder.build_satellite_structures(root, island_name, rx, rz, has_lighthouse)
	var flag_piv := built.get("flag_pivot", null) as Node3D
	if flag_piv != null:
		flag_piv.set_meta("no_batch", true)
		_flags.append(flag_piv)
	var beam_piv := built.get("beam_pivot", null) as Node3D
	if has_lighthouse and beam_piv != null:
		beam_piv.set_meta("no_batch", true)
		_stt_beam_pivot = beam_piv

	# 5. Batched MultiMesh Tropical Alpha-Cutout Trees (Bang Vuong + Coconut Palms, ZERO SphereMesh!)
	if _sat_bang_vuong_mat == null:
		_sat_bang_vuong_mat = _make_sat_foliage_mat("bang_vuong_leaf.png", Color(1.0, 1.0, 1.0), Color(0.42, 0.76, 0.30), 0.11, 1.35, 0.44)
	if _sat_palm_mat == null:
		_sat_palm_mat = _make_sat_foliage_mat("palm_frond.png", Color(1.0, 1.0, 1.0), Color(0.46, 0.74, 0.28), 0.22, 1.75, 0.42)

	var bv_trunk_xf: Array[Transform3D] = []
	var bv_crown_xf: Array[Transform3D] = []
	var bv_colors := PackedColorArray()
	var palm_trunk_xf: Array[Transform3D] = []
	var palm_crown_xf: Array[Transform3D] = []
	var palm_colors := PackedColorArray()

	for ti in range(38):
		var ang := float(ti) * 2.39996 # Golden angle distribution
		var rr := 0.28 + 0.46 * sqrt(float(ti) / 38.0)
		var tx := cos(ang) * rx * rr
		var tz := sin(ang) * rz * rr
		if absf(tx) < 19.0 and tz > -16.0 and tz < 17.0:
			continue
		if absf(tx) < 7.5 and tz > 13.0:
			continue
		if has_lighthouse and Vector2(tx - 24.0, tz + 14.0).length() < 10.5:
			continue
		var yaw := float(ti) * 1.618
		var sc := 0.90 + float(ti % 4) * 0.11
		var tint := Color(0.92 + float(ti % 3) * 0.06, 0.95 + float((ti + 1) % 3) * 0.05, 0.89 + float((ti + 2) % 3) * 0.05)
		if ti % 3 == 0:
			# Coastal Coconut Palm with curved trunk + 12 arched alpha-cutout fronds
			var pb := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
			palm_trunk_xf.append(Transform3D(pb, Vector3(tx, 2.55, tz)))
			var tip := Vector3(1.22, 7.52, 0.0).rotated(Vector3.UP, yaw) * sc
			palm_crown_xf.append(Transform3D(pb, Vector3(tx + tip.x, 2.55 + tip.y, tz + tip.z)))
			palm_colors.append(tint)
		else:
			# Iconic Bang Vuong tree with 4-branch bark trunk + 24-card alpha-cutout umbrella crown
			var bb := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
			bv_trunk_xf.append(Transform3D(bb, Vector3(tx, 2.55, tz)))
			bv_crown_xf.append(Transform3D(bb, Vector3(tx, 2.55, tz)))
			bv_colors.append(tint)

	if not bv_trunk_xf.is_empty():
		var bv_trunk_m := FloraMultiMesh.build_bang_vuong_trunk_mesh()
		var bv_crown_m := FloraMultiMesh.build_bang_vuong_canopy_mesh(0.95, 3.85)
		bv_crown_m.surface_set_material(0, _sat_bang_vuong_mat)
		WorldBuilderUtils.create_multimesh(root, "TreeTrunks", bv_trunk_m, bv_trunk_xf, false, 2400.0)
		WorldBuilderUtils.create_multimesh(root, "TreeCrowns", bv_crown_m, bv_crown_xf, false, 2400.0, bv_colors)

	if not palm_trunk_xf.is_empty():
		var palm_trunk_m := FloraMultiMesh.build_coconut_trunk_mesh()
		var palm_crown_m := FloraMultiMesh.build_palm_fronds_mesh(0.95)
		palm_crown_m.surface_set_material(0, _sat_palm_mat)
		WorldBuilderUtils.create_multimesh(root, "PalmTrunks", palm_trunk_m, palm_trunk_xf, false, 2400.0)
		WorldBuilderUtils.create_multimesh(root, "PalmCrowns", palm_crown_m, palm_crown_xf, false, 2400.0, palm_colors)

	# V2.1 Metal 60 FPS: Batch all static satellite island architecture (~370 meshes -> ~8 draw calls!)
	WorldBuilderUtils.batch_static_meshes(root, 260.0)


func _register_existing_satellite_landing_islands() -> void:
	_landing_islands.append({
		"id": "song_tu_tay",
		"name": "Đảo Song Tử Tây",
		"center": POS_SONG_TU_TAY,
		"rx": 92.0,
		"rz": 62.0,
		"landing_pos": Vector3(-720.0, 3.05, -1586.0),
		"approach_xz": Vector2(-712.2, -1584.0),
		"is_training": false,
	})
	_landing_islands.append({
		"id": "sinh_ton",
		"name": "Đảo Sinh Tồn",
		"center": POS_SINH_TON,
		"rx": 78.0,
		"rz": 50.0,
		"landing_pos": Vector3(1320.0, 3.05, 395.0),
		"approach_xz": Vector2(1327.8, 397.0),
		"is_training": false,
	})
	_landing_islands.append({
		"id": "nam_yet",
		"name": "Đảo Nam Yết",
		"center": POS_NAM_YET,
		"rx": 86.0,
		"rz": 56.0,
		"landing_pos": Vector3(-1350.0, 3.05, -220.5),
		"approach_xz": Vector2(-1342.2, -218.5),
		"is_training": false,
	})


func _register_built_landing_island(
	built: Dictionary,
	fallback_id: String,
	fallback_name: String,
	fallback_center: Vector3,
	fallback_rx: float,
	fallback_rz: float,
	fallback_landing: Vector3,
	fallback_approach: Vector2,
	is_training: bool
) -> void:
	var c_raw: Variant = built.get("center", null)
	var center_v: Vector3 = c_raw if c_raw is Vector3 else fallback_center
	var l_raw: Variant = built.get("landing_pos", null)
	var landing_v: Vector3 = l_raw if l_raw is Vector3 else fallback_landing
	var a_raw: Variant = built.get("approach_xz", null)
	var approach_v: Vector2 = a_raw if a_raw is Vector2 else fallback_approach
	_landing_islands.append({
		"id": str(built.get("id", fallback_id)),
		"name": str(built.get("name", fallback_name)),
		"center": center_v,
		"rx": float(built.get("rx", fallback_rx)),
		"rz": float(built.get("rz", fallback_rz)),
		"landing_pos": landing_v,
		"approach_xz": approach_v,
		"is_training": is_training,
	})


# ==============================================================================
# 2B. 3 WAVE-2 OUTER & TRAINING ISLANDS: DAO DA LON, DAO DA TAY, DAO AN BANG
# ==============================================================================
func _build_rugged_and_outer_islands() -> void:
	# 1. Dao Da Lon — Rugged Live-Fire Training Island (2850, 0, -2450)
	var da_lon_root := Node3D.new()
	da_lon_root.name = "Island_DaoDaLon"
	da_lon_root.position = POS_DA_LON
	add_child(da_lon_root)
	_register_stream_zone(da_lon_root, POS_DA_LON, 4200.0)
	var da_lon_info: Dictionary = RuggedTrainingIslandBuilder.build_da_lon_island(da_lon_root)
	_register_built_landing_island(
		da_lon_info,
		"da_lon",
		"Đảo Đá Lớn",
		POS_DA_LON,
		185.0,
		135.0,
		Vector3(2734.0, 2.35, -2374.0),
		Vector2(2712.0, -2354.0),
		true
	)
	var raw_targets: Variant = da_lon_info.get("shore_targets", null)
	if raw_targets is Array and not (raw_targets as Array).is_empty():
		for t in (raw_targets as Array):
			if t is Dictionary:
				_training_shore_anchors.append(t)
	else:
		_training_shore_anchors = RuggedTrainingIslandBuilder.get_shore_target_anchors()

	# 2. Dao Da Tay — Coral Reef Shoal & Sea Outpost (-2950, 0, 1450)
	var da_tay_root := Node3D.new()
	da_tay_root.name = "Island_DaoDaTay"
	da_tay_root.position = POS_DA_TAY
	add_child(da_tay_root)
	_register_stream_zone(da_tay_root, POS_DA_TAY, 4200.0)
	var da_tay_info: Dictionary = RuggedTrainingIslandBuilder.build_da_tay_island(da_tay_root)
	_register_built_landing_island(
		da_tay_info,
		"da_tay",
		"Đảo Đá Tây",
		POS_DA_TAY,
		115.0,
		82.0,
		Vector3(-2950.0, 2.15, 1512.0),
		Vector2(-2950.0, 1534.0),
		false
	)

	# 3. Dao An Bang — Rocky Crag & Antique Stone Lighthouse (3250, 0, 2150)
	var an_bang_root := Node3D.new()
	an_bang_root.name = "Island_DaoAnBang"
	an_bang_root.position = POS_AN_BANG
	add_child(an_bang_root)
	_register_stream_zone(an_bang_root, POS_AN_BANG, 4200.0)
	var an_bang_info: Dictionary = RuggedTrainingIslandBuilder.build_an_bang_island(an_bang_root)
	_register_built_landing_island(
		an_bang_info,
		"an_bang",
		"Đảo An Bang",
		POS_AN_BANG,
		98.0,
		72.0,
		Vector3(3250.0, 2.10, 2096.0),
		Vector2(3250.0, 2068.0),
		false
	)
	var ab_beam := an_bang_info.get("beam_pivot", null) as Node3D
	if ab_beam != null:
		ab_beam.set_meta("no_batch", true)
		_an_bang_beam_pivot = ab_beam


func _make_sat_foliage_mat(
	tex_name: String,
	base_col: Color,
	under_col: Color,
	sway_amp: float,
	sway_freq: float,
	alpha_scissor: float
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/foliage_wind.gdshader")
	mat.set_shader_parameter("u_base_color", base_col)
	mat.set_shader_parameter("u_under_bounce_color", under_col)
	mat.set_shader_parameter("u_under_bounce_amount", 0.18)
	mat.set_shader_parameter("u_sway_amp", sway_amp)
	mat.set_shader_parameter("u_sway_freq", sway_freq)
	mat.set_shader_parameter("u_roughness", 0.75)
	mat.set_shader_parameter("u_alpha_scissor", alpha_scissor)
	var tex := FloraMultiMesh.load_foliage_tex(tex_name)
	if tex != null:
		mat.set_shader_parameter("u_albedo_tex", tex)
		mat.set_shader_parameter("u_use_texture", true)
	return mat


# ==============================================================================
# 3. SHALLOW CORAL REEF (-1275, -1515): 240 CORALS + 84 SWIMMING REEF FISH
# ==============================================================================
func _build_coral_reef() -> void:
	var root := Node3D.new()
	root.name = "ShallowCoralReef"
	root.position = POS_CORAL_REEF
	add_child(root)
	_register_stream_zone(root, POS_CORAL_REEF, 1500.0)

	# Sunlit coral-sand shallow seabed (Y = -4.8m top) shining clearly through crystal-clear Beer-Lambert ocean!
	var bed_mat := WorldBuilderUtils.get_mat("sand_beach").duplicate() as StandardMaterial3D
	bed_mat.albedo_color = Color(0.84, 0.80, 0.70)
	bed_mat.uv1_scale = Vector3(0.08, 0.08, 0.08)
	var bed_mesh := CylinderMesh.new()
	bed_mesh.top_radius = 86.0
	bed_mesh.bottom_radius = 128.0
	bed_mesh.height = 5.4
	bed_mesh.radial_segments = 28
	bed_mesh.material = bed_mat
	var bed_mi := MeshInstance3D.new()
	bed_mi.mesh = bed_mesh
	bed_mi.position = Vector3(0.0, -7.2, 0.0)
	bed_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed_mi)

	# 240 Vibrant Organic Corals batched in 2 MultiMeshInstance3D (rich saturated reef palette!)
	var coral_colors := [
		Color(0.86, 0.22, 0.42), Color(0.92, 0.42, 0.10),
		Color(0.12, 0.74, 0.64), Color(0.88, 0.70, 0.12),
		Color(0.52, 0.22, 0.78),
	]
	var coral_mat := StandardMaterial3D.new()
	coral_mat.vertex_color_use_as_albedo = true
	coral_mat.roughness = 0.68

	var brain_mesh := _build_brain_coral_mesh()
	brain_mesh.surface_set_material(0, coral_mat)

	var brain_mm := MultiMesh.new()
	brain_mm.transform_format = MultiMesh.TRANSFORM_3D
	brain_mm.use_colors = true
	brain_mm.mesh = brain_mesh
	brain_mm.instance_count = 140
	for i in range(140):
		var a := float(i) * 2.39996
		var r := 6.0 + 58.0 * sqrt(float(i) / 140.0)
		var s := 0.80 + float(i % 5) * 0.36
		var rot := Basis(Vector3.UP, a * 1.7).scaled(Vector3(s, s * 0.85, s))
		brain_mm.set_instance_transform(i, Transform3D(rot, Vector3(cos(a) * r, -4.4 + float(i % 3) * 0.25, sin(a) * r)))
		brain_mm.set_instance_color(i, coral_colors[i % coral_colors.size()])
	var brain_mmi := MultiMeshInstance3D.new()
	brain_mmi.name = "BrainCoralsMM"
	brain_mmi.multimesh = brain_mm
	brain_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(brain_mmi)

	var stag_mesh := _build_staghorn_coral_mesh()
	stag_mesh.surface_set_material(0, coral_mat)

	var stag_mm := MultiMesh.new()
	stag_mm.transform_format = MultiMesh.TRANSFORM_3D
	stag_mm.use_colors = true
	stag_mm.mesh = stag_mesh
	stag_mm.instance_count = 100
	for i in range(100):
		var a := float(i + 20) * 2.39996
		var r := 8.0 + 52.0 * sqrt(float(i) / 100.0)
		var sc := 0.82 + float(i % 4) * 0.24
		var tilt := Basis(Vector3.RIGHT, (float(i % 7) - 3.0) * 0.08) * Basis(Vector3.UP, a * 1.3)
		stag_mm.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * sc), Vector3(cos(a) * r, -4.55, sin(a) * r)))
		stag_mm.set_instance_color(i, coral_colors[(i + 2) % coral_colors.size()])
	var stag_mmi := MultiMeshInstance3D.new()
	stag_mmi.name = "StaghornCoralsMM"
	stag_mmi.multimesh = stag_mm
	stag_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stag_mmi)

	# 84 Sculpted Streamlined Tropical Reef Fish with GPU tail-sway swimming in 1 MultiMeshInstance3D!
	var fish_mesh := _build_reef_fish_mesh()
	var fish_shader := Shader.new()
	fish_shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform highp float u_time = 0.0;
varying vec4 v_col;
void vertex() {
	v_col = COLOR;
	highp vec3 o = MODEL_MATRIX[3].xyz;
	highp float ph = o.x * 0.43 + o.z * 0.37 + o.y * 0.61;
	float tail_w = smoothstep(-0.14, 0.38, VERTEX.z);
	VERTEX.x += sin(u_time * 9.2 + ph - VERTEX.z * 7.5) * 0.055 * tail_w;
}
void fragment() {
	ALBEDO = v_col.rgb;
	ROUGHNESS = 0.30;
	METALLIC = 0.08;
	SPECULAR = 0.55;
	EMISSION = v_col.rgb * 0.16;
}
"""
	_reef_fish_mat = ShaderMaterial.new()
	_reef_fish_mat.shader = fish_shader
	fish_mesh.surface_set_material(0, _reef_fish_mat)

	var fmm := MultiMesh.new()
	fmm.transform_format = MultiMesh.TRANSFORM_3D
	fmm.use_colors = true
	fmm.mesh = fish_mesh
	fmm.instance_count = 84
	_reef_fish_seeds.resize(84)
	var f_cols := [
		Color(1.0, 0.85, 0.14),  # Yellow tang
		Color(0.16, 0.78, 1.0),  # Electric blue tang
		Color(1.0, 0.44, 0.14),  # Reef clownfish orange
		Color(0.96, 0.92, 0.42), # Butterflyfish gold
	]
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
		var pitch := cos(_anim_t * 1.4 + sd) * 0.18
		var yaw := PI - ang
		var sc := 0.82 + float(i % 4) * 0.16
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * sc), Vector3(px, py, pz)))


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
	WorldBuilderUtils.batch_static_meshes(root, 180.0)


# ==============================================================================
# 5. MARINE WILDLIFE: BLUE WHALE (+ SONAR SONG), MANTA RAYS, DOLPHINS, SEAGULLS
# ==============================================================================
func _build_blue_whale() -> void:
	_whale_root = Node3D.new()
	_whale_root.name = "BlueWhale"
	_whale_root.position = POS_WHALE_CENTER
	add_child(_whale_root)

	var m_whale := StandardMaterial3D.new()
	m_whale.vertex_color_use_as_albedo = true
	m_whale.roughness = 0.34
	m_whale.metallic = 0.04
	m_whale.metallic_specular = 0.55

	# Sculpted multi-ring lofted 28m Blue Whale body (wide U-rostrum, pleated throat, pectoral flippers, dorsal fin)
	var body_mi := MeshInstance3D.new()
	body_mi.name = "BlueWhaleBody"
	body_mi.mesh = _build_blue_whale_body_mesh()
	body_mi.mesh.surface_set_material(0, m_whale)
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_whale_root.add_child(body_mi)

	# Articulated smooth tapered tail stock & sculpted crescent flukes
	_whale_tail = Node3D.new()
	_whale_tail.name = "BlueWhaleTail"
	_whale_tail.position = Vector3(0.0, 0.0, 7.6)
	_whale_root.add_child(_whale_tail)

	var tail_mi := MeshInstance3D.new()
	tail_mi.mesh = _build_blue_whale_tail_mesh()
	tail_mi.mesh.surface_set_material(0, m_whale)
	tail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_whale_tail.add_child(tail_mi)

	# Layered misty surfacing blowhole spray puff (soft translucent V-plume + top mist crown)
	_whale_spout = _build_whale_spout_node()
	_whale_spout.position = Vector3(0.0, 1.45, -9.2)
	_whale_spout.visible = false
	_whale_root.add_child(_whale_spout)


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
		var surfacing := wy > -1.8
		_whale_spout.visible = surfacing
		if surfacing:
			var pulse := 0.88 + 0.16 * sin(_anim_t * 4.5)
			_whale_spout.scale = Vector3(pulse, 0.92 + 0.12 * sin(_anim_t * 3.1), pulse)
	GameState.whale_world_pos = _whale_root.global_position

	# Play haunting Whale Song (single source via AudioManager) when player/SSN-189 is within 340m!
	_whale_song_cd = maxf(0.0, _whale_song_cd - dt)
	var d_whale := ref_pos.distance_to(_whale_root.global_position)
	if _whale_song_cd <= 0.0 and d_whale < 340.0:
		_whale_song_cd = 22.0
		if AudioManager != null:
			AudioManager.play_whale_song()
		if d_whale < 220.0 and IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d28")


func _build_manta_rays() -> void:
	var root := Node3D.new()
	root.name = "MantaRays"
	add_child(root)
	_register_stream_zone(root, POS_CORAL_REEF, 1200.0)

	var m_manta := StandardMaterial3D.new()
	m_manta.vertex_color_use_as_albedo = true
	m_manta.roughness = 0.34
	m_manta.metallic_specular = 0.48

	var body_mesh := _build_manta_body_mesh()
	body_mesh.surface_set_material(0, m_manta)
	var wing_l_mesh := _build_manta_wing_mesh(-1.0)
	wing_l_mesh.surface_set_material(0, m_manta)
	var wing_r_mesh := _build_manta_wing_mesh(1.0)
	wing_r_mesh.surface_set_material(0, m_manta)

	for i in range(3):
		var m := Node3D.new()
		m.name = "MantaRay_%d" % i
		root.add_child(m)

		var bmi := MeshInstance3D.new()
		bmi.mesh = body_mesh
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(bmi)

		var wl := Node3D.new()
		wl.position = Vector3(-0.56, 0.0, 0.0)
		m.add_child(wl)
		var wl_mi := MeshInstance3D.new()
		wl_mi.mesh = wing_l_mesh
		wl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wl.add_child(wl_mi)

		var wr := Node3D.new()
		wr.position = Vector3(0.56, 0.0, 0.0)
		m.add_child(wr)
		var wr_mi := MeshInstance3D.new()
		wr_mi.mesh = wing_r_mesh
		wr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wr.add_child(wr_mi)

		var sc := 0.92 + float(i) * 0.14
		m.scale = Vector3.ONE * sc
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
		var pitch := cos(_anim_t * 0.6 + ph) * 0.10
		m.rotation = Vector3(pitch, PI - ang, -0.14)
		var flap := sin(_anim_t * 2.1 + ph) * 0.36
		(entry["wl"] as Node3D).rotation.z = -flap
		(entry["wr"] as Node3D).rotation.z = flap


func _build_leaping_dolphins() -> void:
	var root := Node3D.new()
	root.name = "LeapingDolphins"
	add_child(root)
	_register_stream_zone(root, POS_DOLPHIN_CENTER, 1200.0)

	var m_dol := StandardMaterial3D.new()
	m_dol.vertex_color_use_as_albedo = true
	m_dol.roughness = 0.24
	m_dol.metallic_specular = 0.62

	var dol_mesh := _build_dolphin_mesh()
	dol_mesh.surface_set_material(0, m_dol)

	for i in range(6):
		var d := Node3D.new()
		d.name = "Dolphin_%d" % i
		root.add_child(d)
		var dmi := MeshInstance3D.new()
		dmi.mesh = dol_mesh
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(dmi)
		var sc := 0.88 + float(i % 3) * 0.12
		d.scale = Vector3.ONE * sc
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
		var pitch := cos(leap_u * PI * 2.0) * 0.58 if y_arc > -0.6 else 0.0
		d.position = POS_DOLPHIN_CENTER + Vector3(cos(ang) * r, y_arc, sin(ang) * r)
		d.rotation = Vector3(pitch, PI - ang, -0.10)


func _build_seagulls() -> void:
	var g_mesh := _build_seagull_mesh()
	_seagull_mat = ShaderMaterial.new()
	_seagull_mat.shader = load("res://shaders/seagull_flap.gdshader")
	_seagull_mat.set_shader_parameter("u_flap_speed", 5.2)
	_seagull_mat.set_shader_parameter("u_flap_amp", 0.34)
	_seagull_mat.set_shader_parameter("u_roughness", 0.60)
	g_mesh.surface_set_material(0, _seagull_mat)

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
	_update_seagulls(0.0, Vector3(0.0, 3.0, -180.0))


func _update_seagulls(_dt: float, ref_pos: Vector3) -> void:
	if _seagulls_mm == null:
		return
	if InteriorManager.is_inside_interior:
		if _seagulls_mm.visible:
			_seagulls_mm.visible = false
		return
	var dx := ref_pos.x
	var dz := ref_pos.z + 180.0
	var near_island := (dx * dx + dz * dz) <= 350.0 * 350.0
	if _seagulls_mm.visible != near_island:
		_seagulls_mm.visible = near_island
	if not near_island:
		return
	var mm := _seagulls_mm.multimesh
	for i in range(18):
		var c := _seagull_centers[i % _seagull_centers.size()]
		var r := 28.0 + float(i % 6) * 9.5
		var ang := _anim_t * (0.24 + float(i % 3) * 0.04) + float(i) * 1.12
		var pos := c + Vector3(cos(ang) * r, sin(_anim_t * 0.9 + float(i)) * 3.5, sin(ang) * r)
		var pitch := cos(_anim_t * 0.9 + float(i)) * 0.14
		var sc := 0.92 + float(i % 3) * 0.12
		var b := Basis(Vector3.UP, PI - ang) * Basis(Vector3.FORWARD, 0.22) * Basis(Vector3.RIGHT, pitch)
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * sc), pos))


# ==============================================================================
# 6. ORGANIC PROCEDURAL WILDLIFE & REEF ARRAYMESH SCULPTORS (0 BOX/CYLINDER ANIMALS!)
# ==============================================================================

static func _append_lofted_hull(
	st: SurfaceTool,
	rings_pts: Array[Array],
	rings_cols: Array[Array],
	nose_pt: Vector3,
	nose_col: Color,
	tail_pt: Vector3,
	tail_col: Color,
	cap_nose: bool = true,
	cap_tail: bool = true
) -> void:
	# Multi-ring smooth loft along +Z (nose -Z -> tail +Z) with verified outward CW winding!
	var n_rings := rings_pts.size()
	if n_rings == 0:
		return
	var segs: int = (rings_pts[0] as Array).size()

	if cap_nose:
		var r0: Array = rings_pts[0]
		var c0: Array = rings_cols[0]
		for s in range(segs):
			var ns := (s + 1) % segs
			st.set_color(nose_col); st.add_vertex(nose_pt)
			st.set_color(c0[s]); st.add_vertex(r0[s])
			st.set_color(c0[ns]); st.add_vertex(r0[ns])

	for ri in range(n_rings - 1):
		var r0: Array = rings_pts[ri]
		var r1: Array = rings_pts[ri + 1]
		var c0: Array = rings_cols[ri]
		var c1: Array = rings_cols[ri + 1]
		for s in range(segs):
			var ns := (s + 1) % segs
			st.set_color(c0[s]);  st.add_vertex(r0[s])
			st.set_color(c1[s]);  st.add_vertex(r1[s])
			st.set_color(c1[ns]); st.add_vertex(r1[ns])
			st.set_color(c0[s]);  st.add_vertex(r0[s])
			st.set_color(c1[ns]); st.add_vertex(r1[ns])
			st.set_color(c0[ns]); st.add_vertex(r0[ns])

	if cap_tail:
		var rl: Array = rings_pts[n_rings - 1]
		var cl: Array = rings_cols[n_rings - 1]
		for s in range(segs):
			var ns := (s + 1) % segs
			st.set_color(tail_col); st.add_vertex(tail_pt)
			st.set_color(cl[ns]); st.add_vertex(rl[ns])
			st.set_color(cl[s]); st.add_vertex(rl[s])


static func _append_double_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	# Separate smooth groups (1 vs 2) so front & back normals NEVER cancel (+N + -N = 0) during generate_normals()!
	st.set_smooth_group(1)
	st.set_color(ca); st.add_vertex(a)
	st.set_color(cb); st.add_vertex(b)
	st.set_color(cc); st.add_vertex(c)
	st.set_smooth_group(2)
	st.set_color(ca); st.add_vertex(a)
	st.set_color(cc); st.add_vertex(c)
	st.set_color(cb); st.add_vertex(b)
	st.set_smooth_group(0)


static func _append_airfoil_fin(
	st: SurfaceTool,
	stations: Array[Array],
	top_col: Color,
	bot_col: Color,
	tip_col: Color
) -> void:
	# stations[i] = [lead_pt, mid_top_pt, mid_bot_pt, trail_pt] -> smooth closed 4-edge hydrofoil/wing blade!
	var n := stations.size()
	if n < 2:
		return
	for i in range(n - 1):
		var t0 := float(i) / float(n - 1)
		var t1 := float(i + 1) / float(n - 1)
		var ct0 := top_col.lerp(tip_col, t0 * t0)
		var ct1 := top_col.lerp(tip_col, t1 * t1)
		var cb0 := bot_col.lerp(tip_col, t0 * t0)
		var cb1 := bot_col.lerp(tip_col, t1 * t1)

		var a_l: Vector3 = stations[i][0]
		var a_t: Vector3 = stations[i][1]
		var a_b: Vector3 = stations[i][2]
		var a_r: Vector3 = stations[i][3]
		var b_l: Vector3 = stations[i + 1][0]
		var b_t: Vector3 = stations[i + 1][1]
		var b_b: Vector3 = stations[i + 1][2]
		var b_r: Vector3 = stations[i + 1][3]

		# Render upper & lower airfoil strips double-sided-safe via closed perimeter ring [lead -> top -> trail -> bot]
		var ring0: Array[Vector3] = [a_l, a_t, a_r, a_b]
		var ring1: Array[Vector3] = [b_l, b_t, b_r, b_b]
		var cols0: Array[Color] = [ct0, ct0, ct0.lerp(cb0, 0.4), cb0]
		var cols1: Array[Color] = [ct1, ct1, ct1.lerp(cb1, 0.4), cb1]
		# Check outward orientation using tip direction
		var span_v := b_l - a_l
		var chord_v := a_r - a_l
		var up_v := a_t - a_b
		var flip := span_v.cross(chord_v).dot(up_v) < 0.0
		for s in range(4):
			var ns := (s + 1) % 4
			if flip:
				st.set_color(cols0[s]);  st.add_vertex(ring0[s])
				st.set_color(cols1[ns]); st.add_vertex(ring1[ns])
				st.set_color(cols1[s]);  st.add_vertex(ring1[s])
				st.set_color(cols0[s]);  st.add_vertex(ring0[s])
				st.set_color(cols0[ns]); st.add_vertex(ring0[ns])
				st.set_color(cols1[ns]); st.add_vertex(ring1[ns])
			else:
				st.set_color(cols0[s]);  st.add_vertex(ring0[s])
				st.set_color(cols1[s]);  st.add_vertex(ring1[s])
				st.set_color(cols1[ns]); st.add_vertex(ring1[ns])
				st.set_color(cols0[s]);  st.add_vertex(ring0[s])
				st.set_color(cols1[ns]); st.add_vertex(ring1[ns])
				st.set_color(cols0[ns]); st.add_vertex(ring0[ns])

	# Tip closure
	var last: Array = stations[n - 1]
	_append_double_tri(st, last[0], last[1], last[3], tip_col, tip_col, tip_col)
	_append_double_tri(st, last[0], last[3], last[2], tip_col, tip_col, tip_col)


static func _build_brain_coral_mesh() -> ArrayMesh:
	# Multi-lobed fluted organic tropical brain/boulder coral mound (3 fused domes)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lobes: Array[Array] = [
		[Vector3(0.0, 0.25, 0.0), Vector3(0.95, 0.72, 0.92), 1.0],
		[Vector3(0.58, 0.14, 0.34), Vector3(0.62, 0.50, 0.58), 2.3],
		[Vector3(-0.52, 0.12, -0.30), Vector3(0.58, 0.46, 0.62), 4.1],
	]
	var rings := 6
	var segs := 10
	for lb in lobes:
		var cen: Vector3 = lb[0]
		var rad: Vector3 = lb[1]
		var seed_k: float = lb[2]
		var pts: Array[Vector3] = []
		var cols: Array[Color] = []
		for ri in range(rings + 1):
			var th := (float(ri) / float(rings)) * (PI * 0.78)
			for si in range(segs):
				var ph := (float(si) / float(segs)) * TAU
				var groove := 1.0 + 0.09 * sin(ph * 5.0 + seed_k) * cos(th * 6.0) + 0.05 * cos(ph * 3.0 - th * 4.0)
				var p := cen + Vector3(
					sin(th) * cos(ph) * rad.x * groove,
					cos(th) * rad.y * groove,
					sin(th) * sin(ph) * rad.z * groove
				)
				pts.append(p)
				var bright := lerpf(0.74, 1.08, clampf(cos(th) * 0.65 + 0.45 + (groove - 1.0) * 1.4, 0.0, 1.0))
				cols.append(Color(bright, bright, bright))
		for ri in range(rings):
			for si in range(segs):
				var ns := (si + 1) % segs
				var i00 := ri * segs + si
				var i10 := ri * segs + ns
				var i01 := (ri + 1) * segs + si
				var i11 := (ri + 1) * segs + ns
				if ri > 0:
					st.set_color(cols[i00]); st.add_vertex(pts[i00])
					st.set_color(cols[i11]); st.add_vertex(pts[i11])
					st.set_color(cols[i10]); st.add_vertex(pts[i10])
				if ri < rings - 1:
					st.set_color(cols[i00]); st.add_vertex(pts[i00])
					st.set_color(cols[i01]); st.add_vertex(pts[i01])
					st.set_color(cols[i11]); st.add_vertex(pts[i11])
	st.generate_normals()
	return st.commit()


static func _build_staghorn_coral_mesh() -> ArrayMesh:
	# Organic branching Acropora staghorn coral colony: 7 curved bifurcating antlers
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var branches: Array[Array] = [
		[0.0,  0.15, 0.85, 2.25, 0.17, 0.055],
		[1.05, 0.14, 0.95, 2.05, 0.15, 0.050],
		[2.12, 0.16, 0.80, 2.15, 0.15, 0.052],
		[3.22, 0.14, 0.92, 1.92, 0.14, 0.048],
		[4.30, 0.15, 0.84, 2.08, 0.15, 0.050],
		[5.38, 0.14, 0.90, 1.85, 0.14, 0.046],
		[0.52, 0.08, 0.32, 2.48, 0.16, 0.055],
	]
	for br in branches:
		var ang: float = br[0]
		var r_base: float = br[1]
		var reach: float = br[2]
		var top_y: float = br[3]
		var rad0: float = br[4]
		var rad1: float = br[5]
		var dx := cos(ang)
		var dz := sin(ang)
		var p0 := Vector3(dx * r_base, 0.0, dz * r_base)
		var p1 := Vector3(dx * (reach * 0.52), top_y * 0.54, dz * (reach * 0.52))
		var p2 := Vector3(dx * reach, top_y, dz * reach)
		FloraMultiMesh._append_tapered_branch_tube(st, [p0, p1, p2], [rad0, lerpf(rad0, rad1, 0.45), rad1], 5)
		# Forked side antler tine halfway up!
		var fa := ang + 0.55
		var p_fork := p1 + Vector3(cos(fa) * 0.46, 0.62, sin(fa) * 0.46)
		FloraMultiMesh._append_tapered_branch_tube(st, [p1, p_fork], [rad0 * 0.58, rad1 * 0.85], 4)
	return st.commit()


static func _build_reef_fish_mesh() -> ArrayMesh:
	# Sculpted streamlined tropical reef fish (elliptical body, dorsal/ventral/pectoral fins, V-forked tail!)
	# Forward = -Z (nose at -0.34, tail fork tips at +0.44)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var prof: Array[Array] = [
		[-0.28, 0.00, 0.032, 0.055],
		[-0.18, 0.01, 0.062, 0.115],
		[-0.04, 0.01, 0.074, 0.145],
		[ 0.10, 0.00, 0.055, 0.110],
		[ 0.21, 0.00, 0.026, 0.046],
		[ 0.27, 0.00, 0.016, 0.032],
	]
	var segs := 8
	var rings_p: Array[Array] = []
	var rings_c: Array[Array] = []
	for stn in prof:
		var z: float = stn[0]
		var yc: float = stn[1]
		var rx: float = stn[2]
		var ry: float = stn[3]
		var rpts: Array[Vector3] = []
		var rcols: Array[Color] = []
		for s in range(segs):
			var a := (float(s) / float(segs)) * TAU
			rpts.append(Vector3(cos(a) * rx, yc + sin(a) * ry, z))
			var shade := lerpf(0.84, 1.12, sin(a) * 0.5 + 0.5)
			rcols.append(Color(shade, shade, shade))
		rings_p.append(rpts)
		rings_c.append(rcols)

	_append_lofted_hull(
		st, rings_p, rings_c,
		Vector3(0.0, 0.0, -0.35), Color(0.96, 0.96, 0.96),
		Vector3(0.0, 0.0,  0.29), Color(0.92, 0.92, 0.92),
		true, true
	)

	var fin_c := Color(1.08, 1.06, 0.98)
	var fin_tip := Color(0.82, 0.88, 0.96)
	# Swept dorsal fin along top spine
	_append_double_tri(st, Vector3(0.0, 0.125, -0.10), Vector3(0.0, 0.245, 0.04), Vector3(0.0, 0.100, 0.14), fin_c, fin_tip, fin_c)
	_append_double_tri(st, Vector3(0.0, 0.245,  0.04), Vector3(0.0, 0.195, 0.18), Vector3(0.0, 0.100, 0.14), fin_tip, fin_tip, fin_c)
	# Ventral / anal fin underneath
	_append_double_tri(st, Vector3(0.0, -0.115, 0.00), Vector3(0.0, -0.205, 0.13), Vector3(0.0, -0.072, 0.18), fin_c, fin_tip, fin_c)
	# Graceful V-forked crescent tail fin
	_append_double_tri(st, Vector3(0.0, 0.020, 0.25), Vector3(0.0, 0.165, 0.44), Vector3(0.0, 0.00, 0.35), fin_c, fin_tip, fin_c)
	_append_double_tri(st, Vector3(0.0, -0.020, 0.25), Vector3(0.0, 0.00, 0.35), Vector3(0.0, -0.165, 0.44), fin_c, fin_c, fin_tip)
	# Angled pectoral fins left & right
	for side in [-1.0, 1.0]:
		_append_double_tri(
			st,
			Vector3(side * 0.060, -0.03, -0.10),
			Vector3(side * 0.185, -0.09,  0.02),
			Vector3(side * 0.068, -0.05,  0.03),
			fin_c, fin_tip, fin_c
		)

	st.generate_normals()
	return st.commit()


static func _build_blue_whale_body_mesh() -> ArrayMesh:
	# Multi-ring lofted 28m Blue Whale main body (z = -13.6m rostrum -> +7.8m tail stock pivot)
	# Wide U-shaped rostrum, pleated pale silver-blue throat grooves, curved pectoral flippers & dorsal fin!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# [z, y_center, half_width_x, top_h, bot_h]
	var stations: Array[Array] = [
		[-12.6, -0.15, 0.95, 0.34, 0.30],
		[-11.0, -0.10, 1.65, 0.72, 0.78],
		[ -9.0,  0.02, 2.12, 1.24, 1.48], # Blowhole crest & broad throat
		[ -6.4,  0.08, 2.48, 1.82, 2.08], # Max pleated throat girth
		[ -3.4,  0.10, 2.55, 2.02, 2.15], # Mid chest
		[  0.0,  0.06, 2.34, 1.94, 1.92],
		[  3.6,  0.02, 1.86, 1.66, 1.56],
		[  6.4,  0.00, 1.42, 1.38, 1.26],
		[  7.9,  0.00, 1.18, 1.22, 1.12], # Joins cleanly into _whale_tail
	]
	var segs := 14
	var c_dorsal := Color(0.13, 0.28, 0.44)
	var c_mottle := Color(0.24, 0.42, 0.58)
	var c_belly := Color(0.66, 0.78, 0.86)
	var c_pleat := Color(0.46, 0.60, 0.72)

	var rings_p: Array[Array] = []
	var rings_c: Array[Array] = []
	for si in range(stations.size()):
		var stn: Array = stations[si]
		var z: float = stn[0]
		var yc: float = stn[1]
		var rx: float = stn[2]
		var ry_top: float = stn[3]
		var ry_bot: float = stn[4]
		var rpts: Array[Vector3] = []
		var rcols: Array[Color] = []
		for s in range(segs):
			var a := (float(s) / float(segs)) * TAU
			var ca := cos(a)
			var sa := sin(a)
			var ry := ry_top if sa >= 0.0 else ry_bot
			# Subtle pleated ventral throat grooves (z in [-12..+1], underside sa < -0.2)
			var pleat_k := 0.0
			if sa < -0.20 and z < 1.2:
				pleat_k = 0.045 * sin(float(s) * PI)
			var px := ca * rx
			var py := yc + sa * ry * (1.0 + pleat_k)
			# Subtle blowhole splashguard bump at top-front z ~= -9
			if si == 2 and sa > 0.88:
				py += 0.24
			rpts.append(Vector3(px, py, z))

			var belly_t := clampf((-sa - 0.12) / 0.55, 0.0, 1.0)
			var dorsal_c := c_dorsal.lerp(c_mottle, 0.5 + 0.5 * sin(z * 0.55 + float(s) * 1.4))
			var ventral_c := c_belly.lerp(c_pleat, 0.5 + 0.5 * sin(float(s) * PI)) if z < 1.2 else c_belly
			rcols.append(dorsal_c.lerp(ventral_c, belly_t))
		rings_p.append(rpts)
		rings_c.append(rcols)

	_append_lofted_hull(
		st, rings_p, rings_c,
		Vector3(0.0, -0.18, -13.65), c_dorsal.lerp(c_belly, 0.35),
		Vector3(0.0,  0.00,   8.20), c_dorsal,
		true, true
	)

	# Graceful swept curved pectoral flippers (left & right airfoil hydrofoils!)
	for side in [-1.0, 1.0]:
		var flip_st: Array[Array] = [
			[Vector3(side * 2.15, -0.82, -5.2), Vector3(side * 2.15, -0.64, -4.1), Vector3(side * 2.15, -1.00, -4.1), Vector3(side * 2.15, -0.85, -3.1)],
			[Vector3(side * 3.70, -1.25, -4.3), Vector3(side * 3.70, -1.10, -3.4), Vector3(side * 3.70, -1.36, -3.4), Vector3(side * 3.70, -1.26, -2.5)],
			[Vector3(side * 5.20, -1.62, -3.1), Vector3(side * 5.20, -1.52, -2.4), Vector3(side * 5.20, -1.69, -2.4), Vector3(side * 5.20, -1.62, -1.8)],
			[Vector3(side * 6.15, -1.78, -2.0), Vector3(side * 6.15, -1.74, -1.7), Vector3(side * 6.15, -1.82, -1.7), Vector3(side * 6.15, -1.78, -1.4)],
		]
		_append_airfoil_fin(st, flip_st, c_dorsal, c_belly, c_mottle)

	# Small iconic falcate Blue Whale dorsal fin tucked far back (z = +4.8..+6.4m)
	var df_c := c_dorsal.darkened(0.08)
	_append_double_tri(st, Vector3(0.0, 1.48, 4.6), Vector3(0.0, 2.38, 5.75), Vector3(0.0, 1.38, 6.2), df_c, c_mottle, df_c)
	_append_double_tri(st, Vector3(0.0, 2.38, 5.75), Vector3(0.0, 2.15, 6.45), Vector3(0.0, 1.38, 6.2), c_mottle, c_mottle, df_c)

	st.generate_normals()
	return st.commit()


static func _build_blue_whale_tail_mesh() -> ArrayMesh:
	# Smooth laterally compressed caudal peduncle + wide horizontal crescent tail flukes with central V-notch!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_dorsal := Color(0.13, 0.28, 0.44)
	var c_mottle := Color(0.22, 0.39, 0.55)
	var c_belly := Color(0.56, 0.70, 0.80)

	# Tail stock local z = -0.3 -> +7.8m
	var stations: Array[Array] = [
		[-0.3, 1.24, 1.26],
		[ 1.6, 0.96, 1.08],
		[ 3.8, 0.68, 0.86],
		[ 5.8, 0.46, 0.66],
		[ 7.5, 0.34, 0.42],
	]
	var segs := 10
	var rings_p: Array[Array] = []
	var rings_c: Array[Array] = []
	for stn in stations:
		var z: float = stn[0]
		var rx: float = stn[1]
		var ry: float = stn[2]
		var rpts: Array[Vector3] = []
		var rcols: Array[Color] = []
		for s in range(segs):
			var a := (float(s) / float(segs)) * TAU
			rpts.append(Vector3(cos(a) * rx, sin(a) * ry, z))
			var bt := clampf((-sin(a) - 0.15) / 0.6, 0.0, 1.0)
			rcols.append(c_dorsal.lerp(c_belly, bt))
		rings_p.append(rpts)
		rings_c.append(rcols)

	_append_lofted_hull(
		st, rings_p, rings_c,
		Vector3(0.0, 0.0, -0.5), c_dorsal,
		Vector3(0.0, 0.0,  8.15), c_dorsal,
		true, true
	)

	# Wide sculpted horizontal crescent tail flukes (7.8m span, authentic central notch at z=8.15!)
	for side in [-1.0, 1.0]:
		var fluke_st: Array[Array] = [
			[Vector3(side * 0.24, 0.0, 6.95), Vector3(side * 0.24, 0.22, 7.60), Vector3(side * 0.24, -0.22, 7.60), Vector3(side * 0.24, 0.0, 8.20)],
			[Vector3(side * 1.45, 0.0, 7.35), Vector3(side * 1.45, 0.16, 8.15), Vector3(side * 1.45, -0.16, 8.15), Vector3(side * 1.45, 0.0, 9.10)],
			[Vector3(side * 2.85, 0.0, 8.15), Vector3(side * 2.85, 0.10, 8.75), Vector3(side * 2.85, -0.10, 8.75), Vector3(side * 2.85, 0.0, 9.40)],
			[Vector3(side * 3.92, 0.0, 9.05), Vector3(side * 3.92, 0.04, 9.35), Vector3(side * 3.92, -0.04, 9.35), Vector3(side * 3.92, 0.0, 9.62)],
		]
		_append_airfoil_fin(st, fluke_st, c_dorsal, c_belly, c_mottle)

	st.generate_normals()
	return st.commit()


static func _build_whale_spout_node() -> Node3D:
	# Layered soft misty blowhole spray V-plume (0 dynamic lights, soft Fresnel+vertical fade shader!)
	var spout := Node3D.new()
	spout.name = "WhaleMistySpout"
	var sp_shader := Shader.new()
	sp_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 u_col : source_color = vec4(0.94, 0.99, 1.0, 0.56);
void fragment() {
	float v_fade = smoothstep(0.0, 0.18, 1.0 - UV.y) * smoothstep(0.0, 0.34, UV.y);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.25);
	ALBEDO = u_col.rgb;
	ALPHA = u_col.a * v_fade * edge;
}
"""
	var outer_mat := ShaderMaterial.new()
	outer_mat.shader = sp_shader
	outer_mat.set_shader_parameter("u_col", Color(0.92, 0.98, 1.0, 0.42))

	var inner_mat := ShaderMaterial.new()
	inner_mat.shader = sp_shader
	inner_mat.set_shader_parameter("u_col", Color(0.98, 1.0, 1.0, 0.68))

	# Outer misty cone + twin V-angled blowhole plumes + airy top cloud puff
	var outer_c := CylinderMesh.new()
	outer_c.top_radius = 2.05
	outer_c.bottom_radius = 0.24
	outer_c.height = 8.4
	outer_c.radial_segments = 12
	outer_c.cap_top = false
	outer_c.cap_bottom = false
	outer_c.material = outer_mat
	var omi := MeshInstance3D.new()
	omi.mesh = outer_c
	omi.position = Vector3(0.0, 4.2, 0.0)
	omi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spout.add_child(omi)

	for sx in [-1.0, 1.0]:
		var jet := CylinderMesh.new()
		jet.top_radius = 0.92
		jet.bottom_radius = 0.14
		jet.height = 7.6
		jet.radial_segments = 10
		jet.cap_top = false
		jet.cap_bottom = false
		jet.material = inner_mat
		var jmi := MeshInstance3D.new()
		jmi.mesh = jet
		jmi.position = Vector3(sx * 0.48, 3.8, 0.0)
		jmi.rotation.z = -sx * 0.11
		jmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spout.add_child(jmi)

	var crown := SphereMesh.new()
	crown.radius = 2.1
	crown.height = 2.4
	crown.radial_segments = 12
	crown.rings = 6
	crown.material = outer_mat
	var cmi := MeshInstance3D.new()
	cmi.mesh = crown
	cmi.position = Vector3(0.0, 7.6, 0.0)
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spout.add_child(cmi)
	return spout


static func _build_manta_body_mesh() -> ArrayMesh:
	# Organic streamlined Manta Ray central torso + twin curved cephalic horn fins + slender whip tail!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_back := Color(0.08, 0.13, 0.21)
	var c_chev := Color(0.74, 0.80, 0.86)
	var c_belly := Color(0.86, 0.90, 0.94)

	# Streamlined diamond-oval torso (nose -Z = -1.25 -> tail base +Z = +1.35)
	var stations: Array[Array] = [
		[-1.12, 0.52, 0.12, 0.10],
		[-0.65, 0.72, 0.22, 0.16],
		[ 0.00, 0.74, 0.25, 0.18],
		[ 0.65, 0.56, 0.18, 0.14],
		[ 1.25, 0.24, 0.11, 0.09],
		[ 1.65, 0.09, 0.07, 0.07],
		[ 2.75, 0.045, 0.045, 0.045],
		[ 4.25, 0.018, 0.018, 0.018],
	]
	var segs := 10
	var rings_p: Array[Array] = []
	var rings_c: Array[Array] = []
	for si in range(stations.size()):
		var stn: Array = stations[si]
		var z: float = stn[0]
		var rx: float = stn[1]
		var ry_t: float = stn[2]
		var ry_b: float = stn[3]
		var rpts: Array[Vector3] = []
		var rcols: Array[Color] = []
		for s in range(segs):
			var a := (float(s) / float(segs)) * TAU
			var sa := sin(a)
			var ca := cos(a)
			var ry := ry_t if sa >= 0.0 else ry_b
			rpts.append(Vector3(ca * rx, sa * ry, z))
			var dorsal := c_back
			# Iconic pale white Manta shoulder chevron patches on front dorsal shoulders
			if si >= 1 and si <= 2 and sa > 0.25 and absf(ca) > 0.35:
				dorsal = c_back.lerp(c_chev, 0.65)
			var bt := clampf(-sa * 1.4, 0.0, 1.0)
			rcols.append(dorsal.lerp(c_belly, bt))
		rings_p.append(rpts)
		rings_c.append(rcols)

	_append_lofted_hull(
		st, rings_p, rings_c,
		Vector3(0.0, 0.0, -1.28), c_back,
		Vector3(0.0, 0.0,  4.75), c_back,
		true, true
	)

	# Twin curved forward cephalic horn fins flanking the wide front mouth!
	for side in [-1.0, 1.0]:
		var horn_st: Array[Array] = [
			[Vector3(side * 0.44, 0.02, -1.05), Vector3(side * 0.48, 0.11, -1.15), Vector3(side * 0.42, -0.08, -1.15), Vector3(side * 0.56, 0.00, -1.05)],
			[Vector3(side * 0.46, -0.02, -1.48), Vector3(side * 0.50, 0.06, -1.52), Vector3(side * 0.42, -0.09, -1.52), Vector3(side * 0.54, -0.02, -1.46)],
			[Vector3(side * 0.34, -0.04, -1.88), Vector3(side * 0.38, 0.01, -1.90), Vector3(side * 0.32, -0.07, -1.90), Vector3(side * 0.40, -0.04, -1.86)],
		]
		_append_airfoil_fin(st, horn_st, c_back, c_belly, c_chev)

	# Small dorsal fin at tail base
	_append_double_tri(st, Vector3(0.0, 0.11, 1.05), Vector3(0.0, 0.34, 1.38), Vector3(0.0, 0.08, 1.48), c_back, c_back, c_back)

	st.generate_normals()
	return st.commit()


static func _build_manta_wing_mesh(side: float) -> ArrayMesh:
	# Smooth tapered curved diamond airfoil pectoral wing (attached at x = 0, spans 2.85m outward!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_back := Color(0.08, 0.13, 0.21)
	var c_tip := Color(0.14, 0.20, 0.30)
	var c_belly := Color(0.86, 0.90, 0.94)

	var stations: Array[Array] = [
		[Vector3(0.0, 0.0, -0.96), Vector3(0.0, 0.16, -0.10), Vector3(0.0, -0.14, -0.10), Vector3(0.0, 0.0, 1.10)],
		[Vector3(side * 0.95, 0.04, -0.70), Vector3(side * 0.95, 0.13, 0.02), Vector3(side * 0.95, -0.10, 0.02), Vector3(side * 0.95, 0.02, 0.84)],
		[Vector3(side * 1.95, 0.07, -0.22), Vector3(side * 1.95, 0.09, 0.22), Vector3(side * 1.95, -0.05, 0.22), Vector3(side * 1.95, 0.04, 0.64)],
		[Vector3(side * 2.85, 0.10,  0.34), Vector3(side * 2.85, 0.12, 0.48), Vector3(side * 2.85,  0.07, 0.48), Vector3(side * 2.85, 0.09, 0.62)],
	]
	_append_airfoil_fin(st, stations, c_back, c_belly, c_tip)
	st.generate_normals()
	return st.commit()


static func _build_dolphin_mesh() -> ArrayMesh:
	# Smooth multi-ring lofted streamlined Bottlenose Dolphin (nose -Z = -1.48 -> tail flukes +1.52)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_dorsal := Color(0.24, 0.37, 0.50)
	var c_flank := Color(0.46, 0.58, 0.68)
	var c_belly := Color(0.84, 0.88, 0.91)

	# [z, y_center, rx, ry_top, ry_bot] — distinctive tapered snout/rostrum -> rounded melon head -> sleek body -> tail stock
	var stations: Array[Array] = [
		[-1.34, -0.04, 0.045, 0.036, 0.032], # Rostrum beak tip
		[-1.14, -0.03, 0.072, 0.058, 0.048], # Base of rostrum
		[-0.96,  0.03, 0.145, 0.165, 0.115], # Curved melon forehead!
		[-0.68,  0.05, 0.225, 0.235, 0.205],
		[-0.30,  0.05, 0.268, 0.285, 0.255], # Plump hydrofoil mid-torso
		[ 0.15,  0.03, 0.245, 0.265, 0.225],
		[ 0.58,  0.01, 0.172, 0.195, 0.165],
		[ 0.96,  0.00, 0.102, 0.132, 0.112],
		[ 1.24,  0.00, 0.058, 0.078, 0.068],
	]
	var segs := 10
	var rings_p: Array[Array] = []
	var rings_c: Array[Array] = []
	for stn in stations:
		var z: float = stn[0]
		var yc: float = stn[1]
		var rx: float = stn[2]
		var ry_t: float = stn[3]
		var ry_b: float = stn[4]
		var rpts: Array[Vector3] = []
		var rcols: Array[Color] = []
		for s in range(segs):
			var a := (float(s) / float(segs)) * TAU
			var sa := sin(a)
			var ry := ry_t if sa >= 0.0 else ry_b
			rpts.append(Vector3(cos(a) * rx, yc + sa * ry, z))
			var col: Color
			if sa > 0.18:
				col = c_dorsal
			elif sa > -0.25:
				col = c_dorsal.lerp(c_flank, (0.18 - sa) / 0.43)
			else:
				col = c_flank.lerp(c_belly, clampf((-0.25 - sa) / 0.55, 0.0, 1.0))
			rcols.append(col)
		rings_p.append(rpts)
		rings_c.append(rcols)

	_append_lofted_hull(
		st, rings_p, rings_c,
		Vector3(0.0, -0.04, -1.48), c_dorsal,
		Vector3(0.0,  0.00,  1.34), c_dorsal,
		true, true
	)

	# Curved falcate dorsal fin sweeping gracefully backward
	var dorsal_st: Array[Array] = [
		[Vector3(0.0, 0.24, -0.14), Vector3(0.035, 0.24, 0.04), Vector3(-0.035, 0.24, 0.04), Vector3(0.0, 0.22, 0.26)],
		[Vector3(0.0, 0.44,  0.04), Vector3(0.022, 0.44, 0.14), Vector3(-0.022, 0.44, 0.14), Vector3(0.0, 0.41, 0.28)],
		[Vector3(0.0, 0.60,  0.22), Vector3(0.008, 0.60, 0.28), Vector3(-0.008, 0.60, 0.28), Vector3(0.0, 0.58, 0.36)],
	]
	_append_airfoil_fin(st, dorsal_st, c_dorsal, c_dorsal, c_dorsal.darkened(0.08))

	# Pair of angled curved pectoral flippers
	for side in [-1.0, 1.0]:
		var pec_st: Array[Array] = [
			[Vector3(side * 0.20, -0.11, -0.58), Vector3(side * 0.20, -0.08, -0.46), Vector3(side * 0.20, -0.14, -0.46), Vector3(side * 0.20, -0.11, -0.34)],
			[Vector3(side * 0.40, -0.22, -0.44), Vector3(side * 0.40, -0.20, -0.34), Vector3(side * 0.40, -0.24, -0.34), Vector3(side * 0.40, -0.22, -0.25)],
			[Vector3(side * 0.54, -0.29, -0.26), Vector3(side * 0.54, -0.28, -0.21), Vector3(side * 0.54, -0.30, -0.21), Vector3(side * 0.54, -0.29, -0.17)],
		]
		_append_airfoil_fin(st, pec_st, c_dorsal, c_belly, c_dorsal)

	# Horizontal sculpted crescent tail flukes with central V-notch
	for side in [-1.0, 1.0]:
		var flk_st: Array[Array] = [
			[Vector3(side * 0.04, 0.0, 1.18), Vector3(side * 0.04, 0.032, 1.26), Vector3(side * 0.04, -0.032, 1.26), Vector3(side * 0.04, 0.0, 1.35)],
			[Vector3(side * 0.24, 0.0, 1.28), Vector3(side * 0.24, 0.022, 1.38), Vector3(side * 0.24, -0.022, 1.38), Vector3(side * 0.24, 0.0, 1.48)],
			[Vector3(side * 0.44, 0.0, 1.44), Vector3(side * 0.44, 0.008, 1.49), Vector3(side * 0.44, -0.008, 1.49), Vector3(side * 0.44, 0.0, 1.54)],
		]
		_append_airfoil_fin(st, flk_st, c_dorsal, c_belly, c_dorsal)

	st.generate_normals()
	return st.commit()


static func _build_seagull_mesh() -> ArrayMesh:
	# Sculpted Truong Sa coastal seagull ArrayMesh driven by shaders/seagull_flap.gdshader:
	# - Body, head, orange-yellow beak & fanned tail strictly within |x| <= 0.075 (rock-steady in shader!)
	# - Cambered swept gull wings (|x| = 0.07..0.82m) with pale grey mantle & charcoal wingtips!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.97, 0.98, 0.99)
	var c_grey := Color(0.68, 0.74, 0.80)
	var c_tip := Color(0.14, 0.16, 0.20)
	var c_beak := Color(0.96, 0.68, 0.14)

	# 1. Streamlined fuselage + neck + rounded head (|x| <= 0.072!)
	var body_st: Array[Array] = [
		[-0.36,  0.038, 0.032, 0.032], # Forehead
		[-0.31,  0.044, 0.046, 0.046], # Head crown
		[-0.24,  0.022, 0.040, 0.042], # Neck
		[-0.14,  0.006, 0.068, 0.068], # Breast
		[ 0.00,  0.000, 0.074, 0.068], # Mid torso
		[ 0.14,  0.004, 0.056, 0.048], # Rump
		[ 0.26,  0.010, 0.030, 0.020], # Tail root
	]
	var segs := 8
	var rings_p: Array[Array] = []
	var rings_c: Array[Array] = []
	for si in range(body_st.size()):
		var stn: Array = body_st[si]
		var z: float = stn[0]
		var yc: float = stn[1]
		var rx: float = stn[2]
		var ry: float = stn[3]
		var rpts: Array[Vector3] = []
		var rcols: Array[Color] = []
		for s in range(segs):
			var a := (float(s) / float(segs)) * TAU
			rpts.append(Vector3(cos(a) * rx, yc + sin(a) * ry, z))
			var col := c_grey if (si >= 3 and si <= 5 and sin(a) > 0.55) else c_white
			rcols.append(col)
		rings_p.append(rpts)
		rings_c.append(rcols)

	_append_lofted_hull(
		st, rings_p, rings_c,
		Vector3(0.0, 0.030, -0.39), c_white,
		Vector3(0.0, 0.010,  0.29), c_white,
		true, true
	)

	# 2. Crisp orange-yellow seagull beak pointing forward (-Z = -0.37 -> -0.47)
	var b0 := Vector3(0.0, 0.045, -0.37)
	var b1 := Vector3(-0.014, 0.024, -0.37)
	var b2 := Vector3( 0.014, 0.024, -0.37)
	var btip := Vector3(0.0, 0.025, -0.475)
	_append_double_tri(st, b0, btip, b1, c_beak, c_beak, c_beak)
	_append_double_tri(st, b0, b2, btip, c_beak, c_beak, c_beak)
	_append_double_tri(st, b1, btip, b2, c_beak, c_beak, c_beak)

	# 3. Fanned wedge tail (|x| <= 0.075 so tail stays steady!)
	_append_double_tri(st, Vector3(0.0, 0.012, 0.24), Vector3(-0.074, 0.018, 0.45), Vector3(0.0, 0.018, 0.47), c_white, c_white, c_white)
	_append_double_tri(st, Vector3(0.0, 0.012, 0.24), Vector3(0.0, 0.018, 0.47), Vector3( 0.074, 0.018, 0.45), c_white, c_white, c_white)

	# 4. Sculpted cambered multi-station gull wings (|x| = 0.068 -> 0.82m, bent gull-style at wrist!)
	for side in [-1.0, 1.0]:
		var wing_st: Array[Array] = [
			[Vector3(side * 0.068, 0.028, -0.14), Vector3(side * 0.068, 0.048, -0.02), Vector3(side * 0.068, 0.014, -0.02), Vector3(side * 0.068, 0.020, 0.13)],
			[Vector3(side * 0.34,  0.078, -0.18), Vector3(side * 0.34,  0.095, -0.06), Vector3(side * 0.34,  0.066, -0.06), Vector3(side * 0.34,  0.068, 0.08)],
			[Vector3(side * 0.60,  0.052, -0.08), Vector3(side * 0.60,  0.062,  0.01), Vector3(side * 0.60,  0.045,  0.01), Vector3(side * 0.60,  0.046, 0.11)],
			[Vector3(side * 0.82,  0.016,  0.07), Vector3(side * 0.82,  0.021,  0.11), Vector3(side * 0.82,  0.012,  0.11), Vector3(side * 0.82,  0.015, 0.16)],
		]
		_append_airfoil_fin(st, wing_st, c_grey, c_white, c_tip)

	st.generate_normals()
	return st.commit()
