extends Node3D
class_name BastionOpsInterior

## V6.0.4 Wave 2 - K-300P Bastion-P Coastal Missile Command Bunker ("Phong Chi Huy Ten Lua Bastion-P")
## Building ID: "bastion_ops" | Site ID: "bastion_se"
## Architecture & Metal iOS 60 FPS Guardrails:
## - Reinforced steel-concrete command bunker 13.0m x 9.5m x 3.5m (walkable floor + wall colliders,
##   structural steel ribs, ballistic server racks, central maritime tactical sandtable, 2 K-380P
##   fire-control consoles, Monolit-B procedural radar display sweeping at 10 Hz)
## - Visual Layer 1/2 Live-Feed isolation: ZERO WorldEnvironment node (exposes get_camera_environment()),
##   2 soft unshadowed interior fill lights strictly on Visual Layer 2 (light_cull_mask = 2), 0 LightmapGI
## - Live Layer-1 SubViewport (384x240 @ 8 Hz, MSAA_DISABLED, positional_shadow_atlas_size = 0, cull_mask = 1)
##   wall screen aimed directly at BastionP_TEL_1/2 around (180.0, 6.5, -133.5)
## - Full resource/ViewportTexture cleanup in _exit_tree() -> 0 ObjectDB leaks!

const ROOM_W: float = 13.0
const ROOM_D: float = 9.5
const ROOM_H: float = 3.50
const WALL_T: float = 0.38

const LIVE_FEED_SIZE := Vector2i(384, 240)
const LIVE_FEED_INTERVAL: float = 0.125 # 8 Hz Metal mobile throttle
const RADAR_INTERVAL: float = 0.10 # 10 Hz Monolit-B procedural radar sweep

## Unobstructed coastal camera overlooking both BastionP_TEL_1 (174.2, -133.5) & TEL_2 (186.2, -133.5)
## Strictly East of K-342P camo gantry (x > 169.2) and South of low breastwork -> 0 foreground clipping!
const LIVE_CAM_POS := Vector3(172.0, 8.2, -117.5)
const LIVE_CAM_TARGET := Vector3(180.0, 6.5, -133.5)

@export var default_variant: String = "bastion_ops"

var _building_id: String = "bastion_ops"
var _built_variant_id: String = ""
var _building_name: String = "Phòng Chỉ Huy Tên Lửa Bastion-P"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _game_state: Node = null
var _marine_base_cache: Node = null
var _defense_sim_cache: Node = null
var _c4isr_net_cache: Node = null

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _led_mats: Array[StandardMaterial3D] = []
var _screen_mats: Array[StandardMaterial3D] = []
var _screen_meshes: Array[MeshInstance3D] = []

var _camera_env: Environment = null
var _sandtable_sweep_arm: Node3D = null

## Live Layer-1 Bastion-P TEL Wall Feed SubViewport (384x240 @ 8 Hz, cull_mask = 1)
var _live_vp: SubViewport = null
var _live_cam: Camera3D = null
var _live_feed_accum: float = 0.0
var _live_feed_init_frames: int = 0
var _live_feed_paused: bool = false
var _wall_header_label: Label3D = null
var _wall_footer_label: Label3D = null
var _wall_status_dot_mat: StandardMaterial3D = null

## Procedural 2D Monolit-B Coastal Radar SubViewport (384x240 @ 10 Hz, disable_3d = true)
var _radar_vp: SubViewport = null
var _radar_canvas: Control = null
var _radar_accum: float = 0.0
var _anim_time: float = 0.0


