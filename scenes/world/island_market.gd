extends Node3D
class_name IslandMarket

## V5.0 Wave 5 — Authentic Truong Sa Town Market ("Cho Thi Tran Truong Sa")
## Located at verified Golden Plot Pocket B: center (-83.0, 2.48, -179.0), hall 18.0m x 14.0m
## (x in [-92.0, -74.0], z in [-186.0, -172.0]), North welcome apron bridging to Main E-W Avenue
## South edge (z = -192.5, 9.0m curb opening x in [-87.5, -78.5]), South shaded tea veranda.
##
## Metal iOS 60 FPS Guardrails:
## - Strictly 0 dynamic lights (emissive overhead LED tube strips synced to GameState.night_factor)
## - ~10 Draw Calls total (<= 14 DC) via SurfaceTool vertex-colored ArrayMeshes + batch_static_meshes(95.0)
## - Matte PBR (roughness 0.72..0.84, metallic_specular 0.18..0.24), cast_shadow = OFF on stalls/props
## - ZERO Unicode emojis, 0 ObjectDB leaks on _exit_tree().

const MARKET_CENTER := Vector3(-83.0, 2.48, -179.0)
const LOCAL_GRASS_Y: float = -0.08 # World 2.40m relative to floor slab 2.48m

const MARKET_GREETINGS: PackedStringArray = [
	"[CHỢ TRƯỜNG SA] Cô Ba Hải Sản: Cá thu và mực ống tàu cá vừa cập Âu Tàu tươi rói, Thủ Trưởng thưởng thức nhé! (+15 Thể lực · Buff Hương Vị Chợ Đảo)",
	"[CHỢ TRƯỜNG SA] Chị Tư Rau Xanh: Rau muống và cải xanh vườn đảo sáng nay mơn mởn lắm, bà con biếu Thủ Trưởng thêm phần canh ngọt! (+15 Thể lực)",
	"[CHỢ TRƯỜNG SA] Chú Bảy Nước Mía: Mời Thủ Trưởng làm ly nước mía trà đá mát lạnh giữa gió biển Trường Sa cho khỏe người ạ! (+15 Thể lực)",
	"[CHỢ TRƯỜNG SA] Bà con Thị trấn phấn khởi trò chuyện cùng Thủ Trưởng bên sạp trái cây và hàng nhu yếu phẩm tàu HQ-571 mới mang ra! (+15 Thể lực)",
	"[CHỢ TRƯỜNG SA] Ngư dân Âu Tàu vừa ghé quầy ngư cụ mua dây thừng, ai nấy đều cảm ơn Thủ Trưởng và bộ đội chăm lo đời sống chu đáo! (+15 Thể lực)",
	"[CHỢ TRƯỜNG SA] Không khí chợ đảo rộn ràng tiếng cười quân dân, hoa Bàng Vuông tỏa bóng mát rượi hiên quán trà đá! (+15 Thể lực)",
]

var occluder_boxes: Array[AABB] = []

var _game_state: Node = null
var _led_mat: StandardMaterial3D = null
var _last_led_energy: float = -1.0
var _sign_tex: ImageTexture = null
var _sittable_anchors: Array[Marker3D] = []
var _interact_station: Node3D = null


class MarketInteractStation extends Node3D:
	var station_world_pos: Vector3 = Vector3(-83.0, 2.52, -178.5)
	var interact_radius: float = 4.8
	var _greet_cursor: int = 0

	func _ready() -> void:
		add_to_group("interactable_stations")
		add_to_group("market_stations")

	func get_interact_prompt() -> String:
		return "[E] Dạo Chợ & Trò Chuyện Bà Con"

	func get_interact_world_pos() -> Vector3:
		return station_world_pos

	func get_interact_radius() -> float:
		return interact_radius

	func trigger_interact() -> String:
		if GameState != null:
			GameState.add_stamina(15.0)
			GameState.apply_buff("Hương Vị Chợ Đảo Trường Sa", 120.0)
		var msg: String = MARKET_GREETINGS[_greet_cursor % MARKET_GREETINGS.size()]
		_greet_cursor += 1
		return msg


func _ready() -> void:
	position = MARKET_CENTER
	_game_state = get_node_or_null("/root/GameState")

	_build_floor_slabs_and_ramps()       # 2 DC after batch_static_meshes (tile_floor_vn + plaza)
	_build_roof_and_clerestory()         # 1 DC (cast_shadow = ON for authentic tropical hall shade)
	_build_steel_frame_and_drainage()    # 1 DC (columns, open trusses, purlins, archway frame, drain grates)
	_build_overhead_led_tubes()          # 1 DC (emissive night-synced LED fluorescent strips, 0 dynamic lights!)
	_build_stalls_counters_and_glass()   # 2 DC (8 stall counters/shelves + Stall 7 glass showcase)
	_build_all_stall_produce_and_props() # 1 DC (fish, squid, shrimp, Nhon Hoa scales, veggies, fruits, sacks, press, gear)
	_build_south_veranda_seating()       # 1 DC (2 low blue/red Vietnamese plastic tables + stools + 2 Sit & Chill anchors)
	_build_procedural_signboards()       # 1 DC (CHỢ THỊ TRẤN TRƯỜNG SA archway + 4 stall chalkboards/signs)
	_register_market_interact_station()

	# High clerestory roof monitor occluder (world Y in [7.55, 8.15], strictly above player & 3rd-person camera!)
	occluder_boxes.append(AABB(
		MARKET_CENTER + Vector3(-8.2, 5.08, -2.0),
		Vector3(16.4, 0.55, 4.0)
	))

	WorldBuilderUtils.batch_static_meshes(self, 95.0, true)
	_sync_led_glow(true)


func _exit_tree() -> void:
	_game_state = null
	_led_mat = null
	_sign_tex = null
	_sittable_anchors.clear()
	_interact_station = null
	occluder_boxes.clear()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sync_led_glow(false)


func get_draw_call_count() -> int:
	var dc := 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.visible and mi.mesh != null:
				dc += maxi(1, mi.mesh.get_surface_count())
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.visible and mmi.multimesh != null and mmi.multimesh.mesh != null:
				dc += maxi(1, mmi.multimesh.mesh.get_surface_count())
		for ch in cur.get_children():
			stack.push_back(ch)
	return dc


func _sync_led_glow(force: bool = false) -> void:
	if _led_mat == null:
		return
	var nf := 0.0
	var sf := 0.0
	if _game_state != null:
		nf = float(_game_state.get("night_factor"))
		sf = float(_game_state.get("storm_factor"))
	var glow := clampf(nf * 1.15 + sf * 0.30, 0.0, 1.0)
	var target_e := lerpf(0.14, 3.60, glow)
	if force or absf(target_e - _last_led_energy) > 0.008:
		_last_led_energy = target_e
		_led_mat.emission_energy_multiplier = target_e


# ==============================================================================
# 1. CEMENT-TILED FLOOR SLAB, NORTH WELCOME APRON, SOUTH VERANDA & BEVELED RAMPS
# ==============================================================================

func _build_floor_slabs_and_ramps() -> void:
	var m_tile := WorldBuilderUtils.get_mat("tile_floor_vn")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")

	# Main Market Hall cement-tiled floor slab: local x in [-9.0, +9.0], z in [-7.0, +7.0] (18m x 14m), top Y = 0.0 (world 2.48m)
	# Beveled 0.40m curbs on West & East edges (bitmask 3 = -X | +X)
	WorldBuilderUtils.add_slab_with_beveled_curbs(
		self, -9.0, 9.0, -7.0, 7.0, 0.0, 0.14, m_tile, LOCAL_GRASS_Y, 0.40, 3
	)

	# North welcome apron connecting Hall North entry (z = -7.0) seamlessly to Main E-W Avenue South edge (z = -13.48 -> world -192.48)
	# Width = 9.0m (local x in [-4.5, +4.5] -> world [-87.5, -78.5], matching curb opening!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(
		self, -4.5, 4.5, -13.48, -7.0, 0.0, 0.12, m_plaza, LOCAL_GRASS_Y, 0.40, 3
	)
	# Smooth 0.40m beveled approach ramps on flanking North hall edges outside the 9.0m apron
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-6.75, LOCAL_GRASS_Y, -7.40), Vector3(-6.75, 0.0, -7.0), 4.5, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3( 6.75, LOCAL_GRASS_Y, -7.40), Vector3( 6.75, 0.0, -7.0), 4.5, 0.14)

	# South veranda apron for Stall 7 sugarcane / iced-tea plastic tables & stools (world z in [-172.0, -167.8])
	WorldBuilderUtils.add_slab_with_beveled_curbs(
		self, -6.5, 6.5, 7.0, 11.2, 0.0, 0.12, m_plaza, LOCAL_GRASS_Y, 0.40, 11
	)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-7.75, LOCAL_GRASS_Y, 7.40), Vector3(-7.75, 0.0, 7.0), 2.5, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3( 7.75, LOCAL_GRASS_Y, 7.40), Vector3( 7.75, 0.0, 7.0), 2.5, 0.14)


# ==============================================================================
# 2. 2-TIER CLERESTORY CORRUGATED METAL ROOF (4.15m..5.58m VENTILATED HEIGHT)
# ==============================================================================

