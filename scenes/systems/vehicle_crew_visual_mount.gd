extends Node
class_name VehicleCrewVisualMount

## V14.0.0 Unified 25-Bone Vehicle Crew Visual Mount & Deterministic Standalone Avatar Builder
## - Mounts & syncs 25-bone HumanoidRigHelper rigs 1:1 to real IslandNPC appearance, body_type,
##   rank_code, is_qncn, and crew_duty_state (NEVER reparents CharacterBody3D onto fast aircraft).
## - Enforces the Empty Cockpit Rule at mode == 0: slots are visible ONLY when the real IslandNPC
##   has crew_duty_state == 2 (CREW_BOARDED_ON_DUTY); off-duty / ashore / scrambling = empty seat.
## - Supports Commander live uniform override (Dai Ta Quoc Thong synced to GameState.current_outfit)
##   and deterministic victim_appearance_seed standalone avatars across SAR ocean, hoist, ambulance & hospital.
##
## Metal iOS 30/60 FPS Guardrails:
## - cast_shadow = SHADOW_CASTING_SETTING_OFF on all MeshInstance3D nodes; visibility_range_end = 85.0
##   with VISIBILITY_RANGE_FADE_DISABLED (no self-fade alpha).
## - 0 outdoor dynamic lights, 0 per-frame heap allocations in sync_tick(), clean _exit_tree() -> 0 leaks.

const CREW_BOARDED_ON_DUTY: int = 2
const VIS_RANGE_END_M: float = 85.0
const VIS_RANGE_END_SQ: float = VIS_RANGE_END_M * VIS_RANGE_END_M
const LOD_FAR_DIST_SQ: float = 45.0 * 45.0
const CACHE_RETRY_INTERVAL_SEC: float = 0.25
const RANK_SYNC_INTERVAL_SEC: float = 1.0

const PROP_NPC_ID: StringName = &"npc_id"
const PROP_BODY_TYPE: StringName = &"body_type"
const PROP_RANK_CODE: StringName = &"rank_code"
const PROP_IS_QNCN: StringName = &"is_qncn"
const PROP_IS_MILITARY: StringName = &"is_military"
const PROP_CREW_DUTY_STATE: StringName = &"crew_duty_state"
const PROP_BASE_APPEARANCE: StringName = &"_base_appearance_spec"
const PROP_APPEARANCE_SPEC: StringName = &"appearance_spec"
const PROP_APPEARANCE: StringName = &"appearance"
const PROP_NPCS: StringName = &"npcs"
const PROP_CURRENT_OUTFIT: StringName = &"current_outfit"

# Deterministic Vietnamese coastal fisherman appearance tables (for victim_appearance_seed)
const FISHERMAN_FACE_STYLES: PackedStringArray = [
	"male_tanned", "male_deep", "male_medium", "elder_male",
]
const FISHERMAN_SKIN_TONES: PackedStringArray = [
	"tanned", "deep", "medium", "tanned",
]
const FISHERMAN_UNIFORM_STYLES: PackedStringArray = [
	"civ_fisherman_sunshirt", "civ_coastal_stripe", "civ_plaid_shirt", "casual_polo",
]
const FISHERMAN_SHIRT_COLORS: Array[Color] = [
	Color(0.22, 0.42, 0.62), # Faded sea blue
	Color(0.18, 0.48, 0.46), # Coastal teal
	Color(0.56, 0.24, 0.22), # Weathered maroon
	Color(0.36, 0.42, 0.30), # Sun-washed olive
	Color(0.68, 0.52, 0.24), # Coastal ochre
	Color(0.20, 0.28, 0.46), # Deep maritime indigo
	Color(0.42, 0.48, 0.54), # Salt-washed slate
	Color(0.24, 0.44, 0.32), # Tropical sea pine
]
const FISHERMAN_TROUSER_COLORS: Array[Color] = [
	Color(0.14, 0.19, 0.28), # Dark navy work pants
	Color(0.19, 0.20, 0.22), # Charcoal work pants
	Color(0.22, 0.30, 0.42), # Faded denim
	Color(0.30, 0.26, 0.20), # Weathered khaki brown
]
const FISHERMAN_HAIR_COLORS: Array[Color] = [
	Color(0.08, 0.07, 0.07), # Jet black
	Color(0.14, 0.11, 0.09), # Sun-weathered dark brown
	Color(0.32, 0.32, 0.34), # Salt-and-pepper elder
]

