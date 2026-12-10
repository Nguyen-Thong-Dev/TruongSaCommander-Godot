extends Node

## Wave 6 / V15.0.0 Comprehensive JSON Save/Load Manager (Autoload: SaveManager, Schema v15)
## Saves and restores complete island world state at `user://truongsa_save.json`:
## - Clock, Day, Calendar Date, Weather, Stats (Stamina/Prestige/Morale), 4 Outfits, Inventory, GPS, 7 Wonders, Photo Album, Settings
## - Player exterior position & yaw (safe even if saved indoors or on Oil Rig DAI HUNG-TS!)
## - CommanderJeep UAZ-469 & KamAZ-65224 position & yaw
## - Fleet & Vessels: SSN-189 (Finger Pier 2 West + v1..v13 legacy berth auto-migration), CQ-01, HQ-561, CSB-8002, CSB-8005, HQ-179, EC-225 Pad (0/1/2/3), PSV Truong Sa-09
## - OilGasManager offshore oil & gas state (6 wells, FSO cargo, energy fund, ESD/blowout, exports)
## - IslandCommandManager garrison orders, civic tasks, approvals, personnel & PatrolMissionManager air-sea patrol missions
## - IslandLifeEvents (4-stage storm count, 4 HQ-571 gifts, 10 civic situations, 42-entry Nhật Ký Thủ Trưởng)
## - HQMeetingManager (conference schedule state, recent_issue_ids debate history, timed directive buffs, mainland delegations)
## - NPCSocialMemory (commander rapport, NPC mood energy, top 60 pair affinity bonuses)
## - DailyLifeDirector (daily theme, inbox/correspondence, 12 story arcs, family dinner/study/tea, journals, command log, milestones)
## - PhysicalOperationsDirector (12 physical 3D operations history, pacing cooldowns, completed counts)
## Auto-saves automatically on: Sleep, Exiting any building, iOS Backgrounding, and Manual Tablet Save.

signal save_completed(ok: bool, reason: String)
signal load_completed(ok: bool)

const SAVE_PATH: String = "user://truongsa_save.json"
const SAVE_TMP_PATH: String = "user://truongsa_save.json.tmp"
const SAVE_BAK_PATH: String = "user://truongsa_save.json.bak"
const SAVE_SCHEMA_VERSION: int = 15
const KAMAZ_SPAWN_POS := Vector3(225.65, 2.60, -214.20)
const KAMAZ_SPAWN_YAW: float = -PI * 0.5

var _gameplay_started: bool = false
var _player: Node3D = null
var _jeep: Node3D = null
var kamaz_node: Node3D = null
var _cq_boat: Node3D = null
var _ssn189: Node3D = null
var _surface_fleet: Node3D = null
var _helicopter: Node3D = null
var _csb8002: Node = null
var _csb_rhib_cano: Node = null
var _csb8005: Node = null
var _csb8005_rhib: Node = null
var _hq179: Node = null
var _hq179_boat: Node = null
var _fishing_town: Node = null
var _living_ai: Node = null
var _marine_base: Node = null
var _fleet_cmd_mgr: Node = null
var _exercise_director: Node = null
var _oil_rig: Node = null
var _fso_tanker: Node = null
var _psv_vessel: Node = null
var _oil_export_tanker: Node = null
var _oil_ahts_vessel: Node = null
var last_loaded_active_vehicle: String = ""


func _exit_tree() -> void:
	_player = null
	_jeep = null
	kamaz_node = null
	_cq_boat = null
	_ssn189 = null
	_surface_fleet = null
	_helicopter = null
	_csb8002 = null
	_csb_rhib_cano = null
	_csb8005 = null
	_csb8005_rhib = null
	_hq179 = null
	_hq179_boat = null
	_fishing_town = null
	_living_ai = null
	_marine_base = null
	_fleet_cmd_mgr = null
	_exercise_director = null
	_oil_rig = null
	_fso_tanker = null
	_psv_vessel = null
	_oil_export_tanker = null
	_oil_ahts_vessel = null


func register_world_refs(
	player: Node3D,
	jeep: Node3D,
	cq_boat: Node3D,
	ssn189: Node3D,
	surface_fleet: Node3D,
	helicopter: Node3D,
	csb8002: Node = null,
	csb_rhib_cano: Node = null,
	fishing_town: Node = null,
	living_ai: Node = null,
	marine_base: Node = null,
	hq179: Node = null,
	hq179_boat: Node = null,
	kamaz: Node3D = null
) -> void:
	_player = player
	_jeep = jeep
	if kamaz != null:
		kamaz_node = kamaz
	_cq_boat = cq_boat
	_ssn189 = ssn189
	_surface_fleet = surface_fleet
	_helicopter = helicopter
	_csb8002 = csb8002
	_csb_rhib_cano = csb_rhib_cano
	_fishing_town = fishing_town
	_living_ai = living_ai
	_marine_base = marine_base
	_hq179 = hq179
	_hq179_boat = hq179_boat


func register_kamaz(node: Node3D) -> void:
	kamaz_node = node


func _resolve_kamaz_node() -> Node3D:
	if kamaz_node != null and is_instance_valid(kamaz_node):
		return kamaz_node
	var tree := get_tree()
	if tree != null:
		for v: Node in tree.get_nodes_in_group("interactable_vehicles"):
			if v is Node3D and is_instance_valid(v):
				if v.name == "KamAZ65224" or (v.has_method("get_vehicle_hud_kind") and str(v.call("get_vehicle_hud_kind")) == "truck"):
					kamaz_node = v as Node3D
					return kamaz_node
		var cur_scene := tree.current_scene
		if cur_scene != null:
			var by_name := cur_scene.get_node_or_null("KamAZ65224")
			if by_name is Node3D and is_instance_valid(by_name):
				kamaz_node = by_name as Node3D
				return kamaz_node
	return null


func register_hq179_refs(hq179: Node, hq179_boat: Node = null) -> void:
	_hq179 = hq179
	_hq179_boat = hq179_boat


func register_csb8005_refs(csb8005: Node = null, csb8005_rhib: Node = null) -> void:
	_csb8005 = csb8005
	_csb8005_rhib = csb8005_rhib


func register_wave6_fleet_refs(fleet_cmd_mgr: Node, exercise_director: Node) -> void:
	_fleet_cmd_mgr = fleet_cmd_mgr
	_exercise_director = exercise_director


func register_oil_gas_refs(rig: Node, fso: Node = null, psv: Node = null) -> void:
	_oil_rig = rig
	_fso_tanker = fso
	_psv_vessel = psv


func _resolve_psv_node() -> Node:
	if _psv_vessel != null and is_instance_valid(_psv_vessel):
		return _psv_vessel
	var tree := get_tree()
	if tree != null:
		var psv := tree.get_first_node_in_group("psv_supply_vessel")
		if psv != null and is_instance_valid(psv):
			_psv_vessel = psv
			return _psv_vessel
	return null


func _resolve_oil_export_tanker_node() -> Node:
	if _oil_export_tanker != null and is_instance_valid(_oil_export_tanker):
		return _oil_export_tanker
	var tree := get_tree()
	if tree != null:
		var tanker := tree.get_first_node_in_group("oil_export_tanker")
		if tanker != null and is_instance_valid(tanker):
			_oil_export_tanker = tanker
			return _oil_export_tanker
		var cur_scene := tree.current_scene
		if cur_scene != null:
			var by_name := cur_scene.get_node_or_null("OilExportTanker")
			if by_name != null and is_instance_valid(by_name):
				_oil_export_tanker = by_name
				return _oil_export_tanker
	return null


func _resolve_oil_ahts_node() -> Node:
	if _oil_ahts_vessel != null and is_instance_valid(_oil_ahts_vessel):
		return _oil_ahts_vessel
	var tree := get_tree()
	if tree != null:
		var ahts := tree.get_first_node_in_group("oil_ahts_vessel")
		if ahts != null and is_instance_valid(ahts):
			_oil_ahts_vessel = ahts
			return _oil_ahts_vessel
		var cur_scene := tree.current_scene
		if cur_scene != null:
			var by_name := cur_scene.get_node_or_null("OilAHTSVessel")
			if by_name != null and is_instance_valid(by_name):
				_oil_ahts_vessel = by_name
				return _oil_ahts_vessel
	return null


func _cleanup_active_exercise_and_fleet() -> void:
	var tree := get_tree()
	var ex_dir: Node = _exercise_director
	if (ex_dir == null or not is_instance_valid(ex_dir)) and tree != null:
		ex_dir = tree.get_first_node_in_group("live_fire_exercise_director")
	if ex_dir != null and is_instance_valid(ex_dir) and ex_dir.has_method("stop_and_cleanup_exercise"):
		ex_dir.call("stop_and_cleanup_exercise")

	var fcm: Node = _fleet_cmd_mgr
	if (fcm == null or not is_instance_valid(fcm)) and tree != null:
		fcm = tree.get_first_node_in_group("fleet_command_manager")
	if (fcm == null or not is_instance_valid(fcm)) and IslandCommandManager != null and IslandCommandManager.has_method("get_fleet_command_manager"):
		fcm = IslandCommandManager.call("get_fleet_command_manager") as Node
	if fcm != null and is_instance_valid(fcm) and fcm.has_method("reset_fleet_commands"):
		fcm.call("reset_fleet_commands")

	if tree != null:
		var su_sq := tree.get_first_node_in_group("su30_squadron")
		if su_sq != null and is_instance_valid(su_sq) and su_sq.has_method("reset_for_new_game"):
			su_sq.call("reset_for_new_game")


func get_last_loaded_active_vehicle() -> String:
	return last_loaded_active_vehicle


func mark_gameplay_started() -> void:
	_gameplay_started = true


func set_gameplay_started(started: bool) -> void:
	_gameplay_started = started


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_BAK_PATH)


