extends Node3D
class_name SitChillController

## V3.0 Wave 2 — Self-Contained Sit & Chill Controller (Metal iOS 60 FPS):
## - Detects outdoor stone benches (group "sittable_anchors") & supported indoor ActivitySlots:
##   commander_home/sit_tea, commander_home/dining_commander, commander_office/commander_chair
## - Smoothly transitions into a Cinematic Chill Orbit Camera (~0.11 rad/s scenic orbit)
##   with free touch/mouse drag override (pauses auto-orbit 3.5s then resumes smoothly)
## - Regenerates GameState.stamina at +12.0/s (clamped to 100.0)
## - Stands up cleanly +0.75m in front of the seat along facing direction (collider-safe!)
## - Zero runtime allocations in _process/_physics_process & 0 ObjectDB leaks in _exit_tree()

signal sit_started(seat_info: Dictionary)
signal sit_ended(stand_pos: Vector3)
signal quick_photo_requested

const DETECT_HORIZ_RADIUS: float = 2.6
const DETECT_VERT_TOLERANCE: float = 1.8
const STAMINA_REGEN_PER_SEC: float = 12.0
const AUTO_ORBIT_SPEED_RAD: float = 0.11
const ORBIT_PAUSE_AFTER_DRAG: float = 3.5
const STAND_UP_FORWARD_OFFSET: float = 0.75
const OUTDOOR_ARM_LENGTH: float = 2.85
const INDOOR_ARM_LENGTH: float = 2.05
const CAM_BLEND_DURATION: float = 0.45
const ORBIT_DRAG_SENSITIVITY: float = 0.0052
const MIN_ORBIT_PITCH: float = -0.62
const MAX_ORBIT_PITCH: float = 0.26

const OUTDOOR_STATUS_TEXT := "Đang ngồi hóng gió ngắm biển Trường Sa · Hồi Thể Lực..."

