extends Node3D
class_name RadarOpsRoomInterior

## High-Tech Octagonal Tactical CIC Radar Chamber ("Phòng Điều Hành Trạm Radar" — building_id: "radar_ops")
## V2.0 Phase 4 Overhaul (Octagonal 13m x 3.9m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Low dramatic emerald-slate ambient (0.22) + crisp Bloom + real soft-shadow SpotLight/OmniLight
## - Industrial acoustic ceiling with metallic HVAC ventilation ducts, flanged joints & overhead cable trays
## - Anti-static PBR dark-slate tiled floor + acoustic wall baffles + glowing cyan/emerald CIC strips
## - 3 angled tactical Radar Operator Consoles with slanted keyboards, joysticks/throttles, status LEDs,
##   ergonomic swivel chairs & 3 lightweight CPU ImageTexture PPI Radar monitors (256x256 RGBA8, 0 SubViewports!)
## - Large glowing wall Airspace & Maritime Status Board (art_airspace_status.png) + Strategic Chart!
## - Static meshes batched via WorldBuilderUtils.batch_static_meshes(self) + full _exit_tree() teardown!
## - Preserves radar_long_scan (modal="radar_scan") pulse interaction, 3 operator slots & exit_to_island!

const APOTHEM: float = 6.50 # Octagon flat-to-flat diameter = 13.0m
const ROOM_H: float = 3.90
const PPI_SIZE: int = 256
const SCREEN_REDRAW_INTERVAL: float = 0.055 # Round-robin 1 console per tick (~6 Hz per console, < 0.25 ms/frame!)
const ISLAND_REF_X: float = 0.0
const ISLAND_REF_Z: float = -240.0
const DK1_WORLD_X: float = 1555.0
const DK1_WORLD_Z: float = 1315.0
const _EMPTY_ARR: Array = []
const _EMPTY_DICT: Dictionary = {}

var _building_id: String = "radar_ops"
var _building_name: String = "Phòng Điều Hành Trạm Radar"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _c4isr_net_ref: Node = null
var _ppi_bgs: Array[Image] = []
var _ppi_imgs: Array[Image] = []
var _ppi_texs: Array[ImageTexture] = []
var _ppi_mats: Array[StandardMaterial3D] = []
var _ppi_meshes: Array[MeshInstance3D] = []
var _ppi_rr_idx: int = 0
var _pulse_ring_mat: StandardMaterial3D = null
var _plotting_sweep_arm: Node3D = null
var _scan_pulse_timer: float = 0.0
var _sweep_t: float = 0.0
var _redraw_accum: float = 0.0

var _m_floor_cic: StandardMaterial3D = null
var _m_wall_slate: StandardMaterial3D = null
var _m_acoustic_panel: StandardMaterial3D = null
var _m_rib_steel: StandardMaterial3D = null
var _m_hvac_duct: StandardMaterial3D = null
var _m_ceiling_dark: StandardMaterial3D = null
var _m_console_body: StandardMaterial3D = null
var _m_cyan_glow: StandardMaterial3D = null
var _m_emerald_glow: StandardMaterial3D = null
var _m_amber_glow: StandardMaterial3D = null
var _m_table_chart: StandardMaterial3D = null
var _m_chair: StandardMaterial3D = null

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
	"|": [0x04, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"(": [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02],
	")": [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08],
	"&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
}


static func _put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < PPI_SIZE and y < PPI_SIZE:
		img.set_pixel(x, y, col)


static func _blend_px(img: Image, x: int, y: int, col: Color, a: float) -> void:
	if x >= 0 and y >= 0 and x < PPI_SIZE and y < PPI_SIZE:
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


