extends RefCounted
class_name ATCTowerBuilder

## V6.0 Wave 4 Part B - Walkable 4-Story 360-Degree Transparent Glass ATC Tower Builder.
## Metal iOS 60 FPS Guardrails:
## - Strictly < 14 combined MeshInstance3D Draw Calls (11 total including 2 live ATC officers & radar).
## - ZERO OmniLight3D / SpotLight3D anywhere (unshaded/emissive materials ONLY for screens, strips, beacons).
## - Matte PBR concrete/steel exterior (roughness 0.72..0.84, metallic_specular 0.16..0.24).
## - Every 360-degree glass pane has set_meta("no_batch", true) so batch_static_meshes NEVER strips transparency.
## - Continuous 4-story interior perimeter staircase (0.00 -> 3.20 -> 6.40 -> 9.60 -> 12.80m) with 24.26 deg
##   smooth flush ramp colliders (<< 46 deg) and >= 2.80m headroom everywhere.
## - Horizontal footprint strictly inside local x,z in [-5.70..+5.70] (World x in [40.3..51.7], z in [-279.7..-268.3]).

const FLOOR_H: float = 3.20
const HALF_H: float = 1.60
const SHAFT_EXT_HALF: float = 3.80
const SHAFT_INT_HALF: float = 3.50
const WALL_T: float = 0.30
const SLAB_T: float = 0.20
const FLOOR4_Y: float = 12.80
const FLOOR4_SLAB_T: float = 0.24
const CAB_WAIST_TOP_Y: float = 13.72
const CAB_GLASS_TOP_Y: float = 15.72
const CAB_GLASS_H: float = 2.00
const CAB_RAKE_DEG: float = 12.0
const CAB_WAIST_EXT_HALF: float = 4.62
const CAB_WAIST_INT_HALF: float = 4.42
const CAB_GLASS_BOT_HALF: float = 4.52
const CATWALK_HALF: float = 5.70
const RADAR_PIVOT_Y: float = 18.60

# Stair geometry inside 7.00m x 7.00m interior ([-3.50..+3.50]):
# Stair belt width = 1.30m ([2.20..3.50]), horizontal run = 3.55m (-2.20 <-> +1.35),
# rise = 1.60m -> slope = atan(1.60 / 3.55) = 24.26 deg (<= 25 deg, << 46 deg).
const STAIR_INNER: float = 2.20
const STAIR_CENTER: float = 2.85
const STAIR_WIDTH: float = 1.30
const STAIR_RUN_END: float = 1.35

# South Ground Lobby Entrance: x in [-1.20..+1.20], z = +3.50..+3.80, height = 2.65m
const LOBBY_DOOR_HALF_W: float = 1.20
const LOBBY_DOOR_H: float = 2.65

# Floor 4 South Walk-Out Doorway to 360-deg Catwalk: x in [-3.80..-2.40] (width 1.40m), height = 2.40m
const CAB_DOOR_X0: float = -3.80
const CAB_DOOR_X1: float = -2.40
const CAB_DOOR_TOP_Y: float = 15.20


# ==============================================================================
# PUBLIC FACTORY & CONTROLLER ANIMATION CONTRACT
# ==============================================================================
static func build_atc_tower(parent: Node3D, base_world_pos: Vector3) -> Dictionary:
	var tower_root := Node3D.new()
	tower_root.name = "ATCTower"
	tower_root.position = base_world_pos
	if parent != null:
		parent.add_child(tower_root)

	# Matte PBR materials for batched static architecture (2 Draw Calls after batch_static_meshes!)
	var m_concrete := StandardMaterial3D.new()
	m_concrete.albedo_color = Color(0.93, 0.91, 0.87)
	m_concrete.roughness = 0.82
	m_concrete.metallic = 0.0
	m_concrete.metallic_specular = 0.18
	WorldBuilderUtils.apply_pbr_set(m_concrete, "stucco_cream", Vector3(0.26, 0.26, 0.26), 0.22, 0.82, true, 0.18, false)

	var m_steel := StandardMaterial3D.new()
	m_steel.albedo_color = Color(0.24, 0.34, 0.46)
	m_steel.roughness = 0.74
	m_steel.metallic = 0.18
	m_steel.metallic_specular = 0.22

	# Dedicated static architecture container -> batched internally into 2 Draw Calls,
	# leaving all StaticBody3D colliders intact and immune to external re-batching!
	var static_arch := Node3D.new()
	static_arch.name = "ATCStaticArch"
	tower_root.add_child(static_arch)

	# Collider-only helper container (0 Draw Calls)
	var col_root := Node3D.new()
	col_root.name = "ATCColliders"
	col_root.set_meta("no_batch", true)
	tower_root.add_child(col_root)

	# Pure-CPU SurfaceTool accumulators for ultra-lean Metal iOS Draw Call budget (< 14 DC total!)
	var st_interior := SurfaceTool.new()
	st_interior.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_emissive := SurfaceTool.new()
	st_emissive.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_glass := SurfaceTool.new()
	st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Build Hollow 4-Story Concrete Shaft, Window Cutouts & Open South Lobby Entrance
	_build_tower_shaft(static_arch, col_root, st_interior, st_glass, m_concrete, m_steel)

	# 2. Build 4 Walkable Floor Slabs with Exact Stairwell Cutouts + Smooth 24.26-deg Perimeter Spiral Stairs
	_build_floors_and_staircase(static_arch, col_root, st_interior, st_glass, m_concrete, m_steel)

	# 3. Furnish Stories 0..3 (Lobby, VHF/UHF Radio Room, Radar/Met Equip Room, Shift Briefing & Rest Room)
	_build_lower_story_interiors(col_root, st_interior, st_emissive)

	# 4. Build Floor 4: 360-Deg Reverse-Raked (12 deg) Glass Cab, Catwalk, Console, Roof & Beacons
	_build_floor4_control_cab_and_roof(static_arch, col_root, st_interior, st_emissive, st_glass, m_concrete, m_steel)

	# 5. Batch all static concrete & steel Box/Cylinder meshes via WorldBuilderUtils (2 Draw Calls!)
	WorldBuilderUtils.batch_static_meshes(static_arch, 0.0)

	# 6. Commit Consolidated Single-DC Interior Furnishing Mesh (1 DC, Matte PBR, no_batch)
	var mat_int := StandardMaterial3D.new()
	mat_int.vertex_color_use_as_albedo = true
	mat_int.albedo_color = Color.WHITE
	mat_int.roughness = 0.78
	mat_int.metallic = 0.08
	mat_int.metallic_specular = 0.20
	var mi_int := _commit_st_mesh(st_interior, mat_int, "ATCInteriorFurnishingVC", false)
	mi_int.set_meta("no_batch", true)
	tower_root.add_child(mi_int)

	# 7. Commit Consolidated Emissive Strips, Rack LEDs & Twin Red Obstruction Beacons (1 DC, 0 Dynamic Lights!)
	var mat_emit := StandardMaterial3D.new()
	mat_emit.vertex_color_use_as_albedo = true
	mat_emit.albedo_color = Color.WHITE
	mat_emit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_emit := _commit_st_mesh(st_emissive, mat_emit, "ATCEmissiveLightsAndBeacons", false)
	mi_emit.set_meta("no_batch", true)
	tower_root.add_child(mi_emit)

	# 8. Commit True 360-Degree Transparent Glass Mesh (1 DC, STRICT no_batch = true!)
	var glass_group := Node3D.new()
	glass_group.name = "ATCGlass360Group"
	glass_group.set_meta("no_batch", true)
	tower_root.add_child(glass_group)

	var mat_glass := StandardMaterial3D.new()
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_glass.albedo_color = Color(0.62, 0.84, 0.92, 0.19)
	mat_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_glass.roughness = 0.08
	mat_glass.metallic = 0.04
	mat_glass.metallic_specular = 0.24
	mat_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi_glass := _commit_st_mesh(st_glass, mat_glass, "ATCGlass360Panes", false)
	mi_glass.set_meta("no_batch", true)
	glass_group.add_child(mi_glass)

	# 9. Build Procedural Painted Exterior Signboard & Ground Lobby Flight Schedule Board Atlas (1 DC!)
	_build_signage_atlas_mesh(tower_root)

	# 10. Build 4 Glowing Unshaded ATC Radar / Telemetry Screens Atlas on Floor 4 Console (1 DC!)
	_build_radar_screens_mesh(tower_root)

	# 11. Build Rotating Primary + Secondary Airport Surveillance Radar Pivot at local Y = 18.60m (1 DC!)
	var radar_pivot := _build_rotating_radar(tower_root)

	# 12. Spawn 2 Live Articulated Air Traffic Controllers on Floor 4 (3 MeshInstance3D total, cast_shadow = OFF!)
	var controllers := _build_atc_controllers(tower_root)

	return {
		"root": tower_root,
		"radar": radar_pivot,
		"controllers": controllers,
		"console_interact_world_pos": base_world_pos + Vector3(0.0, FLOOR4_Y, -3.20),
	}


## Lightweight <60m zero-allocation animation updater for both 4th-floor ATC officers.
## Seated radar controller types/monitors; standing Flight Director salutes when Commander steps onto Floor 4!
static func update_controllers(controllers: Array, anim_t: float, player_world_pos: Vector3) -> void:
	if controllers.is_empty():
		return
	for i in range(controllers.size()):
		var entry_v: Variant = controllers[i]
		if not (entry_v is Dictionary):
			continue
		var c: Dictionary = entry_v as Dictionary
		var ctrl_node := c.get("node") as Node3D
		if ctrl_node == null or not is_instance_valid(ctrl_node) or not ctrl_node.is_inside_tree():
			continue
		var rig: Dictionary = c.get("rig", {}) as Dictionary
		if rig.is_empty():
			continue

		var ctrl_pos := ctrl_node.global_position
		var to_p := player_world_pos - ctrl_pos
		var dist_sq := to_p.length_squared()
		if dist_sq > 3600.0:
			continue

		var prev_t: float = float(c.get("last_t", anim_t - 0.016))
		var dt := clampf(anim_t - prev_t, 0.016, 0.08) if anim_t > prev_t else 0.016
		c["last_t"] = anim_t

		var base_yaw: float = float(c.get("base_yaw", 0.0))
		var is_seated: bool = bool(c.get("is_seated", false))
		var can_salute: bool = bool(c.get("salute_on_approach", false))
		var seat_h: float = float(c.get("seat_height", 0.46))
		var phase_off: float = float(c.get("phase_offset", 0.0))
		var target_act: String = str(c.get("activity", "idle"))

		var on_floor4 := (player_world_pos.y >= ctrl_pos.y - 0.85) and (player_world_pos.y <= ctrl_pos.y + 3.20)
		var look_yaw := 0.0
		var look_pitch := 0.0
		var target_yaw := base_yaw

		if can_salute and not is_seated and on_floor4 and dist_sq <= 49.0:
			target_act = "salute"
			var horiz := Vector2(to_p.x, to_p.z).length()
			if horiz > 0.25:
				target_yaw = atan2(-to_p.x, -to_p.z)
				look_pitch = clampf(atan2(to_p.y, horiz), -0.22, 0.22)
		elif on_floor4 and dist_sq <= 30.25:
			var horiz2 := Vector2(to_p.x, to_p.z).length()
			if horiz2 > 0.30:
				var rel_y := wrapf(atan2(-to_p.x, -to_p.z) - ctrl_node.rotation.y, -PI, PI)
				if absf(rel_y) <= 1.25:
					look_yaw = clampf(rel_y, -0.78, 0.78)
					look_pitch = clampf(atan2(to_p.y, horiz2), -0.22, 0.22)

		if not is_seated:
			ctrl_node.rotation.y = lerp_angle(ctrl_node.rotation.y, target_yaw, clampf(dt * 6.0, 0.0, 1.0))

		var anim_speed := 1.45 if target_act == "type_radar" else 1.20
		HumanoidRigHelper.apply_pose(
			rig,
			target_act,
			anim_t * anim_speed + phase_off,
			1.0,
			clampf(dt * 10.0, 0.08, 1.0),
			0.0,
			look_yaw,
			look_pitch,
			0.0,
			seat_h
		)