func _build_roof_and_clerestory() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_blue := Color(0.20, 0.44, 0.68)
	var c_blue_rib := Color(0.16, 0.37, 0.59)
	var c_red := Color(0.72, 0.24, 0.18)
	var c_red_rib := Color(0.60, 0.19, 0.14)
	var c_soffit := Color(0.74, 0.77, 0.80)
	var c_fascia := Color(0.86, 0.87, 0.85)
	var c_gutter := Color(0.46, 0.50, 0.54)

	var z_min := -7.65
	var z_max := 7.65
	var len_z := z_max - z_min
	var slab_t := 0.11

	# Lower Tier Pitched Roof Slopes (West & East wings leaving open ventilated clerestory gap x in [-2.05, +2.05]!)
	# Outer eave: |x| = 9.70m, y = 4.18m  -->  Inner upper edge: |x| = 2.05m, y = 4.96m
	for side: float in [-1.0, 1.0]:
		var x_out := side * 9.70
		var y_out := 4.18
		var x_in := side * 2.05
		var y_in := 4.96
		var drop := Vector3(0.0, -slab_t, 0.0)

		var p_on := Vector3(x_out, y_out, z_min)
		var p_os := Vector3(x_out, y_out, z_max)
		var p_in := Vector3(x_in, y_in, z_min)
		var p_is := Vector3(x_in, y_in, z_max)

		# Top pitched surface + underside soffit + 4 rim fascias
		if side < 0.0:
			_st_quad_vc(st, p_on, p_in, p_is, p_os, c_blue)
			_st_quad_vc(st, p_os + drop, p_is + drop, p_in + drop, p_on + drop, c_soffit)
			_st_quad_vc(st, p_os, p_os + drop, p_on + drop, p_on, c_fascia)
			_st_quad_vc(st, p_in, p_in + drop, p_is + drop, p_is, c_fascia)
			_st_quad_vc(st, p_on, p_on + drop, p_in + drop, p_in, c_fascia)
			_st_quad_vc(st, p_is, p_is + drop, p_os + drop, p_os, c_fascia)
		else:
			_st_quad_vc(st, p_in, p_on, p_os, p_is, c_blue)
			_st_quad_vc(st, p_is + drop, p_os + drop, p_on + drop, p_in + drop, c_soffit)
			_st_quad_vc(st, p_on, p_on + drop, p_os + drop, p_os, c_fascia)
			_st_quad_vc(st, p_is, p_is + drop, p_in + drop, p_in, c_fascia)
			_st_quad_vc(st, p_in, p_in + drop, p_on + drop, p_on, c_fascia)
			_st_quad_vc(st, p_os, p_os + drop, p_is + drop, p_is, c_fascia)

		# Crisp standing-seam corrugated metal ribs running flush atop the blue roof slope every 1.15m along Z!
		# West (side=-1): +0.1016 rad sloping up toward ridge; East (side=+1): -0.1016 rad sloping down toward eave.
		var slope_vec := Vector3(x_out - x_in, y_out - y_in, 0.0)
		var slope_len := slope_vec.length()
		var slope_ang := atan2(y_in - y_out, absf(x_out - x_in)) * (-side)
		var mid_x := (x_out + x_in) * 0.5
		var mid_y := (y_out + y_in) * 0.5 + 0.032
		for ri in range(13):
			var rz := lerpf(z_min + 0.45, z_max - 0.45, float(ri) / 12.0)
			_st_box_vc(st, Vector3(mid_x, mid_y, rz), Vector3(slope_len - 0.06, 0.055, 0.085), c_blue_rib, Vector3(0.0, 0.0, slope_ang))

		# Rainwater eave gutter box along outer edge
		_st_box_vc(st, Vector3(side * 9.76, y_out - 0.08, 0.0), Vector3(0.14, 0.14, len_z + 0.08), c_gutter)

	# Upper Raised Clerestory Monitor Roof (Terracotta-Red Corrugated Cap, height 5.20m..5.58m!)
	# Overlaps horizontally beyond lower opening (|x| = 2.65m > 2.05m) to block tropical rain while venting hot air!
	var mz_min := -7.55
	var mz_max := 7.55
	var m_eave_x := 2.68
	var m_eave_y := 5.22
	var m_ridge_y := 5.58
	var m_drop := Vector3(0.0, -0.09, 0.0)

	var r_n := Vector3(0.0, m_ridge_y, mz_min)
	var r_s := Vector3(0.0, m_ridge_y, mz_max)
	var mw_n := Vector3(-m_eave_x, m_eave_y, mz_min)
	var mw_s := Vector3(-m_eave_x, m_eave_y, mz_max)
	var me_n := Vector3( m_eave_x, m_eave_y, mz_min)
	var me_s := Vector3( m_eave_x, m_eave_y, mz_max)

	# West & East upper monitor pitched slopes + soffits + gable rims
	_st_quad_vc(st, mw_n, r_n, r_s, mw_s, c_red)
	_st_quad_vc(st, mw_s + m_drop, r_s + m_drop, r_n + m_drop, mw_n + m_drop, c_soffit)
	_st_quad_vc(st, r_n, me_n, me_s, r_s, c_red)
	_st_quad_vc(st, r_s + m_drop, me_s + m_drop, me_n + m_drop, r_n + m_drop, c_soffit)
	_st_quad_vc(st, mw_s, mw_s + m_drop, mw_n + m_drop, mw_n, c_fascia)
	_st_quad_vc(st, me_n, me_n + m_drop, me_s + m_drop, me_s, c_fascia)
	_st_quad_vc(st, mw_n, mw_n + m_drop, r_n + m_drop, r_n, c_fascia)
	_st_quad_vc(st, r_n, r_n + m_drop, me_n + m_drop, me_n, c_fascia)
	_st_quad_vc(st, r_s, r_s + m_drop, mw_s + m_drop, mw_s, c_fascia)
	_st_quad_vc(st, me_s, me_s + m_drop, r_s + m_drop, r_s, c_fascia)

	# Upper monitor corrugated ribs + crisp white ridge cap beam
	var m_slope_len := Vector2(m_eave_x, m_ridge_y - m_eave_y).length()
	var m_slope_ang := atan2(m_ridge_y - m_eave_y, m_eave_x)
	for ri in range(11):
		var rz := lerpf(mz_min + 0.5, mz_max - 0.5, float(ri) / 10.0)
		_st_box_vc(st, Vector3(-m_eave_x * 0.5, (m_eave_y + m_ridge_y) * 0.5 + 0.025, rz), Vector3(m_slope_len - 0.08, 0.045, 0.075), c_red_rib, Vector3(0.0, 0.0,  m_slope_ang))
		_st_box_vc(st, Vector3( m_eave_x * 0.5, (m_eave_y + m_ridge_y) * 0.5 + 0.025, rz), Vector3(m_slope_len - 0.08, 0.045, 0.075), c_red_rib, Vector3(0.0, 0.0, -m_slope_ang))
	_st_box_vc(st, Vector3(0.0, m_ridge_y + 0.045, 0.0), Vector3(0.28, 0.11, (mz_max - mz_min) + 0.14), c_fascia)

	# Rain canopy overhang sheltering Stall 7 & South tea veranda edge (z = +6.72 .. +8.44, tied to South steel frame!)
	_st_box_vc(st, Vector3(0.0, 3.61, 7.58), Vector3(13.2, 0.09, 1.72), c_blue, Vector3(0.14, 0.0, 0.0))
	_st_box_vc(st, Vector3(0.0, 3.49, 8.44), Vector3(13.28, 0.14, 0.07), c_fascia)

	var roof_mat := _make_vc_matte_mat(0.76, 0.12, 0.22, "corrugated_metal", 0.55)
	var mesh := st.commit()
	mesh.surface_set_material(0, roof_mat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketClerestoryRoof"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 3. STEEL COLUMNS, OPEN TRIANGULAR TRUSSES, ARCHWAY FRAME & DRAINAGE GRATES
# ==============================================================================

func _build_steel_frame_and_drainage() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_steel := Color(0.42, 0.46, 0.50)
	var c_steel_dk := Color(0.30, 0.34, 0.38)
	var c_plinth := Color(0.66, 0.67, 0.65)
	var c_arch_red := Color(0.68, 0.14, 0.13)
	var c_arch_gold := Color(0.84, 0.68, 0.20)
	var c_drain := Color(0.24, 0.27, 0.29)
	var c_drain_bar := Color(0.38, 0.41, 0.43)

	var col_zs: Array[float] = [-6.75, -2.25, 2.25, 6.75]
	var col_x := 8.75

	# 8 Painted Grey Steel Perimeter Columns + Grounded Concrete Pedestal Shoes + Layer-1 Colliders
	var col_body := StaticBody3D.new()
	col_body.name = "MarketColumnsCollider"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	add_child(col_body)
	var col_shape := BoxShape3D.new()
	col_shape.size = Vector3(0.30, 4.20, 0.30)

	for cz: float in col_zs:
		for side: float in [-1.0, 1.0]:
			var cx := side * col_x
			# Grounded concrete collar shoe (0.48m tall) + steel H-column up to eave (4.22m)
			_st_box_vc(st, Vector3(cx, 0.24, cz), Vector3(0.38, 0.48, 0.38), c_plinth)
			_st_box_vc(st, Vector3(cx, 2.34, cz), Vector3(0.22, 3.84, 0.22), c_steel)
			# Decorative gusset knee-brace tying column into bottom truss chord
			_st_strut_vc(st, Vector3(cx, 3.45, cz), Vector3(cx - side * 0.95, 4.10, cz), 0.045, c_steel_dk)

			var cs := CollisionShape3D.new()
			cs.shape = col_shape
			cs.position = Vector3(cx, 2.10, cz)
			col_body.add_child(cs)

		# Open Triangular Steel Roof Truss spanning full 17.5m width at each bay!
		var y_bot := 4.10
		# Continuous bottom tie chord
		_st_box_vc(st, Vector3(0.0, y_bot, cz), Vector3(17.5, 0.11, 0.11), c_steel)
		# Top sloped rafters following lower roof pitch (|x| = 8.75 y=4.22 -> |x| = 2.05 y=4.90)
		_st_strut_vc(st, Vector3(-8.75, 4.22, cz), Vector3(-2.05, 4.90, cz), 0.052, c_steel)
		_st_strut_vc(st, Vector3( 8.75, 4.22, cz), Vector3( 2.05, 4.90, cz), 0.052, c_steel)
		# Clerestory monitor posts & mini upper triangular truss
		_st_strut_vc(st, Vector3(-2.05, y_bot, cz), Vector3(-2.05, 5.22, cz), 0.048, c_steel_dk)
		_st_strut_vc(st, Vector3( 2.05, y_bot, cz), Vector3( 2.05, 5.22, cz), 0.048, c_steel_dk)
		_st_strut_vc(st, Vector3(-2.05, 5.22, cz), Vector3( 0.00, 5.52, cz), 0.044, c_steel)
		_st_strut_vc(st, Vector3( 2.05, 5.22, cz), Vector3( 0.00, 5.52, cz), 0.044, c_steel)
		_st_strut_vc(st, Vector3(-2.05, 5.18, cz), Vector3( 2.05, 5.18, cz), 0.036, c_steel_dk)
		_st_strut_vc(st, Vector3( 0.00, 5.18, cz), Vector3( 0.00, 5.52, cz), 0.034, c_steel_dk)
		# Open triangular web diagonals (authentic steel market roof truss look!)
		var nodes_x: Array[float] = [2.05, 3.70, 5.40, 7.10, 8.75]
		for side: float in [-1.0, 1.0]:
			for ni in range(nodes_x.size() - 1):
				var xa := nodes_x[ni]
				var xb := nodes_x[ni + 1]
				var ya := lerpf(4.90, 4.22, (xa - 2.05) / (8.75 - 2.05))
				var yb := lerpf(4.90, 4.22, (xb - 2.05) / (8.75 - 2.05))
				# Vertical web post + diagonal brace
				_st_strut_vc(st, Vector3(side * xa, y_bot, cz), Vector3(side * xa, ya, cz), 0.030, c_steel_dk)
				_st_strut_vc(st, Vector3(side * xa, ya, cz), Vector3(side * xb, y_bot, cz), 0.028, c_steel_dk)
				if ni == nodes_x.size() - 2:
					_st_strut_vc(st, Vector3(side * xb, yb, cz), Vector3(side * xa, y_bot, cz), 0.026, c_steel_dk)

	# Longitudinal steel eave beams & roof purlins tying all 4 trusses together
	for px: float in [-8.75, -6.20, -3.80, -2.05, 2.05, 3.80, 6.20, 8.75]:
		var py := lerpf(4.90, 4.22, (absf(px) - 2.05) / (8.75 - 2.05))
		_st_box_vc(st, Vector3(px, py - 0.04, 0.0), Vector3(0.10, 0.12, 14.2), c_steel_dk)
	# Clerestory side horizontal wind-louvre rails
	for side: float in [-1.0, 1.0]:
		_st_box_vc(st, Vector3(side * 2.05, 5.04, 0.0), Vector3(0.06, 0.05, 14.2), c_steel)
	# Overhead steel hanger purlin spanning truss bays Z = 2.25..6.75 at Y = 4.10m to support Stall 7 beverage signboard rods
	_st_box_vc(st, Vector3(4.64, 4.10, 4.50), Vector3(0.07, 0.08, 4.50), c_steel_dk)

	# Structural steel support for South Veranda Rain Canopy (0 extra DC: tied into South columns, truss & grounded corner posts!)
	_st_box_vc(st, Vector3(0.0, 3.67, 6.75), Vector3(17.5, 0.12, 0.12), c_steel) # Full-span ledger beam into SW/SE columns
	_st_box_vc(st, Vector3(0.0, 3.43, 8.30), Vector3(13.1, 0.10, 0.10), c_steel_dk) # Outer veranda canopy purlin
	for cx_c: float in [-6.30, -3.50, 0.0, 3.50, 6.30]:
		_st_strut_vc(st, Vector3(cx_c, 4.10, 6.75), Vector3(cx_c, 3.67, 6.75), 0.036, c_steel)    # Hanger from South truss
		_st_strut_vc(st, Vector3(cx_c, 3.67, 6.75), Vector3(cx_c, 3.43, 8.30), 0.038, c_steel_dk) # Sloped rafter under canopy
		_st_strut_vc(st, Vector3(cx_c, 4.10, 6.75), Vector3(cx_c, 3.46, 8.26), 0.022, c_steel)    # Cantilever tension tie-rod
	var veranda_post_shape := BoxShape3D.new()
	veranda_post_shape.size = Vector3(0.24, 3.50, 0.24)
	for side: float in [-1.0, 1.0]:
		var vx := side * 6.30 # Veranda outer corners: > 3.1m clear of tea tables (+/-2.4) & > 2.5m clear of aisle!
		_st_box_vc(st, Vector3(vx, 0.21, 8.30), Vector3(0.32, 0.42, 0.32), c_plinth)
		_st_box_vc(st, Vector3(vx, 1.95, 8.30), Vector3(0.16, 3.06, 0.16), c_steel)
		_st_strut_vc(st, Vector3(vx, 2.85, 8.30), Vector3(vx, 3.54, 7.60), 0.030, c_steel_dk)
		var vp_col := CollisionShape3D.new()
		vp_col.shape = veranda_post_shape
		vp_col.position = Vector3(vx, 1.75, 8.30)
		col_body.add_child(vp_col)

	# North Market Welcome Archway Frame (z = -7.0 -> world -186.0) framing the 5.6m signboard!
	for side: float in [-1.0, 1.0]:
		var ax := side * 3.15
		_st_box_vc(st, Vector3(ax, 0.28, -7.02), Vector3(0.46, 0.56, 0.46), c_plinth)
		_st_box_vc(st, Vector3(ax, 2.28, -7.02), Vector3(0.30, 3.55, 0.30), c_arch_red)
		_st_box_vc(st, Vector3(ax, 3.92, -7.02), Vector3(0.38, 0.16, 0.38), c_arch_gold)
		# Slim collider for archway piers (6.0m wide clear entry opening between them!)
		var ap_col := CollisionShape3D.new()
		ap_col.shape = col_shape
		ap_col.position = Vector3(ax, 2.10, -7.02)
		col_body.add_child(ap_col)

	# Solid signboard backing cabinet beam spanning archway piers at y = 3.68m
	_st_box_vc(st, Vector3(0.0, 3.68, -7.02), Vector3(6.16, 1.38, 0.22), c_arch_red)
	_st_box_vc(st, Vector3(0.0, 4.40, -7.02), Vector3(6.32, 0.10, 0.30), c_arch_gold)
	_st_box_vc(st, Vector3(0.0, 2.96, -7.02), Vector3(6.28, 0.09, 0.28), c_arch_gold)

	# Festive colorful market pennant flags along North veranda evenly spanning both wings + continuous string line!
	var pen_cols: Array[Color] = [
		Color(0.84, 0.18, 0.16), Color(0.94, 0.76, 0.18),
		Color(0.18, 0.56, 0.78), Color(0.24, 0.66, 0.34),
	]
	for side_s: float in [-1.0, 1.0]:
		_st_box_vc(st, Vector3(side_s * 5.915, 4.07, -7.02), Vector3(5.67, 0.022, 0.022), c_steel_dk)
		_st_box_vc(st, Vector3(side_s * 8.75, 4.115, -7.02), Vector3(0.022, 0.09, 0.022), c_steel_dk)
	for pi in range(10):
		var px_f := lerpf(-8.0, -3.6, float(pi) / 4.0) if pi < 5 else lerpf(3.6, 8.0, float(pi - 5) / 4.0)
		var pc := pen_cols[pi % pen_cols.size()]
		_st_box_vc(st, Vector3(px_f, 3.94, -7.02), Vector3(0.34, 0.26, 0.03), pc)

	# Perimeter Wet-Market Drainage Slot Border + Cast-Iron Slotted Grates (flush at Y = 0.008m!)
	# West & East drainage gutters (x = +/-8.42) + North/South curb drains
	for side: float in [-1.0, 1.0]:
		_st_box_vc(st, Vector3(side * 8.42, 0.006, 0.0), Vector3(0.28, 0.012, 13.5), c_drain)
		for gi in range(28):
			var gz := lerpf(-6.5, 6.5, float(gi) / 27.0)
			_st_box_vc(st, Vector3(side * 8.42, 0.014, gz), Vector3(0.24, 0.008, 0.10), c_drain_bar)
	# Central floor wash-down drain strips flanking the wide walkway (x = +/-3.85)
	for side: float in [-1.0, 1.0]:
		_st_box_vc(st, Vector3(side * 3.88, 0.005, 0.0), Vector3(0.16, 0.010, 12.6), c_drain)
		for gi in range(20):
			var gz := lerpf(-6.0, 6.0, float(gi) / 19.0)
			_st_box_vc(st, Vector3(side * 3.88, 0.012, gz), Vector3(0.13, 0.006, 0.09), c_drain_bar)

	var frame_mat := _make_vc_matte_mat(0.78, 0.16, 0.22)
	var mesh := st.commit()
	mesh.surface_set_material(0, frame_mat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketSteelFrameAndDrainage"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 240.0
	mi.visibility_range_end_margin = 20.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 4. OVERHEAD WARM LED FLUORESCENT TUBE STRIPS (0 DYNAMIC LIGHTS!)
# ==============================================================================

func _build_overhead_led_tubes() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_tube := Color(1.0, 0.96, 0.84)
	# 6 suspended warm LED fluorescent tube fixtures over West & East stall aisles + 2 high central monitor tubes
	for sx: float in [-3.4, 3.4]:
		for sz: float in [-4.5, 0.0, 4.5]:
			_st_box_vc(st, Vector3(sx, 3.96, sz), Vector3(0.14, 0.06, 1.85), c_tube)
	for sz_c: float in [-3.2, 3.2]:
		_st_box_vc(st, Vector3(0.0, 4.98, sz_c), Vector3(0.16, 0.07, 2.20), c_tube)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.94, 0.88)
	mat.roughness = 0.62
	mat.metallic_specular = 0.20
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.90, 0.68)
	mat.emission_energy_multiplier = 0.18
	_led_mat = mat

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketOverheadLEDStrips"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 180.0
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 5. 8 DETAILED STALL COUNTERS, CERAMIC TILE TOPS, TIMBER TABLES & GLASS CASE
# ==============================================================================