static func _draw_air_tri(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var half_w := int(round(float(dy + r) * 0.55))
		for dx in range(-half_w, half_w + 1):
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


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_octagonal_cic_shell()
	_build_hvac_ducts_and_cable_trays()
	_build_spawn_and_exit()
	_build_central_plotting_station()
	_build_three_ppi_radar_consoles()
	_build_cic_status_boards_and_racks()
	_update_ppi_screens(-1)
	WorldBuilderUtils.batch_static_meshes(self)


func _process(delta: float) -> void:
	_sweep_t += delta
	if _plotting_sweep_arm != null:
		_plotting_sweep_arm.rotation.y = fposmod(_plotting_sweep_arm.rotation.y + delta * (1.8 + (2.0 if _scan_pulse_timer > 0.0 else 0.0)), TAU)
	if _scan_pulse_timer > 0.0:
		_scan_pulse_timer = maxf(0.0, _scan_pulse_timer - delta)
		if _pulse_ring_mat != null:
			var wave := 0.5 + 0.5 * sin(_sweep_t * 14.0)
			_pulse_ring_mat.emission_energy_multiplier = 2.8 + wave * 3.4
	elif _pulse_ring_mat != null:
		_pulse_ring_mat.emission_energy_multiplier = 1.65

	_redraw_accum += delta
	if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		_update_ppi_screens(_ppi_rr_idx)
		_ppi_rr_idx = (_ppi_rr_idx + 1) % 3


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 4.20))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island":
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"radar_long_scan":
			_scan_pulse_timer = 3.5
			var scan_toast := ""
			if (_c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref)) and get_tree() != null:
				_c4isr_net_ref = get_tree().get_first_node_in_group("airspace_c4isr_network")
			if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("boost_ground_radar_scan"):
				var res_v: Variant = _c4isr_net_ref.call("boost_ground_radar_scan", 45.0)
				if res_v is Dictionary:
					var res_d := res_v as Dictionary
					scan_toast = str(res_d.get("toast", ""))
					if scan_toast.is_empty():
						var cls_n := int(res_d.get("classified_count", 0))
						var pkt_s := str(res_d.get("packet_id", ""))
						if not pkt_s.is_empty():
							scan_toast = "[RADAR ĐẢO -> HQ] Quét tầm xa 3.1km (45s): phân loại %d mục tiêu · Gói tin %s!" % [cls_n, pkt_s]
						else:
							scan_toast = "[RADAR ĐẢO] Quét Radar Tầm Xa 360° (3.1km · 45s): Đã cập nhật toàn bộ mục tiêu C4ISR!"
			else:
				if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
					_game_state.call("trigger_radar_long_scan", 45.0)
				scan_toast = "[RADAR ĐẢO] Kích hoạt xung Quét Radar Tầm Xa 360° (3.1km · 45s) toàn quần đảo Trường Sa!"
			_update_ppi_screens(-1)
			return {
				"toast": scan_toast,
				"modal": "radar_scan",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _init_materials() -> void:
	_m_floor_cic = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.42, 0.48, 0.54), Vector3(0.55, 0.55, 0.55), 0.42, 0.48, 0.14)
	_m_wall_slate = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.52, 0.60, 0.68), Vector3(0.42, 0.42, 0.42), 0.55, 0.62, 0.22)
	_m_acoustic_panel = InteriorVisualUtils.make_pbr_mat("corrugated_metal", Color(0.36, 0.44, 0.52), Vector3(0.80, 0.80, 0.80), 0.72, 0.76, 0.16)
	_m_rib_steel = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.58, 0.66, 0.74), Vector3(0.48, 0.48, 0.48), 0.65, 0.44, 0.42)
	_m_hvac_duct = InteriorVisualUtils.make_pbr_mat("corrugated_metal", Color(0.72, 0.78, 0.82), Vector3(0.65, 0.65, 0.65), 0.50, 0.36, 0.54)
	_m_ceiling_dark = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.30, 0.36, 0.42), Vector3(0.35, 0.35, 0.35), 0.30, 0.84, 0.08)
	_m_console_body = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.46, 0.54, 0.62), Vector3(0.60, 0.60, 0.60), 0.50, 0.46, 0.32)
	_m_chair = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.28, 0.32, 0.38), Vector3(1.2, 1.2, 1.2), 0.15, 0.50)

	_m_cyan_glow = InteriorVisualUtils.make_emissive_mat(Color(0.20, 0.92, 1.0), Color(0.16, 0.90, 1.0), 2.3)
	_m_emerald_glow = InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.98, 0.54), Color(0.14, 1.0, 0.50), 2.4)
	_m_amber_glow = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.76, 0.22), Color(1.0, 0.70, 0.16), 2.0)

	_m_table_chart = StandardMaterial3D.new()
	_m_table_chart.albedo_color = Color(0.06, 0.38, 0.44)
	_m_table_chart.roughness = 0.20
	_m_table_chart.emission_enabled = true
	_m_table_chart.emission = Color(0.08, 0.68, 0.72)
	_m_table_chart.emission_energy_multiplier = 1.20

	_pulse_ring_mat = InteriorVisualUtils.make_emissive_mat(Color(0.24, 1.0, 0.88), Color(0.20, 0.98, 0.84), 1.65)


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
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
	add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


func _setup_lighting_and_environment() -> void:
	# Clean, crisp, glare-free tactical CIC atmosphere (ambient 0.56 — PPI consoles stay vivid without dark gloom!)
	var cic_env := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.24, 0.34, 0.40),
		Color(0.84, 0.94, 0.96),
		0.56,
		0.42,
		0.10
	)
	if cic_env != null and cic_env.environment != null:
		cic_env.environment.ambient_light_energy = 0.56
		cic_env.environment.ambient_light_color = Color(0.84, 0.94, 0.96)
		cic_env.environment.glow_enabled = false

	# 1. Focused Overhead SpotLight3D illuminating Plotting Station + Clean Unshadowed CIC Fill Lights (Metal 60 FPS!)
	InteriorVisualUtils.add_shadow_spot_light(
		self,
		Vector3(0.0, 3.68, 0.35),
		Vector3(0.0, 0.90, 0.35),
		Color(0.82, 0.98, 0.96),
		2.25,
		11.5,
		68.0,
		2.0
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 3.22, -2.25),
		Color(0.82, 0.96, 0.94),
		1.15,
		14.5,
		1.06
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 2.85, 2.75),
		Color(0.86, 0.94, 0.98),
		0.95,
		13.5,
		1.06
	)


func _build_octagonal_cic_shell() -> void:
	var shell := Node3D.new()
	shell.name = "OctagonalCICShell"
	add_child(shell)

	var wt := 0.40
	# Anti-static dark-slate tiled floor strictly at Y = 0.0 (cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(14.6, 0.40, 14.6), _m_floor_cic, true, false, "Floor")
	# Sealed Dark Acoustic Ceiling at Y = ROOM_H
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(14.6, 0.36, 14.6), _m_ceiling_dark, true, false, "Ceiling")

	# 8 Sealed Shadow-Casting Octagonal Walls + Acoustic Baffles + Cyan/Emerald Accent Strips
	for si in range(8):
		var ang := (float(si) / 8.0) * TAU
		var wall_pivot := Node3D.new()
		wall_pivot.name = "OctWall_%d" % si
		wall_pivot.rotation.y = ang
		shell.add_child(wall_pivot)

		InteriorVisualUtils.add_box(wall_pivot, Vector3(0.0, ROOM_H * 0.5, APOTHEM + wt * 0.5), Vector3(6.00, ROOM_H, wt), _m_wall_slate, true, true)
		# Acoustic sound-dampening recessed wall panel
		InteriorVisualUtils.add_box(wall_pivot, Vector3(0.0, 1.95, APOTHEM - 0.03), Vector3(4.80, 2.30, 0.06), _m_acoustic_panel, false, false)
		# Heavy vertical steel corner rib
		InteriorVisualUtils.add_box(wall_pivot, Vector3(2.68, ROOM_H * 0.5, APOTHEM - 0.08), Vector3(0.28, ROOM_H, 0.26), _m_rib_steel, false, true)
		# Glowing emerald/cyan crown & baseboard strips
		InteriorVisualUtils.add_box(wall_pivot, Vector3(0.0, 3.34, APOTHEM - 0.045), Vector3(5.20, 0.055, 0.055), _m_emerald_glow if si % 2 == 0 else _m_cyan_glow, false, false)
		InteriorVisualUtils.add_box(wall_pivot, Vector3(0.0, 0.10, APOTHEM - 0.045), Vector3(5.20, 0.045, 0.055), _m_cyan_glow, false, false)

	# Overhead Octagonal Structural Ring & Illuminated Halo
	for ri in range(8):
		var ang := (float(ri) / 8.0) * TAU
		var rp := Node3D.new()
		rp.rotation.y = ang
		shell.add_child(rp)
		InteriorVisualUtils.add_box(rp, Vector3(0.0, ROOM_H - 0.06, 2.75), Vector3(2.30, 0.07, 0.20), _m_cyan_glow, false, false)
		InteriorVisualUtils.add_box(rp, Vector3(0.0, ROOM_H - 0.14, 4.45), Vector3(0.24, 0.22, 3.45), _m_rib_steel, false, true)