# ==============================================================================
# 1. HOLLOW 4-STORY CONCRETE TOWER SHAFT & WINDOW CUTOUTS
# ==============================================================================
static func _build_tower_shaft(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	m_conc: Material,
	m_steel: Material
) -> void:
	var c_trim_white := Color(0.92, 0.92, 0.90)
	var c_plinth := Color(0.52, 0.54, 0.53)
	var c_ac_body := Color(0.78, 0.79, 0.78)
	var c_grille := Color(0.16, 0.18, 0.20)
	var c_frame := Color(0.20, 0.28, 0.38)
	var wall_c := SHAFT_EXT_HALF - WALL_T * 0.5 # 3.65m

	# Grounded plinth skirt wrapping East, West, North & South piers (leaving South doorway x in [-1.20..+1.20] clear!)
	_st_add_box(st_int, Vector3(0.0, 0.24, -3.86), Vector3(7.84, 0.48, 0.14), c_plinth)
	_st_add_box(st_int, Vector3(-3.86, 0.24, 0.0), Vector3(0.14, 0.48, 7.84), c_plinth)
	_st_add_box(st_int, Vector3( 3.86, 0.24, 0.0), Vector3(0.14, 0.48, 7.84), c_plinth)
	_st_add_box(st_int, Vector3(-2.54, 0.24,  3.86), Vector3(2.76, 0.48, 0.14), c_plinth)
	_st_add_box(st_int, Vector3( 2.54, 0.24,  3.86), Vector3(2.76, 0.48, 0.14), c_plinth)

	# 4 Vertical Exterior Corner Pilasters (full height 0.0 -> 12.60m)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_st_add_box(st_int, Vector3(sx * 3.80, 6.30, sz * 3.80), Vector3(0.32, 12.60, 0.32), c_trim_white)

	# Crisp Horizontal Architectural Belt Courses at each story line (Y = 3.20, 6.40, 9.60m)
	for band_y: float in [3.20, 6.40, 9.60]:
		_st_add_box(st_int, Vector3(0.0, band_y, -3.86), Vector3(7.88, 0.20, 0.14), c_trim_white)
		_st_add_box(st_int, Vector3(0.0, band_y,  3.86), Vector3(7.88, 0.20, 0.14), c_trim_white)
		_st_add_box(st_int, Vector3(-3.86, band_y, 0.0), Vector3(0.14, 0.20, 7.88), c_trim_white)
		_st_add_box(st_int, Vector3( 3.86, band_y, 0.0), Vector3(0.14, 0.20, 7.88), c_trim_white)

	# Flared Structural Concrete Corbel Brackets under cantilevered Floor 4 cab deck (Y = 11.40 -> 12.56m)
	for side_dir: float in [-1.0, 1.0]:
		for ofs: float in [-2.6, 0.0, 2.6]:
			# North / South angled corbels
			var c_ns := Vector3(ofs, 12.02, side_dir * 4.48)
			WorldBuilderUtils.add_box(static_arch, c_ns, Vector3(0.36, 0.34, 1.72), m_conc, false, true)
			# East / West angled corbels
			var c_ew := Vector3(side_dir * 4.48, 12.02, ofs)
			WorldBuilderUtils.add_box(static_arch, c_ew, Vector3(1.72, 0.34, 0.36), m_conc, false, true)
	# V6.0.1: Hollow 4-strip stepped architectural flare collar strictly OUTSIDE [-3.50..+3.50] shaft (Y = 12.16..12.56m)!
	# Keeps Floor 3->4 stairwell cutout, Flight 3B & Floor 3 ceiling light strips 100% open & unobstructed!
	var collar_out := 4.65
	var collar_in := SHAFT_INT_HALF # 3.50m
	var collar_w := collar_out - collar_in # 1.15m
	var collar_mid := (collar_out + collar_in) * 0.5 # 4.075m
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, 12.36, -collar_mid), Vector3(collar_out * 2.0, 0.40, collar_w), m_conc, false, true)
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, 12.36,  collar_mid), Vector3(collar_out * 2.0, 0.40, collar_w), m_conc, false, true)
	WorldBuilderUtils.add_box(static_arch, Vector3(-collar_mid, 12.36, 0.0), Vector3(collar_w, 0.40, collar_in * 2.0), m_conc, false, true)
	WorldBuilderUtils.add_box(static_arch, Vector3( collar_mid, 12.36, 0.0), Vector3(collar_w, 0.40, collar_in * 2.0), m_conc, false, true)

	# Build segmented concrete walls around windows & South Ground Lobby doorway for Floors 0, 1, 2, 3
	for fl in range(4):
		var y0 := float(fl) * FLOOR_H
		var y1 := y0 + FLOOR_H
		if fl == 3:
			y1 = FLOOR4_Y - FLOOR4_SLAB_T # 12.56m flush under Floor 4 deck slab!

		# --- SOUTH WALL (z = +3.65) ---
		if fl == 0:
			# Wide Open South Ground-Floor Lobby Entrance: x in [-1.20..+1.20], Y in [0.00..2.65] -> ZERO collider!
			_add_wall_seg_x(static_arch, -SHAFT_EXT_HALF, -LOBBY_DOOR_HALF_W, wall_c, y0, y1, WALL_T, m_conc)
			_add_wall_seg_x(static_arch,  LOBBY_DOOR_HALF_W,  SHAFT_EXT_HALF, wall_c, y0, y1, WALL_T, m_conc)
			_add_wall_seg_x(static_arch, -LOBBY_DOOR_HALF_W,  LOBBY_DOOR_HALF_W, wall_c, LOBBY_DOOR_H, y1, WALL_T, m_conc)
			# Sleek steel entrance portal jambs + overhanging rain awning (z = +3.80..+4.45)
			WorldBuilderUtils.add_box(static_arch, Vector3(-LOBBY_DOOR_HALF_W - 0.05, LOBBY_DOOR_H * 0.5, wall_c), Vector3(0.10, LOBBY_DOOR_H, WALL_T + 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(static_arch, Vector3( LOBBY_DOOR_HALF_W + 0.05, LOBBY_DOOR_H * 0.5, wall_c), Vector3(0.10, LOBBY_DOOR_H, WALL_T + 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(static_arch, Vector3(0.0, LOBBY_DOOR_H + 0.05, wall_c), Vector3(LOBBY_DOOR_HALF_W * 2.0 + 0.20, 0.10, WALL_T + 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(static_arch, Vector3(0.0, LOBBY_DOOR_H + 0.14, 4.14), Vector3(3.10, 0.12, 0.68), m_steel, false, false)
		else:
			_add_windowed_shaft_wall_x(static_arch, col_root, st_int, st_glass, wall_c, y0, y1, m_conc, c_frame)

		# --- NORTH WALL (z = -3.65) ---
		_add_windowed_shaft_wall_x(static_arch, col_root, st_int, st_glass, -wall_c, y0, y1, m_conc, c_frame)

		# --- EAST WALL (x = +3.65) ---
		_add_windowed_shaft_wall_z(static_arch, col_root, st_int, st_glass, wall_c, y0, y1, m_conc, c_frame)

		# --- WEST WALL (x = -3.65) ---
		_add_windowed_shaft_wall_z(static_arch, col_root, st_int, st_glass, -wall_c, y0, y1, m_conc, c_frame)

	# Exterior AC Condenser Unit mounted neatly on East Wall (x = +3.96, Y = 2.15, z = -2.10)
	_st_add_box(st_int, Vector3(3.98, 2.15, -2.10), Vector3(0.36, 0.62, 0.88), c_ac_body)
	_st_add_box(st_int, Vector3(4.17, 2.15, -2.18), Vector3(0.03, 0.44, 0.46), c_grille)
	_st_add_box(st_int, Vector3(3.96, 1.80, -2.42), Vector3(0.42, 0.06, 0.06), c_frame)
	_st_add_box(st_int, Vector3(3.96, 1.80, -1.78), Vector3(0.42, 0.06, 0.06), c_frame)


static func _add_wall_seg_x(
	parent: Node3D,
	x0: float,
	x1: float,
	z_c: float,
	y0: float,
	y1: float,
	thick: float,
	mat: Material
) -> void:
	var sx := absf(x1 - x0)
	var sy := absf(y1 - y0)
	if sx < 0.04 or sy < 0.04:
		return
	WorldBuilderUtils.add_box(
		parent,
		Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z_c),
		Vector3(sx, sy, thick),
		mat,
		true,
		true
	)


static func _add_wall_seg_z(
	parent: Node3D,
	z0: float,
	z1: float,
	x_c: float,
	y0: float,
	y1: float,
	thick: float,
	mat: Material
) -> void:
	var sz := absf(z1 - z0)
	var sy := absf(y1 - y0)
	if sz < 0.04 or sy < 0.04:
		return
	WorldBuilderUtils.add_box(
		parent,
		Vector3(x_c, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
		Vector3(thick, sy, sz),
		mat,
		true,
		true
	)


static func _add_windowed_shaft_wall_x(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	z_c: float,
	y0: float,
	y1: float,
	m_conc: Material,
	c_frame: Color
) -> void:
	var win_hw := 1.15
	var wy0 := y0 + 1.10
	var wy1 := minf(y0 + 2.32, y1 - 0.12)
	var win_h := wy1 - wy0
	var win_cy := (wy0 + wy1) * 0.5

	# Left pier, right pier, lower sill wall & upper lintel wall (solid colliders around opening!)
	_add_wall_seg_x(static_arch, -SHAFT_EXT_HALF, -win_hw, z_c, y0, y1, WALL_T, m_conc)
	_add_wall_seg_x(static_arch,  win_hw,  SHAFT_EXT_HALF, z_c, y0, y1, WALL_T, m_conc)
	_add_wall_seg_x(static_arch, -win_hw,  win_hw, z_c, y0, wy0, WALL_T, m_conc)
	_add_wall_seg_x(static_arch, -win_hw,  win_hw, z_c, wy1, y1, WALL_T, m_conc)

	# Recessed steel window frame + center mullion
	_st_add_box(st_int, Vector3(0.0, wy0 + 0.03, z_c), Vector3(win_hw * 2.0, 0.07, WALL_T + 0.06), c_frame)
	_st_add_box(st_int, Vector3(0.0, wy1 - 0.03, z_c), Vector3(win_hw * 2.0, 0.07, WALL_T + 0.06), c_frame)
	_st_add_box(st_int, Vector3(-win_hw + 0.03, win_cy, z_c), Vector3(0.07, win_h, WALL_T + 0.04), c_frame)
	_st_add_box(st_int, Vector3( win_hw - 0.03, win_cy, z_c), Vector3(0.07, win_h, WALL_T + 0.04), c_frame)
	_st_add_box(st_int, Vector3(0.0, win_cy, z_c), Vector3(0.06, win_h, 0.14), c_frame)

	# Transparent glass pane (inside Glass360Mesh, no_batch!) + invisible safety glass barrier collider
	var g_norm := Vector3(0.0, 0.0, 1.0 if z_c > 0.0 else -1.0)
	_st_add_quad_double(
		st_glass,
		Vector3(-win_hw + 0.05, wy0 + 0.05, z_c),
		Vector3( win_hw - 0.05, wy0 + 0.05, z_c),
		Vector3( win_hw - 0.05, wy1 - 0.05, z_c),
		Vector3(-win_hw + 0.05, wy1 - 0.05, z_c),
		g_norm
	)
	_add_collider_box(col_root, Vector3(0.0, win_cy, z_c), Vector3(win_hw * 2.0, win_h, 0.12))


static func _add_windowed_shaft_wall_z(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	x_c: float,
	y0: float,
	y1: float,
	m_conc: Material,
	c_frame: Color
) -> void:
	# Keep X-walls trimmed strictly between -3.50..+3.50 so corners never overlap Z-walls!
	var win_hw := 1.15
	var wy0 := y0 + 1.10
	var wy1 := minf(y0 + 2.32, y1 - 0.12)
	var win_h := wy1 - wy0
	var win_cy := (wy0 + wy1) * 0.5

	_add_wall_seg_z(static_arch, -SHAFT_INT_HALF, -win_hw, x_c, y0, y1, WALL_T, m_conc)
	_add_wall_seg_z(static_arch,  win_hw,  SHAFT_INT_HALF, x_c, y0, y1, WALL_T, m_conc)
	_add_wall_seg_z(static_arch, -win_hw,  win_hw, x_c, y0, wy0, WALL_T, m_conc)
	_add_wall_seg_z(static_arch, -win_hw,  win_hw, x_c, wy1, y1, WALL_T, m_conc)

	_st_add_box(st_int, Vector3(x_c, wy0 + 0.03, 0.0), Vector3(WALL_T + 0.06, 0.07, win_hw * 2.0), c_frame)
	_st_add_box(st_int, Vector3(x_c, wy1 - 0.03, 0.0), Vector3(WALL_T + 0.06, 0.07, win_hw * 2.0), c_frame)
	_st_add_box(st_int, Vector3(x_c, win_cy, -win_hw + 0.03), Vector3(WALL_T + 0.04, win_h, 0.07), c_frame)
	_st_add_box(st_int, Vector3(x_c, win_cy,  win_hw - 0.03), Vector3(WALL_T + 0.04, win_h, 0.07), c_frame)
	_st_add_box(st_int, Vector3(x_c, win_cy, 0.0), Vector3(0.14, win_h, 0.06), c_frame)

	var g_norm := Vector3(1.0 if x_c > 0.0 else -1.0, 0.0, 0.0)
	_st_add_quad_double(
		st_glass,
		Vector3(x_c, wy0 + 0.05, -win_hw + 0.05),
		Vector3(x_c, wy0 + 0.05,  win_hw - 0.05),
		Vector3(x_c, wy1 - 0.05,  win_hw - 0.05),
		Vector3(x_c, wy1 - 0.05, -win_hw + 0.05),
		g_norm
	)
	_add_collider_box(col_root, Vector3(x_c, win_cy, 0.0), Vector3(0.12, win_h, win_hw * 2.0))


# ==============================================================================
# 2. 4 WALKABLE FLOOR SLABS WITH EXACT CUTOUTS & CONTINUOUS PERIMETER STAIRCASE
# ==============================================================================
static func _build_floors_and_staircase(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	m_conc: Material,
	m_steel: Material
) -> void:
	var c_floor_tile := Color(0.84, 0.85, 0.83)
	var c_tread := Color(0.46, 0.50, 0.54)
	var c_nosing := Color(0.88, 0.72, 0.18)
	var c_stringer := Color(0.22, 0.28, 0.36)
	var c_post := Color(0.72, 0.76, 0.80)
	var c_rail := Color(0.22, 0.34, 0.48)

	# --- FLOOR 0 (GROUND LOBBY, top Y = 0.015m -> 0 Z-fighting with tarmac, smooth entry bevel!) ---
	_add_floor_slab_rect(static_arch, -SHAFT_EXT_HALF, SHAFT_EXT_HALF, -SHAFT_EXT_HALF, SHAFT_EXT_HALF, 0.015, 0.20, m_conc)
	_st_add_box(st_int, Vector3(0.0, 0.018, 0.0), Vector3(6.96, 0.008, 6.96), c_floor_tile)
	# Smooth beveled tarmac-to-lobby threshold ramp right at South doorway (zero lip!)
	WorldBuilderUtils.add_collider_ramp(
		col_root,
		Vector3(0.0, 0.0, 4.05),
		Vector3(0.0, 0.015, 3.65),
		LOBBY_DOOR_HALF_W * 2.0,
		0.08
	)

	# --- FLOOR 1 (Y = 3.20m): West + North L-Cutout OPEN for Flight 0A + NW Landing + Flight 0B ---
	_add_wn_cutout_floor(static_arch, col_root, st_int, 3.20, m_conc, c_floor_tile, c_post, c_rail)

	# --- FLOOR 2 (Y = 6.40m): East + South L-Cutout OPEN for Flight 1A + SE Landing + Flight 1B ---
	_add_es_cutout_floor(static_arch, col_root, st_int, 6.40, m_conc, c_floor_tile, c_post, c_rail)

	# --- FLOOR 3 (Y = 9.60m): West + North L-Cutout OPEN for Flight 2A + NW Landing + Flight 2B ---
	_add_wn_cutout_floor(static_arch, col_root, st_int, 9.60, m_conc, c_floor_tile, c_post, c_rail)

	# --- FLOOR 4 CONTROL CAB + 360-DEG CATWALK DECK (11.40m x 11.40m, top Y = 12.80m) ---
	# Exact 5-slab non-overlapping tiling around East + South L-Cutout (East: x in [2.20..3.50], z in [-1.35..3.50];
	# South: x in [-1.35..2.20], z in [2.20..3.50]) -> ENTIRE North half (including (0, 12.80, -3.20)) is 100% SOLID!
	var ch := CATWALK_HALF # 5.70
	# Slab 1: Full North Half (x in [-5.70..+5.70], z in [-5.70..-1.35])
	_add_floor_slab_rect(static_arch, -ch, ch, -ch, -STAIR_RUN_END, FLOOR4_Y, FLOOR4_SLAB_T, m_conc)
	# Slab 2: West + Center Cab Block (x in [-5.70..+2.20], z in [-1.35..+2.20])
	_add_floor_slab_rect(static_arch, -ch, STAIR_INNER, -STAIR_RUN_END, STAIR_INNER, FLOOR4_Y, FLOOR4_SLAB_T, m_conc)
	# Slab 3: SW Arrival Foyer Block (x in [-5.70..-1.35], z in [+2.20..+3.50])
	_add_floor_slab_rect(static_arch, -ch, -STAIR_RUN_END, STAIR_INNER, SHAFT_INT_HALF, FLOOR4_Y, FLOOR4_SLAB_T, m_conc)
	# Slab 4: East Outer Cab + East Catwalk Strip (x in [+3.50..+5.70], z in [-1.35..+3.50])
	_add_floor_slab_rect(static_arch, SHAFT_INT_HALF, ch, -STAIR_RUN_END, SHAFT_INT_HALF, FLOOR4_Y, FLOOR4_SLAB_T, m_conc)
	# Slab 5: Full South Outer Cab + South Catwalk Strip (x in [-5.70..+5.70], z in [+3.50..+5.70])
	_add_floor_slab_rect(static_arch, -ch, ch, SHAFT_INT_HALF, ch, FLOOR4_Y, FLOOR4_SLAB_T, m_conc)

	# Floor 4 Tempered-Glass Safety Railing (1.0m tall) wrapping ALL exposed sides of L-Cutout
	# while leaving the SW arrival mouth (x = -1.35, z in [+2.20..+3.50]) 100% OPEN!
	_add_glass_railing_span(col_root, st_int, st_glass, Vector3( STAIR_INNER, FLOOR4_Y, -STAIR_RUN_END), Vector3( SHAFT_INT_HALF, FLOOR4_Y, -STAIR_RUN_END), c_post, c_rail)
	_add_glass_railing_span(col_root, st_int, st_glass, Vector3( SHAFT_INT_HALF, FLOOR4_Y, -STAIR_RUN_END), Vector3( SHAFT_INT_HALF, FLOOR4_Y,  SHAFT_INT_HALF), c_post, c_rail)
	_add_glass_railing_span(col_root, st_int, st_glass, Vector3( SHAFT_INT_HALF, FLOOR4_Y,  SHAFT_INT_HALF), Vector3(-STAIR_RUN_END, FLOOR4_Y,  SHAFT_INT_HALF), c_post, c_rail)
	_add_glass_railing_span(col_root, st_int, st_glass, Vector3( STAIR_INNER, FLOOR4_Y, -STAIR_RUN_END), Vector3( STAIR_INNER, FLOOR4_Y,  STAIR_INNER), c_post, c_rail)
	_add_glass_railing_span(col_root, st_int, st_glass, Vector3( STAIR_INNER, FLOOR4_Y,  STAIR_INNER), Vector3(-STAIR_RUN_END, FLOOR4_Y,  STAIR_INNER), c_post, c_rail)

	# --- 8 CONTINUOUS SMOOTH STAIR FLIGHTS + 4 CORNER MID-LANDINGS (0.00 -> 12.80m) ---
	# Flights 0 & 2: SW -> NW (West wall) -> NE (North wall)
	# Flights 1 & 3: NE -> SE (East wall) -> SW (South wall)
	for story in range(4):
		var y_bot := float(story) * FLOOR_H
		var y_mid := y_bot + HALF_H
		var y_top := y_bot + FLOOR_H
		if story % 2 == 0:
			# Flight A (West wall, heading North -Z): (-2.85, y_bot, +1.35) -> (-2.85, y_mid, -2.20)
			var f_bot_y := 0.015 if story == 0 else y_bot
			_add_stair_flight(
				col_root, st_int,
				Vector3(-STAIR_CENTER, f_bot_y,  STAIR_RUN_END),
				Vector3(-STAIR_CENTER, y_mid,   -STAIR_INNER),
				STAIR_WIDTH, Vector3(1.0, 0.0, 0.0),
				c_tread, c_nosing, c_stringer, c_post, c_rail
			)
			# NW Mid-Landing (x in [-3.50..-2.20], z in [-3.50..-2.20], top Y = y_mid)
			_add_floor_slab_rect(static_arch, -SHAFT_INT_HALF, -STAIR_INNER, -SHAFT_INT_HALF, -STAIR_INNER, y_mid, 0.16, m_steel, false)
			# Flight B (North wall, heading East +X): (-2.20, y_mid, -2.85) -> (+1.35, y_top, -2.85)
			_add_stair_flight(
				col_root, st_int,
				Vector3(-STAIR_INNER,   y_mid, -STAIR_CENTER),
				Vector3( STAIR_RUN_END, y_top, -STAIR_CENTER),
				STAIR_WIDTH, Vector3(0.0, 0.0, 1.0),
				c_tread, c_nosing, c_stringer, c_post, c_rail
			)
		else:
			# Flight A (East wall, heading South +Z): (+2.85, y_bot, -1.35) -> (+2.85, y_mid, +2.20)
			_add_stair_flight(
				col_root, st_int,
				Vector3( STAIR_CENTER, y_bot, -STAIR_RUN_END),
				Vector3( STAIR_CENTER, y_mid,  STAIR_INNER),
				STAIR_WIDTH, Vector3(-1.0, 0.0, 0.0),
				c_tread, c_nosing, c_stringer, c_post, c_rail
			)
			# SE Mid-Landing (x in [+2.20..+3.50], z in [+2.20..+3.50], top Y = y_mid)
			_add_floor_slab_rect(static_arch, STAIR_INNER, SHAFT_INT_HALF, STAIR_INNER, SHAFT_INT_HALF, y_mid, 0.16, m_steel, false)
			# Flight B (South wall, heading West -X): (+2.20, y_mid, +2.85) -> (-1.35, y_top, +2.85)
			_add_stair_flight(
				col_root, st_int,
				Vector3( STAIR_INNER,   y_mid, STAIR_CENTER),
				Vector3(-STAIR_RUN_END, y_top, STAIR_CENTER),
				STAIR_WIDTH, Vector3(0.0, 0.0, -1.0),
				c_tread, c_nosing, c_stringer, c_post, c_rail
			)


static func _add_wn_cutout_floor(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	top_y: float,
	m_conc: Material,
	c_tile: Color,
	c_post: Color,
	c_rail: Color
) -> void:
	# 3 non-overlapping slabs tiling [-3.50..+3.50]^2 minus West+North L-cutout
	_add_floor_slab_rect(static_arch, -STAIR_INNER, SHAFT_INT_HALF, -STAIR_INNER, SHAFT_INT_HALF, top_y, SLAB_T, m_conc)
	_add_floor_slab_rect(static_arch,  STAIR_RUN_END, SHAFT_INT_HALF, -SHAFT_INT_HALF, -STAIR_INNER, top_y, SLAB_T, m_conc)
	_add_floor_slab_rect(static_arch, -SHAFT_INT_HALF, -STAIR_INNER, STAIR_RUN_END, SHAFT_INT_HALF, top_y, SLAB_T, m_conc)
	# Subtle floor tile trim accent on main room
	_st_add_box(st_int, Vector3(0.65, top_y + 0.004, 0.65), Vector3(5.62, 0.008, 5.62), c_tile)
	# 1.0m Safety Railings along the 3 exposed interior edges of the West+North cutout (NE arrival mouth x=+1.35 OPEN!)
	_add_steel_railing_span(col_root, st_int, Vector3(-SHAFT_INT_HALF, top_y, STAIR_RUN_END), Vector3(-STAIR_INNER, top_y, STAIR_RUN_END), c_post, c_rail)
	_add_steel_railing_span(col_root, st_int, Vector3(-STAIR_INNER, top_y, STAIR_RUN_END), Vector3(-STAIR_INNER, top_y, -STAIR_INNER), c_post, c_rail)
	_add_steel_railing_span(col_root, st_int, Vector3(-STAIR_INNER, top_y, -STAIR_INNER), Vector3(STAIR_RUN_END, top_y, -STAIR_INNER), c_post, c_rail)


static func _add_es_cutout_floor(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	top_y: float,
	m_conc: Material,
	c_tile: Color,
	c_post: Color,
	c_rail: Color
) -> void:
	# 3 non-overlapping slabs tiling [-3.50..+3.50]^2 minus East+South L-cutout
	_add_floor_slab_rect(static_arch, -SHAFT_INT_HALF, STAIR_INNER, -SHAFT_INT_HALF, STAIR_INNER, top_y, SLAB_T, m_conc)
	_add_floor_slab_rect(static_arch, -SHAFT_INT_HALF, -STAIR_RUN_END, STAIR_INNER, SHAFT_INT_HALF, top_y, SLAB_T, m_conc)
	_add_floor_slab_rect(static_arch, STAIR_INNER, SHAFT_INT_HALF, -SHAFT_INT_HALF, -STAIR_RUN_END, top_y, SLAB_T, m_conc)
	_st_add_box(st_int, Vector3(-0.65, top_y + 0.004, -0.65), Vector3(5.62, 0.008, 5.62), c_tile)
	# 1.0m Safety Railings along the 3 exposed interior edges of the East+South cutout (SW arrival mouth x=-1.35 OPEN!)
	_add_steel_railing_span(col_root, st_int, Vector3(SHAFT_INT_HALF, top_y, -STAIR_RUN_END), Vector3(STAIR_INNER, top_y, -STAIR_RUN_END), c_post, c_rail)
	_add_steel_railing_span(col_root, st_int, Vector3(STAIR_INNER, top_y, -STAIR_RUN_END), Vector3(STAIR_INNER, top_y, STAIR_INNER), c_post, c_rail)
	_add_steel_railing_span(col_root, st_int, Vector3(STAIR_INNER, top_y, STAIR_INNER), Vector3(-STAIR_RUN_END, top_y, STAIR_INNER), c_post, c_rail)


static func _add_floor_slab_rect(
	parent: Node3D,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	top_y: float,
	thick: float,
	mat: Material,
	cast_shadow: bool = true
) -> void:
	var sx := absf(x1 - x0)
	var sz := absf(z1 - z0)
	if sx < 0.04 or sz < 0.04:
		return
	WorldBuilderUtils.add_box(
		parent,
		Vector3((x0 + x1) * 0.5, top_y - thick * 0.5, (z0 + z1) * 0.5),
		Vector3(sx, thick, sz),
		mat,
		true,
		cast_shadow
	)


## Smooth 24.26-deg Stair Flight:
## - 1 invisible flush inclined BoxShape3D ramp collider (top face passes strictly through start_pos & end_pos!)
## - 10 crisp visual 3D treads + yellow safety nosing stripes + twin steel stringer beams (non-colliding!)
## - Continuous inner-side steel handrail + balustrade collider so player never steps off stair edge!
static func _add_stair_flight(
	col_root: Node3D,
	st_int: SurfaceTool,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	inner_side_dir: Vector3,
	c_tread: Color,
	c_nosing: Color,
	c_stringer: Color,
	c_post: Color,
	c_rail: Color
) -> void:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))
	var rot_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var local_up := rot_basis.y
	var ramp_t := 0.16

	# 1. Exact flush invisible inclined BoxShape3D ramp collider (0 lip at bottom or top!)
	var body := StaticBody3D.new()
	body.name = "StairRampCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid - local_up * (ramp_t * 0.5)
	body.basis = rot_basis
	body.set_meta("is_stair_ramp", true)
	body.set_meta("ramp_start", start_pos)
	body.set_meta("ramp_end", end_pos)
	body.set_meta("slope_deg", rad_to_deg(atan2(absf(diff.y), maxf(horiz_len, 0.01))))
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(width, ramp_t, slope_len)
	col.shape = shp
	body.add_child(col)
	col_root.add_child(body)

	# 2. Twin inclined steel side stringer beams under the treads
	var side_n := inner_side_dir.normalized()
	for s_sign: float in [-1.0, 1.0]:
		var s_off := side_n * (s_sign * (width * 0.5 - 0.05))
		var s_xf := Transform3D(rot_basis, mid + s_off - local_up * 0.11)
		_st_add_box_xf(st_int, s_xf, Vector3(0.08, 0.18, slope_len + 0.06), c_stringer)

	# 3. 10 Crisp Visual 3D Stair Treads + Yellow Anti-Slip Nosing Stripes (with_collider = false!)
	const STEPS := 10
	var step_depth := horiz_len / float(STEPS)
	var step_rise := diff.y / float(STEPS)
	var horiz_dir := Vector3(diff.x, 0.0, diff.z).normalized()
	var step_basis := Basis(Vector3.UP, yaw)
	for si in range(STEPS):
		var frac := (float(si) + 0.5) / float(STEPS)
		var tread_top_y := start_pos.y + (float(si) + 0.85) * step_rise
		var p_horiz := start_pos + horiz_dir * (frac * horiz_len)
		var tread_c := Vector3(p_horiz.x, tread_top_y - 0.032, p_horiz.z)
		_st_add_box_xf(st_int, Transform3D(step_basis, tread_c), Vector3(width - 0.06, 0.064, step_depth + 0.03), c_tread)
		# Crisp yellow safety nosing stripe at front edge of every step
		var nose_p := Vector3(p_horiz.x, tread_top_y + 0.004, p_horiz.z) - horiz_dir * (step_depth * 0.42)
		_st_add_box_xf(st_int, Transform3D(step_basis, nose_p), Vector3(width - 0.10, 0.014, 0.045), c_nosing)

	# 4. Inner-side sloped steel handrail + posts + collider
	var rail_off := side_n * (width * 0.5 - 0.03)
	_add_steel_railing_span(col_root, st_int, start_pos + rail_off, end_pos + rail_off, c_post, c_rail)


static func _add_steel_railing_span(
	col_root: Node3D,
	st_int: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	c_post: Color,
	c_rail: Color
) -> void:
	var rail_h := 0.98
	var mid_h := 0.48
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.08:
		return
	_st_add_strut(st_int, p0 + Vector3(0.0, rail_h, 0.0), p1 + Vector3(0.0, rail_h, 0.0), 0.028, c_rail, 6)
	_st_add_strut(st_int, p0 + Vector3(0.0, mid_h, 0.0), p1 + Vector3(0.0, mid_h, 0.0), 0.018, c_post, 6)
	var posts := maxi(2, int(roundf(length / 1.15)))
	for i in range(posts + 1):
		var bp := p0.lerp(p1, float(i) / float(posts))
		_st_add_strut(st_int, bp, bp + Vector3(0.0, rail_h, 0.0), 0.022, c_post, 6)

	var horiz_len := Vector2(diff.x, diff.z).length()
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = (p0 + p1) * 0.5 + Vector3(0.0, rail_h * 0.5, 0.0)
	body.rotation = Vector3(pitch, yaw, 0.0)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(0.08, rail_h, length)
	col.shape = shp
	body.add_child(col)
	col_root.add_child(body)


static func _add_glass_railing_span(
	col_root: Node3D,
	st_int: SurfaceTool,
	st_glass: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	c_post: Color,
	c_rail: Color
) -> void:
	var rail_h := 1.00
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.08:
		return
	# Top stainless handrail + bottom shoe + vertical stanchion posts
	_st_add_strut(st_int, p0 + Vector3(0.0, rail_h, 0.0), p1 + Vector3(0.0, rail_h, 0.0), 0.030, c_rail, 6)
	_st_add_strut(st_int, p0 + Vector3(0.0, 0.05, 0.0), p1 + Vector3(0.0, 0.05, 0.0), 0.024, c_post, 6)
	var posts := maxi(2, int(roundf(length / 1.25)))
	for i in range(posts + 1):
		var bp := p0.lerp(p1, float(i) / float(posts))
		_st_add_strut(st_int, bp, bp + Vector3(0.0, rail_h, 0.0), 0.024, c_post, 6)

	# Translucent tempered glass infill panel (inside Glass360Mesh!)
	var dir_h := Vector3(diff.x, 0.0, diff.z).normalized()
	var norm_h := Vector3(-dir_h.z, 0.0, dir_h.x)
	_st_add_quad_double(
		st_glass,
		p0 + Vector3(0.0, 0.08, 0.0),
		p1 + Vector3(0.0, 0.08, 0.0),
		p1 + Vector3(0.0, rail_h - 0.04, 0.0),
		p0 + Vector3(0.0, rail_h - 0.04, 0.0),
		norm_h
	)

	var yaw := atan2(diff.x, diff.z)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = (p0 + p1) * 0.5 + Vector3(0.0, rail_h * 0.5, 0.0)
	body.rotation.y = yaw
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(0.08, rail_h, length)
	col.shape = shp
	body.add_child(col)
	col_root.add_child(body)


# ==============================================================================
# 3. FURNISHING STORIES 0..3 (LOBBY, RADIO COMMS, RADAR/MET EQUIP, BRIEFING)
# ==============================================================================
static func _build_lower_story_interiors(
	col_root: Node3D,
	st_int: SurfaceTool,
	st_emit: SurfaceTool
) -> void:
	var c_wood := Color(0.56, 0.37, 0.21)
	var c_wood_lt := Color(0.76, 0.57, 0.36)
	var c_rack := Color(0.20, 0.24, 0.30)
	var c_panel := Color(0.32, 0.38, 0.46)
	var c_locker := Color(0.34, 0.44, 0.36)
	var c_navy := Color(0.16, 0.28, 0.46)
	var c_white := Color(0.88, 0.90, 0.91)
	var c_red := Color(0.78, 0.16, 0.14)
	var c_ceil_light := Color(0.98, 0.96, 0.88)
	var c_led_green := Color(0.18, 0.96, 0.48)
	var c_led_amber := Color(0.98, 0.74, 0.16)
	var c_led_cyan := Color(0.18, 0.86, 0.98)

	# --- GROUND FLOOR (Y = 0.015m): Lobby Reception Desk, Bench & Ceiling Light Strips ---
	var fy0 := 0.015
	# Reception Desk at (+1.55, fy0, -0.35), leaving clear path from South door (0,0,+3.5) -> West stairs (-2.85,0,+1.35)
	_st_add_box(st_int, Vector3(1.55, fy0 + 0.48, -0.35), Vector3(1.10, 0.96, 2.20), c_navy)
	_st_add_box(st_int, Vector3(1.55, fy0 + 0.99, -0.35), Vector3(1.22, 0.07, 2.30), c_wood_lt)
	_st_add_box(st_int, Vector3(1.06, fy0 + 1.12, -0.35), Vector3(0.22, 0.22, 2.26), c_white)
	# Desktop duty computer & open visitor logbook on reception desk
	_st_add_box(st_int, Vector3(1.62, fy0 + 1.24, -0.78), Vector3(0.06, 0.36, 0.52), c_rack)
	_st_add_box(st_emit, Vector3(1.58, fy0 + 1.24, -0.78), Vector3(0.02, 0.28, 0.44), c_led_cyan)
	_st_add_box(st_int, Vector3(1.36, fy0 + 1.05,  0.18), Vector3(0.32, 0.03, 0.42), c_white)
	_add_collider_box(col_root, Vector3(1.55, fy0 + 0.56, -0.35), Vector3(1.22, 1.12, 2.30))
	# Receptionist chair behind desk
	_st_add_cyl(st_int, Vector3(2.48, fy0 + 0.22, -0.45), 0.04, 0.24, 0.44, c_rack, 8)
	_st_add_box(st_int, Vector3(2.48, fy0 + 0.46, -0.45), Vector3(0.46, 0.07, 0.46), c_navy)
	_st_add_box(st_int, Vector3(2.70, fy0 + 0.76, -0.45), Vector3(0.07, 0.54, 0.44), c_navy)
	# Lobby waiting bench along East wall south of reception (x = +3.02, z = +1.95)
	_st_add_box(st_int, Vector3(3.02, fy0 + 0.44, 1.95), Vector3(0.52, 0.07, 1.60), c_wood_lt)
	_st_add_box(st_int, Vector3(3.02, fy0 + 0.22, 1.32), Vector3(0.46, 0.44, 0.08), c_rack)
	_st_add_box(st_int, Vector3(3.02, fy0 + 0.22, 2.58), Vector3(0.46, 0.44, 0.08), c_rack)
	_add_collider_box(col_root, Vector3(3.02, fy0 + 0.26, 1.95), Vector3(0.54, 0.52, 1.62))
	# Red Fire Extinguisher beside stairwell entry
	_st_add_cyl(st_int, Vector3(-1.82, fy0 + 0.30, 3.12), 0.09, 0.09, 0.58, c_red, 8)
	# Ceiling emissive light strips (Ground floor underside Y = 3.00m + stairwell landing fill, 0 dynamic lights!)
	_st_add_box(st_emit, Vector3( 0.40, 2.97,  0.40), Vector3(0.18, 0.04, 2.40), c_ceil_light)
	_st_add_box(st_emit, Vector3(-1.10, 2.97,  1.65), Vector3(1.80, 0.04, 0.18), c_ceil_light)
	_st_add_box(st_emit, Vector3(-2.85, 2.97,  2.55), Vector3(0.95, 0.04, 0.16), c_ceil_light)

	# --- FLOOR 1 (Y = 3.20m): VHF/UHF Radio Communications Racks & Backup Power Cabinets ---
	# Strictly inside center-south safe zone (x in [-2.00..+1.80], z in [-1.80..+1.95]) — 100% clear of East Flight 1A & South Flight 1B!
	var fy1 := FLOOR_H
	# 3 Tall 19-inch VHF/UHF Transceiver Racks (x in [-1.55..+0.95], z = +1.52, facing North into room)
	for ri in range(3):
		var rx := -1.22 + float(ri) * 0.90
		_st_add_box(st_int, Vector3(rx, fy1 + 1.06, 1.52), Vector3(0.76, 2.12, 0.72), c_rack)
		_st_add_box(st_int, Vector3(rx, fy1 + 1.42, 1.15), Vector3(0.64, 0.54, 0.04), c_panel)
		_st_add_box(st_int, Vector3(rx, fy1 + 0.72, 1.15), Vector3(0.64, 0.58, 0.04), c_panel)
		# Emissive status indicator bars (0 dynamic lights!)
		_st_add_box(st_emit, Vector3(rx - 0.14, fy1 + 1.60, 1.12), Vector3(0.24, 0.045, 0.02), c_led_green)
		_st_add_box(st_emit, Vector3(rx + 0.18, fy1 + 1.60, 1.12), Vector3(0.12, 0.045, 0.02), c_led_amber)
		_st_add_box(st_emit, Vector3(rx, fy1 + 1.18, 1.12), Vector3(0.42, 0.035, 0.02), c_led_cyan)
	_add_collider_box(col_root, Vector3(-0.32, fy1 + 1.06, 1.52), Vector3(2.62, 2.12, 0.76))
	# 2 Backup UPS Power Cabinets along inner West edge (-1.50, fy1, -0.45)
	_st_add_box(st_int, Vector3(-1.50, fy1 + 0.88, -0.45), Vector3(0.86, 1.76, 1.24), c_panel)
	_st_add_box(st_emit, Vector3(-1.06, fy1 + 1.48, -0.45), Vector3(0.02, 0.06, 0.58), c_led_green)
	_add_collider_box(col_root, Vector3(-1.50, fy1 + 0.88, -0.45), Vector3(0.90, 1.76, 1.28))
	# Ceiling light strips (Floor 1 underside Y = 6.20m + stairwell fill)
	_st_add_box(st_emit, Vector3(0.0, 6.17, -0.20), Vector3(2.40, 0.04, 0.18), c_ceil_light)
	_st_add_box(st_emit, Vector3(2.85, 6.17, -2.55), Vector3(0.95, 0.04, 0.16), c_ceil_light)

	# --- FLOOR 2 (Y = 6.40m): Airport Surveillance Radar & Meteorology Equipment Consoles ---
	# Strictly inside center-north safe zone (x in [-1.95..+1.85], z in [-1.95..+1.85]) — 100% clear of West Flight 2A & North Flight 2B!
	var fy2 := FLOOR_H * 2.0
	# PSR/SSR Signal Processor Cabinets (-1.15, fy2, -1.48)
	_st_add_box(st_int, Vector3(-1.15, fy2 + 1.04, -1.48), Vector3(1.38, 2.08, 0.74), c_rack)
	_st_add_box(st_int, Vector3(-1.15, fy2 + 1.38, -1.10), Vector3(1.20, 0.56, 0.04), c_panel)
	_st_add_box(st_emit, Vector3(-1.42, fy2 + 1.54, -1.07), Vector3(0.42, 0.05, 0.02), c_led_green)
	_st_add_box(st_emit, Vector3(-0.84, fy2 + 1.54, -1.07), Vector3(0.36, 0.05, 0.02), c_led_cyan)
	_add_collider_box(col_root, Vector3(-1.15, fy2 + 1.04, -1.48), Vector3(1.42, 2.08, 0.78))
	# Meteorology / Anemometer Diagnostic Console Desk (+0.78, fy2, -1.42)
	_st_add_box(st_int, Vector3(0.78, fy2 + 0.42, -1.42), Vector3(1.96, 0.84, 0.86), c_rack)
	_st_add_box(st_int, Vector3(0.78, fy2 + 0.87, -1.42), Vector3(2.04, 0.06, 0.92), c_panel)
	_st_add_box(st_int, Vector3(0.32, fy2 + 1.18, -1.58), Vector3(0.68, 0.50, 0.30), c_rack)
	_st_add_box(st_int, Vector3(1.24, fy2 + 1.18, -1.58), Vector3(0.68, 0.50, 0.30), c_rack)
	_st_add_box(st_emit, Vector3(0.32, fy2 + 1.19, -1.42), Vector3(0.54, 0.34, 0.02), c_led_green)
	_st_add_box(st_emit, Vector3(1.24, fy2 + 1.19, -1.42), Vector3(0.54, 0.34, 0.02), c_led_cyan)
	_add_collider_box(col_root, Vector3(0.78, fy2 + 0.68, -1.42), Vector3(2.04, 1.36, 0.92))
	# Ceiling light strips (Floor 2 underside Y = 9.40m + stairwell fill)
	_st_add_box(st_emit, Vector3(-0.20, 9.37, 0.15), Vector3(2.40, 0.04, 0.18), c_ceil_light)
	_st_add_box(st_emit, Vector3(-2.85, 9.37, 2.55), Vector3(0.95, 0.04, 0.16), c_ceil_light)

	# --- FLOOR 3 (Y = 9.60m): Air-Traffic Shift Briefing & Crew Rest Room ---
	# Strictly inside center safe zone (x in [-1.95..+1.85], z in [-1.85..+1.95]) — 100% clear of East Flight 3A & South Flight 3B!
	var fy3 := FLOOR_H * 3.0
	# Shift Briefing Table (-0.25, fy3, -0.35) + 4 Chairs
	_st_add_box(st_int, Vector3(-0.25, fy3 + 0.76, -0.35), Vector3(1.86, 0.07, 0.96), c_wood_lt)
	for lx: float in [-1.06, 0.56]:
		for lz: float in [-0.74, 0.04]:
			_st_add_box(st_int, Vector3(lx, fy3 + 0.38, lz), Vector3(0.07, 0.76, 0.07), c_wood)
	# Flight briefing clipboard & ceramic teapot on table
	_st_add_box(st_int, Vector3(-0.65, fy3 + 0.81, -0.38), Vector3(0.32, 0.02, 0.42), c_white)
	_st_add_cyl(st_int, Vector3(0.18, fy3 + 0.88, -0.34), 0.08, 0.10, 0.16, c_white, 8)
	_add_collider_box(col_root, Vector3(-0.25, fy3 + 0.42, -0.35), Vector3(1.88, 0.84, 0.98))
	# 4 Briefing Chairs around table
	for cx: float in [-0.68, 0.18]:
		for cz_dir: float in [-1.0, 1.0]:
			var cz := -0.35 + cz_dir * 0.72
			_st_add_box(st_int, Vector3(cx, fy3 + 0.45, cz), Vector3(0.42, 0.06, 0.42), c_navy)
			_st_add_box(st_int, Vector3(cx, fy3 + 0.72, cz + cz_dir * 0.18), Vector3(0.40, 0.46, 0.06), c_navy)
			_st_add_box(st_int, Vector3(cx, fy3 + 0.22, cz), Vector3(0.36, 0.44, 0.36), c_rack)
	# 3 Tall Crew Shift Lockers cleanly inside South-Center zone (z = +1.62, strictly north of Flight 3B at z = +2.20!)
	for li in range(3):
		var lx2 := -1.10 + float(li) * 0.74
		_st_add_box(st_int, Vector3(lx2, fy3 + 0.98, 1.62), Vector3(0.68, 1.96, 0.56), c_locker)
		_st_add_box(st_int, Vector3(lx2 + 0.22, fy3 + 1.06, 1.32), Vector3(0.04, 0.16, 0.04), c_white)
	_add_collider_box(col_root, Vector3(-0.36, fy3 + 0.98, 1.62), Vector3(2.20, 1.96, 0.60))
	# Shift Whiteboard on East NE Foyer wall (x = +3.43, z = -2.42, strictly north of Flight 3A start z = -1.35!)
	_st_add_box(st_int, Vector3(3.43, fy3 + 1.65, -2.42), Vector3(0.05, 1.04, 1.56), c_white)
	_st_add_box(st_int, Vector3(3.44, fy3 + 1.65, -2.42), Vector3(0.04, 1.12, 1.64), c_rack)
	# Ceiling light strips (Floor 3 underside Y = 12.56m + stairwell fill, 100% open below hollow collar!)
	_st_add_box(st_emit, Vector3(-0.15, 12.53, 0.20), Vector3(2.40, 0.04, 0.18), c_ceil_light)
	_st_add_box(st_emit, Vector3( 2.85, 12.53, -2.55), Vector3(0.95, 0.04, 0.16), c_ceil_light)


# ==============================================================================
# 4. FLOOR 4: 360-DEG REVERSE-RAKED GLASS CAB, CATWALK, CONSOLE & ROOF
# ==============================================================================
static func _build_floor4_control_cab_and_roof(
	static_arch: Node3D,
	col_root: Node3D,
	st_int: SurfaceTool,
	st_emit: SurfaceTool,
	st_glass: SurfaceTool,
	m_conc: Material,
	m_steel: Material
) -> void:
	var fy := FLOOR4_Y # 12.80m
	var wh := CAB_WAIST_TOP_Y - fy # 0.92m
	var w_cy := fy + wh * 0.5 # 13.26m
	var w_t := CAB_WAIST_EXT_HALF - CAB_WAIST_INT_HALF # 0.20m
	var w_mid := (CAB_WAIST_EXT_HALF + CAB_WAIST_INT_HALF) * 0.5 # 4.52m

	var c_console_body := Color(0.18, 0.22, 0.28)
	var c_console_top := Color(0.32, 0.36, 0.42)
	var c_console_trim := Color(0.74, 0.56, 0.34)
	var c_chair := Color(0.16, 0.28, 0.46)
	var c_steel_lt := Color(0.70, 0.74, 0.78)
	var c_roof_blue := Color(0.22, 0.42, 0.64)
	var c_ceil_strip := Color(0.96, 0.95, 0.88)
	var c_beacon_red := Color(1.0, 0.16, 0.10)
	var c_led_green := Color(0.16, 0.96, 0.44)
	var c_led_amber := Color(0.98, 0.76, 0.14)

	# --- 4A. CAB WAIST PARAPET WALL (local Y = 12.80..13.72m, solid collider, OPEN South walk-out doorway!) ---
	# North waist wall (full width)
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, w_cy, -w_mid), Vector3(CAB_WAIST_EXT_HALF * 2.0, wh, w_t), m_conc, true, true)
	# East & West waist walls (trimmed cleanly inside North/South caps)
	WorldBuilderUtils.add_box(static_arch, Vector3( w_mid, w_cy, 0.0), Vector3(w_t, wh, CAB_WAIST_INT_HALF * 2.0), m_conc, true, true)
	WorldBuilderUtils.add_box(static_arch, Vector3(-w_mid, w_cy, 0.0), Vector3(w_t, wh, CAB_WAIST_INT_HALF * 2.0), m_conc, true, true)
	# South waist wall segmented around 1.40m open doorway x in [-3.80..-2.40] (ZERO collider in doorway!)
	_add_wall_seg_x(static_arch, -CAB_WAIST_EXT_HALF, CAB_DOOR_X0, w_mid, fy, CAB_WAIST_TOP_Y, w_t, m_conc)
	_add_wall_seg_x(static_arch,  CAB_DOOR_X1, CAB_WAIST_EXT_HALF, w_mid, fy, CAB_WAIST_TOP_Y, w_t, m_conc)
	# Dark steel windowsill cap around waist top (Y = 13.73m)
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, CAB_WAIST_TOP_Y + 0.02, -w_mid), Vector3(CAB_WAIST_EXT_HALF * 2.0 + 0.06, 0.06, w_t + 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(static_arch, Vector3( w_mid, CAB_WAIST_TOP_Y + 0.02, 0.0), Vector3(w_t + 0.08, 0.06, CAB_WAIST_EXT_HALF * 2.0 + 0.06), m_steel, false, false)
	WorldBuilderUtils.add_box(static_arch, Vector3(-w_mid, CAB_WAIST_TOP_Y + 0.02, 0.0), Vector3(w_t + 0.08, 0.06, CAB_WAIST_EXT_HALF * 2.0 + 0.06), m_steel, false, false)
	WorldBuilderUtils.add_box(static_arch, Vector3((-CAB_WAIST_EXT_HALF + CAB_DOOR_X0) * 0.5, CAB_WAIST_TOP_Y + 0.02, w_mid), Vector3(CAB_WAIST_EXT_HALF + CAB_DOOR_X0 + 0.04, 0.06, w_t + 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(static_arch, Vector3((CAB_DOOR_X1 + CAB_WAIST_EXT_HALF) * 0.5, CAB_WAIST_TOP_Y + 0.02, w_mid), Vector3(CAB_WAIST_EXT_HALF - CAB_DOOR_X1 + 0.04, 0.06, w_t + 0.08), m_steel, false, false)

	# --- 4B. TRUE 360-DEGREE REVERSE-RAKED (12 DEG) TRANSPARENT GLASS BAND (Y = 13.72..15.72m) ---
	var rake_rad := deg_to_rad(CAB_RAKE_DEG)
	var flare := CAB_GLASS_H * tan(rake_rad) # +0.4251m outward flare!
	var rb := CAB_GLASS_BOT_HALF # 4.52m
	var rt := rb + flare # 4.9451m
	var yb := CAB_WAIST_TOP_Y # 13.72m
	var yt := CAB_GLASS_TOP_Y # 15.72m
	var y_mid_g := (yb + yt) * 0.5 # 14.72m
	var r_mid_g := (rb + rt) * 0.5 # 4.7326m
	var pane_slope_h := CAB_GLASS_H / cos(rake_rad)

	# 1. North Panoramic Glass Wall (-Z)
	_st_add_quad_double(
		st_glass,
		Vector3(-rb, yb, -rb), Vector3( rb, yb, -rb),
		Vector3( rt, yt, -rt), Vector3(-rt, yt, -rt),
		Vector3(0.0, -sin(rake_rad), -cos(rake_rad))
	)
	_add_tilted_collider_box(col_root, Vector3(0.0, y_mid_g, -r_mid_g), Vector3(rt * 2.0, pane_slope_h, 0.08), Vector3(-rake_rad, 0.0, 0.0))

	# 2. East Panoramic Glass Wall (+X)
	_st_add_quad_double(
		st_glass,
		Vector3( rb, yb, -rb), Vector3( rb, yb,  rb),
		Vector3( rt, yt,  rt), Vector3( rt, yt, -rt),
		Vector3( cos(rake_rad), -sin(rake_rad), 0.0)
	)
	_add_tilted_collider_box(col_root, Vector3( r_mid_g, y_mid_g, 0.0), Vector3(0.08, pane_slope_h, rt * 2.0), Vector3(0.0, 0.0, -rake_rad))

	# 3. West Panoramic Glass Wall (-X)
	_st_add_quad_double(
		st_glass,
		Vector3(-rb, yb,  rb), Vector3(-rb, yb, -rb),
		Vector3(-rt, yt, -rt), Vector3(-rt, yt,  rt),
		Vector3(-cos(rake_rad), -sin(rake_rad), 0.0)
	)
	_add_tilted_collider_box(col_root, Vector3(-r_mid_g, y_mid_g, 0.0), Vector3(0.08, pane_slope_h, rt * 2.0), Vector3(0.0, 0.0,  rake_rad))

	# 4. South Panoramic Glass Wall (+Z) split cleanly around open walk-out doorway x in [-3.80..-2.40]!
	#    West-of-door glass pane: [-rb..-3.80] -> [-rt..-3.80]
	_st_add_quad_double(
		st_glass,
		Vector3(-rb, yb, rb), Vector3(CAB_DOOR_X0, yb, rb),
		Vector3(CAB_DOOR_X0, yt, rt), Vector3(-rt, yt, rt),
		Vector3(0.0, -sin(rake_rad), cos(rake_rad))
	)
	_add_tilted_collider_box(
		col_root,
		Vector3((-r_mid_g + CAB_DOOR_X0) * 0.5, y_mid_g, r_mid_g),
		Vector3(r_mid_g + CAB_DOOR_X0, pane_slope_h, 0.08),
		Vector3(rake_rad, 0.0, 0.0)
	)
	#    East-of-door glass pane: [-2.40..+rb] -> [-2.40..+rt]
	_st_add_quad_double(
		st_glass,
		Vector3(CAB_DOOR_X1, yb, rb), Vector3( rb, yb, rb),
		Vector3( rt, yt, rt), Vector3(CAB_DOOR_X1, yt, rt),
		Vector3(0.0, -sin(rake_rad), cos(rake_rad))
	)
	_add_tilted_collider_box(
		col_root,
		Vector3((CAB_DOOR_X1 + r_mid_g) * 0.5, y_mid_g, r_mid_g),
		Vector3(r_mid_g - CAB_DOOR_X1, pane_slope_h, 0.08),
		Vector3(rake_rad, 0.0, 0.0)
	)
	#    Transom glass pane above doorway (Y = 15.20..15.72m -> leaves 2.40m vertical doorway height completely clear!)
	var z_door_top := rb + (CAB_DOOR_TOP_Y - yb) * tan(rake_rad)
	_st_add_quad_double(
		st_glass,
		Vector3(CAB_DOOR_X0, CAB_DOOR_TOP_Y, z_door_top), Vector3(CAB_DOOR_X1, CAB_DOOR_TOP_Y, z_door_top),
		Vector3(CAB_DOOR_X1, yt, rt), Vector3(CAB_DOOR_X0, yt, rt),
		Vector3(0.0, -sin(rake_rad), cos(rake_rad))
	)
	# V6.0.1: Sealed Steel Walk-Out Doorway Frame — lower vertical waist jambs + 12-deg raked mullions flush to glass & header (0cm gap!)
	var d_waist_h := yb - fy # 0.92m
	WorldBuilderUtils.add_box(static_arch, Vector3(CAB_DOOR_X0 - 0.045, fy + d_waist_h * 0.5, rb), Vector3(0.09, d_waist_h, 0.24), m_steel, false, false)
	WorldBuilderUtils.add_box(static_arch, Vector3(CAB_DOOR_X1 + 0.045, fy + d_waist_h * 0.5, rb), Vector3(0.09, d_waist_h, 0.24), m_steel, false, false)
	# Continuous 12-deg raked steel doorway jamb mullions flush with glass pane edges from waist (Y=13.72) to roof (Y=15.72)!
	_st_add_strut(st_int, Vector3(CAB_DOOR_X0 - 0.045, yb - 0.02, rb), Vector3(CAB_DOOR_X0 - 0.045, yt + 0.02, rt), 0.068, Color(0.20, 0.28, 0.38), 6)
	_st_add_strut(st_int, Vector3(CAB_DOOR_X1 + 0.045, yb - 0.02, rb), Vector3(CAB_DOOR_X1 + 0.045, yt + 0.02, rt), 0.068, Color(0.20, 0.28, 0.38), 6)
	WorldBuilderUtils.add_box(static_arch, Vector3((CAB_DOOR_X0 + CAB_DOOR_X1) * 0.5, CAB_DOOR_TOP_Y + 0.04, z_door_top), Vector3(CAB_DOOR_X1 - CAB_DOOR_X0 + 0.18, 0.09, 0.22), m_steel, false, false)

	# Slender Tilted Steel Corner Mullions (0.16m) & Mid-Span Mullions (0.10m) — minimal visual occlusion!
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_st_add_strut(st_int, Vector3(sx * rb, yb, sz * rb), Vector3(sx * rt, yt, sz * rt), 0.085, Color(0.20, 0.28, 0.38), 6)
	_st_add_strut(st_int, Vector3(0.0, yb, -rb), Vector3(0.0, yt, -rt), 0.048, Color(0.20, 0.28, 0.38), 6)
	_st_add_strut(st_int, Vector3( rb, yb, 0.0), Vector3( rt, yt, 0.0), 0.048, Color(0.20, 0.28, 0.38), 6)
	_st_add_strut(st_int, Vector3(-rb, yb, 0.0), Vector3(-rt, yt, 0.0), 0.048, Color(0.20, 0.28, 0.38), 6)
	_st_add_strut(st_int, Vector3(1.10, yb, rb), Vector3(1.10, yt, rt), 0.048, Color(0.20, 0.28, 0.38), 6)

	# --- 4C. EXTERIOR 360-DEGREE OBSERVATION CATWALK SAFETY RAILING (11.4m x 11.4m, height 1.05m) ---
	var r_edge := CATWALK_HALF - 0.06 # 5.64m
	var rail_h := 1.05
	for s_dir: float in [-1.0, 1.0]:
		# North & South catwalk rails + kickplates
		WorldBuilderUtils.add_box(static_arch, Vector3(0.0, fy + rail_h, s_dir * r_edge), Vector3(r_edge * 2.0 + 0.08, 0.06, 0.06), m_steel, false, false)
		WorldBuilderUtils.add_box(static_arch, Vector3(0.0, fy + 0.54, s_dir * r_edge), Vector3(r_edge * 2.0 + 0.06, 0.04, 0.04), m_steel, false, false)
		WorldBuilderUtils.add_box(static_arch, Vector3(0.0, fy + 0.08, s_dir * r_edge), Vector3(r_edge * 2.0 + 0.06, 0.14, 0.05), m_steel, false, false)
		# East & West catwalk rails + kickplates
		WorldBuilderUtils.add_box(static_arch, Vector3(s_dir * r_edge, fy + rail_h, 0.0), Vector3(0.06, 0.06, r_edge * 2.0 + 0.08), m_steel, false, false)
		WorldBuilderUtils.add_box(static_arch, Vector3(s_dir * r_edge, fy + 0.54, 0.0), Vector3(0.04, 0.04, r_edge * 2.0 + 0.06), m_steel, false, false)
		WorldBuilderUtils.add_box(static_arch, Vector3(s_dir * r_edge, fy + 0.08, 0.0), Vector3(0.05, 0.14, r_edge * 2.0 + 0.06), m_steel, false, false)
		# Vertical stanchion posts every ~1.88m
		for pi in range(7):
			var p_ofs := lerpf(-r_edge, r_edge, float(pi) / 6.0)
			WorldBuilderUtils.add_box(static_arch, Vector3(p_ofs, fy + rail_h * 0.5, s_dir * r_edge), Vector3(0.05, rail_h, 0.05), m_steel, false, false)
			if pi > 0 and pi < 6:
				WorldBuilderUtils.add_box(static_arch, Vector3(s_dir * r_edge, fy + rail_h * 0.5, p_ofs), Vector3(0.05, rail_h, 0.05), m_steel, false, false)
		# Solid outer perimeter colliders at +/-5.66m (inner face +/-5.62m -> 1.00m wide walk corridor all 360 deg!)
		_add_collider_box(col_root, Vector3(0.0, fy + 0.58, s_dir * 5.66), Vector3(11.40, 1.16, 0.08))
		_add_collider_box(col_root, Vector3(s_dir * 5.66, fy + 0.58, 0.0), Vector3(0.08, 1.16, 11.40))

	# --- 4D. U-SHAPED ATC COMMAND CONSOLE (FACING NORTH -Z, Y <= 13.72m -> NEVER BLOCKS GLASS!) ---
	# Center North Console Desk: x in [-2.65..+2.65], z in [-4.32..-3.54], top Y = 13.64m
	_st_add_box(st_int, Vector3(0.0, fy + 0.40, -3.93), Vector3(5.30, 0.80, 0.78), c_console_body)
	_st_add_box(st_int, Vector3(0.0, fy + 0.83, -3.91), Vector3(5.40, 0.06, 0.84), c_console_top)
	_st_add_box(st_int, Vector3(0.0, fy + 0.83, -3.48), Vector3(5.40, 0.06, 0.06), c_console_trim)
	_add_collider_box(col_root, Vector3(0.0, fy + 0.45, -3.93), Vector3(5.36, 0.90, 0.82))

	# West Return Wing: x in [-3.42..-2.65], z in [-4.32..-2.15]
	_st_add_box(st_int, Vector3(-3.04, fy + 0.40, -3.24), Vector3(0.76, 0.80, 2.16), c_console_body)
	_st_add_box(st_int, Vector3(-3.04, fy + 0.83, -3.24), Vector3(0.82, 0.06, 2.22), c_console_top)
	_add_collider_box(col_root, Vector3(-3.04, fy + 0.45, -3.24), Vector3(0.80, 0.90, 2.20))

	# East Return Wing: x in [+2.65..+3.42], z in [-4.32..-2.15]
	_st_add_box(st_int, Vector3( 3.04, fy + 0.40, -3.24), Vector3(0.76, 0.80, 2.16), c_console_body)
	_st_add_box(st_int, Vector3( 3.04, fy + 0.83, -3.24), Vector3(0.82, 0.06, 2.22), c_console_top)
	_add_collider_box(col_root, Vector3( 3.04, fy + 0.45, -3.24), Vector3(0.80, 0.90, 2.20))

	# 4 Low-Profile Angled Monitor Housings on North Console (top Y = 13.70m <= 13.72m!)
	for mx: float in [-1.65, -0.55, 0.55, 1.65]:
		_st_add_box(st_int, Vector3(mx, fy + 0.98, -4.08), Vector3(0.86, 0.38, 0.24), c_console_body, Vector3(-0.32, 0.0, 0.0))
		_st_add_box(st_int, Vector3(mx, fy + 0.88, -3.72), Vector3(0.46, 0.03, 0.18), Color(0.14, 0.16, 0.19))

	# VHF Radio Handsets, Gooseneck Microphones & Airfield Runway Lighting Control Panel (East/West wings)
	_st_add_box(st_int, Vector3(-3.00, fy + 0.91, -2.75), Vector3(0.46, 0.10, 0.62), c_console_body)
	_st_add_box(st_emit, Vector3(-2.98, fy + 0.97, -2.92), Vector3(0.08, 0.02, 0.16), c_led_green)
	_st_add_box(st_emit, Vector3(-2.98, fy + 0.97, -2.68), Vector3(0.08, 0.02, 0.16), c_led_amber)
	_st_add_box(st_emit, Vector3(-2.98, fy + 0.97, -2.48), Vector3(0.08, 0.02, 0.10), c_beacon_red)
	_st_add_box(st_int, Vector3( 3.00, fy + 0.92, -2.75), Vector3(0.42, 0.12, 0.56), c_console_body)
	_st_add_cyl(st_int, Vector3(-1.12, fy + 0.98, -3.68), 0.014, 0.024, 0.26, c_steel_lt, 6)
	_st_add_cyl(st_int, Vector3( 0.12, fy + 0.98, -3.68), 0.014, 0.024, 0.26, c_steel_lt, 6)

	# 2 Ergonomic Swivel Chairs (seat_height = 0.46m): Chair 1 under Officer 1, Chair 2 at East desk slot
	for ch_pos: Vector3 in [Vector3(-0.95, fy, -2.95), Vector3(1.10, fy, -2.95)]:
		_st_add_cyl(st_int, ch_pos + Vector3(0.0, 0.04, 0.0), 0.26, 0.30, 0.07, c_console_body, 8)
		_st_add_cyl(st_int, ch_pos + Vector3(0.0, 0.24, 0.0), 0.045, 0.045, 0.38, c_steel_lt, 6)
		_st_add_box(st_int, ch_pos + Vector3(0.0, 0.45, 0.0), Vector3(0.48, 0.07, 0.48), c_chair)
		_st_add_box(st_int, ch_pos + Vector3(0.0, 0.75, 0.22), Vector3(0.46, 0.54, 0.07), c_chair)

	# Tripod Observation Binoculars at NW cab corner (-3.85, fy, -3.55) aimed North-West across Runway 09/27!
	var bino_base := Vector3(-3.85, fy, -3.55)
	var bino_head := bino_base + Vector3(0.0, 1.44, 0.0)
	for bi in range(3):
		var ba := float(bi) * (TAU / 3.0) + 0.35
		_st_add_strut(st_int, bino_base + Vector3(cos(ba) * 0.34, 0.0, sin(ba) * 0.34), bino_head, 0.018, c_steel_lt, 6)
	_st_add_cyl(st_int, bino_head + Vector3(-0.05, 0.06, -0.04), 0.042, 0.032, 0.34, c_console_body, 8, Vector3(PI * 0.5 - 0.06, 0.22, 0.0))
	_st_add_cyl(st_int, bino_head + Vector3( 0.05, 0.06, -0.04), 0.042, 0.032, 0.34, c_console_body, 8, Vector3(PI * 0.5 - 0.06, 0.22, 0.0))

	# --- 4E. OVERHANGING SUN-SHADE ROOF CANOPY, ANTENNAS & TWIN RED OBSTRUCTION BEACONS (Y = 15.72..18.60m) ---
	# Flared Overhanging Sun-Shade Eave Slab (11.10m x 11.10m, x,z in [-5.55..+5.55] < +/-5.70m!)
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, 15.87, 0.0), Vector3(11.10, 0.30, 11.10), m_conc, true, true)
	# Crisp Naval-Blue Angled Roof Fascia Rim (Y = 15.82..16.20m)
	_st_add_box(st_int, Vector3(0.0, 16.02, -5.56), Vector3(11.16, 0.36, 0.14), c_roof_blue)
	_st_add_box(st_int, Vector3(0.0, 16.02,  5.56), Vector3(11.16, 0.36, 0.14), c_roof_blue)
	_st_add_box(st_int, Vector3(-5.56, 16.02, 0.0), Vector3(0.14, 0.36, 11.16), c_roof_blue)
	_st_add_box(st_int, Vector3( 5.56, 16.02, 0.0), Vector3(0.14, 0.36, 11.16), c_roof_blue)
	# Stepped Rooftop Equipment Penthouse & Cap (Y = 16.02..17.30m)
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, 16.42, 0.0), Vector3(8.20, 0.80, 8.20), m_conc, false, true)
	WorldBuilderUtils.add_box(static_arch, Vector3(0.0, 17.04, 0.0), Vector3(5.20, 0.52, 5.20), m_steel, false, false)
	# Interior Cab Ceiling Emissive Light Strips (under roof soffit Y = 15.70m, 0 dynamic lights!)
	for sz_l: float in [-2.20, 2.20]:
		_st_add_box(st_emit, Vector3(0.0, 15.69, sz_l), Vector3(4.60, 0.035, 0.16), c_ceil_strip)

	# 4 VHF/UHF Aviation Whip Antennas at Roof Corners (Y = 16.82..19.32m)
	for ax: float in [-3.40, 3.40]:
		for az: float in [-3.40, 3.40]:
			WorldBuilderUtils.add_cylinder(static_arch, Vector3(ax, 18.06, az), 0.018, 0.036, 2.48, m_steel, false, false, 6)

	# Twin Red Aviation Obstruction Beacons on diagonal roof corners (emissive ONLY, 0 dynamic lights!)
	for bp: Vector3 in [Vector3(-4.20, 16.82, -4.20), Vector3(4.20, 16.82, 4.20)]:
		WorldBuilderUtils.add_cylinder(static_arch, bp + Vector3(0.0, 0.45, 0.0), 0.04, 0.055, 0.90, m_steel, false, false, 6)
		_st_add_sphere(st_emit, bp + Vector3(0.0, 0.98, 0.0), 0.16, c_beacon_red, 10, 6)

	# Central Tapered Steel Airport Radar Pedestal Mast (Y = 17.28..18.48m -> Radar Pivot at local Y = 18.60m!)
	WorldBuilderUtils.add_cylinder(static_arch, Vector3(0.0, 17.88, 0.0), 0.22, 0.34, 1.24, m_steel, false, false, 10)