func delete_save() -> void:
	for p: String in [SAVE_PATH, SAVE_BAK_PATH, SAVE_TMP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _read_valid_save_dict() -> Dictionary:
	for p: String in [SAVE_PATH, SAVE_BAK_PATH]:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var txt := f.get_as_text()
		f.close()
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary and not (parsed as Dictionary).is_empty():
			if p == SAVE_BAK_PATH:
				push_warning("[SaveManager] Primary save unreadable; loaded backup save (%s)." % SAVE_BAK_PATH)
			return parsed as Dictionary
	return {}


func get_save_summary() -> String:
	if not has_save_file():
		return ""
	var d := _read_valid_save_dict()
	if d.is_empty():
		return ""
	var day: int = maxi(1, int(d.get("day_count", 1)))
	var tod: float = float(d.get("time_of_day", 6.75))
	var hh: int = int(floorf(tod)) % 24
	var mm: int = int(floorf((tod - floorf(tod)) * 60.0)) % 60
	var p: int = int(roundf(float(d.get("prestige", 85.0))))
	var m: int = int(roundf(float(d.get("morale", 80.0))))
	var cal: Dictionary = {}
	if GameState != null and GameState.has_method("get_calendar_date"):
		var cal_v: Variant = GameState.call("get_calendar_date", day)
		if cal_v is Dictionary:
			cal = cal_v as Dictionary
	elif d.get("calendar_date") is Dictionary:
		cal = d["calendar_date"] as Dictionary
	var w_short: String = str(cal.get("weekday_short", "T2"))
	var date_full: String = str(cal.get("date_full", "04/05/2026"))
	var cmd_name: String = str(d.get("commander_name", GameState.COMMANDER_NAME if GameState != null else "Quốc Thông")).strip_edges()
	if cmd_name.is_empty():
		cmd_name = GameState.COMMANDER_NAME if GameState != null else "Quốc Thông"
	var rank_lbl: String = GameState.COMMANDER_RANK_LABEL if GameState != null else "Đại tá"
	var diary_cnt: int = 1
	var life_v: Variant = d.get("life_events")
	if life_v is Dictionary:
		var dids: Variant = (life_v as Dictionary).get("unlocked_diary_ids")
		if dids is Array:
			diary_cnt = (dids as Array).size()
	var diary_total: int = IslandLifeEvents.get_total_diary_count() if (IslandLifeEvents != null and IslandLifeEvents.has_method("get_total_diary_count")) else 42
	return "%s %s (Ngày %d) · %02d:%02d · %s %s · Uy tín %d · Quân dân %d · %d/%d Nhật ký" % [
		w_short,
		date_full,
		day,
		hh,
		mm,
		rank_lbl,
		cmd_name,
		p,
		m,
		diary_cnt,
		diary_total,
	]


func get_save_summary_text() -> String:
	return get_save_summary()


func _notification(what: int) -> void:
	if not _gameplay_started or GameState.title_screen_open or GameState.cinematic_playing or not is_instance_valid(_player):
		return
	# Never overwrite save on desktop Alt-Tab (NOTIFICATION_APPLICATION_FOCUS_OUT)!
	# Only auto-save when backgrounded on iOS/Android or on clean app close.
	if (OS.has_feature("mobile") and what == NOTIFICATION_APPLICATION_PAUSED) or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game("app_background")


func auto_save(reason: String = "auto") -> bool:
	if not _gameplay_started or GameState.title_screen_open or GameState.cinematic_playing or not is_instance_valid(_player):
		return false
	return save_game(reason)


func save_game(reason: String = "manual") -> bool:
	var p_pos := Vector3(118.0, 2.95, -118.5)
	var p_yaw := 2.801
	var player_is_swimming := false
	var active_vehicle_id := ""
	var kmz := _resolve_kamaz_node()
	if InteriorManager != null and InteriorManager.is_inside_interior:
		if InteriorManager.current_building_id == "hq179_interior":
			# Never save InteriorStage (Y=-180m) or floating/mid-ocean HQ-179 deck coords!
			# Save safe Outer Frigate Pier fallback + active_vehicle="hq179" so load restores aboard HQ-179 (docked or sailing!)
			active_vehicle_id = "hq179"
			p_pos = Vector3(416.5, 3.05, 65.0)
			p_yaw = -PI * 0.5
		elif InteriorManager.current_building_id == "submarine_interior":
			var sub_at_pier := false
			if is_instance_valid(_ssn189):
				if _ssn189.has_method("is_near_berth_surface"):
					sub_at_pier = bool(_ssn189.call("is_near_berth_surface", 28.0, 1.5, 0.8))
				else:
					var sub_d := Vector2(_ssn189.global_position.x - 133.5, _ssn189.global_position.z - 58.0).length()
					sub_at_pier = (sub_d < 28.0 and float(_ssn189.get("_current_depth")) < 1.5 and absf(float(_ssn189.get("_speed_mps"))) < 0.8)
			if is_instance_valid(_ssn189) and not sub_at_pier:
				active_vehicle_id = "submarine_interior_at_sea"
				p_pos = Vector3(144.2, 3.05, 52.0)
				p_yaw = PI * 0.5
			else:
				p_pos = InteriorManager.saved_exterior_pos
				p_yaw = InteriorManager.saved_exterior_yaw
				if not is_finite(p_pos.x) or not is_finite(p_pos.y) or not is_finite(p_pos.z) or p_pos.y < -50.0:
					p_pos = _resolve_safe_exterior_pos(p_pos)
		else:
			p_pos = InteriorManager.saved_exterior_pos
			p_yaw = InteriorManager.saved_exterior_yaw
			if not is_finite(p_pos.x) or not is_finite(p_pos.y) or not is_finite(p_pos.z) or p_pos.y < -50.0:
				p_pos = _resolve_safe_exterior_pos(p_pos)
	elif is_instance_valid(_hq179) and (
		(_hq179.has_method("is_controlled") and bool(_hq179.call("is_controlled")))
		or (_hq179.has_method("is_camera_inside_interior") and bool(_hq179.call("is_camera_inside_interior")))
		or (_hq179.has_method("is_camera_inside_hull") and bool(_hq179.call("is_camera_inside_hull")))
		or bool(_hq179.get("_suspended_for_interior"))
	):
		# Save safe exterior fallback on Outer Frigate Pier + record active_vehicle = "hq179" (safe even at Deck -02 Y=-1.60m!)
		active_vehicle_id = "hq179"
		p_pos = Vector3(416.5, 3.05, 65.0)
		p_yaw = -PI * 0.5
	elif is_instance_valid(_hq179_boat) and (
		(_hq179_boat.has_method("is_player_controlling") and bool(_hq179_boat.call("is_player_controlling")))
		or (_hq179_boat.has_method("is_chauffeur_mode") and bool(_hq179_boat.call("is_chauffeur_mode")))
	):
		active_vehicle_id = "hq179_boat"
		var hq_boat_pos: Vector3 = (_hq179_boat as Node3D).global_position if _hq179_boat is Node3D else Vector3(416.5, 3.05, 65.0)
		p_pos = _resolve_safe_exterior_pos(hq_boat_pos)
		p_yaw = -PI * 0.5
	elif is_instance_valid(_csb8002) and _csb8002.has_method("is_player_controlling") and bool(_csb8002.call("is_player_controlling")):
		# Save safe Finger Pier 3 fallback + active_vehicle = "csb8002" so load restores player aboard CSB 8002!
		active_vehicle_id = "csb8002"
		p_pos = Vector3(224.8, 2.95, 56.2)
		p_yaw = -PI * 0.5
	elif is_instance_valid(_csb8005) and _csb8005.has_method("is_player_controlling") and bool(_csb8005.call("is_player_controlling")):
		active_vehicle_id = "csb8005"
		p_pos = Vector3(211.4, 2.95, 56.2)
		p_yaw = PI * 0.5
	elif is_instance_valid(_csb8005_rhib) and (
		(_csb8005_rhib.has_method("is_player_controlling") and bool(_csb8005_rhib.call("is_player_controlling")))
		or (_csb8005_rhib.has_method("is_chauffeur_mode") and bool(_csb8005_rhib.call("is_chauffeur_mode")))
	):
		var rhib5_pos: Vector3 = (_csb8005_rhib as Node3D).global_position if _csb8005_rhib is Node3D else Vector3(211.4, 2.95, 56.2)
		p_pos = _resolve_safe_exterior_pos(rhib5_pos)
		p_yaw = PI * 0.5
	elif is_instance_valid(_csb_rhib_cano) and (
		(_csb_rhib_cano.has_method("is_player_controlling") and bool(_csb_rhib_cano.call("is_player_controlling")))
		or (_csb_rhib_cano.has_method("is_chauffeur_mode") and bool(_csb_rhib_cano.call("is_chauffeur_mode")))
	):
		# Never save player mid-ocean inside CSB RHIB — land safely on nearest pier/deck!
		var rhib_pos: Vector3 = (_csb_rhib_cano as Node3D).global_position if _csb_rhib_cano is Node3D else Vector3(224.8, 2.95, 56.2)
		p_pos = _resolve_safe_exterior_pos(rhib_pos)
		p_yaw = -PI * 0.5
	elif is_instance_valid(_ssn189) and _ssn189.has_method("is_player_controlling") and bool(_ssn189.call("is_player_controlling")):
		active_vehicle_id = "ssn189"
		p_pos = Vector3(144.2, 3.05, 52.0)
		p_yaw = PI * 0.5
	elif is_instance_valid(_cq_boat) and _cq_boat.has_method("is_player_controlling") and bool(_cq_boat.call("is_player_controlling")):
		active_vehicle_id = "cq01"
		p_pos = Vector3(106.0, 3.05, -7.5)
		p_yaw = PI
	elif is_instance_valid(_helicopter) and _helicopter.has_method("is_player_controlling") and bool(_helicopter.call("is_player_controlling")):
		var heli_pad := int(_helicopter.get("_current_pad"))
		if heli_pad == 2:
			p_pos = Vector3(226.5, 24.58, 2606.0)
			p_yaw = 0.0
		elif heli_pad == 1:
			p_pos = Vector3(1561.0, 17.58, 1320.5)
			p_yaw = 0.0
		else:
			p_pos = Vector3(128.0, 2.85, -252.0)
			p_yaw = 0.0
	elif is_instance_valid(_jeep) and (
		(_jeep.has_method("is_player_controlling") and bool(_jeep.call("is_player_controlling")))
		or (_jeep.has_method("is_chauffeur_mode") and bool(_jeep.call("is_chauffeur_mode")))
	):
		var jp := _jeep.global_position
		if not _is_valid_jeep_pos(jp):
			jp = CommanderJeep.SPAWN_POS
		p_pos = _resolve_safe_exterior_pos(Vector3(jp.x + 2.2, maxf(jp.y, 2.65), jp.z))
		p_yaw = _jeep.rotation.y if is_finite(_jeep.rotation.y) else CommanderJeep.SPAWN_YAW
	elif is_instance_valid(kmz) and (
		(kmz.has_method("is_player_driving") and bool(kmz.call("is_player_driving")))
		or (kmz.has_method("is_player_controlling") and bool(kmz.call("is_player_controlling")))
	):
		var kp := kmz.global_position
		var kyaw := kmz.rotation.y if is_finite(kmz.rotation.y) else KAMAZ_SPAWN_YAW
		if not _is_valid_jeep_pos(kp):
			kp = KAMAZ_SPAWN_POS
			kyaw = KAMAZ_SPAWN_YAW
		var dismount_side := Vector3(kp.x - cos(kyaw) * 2.8, maxf(kp.y, 2.65), kp.z + sin(kyaw) * 2.8)
		if not _is_valid_jeep_pos(dismount_side):
			dismount_side = Vector3(kp.x + cos(kyaw) * 2.8, maxf(kp.y, 2.65), kp.z - sin(kyaw) * 2.8)
		if not _is_valid_jeep_pos(dismount_side):
			dismount_side = Vector3(kp.x, maxf(kp.y, 2.65), kp.z)
		p_pos = _resolve_safe_exterior_pos(dismount_side, false)
		p_yaw = kyaw
	elif is_instance_valid(_player):
		var raw_p := _player.global_position
		var is_swim := _player.has_method("is_swimming") and bool(_player.call("is_swimming"))
		if is_swim:
			if _is_trapped_in_dry_core_for_swim(raw_p):
				p_pos = _nearest_safe_harbor_pier(raw_p)
				player_is_swimming = false
			else:
				p_pos = _resolve_safe_exterior_pos(raw_p, true)
				player_is_swimming = true
		else:
			p_pos = _resolve_safe_exterior_pos(raw_p, false)
		p_yaw = _player.rotation.y

	# Final safety net: never persist non-finite coords or InteriorStage (Y=-180m) even if Exercise Camera was open!
	if not p_pos.is_finite() or p_pos.y < -50.0:
		p_pos = _resolve_safe_exterior_pos(p_pos)

	var jeep_dict := {}
	if is_instance_valid(_jeep):
		var jpos := _jeep.global_position
		var jyaw := _jeep.rotation.y
		if not _is_valid_jeep_pos(jpos):
			jpos = CommanderJeep.SPAWN_POS
			jyaw = CommanderJeep.SPAWN_YAW
		elif not is_finite(jyaw):
			jyaw = CommanderJeep.SPAWN_YAW
		jeep_dict = {
			"pos": [jpos.x, jpos.y, jpos.z],
			"yaw": jyaw,
		}

	var kamaz_dict := {}
	if is_instance_valid(kmz):
		var raw_kd: Dictionary = {}
		if kmz.has_method("export_save_dict"):
			var exp_v: Variant = kmz.call("export_save_dict")
			if exp_v is Dictionary:
				raw_kd = (exp_v as Dictionary).duplicate(true)
		var kpos := kmz.global_position
		var kyaw := kmz.rotation.y
		var raw_kpos: Variant = raw_kd.get("pos")
		if raw_kpos is Array and (raw_kpos as Array).size() == 3:
			var kpa := raw_kpos as Array
			if (kpa[0] is float or kpa[0] is int) and (kpa[1] is float or kpa[1] is int) and (kpa[2] is float or kpa[2] is int):
				kpos = Vector3(float(kpa[0]), float(kpa[1]), float(kpa[2]))
		if raw_kd.has("yaw") and (raw_kd["yaw"] is float or raw_kd["yaw"] is int):
			kyaw = float(raw_kd["yaw"])
		if not _is_valid_jeep_pos(kpos):
			kpos = KAMAZ_SPAWN_POS
			kyaw = KAMAZ_SPAWN_YAW
		elif not is_finite(kyaw):
			kyaw = KAMAZ_SPAWN_YAW
		var k_loaded: bool = bool(raw_kd.get("cargo_loaded", kmz.call("is_cargo_loaded") if kmz.has_method("is_cargo_loaded") else false))
		var k_label: String = str(raw_kd.get("cargo_label", kmz.call("get_cargo_label") if kmz.has_method("get_cargo_label") else ""))
		kamaz_dict = {
			"pos": [kpos.x, kpos.y, kpos.z],
			"yaw": kyaw,
			"headlights": bool(raw_kd.get("headlights", false)),
			"cargo_loaded": k_loaded,
			"cargo_label": k_label,
		}

	var vessels_dict := {}
	if is_instance_valid(_cq_boat):
		vessels_dict["cq01"] = {
			"pos": [_cq_boat.global_position.x, _cq_boat.global_position.y, _cq_boat.global_position.z],
			"yaw": float(_cq_boat.get("_yaw")),
		}
	if is_instance_valid(_ssn189):
		var ap_st: Dictionary = _ssn189.call("get_autopilot_save_state") if _ssn189.has_method("get_autopilot_save_state") else {}
		vessels_dict["ssn189"] = {
			"pos": [_ssn189.global_position.x, _ssn189.global_position.y, _ssn189.global_position.z],
			"yaw": float(_ssn189.get("_yaw")),
			"depth": float(_ssn189.get("_current_depth")),
			"target_depth": float(_ssn189.get("_target_depth")),
			"autopilot": bool(ap_st.get("autopilot", _ssn189.get("autopilot_mission"))),
			"ap_phase": int(ap_st.get("ap_phase", _ssn189.get("_ap_phase"))),
			"ap_wp_idx": int(ap_st.get("ap_wp_idx", _ssn189.get("_ap_wp_idx"))),
			"ap_route_id": str(ap_st.get("ap_route_id", _ssn189.get("_ap_route_id"))),
			"ap_label": str(ap_st.get("ap_mission_label", _ssn189.get("_ap_mission_label"))),
		}
	if is_instance_valid(_surface_fleet):
		var sf_st: Dictionary = _surface_fleet.call("get_fleet_save_state") if _surface_fleet.has_method("get_fleet_save_state") else {}
		sf_st["hq561_urgent"] = float(_surface_fleet.get("_hq561_urgent_timer"))
		vessels_dict["surface_fleet"] = sf_st
	if is_instance_valid(_helicopter):
		vessels_dict["ec225_pad"] = int(_helicopter.get("_current_pad"))
	if is_instance_valid(_csb8002) and _csb8002.has_method("get_save_state"):
		var csb_st: Variant = _csb8002.call("get_save_state")
		if csb_st is Dictionary:
			vessels_dict["csb8002"] = csb_st
	if is_instance_valid(_csb_rhib_cano) and _csb_rhib_cano.has_method("get_save_state"):
		var rhib_st: Variant = _csb_rhib_cano.call("get_save_state")
		if rhib_st is Dictionary:
			vessels_dict["csb_rhib"] = rhib_st
	if is_instance_valid(_csb8005) and _csb8005.has_method("get_save_state"):
		var csb5_st: Variant = _csb8005.call("get_save_state")
		if csb5_st is Dictionary:
			vessels_dict["csb8005"] = csb5_st
	if is_instance_valid(_csb8005_rhib) and _csb8005_rhib.has_method("get_save_state"):
		var rhib5_st: Variant = _csb8005_rhib.call("get_save_state")
		if rhib5_st is Dictionary:
			vessels_dict["csb8005_rhib"] = rhib5_st
	if is_instance_valid(_hq179) and _hq179.has_method("export_save_dict"):
		var hq179_st: Variant = _hq179.call("export_save_dict")
		if hq179_st is Dictionary:
			vessels_dict["hq179"] = hq179_st
	if is_instance_valid(_hq179_boat) and _hq179_boat.has_method("export_save_dict"):
		var hq179_boat_st: Variant = _hq179_boat.call("export_save_dict")
		if hq179_boat_st is Dictionary:
			vessels_dict["hq179_boat"] = hq179_boat_st
	var psv_save := _resolve_psv_node()
	if is_instance_valid(psv_save) and psv_save.has_method("export_save_dict"):
		var psv_st: Variant = psv_save.call("export_save_dict")
		if psv_st is Dictionary:
			vessels_dict["psv_supply"] = psv_st

	var cmd_mgr_dict: Dictionary = {}
	if IslandCommandManager != null and IslandCommandManager.has_method("serialize_state"):
		var ser_v: Variant = IslandCommandManager.call("serialize_state")
		if ser_v is Dictionary:
			cmd_mgr_dict = (ser_v as Dictionary).duplicate(false)
	else:
		var cmd_done: Array[String] = []
		var cmd_dismissed: Array[String] = []
		if IslandCommandManager != null:
			for t in IslandCommandManager.civic_tasks:
				var st_str := str(t.get("status", "active"))
				if st_str == "done":
					cmd_done.append(str(t.get("id", "")))
				elif st_str == "dismissed":
					cmd_dismissed.append(str(t.get("id", "")))
		cmd_mgr_dict = {
			"active_order": IslandCommandManager.active_garrison_order if IslandCommandManager != null else "",
			"active_order_timer": IslandCommandManager.active_garrison_timer if IslandCommandManager != null else 0.0,
			"last_urgent_supply_day": IslandCommandManager._last_urgent_supply_day if IslandCommandManager != null else -1,
			"civic_done": cmd_done,
			"civic_dismissed": cmd_dismissed,
		}

	var patrol_missions_dict: Dictionary = {}
	if cmd_mgr_dict.get("patrol_missions") is Dictionary:
		patrol_missions_dict = cmd_mgr_dict["patrol_missions"] as Dictionary
		cmd_mgr_dict.erase("patrol_missions")
	else:
		var pm_tree := get_tree()
		if pm_tree != null:
			var pm_node := pm_tree.get_first_node_in_group("patrol_mission_manager")
			if pm_node != null and is_instance_valid(pm_node) and pm_node.has_method("serialize_state"):
				var pm_ser_v: Variant = pm_node.call("serialize_state")
				if pm_ser_v is Dictionary:
					patrol_missions_dict = pm_ser_v as Dictionary

	var sar_completed_count: int = 0
	var sar_mission_seq: int = 0
	var sar_tree := get_tree()
	if sar_tree != null:
		var sar_node := sar_tree.get_first_node_in_group("maritime_sar_manager")
		if sar_node != null and is_instance_valid(sar_node) and sar_node.has_method("get_save_state"):
			var sar_st_v: Variant = sar_node.call("get_save_state")
			if sar_st_v is Dictionary:
				var sar_st := sar_st_v as Dictionary
				sar_completed_count = maxi(0, int(sar_st.get("completed_count", 0)))
				sar_mission_seq = maxi(0, int(sar_st.get("mission_seq", 0)))

	var meetings_dict: Dictionary = {}
	if sar_tree != null:
		var meet_node := sar_tree.get_first_node_in_group("hq_meeting_manager")
		if meet_node != null and is_instance_valid(meet_node) and meet_node.has_method("export_save_dict"):
			var meet_v: Variant = meet_node.call("export_save_dict")
			if meet_v is Dictionary:
				meetings_dict = meet_v as Dictionary

	var social_memory_dict: Dictionary = {}
	if sar_tree != null:
		var social_node: Node = sar_tree.get_first_node_in_group("npc_social_memory")
		if social_node != null and is_instance_valid(social_node) and social_node.has_method("export_save_dict"):
			var sm_v: Variant = social_node.call("export_save_dict")
			if sm_v is Dictionary:
				social_memory_dict = sm_v as Dictionary

	var cal_date_dict: Dictionary = {}
	if GameState != null and GameState.has_method("get_calendar_date"):
		var cal_save_v: Variant = GameState.call("get_calendar_date")
		if cal_save_v is Dictionary:
			cal_date_dict = cal_save_v as Dictionary

	var data := {
		"version": SAVE_SCHEMA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"reason": reason,
		"commander_name": GameState.get_commander_display_name(),
		"time_of_day": GameState.time_of_day,
		"day_count": GameState.day_count,
		"calendar_date": cal_date_dict,
		"weather": GameState.weather,
		"wave_scale_level": GameState.wave_scale_level,
		"wind_from_deg": GameState._target_wind_from_deg,
		"wind_beaufort_level": GameState.wind_beaufort_level,
		"wave_override_enabled": GameState.wave_override_enabled,
		"wind_auto_boosted_from": GameState._wind_auto_boosted_from,
		"event_pacing_mode": GameState.event_pacing_mode,
		"stamina": GameState.stamina,
		"prestige": GameState.prestige,
		"morale": GameState.morale,
		"family_bond": GameState.family_bond,
		"pet_dog_bond": GameState.pet_dog_bond,
		"current_outfit": GameState.current_outfit,
		"phuong_anh_outfit_override": GameState.phuong_anh_outfit_override,
		"inventory": GameState.inventory,
		"warehouse_stock": GameState.get_warehouse_stock_snapshot(),
		"gps": {
			"active": GameState.gps_active,
			"label": GameState.gps_label,
			"icon": GameState.gps_icon,
			"pos": [GameState.gps_target.x, GameState.gps_target.y, GameState.gps_target.z],
		},
		"discovered_wonders": GameState.discovered_wonders,
		"photo_album": GameState.photo_album,
		"trophies_log": GameState.trophies_log,
		"graphics_quality": GameState.graphics_quality,
		"resolution_3d_scale": GameState.resolution_3d_scale,
		"fps_cap": GameState.fps_cap,
		"ocean_battery_saver": GameState.ocean_battery_saver,
		"ocean_battery_saver_user_disabled": GameState._ocean_battery_saver_user_disabled,
		"show_virtual_joystick": GameState.show_virtual_joystick,
		"show_perf_analog_hud": GameState.show_perf_analog_hud,
		"touch_sensitivity": GameState.touch_sensitivity,
		"master_volume": GameState.master_volume,
		"auto_play_intro_cinematic": GameState.auto_play_intro_cinematic,
		"has_watched_intro_cinematic": GameState.has_watched_intro_cinematic,
		"time_speed": GameState.time_speed_minutes_per_sec,
		"settings": GameState.export_settings_dict(),
		"player_pos": [p_pos.x, p_pos.y, p_pos.z],
		"player_yaw": p_yaw,
		"is_swimming": player_is_swimming,
		"active_vehicle": active_vehicle_id,
		"jeep": jeep_dict,
		"kamaz": kamaz_dict,
		"vessels": vessels_dict,
		"oil_gas": OilGasManager.serialize_state() if (OilGasManager != null and OilGasManager.has_method("serialize_state")) else {},
		"command_mgr": cmd_mgr_dict,
		"patrol_missions": patrol_missions_dict,
		"sar_completed_count": sar_completed_count,
		"sar_mission_seq": sar_mission_seq,
		"life_events": IslandLifeEvents.export_save_dict() if IslandLifeEvents != null else {},
		"meetings": meetings_dict,
		"social_memory": social_memory_dict,
	}

	var dl_node: Node = get_node_or_null("/root/DailyLifeDirector")
	if dl_node != null and is_instance_valid(dl_node) and dl_node.has_method("export_save_dict"):
		var dl_save_v: Variant = dl_node.call("export_save_dict")
		if dl_save_v is Dictionary:
			data["daily_life"] = dl_save_v as Dictionary

	var po_node: Node = get_node_or_null("/root/PhysicalOperationsDirector")
	if po_node != null and is_instance_valid(po_node) and po_node.has_method("export_save_dict"):
		var po_save_v: Variant = po_node.call("export_save_dict")
		if po_save_v is Dictionary:
			data["physical_ops"] = po_save_v as Dictionary

	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		save_completed.emit(false, reason)
		return false
	f.store_string(JSON.stringify(data))
	f.flush()
	f.close()

	var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP_PATH)
	var abs_dst := ProjectSettings.globalize_path(SAVE_PATH)
	var abs_bak := ProjectSettings.globalize_path(SAVE_BAK_PATH)

	# Preserve last known valid save in .bak before atomic swap
	if FileAccess.file_exists(SAVE_PATH):
		var prev_f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if prev_f != null:
			var prev_txt := prev_f.get_as_text()
			prev_f.close()
			if JSON.parse_string(prev_txt) is Dictionary:
				var bak_f := FileAccess.open(SAVE_BAK_PATH, FileAccess.WRITE)
				if bak_f != null:
					bak_f.store_string(prev_txt)
					bak_f.flush()
					bak_f.close()

	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if rename_err != OK:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(abs_dst)
			rename_err = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if rename_err != OK:
			if FileAccess.file_exists(SAVE_TMP_PATH):
				DirAccess.remove_absolute(abs_tmp)
			if not FileAccess.file_exists(SAVE_PATH) and FileAccess.file_exists(SAVE_BAK_PATH):
				DirAccess.copy_absolute(abs_bak, abs_dst)
			save_completed.emit(false, reason)
			return false

	GameState.save_settings()
	save_completed.emit(true, reason)
	return true