func _build_stalls_counters_and_glass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_tile_w := Color(0.86, 0.88, 0.89)
	var c_tile_b := Color(0.68, 0.80, 0.86)
	var c_conc := Color(0.70, 0.71, 0.69)
	var c_wood := Color(0.56, 0.39, 0.23)
	var c_wood_lt := Color(0.68, 0.50, 0.30)
	var c_wood_dk := Color(0.40, 0.27, 0.15)
	var c_alum := Color(0.68, 0.72, 0.76)
	var c_steel := Color(0.34, 0.39, 0.45)

	# Unified StaticBody3D for all 8 stall counter colliders (leaving wide 8.4m aisle + 2.5m vendor lanes!)
	var stall_col_body := StaticBody3D.new()
	stall_col_body.name = "MarketStallsCollider"
	stall_col_body.collision_layer = 1
	stall_col_body.collision_mask = 0
	add_child(stall_col_body)
	var counter_shape := BoxShape3D.new()
	counter_shape.size = Vector3(1.50, 0.92, 2.42)

	var bay_zs: Array[float] = [-4.8, -1.6, 1.6, 4.8]
	for bz: float in bay_zs:
		for side: float in [-1.0, 1.0]:
			var cs := CollisionShape3D.new()
			cs.shape = counter_shape
			cs.position = Vector3(side * 5.05, 0.46, bz)
			stall_col_body.add_child(cs)

	# --- WEST ROW (local x = -5.15, facing East into aisle!) ---
	# STALLS 1 & 2 (z = -4.8, -1.6): White Ceramic-Tiled Seafood Counters w/ Grout Accent & Splashbacks
	for sz: float in [-4.8, -1.6]:
		# Solid tiled masonry base + ceramic slab top (y = 0.84m) + raised outer rim curbing
		_st_box_vc(st, Vector3(-5.20, 0.40, sz), Vector3(1.22, 0.80, 2.38), c_tile_w)
		_st_box_vc(st, Vector3(-5.20, 0.84, sz), Vector3(1.30, 0.08, 2.46), c_tile_w)
		# Pale coastal-blue ceramic trim band & tile grid strips along aisle-facing front wall
		_st_box_vc(st, Vector3(-4.58, 0.74, sz), Vector3(0.03, 0.12, 2.40), c_tile_b)
		_st_box_vc(st, Vector3(-4.58, 0.12, sz), Vector3(0.03, 0.14, 2.40), c_conc)
		for ti in range(5):
			var tz := lerpf(sz - 1.0, sz + 1.0, float(ti) / 4.0)
			_st_box_vc(st, Vector3(-4.58, 0.44, tz), Vector3(0.025, 0.62, 0.025), c_tile_b)
		# Low wooden slatted duckboard step right in front for fish basins
		_st_box_vc(st, Vector3(-4.26, 0.05, sz), Vector3(0.56, 0.08, 2.20), c_wood_dk)
		# Wooden stand for Stall 1 chalkboard price sign on North-aisle corner
		if is_equal_approx(sz, -4.8):
			_st_box_vc(st, Vector3(-4.62, 1.38, sz - 0.92), Vector3(0.07, 1.05, 0.07), c_wood_dk)
			_st_box_vc(st, Vector3(-4.62, 1.62, sz - 0.56), Vector3(0.07, 0.56, 0.94), c_wood_dk)

	# STALLS 3 & 4 (z = +1.6, +4.8): Timber Slat Vegetable Display Tables (Rau Xanh Vườn Đảo)
	for sz: float in [1.6, 4.8]:
		# 4 sturdy timber legs + horizontal stretcher rails
		for lx: float in [-5.74, -4.64]:
			for lz: float in [sz - 1.08, sz + 1.08]:
				_st_box_vc(st, Vector3(lx, 0.39, lz), Vector3(0.09, 0.78, 0.09), c_wood_dk)
		_st_box_vc(st, Vector3(-5.19, 0.24, sz), Vector3(1.12, 0.06, 2.22), c_wood_dk)
		# Slatted timber tabletop + slightly tilted front produce bin display lip
		for si in range(6):
			var sx := lerpf(-5.76, -4.62, float(si) / 5.0)
			_st_box_vc(st, Vector3(sx, 0.80, sz), Vector3(0.17, 0.05, 2.40), c_wood_lt if (si % 2 == 0) else c_wood)
		_st_box_vc(st, Vector3(-4.54, 0.85, sz), Vector3(0.05, 0.14, 2.42), c_wood_dk)
		# Low front basket shelf right along aisle edge
		_st_box_vc(st, Vector3(-4.28, 0.16, sz), Vector3(0.52, 0.06, 2.15), c_wood)
		for lz_s: float in [sz - 0.95, sz + 0.95]:
			_st_box_vc(st, Vector3(-4.28, 0.08, lz_s), Vector3(0.48, 0.16, 0.07), c_wood_dk)
		if is_equal_approx(sz, 1.6):
			_st_box_vc(st, Vector3(-4.62, 1.38, sz - 0.92), Vector3(0.07, 1.05, 0.07), c_wood_dk)
			_st_box_vc(st, Vector3(-4.62, 1.62, sz - 0.56), Vector3(0.07, 0.56, 0.94), c_wood_dk)

	# --- EAST ROW (local x = +5.15, facing West into aisle!) ---
	# STALL 8 (z = -4.8): Marine Gear & Fishing Supplies Rack (Quầy Vật Tư & Ngư Cụ)
	_st_box_vc(st, Vector3(5.20, 0.40, -4.8), Vector3(1.22, 0.80, 2.38), c_steel)
	_st_box_vc(st, Vector3(5.20, 0.83, -4.8), Vector3(1.30, 0.06, 2.44), c_wood)
	_st_box_vc(st, Vector3(4.26, 0.06, -4.8), Vector3(0.58, 0.10, 2.26), c_wood_dk)
	# Rear gear hanging upright frame behind Stall 8 (at x = +8.15, leaving vendor aisle wide open!)
	for gz: float in [-5.85, -3.75]:
		_st_box_vc(st, Vector3(8.15, 1.15, gz), Vector3(0.09, 2.30, 0.09), c_steel)
	_st_box_vc(st, Vector3(8.15, 2.22, -4.8), Vector3(0.09, 0.09, 2.20), c_steel)
	_st_box_vc(st, Vector3(8.15, 1.25, -4.8), Vector3(0.45, 0.06, 2.15), c_wood)

	# STALL 5 (z = -1.6): Fruit Display Stand (Trái Cây Đất Liền) + Banana Hanging Bar
	for lx: float in [4.64, 5.74]:
		for lz: float in [-2.68, -0.52]:
			_st_box_vc(st, Vector3(lx, 0.39, lz), Vector3(0.09, 0.78, 0.09), c_wood_dk)
	_st_box_vc(st, Vector3(5.19, 0.80, -1.6), Vector3(1.26, 0.07, 2.40), c_wood_lt)
	_st_box_vc(st, Vector3(4.56, 0.86, -1.6), Vector3(0.05, 0.14, 2.42), c_wood_dk)
	# Overhead wooden bar for hanging yellow banana hands
	for bz_p: float in [-2.65, -0.55]:
		_st_box_vc(st, Vector3(4.78, 1.48, bz_p), Vector3(0.06, 1.38, 0.06), c_wood_dk)
	_st_box_vc(st, Vector3(4.78, 2.16, -1.6), Vector3(0.07, 0.07, 2.22), c_wood_dk)
	# Chalkboard frame for Fruit & Mainland Goods
	_st_box_vc(st, Vector3(4.62, 1.38, -2.52), Vector3(0.07, 1.05, 0.07), c_wood_dk)
	_st_box_vc(st, Vector3(4.62, 1.62, -2.16), Vector3(0.07, 0.56, 0.94), c_wood_dk)

	# STALL 6 (z = +1.6): Mainland Groceries & Rice Sacks Counter + Rear Spice Shelves
	_st_box_vc(st, Vector3(5.20, 0.40, 1.6), Vector3(1.22, 0.80, 2.38), c_wood)
	_st_box_vc(st, Vector3(5.20, 0.83, 1.6), Vector3(1.28, 0.06, 2.44), c_wood_lt)
	_st_box_vc(st, Vector3(4.24, 0.06, 1.6), Vector3(0.62, 0.10, 2.25), c_wood_dk)
	# Rear grocery shelf unit at outer East edge (x = +8.15)
	_st_box_vc(st, Vector3(8.18, 0.95, 1.6), Vector3(0.46, 1.90, 2.20), c_wood_dk)
	for sh_y: float in [0.55, 1.15, 1.72]:
		_st_box_vc(st, Vector3(8.08, sh_y, 1.6), Vector3(0.52, 0.05, 2.16), c_wood_lt)

	# STALL 7 (z = +4.8): Sugarcane & Iced-Tea Counter + Aluminum Frame for Glass Showcase!
	_st_box_vc(st, Vector3(5.20, 0.42, 4.8), Vector3(1.18, 0.84, 2.38), c_tile_b)
	_st_box_vc(st, Vector3(5.20, 0.86, 4.8), Vector3(1.24, 0.06, 2.44), c_alum)
	# Slim aluminum corner posts & top frame for glass display showcase cabinet (y = 0.89..1.68, z = 3.85..5.05)
	for gx: float in [4.64, 5.42]:
		for gz: float in [3.85, 5.05]:
			_st_box_vc(st, Vector3(gx, 1.29, gz), Vector3(0.035, 0.80, 0.035), c_alum)
	_st_box_vc(st, Vector3(5.03, 1.69, 4.45), Vector3(0.82, 0.04, 1.24), c_alum)
	_st_box_vc(st, Vector3(5.03, 1.28, 4.45), Vector3(0.76, 0.03, 1.18), c_alum) # mid shelf inside glass cabinet
	# Overhead blue/gold beverage sign frame facing aisle + 2 vertical suspension rods up into roof truss beam (Y = 2.63..4.10m)
	_st_box_vc(st, Vector3(4.64, 2.35, 4.80), Vector3(0.07, 0.56, 1.56), c_alum)
	for rz_s: float in [4.22, 5.38]:
		_st_box_vc(st, Vector3(4.64, 3.365, rz_s), Vector3(0.032, 1.47, 0.032), c_steel)

	var cnt_mat := _make_vc_matte_mat(0.76, 0.06, 0.22)
	var mesh := st.commit()
	mesh.surface_set_material(0, cnt_mat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketStallCounters"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 140.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	add_child(mi)

	# Dedicated translucent glass showcase panels for Stall 7 (1 compact DC!)
	var st_g := SurfaceTool.new()
	st_g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_glass := Color(0.78, 0.90, 0.96, 0.36)
	_st_box_vc(st_g, Vector3(4.64, 1.29, 4.45), Vector3(0.02, 0.76, 1.16), c_glass) # aisle-facing front glass
	_st_box_vc(st_g, Vector3(5.03, 1.29, 3.85), Vector3(0.74, 0.76, 0.02), c_glass) # north side glass
	_st_box_vc(st_g, Vector3(5.03, 1.29, 5.05), Vector3(0.74, 0.76, 0.02), c_glass) # south side glass

	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.82, 0.93, 0.98, 0.34)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.22
	gmat.metallic = 0.08
	gmat.metallic_specular = 0.24
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var gmesh := st_g.commit()
	gmesh.surface_set_material(0, gmat)
	var gmi := MeshInstance3D.new()
	gmi.name = "MarketStall7GlassCabinet"
	gmi.mesh = gmesh
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gmi.visibility_range_end = 95.0
	gmi.set_meta("no_batch", true)
	add_child(gmi)