const INDOOR_SEAT_CATALOG: Dictionary = {
	"commander_home": {
		"sit_tea": {
			"seat_name": "Ngồi sofa xem TV VTV1 cùng gia đình",
			"prompt": "[E] Ngồi sofa xem TV VTV1 cùng gia đình",
			"seat_height": 0.535,
			"activity": "sit_watch_tv",
			"prop": "none",
			"status": "Đang ngồi sofa xem Thời sự VTV1 cùng gia đình · Hồi Thể Lực...",
			"cam_yaw": -0.26,
			"cam_pitch": -0.07,
			"cam_arm": 2.65,
			"cam_pivot_offset": Vector3(0.35, 1.18, -0.53),
		},
		"dining_commander": {
			"seat_name": "Ngồi bàn ăn cùng gia đình",
			"prompt": "[E] Ngồi bàn ăn cùng gia đình",
			"pos": Vector3(-8.85, 0.0, 5.30),
			"rot_y": 0.0,
			"seat_height": 0.47,
			"activity": "eat_meal",
			"prop": "none",
			"status": "Đang ngồi bàn ăn quây quần cùng gia đình · Hồi Thể Lực...",
			"cam_yaw": 0.72,
			"cam_pitch": -0.22,
			"cam_arm": 2.15,
			"cam_pivot_offset": Vector3(0.45, 1.05, -0.45),
		},
	},
	"commander_office": {
		"commander_chair": {
			"seat_name": "Ghế Bàn Làm Việc Thủ Trưởng",
			"seat_height": 0.585,
			"activity": "read_book",
			"prop": "clipboard",
			"status": "Đang ngồi bàn làm việc xem sổ lệnh · Hồi Thể Lực...",
		},
	},
	"hq_command": {
		"commander_chair": {
			"seat_name": "Ghế Bàn Làm Việc Đại Tá Quốc Thông",
			"prompt": "[E] Ngồi Ghế Bàn Làm Việc Đại Tá",
			"pos": Vector3(18.40, 0.0, 0.04),
			"rot_y": PI,
			"seat_height": 0.56,
			"activity": "read_book",
			"prop": "clipboard",
			"status": "Đang ngồi bàn làm việc Phòng Thủ Trưởng xem sổ lệnh · Hồi Thể Lực...",
			"cam_arm": 2.20,
			"cam_pitch": -0.14,
		},
		"hq_meeting_chair": {
			"seat_name": "Ghế Chủ Tọa Phòng Họp Tầng 2",
			"prompt": "[E] Ngồi Ghế Chủ Tọa Phòng Họp",
			"pos": Vector3(-4.52, 4.80, 1.80),
			"rot_y": -PI * 0.5,
			"seat_height": 0.52,
			"activity": "sit_talk",
			"prop": "clipboard",
			"status": "Đang ngồi ghế Chủ tọa Phòng Họp Sở Chỉ Huy Tầng 2 · Hồi Thể Lực...",
			"cam_arm": 2.35,
			"cam_pitch": -0.16,
		},
	},
	"guest_house": {
		"lounge_1": {
			"seat_name": "Ghế Tiếp Khách Tầng 1 Nhà Khách",
			"prompt": "[E] Ngồi Ghế Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "drink_tea",
			"prop": "tea_cup",
			"status": "Đang ngồi thưởng trà tại Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.10,
			"cam_pitch": -0.14,
		},
		"lounge_2": {
			"seat_name": "Ghế Tiếp Khách Tầng 1 Nhà Khách",
			"prompt": "[E] Ngồi Ghế Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "drink_tea",
			"prop": "tea_cup",
			"status": "Đang ngồi thưởng trà tại Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.10,
			"cam_pitch": -0.14,
		},
		"lounge_3": {
			"seat_name": "Ghế Tiếp Khách Tầng 1 Nhà Khách",
			"prompt": "[E] Ngồi Ghế Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "drink_tea",
			"prop": "tea_cup",
			"status": "Đang ngồi thưởng trà tại Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.10,
			"cam_pitch": -0.14,
		},
		"lounge_4": {
			"seat_name": "Ghế Tiếp Khách Tầng 1 Nhà Khách",
			"prompt": "[E] Ngồi Ghế Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "drink_tea",
			"prop": "tea_cup",
			"status": "Đang ngồi thưởng trà tại Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.10,
			"cam_pitch": -0.14,
		},
		"delegation_1": {
			"seat_name": "Sofa Phòng Tiếp Khách Tầng 1",
			"prompt": "[E] Ngồi Sofa Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "sit_idle_relaxed",
			"prop": "none",
			"status": "Đang ngồi sofa Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.15,
			"cam_pitch": -0.14,
		},
		"delegation_2": {
			"seat_name": "Sofa Phòng Tiếp Khách Tầng 1",
			"prompt": "[E] Ngồi Sofa Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "sit_idle_relaxed",
			"prop": "none",
			"status": "Đang ngồi sofa Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.15,
			"cam_pitch": -0.14,
		},
		"delegation_3": {
			"seat_name": "Sofa Phòng Tiếp Khách Tầng 1",
			"prompt": "[E] Ngồi Sofa Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "sit_idle_relaxed",
			"prop": "none",
			"status": "Đang ngồi sofa Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.15,
			"cam_pitch": -0.14,
		},
		"delegation_4": {
			"seat_name": "Sofa Phòng Tiếp Khách Tầng 1",
			"prompt": "[E] Ngồi Sofa Phòng Tiếp Khách Tầng 1",
			"seat_height": 0.48,
			"activity": "sit_idle_relaxed",
			"prop": "none",
			"status": "Đang ngồi sofa Phòng Tiếp Khách Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.15,
			"cam_pitch": -0.14,
		},
		"vip_reading_chair": {
			"seat_name": "Ghế Đọc Sách Phòng VIP Tầng 2",
			"prompt": "[E] Ngồi Ghế Đọc Sách Phòng VIP (Ngắm Biển)",
			"pos": Vector3(4.92, 4.20, 6.22),
			"rot_y": -2.8916,
			"seat_height": 0.48,
			"activity": "read_book_2hand",
			"prop": "none",
			"status": "Đang ngồi đọc sách bên cửa sổ Phòng VIP Nhà Khách Thủ Đô · Hồi Thể Lực...",
			"cam_arm": 2.10,
			"cam_pitch": -0.14,
		},
	},
}

var _player: Node3D = null
var _hud: Node = null
var _is_sitting: bool = false
var _is_indoor_seat: bool = false
var _current_seat: Dictionary = {}
var _pre_sit_pos: Vector3 = Vector3.ZERO
var _pre_sit_yaw: float = 0.0
var _prev_camera: Camera3D = null

# Dedicated Cinematic Chill Orbit Camera rig (wall-safe via SpringArm3D Layer 1)
var _cam_pivot: Node3D = null
var _spring_arm: SpringArm3D = null
var _chill_cam: Camera3D = null
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.18
var _target_arm_length: float = OUTDOOR_ARM_LENGTH
var _orbit_pause_timer: float = 0.0
var _orbit_resume_ramp: float = 1.0
var _cam_blend_t: float = 1.0
var _blend_start_xform: Transform3D = Transform3D.IDENTITY
var _mouse_dragging: bool = false

# Pre-allocated physics queries for safe stand-up checks (zero per-call heap churn)
var _stand_capsule: CapsuleShape3D = null
var _stand_shape_query: PhysicsShapeQueryParameters3D = null
var _stand_ray_query: PhysicsRayQueryParameters3D = null


func _ready() -> void:
	_build_orbit_camera_rig()
	_stand_capsule = CapsuleShape3D.new()
	_stand_capsule.radius = 0.36
	_stand_capsule.height = 1.76
	_stand_shape_query = PhysicsShapeQueryParameters3D.new()
	_stand_shape_query.shape = _stand_capsule
	_stand_shape_query.collision_mask = 1
	_stand_ray_query = PhysicsRayQueryParameters3D.new()
	_stand_ray_query.collision_mask = 1


