extends Node3D
class_name S400OpsInterior

## V6.0.4 Wave 2 - 55K6E S-400 Air Defense Command Post ("Dai Chi Huy Phong Khong S-400")
## Supports both NW and NE Air Defense Bunkers via configure_variant(building_id):
##   - "s400_ops_nw" -> Site "s400_nw" (S400_Site_NW at (-221, 2.46, -280), TEL_1/2 midpoint (-231.25, -282.0))
##   - "s400_ops_ne" -> Site "s400_ne" (S400_Site_NE at ( 221, 2.46, -278), TEL_1/2 midpoint ( 231.25, -280.0))
## Architecture & Metal iOS 60 FPS Guardrails:
## - Reinforced 55K6E Air Defense Command Post 13.5m x 9.5m x 3.6m (walkable floor + wall colliders,
##   360-deg green airspace tactical displays, 2 91N6E / 92N6E radar consoles, server/comms cabinets)
## - Visual Layer 1/2 Live-Feed isolation: ZERO WorldEnvironment node (exposes get_camera_environment()),
##   2 soft unshadowed interior fill lights strictly on Visual Layer 2 (light_cull_mask = 2), 0 LightmapGI
## - Live Layer-1 SubViewport (384x240 @ 8 Hz, MSAA_DISABLED, positional_shadow_atlas_size = 0, cull_mask = 1)
##   wall screen automatically aimed at S400_Site_NW or S400_Site_NE launchers
## - Lightweight CPU ImageTexture 360-deg Airspace Radar (384x240 RGBA8 = 0.35 MB, 0 2D SubViewport RT VRAM)
## - Full resource/ViewportTexture cleanup in _exit_tree() -> 0 ObjectDB leaks!

const ROOM_W: float = 13.5
const ROOM_D: float = 9.5
const ROOM_H: float = 3.60
const WALL_T: float = 0.38

const LIVE_FEED_SIZE := Vector2i(384, 240)
const RADAR_W: int = 384
const RADAR_H: int = 240
const LIVE_FEED_INTERVAL: float = 0.125 # 8 Hz Metal mobile throttle
const RADAR_INTERVAL: float = 0.125 # 8 Hz CPU 360-deg green airspace sweep

## Verified unobstructed apron camera coordinates per S-400 site (clear of bunkers, berms & camo canopies!)
const VARIANT_CONFIG: Dictionary = {
	"s400_ops_nw": {
		"name": "Đài Chỉ Huy Phòng Không S-400 (Tây Bắc)",
		"site_id": "s400_nw",
		"sector_ascii": "TAY BAC",
		"site_center_xz": Vector2(-221.0, -280.0),
		"cam_pos": Vector3(-227.5, 8.9, -264.5),
		"cam_target": Vector3(-231.25, 6.8, -282.0),
	},
	"s400_ops_ne": {
		"name": "Đài Chỉ Huy Phòng Không S-400 (Đông Bắc)",
		"site_id": "s400_ne",
		"sector_ascii": "DONG BAC",
		"site_center_xz": Vector2(221.0, -278.0),
		"cam_pos": Vector3(227.5, 8.9, -262.5),
		"cam_target": Vector3(231.25, 6.8, -280.0),
	},
}

@export var default_variant: String = "s400_ops_nw"

var _building_id: String = ""
var _built_variant_id: String = ""
var _building_name: String = "Đài Chỉ Huy Phòng Không S-400 (Tây Bắc)"
var _site_id: String = "s400_nw"
var _sector_ascii: String = "TAY BAC"
var _live_cam_pos: Vector3 = Vector3(-227.5, 8.9, -264.5)
var _live_cam_target: Vector3 = Vector3(-231.25, 6.8, -282.0)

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
var _plotting_sweep_arm: Node3D = null

## Live Layer-1 S-400 TEL Wall Feed SubViewport (384x240 @ 8 Hz, cull_mask = 1)
var _live_vp: SubViewport = null
var _live_cam: Camera3D = null
var _live_feed_accum: float = 0.0
var _live_feed_init_frames: int = 0
var _live_feed_paused: bool = false
var _wall_header_label: Label3D = null
var _wall_footer_label: Label3D = null
var _wall_status_dot_mat: StandardMaterial3D = null

## Lightweight CPU 360-deg Green Airspace Radar ImageTexture (384x240 RGBA8 = 0.35 MB, 0 SubViewport RT!)
var _radar_bg: Image = null
var _radar_img: Image = null
var _radar_tex: ImageTexture = null
var _radar_mat: StandardMaterial3D = null
var _site_center_xz: Vector2 = Vector2(-221.0, -280.0)
var _radar_accum: float = 0.0
var _anim_time: float = 0.0
var _friendlies_xz: Array[Vector2] = []
var _c4isr_air_tracks: Array = []

const FONT_5X7: Dictionary = {
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"J": [0x07, 0x02, 0x02, 0x02, 0x12, 0x12, 0x0C],
	"K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
	"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
	"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
	"N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
	"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
	"Q": [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
	"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
	"S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
	"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
	"W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
	"X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
	"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
	"Z": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
	"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
	"3": [0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
	"4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
	"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
	"6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
	"7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
	"8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
	":": [0x00, 0x04, 0x04, 0x00, 0x04, 0x04, 0x00],
	".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
	"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"<": [0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
}


static func _put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < RADAR_W and y < RADAR_H:
		img.set_pixel(x, y, col)


static func _blend_px(img: Image, x: int, y: int, col: Color, a: float) -> void:
	if x >= 0 and y >= 0 and x < RADAR_W and y < RADAR_H:
		var dst := img.get_pixel(x, y)
		img.set_pixel(x, y, dst.lerp(col, a))


static func _draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color, thick: int = 1) -> void:
	img.fill_rect(Rect2i(x, y, w, thick), col)
	img.fill_rect(Rect2i(x, y + h - thick, w, thick), col)
	img.fill_rect(Rect2i(x, y, thick, h), col)
	img.fill_rect(Rect2i(x + w - thick, y, thick, h), col)


static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, alpha: float = 1.0) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var cx := x0
	var cy := y0
	while true:
		if alpha >= 0.99:
			_put_px(img, cx, cy, col)
		else:
			_blend_px(img, cx, cy, col, alpha)
		if cx == x1 and cy == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy


static func _draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color, alpha: float = 1.0) -> void:
	if r <= 0:
		return
	var x := r
	var y := 0
	var err := 1 - x
	while x >= y:
		if alpha >= 0.99:
			_put_px(img, cx + x, cy + y, col)
			_put_px(img, cx + y, cy + x, col)
			_put_px(img, cx - y, cy + x, col)
			_put_px(img, cx - x, cy + y, col)
			_put_px(img, cx - x, cy - y, col)
			_put_px(img, cx - y, cy - x, col)
			_put_px(img, cx + y, cy - x, col)
			_put_px(img, cx + x, cy - y, col)
		else:
			_blend_px(img, cx + x, cy + y, col, alpha)
			_blend_px(img, cx + y, cy + x, col, alpha)
			_blend_px(img, cx - y, cy + x, col, alpha)
			_blend_px(img, cx - x, cy + y, col, alpha)
			_blend_px(img, cx - x, cy - y, col, alpha)
			_blend_px(img, cx - y, cy - x, col, alpha)
			_blend_px(img, cx + y, cy - x, col, alpha)
			_blend_px(img, cx + x, cy - y, col, alpha)
		y += 1
		if err < 0:
			err += 2 * y + 1
		else:
			x -= 1
			err += 2 * (y - x + 1)


static func _draw_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_put_px(img, cx + dx, cy + dy, col)


