extends Node3D
class_name UAVBattalionInterior

signal pilot_uav_01_requested(seat_world_pos: Vector3, seat_yaw: float, stand_world_pos: Vector3, stand_yaw: float)

## V3.0 Wave 3 + V5.0 Wave 4 — UAV Battalion Walkable Interiors ("Tiểu Đoàn UAV Trinh Sát Biển Đảo")
## Supports both rooms via configure_variant(building_id) / configure_room(building_id):
##   - "uav_ops"      (#21): Nhà Điều Hành Tiểu Đoàn UAV (15m x 11m x 3.85m)
##     * Visual Layer 1/2 Live-Feed architecture (no WorldEnvironment node; exposes get_camera_environment()
##       at ambient_light_energy = 0.60 while real outdoor island renders on Layer 1 for the Live UAV SubViewport!)
##     * Giant 3.6m x 2.1m Central Live Feed Wall Screen backed by 512x320 SubViewport (own_world_3d = false,
##       Camera3D cull_mask = 1, 10 FPS UPDATE_ONCE throttle) streaming real aerial video from UAV-01!
##     * Fullscreen tactical EO/IR camera overlay interactable ("uav_live_fullscreen") with Safe-Area Close button!
##     * 4 GCS/EO-IR Pilot & Photo-Analysis Consoles (seat_height = 0.535; uav_gcs_2 strictly reserved for Commander!), Central Tactical Airspace Map Table, Server Racks & Roster Board!
##   - "uav_barracks" (#22): Nhà Ở Bộ Đội Tiểu Đoàn UAV (16m x 10m x 3.70m)
##     * Bright disciplined military quarters (ambient_light_energy = 0.62, unshadowed LED fills, 0 shadow bloat!)
##     * 4 regulation double-tier bunk beds with folded square army blankets, personal metal lockers,
##       study/reading desk (seat_height = 0.47), wooden tea table with ceramic teapot & chairs (seat_height = 0.48),
##       framed "Bảng Thi Đua Tiểu Đoàn UAV", sunlit coastal windows with curtains & potted greenery!

const VALID_VARIANTS: Dictionary = {
	"uav_ops": "Nhà Điều Hành Tiểu Đoàn UAV",
	"uav_barracks": "Nhà Ở Bộ Đội Tiểu Đoàn UAV",
}

const UAV_FEED_INTERVAL: float = 0.14 # 7 Hz Metal mobile throttle!

@export var default_variant: String = "uav_ops"

var _building_id: String = ""
var _built_variant_id: String = ""
var _building_name: String = "Nhà Điều Hành Tiểu Đoàn UAV"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _game_state: Node = null

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _local_mats: Dictionary = {}

# Environment refs (uav_ops uses Camera3D.environment; uav_barracks uses WorldEnvironment)
var _uav_ops_camera_env: Environment = null
var _barracks_world_env: WorldEnvironment = null

# Animated & live feed refs (zero per-frame allocations!)
var _anim_time: float = 0.0
var _ceiling_fans: Array[Node3D] = []
var _server_led_mats: Array[StandardMaterial3D] = []
var _map_sweep_arm: Node3D = null
var _uav_sys_cache: Node = null

# Live 3D UAV-01 SubViewport (384x240, 7 Hz UPDATE_ONCE, Camera3D cull_mask = 1)
var _uav_live_vp: SubViewport = null
var _uav_live_cam: Camera3D = null
var _screen_mats: Array[StandardMaterial3D] = []
var _screen_meshes: Array[MeshInstance3D] = []
var _uav_feed_accum: float = 0.0
var _uav_feed_init_frames: int = 0
var _live_feed_paused: bool = false
var _wall_header_label: Label3D = null
var _wall_footer_label: Label3D = null
var _wall_status_dot_mat: StandardMaterial3D = null

# Fullscreen EO/IR Tactical Camera Overlay (CanvasLayer, Safe-Area, zero leaks!)
var _fs_layer: CanvasLayer = null
var _fs_safe_root: Control = null
var _fs_tex_rect: TextureRect = null
var _fs_reticle: Control = null
var _fs_lbl_top: Label = null
var _fs_lbl_clock: Label = null
var _fs_lbl_telem: Label = null
var _fs_open: bool = false
var _fs_open_cooldown: float = 0.0
var _vp_size_connected: bool = false

# Cached latest telemetry (updated at 7 Hz)
var _last_telem: Dictionary = {
	"active": true,
	"mode": "PATROL",
	"altitude_m": 71.0,
	"speed_kmh": 112.0,
	"heading_deg": 0.0,
	"pos": Vector3(0.0, 71.0, -180.0),
	"status_text": "UAV-01 LIVE · ALT 71M · SPD 112 KM/H · TRƯỜNG SA",
}


# ==============================================================================
# INNER CLASS: Crisp Military EO/IR Reticle & Corner Bracket Overlay (2D)
# ==============================================================================
class UAVTacticalReticleOverlay extends Control:
	var is_live: bool = true
	var heading_deg: float = 0.0
	var anim_time: float = 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 32.0 or h < 32.0:
			return
		var col := Color(0.20, 1.0, 0.50, 0.88) if is_live else Color(1.0, 0.80, 0.24, 0.88)
		var col_dim := Color(col.r, col.g, col.b, 0.36)
		var cx := w * 0.5
		var cy := h * 0.5

		# Outer tactical corner brackets
		var pad := 22.0
		var blen := 34.0
		var corners := [
			[Vector2(pad, pad), Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
			[Vector2(w - pad, pad), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
			[Vector2(pad, h - pad), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
			[Vector2(w - pad, h - pad), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
		]
		for c in corners:
			var pt: Vector2 = c[0]
			var dx: Vector2 = c[1]
			var dy: Vector2 = c[2]
			draw_line(pt, pt + dx * blen, col, 2.5)
			draw_line(pt, pt + dy * blen, col, 2.5)

		# Center EO/IR targeting crosshair with gap & elevation ticks
		var gap := 16.0
		var arm := 64.0
		draw_line(Vector2(cx - arm, cy), Vector2(cx - gap, cy), col, 2.0)
		draw_line(Vector2(cx + gap, cy), Vector2(cx + arm, cy), col, 2.0)
		draw_line(Vector2(cx, cy - arm * 0.78), Vector2(cx, cy - gap), col, 2.0)
		draw_line(Vector2(cx, cy + gap), Vector2(cx, cy + arm * 0.78), col, 2.0)
		draw_arc(Vector2(cx, cy), 42.0, 0.0, TAU, 36, col_dim, 1.4)
		draw_rect(Rect2(cx - 10.0, cy - 10.0, 20.0, 20.0), col, false, 1.5)
		draw_circle(Vector2(cx, cy), 2.5, col)

		# Subtle range ticks along crosshair arms
		for ti in range(1, 4):
			var off := gap + float(ti) * 14.0
			draw_line(Vector2(cx - off, cy - 4.0), Vector2(cx - off, cy + 4.0), col_dim, 1.2)
			draw_line(Vector2(cx + off, cy - 4.0), Vector2(cx + off, cy + 4.0), col_dim, 1.2)

		# Top azimuth compass tape centered along upper frame
		var tape_y := 56.0
		var tape_w := minf(w * 0.42, 340.0)
		draw_line(Vector2(cx - tape_w * 0.5, tape_y), Vector2(cx + tape_w * 0.5, tape_y), col_dim, 1.4)
		for bi in range(-4, 5):
			var tx := cx + float(bi) * (tape_w / 9.0)
			var th := 9.0 if bi % 2 == 0 else 5.0
			draw_line(Vector2(tx, tape_y - th), Vector2(tx, tape_y), col, 1.4)
		draw_line(Vector2(cx, tape_y + 2.0), Vector2(cx - 5.0, tape_y + 10.0), col, 1.8)
		draw_line(Vector2(cx, tape_y + 2.0), Vector2(cx + 5.0, tape_y + 10.0), col, 1.8)

		# Blinking live recording dot top-left inside frame
		var pulse := 0.45 + 0.55 * absf(sin(anim_time * 3.6))
		var dot_col := Color(0.24, 1.0, 0.46, pulse) if is_live else Color(1.0, 0.78, 0.22, pulse)
		draw_circle(Vector2(pad + 14.0, pad + 14.0), 5.5, dot_col)


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR CONTRACT
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _building_id.is_empty():
		_building_id = _normalize_variant_id(default_variant)
	if _built_variant_id.is_empty():
		_build_current_variant()
	if _building_id == "uav_ops":
		_sync_uav_live_feed(true)


func _detach_viewport_resources() -> void:
	if _uav_live_vp != null and is_instance_valid(_uav_live_vp):
		_uav_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _fs_tex_rect != null and is_instance_valid(_fs_tex_rect):
		_fs_tex_rect.texture = null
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
			mi.mesh = null
	_screen_meshes.clear()


func _exit_tree() -> void:
	_live_feed_paused = false
	close_fullscreen_uav(true)
	_detach_viewport_resources()
	if _vp_size_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_apply_fs_safe_area):
			vp.size_changed.disconnect(_apply_fs_safe_area)
		_vp_size_connected = false
	_activity_slots.clear()
	_interactables.clear()
	_local_mats.clear()
	_ceiling_fans.clear()
	_server_led_mats.clear()
	_uav_ops_camera_env = null
	_barracks_world_env = null
	_uav_live_vp = null
	_uav_live_cam = null
	_uav_sys_cache = null
	_fs_layer = null
	_fs_safe_root = null
	_fs_tex_rect = null
	_fs_reticle = null


func _input(event: InputEvent) -> void:
	if not _fs_open or _fs_open_cooldown > 0.0:
		return
	if _game_state != null and (bool(_game_state.get("title_screen_open")) or bool(_game_state.get("tablet_open")) or bool(_game_state.get("cinematic_playing"))):
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.keycode == KEY_E):
			close_fullscreen_uav()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_anim_time += delta
	if _fs_open_cooldown > 0.0:
		_fs_open_cooldown = maxf(0.0, _fs_open_cooldown - delta)

	# Gently rotate barracks ceiling fans
	for i in range(_ceiling_fans.size()):
		var rotor := _ceiling_fans[i]
		if rotor != null and is_instance_valid(rotor):
			rotor.rotation.y = fposmod(rotor.rotation.y + delta * 2.5, TAU)

	# UAV Ops live animations (sweep arm, gentle server rack LED pulse, 10 FPS Live UAV SubViewport!)
	if _building_id == "uav_ops":
		if _map_sweep_arm != null and is_instance_valid(_map_sweep_arm):
			_map_sweep_arm.rotation.y = fposmod(_map_sweep_arm.rotation.y + delta * 1.45, TAU)

		for li in range(_server_led_mats.size()):
			var lmat := _server_led_mats[li]
			if lmat != null:
				var wave := 0.5 + 0.5 * sin(_anim_time * (2.6 + float(li) * 0.7) + float(li) * 1.4)
				lmat.emission_energy_multiplier = 1.2 + wave * 1.6

		if not _live_feed_paused:
			_uav_feed_accum += delta
			if _uav_feed_init_frames < 3 or _uav_feed_accum >= UAV_FEED_INTERVAL:
				_uav_feed_accum = 0.0
				if _uav_feed_init_frames < 3:
					_uav_feed_init_frames += 1
				_sync_uav_live_feed(false)


func get_building_id() -> String:
	if _building_id.is_empty():
		return _normalize_variant_id(default_variant)
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_room(building_id: String) -> void:
	configure_variant(building_id)


func configure_variant(building_id: String) -> void:
	var norm := _normalize_variant_id(building_id)
	_building_id = norm
	if _built_variant_id == norm and _room_root != null:
		return
	_build_current_variant()


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null and is_instance_valid(_spawn_point):
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 4.10))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func get_camera_environment() -> Environment:
	return _uav_ops_camera_env


