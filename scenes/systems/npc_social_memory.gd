extends Node
class_name NPCSocialMemory

## V13.0.0 Island-Wide NPC Social Memory, 4-Slot Episodic Ring Buffer,
## Rumor Propagation (max 3 hops), Commander Rapport & Pair Affinity Persistence
## (Group: "npc_social_memory", JSON save footprint < 12 KB)

const _SOCIAL_DATA = preload("res://scenes/systems/npc_social_data.gd")

const MAX_MEM_SLOTS: int = 4
const DEFAULT_MOOD: float = 0.74
const MAX_SAVED_PAIRS: int = 60
const MAX_RUMOR_HOP: int = 3
const RUMOR_MAX_AGE_SEC: float = 720.0

var _profiles: Dictionary = {}
var _traits_cache: Dictionary = {}
var _rapport: Dictionary = {}
var _mood: Dictionary = {}
var _pair_bonus: Dictionary = {}
var _memories: Dictionary = {}
var _empty_dict: Dictionary = {}


func _ready() -> void:
	if not is_in_group("npc_social_memory"):
		add_to_group("npc_social_memory")


func _exit_tree() -> void:
	_profiles.clear()
	_traits_cache.clear()
	_rapport.clear()
	_mood.clear()
	_pair_bonus.clear()
	_memories.clear()
	_empty_dict.clear()


func _compute_default_rapport(npc_id: String, faction_group: String, is_military: bool) -> float:
	var g: String = faction_group.strip_edges().to_lower()
	if g == "commander_family" or npc_id == "fam_wife" or npc_id == "fam_son" or npc_id == "fam_daughter":
		return 92.0
	if g == "hq" or g == "military":
		return 48.0
	if is_military:
		return 22.0
	return 18.0


func _get_default_rapport_for_id(npc_id: String) -> float:
	if _profiles.has(npc_id):
		var prof_v: Variant = _profiles[npc_id]
		if prof_v is Dictionary:
			var prof: Dictionary = prof_v as Dictionary
			return _compute_default_rapport(
				npc_id,
				str(prof.get("faction_group", "civilian")),
				bool(prof.get("is_military", false))
			)
	if npc_id == "fam_wife" or npc_id == "fam_son" or npc_id == "fam_daughter":
		return 92.0
	if npc_id.begins_with("cmd_") or npc_id == "hq_comms" or npc_id == "hq_aide" or npc_id == "hq_personnel" or npc_id == "hq_c4isr" or npc_id == "hq_duty_off":
		return 48.0
	return 18.0


static func _make_pair_key(id_a: String, id_b: String) -> String:
	if id_a < id_b:
		return id_a + "|" + id_b
	return id_b + "|" + id_a


func register_npc_profile(
	npc_id: String,
	faction_group: String,
	home_building: String,
	assigned_vehicle_id: String,
	is_military: bool,
	is_child: bool,
	body_type: String
) -> void:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty():
		return
	var clean_group: String = faction_group.strip_edges().to_lower()
	var clean_home: String = home_building.strip_edges().to_lower()
	var clean_veh: String = assigned_vehicle_id.strip_edges().to_lower()
	var clean_bt: String = body_type.strip_edges().to_lower()

	_profiles[cid] = {
		"faction_group": clean_group,
		"home_building": clean_home,
		"assigned_vehicle_id": clean_veh,
		"is_military": is_military,
		"is_child": is_child,
		"body_type": clean_bt,
	}
	_traits_cache[cid] = _SOCIAL_DATA.get_traits_for_npc(
		cid,
		clean_group,
		is_military,
		is_child,
		clean_bt
	)
	if not _rapport.has(cid):
		_rapport[cid] = _compute_default_rapport(cid, clean_group, is_military)
	if not _mood.has(cid):
		_mood[cid] = DEFAULT_MOOD


func get_traits(npc_id: String) -> Dictionary:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty():
		return _SOCIAL_DATA.get_traits_for_npc("", "civilian", false, false, "male_adult")
	if _traits_cache.has(cid):
		var cached_v: Variant = _traits_cache[cid]
		if cached_v is Dictionary:
			return cached_v as Dictionary
	var computed: Dictionary = _SOCIAL_DATA.get_traits_for_npc(cid, "civilian", false, false, "male_adult")
	_traits_cache[cid] = computed
	return computed


func get_commander_rapport(npc_id: String) -> float:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty():
		return 18.0
	if _rapport.has(cid):
		return clampf(float(_rapport[cid]), 0.0, 100.0)
	return _get_default_rapport_for_id(cid)