func _build_hvac_ducts_and_cable_trays() -> void:
	# Industrial metallic HVAC ventilation ducts & overhead cable trays across ceiling!
	var ducts := Node3D.new()
	ducts.name = "CeilingHVACAndCableTrays"
	add_child(ducts)

	var m_cable_y := WorldBuilderUtils.get_mat("yellow_paint")
	var m_dark := WorldBuilderUtils.get_mat("dark_grille")

	# Two main parallel galvanized HVAC ducts running East-West at z = -3.4 and z = +3.2
	for dz: float in [-3.40, 3.20]:
		InteriorVisualUtils.add_box(ducts, Vector3(0.0, ROOM_H - 0.30, dz), Vector3(11.4, 0.32, 0.56), _m_hvac_duct, false, true)
		for fx: float in [-4.0, -1.4, 1.4, 4.0]:
			InteriorVisualUtils.add_box(ducts, Vector3(fx, ROOM_H - 0.30, dz), Vector3(0.08, 0.38, 0.64), _m_rib_steel, false, false)
		for vx: float in [-2.6, 2.6]:
			InteriorVisualUtils.add_box(ducts, Vector3(vx, ROOM_H - 0.47, dz), Vector3(0.76, 0.04, 0.40), m_dark, false, false)

	# Cross-connecting North-South overhead steel cable trays feeding into West/East server racks
	for tx: float in [-4.55, 4.55]:
		InteriorVisualUtils.add_box(ducts, Vector3(tx, ROOM_H - 0.42, 0.0), Vector3(0.42, 0.07, 8.60), _m_rib_steel, false, true)
		InteriorVisualUtils.add_cyl(ducts, Vector3(tx - 0.10, ROOM_H - 0.36, 0.0), 0.032, 0.032, 8.40, m_cable_y, false, false, 6).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(ducts, Vector3(tx + 0.10, ROOM_H - 0.36, 0.0), 0.028, 0.028, 8.40, _m_cyan_glow, false, false, 6).rotation.x = PI * 0.5


func _build_spawn_and_exit() -> void:
	# SpawnPoint faces -Z directly across the Central Plotting Station toward all 3 PPI consoles & Airspace Board!
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 4.20)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	# South Armored Radar Station Hatch Door ("exit_to_island") at (0.0, 0.0, +6.40)
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, APOTHEM - 0.10)
	add_child(door)
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.24, 0.0), Vector3(1.88, 2.48, 0.16), _m_rib_steel, false, true)
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.18, -0.05), Vector3(1.56, 2.28, 0.08), _m_console_body, false, true)
	InteriorVisualUtils.add_box(door, Vector3(0.0, 2.56, -0.06), Vector3(0.72, 0.10, 0.08), _m_emerald_glow, false, false)
	InteriorVisualUtils.add_box(door, Vector3(-0.56, 1.12, -0.10), Vector3(0.08, 0.26, 0.08), WorldBuilderUtils.get_mat("stainless"), false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 5.75), 2.7)


func _build_central_plotting_station() -> void:
	var plot := Node3D.new()
	plot.name = "CentralPlottingStation"
	plot.position = Vector3(0.0, 0.0, 0.35)
	add_child(plot)

	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 0.44, 0.0), 0.72, 0.94, 0.88, _m_console_body, true, true, 8)
	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 0.92, 0.0), 1.20, 1.14, 0.14, _m_rib_steel, true, true, 8)
	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 1.00, 0.0), 1.00, 1.00, 0.03, _m_table_chart, false, false, 16)

	var ring_mi := MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.86
	ring_m.outer_radius = 0.96
	ring_m.rings = 18
	ring_m.ring_segments = 10
	ring_m.material = _pulse_ring_mat
	ring_mi.mesh = ring_m
	ring_mi.position = Vector3(0.0, 1.03, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plot.add_child(ring_mi)

	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 1.09, 0.0), 0.14, 0.22, 0.14, _m_rib_steel, false, false, 10)
	InteriorVisualUtils.add_cyl(plot, Vector3(0.0, 1.19, 0.0), 0.10, 0.10, 0.06, _pulse_ring_mat, false, false, 12)
	# Sweeping glowing 3D radar scan beam arm across tabletop (animated in _process!)
	var sweep_arm := Node3D.new()
	sweep_arm.name = "PlottingSweepArm"
	sweep_arm.set_meta("no_batch", true)
	sweep_arm.position = Vector3(0.0, 1.045, 0.0)
	plot.add_child(sweep_arm)
	InteriorVisualUtils.add_box(sweep_arm, Vector3(0.0, 0.0, -0.44), Vector3(0.032, 0.014, 0.86), _m_emerald_glow, false, false)
	_plotting_sweep_arm = sweep_arm

	_register_interactable("radar_long_scan", "[E] Quét Radar Tầm Xa Toàn Quần Đảo", Vector3(0.0, 1.10, 0.35), 3.0)