static func _draw_diamond(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var span := r - absi(dy)
		for dx in range(-span, span + 1):
			_put_px(img, cx + dx, cy + dy, col)


static func _draw_text(img: Image, text: String, x0: int, y0: int, col: Color) -> void:
	var cx := x0
	var up := text.to_upper()
	for i in range(up.length()):
		var ch := up.substr(i, 1)
		if ch == " ":
			cx += 4
			continue
		var rows_v: Variant = FONT_5X7.get(ch, null)
		if rows_v is Array:
			var rows := rows_v as Array
			for r in range(7):
				var bits := int(rows[r])
				if bits == 0:
					continue
				for c in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_put_px(img, cx + c, y0 + r, col)
		cx += 6


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR CONTRACT
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _building_id.is_empty():
		_building_id = _normalize_variant_id(default_variant)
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
	_friendlies_xz.clear()
	_c4isr_air_tracks.clear()
	_camera_env = null
	_plotting_sweep_arm = null
	_spawn_point = null
	_live_vp = null
	_live_cam = null
	_radar_bg = null
	_radar_img = null
	_radar_tex = null
	_radar_mat = null
	_wall_header_label = null
	_wall_footer_label = null
	_wall_status_dot_mat = null
	_marine_base_cache = null
	_defense_sim_cache = null
	_c4isr_net_cache = null
	_game_state = null


func _process(delta: float) -> void:
	_anim_time += delta

	if _plotting_sweep_arm != null and is_instance_valid(_plotting_sweep_arm):
		_plotting_sweep_arm.rotation.y = fposmod(_plotting_sweep_arm.rotation.y + delta * 1.55, TAU)

	for li: int in range(_led_mats.size()):
		var lmat := _led_mats[li]
		if lmat != null:
			var wave := 0.5 + 0.5 * sin(_anim_time * (2.6 + float(li) * 0.7) + float(li) * 1.4)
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
	if _building_id.is_empty():
		return _normalize_variant_id(default_variant)
	return _building_id


func get_building_name() -> String:
	return _building_name


func get_site_id() -> String:
	return _site_id


func configure_room(building_id: String) -> void:
	configure_variant(building_id)


func configure_variant(building_id: String) -> void:
	var norm := _normalize_variant_id(building_id)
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
		"open_s400_console":
			res["modal"] = "s400_fire_control"
			res["toast"] = ""
		"exit_to_island":
			res["toast"] = "Rời %s, trở lại trận địa phòng không." % _building_name
			res["portal_target"] = "exit_to_island"
		_:
			res["toast"] = "Đã kiểm tra đài tác chiến %s." % _building_name
	return res


# ==============================================================================
# VARIANT DISPATCH & CLEAN REBUILD
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if VARIANT_CONFIG.has(lower):
		return lower
	return "s400_ops_nw"


func _detach_viewport_resources() -> void:
	if _live_vp != null and is_instance_valid(_live_vp):
		_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for mat in _screen_mats:
		if mat != null:
			mat.albedo_texture = null
			mat.emission_texture = null
	_screen_mats.clear()
	if _radar_mat != null:
		_radar_mat.albedo_texture = null
		_radar_mat.emission_texture = null
	for mi in _screen_meshes:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			if mi.mesh is PrimitiveMesh:
				(mi.mesh as PrimitiveMesh).material = null
			mi.mesh = null
	_screen_meshes.clear()


func _clear_previous_room() -> void:
	_live_feed_paused = false
	_detach_viewport_resources()
	_activity_slots.clear()
	_interactables.clear()
	_led_mats.clear()
	_friendlies_xz.clear()
	_c4isr_air_tracks.clear()
	_spawn_point = null
	_plotting_sweep_arm = null
	_camera_env = null
	_live_vp = null
	_live_cam = null
	_radar_bg = null
	_radar_img = null
	_radar_tex = null
	_radar_mat = null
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
	_building_id = _normalize_variant_id(_building_id if not _building_id.is_empty() else default_variant)
	_built_variant_id = _building_id

	var cfg: Dictionary = VARIANT_CONFIG[_building_id] as Dictionary
	_building_name = str(cfg["name"])
	_site_id = str(cfg["site_id"])
	_sector_ascii = str(cfg["sector_ascii"])
	_live_cam_pos = cfg["cam_pos"] as Vector3
	_live_cam_target = cfg["cam_target"] as Vector3

	_room_root = Node3D.new()
	_room_root.name = "RoomRoot_" + _building_id
	add_child(_room_root)

	_build_s400_command_post(cfg)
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
# 55K6E AIR DEFENSE COMMAND POST (13.5m x 9.5m x 3.6m)
# ==============================================================================
func _build_s400_command_post(cfg: Dictionary) -> void:
	var hw := ROOM_W * 0.5 # 6.75
	var hd := ROOM_D * 0.5 # 4.75
	var rh := ROOM_H       # 3.60
	var wt := WALL_T

	# 1. Clean Interior Camera3D Environment (ZERO WorldEnvironment node so Layer 1 sky/ocean stays live!)
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_COLOR
	cam_env.background_color = Color(0.13, 0.21, 0.18)
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.86, 0.96, 0.92)
	cam_env.ambient_light_energy = 0.56
	cam_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam_env.tonemap_exposure = 1.05
	cam_env.tonemap_white = 6.0
	cam_env.glow_enabled = false
	_camera_env = cam_env

	# 2. Strictly 2 Soft Unshadowed Interior Fill Lights on Visual Layer 2 (NEVER illuminate Layer 1!)
	var l_north := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(0.0, 3.15, -1.90), Color(0.91, 1.0, 0.95), 1.18, 14.0, 1.06)
	var l_south := InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(0.0, 3.15,  1.95), Color(0.98, 0.99, 0.95), 1.12, 14.0, 1.06)
	for fl: OmniLight3D in [l_north, l_south]:
		fl.light_cull_mask = 2
		fl.shadow_enabled = false

	# 3. Shared Matte PBR 55K6E Air Defense Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.38, 0.45, 0.44), Vector3(0.55, 0.55, 0.55), 0.38, 0.56, 0.14)
	var m_wall := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.54, 0.61, 0.58), Vector3(0.38, 0.38, 0.38), 0.34, 0.74, 0.14)
	var m_dado := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.26, 0.39, 0.33), Vector3(0.46, 0.46, 0.46), 0.48, 0.58, 0.24)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.42, 0.48, 0.46), Vector3(0.35, 0.35, 0.35), 0.26, 0.82, 0.08)
	var m_rib := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.36, 0.46, 0.44), Vector3(0.50, 0.50, 0.50), 0.52, 0.52, 0.32)
	var m_console := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.24, 0.34, 0.30), Vector3(0.56, 0.56, 0.56), 0.48, 0.50, 0.28)
	var m_chair := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.19, 0.23, 0.24), Vector3(1.1, 1.1, 1.1), 0.16, 0.54, 0.05)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_led_cool := InteriorVisualUtils.make_emissive_mat(Color(0.95, 1.0, 0.97), Color(0.90, 0.99, 0.94), 2.1)
	var m_green := InteriorVisualUtils.make_emissive_mat(Color(0.18, 1.0, 0.50), Color(0.14, 1.0, 0.46), 2.15)
	var m_cyan := InteriorVisualUtils.make_emissive_mat(Color(0.22, 0.94, 0.92), Color(0.16, 0.90, 0.88), 1.90)
	var m_amber := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.78, 0.22), Color(1.0, 0.72, 0.14), 1.95)

	# 4. Sealed 55K6E Command Bunker Shell + Structural Ribs & Emerald Trim
	var shell := Node3D.new()
	shell.name = "S400CommandPostShell"
	_room_root.add_child(shell)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), m_floor, true, false, "Floor")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), m_ceil, true, false, "Ceiling")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, rh, wt), m_wall, true, false, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, rh * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, rh, wt), m_wall, true, false, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, ROOM_D + wt * 2.0), m_wall, true, false, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, rh * 0.5, 0.0), Vector3(wt, rh, ROOM_D + wt * 2.0), m_wall, true, false, "WallEast")

	# Lower olive-emerald armored dado & glowing green airspace accent trim
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.58, -hd + 0.03), Vector3(ROOM_W, 1.16, 0.06), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.58,  hd - 0.03), Vector3(ROOM_W, 1.16, 0.06), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.03, 0.58, 0.0), Vector3(0.06, 1.16, ROOM_D), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.03, 0.58, 0.0), Vector3(0.06, 1.16, ROOM_D), m_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.18, -hd + 0.04), Vector3(ROOM_W - 0.2, 0.035, 0.03), m_green, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.18,  hd - 0.04), Vector3(ROOM_W - 0.2, 0.035, 0.03), m_green, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.04, 1.18, 0.0), Vector3(0.03, 0.035, ROOM_D - 0.2), m_green, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.04, 1.18, 0.0), Vector3(0.03, 0.035, ROOM_D - 0.2), m_green, false, false)

	# 5 Reinforced 55K6E Bunker Ribs + Overhead Cable Conduits + Recessed Ceiling LED Strips
	for rz: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.14, rh * 0.5, rz), Vector3(0.24, rh, 0.22), m_rib, false, false)
		InteriorVisualUtils.add_box(shell, Vector3( hw - 0.14, rh * 0.5, rz), Vector3(0.24, rh, 0.22), m_rib, false, false)
		InteriorVisualUtils.add_box(shell, Vector3(0.0, rh - 0.14, rz), Vector3(ROOM_W - 0.10, 0.24, 0.22), m_rib, false, false)
	for cx: float in [-3.4, 3.4]:
		InteriorVisualUtils.add_box(shell, Vector3(cx, rh - 0.30, 0.0), Vector3(0.36, 0.10, ROOM_D - 0.4), m_rib, false, false)
	for lx: float in [-3.3, 0.0, 3.3]:
		for lz: float in [-1.0, 2.8]:
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.04, lz), Vector3(1.90, 0.05, 0.34), m_rib, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(lx, rh - 0.07, lz), Vector3(1.76, 0.028, 0.22), m_led_cool, false, false)

	# Glowing green floor command aisle strips
	InteriorVisualUtils.add_box(shell, Vector3(-1.45, 0.006, 0.25), Vector3(0.045, 0.01, 7.6), m_green, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.45, 0.006, 0.25), Vector3(0.045, 0.01, 7.6), m_green, false, false)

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
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 1.26, 0.0), Vector3(2.15, 2.52, 0.20), m_rib, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 1.18, -0.07), Vector3(1.62, 2.26, 0.10), m_console, false, false)
	InteriorVisualUtils.add_cyl(exit_door, Vector3(0.42, 1.14, -0.15), 0.18, 0.18, 0.05, m_rib, false, false, 12)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 2.58, -0.08), Vector3(0.96, 0.10, 0.06), m_green, false, false)
	InteriorVisualUtils.add_box(exit_door, Vector3(0.0, 0.03, -0.18), Vector3(1.86, 0.05, 0.24), m_amber, false, false)
	_register_interactable("exit_to_island", "[E] Rời Đài Chỉ Huy Phòng Không S-400", Vector3(0.0, 1.15, 4.10), 2.65)

	# 6. Live Layer-1 S-400 Launcher Wall Screen (384x240 @ 8 Hz) + 360-Deg Green Airspace Wall Display (10 Hz)
	_build_live_wall_and_airspace_display(hd, cfg, m_rib, m_console, m_green, m_cyan)

	# 7. Two 91N6E / 92N6E Radar & Engagement Consoles + Central 55K6E Fire-Control Podium
	_build_91n6e_92n6e_consoles(m_console, m_rib, m_chair, m_dark, m_green, m_cyan, m_amber, m_red)

	# 8. Central 360-Deg Airspace Plotting Pedestal (x=0, z=0.80)
	_build_airspace_plotting_pedestal(m_console, m_rib, m_green, m_cyan, m_amber)

	# 9. 55K6E Automated Server / Comms Cabinets & Secondary Airspace Displays
	_build_comms_cabinets_and_boards(hw, hd, m_console, m_rib, m_gold, m_green, m_cyan, m_amber, m_red)