func add_commander_rapport(npc_id: String, delta: float) -> float:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty():
		return 18.0
	var cur: float = get_commander_rapport(cid)
	var step: float = delta if is_finite(delta) else 0.0
	var nxt: float = clampf(cur + step, 0.0, 100.0)
	_rapport[cid] = nxt
	return nxt


func get_rapport_tier_label(npc_id: String) -> String:
	return _SOCIAL_DATA.get_rapport_tier_label(get_commander_rapport(npc_id))


func get_mood_energy(npc_id: String) -> float:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty():
		return DEFAULT_MOOD
	if _mood.has(cid):
		return clampf(float(_mood[cid]), 0.0, 1.0)
	return DEFAULT_MOOD


func set_mood_energy(npc_id: String, val: float) -> void:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty():
		return
	var clean_v: float = val if is_finite(val) else DEFAULT_MOOD
	_mood[cid] = clampf(clean_v, 0.0, 1.0)


func get_pair_affinity(id_a: String, id_b: String) -> float:
	var ca: String = id_a.strip_edges()
	var cb: String = id_b.strip_edges()
	if ca.is_empty() or cb.is_empty():
		return 0.05
	if ca == cb:
		return 1.0

	var base: float = 0.10
	var pa_v: Variant = _profiles.get(ca, null)
	var pb_v: Variant = _profiles.get(cb, null)
	if pa_v is Dictionary and pb_v is Dictionary:
		var pa: Dictionary = pa_v as Dictionary
		var pb: Dictionary = pb_v as Dictionary
		var ga: String = str(pa.get("faction_group", ""))
		var gb: String = str(pb.get("faction_group", ""))
		var ha: String = str(pa.get("home_building", ""))
		var hb: String = str(pb.get("home_building", ""))
		var va: String = str(pa.get("assigned_vehicle_id", ""))
		var vb: String = str(pb.get("assigned_vehicle_id", ""))
		if ga == "commander_family" and gb == "commander_family":
			base = 0.85
		elif not ha.is_empty() and ha == hb and (ha.begins_with("civilian_house") or ha == "commander_home"):
			base = 0.65
		elif not va.is_empty() and va == vb:
			base = 0.55
		elif not ga.is_empty() and ga == gb:
			base = 0.40

	var pkey: String = _make_pair_key(ca, cb)
	var bonus: float = float(_pair_bonus.get(pkey, 0.0))
	return clampf(base + bonus, 0.05, 1.0)


func record_pair_interaction(id_a: String, id_b: String, delta: float = 0.04) -> void:
	var ca: String = id_a.strip_edges()
	var cb: String = id_b.strip_edges()
	if ca.is_empty() or cb.is_empty() or ca == cb:
		return
	var step: float = delta if is_finite(delta) else 0.0
	var pkey: String = _make_pair_key(ca, cb)
	var cur: float = float(_pair_bonus.get(pkey, 0.0))
	_pair_bonus[pkey] = clampf(cur + step, 0.0, 0.50)


func record_memory(
	npc_id: String,
	tag: String,
	subject: String,
	now_t: float,
	hop: int = 0,
	source_hint: String = ""
) -> void:
	var cid: String = npc_id.strip_edges()
	var ctag: String = tag.strip_edges().to_lower()
	if cid.is_empty() or ctag.is_empty():
		return
	var t_val: float = now_t if is_finite(now_t) else 0.0
	var clean_hop: int = maxi(0, hop)
	var clean_subj: String = subject.strip_edges()
	var clean_src: String = source_hint.strip_edges()

	var list: Array
	if _memories.has(cid) and _memories[cid] is Array:
		list = _memories[cid] as Array
	else:
		list = []
		_memories[cid] = list

	for i: int in range(list.size()):
		var item_v: Variant = list[i]
		if item_v is Dictionary:
			var item: Dictionary = item_v as Dictionary
			if str(item.get("tag", "")) == ctag:
				item["subject"] = clean_subj
				item["time_t"] = t_val
				item["hop"] = clean_hop
				item["source_hint"] = clean_src
				item["spoken_to_cmd"] = false
				item["age_sec"] = 0.0
				if i > 0:
					list.remove_at(i)
					list.insert(0, item)
				return

	var new_entry: Dictionary = {
		"tag": ctag,
		"subject": clean_subj,
		"time_t": t_val,
		"hop": clean_hop,
		"source_hint": clean_src,
		"spoken_to_cmd": false,
		"age_sec": 0.0,
	}
	list.insert(0, new_entry)
	while list.size() > MAX_MEM_SLOTS:
		list.pop_back()