# ==============================================================================
# INNER CLASS: Monolit-B Coastal Over-The-Horizon Radar Display (384x240 @ 10 Hz)
# ==============================================================================
class MonolitBRadarCanvas extends Control:
	var sweep_rad: float = 0.0
	var elev_deg: float = 0.0
	var ammo_cur: int = 4
	var ammo_max: int = 4
	var alert_active: bool = false
	var barge_active: bool = false
	var barge_xz: Vector2 = Vector2(880.0, -180.0)
	var lock_active: bool = false
	var lock_xz: Vector2 = Vector2(880.0, -180.0)
	var csb8002_xz: Vector2 = Vector2(236.5, 58.0)
	var kilo636_xz: Vector2 = Vector2(68.0, 16.5)
	var c4isr_sea_tracks: Array = []
	var clock_str: String = "06:45"

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		if sz.x < 64.0 or sz.y < 64.0:
			return

		var bg_col := Color(0.014, 0.052, 0.088, 1.0)
		var primary := Color(0.24, 0.92, 1.0, 1.0)
		var ring_col := Color(0.14, 0.56, 0.72, 0.65)
		var amber := Color(1.0, 0.78, 0.24, 1.0)
		var green := Color(0.24, 1.0, 0.56, 1.0)
		var red_col := Color(1.0, 0.34, 0.26, 1.0)

		draw_rect(Rect2(Vector2.ZERO, sz), bg_col, true)

		# Left circular Monolit-B maritime PPI scope
		var center := Vector2(118.0, 126.0)
		var max_r := 88.0
		for ri: int in range(1, 5):
			var rr := max_r * (float(ri) / 4.0)
			draw_arc(center, rr, 0.0, TAU, 40, ring_col, 1.2)
		for si: int in range(12):
			var a := (float(si) / 12.0) * TAU
			draw_line(center, center + Vector2(cos(a), sin(a)) * max_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.35), 1.0)

		# Phosphor sweep sector
		var trail_steps := 10
		for ti: int in range(trail_steps):
			var frac := 1.0 - float(ti) / float(trail_steps)
			var a := sweep_rad - float(ti) * 0.065
			draw_line(center, center + Vector2(cos(a), sin(a)) * max_r, Color(primary.r, primary.g, primary.b, frac * 0.36), 3.0)
		draw_line(center, center + Vector2(cos(sweep_rad), sin(sweep_rad)) * max_r, primary.lightened(0.35), 2.0)

		# Origin Truong Sa Lon marker
		draw_circle(center, 4.5, green)
		draw_arc(center, 9.0, 0.0, TAU, 16, primary, 1.2)

		# Surface maritime contacts (live world XZ -> PPI scope, scale ~1250m -> max_r)
		var scale_m := max_r / 1250.0
		var site_xz := Vector2(169.0, -134.0)
		var contacts: Array[Array] = [
			[kilo636_xz, "Kilo 636", primary],
			[csb8002_xz, "CSB 8002", green],
			[Vector2(1555.0, 1315.0), "DK1/15", amber],
		]
		for c_arr: Array in contacts:
			var cofs := ((c_arr[0] as Vector2) - site_xz) * scale_m
			if cofs.length() > max_r * 0.90:
				cofs = cofs.normalized() * (max_r * 0.90)
			var cp := center + cofs
			var ccol: Color = c_arr[2] as Color
			draw_circle(cp, 3.0, ccol)
			if font != null:
				var lbl := str(c_arr[1])
				if cp.x < center.x - 1.0:
					draw_string(font, cp + Vector2(-50.0, 3.0), lbl, HORIZONTAL_ALIGNMENT_RIGHT, 45.0, 9, ccol)
				else:
					draw_string(font, cp + Vector2(5.0, 3.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, 54.0, 9, ccol)

		var assigned_sea_label := ""
		for tr_check: Variant in c4isr_sea_tracks:
			if tr_check is Dictionary and str((tr_check as Dictionary).get("assigned_action", "")) == "handoff_bastion":
				assigned_sea_label = str((tr_check as Dictionary).get("callsign", "SEA")).left(9)
				break

		if barge_active:
			var bofs := (barge_xz - site_xz) * scale_m
			if bofs.length() > max_r * 0.90:
				bofs = bofs.normalized() * (max_r * 0.90)
			var bp := center + bofs
			draw_rect(Rect2(bp - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), red_col, false, 1.8)
			draw_circle(bp, 2.6, amber)
			if font != null:
				draw_string(font, bp + Vector2(6.0, 3.0), assigned_sea_label if not assigned_sea_label.is_empty() else "BIA TAU", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 9, red_col)

		if lock_active:
			var lofs := (lock_xz - site_xz) * scale_m
			if lofs.length() > max_r * 0.90:
				lofs = lofs.normalized() * (max_r * 0.90)
			var lp := center + lofs
			draw_arc(lp, 8.5, 0.0, TAU, 16, red_col, 1.5)
			draw_line(center, lp, Color(red_col.r, red_col.g, red_col.b, 0.45), 1.2)

		# Live C4ISR Sea Targets (BOGEY-SEA, skipping duplicate if already shown as locked Bastion barge!)
		for tr_v: Variant in c4isr_sea_tracks:
			if not (tr_v is Dictionary):
				continue
			var tr := tr_v as Dictionary
			if barge_active and str(tr.get("assigned_action", "")) == "handoff_bastion":
				continue
			var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
			var tofs := (Vector2(tp.x, tp.z) - site_xz) * scale_m
			if tofs.length() > max_r * 0.90:
				tofs = tofs.normalized() * (max_r * 0.90)
			var tpos := center + tofs
			var iff_s := str(tr.get("iff", "UNKNOWN"))
			var tcol := red_col if iff_s == "HOSTILE" else (green if iff_s == "CIVIL_SAFE" else amber)
			draw_rect(Rect2(tpos - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), tcol, true)
			if font != null:
				draw_string(font, tpos + Vector2(6.0, 3.0), str(tr.get("callsign", "SEA")).left(9), HORIZONTAL_ALIGNMENT_LEFT, 58.0, 8, tcol)

		# Top Header Bar
		draw_rect(Rect2(0.0, 0.0, sz.x, 24.0), Color(0.02, 0.11, 0.17, 0.96), true)
		if font != null:
			draw_string(font, Vector2(8.0, 16.0), "MONOLIT-B · RADAR BO BIEN K-300P", HORIZONTAL_ALIGNMENT_LEFT, 290.0, 11, primary)
			draw_string(font, Vector2(sz.x - 48.0, 16.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, 44.0, 11, Color(0.86, 0.97, 1.0))

		# Right Telemetry Column
		var rx := 224.0
		var rw := sz.x - rx - 8.0
		draw_rect(Rect2(rx, 32.0, rw, sz.y - 42.0), Color(0.02, 0.09, 0.14, 0.92), true)
		draw_rect(Rect2(rx, 32.0, rw, sz.y - 42.0), Color(primary.r, primary.g, primary.b, 0.50), false, 1.2)
		if font != null:
			draw_string(font, Vector2(rx + 8.0, 50.0), "HE THONG: BASTION-P", HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 10, primary)
			draw_string(font, Vector2(rx + 8.0, 68.0), "DAN: P-800 ONIKS", HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 10, Color(0.84, 0.95, 1.0))
			draw_string(font, Vector2(rx + 8.0, 90.0), "CO SO DAN: %d / %d" % [ammo_cur, ammo_max], HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 11, green if ammo_cur > 0 else red_col)
			draw_string(font, Vector2(rx + 8.0, 110.0), "GOC NANG: %.0f DEG" % elev_deg, HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 11, amber if elev_deg > 1.0 else Color(0.75, 0.90, 0.96))
			var st_txt := "SAN SANG PHONG" if elev_deg >= 88.0 else ("DANG NANG BE" if elev_deg > 1.0 else "TRUC BAN SSCĐ")
			var st_col := red_col if elev_deg >= 88.0 else (amber if alert_active or elev_deg > 1.0 else green)
			draw_string(font, Vector2(rx + 8.0, 134.0), "TRANG THAI:", HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 9, Color(0.66, 0.84, 0.92))
			draw_string(font, Vector2(rx + 8.0, 150.0), st_txt, HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 11, st_col)
			var lock_txt := "DA KHOA MUC TIEU" if lock_active else "CHUA KHOA GPS"
			draw_string(font, Vector2(rx + 8.0, 174.0), lock_txt, HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 10, red_col if lock_active else Color(0.66, 0.84, 0.92))
			draw_string(font, Vector2(rx + 8.0, 198.0), "K-380P -> K-340P OK", HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 9, green)
			draw_string(font, Vector2(rx + 8.0, 214.0), "TAM BAN: 300 KM", HORIZONTAL_ALIGNMENT_LEFT, rw - 12.0, 9, primary)

		# Outer crisp bezel outline
		draw_rect(Rect2(1.5, 1.5, sz.x - 3.0, sz.y - 3.0), primary, false, 2.0)


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR CONTRACT
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _building_id.is_empty():
		_building_id = default_variant if not default_variant.is_empty() else "bastion_ops"
	if _built_variant_id.is_empty():
		_build_current_variant()
	_sync_live_feed(true)
	_sync_radar_display()


func _exit_tree() -> void:
	_live_feed_paused = false
	_detach_viewport_resources()
	_activity_slots.clear()
	_interactables.clear()
	_led_mats.clear()
	_camera_env = null
	_sandtable_sweep_arm = null
	_spawn_point = null
	_live_vp = null
	_live_cam = null
	_radar_vp = null
	_radar_canvas = null
	_wall_header_label = null
	_wall_footer_label = null
	_wall_status_dot_mat = null
	_marine_base_cache = null
	_defense_sim_cache = null
	_c4isr_net_cache = null
	_game_state = null


func _process(delta: float) -> void:
	_anim_time += delta

	if _sandtable_sweep_arm != null and is_instance_valid(_sandtable_sweep_arm):
		_sandtable_sweep_arm.rotation.y = fposmod(_sandtable_sweep_arm.rotation.y + delta * 1.35, TAU)

	for li: int in range(_led_mats.size()):
		var lmat := _led_mats[li]
		if lmat != null:
			var wave := 0.5 + 0.5 * sin(_anim_time * (2.4 + float(li) * 0.8) + float(li) * 1.6)
			lmat.emission_energy_multiplier = 1.15 + wave * 1.55

	if not _live_feed_paused:
		_live_feed_accum += delta
		if _live_feed_init_frames < 3 or _live_feed_accum >= LIVE_FEED_INTERVAL:
			_live_feed_accum = 0.0
			if _live_feed_init_frames < 3:
				_live_feed_init_frames += 1
			_sync_live_feed(false)

		_radar_accum += delta
		if _radar_accum >= RADAR_INTERVAL:
			_radar_accum = 0.0
			_sync_radar_display()


func get_building_id() -> String:
	return _building_id if not _building_id.is_empty() else "bastion_ops"


func get_building_name() -> String:
	return _building_name


func get_site_id() -> String:
	return "bastion_se"


func configure_room(building_id: String) -> void:
	configure_variant(building_id)


func configure_variant(building_id: String) -> void:
	var norm := building_id.strip_edges().to_lower()
	if norm.is_empty():
		norm = "bastion_ops"
	_building_id = norm
	if _built_variant_id == norm and _room_root != null:
		return
	_build_current_variant()
	if is_inside_tree():
		_sync_live_feed(true)
		_sync_radar_display()


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null and is_instance_valid(_spawn_point):
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 3.55))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func get_camera_environment() -> Environment:
	return _camera_env