# ==============================================================================
# 5. ROTATING PRIMARY / SECONDARY AIRPORT SURVEILLANCE RADAR (local Y = 18.60m)
# ==============================================================================
static func _build_rotating_radar(tower_root: Node3D) -> Node3D:
	var radar_pivot := Node3D.new()
	radar_pivot.name = "ATCRadarPivot"
	radar_pivot.position = Vector3(0.0, RADAR_PIVOT_Y, 0.0)
	radar_pivot.set_meta("no_batch", true)
	tower_root.add_child(radar_pivot)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.90, 0.91, 0.92)
	var c_orange := Color(0.88, 0.34, 0.12)
	var c_yellow := Color(0.90, 0.72, 0.16)
	var c_steel := Color(0.24, 0.30, 0.38)

	# Rotating Pedestal Turntable Hub
	_st_add_cyl(st, Vector3(0.0, -0.10, 0.0), 0.28, 0.32, 0.30, c_steel, 10)
	# Primary S-Band Surveillance Radar Curved-Profile Array (4.20m wide!)
	_st_add_box(st, Vector3(0.0, 0.16, 0.0), Vector3(3.60, 0.44, 0.28), c_white)
	_st_add_box(st, Vector3(-1.95, 0.16, 0.04), Vector3(0.34, 0.42, 0.26), c_orange, Vector3(0.0,  0.18, 0.0))
	_st_add_box(st, Vector3( 1.95, 0.16, 0.04), Vector3(0.34, 0.42, 0.26), c_orange, Vector3(0.0, -0.18, 0.0))
	# Feed Horn Boom projecting forward (+Z)
	_st_add_box(st, Vector3(0.0, 0.16, 0.36), Vector3(0.10, 0.10, 0.48), c_steel)
	_st_add_box(st, Vector3(0.0, 0.16, 0.62), Vector3(0.26, 0.20, 0.16), c_orange)
	# Secondary IFF / SSR Interrogation Bar stacked cleanly above Primary
	_st_add_box(st, Vector3(0.0, 0.56, 0.0), Vector3(2.40, 0.18, 0.14), c_yellow)
	_st_add_box(st, Vector3(-0.75, 0.42, 0.0), Vector3(0.07, 0.14, 0.08), c_steel)
	_st_add_box(st, Vector3( 0.75, 0.42, 0.0), Vector3(0.07, 0.14, 0.08), c_steel)

	var mat_rad := StandardMaterial3D.new()
	mat_rad.vertex_color_use_as_albedo = true
	mat_rad.albedo_color = Color.WHITE
	mat_rad.roughness = 0.74
	mat_rad.metallic = 0.14
	mat_rad.metallic_specular = 0.22

	var mi_rad := _commit_st_mesh(st, mat_rad, "ATCRadarBarMesh", false)
	mi_rad.set_meta("no_batch", true)
	radar_pivot.add_child(mi_rad)
	return radar_pivot