func broadcast_memory_to_npcs(
	npc_ids: Variant,
	tag: String,
	subject: String,
	now_t: float,
	hop: int = 0,
	source_hint: String = ""
) -> void:
	if npc_ids is PackedStringArray:
		var psa: PackedStringArray = npc_ids as PackedStringArray
		if psa.is_empty():
			return
		for i: int in range(psa.size()):
			var cid: String = psa[i].strip_edges()
			if not cid.is_empty():
				record_memory(cid, tag, subject, now_t, hop, source_hint)
	elif npc_ids is Array:
		var arr: Array = npc_ids as Array
		if arr.is_empty():
			return
		for raw_id: Variant in arr:
			var cid: String = str(raw_id).strip_edges()
			if not cid.is_empty():
				record_memory(cid, tag, subject, now_t, hop, source_hint)


func get_freshest_memory(
	npc_id: String,
	now_t: float,
	max_age_sec: float = 1800.0,
	unread_only: bool = false
) -> Dictionary:
	var cid: String = npc_id.strip_edges()
	if cid.is_empty() or not _memories.has(cid):
		return _empty_dict
	var list_v: Variant = _memories[cid]
	if not (list_v is Array):
		return _empty_dict
	var list: Array = list_v as Array
	var t_now: float = now_t if is_finite(now_t) else 0.0
	var max_age: float = maxf(0.0, max_age_sec)
	for i: int in range(list.size()):
		var item_v: Variant = list[i]
		if item_v is Dictionary:
			var item: Dictionary = item_v as Dictionary
			if unread_only and bool(item.get("spoken_to_cmd", false)):
				continue
			var age: float = maxf(0.0, t_now - float(item.get("time_t", 0.0)))
			if age <= max_age:
				item["age_sec"] = age
				return item
	return _empty_dict


func mark_memory_spoken_to_commander(npc_id: String, tag: String) -> void:
	var cid: String = npc_id.strip_edges()
	var ctag: String = tag.strip_edges().to_lower()
	if cid.is_empty() or ctag.is_empty() or not _memories.has(cid):
		return
	var list_v: Variant = _memories[cid]
	if not (list_v is Array):
		return
	var list: Array = list_v as Array
	for i: int in range(list.size()):
		var item_v: Variant = list[i]
		if item_v is Dictionary:
			var item: Dictionary = item_v as Dictionary
			if str(item.get("tag", "")) == ctag:
				item["spoken_to_cmd"] = true
				return


func _npc_memory_hop_for_tag(npc_id: String, tag: String) -> int:
	if not _memories.has(npc_id):
		return -1
	var list_v: Variant = _memories[npc_id]
	if not (list_v is Array):
		return -1
	var list: Array = list_v as Array
	for i: int in range(list.size()):
		var item_v: Variant = list[i]
		if item_v is Dictionary:
			var item: Dictionary = item_v as Dictionary
			if str(item.get("tag", "")) == tag:
				return int(item.get("hop", 0))
	return -1


func try_propagate_rumor(
	speaker_id: String,
	listener_ids: Variant,
	now_t: float,
	speaker_label: String
) -> Dictionary:
	var sid: String = speaker_id.strip_edges()
	var is_psa: bool = listener_ids is PackedStringArray
	var is_arr: bool = (not is_psa) and (listener_ids is Array)
	if sid.is_empty() or (not is_psa and not is_arr) or not _memories.has(sid):
		return _empty_dict
	var psa_l: PackedStringArray = listener_ids as PackedStringArray if is_psa else PackedStringArray()
	var arr_l: Array = listener_ids as Array if is_arr else []
	var listener_count: int = psa_l.size() if is_psa else arr_l.size()
	if listener_count <= 0:
		return _empty_dict
	var list_v: Variant = _memories[sid]
	if not (list_v is Array):
		return _empty_dict
	var list: Array = list_v as Array
	var t_now: float = now_t if is_finite(now_t) else 0.0
	var clean_label: String = speaker_label.strip_edges()
	if clean_label.is_empty():
		clean_label = "đồng chí trên đảo"

	for i: int in range(list.size()):
		var item_v: Variant = list[i]
		if not (item_v is Dictionary):
			continue
		var mem: Dictionary = item_v as Dictionary
		var cur_hop: int = int(mem.get("hop", 0))
		if cur_hop >= MAX_RUMOR_HOP:
			continue
		var age: float = maxf(0.0, t_now - float(mem.get("time_t", 0.0)))
		if age > RUMOR_MAX_AGE_SEC:
			continue
		var mtag: String = str(mem.get("tag", ""))
		if mtag.is_empty():
			continue

		var needs_listener: bool = false
		for j: int in range(listener_count):
			var lid: String = psa_l[j].strip_edges() if is_psa else str(arr_l[j]).strip_edges()
			if lid.is_empty() or lid == sid:
				continue
			if _npc_memory_hop_for_tag(lid, mtag) < 0:
				needs_listener = true
				break
		if not needs_listener:
			continue

		var next_hop: int = cur_hop + 1
		var msubj: String = str(mem.get("subject", ""))
		for j: int in range(listener_count):
			var lid: String = psa_l[j].strip_edges() if is_psa else str(arr_l[j]).strip_edges()
			if lid.is_empty() or lid == sid:
				continue
			var existing_hop: int = _npc_memory_hop_for_tag(lid, mtag)
			if existing_hop < 0 or existing_hop > next_hop:
				record_memory(lid, mtag, msubj, t_now, next_hop, clean_label)

		mem["age_sec"] = age
		return mem

	return _empty_dict