func get_live_feed_viewport() -> SubViewport:
	return _live_vp


func get_live_feed_camera() -> Camera3D:
	return _live_cam


func set_live_feed_paused(paused: bool) -> void:
	_live_feed_paused = paused
	if paused:
		if _live_vp != null and is_instance_valid(_live_vp):
			_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _radar_vp != null and is_instance_valid(_radar_vp):
			_radar_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_live_feed_accum = 0.0
		_radar_accum = 0.0
		if is_inside_tree():
			_sync_live_feed(true)
			_sync_radar_display()


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	var res: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}
	match action_id:
		"open_bastion_console":
			res["modal"] = "bastion_fire_control"
			res["toast"] = ""
		"exit_to_island":
			res["toast"] = "Rời Phòng Chỉ Huy Tên Lửa Bastion-P, trở lại Trận địa Đông Nam."
			res["portal_target"] = "exit_to_island"
		_:
			res["toast"] = "Đã kiểm tra hệ thống tác chiến %s." % _building_name
	return res


# ==============================================================================
# CLEAN BUILD & RESOURCE TEARDOWN
# ==============================================================================
func _detach_viewport_resources() -> void:
	if _live_vp != null and is_instance_valid(_live_vp):
		_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _radar_vp != null and is_instance_valid(_radar_vp):
		_radar_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for mat in _screen_mats:
		if mat != null:
			mat.albedo_texture = null
			mat.emission_texture = null
	_screen_mats.clear()
	for mi in _screen_meshes:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			if mi.mesh is PrimitiveMesh:
				(mi.mesh as PrimitiveMesh).material = null
	_screen_meshes.clear()


func _clear_previous_room() -> void:
	_live_feed_paused = false
	_detach_viewport_resources()
	_activity_slots.clear()
	_interactables.clear()
	_led_mats.clear()
	_spawn_point = null
	_sandtable_sweep_arm = null
	_camera_env = null
	_live_vp = null
	_live_cam = null
	_radar_vp = null
	_radar_canvas = null
	_wall_header_label = null
	_wall_footer_label = null
	_wall_status_dot_mat = null
	_live_feed_init_frames = 0
	if _room_root != null and is_instance_valid(_room_root):
		if _room_root.get_parent() == self:
			remove_child(_room_root)
		_room_root.queue_free()
	_room_root = null


func _build_current_variant() -> void:
	_clear_previous_room()
	if _building_id.is_empty():
		_building_id = "bastion_ops"
	_built_variant_id = _building_id
	_building_name = "Phòng Chỉ Huy Tên Lửa Bastion-P"

	_room_root = Node3D.new()
	_room_root.name = "RoomRoot_bastion_ops"
	add_child(_room_root)

	_build_bastion_bunker()
	WorldBuilderUtils.batch_static_meshes(_room_root, 0.0)


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	_room_root.add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": m,
		"transform": m.transform,
		"seat_height": seat_height,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> Node3D:
	var anchor := Marker3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	_room_root.add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