func load_game() -> bool:
	if not has_save_file():
		load_completed.emit(false)
		return false
	if InteriorManager != null and InteriorManager.is_transitioning:
		push_warning("[SaveManager] Aborting load_game(): InteriorManager is currently transitioning.")
		load_completed.emit(false)
		return false
	var d := _read_valid_save_dict()
	if d.is_empty():
		load_completed.emit(false)
		return false
	var had_settings_file := FileAccess.file_exists(GameState.SETTINGS_PATH)
	var saved_schema_version := int(d.get("version", 1))
	last_loaded_active_vehicle = str(d.get("active_vehicle", ""))

	# Wave 6 Hygiene: Clean up any active Live-Fire Exercise (targets, smoke, C4ISR tracks, Exercise Camera)
	# and reset FleetCommandManager + Maritime SAR + Hospital Ambulance BEFORE restoring saved state!
	_cleanup_active_exercise_and_fleet()
	var sar_reset_tree := get_tree()
	if sar_reset_tree != null:
		for sar_n: Node in sar_reset_tree.get_nodes_in_group("maritime_sar_manager"):
			if sar_n != null and is_instance_valid(sar_n) and sar_n.has_method("reset_for_new_game"):
				sar_n.call("reset_for_new_game")
		for amb_n: Node in sar_reset_tree.get_nodes_in_group("hospital_ambulance"):
			if amb_n != null and is_instance_valid(amb_n) and amb_n.has_method("reset_for_new_game"):
				amb_n.call("reset_for_new_game")
		var cur_sc := sar_reset_tree.current_scene
		if cur_sc != null and is_instance_valid(cur_sc):
			var casa_n: Node = cur_sc.get_node_or_null("Casa212Aviation")
			if casa_n == null or not is_instance_valid(casa_n):
				var casa_v: Variant = cur_sc.get("_casa212")
				if casa_v is Node and is_instance_valid(casa_v):
					casa_n = casa_v as Node
			if casa_n != null and is_instance_valid(casa_n) and casa_n.has_method("reset_for_new_game"):
				casa_n.call("reset_for_new_game")
			var dk1_heli_n: Node = cur_sc.get_node_or_null("DK1ResupplyHeli")
			if dk1_heli_n == null or not is_instance_valid(dk1_heli_n):
				var dk1_v: Variant = cur_sc.get("_dk1_resupply_heli")
				if dk1_v is Node and is_instance_valid(dk1_v):
					dk1_heli_n = dk1_v as Node
			if dk1_heli_n != null and is_instance_valid(dk1_heli_n) and dk1_heli_n.has_method("reset_for_new_game"):
				dk1_heli_n.call("reset_for_new_game")

	# Exit interior cleanly before restoring exterior positions without overwriting the save file!
	var kmz := _resolve_kamaz_node()
	if is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
		_hq179.call("exit_cic_live_cam")
	if AudioManager != null and AudioManager.has_method("set_ship_interior_context"):
		AudioManager.call("set_ship_interior_context", false, "ops")
	var load_tree := get_tree()
	if load_tree != null:
		var ocean_cutout_node := load_tree.get_first_node_in_group("radial_ocean")
		if ocean_cutout_node != null and is_instance_valid(ocean_cutout_node) and ocean_cutout_node.has_method("set_hull_cutout"):
			ocean_cutout_node.call("set_hull_cutout", false)
	if is_instance_valid(_player) and "is_inside_ship_hull" in _player:
		_player.set("is_inside_ship_hull", false)
	if InteriorManager != null and InteriorManager.is_inside_interior:
		if InteriorManager.current_building_id == "hq179_interior":
			var cur_room := InteriorManager.current_room
			if cur_room != null and is_instance_valid(cur_room) and cur_room.has_method("exit_cic_live_cam"):
				cur_room.call("exit_cic_live_cam")
		InteriorManager.suppress_next_exit_autosave = true
		var exited_ok: bool = InteriorManager.exit_to_island_immediate() and (not InteriorManager.is_inside_interior) and (not InteriorManager.is_transitioning)
		InteriorManager.suppress_next_exit_autosave = false
		if not exited_ok:
			push_warning("[SaveManager] Failed to exit interior cleanly during load_game(); aborting teleport.")
			load_completed.emit(false)
			return false

	# 1. Core GameState (reset transient timers, modal stack & legacy-missing collections cleanly!)
	GameState.active_buff = ""
	GameState.buff_timer = 0.0
	GameState.buff_changed.emit("", 0.0)
	GameState.radar_long_scan_timer = 0.0
	GameState.time_paused = false
	GameState.clear_modal_stack()
	var loaded_cmd_name := str(d.get("commander_name", GameState.COMMANDER_NAME)).strip_edges()
	GameState.commander_name = loaded_cmd_name if not loaded_cmd_name.is_empty() else GameState.COMMANDER_NAME
	GameState.set_time_hours(float(d.get("time_of_day", 6.75)))
	GameState.day_count = maxi(1, int(d.get("day_count", 1)))
	# Restore v10 wind & event pacing state with safe defaults for legacy v1..v9 saves
	var saved_settings_d: Dictionary = (d["settings"] as Dictionary) if (d.get("settings") is Dictionary) else {}
	var loaded_wind_deg := 45.0
	if d.has("wind_from_deg") and (d["wind_from_deg"] is float or d["wind_from_deg"] is int):
		loaded_wind_deg = float(d["wind_from_deg"])
	elif saved_settings_d.has("wind_from_deg") and (saved_settings_d["wind_from_deg"] is float or saved_settings_d["wind_from_deg"] is int):
		loaded_wind_deg = float(saved_settings_d["wind_from_deg"])
	var loaded_wave_override := false
	if d.has("wave_override_enabled"):
		loaded_wave_override = bool(d.get("wave_override_enabled", false))
	elif saved_settings_d.has("wave_override_enabled"):
		loaded_wave_override = bool(saved_settings_d.get("wave_override_enabled", false))
	var loaded_beaufort := 4
	if d.has("wind_beaufort_level") and (d["wind_beaufort_level"] is int or d["wind_beaufort_level"] is float):
		loaded_beaufort = clampi(int(roundf(float(d["wind_beaufort_level"]))), 0, GameState.WIND_BEAUFORT_KMH.size() - 1)
	elif saved_settings_d.has("wind_beaufort_level") and (saved_settings_d["wind_beaufort_level"] is int or saved_settings_d["wind_beaufort_level"] is float):
		loaded_beaufort = clampi(int(roundf(float(saved_settings_d["wind_beaufort_level"]))), 0, GameState.WIND_BEAUFORT_KMH.size() - 1)
	elif d.has("wave_scale_level"):
		var legacy_wscale := clampi(int(d.get("wave_scale_level", 2)), 0, GameState.WAVE_LEVEL_SCALES.size() - 1)
		loaded_beaufort = clampi(legacy_wscale * 2, 0, GameState.WIND_BEAUFORT_KMH.size() - 1)
	var loaded_weather := str(d.get("weather", "calm"))
	var loaded_auto_boosted_from := -1
	if d.has("wind_auto_boosted_from") and (d["wind_auto_boosted_from"] is int or d["wind_auto_boosted_from"] is float):
		var raw_boost := int(roundf(float(d["wind_auto_boosted_from"])))
		loaded_auto_boosted_from = clampi(raw_boost, 0, GameState.WIND_BEAUFORT_KMH.size() - 1) if raw_boost >= 0 else -1
	var loaded_pacing := "balanced"
	if d.has("event_pacing_mode"):
		loaded_pacing = str(d.get("event_pacing_mode", "balanced"))
	elif saved_settings_d.has("event_pacing_mode"):
		loaded_pacing = str(saved_settings_d.get("event_pacing_mode", "balanced"))
	# P1-2: Apply weather FIRST, then restore wave_override, custom wind, wave_scale_level & _wind_auto_boosted_from
	# so set_weather("storm"/"rain") never overwrites saved custom wind or Beaufort levels.
	GameState.set_weather(loaded_weather, true)
	GameState.wave_override_enabled = loaded_wave_override
	GameState._wind_auto_boosted_from = loaded_auto_boosted_from
	GameState.set_wind_from_deg(loaded_wind_deg, true, false)
	GameState.set_wind_beaufort_level(loaded_beaufort, true, false)
	if loaded_wave_override and d.has("wave_scale_level"):
		var prev_ls := GameState._loading_settings
		GameState._loading_settings = true
		GameState.set_wave_scale_level(clampi(int(d.get("wave_scale_level", 2)), 0, GameState.WAVE_LEVEL_SCALES.size() - 1), true, true)
		GameState._loading_settings = prev_ls
	GameState._wind_auto_boosted_from = loaded_auto_boosted_from
	GameState.set_event_pacing_mode(loaded_pacing, false)
	if OceanPhysics != null and OceanPhysics.has_method("snap_wind_to_target"):
		OceanPhysics.snap_wind_to_target()
	GameState.set_stamina(float(d.get("stamina", 95.0)))
	GameState.prestige = clampf(float(d.get("prestige", 85.0)), 0.0, 100.0)
	GameState.morale = clampf(float(d.get("morale", 80.0)), 0.0, 100.0)
	GameState.family_bond = clampf(float(d.get("family_bond", 82.0)), 0.0, 100.0)
	GameState.pet_dog_bond = clampf(float(d.get("pet_dog_bond", 82.0)), 0.0, 100.0)
	if GameState.has_signal("family_bond_changed"):
		GameState.family_bond_changed.emit(GameState.family_bond)
	GameState.set_outfit(int(d.get("current_outfit", 0)))
	GameState.set_phuong_anh_outfit_override(str(d.get("phuong_anh_outfit_override", "auto")))
	if d.get("inventory") is Dictionary:
		GameState.inventory = (d["inventory"] as Dictionary).duplicate()
	else:
		GameState.inventory = {
			"seafood": 6,
			"fresh_veg": 8,
			"mainland_gifts": 5,
			"med_kits": 3,
		}
	var ws_v: Variant = d.get("warehouse_stock")
	GameState.import_warehouse_stock(ws_v as Dictionary if ws_v is Dictionary else {})
	GameState.discovered_wonders.clear()
	if d.get("discovered_wonders") is Array:
		for w in d["discovered_wonders"]:
			GameState.discovered_wonders.append(str(w))
	GameState.photo_album.clear()
	if d.get("photo_album") is Array:
		for p in d["photo_album"]:
			if p is Dictionary:
				GameState.photo_album.append((p as Dictionary).duplicate(true))
	if d.get("trophies_log") is Array and not (d["trophies_log"] as Array).is_empty():
		GameState.trophies_log.clear()
		for tr in d["trophies_log"]:
			if tr is Dictionary:
				GameState.trophies_log.append((tr as Dictionary).duplicate(true))
	else:
		GameState.trophies_log = GameState._build_default_trophies_log()
	var gps_v: Variant = d.get("gps")
	if gps_v is Dictionary:
		var gd := gps_v as Dictionary
		if bool(gd.get("active", false)) and gd.get("pos") is Array and (gd["pos"] as Array).size() == 3:
			var gp: Array = gd["pos"]
			var g_vec := Vector3(float(gp[0]), float(gp[1]), float(gp[2]))
			if g_vec.is_finite():
				var gps_lbl := str(gd.get("label", ""))
				var gps_ico := _sanitize_legacy_icon_id(str(gd.get("icon", "gps")), gps_lbl)
				GameState.set_gps_pin(gps_lbl, g_vec, gps_ico)
			else:
				GameState.clear_gps_pin()
		else:
			GameState.clear_gps_pin()
	else:
		GameState.clear_gps_pin()

	# Only migrate settings from legacy save when standalone user://truongsa_settings.json did NOT exist at load start,
	# applying all fields in RAM first (no per-step disk writes) and persisting ONCE at the end!
	if not had_settings_file:
		var prev_cli_joy := GameState._cli_force_joystick
		var prev_cli_perf := GameState._cli_force_perf_hud
		var prev_cli_scale := GameState._cli_force_hud_scale
		var prev_joy_live := GameState.show_virtual_joystick
		var prev_perf_live := GameState.show_perf_analog_hud
		var prev_scale_live := GameState.hud_ui_scale
		if d.get("settings") is Dictionary:
			var migrated := (d["settings"] as Dictionary).duplicate()
			if not migrated.has("wave_scale_level"):
				migrated["wave_scale_level"] = int(d.get("wave_scale_level", 2))
			if not migrated.has("wind_from_deg"):
				migrated["wind_from_deg"] = loaded_wind_deg
			if not migrated.has("wind_beaufort_level"):
				migrated["wind_beaufort_level"] = GameState.wind_beaufort_level
			if not migrated.has("wave_override_enabled"):
				migrated["wave_override_enabled"] = loaded_wave_override
			if not migrated.has("event_pacing_mode"):
				migrated["event_pacing_mode"] = loaded_pacing
			GameState.import_settings_dict(migrated, false)
		else:
			var default_bs := GameState.is_mobile_platform()
			var legacy_cfg := {
				"graphics_quality": int(d.get("graphics_quality", 1)),
				"resolution_3d_scale": float(d.get("resolution_3d_scale", GameState.resolution_3d_scale)),
				"fps_cap": int(d.get("fps_cap", 30 if GameState.is_mobile_platform() else 60)),
				"ocean_battery_saver": bool(d.get("ocean_battery_saver", default_bs)),
				"ocean_battery_saver_user_disabled": bool(d.get("ocean_battery_saver_user_disabled", false)),
				"virtual_joystick_enabled": bool(d.get("show_virtual_joystick", OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())),
				"show_perf_analog_hud": bool(d.get("show_perf_analog_hud", false)),
				"touch_sensitivity": float(d.get("touch_sensitivity", 1.0)),
				"master_volume": float(d.get("master_volume", 0.85)),
				"wave_scale_level": int(d.get("wave_scale_level", 2)),
				"wind_from_deg": loaded_wind_deg,
				"wind_beaufort_level": GameState.wind_beaufort_level,
				"wave_override_enabled": loaded_wave_override,
				"event_pacing_mode": loaded_pacing,
				"auto_play_intro_cinematic": bool(d.get("auto_play_intro_cinematic", GameState.auto_play_intro_cinematic)),
				"has_watched_intro_cinematic": bool(d.get("has_watched_intro_cinematic", GameState.has_watched_intro_cinematic)),
			}
			GameState.import_settings_dict(legacy_cfg, false)
		GameState.save_settings()
		# Restore active CLI test flags for this session without saving them to disk!
		if prev_cli_joy and not GameState.show_virtual_joystick:
			GameState._cli_force_joystick = true
			GameState.show_virtual_joystick = prev_joy_live
		if prev_cli_perf and not GameState.show_perf_analog_hud:
			GameState._cli_force_perf_hud = true
			GameState.show_perf_analog_hud = prev_perf_live
		if prev_cli_scale:
			GameState._cli_force_hud_scale = true
			GameState._loading_settings = true
			GameState.apply_hud_ui_scale(prev_scale_live, false)
			GameState._loading_settings = false
		GameState._wind_auto_boosted_from = loaded_auto_boosted_from
		if OceanPhysics != null and OceanPhysics.has_method("snap_wind_to_target"):
			OceanPhysics.snap_wind_to_target()
	GameState.set_time_speed_multiplier(float(d.get("time_speed", 1.0)))
	if GameState.has_signal("calendar_date_changed") and GameState.has_method("get_calendar_date"):
		GameState.calendar_date_changed.emit(GameState.get_calendar_date())
	GameState.commander_stats_changed.emit()

	# 2. PlayerCommander position & yaw (V5.0 safe land/deck validation + [MEDIUM-8] direct water-surface swim restore!)
	if is_instance_valid(_player):
		var pp: Variant = d.get("player_pos")
		if pp is Array and (pp as Array).size() == 3:
			var raw_loaded := Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
			var saved_is_swim := bool(d.get("is_swimming", false))
			var restore_swim := saved_is_swim and last_loaded_active_vehicle.is_empty() and not _is_trapped_in_dry_core_for_swim(raw_loaded)
			var pos := _resolve_safe_exterior_pos(raw_loaded, restore_swim)
			var yaw := float(d.get("player_yaw", 2.78))
			if not is_finite(yaw):
				yaw = 2.78
			if _player.has_method("teleport_to"):
				_player.call("teleport_to", pos, yaw)
			else:
				_player.global_position = pos
				_player.rotation.y = yaw
			if restore_swim:
				if _player.has_method("prepare_overboard_swim"):
					_player.call("prepare_overboard_swim")
				if _player.has_method("is_player_active") and bool(_player.call("is_player_active")) and _player.has_method("_set_swimming"):
					_player.call("_set_swimming", true)
		else:
			var fallback_p := Vector3(118.0, 2.95, -118.5)
			if _player.has_method("teleport_to"):
				_player.call("teleport_to", fallback_p, 2.801)
			else:
				_player.global_position = fallback_p
				_player.rotation.y = 2.801

	# 3. CommanderJeep UAZ-469 (always cancel Orderly, validate finite land/pier coords, unfreeze & zero velocities!)
	if is_instance_valid(_jeep):
		if _jeep.has_method("cancel_orderly"):
			_jeep.call("cancel_orderly")
		var target_jpos := CommanderJeep.SPAWN_POS
		var target_jyaw := CommanderJeep.SPAWN_YAW
		var jv: Variant = d.get("jeep")
		if jv is Dictionary:
			var jd := jv as Dictionary
			var jp: Variant = jd.get("pos")
			if jp is Array and (jp as Array).size() == 3:
				var jpa := jp as Array
				if (
					(jpa[0] is float or jpa[0] is int)
					and (jpa[1] is float or jpa[1] is int)
					and (jpa[2] is float or jpa[2] is int)
				):
					var loaded_jpos := Vector3(float(jpa[0]), float(jpa[1]), float(jpa[2]))
					var raw_jyaw: Variant = jd.get("yaw", CommanderJeep.SPAWN_YAW)
					var loaded_jyaw := float(raw_jyaw) if (raw_jyaw is float or raw_jyaw is int) else CommanderJeep.SPAWN_YAW
					if _is_valid_jeep_pos(loaded_jpos):
						var safe_jy := _resolve_safe_vehicle_restore_y(_jeep, loaded_jpos.x, loaded_jpos.y, loaded_jpos.z, 2.52)
						target_jpos = Vector3(loaded_jpos.x, safe_jy, loaded_jpos.z)
						target_jyaw = loaded_jyaw if is_finite(loaded_jyaw) else CommanderJeep.SPAWN_YAW
		_jeep.visible = true
		if _jeep is RigidBody3D:
			var jrb := _jeep as RigidBody3D
			jrb.freeze = false
			jrb.sleeping = false
			jrb.linear_velocity = Vector3.ZERO
			jrb.angular_velocity = Vector3.ZERO
		_jeep.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, target_jyaw, 0.0)), target_jpos)

	# 3B. KamAZ-65224 6x6 Military Logistics Truck (validate dry-land/paved coords, backward-compatible with older saves!)
	var kmz_load := _resolve_kamaz_node()
	if is_instance_valid(kmz_load):
		var kv: Variant = d.get("kamaz")
		if kv is Dictionary and not (kv as Dictionary).is_empty():
			var kd := kv as Dictionary
			var target_kpos := KAMAZ_SPAWN_POS
			var target_kyaw := KAMAZ_SPAWN_YAW
			var kp_v: Variant = kd.get("pos")
			if kp_v is Array and (kp_v as Array).size() == 3:
				var kpa := kp_v as Array
				if (
					(kpa[0] is float or kpa[0] is int)
					and (kpa[1] is float or kpa[1] is int)
					and (kpa[2] is float or kpa[2] is int)
				):
					var loaded_kpos := Vector3(float(kpa[0]), float(kpa[1]), float(kpa[2]))
					var raw_kyaw: Variant = kd.get("yaw", KAMAZ_SPAWN_YAW)
					var loaded_kyaw := float(raw_kyaw) if (raw_kyaw is float or raw_kyaw is int) else KAMAZ_SPAWN_YAW
					if _is_valid_jeep_pos(loaded_kpos):
						var safe_ky := _resolve_safe_vehicle_restore_y(kmz_load, loaded_kpos.x, loaded_kpos.y, loaded_kpos.z, 2.60)
						target_kpos = Vector3(loaded_kpos.x, safe_ky, loaded_kpos.z)
						target_kyaw = loaded_kyaw if is_finite(loaded_kyaw) else KAMAZ_SPAWN_YAW
			var clean_kd: Dictionary = {
				"pos": [target_kpos.x, target_kpos.y, target_kpos.z],
				"yaw": target_kyaw,
				"headlights": bool(kd.get("headlights", false)),
				"cargo_loaded": bool(kd.get("cargo_loaded", false)),
				"cargo_label": str(kd.get("cargo_label", "")),
			}
			if kd.has("lights_override"):
				var raw_lo: Variant = kd.get("lights_override", -1)
				if raw_lo is int or raw_lo is float:
					clean_kd["lights_override"] = clampi(int(raw_lo), -1, 1)
			kmz_load.visible = true
			if kmz_load.has_method("import_save_dict"):
				kmz_load.call("import_save_dict", clean_kd)
			else:
				if kmz_load is RigidBody3D:
					var krb := kmz_load as RigidBody3D
					krb.freeze = false
					krb.sleeping = false
					krb.linear_velocity = Vector3.ZERO
					krb.angular_velocity = Vector3.ZERO
				kmz_load.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, target_kyaw, 0.0)), target_kpos)
		else:
			kmz_load.visible = true
			if kmz_load.has_method("reset_to_spawn"):
				kmz_load.call("reset_to_spawn")
			else:
				if kmz_load is RigidBody3D:
					var krb2 := kmz_load as RigidBody3D
					krb2.freeze = false
					krb2.sleeping = false
					krb2.linear_velocity = Vector3.ZERO
					krb2.angular_velocity = Vector3.ZERO
				kmz_load.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, KAMAZ_SPAWN_YAW, 0.0)), KAMAZ_SPAWN_POS)

	# 4. Fleet & Vessels
	var vv: Variant = d.get("vessels")
	if is_instance_valid(_surface_fleet) and _surface_fleet.has_method("reset_for_session_sync"):
		_surface_fleet.call("reset_for_session_sync")

	if vv is Dictionary:
		var vd := vv as Dictionary
		if is_instance_valid(_cq_boat):
			var cd_clean: Dictionary = {}
			if vd.get("cq01") is Dictionary:
				var cd := vd["cq01"] as Dictionary
				var cp: Variant = cd.get("pos")
				var cpos_ok := false
				var cpos_vec := Vector3.ZERO
				if cp is Array and (cp as Array).size() == 3:
					var cpa := cp as Array
					if (cpa[0] is float or cpa[0] is int) and (cpa[1] is float or cpa[1] is int) and (cpa[2] is float or cpa[2] is int):
						cpos_vec = Vector3(float(cpa[0]), float(cpa[1]), float(cpa[2]))
						cpos_ok = is_finite(cpos_vec.x) and is_finite(cpos_vec.y) and is_finite(cpos_vec.z)
				var cyaw := float(cd.get("yaw", -PI * 0.25))
				if not is_finite(cyaw):
					cyaw = -PI * 0.25
				if cpos_ok:
					cd_clean = {
						"pos": [cpos_vec.x, cpos_vec.y, cpos_vec.z],
						"yaw": cyaw,
					}
			if _cq_boat.has_method("restore_save_state"):
				_cq_boat.call("restore_save_state", cd_clean)
			elif not cd_clean.is_empty():
				var cp_arr: Array = cd_clean["pos"]
				_cq_boat.global_position = Vector3(float(cp_arr[0]), float(cp_arr[1]), float(cp_arr[2]))
				var cyaw_v := float(cd_clean["yaw"])
				_cq_boat.set("_yaw", cyaw_v)
				_cq_boat.set("_speed_mps", 0.0)
				_cq_boat.rotation = Vector3(0.0, cyaw_v, 0.0)

		if is_instance_valid(_ssn189):
			if vd.get("ssn189") is Dictionary:
				var sd := _migrate_legacy_ssn189_save_dict(vd["ssn189"] as Dictionary, saved_schema_version)
				var sp: Variant = sd.get("pos")
				var spos_vec := Vector3(133.5, 0.0, 58.0)
				if sp is Array and (sp as Array).size() == 3:
					var spa := sp as Array
					if (spa[0] is float or spa[0] is int) and (spa[1] is float or spa[1] is int) and (spa[2] is float or spa[2] is int):
						var cand_sp := Vector3(float(spa[0]), float(spa[1]), float(spa[2]))
						if is_finite(cand_sp.x) and is_finite(cand_sp.y) and is_finite(cand_sp.z):
							spos_vec = cand_sp
				var syaw := float(sd.get("yaw", PI))
				if not is_finite(syaw):
					syaw = PI
				var sdepth := float(sd.get("depth", 0.0))
				if not is_finite(sdepth):
					sdepth = 0.0
				sdepth = clampf(sdepth, 0.0, 250.0)
				var stdepth := float(sd.get("target_depth", sdepth))
				if not is_finite(stdepth):
					stdepth = sdepth
				stdepth = clampf(stdepth, 0.0, 250.0)
				_ssn189.global_position = spos_vec
				_ssn189.set("_yaw", syaw)
				_ssn189.rotation.y = syaw
				_ssn189.set("_current_depth", sdepth)
				_ssn189.set("_target_depth", stdepth)
				_ssn189.set("_speed_mps", 0.0)
				GameState.sub_pos = Vector2(spos_vec.x, spos_vec.z)
				GameState.sub_depth = sdepth
				if _ssn189.has_method("clear_interior_walk_and_throttle"):
					_ssn189.call("clear_interior_walk_and_throttle")
				else:
					_ssn189.set("_is_walking_interior", false)
				if _ssn189.has_method("restore_autopilot_state"):
					_ssn189.call("restore_autopilot_state", {
						"autopilot": bool(sd.get("autopilot", false)),
						"ap_phase": int(sd.get("ap_phase", 2 if bool(sd.get("autopilot", false)) else 0)),
						"ap_wp_idx": int(sd.get("ap_wp_idx", 0)),
						"ap_route_id": str(sd.get("ap_route_id", "patrol")),
						"ap_mission_label": str(sd.get("ap_label", "Neo Cầu Nhánh 2 Tây")),
					})
				else:
					_ssn189.set("autopilot_mission", bool(sd.get("autopilot", false)))
					_ssn189.set("_ap_mission_label", str(sd.get("ap_label", "Neo Cầu Nhánh 2 Tây")))
			else:
				_reset_ssn189_to_berth()

		if is_instance_valid(_surface_fleet) and vd.get("surface_fleet") is Dictionary:
			var sf := vd["surface_fleet"] as Dictionary
			# V4.0 Wave 2: Safely ignore legacy V3 hq015_* / hq377_* save keys!
			if _surface_fleet.has_method("restore_fleet_save_state"):
				_surface_fleet.call("restore_fleet_save_state", sf)
			_surface_fleet.set("_hq561_urgent_timer", float(sf.get("hq561_urgent", 0.0)))

		if is_instance_valid(_helicopter):
			var pad_i := clampi(int(vd.get("ec225_pad", 0)), 0, 3) if vd.has("ec225_pad") else 0
			if _helicopter.has_method("restore_to_pad"):
				_helicopter.call("restore_to_pad", pad_i)
			else:
				_helicopter.set("_current_pad", pad_i)
				if pad_i == 2:
					_helicopter.global_position = Vector3(220.0, 24.50, 2600.0)
				elif pad_i == 1:
					_helicopter.global_position = HelicopterEC225.PAD_DK1
				else:
					_helicopter.global_position = HelicopterEC225.PAD_TRUONG_SA
	else:
		if is_instance_valid(_cq_boat) and _cq_boat.has_method("restore_save_state"):
			_cq_boat.call("restore_save_state", {})
		if is_instance_valid(_ssn189):
			_reset_ssn189_to_berth()
		if is_instance_valid(_helicopter):
			if _helicopter.has_method("restore_to_pad"):
				_helicopter.call("restore_to_pad", 0)
			else:
				_helicopter.set("_current_pad", 0)
				_helicopter.global_position = HelicopterEC225.PAD_TRUONG_SA

	if is_instance_valid(_fishing_town) and _fishing_town.has_method("reset_fleet_for_session"):
		_fishing_town.call("reset_fleet_for_session")

	if is_instance_valid(_csb8002) and _csb8002.has_method("restore_save_state"):
		var csb_data: Dictionary = {}
		if vv is Dictionary and (vv as Dictionary).get("csb8002") is Dictionary:
			csb_data = (vv as Dictionary)["csb8002"] as Dictionary
		elif d.get("csb8002") is Dictionary:
			csb_data = d["csb8002"] as Dictionary
		if csb_data.is_empty():
			# 100% safe when loading legacy V3 / Wave-2 saves lacking "csb8002": reset cleanly to Finger Pier 3 East berth!
			csb_data = {
				"moored": true,
				"autopilot": false,
				"ap_mode": "",
				"ap_phase": 0,
				"ap_label": "Neo Cầu Cảng 3",
			}
		_csb8002.call("restore_save_state", csb_data)

	if is_instance_valid(_csb_rhib_cano) and _csb_rhib_cano.has_method("restore_save_state"):
		var rhib_data: Dictionary = {}
		if vv is Dictionary and (vv as Dictionary).get("csb_rhib") is Dictionary:
			rhib_data = (vv as Dictionary)["csb_rhib"] as Dictionary
		_csb_rhib_cano.call("restore_save_state", rhib_data)

	if is_instance_valid(_csb8005):
		if _csb8005.has_method("reset_hull_cutout_for_session"):
			_csb8005.call("reset_hull_cutout_for_session")
		if _csb8005.has_method("restore_save_state"):
			var csb5_data: Dictionary = {}
			if vv is Dictionary and (vv as Dictionary).get("csb8005") is Dictionary:
				csb5_data = (vv as Dictionary)["csb8005"] as Dictionary
			elif d.get("csb8005") is Dictionary:
				csb5_data = d["csb8005"] as Dictionary
			if csb5_data.is_empty():
				# 100% backward compatible with legacy saves lacking "csb8005": berth cleanly at Finger Pier 3 West!
				csb5_data = {
					"moored": true,
					"autopilot": false,
					"ap_mode": "",
					"ap_label": "Neo Cầu Cảng 3 Tây",
				}
			_csb8005.call("restore_save_state", csb5_data)

	if is_instance_valid(_csb8005_rhib) and _csb8005_rhib.has_method("restore_save_state"):
		var rhib5_data: Dictionary = {}
		if vv is Dictionary and (vv as Dictionary).get("csb8005_rhib") is Dictionary:
			rhib5_data = (vv as Dictionary)["csb8005_rhib"] as Dictionary
		_csb8005_rhib.call("restore_save_state", rhib5_data)

	if is_instance_valid(_hq179):
		if _hq179.has_method("exit_cic_live_cam"):
			_hq179.call("exit_cic_live_cam")
		if _hq179.has_method("clear_interior_suspend"):
			_hq179.call("clear_interior_suspend")
		if _hq179.has_method("import_save_dict"):
			var hq179_data: Dictionary = {}
			if vv is Dictionary and (vv as Dictionary).get("hq179") is Dictionary:
				hq179_data = (vv as Dictionary)["hq179"] as Dictionary
			elif d.get("hq179") is Dictionary:
				hq179_data = d["hq179"] as Dictionary
			if hq179_data.is_empty():
				# 100% backwards-compatible with v4/v5/v6/v7.1 saves lacking "hq179": reset cleanly to Outer Frigate Pier berth!
				hq179_data = {
					"x": HQ179Vessel.HOME_BERTH_POS.x,
					"z": HQ179Vessel.HOME_BERTH_POS.z,
					"yaw": HQ179Vessel.HOME_BERTH_YAW,
					"eot": 0.0,
					"ka27": {},
				}
				_hq179.call("import_save_dict", hq179_data)
				if _hq179.has_method("reload_all_weapons"):
					_hq179.call("reload_all_weapons", true)
			else:
				hq179_data = _migrate_legacy_hq179_save_dict(hq179_data)
				_hq179.call("import_save_dict", hq179_data)

	if is_instance_valid(_hq179_boat) and _hq179_boat.has_method("import_save_dict"):
		var hq179_boat_data: Dictionary = {}
		if vv is Dictionary and (vv as Dictionary).get("hq179_boat") is Dictionary:
			hq179_boat_data = (vv as Dictionary)["hq179_boat"] as Dictionary
		elif d.get("hq179_boat") is Dictionary:
			hq179_boat_data = d["hq179_boat"] as Dictionary
		_hq179_boat.call("import_save_dict", hq179_boat_data)

	if is_instance_valid(_marine_base):
		_marine_base.set("_manual_alert_remaining", 0.0)
	if is_instance_valid(_living_ai) and _living_ai.has_method("reset_for_session"):
		_living_ai.call("reset_for_session")

	var sar_restore_tree := get_tree()
	if sar_restore_tree != null:
		var sar_restore_node := sar_restore_tree.get_first_node_in_group("maritime_sar_manager")
		if sar_restore_node != null and is_instance_valid(sar_restore_node) and sar_restore_node.has_method("restore_save_state"):
			sar_restore_node.call("restore_save_state", {
				"completed_count": maxi(0, int(d.get("sar_completed_count", 0))),
				"mission_seq": maxi(0, int(d.get("sar_mission_seq", 0))),
			})

	# 5. IslandCommandManager (restore garrison order, civic tasks, logistics routes, approvals, personnel & v9 patrol missions!)
	var cm_v: Variant = d.get("command_mgr")
	var top_pm_v: Variant = d.get("patrol_missions")
	var patrol_restored_via_cmd := false
	if IslandCommandManager != null:
		if IslandCommandManager.has_method("deserialize_state"):
			var cm_payload: Dictionary = (cm_v as Dictionary).duplicate(false) if cm_v is Dictionary else {}
			if not cm_payload.has("patrol_missions") and top_pm_v is Dictionary and not (top_pm_v as Dictionary).is_empty():
				cm_payload["patrol_missions"] = top_pm_v as Dictionary
			IslandCommandManager.call("deserialize_state", cm_payload)
			patrol_restored_via_cmd = true
		elif cm_v is Dictionary:
			var cm := cm_v as Dictionary
			var done_arr: Array = cm.get("civic_done", [])
			var dismissed_arr: Array = cm.get("civic_dismissed", [])
			for t in IslandCommandManager.civic_tasks:
				var tid := str(t.get("id", ""))
				if done_arr.has(tid):
					t["status"] = "done"
				elif dismissed_arr.has(tid):
					t["status"] = "dismissed"
				else:
					t["status"] = "active"
			var saved_ord := str(cm.get("active_order", ""))
			var saved_timer := float(cm.get("active_order_timer", 45.0 if not saved_ord.is_empty() else 0.0))
			IslandCommandManager._last_urgent_supply_day = int(cm.get("last_urgent_supply_day", -1))
			IslandCommandManager.restore_garrison_order(saved_ord, saved_timer, true)
			IslandCommandManager.civic_tasks_changed.emit()
		else:
			for t in IslandCommandManager.civic_tasks:
				t["status"] = "active"
			IslandCommandManager._last_urgent_supply_day = -1
			IslandCommandManager.clear_garrison_order_silent()
			IslandCommandManager.civic_tasks_changed.emit()

		# Ensure KamAZ cargo bed visual stays synchronized with active TO_DROPOFF logistics mission
		if is_instance_valid(kmz_load) and kmz_load.has_method("set_cargo_visual_loaded") and IslandCommandManager.has_method("get_active_logistics_mission"):
			var act_m_v: Variant = IslandCommandManager.call("get_active_logistics_mission")
			if act_m_v is Dictionary:
				var act_m := act_m_v as Dictionary
				if str(act_m.get("stage", "")) == "TO_DROPOFF":
					kmz_load.call("set_cargo_visual_loaded", true, str(act_m.get("cargo_label", "")))

		# V8.2.0: Sync deserialized military ranks, 3D shoulder boards & reassigned duty posts onto live NPCs!
		if is_instance_valid(_living_ai):
			var live_npcs_v: Variant = _living_ai.get("npcs")
			if live_npcs_v is Array and not (live_npcs_v as Array).is_empty():
				if IslandCommandManager.has_method("register_military_roster"):
					IslandCommandManager.call("register_military_roster", live_npcs_v as Array)
			if _living_ai.has_method("apply_schedule_for_hour"):
				_living_ai.call("apply_schedule_for_hour", GameState.time_of_day, true)

	# 6. IslandLifeEvents (always invoke import_save_dict so active storm/rainbow clears cleanly!)
	var le_v: Variant = d.get("life_events")
	if IslandLifeEvents != null:
		IslandLifeEvents.import_save_dict(le_v as Dictionary if le_v is Dictionary else {})

	# 7. OilGasManager & Offshore Oil Fleet (V8.4.0 + V14.0.0 Schema v14 - 100% backwards-compatible with v1-v13 saves!)
	var export_tanker_load := _resolve_oil_export_tanker_node()
	if is_instance_valid(export_tanker_load) and export_tanker_load.has_method("reset_for_new_game"):
		export_tanker_load.call("reset_for_new_game")
	var ahts_load := _resolve_oil_ahts_node()
	if is_instance_valid(ahts_load) and ahts_load.has_method("reset_for_new_game"):
		ahts_load.call("reset_for_new_game")

	var og_v: Variant = d.get("oil_gas")
	if OilGasManager != null:
		if og_v is Dictionary and not (og_v as Dictionary).is_empty():
			if OilGasManager.has_method("deserialize_state"):
				OilGasManager.call("deserialize_state", og_v as Dictionary)
		elif OilGasManager.has_method("reset_for_new_game"):
			OilGasManager.call("reset_for_new_game")
		if IslandLifeEvents != null:
			IslandLifeEvents._oil_blowout_was_active = bool(OilGasManager.get("blowout_alert_active"))

	var psv_load := _resolve_psv_node()
	if is_instance_valid(psv_load) and psv_load.has_method("import_save_dict"):
		var psv_data: Dictionary = {}
		if vv is Dictionary and (vv as Dictionary).get("psv_supply") is Dictionary:
			psv_data = (vv as Dictionary)["psv_supply"] as Dictionary
		elif d.get("vehicles") is Dictionary and (d["vehicles"] as Dictionary).get("psv_supply") is Dictionary:
			psv_data = (d["vehicles"] as Dictionary)["psv_supply"] as Dictionary
		elif d.get("psv_supply") is Dictionary:
			psv_data = d["psv_supply"] as Dictionary
		if psv_data.is_empty():
			psv_data = {"state": "BERT_PORT"}
		psv_load.call("import_save_dict", psv_data)

	if not patrol_restored_via_cmd:
		var pm_load_tree := get_tree()
		if pm_load_tree != null:
			var pm_load_node := pm_load_tree.get_first_node_in_group("patrol_mission_manager")
			if pm_load_node != null and is_instance_valid(pm_load_node):
				var fallback_pm_data: Dictionary = {}
				if top_pm_v is Dictionary and not (top_pm_v as Dictionary).is_empty():
					fallback_pm_data = top_pm_v as Dictionary
				elif cm_v is Dictionary and (cm_v as Dictionary).get("patrol_missions") is Dictionary:
					fallback_pm_data = (cm_v as Dictionary)["patrol_missions"] as Dictionary
				if not fallback_pm_data.is_empty() and pm_load_node.has_method("deserialize_state"):
					pm_load_node.call("deserialize_state", fallback_pm_data)
				elif pm_load_node.has_method("reset_for_new_game"):
					pm_load_node.call("reset_for_new_game")

	# 8. HQMeetingManager (V12.0.0 Schema v12 — 100% backwards-compatible with v1..v11 saves!)
	var meet_load_tree := get_tree()
	if meet_load_tree != null:
		var meet_load_node := meet_load_tree.get_first_node_in_group("hq_meeting_manager")
		if meet_load_node != null and is_instance_valid(meet_load_node):
			var meet_v: Variant = d.get("meetings")
			if meet_v is Dictionary and not (meet_v as Dictionary).is_empty():
				if meet_load_node.has_method("import_save_dict"):
					meet_load_node.call("import_save_dict", meet_v as Dictionary)
			elif meet_load_node.has_method("reset_for_new_game"):
				meet_load_node.call("reset_for_new_game")

		# 9. NPCSocialMemory (V13.0.0 Schema v13 - 100% backward-compatible with v1..v12 saves!)
		var social_load_node: Node = meet_load_tree.get_first_node_in_group("npc_social_memory")
		if social_load_node != null and is_instance_valid(social_load_node):
			var sm_load_v: Variant = d.get("social_memory")
			if d.has("social_memory") and sm_load_v is Dictionary:
				if social_load_node.has_method("import_save_dict"):
					social_load_node.call("import_save_dict", sm_load_v as Dictionary)
			elif social_load_node.has_method("reset_for_new_game"):
				social_load_node.call("reset_for_new_game")

	# 10. DailyLifeDirector & PhysicalOperationsDirector (V15.0.0 Schema v15 - 100% backward-compatible with v1..v14 saves!)
	var dl_load_node: Node = get_node_or_null("/root/DailyLifeDirector")
	if dl_load_node != null and is_instance_valid(dl_load_node):
		var dl_load_v: Variant = d.get("daily_life")
		if d.has("daily_life") and dl_load_v is Dictionary:
			if dl_load_node.has_method("import_save_dict"):
				dl_load_node.call("import_save_dict", dl_load_v as Dictionary)
		elif dl_load_node.has_method("reset_for_new_game"):
			dl_load_node.call("reset_for_new_game")

	var po_load_node: Node = get_node_or_null("/root/PhysicalOperationsDirector")
	if po_load_node != null and is_instance_valid(po_load_node):
		var po_load_v: Variant = d.get("physical_ops")
		if d.has("physical_ops") and po_load_v is Dictionary:
			if po_load_node.has_method("import_save_dict"):
				po_load_node.call("import_save_dict", po_load_v as Dictionary)
		elif po_load_node.has_method("reset_for_new_game"):
			po_load_node.call("reset_for_new_game")

	_gameplay_started = true
	load_completed.emit(true)
	return true