var _parent_ref: Node3D = null
var _living_ai: Node = null
var _game_state: Node = null
var _outfit_signal_connected: bool = false

var _slots: Array[Dictionary] = []
var _slot_index_by_id: Dictionary = {}
var _npc_cache: Dictionary = {}
var _cache_complete: bool = false
var _last_scanned_npcs_size: int = -1
var _cache_retry_accum: float = 0.0
var _rank_sync_accum: float = 0.0
var _anim_t: float = 0.0


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")


func _exit_tree() -> void:
	_disconnect_outfit_signal()
	_clear_slots()
	_npc_cache.clear()
	_parent_ref = null
	_living_ai = null
	_game_state = null
	_cache_complete = false
	_last_scanned_npcs_size = -1


## Configures mounted crew slots under `parent`.
## Each dict in `slot_defs`:
## {"slot_id": String, "npc_id": String, "pos": Vector3, "rot_y": float, "pose": String,
##  "scale": float, "helmet": String, "prop": String, "force_visible": bool}
## Optional keys: "seat_height": float (holder-local seat pan height above rig floor),
##  "mount_y_offset": float (added to pos.y so rig origin = real cockpit floor), "extra_gear": String.
func setup_slots(parent: Node3D, slot_defs: Array[Dictionary]) -> void:
	_clear_slots()
	_parent_ref = parent
	if _parent_ref == null or not is_instance_valid(_parent_ref):
		return

	var count: int = slot_defs.size()
	for i in range(count):
		var sd: Dictionary = slot_defs[i]
		var slot_id: String = str(sd.get("slot_id", "slot_%d" % i))
		var npc_id: String = str(sd.get("npc_id", ""))
		var pos_v: Variant = sd.get("pos", Vector3.ZERO)
		var pos: Vector3 = pos_v as Vector3 if pos_v is Vector3 else Vector3.ZERO
		var rot_y: float = float(sd.get("rot_y", 0.0))
		var pose: String = str(sd.get("pose", "sit_pilot_stick"))
		var scale_f: float = maxf(0.25, float(sd.get("scale", 1.0)))
		var helmet: String = str(sd.get("helmet", ""))
		var prop: String = str(sd.get("prop", "none"))
		var extra_gear: String = str(sd.get("extra_gear", ""))
		var force_visible: bool = bool(sd.get("force_visible", false))
		var seat_h: float = float(sd.get("seat_height", 0.46))
		# Optional rig-origin floor correction (keeps locked `pos` intact; rig origin lands on the real cockpit floor)
		var mount_y_off: float = float(sd.get("mount_y_offset", 0.0))
		var mount_pos: Vector3 = pos + Vector3(0.0, mount_y_off, 0.0)

		var npc_holder := Node3D.new()
		npc_holder.name = "CrewMount_%s" % slot_id
		npc_holder.position = mount_pos
		npc_holder.rotation.y = rot_y
		npc_holder.scale = Vector3(scale_f, scale_f, scale_f)
		npc_holder.visible = false
		npc_holder.set_meta("no_batch", true)
		_parent_ref.add_child(npc_holder)

		var slot_entry: Dictionary = {
			"slot_id": slot_id,
			"npc_id": npc_id,
			"pos": pos,
			"mount_pos": mount_pos,
			"rot_y": rot_y,
			"pose": pose,
			"scale": scale_f,
			"seat_height": seat_h,
			"helmet": helmet,
			"prop": prop,
			"extra_gear": extra_gear,
			"force_visible": force_visible,
			"vis_mode": 0, # 0 = auto_boarded_only, 1 = force_show, -1 = force_hide
			"commander_override": false,
			"npc_holder": npc_holder,
			"cmd_holder": null,
			"npc_rig": {},
			"cmd_rig": {},
			"npc_built": false,
			"cmd_built": false,
			"npc_ref": null,
			"synced_rank_code": "",
			"synced_qncn": false,
			"synced_outfit_idx": -1,
			"phase": float(i) * 1.17,
		}
		var idx: int = _slots.size()
		_slots.append(slot_entry)
		_slot_index_by_id[slot_id] = idx

	_cache_complete = false
	if _living_ai != null and is_instance_valid(_living_ai):
		_populate_npc_cache()