# ==============================================================================
# REINFORCED COASTAL MISSILE COMMAND BUNKER (13.0m x 9.5m x 3.5m)
# ==============================================================================
func _build_bastion_bunker() -> void:
	var hw := ROOM_W * 0.5 # 6.50
	var hd := ROOM_D * 0.5 # 4.75
	var rh := ROOM_H       # 3.50
	var wt := WALL_T

	# 1. Clean Interior Camera3D Environment (ZERO WorldEnvironment node so Layer 1 sky/ocean stays live!)
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_COLOR
	cam_env.background_color = Color(0.16, 0.21, 0.26)
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.88, 0.94, 1.0)
	cam_env.ambient_light_energy = 0.56
	cam_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam_env.tonemap_exposure = 1.05
	cam_env.tonemap_white = 6.0
	cam_env.glow_enabled = true
	cam_env.glow_normalized = true
	cam_env.glow_intensity = 0.30
	cam_env.glow_bloom = 0.06
	cam_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	cam_env.glow_hdr_threshold = 1.08
	_camera_env = cam_env

	# 2. Strictly 2 Soft Unshadowed Interior Fill Lights on Visual Layer 2 (NEVER illuminate Layer 1!)
	var l_north := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(0.0, 3.05, -1.85), Color(0.92, 0.98, 1.0), 1.18, 13.5, 1.06)
	var l_south := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(0.0, 3.05,  1.95), Color(0.99, 0.97, 0.93), 1.12, 13.5, 1.06)
	for fl: OmniLight3D in [l_north, l_south]:
		fl.light_cull_mask = 2
		fl.shadow_enabled = false

	# 3. Shared Matte PBR Bunker Materials (minimal material count -> few batched DCs!)
	var m_floor := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.42, 0.48, 0.54), Vector3(0.55, 0.55, 0.55), 0.38, 0.58, 0.14)
	var m_wall := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.58, 0.63, 0.67), Vector3(0.36, 0.36, 0.36), 0.34, 0.78, 0.08)
	var m_dado := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.34, 0.43, 0.48), Vector3(0.46, 0.46, 0.46), 0.50, 0.60, 0.24)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.46, 0.51, 0.55), Vector3(0.35, 0.35, 0.35), 0.26, 0.82, 0.08)
	var m_rib := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.40, 0.48, 0.54), Vector3(0.50, 0.50, 0.50), 0.54, 0.54, 0.32)
	var m_console := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.28, 0.36, 0.34), Vector3(0.56, 0.56, 0.56), 0.48, 0.52, 0.28)
	var m_chair := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.20, 0.24, 0.28), Vector3(1.1, 1.1, 1.1), 0.16, 0.56, 0.05)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_led_warm := InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.99, 1.0), Color(0.92, 0.97, 1.0), 2.1)
	var m_cyan := InteriorVisualUtils.make_emissive_mat(Color(0.22, 0.92, 1.0), Color(0.18, 0.88, 1.0), 1.95)
	var m_green := InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.52), Color(0.16, 0.96, 0.48), 2.05)
	var m_amber := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.76, 0.22), Color(1.0, 0.70, 0.14), 1.95)

	# 4. Sealed Reinforced Steel-Concrete Bunker Shell + Structural Ribs
	var shell := Node3D.new()
	shell.name = "BastionBunkerShell"
	_room_root.add_child(shell)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), m_floor, true, false, "Floor")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), m_ceil, true, false, "Ceiling")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, rh, wt), m_wall, true, false, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, rh, wt), m_wall, true, false, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, ROOM_D + wt * 2.0), m_wall, true, false, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, ROOM_D + wt * 2.0), m_wall, true, false, "WallEast")

	# Lower armored steel dado & crisp cyan coastal tactical trim line
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.56, -hd + 0.03), Vector3(ROOM_W, 1.12, 0.06), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.56,  hd - 0.03), Vector3(ROOM_W, 1.12, 0.06), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.03, 0.56, 0.0), Vector3(0.06, 1.12, ROOM_D), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.03, 0.56, 0.0), Vector3(0.06, 1.12, ROOM_D), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.14, -hd + 0.04), Vector3(ROOM_W - 0.2, 0.035, 0.03), m_cyan, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.14,  hd - 0.04), Vector3(ROOM_W - 0.2, 0.035, 0.03), m_cyan, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.04, 1.14, 0.0), Vector3(0.03, 0.035, ROOM_D - 0.2), m_cyan, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.04, 1.14, 0.0), Vector3(0.03, 0.035, ROOM_D - 0.2), m_cyan, false, false)

	# 5 Reinforced Bunker Structural Steel I-Beam Rib Arches + Overhead Cable Trays & Recessed LED Strips
	for rz: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.14, rh * 0.5, rz), Vector3(0.24, rh, 0.22), m_rib, false, false)
		InteriorVisualUtils.add_box(shell, Vector3( hw - 0.14, rh * 0.5, rz), Vector3(0.24, rh, 0.22), m_rib, false, false)
		InteriorVisualUtils.add_box(shell, Vector3(0.0, rh - 0.14, rz), Vector3(ROOM_W - 0.10, 0.24, 0.22), m_rib, false, false)
	for cx: float in [-3.2, 3.2]:
		InteriorVisualUtils.add_box(shell, Vector3(cx, rh - 0.30, 0.0), Vector3(0.36, 0.10, ROOM_D - 0.4), m_rib, false, false)
	for lx: float in [-3.1, 0.0, 3.1]:
		for lz: float in [-1.0, 2.8]:
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.04, lz), Vector3(1.85, 0.05, 0.34), m_rib, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.07, lz), Vector3(1.72, 0.028, 0.22), m_led_warm, false, false)

	# Floor tactical aisle strips guiding from Blast Door to Central Sandtable & K-380P Consoles
	InteriorVisualUtils.add_box(shell, Vector3(-1.45, 0.006, 0.25), Vector3(0.045, 0.01, 7.6), m_cyan, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.45, 0.006, 0.25), Vector3(0.045, 0.01, 7.6), m_cyan, false, false)

	# 5. Spawn Point & South Armored Blast Exit Door
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 3.55)
	_spawn_point.rotation = Vector3.ZERO
	_room_root.add_child(_spawn_point)

	var exit_door := Node3D.new()
	exit_door.name = "ArmoredBlastExitDoor"
	exit_door.position = Vector3(0.0, 0.0, hd - 0.10)
	_room_root.add_child(exit_door)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 1.24, 0.0), Vector3(2.15, 2.48, 0.20), m_rib, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 1.18, -0.07), Vector3(1.62, 2.24, 0.10), m_console, false, false)
	InteriorVisualUtils.add_cyl(exit_door, Vector3(0.42, 1.14, -0.15), 0.18, 0.18, 0.05, m_rib, false, false, 12)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 2.55, -0.08), Vector3(0.96, 0.10, 0.06), m_green, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 0.03, -0.18), Vector3(1.86, 0.05, 0.24), m_amber, false, false)
	_register_interactable("exit_to_island", "[E] Rời Phòng Chỉ Huy Bastion-P", Vector3(0.0, 1.15, 4.10), 2.65)

	# 6. Live Layer-1 Bastion-P TEL Wall Screen (384x240 @ 8 Hz) + Monolit-B Procedural Radar (384x240 @ 10 Hz)
	_build_live_wall_and_monolit_radar(hd, m_rib, m_console, m_cyan, m_green)

	# 7. Two K-380P Fire-Control Consoles + Central Master Fire-Control Lectern
	_build_k380p_consoles(m_console, m_rib, m_chair, m_dark, m_cyan, m_green, m_amber, m_red)

	# 8. Central Maritime Tactical Sandtable (x=0, z=0.75)
	_build_maritime_sandtable(m_console, m_rib, m_cyan, m_green, m_amber)

	# 9. Ballistic Server Racks, Encrypted Comms Cabinets & Wall Charts
	_build_racks_and_wall_boards(hw, hd, m_console, m_rib, m_gold, m_cyan, m_green, m_amber, m_red)