func _sanitize_legacy_icon_id(raw_icon: String, fallback_label: String) -> String:
	var trimmed := raw_icon.strip_edges()
	var is_ascii_id := not trimmed.is_empty()
	if is_ascii_id:
		for i in range(trimmed.length()):
			var ch := trimmed.unicode_at(i)
			var ok_ch := (ch >= 48 and ch <= 57) or (ch >= 65 and ch <= 90) or (ch >= 97 and ch <= 122) or ch == 95 or ch == 45
			if not ok_ch:
				is_ascii_id = false
				break
	if is_ascii_id:
		if UIIcons != null and UIIcons.has_method("resolve_icon_id"):
			return str(UIIcons.call("resolve_icon_id", trimmed))
		return trimmed.to_lower()
	if UIIcons != null and UIIcons.has_method("infer_icon_from_text") and not fallback_label.is_empty():
		return str(UIIcons.call("infer_icon_from_text", fallback_label))
	return "gps"


func _resolve_safe_vehicle_restore_y(veh_node: Node3D, x: float, loaded_y: float, z: float, fallback_min_y: float) -> float:
	var world: World3D = null
	if veh_node != null and is_instance_valid(veh_node) and veh_node.is_inside_tree():
		world = veh_node.get_world_3d()
	if world == null and _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		world = _player.get_world_3d()
	if world != null:
		var space := world.direct_space_state
		if space != null:
			var exclude_rids: Array[RID] = []
			if veh_node is CollisionObject3D:
				exclude_rids.append((veh_node as CollisionObject3D).get_rid())
			if _jeep is CollisionObject3D and is_instance_valid(_jeep):
				var jrid: RID = (_jeep as CollisionObject3D).get_rid()
				if not exclude_rids.has(jrid):
					exclude_rids.append(jrid)
			var kmz_ref := _resolve_kamaz_node()
			if kmz_ref is CollisionObject3D and is_instance_valid(kmz_ref):
				var krid: RID = (kmz_ref as CollisionObject3D).get_rid()
				if not exclude_rids.has(krid):
					exclude_rids.append(krid)
			if _player is CollisionObject3D and is_instance_valid(_player):
				var prid: RID = (_player as CollisionObject3D).get_rid()
				if not exclude_rids.has(prid):
					exclude_rids.append(prid)
			var start_y := maxf(loaded_y, 6.0) + 4.0
			var ray_q := PhysicsRayQueryParameters3D.create(Vector3(x, start_y, z), Vector3(x, -2.0, z), 1, exclude_rids)
			var hit := space.intersect_ray(ray_q)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"] as Vector3
				var hit_norm: Vector3 = hit.get("normal", Vector3.UP) as Vector3
				if hit_pos.is_finite() and hit_pos.y > loaded_y + 1.5 and hit_pos.y > 4.2:
					ray_q.from = Vector3(x, loaded_y + 1.2, z)
					hit = space.intersect_ray(ray_q)
					if not hit.is_empty():
						hit_pos = hit["position"] as Vector3
						hit_norm = hit.get("normal", Vector3.UP) as Vector3
				if not hit.is_empty() and hit_pos.is_finite() and hit_pos.y >= 1.5 and hit_norm.y > 0.5:
					return maxf(loaded_y, hit_pos.y + 0.04)
	return maxf(loaded_y, fallback_min_y)