func _build_live_wall_and_airspace_display(
	hd: float,
	cfg: Dictionary,
	m_rib: Material,
	m_console: Material,
	m_green: Material,
	m_cyan: Material
) -> void:
	# A. Layer-1 Live S-400 Launcher SubViewport (strictly 384x240, MSAA_DISABLED, shadow_atlas=0, cull_mask=1)
	var vp := SubViewport.new()
	vp.name = "S400LiveFeedViewport"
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
	cam.name = "S400LiveFeedCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (real outdoor S-400 TELs, 91N6E/92N6E radars, sky, missiles!)
	cam.fov = 54.0
	cam.near = 0.5
	cam.far = 900.0
	cam.current = true
	vp.add_child(cam)
	_live_cam = cam

	# B. Lightweight CPU 360-Deg Green Airspace Radar Display (384x240 RGBA8 = 0.35 MB, 0 SubViewport RT!)
	_site_center_xz = cfg["site_center_xz"] as Vector2
	_radar_bg = _build_radar_bg_image()
	_radar_img = _radar_bg.duplicate() as Image
	_radar_tex = ImageTexture.create_from_image(_radar_img)

	var wall_z := -hd + 0.16

	# Left-Center Giant Live S-400 Launcher Wall Screen (3.40m x 2.04m)
	var scr_w := 3.40
	var scr_h := 2.04
	var live_root := Node3D.new()
	live_root.name = "S400LiveFeedScreen"
	live_root.position = Vector3(-1.68, 2.08, wall_z)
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
	scr_mi.name = "S400LiveScreenMesh"
	scr_mi.set_meta("no_batch", true)
	scr_mi.mesh = qm
	scr_mi.position = Vector3(0.0, 0.0, 0.022)
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(scr_mi)
	_screen_meshes.append(scr_mi)

	# Emerald HUD corner brackets
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx := sx * (scr_w * 0.5 - 0.14)
			var cy := sy * (scr_h * 0.5 - 0.11)
			InteriorVisualUtils.add_box(live_root, Vector3(cx, cy + sy * 0.05, 0.032), Vector3(0.22, 0.020, 0.006), m_green, false, false)
			InteriorVisualUtils.add_box(live_root, Vector3(cx + sx * 0.10, cy - sy * 0.03, 0.032), Vector3(0.020, 0.19, 0.006), m_green, false, false)

	_wall_status_dot_mat = InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.48), Color(0.16, 1.0, 0.44), 2.6)
	InteriorVisualUtils.add_box(live_root, Vector3(-scr_w * 0.5 + 0.08, scr_h * 0.5 + 0.09, 0.062), Vector3(0.09, 0.055, 0.02), _wall_status_dot_mat, false, false)

	var hdr := Label3D.new()
	hdr.name = "S400FeedHeader"
	hdr.position = Vector3(0.08, scr_h * 0.5 + 0.09, 0.068)
	hdr.text = "LIVE TEL S-400 %s · 5P85TE2 TEL-1/2" % _sector_ascii
	hdr.font_size = 21
	hdr.pixel_size = 0.0026
	hdr.outline_size = 5
	hdr.modulate = Color(0.32, 1.0, 0.58)
	hdr.outline_modulate = Color(0.02, 0.08, 0.05)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(hdr)
	_wall_header_label = hdr

	var ftr := Label3D.new()
	ftr.name = "S400FeedFooter"
	ftr.position = Vector3(0.0, -scr_h * 0.5 - 0.09, 0.068)
	ftr.text = "GOC NANG: 0 DEG · DAN 48N6E3: 8/8 · IFF AN TOAN"
	ftr.font_size = 18
	ftr.pixel_size = 0.0023
	ftr.outline_size = 4
	ftr.modulate = Color(0.84, 0.99, 0.90)
	ftr.outline_modulate = Color(0.02, 0.07, 0.05)
	ftr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(ftr)
	_wall_footer_label = ftr

	# Right-Center 360-Deg Green Airspace Tactical Display (3.00m x 1.94m)
	var rw_scr := 3.00
	var rh_scr := 1.94
	var rad_root := Node3D.new()
	rad_root.name = "S400AirspaceWallScreen"
	rad_root.position = Vector3(2.22, 2.08, wall_z)
	_room_root.add_child(rad_root)

	InteriorVisualUtils.add_box(rad_root, Vector3(0.0, 0.0, -0.05), Vector3(rw_scr + 0.24, rh_scr + 0.28, 0.10), m_console, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0,  rh_scr * 0.5 + 0.08, 0.02), Vector3(rw_scr + 0.24, 0.11, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0, -rh_scr * 0.5 - 0.08, 0.02), Vector3(rw_scr + 0.24, 0.11, 0.07), m_rib, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0,  rh_scr * 0.5 + 0.08, 0.062), Vector3(rw_scr * 0.74, 0.03, 0.015), m_cyan, false, false)

	var rad_mat := StandardMaterial3D.new()
	rad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rad_mat.albedo_color = Color(1.0, 1.0, 1.0)
	rad_mat.albedo_texture = _radar_tex
	rad_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_radar_mat = rad_mat
	_screen_mats.append(rad_mat)

	var rqm := QuadMesh.new()
	rqm.size = Vector2(rw_scr, rh_scr)
	rqm.material = rad_mat
	var rad_mi := MeshInstance3D.new()
	rad_mi.name = "S400AirspaceWallMesh"
	rad_mi.set_meta("no_batch", true)
	rad_mi.mesh = rqm
	rad_mi.position = Vector3(0.0, 0.0, 0.022)
	rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad_root.add_child(rad_mi)
	_screen_meshes.append(rad_mi)