func _build_live_wall_and_monolit_radar(
	hd: float,
	m_rib: Material,
	m_console: Material,
	m_cyan: Material,
	m_green: Material
) -> void:
	# A. Layer-1 Live Bastion-P TEL SubViewport (strictly 384x240, MSAA_DISABLED, shadow_atlas=0, cull_mask=1)
	var vp := SubViewport.new()
	vp.name = "BastionLiveFeedViewport"
	vp.size = LIVE_FEED_SIZE
	vp.own_world_3d = false
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 4.0
	vp.use_occlusion_culling = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(vp)
	_live_vp = vp

	var cam := Camera3D.new()
	cam.name = "BastionLiveFeedCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (real outdoor Bastion-P TELs, ocean, missiles!)
	cam.fov = 54.0
	cam.near = 0.5
	cam.far = 900.0
	cam.current = true
	vp.add_child(cam)
	_live_cam = cam

	# B. Procedural 2D Monolit-B Radar SubViewport (384x240 @ 10 Hz, disable_3d=true)
	var rvp := SubViewport.new()
	rvp.name = "MonolitBRadarViewport"
	rvp.size = LIVE_FEED_SIZE
	rvp.disable_3d = true
	rvp.transparent_bg = false
	rvp.msaa_2d = Viewport.MSAA_DISABLED
	rvp.msaa_3d = Viewport.MSAA_DISABLED
	rvp.positional_shadow_atlas_size = 0
	rvp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	rvp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(rvp)
	_radar_vp = rvp

	var rcanvas := MonolitBRadarCanvas.new()
	rcanvas.name = "MonolitBRadarCanvas"
	rcanvas.size = Vector2(float(LIVE_FEED_SIZE.x), float(LIVE_FEED_SIZE.y))
	rvp.add_child(rcanvas)
	_radar_canvas = rcanvas

	var wall_z := -hd + 0.16

	# Left-Center Giant Live TEL Camera Screen (3.40m x 2.02m)
	var scr_w := 3.40
	var scr_h := 2.02
	var live_root := Node3D.new()
	live_root.name = "BastionLiveFeedScreen"
	live_root.position = Vector3(-1.55, 2.04, wall_z)
	_room_root.add_child(live_root)

	InteriorVisualUtils.add_box(live_root, Vector3(0.0, 0.0, -0.05), Vector3(scr_w + 0.26, scr_h + 0.30, 0.10), m_console, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3(0.0,  scr_h * 0.5 + 0.09, 0.02), Vector3(scr_w + 0.26, 0.12, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3(0.0, -scr_h * 0.5 - 0.09, 0.02), Vector3(scr_w + 0.26, 0.12, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3(-scr_w * 0.5 - 0.07, 0.0, 0.02), Vector3(0.12, scr_h + 0.12, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3( scr_w * 0.5 + 0.07, 0.0, 0.02), Vector3(0.12, scr_h + 0.12, 0.07), m_rib, false, false)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_color = Color(1.0, 1.0, 1.0)
	scr_mat.albedo_texture = vp.get_texture()
	scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_screen_mats.append(scr_mat)

	var qm := QuadMesh.new()
	qm.size = Vector2(scr_w, scr_h)
	qm.material = scr_mat
	var scr_mi := MeshInstance3D.new()
	scr_mi.name = "BastionLiveScreenMesh"
	scr_mi.set_meta("no_batch", true)
	scr_mi.mesh = qm
	scr_mi.position = Vector3(0.0, 0.0, 0.022)
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(scr_mi)
	_screen_meshes.append(scr_mi)

	# Tactical HUD corner brackets
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx := sx * (scr_w * 0.5 - 0.14)
			var cy := sy * (scr_h * 0.5 - 0.11)
			InteriorVisualUtils.add_box(live_root, Vector3(cx, cy + sy * 0.05, 0.032), Vector3(0.22, 0.020, 0.006), m_cyan, false, false)
			InteriorVisualUtils.add_box(live_root, Vector3(cx + sx * 0.10, cy - sy * 0.03, 0.032), Vector3(0.020, 0.19, 0.006), m_cyan, false, false)

	_wall_status_dot_mat = InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.48), Color(0.16, 1.0, 0.44), 2.6)
	InteriorVisualUtils.add_box(live_root, Vector3(-scr_w * 0.5 + 0.08, scr_h * 0.5 + 0.09, 0.062), Vector3(0.09, 0.055, 0.02), _wall_status_dot_mat, false, false)

	var hdr := Label3D.new()
	hdr.name = "BastionFeedHeader"
	hdr.position = Vector3(0.08, scr_h * 0.5 + 0.09, 0.068)
	hdr.text = "LIVE TEL BASTION-P · K-340P TEL-1/2 · DONG NAM"
	hdr.font_size = 21
	hdr.pixel_size = 0.0026
	hdr.outline_size = 5
	hdr.modulate = Color(0.34, 0.96, 1.0)
	hdr.outline_modulate = Color(0.02, 0.07, 0.10)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(hdr)
	_wall_header_label = hdr

	var ftr := Label3D.new()
	ftr.name = "BastionFeedFooter"
	ftr.position = Vector3(0.0, -scr_h * 0.5 - 0.09, 0.068)
	ftr.text = "GOC NANG: 0 DEG · DAN P-800: 4/4 · TRUC BAN SSCĐ 24/7"
	ftr.font_size = 18
	ftr.pixel_size = 0.0023
	ftr.outline_size = 4
	ftr.modulate = Color(0.84, 0.98, 0.94)
	ftr.outline_modulate = Color(0.02, 0.06, 0.08)
	ftr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(ftr)
	_wall_footer_label = ftr

	# Right-Center Monolit-B Procedural Radar Wall Screen (2.90m x 1.88m)
	var rw_scr := 2.90
	var rh_scr := 1.88
	var rad_root := Node3D.new()
	rad_root.name = "MonolitBRadarWallScreen"
	rad_root.position = Vector3(2.25, 2.04, wall_z)
	_room_root.add_child(rad_root)

	InteriorVisualUtils.add_box(rad_root, Vector3(0.0, 0.0, -0.05), Vector3(rw_scr + 0.24, rh_scr + 0.28, 0.10), m_console, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0,  rh_scr * 0.5 + 0.08, 0.02), Vector3(rw_scr + 0.24, 0.11, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0, -rh_scr * 0.5 - 0.08, 0.02), Vector3(rw_scr + 0.24, 0.11, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0,  rh_scr * 0.5 + 0.08, 0.062), Vector3(rw_scr * 0.72, 0.03, 0.015), m_green, false, false)

	var rad_mat := StandardMaterial3D.new()
	rad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rad_mat.albedo_color = Color(1.0, 1.0, 1.0)
	rad_mat.albedo_texture = rvp.get_texture()
	rad_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_screen_mats.append(rad_mat)

	var rqm := QuadMesh.new()
	rqm.size = Vector2(rw_scr, rh_scr)
	rqm.material = rad_mat
	var rad_mi := MeshInstance3D.new()
	rad_mi.name = "MonolitBRadarWallMesh"
	rad_mi.set_meta("no_batch", true)
	rad_mi.mesh = rqm
	rad_mi.position = Vector3(0.0, 0.0, 0.022)
	rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad_root.add_child(rad_mi)
	_screen_meshes.append(rad_mi)