## Binds LivingIslandAI and caches matching IslandNPC references once (0 alloc during sync_tick).
func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	_npc_cache.clear()
	_cache_complete = false
	_last_scanned_npcs_size = -1
	_cache_retry_accum = 0.0
	for i in range(_slots.size()):
		_slots[i]["npc_ref"] = null
	if _living_ai != null and is_instance_valid(_living_ai):
		_populate_npc_cache()


## Enables or disables Dai Ta Quoc Thong override on a slot (matches live GameState.current_outfit).
func set_override_commander_on_slot(slot_id: String, active: bool) -> void:
	if not _slot_index_by_id.has(slot_id):
		return
	var idx: int = int(_slot_index_by_id[slot_id])
	if idx < 0 or idx >= _slots.size():
		return
	var slot: Dictionary = _slots[idx]
	var prev_active: bool = bool(slot["commander_override"])
	slot["commander_override"] = active
	if active:
		_connect_outfit_signal()
		_ensure_commander_rig(slot)
	if prev_active != active or active:
		_apply_slot_visibility_immediate(slot)


## Controls slot visibility mode: 0 = auto_boarded_only, 1 = force_show, -1 = force_hide.
func set_slot_visibility_override(slot_id: String, mode: int) -> void:
	if not _slot_index_by_id.has(slot_id):
		return
	var idx: int = int(_slot_index_by_id[slot_id])
	if idx < 0 or idx >= _slots.size():
		return
	var clamped_mode: int = clampi(mode, -1, 1)
	var slot: Dictionary = _slots[idx]
	slot["vis_mode"] = clamped_mode
	_apply_slot_visibility_immediate(slot)


## Zero-allocation per-frame sync: evaluates empty-cockpit duty state, lazy-builds rigs once,
## enforces visibility, and animates ONLY visible slots within 85.0 m of observer_pos.
func sync_tick(dt: float, observer_pos: Vector3, force_refresh: bool = false) -> void:
	var slot_count: int = _slots.size()
	if slot_count == 0:
		return

	var safe_dt: float = maxf(dt, 0.0)
	_anim_t = fmod(_anim_t + safe_dt, TAU * 64.0)

	# Complete deferred LivingIslandAI population cache once (0 alloc once _cache_complete == true)
	if not _cache_complete:
		_cache_retry_accum += safe_dt
		if force_refresh or _cache_retry_accum >= CACHE_RETRY_INTERVAL_SEC:
			_cache_retry_accum = 0.0
			_populate_npc_cache()

	# Periodically check for live military rank promotions on mounted NPC rigs (1 Hz, 0 alloc)
	var check_rank_now: bool = force_refresh
	_rank_sync_accum += safe_dt
	if _rank_sync_accum >= RANK_SYNC_INTERVAL_SEC:
		_rank_sync_accum = 0.0
		check_rank_now = true

	for i in range(slot_count):
		var slot: Dictionary = _slots[i]
		var cmd_active: bool = bool(slot["commander_override"])
		var vis_mode: int = int(slot["vis_mode"])
		var force_vis: bool = bool(slot["force_visible"])

		var npc: Object = _get_cached_slot_npc(slot)
		var want_visible: bool = false
		if vis_mode == -1:
			want_visible = false
		elif cmd_active:
			want_visible = true
		elif vis_mode == 1 or force_vis:
			want_visible = (npc != null)
		else:
			# Strict Empty Cockpit Rule: mode == 0 shows seat ONLY when real NPC is CREW_BOARDED_ON_DUTY (2)!
			want_visible = (npc != null and int(npc.get(PROP_CREW_DUTY_STATE)) == CREW_BOARDED_ON_DUTY)

		# Lazy-build rig ONCE when first needed
		if want_visible:
			if cmd_active:
				if not bool(slot["cmd_built"]):
					_ensure_commander_rig(slot)
				elif force_refresh:
					_sync_commander_outfit_on_slot(slot, _get_current_outfit_idx())
			elif npc != null:
				if not bool(slot["npc_built"]):
					_ensure_npc_rig(slot, npc)
				elif check_rank_now:
					var cur_rank: String = str(npc.get(PROP_RANK_CODE))
					var cur_qncn: bool = bool(npc.get(PROP_IS_QNCN))
					if cur_rank != str(slot["synced_rank_code"]) or cur_qncn != bool(slot["synced_qncn"]):
						_apply_npc_appearance_to_rig(slot, npc)

		var npc_h: Node3D = slot["npc_holder"] as Node3D
		var cmd_h: Node3D = slot["cmd_holder"] as Node3D
		var show_cmd: bool = want_visible and cmd_active and bool(slot["cmd_built"]) and cmd_h != null
		var show_npc: bool = want_visible and (not cmd_active) and bool(slot["npc_built"]) and npc_h != null

		if npc_h != null and npc_h.visible != show_npc:
			npc_h.visible = show_npc
		if cmd_h != null and cmd_h.visible != show_cmd:
			cmd_h.visible = show_cmd

		# Animate ONLY visible slots within 85.0 m of observer_pos (0 alloc)
		var active_holder: Node3D = cmd_h if show_cmd else (npc_h if show_npc else null)
		if active_holder == null:
			continue

		var active_rig: Dictionary = slot["cmd_rig"] if show_cmd else slot["npc_rig"]
		if active_rig.is_empty():
			continue

		var holder_pos: Vector3 = active_holder.global_position if active_holder.is_inside_tree() else active_holder.position
		var dist_sq: float = holder_pos.distance_squared_to(observer_pos)
		if dist_sq <= VIS_RANGE_END_SQ or force_refresh:
			var pose_name: String = slot["pose"]
			var phase: float = float(slot["phase"])
			var seat_h: float = float(slot["seat_height"])
			var blend_a: float = 1.0 if force_refresh else 0.28
			var pose_dt: float = -1.0 if force_refresh else safe_dt
			HumanoidRigHelper.apply_pose(
				active_rig,
				pose_name,
				_anim_t + phase,
				0.0,
				blend_a,
				0.0,
				0.0,
				0.0,
				0.0,
				seat_h,
				pose_dt,
				dist_sq > LOD_FAR_DIST_SQ
			)