func get_live_uav_viewport() -> SubViewport:
	return _uav_live_vp


func get_live_uav_camera() -> Camera3D:
	return _uav_live_cam


func is_fullscreen_uav_open() -> bool:
	return _fs_open


func set_live_feed_paused(paused: bool) -> void:
	_live_feed_paused = paused
	if _uav_live_vp == null or not is_instance_valid(_uav_live_vp):
		return
	if paused:
		_uav_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_uav_live_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_uav_feed_accum = 0.0
		_sync_uav_live_feed(true)


func get_ambient_energy() -> float:
	if _building_id == "uav_ops" and _uav_ops_camera_env != null:
		return _uav_ops_camera_env.ambient_light_energy
	if _barracks_world_env != null and _barracks_world_env.environment != null:
		return _barracks_world_env.environment.ambient_light_energy
	return 0.0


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
		"exit_to_island":
			close_fullscreen_uav(true)
			res["toast"] = "Bước ra khỏi %s, trở lại Sân Bay Trường Sa." % _building_name
			res["portal_target"] = "exit_to_island"
		"uav_live_fullscreen":
			if _fs_open:
				close_fullscreen_uav()
			else:
				_open_fullscreen_uav()
		"pilot_uav_01":
			close_fullscreen_uav(true)
			var seat_local := Vector3(4.07, 0.535, -1.63)
			var seat_yaw: float = -0.48
			var stand_local := Vector3(3.15, 0.08, -1.00)
			var stand_yaw: float = -0.48
			var room_xf := _room_root.global_transform if (_room_root != null and is_instance_valid(_room_root)) else global_transform
			var room_yaw := room_xf.basis.get_euler().y
			var seat_world := room_xf * seat_local
			var stand_world := room_xf * stand_local
			pilot_uav_01_requested.emit(seat_world, seat_yaw + room_yaw, stand_world, stand_yaw + room_yaw)
			res["action"] = "pilot_uav_01"
			res["seat_local_pos"] = seat_local
			res["seat_yaw"] = seat_yaw
			res["stand_local_pos"] = stand_local
			res["stand_yaw"] = stand_yaw
			res["toast"] = "[UAV] Thủ Trưởng ngồi vào đài GCS-02 — Tiếp quản điều khiển trực tiếp UAV-01!"
		"uav_map_brief":
			var is_airborne := bool(_last_telem.get("active", false))
			var alt_m := float(_last_telem.get("altitude_m", 71.0))
			var spd_k := float(_last_telem.get("speed_kmh", 112.0))
			if is_airborne:
				res["toast"] = "[UAV] Bản đồ Không phận Tiểu đoàn UAV: UAV-01 đang tuần tra độ cao %.0fm · %.0f km/h · Vùng biển Trường Sa an toàn 100%%!" % [alt_m, spd_k]
			else:
				res["toast"] = "[UAV] Bản đồ Không phận Tiểu đoàn UAV: UAV-01 đang bảo dưỡng tại Hangar, 3 UAV trực chiến trên sân đỗ sẵn sàng cất cánh!"
		"uav_barracks_tea":
			res["toast"] = "[UAV] Thủ Trưởng thưởng trà nóng cùng cán bộ chiến sĩ Tiểu đoàn UAV, lắng nghe báo cáo công tác trực bay (+25 Thể lực)!"
			res["stamina_delta"] = 25.0
			res["buff_name"] = "Tinh thần Tiểu đoàn UAV"
		"uav_emulation_board":
			res["toast"] = "[UAV] Bảng Thi Đua Tiểu Đoàn UAV: 420 giờ bay trinh sát an toàn tuyệt đối · 100%% nội vụ chính quy · Sẵn sàng SSCĐ 24/7!"
		_:
			res["toast"] = "Đã kiểm tra khu vực %s." % _building_name
	return res


# ==============================================================================
# VARIANT DISPATCH & CLEAN REBUILD
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if VALID_VARIANTS.has(lower):
		return lower
	return "uav_ops"


func _clear_previous_room() -> void:
	_live_feed_paused = false
	close_fullscreen_uav(true)
	_detach_viewport_resources()
	_activity_slots.clear()
	_interactables.clear()
	_local_mats.clear()
	_ceiling_fans.clear()
	_server_led_mats.clear()
	_spawn_point = null
	_map_sweep_arm = null
	_uav_ops_camera_env = null
	_barracks_world_env = null
	_uav_live_vp = null
	_uav_live_cam = null
	_wall_header_label = null
	_wall_footer_label = null
	_wall_status_dot_mat = null
	_uav_feed_init_frames = 0
	if _room_root != null and is_instance_valid(_room_root):
		if _room_root.get_parent() == self:
			remove_child(_room_root)
		_room_root.queue_free()
	_room_root = null
	if _fs_layer != null and is_instance_valid(_fs_layer):
		if _fs_layer.get_parent() == self:
			remove_child(_fs_layer)
		_fs_layer.queue_free()
	_fs_layer = null
	_fs_safe_root = null
	_fs_tex_rect = null
	_fs_reticle = null