func _build_k380p_consoles(
	m_console: Material,
	m_rib: Material,
	m_chair: Material,
	m_dark: Material,
	m_cyan: Material,
	m_green: Material,
	m_amber: Material,
	m_red: Material
) -> void:
	# Central Master Fire-Control Command Lectern directly facing North tactical wall!
	var lectern := Node3D.new()
	lectern.name = "K380PMasterLectern"
	lectern.position = Vector3(0.0, 0.0, -2.92)
	_room_root.add_child(lectern)
	InteriorVisualUtils.add_box(lectern, Vector3(0.0, 0.48, 0.0), Vector3(1.24, 0.96, 0.54), m_console, true, false)
	var top_deck := InteriorVisualUtils.add_box(lectern, Vector3(0.0, 1.00, 0.04), Vector3(1.30, 0.06, 0.60), m_rib, false, false)
	top_deck.rotation.x = 0.22
	InteriorVisualUtils.add_box(lectern, Vector3(-0.18, 1.05, 0.05), Vector3(0.64, 0.03, 0.24), m_dark, false, false)
	InteriorVisualUtils.add_box(lectern, Vector3( 0.36, 1.06, 0.04), Vector3(0.16, 0.05, 0.14), m_red, false, false)
	InteriorVisualUtils.add_box(lectern, Vector3(-0.48, 1.05, -0.10), Vector3(0.18, 0.03, 0.07), m_green, false, false)
	InteriorVisualUtils.add_box(lectern, Vector3( 0.00, 1.05, -0.10), Vector3(0.32, 0.03, 0.07), m_cyan, false, false)

	_register_interactable("open_bastion_console", "[E] Mở Đài Điều Khiển Hỏa Lực Bastion-P", Vector3(0.0, 1.10, -2.35), 3.20)

	# 2 K-380P Fire-Control Operator Consoles flanking the Master Lectern
	var defs: Array[Array] = [
		["bastion_console_1", Vector3(-2.60, 0.0, -2.40),  0.24],
		["bastion_console_2", Vector3( 2.60, 0.0, -2.40), -0.24],
	]

	var m_scr_aux := InteriorVisualUtils.make_emissive_mat(Color(0.04, 0.20, 0.26), Color(0.12, 0.72, 0.88), 1.30)
	var radar_tex := _radar_vp.get_texture() if _radar_vp != null else null

	for ci: int in range(defs.size()):
		var slot_name: String = defs[ci][0]
		var cpos: Vector3 = defs[ci][1]
		var cyaw: float = defs[ci][2]

		var con := Node3D.new()
		con.name = "K380PConsole_%d" % (ci + 1)
		con.position = cpos
		con.rotation.y = cyaw
		_room_root.add_child(con)

		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.42, 0.0), Vector3(2.12, 0.84, 0.94), m_console, true, false)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.86, 0.08), Vector3(2.18, 0.06, 1.04), m_rib, false, false)

		# Dual Ruggedized Monitors (Left: live Monolit-B ViewportTexture, Right: P-800 Ballistic Status)
		for side: float in [-1.0, 1.0]:
			var mp := Node3D.new()
			mp.position = Vector3(side * 0.50, 1.24, -0.20)
			mp.rotation.y = -side * 0.14
			con.add_child(mp)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, -0.25, -0.05), Vector3(0.09, 0.26, 0.09), m_dark, false, false)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.0), Vector3(0.88, 0.54, 0.06), m_dark, false, false)
			if side < 0.0 and radar_tex != null:
				var cmat := StandardMaterial3D.new()
				cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				cmat.albedo_color = Color(1.0, 1.0, 1.0)
				cmat.albedo_texture = radar_tex
				cmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
				_screen_mats.append(cmat)
				var cqm := QuadMesh.new()
				cqm.size = Vector2(0.80, 0.46)
				cqm.material = cmat
				var cmi := MeshInstance3D.new()
				cmi.set_meta("no_batch", true)
				cmi.mesh = cqm
				cmi.position = Vector3(0.0, 0.0, 0.036)
				cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mp.add_child(cmi)
				_screen_meshes.append(cmi)
			else:
				InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.036), Vector3(0.80, 0.46, 0.014), m_scr_aux, false, false)
				InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.18, 0.044), Vector3(0.72, 0.04, 0.008), m_amber if ci == 0 else m_green, false, false)

		# Keyboard, Ballistic Target Joystick & Protected Red Fire-Release Button
		var kb := InteriorVisualUtils.add_box(con, Vector3(-0.12, 0.91, 0.24), Vector3(0.76, 0.035, 0.24), m_dark, false, false)
		kb.rotation.x = 0.14
		InteriorVisualUtils.add_cyl(con, Vector3(0.54, 0.91, 0.24), 0.08, 0.10, 0.05, m_dark, false, false, 10)
		InteriorVisualUtils.add_cyl(con, Vector3(0.54, 1.03, 0.24), 0.022, 0.028, 0.18, m_rib, false, false, 8)
		InteriorVisualUtils.add_box(con, Vector3(0.54, 1.13, 0.23), Vector3(0.055, 0.060, 0.055), m_red, false, false)
		InteriorVisualUtils.add_box(con, Vector3(-0.68, 0.91, 0.22), Vector3(0.18, 0.045, 0.16), m_red, false, false)
		InteriorVisualUtils.add_box(con, Vector3(-0.36, 0.90, 0.06), Vector3(0.12, 0.025, 0.06), m_green, false, false)
		InteriorVisualUtils.add_box(con, Vector3( 0.24, 0.90, 0.06), Vector3(0.12, 0.025, 0.06), m_amber, false, false)

		# Ergonomic Swivel Chair (seat top Y = 0.535m)
		InteriorVisualUtils.add_cyl(con, Vector3(0.0, 0.22, 1.02), 0.045, 0.26, 0.44, m_dark, true, false, 10)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.48, 1.02), Vector3(0.54, 0.11, 0.52), m_chair, false, false)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.87, 1.25), Vector3(0.52, 0.70, 0.10), m_chair, false, false)
		for ax: float in [-0.28, 0.28]:
			InteriorVisualUtils.add_box(con, Vector3(ax, 0.64, 1.04), Vector3(0.055, 0.055, 0.38), m_dark, false, false)

		var slot_pos := cpos + Vector3(sin(cyaw) * 1.02, 0.0, cos(cyaw) * 1.02)
		_register_slot(slot_name, "type_console", slot_pos, cyaw, 0.535)