## Builds a standalone 25-bone HumanoidRigHelper avatar under `parent`.
## - If `npc_or_seed` is an IslandNPC (Object with appearance/body_type), clones its exact appearance,
##   body_type, rank_code & is_qncn.
## - If `npc_or_seed` is an int (victim_appearance_seed), deterministically generates the exact same
##   Vietnamese fisherman/civilian across ocean, hoist cable, ambulance stretcher & Hospital Bed 1.
## - `extra_gear` supports: "solas_lifejacket", "sar_swimmer", "heli_helmet", "jet_helmet", "medic_coat"
##   (single token or comma/plus-separated list).
static func build_standalone_avatar(parent: Node3D, npc_or_seed: Variant, pose: String, extra_gear: String = "") -> Dictionary:
	if parent == null or not is_instance_valid(parent):
		return {}

	var gear_flags := _parse_extra_gear_flags(extra_gear)
	var btype: String = "male_adult"
	var spec: Dictionary = {}
	var is_mil: bool = false

	if npc_or_seed is Object and is_instance_valid(npc_or_seed):
		var obj: Object = npc_or_seed as Object
		var bt_v: Variant = obj.get(PROP_BODY_TYPE)
		if bt_v != null and not str(bt_v).is_empty():
			btype = str(bt_v)
		spec = _extract_npc_appearance_copy(obj)
		var mil_v: Variant = obj.get(PROP_IS_MILITARY)
		is_mil = bool(mil_v) if mil_v != null else false
	else:
		var seed_int: int = int(npc_or_seed) if (npc_or_seed is int or npc_or_seed is float) else absi(str(npc_or_seed).hash())
		spec = _build_deterministic_seed_appearance(seed_int, gear_flags)
		btype = str(spec.get("body_type", "male_adult"))
		is_mil = bool(gear_flags["sar_swimmer"]) or bool(gear_flags["medic_coat"])

	if bool(gear_flags["medic_coat"]):
		spec["gear"] = "medical_coat"
		if str(spec.get("uniform_style", "")).is_empty() or not (npc_or_seed is Object):
			spec["uniform_style"] = "medical_blouse"
			spec["shirt"] = Color(0.95, 0.97, 0.99)
			spec["short_sleeves"] = false

	var rig: Dictionary = HumanoidRigHelper.build_character_rig(parent, false, btype)
	if rig.is_empty():
		return {}

	rig["is_military"] = is_mil
	HumanoidRigHelper.apply_appearance(rig, spec)

	if bool(gear_flags["solas_lifejacket"]) or bool(gear_flags["sar_swimmer"]):
		HumanoidRigHelper.apply_sar_lifejacket_vest(rig, true)

	if bool(gear_flags["jet_helmet"]):
		HumanoidRigHelper.apply_flight_helmet(rig, "jet_helmet")
	elif bool(gear_flags["heli_helmet"]) or bool(gear_flags["sar_swimmer"]):
		HumanoidRigHelper.apply_flight_helmet(rig, "heli_helmet")

	var rig_root: Node = rig.get("root") as Node
	if rig_root != null:
		_enforce_subtree_metal_hygiene(rig_root, VIS_RANGE_END_M)

	if not pose.is_empty():
		HumanoidRigHelper.apply_pose(rig, pose, 0.0, 0.0, 1.0)

	return rig