func _reset_ssn189_to_berth() -> void:
	if not is_instance_valid(_ssn189):
		return
	if _ssn189.has_method("reset_for_session"):
		_ssn189.call("reset_for_session")
		return
	_ssn189.global_position = Vector3(133.5, 0.0, 58.0)
	_ssn189.set("_yaw", PI)
	_ssn189.rotation = Vector3(0.0, PI, 0.0)
	_ssn189.set("_current_depth", 0.0)
	_ssn189.set("_target_depth", 0.0)
	_ssn189.set("_speed_mps", 0.0)
	GameState.sub_pos = Vector2(133.5, 58.0)
	GameState.sub_depth = 0.0
	if _ssn189.has_method("clear_interior_walk_and_throttle"):
		_ssn189.call("clear_interior_walk_and_throttle")
	else:
		_ssn189.set("_is_walking_interior", false)
	if _ssn189.has_method("restore_autopilot_state"):
		_ssn189.call("restore_autopilot_state", {
			"autopilot": false,
			"ap_phase": 0,
			"ap_wp_idx": 0,
			"ap_route_id": "patrol",
			"ap_mission_label": "Neo Cầu Nhánh 2 Tây",
		})


func _is_on_harbor_pier_strip(wx: float, wz: float, include_pedestrian_only: bool = false) -> bool:
	# 1. South Naval Causeway [6..22, -112..-9.5] (+ guard booth pad [4..7.2, -17.6..-14])
	if wx >= 5.5 and wx <= 22.5 and wz >= -112.0 and wz <= -9.5:
		return true
	# 2. Main Naval Pier 1 + Extended Naval Spine [10..250, -10..6]
	if wx >= 9.5 and wx <= 250.5 and wz >= -10.5 and wz <= 6.5:
		return true
	# 3. Finger Pier 2 [142..158, 6..100]
	if wx >= 141.5 and wx <= 158.5 and wz >= 5.5 and wz <= 100.5:
		return true
	# 4. Finger Pier 3 [210..226, 6..108]
	if wx >= 209.5 and wx <= 226.5 and wz >= 5.5 and wz <= 108.5:
		return true
	# 5. Zone B Heavy Technical Apron [250..354, -14..14]
	if wx >= 249.5 and wx <= 354.5 and wz >= -14.5 and wz <= 14.5:
		return true
	# 6. SE Breakwater Arm [346..362, 14..118] & South Harbor Entrance Spur [322..362, 110..124]
	if wx >= 345.5 and wx <= 362.5 and wz >= 13.5 and wz <= 118.5:
		return true
	if wx >= 321.5 and wx <= 362.5 and wz >= 109.5 and wz <= 124.5:
		return true
	# 7. Flagship Approach Trestle [354..402, -10..4] & Relocated Outer Frigate Pier [402..420, -10..150]
	if wx >= 353.5 and wx <= 402.5 and wz >= -10.5 and wz <= 4.5:
		return true
	if wx >= 401.5 and wx <= 420.5 and wz >= -10.5 and wz <= 150.5:
		return true
	# 8. West Mainland Port Causeway Promenade [-31..-17, -112..-47.5], Mainland Quay [-110..-16.9, -48..-32] & Terminal Apron [-74..-38, -56..-48]
	if wx >= -31.5 and wx <= -16.5 and wz >= -112.0 and wz <= -47.5:
		return true
	if wx >= -110.5 and wx <= -16.5 and wz >= -48.5 and wz <= -31.5:
		return true
	if wx >= -74.5 and wx <= -37.5 and wz >= -56.5 and wz <= -47.5:
		return true
	# 9. SW Fishing Lock Main Quay [-245..-148, -138..-118], North Connector Ramp [-193..-179, -146..-137] & Jetty Spur [-214..-206, -118..-74]
	if wx >= -245.5 and wx <= -147.5 and wz >= -138.5 and wz <= -117.5:
		return true
	if wx >= -193.0 and wx <= -179.0 and wz >= -146.0 and wz <= -137.0:
		return true
	if wx >= -214.5 and wx <= -205.5 and wz >= -118.5 and wz <= -73.5:
		return true

	if include_pedestrian_only:
		# CQ-01 Boarding Step [101..111, -12.7..-10.0]
		if wx >= 100.8 and wx <= 111.2 and wz >= -12.8 and wz <= -9.8:
			return true
		# Floating Drydock Bridge & Pontoon/Wing-Walls [292..314, 14..96]
		if wx >= 291.8 and wx <= 314.2 and wz >= 14.0 and wz <= 96.2:
			return true
		# SW Fishing Lock Rock Breakwater Arms & Walk Cap (strictly excluding inner dredged basin [-278..-155, -115..-49]!)
		if wx >= -279.5 and wx <= -244.5 and wz >= -139.5 and wz <= -126.5:
			return true
		if wx >= -291.5 and wx <= -278.5 and wz >= -139.5 and wz <= -90.5:
			return true
		if wx >= -291.5 and wx <= -278.5 and wz >= -65.5 and wz <= -47.5:
			return true
		if wx >= -291.5 and wx <= -141.5 and wz >= -48.5 and wz <= -35.5:
			return true
		if wx >= -154.5 and wx <= -141.5 and wz >= -118.5 and wz <= -47.5:
			return true
	return false