# ==============================================================================
# 6. 2 LIVE ARTICULATED AIR TRAFFIC CONTROLLERS ON FLOOR 4 (cast_shadow = OFF)
# ==============================================================================
static func _build_atc_controllers(tower_root: Node3D) -> Array[Dictionary]:
	var grp := Node3D.new()
	grp.name = "ATCControllersGroup"
	grp.set_meta("no_batch", true)
	tower_root.add_child(grp)

	var list: Array[Dictionary] = []

	# Officer 1: Seated Radar / Air Traffic Controller at North Console (-0.95, 12.80, -2.95) facing North (-Z)
	var n1 := Node3D.new()
	n1.name = "ATCController_Radar"
	n1.position = Vector3(-0.95, FLOOR4_Y, -2.95)
	n1.rotation.y = 0.0
	n1.set_meta("no_batch", true)
	grp.add_child(n1)

	var rig1 := HumanoidRigHelper.build_character_rig(n1, false, "male_adult")
	if not rig1.is_empty():
		HumanoidRigHelper.apply_appearance(rig1, {
			"uniform_style": "ceremonial_white",
			"shirt": Color(0.95, 0.96, 0.98),
			"trousers": Color(0.10, 0.16, 0.28),
			"shoes": Color(0.10, 0.10, 0.12),
			"skin_tone": "medium",
			"hat": "none",
		})
		_apply_npc_vis_guard(rig1.get("root") as Node, 150.0)
		HumanoidRigHelper.apply_pose(rig1, "type_radar", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46)

	list.append({
		"node": n1,
		"rig": rig1,
		"role": "radar_controller",
		"base_yaw": 0.0,
		"activity": "type_radar",
		"seat_height": 0.46,
		"is_seated": true,
		"salute_on_approach": false,
		"phase_offset": 0.0,
		"last_t": 0.0,
	})

	# Officer 2: Standing Flight Director near North-East Glass (+1.95, 12.80, -2.55) observing Runway 09/27
	# Automatically turns & executes crisp Vietnamese Naval salute when Commander steps onto Floor 4 (< 7m)!
	var n2 := Node3D.new()
	n2.name = "ATCController_Director"
	n2.position = Vector3(1.95, FLOOR4_Y, -2.55)
	n2.rotation.y = 0.22
	n2.set_meta("no_batch", true)
	grp.add_child(n2)

	var rig2 := HumanoidRigHelper.build_character_rig(n2, false, "male_adult")
	if not rig2.is_empty():
		HumanoidRigHelper.apply_appearance(rig2, {
			"uniform_style": "ceremonial_white",
			"shirt": Color(0.95, 0.96, 0.98),
			"trousers": Color(0.10, 0.16, 0.28),
			"shoes": Color(0.10, 0.10, 0.12),
			"skin_tone": "tanned",
			"hat": "peaked_cap",
			"hat_color": Color(0.95, 0.96, 0.98),
		})
		_apply_npc_vis_guard(rig2.get("root") as Node, 150.0)
		HumanoidRigHelper.apply_pose(rig2, "idle", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46)

	list.append({
		"node": n2,
		"rig": rig2,
		"role": "flight_director",
		"base_yaw": 0.22,
		"activity": "idle",
		"seat_height": 0.46,
		"is_seated": false,
		"salute_on_approach": true,
		"phase_offset": 1.7,
		"last_t": 0.0,
	})

	return list