func _build_current_variant() -> void:
	_clear_previous_room()
	_building_id = _normalize_variant_id(_building_id if not _building_id.is_empty() else default_variant)
	_built_variant_id = _building_id
	_building_name = str(VALID_VARIANTS[_building_id])

	_room_root = Node3D.new()
	_room_root.name = "RoomRoot_" + _building_id
	add_child(_room_root)

	if _building_id == "uav_ops":
		_build_uav_ops_room()
	else:
		_build_uav_barracks_room()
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
# ROOM #21: UAV OPERATIONS CENTER (`uav_ops`) — LIVE 10 FPS UAV-01 AERIAL FEED!
# ==============================================================================
func _build_uav_ops_room() -> void:
	var rw := 15.0
	var rd := 11.0
	var rh := 3.85
	var hw := rw * 0.5 # 7.5
	var hd := rd * 0.5 # 5.5
	var wt := 0.36

	# 1. Clean Interior Camera3D Environment (NO WorldEnvironment node so Layer 1 outdoor sky stays live!)
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_COLOR
	cam_env.background_color = Color(0.28, 0.35, 0.42)
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.92, 0.96, 1.0)
	cam_env.ambient_light_energy = 0.60
	cam_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam_env.tonemap_exposure = 1.05
	cam_env.tonemap_white = 6.0
	cam_env.glow_enabled = false
	_uav_ops_camera_env = cam_env

	# 2. Bright Unshadowed Fill Lights strictly on Visual Layer 2 (ZERO dynamic shadow bloat!)
	var l1 := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-3.8, 3.35, -1.2), Color(0.97, 0.99, 1.0), 1.18, 15.0, 1.06)
	var l2 := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 3.8, 3.35, -1.2), Color(0.97, 0.99, 1.0), 1.18, 15.0, 1.06)
	var l3 := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 3.25,  2.6), Color(0.99, 0.98, 0.95), 1.12, 15.5, 1.06)
	for fl: OmniLight3D in [l1, l2, l3]:
		fl.light_cull_mask = 2
		fl.shadow_enabled = false

	# 3. Crisp Bright High-Tech Naval-Slate Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.64, 0.70, 0.76), Vector3(0.55, 0.55, 0.55), 0.36, 0.44, 0.12)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.80, 0.85, 0.90), Vector3(0.32, 0.32, 0.32), 0.24, 0.78, 0.06)
	var m_dado := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.46, 0.55, 0.64), Vector3(0.45, 0.45, 0.45), 0.48, 0.56, 0.24)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.91, 0.94, 0.97), Vector3(0.28, 0.28, 0.28), 0.14, 0.88, 0.04)
	var m_steel := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.56, 0.64, 0.72), Vector3(0.52, 0.52, 0.52), 0.52, 0.42, 0.38)
	var m_console := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.38, 0.46, 0.54), Vector3(0.55, 0.55, 0.55), 0.48, 0.46, 0.30)
	var m_chair := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.24, 0.28, 0.34), Vector3(1.1, 1.1, 1.1), 0.14, 0.50, 0.04)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_led_warm := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.99, 0.95), Color(0.99, 0.97, 0.90), 2.3)
	var m_green_hud := InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.50), Color(0.16, 1.0, 0.46), 2.1)
	var m_cyan_hud := InteriorVisualUtils.make_emissive_mat(Color(0.22, 0.92, 1.0), Color(0.18, 0.90, 1.0), 1.9)
	var m_amber := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.78, 0.24), Color(1.0, 0.72, 0.16), 1.8)
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# 4. Sealed Room Shell (all cast_shadow = false for Metal 60 FPS)
	var shell := Node3D.new()
	shell.name = "UAVOpsShell"
	_room_root.add_child(shell)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(rw + wt * 2.0, 0.40, rd + wt * 2.0), m_floor, true, false, "Floor")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh + 0.18, 0.0), Vector3(rw + wt * 2.0, 0.36, rd + wt * 2.0), m_ceil, true, false, "Ceiling")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5, -hd - wt * 0.5), Vector3(rw + wt * 2.0, rh, wt), m_wall, true, false, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5,  hd + wt * 0.5), Vector3(rw + wt * 2.0, rh, wt), m_wall, true, false, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, rd + wt * 2.0), m_wall, true, false, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, rd + wt * 2.0), m_wall, true, false, "WallEast")

	# Lower Naval-Slate Dado + Crisp Cyan Command Accent Trim around all 4 walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.58, -hd + 0.025), Vector3(rw, 1.16, 0.05), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.58,  hd - 0.025), Vector3(rw, 1.16, 0.05), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.025, 0.58, 0.0), Vector3(0.05, 1.16, rd), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.025, 0.58, 0.0), Vector3(0.05, 1.16, rd), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.18, -hd + 0.035), Vector3(rw - 0.2, 0.035, 0.03), m_cyan_hud, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.18,  hd - 0.035), Vector3(rw - 0.2, 0.035, 0.03), m_cyan_hud, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.035, 1.18, 0.0), Vector3(0.03, 0.035, rd - 0.2), m_cyan_hud, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.035, 1.18, 0.0), Vector3(0.03, 0.035, rd - 0.2), m_cyan_hud, false, false)

	# Clean Recessed Warm-White Ceiling LED Panel Strips + Structural Ribs
	for lx: float in [-4.5, 0.0, 4.5]:
		for lz: float in [-2.6, 2.2]:
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.03, lz), Vector3(2.15, 0.05, 0.42), m_steel, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.06, lz), Vector3(2.02, 0.03, 0.30), m_led_warm, false, false)

	# Subtle aisle guide floor strips leading from South door to Live Screen
	InteriorVisualUtils.add_box(shell, Vector3(-1.35, 0.006, 0.0), Vector3(0.05, 0.01, 9.2), m_cyan_hud, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.35, 0.006, 0.0), Vector3(0.05, 0.01, 9.2), m_cyan_hud, false, false)

	# 5. Spawn Point & South Armored Command Exit Door
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 4.30)
	_spawn_point.rotation = Vector3.ZERO
	_room_root.add_child(_spawn_point)

	var exit_door := Node3D.new()
	exit_door.name = "ExitDoor"
	exit_door.position = Vector3(0.0, 0.0, hd - 0.08)
	_room_root.add_child(exit_door)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 1.26, 0.0), Vector3(2.10, 2.52, 0.16), m_steel, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3(-0.46, 1.18, -0.05), Vector3(0.86, 2.30, 0.08), m_console, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3( 0.46, 1.18, -0.05), Vector3(0.86, 2.30, 0.08), m_console, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 2.58, -0.06), Vector3(0.92, 0.10, 0.06), m_green_hud, false, false)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 4.82), 2.7)

	# 6. GIANT CENTRAL LIVE FEED WALL SCREEN (3.6m x 2.1m) + 512x320 SubViewport (Camera3D cull_mask = 1)
	_build_uav_live_wall_screen(hd, m_steel, m_console, m_green_hud, m_dark)

	# 7. FOUR GCS / EO-IR CONSOLES (uav_gcs_1, uav_gcs_2 reserved for Commander, uav_gcs_3, uav_gcs_4 EO/IR Analysis!)
	_build_three_gcs_consoles(m_console, m_steel, m_chair, m_dark, m_cyan_hud, m_green_hud, m_amber)

	# 8. CENTRAL TACTICAL AIRSPACE MAP TABLE (x=0, z=2.05; leaves center clearance (0, 0, 0.55) 100% open!)
	_build_tactical_airspace_map_table(m_console, m_steel, m_cyan_hud, m_green_hud, m_amber)

	# 9. SERVER RACKS WITH ANIMATED STATUS LEDS, DUTY ROSTER BOARD, MAPS & GREENERY
	_build_uav_ops_racks_and_decor(hw, hd, m_console, m_steel, m_white, m_red, m_gold, m_green_hud, m_cyan_hud, m_amber)

	# 10. FULLSCREEN TACTICAL EO/IR CAMERA OVERLAY (Safe-Area CanvasLayer)
	_build_fullscreen_uav_overlay()


func _build_uav_live_wall_screen(
	hd: float,
	m_steel: Material,
	m_console: Material,
	m_green_hud: Material,
	m_dark: Material
) -> void:
	# Live 3D SubViewport sharing main World3D (own_world_3d = false) -> renders REAL outdoor Trường Sa on Layer 1!
	var vp := SubViewport.new()
	vp.name = "UAVLiveFeedViewport"
	vp.size = Vector2i(384, 240)
	vp.own_world_3d = false
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 4.0
	vp.use_occlusion_culling = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(vp)
	_uav_live_vp = vp

	var cam := Camera3D.new()
	cam.name = "UAVLiveFeedCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (exterior island, ocean, sky, UAV-01!)
	cam.fov = 58.0
	cam.near = 0.5
	cam.far = 750.0
	cam.current = true
	vp.add_child(cam)
	_uav_live_cam = cam

	var wall_z := -hd + 0.14
	var scr_w := 3.60
	var scr_h := 2.10
	var scr_y := 2.32

	var screen_root := Node3D.new()
	screen_root.name = "GiantUAVLiveFeedScreen"
	screen_root.position = Vector3(0.0, scr_y, wall_z)
	_room_root.add_child(screen_root)

	# Ruggedized steel bezel frame & backing housing
	InteriorVisualUtils.add_box(screen_root, Vector3(0.0, 0.0, -0.05), Vector3(scr_w + 0.28, scr_h + 0.34, 0.12), m_console, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3(0.0,  scr_h * 0.5 + 0.11, 0.02), Vector3(scr_w + 0.28, 0.14, 0.08), m_steel, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3(0.0, -scr_h * 0.5 - 0.11, 0.02), Vector3(scr_w + 0.28, 0.14, 0.08), m_steel, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3(-scr_w * 0.5 - 0.08, 0.0, 0.02), Vector3(0.14, scr_h + 0.14, 0.08), m_steel, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3( scr_w * 0.5 + 0.08, 0.0, 0.02), Vector3(0.14, scr_h + 0.14, 0.08), m_steel, false, false)

	# Unshaded bright 3.6m x 2.1m Live SubViewport Texture Quad!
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
	scr_mi.name = "UAVLiveScreenMesh"
	scr_mi.set_meta("no_batch", true)
	scr_mi.mesh = qm
	scr_mi.position = Vector3(0.0, 0.0, 0.022)
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen_root.add_child(scr_mi)
	_screen_meshes.append(scr_mi)

	# Crisp Tactical Green HUD Corner Brackets & Subtle Crosshair Frame on Screen Front (z = +0.034)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx := sx * (scr_w * 0.5 - 0.16)
			var cy := sy * (scr_h * 0.5 - 0.12)
			InteriorVisualUtils.add_box(screen_root, Vector3(cx, cy + sy * 0.06, 0.032), Vector3(0.26, 0.022, 0.006), m_green_hud, false, false)
			InteriorVisualUtils.add_box(screen_root, Vector3(cx + sx * 0.12, cy - sy * 0.04, 0.032), Vector3(0.022, 0.22, 0.006), m_green_hud, false, false)

	# Subtle tactical green center reticle bars (open center so live island stays crystal clear!)
	InteriorVisualUtils.add_box(screen_root, Vector3(-0.14, 0.0, 0.032), Vector3(0.14, 0.012, 0.004), m_green_hud, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3( 0.14, 0.0, 0.032), Vector3(0.14, 0.012, 0.004), m_green_hud, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3(0.0, -0.11, 0.032), Vector3(0.012, 0.10, 0.004), m_green_hud, false, false)
	InteriorVisualUtils.add_box(screen_root, Vector3(0.0,  0.11, 0.032), Vector3(0.012, 0.10, 0.004), m_green_hud, false, false)

	# Live status beacon dot on top-left bezel
	_wall_status_dot_mat = InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.46), Color(0.16, 1.0, 0.44), 2.8)
	InteriorVisualUtils.add_box(screen_root, Vector3(-scr_w * 0.5 + 0.08, scr_h * 0.5 + 0.11, 0.068), Vector3(0.10, 0.06, 0.02), _wall_status_dot_mat, false, false)

	# Crisp Header & Footer Live Telemetry Label3Ds
	var hdr := Label3D.new()
	hdr.name = "UAVScreenHeader"
	hdr.position = Vector3(0.08, scr_h * 0.5 + 0.11, 0.072)
	hdr.text = "UAV-01 LIVE · ALT 71M · SPD 112 KM/H · TRƯỜNG SA"
	hdr.font_size = 24
	hdr.pixel_size = 0.0028
	hdr.outline_size = 6
	hdr.modulate = Color(0.32, 1.0, 0.58)
	hdr.outline_modulate = Color(0.02, 0.08, 0.05)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen_root.add_child(hdr)
	_wall_header_label = hdr

	var ftr := Label3D.new()
	ftr.name = "UAVScreenFooter"
	ftr.position = Vector3(0.0, -scr_h * 0.5 - 0.11, 0.072)
	ftr.text = "CAMERA QUANG ĐIỆN EO/IR · [E] XEM TOÀN MÀN HÌNH · TRỰC BAN 24/7"
	ftr.font_size = 20
	ftr.pixel_size = 0.0024
	ftr.outline_size = 5
	ftr.modulate = Color(0.84, 0.98, 0.92)
	ftr.outline_modulate = Color(0.02, 0.06, 0.08)
	ftr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen_root.add_child(ftr)
	_wall_footer_label = ftr

	# Compact Commander Live-Feed Viewing Terminal Pedestal right in front of the Giant Screen!
	var term := Node3D.new()
	term.name = "LiveFeedControlTerminal"
	term.position = Vector3(0.0, 0.0, -3.95)
	_room_root.add_child(term)
	InteriorVisualUtils.add_box(term, Vector3(0.0, 0.48, 0.0), Vector3(1.18, 0.96, 0.48), m_console, true, false)
	var slant := InteriorVisualUtils.add_box(term, Vector3(0.0, 1.00, 0.04), Vector3(1.22, 0.06, 0.52), m_steel, false, false)
	slant.rotation.x = 0.22
	InteriorVisualUtils.add_box(term, Vector3(0.0, 1.04, 0.05), Vector3(0.76, 0.03, 0.24), m_dark, false, false)
	InteriorVisualUtils.add_box(term, Vector3(0.46, 1.04, 0.05), Vector3(0.12, 0.03, 0.10), m_green_hud, false, false)

	_register_interactable("uav_live_fullscreen", "[E] Xem Toàn Màn Hình Camera UAV-01", Vector3(0.0, 1.15, -3.55), 2.85)