# ==============================================================================
# 6. ALL PRODUCE, FRESH SEAFOOD, NHON HOA SCALES, BASKETS, PRESS & MARINE GEAR
# ==============================================================================

func _build_all_stall_produce_and_props() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# --- STALLS 1 & 2: HẢI SẢN TƯƠI SỐNG (x = -5.20, z = -4.8 & -1.6) ---
	var c_tray_b := Color(0.16, 0.44, 0.72)
	var c_ice := Color(0.80, 0.91, 0.95)
	var c_tuna := Color(0.32, 0.44, 0.56)
	var c_fish_belly := Color(0.78, 0.83, 0.86)
	var c_squid := Color(0.90, 0.86, 0.84)
	var c_squid_fin := Color(0.82, 0.56, 0.62)
	var c_shrimp := Color(0.86, 0.28, 0.18)
	var c_basin_r := Color(0.76, 0.20, 0.18)
	var c_basin_b := Color(0.18, 0.46, 0.74)

	# Blue crushed-ice display trays on Stalls 1 & 2
	for sz: float in [-4.8, -1.6]:
		for dz: float in [-0.56, 0.56]:
			var tray_c := Vector3(-5.16, 0.92, sz + dz)
			_st_box_vc(st, tray_c, Vector3(0.92, 0.08, 0.98), c_tray_b)
			_st_box_vc(st, tray_c + Vector3(0.0, 0.045, 0.0), Vector3(0.84, 0.05, 0.90), c_ice)

	# Stall 1 North tray: 3 sculpted Tuna & Mackerel laid neatly on crushed ice
	for fi in range(3):
		var fpos := Vector3(-5.18 + float(fi - 1) * 0.16, 0.99, -5.36 + float(fi - 1) * 0.24)
		_st_fish_vc(st, fpos, 0.52, 0.075, 0.22 + float(fi) * 0.08, c_tuna, c_fish_belly)
	# Stall 1 South tray: 4 smaller silver Mackerel
	for fi in range(4):
		var fpos := Vector3(-5.24 + float(fi % 2) * 0.22, 0.99, -4.48 + float(fi) * 0.17)
		_st_fish_vc(st, fpos, 0.38, 0.055, -0.18 + float(fi) * 0.06, Color(0.42, 0.52, 0.62), c_fish_belly)

	# Stall 2 North tray: 5 plump Ivory-Pink Squid (Mực Ống)
	for qi in range(5):
		var qpos := Vector3(-5.36 + float(qi % 3) * 0.22, 0.985, -2.35 + float(int(qi / 3)) * 0.34)
		_st_cyl_vc(st, qpos, 0.042, 0.012, 0.28, c_squid, 7, Vector3(0.0, 0.3, PI * 0.5))
		_st_box_vc(st, qpos + Vector3(0.11, 0.01, 0.0), Vector3(0.08, 0.015, 0.10), c_squid_fin)
		_st_box_vc(st, qpos + Vector3(-0.17, -0.005, 0.0), Vector3(0.09, 0.025, 0.06), c_squid_fin)

	# Stall 2 South tray: Mound of curved bright coral-red Shrimp & Lobster (Tôm Hùm / Tôm Sú)
	for si in range(7):
		var ang := float(si) * 0.95
		var spos := Vector3(-5.18 + cos(ang) * 0.22, 0.985 + float(si % 2) * 0.025, -1.04 + sin(ang) * 0.24)
		_st_box_vc(st, spos, Vector3(0.18, 0.045, 0.065), c_shrimp, Vector3(0.0, ang, 0.15))
		_st_box_vc(st, spos + Vector3(0.07, 0.01, 0.03), Vector3(0.09, 0.035, 0.055), c_shrimp.lightened(0.08), Vector3(0.0, ang + 0.5, 0.0))

	# Front plastic fish basins on duckboards (Stalls 1 & 2) with fish & water sheen inside
	for bi in range(4):
		var b_z := -5.45 + float(bi) * 1.45 if bi < 2 else -2.25 + float(bi - 2) * 1.30
		var b_col := c_basin_b if (bi % 2 == 0) else c_basin_r
		_st_cyl_vc(st, Vector3(-4.26, 0.20, b_z), 0.22, 0.28, 0.22, b_col, 10)
		_st_cyl_vc(st, Vector3(-4.26, 0.27, b_z), 0.25, 0.25, 0.03, Color(0.54, 0.72, 0.80), 10)
		_st_fish_vc(st, Vector3(-4.26, 0.29, b_z), 0.32, 0.048, float(bi) * 0.9, c_tuna, c_fish_belly)

	# Classic Vietnamese Green Dial Nhơn Hòa Weighing Scale (Cân Nhơn Hòa) on Stall 1 & Stall 3!
	_st_nhon_hoa_scale_vc(st, Vector3(-5.02, 0.88, -3.72), PI * 0.5)
	_st_nhon_hoa_scale_vc(st, Vector3(-5.02, 0.83,  2.65), PI * 0.5)

	# --- STALLS 3 & 4: RAU XANH VƯỜN ĐẢO (x = -5.19, z = +1.6 & +4.8) ---
	var c_spinach := Color(0.18, 0.52, 0.20)
	var c_mustard := Color(0.32, 0.64, 0.24)
	var c_gourd := Color(0.56, 0.74, 0.42)
	var c_pumpkin := Color(0.84, 0.46, 0.14)
	var c_bamboo := Color(0.76, 0.62, 0.36)
	var c_bamboo_dk := Color(0.60, 0.46, 0.24)

	# Woven bamboo baskets filled with lush leafy rau muống & cải xanh on Stall 3
	for vi in range(4):
		var vz := 0.72 + float(vi) * 0.56
		var vx := -5.16 + (0.12 if (vi % 2 == 0) else -0.14)
		_st_cyl_vc(st, Vector3(vx, 0.91, vz), 0.22, 0.28, 0.16, c_bamboo, 10)
		_st_cyl_vc(st, Vector3(vx, 0.98, vz), 0.29, 0.29, 0.03, c_bamboo_dk, 10)
		var lc := c_spinach if (vi % 2 == 0) else c_mustard
		for bi in range(4):
			var ba := float(bi) * 1.55 + float(vi)
			_st_sphere_vc(st, Vector3(vx + cos(ba) * 0.09, 1.03 + float(bi % 2) * 0.04, vz + sin(ba) * 0.09), 0.11, lc, 7, 4)

	# Green plastic misting bottle (bình xịt nước rau) on Stall 3 corner
	_st_cyl_vc(st, Vector3(-4.78, 0.94, 0.52), 0.055, 0.068, 0.22, Color(0.20, 0.64, 0.30), 8)
	_st_cyl_vc(st, Vector3(-4.78, 1.08, 0.52), 0.022, 0.032, 0.07, Color(0.90, 0.91, 0.89), 8)
	_st_box_vc(st, Vector3(-4.72, 1.11, 0.52), Vector3(0.11, 0.035, 0.035), Color(0.90, 0.91, 0.89))

	# Stall 4 (z = +4.8): Gourds (bầu), Squash (bí xanh / bí đỏ) & woven bamboo floor baskets!
	for gi in range(4):
		var gz := 3.92 + float(gi) * 0.48
		_st_cyl_vc(st, Vector3(-5.26, 0.92, gz), 0.072, 0.088, 0.44, c_gourd, 8, Vector3(0.0, 0.25 * float(gi), PI * 0.5))
	for pi in range(3):
		var pz := 4.10 + float(pi) * 0.68
		_st_sphere_vc(st, Vector3(-4.84, 0.97, pz), 0.16, c_pumpkin, 8, 5)
		_st_cyl_vc(st, Vector3(-4.84, 1.13, pz), 0.022, 0.028, 0.06, c_spinach, 6)
	# Low front bamboo baskets brimming with greens on Stalls 3 & 4 front shelves
	for fz: float in [1.05, 2.15, 4.25, 5.35]:
		_st_cyl_vc(st, Vector3(-4.28, 0.30, fz), 0.20, 0.26, 0.22, c_bamboo, 10)
		_st_sphere_vc(st, Vector3(-4.28, 0.43, fz), 0.20, c_mustard if fz < 3.0 else c_spinach, 7, 4)

	# --- STALL 5: TRÁI CÂY ĐẤT LIỀN (x = +5.19, z = -1.6) ---
	var c_melon := Color(0.14, 0.36, 0.16)
	var c_melon_st := Color(0.28, 0.52, 0.24)
	var c_banana := Color(0.92, 0.78, 0.18)
	var c_orange := Color(0.92, 0.52, 0.12)

	# Pyramid of dark-green oval watermelons (Dưa Hấu)
	for wi in range(5):
		var wx := 5.26 if wi < 3 else 5.20
		var wy := 0.97 if wi < 3 else 1.18
		var wz := -2.38 + float(wi) * 0.34 if wi < 3 else -2.21 + float(wi - 3) * 0.34
		_st_sphere_vc(st, Vector3(wx, wy, wz), 0.155, c_melon if (wi % 2 == 0) else c_melon_st, 8, 5)
	# Yellow banana bunches resting on Stall 5 AND hanging from overhead banana bar!
	for bi in range(3):
		var b_base := Vector3(4.80, 1.96, -2.18 + float(bi) * 0.58)
		for finger in range(4):
			var fa := float(finger - 1.5) * 0.24
			_st_box_vc(st, b_base + Vector3(0.0, -0.06, fa * 0.25), Vector3(0.075, 0.17, 0.045), c_banana, Vector3(fa, 0.0, 0.25))
		_st_cyl_vc(st, b_base + Vector3(0.0, 0.10, 0.0), 0.012, 0.012, 0.22, c_bamboo_dk, 6)
	# Bamboo tray stacked with bright oranges (Cam Sành)
	_st_cyl_vc(st, Vector3(5.16, 0.90, -0.92), 0.24, 0.30, 0.14, c_bamboo, 10)
	for oi in range(6):
		var oa := float(oi) * 1.05
		_st_sphere_vc(st, Vector3(5.16 + cos(oa) * 0.12, 1.00, -0.92 + sin(oa) * 0.12), 0.068, c_orange, 6, 4)
	_st_sphere_vc(st, Vector3(5.16, 1.07, -0.92), 0.072, c_orange, 6, 4)

	# --- STALL 6: NHU YẾU PHẨM ĐẤT LIỀN (x = +5.20, z = +1.6) ---
	var c_burlap := Color(0.70, 0.58, 0.40)
	var c_rice := Color(0.93, 0.92, 0.87)
	var c_noodle_y := Color(0.90, 0.74, 0.20)
	var c_noodle_r := Color(0.82, 0.22, 0.18)
	var c_sauce := Color(0.46, 0.18, 0.08)

	# 3 Plump Burlap Rice Sacks on front duckboard rolled open revealing white rice inside!
	for ri in range(3):
		var rz := 0.88 + float(ri) * 0.72
		_st_cyl_vc(st, Vector3(4.24, 0.42, rz), 0.25, 0.28, 0.62, c_burlap, 10)
		_st_cyl_vc(st, Vector3(4.24, 0.73, rz), 0.27, 0.27, 0.06, c_burlap.darkened(0.10), 10)
		_st_sphere_vc(st, Vector3(4.24, 0.73, rz), 0.21, c_rice, 8, 4)
	# Stacked Instant Noodle Cartons (Thùng Mì Tôm) on Stall 6 counter
	_st_box_vc(st, Vector3(5.20, 1.01, 0.92), Vector3(0.46, 0.30, 0.56), c_noodle_y)
	_st_box_vc(st, Vector3(5.20, 1.01, 1.54), Vector3(0.46, 0.30, 0.56), c_noodle_r)
	_st_box_vc(st, Vector3(5.20, 1.31, 1.22), Vector3(0.44, 0.28, 0.54), c_noodle_y)
	# Amber Fish-Sauce Bottles & Spice Jars on counter & rear grocery shelves!
	for ji in range(5):
		var jz := 2.02 + float(ji) * 0.14
		_st_cyl_vc(st, Vector3(5.04, 0.98, jz), 0.036, 0.042, 0.24, c_sauce, 7)
		_st_cyl_vc(st, Vector3(5.04, 1.12, jz), 0.018, 0.022, 0.05, c_noodle_r, 6)
	for sh_y: float in [0.72, 1.32, 1.88]:
		for si in range(6):
			var sz_sh := 0.72 + float(si) * 0.34
			var sc := c_sauce if (si % 3 == 0) else (c_noodle_y if (si % 3 == 1) else Color(0.24, 0.56, 0.44))
			_st_cyl_vc(st, Vector3(8.02, sh_y, sz_sh), 0.055, 0.060, 0.26, sc, 7)

	# --- STALL 7: QUẦY NƯỚC MÍA / TRÀ ĐÁ GIẢI KHÁT (x = +5.20, z = +4.8) ---
	var c_inox := Color(0.72, 0.76, 0.80)
	var c_cane := Color(0.42, 0.62, 0.24)
	var c_thermos := Color(0.78, 0.20, 0.18)
	var c_cup := Color(0.92, 0.94, 0.92)

	# Stainless Sugarcane Press (Máy Ép Nước Mía) at South half of Stall 7
	_st_box_vc(st, Vector3(5.16, 1.10, 5.42), Vector3(0.48, 0.42, 0.50), c_inox)
	_st_cyl_vc(st, Vector3(4.92, 1.16, 5.42), 0.08, 0.08, 0.06, Color(0.24, 0.28, 0.32), 10, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl_vc(st, Vector3(5.44, 1.14, 5.42), 0.16, 0.16, 0.03, c_inox.darkened(0.15), 10, Vector3(0.0, 0.0, PI * 0.5)) # hand flywheel
	# Bundle of tall green sugarcane stalks leaning beside Stall 7
	for ci in range(5):
		var c_off := Vector3(5.68 + float(ci % 2) * 0.06, 0.92, 5.76 + float(ci) * 0.05)
		_st_cyl_vc(st, c_off, 0.022, 0.024, 1.82, c_cane if (ci % 2 == 0) else c_cane.lightened(0.08), 6, Vector3(-0.08, 0.0, 0.10))
	# Red/Blue Iced-Tea Thermos Pitcher (Bình Trà Đá) & stacked cups inside Stall 7 glass showcase
	_st_cyl_vc(st, Vector3(5.05, 1.07, 4.18), 0.14, 0.15, 0.36, c_thermos, 10)
	_st_cyl_vc(st, Vector3(5.05, 1.27, 4.18), 0.145, 0.145, 0.05, c_cup, 10)
	for k in range(3):
		_st_cyl_vc(st, Vector3(4.96, 1.40, 4.58 + float(k) * 0.15), 0.042, 0.034, 0.16, c_cup, 8)
	# Fresh green limes mound inside showcase
	for li in range(5):
		_st_sphere_vc(st, Vector3(5.14 + float(li % 2) * 0.08, 1.33, 4.10 + float(li) * 0.07), 0.040, Color(0.32, 0.68, 0.22), 6, 4)

	# --- STALL 8: QUẦY VẬT TƯ & NGƯ CỤ (x = +5.20, z = -4.8) ---
	var c_rope := Color(0.76, 0.66, 0.44)
	var c_net := Color(0.16, 0.36, 0.36)
	var c_cool_o := Color(0.88, 0.44, 0.14)
	var c_cool_b := Color(0.16, 0.44, 0.74)
	var c_buoy_r := Color(0.84, 0.20, 0.16)

	# Coiled Marine Hawser Ropes stacked on Stall 8 counter
	for ri in range(3):
		var ry_c := 0.92 + float(ri) * 0.11
		_st_cyl_vc(st, Vector3(5.16, ry_c, -5.42), 0.26, 0.26, 0.095, c_rope if (ri % 2 == 0) else c_rope.darkened(0.08), 12)
	# Folded dark-teal fishing nets stack
	_st_box_vc(st, Vector3(5.18, 0.98, -4.64), Vector3(0.78, 0.24, 0.72), c_net)
	_st_box_vc(st, Vector3(5.18, 1.16, -4.66), Vector3(0.68, 0.14, 0.62), c_net.lightened(0.08))
	# Orange & Blue Insulated Fish Coolers (Thùng Đá Giữ Nhiệt) on front duckboard & counter
	_st_box_vc(st, Vector3(4.26, 0.38, -5.32), Vector3(0.50, 0.48, 0.82), c_cool_o)
	_st_box_vc(st, Vector3(4.26, 0.64, -5.32), Vector3(0.52, 0.07, 0.84), c_cup)
	_st_box_vc(st, Vector3(4.26, 0.38, -4.26), Vector3(0.50, 0.48, 0.82), c_cool_b)
	_st_box_vc(st, Vector3(4.26, 0.64, -4.26), Vector3(0.52, 0.07, 0.84), c_cup)
	# Marine life buoys & orange fishing floats on Stall 8 counter & rear rack
	for fi in range(4):
		_st_sphere_vc(st, Vector3(5.18 + float(fi % 2) * 0.20, 0.98, -4.02 + float(int(fi / 2)) * 0.22), 0.095, c_cool_o if (fi % 2 == 0) else c_buoy_r, 8, 5)
	_st_cyl_vc(st, Vector3(8.08, 1.72, -5.25), 0.32, 0.32, 0.11, c_buoy_r, 12, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl_vc(st, Vector3(8.08, 1.72, -4.35), 0.32, 0.32, 0.11, c_buoy_r, 12, Vector3(0.0, 0.0, PI * 0.5))

	var prop_mat := _make_vc_matte_mat(0.75, 0.06, 0.20)
	var mesh := st.commit()
	mesh.surface_set_material(0, prop_mat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketStallProduceAndProps"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 95.0
	mi.visibility_range_end_margin = 12.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 7. SOUTH VERANDA LOW PLASTIC TABLES, STOOLS & 2 SIT & CHILL ANCHORS
# ==============================================================================

func _build_south_veranda_seating() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_blue := Color(0.16, 0.46, 0.78)
	var c_red := Color(0.78, 0.22, 0.20)
	var c_jug := Color(0.24, 0.62, 0.78)
	var c_cup := Color(0.90, 0.93, 0.92)
	var c_tea := Color(0.68, 0.46, 0.16)

	var table_col_body := StaticBody3D.new()
	table_col_body.name = "MarketVerandaTablesCollider"
	table_col_body.collision_layer = 1
	table_col_body.collision_mask = 0
	add_child(table_col_body)

	var tbl_shape := BoxShape3D.new()
	tbl_shape.size = Vector3(0.84, 0.54, 0.58)

	var anchors_root := Node3D.new()
	anchors_root.name = "MarketSittableAnchors"
	add_child(anchors_root)

	# 2 sets of low blue & red Vietnamese molded plastic tables & stools on South veranda
	# (local z = +9.0 -> world z = -170.0, shaded by Bang Vuong tree at (-84, -162)!)
	var sets: Array[Dictionary] = [
		{"tx": -2.4, "tz": 9.0, "col": c_blue, "idx": 1},
		{"tx":  2.4, "tz": 9.0, "col": c_red,  "idx": 2},
	]

	for s: Dictionary in sets:
		var tx: float = float(s["tx"])
		var tz: float = float(s["tz"])
		var col: Color = s["col"] as Color
		var idx: int = int(s["idx"])

		# Low Vietnamese molded plastic table (0.82m x 0.56m, height 0.54m)
		_st_box_vc(st, Vector3(tx, 0.52, tz), Vector3(0.82, 0.045, 0.56), col)
		for lx: float in [-0.34, 0.34]:
			for lz: float in [-0.22, 0.22]:
				_st_box_vc(st, Vector3(tx + lx, 0.26, tz + lz), Vector3(0.055, 0.50, 0.055), col.darkened(0.08))

		# Iced-tea pitcher + 2 tea glasses on tabletop
		_st_cyl_vc(st, Vector3(tx - 0.16, 0.65, tz - 0.04), 0.068, 0.074, 0.21, c_jug if idx == 1 else c_red.lightened(0.14), 8)
		_st_cyl_vc(st, Vector3(tx + 0.14, 0.59, tz + 0.12), 0.032, 0.026, 0.09, c_cup, 8)
		_st_cyl_vc(st, Vector3(tx + 0.14, 0.61, tz + 0.12), 0.028, 0.028, 0.03, c_tea, 8)
		_st_cyl_vc(st, Vector3(tx + 0.08, 0.59, tz - 0.12), 0.032, 0.026, 0.09, c_cup, 8)

		# Compact table collider so SitChillController stand-up cleanly steps clear of table!
		var cs := CollisionShape3D.new()
		cs.shape = tbl_shape
		cs.position = Vector3(tx, 0.27, tz)
		table_col_body.add_child(cs)

		# 3 Low plastic stools around each table (height = 0.38m matching seat_height: 0.38!):
		# - North stool (tz - 0.68): for relaxing NPC shoppers (1.40m clear of Commander!)
		# - Side stool (tx +/- 0.72): decorative extra stool
		# - South stool (tz + 0.72): registered Commander Sit & Chill anchor!
		var side_x := tx - 0.72 if idx == 1 else tx + 0.72
		var stool_positions: Array[Vector3] = [
			Vector3(tx, 0.0, tz - 0.68),
			Vector3(side_x, 0.0, tz),
			Vector3(tx, 0.0, tz + 0.72),
		]
		for sp: Vector3 in stool_positions:
			_st_box_vc(st, sp + Vector3(0.0, 0.365, 0.0), Vector3(0.32, 0.032, 0.32), col)
			for slx: float in [-0.12, 0.12]:
				for slz: float in [-0.12, 0.12]:
					_st_box_vc(st, sp + Vector3(slx, 0.18, slz), Vector3(0.038, 0.35, 0.038), col.darkened(0.10))

		# Register Commander Sit & Chill Anchor on South stool (world z = -169.28, yaw = 0.0 facing North toward table & market!)
		var local_seat := Vector3(tx, 0.0, tz + 0.72)
		var world_seat := MARKET_CENTER + local_seat
		var anchor := Marker3D.new()
		anchor.name = "MarketTeaStoolSeat_%d" % idx
		anchor.position = local_seat
		anchor.rotation.y = 0.0
		anchor.add_to_group("sittable_anchors")
		anchor.set_meta("seat_pos", world_seat)
		anchor.set_meta("yaw", 0.0)
		anchor.set_meta("seat_height", 0.38)
		anchor.set_meta("seat_type", "market_tea_stool")
		anchor.set_meta("seat_name", "Quầy Nước Mía Chợ Trường Sa")
		anchors_root.add_child(anchor)
		_sittable_anchors.append(anchor)

	var mat := _make_vc_matte_mat(0.72, 0.02, 0.22)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketVerandaTeaSets"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 95.0
	mi.visibility_range_end_margin = 12.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 8. PROCEDURAL IMAGETEXTURE SIGNBOARD & CHALKBOARD ATLAS (1 SINGLE DRAW CALL!)
# ==============================================================================

func _build_procedural_signboards() -> void:
	_sign_tex = _generate_market_sign_atlas()

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. North Archway Main Welcome Banner — BOTH North face (street-facing, -Z) and South face (interior-facing, +Z)
	var uv_banner := Rect2(0.0, 0.0, 1.0, 0.5)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 3.68, -7.14)), 5.85, 1.24, uv_banner)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.68, -6.90)), 5.85, 1.24, uv_banner)

	# 2. Seafood Chalkboard Price Sign (Stall 1, facing East into central aisle: local +X -> rot_y = +PI/2)
	var uv_seafood := Rect2(0.0, 0.5, 0.5, 0.25)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-4.575, 1.62, -5.36)), 0.88, 0.50, uv_seafood)

	# 3. Veggie Chalkboard Price Sign (Stall 3, facing East into central aisle)
	var uv_veg := Rect2(0.5, 0.5, 0.5, 0.25)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-4.575, 1.62, 1.04)), 0.88, 0.50, uv_veg)

	# 4. Fruit & Mainland Goods Chalkboard (Stall 5, facing West into central aisle: local -X -> rot_y = -PI/2)
	var uv_fruit := Rect2(0.0, 0.75, 0.5, 0.25)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(4.575, 1.62, -2.16)), 0.88, 0.50, uv_fruit)

	# 5. Sugarcane & Iced-Tea Signboard (Stall 7, facing West into aisle + South face visible from veranda!)
	var uv_drinks := Rect2(0.5, 0.75, 0.5, 0.25)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(4.595, 2.35, 4.80)), 1.48, 0.50, uv_drinks)

	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.95, 0.94)
	smat.albedo_texture = _sign_tex
	smat.roughness = 0.76
	smat.metallic = 0.0
	smat.metallic_specular = 0.20
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mesh := st.commit()
	mesh.surface_set_material(0, smat)

	var mi := MeshInstance3D.new()
	mi.name = "MarketSignboardsAndChalkboards"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 175.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 9. INTERACTIVE MARKET STATION ("interactable_stations" + "market_stations")