func _build_maritime_sandtable(
	m_console: Material,
	m_rib: Material,
	m_cyan: Material,
	m_green: Material,
	m_amber: Material
) -> void:
	var tbl := Node3D.new()
	tbl.name = "MaritimeTacticalSandtable"
	tbl.position = Vector3(0.0, 0.0, 0.75)
	_room_root.add_child(tbl)

	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.42, 0.0), Vector3(1.86, 0.84, 1.04), m_console, true, false)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.88, 0.0), Vector3(2.18, 0.09, 1.28), m_rib, true, false)

	var m_map := StandardMaterial3D.new()
	m_map.albedo_color = Color(0.08, 0.34, 0.44)
	m_map.roughness = 0.24
	m_map.emission_enabled = true
	m_map.emission = Color(0.10, 0.56, 0.70)
	m_map.emission_energy_multiplier = 1.05
	var map_tex := WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	if map_tex != null:
		m_map.albedo_texture = map_tex
		m_map.emission_texture = map_tex
		m_map.albedo_color = Color(0.86, 0.96, 1.0)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.935, 0.0), Vector3(1.94, 0.024, 1.04), m_map, false, false)

	# Glowing coastal engagement arc & miniature island / ship markers
	var ring_mi := MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.34
	ring_m.outer_radius = 0.37
	ring_m.rings = 18
	ring_m.ring_segments = 8
	ring_m.material = m_cyan
	ring_mi.mesh = ring_m
	ring_mi.scale = Vector3(1.40, 0.45, 1.0)
	ring_mi.position = Vector3(0.0, 0.96, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tbl.add_child(ring_mi)

	# Miniature Truong Sa reef & surface target pegs
	InteriorVisualUtils.add_cyl(tbl, Vector3(-0.32, 0.97, 0.06), 0.05, 0.08, 0.045, m_green, false, false, 8)
	InteriorVisualUtils.add_box(tbl, Vector3( 0.58, 0.975, -0.14), Vector3(0.14, 0.04, 0.05), m_amber, false, false)
	InteriorVisualUtils.add_box(tbl, Vector3( 0.44, 0.975,  0.22), Vector3(0.11, 0.035, 0.045), m_cyan, false, false)

	var sweep := Node3D.new()
	sweep.name = "MaritimeSweepArm"
	sweep.set_meta("no_batch", true)
	sweep.position = Vector3(0.0, 0.98, 0.0)
	tbl.add_child(sweep)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.0, -0.22), Vector3(0.022, 0.012, 0.42), m_cyan, false, false)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.018, -0.40), Vector3(0.065, 0.026, 0.065), m_amber, false, false)
	_sandtable_sweep_arm = sweep

	_register_slot("bastion_sandtable_w", "examine_med", Vector3(-1.68, 0.0, 0.75), -PI * 0.5, 0.0)
	_register_slot("bastion_sandtable_e", "examine_med", Vector3( 1.68, 0.0, 0.75),  PI * 0.5, 0.0)


func _build_racks_and_wall_boards(
	hw: float,
	hd: float,
	m_console: Material,
	m_rib: Material,
	m_gold: Material,
	m_cyan: Material,
	m_green: Material,
	m_amber: Material,
	m_red: Material
) -> void:
	var led_a := InteriorVisualUtils.make_emissive_mat(Color(0.20, 0.96, 1.0), Color(0.16, 0.92, 1.0), 1.8)
	var led_b := InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.52), Color(0.16, 1.0, 0.48), 1.8)
	_led_mats.append(led_a)
	_led_mats.append(led_b)

	# 2 Ballistic Server Racks along West wall & 2 Encrypted Datalink Cabinets along East wall
	var rack_zs: Array[float] = [-1.10, 0.65]
	for side_x: float in [-1.0, 1.0]:
		var rx := side_x * (hw - 0.58)
		for ri: int in range(rack_zs.size()):
			var rz: float = rack_zs[ri]
			InteriorVisualUtils.add_box(_room_root, Vector3(rx, 1.12, rz), Vector3(0.80, 2.24, 1.04), m_console, true, false, "BastionServerRack")
			InteriorVisualUtils.add_box(_room_root, Vector3(rx - side_x * 0.41, 2.12, rz), Vector3(0.03, 0.07, 0.90), m_cyan, false, false)
			for li: int in range(5):
				var ly := 0.44 + float(li) * 0.33
				var lmat := led_a if (li + ri) % 2 == 0 else led_b
				InteriorVisualUtils.add_box(_room_root, Vector3(rx - side_x * 0.41, ly, rz - 0.22), Vector3(0.024, 0.042, 0.34), lmat, false, false)
				InteriorVisualUtils.add_box(_room_root, Vector3(rx - side_x * 0.41, ly, rz + 0.25), Vector3(0.024, 0.042, 0.14), m_amber if li == 2 else m_green, false, false)

	# West-South Wall: Strategic East Sea Maritime Chart & National Flag
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(-hw + 0.10, 2.02, 2.75),
		PI * 0.5,
		Vector2(2.10, 1.20),
		"interiors/military/art_tactical_east_sea_map.png",
		m_rib,
		0.32
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(-4.55, 2.28, -hd + 0.12),
		0.0,
		Vector2(1.32, 0.88),
		"vn_flag.png",
		m_gold,
		0.06
	)

	# East-South Wall: P-800 Oniks Coastal Defense Technical Readiness Board
	var bx := hw - 0.10
	var bz := 2.75
	InteriorVisualUtils.add_box(_room_root, Vector3(bx, 2.02, bz), Vector3(0.07, 1.36, 2.34), m_rib, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.04, 2.02, bz), Vector3(0.03, 1.22, 2.18), m_console, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.055, 2.50, bz), Vector3(0.02, 0.20, 2.08), m_red, false, false)

	var board_lbl := Label3D.new()
	board_lbl.name = "BastionSpecBoardLabel"
	board_lbl.position = Vector3(bx - 0.078, 2.05, bz)
	board_lbl.rotation.y = -PI * 0.5
	board_lbl.text = "K-300P BASTION-P · P-800 ONIKS\nTAM BAN: 300 KM · TOC DO: MACH 2.5\nPHONG LANH -> BAY BAM MAT BIEN\nTRUC BAN SSCĐ 24/7 · TRUONG SA"
	board_lbl.font_size = 18
	board_lbl.pixel_size = 0.0023
	board_lbl.modulate = Color(0.92, 0.98, 1.0)
	board_lbl.outline_size = 4
	board_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(board_lbl)