func _build_three_ppi_radar_consoles() -> void:
	# 3 Angled Live PPI Radar SubViewport Consoles around the North CIC arc
	# Operator slots aligned directly onto swivel chair seat centers (local Z = +1.04, clear of backrest at +1.32!)
	var defs: Array[Array] = [
		[0, Vector3(-3.35, 0.0, -2.55),  0.54, "radar_console_1", Vector3(-3.35 + sin(0.54) * 1.04, 0.0, -2.55 + cos(0.54) * 1.04)],
		[1, Vector3( 0.00, 0.0, -3.70),  0.00, "radar_console_2", Vector3( 0.00, 0.0, -2.66)],
		[2, Vector3( 3.35, 0.0, -2.55), -0.54, "radar_console_3", Vector3( 3.35 + sin(-0.54) * 1.04, 0.0, -2.55 + cos(-0.54) * 1.04)],
	]

	var m_keys := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_btn_g := WorldBuilderUtils.get_mat("beacon_green")
	var m_btn_r := WorldBuilderUtils.get_mat("beacon_red")

	for d in defs:
		var mode_idx: int = d[0]
		var c_pos: Vector3 = d[1]
		var c_yaw: float = d[2]
		var slot_name: String = d[3]
		var slot_pos: Vector3 = d[4]

		# Lightweight CPU 256x256 RGBA8 PPI Display (0.25 MB each -> 0.75 MB total vs ~39 MB SubViewport RTs!)
		var ppi_bg := _build_ppi_bg_image(mode_idx)
		var ppi_img := ppi_bg.duplicate() as Image
		var ppi_tex := ImageTexture.create_from_image(ppi_img)
		_ppi_bgs.append(ppi_bg)
		_ppi_imgs.append(ppi_img)
		_ppi_texs.append(ppi_tex)

		var con := Node3D.new()
		con.name = "PPIRadarConsole_%d" % (mode_idx + 1)
		con.position = c_pos
		con.rotation.y = c_yaw
		add_child(con)

		# Ruggedized Naval Console Cabinet (local +Z faces inward toward operator!)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.42, 0.0), Vector3(2.28, 0.84, 1.06), _m_console_body, true, true)
		# Slanted ergonomic operator deck ledge
		var deck := InteriorVisualUtils.add_box(con, Vector3(0.0, 0.87, 0.16), Vector3(2.32, 0.08, 0.74), _m_rib_steel, false, true)
		deck.rotation.x = 0.14
		# Upper angled display hood & visor
		InteriorVisualUtils.add_box(con, Vector3(0.0, 1.48, -0.22), Vector3(2.24, 1.18, 0.62), _m_console_body, true, true)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 2.09, -0.14), Vector3(2.30, 0.08, 0.76), _m_emerald_glow if mode_idx == 0 else _m_cyan_glow, false, false)

		# Crisp High-Contrast Unshaded PPI Radar Display Quad (no_batch = true, detached cleanly in _exit_tree!)
		var scr_mat := StandardMaterial3D.new()
		scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		scr_mat.albedo_color = Color(1.0, 1.0, 1.0)
		scr_mat.albedo_texture = ppi_tex
		scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		_ppi_mats.append(scr_mat)
		var qm := QuadMesh.new()
		qm.size = Vector2(1.16, 1.04)
		qm.material = scr_mat
		var smi := MeshInstance3D.new()
		smi.name = "PPIScreenMesh_%d" % (mode_idx + 1)
		smi.set_meta("no_batch", true)
		smi.mesh = qm
		smi.position = Vector3(0.0, 1.48, 0.115)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		con.add_child(smi)
		_ppi_meshes.append(smi)

		# Flanking Mini Auxiliary Telemetry LED Clusters on Console Wings
		for sx: float in [-0.82, 0.82]:
			InteriorVisualUtils.add_box(con, Vector3(sx, 1.50, 0.10), Vector3(0.36, 0.68, 0.03), m_keys, false, false)
			for li in range(4):
				var led_m: Material = _m_emerald_glow if (li + mode_idx) % 3 == 0 else (_m_cyan_glow if li % 2 == 0 else _m_amber_glow)
				InteriorVisualUtils.add_box(con, Vector3(sx, 1.72 - float(li) * 0.15, 0.12), Vector3(0.24, 0.045, 0.02), led_m, false, false)

		# Slanted Keyboard, Sculpted Tactical Joystick, Dual Throttle & Status Buttons
		var kb := InteriorVisualUtils.add_box(con, Vector3(-0.18, 0.94, 0.28), Vector3(0.84, 0.04, 0.26), m_keys, false, false)
		kb.rotation.x = 0.18
		# Tactical Target-Lock Joystick (right side)
		InteriorVisualUtils.add_cyl(con, Vector3(0.56, 0.93, 0.28), 0.09, 0.11, 0.06, m_keys, false, false, 10)
		var stick := InteriorVisualUtils.add_cyl(con, Vector3(0.56, 1.06, 0.28), 0.025, 0.03, 0.20, m_steel, false, false, 8)
		stick.rotation.x = -0.15
		InteriorVisualUtils.add_box(con, Vector3(0.56, 1.16, 0.26), Vector3(0.06, 0.07, 0.06), m_btn_r, false, false)
		# Radar Gain / Range Dual Throttle Levers (left side)
		InteriorVisualUtils.add_box(con, Vector3(-0.84, 0.94, 0.26), Vector3(0.24, 0.06, 0.24), m_keys, false, false)
		for lx: float in [-0.89, -0.79]:
			InteriorVisualUtils.add_box(con, Vector3(lx, 1.04, 0.26), Vector3(0.03, 0.16, 0.04), m_steel, false, false)
			InteriorVisualUtils.add_box(con, Vector3(lx, 1.12, 0.26), Vector3(0.06, 0.04, 0.06), m_keys, false, false)
		# Status Indicator Buttons
		InteriorVisualUtils.add_box(con, Vector3(0.32, 0.93, 0.26), Vector3(0.08, 0.03, 0.07), m_btn_g, false, false)
		InteriorVisualUtils.add_box(con, Vector3(0.42, 0.93, 0.26), Vector3(0.08, 0.03, 0.07), _m_amber_glow, false, false)

		# Ergonomic Black Swivel Operator Chair with Armrests
		InteriorVisualUtils.add_cyl(con, Vector3(0.0, 0.22, 1.08), 0.045, 0.30, 0.44, m_keys, true, true, 10)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.48, 1.08), Vector3(0.56, 0.11, 0.54), _m_chair, false, true)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.88, 1.32), Vector3(0.54, 0.72, 0.11), _m_chair, false, true)
		for ax: float in [-0.29, 0.29]:
			InteriorVisualUtils.add_box(con, Vector3(ax, 0.64, 1.10), Vector3(0.06, 0.06, 0.42), m_keys, false, true)

		_register_slot(slot_name, "type_console", slot_pos, c_yaw, 0.535)