func _build_three_gcs_consoles(
	m_console: Material,
	m_steel: Material,
	m_chair: Material,
	m_dark: Material,
	m_cyan: Material,
	m_green: Material,
	m_amber: Material
) -> void:
	# 4 Ground Control Station (GCS) & EO/IR Photo-Analysis Consoles with dual glowing monitors, flight joysticks, keyboards & swivel chairs!
	# Positioned cleanly around the perimeter so center viewing aisle, clearance waypoint (0, 0, 0.55), East server rack passage (>= 1.2m),
	# Map Table (0, 0, 2.05) & Commander GCS-02 stand point (3.15, 0.08, -1.00) all stay 100% open!
	var defs: Array[Array] = [
		["uav_gcs_1", Vector3(-4.55, 0.0, -2.55),  0.48],
		["uav_gcs_2", Vector3( 4.55, 0.0, -2.55), -0.48],
		["uav_gcs_3", Vector3(-5.10, 0.0,  0.85),  1.28],
		["uav_gcs_4", Vector3( 4.55, 0.0,  0.85), -1.28],
	]

	var m_btn_r := WorldBuilderUtils.get_mat("beacon_red")
	var m_scr_left := InteriorVisualUtils.make_emissive_mat(Color(0.06, 0.24, 0.30), Color(0.12, 0.72, 0.86), 1.35)
	var m_scr_right := InteriorVisualUtils.make_emissive_mat(Color(0.05, 0.24, 0.14), Color(0.14, 0.86, 0.44), 1.35)

	for ci in range(defs.size()):
		var slot_name: String = defs[ci][0]
		var cpos: Vector3 = defs[ci][1]
		var cyaw: float = defs[ci][2]

		var con := Node3D.new()
		con.name = "GCSConsole_%d" % (ci + 1)
		con.position = cpos
		con.rotation.y = cyaw
		_room_root.add_child(con)

		# Ruggedized GCS Desk Cabinet (local +Z faces operator!)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.41, 0.0), Vector3(2.16, 0.82, 0.96), m_console, true, false)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.85, 0.08), Vector3(2.22, 0.07, 1.06), m_steel, false, false)

		# Dual Angled Glowing GCS Tactical Monitors (Left: Telemetry/Map, Right: EO/IR Flight HUD)
		for side: float in [-1.0, 1.0]:
			var mp := Node3D.new()
			mp.position = Vector3(side * 0.52, 1.24, -0.22)
			mp.rotation.y = -side * 0.14
			con.add_child(mp)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, -0.26, -0.06), Vector3(0.09, 0.28, 0.09), m_dark, false, false)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.0), Vector3(0.92, 0.56, 0.06), m_dark, false, false)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.036), Vector3(0.84, 0.48, 0.014), m_scr_left if side < 0.0 else m_scr_right, false, false)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.20, 0.044), Vector3(0.76, 0.045, 0.008), m_cyan if side < 0.0 else m_green, false, false)

		# Slanted Tactile Keyboard + Pilot Flight Joystick (HOTAS right) + Throttle Quadrant (left)
		var kb := InteriorVisualUtils.add_box(con, Vector3(0.0, 0.91, 0.24), Vector3(0.74, 0.035, 0.24), m_dark, false, false)
		kb.rotation.x = 0.15
		# Right-hand HOTAS Flight Joystick
		InteriorVisualUtils.add_cyl(con, Vector3(0.62, 0.91, 0.24), 0.09, 0.11, 0.055, m_dark, false, false, 10)
		var stick := InteriorVisualUtils.add_cyl(con, Vector3(0.62, 1.04, 0.24), 0.024, 0.030, 0.22, m_steel, false, false, 8)
		stick.rotation.x = -0.14
		InteriorVisualUtils.add_box(con, Vector3(0.62, 1.15, 0.21), Vector3(0.058, 0.070, 0.058), m_btn_r, false, false)
		# Left-hand UAV Engine Throttle & Gimbal Controller
		InteriorVisualUtils.add_box(con, Vector3(-0.62, 0.92, 0.24), Vector3(0.24, 0.06, 0.24), m_dark, false, false)
		InteriorVisualUtils.add_box(con, Vector3(-0.62, 1.03, 0.24), Vector3(0.08, 0.14, 0.045), m_steel, false, false)
		InteriorVisualUtils.add_box(con, Vector3(-0.62, 1.11, 0.24), Vector3(0.14, 0.045, 0.065), m_dark, false, false)
		# Console Status Indicator Buttons
		InteriorVisualUtils.add_box(con, Vector3(-0.34, 0.90, 0.06), Vector3(0.10, 0.025, 0.06), m_green, false, false)
		InteriorVisualUtils.add_box(con, Vector3( 0.34, 0.90, 0.06), Vector3(0.10, 0.025, 0.06), m_amber, false, false)

		# Ergonomic Swivel Operator Chair — EXACT seat top at Y = 0.535m!
		InteriorVisualUtils.add_cyl(con, Vector3(0.0, 0.22, 1.04), 0.045, 0.28, 0.44, m_dark, true, false, 10)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.48, 1.04), Vector3(0.56, 0.11, 0.54), m_chair, false, false) # 0.48 + 0.055 = 0.535!
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.88, 1.28), Vector3(0.54, 0.72, 0.10), m_chair, false, false)
		for ax: float in [-0.29, 0.29]:
			InteriorVisualUtils.add_box(con, Vector3(ax, 0.64, 1.06), Vector3(0.06, 0.06, 0.40), m_dark, false, false)

		# Compute exact world-space slot position at chair seat center (local Z = +1.04)
		var slot_pos := cpos + Vector3(sin(cyaw) * 1.04, 0.0, cos(cyaw) * 1.04)
		# Keep GCS-02 chair at (4.07, 0.0, -1.63) reserved exclusively for the Commander to pilot UAV-01!
		if slot_name == "uav_gcs_2":
			var m_gold_trim := WorldBuilderUtils.get_mat("gold")
			InteriorVisualUtils.add_box(con, Vector3(0.0, 0.895, 0.56), Vector3(1.18, 0.025, 0.045), m_gold_trim, false, false)
			_register_interactable("pilot_uav_01", "[E] Ngồi Ghế Điều Khiển Trực Tiếp UAV-01", Vector3(4.07, 1.05, -1.63), 2.5)
		else:
			if slot_name == "uav_gcs_4":
				# Subtle cyan EO/IR photo-analysis edge strip (batches into m_cyan, +0 DC, 0 dynamic lights!)
				InteriorVisualUtils.add_box(con, Vector3(0.0, 0.895, 0.56), Vector3(1.18, 0.025, 0.045), m_cyan, false, false)
			_register_slot(slot_name, "type_console", slot_pos, cyaw, 0.535)


func _build_tactical_airspace_map_table(
	m_console: Material,
	m_steel: Material,
	m_cyan: Material,
	m_green: Material,
	m_amber: Material
) -> void:
	# Central Tactical Airspace Map Table at (0.0, 0.0, 2.05) — keeps (0, 0, 0.55) aisle 100% open!
	var tbl := Node3D.new()
	tbl.name = "TacticalAirspaceMapTable"
	tbl.position = Vector3(0.0, 0.0, 2.05)
	_room_root.add_child(tbl)

	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.42, 0.0), Vector3(1.86, 0.84, 0.96), m_console, true, false)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.88, 0.0), Vector3(2.24, 0.10, 1.22), m_steel, true, false)

	var m_map := StandardMaterial3D.new()
	m_map.albedo_color = Color(0.08, 0.34, 0.42)
	m_map.roughness = 0.22
	m_map.emission_enabled = true
	m_map.emission = Color(0.10, 0.58, 0.68)
	m_map.emission_energy_multiplier = 1.05
	var map_tex := WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	if map_tex != null:
		m_map.albedo_texture = map_tex
		m_map.emission_texture = map_tex
		m_map.albedo_color = Color(0.86, 0.96, 1.0)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.94, 0.0), Vector3(1.96, 0.025, 0.98), m_map, false, false)

	# Glowing UAV patrol ellipse ring & sweeping airspace beam above map table
	var ring_mi := MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.36
	ring_m.outer_radius = 0.39
	ring_m.rings = 20
	ring_m.ring_segments = 8
	ring_m.material = m_cyan
	ring_mi.mesh = ring_m
	ring_mi.scale = Vector3(1.45, 0.5, 1.0)
	ring_mi.position = Vector3(0.0, 0.97, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tbl.add_child(ring_mi)

	var sweep := Node3D.new()
	sweep.name = "AirspaceSweepArm"
	sweep.set_meta("no_batch", true)
	sweep.position = Vector3(0.0, 0.985, 0.0)
	tbl.add_child(sweep)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.0, -0.22), Vector3(0.024, 0.012, 0.42), m_green, false, false)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.02, -0.40), Vector3(0.07, 0.03, 0.07), m_amber, false, false)
	_map_sweep_arm = sweep

	# Standing slot on West flank of Map Table (x = -1.75) facing East toward table so 3D speech bubble NEVER occludes center Live Feed screen!
	_register_slot("uav_map_table", "examine_med", Vector3(-1.75, 0.0, 1.95), -PI * 0.5, 0.0)
	_register_interactable("uav_map_brief", "[E] Kiểm Tra Bản Đồ Không Phận Tiểu Đoàn UAV", Vector3(0.0, 1.05, 2.05), 2.55)