func _build_91n6e_92n6e_consoles(
	m_console: Material,
	m_rib: Material,
	m_chair: Material,
	m_dark: Material,
	m_green: Material,
	m_cyan: Material,
	m_amber: Material,
	m_red: Material
) -> void:
	# Central 55K6E Fire-Control Command Podium facing both wall displays
	var podium := Node3D.new()
	podium.name = "S400Master55K6EPodium"
	podium.position = Vector3(0.0, 0.0, -2.85)
	_room_root.add_child(podium)
	InteriorVisualUtils.add_box(podium, Vector3(0.0, 0.48, 0.0), Vector3(1.28, 0.96, 0.56), m_console, true, false)
	var deck := InteriorVisualUtils.add_box(podium, Vector3(0.0, 1.00, 0.04), Vector3(1.34, 0.06, 0.62), m_rib, false, false)
	deck.rotation.x = 0.22
	InteriorVisualUtils.add_box(podium, Vector3(-0.18, 1.05, 0.05), Vector3(0.66, 0.03, 0.24), m_dark, false, false)
	InteriorVisualUtils.add_box(podium, Vector3( 0.38, 1.06, 0.04), Vector3(0.16, 0.05, 0.14), m_red, false, false)
	InteriorVisualUtils.add_box(podium, Vector3(-0.48, 1.05, -0.10), Vector3(0.20, 0.03, 0.07), m_green, false, false)
	InteriorVisualUtils.add_box(podium, Vector3( 0.02, 1.05, -0.10), Vector3(0.32, 0.03, 0.07), m_cyan, false, false)

	_register_interactable("open_s400_console", "[E] Mở Đài Chỉ Huy Phòng Không S-400", Vector3(0.0, 1.10, -2.25), 3.25)

	# 2 Dedicated Radar Consoles: Left = 91N6E Big Bird Surveillance, Right = 92N6E Grave Stone Engagement
	var defs: Array[Array] = [
		["s400_console_91n6e", "RadarConsole_91N6E", Vector3(-2.72, 0.0, -2.35),  0.26],
		["s400_console_92n6e", "RadarConsole_92N6E", Vector3( 2.72, 0.0, -2.35), -0.26],
	]

	var m_scr_aux := InteriorVisualUtils.make_emissive_mat(Color(0.03, 0.22, 0.13), Color(0.12, 0.86, 0.44), 1.32)

	for ci: int in range(defs.size()):
		var slot_name: String = defs[ci][0]
		var node_name: String = defs[ci][1]
		var cpos: Vector3 = defs[ci][2]
		var cyaw: float = defs[ci][3]

		var con := Node3D.new()
		con.name = node_name
		con.position = cpos
		con.rotation.y = cyaw
		_room_root.add_child(con)

		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.42, 0.0), Vector3(2.16, 0.84, 0.94), m_console, true, false)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.86, 0.08), Vector3(2.22, 0.06, 1.04), m_rib, false, false)

		# Dual 91N6E / 92N6E Tactical Monitors (one shared CPU airspace radar material + one engagement HUD)
		for side: float in [-1.0, 1.0]:
			var mp := Node3D.new()
			mp.position = Vector3(side * 0.51, 1.24, -0.20)
			mp.rotation.y = -side * 0.14
			con.add_child(mp)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, -0.25, -0.05), Vector3(0.09, 0.26, 0.09), m_dark, false, false)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.0), Vector3(0.90, 0.54, 0.06), m_dark, false, false)
			if side < 0.0 and _radar_mat != null:
				var cqm := QuadMesh.new()
				cqm.size = Vector2(0.82, 0.46)
				cqm.material = _radar_mat
				var cmi := MeshInstance3D.new()
				cmi.set_meta("no_batch", true)
				cmi.mesh = cqm
				cmi.position = Vector3(0.0, 0.0, 0.036)
				cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mp.add_child(cmi)
				_screen_meshes.append(cmi)
			else:
				InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.036), Vector3(0.82, 0.46, 0.014), m_scr_aux, false, false)
				InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.18, 0.044), Vector3(0.74, 0.04, 0.008), m_cyan if ci == 0 else m_green, false, false)

		# Keyboard, 92N6E Tracking Stick, Gain Levers & Red Launch Guard
		var kb := InteriorVisualUtils.add_box(con, Vector3(-0.10, 0.91, 0.24), Vector3(0.76, 0.035, 0.24), m_dark, false, false)
		kb.rotation.x = 0.14
		InteriorVisualUtils.add_cyl(con, Vector3(0.56, 0.91, 0.24), 0.08, 0.10, 0.05, m_dark, false, false, 10)
		InteriorVisualUtils.add_cyl(con, Vector3(0.56, 1.03, 0.24), 0.022, 0.028, 0.18, m_rib, false, false, 8)
		InteriorVisualUtils.add_box(con, Vector3(0.56, 1.13, 0.23), Vector3(0.055, 0.060, 0.055), m_red if ci == 1 else m_green, false, false)
		InteriorVisualUtils.add_box(con, Vector3(-0.68, 0.91, 0.22), Vector3(0.20, 0.05, 0.18), m_dark, false, false)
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