func _build_cic_status_boards_and_racks() -> void:
	var m_btn_g := WorldBuilderUtils.get_mat("beacon_green")
	var m_btn_w := WorldBuilderUtils.get_mat("beacon_white")

	# Large Glowing Wall Airspace & Maritime Status Board on North Bulkhead behind Console #2!
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(0.0, 2.52, -APOTHEM + 0.14),
		0.0,
		Vector2(4.24, 2.12),
		"interiors/military/art_airspace_status.png",
		_m_rib_steel,
		1.15
	)

	# Secondary Strategic East Sea Chart on North-West Diagonal Wall (45 deg)
	var diag_nw := Node3D.new()
	diag_nw.rotation.y = PI * 0.25
	add_child(diag_nw)
	InteriorVisualUtils.add_framed_artwork(
		diag_nw,
		Vector3(0.0, 2.38, -APOTHEM + 0.14),
		0.0,
		Vector2(3.10, 1.55),
		"interiors/military/art_tactical_east_sea_map.png",
		_m_rib_steel,
		0.45
	)

	# Side Naval Signal-Processing & Cryptographic Server Racks flanking West & East walls
	for side_x: float in [-1.0, 1.0]:
		var rx: float = side_x * 5.72
		InteriorVisualUtils.add_box(self, Vector3(rx, 1.18, 0.45), Vector3(0.84, 2.36, 2.30), _m_console_body, true, true, "RadarServerRack")
		for li in range(6):
			var ly := 0.46 + float(li) * 0.32
			InteriorVisualUtils.add_box(self, Vector3(rx - side_x * 0.43, ly, 0.05), Vector3(0.03, 0.055, 0.56), _m_emerald_glow if li % 2 == 0 else _m_cyan_glow, false, false)
			InteriorVisualUtils.add_box(self, Vector3(rx - side_x * 0.43, ly, 0.78), Vector3(0.03, 0.055, 0.14), m_btn_g if li % 2 == 0 else m_btn_w, false, false)

	# NE Diagonal Wall: 3-Shift Radar Duty-Roster & Frequency Board (mirrors NW chart cleanly!)
	var diag_ne := Node3D.new()
	diag_ne.name = "RadarDutyRosterWall"
	diag_ne.rotation.y = -PI * 0.25
	add_child(diag_ne)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	InteriorVisualUtils.add_box(diag_ne, Vector3(0.0, 2.32, -APOTHEM + 0.14), Vector3(2.45, 1.32, 0.06), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(diag_ne, Vector3(0.0, 2.32, -APOTHEM + 0.18), Vector3(2.28, 1.16, 0.02), _m_console_body, false, false)
	InteriorVisualUtils.add_box(diag_ne, Vector3(0.0, 2.74, -APOTHEM + 0.20), Vector3(2.16, 0.18, 0.015), _m_cyan_glow, false, false)
	for ri in range(4):
		InteriorVisualUtils.add_box(diag_ne, Vector3(0.0, 2.48 - float(ri) * 0.20, -APOTHEM + 0.20), Vector3(2.06, 0.03, 0.012), m_white, false, false)

	# Subtle indoor greenery flanking South hatch for lived-in naval unit warmth
	InteriorVisualUtils.add_potted_plant(self, Vector3(-2.15, 0.0, 5.25), 0.84)
	InteriorVisualUtils.add_potted_plant(self, Vector3( 2.15, 0.0, 5.25), 0.84)

	# Standing CIC patrol slots AFTER radar_console_1..3 so operators naturally inspect plotting table & boards!
	_register_slot("plotting_west", "examine_med", Vector3(-1.85, 0.0, 0.35), -PI * 0.5, 0.0)
	_register_slot("plotting_east", "examine_med", Vector3( 1.85, 0.0, 0.35),  PI * 0.5, 0.0)
	_register_slot("status_board", "patrol_talk", Vector3( 3.15, 0.0, -3.55), -PI * 0.25, 0.0)


func _exit_tree() -> void:
	for pmat in _ppi_mats:
		if pmat != null:
			pmat.albedo_texture = null
			pmat.emission_texture = null
	for pmi in _ppi_meshes:
		if pmi != null and is_instance_valid(pmi):
			pmi.material_override = null
			if pmi.mesh is PrimitiveMesh:
				(pmi.mesh as PrimitiveMesh).material = null
			pmi.mesh = null
	_ppi_mats.clear()
	_ppi_meshes.clear()
	_ppi_texs.clear()
	_ppi_imgs.clear()
	_ppi_bgs.clear()
	for sm in [
		_m_floor_cic, _m_wall_slate, _m_acoustic_panel, _m_rib_steel, _m_hvac_duct,
		_m_ceiling_dark, _m_console_body, _m_cyan_glow, _m_emerald_glow, _m_amber_glow,
		_m_table_chart, _m_chair, _pulse_ring_mat
	]:
		if sm != null:
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_c4isr_net_ref = null
	_game_state = null
	_spawn_point = null
	_plotting_sweep_arm = null
	_pulse_ring_mat = null
	_m_floor_cic = null
	_m_wall_slate = null
	_m_acoustic_panel = null
	_m_rib_steel = null
	_m_hvac_duct = null
	_m_ceiling_dark = null
	_m_console_body = null
	_m_cyan_glow = null
	_m_emerald_glow = null
	_m_amber_glow = null
	_m_table_chart = null
	_m_chair = null
	_activity_slots.clear()
	_interactables.clear()


func _build_ppi_bg_image(mode_index: int) -> Image:
	var img := Image.create(PPI_SIZE, PPI_SIZE, false, Image.FORMAT_RGBA8)
	var bg_col := Color(0.01, 0.05, 0.03, 1.0)
	var primary := Color(0.16, 1.0, 0.48, 1.0)
	var ring_col := Color(0.08, 0.50, 0.26, 1.0)
	if mode_index == 1:
		bg_col = Color(0.01, 0.05, 0.07, 1.0)
		primary = Color(0.18, 0.96, 0.86, 1.0)
		ring_col = Color(0.08, 0.48, 0.52, 1.0)
	elif mode_index == 2:
		bg_col = Color(0.01, 0.06, 0.05, 1.0)
		primary = Color(0.24, 1.0, 0.64, 1.0)
		ring_col = Color(0.10, 0.48, 0.36, 1.0)
	img.fill(bg_col)

	var cx := 128
	var cy := 133
	var max_r := 100
	for ri in range(1, 5):
		_draw_circle_outline(img, cx, cy, int(round(float(max_r) * float(ri) * 0.25)), ring_col, 0.72)
	for deg_i in range(12):
		var a := (float(deg_i) / 12.0) * TAU
		_draw_line(img, cx, cy, cx + int(round(cos(a) * float(max_r))), cy + int(round(sin(a) * float(max_r))), ring_col, 0.38)
	_draw_circle_outline(img, cx, cy, 7, primary, 0.85)
	_draw_disc(img, cx, cy, 3, Color(0.42, 1.0, 0.66, 1.0))
	return img


func _render_ppi_console(
	mode_index: int,
	sweep_rad: float,
	scan_boost: float,
	radar_boost_left: float,
	aux_pos: Vector2,
	sub_depth_m: float,
	clock_str: String,
	friendly_units: Array,
	c4isr_tracks: Array,
	active_missiles: Array,
	sensor_range_m: float,
	ground_range_m: float,
	aewc_on_station: bool,
	aewc_airborne: bool,
	aewc_link_status: String,
	alert_level: int,
	c4isr_pkt_id: String
) -> void:
	if mode_index < 0 or mode_index >= _ppi_imgs.size():
		return
	var img := _ppi_imgs[mode_index]
	var bg := _ppi_bgs[mode_index]
	var tex := _ppi_texs[mode_index]
	if img == null or bg == null or tex == null:
		return
	img.copy_from(bg)

	var cx := 128
	var cy := 133
	var center := Vector2(float(cx), float(cy))
	var max_r := 100.0
	var primary := Color(0.16, 1.0, 0.48, 1.0)
	var title := "PPI-1: MAT BIEN 360"
	var scope_range_m := 2400.0
	if mode_index == 1:
		primary = Color(0.18, 0.96, 0.86, 1.0)
		title = "PPI-2: PHONG KHONG XA"
		scope_range_m = 4600.0
	elif mode_index == 2:
		primary = Color(0.24, 1.0, 0.64, 1.0)
		title = "PPI-3: THUY AM & BIEN"
		scope_range_m = 1600.0
	var px_per_m := max_r / scope_range_m
	var clamp_r := max_r * 0.92

	if mode_index == 1:
		var gr_r := clampi(roundi(ground_range_m * px_per_m), 12, int(max_r))
		var gr_col := Color(0.42, 1.0, 0.72, 1.0) if radar_boost_left > 0.0 else Color(0.20, 0.78, 0.62, 1.0)
		_draw_circle_outline(img, cx, cy, gr_r, gr_col, 0.82 if radar_boost_left > 0.0 else 0.55)
		if aewc_on_station or aewc_airborne:
			var ae_r := clampi(roundi(sensor_range_m * px_per_m), gr_r, int(max_r))
			_draw_circle_outline(img, cx, cy, ae_r, Color(0.22, 0.96, 1.0, 1.0), 0.82)

	var boost_fx := maxf(scan_boost, 0.35 if radar_boost_left > 0.0 else 0.0)
	for ti in range(1, 7):
		var frac := 1.0 - float(ti) / 7.0
		var a := sweep_rad - float(ti) * 0.085
		_draw_line(img, cx, cy, cx + roundi(cos(a) * max_r), cy + roundi(sin(a) * max_r), primary, frac * (0.34 + boost_fx * 0.30))
	_draw_line(img, cx, cy, cx + roundi(cos(sweep_rad) * max_r), cy + roundi(sin(sweep_rad) * max_r), primary.lightened(0.42), 1.0)

	if scan_boost > 0.02 or radar_boost_left > 0.0:
		var pr := fmod(1.0 - scan_boost, 0.35) / 0.35 if scan_boost > 0.02 else fposmod(sweep_rad / TAU, 1.0)
		var pulse_r := roundi(max_r * clampf(pr, 0.06, 1.0))
		var pa := scan_boost * 0.94 if scan_boost > 0.02 else 0.44
		_draw_circle_outline(img, cx, cy, pulse_r, Color(0.68, 1.0, 0.94, 1.0), pa)

	_draw_disc(img, cx, cy, 3, Color(0.42, 1.0, 0.66, 1.0))

	if mode_index == 0:
		var dk_ofs := Vector2(DK1_WORLD_X - ISLAND_REF_X, DK1_WORLD_Z - ISLAND_REF_Z) * px_per_m
		if dk_ofs.length() > clamp_r:
			dk_ofs = dk_ofs.normalized() * clamp_r
		var dk_pt := center + dk_ofs
		var dx := roundi(dk_pt.x)
		var dy := roundi(dk_pt.y)
		img.fill_rect(Rect2i(dx - 3, dy - 3, 6, 6), Color(1.0, 0.82, 0.24, 1.0))
		_draw_text(img, "DK1/15", clampi(dx - 38, 6, PPI_SIZE - 42), clampi(dy - 10, 24, PPI_SIZE - 26), Color(1.0, 0.84, 0.32, 1.0))

	if mode_index != 1:
		var cq_ofs := Vector2(aux_pos.x - ISLAND_REF_X, aux_pos.y - ISLAND_REF_Z) * px_per_m
		if cq_ofs.length() <= clamp_r:
			var cq_pt := center + cq_ofs
			var qx := roundi(cq_pt.x)
			var qy := roundi(cq_pt.y)
			_draw_disc(img, qx, qy, 2, Color(0.38, 1.0, 0.58, 1.0))
			if mode_index == 2:
				_draw_text(img, "CQ-01", clampi(qx + 5, 6, PPI_SIZE - 36), clampi(qy - 3, 24, PPI_SIZE - 26), Color(0.48, 1.0, 0.68, 1.0))

	for ui: int in range(friendly_units.size()):
		var uv: Variant = friendly_units[ui]
		if not (uv is Dictionary):
			continue
		var u := uv as Dictionary
		var uid := str(u.get("id", ""))
		var dom := str(u.get("domain", "SEA"))
		var short_nm := str(u.get("short_name", uid.to_upper())).left(8)
		var upos: Vector3 = u.get("pos", Vector3.ZERO) as Vector3
		var u_active := bool(u.get("active", false))

		var uofs := Vector2(upos.x - ISLAND_REF_X, upos.z - ISLAND_REF_Z) * px_per_m
		if uofs.length() > clamp_r:
			if (dom == "AIR" and u_active) or uid == "csb8002" or uid == "kilo636" or uid == "hq571":
				uofs = uofs.normalized() * clamp_r
			else:
				continue
		var bp := center + uofs
		var bx := roundi(bp.x)
		var by := roundi(bp.y)

		if dom == "AIR":
			var is_aewc := (uid == "c295_aewc")
			var is_c295 := (uid == "c295m")
			var acol := Color(0.20, 0.98, 1.0, 1.0) if is_aewc else (Color(0.56, 0.96, 1.0, 1.0) if is_c295 else (Color(0.34, 1.0, 0.58, 1.0) if uid == "uav01" else Color(0.46, 0.92, 0.86, 1.0)))
			if not u_active:
				acol = Color(acol.r * 0.65, acol.g * 0.72, acol.b * 0.78, 1.0)
			if mode_index == 1:
				_draw_air_tri(img, bx, by, 3 if u_active else 2, acol)
				if is_aewc and (aewc_on_station or u_active):
					_draw_circle_outline(img, bx, by, 6, Color(0.24, 1.0, 1.0, 1.0), 0.88)
				if u_active or is_aewc or is_c295:
					var lbl_a := short_nm if not u_active else "%s %dM" % [short_nm, roundi(float(u.get("alt_m", 0.0)))]
					var lo_y := -8 if is_aewc else (8 if is_c295 else -3)
					_draw_text(img, lbl_a, clampi(bx + 6, 6, PPI_SIZE - 56), clampi(by + lo_y, 24, PPI_SIZE - 26), acol)
			elif u_active:
				_draw_air_tri(img, bx, by, 3, acol)
				_draw_text(img, short_nm, clampi(bx + 5, 6, PPI_SIZE - 48), clampi(by - 4, 24, PPI_SIZE - 26), acol)
			elif mode_index == 2 and (is_aewc or is_c295 or uid == "uav01"):
				_draw_air_tri(img, bx, by, 2, acol)
		elif dom == "SUB":
			var scol := Color(0.24, 0.96, 1.0, 1.0)
			_draw_diamond(img, bx, by, 3 if mode_index != 1 else 2, scol)
			if mode_index == 2:
				_draw_circle_outline(img, bx, by, 6, scol, 0.76)
				var sub_lbl := "HQ-182 -%dM" % roundi(sub_depth_m) if sub_depth_m > 1.0 else "HQ-182"
				_draw_text(img, sub_lbl, clampi(bx - 36, 6, PPI_SIZE - 60), clampi(by + 7, 24, PPI_SIZE - 26), scol)
			elif mode_index == 0:
				_draw_text(img, "HQ-182", clampi(bx - 34, 6, PPI_SIZE - 44), clampi(by + 7, 24, PPI_SIZE - 26), scol)
		else:
			var is_csb := (uid == "csb8002" or uid == "csb8005")
			var is_571 := (uid == "hq571")
			var n_col := Color(0.32, 0.88, 1.0, 1.0) if is_csb else (Color(0.96, 0.84, 0.34, 1.0) if is_571 else primary)
			if mode_index == 1:
				if is_csb or is_571:
					_draw_disc(img, bx, by, 2, n_col)
			else:
				if is_csb:
					img.fill_rect(Rect2i(bx - 3, by - 3, 6, 6), n_col)
					_draw_circle_outline(img, bx, by, 6, n_col, 0.72)
					var csb_y := -10 if uid == "csb8005" else 2
					_draw_text(img, short_nm, clampi(bx + 6, 6, PPI_SIZE - 54), clampi(by + csb_y, 24, PPI_SIZE - 26), n_col)
				elif is_571:
					_draw_disc(img, bx, by, 3, n_col)
					_draw_text(img, "HQ-571", clampi(bx + 5, 6, PPI_SIZE - 44), clampi(by - 3, 24, PPI_SIZE - 26), n_col)
				else:
					_draw_disc(img, bx, by, 2, n_col)
					if mode_index == 2 and uid == "hq375":
						_draw_text(img, short_nm, clampi(bx + 5, 6, PPI_SIZE - 44), clampi(by + 6, 24, PPI_SIZE - 26), n_col)

	var t_cnt := c4isr_tracks.size()
	for ti: int in range(t_cnt):
		var tr_v: Variant = c4isr_tracks[ti]
		if not (tr_v is Dictionary):
			continue
		var tr := tr_v as Dictionary
		var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
		var tofs := Vector2(tp.x - ISLAND_REF_X, tp.z - ISLAND_REF_Z) * px_per_m
		if tofs.length() > clamp_r:
			tofs = tofs.normalized() * clamp_r
		var tbp := center + tofs
		var tx := roundi(tbp.x)
		var ty := roundi(tbp.y)
		var iff_s := str(tr.get("iff", "UNKNOWN"))
		var tdom := str(tr.get("domain", "AIR"))
		var tcol := Color(1.0, 0.26, 0.20, 1.0) if iff_s == "HOSTILE" else (Color(0.30, 1.0, 0.56, 1.0) if iff_s == "CIVIL_SAFE" else Color(1.0, 0.82, 0.20, 1.0))

		var hdg_rad := deg_to_rad(float(tr.get("heading_deg", 180.0)))
		_draw_line(img, tx, ty, tx + roundi(sin(hdg_rad) * 10.0), ty - roundi(cos(hdg_rad) * 10.0), tcol, 1.0)
		_draw_diamond(img, tx, ty, 3, tcol)
		_draw_circle_outline(img, tx, ty, 6, tcol, 0.85)
		var t_cs := str(tr.get("callsign", "TRK")).left(7)
		var t_lbl := "%s %dM" % [t_cs, roundi(float(tr.get("alt_m", 0.0)))] if tdom == "AIR" else t_cs
		var lx := tx + 6 if tx < PPI_SIZE - 62 else tx - 56
		_draw_text(img, t_lbl, clampi(lx, 6, PPI_SIZE - 56), clampi(ty - 3, 24, PPI_SIZE - 26), tcol)

	for mi: int in range(active_missiles.size()):
		var mv: Variant = active_missiles[mi]
		if not (mv is Vector3):
			continue
		var mp := mv as Vector3
		var mofs := Vector2(mp.x - ISLAND_REF_X, mp.z - ISLAND_REF_Z) * px_per_m
		if mofs.length() > clamp_r:
			mofs = mofs.normalized() * clamp_r
		var mbp := center + mofs
		var mx := roundi(mbp.x)
		var my := roundi(mbp.y)
		var mcol := Color(1.0, 0.42, 0.14, 1.0)
		_draw_disc(img, mx, my, 3, Color(1.0, 0.90, 0.36, 1.0))
		_draw_circle_outline(img, mx, my, 5, mcol, 1.0)
		_draw_text(img, "MSL", clampi(mx + 6, 6, PPI_SIZE - 24), clampi(my - 3, 24, PPI_SIZE - 26), mcol)

	# Crisp Header & Live Telemetry Footer
	var hdr_bg := Color(0.24, 0.05, 0.05, 1.0) if alert_level >= 2 else (Color(0.18, 0.14, 0.03, 1.0) if alert_level == 1 else Color(0.02, 0.10, 0.12, 1.0))
	img.fill_rect(Rect2i(0, 0, PPI_SIZE, 20), hdr_bg)
	_draw_text(img, title, 8, 7, primary)
	_draw_text(img, clock_str, PPI_SIZE - 38, 7, Color(0.86, 0.98, 1.0, 1.0))

	img.fill_rect(Rect2i(0, PPI_SIZE - 18, PPI_SIZE, 18), Color(0.02, 0.09, 0.10, 1.0))
	var footer := ""
	if radar_boost_left > 0.5 or scan_boost > 0.05:
		footer = "QUET 3.1KM (%dS) | %d TRK | %s" % [
			maxi(1, roundi(radar_boost_left)),
			t_cnt,
			(c4isr_pkt_id if not c4isr_pkt_id.is_empty() else aewc_link_status).left(8),
		]
	else:
		footer = "C4ISR %.1fKM | %d TRK | %s" % [
			sensor_range_m / 1000.0,
			t_cnt,
			(c4isr_pkt_id if not c4isr_pkt_id.is_empty() else aewc_link_status).left(8),
		]
	_draw_text(img, footer, 8, PPI_SIZE - 12, Color(0.76, 1.0, 0.88, 1.0))
	var border_col := Color(1.0, 0.34, 0.24, 1.0) if alert_level >= 2 else primary
	_draw_rect_outline(img, 1, 1, PPI_SIZE - 2, PPI_SIZE - 2, border_col, 2)

	tex.update(img)


func _update_ppi_screens(only_idx: int = -1) -> void:
	if _ppi_imgs.is_empty():
		return
	var clock_s := "06:45"
	var a_pos := Vector2(106.0, -16.5)
	var sub_depth := 0.0
	var boost_left := 0.0
	if _game_state != null:
		if _game_state.has_method("get_time_string"):
			clock_s = str(_game_state.call("get_time_string"))
		var ap_v: Variant = _game_state.get("aux_pos")
		if ap_v is Vector2:
			a_pos = ap_v as Vector2
		sub_depth = maxf(0.0, float(_game_state.get("sub_depth")))
		boost_left = maxf(0.0, float(_game_state.get("radar_long_scan_timer")))

	var f_units: Array = _EMPTY_ARR
	var c4_tracks: Array = _EMPTY_ARR
	var msl_pos: Array = _EMPTY_ARR
	var c4_pkt := ""
	var sens_rng := 2250.0
	var grnd_rng := 2250.0
	var aewc_on_st := false
	var aewc_air := false
	var aewc_link := "STANDBY"
	var alert_lvl := 0

	if (_c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref)) and get_tree() != null:
		_c4isr_net_ref = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("get_c4isr_snapshot"):
		var snap_v: Variant = _c4isr_net_ref.call("get_c4isr_snapshot")
		if snap_v is Dictionary:
			var snap := snap_v as Dictionary
			var fv: Variant = snap.get("friendly_units", _EMPTY_ARR)
			if fv is Array:
				f_units = fv as Array
			var tv: Variant = snap.get("active_tracks", _EMPTY_ARR)
			if tv is Array:
				c4_tracks = tv as Array
			var dv: Variant = snap.get("defense_status", _EMPTY_DICT)
			if dv is Dictionary:
				var mv: Variant = (dv as Dictionary).get("active_missiles_pos", _EMPTY_ARR)
				if mv is Array:
					msl_pos = mv as Array
			var pv: Variant = snap.get("latest_hq_packet", _EMPTY_DICT)
			if pv is Dictionary and bool((pv as Dictionary).get("has_packet", false)):
				c4_pkt = str((pv as Dictionary).get("packet_id", ""))
			sens_rng = float(snap.get("sensor_range_m", 2250.0))
			grnd_rng = float(snap.get("ground_radar_range_m", 2250.0))
			aewc_on_st = bool(snap.get("aewc_on_station", false))
			aewc_air = bool(snap.get("aewc_airborne", false))
			aewc_link = str(snap.get("aewc_link_status", "STANDBY"))
			alert_lvl = int(snap.get("alert_level", 0))

	var boost := clampf(_scan_pulse_timer / 3.5, 0.0, 1.0)
	var start_i := 0 if only_idx < 0 else only_idx
	var end_i := _ppi_imgs.size() if only_idx < 0 else mini(only_idx + 1, _ppi_imgs.size())
	for i in range(start_i, end_i):
		var speed := 1.25 + float(i) * 0.35 + boost * 1.4
		var sweep_rad := fposmod(_sweep_t * speed + float(i) * 2.1, TAU)
		_render_ppi_console(
			i, sweep_rad, boost, boost_left, a_pos, sub_depth, clock_s,
			f_units, c4_tracks, msl_pos, sens_rng, grnd_rng,
			aewc_on_st, aewc_air, aewc_link, alert_lvl, c4_pkt
		)