func _build_uav_ops_racks_and_decor(
	hw: float,
	hd: float,
	m_console: Material,
	m_steel: Material,
	m_white: Material,
	m_red: Material,
	m_gold: Material,
	m_green: Material,
	m_cyan: Material,
	m_amber: Material
) -> void:
	# 2 Datalink & Telemetry Server Racks along East wall with 2 shared animated LED materials (-8 DC!)
	var led_mat_a := InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.52), Color(0.16, 1.0, 0.48), 1.8)
	var led_mat_b := InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.92, 1.0), Color(0.18, 0.88, 1.0), 1.8)
	_server_led_mats.append(led_mat_a)
	_server_led_mats.append(led_mat_b)
	var rack_zs: Array[float] = [-0.15, 1.25]
	for ri in range(rack_zs.size()):
		var rz: float = rack_zs[ri]
		var rx := hw - 0.56
		InteriorVisualUtils.add_box(_room_root, Vector3(rx, 1.15, rz), Vector3(0.84, 2.30, 1.08), m_console, true, false, "UAVServerRack_%d" % (ri + 1))
		InteriorVisualUtils.add_box(_room_root, Vector3(rx - 0.43, 2.18, rz), Vector3(0.03, 0.08, 0.94), m_cyan, false, false)
		for li in range(5):
			var ly := 0.45 + float(li) * 0.34
			var lmat := led_mat_a if (li + ri) % 2 == 0 else led_mat_b
			InteriorVisualUtils.add_box(_room_root, Vector3(rx - 0.43, ly, rz - 0.24), Vector3(0.025, 0.045, 0.34), lmat, false, false)
			InteriorVisualUtils.add_box(_room_root, Vector3(rx - 0.43, ly, rz + 0.26), Vector3(0.025, 0.045, 0.14), m_amber if li == 2 else m_green, false, false)

	# Framed Duty Roster Board ("LỊCH TRỰC BAY TIỂU ĐOÀN UAV") on East-South wall
	var bx := hw - 0.08
	var bz := 3.45
	InteriorVisualUtils.add_box(_room_root, Vector3(bx, 2.08, bz), Vector3(0.07, 1.44, 2.48), m_steel, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.04, 2.08, bz), Vector3(0.03, 1.30, 2.32), m_console, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.055, 2.58, bz), Vector3(0.02, 0.22, 2.22), m_red, false, false)
	for row_i in range(4):
		InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.055, 2.26 - float(row_i) * 0.22, bz), Vector3(0.015, 0.03, 2.08), m_white, false, false)
	var roster_lbl := Label3D.new()
	roster_lbl.position = Vector3(bx - 0.075, 2.58, bz)
	roster_lbl.rotation.y = -PI * 0.5
	roster_lbl.text = "LỊCH TRỰC BAY TIỂU ĐOÀN UAV\nSÁNG: 05:30-12:00 · CHIỀU TỐI: 12:45-22:30"
	roster_lbl.font_size = 18
	roster_lbl.pixel_size = 0.0023
	roster_lbl.modulate = Color(1.0, 0.94, 0.54)
	roster_lbl.outline_size = 4
	roster_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(roster_lbl)

	# Airspace & East Sea Strategic Wall Charts on North-East / West-South walls
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(-hw + 0.08, 2.15, 3.35),
		PI * 0.5,
		Vector2(2.35, 1.30),
		"interiors/military/art_airspace_status.png",
		m_steel,
		0.45
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(-5.10, 2.45, -hd + 0.12),
		0.0,
		Vector2(1.45, 0.95),
		"vn_flag.png",
		m_gold,
		0.08
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3( 5.10, 2.45, -hd + 0.12),
		0.0,
		Vector2(1.45, 0.95),
		"interiors/military/art_tactical_east_sea_map.png",
		m_steel,
		0.25
	)

	# Potted Greenery flanking South Command Door & East Corner for bright, lively warmth
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.35, 0.0, hd - 0.85), 0.88)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 2.35, 0.0, hd - 0.85), 0.88)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( hw - 1.05, 0.0, -hd + 1.05), 0.82)

	# Extra standing duty-roster & server-check slots compatible with Wave 2 Indoor Walking AI!
	_register_slot("uav_roster_board", "patrol_talk", Vector3(hw - 1.35, 0.0, bz), -PI * 0.5, 0.0)