func _is_valid_jeep_pos(pos: Vector3) -> bool:
	if not pos.is_finite():
		return false
	if pos.y < 1.8 or pos.y > 16.0:
		return false
	# Valid Truong Sa Lon island plateau (dry land / roads / plaza / airfield)
	if OceanPhysics != null and OceanPhysics.has_method("get_normalized_island_t"):
		var t := float(OceanPhysics.call("get_normalized_island_t", pos.x, pos.z))
		if t <= 1.05 and pos.y >= 2.0:
			return true
	elif absf(pos.x) <= 320.0 and absf(pos.z + 240.0) <= 220.0 and pos.y >= 2.0:
		return true
	# Exact per-pier / causeway / quay concrete strips (never open harbor water!)
	if pos.y >= 2.2 and _is_on_harbor_pier_strip(pos.x, pos.z, false):
		return true
	return false


func _is_trapped_in_dry_core_for_swim(raw_pos: Vector3) -> bool:
	if not is_finite(raw_pos.x) or not is_finite(raw_pos.y) or not is_finite(raw_pos.z):
		return true
	var wx := raw_pos.x
	var wz := raw_pos.z
	var p2 := Vector2(wx, wz)

	# Dredged navigable water inside SW Fishing Lock is valid for swimming
	var in_lock_water := (wx >= -278.0 and wx <= -155.0 and wz >= -115.0 and wz <= -49.0)
	if not in_lock_water and OceanPhysics != null:
		if float(OceanPhysics.get_normalized_island_t(wx, wz)) <= 1.00:
			return true

	# Solid concrete harbor piers, breakwaters & HQ-179 Flagship Pier footprints
	if wx >= 10.0 and wx <= 250.0 and wz >= -12.7 and wz <= 6.0:
		return true
	if wx >= 142.0 and wx <= 158.0 and wz >= 6.0 and wz <= 100.0:
		return true
	if wx >= 210.0 and wx <= 226.0 and wz >= 6.0 and wz <= 108.0:
		return true
	if wx >= 250.0 and wx <= 354.0 and wz >= -14.0 and wz <= 14.0:
		return true
	if wx >= 346.0 and wx <= 362.0 and wz >= -14.0 and wz <= 124.0:
		return true
	if wx >= 322.0 and wx <= 362.0 and wz >= 110.0 and wz <= 124.0:
		return true
	if wx >= 354.0 and wx <= 402.0 and wz >= -10.0 and wz <= 4.0:
		return true
	if wx >= 402.0 and wx <= 420.0 and wz >= -10.0 and wz <= 150.0:
		return true
	if wx >= -110.0 and wx <= -16.9 and wz >= -48.0 and wz <= -32.0:
		return true
	if wx >= -16.9 and wx <= -9.5 and wz >= -36.5 and wz <= -25.0:
		return true

	# 6 Offshore islands dry land cores
	if OceanPhysics != null:
		for sm: Vector4 in OceanPhysics.SAT_ISLAND_MASKS:
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var ex := (wx - sm.x) / sm.z
			var ez := (wz - sm.y) / sm.w
			if ex * ex + ez * ez <= 0.96 * 0.96:
				return true

	# DK1/15 steel piling footprint
	if p2.distance_to(Vector2(1555.0, 1315.0)) <= 20.0 or p2.distance_to(Vector2(1555.0, 1285.0)) <= 13.0:
		return true

	# Offshore Oil Rig DAI HUNG-TS steel jacket piling footprint
	if absf(wx - 220.0) <= 18.0 and absf(wz - 2620.0) <= 15.0:
		return true

	return false