# ==============================================================================
# INTERNAL HELPERS (ZERO-ALLOC HOT PATH & CLEAN LIFECYCLE)
# ==============================================================================

func _clear_slots() -> void:
	for i in range(_slots.size()):
		var slot: Dictionary = _slots[i]
		var npc_h: Node3D = slot.get("npc_holder") as Node3D
		if npc_h != null and is_instance_valid(npc_h) and not npc_h.is_queued_for_deletion():
			npc_h.queue_free()
		var cmd_h: Node3D = slot.get("cmd_holder") as Node3D
		if cmd_h != null and is_instance_valid(cmd_h) and not cmd_h.is_queued_for_deletion():
			cmd_h.queue_free()
		slot["npc_holder"] = null
		slot["cmd_holder"] = null
		slot["npc_rig"] = {}
		slot["cmd_rig"] = {}
		slot["npc_ref"] = null
	_slots.clear()
	_slot_index_by_id.clear()


func _populate_npc_cache() -> void:
	if _living_ai == null or not is_instance_valid(_living_ai):
		return
	if _slots.is_empty():
		return

	var has_direct_lookup: bool = _living_ai.has_method("get_npc_by_id")
	var all_resolved: bool = true

	if has_direct_lookup:
		for i in range(_slots.size()):
			var slot: Dictionary = _slots[i]
			var nid: String = str(slot["npc_id"])
			if nid.is_empty():
				continue
			if _npc_cache.has(nid) and is_instance_valid(_npc_cache[nid]):
				slot["npc_ref"] = _npc_cache[nid]
				continue
			var found_v: Variant = _living_ai.call("get_npc_by_id", nid)
			if found_v is Object and is_instance_valid(found_v):
				_npc_cache[nid] = found_v
				slot["npc_ref"] = found_v
			else:
				all_resolved = false
		if all_resolved:
			_cache_complete = true
		return

	# Fallback: scan living_ai.npcs ONCE when populated and cache by npc_id
	var npcs_v: Variant = _living_ai.get(PROP_NPCS)
	if not (npcs_v is Array):
		return
	var npcs_arr: Array = npcs_v as Array
	var arr_size: int = npcs_arr.size()
	if arr_size <= 0:
		return
	if arr_size != _last_scanned_npcs_size:
		_last_scanned_npcs_size = arr_size
		_npc_cache.clear()
		for ni in range(arr_size):
			var cand_v: Variant = npcs_arr[ni]
			if cand_v is Object and is_instance_valid(cand_v):
				var cand: Object = cand_v as Object
				var cid: String = str(cand.get(PROP_NPC_ID))
				if not cid.is_empty():
					_npc_cache[cid] = cand

	for i in range(_slots.size()):
		var slot: Dictionary = _slots[i]
		var nid: String = str(slot["npc_id"])
		if nid.is_empty():
			continue
		if _npc_cache.has(nid) and is_instance_valid(_npc_cache[nid]):
			slot["npc_ref"] = _npc_cache[nid]
		else:
			all_resolved = false

	if all_resolved or arr_size >= 100:
		_cache_complete = true


func _get_cached_slot_npc(slot: Dictionary) -> Object:
	var ref_v: Variant = slot["npc_ref"]
	if ref_v != null and is_instance_valid(ref_v):
		return ref_v as Object
	var nid: String = slot["npc_id"]
	if nid.is_empty():
		return null
	if _npc_cache.has(nid):
		var cached_v: Variant = _npc_cache[nid]
		if cached_v != null and is_instance_valid(cached_v):
			slot["npc_ref"] = cached_v
			return cached_v as Object
	return null