func export_save_dict() -> Dictionary:
	var saved_rapport: Dictionary = {}
	for raw_id: Variant in _rapport.keys():
		var cid: String = str(raw_id)
		var val: float = clampf(float(_rapport[raw_id]), 0.0, 100.0)
		var def_val: float = _get_default_rapport_for_id(cid)
		if absf(val - def_val) > 0.5:
			saved_rapport[cid] = snappedf(val, 0.1)

	var saved_mood: Dictionary = {}
	for raw_id: Variant in _mood.keys():
		var cid: String = str(raw_id)
		var val: float = clampf(float(_mood[raw_id]), 0.0, 1.0)
		if absf(val - DEFAULT_MOOD) > 0.02:
			saved_mood[cid] = snappedf(val, 0.01)

	var pair_entries: Array[Dictionary] = []
	for raw_key: Variant in _pair_bonus.keys():
		var pkey: String = str(raw_key)
		var bval: float = clampf(float(_pair_bonus[raw_key]), 0.0, 0.50)
		if bval > 0.005:
			pair_entries.append({"k": pkey, "v": bval})

	pair_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va: float = float(a["v"])
		var vb: float = float(b["v"])
		if not is_equal_approx(va, vb):
			return va > vb
		return str(a["k"]) < str(b["k"])
	)

	var saved_pairs: Dictionary = {}
	var pair_limit: int = mini(pair_entries.size(), MAX_SAVED_PAIRS)
	for i: int in range(pair_limit):
		var entry: Dictionary = pair_entries[i]
		saved_pairs[str(entry["k"])] = snappedf(float(entry["v"]), 0.001)

	return {
		"rapport": saved_rapport,
		"mood": saved_mood,
		"pair_bonus": saved_pairs,
	}


func import_save_dict(data: Dictionary) -> void:
	reset_for_new_game()
	if data.is_empty():
		return

	var rap_v: Variant = data.get("rapport")
	if rap_v is Dictionary:
		var rap_d: Dictionary = rap_v as Dictionary
		for raw_id: Variant in rap_d.keys():
			var cid: String = str(raw_id).strip_edges()
			if cid.is_empty():
				continue
			var rv: Variant = rap_d[raw_id]
			if rv is float or rv is int:
				var fv: float = float(rv)
				if is_finite(fv):
					_rapport[cid] = clampf(fv, 0.0, 100.0)

	var mood_v: Variant = data.get("mood")
	if mood_v is Dictionary:
		var mood_d: Dictionary = mood_v as Dictionary
		for raw_id: Variant in mood_d.keys():
			var cid: String = str(raw_id).strip_edges()
			if cid.is_empty():
				continue
			var mv: Variant = mood_d[raw_id]
			if mv is float or mv is int:
				var fv: float = float(mv)
				if is_finite(fv):
					_mood[cid] = clampf(fv, 0.0, 1.0)

	var pair_v: Variant = data.get("pair_bonus")
	if pair_v is Dictionary:
		var pair_d: Dictionary = pair_v as Dictionary
		var loaded_count: int = 0
		for raw_key: Variant in pair_d.keys():
			if loaded_count >= MAX_SAVED_PAIRS:
				break
			var pkey: String = str(raw_key).strip_edges()
			if not pkey.contains("|"):
				continue
			var pv: Variant = pair_d[raw_key]
			if pv is float or pv is int:
				var fv: float = float(pv)
				if is_finite(fv) and fv > 0.0:
					_pair_bonus[pkey] = clampf(fv, 0.0, 0.50)
					loaded_count += 1


func reset_for_new_game() -> void:
	_rapport.clear()
	_mood.clear()
	_pair_bonus.clear()
	_memories.clear()
	for raw_id: Variant in _profiles.keys():
		var cid: String = str(raw_id)
		_rapport[cid] = _get_default_rapport_for_id(cid)
		_mood[cid] = DEFAULT_MOOD