static func _apply_npc_vis_guard(root_node: Node, max_dist: float) -> void:
	if root_node == null:
		return
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is GeometryInstance3D:
			var gi := cur as GeometryInstance3D
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gi.visibility_range_end = max_dist
			gi.visibility_range_end_margin = 16.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		for ch in cur.get_children():
			stack.push_back(ch)


# ==============================================================================
# 7. PROCEDURAL PAINTED SIGNBOARD & LOBBY FLIGHT SCHEDULE BOARD ATLAS (1 DC!)
# ==============================================================================
static func _build_signage_atlas_mesh(tower_root: Node3D) -> void:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.08, 0.16, 0.30, 1.0))

	var c_navy := Color(0.07, 0.15, 0.29, 1.0)
	var c_navy_dk := Color(0.05, 0.10, 0.20, 1.0)
	var c_crimson := Color(0.64, 0.10, 0.10, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.96, 0.95, 0.88, 1.0)
	var c_green := Color(0.24, 0.90, 0.46, 1.0)
	var c_cyan := Color(0.32, 0.84, 0.96, 1.0)

	# --- TOP HALF (y in [0..220]): Exterior Signboard "ĐÀI KIỂM SOÁT KHÔNG LƯU · ATC TRƯỜNG SA" ---
	img.fill_rect(Rect2i(0, 0, W, 224), c_navy)
	img.fill_rect(Rect2i(0, 0, W, 14), c_crimson)
	img.fill_rect(Rect2i(0, 210, W, 14), c_crimson)
	img.fill_rect(Rect2i(14, 18, W - 28, 4), c_gold)
	img.fill_rect(Rect2i(14, 202, W - 28, 4), c_gold)
	img.fill_rect(Rect2i(14, 18, 4, 188), c_gold)
	img.fill_rect(Rect2i(W - 18, 18, 4, 188), c_gold)
	_px_fill_star5(img, 54.0, 112.0, 22.0, 9.5, c_gold)
	_px_fill_star5(img, 970.0, 112.0, 22.0, 9.5, c_gold)

	_px_draw_text_centered(img, "ĐÀI KIỂM SOÁT KHÔNG LƯU · ATC TRƯỜNG SA", 512.0, 56.0, 16.5, 42.0, 4.2, 4.2, c_gold)
	_px_draw_text_centered(img, "SÂN BAY TRƯỜNG SA LỚN - ĐƯỜNG BĂNG 09/27", 512.0, 140.0, 13.0, 26.0, 3.6, 2.8, c_cream)

	# --- BOTTOM HALF (y in [232..512]): Ground Lobby Flight Schedule Board ---
	img.fill_rect(Rect2i(0, 232, W, 280), c_navy_dk)
	img.fill_rect(Rect2i(12, 240, W - 24, 44), c_navy)
	img.fill_rect(Rect2i(12, 240, W - 24, 3), c_gold)
	img.fill_rect(Rect2i(12, 284, W - 24, 3), c_gold)
	_px_draw_text_centered(img, "LỊCH BAY ĐIỀU HÀNH - SÂN BAY TRƯỜNG SA (RWY 09/27)", 512.0, 252.0, 12.0, 22.0, 3.0, 2.4, c_gold)

	var rows: Array[Array] = [
		["CASA-212", "07:30", "TUẦN TRA BIỂN", "SẴN SÀNG", c_green],
		["EC-225",   "09:30", "CỨU HỘ - CƠ ĐỘNG", "TRỰC BAY", c_cyan],
		["VN-8618",  "14:00", "TIẾP TẾ DK1/15", "SẴN SÀNG", c_green],
		["UAV-01",   "16:30", "TRINH SÁT KHÔNG LƯU", "HOẠT ĐỘNG", c_gold],
	]
	for ri in range(rows.size()):
		var ry := 304 + ri * 50
		if ri % 2 == 0:
			img.fill_rect(Rect2i(16, ry - 4, W - 32, 42), Color(0.08, 0.14, 0.26, 1.0))
		var row: Array = rows[ri]
		_px_draw_text_left(img, str(row[0]), 36.0, float(ry + 6), 13.0, 22.0, 3.2, 2.6, c_cream)
		_px_draw_text_left(img, str(row[1]), 260.0, float(ry + 6), 13.0, 22.0, 3.2, 2.5, c_gold)
		_px_draw_text_left(img, str(row[2]), 410.0, float(ry + 6), 12.0, 22.0, 2.8, 2.4, c_cream)
		_px_draw_text_left(img, str(row[3]), 790.0, float(ry + 6), 12.0, 22.0, 2.8, 2.6, row[4] as Color)

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.95, 0.95)
	mat.albedo_texture = tex
	mat.roughness = 0.72
	mat.metallic_specular = 0.20
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Panel 1: Exterior South Facade Signboard raised cleanly above Y=3.20 belt course (y in [3.38..4.08], 3.80m x 0.70m, zero slicing!)
	_st_add_uv_quad(
		st,
		Vector3(-1.90, 3.38, 3.84),
		Vector3( 1.90, 3.38, 3.84),
		Vector3( 1.90, 4.08, 3.84),
		Vector3(-1.90, 4.08, 3.84),
		Vector3(0.0, 0.0, 1.0),
		Vector2(0.0, 224.0 / 512.0), Vector2(1.0, 224.0 / 512.0),
		Vector2(1.0, 0.0), Vector2(0.0, 0.0)
	)

	# Panel 2: Ground Lobby Flight Schedule Board on solid East interior wall South of window (z in [1.35..3.25], x = +3.46, facing West -X!)
	# Facing +X toward East wall: left is -Z (z=1.35, u=0.0) and right is +Z (z=3.25, u=1.0) -> crisp left-to-right text!
	_st_add_uv_quad(
		st,
		Vector3(3.46, 1.24,  3.25),
		Vector3(3.46, 1.24,  1.35),
		Vector3(3.46, 2.24,  1.35),
		Vector3(3.46, 2.24,  3.25),
		Vector3(-1.0, 0.0, 0.0),
		Vector2(1.0, 1.0), Vector2(0.0, 1.0),
		Vector2(0.0, 232.0 / 512.0), Vector2(1.0, 232.0 / 512.0)
	)

	var mi := _commit_st_mesh(st, mat, "ATCSignageAtlasMesh", false)
	mi.set_meta("no_batch", true)
	tower_root.add_child(mi)