func _ensure_npc_rig(slot: Dictionary, npc: Object) -> void:
	if bool(slot["npc_built"]) or npc == null or not is_instance_valid(npc):
		return
	var holder: Node3D = slot["npc_holder"] as Node3D
	if holder == null or not is_instance_valid(holder):
		return

	var btype: String = "male_adult"
	var bt_v: Variant = npc.get(PROP_BODY_TYPE)
	if bt_v != null and not str(bt_v).is_empty():
		btype = str(bt_v)

	var rig: Dictionary = HumanoidRigHelper.build_character_rig(holder, false, btype)
	if rig.is_empty():
		return

	var mil_v: Variant = npc.get(PROP_IS_MILITARY)
	rig["is_military"] = bool(mil_v) if mil_v != null else true
	slot["npc_rig"] = rig
	slot["npc_built"] = true

	_apply_npc_appearance_to_rig(slot, npc)

	var prop_name: String = str(slot["prop"])
	if not prop_name.is_empty() and prop_name != "none":
		HumanoidRigHelper.set_prop(rig, prop_name)

	_enforce_subtree_metal_hygiene(holder, VIS_RANGE_END_M)

	var pose_name: String = str(slot["pose"])
	var seat_h: float = float(slot["seat_height"])
	if not pose_name.is_empty():
		HumanoidRigHelper.apply_pose(rig, pose_name, _anim_t + float(slot["phase"]), 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, seat_h)


func _apply_npc_appearance_to_rig(slot: Dictionary, npc: Object) -> void:
	var rig: Dictionary = slot["npc_rig"]
	if rig.is_empty() or npc == null or not is_instance_valid(npc):
		return

	var spec: Dictionary = _extract_npc_appearance_copy(npc)
	var extra_gear: String = str(slot["extra_gear"])
	var gear_flags := _parse_extra_gear_flags(extra_gear)
	if bool(gear_flags["medic_coat"]):
		spec["gear"] = "medical_coat"

	HumanoidRigHelper.apply_appearance(rig, spec)

	if bool(gear_flags["solas_lifejacket"]) or bool(gear_flags["sar_swimmer"]):
		HumanoidRigHelper.apply_sar_lifejacket_vest(rig, true)

	var helmet_style: String = str(slot["helmet"])
	if not helmet_style.is_empty() and helmet_style != "none":
		HumanoidRigHelper.apply_flight_helmet(rig, helmet_style)
	elif bool(gear_flags["jet_helmet"]):
		HumanoidRigHelper.apply_flight_helmet(rig, "jet_helmet")
	elif bool(gear_flags["heli_helmet"]) or bool(gear_flags["sar_swimmer"]):
		HumanoidRigHelper.apply_flight_helmet(rig, "heli_helmet")

	slot["synced_rank_code"] = str(npc.get(PROP_RANK_CODE))
	slot["synced_qncn"] = bool(npc.get(PROP_IS_QNCN))

	var holder: Node3D = slot["npc_holder"] as Node3D
	if holder != null and is_instance_valid(holder):
		_enforce_subtree_metal_hygiene(holder, VIS_RANGE_END_M)


func _ensure_commander_rig(slot: Dictionary) -> void:
	if bool(slot["cmd_built"]):
		var cur_idx: int = _get_current_outfit_idx()
		if int(slot["synced_outfit_idx"]) != cur_idx:
			_sync_commander_outfit_on_slot(slot, cur_idx)
		return
	if _parent_ref == null or not is_instance_valid(_parent_ref):
		return

	var cmd_holder: Node3D = slot["cmd_holder"] as Node3D
	if cmd_holder == null or not is_instance_valid(cmd_holder):
		cmd_holder = Node3D.new()
		cmd_holder.name = "CrewMountCmd_%s" % str(slot["slot_id"])
		cmd_holder.position = slot["mount_pos"] as Vector3
		cmd_holder.rotation.y = float(slot["rot_y"])
		var s: float = float(slot["scale"])
		cmd_holder.scale = Vector3(s, s, s)
		cmd_holder.visible = false
		cmd_holder.set_meta("no_batch", true)
		_parent_ref.add_child(cmd_holder)
		slot["cmd_holder"] = cmd_holder

	var rig: Dictionary = HumanoidRigHelper.build_character_rig(cmd_holder, false, "male_adult")
	if rig.is_empty():
		return
	rig["is_military"] = true
	rig["gait_style"] = "military"
	slot["cmd_rig"] = rig
	slot["cmd_built"] = true

	_sync_commander_outfit_on_slot(slot, _get_current_outfit_idx())

	var prop_name: String = str(slot["prop"])
	if not prop_name.is_empty() and prop_name != "none":
		HumanoidRigHelper.set_prop(rig, prop_name)

	_enforce_subtree_metal_hygiene(cmd_holder, VIS_RANGE_END_M)

	var pose_name: String = str(slot["pose"])
	var seat_h: float = float(slot["seat_height"])
	if not pose_name.is_empty():
		HumanoidRigHelper.apply_pose(rig, pose_name, _anim_t + float(slot["phase"]), 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, seat_h)