func _build_airspace_plotting_pedestal(
	m_console: Material,
	m_rib: Material,
	m_green: Material,
	m_cyan: Material,
	m_amber: Material
) -> void:
	var plot := Node3D.new()
	plot.name = "AirspacePlottingPedestal"
	plot.position = Vector3(0.0, 0.0, 0.80)
	_room_root.add_child(plot)

	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 0.44, 0.0), 0.64, 0.72, 0.88, m_console, true, false, 12)
	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 0.91, 0.0), 0.88, 0.84, 0.08, m_rib, true, false, 16)

	var m_air := StandardMaterial3D.new()
	m_air.albedo_color = Color(0.08, 0.36, 0.22)
	m_air.roughness = 0.22
	m_air.emission_enabled = true
	m_air.emission = Color(0.10, 0.66, 0.38)
	m_air.emission_energy_multiplier = 1.05
	var air_tex := WorldBuilderUtils.load_tex("interiors/military/art_airspace_status.png")
	if air_tex != null:
		m_air.albedo_texture = air_tex
		m_air.emission_texture = air_tex
		m_air.albedo_color = Color(0.86, 1.0, 0.92)
	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 0.955, 0.0), 0.78, 0.78, 0.02, m_air, false, false, 16)

	var ring_mi := MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.52
	ring_m.outer_radius = 0.55
	ring_m.rings = 20
	ring_m.ring_segments = 8
	ring_m.material = m_green
	ring_mi.mesh = ring_m
	ring_mi.position = Vector3(0.0, 0.97, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plot.add_child(ring_mi)

	var sweep := Node3D.new()
	sweep.name = "AirspacePlottingSweep"
	sweep.set_meta("no_batch", true)
	sweep.position = Vector3(0.0, 0.985, 0.0)
	plot.add_child(sweep)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.0, -0.34), Vector3(0.022, 0.012, 0.66), m_green, false, false)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.018, -0.60), Vector3(0.06, 0.024, 0.06), m_amber, false, false)
	_plotting_sweep_arm = sweep

	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 1.02, 0.0), 0.07, 0.11, 0.08, m_cyan, false, false, 10)

	_register_slot("s400_plotting_w", "examine_med", Vector3(-1.55, 0.0, 0.80), -PI * 0.5, 0.0)
	_register_slot("s400_plotting_e", "examine_med", Vector3( 1.55, 0.0, 0.80),  PI * 0.5, 0.0)


func _build_comms_cabinets_and_boards(
	hw: float,
	hd: float,
	m_console: Material,
	m_rib: Material,
	m_gold: Material,
	m_green: Material,
	m_cyan: Material,
	m_amber: Material,
	m_red: Material
) -> void:
	var led_a := InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.52), Color(0.16, 1.0, 0.48), 1.8)
	var led_b := InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.94, 0.92), Color(0.18, 0.90, 0.88), 1.8)
	_led_mats.append(led_a)
	_led_mats.append(led_b)

	# 2 Automated 55K6E C2 Server Cabinets (West) & 2 Encrypted VHF/UHF Comms Cabinets (East)
	var rack_zs: Array[float] = [-1.10, 0.65]
	for side_x: float in [-1.0, 1.0]:
		var rx := side_x * (hw - 0.58)
		for ri: int in range(rack_zs.size()):
			var rz: float = rack_zs[ri]
			InteriorVisualUtils.add_box(_room_root, Vector3(rx, 1.16, rz), Vector3(0.80, 2.32, 1.04), m_console, true, false, "S400CommsCabinet")
			InteriorVisualUtils.add_box(_room_root, Vector3(rx - side_x * 0.41, 2.20, rz), Vector3(0.03, 0.07, 0.90), m_green, false, false)
			for li: int in range(5):
				var ly := 0.44 + float(li) * 0.34
				var lmat := led_a if (li + ri) % 2 == 0 else led_b
				InteriorVisualUtils.add_box(_room_root, Vector3(rx - side_x * 0.41, ly, rz - 0.22), Vector3(0.024, 0.042, 0.34), lmat, false, false)
				InteriorVisualUtils.add_box(_room_root, Vector3(rx - side_x * 0.41, ly, rz + 0.25), Vector3(0.024, 0.042, 0.14), m_amber if li == 2 else m_cyan, false, false)

	# West-South Wall: Secondary 360-Deg Airspace Status Display Board
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(-hw + 0.10, 2.06, 2.75),
		PI * 0.5,
		Vector2(2.20, 1.24),
		"interiors/military/art_airspace_status.png",
		m_rib,
		0.55
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root,
		Vector3(-4.80, 2.34, -hd + 0.12),
		0.0,
		Vector2(1.32, 0.88),
		"vn_flag.png",
		m_gold,
		0.06
	)

	# East-South Wall: S-400 Air Defense Regiment Readiness & IFF Protocol Board
	var bx := hw - 0.10
	var bz := 2.75
	InteriorVisualUtils.add_box(_room_root, Vector3(bx, 2.06, bz), Vector3(0.07, 1.38, 2.38), m_rib, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.04, 2.06, bz), Vector3(0.03, 1.24, 2.22), m_console, false, false)
	InteriorVisualUtils.add_box(_room_root, Vector3(bx - 0.055, 2.54, bz), Vector3(0.02, 0.20, 2.12), m_red, false, false)

	var board_lbl := Label3D.new()
	board_lbl.name = "S400SpecBoardLabel"
	board_lbl.position = Vector3(bx - 0.078, 2.08, bz)
	board_lbl.rotation.y = -PI * 0.5
	board_lbl.text = "DAI CHI HUY 55K6E · S-400 %s\nRADAR: 91N6E BIG BIRD <-> 92N6E\nDAN 48N6E3 · PHONG LANH THANG DUNG\nBAO VE KHONG PHAN TRUONG SA 24/7" % _sector_ascii
	board_lbl.font_size = 18
	board_lbl.pixel_size = 0.0023
	board_lbl.modulate = Color(0.88, 1.0, 0.92)
	board_lbl.outline_size = 4
	board_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(board_lbl)