# ==============================================================================

func _register_market_interact_station() -> void:
	var stn := MarketInteractStation.new()
	stn.name = "MarketInteractStation"
	stn.station_world_pos = Vector3(-83.0, 2.52, -178.5)
	stn.interact_radius = 4.8
	stn.position = stn.station_world_pos - MARKET_CENTER
	add_child(stn)
	_interact_station = stn


# ==============================================================================
# PROCEDURAL 1024x512 VIETNAMESE SIGNBOARD & CHALKBOARD ATLAS GENERATOR
# ==============================================================================

static func _generate_market_sign_atlas() -> ImageTexture:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_crimson := Color(0.64, 0.10, 0.11, 1.0)
	var c_navy := Color(0.08, 0.17, 0.32, 1.0)
	var c_gold := Color(0.97, 0.82, 0.24, 1.0)
	var c_cream := Color(0.98, 0.94, 0.82, 1.0)
	var c_slate := Color(0.11, 0.20, 0.15, 1.0)
	var c_board_rim := Color(0.44, 0.28, 0.14, 1.0)
	var c_chalk_w := Color(0.95, 0.96, 0.94, 1.0)
	var c_chalk_y := Color(0.98, 0.86, 0.34, 1.0)
	var c_chalk_g := Color(0.64, 0.94, 0.56, 1.0)
	var c_drink_bg := Color(0.09, 0.34, 0.52, 1.0)

	# --- TOP HALF (0..1024, 0..256): "CHỢ THỊ TRẤN TRƯỜNG SA" MAIN WELCOME BANNER ---
	img.fill_rect(Rect2i(0, 0, W, 256), c_crimson)
	img.fill_rect(Rect2i(0, 0, W, 24), c_navy)
	img.fill_rect(Rect2i(0, 232, W, 24), c_navy)
	# Double golden decorative frame lines
	img.fill_rect(Rect2i(14, 28, W - 28, 5), c_gold)
	img.fill_rect(Rect2i(14, 223, W - 28, 5), c_gold)
	img.fill_rect(Rect2i(14, 28, 5, 200), c_gold)
	img.fill_rect(Rect2i(W - 19, 28, 5, 200), c_gold)
	# Twin golden 5-pointed stars flanking title
	_img_fill_star5(img, 68.0, 124.0, 30.0, 12.5, c_gold)
	_img_fill_star5(img, 956.0, 124.0, 30.0, 12.5, c_gold)
	# Bold crisp Vietnamese main banner title (centered)
	_img_draw_text_centered(img, "CHỢ THỊ TRẤN TRƯỜNG SA", 512.0, 74.0, 29.0, 62.0, 7.5, 6.2, c_gold)
	_img_draw_text_centered(img, "HẢI SẢN TƯƠI SỐNG - RAU XANH VƯỜN ĐẢO", 512.0, 174.0, 13.0, 24.0, 3.8, 2.8, c_cream)

	# --- TILE 1 (0..512, 256..384): SEAFOOD CHALKBOARD ---
	img.fill_rect(Rect2i(0, 256, 512, 128), c_board_rim)
	img.fill_rect(Rect2i(8, 264, 496, 112), c_slate)
	_img_draw_text_centered(img, "HẢI SẢN TƯƠI SỐNG", 256.0, 282.0, 16.0, 28.0, 4.2, 3.2, c_chalk_y)
	_img_draw_text_centered(img, "CÁ THU · MỰC ỐNG · TÔM HÙM", 256.0, 330.0, 12.5, 24.0, 3.2, 2.6, c_chalk_w)

	# --- TILE 2 (512..1024, 256..384): VEGETABLE GARDEN CHALKBOARD ---
	img.fill_rect(Rect2i(512, 256, 512, 128), c_board_rim)
	img.fill_rect(Rect2i(520, 264, 496, 112), c_slate)
	_img_draw_text_centered(img, "RAU XANH VƯỜN ĐẢO", 768.0, 282.0, 16.0, 28.0, 4.2, 3.2, c_chalk_g)
	_img_draw_text_centered(img, "RAU MUỐNG · CẢI XANH · BÍ ĐỎ", 768.0, 330.0, 11.8, 24.0, 3.0, 2.5, c_chalk_w)

	# --- TILE 3 (0..512, 384..512): FRUIT & MAINLAND GROCERIES CHALKBOARD ---
	img.fill_rect(Rect2i(0, 384, 512, 128), c_board_rim)
	img.fill_rect(Rect2i(8, 392, 496, 112), c_slate)
	_img_draw_text_centered(img, "TRÁI CÂY & HÀNG ĐẤT LIỀN", 256.0, 410.0, 13.5, 26.0, 3.5, 2.8, c_chalk_y)
	_img_draw_text_centered(img, "DƯA HẤU · CHUỐI · GẠO NGON", 256.0, 458.0, 12.2, 24.0, 3.2, 2.5, c_chalk_w)

	# --- TILE 4 (512..1024, 384..512): SUGARCANE & ICED-TEA SIGN ---
	img.fill_rect(Rect2i(512, 384, 512, 128), c_gold)
	img.fill_rect(Rect2i(520, 392, 496, 112), c_drink_bg)
	_img_draw_text_centered(img, "NƯỚC MÍA - TRÀ ĐÁ", 768.0, 410.0, 17.5, 30.0, 4.5, 3.5, c_gold)
	_img_draw_text_centered(img, "GIẢI KHÁT MÁT LẠNH TRƯỜNG SA", 768.0, 460.0, 11.5, 22.0, 3.0, 2.4, c_chalk_w)

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# COMPACT 2D VIETNAMESE VECTOR TYPOGRAPHY RASTERIZER (DIACRITICS + TONE MARKS)
# ==============================================================================