func _sync_commander_outfit_on_slot(slot: Dictionary, outfit_idx: int) -> void:
	var rig: Dictionary = slot["cmd_rig"]
	if rig.is_empty():
		return
	var specs_count: int = PlayerCommander.OUTFIT_SPECS.size()
	if specs_count <= 0:
		return
	var clamped: int = clampi(outfit_idx, 0, specs_count - 1)
	slot["synced_outfit_idx"] = clamped
	HumanoidRigHelper.apply_appearance(rig, PlayerCommander.OUTFIT_SPECS[clamped])

	var helmet_style: String = str(slot["helmet"])
	if not helmet_style.is_empty() and helmet_style != "none":
		HumanoidRigHelper.apply_flight_helmet(rig, helmet_style)

	var cmd_h: Node3D = slot["cmd_holder"] as Node3D
	if cmd_h != null and is_instance_valid(cmd_h):
		_enforce_subtree_metal_hygiene(cmd_h, VIS_RANGE_END_M)


func _apply_slot_visibility_immediate(slot: Dictionary) -> void:
	var vis_mode: int = int(slot["vis_mode"])
	var cmd_active: bool = bool(slot["commander_override"])
	var force_vis: bool = bool(slot["force_visible"])
	var npc: Object = _get_cached_slot_npc(slot)

	var want_visible: bool = false
	if vis_mode == -1:
		want_visible = false
	elif cmd_active:
		want_visible = true
	elif vis_mode == 1 or force_vis:
		want_visible = (npc != null)
	else:
		want_visible = (npc != null and int(npc.get(PROP_CREW_DUTY_STATE)) == CREW_BOARDED_ON_DUTY)

	if want_visible:
		if cmd_active and not bool(slot["cmd_built"]):
			_ensure_commander_rig(slot)
		elif (not cmd_active) and npc != null and not bool(slot["npc_built"]):
			_ensure_npc_rig(slot, npc)

	var npc_h: Node3D = slot["npc_holder"] as Node3D
	var cmd_h: Node3D = slot["cmd_holder"] as Node3D
	if npc_h != null and is_instance_valid(npc_h):
		npc_h.visible = want_visible and (not cmd_active) and bool(slot["npc_built"])
	if cmd_h != null and is_instance_valid(cmd_h):
		cmd_h.visible = want_visible and cmd_active and bool(slot["cmd_built"])


func _get_game_state_node() -> Node:
	if _game_state != null and is_instance_valid(_game_state):
		return _game_state
	if is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")
	else:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			_game_state = tree.root.get_node_or_null("GameState")
	return _game_state


func _get_current_outfit_idx() -> int:
	var gs: Node = _get_game_state_node()
	if gs != null:
		var v: Variant = gs.get(PROP_CURRENT_OUTFIT)
		if v != null:
			return int(v)
	return 0


func _connect_outfit_signal() -> void:
	if _outfit_signal_connected:
		return
	var gs: Node = _get_game_state_node()
	if gs != null and gs.has_signal("outfit_changed"):
		if not gs.is_connected("outfit_changed", Callable(self, "_on_commander_outfit_changed")):
			gs.connect("outfit_changed", Callable(self, "_on_commander_outfit_changed"))
		_outfit_signal_connected = true


func _disconnect_outfit_signal() -> void:
	if not _outfit_signal_connected:
		return
	var gs: Node = _get_game_state_node()
	if gs != null and is_instance_valid(gs) and gs.has_signal("outfit_changed"):
		var cb := Callable(self, "_on_commander_outfit_changed")
		if gs.is_connected("outfit_changed", cb):
			gs.disconnect("outfit_changed", cb)
	_outfit_signal_connected = false


func _on_commander_outfit_changed(outfit_idx: int, _outfit_name: String) -> void:
	for i in range(_slots.size()):
		var slot: Dictionary = _slots[i]
		if bool(slot["cmd_built"]):
			_sync_commander_outfit_on_slot(slot, outfit_idx)