# ==============================================================================
# 8. 4 GLOWING UNSHADED RADAR / AIR-TRAFFIC SCREENS ATLAS ON FLOOR 4 (1 DC!)
# ==============================================================================
static func _build_radar_screens_mesh(tower_root: Node3D) -> void:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var c_bg := Color(0.03, 0.08, 0.11, 1.0)
	var c_bg_b := Color(0.04, 0.09, 0.15, 1.0)
	var c_grid := Color(0.10, 0.34, 0.24, 1.0)
	var c_green := Color(0.20, 0.98, 0.48, 1.0)
	var c_cyan := Color(0.24, 0.88, 0.98, 1.0)
	var c_amber := Color(0.98, 0.78, 0.18, 1.0)
	var c_white := Color(0.92, 0.96, 0.98, 1.0)

	img.fill(c_bg)

	# --- QUADRANT 1 (Top-Left [0..512, 0..256]): Primary PPI Airfield Radar ---
	img.fill_rect(Rect2i(0, 0, 512, 256), c_bg)
	var rcx := 256.0
	var rcy := 134.0
	for rad: float in [36.0, 72.0, 108.0]:
		_px_draw_circle_ring(img, rcx, rcy, rad, 1.6, c_grid)
	_px_thick_line(img, rcx - 116.0, rcy, rcx + 116.0, rcy, 1.0, c_grid)
	_px_thick_line(img, rcx, rcy - 112.0, rcx, rcy + 112.0, 1.0, c_grid)
	# Runway 09/27 bold center bar + bright radar sweep vector
	_px_thick_line(img, rcx - 42.0, rcy, rcx + 42.0, rcy, 3.0, c_amber)
	_px_thick_line(img, rcx, rcy, rcx + 76.0, rcy - 72.0, 2.0, c_green)
	# 4 Live Aircraft Blips
	_px_fill_circle(img, rcx - 58.0, rcy - 28.0, 5.0, c_green)
	_px_fill_circle(img, rcx + 48.0, rcy + 34.0, 5.0, c_cyan)
	_px_fill_circle(img, rcx + 78.0, rcy - 44.0, 5.0, c_amber)
	_px_fill_circle(img, rcx - 24.0, rcy + 62.0, 5.0, c_green)
	_px_draw_text_left(img, "PPI RADAR 360", 16.0, 14.0, 11.0, 18.0, 2.4, 2.0, c_green)
	_px_draw_text_left(img, "RWY 09/27", 362.0, 14.0, 11.0, 18.0, 2.4, 2.0, c_amber)
	_px_draw_text_left(img, "CASA-212", 18.0, 224.0, 9.5, 15.0, 2.0, 1.8, c_green)
	_px_draw_text_left(img, "UAV-01", 398.0, 224.0, 9.5, 15.0, 2.0, 1.8, c_cyan)

	# --- QUADRANT 2 (Top-Right [512..1024, 0..256]): Approach & Wind/Met Telemetry ---
	img.fill_rect(Rect2i(512, 0, 512, 256), c_bg_b)
	img.fill_rect(Rect2i(528, 12, 480, 34), Color(0.08, 0.20, 0.34, 1.0))
	_px_draw_text_centered(img, "RWY 09/27 MET TELEMETRY", 768.0, 20.0, 11.5, 18.0, 2.6, 2.2, c_cyan)
	# Runway diagram strip
	img.fill_rect(Rect2i(556, 78, 424, 44), Color(0.14, 0.18, 0.24, 1.0))
	for di in range(7):
		img.fill_rect(Rect2i(584 + di * 56, 98, 32, 4), c_white)
	_px_draw_text_left(img, "09", 564.0, 90.0, 11.0, 18.0, 2.2, 2.0, c_amber)
	_px_draw_text_left(img, "27", 936.0, 90.0, 11.0, 18.0, 2.2, 2.0, c_amber)
	_px_draw_text_left(img, "WIND 065/12KT", 548.0, 146.0, 12.0, 20.0, 2.6, 2.2, c_green)
	_px_draw_text_left(img, "QNH 1012 HPA", 548.0, 182.0, 12.0, 20.0, 2.6, 2.2, c_cyan)
	_px_draw_text_left(img, "VIS 10KM CLR", 548.0, 218.0, 12.0, 20.0, 2.6, 2.2, c_amber)

	# --- QUADRANT 3 (Bottom-Left [0..512, 256..512]): Active Flight Strips ---
	img.fill_rect(Rect2i(0, 256, 512, 256), c_bg_b)
	img.fill_rect(Rect2i(14, 268, 484, 34), Color(0.08, 0.22, 0.32, 1.0))
	_px_draw_text_centered(img, "ATC FLIGHT STRIPS", 256.0, 276.0, 11.5, 18.0, 2.6, 2.2, c_amber)
	var strips: Array[Array] = [
		["CASA-212", "FL045", "READY", c_green],
		["EC-225",   "FL015", "STBY",  c_cyan],
		["VN-8618",  "DK1/15", "LOAD", c_amber],
		["UAV-01",   "FL030", "LIVE",  c_green],
	]
	for si in range(strips.size()):
		var sy := 314 + si * 46
		img.fill_rect(Rect2i(18, sy, 476, 36), Color(0.07, 0.14, 0.22, 1.0))
		var st_r: Array = strips[si]
		_px_draw_text_left(img, str(st_r[0]), 30.0, float(sy + 9), 11.0, 18.0, 2.4, 2.2, c_white)
		_px_draw_text_left(img, str(st_r[1]), 220.0, float(sy + 9), 11.0, 18.0, 2.4, 2.0, c_cyan)
		_px_draw_text_left(img, str(st_r[2]), 376.0, float(sy + 9), 11.0, 18.0, 2.4, 2.2, st_r[3] as Color)

	# --- QUADRANT 4 (Bottom-Right [512..1024, 256..512]): Coastal Airspace Sector Map ---
	img.fill_rect(Rect2i(512, 256, 512, 256), c_bg)
	var scx := 768.0
	var scy := 390.0
	for srad: float in [44.0, 88.0, 124.0]:
		_px_draw_circle_ring(img, scx, scy, srad, 1.4, c_grid)
	_px_thick_line(img, 536.0, scy, 1000.0, scy, 1.0, c_grid)
	_px_thick_line(img, scx, 276.0, scx, 502.0, 1.0, c_grid)
	_px_fill_circle(img, scx, scy, 9.0, c_amber)
	_px_fill_circle(img, scx + 76.0, scy + 42.0, 6.0, c_cyan)
	_px_fill_circle(img, scx - 88.0, scy - 26.0, 6.0, c_green)
	_px_draw_text_left(img, "TRUONG SA SECTOR", 530.0, 270.0, 11.0, 18.0, 2.4, 2.0, c_cyan)
	_px_draw_text_left(img, "DK1/15", 856.0, 424.0, 9.5, 15.0, 2.0, 1.8, c_cyan)

	# Crisp thin border frames around all 4 quadrants
	img.fill_rect(Rect2i(510, 0, 4, H), c_grid)
	img.fill_rect(Rect2i(0, 254, W, 4), c_grid)

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)

	# Unshaded glowing screens -> 0 dynamic lights!
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 4 Angled Screen Quads seated cleanly inside the 4 North Console Monitor Housings (Y <= 13.70m!)
	var screen_xs: Array[float] = [-1.65, -0.55, 0.55, 1.65]
	var uv_rects: Array[Rect2] = [
		Rect2(0.0, 0.0, 0.5, 0.5),
		Rect2(0.5, 0.0, 0.5, 0.5),
		Rect2(0.0, 0.5, 0.5, 0.5),
		Rect2(0.5, 0.5, 0.5, 0.5),
	]
	var tilt := -0.32
	var b_tilt := Basis(Vector3.RIGHT, tilt)
	var n_scr := b_tilt * Vector3(0.0, 0.0, 1.0)
	var hw := 0.38
	var hh := 0.165
	for i in range(4):
		var ctr := Vector3(screen_xs[i], FLOOR4_Y + 0.985, -3.952)
		var p0 := ctr + b_tilt * Vector3(-hw, -hh, 0.0)
		var p1 := ctr + b_tilt * Vector3( hw, -hh, 0.0)
		var p2 := ctr + b_tilt * Vector3( hw,  hh, 0.0)
		var p3 := ctr + b_tilt * Vector3(-hw,  hh, 0.0)
		var ur := uv_rects[i]
		_st_add_uv_quad(
			st, p0, p1, p2, p3, n_scr,
			Vector2(ur.position.x, ur.end.y),
			Vector2(ur.end.x, ur.end.y),
			Vector2(ur.end.x, ur.position.y),
			Vector2(ur.position.x, ur.position.y)
		)

	var mi := _commit_st_mesh(st, mat, "ATCRadarScreensMesh", false)
	mi.set_meta("no_batch", true)
	tower_root.add_child(mi)