func _build_fullscreen_uav_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "UAVFullscreenOverlayLayer"
	layer.layer = 42
	layer.visible = false
	add_child(layer)
	_fs_layer = layer

	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.035, 0.024, 0.96)
	layer.add_child(bg)

	var safe := Control.new()
	safe.name = "SafeRoot"
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(safe)
	_fs_safe_root = safe

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 16)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_right", 16)
	outer_margin.add_theme_constant_override("margin_bottom", 12)
	safe.add_child(outer_margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	outer_margin.add_child(vb)

	# Top Bar: Live Status + Clock + Touch-Friendly Safe-Area Close Button (>= 44pt)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vb.add_child(top_bar)

	var ui_ico_u: Node = null
	if is_inside_tree():
		ui_ico_u = get_node_or_null("/root/UIIcons")
	elif Engine.get_main_loop() is SceneTree:
		ui_ico_u = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("UIIcons")
	if ui_ico_u != null and ui_ico_u.has_method("make_icon_rect"):
		var ico_uav: TextureRect = ui_ico_u.call("make_icon_rect", "uav", 18, Color(0.28, 1.0, 0.56)) as TextureRect
		if ico_uav != null:
			top_bar.add_child(ico_uav)

	var lbl_top := Label.new()
	lbl_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_top.add_theme_font_size_override("font_size", 16)
	lbl_top.add_theme_color_override("font_color", Color(0.28, 1.0, 0.56))
	lbl_top.text = "CAMERA TRINH SÁT UAV-01 · EO/IR LIVE"
	top_bar.add_child(lbl_top)
	_fs_lbl_top = lbl_top

	var lbl_clock := Label.new()
	lbl_clock.add_theme_font_size_override("font_size", 15)
	lbl_clock.add_theme_color_override("font_color", Color(0.84, 0.98, 0.90))
	lbl_clock.text = "06:45 · TRƯỜNG SA LỚN"
	top_bar.add_child(lbl_clock)
	_fs_lbl_clock = lbl_clock

	var btn_close := Button.new()
	btn_close.name = "BtnCloseUAVFeed"
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.custom_minimum_size = Vector2(156, 44)
	btn_close.text = "Đóng (E / Esc)"
	btn_close.add_theme_font_size_override("font_size", 14)
	btn_close.add_theme_color_override("font_color", Color(1.0, 0.96, 0.94))
	if ui_ico_u != null and ui_ico_u.has_method("apply_button_icon"):
		ui_ico_u.call("apply_button_icon", btn_close, "close", 15, Color(1.0, 0.96, 0.94))
	var st_close := StyleBoxFlat.new()
	st_close.bg_color = Color(0.42, 0.11, 0.13, 0.95)
	st_close.border_width_left = 2
	st_close.border_width_top = 2
	st_close.border_width_right = 2
	st_close.border_width_bottom = 2
	st_close.border_color = Color(1.0, 0.48, 0.40, 0.95)
	st_close.corner_radius_top_left = 8
	st_close.corner_radius_top_right = 8
	st_close.corner_radius_bottom_right = 8
	st_close.corner_radius_bottom_left = 8
	btn_close.add_theme_stylebox_override("normal", st_close)
	btn_close.add_theme_stylebox_override("hover", st_close)
	btn_close.add_theme_stylebox_override("pressed", st_close)
	btn_close.pressed.connect(func() -> void: close_fullscreen_uav(false))
	top_bar.add_child(btn_close)

	# Center Video Frame: Live SubViewport Texture + Military Green EO/IR Reticle Overlay
	var vid_panel := PanelContainer.new()
	vid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st_vid := StyleBoxFlat.new()
	st_vid.bg_color = Color(0.01, 0.02, 0.015, 1.0)
	st_vid.border_width_left = 2
	st_vid.border_width_top = 2
	st_vid.border_width_right = 2
	st_vid.border_width_bottom = 2
	st_vid.border_color = Color(0.20, 0.96, 0.48, 0.85)
	vid_panel.add_theme_stylebox_override("panel", st_vid)
	vb.add_child(vid_panel)

	var tex_rect := TextureRect.new()
	tex_rect.name = "UAVLiveTextureRect"
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _uav_live_vp != null:
		tex_rect.texture = _uav_live_vp.get_texture()
	vid_panel.add_child(tex_rect)
	_fs_tex_rect = tex_rect

	var ret := UAVTacticalReticleOverlay.new()
	ret.name = "UAVReticleOverlay"
	ret.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vid_panel.add_child(ret)
	_fs_reticle = ret

	# Bottom Real-Time Telemetry Bar
	var telem_bar := PanelContainer.new()
	var st_bot := StyleBoxFlat.new()
	st_bot.bg_color = Color(0.03, 0.09, 0.06, 0.94)
	st_bot.border_width_left = 1
	st_bot.border_width_top = 1
	st_bot.border_width_right = 1
	st_bot.border_width_bottom = 1
	st_bot.border_color = Color(0.20, 0.84, 0.46, 0.72)
	st_bot.content_margin_left = 14.0
	st_bot.content_margin_top = 8.0
	st_bot.content_margin_right = 14.0
	st_bot.content_margin_bottom = 8.0
	telem_bar.add_theme_stylebox_override("panel", st_bot)
	vb.add_child(telem_bar)

	var lbl_telem := Label.new()
	lbl_telem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_telem.add_theme_font_size_override("font_size", 14)
	lbl_telem.add_theme_color_override("font_color", Color(0.46, 1.0, 0.68))
	lbl_telem.text = "ALT: 71 m  |  SPD: 112 km/h  |  HDG: 000°  |  MODE: PATROL  |  TRƯỜNG SA LỚN"
	telem_bar.add_child(lbl_telem)
	_fs_lbl_telem = lbl_telem

	var vp_main := get_viewport()
	if vp_main != null and not vp_main.size_changed.is_connected(_apply_fs_safe_area):
		vp_main.size_changed.connect(_apply_fs_safe_area)
		_vp_size_connected = true
	_apply_fs_safe_area()


func _apply_fs_safe_area() -> void:
	if _fs_safe_root == null or not is_instance_valid(_fs_safe_root):
		return
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		return
	var il := 0.0
	var it := 0.0
	var ir := 0.0
	var ib := 0.0
	if OS.has_feature("mobile"):
		var ss := Vector2(DisplayServer.screen_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if ss.x > 0.0 and ss.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_sz.x / ss.x
			var sy := vp_sz.y / ss.y
			il = clampf(float(safe.position.x) * sx, 0.0, vp_sz.x * 0.22)
			it = clampf(float(safe.position.y) * sy, 0.0, vp_sz.y * 0.22)
			ir = clampf((ss.x - float(safe.end.x)) * sx, 0.0, vp_sz.x * 0.22)
			ib = clampf((ss.y - float(safe.end.y)) * sy, 0.0, vp_sz.y * 0.22)
	_fs_safe_root.offset_left = il
	_fs_safe_root.offset_top = it
	_fs_safe_root.offset_right = -ir
	_fs_safe_root.offset_bottom = -ib


func _open_fullscreen_uav() -> void:
	if _fs_layer == null or not is_instance_valid(_fs_layer):
		return
	if _game_state != null and (bool(_game_state.get("title_screen_open")) or bool(_game_state.get("tablet_open")) or bool(_game_state.get("cinematic_playing"))):
		return
	_fs_open = true
	_fs_open_cooldown = 0.16
	_apply_fs_safe_area()
	if _fs_tex_rect != null and _uav_live_vp != null:
		_fs_tex_rect.texture = _uav_live_vp.get_texture()
	_fs_layer.visible = true
	if _game_state != null:
		if _game_state.has_method("push_modal"):
			_game_state.call("push_modal", "uav_fs")
		else:
			_game_state.set("modal_open", true)
			if _game_state.has_method("release_mouse_capture"):
				_game_state.call("release_mouse_capture")
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	_sync_uav_live_feed(true)


func close_fullscreen_uav(silent: bool = false) -> void:
	if not _fs_open:
		return
	_fs_open = false
	_fs_open_cooldown = 0.0
	if _fs_layer != null and is_instance_valid(_fs_layer):
		_fs_layer.visible = false
	if _game_state != null:
		if _game_state.has_method("pop_modal"):
			_game_state.call("pop_modal", "uav_fs")
		else:
			_game_state.set("modal_open", false)
	if not silent and AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")


# ==============================================================================
# LIVE UAV-01 CAMERA SYNC (10 FPS) WITH DEFENSIVE FALLBACK ORBIT
# ==============================================================================
func _get_uav_system_node() -> Node:
	if _uav_sys_cache != null and is_instance_valid(_uav_sys_cache):
		return _uav_sys_cache
	var tree := get_tree()
	if tree == null:
		return null
	_uav_sys_cache = tree.get_first_node_in_group("uav_airfield_system")
	return _uav_sys_cache


func _compute_fallback_uav01_state() -> Dictionary:
	var hr: float = float(_game_state.get("time_of_day")) if _game_state != null else 6.75
	var in_patrol := (hr >= 5.5 and hr < 12.0) or (hr >= 12.75 and hr < 22.5)
	if in_patrol:
		# Exact shared ellipse contract: center=(0,71,-180), rx=210, rz=165
		var ang := fposmod(_anim_time * 0.16 + hr * 1.15, TAU)
		var pos := Vector3(cos(ang) * 210.0, 71.0 + sin(ang * 2.0) * 4.2, -180.0 - sin(ang) * 165.0)
		var vx := -sin(ang) * 210.0
		var vz := -cos(ang) * 165.0
		var hdg := fposmod(rad_to_deg(atan2(vx, -vz)), 360.0)
		var cam_pos := pos + Vector3(0.0, -1.2, 0.0)
		var target := Vector3(0.0, 3.0, -180.0)
		var xform := Transform3D(Basis.IDENTITY, cam_pos).looking_at(target, Vector3.UP)
		return {
			"xform": xform,
			"telemetry": {
				"active": true,
				"mode": "PATROL",
				"altitude_m": pos.y,
				"speed_kmh": 112.0,
				"heading_deg": hdg,
				"pos": pos,
				"status_text": "UAV-01 LIVE · ALT 71M · SPD 112 KM/H · TRƯỜNG SA",
			},
		}
	# Outside patrol hours: elevated apron surveillance overlooking UAV-02..04 & Hangar!
	var cam_standby := Vector3(-90.0, 14.0, -274.0)
	var look_apron := Vector3(-118.0, 3.0, -296.0)
	var xform_sb := Transform3D(Basis.IDENTITY, cam_standby).looking_at(look_apron, Vector3.UP)
	return {
		"xform": xform_sb,
		"telemetry": {
			"active": false,
			"mode": "STANDBY",
			"altitude_m": 0.0,
			"speed_kmh": 0.0,
			"heading_deg": 0.0,
			"pos": Vector3(-116.0, 2.52, -274.5),
			"status_text": "UAV-01 STANDBY · SÂN ĐỖ HANGAR",
		},
	}


func _sync_uav_live_feed(_force: bool) -> void:
	if _live_feed_paused:
		return
	if _uav_live_vp == null or _uav_live_cam == null:
		return
	if not is_instance_valid(_uav_live_vp) or not is_instance_valid(_uav_live_cam):
		return

	var cam_xform := Transform3D.IDENTITY
	var telem: Dictionary = {}
	var uav_sys := _get_uav_system_node()
	if uav_sys != null and uav_sys.has_method("get_uav01_live_camera_transform") and uav_sys.has_method("get_uav01_telemetry"):
		cam_xform = uav_sys.call("get_uav01_live_camera_transform") as Transform3D
		telem = uav_sys.call("get_uav01_telemetry") as Dictionary
	else:
		var fb := _compute_fallback_uav01_state()
		cam_xform = fb["xform"] as Transform3D
		telem = fb["telemetry"] as Dictionary

	_last_telem = telem
	_uav_live_cam.cull_mask = 1
	_uav_live_cam.global_transform = cam_xform
	_uav_live_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	var is_live := bool(telem.get("active", false))
	var alt_m := float(telem.get("altitude_m", 0.0))
	var spd_k := float(telem.get("speed_kmh", 0.0))
	var hdg_d := float(telem.get("heading_deg", 0.0))
	var pos_v: Vector3 = telem.get("pos", Vector3.ZERO)
	var clock_s := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"
	var day_n := int(_game_state.get("day_count")) if _game_state != null else 1

	var header_txt := (
		"UAV-01 LIVE · ALT %.0fM · SPD %.0f KM/H · TRƯỜNG SA" % [alt_m, spd_k]
		if is_live
		else "UAV-01 STANDBY · SÂN ĐỖ HANGAR"
	)

	if _wall_header_label != null and is_instance_valid(_wall_header_label):
		_wall_header_label.text = header_txt
		_wall_header_label.modulate = Color(0.32, 1.0, 0.58) if is_live else Color(1.0, 0.84, 0.30)
	if _wall_footer_label != null and is_instance_valid(_wall_footer_label):
		_wall_footer_label.text = "EO/IR CAM · HDG %03d° · %s · [E] XEM TOÀN MÀN HÌNH" % [int(round(hdg_d)) % 360, clock_s]
	if _wall_status_dot_mat != null:
		var blink := 1.4 + 1.4 * absf(sin(_anim_time * 4.0))
		_wall_status_dot_mat.emission = Color(0.16, 1.0, 0.44) if is_live else Color(1.0, 0.72, 0.16)
		_wall_status_dot_mat.albedo_color = _wall_status_dot_mat.emission
		_wall_status_dot_mat.emission_energy_multiplier = blink

	if _fs_open:
		if _fs_lbl_top != null:
			_fs_lbl_top.text = header_txt
			_fs_lbl_top.add_theme_color_override("font_color", Color(0.28, 1.0, 0.56) if is_live else Color(1.0, 0.84, 0.30))
		if _fs_lbl_clock != null:
			_fs_lbl_clock.text = "NGÀY %d · %s · ĐẢO TRƯỜNG SA LỚN" % [day_n, clock_s]
		if _fs_lbl_telem != null:
			var mode_s := str(telem.get("mode", "PATROL" if is_live else "STANDBY"))
			_fs_lbl_telem.text = "ALT: %.0f m   |   SPD: %.0f km/h   |   HDG: %03d°   |   MODE: %s   |   POS: (%.0f, %.0f)" % [
				alt_m, spd_k, int(round(hdg_d)) % 360, mode_s, pos_v.x, pos_v.z
			]
		if _fs_reticle != null:
			var r := _fs_reticle as UAVTacticalReticleOverlay
			if r != null:
				r.is_live = is_live
				r.heading_deg = hdg_d
				r.anim_time = _anim_time
				r.queue_redraw()


# ==============================================================================
# ROOM #22: UAV BATTALION BARRACKS (`uav_barracks`) — BRIGHT DISCIPLINED QUARTERS
# ==============================================================================
func _build_uav_barracks_room() -> void:
	var rw := 16.0
	var rd := 10.0
	var rh := 3.70
	var hw := rw * 0.5 # 8.0
	var hd := rd * 0.5 # 5.0
	var wt := 0.36

	# 1. Bright Disciplined Military Barracks Environment (ambient_light_energy = 0.62, ZERO dynamic shadow lights!)
	var we := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.76, 0.82, 0.78),
		Color(0.96, 0.98, 0.95),
		0.62,
		0.24,
		0.05
	)
	if we != null and we.environment != null:
		we.environment.ambient_light_energy = 0.62
		we.environment.ambient_light_color = Color(0.96, 0.98, 0.95)
		we.environment.glow_enabled = false
	_barracks_world_env = we

	# Bright Unshadowed Warm-White LED Ceiling Fill Lights (Metal iOS 60 FPS!)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-4.2, 3.22, 0.0), Color(0.99, 0.99, 0.95), 1.24, 16.5, 1.04)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 4.2, 3.22, 0.0), Color(0.99, 0.99, 0.95), 1.24, 16.5, 1.04)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 3.05, 1.4), Color(0.97, 0.98, 0.96), 0.85, 16.0, 1.04)

	# 2. Bright Crisp Military Living Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.96, 0.97, 0.95), Vector3(0.50, 0.50, 0.50), 0.58, 0.42)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.98, 0.97, 0.92), Vector3(0.30, 0.30, 0.30), 0.20, 0.88)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.34, 0.48, 0.36), Vector3(0.32, 0.32, 0.32), 0.22, 0.74)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.98, 0.96), Vector3(0.28, 0.28, 0.28), 0.14, 0.90)
	var m_olive_steel := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.24, 0.34, 0.22), Vector3(0.58, 0.58, 0.58), 0.52, 0.46, 0.36)
	var m_locker := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.30, 0.42, 0.28), Vector3(0.54, 0.54, 0.54), 0.48, 0.48, 0.28)
	var m_blanket := InteriorVisualUtils.make_fabric_mat(Color(0.18, 0.40, 0.20), 0.92)
	var m_sheet := InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.97, 0.98), 0.88)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.78, 0.58, 0.40), Vector3(0.75, 0.75, 0.75), 0.44, 0.52)
	var m_board_green := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.10, 0.38, 0.24), Vector3(0.60, 0.60, 0.60), 0.18, 0.78)
	var m_boot := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.11, 0.12, 0.13), Vector3(1.4, 1.4, 1.4), 0.18, 0.42)
	var m_led := InteriorVisualUtils.make_emissive_mat(Color(0.99, 1.0, 0.98), Color(0.97, 0.99, 0.94), 2.4)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_ceramic := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.97, 0.99), Vector3(1.0, 1.0, 1.0), 0.08, 0.24)
	var m_book_blue := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.18, 0.42, 0.74), Vector3(1.0, 1.0, 1.0), 0.12, 0.64)

	# 3. Sealed Room Shell + Military Olive Dado
	var shell := Node3D.new()
	shell.name = "UAVBarracksShell"
	_room_root.add_child(shell)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(rw + wt * 2.0, 0.40, rd + wt * 2.0), m_floor, true, false, "Floor")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh + 0.18, 0.0), Vector3(rw + wt * 2.0, 0.36, rd + wt * 2.0), m_ceil, true, false, "Ceiling")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5, -hd - wt * 0.5), Vector3(rw + wt * 2.0, rh, wt), m_wall, true, false, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5,  hd + wt * 0.5), Vector3(rw + wt * 2.0, rh, wt), m_wall, true, false, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, rd + wt * 2.0), m_wall, true, false, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, rd + wt * 2.0), m_wall, true, false, "WallEast")

	# Olive Lower Dado Band + Crisp White Border Stripe
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.62, -hd + 0.025), Vector3(rw, 1.24, 0.05), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.26, -hd + 0.032), Vector3(rw, 0.04, 0.055), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.62,  hd - 0.025), Vector3(rw, 1.24, 0.05), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.26,  hd - 0.032), Vector3(rw, 0.04, 0.055), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.025, 0.62, 0.0), Vector3(0.05, 1.24, rd), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.025, 0.62, 0.0), Vector3(0.05, 1.24, rd), m_dado, false, false)

	# 6 Emissive LED Tube Fixtures & 2 Rotating Barracks Ceiling Fans
	for lx: float in [-4.0, 4.0]:
		for lz: float in [-1.85, 1.85]:
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.04, lz), Vector3(1.94, 0.05, 0.26), m_white, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.07, lz), Vector3(1.80, 0.035, 0.16), m_led, false, false)
		var rotor := InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(lx, rh, 0.0), m_white)
		_ceiling_fans.append(rotor)

	# 4. Spawn Point & South Double Exit Door
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 3.60)
	_spawn_point.rotation = Vector3.ZERO
	_room_root.add_child(_spawn_point)

	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, hd - 0.08)
	_room_root.add_child(door)
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.28, 0.0), Vector3(2.20, 2.56, 0.16), m_white, false, false)
	InteriorVisualUtils.add_box(door, Vector3(-0.50, 1.18, -0.05), Vector3(0.92, 2.34, 0.08), m_olive_steel, false, false)
	InteriorVisualUtils.add_box(door, Vector3( 0.50, 1.18, -0.05), Vector3(0.92, 2.34, 0.08), m_olive_steel, false, false)
	InteriorVisualUtils.add_box(door, Vector3(-0.10, 1.06, -0.10), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(door, Vector3( 0.10, 1.06, -0.10), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 4.35), 2.7)

	# 5. FOUR REGULATION DOUBLE-TIER BUNK BEDS WITH SQUARE-FOLDED ARMY BLANKETS (North Wall, z = -3.72)
	var bunks_root := Node3D.new()
	bunks_root.name = "RegulationBunkBeds"
	_room_root.add_child(bunks_root)
	var bunk_xs: Array[float] = [-5.55, -1.85, 1.85, 5.55]
	for bi in range(bunk_xs.size()):
		var bx: float = bunk_xs[bi]
		var bz := -3.72
		var bk := Node3D.new()
		bk.name = "UAVBunk_%d" % (bi + 1)
		bk.position = Vector3(bx, 0.0, bz)
		bunks_root.add_child(bk)

		# Clean solid footprint collider
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(0.0, 1.04, 0.0)
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(2.12, 2.08, 1.06)
		col.shape = sh
		body.add_child(col)
		bk.add_child(body)

		for px: float in [-1.00, 1.00]:
			for pz: float in [-0.48, 0.48]:
				InteriorVisualUtils.add_box(bk, Vector3(px, 1.04, pz), Vector3(0.06, 2.08, 0.06), m_olive_steel, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(px, 0.78, 0.0), Vector3(0.05, 0.42, 0.94), m_olive_steel, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(px, 1.74, 0.0), Vector3(0.05, 0.42, 0.94), m_olive_steel, false, false)
		# Upper aisle guardrail & vertical climb ladder (+Z faces central aisle)
		InteriorVisualUtils.add_box(bk, Vector3(-0.20, 1.80, 0.49), Vector3(1.44, 0.04, 0.04), m_olive_steel, false, false)
		InteriorVisualUtils.add_box(bk, Vector3( 0.60, 1.00, 0.52), Vector3(0.04, 1.90, 0.04), m_olive_steel, false, false)
		InteriorVisualUtils.add_box(bk, Vector3( 0.92, 1.00, 0.52), Vector3(0.04, 1.90, 0.04), m_olive_steel, false, false)
		for r_i in range(5):
			InteriorVisualUtils.add_box(bk, Vector3(0.76, 0.34 + float(r_i) * 0.34, 0.52), Vector3(0.32, 0.035, 0.04), m_olive_steel, false, false)

		# Lower & Upper Mattresses + Iconic Square-Folded Army Blankets ("Chăn màn gấp vuông") + Pillows
		for tier_y: float in [0.50, 1.46]:
			InteriorVisualUtils.add_box(bk, Vector3(0.0, tier_y, 0.0), Vector3(2.02, 0.07, 0.96), m_olive_steel, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(0.0, tier_y + 0.08, 0.0), Vector3(1.94, 0.11, 0.90), m_sheet, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(-0.62, tier_y + 0.25, 0.0), Vector3(0.46, 0.24, 0.46), m_blanket, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(-0.62, tier_y + 0.20, 0.0), Vector3(0.47, 0.015, 0.47), m_olive_steel, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(-0.62, tier_y + 0.30, 0.0), Vector3(0.47, 0.015, 0.47), m_olive_steel, false, false)
			InteriorVisualUtils.add_box(bk, Vector3( 0.72, tier_y + 0.19, 0.0), Vector3(0.38, 0.13, 0.58), m_sheet, false, false)

		# Neatly aligned combat boots beneath lower bunk
		for pair_x: float in [-0.46, 0.04]:
			for bdx: float in [-0.09, 0.09]:
				InteriorVisualUtils.add_box(bk, Vector3(pair_x + bdx, 0.11, 0.26), Vector3(0.10, 0.22, 0.26), m_boot, false, false)

		# Register bunk rest slots (`uav_bunk_1..4` lower, `uav_bunk_5..6` upper for night crew!)
		_register_slot("uav_bunk_%d" % (bi + 1), "barracks_rest", Vector3(bx + 0.12, 0.635, bz), PI * 0.5, 0.0)
		if bi < 2:
			_register_slot("uav_bunk_%d" % (bi + 5), "barracks_rest", Vector3(bx + 0.12, 1.595, bz), PI * 0.5, 0.0)

	# 6. FIVE PERSONAL OLIVE METAL LOCKERS NEATLY BETWEEN/FLANKING BUNKS
	for lx: float in [-7.35, -3.70, 0.0, 3.70, 7.35]:
		var lz := -4.52
		InteriorVisualUtils.add_box(_room_root, Vector3(lx, 0.98, lz), Vector3(0.92, 1.96, 0.64), m_locker, true, false, "PersonalLocker")
		InteriorVisualUtils.add_box(_room_root, Vector3(lx, 0.98, lz + 0.33), Vector3(0.03, 1.86, 0.025), m_olive_steel, false, false)
		InteriorVisualUtils.add_box(_room_root, Vector3(lx - 0.12, 1.05, lz + 0.33), Vector3(0.04, 0.15, 0.04), m_steel, false, false)
		InteriorVisualUtils.add_box(_room_root, Vector3(lx + 0.12, 1.05, lz + 0.33), Vector3(0.04, 0.15, 0.04), m_steel, false, false)
		InteriorVisualUtils.add_box(_room_root, Vector3(lx - 0.22, 1.62, lz + 0.33), Vector3(0.22, 0.07, 0.02), m_white, false, false)
		InteriorVisualUtils.add_box(_room_root, Vector3(lx + 0.22, 1.62, lz + 0.33), Vector3(0.22, 0.07, 0.02), m_white, false, false)

	# 7. WOODEN TEA TABLE WITH CERAMIC TEAPOT, CUPS & 2 CHAIRS (South-West Lounge, seat_height = 0.48!)
	var tea_pos := Vector3(-4.60, 0.0, 3.10)
	InteriorVisualUtils.add_box(_room_root, tea_pos + Vector3(0.0, 0.72, 0.0), Vector3(1.18, 0.07, 0.88), m_wood, true, false, "UAVTeaTable")
	for tlx: float in [-0.50, 0.50]:
		for tlz: float in [-0.36, 0.36]:
			InteriorVisualUtils.add_box(_room_root, tea_pos + Vector3(tlx, 0.36, tlz), Vector3(0.06, 0.72, 0.06), m_wood, false, false)
	# Ceramic teapot, thermos & 3 teacups
	InteriorVisualUtils.add_cyl(_room_root, tea_pos + Vector3(-0.24, 0.90, -0.10), 0.072, 0.078, 0.30, m_red, false, false, 10)
	InteriorVisualUtils.add_cyl(_room_root, tea_pos + Vector3( 0.08, 0.82,  0.02), 0.068, 0.082, 0.13, m_ceramic, false, false, 12)
	InteriorVisualUtils.add_cyl(_room_root, tea_pos + Vector3( 0.08, 0.90,  0.02), 0.032, 0.042, 0.03, m_ceramic, false, false, 10)
	for cup_off: Vector3 in [Vector3(0.28, 0.79, -0.14), Vector3(0.26, 0.79, 0.16), Vector3(-0.14, 0.79, 0.22)]:
		InteriorVisualUtils.add_cyl(_room_root, tea_pos + cup_off, 0.034, 0.028, 0.07, m_ceramic, false, false, 8)

	# 2 Wooden Tea Chairs flanking the tea table — EXACT seat top Y = 0.48m!
	_build_wooden_chair(_room_root, Vector3(-5.55, 0.0, 3.10), -PI * 0.5, 0.48, m_wood)
	_build_wooden_chair(_room_root, Vector3(-3.65, 0.0, 3.10),  PI * 0.5, 0.48, m_wood)
	_register_slot("uav_tea_1", "drink_tea", Vector3(-5.55, 0.0, 3.10), -PI * 0.5, 0.48)
	_register_slot("uav_tea_2", "drink_tea", Vector3(-3.65, 0.0, 3.10),  PI * 0.5, 0.48)
	_register_interactable("uav_barracks_tea", "[E] Uống Trà Trò Chuyện Cùng Tiểu Đoàn UAV", tea_pos + Vector3(0.0, 0.95, 0.0), 2.5)

	# 8. STUDY / READING DESK WITH UAV TECHNICAL MANUALS & CHAIR (South-East, seat_height = 0.47!)
	var desk_pos := Vector3(4.90, 0.0, 3.85)
	InteriorVisualUtils.add_box(_room_root, desk_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.64, 0.07, 0.86), m_wood, true, false, "UAVStudyDesk")
	InteriorVisualUtils.add_box(_room_root, desk_pos + Vector3(-0.72, 0.37, 0.0), Vector3(0.10, 0.74, 0.76), m_wood, true, false)
	InteriorVisualUtils.add_box(_room_root, desk_pos + Vector3( 0.72, 0.37, 0.0), Vector3(0.10, 0.74, 0.76), m_wood, true, false)
	# Open notebook, stacked UAV flight manuals & warm study lamp
	InteriorVisualUtils.add_box(_room_root, desk_pos + Vector3(-0.10, 0.79, -0.05), Vector3(0.36, 0.03, 0.28), m_white, false, false)
	InteriorVisualUtils.add_box(_room_root, desk_pos + Vector3(-0.52, 0.81,  0.10), Vector3(0.26, 0.07, 0.34), m_book_blue, false, false)
	InteriorVisualUtils.add_box(_room_root, desk_pos + Vector3(-0.50, 0.87,  0.08), Vector3(0.24, 0.05, 0.30), m_red, false, false)
	InteriorVisualUtils.add_cyl(_room_root, desk_pos + Vector3( 0.56, 0.92,  0.16), 0.04, 0.08, 0.28, m_olive_steel, false, false, 10)
	InteriorVisualUtils.add_cyl(_room_root, desk_pos + Vector3( 0.56, 1.09,  0.16), 0.09, 0.15, 0.14, m_led, false, false, 12)
	# Study chair at (4.90, 0.0, 2.98) facing South (PI) toward desk — EXACT seat top Y = 0.47m!
	_build_wooden_chair(_room_root, Vector3(4.90, 0.0, 2.98), PI, 0.47, m_wood)
	_register_slot("uav_desk_study", "read_book", Vector3(4.90, 0.0, 2.98), PI, 0.47)

	# 9. FRAMED "BẢNG THI ĐUA TIỂU ĐOÀN UAV" & NATIONAL FLAG (East Wall, x = +7.88)
	var ex := hw - 0.08
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(ex + 0.02, 2.92, -0.35),
		-PI * 0.5,
		Vector2(1.26, 0.84),
		"vn_flag.png",
		m_gold,
		0.05
	)
	InteriorVisualUtils.add_box(_room_root, Vector3(ex, 1.76, -0.35), Vector3(0.08, 1.48, 2.68), m_red, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(ex - 0.04, 1.76, -0.35), Vector3(0.04, 1.30, 2.50), m_board_green, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(ex - 0.06, 2.26, -0.35), Vector3(0.03, 0.24, 2.38), m_red, false, false)
	for ri in range(4):
		InteriorVisualUtils.add_box(_room_root, Vector3(ex - 0.065, 1.96 - float(ri) * 0.22, -0.35), Vector3(0.02, 0.028, 2.24), m_white, false, false)

	var board_lbl := Label3D.new()
	board_lbl.name = "UAVEmulationBoardTitle"
	board_lbl.position = Vector3(ex - 0.085, 2.26, -0.35)
	board_lbl.rotation.y = -PI * 0.5
	board_lbl.text = "BẢNG THI ĐUA TIỂU ĐOÀN UAV"
	board_lbl.font_size = 24
	board_lbl.pixel_size = 0.0024
	board_lbl.modulate = Color(1.0, 0.94, 0.42)
	board_lbl.outline_size = 5
	board_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(board_lbl)

	var board_body := Label3D.new()
	board_body.position = Vector3(ex - 0.085, 1.66, -0.35)
	board_body.rotation.y = -PI * 0.5
	board_body.text = "• QUYẾT THẮNG: 420 GIỜ BAY AN TOÀN 100%\n• NỘI VỤ CHÍNH QUY · KỶ LUẬT NGHIÊM MINH\n• SẴN SÀNG TRINH SÁT BIỂN ĐẢO 24/7"
	board_body.font_size = 18
	board_body.pixel_size = 0.0022
	board_body.modulate = Color(0.95, 0.99, 0.96)
	board_body.outline_size = 4
	board_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(board_body)

	_register_slot("uav_board_inspect", "patrol_talk", Vector3(6.45, 0.0, -0.35), -PI * 0.5, 0.0)
	_register_interactable("uav_emulation_board", "[E] Xem Bảng Thi Đua Tiểu Đoàn UAV", Vector3(7.05, 1.35, -0.35), 2.7)

	# 10. SUNLIT COASTAL WINDOWS WITH CURTAINS & POTTED TROPICAL PLANTS
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(-hw, 1.98, -0.35), PI * 0.5, 2.35, 1.44, Color(0.86, 0.93, 0.88), 0, true, true, true)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(-4.60, 2.02, hd), PI, 2.05, 1.36, Color(0.95, 0.94, 0.86), 1, true, true, true)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3( 4.90, 2.02, hd), PI, 2.05, 1.36, Color(0.95, 0.94, 0.86), 0, true, true, true)
	# High ventilated windows above the 4 North bunk beds
	for wx: float in [-3.70, 3.70]:
		InteriorVisualUtils.add_scenic_window(_room_root, Vector3(wx, 2.78, -hd), 0.0, 2.15, 0.90, Color(0.88, 0.92, 0.86), 1, true, false, true)

	# Lush Potted Greenery flanking South Door & Lounge
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-1.95, 0.0, hd - 0.78), 0.88)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 1.95, 0.0, hd - 0.78), 0.88)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-hw + 0.85, 0.0, hd - 0.95), 0.82)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( hw - 0.85, 0.0, 2.05), 0.82)