static func _img_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a := clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.01:
		return
	if a >= 0.99:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(Color(col.r, col.g, col.b, 1.0), a))


static func _img_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + 1.0)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			var d := Vector2(float(x) - cx, float(y) - cy).length()
			var cov := clampf(r + 0.65 - d, 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var ab := b - a
	var len_sq := maxf(ab.length_squared(), 0.0001)
	var pad := half_t + 1.2
	var ix0 := maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0 := maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			var p := Vector2(float(x), float(y))
			var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			var d := (p - (a + ab * t)).length()
			var cov := clampf(half_t + 0.55 - d, 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i: int in range(10):
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var r := r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	var ix0 := maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


static func _decompose_vn_char(ch: String) -> Array:
	# Returns [base_letter, modifier ("", "circ", "horn", "bar"), tone ("", "acute", "grave", "hook", "dot")]
	match ch:
		"Á": return ["A", "", "acute"]
		"À": return ["A", "", "grave"]
		"Ả": return ["A", "", "hook"]
		"Ạ": return ["A", "", "dot"]
		"Â": return ["A", "circ", ""]
		"Ấ": return ["A", "circ", "acute"]
		"Ầ": return ["A", "circ", "grave"]
		"Ẩ": return ["A", "circ", "hook"]
		"Ậ": return ["A", "circ", "dot"]
		"Đ": return ["D", "bar", ""]
		"É": return ["E", "", "acute"]
		"È": return ["E", "", "grave"]
		"Ê": return ["E", "circ", ""]
		"Ế": return ["E", "circ", "acute"]
		"Ề": return ["E", "circ", "grave"]
		"Ể": return ["E", "circ", "hook"]
		"Ệ": return ["E", "circ", "dot"]
		"Í": return ["I", "", "acute"]
		"Ì": return ["I", "", "grave"]
		"Ỉ": return ["I", "", "hook"]
		"Ị": return ["I", "", "dot"]
		"Ó": return ["O", "", "acute"]
		"Ò": return ["O", "", "grave"]
		"Ỏ": return ["O", "", "hook"]
		"Ọ": return ["O", "", "dot"]
		"Ô": return ["O", "circ", ""]
		"Ố": return ["O", "circ", "acute"]
		"Ồ": return ["O", "circ", "grave"]
		"Ổ": return ["O", "circ", "hook"]
		"Ộ": return ["O", "circ", "dot"]
		"Ơ": return ["O", "horn", ""]
		"Ớ": return ["O", "horn", "acute"]
		"Ờ": return ["O", "horn", "grave"]
		"Ở": return ["O", "horn", "hook"]
		"Ợ": return ["O", "horn", "dot"]
		"Ú": return ["U", "", "acute"]
		"Ù": return ["U", "", "grave"]
		"Ủ": return ["U", "", "hook"]
		"Ụ": return ["U", "", "dot"]
		"Ư": return ["U", "horn", ""]
		"Ứ": return ["U", "horn", "acute"]
		"Ừ": return ["U", "horn", "grave"]
		"Ử": return ["U", "horn", "hook"]
		"Ự": return ["U", "horn", "dot"]
		"Ý": return ["Y", "", "acute"]
		_: return [ch, "", ""]


static func _measure_text_width(text: String, char_w: float, gap: float) -> float:
	var total := 0.0
	for i: int in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			total += char_w * 0.56
			continue
		var info := _decompose_vn_char(ch)
		var base_ch: String = str(info[0])
		var w := char_w * (0.40 if (base_ch == "I" or base_ch == "·") else 1.0)
		total += w + gap
	return maxf(0.0, total - gap)


static func _img_draw_text_centered(
	img: Image,
	text: String,
	center_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var tw := _measure_text_width(text, char_w, gap)
	var cx := center_x - tw * 0.5
	var ht := stroke_w * 0.5

	for i: int in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var info := _decompose_vn_char(ch)
		var base_ch: String = str(info[0])
		var mod: String = str(info[1])
		var tone: String = str(info[2])
		var w := char_w * (0.40 if (base_ch == "I" or base_ch == "·") else 1.0)

		_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)

		var mx := cx + w * 0.5
		var ah := char_h * 0.19
		var tone_y := start_y - ah * 0.35

		if mod == "bar":
			_img_thick_line(img, cx - w * 0.14, start_y + char_h * 0.50, cx + w * 0.54, start_y + char_h * 0.50, ht * 0.85, col)
		elif mod == "circ":
			_img_thick_line(img, mx - w * 0.28, start_y - ah * 0.28, mx, start_y - ah * 1.05, ht * 0.72, col)
			_img_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.28, start_y - ah * 0.28, ht * 0.72, col)
			tone_y = start_y - ah * 1.15
		elif mod == "horn":
			# Vietnamese horn hook at top-right of O / U
			_img_thick_line(img, cx + w * 0.88, start_y + char_h * 0.10, cx + w * 1.12, start_y - ah * 0.25, ht * 0.72, col)
			_img_thick_line(img, cx + w * 1.12, start_y - ah * 0.25, cx + w * 1.04, start_y + char_h * 0.24, ht * 0.65, col)

		if tone == "acute":
			var tx := mx + (w * 0.18 if mod == "circ" else 0.0)
			_img_thick_line(img, tx - w * 0.10, tone_y, tx + w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "grave":
			var tx := mx - (w * 0.18 if mod == "circ" else 0.0)
			_img_thick_line(img, tx + w * 0.10, tone_y, tx - w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "hook":
			var tx := mx + (w * 0.18 if mod == "circ" else 0.0)
			_img_thick_line(img, tx - w * 0.12, tone_y - ah * 0.85, tx + w * 0.14, tone_y - ah * 0.95, ht * 0.65, col)
			_img_thick_line(img, tx + w * 0.14, tone_y - ah * 0.95, tx + w * 0.04, tone_y - ah * 0.10, ht * 0.65, col)
		elif tone == "dot":
			_img_fill_circle(img, mx, start_y + char_h + ah * 0.72, ht * 0.90, col)

		cx += w + gap


static func _draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	if ch == "·":
		_img_fill_circle(img, x + w * 0.5, y + h * 0.50, ht * 1.15, col)
		return
	var segs: Array[Array] = []
	match ch:
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"B":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.76, 0.0], [0.76, 0.0, 0.94, 0.16], [0.94, 0.16, 0.94, 0.36],
				[0.94, 0.36, 0.76, 0.48], [0.0, 0.48, 0.82, 0.48], [0.82, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.86],
				[1.0, 0.86, 0.82, 1.0], [0.82, 1.0, 0.0, 1.0]]
		"C":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0], [0.78, 1.0, 0.96, 0.82]]
		"D":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.68, 0.0], [0.68, 0.0, 1.0, 0.24], [1.0, 0.24, 1.0, 0.76],
				[1.0, 0.76, 0.68, 1.0], [0.68, 1.0, 0.0, 1.0]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.82, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"K":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.96, 0.0, 0.06, 0.52], [0.28, 0.42, 1.0, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.68], [0.50, 0.68, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"U":
			segs = [[0.0, 0.0, 0.0, 0.80], [0.0, 0.80, 0.20, 1.0], [0.20, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.80], [1.0, 0.80, 1.0, 0.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"&":
			segs = [[0.92, 1.0, 0.16, 0.26], [0.16, 0.26, 0.26, 0.04], [0.26, 0.04, 0.62, 0.04], [0.62, 0.04, 0.70, 0.24],
				[0.70, 0.24, 0.08, 0.72], [0.08, 0.72, 0.24, 1.0], [0.24, 1.0, 0.64, 1.0], [0.64, 1.0, 0.96, 0.60]]
		"-":
			segs = [[0.14, 0.50, 0.86, 0.50]]
	for sg: Array in segs:
		_img_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)


# ==============================================================================
# SHARED SURFACETOOL MATTE PBR & PROP GEOMETRY HELPERS (CW OUTWARD WINDING)
# ==============================================================================

static func _make_vc_matte_mat(
	rough: float = 0.76,
	metal: float = 0.0,
	spec: float = 0.20,
	normal_prefix: String = "",
	normal_scale: float = 0.45
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	if not normal_prefix.is_empty():
		var nrm := WorldBuilderUtils.load_tex(normal_prefix + "_normal.png")
		if nrm != null:
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = normal_scale
			m.uv1_scale = Vector3(0.35, 0.35, 0.35)
			m.uv1_triplanar = true
			m.uv1_triplanar_sharpness = 4.0
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _st_quad_vc(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_uv_quad_xf(st: SurfaceTool, xf: Transform3D, w: float, h: float, uv_rect: Rect2) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var p0 := xf * Vector3(-hw, -hh, 0.0)
	var p1 := xf * Vector3(-hw,  hh, 0.0)
	var p2 := xf * Vector3( hw,  hh, 0.0)
	var p3 := xf * Vector3( hw, -hh, 0.0)
	var n := (p2 - p0).cross(p1 - p0).normalized()
	var uv0 := Vector2(uv_rect.position.x, uv_rect.end.y)
	var uv1 := Vector2(uv_rect.position.x, uv_rect.position.y)
	var uv2 := Vector2(uv_rect.end.x, uv_rect.position.y)
	var uv3 := Vector2(uv_rect.end.x, uv_rect.end.y)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box_vc(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := Basis.from_euler(rot_euler)
	var v: Array[Vector3] = [
		center + b * Vector3(-hx, -hy,  hz),
		center + b * Vector3(-hx,  hy,  hz),
		center + b * Vector3( hx,  hy,  hz),
		center + b * Vector3( hx, -hy,  hz),
		center + b * Vector3(-hx, -hy, -hz),
		center + b * Vector3(-hx,  hy, -hz),
		center + b * Vector3( hx,  hy, -hz),
		center + b * Vector3( hx, -hy, -hz),
	]
	_st_quad_vc(st, v[0], v[1], v[2], v[3], col)
	_st_quad_vc(st, v[7], v[6], v[5], v[4], col)
	_st_quad_vc(st, v[3], v[2], v[6], v[7], col)
	_st_quad_vc(st, v[4], v[5], v[1], v[0], col)
	_st_quad_vc(st, v[1], v[5], v[6], v[2], col)
	_st_quad_vc(st, v[4], v[0], v[3], v[7], col)


static func _st_cyl_vc(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 8,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := center + b * Vector3(0.0, y0, 0.0)
	var c_top := center + b * Vector3(0.0, y1, 0.0)
	var n_bot := (b * Vector3.DOWN).normalized()
	var n_top := (b * Vector3.UP).normalized()
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var pb0 := center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var pb1 := center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var pt0 := center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var pt1 := center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad_vc(st, pb1, pt1, pt0, pb0, col)
		if r_top > 0.002:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(pt0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(pt1)
		if r_bot > 0.002:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(pb1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(pb0)


static func _st_sphere_vc(st: SurfaceTool, center: Vector3, radius: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	for ri: int in range(rings):
		var p0 := -PI * 0.5 + (float(ri) / float(rings)) * PI
		var p1 := -PI * 0.5 + (float(ri + 1) / float(rings)) * PI
		var y0 := sin(p0) * radius
		var r0 := cos(p0) * radius
		var y1 := sin(p1) * radius
		var r1 := cos(p1) * radius
		for si: int in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v10 := center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v11 := center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var v01 := center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			_st_quad_vc(st, v10, v11, v01, v00, col)


static func _st_strut_vc(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.005:
		return
	var dir := diff / seg_len
	var up_ref := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized() * half_w
	var z_ax := dir.cross(x_ax).normalized() * half_w
	var a0 := a - x_ax - z_ax
	var a1 := a + x_ax - z_ax
	var a2 := a + x_ax + z_ax
	var a3 := a - x_ax + z_ax
	var b0 := b - x_ax - z_ax
	var b1 := b + x_ax - z_ax
	var b2 := b + x_ax + z_ax
	var b3 := b - x_ax + z_ax
	_st_quad_vc(st, a0, b0, b1, a1, col)
	_st_quad_vc(st, a1, b1, b2, a2, col)
	_st_quad_vc(st, a2, b2, b3, a3, col)
	_st_quad_vc(st, a3, b3, b0, a0, col)


static func _st_fish_vc(st: SurfaceTool, pos: Vector3, length: float, rad: float, yaw: float, back_col: Color, belly_col: Color) -> void:
	var rot := Vector3(0.0, yaw, PI * 0.5)
	_st_cyl_vc(st, pos, rad, rad * 0.42, length * 0.72, back_col, 6, rot)
	_st_box_vc(st, pos + Vector3(0.0, -rad * 0.25, 0.0), Vector3(length * 0.56, rad * 0.65, rad * 0.95), belly_col, Vector3(0.0, yaw, 0.0))
	var tail_off := Basis(Vector3.UP, yaw) * Vector3(-length * 0.44, 0.0, 0.0)
	_st_box_vc(st, pos + tail_off, Vector3(length * 0.16, rad * 0.30, rad * 1.45), back_col.darkened(0.12), Vector3(0.0, yaw, 0.0))


static func _st_nhon_hoa_scale_vc(st: SurfaceTool, base_pos: Vector3, face_yaw: float) -> void:
	# Iconic Vietnamese Green Dial Scale ("Cân Nhơn Hòa"): green steel body, circular white dial, red needle & inox pan!
	var b := Basis(Vector3.UP, face_yaw)
	var c_green := Color(0.14, 0.56, 0.28)
	var c_dial := Color(0.95, 0.96, 0.94)
	var c_needle := Color(0.86, 0.16, 0.14)
	var c_pan := Color(0.74, 0.78, 0.82)
	_st_box_vc(st, base_pos + b * Vector3(0.0, 0.13, 0.0), Vector3(0.24, 0.26, 0.22), c_green, Vector3(0.0, face_yaw, 0.0))
	_st_cyl_vc(st, base_pos + b * Vector3(0.0, 0.15, 0.115), 0.092, 0.092, 0.018, c_dial, 12, Vector3(PI * 0.5, face_yaw, 0.0))
	_st_box_vc(st, base_pos + b * Vector3(0.015, 0.17, 0.128), Vector3(0.014, 0.072, 0.008), c_needle, Vector3(0.0, face_yaw, -0.45))
	# Top stainless weighing pan & neck
	_st_cyl_vc(st, base_pos + b * Vector3(0.0, 0.28, 0.0), 0.032, 0.042, 0.05, c_green.darkened(0.12), 8)
	_st_cyl_vc(st, base_pos + b * Vector3(0.0, 0.32, 0.0), 0.11, 0.16, 0.045, c_pan, 12)