# ==============================================================================
# PURE-CPU GEOMETRY & COLLIDER HELPERS (ZERO GPU READBACK STALLS!)
# ==============================================================================
static func _add_collider_box(parent: Node3D, pos: Vector3, sz: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = sz
	col.shape = shp
	body.add_child(col)
	parent.add_child(body)
	return body


static func _add_tilted_collider_box(parent: Node3D, pos: Vector3, sz: Vector3, rot_euler: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.basis = Basis.from_euler(rot_euler)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = sz
	col.shape = shp
	body.add_child(col)
	parent.add_child(body)
	return body


static func _commit_st_mesh(st: SurfaceTool, mat: Material, node_name: String, cast_shadow: bool) -> MeshInstance3D:
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	return mi


static func _st_add_quad_double(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	out_normal: Vector3
) -> void:
	var n := out_normal.normalized()
	var e1 := p1 - p0
	var e2 := p2 - p0
	var cross_n := e1.cross(e2)
	var v0 := p0
	var v1 := p1
	var v2 := p2
	var v3 := p3
	# Godot front-face winding is CW; ensure outward normal matches cross product cleanly
	if cross_n.dot(n) > 0.0:
		v1 = p3
		v3 = p1
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(v0)
	st.set_normal(n)
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(v1)
	st.set_normal(n)
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(v2)
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(v0)
	st.set_normal(n)
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(v2)
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(v3)


static func _st_add_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	out_normal: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv3: Vector2
) -> void:
	var n := out_normal.normalized()
	var cross_n := (p1 - p0).cross(p2 - p0)
	if cross_n.dot(n) < 0.0:
		# Already CW when looking from +n
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
	else:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)


static func _st_add_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_add_box_xf(st, Transform3D(Basis.from_euler(rot_euler), pos), sz, col)


static func _st_add_box_xf(st: SurfaceTool, xf: Transform3D, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var b := xf.basis
	var o := xf.origin
	var faces: Array[Array] = [
		[Vector3(-hx,  hy,  hz), Vector3( hx,  hy,  hz), Vector3( hx, -hy,  hz), Vector3(-hx, -hy,  hz), Vector3( 0,  0,  1)],
		[Vector3( hx,  hy, -hz), Vector3(-hx,  hy, -hz), Vector3(-hx, -hy, -hz), Vector3( hx, -hy, -hz), Vector3( 0,  0, -1)],
		[Vector3( hx,  hy,  hz), Vector3( hx,  hy, -hz), Vector3( hx, -hy, -hz), Vector3( hx, -hy,  hz), Vector3( 1,  0,  0)],
		[Vector3(-hx,  hy, -hz), Vector3(-hx,  hy,  hz), Vector3(-hx, -hy,  hz), Vector3(-hx, -hy, -hz), Vector3(-1,  0,  0)],
		[Vector3(-hx,  hy, -hz), Vector3( hx,  hy, -hz), Vector3( hx,  hy,  hz), Vector3(-hx,  hy,  hz), Vector3( 0,  1,  0)],
		[Vector3(-hx, -hy,  hz), Vector3( hx, -hy,  hz), Vector3( hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3( 0, -1,  0)],
	]
	for f: Array in faces:
		var v0 := o + b * (f[0] as Vector3)
		var v1 := o + b * (f[1] as Vector3)
		var v2 := o + b * (f[2] as Vector3)
		var v3 := o + b * (f[3] as Vector3)
		var n := (b * (f[4] as Vector3)).normalized()
		st.set_color(col); st.set_normal(n); st.add_vertex(v0)
		st.set_color(col); st.set_normal(n); st.add_vertex(v1)
		st.set_color(col); st.set_normal(n); st.add_vertex(v2)
		st.set_color(col); st.set_normal(n); st.add_vertex(v0)
		st.set_color(col); st.set_normal(n); st.add_vertex(v2)
		st.set_color(col); st.set_normal(n); st.add_vertex(v3)


static func _st_add_cyl(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 8,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	_st_add_cyl_xf(st, Transform3D(Basis.from_euler(rot_euler), pos), top_r, bot_r, h, col, segs)


static func _st_add_cyl_xf(
	st: SurfaceTool,
	xf: Transform3D,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 8
) -> void:
	var s := maxi(segs, 4)
	var hh := h * 0.5
	var b := xf.basis
	var o := xf.origin
	var slope_y := (bot_r - top_r) / maxf(h, 0.001)
	var top_c := o + b * Vector3(0.0, hh, 0.0)
	var bot_c := o + b * Vector3(0.0, -hh, 0.0)
	var n_up := (b * Vector3.UP).normalized()
	var n_dn := (b * Vector3.DOWN).normalized()

	for i in range(s):
		var a0 := (float(i) / float(s)) * TAU
		var a1 := (float(i + 1) / float(s)) * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var t0 := o + b * Vector3(top_r * c0,  hh, top_r * s0)
		var t1 := o + b * Vector3(top_r * c1,  hh, top_r * s1)
		var b0 := o + b * Vector3(bot_r * c0, -hh, bot_r * s0)
		var b1 := o + b * Vector3(bot_r * c1, -hh, bot_r * s1)
		var n0 := (b * Vector3(c0, slope_y, s0)).normalized()
		var n1 := (b * Vector3(c1, slope_y, s1)).normalized()
		# Side quad (CW outward)
		st.set_color(col); st.set_normal(n0); st.add_vertex(t0)
		st.set_color(col); st.set_normal(n0); st.add_vertex(b0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(t1)
		st.set_color(col); st.set_normal(n1); st.add_vertex(t1)
		st.set_color(col); st.set_normal(n0); st.add_vertex(b0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(b1)
		# Top cap
		if top_r > 0.001:
			st.set_color(col); st.set_normal(n_up); st.add_vertex(top_c)
			st.set_color(col); st.set_normal(n_up); st.add_vertex(t0)
			st.set_color(col); st.set_normal(n_up); st.add_vertex(t1)
		# Bottom cap
		if bot_r > 0.001:
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(bot_c)
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(b1)
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(b0)


static func _st_add_strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color, segs: int = 6) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var dir := diff / length
	var ref_v := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_v.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	_st_add_cyl_xf(st, Transform3D(Basis(x_axis, dir, z_axis), (a + b) * 0.5), radius, radius, length, col, segs)


static func _st_add_sphere(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 10, rings: int = 6) -> void:
	var s := maxi(segs, 6)
	var r := maxi(rings, 3)
	for yi in range(r):
		var phi0 := (float(yi) / float(r)) * PI
		var phi1 := (float(yi + 1) / float(r)) * PI
		var sp0 := sin(phi0); var cp0 := cos(phi0)
		var sp1 := sin(phi1); var cp1 := cos(phi1)
		for xi in range(s):
			var a0 := (float(xi) / float(s)) * TAU
			var a1 := (float(xi + 1) / float(s)) * TAU
			var d00 := Vector3(cos(a0) * sp0, cp0, sin(a0) * sp0)
			var d10 := Vector3(cos(a1) * sp0, cp0, sin(a1) * sp0)
			var d01 := Vector3(cos(a0) * sp1, cp1, sin(a0) * sp1)
			var d11 := Vector3(cos(a1) * sp1, cp1, sin(a1) * sp1)
			if yi > 0:
				st.set_color(col); st.set_normal(d00); st.add_vertex(pos + d00 * rad)
				st.set_color(col); st.set_normal(d01); st.add_vertex(pos + d01 * rad)
				st.set_color(col); st.set_normal(d10); st.add_vertex(pos + d10 * rad)
			if yi < r - 1:
				st.set_color(col); st.set_normal(d10); st.add_vertex(pos + d10 * rad)
				st.set_color(col); st.set_normal(d01); st.add_vertex(pos + d01 * rad)
				st.set_color(col); st.set_normal(d11); st.add_vertex(pos + d11 * rad)


# ==============================================================================
# PROCEDURAL IMAGE DRAWING & FULL VIETNAMESE STROKE-FONT RENDERER
# ==============================================================================
static func _px_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a := clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.01:
		return
	if a >= 0.98:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(Color(col.r, col.g, col.b, 1.0), a))


static func _px_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + 1.0)))
	var max_d := r + 0.65
	var max_d2 := max_d * max_d
	for y in range(iy0, iy1 + 1):
		var dy := float(y) - cy
		var dy2 := dy * dy
		for x in range(ix0, ix1 + 1):
			var dx := float(x) - cx
			var d2 := dx * dx + dy2
			if d2 < max_d2:
				_px_blend(img, x, y, col, clampf(max_d - sqrt(d2), 0.0, 1.0))