func _build_wooden_chair(parent: Node3D, pos: Vector3, rot_y: float, seat_h: float, mat: Material) -> void:
	# Chair facing local -Z (matching HumanoidRigHelper forward -Z when NPC sits at rot_y!)
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = rot_y
	parent.add_child(ch)
	var seat_thick := 0.06
	var seat_center_y := seat_h - seat_thick * 0.5
	var leg_h := seat_h - seat_thick
	InteriorVisualUtils.add_box(ch, Vector3(0.0, seat_center_y, 0.0), Vector3(0.46, seat_thick, 0.46), mat, true, false)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			InteriorVisualUtils.add_box(ch, Vector3(lx, leg_h * 0.5, lz), Vector3(0.048, leg_h, 0.048), mat, false, false)
	# Backrest on local +Z (behind seated NPC's back!)
	InteriorVisualUtils.add_box(ch, Vector3(-0.19, seat_h + 0.24, 0.20), Vector3(0.048, 0.48, 0.048), mat, false, false)
	InteriorVisualUtils.add_box(ch, Vector3( 0.19, seat_h + 0.24, 0.20), Vector3(0.048, 0.48, 0.048), mat, false, false)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, seat_h + 0.34, 0.20), Vector3(0.42, 0.22, 0.045), mat, false, false)