# ==============================================================================
# LIVE LAYER-1 FEED (8 Hz) & MONOLIT-B RADAR TELEMETRY (10 Hz)
# ==============================================================================
func _get_marine_base() -> Node:
	if _marine_base_cache != null and is_instance_valid(_marine_base_cache):
		return _marine_base_cache
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	var grouped := tree.get_first_node_in_group("marine_base_defense")
	if grouped != null:
		_marine_base_cache = grouped
		return _marine_base_cache
	_marine_base_cache = tree.root.get_node_or_null("Main/IslandNavRegion/MarineBaseAndDefense")
	return _marine_base_cache


func _get_defense_simulator() -> Node:
	if _defense_sim_cache != null and is_instance_valid(_defense_sim_cache):
		return _defense_sim_cache
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	var grouped := tree.get_first_node_in_group("missile_defense_simulator")
	if grouped != null:
		_defense_sim_cache = grouped
		return _defense_sim_cache
	_defense_sim_cache = tree.root.get_node_or_null("Main/MissileDefenseSimulator")
	return _defense_sim_cache


func _sync_live_feed(_force: bool) -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _live_vp == null or _live_cam == null:
		return
	if not is_instance_valid(_live_vp) or not is_instance_valid(_live_cam):
		return

	_live_cam.cull_mask = 1
	_live_cam.global_transform = Transform3D(Basis.IDENTITY, LIVE_CAM_POS).looking_at(LIVE_CAM_TARGET, Vector3.UP)
	_live_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	var elev_deg := 0.0
	var alert_on := false
	var mb := _get_marine_base()
	if mb != null:
		if mb.has_method("get_site_elevation_deg"):
			elev_deg = float(mb.call("get_site_elevation_deg", "bastion_se"))
		if mb.has_method("is_combat_alert_active"):
			alert_on = bool(mb.call("is_combat_alert_active"))

	var ammo_cur := 4
	var ammo_max := 4
	var sim := _get_defense_simulator()
	if sim != null:
		if sim.has_method("get_site_ammo"):
			ammo_cur = int(sim.call("get_site_ammo", "bastion_se"))
		if sim.has_method("get_site_max_ammo"):
			ammo_max = int(sim.call("get_site_max_ammo", "bastion_se"))

	var clock_s := "06:45"
	if _game_state != null and _game_state.has_method("get_time_string"):
		clock_s = str(_game_state.call("get_time_string"))

	if _wall_footer_label != null and is_instance_valid(_wall_footer_label):
		_wall_footer_label.text = "GOC NANG: %.0f DEG · DAN P-800: %d/%d · %s · [E] DAI HOA LUC" % [elev_deg, ammo_cur, ammo_max, clock_s]
	if _wall_status_dot_mat != null:
		var pulse := 1.4 + 1.5 * absf(sin(_anim_time * 4.2))
		var dot_col := Color(1.0, 0.28, 0.22) if (alert_on or elev_deg >= 88.0) else Color(0.18, 1.0, 0.48)
		_wall_status_dot_mat.albedo_color = dot_col
		_wall_status_dot_mat.emission = dot_col
		_wall_status_dot_mat.emission_energy_multiplier = pulse


func _sync_radar_display() -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _radar_vp == null or _radar_canvas == null:
		return
	if not is_instance_valid(_radar_vp) or not is_instance_valid(_radar_canvas):
		return

	var rc := _radar_canvas as MonolitBRadarCanvas
	if rc == null:
		return

	rc.sweep_rad = fposmod(_anim_time * 1.65, TAU)
	rc.clock_str = str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"

	var mb := _get_marine_base()
	if mb != null:
		if mb.has_method("get_site_elevation_deg"):
			rc.elev_deg = float(mb.call("get_site_elevation_deg", "bastion_se"))
		if mb.has_method("is_combat_alert_active"):
			rc.alert_active = bool(mb.call("is_combat_alert_active"))

	var fleet_mgr := get_node_or_null("/root/IslandCommandManager")
	if fleet_mgr != null and fleet_mgr.has_method("get_fleet_snapshot"):
		var fleet: Dictionary = fleet_mgr.call("get_fleet_snapshot") as Dictionary
		var csb_v: Variant = fleet.get("csb8002_pos")
		if csb_v is Vector2:
			rc.csb8002_xz = csb_v as Vector2
	if _game_state != null:
		var sub_v: Variant = _game_state.get("sub_pos")
		if sub_v is Vector2:
			rc.kilo636_xz = sub_v as Vector2

	var sim := _get_defense_simulator()
	if sim != null:
		if sim.has_method("get_site_ammo"):
			rc.ammo_cur = int(sim.call("get_site_ammo", "bastion_se"))
		if sim.has_method("get_site_max_ammo"):
			rc.ammo_max = int(sim.call("get_site_max_ammo", "bastion_se"))
		if sim.has_method("get_radar_snapshot"):
			var snap: Dictionary = sim.call("get_radar_snapshot") as Dictionary
			rc.barge_active = bool(snap.get("barge_active", false))
			if snap.has("barge_pos") and snap["barge_pos"] is Vector3:
				var bp: Vector3 = snap["barge_pos"] as Vector3
				rc.barge_xz = Vector2(bp.x, bp.z)
			rc.lock_active = bool(snap.get("bastion_locked", false))
			if snap.has("bastion_lock_xz") and snap["bastion_lock_xz"] is Vector2:
				rc.lock_xz = snap["bastion_lock_xz"] as Vector2

	rc.c4isr_sea_tracks.clear()
	if (_c4isr_net_cache == null or not is_instance_valid(_c4isr_net_cache)) and get_tree() != null:
		_c4isr_net_cache = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _c4isr_net_cache != null and is_instance_valid(_c4isr_net_cache) and _c4isr_net_cache.has_method("get_c4isr_snapshot"):
		var c4_v: Variant = _c4isr_net_cache.call("get_c4isr_snapshot")
		if c4_v is Dictionary:
			var tr_v: Variant = (c4_v as Dictionary).get("active_tracks", [])
			if tr_v is Array:
				for tv: Variant in (tr_v as Array):
					if tv is Dictionary and str((tv as Dictionary).get("domain", "")) == "SEA":
						rc.c4isr_sea_tracks.append(tv)

	rc.queue_redraw()
	_radar_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