func _nearest_safe_harbor_pier(raw_pos: Vector3) -> Vector3:
	if not is_finite(raw_pos.x) or not is_finite(raw_pos.z):
		return Vector3(118.0, 2.95, -118.5)
	var p2 := Vector2(raw_pos.x, raw_pos.z)
	if p2.distance_to(Vector2(220.0, 2620.0)) <= 240.0:
		return Vector3(203.2, 3.35, 2620.0)
	if p2.distance_to(Vector2(1555.0, 1315.0)) <= 180.0:
		return Vector3(1555.0, 12.15, 1322.5)
	if p2.distance_to(Vector2(433.0, 65.0)) <= 130.0:
		return Vector3(416.5, 3.05, 65.0)
	if p2.distance_to(Vector2(236.5, 58.0)) <= 95.0:
		return Vector3(224.8, 2.95, 56.2)
	if p2.distance_to(Vector2(133.5, 58.0)) <= 65.0:
		return Vector3(144.2, 3.05, 52.0)
	if raw_pos.z > -45.0 and raw_pos.x > -95.0 and raw_pos.x < 140.0:
		return Vector3(58.0, 3.05, 2.2)
	if raw_pos.z > -145.0 and raw_pos.x <= -95.0 and raw_pos.x > -310.0:
		return Vector3(-174.0, 2.82, -120.2)
	return Vector3(118.0, 2.95, -118.5)