# ==============================================================================
# LIVE LAYER-1 FEED (8 Hz) & 360-DEG AIRSPACE RADAR TELEMETRY (10 Hz)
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
	_live_cam.global_transform = Transform3D(Basis.IDENTITY, _live_cam_pos).looking_at(_live_cam_target, Vector3.UP)
	_live_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	var elev_deg := 0.0
	var alert_on := false
	var mb := _get_marine_base()
	if mb != null:
		if mb.has_method("get_site_elevation_deg"):
			elev_deg = float(mb.call("get_site_elevation_deg", _site_id))
		if mb.has_method("is_combat_alert_active"):
			alert_on = bool(mb.call("is_combat_alert_active"))

	var ammo_cur := 8
	var ammo_max := 8
	var sim := _get_defense_simulator()
	if sim != null:
		if sim.has_method("get_site_ammo"):
			ammo_cur = int(sim.call("get_site_ammo", _site_id))
		if sim.has_method("get_site_max_ammo"):
			ammo_max = int(sim.call("get_site_max_ammo", _site_id))

	var clock_s := "06:45"
	if _game_state != null and _game_state.has_method("get_time_string"):
		clock_s = str(_game_state.call("get_time_string"))

	if _wall_footer_label != null and is_instance_valid(_wall_footer_label):
		_wall_footer_label.text = "GOC NANG: %.0f DEG · DAN 48N6E3: %d/%d · %s · [E] DAI S-400" % [elev_deg, ammo_cur, ammo_max, clock_s]
	if _wall_status_dot_mat != null:
		var pulse := 1.4 + 1.5 * absf(sin(_anim_time * 4.2))
		var dot_col := Color(1.0, 0.28, 0.22) if (alert_on or elev_deg >= 88.0) else Color(0.18, 1.0, 0.48)
		_wall_status_dot_mat.albedo_color = dot_col
		_wall_status_dot_mat.emission = dot_col
		_wall_status_dot_mat.emission_energy_multiplier = pulse


func _build_radar_bg_image() -> Image:
	var img := Image.create(RADAR_W, RADAR_H, false, Image.FORMAT_RGBA8)
	var bg_col := Color(0.012, 0.056, 0.040, 1.0)
	var primary := Color(0.20, 1.0, 0.52, 1.0)
	var ring_col := Color(0.10, 0.56, 0.30, 1.0)
	var cyan := Color(0.26, 0.94, 0.90, 1.0)
	img.fill(bg_col)

	var cx := 118
	var cy := 126
	var max_r := 88
	# Northern target practice corridor subtle tint + outline
	img.fill_rect(Rect2i(cx - 56, cy - max_r + 6, 112, 32), Color(0.12, 0.09, 0.06, 1.0))
	_draw_rect_outline(img, cx - 56, cy - max_r + 6, 112, 32, Color(0.46, 0.24, 0.18, 1.0), 1)
	for ri in range(1, 5):
		_draw_circle_outline(img, cx, cy, int(round(float(max_r) * float(ri) * 0.25)), ring_col, 0.65)
	for si in range(12):
		var a := (float(si) / 12.0) * TAU
		_draw_line(img, cx, cy, cx + int(round(cos(a) * float(max_r))), cy + int(round(sin(a) * float(max_r))), ring_col, 0.34)
	_draw_circle_outline(img, cx, cy, 8, cyan, 0.85)
	_draw_disc(img, cx, cy, 4, primary)

	# Top Header Bar
	img.fill_rect(Rect2i(0, 0, RADAR_W, 24), Color(0.02, 0.12, 0.08, 1.0))
	_draw_text(img, "55K6E · 91N6E/92N6E KHONG PHAN 360", 8, 9, primary)

	# Right Telemetry Panel Box & Static Labels
	var rx := 224
	var rw := RADAR_W - rx - 8
	img.fill_rect(Rect2i(rx, 32, rw, RADAR_H - 42), Color(0.02, 0.09, 0.06, 1.0))
	_draw_rect_outline(img, rx, 32, rw, RADAR_H - 42, Color(0.10, 0.52, 0.28, 1.0), 1)
	_draw_text(img, "S-400 · %s" % _sector_ascii, rx + 8, 42, primary)
	_draw_text(img, "DAN: 48N6E3", rx + 8, 60, cyan)
	_draw_text(img, "TRANG THAI:", rx + 8, 126, Color(0.68, 0.90, 0.78, 1.0))
	_draw_text(img, "IFF QUAN TA: BAT", rx + 8, 188, primary)
	_draw_text(img, "91N6E <-> 92N6E OK", rx + 8, 206, cyan)

	_draw_rect_outline(img, 1, 1, RADAR_W - 2, RADAR_H - 2, primary, 2)
	return img