static func _px_draw_circle_ring(img: Image, cx: float, cy: float, r: float, thick: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - thick - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r - thick - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + thick + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + thick + 1.0)))
	var ht := thick * 0.5 + 0.5
	for y in range(iy0, iy1 + 1):
		var dy := float(y) - cy
		var dy2 := dy * dy
		for x in range(ix0, ix1 + 1):
			var dx := float(x) - cx
			var dist := absf(sqrt(dx * dx + dy2) - r)
			if dist < ht:
				_px_blend(img, x, y, col, clampf(ht - dist, 0.0, 1.0))


static func _px_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var abx := x1 - x0
	var aby := y1 - y0
	var inv_len_sq := 1.0 / maxf(abx * abx + aby * aby, 0.0001)
	var rad := half_t + 0.55
	var rad2 := rad * rad
	var pad := half_t + 1.2
	var ix0 := maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0 := maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y in range(iy0, iy1 + 1):
		var py := float(y) - y0
		for x in range(ix0, ix1 + 1):
			var px := float(x) - x0
			var t := clampf((px * abx + py * aby) * inv_len_sq, 0.0, 1.0)
			var dx := px - abx * t
			var dy := py - aby * t
			var d2 := dx * dx + dy * dy
			if d2 < rad2:
				_px_blend(img, x, y, col, clampf(rad - sqrt(d2), 0.0, 1.0))


static func _px_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var rr := r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * rr, cy + sin(ang) * rr))
	var ix0 := maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


static func _px_decompose_vn_char(ch: String) -> Array:
	match ch:
		"Á": return ["A", "", "acute"]
		"À": return ["A", "", "grave"]
		"Ả": return ["A", "", "hook"]
		"Ã": return ["A", "", "tilde"]
		"Ạ": return ["A", "", "dot"]
		"Ă": return ["A", "breve", ""]
		"Ắ": return ["A", "breve", "acute"]
		"Ằ": return ["A", "breve", "grave"]
		"Ẳ": return ["A", "breve", "hook"]
		"Ẵ": return ["A", "breve", "tilde"]
		"Ặ": return ["A", "breve", "dot"]
		"Â": return ["A", "circ", ""]
		"Ấ": return ["A", "circ", "acute"]
		"Ầ": return ["A", "circ", "grave"]
		"Ẩ": return ["A", "circ", "hook"]
		"Ẫ": return ["A", "circ", "tilde"]
		"Ậ": return ["A", "circ", "dot"]
		"Đ": return ["D", "bar", ""]
		"É": return ["E", "", "acute"]
		"È": return ["E", "", "grave"]
		"Ẻ": return ["E", "", "hook"]
		"Ẽ": return ["E", "", "tilde"]
		"Ẹ": return ["E", "", "dot"]
		"Ê": return ["E", "circ", ""]
		"Ế": return ["E", "circ", "acute"]
		"Ề": return ["E", "circ", "grave"]
		"Ể": return ["E", "circ", "hook"]
		"Ễ": return ["E", "circ", "tilde"]
		"Ệ": return ["E", "circ", "dot"]
		"Í": return ["I", "", "acute"]
		"Ì": return ["I", "", "grave"]
		"Ỉ": return ["I", "", "hook"]
		"Ĩ": return ["I", "", "tilde"]
		"Ị": return ["I", "", "dot"]
		"Ó": return ["O", "", "acute"]
		"Ò": return ["O", "", "grave"]
		"Ỏ": return ["O", "", "hook"]
		"Õ": return ["O", "", "tilde"]
		"Ọ": return ["O", "", "dot"]
		"Ô": return ["O", "circ", ""]
		"Ố": return ["O", "circ", "acute"]
		"Ồ": return ["O", "circ", "grave"]
		"Ổ": return ["O", "circ", "hook"]
		"Ỗ": return ["O", "circ", "tilde"]
		"Ộ": return ["O", "circ", "dot"]
		"Ơ": return ["O", "horn", ""]
		"Ớ": return ["O", "horn", "acute"]
		"Ờ": return ["O", "horn", "grave"]
		"Ở": return ["O", "horn", "hook"]
		"Ỡ": return ["O", "horn", "tilde"]
		"Ợ": return ["O", "horn", "dot"]
		"Ú": return ["U", "", "acute"]
		"Ù": return ["U", "", "grave"]
		"Ủ": return ["U", "", "hook"]
		"Ũ": return ["U", "", "tilde"]
		"Ụ": return ["U", "", "dot"]
		"Ư": return ["U", "horn", ""]
		"Ứ": return ["U", "horn", "acute"]
		"Ừ": return ["U", "horn", "grave"]
		"Ử": return ["U", "horn", "hook"]
		"Ữ": return ["U", "horn", "tilde"]
		"Ự": return ["U", "horn", "dot"]
		"Ý": return ["Y", "", "acute"]
		"Ỳ": return ["Y", "", "grave"]
		"Ỷ": return ["Y", "", "hook"]
		"Ỹ": return ["Y", "", "tilde"]
		"Ỵ": return ["Y", "", "dot"]
		_: return [ch, "", ""]


static func _px_char_width_scale(base_ch: String) -> float:
	if base_ch == "I" or base_ch == ":" or base_ch == "." or base_ch == "·":
		return 0.42
	if base_ch == "(" or base_ch == ")" or base_ch == "/" or base_ch == "-":
		return 0.65
	if base_ch == "1":
		return 0.68
	return 1.0


static func _px_measure_text_width(text: String, char_w: float, gap: float) -> float:
	var total := 0.0
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			total += char_w * 0.56
			continue
		var info := _px_decompose_vn_char(ch)
		total += char_w * _px_char_width_scale(str(info[0])) + gap
	return maxf(0.0, total - gap)


static func _px_draw_text_centered(
	img: Image, text: String, center_x: float, start_y: float,
	char_w: float, char_h: float, gap: float, stroke_w: float, col: Color
) -> void:
	var tw := _px_measure_text_width(text, char_w, gap)
	_px_draw_text_left(img, text, center_x - tw * 0.5, start_y, char_w, char_h, gap, stroke_w, col)


static func _px_draw_text_left(
	img: Image, text: String, start_x: float, start_y: float,
	char_w: float, char_h: float, gap: float, stroke_w: float, col: Color
) -> void:
	var cx := start_x
	var ht := stroke_w * 0.5
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var info := _px_decompose_vn_char(ch)
		var base_ch := str(info[0])
		var mod := str(info[1])
		var tone := str(info[2])
		var w := char_w * _px_char_width_scale(base_ch)

		_px_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)

		var mx := cx + w * 0.5
		var ah := char_h * 0.19
		var tone_y := start_y - ah * 0.35

		if mod == "bar":
			_px_thick_line(img, cx - w * 0.14, start_y + char_h * 0.50, cx + w * 0.54, start_y + char_h * 0.50, ht * 0.85, col)
		elif mod == "circ":
			_px_thick_line(img, mx - w * 0.28, start_y - ah * 0.28, mx, start_y - ah * 1.05, ht * 0.72, col)
			_px_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.28, start_y - ah * 0.28, ht * 0.72, col)
			tone_y = start_y - ah * 1.18
		elif mod == "breve":
			_px_thick_line(img, mx - w * 0.26, start_y - ah * 0.92, mx, start_y - ah * 0.30, ht * 0.72, col)
			_px_thick_line(img, mx, start_y - ah * 0.30, mx + w * 0.26, start_y - ah * 0.92, ht * 0.72, col)
			tone_y = start_y - ah * 1.12
		elif mod == "horn":
			_px_thick_line(img, cx + w * 0.88, start_y + char_h * 0.10, cx + w * 1.12, start_y - ah * 0.25, ht * 0.72, col)
			_px_thick_line(img, cx + w * 1.12, start_y - ah * 0.25, cx + w * 1.04, start_y + char_h * 0.24, ht * 0.65, col)

		if tone == "acute":
			var tx := mx + (w * 0.20 if mod == "circ" else 0.0)
			_px_thick_line(img, tx - w * 0.10, tone_y, tx + w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "grave":
			var tx := mx - (w * 0.20 if mod == "circ" else 0.0)
			_px_thick_line(img, tx + w * 0.10, tone_y, tx - w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "hook":
			var tx := mx + (w * 0.18 if mod == "circ" else 0.0)
			_px_thick_line(img, tx - w * 0.12, tone_y - ah * 0.85, tx + w * 0.14, tone_y - ah * 0.95, ht * 0.65, col)
			_px_thick_line(img, tx + w * 0.14, tone_y - ah * 0.95, tx + w * 0.04, tone_y - ah * 0.10, ht * 0.65, col)
		elif tone == "tilde":
			var tx := mx
			_px_thick_line(img, tx - w * 0.26, tone_y - ah * 0.20, tx - w * 0.06, tone_y - ah * 0.78, ht * 0.66, col)
			_px_thick_line(img, tx - w * 0.06, tone_y - ah * 0.78, tx + w * 0.08, tone_y - ah * 0.26, ht * 0.66, col)
			_px_thick_line(img, tx + w * 0.08, tone_y - ah * 0.26, tx + w * 0.26, tone_y - ah * 0.82, ht * 0.66, col)
		elif tone == "dot":
			_px_fill_circle(img, mx, start_y + char_h + ah * 0.72, ht * 0.92, col)

		cx += w + gap


static func _px_draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	if ch == "·":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.50, ht * 1.45, col)
		return
	if ch == ":":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.30, ht * 1.15, col)
		_px_fill_circle(img, x + w * 0.5, y + h * 0.74, ht * 1.15, col)
		return
	if ch == ".":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.92, ht * 1.15, col)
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
		"F":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"J":
			segs = [[0.84, 0.0, 0.84, 0.80], [0.84, 0.80, 0.64, 1.0], [0.64, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.82]]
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
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.54], [0.78, 0.54, 0.0, 0.54]]
		"Q":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0],
				[0.64, 0.72, 1.04, 1.04]]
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
		"W":
			segs = [[0.0, 0.0, 0.22, 1.0], [0.22, 1.0, 0.50, 0.38], [0.50, 0.38, 0.78, 1.0], [0.78, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"Z":
			segs = [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.0, 1.0], [0.0, 1.0, 1.0, 1.0]]
		"0":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"1":
			segs = [[0.18, 0.22, 0.55, 0.0], [0.55, 0.0, 0.55, 1.0], [0.15, 1.0, 0.92, 1.0]]
		"2":
			segs = [[0.06, 0.22, 0.24, 0.0], [0.24, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.38],
				[0.98, 0.38, 0.04, 1.0], [0.04, 1.0, 1.0, 1.0]]
		"3":
			segs = [[0.08, 0.14, 0.26, 0.0], [0.26, 0.0, 0.80, 0.0], [0.80, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.36],
				[0.98, 0.36, 0.76, 0.48], [0.36, 0.48, 0.78, 0.48], [0.78, 0.48, 1.0, 0.64], [1.0, 0.64, 1.0, 0.84],
				[1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.84]]
		"4":
			segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.04, 0.68], [0.04, 0.68, 1.0, 0.68]]
		"5":
			segs = [[0.94, 0.0, 0.08, 0.0], [0.08, 0.0, 0.06, 0.44], [0.06, 0.44, 0.78, 0.44], [0.78, 0.44, 0.98, 0.60],
				[0.98, 0.60, 0.98, 0.84], [0.98, 0.84, 0.78, 1.0], [0.78, 1.0, 0.20, 1.0], [0.20, 1.0, 0.04, 0.84]]
		"6":
			segs = [[0.90, 0.12, 0.72, 0.0], [0.72, 0.0, 0.24, 0.0], [0.24, 0.0, 0.04, 0.22], [0.04, 0.22, 0.04, 0.82],
				[0.04, 0.82, 0.24, 1.0], [0.24, 1.0, 0.78, 1.0], [0.78, 1.0, 0.98, 0.82], [0.98, 0.82, 0.98, 0.60],
				[0.98, 0.60, 0.78, 0.46], [0.78, 0.46, 0.04, 0.46]]
		"7":
			segs = [[0.04, 0.0, 0.98, 0.0], [0.98, 0.0, 0.34, 1.0]]
		"8":
			segs = [[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.16], [0.96, 0.16, 0.96, 0.34], [0.96, 0.34, 0.78, 0.48],
				[0.78, 0.48, 0.22, 0.48], [0.22, 0.48, 0.04, 0.34], [0.04, 0.34, 0.04, 0.16], [0.04, 0.16, 0.22, 0.0],
				[0.22, 0.48, 0.02, 0.64], [0.02, 0.64, 0.02, 0.84], [0.02, 0.84, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0],
				[0.78, 1.0, 0.98, 0.84], [0.98, 0.84, 0.98, 0.64], [0.98, 0.64, 0.78, 0.48]]
		"9":
			segs = [[0.96, 0.52, 0.22, 0.52], [0.22, 0.52, 0.02, 0.36], [0.02, 0.36, 0.02, 0.16], [0.02, 0.16, 0.22, 0.0],
				[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.18], [0.96, 0.18, 0.96, 0.82], [0.96, 0.82, 0.76, 1.0],
				[0.76, 1.0, 0.16, 1.0]]
		"-":
			segs = [[0.14, 0.50, 0.86, 0.50]]
		"/":
			segs = [[0.88, 0.0, 0.12, 1.0]]
		"(":
			segs = [[0.76, 0.0, 0.32, 0.26], [0.32, 0.26, 0.32, 0.74], [0.32, 0.74, 0.76, 1.0]]
		")":
			segs = [[0.24, 0.0, 0.68, 0.26], [0.68, 0.26, 0.68, 0.74], [0.68, 0.74, 0.24, 1.0]]
	for sg: Array in segs:
		_px_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)