func _exit_tree() -> void:
	_is_sitting = false
	_mouse_dragging = false
	if _chill_cam != null and is_instance_valid(_chill_cam):
		_chill_cam.current = false
		_chill_cam.cull_mask = 1
		_chill_cam.environment = null
	_prev_camera = null
	_player = null
	_hud = null
	_stand_shape_query = null
	_stand_ray_query = null
	_stand_capsule = null


func setup(player: Node3D, hud: Node = null) -> void:
	_player = player
	_hud = hud
	if _spring_arm != null and _player is CollisionObject3D:
		_spring_arm.add_excluded_object((_player as CollisionObject3D).get_rid())


func _build_orbit_camera_rig() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.name = "ChillOrbitPivot"
	_cam_pivot.top_level = true
	add_child(_cam_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "ChillSpringArm"
	_spring_arm.collision_mask = 1
	_spring_arm.spring_length = OUTDOOR_ARM_LENGTH
	_spring_arm.margin = 0.24
	var cam_shape := SphereShape3D.new()
	cam_shape.radius = 0.18
	_spring_arm.shape = cam_shape
	_cam_pivot.add_child(_spring_arm)

	_chill_cam = Camera3D.new()
	_chill_cam.name = "ChillOrbitCamera"
	_chill_cam.fov = 56.0
	_chill_cam.near = 0.10
	_chill_cam.far = 9000.0
	_chill_cam.current = false
	_spring_arm.add_child(_chill_cam)


func is_sitting() -> bool:
	return _is_sitting


func get_current_seat_info() -> Dictionary:
	return _current_seat


func get_chill_camera() -> Camera3D:
	return _chill_cam


func find_nearest_seat(player_pos: Vector3) -> Dictionary:
	if InteriorManager != null and InteriorManager.is_in_interior():
		return _find_nearest_indoor_seat(player_pos)
	return _find_nearest_outdoor_seat(player_pos)


func _find_nearest_outdoor_seat(player_pos: Vector3) -> Dictionary:
	var tree := get_tree()
	if tree == null:
		return {}
	var anchors := tree.get_nodes_in_group("sittable_anchors")
	var best_seat: Dictionary = {}
	var max_r2 := DETECT_HORIZ_RADIUS * DETECT_HORIZ_RADIUS
	var best_d2 := INF

	for i in range(anchors.size()):
		var node := anchors[i]
		if node == null or not is_instance_valid(node) or not (node is Node3D):
			continue
		var n3 := node as Node3D
		var seat_pos: Vector3 = n3.get_meta("seat_pos", n3.global_position)
		if absf(player_pos.y - seat_pos.y) > DETECT_VERT_TOLERANCE:
			continue
		var dx := player_pos.x - seat_pos.x
		var dz := player_pos.z - seat_pos.z
		var d2 := dx * dx + dz * dz
		if d2 <= max_r2 and d2 < best_d2:
			best_d2 = d2
			var seat_yaw: float = float(n3.get_meta("yaw", n3.global_rotation.y))
			var seat_h: float = float(n3.get_meta("seat_height", 0.49))
			var seat_type: String = str(n3.get_meta("seat_type", "stone_bench"))
			var seat_name: String = str(n3.get_meta("seat_name", "Ghế đá Trường Sa"))
			best_seat = {
				"node": n3,
				"seat_pos": seat_pos,
				"yaw": seat_yaw,
				"seat_height": seat_h,
				"seat_type": seat_type,
				"seat_name": seat_name,
				"activity": "sit_chair",
				"prop": "none",
				"status": OUTDOOR_STATUS_TEXT,
				"prompt": "[E] Ngồi Nghỉ / Tận Hưởng (%s)" % seat_name,
				"is_indoor": false,
				"dist_sq": d2,
			}
	return best_seat


func _find_nearest_indoor_seat(player_pos: Vector3) -> Dictionary:
	if InteriorManager == null or not InteriorManager.is_in_interior():
		return {}
	var bid: String = InteriorManager.current_building_id
	if not INDOOR_SEAT_CATALOG.has(bid):
		return {}
	var room: Node3D = InteriorManager.current_room
	if room == null or not is_instance_valid(room) or not room.has_method("get_activity_slots"):
		return {}

	var allowed_slots: Dictionary = INDOOR_SEAT_CATALOG[bid]
	var slots: Array = room.call("get_activity_slots")
	var best_free_seat: Dictionary = {}
	var best_free_d2 := INF
	var max_r2 := DETECT_HORIZ_RADIUS * DETECT_HORIZ_RADIUS

	var seen_slots: Dictionary = {}
	for i in range(slots.size()):
		var entry: Dictionary = slots[i]
		var sname: String = str(entry.get("name", ""))
		if not allowed_slots.has(sname):
			continue
		seen_slots[sname] = true
		var spec: Dictionary = allowed_slots[sname]
		var seat_pos := room.global_position
		var seat_yaw := 0.0
		var marker := entry.get("marker") as Marker3D
		if marker != null and is_instance_valid(marker):
			seat_pos = marker.global_position
			seat_yaw = marker.global_rotation.y
		elif entry.has("transform"):
			var xf: Transform3D = room.global_transform * (entry["transform"] as Transform3D)
			seat_pos = xf.origin
			seat_yaw = xf.basis.get_euler().y
		else:
			continue

		if absf(player_pos.y - seat_pos.y) > DETECT_VERT_TOLERANCE:
			continue
		var dx := player_pos.x - seat_pos.x
		var dz := player_pos.z - seat_pos.z
		var d2 := dx * dx + dz * dz
		if d2 <= max_r2 and d2 < best_free_d2:
			if _is_seat_occupied_by_npc(seat_pos):
				continue
			var slot_h := float(entry.get("seat_height", float(spec["seat_height"])))
			if slot_h <= 0.05:
				slot_h = float(spec["seat_height"])
			var seat_name := str(spec["seat_name"])
			var prompt_txt := str(spec.get("prompt", "[E] Ngồi Nghỉ / Tận Hưởng (%s)" % seat_name))
			var cand := {
				"node": marker,
				"building_id": bid,
				"slot_name": sname,
				"seat_pos": seat_pos,
				"yaw": seat_yaw,
				"seat_height": slot_h,
				"seat_type": "%s/%s" % [bid, sname],
				"seat_name": seat_name,
				"activity": str(spec["activity"]),
				"prop": str(spec["prop"]),
				"status": str(spec["status"]),
				"prompt": prompt_txt,
				"is_indoor": true,
				"dist_sq": d2,
			}
			if spec.has("cam_yaw"):
				cand["cam_yaw"] = float(spec["cam_yaw"])
			if spec.has("cam_pitch"):
				cand["cam_pitch"] = float(spec["cam_pitch"])
			if spec.has("cam_arm"):
				cand["cam_arm"] = float(spec["cam_arm"])
			if spec.has("cam_pivot_offset"):
				cand["cam_pivot_offset"] = spec["cam_pivot_offset"]
			best_free_d2 = d2
			best_free_seat = cand

	# Fallback for catalog indoor seats that define room-local pos/rot_y directly
	for sname_k in allowed_slots.keys():
		var sname_fb: String = str(sname_k)
		if seen_slots.has(sname_fb):
			continue
		var spec_fb: Dictionary = allowed_slots[sname_fb]
		if not spec_fb.has("pos"):
			continue
		var seat_pos_fb: Vector3 = room.to_global(spec_fb["pos"] as Vector3)
		var seat_yaw_fb: float = room.global_rotation.y + float(spec_fb.get("rot_y", 0.0))
		if absf(player_pos.y - seat_pos_fb.y) > DETECT_VERT_TOLERANCE:
			continue
		var dx_f := player_pos.x - seat_pos_fb.x
		var dz_f := player_pos.z - seat_pos_fb.z
		var d2_f := dx_f * dx_f + dz_f * dz_f
		if d2_f <= max_r2 and d2_f < best_free_d2:
			if _is_seat_occupied_by_npc(seat_pos_fb):
				continue
			var seat_name_fb := str(spec_fb["seat_name"])
			var cand_fb := {
				"node": null,
				"building_id": bid,
				"slot_name": sname_fb,
				"seat_pos": seat_pos_fb,
				"yaw": seat_yaw_fb,
				"seat_height": float(spec_fb.get("seat_height", 0.47)),
				"seat_type": "%s/%s" % [bid, sname_fb],
				"seat_name": seat_name_fb,
				"activity": str(spec_fb["activity"]),
				"prop": str(spec_fb["prop"]),
				"status": str(spec_fb["status"]),
				"prompt": str(spec_fb.get("prompt", "[E] Ngồi Nghỉ / Tận Hưởng (%s)" % seat_name_fb)),
				"is_indoor": true,
				"dist_sq": d2_f,
			}
			if spec_fb.has("cam_yaw"):
				cand_fb["cam_yaw"] = float(spec_fb["cam_yaw"])
			if spec_fb.has("cam_pitch"):
				cand_fb["cam_pitch"] = float(spec_fb["cam_pitch"])
			if spec_fb.has("cam_arm"):
				cand_fb["cam_arm"] = float(spec_fb["cam_arm"])
			if spec_fb.has("cam_pivot_offset"):
				cand_fb["cam_pivot_offset"] = spec_fb["cam_pivot_offset"]
			best_free_d2 = d2_f
			best_free_seat = cand_fb
	return best_free_seat


func _is_seat_occupied_by_npc(seat_pos: Vector3) -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for n: Node in tree.get_nodes_in_group("island_npcs"):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var n3 := n as Node3D
		if not n3.visible:
			continue
		var np: Vector3 = n3.global_position
		if absf(np.y - seat_pos.y) > 0.65:
			continue
		var dx: float = np.x - seat_pos.x
		var dz: float = np.z - seat_pos.z
		if (dx * dx + dz * dz) < 0.45 * 0.45:
			return true
	return false


func resolve_indoor_seat_by_id(seat_id: String, building_id_hint: String = "") -> Dictionary:
	var clean_id: String = seat_id.strip_edges()
	if clean_id.is_empty():
		return {}
	if InteriorManager == null or not InteriorManager.is_in_interior():
		return {}
	var room: Node3D = InteriorManager.current_room
	if room == null or not is_instance_valid(room):
		return {}
	var bid: String = building_id_hint.strip_edges()
	if bid.is_empty():
		bid = str(InteriorManager.current_building_id)
	var allowed_slots: Dictionary = INDOOR_SEAT_CATALOG.get(bid, {}) as Dictionary if INDOOR_SEAT_CATALOG.has(bid) else {}
	var spec: Dictionary = allowed_slots.get(clean_id, {}) as Dictionary if allowed_slots.has(clean_id) else {}

	# 1. Prefer registered room ActivitySlot marker/transform (exact world coordinates, 0 approach clipping!)
	if room.has_method("get_activity_slots"):
		var slots_v: Variant = room.call("get_activity_slots")
		if slots_v is Array:
			for entry_v: Variant in (slots_v as Array):
				if not (entry_v is Dictionary):
					continue
				var entry := entry_v as Dictionary
				if str(entry.get("name", "")) != clean_id:
					continue
				var seat_pos: Vector3 = room.global_position
				var seat_yaw: float = room.global_rotation.y
				var marker := entry.get("marker") as Marker3D
				if marker != null and is_instance_valid(marker):
					seat_pos = marker.global_position
					seat_yaw = marker.global_rotation.y
				elif entry.has("transform"):
					var xf: Transform3D = room.global_transform * (entry["transform"] as Transform3D)
					seat_pos = xf.origin
					seat_yaw = xf.basis.get_euler().y
				var slot_h: float = float(entry.get("seat_height", float(spec.get("seat_height", 0.52))))
				if slot_h <= 0.05:
					slot_h = float(spec.get("seat_height", 0.52))
				var seat_name: String = str(spec.get("seat_name", clean_id))
				var act_str: String = str(spec.get("activity", str(entry.get("activity", "sit_talk"))))
				var prop_str: String = str(spec.get("prop", str(entry.get("prop", "none"))))
				var res_slot: Dictionary = {
					"node": marker,
					"building_id": bid,
					"seat_id": clean_id,
					"slot_name": clean_id,
					"seat_pos": seat_pos,
					"yaw": seat_yaw,
					"seat_height": slot_h,
					"seat_type": "%s/%s" % [bid, clean_id],
					"seat_name": seat_name,
					"activity": act_str,
					"prop": prop_str,
					"status": str(spec.get("status", OUTDOOR_STATUS_TEXT)),
					"prompt": str(spec.get("prompt", "[E] Ngồi %s" % seat_name)),
					"is_indoor": true,
					"dist_sq": 0.0,
				}
				if spec.has("cam_yaw"):
					res_slot["cam_yaw"] = float(spec["cam_yaw"])
				if spec.has("cam_pitch"):
					res_slot["cam_pitch"] = float(spec["cam_pitch"])
				if spec.has("cam_arm"):
					res_slot["cam_arm"] = float(spec["cam_arm"])
				if spec.has("cam_pivot_offset"):
					res_slot["cam_pivot_offset"] = spec["cam_pivot_offset"]
				return res_slot

	# 2. Catalog direct local position fallback (e.g. hq_meeting_chair at (-4.52, 4.80, 1.80), rot_y = -PI * 0.5)
	if not spec.is_empty() and spec.has("pos"):
		var seat_pos_fb: Vector3 = room.to_global(spec["pos"] as Vector3)
		var seat_yaw_fb: float = room.global_rotation.y + float(spec.get("rot_y", 0.0))
		var seat_name_fb: String = str(spec.get("seat_name", clean_id))
		var res_fb: Dictionary = {
			"node": null,
			"building_id": bid,
			"seat_id": clean_id,
			"slot_name": clean_id,
			"seat_pos": seat_pos_fb,
			"yaw": seat_yaw_fb,
			"seat_height": float(spec.get("seat_height", 0.52)),
			"seat_type": "%s/%s" % [bid, clean_id],
			"seat_name": seat_name_fb,
			"activity": str(spec.get("activity", "sit_talk")),
			"prop": str(spec.get("prop", "none")),
			"status": str(spec.get("status", OUTDOOR_STATUS_TEXT)),
			"prompt": str(spec.get("prompt", "[E] Ngồi %s" % seat_name_fb)),
			"is_indoor": true,
			"dist_sq": 0.0,
		}
		if spec.has("cam_yaw"):
			res_fb["cam_yaw"] = float(spec["cam_yaw"])
		if spec.has("cam_pitch"):
			res_fb["cam_pitch"] = float(spec["cam_pitch"])
		if spec.has("cam_arm"):
			res_fb["cam_arm"] = float(spec["cam_arm"])
		if spec.has("cam_pivot_offset"):
			res_fb["cam_pivot_offset"] = spec["cam_pivot_offset"]
		return res_fb

	return {}


func sit_on_anchor(seat_data: Variant, use_external_camera: bool = false) -> bool:
	if _player == null or not is_instance_valid(_player):
		return false

	var resolved_data: Dictionary = {}
	var direct_seat_id: String = ""
	if seat_data is String:
		direct_seat_id = (seat_data as String).strip_edges()
		resolved_data = resolve_indoor_seat_by_id(direct_seat_id)
	elif seat_data is Dictionary:
		var raw_d := seat_data as Dictionary
		direct_seat_id = str(raw_d.get("seat_id", raw_d.get("slot_name", ""))).strip_edges()
		if not raw_d.has("seat_pos") and not direct_seat_id.is_empty():
			resolved_data = resolve_indoor_seat_by_id(direct_seat_id, str(raw_d.get("building_id", "")))
			for k: Variant in raw_d.keys():
				if not resolved_data.has(k) or k == "use_external_camera" or k == "allow_during_modal":
					resolved_data[k] = raw_d[k]
		else:
			resolved_data = raw_d.duplicate()
	else:
		return false

	if resolved_data.is_empty():
		return false

	var slot_id_norm: String = str(resolved_data.get("slot_name", resolved_data.get("seat_id", direct_seat_id))).strip_edges()
	var is_hq_meeting_chair: bool = (slot_id_norm == "hq_meeting_chair")
	if _is_sitting:
		if is_hq_meeting_chair and str(_current_seat.get("slot_name", _current_seat.get("seat_id", ""))) == "hq_meeting_chair":
			return true
		return false

	var allow_modal: bool = is_hq_meeting_chair or bool(resolved_data.get("allow_during_modal", false))
	if GameState != null:
		if GameState.cinematic_playing or GameState.title_screen_open or GameState.tablet_open or GameState.minigame_active:
			return false
		if GameState.modal_open and not allow_modal:
			return false
	if InteriorManager != null and InteriorManager.is_transitioning:
		return false

	var seat_pos: Vector3 = resolved_data.get("seat_pos", _player.global_position)
	var seat_yaw: float = float(resolved_data.get("yaw", _player.rotation.y))
	var seat_height: float = float(resolved_data.get("seat_height", 0.52 if is_hq_meeting_chair else 0.49))
	var activity: String = str(resolved_data.get("activity", "sit_talk" if is_hq_meeting_chair else "sit_chair"))
	var prop_id: String = str(resolved_data.get("prop", "clipboard" if is_hq_meeting_chair else "none"))
	var is_indoor: bool = bool(resolved_data.get("is_indoor", InteriorManager != null and InteriorManager.is_in_interior()))
	var ext_cam: bool = use_external_camera or bool(resolved_data.get("use_external_camera", false))

	_pre_sit_pos = _player.global_position
	_pre_sit_yaw = _player.rotation.y
	_current_seat = resolved_data.duplicate()
	if not slot_id_norm.is_empty():
		_current_seat["slot_name"] = slot_id_norm
		_current_seat["seat_id"] = slot_id_norm
	_is_indoor_seat = is_indoor
	_is_sitting = true
	_mouse_dragging = false
	_orbit_pause_timer = 0.0
	_orbit_resume_ramp = 1.0

	var vp := get_viewport()
	if vp != null:
		var cur_cam := vp.get_camera_3d()
		if cur_cam != null and is_instance_valid(cur_cam) and cur_cam.name != "HQMeetingCamera":
			_prev_camera = cur_cam
			_blend_start_xform = cur_cam.global_transform
		else:
			_prev_camera = null
			_blend_start_xform = Transform3D(Basis(Vector3.UP, seat_yaw), seat_pos + Vector3(0.0, 1.5, 0.0))

	if _player.has_method("enter_sit_chill"):
		_player.call("enter_sit_chill", seat_pos, seat_yaw, seat_height, activity, prop_id)

	# Position scenic orbit camera at flattering 3/4 front-side vista framing Thu Truong + horizon/room
	_target_arm_length = float(resolved_data.get("cam_arm", INDOOR_ARM_LENGTH if is_indoor else OUTDOOR_ARM_LENGTH))
	if resolved_data.has("cam_yaw"):
		_orbit_yaw = wrapf(seat_yaw + float(resolved_data["cam_yaw"]), -PI, PI)
	else:
		_orbit_yaw = wrapf(seat_yaw + PI + 0.65, -PI, PI)
	_orbit_pitch = float(resolved_data.get("cam_pitch", -0.15 if is_indoor else -0.18))
	var pivot_ofs: Vector3 = resolved_data.get("cam_pivot_offset", Vector3(0.0, 1.08, 0.0)) as Vector3
	if _cam_pivot != null:
		_cam_pivot.global_position = seat_pos + pivot_ofs
		_cam_pivot.rotation = Vector3(_orbit_pitch, _orbit_yaw, 0.0)
	if _spring_arm != null:
		_spring_arm.spring_length = _target_arm_length
	_cam_blend_t = 0.0
	if _chill_cam != null:
		if InteriorManager != null and InteriorManager.is_live_layer_isolation_active():
			_chill_cam.cull_mask = 2
			var room: Node3D = InteriorManager.current_room
			if room != null and is_instance_valid(room) and room.has_method("get_camera_environment"):
				_chill_cam.environment = room.call("get_camera_environment") as Environment
			else:
				_chill_cam.environment = null
		else:
			_chill_cam.cull_mask = 1
			_chill_cam.environment = null
		_chill_cam.fov = 54.0 if is_indoor else 58.0
		if not ext_cam:
			_chill_cam.top_level = true
			_chill_cam.global_transform = _blend_start_xform
			_chill_cam.current = true
			_chill_cam.make_current()
		else:
			_chill_cam.current = false
			_cam_blend_t = 1.0

	sit_started.emit(_current_seat)
	return true


func stand_up(immediate: bool = false, keep_current_pos: bool = false) -> Vector3:
	if not _is_sitting:
		return _player.global_position if (_player != null and is_instance_valid(_player)) else Vector3.ZERO

	var stand_pos := _compute_safe_stand_pos()
	var seat_yaw: float = float(_current_seat.get("yaw", _pre_sit_yaw))
	if _player != null and is_instance_valid(_player):
		if keep_current_pos or absf(stand_pos.y - _player.global_position.y) > 20.0:
			stand_pos = _player.global_position
			if keep_current_pos:
				seat_yaw = _player.rotation.y
	_is_sitting = false
	_mouse_dragging = false
	GameState.release_mouse_capture()

	if _chill_cam != null:
		_chill_cam.current = false
		_chill_cam.cull_mask = 1
		_chill_cam.environment = null
		_chill_cam.top_level = false
		_chill_cam.position = Vector3.ZERO
		_chill_cam.rotation = Vector3.ZERO

	if _player != null and is_instance_valid(_player):
		if _player.has_method("exit_sit_chill"):
			_player.call("exit_sit_chill", stand_pos, seat_yaw)
		else:
			_player.global_position = stand_pos
			_player.rotation.y = seat_yaw

	if _prev_camera != null and is_instance_valid(_prev_camera) and _prev_camera.name != "HQMeetingCamera":
		_prev_camera.current = true
		if immediate:
			_prev_camera.make_current()
	_prev_camera = null
	_current_seat.clear()

	sit_ended.emit(stand_pos)
	return stand_pos


func request_quick_photo() -> void:
	if _is_sitting:
		quick_photo_requested.emit()


func apply_orbit_drag(delta_px: Vector2) -> void:
	if not _is_sitting:
		return
	if delta_px.length_squared() < 0.0001:
		return
	_orbit_yaw = wrapf(_orbit_yaw - delta_px.x * ORBIT_DRAG_SENSITIVITY, -PI, PI)
	_orbit_pitch = clampf(_orbit_pitch - delta_px.y * (ORBIT_DRAG_SENSITIVITY * 0.85), MIN_ORBIT_PITCH, MAX_ORBIT_PITCH)
	_orbit_pause_timer = ORBIT_PAUSE_AFTER_DRAG
	_orbit_resume_ramp = 0.0


func _compute_safe_stand_pos() -> Vector3:
	var seat_pos: Vector3 = _current_seat.get("seat_pos", _pre_sit_pos)
	var seat_yaw: float = float(_current_seat.get("yaw", _pre_sit_yaw))
	# Characters face local -Z -> facing direction in world XZ is (-sin(yaw), 0, -cos(yaw))
	var fwd := Vector3(-sin(seat_yaw), 0.0, -cos(seat_yaw)).normalized()
	var right := Vector3(cos(seat_yaw), 0.0, -sin(seat_yaw)).normalized()

	# Primary candidate is ALWAYS exact +0.75m directly in front of the seat along facing direction!
	# For hq_meeting_chair, the grand mahogany table sits directly ahead (+X), so prioritize clear rear/side carpet spots first!
	var slot_nm: String = str(_current_seat.get("slot_name", _current_seat.get("seat_id", "")))
	var candidates: Array[Vector3]
	if slot_nm == "hq_meeting_chair":
		candidates = [
			seat_pos - fwd * 0.98,
			seat_pos - right * 1.15 - fwd * 0.20,
			seat_pos + right * 1.15 - fwd * 0.20,
			seat_pos - fwd * 1.35,
			_pre_sit_pos,
		]
	else:
		candidates = [
			seat_pos + fwd * STAND_UP_FORWARD_OFFSET,
			seat_pos + fwd * 0.62,
			seat_pos - fwd * 0.82,
			seat_pos + right * 1.08,
			seat_pos - right * 1.08,
			_pre_sit_pos,
		]

	var world := get_world_3d()
	if world == null or _stand_shape_query == null or _stand_ray_query == null:
		return candidates[0]
	var space := world.direct_space_state
	if space == null:
		return candidates[0]

	for i in range(candidates.size()):
		var cand: Vector3 = candidates[i]
		# 1. Confirm solid walkable floor underneath candidate (within +/-0.65m of seat base Y)
		_stand_ray_query.from = Vector3(cand.x, seat_pos.y + 0.90, cand.z)
		_stand_ray_query.to = Vector3(cand.x, seat_pos.y - 0.85, cand.z)
		var floor_hit := space.intersect_ray(_stand_ray_query)
		if floor_hit.is_empty():
			continue
		var ground_y: float = (floor_hit["position"] as Vector3).y
		var ground_n: Vector3 = floor_hit.get("normal", Vector3.UP)
		if ground_n.y < 0.72 or absf(ground_y - seat_pos.y) > 0.32:
			continue

		# 2. Confirm full PlayerCommander capsule clearance (r=0.36, h=1.76) above floor (no desk/table/wall overlap!)
		var check_center := Vector3(cand.x, ground_y + 0.92, cand.z)
		_stand_shape_query.transform = Transform3D(Basis.IDENTITY, check_center)
		var hits := space.intersect_shape(_stand_shape_query, 1)
		if hits.is_empty():
			return Vector3(cand.x, ground_y + 0.04, cand.z)

	return Vector3(_pre_sit_pos.x, maxf(_pre_sit_pos.y, seat_pos.y + 0.04), _pre_sit_pos.z)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_sitting:
		return
	if _chill_cam == null or not _chill_cam.current:
		if _mouse_dragging:
			_mouse_dragging = false
			GameState.release_mouse_capture()
		return
	if GameState.is_gameplay_input_blocked():
		if _mouse_dragging:
			_mouse_dragging = false
			GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = mb.pressed
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				if _mouse_dragging:
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				else:
					GameState.release_mouse_capture()
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_arm_length = clampf(_target_arm_length - 0.25, 1.55, 4.40)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_arm_length = clampf(_target_arm_length + 0.25, 1.55, 4.40)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		apply_orbit_drag(mm.relative * GameState.touch_sensitivity)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _is_sitting:
		return

	if GameState != null and GameState.is_gameplay_input_blocked():
		if _mouse_dragging:
			_mouse_dragging = false
			GameState.release_mouse_capture()
	else:
		# Rapid stamina recovery (+12.0/s clamped to 100.0 inside GameState)
		GameState.add_stamina(STAMINA_REGEN_PER_SEC * delta)

	# Pause auto-orbit for 3.5s after user drags, then smoothly resume graceful scenic orbit
	if _orbit_pause_timer > 0.0:
		_orbit_pause_timer = maxf(0.0, _orbit_pause_timer - delta)
	else:
		_orbit_resume_ramp = minf(1.0, _orbit_resume_ramp + delta * 0.75)
		_orbit_yaw = wrapf(_orbit_yaw + AUTO_ORBIT_SPEED_RAD * _orbit_resume_ramp * delta, -PI, PI)

	if _cam_pivot != null and _spring_arm != null and _chill_cam != null and _chill_cam.current:
		var seat_pos: Vector3 = _current_seat.get("seat_pos", _pre_sit_pos)
		var pivot_ofs: Vector3 = _current_seat.get("cam_pivot_offset", Vector3(0.0, 1.08, 0.0)) as Vector3
		_cam_pivot.global_position = seat_pos + pivot_ofs
		_cam_pivot.rotation = Vector3(_orbit_pitch, _orbit_yaw, 0.0)
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, _target_arm_length, clampf(delta * 8.0, 0.0, 1.0))

		if _cam_blend_t < 1.0:
			_cam_blend_t = minf(1.0, _cam_blend_t + delta / CAM_BLEND_DURATION)
			var ease_u := 1.0 - pow(1.0 - _cam_blend_t, 3.0)
			var arm_len := _spring_arm.get_hit_length()
			if arm_len <= 0.05:
				arm_len = _spring_arm.spring_length
			var target_xform := _spring_arm.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, arm_len))
			_chill_cam.top_level = true
			_chill_cam.global_transform = _blend_start_xform.interpolate_with(target_xform, ease_u)
			if _cam_blend_t >= 1.0:
				_chill_cam.top_level = false
				_chill_cam.position = Vector3.ZERO
				_chill_cam.rotation = Vector3.ZERO
		else:
			if _chill_cam.top_level:
				_chill_cam.top_level = false
				_chill_cam.position = Vector3.ZERO
				_chill_cam.rotation = Vector3.ZERO