static func _extract_npc_appearance_copy(npc: Object) -> Dictionary:
	var raw_spec: Dictionary = {}
	var base_v: Variant = npc.get(PROP_BASE_APPEARANCE)
	if base_v is Dictionary and not (base_v as Dictionary).is_empty():
		raw_spec = base_v as Dictionary
	else:
		var app_v: Variant = npc.get(PROP_APPEARANCE_SPEC)
		if app_v is Dictionary and not (app_v as Dictionary).is_empty():
			raw_spec = app_v as Dictionary
		else:
			var alt_v: Variant = npc.get(PROP_APPEARANCE)
			if alt_v is Dictionary and not (alt_v as Dictionary).is_empty():
				raw_spec = alt_v as Dictionary

	var out: Dictionary = raw_spec.duplicate()
	var rc_v: Variant = npc.get(PROP_RANK_CODE)
	if rc_v != null:
		var rc: String = str(rc_v)
		if not rc.is_empty():
			out["rank_code"] = rc
	var qncn_v: Variant = npc.get(PROP_IS_QNCN)
	if qncn_v != null:
		out["is_qncn"] = bool(qncn_v)
	return out


static func _parse_extra_gear_flags(extra_gear: String) -> Dictionary:
	var flags: Dictionary = {
		"solas_lifejacket": false,
		"sar_swimmer": false,
		"heli_helmet": false,
		"jet_helmet": false,
		"medic_coat": false,
	}
	var cleaned: String = extra_gear.strip_edges().to_lower()
	if cleaned.is_empty() or cleaned == "none":
		return flags
	var normalized: String = cleaned.replace("+", ",").replace(" ", ",")
	var tokens: PackedStringArray = normalized.split(",", false)
	for ti in range(tokens.size()):
		var tok: String = tokens[ti].strip_edges()
		if flags.has(tok):
			flags[tok] = true
	return flags


static func _build_deterministic_seed_appearance(seed_val: int, gear_flags: Dictionary) -> Dictionary:
	var s: int = absi(seed_val) & 0x7FFFFFFF
	var h1: int = (s * 2654435761 + 1013904223) & 0x7FFFFFFF
	var h2: int = (h1 * 1664525 + 1013904223) & 0x7FFFFFFF
	var h3: int = (h2 * 22695477 + 1) & 0x7FFFFFFF

	var face_idx: int = h1 % FISHERMAN_FACE_STYLES.size()
	var face_style: String = FISHERMAN_FACE_STYLES[face_idx]
	var skin_tone: String = FISHERMAN_SKIN_TONES[face_idx]
	var hair_col: Color = FISHERMAN_HAIR_COLORS[2] if face_style == "elder_male" else FISHERMAN_HAIR_COLORS[(h3 >> 3) % 2]

	if bool(gear_flags["sar_swimmer"]):
		return {
			"body_type": "male_adult",
			"face_style": face_style,
			"skin_tone": skin_tone,
			"uniform_style": "oil_ops_navy",
			"shirt": Color(0.09, 0.19, 0.34),
			"trousers": Color(0.08, 0.14, 0.24),
			"shoes": Color(0.09, 0.10, 0.12),
			"hair": hair_col,
			"accent": Color(0.95, 0.42, 0.08),
			"short_sleeves": false,
			"shorts": false,
			"hat": "none",
			"gear": "none",
		}

	var u_style: String = FISHERMAN_UNIFORM_STYLES[(h1 >> 4) % FISHERMAN_UNIFORM_STYLES.size()]
	var shirt_col: Color = FISHERMAN_SHIRT_COLORS[h2 % FISHERMAN_SHIRT_COLORS.size()]
	var trouser_col: Color = FISHERMAN_TROUSER_COLORS[(h2 >> 5) % FISHERMAN_TROUSER_COLORS.size()]
	var short_slv: bool = ((h3 >> 1) % 2) == 0

	return {
		"body_type": "male_adult",
		"face_style": face_style,
		"skin_tone": skin_tone,
		"uniform_style": u_style,
		"shirt": shirt_col,
		"trousers": trouser_col,
		"shoes": Color(0.16, 0.15, 0.14),
		"hair": hair_col,
		"accent": Color(0.22, 0.18, 0.14),
		"short_sleeves": short_slv,
		"shorts": false,
		"hat": "none",
		"gear": "none",
	}


static func _enforce_subtree_metal_hygiene(node: Node, max_dist: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = max_dist
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		mi.set_meta("no_batch", true)
	for child in node.get_children():
		_enforce_subtree_metal_hygiene(child, max_dist)