func _resolve_safe_exterior_pos(raw_pos: Vector3, is_swimming: bool = false) -> Vector3:
	if not is_finite(raw_pos.x) or not is_finite(raw_pos.y) or not is_finite(raw_pos.z):
		return Vector3(118.0, 2.95, -118.5)

	var p2 := Vector2(raw_pos.x, raw_pos.z)

	# [MEDIUM-8] Saved while swimming: restore directly onto live water surface (wave_y - 0.52m) or nearest safe pier if trapped in dry core!
	# NEVER keep a Y >= 2.8m storm wave crest height that drops the player from mid-air!
	if is_swimming:
		if _is_trapped_in_dry_core_for_swim(raw_pos):
			return _nearest_safe_harbor_pier(raw_pos)
		var r_swim := p2.length()
		if r_swim > 6800.0 and r_swim > 0.001:
			p2 = p2 * (6800.0 / r_swim)
		var wave_y := OceanPhysics.sample_wave_height(p2.x, p2.y) if (OceanPhysics != null and OceanPhysics.has_method("sample_wave_height")) else 0.0
		return Vector3(p2.x, wave_y - 0.52, p2.y)

	# 1. Valid DK1/15 boat-landing, stairs, working deck, helipad & Block-B position ([M11] y >= 2.8m!)
	var dk1_dist := p2.distance_to(Vector2(1555.0, 1300.0))
	if dk1_dist <= 56.0 and raw_pos.y >= 2.8 and raw_pos.y <= 24.0:
		return raw_pos

	# 1B. Valid Offshore Oil Rig DAI HUNG-TS decks (Boat Landing Y=3.2m, Production Y=12m, Main/CCR Y=18m, North Helideck Y=24.5m)
	if raw_pos.distance_to(Vector3(220.0, raw_pos.y, 2620.0)) <= 64.0 and raw_pos.y >= 2.8 and raw_pos.y <= 32.0:
		return raw_pos

	# 2. Valid Truong Sa Lon island plateau
	var island_t := OceanPhysics.get_normalized_island_t(raw_pos.x, raw_pos.z) if OceanPhysics != null else 0.0
	if island_t <= 1.00 and raw_pos.y >= 2.15 and raw_pos.y <= 32.0:
		return Vector3(raw_pos.x, maxf(raw_pos.y, 2.48), raw_pos.z)

	# 3. Valid exact per-pier / causeway / mole strips (never open harbor water or dredged fishing basin!)
	# Seamless v7.9.0 migration: player saved on legacy HQ-179 pier/gangway X(362..401.5), Z(4.5..150) relocates cleanly onto new pier exit!
	if raw_pos.x > 362.0 and raw_pos.x < 401.5 and raw_pos.z > 4.5 and raw_pos.z <= 150.0 and raw_pos.y >= 2.0 and raw_pos.y <= 18.0:
		return Vector3(416.5, 3.05, 65.0)
	var on_express_floating_pier := (raw_pos.x >= -17.1 and raw_pos.x <= -9.3 and raw_pos.z >= -36.7 and raw_pos.z <= -24.8)
	if on_express_floating_pier and raw_pos.y >= 1.25 and raw_pos.y <= 18.0:
		return raw_pos
	if _is_on_harbor_pier_strip(raw_pos.x, raw_pos.z, true) and raw_pos.y >= 2.20 and raw_pos.y <= 18.0:
		return raw_pos

	# 4. Valid 6 offshore islands (Song Tu Tay, Sinh Ton, Nam Yet, Dao Da Lon, Dao Da Tay, Dao An Bang)
	var sat_zones: Array[Vector3] = [
		Vector3(-720.0, -1650.0, 102.0),
		Vector3(1320.0, 340.0, 102.0),
		Vector3(-1350.0, -280.0, 102.0),
		Vector3(2850.0, -2450.0, 205.0),
		Vector3(-2950.0, 1450.0, 130.0),
		Vector3(3250.0, 2150.0, 115.0),
	]
	for sz in sat_zones:
		if p2.distance_to(Vector2(sz.x, sz.y)) <= sz.z and raw_pos.y >= 1.85 and raw_pos.y <= 36.0:
			return raw_pos

	# 5. Mid-ocean / invalid altitude -> snap cleanly to nearest safe deck or pier!
	return _nearest_safe_harbor_pier(raw_pos)


func _migrate_legacy_hq179_save_dict(raw_data: Dictionary) -> Dictionary:
	# Relocates legacy saves berthed near old (392, 62)/(393, 65) or overlapping the new pier [402..420, -10..150] / trestle [354..402, -10..4]
	var hx: float = float(raw_data.get("x", 433.0))
	var hz: float = float(raw_data.get("z", 65.0))
	var invalid_xy := (not is_finite(hx)) or (not is_finite(hz))
	var old_berth_near := (not invalid_xy) and Vector2(hx, hz).distance_to(Vector2(392.5, 63.0)) <= 22.0
	var hits_new_pier := (not invalid_xy) and (hx >= 393.0 and hx <= 429.0 and hz >= -19.0 and hz <= 159.0)
	var hits_new_trestle := (not invalid_xy) and (hx >= 345.0 and hx <= 411.0 and hz >= -19.0 and hz <= 13.0)
	var in_old_pocket := (not invalid_xy) and (hx >= 362.0 and hx <= 402.0 and hz >= 4.0 and hz <= 150.0)
	if invalid_xy or old_berth_near or hits_new_pier or hits_new_trestle or in_old_pocket:
		var migrated := raw_data.duplicate(true)
		migrated["x"] = 433.0
		migrated["z"] = 65.0
		migrated["yaw"] = PI
		migrated["eot"] = 0.0
		migrated["speed_mps"] = 0.0
		migrated["autopilot_mode"] = "manual"
		return migrated
	return raw_data


func _migrate_legacy_ssn189_save_dict(raw_data: Dictionary, saved_schema_ver: int) -> Dictionary:
	# V14.0.0 auto-migration (v1..v13 -> v14): smoothly relocate Kilo 636 surfaced within <= 22m of old Pier 1 berth (68.0, 16.5) to Finger Pier 2 West (133.5, 0.0, 58.0, yaw=PI)
	if saved_schema_ver >= 14:
		return raw_data
	var sp: Variant = raw_data.get("pos")
	if not (sp is Array and (sp as Array).size() == 3):
		return raw_data
	var spa := sp as Array
	if not ((spa[0] is float or spa[0] is int) and (spa[1] is float or spa[1] is int) and (spa[2] is float or spa[2] is int)):
		return raw_data
	var sx: float = float(spa[0])
	var sz: float = float(spa[2])
	var sdepth: float = float(raw_data.get("depth", 0.0))
	var invalid_xy := (not is_finite(sx)) or (not is_finite(sz))
	var surfaced := (not is_finite(sdepth)) or (sdepth < 1.5)
	var old_berth_near := (not invalid_xy) and surfaced and Vector2(sx, sz).distance_to(Vector2(68.0, 16.5)) <= 22.0
	if invalid_xy or old_berth_near:
		var migrated := raw_data.duplicate(true)
		migrated["pos"] = [133.5, 0.0, 58.0]
		migrated["yaw"] = PI
		migrated["depth"] = 0.0
		migrated["target_depth"] = 0.0
		migrated["autopilot"] = false
		migrated["ap_phase"] = 0
		migrated["ap_wp_idx"] = 0
		migrated["ap_label"] = "Neo Cầu Nhánh 2 Tây"
		return migrated
	return raw_data