func _sync_radar_display() -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _radar_img == null or _radar_bg == null or _radar_tex == null:
		return

	var sweep_rad := fposmod(_anim_time * 1.80, TAU)
	var clock_str := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"
	var elev_deg := 0.0
	var alert_active := false
	var ammo_cur := 8
	var ammo_max := 8
	var drone_active := false
	var drone_xz := Vector2(0.0, -1100.0)
	var s400_locked := false

	var mb := _get_marine_base()
	if mb != null:
		if mb.has_method("get_site_elevation_deg"):
			elev_deg = float(mb.call("get_site_elevation_deg", _site_id))
		if mb.has_method("is_combat_alert_active"):
			alert_active = bool(mb.call("is_combat_alert_active"))

	_friendlies_xz.clear()
	var sim := _get_defense_simulator()
	if sim != null:
		if sim.has_method("get_site_ammo"):
			ammo_cur = int(sim.call("get_site_ammo", _site_id))
		if sim.has_method("get_site_max_ammo"):
			ammo_max = int(sim.call("get_site_max_ammo", _site_id))
		if sim.has_method("get_radar_snapshot"):
			var snap: Dictionary = sim.call("get_radar_snapshot") as Dictionary
			drone_active = bool(snap.get("drone_active", false))
			if snap.has("drone_pos") and snap["drone_pos"] is Vector3:
				var dp: Vector3 = snap["drone_pos"] as Vector3
				drone_xz = Vector2(dp.x, dp.z)
			s400_locked = bool(snap.get("s400_locked", false))
			var fr_arr: Array = snap.get("friendly_aircraft", [])
			for fv: Variant in fr_arr:
				if fv is Dictionary:
					var fd := fv as Dictionary
					if fd.has("pos") and fd["pos"] is Vector3:
						var fp: Vector3 = fd["pos"] as Vector3
						_friendlies_xz.append(Vector2(fp.x, fp.z))

	_c4isr_air_tracks.clear()
	if (_c4isr_net_cache == null or not is_instance_valid(_c4isr_net_cache)) and get_tree() != null:
		_c4isr_net_cache = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _c4isr_net_cache != null and is_instance_valid(_c4isr_net_cache) and _c4isr_net_cache.has_method("get_c4isr_snapshot"):
		var c4_v: Variant = _c4isr_net_cache.call("get_c4isr_snapshot")
		if c4_v is Dictionary:
			var tr_v: Variant = (c4_v as Dictionary).get("active_tracks", [])
			if tr_v is Array:
				for tv: Variant in (tr_v as Array):
					if tv is Dictionary and str((tv as Dictionary).get("domain", "")) == "AIR":
						_c4isr_air_tracks.append(tv)

	_radar_img.copy_from(_radar_bg)

	var primary := Color(0.20, 1.0, 0.52, 1.0)
	var amber := Color(1.0, 0.80, 0.24, 1.0)
	var red_col := Color(1.0, 0.32, 0.24, 1.0)

	var center := Vector2(118.0, 126.0)
	var cx := 118
	var cy := 126
	var max_r := 88.0

	# Rotating emerald phosphor sweep
	for ti in range(1, 7):
		var frac := 1.0 - float(ti) / 7.0
		var a := sweep_rad - float(ti) * 0.085
		_draw_line(_radar_img, cx, cy, cx + int(round(cos(a) * max_r)), cy + int(round(sin(a) * max_r)), primary, frac * 0.38)
	_draw_line(_radar_img, cx, cy, cx + int(round(cos(sweep_rad) * max_r)), cy + int(round(sin(sweep_rad) * max_r)), primary.lightened(0.35), 1.0)
	_draw_disc(_radar_img, cx, cy, 4, primary)

	var scale_m := max_r / 1500.0
	if _friendlies_xz.is_empty():
		var fallback_f: Array[Array] = [
			[Vector2(-24.0, 18.0), "UAV-01"],
			[Vector2( 36.0, -20.0), "CASA"],
			[Vector2( 16.0, 42.0), "EC-225"],
		]
		for fb: Array in fallback_f:
			var fp := center + (fb[0] as Vector2)
			var px := int(round(fp.x))
			var py := int(round(fp.y))
			_draw_disc(_radar_img, px, py, 3, primary)
			_draw_circle_outline(_radar_img, px, py, 6, primary, 0.65)
			_draw_text(_radar_img, str(fb[1]), clampi(px + 6, 6, 174), clampi(py - 3, 28, 224), primary)
	else:
		for fi in range(mini(_friendlies_xz.size(), 8)):
			var fofs := (_friendlies_xz[fi] - _site_center_xz) * scale_m
			if fofs.length() > max_r * 0.90:
				fofs = fofs.normalized() * (max_r * 0.90)
			var fp := center + fofs
			var px := int(round(fp.x))
			var py := int(round(fp.y))
			_draw_disc(_radar_img, px, py, 3, primary)
			_draw_circle_outline(_radar_img, px, py, 6, primary, 0.65)

	var assigned_air_label := ""
	for tr_check: Variant in _c4isr_air_tracks:
		if tr_check is Dictionary and str((tr_check as Dictionary).get("assigned_action", "")) == "handoff_s400":
			assigned_air_label = str((tr_check as Dictionary).get("callsign", "ADIZ")).left(9)
			break

	if drone_active:
		var dofs := (drone_xz - _site_center_xz) * scale_m
		if dofs.length() > max_r * 0.90:
			dofs = dofs.normalized() * (max_r * 0.90)
		var dp := center + dofs
		var dx := int(round(dp.x))
		var dy := int(round(dp.y))
		_draw_diamond(_radar_img, dx, dy, 5, red_col)
		if s400_locked:
			_draw_circle_outline(_radar_img, dx, dy, 9, amber, 1.0)
			_draw_line(_radar_img, cx, cy, dx, dy, red_col, 0.50)
		_draw_text(_radar_img, assigned_air_label if not assigned_air_label.is_empty() else "BIA BAY", clampi(dx + 7, 6, 174), clampi(dy - 3, 28, 224), red_col)

	for tr_v: Variant in _c4isr_air_tracks:
		if not (tr_v is Dictionary):
			continue
		var tr := tr_v as Dictionary
		if drone_active and str(tr.get("assigned_action", "")) == "handoff_s400":
			continue
		var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
		var tofs := (Vector2(tp.x, tp.z) - _site_center_xz) * (max_r / 3400.0)
		if tofs.length() > max_r * 0.90:
			tofs = tofs.normalized() * (max_r * 0.90)
		var tpos := center + tofs
		var tx := int(round(tpos.x))
		var ty := int(round(tpos.y))
		var iff_s := str(tr.get("iff", "UNKNOWN"))
		var tcol := red_col if iff_s == "HOSTILE" else (primary if iff_s == "CIVIL_SAFE" else amber)
		_radar_img.fill_rect(Rect2i(tx - 3, ty - 3, 7, 7), tcol)
		_draw_text(_radar_img, str(tr.get("callsign", "ADIZ")).left(9), clampi(tx + 6, 6, 174), clampi(ty - 3, 28, 224), tcol)

	# Clock & Dynamic Right Telemetry Text
	_draw_text(_radar_img, clock_str, RADAR_W - 42, 9, Color(0.86, 1.0, 0.92, 1.0))
	var rx := 224
	_draw_text(_radar_img, "CO SO DAN: %d/%d" % [ammo_cur, ammo_max], rx + 8, 82, primary if ammo_cur > 0 else red_col)
	_draw_text(_radar_img, "GOC NANG: %.0f DEG" % elev_deg, rx + 8, 102, amber if elev_deg > 1.0 else Color(0.76, 0.96, 0.84, 1.0))
	var st_txt := "SAN SANG PHONG" if elev_deg >= 88.0 else ("DANG NANG BE" if elev_deg > 1.0 else "TRUC KHONG PHAN")
	var st_col := red_col if elev_deg >= 88.0 else (amber if alert_active or elev_deg > 1.0 else primary)
	_draw_text(_radar_img, st_txt, rx + 8, 142, st_col)
	var lock_txt := "92N6E: KHOA MUC TIEU" if s400_locked else ("PHAT HIEN BIA BAY" if drone_active else "KHONG PHAN AN TOAN")
	_draw_text(_radar_img, lock_txt, rx + 8, 166, red_col if s400_locked else (amber if drone_active else primary))

	_radar_tex.update(_radar_img)
