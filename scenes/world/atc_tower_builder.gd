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

const ATC_AIRCRAFT_TRACK_DIST_SQ: float = 160.0 * 160.0
const ATC_PLAYER_GAZE_DIST_SQ: float = 7.0 * 7.0
const ATC_PHOTO_DIST_SQ: float = 18.0 * 18.0
const ATC_PHOTO_MIN_DOT: float = 0.30


# ==============================================================================
# PUBLIC FACTORY & CONTROLLER ANIMATION CONTRACT
# ==============================================================================
static func build_atc_tower(parent: Node3D, base_world_pos: Vector3) -> Dictionary:
	var tower_root := Node3D.new()
	tower_root.name = "ATCTower"
	tower_root.position = base_world_pos
	if parent != null:
		parent.add_child(tower_root)

	# Share global WorldBuilderUtils PBR materials so merge_island_static_batches() folds ATC tower (-2 Major DCs!)
	var m_concrete: Material = WorldBuilderUtils.get_mat("stucco_cream")
	var m_steel: Material = WorldBuilderUtils.get_mat("navy_steel")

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

	# 5. Batch all static concrete & steel Box/Cylinder meshes with keep_cpu_arrays=true for island merge!
	WorldBuilderUtils.batch_static_meshes(static_arch, 0.0, true)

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

	# 9. Build Static Procedural Exterior Signboard (512x128) & Live 2 Hz Lobby FIDS + 4-Screen Radar Console (512x256 each)!
	_build_exterior_signboard_mesh(tower_root)
	var live_ctrl := ATCLiveDisplayController.new()
	live_ctrl.name = "ATCLiveDisplayController"
	live_ctrl.set_meta("no_batch", true)
	tower_root.add_child(live_ctrl)
	live_ctrl.setup_live_displays(tower_root)

	# 10. Build Rotating Primary + Secondary Airport Surveillance Radar Pivot at local Y = 18.60m (1 DC!)
	var radar_pivot := _build_rotating_radar(tower_root)

	# 11. Build Dual Civil-Military Rotating Aerodrome Beacon (White-Green) at NE Roof Corner (4.20, 18.22, -4.20)
	_build_dual_aerodrome_beacon(tower_root, live_ctrl)

	# 12. Spawn 4 Lightweight Articulated ATC Personnel: 2 on Floor 4 + 1 on Floor 1 Lobby + 1 on Floor 2 VHF/UHF Racks (cast_shadow = OFF, < 65m culled!)
	var controllers := _build_atc_controllers(tower_root, live_ctrl)

	return {
		"root": tower_root,
		"radar": radar_pivot,
		"live_displays": live_ctrl,
		"controllers": controllers,
		"console_interact_world_pos": base_world_pos + Vector3(0.0, FLOOR4_Y, -3.20),
	}


## Lightweight <65m active-camera culled zero-allocation animation updater for all ATC Tower personnel.
## Floor 4 radar controller + director, Floor 1 lobby receptionist, and Floor 2 VHF/UHF rack technician!
static func update_controllers(controllers: Array, anim_t: float, player_world_pos: Vector3) -> void:
	if controllers.is_empty():
		return
	var active_cam_pos := player_world_pos
	var active_cam_fwd := Vector3(0.0, 0.0, -1.0)
	var has_cam := false
	var cam_resolved := false
	var world_cache_synced := false
	var photo_open := false
	var live_ctrl: ATCLiveDisplayController = null
	var eff_player_pos := player_world_pos

	for i in range(controllers.size()):
		var entry_v: Variant = controllers[i]
		if not (entry_v is Dictionary):
			continue
		var c: Dictionary = entry_v as Dictionary
		var ctrl_node := c.get("node") as Node3D
		if ctrl_node == null or not is_instance_valid(ctrl_node) or not ctrl_node.is_inside_tree():
			continue
		if not cam_resolved:
			cam_resolved = true
			var vp := ctrl_node.get_viewport()
			if vp != null:
				var cam := vp.get_camera_3d()
				if cam != null and is_instance_valid(cam):
					has_cam = true
					active_cam_pos = cam.global_position
					var raw_f := -cam.global_transform.basis.z
					var fsq := raw_f.length_squared()
					if fsq > 0.0001:
						active_cam_fwd = raw_f / sqrt(fsq)
		var rig: Dictionary = c.get("rig", {}) as Dictionary
		if rig.is_empty():
			continue

		var ctrl_pos := ctrl_node.global_position
		var cam_dist_sq := active_cam_pos.distance_squared_to(ctrl_pos)
		var cull_dist_sq: float = float(c.get("cull_dist_sq", 0.0))
		if cull_dist_sq > 0.0:
			var show_now := cam_dist_sq <= cull_dist_sq
			if ctrl_node.visible != show_now:
				ctrl_node.visible = show_now
			if not show_now:
				continue

		var to_p := eff_player_pos - ctrl_pos
		var dist_sq := to_p.length_squared()
		if dist_sq > 4225.0 and cam_dist_sq > 4225.0:
			continue

		# Lazily sync cached C-295 / Player / GameState refs ONCE per frame strictly inside < 65m LOD!
		if not world_cache_synced:
			world_cache_synced = true
			var lc_v: Variant = c.get("live_ctrl", null)
			if lc_v is ATCLiveDisplayController and is_instance_valid(lc_v):
				live_ctrl = lc_v as ATCLiveDisplayController
				live_ctrl.sync_controller_world_cache(anim_t)
				if eff_player_pos.z < -9000.0 and live_ctrl._player_ref != null and is_instance_valid(live_ctrl._player_ref):
					eff_player_pos = live_ctrl._player_ref.global_position
					to_p = eff_player_pos - ctrl_pos
					dist_sq = to_p.length_squared()
				var gs := live_ctrl._game_state
				if gs != null and is_instance_valid(gs) and has_cam:
					photo_open = bool(gs.get("photo_mode_open")) and not bool(gs.get("cinematic_playing"))

		var prev_t: float = float(c.get("last_t", anim_t - 0.016))
		var dt := clampf(anim_t - prev_t, 0.016, 0.08) if anim_t > prev_t else 0.016
		c["last_t"] = anim_t

		var base_yaw: float = float(c.get("base_yaw", 0.0))
		var is_seated: bool = bool(c.get("is_seated", false))
		var can_salute: bool = bool(c.get("salute_on_approach", false))
		var can_watch_runway: bool = bool(c.get("can_watch_runway", false))
		var seat_h: float = float(c.get("seat_height", 0.46))
		var phase_off: float = float(c.get("phase_offset", 0.0))
		var target_act: String = str(c.get("activity", "idle"))

		var eye_y := ctrl_pos.y + (1.18 if is_seated else 1.56)
		var on_same_floor := (eff_player_pos.y >= ctrl_pos.y - 0.85) and (eff_player_pos.y <= ctrl_pos.y + 2.85)
		var target_look_yaw := 0.0
		var target_look_pitch := 0.0
		var target_yaw := base_yaw

		# Check Photo Mode (< 18m active camera in front of lens & matching floor / 360 glass cab)
		var in_photo := false
		if photo_open and cam_dist_sq <= ATC_PHOTO_DIST_SQ and cam_dist_sq > 0.09:
			var max_dy := 6.5 if can_watch_runway else 3.2
			if absf(active_cam_pos.y - eye_y) <= max_dy:
				var dx_cm := ctrl_pos.x - active_cam_pos.x
				var dy_cm := eye_y - active_cam_pos.y
				var dz_cm := ctrl_pos.z - active_cam_pos.z
				var d2_cm := dx_cm * dx_cm + dy_cm * dy_cm + dz_cm * dz_cm
				if d2_cm > 0.09:
					var inv_d := 1.0 / sqrt(d2_cm)
					var vdot := (dx_cm * active_cam_fwd.x + dy_cm * active_cam_fwd.y + dz_cm * active_cam_fwd.z) * inv_d
					if vdot > ATC_PHOTO_MIN_DOT:
						in_photo = true

		if in_photo:
			# Priority 1: Photo Mode military salute / seated camera gaze straight into lens
			var dx_c := active_cam_pos.x - ctrl_pos.x
			var dy_c := active_cam_pos.y - eye_y
			var dz_c := active_cam_pos.z - ctrl_pos.z
			var horiz_c := sqrt(dx_c * dx_c + dz_c * dz_c)
			var yaw_c := atan2(-dx_c, -dz_c)
			if is_seated:
				target_act = "sit_talk"
				var rel_sc := wrapf(yaw_c - ctrl_node.rotation.y, -PI, PI)
				if absf(rel_sc) <= 1.50:
					target_look_yaw = clampf(rel_sc, -0.84, 0.84)
					target_look_pitch = clampf(atan2(dy_c, maxf(horiz_c, 0.30)), -0.28, 0.42)
			else:
				target_act = "photo_pose"
				target_yaw = yaw_c
				target_look_yaw = clampf(wrapf(yaw_c - ctrl_node.rotation.y, -PI, PI), -0.82, 0.82)
				target_look_pitch = clampf(atan2(dy_c, maxf(horiz_c, 0.30)), -0.30, 0.45)
		elif can_salute and not is_seated and on_same_floor and dist_sq <= ATC_PLAYER_GAZE_DIST_SQ:
			# Priority 2: Standing Officer salutes Commander on approach (< 7m same floor)
			target_act = "salute"
			var horiz := sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
			if horiz > 0.25:
				target_yaw = atan2(-to_p.x, -to_p.z)
				target_look_yaw = clampf(wrapf(target_yaw - ctrl_node.rotation.y, -PI, PI), -0.78, 0.78)
				target_look_pitch = clampf(atan2((eff_player_pos.y + 1.56) - eye_y, horiz), -0.26, 0.28)
		else:
			# Priority 3: Floor 4 360-glass officers track moving C-295M / C-295 AEW&C within < 160m
			var tracking_ac := false
			if can_watch_runway and live_ctrl != null:
				var ac_found := false
				var ac_air := false
				var ac_pos := Vector3.ZERO
				var best_ac_d2 := ATC_AIRCRAFT_TRACK_DIST_SQ
				if live_ctrl._c295_tr_moving:
					var d2_tr := ctrl_pos.distance_squared_to(live_ctrl._c295_tr_pos)
					if d2_tr <= best_ac_d2:
						best_ac_d2 = d2_tr
						ac_found = true
						ac_air = live_ctrl._c295_tr_airborne
						ac_pos = live_ctrl._c295_tr_pos
				if live_ctrl._c295_aw_moving:
					var d2_aw := ctrl_pos.distance_squared_to(live_ctrl._c295_aw_pos)
					if d2_aw < best_ac_d2:
						best_ac_d2 = d2_aw
						ac_found = true
						ac_air = live_ctrl._c295_aw_airborne
						ac_pos = live_ctrl._c295_aw_pos

				# If player is right next to seated controller (< 4.5m), give player gaze priority over ground taxi
				var player_close_seated := (is_seated and on_same_floor and dist_sq <= 20.25)
				if ac_found and not (player_close_seated and not ac_air):
					var dx_a := ac_pos.x - ctrl_pos.x
					var dy_a := ac_pos.y - eye_y
					var dz_a := ac_pos.z - ctrl_pos.z
					var horiz_a := sqrt(dx_a * dx_a + dz_a * dz_a)
					var yaw_a := atan2(-dx_a, -dz_a)
					if is_seated:
						var rel_a := wrapf(yaw_a - ctrl_node.rotation.y, -PI, PI)
						if absf(rel_a) <= 1.55 or ac_air:
							target_look_yaw = clampf(rel_a, -0.84, 0.84)
							target_look_pitch = clampf(atan2(dy_a, maxf(horiz_a, 0.50)), -0.32, 0.58)
							tracking_ac = true
					else:
						target_yaw = yaw_a
						target_look_yaw = clampf(wrapf(yaw_a - ctrl_node.rotation.y, -PI, PI), -0.84, 0.84)
						target_look_pitch = clampf(atan2(dy_a, maxf(horiz_a, 0.50)), -0.32, 0.60)
						if ac_air:
							target_act = "watch_sky"
						tracking_ac = true

			# Priority 4: Natural Player proximity gaze (< 7m on same floor)
			if not tracking_ac and on_same_floor and dist_sq <= ATC_PLAYER_GAZE_DIST_SQ:
				var horiz2 := sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
				if horiz2 > 0.30:
					var rel_y := wrapf(atan2(-to_p.x, -to_p.z) - ctrl_node.rotation.y, -PI, PI)
					if absf(rel_y) <= 1.35:
						target_look_yaw = clampf(rel_y, -0.80, 0.80)
						target_look_pitch = clampf(atan2((eff_player_pos.y + 1.56) - eye_y, horiz2), -0.26, 0.28)

		if not is_seated:
			ctrl_node.rotation.y = lerp_angle(ctrl_node.rotation.y, target_yaw, clampf(dt * 6.0, 0.0, 1.0))

		var gaze_alpha := clampf(dt * 7.5, 0.0, 1.0)
		var cur_ly := lerpf(float(c.get("look_yaw_cur", 0.0)), target_look_yaw, gaze_alpha)
		var cur_lp := lerpf(float(c.get("look_pitch_cur", 0.0)), target_look_pitch, gaze_alpha)
		c["look_yaw_cur"] = cur_ly
		c["look_pitch_cur"] = cur_lp

		var anim_speed := 1.45 if (target_act == "type_radar" or target_act == "type_console") else 1.20
		HumanoidRigHelper.apply_pose(
			rig,
			target_act,
			anim_t * anim_speed + phase_off,
			1.0,
			clampf(dt * 10.0, 0.08, 1.0),
			0.0,
			cur_ly,
			cur_lp,
			0.0,
			seat_h,
			dt
		)
		if rig.get("active_prop", "none") != "rifle":
			var prop_h := rig.get("prop_holder") as Node3D
			if prop_h != null:
				var hide_prop := (
					target_act == "salute"
					or target_act == "photo_pose"
					or target_act == "watch_sky"
					or target_act == "wave"
					or target_act == "shelter_huddle"
					or target_act == "stretch_relax"
				)
				var want_vis := not hide_prop
				if prop_h.visible != want_vis:
					prop_h.visible = want_vis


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

	# Steel Pedestal Mast for Dual Civil-Military Aerodrome Beacon (White-Green) at NE Roof Corner (4.20, 16.82, -4.20)
	WorldBuilderUtils.add_cylinder(static_arch, Vector3(4.20, 17.44, -4.20), 0.065, 0.10, 1.24, m_steel, false, false, 8)
	WorldBuilderUtils.add_cylinder(static_arch, Vector3(4.20, 18.08, -4.20), 0.18, 0.16, 0.08, m_steel, false, false, 8)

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
static func _build_atc_controllers(tower_root: Node3D, live_ctrl: ATCLiveDisplayController = null) -> Array[Dictionary]:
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
		rig1["is_military"] = true
		HumanoidRigHelper.apply_appearance(rig1, {
			"uniform_style": "air_force",
			"gear": "none",
			"shirt": Color(0.24, 0.42, 0.62),
			"trousers": Color(0.12, 0.20, 0.34),
			"shoes": Color(0.10, 0.10, 0.12),
			"face_style": "male_medium",
			"skin_tone": "medium",
			"hat": "comms_headset",
		})
		_apply_npc_vis_guard(rig1.get("root") as Node, 150.0)
		HumanoidRigHelper.apply_pose(rig1, "type_radar", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46)

	list.append({
		"node": n1,
		"rig": rig1,
		"live_ctrl": live_ctrl,
		"role": "radar_controller",
		"base_yaw": 0.0,
		"activity": "type_radar",
		"seat_height": 0.46,
		"is_seated": true,
		"salute_on_approach": false,
		"can_watch_runway": true,
		"phase_offset": 0.0,
		"last_t": 0.0,
		"look_yaw_cur": 0.0,
		"look_pitch_cur": 0.0,
	})

	# Officer 2: Standing Flight Director near North-East Glass (+1.95, 12.80, -2.55) observing Runway 09/27
	# Automatically turns & executes crisp Vietnamese Air Force salute when Commander steps onto Floor 4 (< 7m)!
	var n2 := Node3D.new()
	n2.name = "ATCController_Director"
	n2.position = Vector3(1.95, FLOOR4_Y, -2.55)
	n2.rotation.y = 0.22
	n2.set_meta("no_batch", true)
	grp.add_child(n2)

	var rig2 := HumanoidRigHelper.build_character_rig(n2, false, "male_adult")
	if not rig2.is_empty():
		rig2["is_military"] = true
		HumanoidRigHelper.apply_appearance(rig2, {
			"uniform_style": "air_force",
			"gear": "officer_k08",
			"shirt": Color(0.24, 0.42, 0.62),
			"trousers": Color(0.12, 0.20, 0.34),
			"shoes": Color(0.10, 0.10, 0.12),
			"face_style": "male_tanned",
			"skin_tone": "tanned",
			"hat": "comms_headset",
		})
		_apply_npc_vis_guard(rig2.get("root") as Node, 150.0)
		HumanoidRigHelper.apply_pose(rig2, "idle", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46)

	list.append({
		"node": n2,
		"rig": rig2,
		"live_ctrl": live_ctrl,
		"role": "flight_director",
		"base_yaw": 0.22,
		"activity": "idle",
		"seat_height": 0.46,
		"is_seated": false,
		"salute_on_approach": true,
		"can_watch_runway": true,
		"phase_offset": 1.7,
		"last_t": 0.0,
		"look_yaw_cur": 0.0,
		"look_pitch_cur": 0.0,
	})

	# Officer 3 (Wave 6): Ground Lobby / Floor 1 Seated ATC Reception Desk Officer at (2.48, 0.015, -0.45) facing West (-X)
	var n3 := Node3D.new()
	n3.name = "ATCController_LobbyReception"
	n3.position = Vector3(2.48, 0.015, -0.45)
	n3.rotation.y = PI * 0.5
	n3.set_meta("no_batch", true)
	grp.add_child(n3)

	var rig3 := HumanoidRigHelper.build_character_rig(n3, false, "female_adult")
	if not rig3.is_empty():
		rig3["is_military"] = true
		HumanoidRigHelper.apply_appearance(rig3, {
			"uniform_style": "air_force",
			"gear": "female_skirt",
			"shirt": Color(0.24, 0.42, 0.62),
			"trousers": Color(0.12, 0.20, 0.34),
			"skirt_color": Color(0.12, 0.20, 0.34),
			"shoes": Color(0.10, 0.10, 0.12),
			"face_style": "female_fair",
			"skin_tone": "fair",
			"hat": "comms_headset",
			"hair_style": "hair_bun",
		})
		_apply_npc_vis_guard(rig3.get("root") as Node, 65.0)
		HumanoidRigHelper.apply_pose(rig3, "type_console", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.495)

	list.append({
		"node": n3,
		"rig": rig3,
		"live_ctrl": live_ctrl,
		"role": "lobby_receptionist",
		"base_yaw": PI * 0.5,
		"activity": "type_console",
		"seat_height": 0.495,
		"is_seated": true,
		"salute_on_approach": false,
		"can_watch_runway": false,
		"cull_dist_sq": 65.0 * 65.0,
		"phase_offset": 0.85,
		"last_t": 0.0,
		"look_yaw_cur": 0.0,
		"look_pitch_cur": 0.0,
	})

	# Officer 4 (Wave 6): Floor 2 (Y = FLOOR_H = 3.20m) VHF/UHF Transmitter Rack Technician at (-0.32, 3.20, 0.35) facing South (+Z)
	var n4 := Node3D.new()
	n4.name = "ATCController_VHFRackTech"
	n4.position = Vector3(-0.32, FLOOR_H, 0.35)
	n4.rotation.y = PI
	n4.set_meta("no_batch", true)
	grp.add_child(n4)

	var rig4 := HumanoidRigHelper.build_character_rig(n4, false, "male_adult")
	if not rig4.is_empty():
		rig4["is_military"] = true
		HumanoidRigHelper.apply_appearance(rig4, {
			"uniform_style": "air_force",
			"gear": "none",
			"shirt": Color(0.24, 0.42, 0.62),
			"trousers": Color(0.12, 0.20, 0.34),
			"shoes": Color(0.10, 0.10, 0.12),
			"face_style": "male_medium",
			"skin_tone": "medium",
			"hat": "comms_headset",
		})
		HumanoidRigHelper.set_prop(rig4, "clipboard")
		_apply_npc_vis_guard(rig4.get("root") as Node, 65.0)
		HumanoidRigHelper.apply_pose(rig4, "inspect_cargo", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46)

	list.append({
		"node": n4,
		"rig": rig4,
		"live_ctrl": live_ctrl,
		"role": "vhf_rack_technician",
		"base_yaw": PI,
		"activity": "inspect_cargo",
		"seat_height": 0.46,
		"is_seated": false,
		"salute_on_approach": true,
		"can_watch_runway": false,
		"cull_dist_sq": 65.0 * 65.0,
		"phase_offset": 2.4,
		"last_t": 0.0,
		"look_yaw_cur": 0.0,
		"look_pitch_cur": 0.0,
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
			if gi.visibility_range_end <= 0.0 or gi.visibility_range_end > max_dist:
				gi.visibility_range_end = max_dist
				gi.visibility_range_end_margin = minf(16.0, max_dist * 0.15)
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			gi.set_meta("no_batch", true)
		for ch in cur.get_children():
			stack.push_back(ch)


# ==============================================================================
# 7. STATIC EXTERIOR SOUTH FACADE SIGNBOARD (512x128 RGBA8, 1 DC, 0.25 MB VRAM)
# ==============================================================================
static func _build_exterior_signboard_mesh(tower_root: Node3D) -> void:
	const W := 512
	const H := 128
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var c_navy := Color(0.07, 0.15, 0.29, 1.0)
	var c_crimson := Color(0.64, 0.10, 0.10, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.96, 0.95, 0.88, 1.0)

	img.fill(c_navy)
	img.fill_rect(Rect2i(0, 0, W, 8), c_crimson)
	img.fill_rect(Rect2i(0, H - 8, W, 8), c_crimson)
	img.fill_rect(Rect2i(8, 10, W - 16, 2), c_gold)
	img.fill_rect(Rect2i(8, H - 12, W - 16, 2), c_gold)
	img.fill_rect(Rect2i(8, 10, 2, H - 20), c_gold)
	img.fill_rect(Rect2i(W - 10, 10, 2, H - 20), c_gold)
	_px_fill_star5(img, 28.0, 64.0, 12.0, 5.2, c_gold)
	_px_fill_star5(img, 484.0, 64.0, 12.0, 5.2, c_gold)

	_px_draw_text_centered(img, "ĐÀI KIỂM SOÁT KHÔNG LƯU · ATC TRƯỜNG SA", 256.0, 32.0, 8.2, 22.0, 2.1, 2.2, c_gold)
	_px_draw_text_centered(img, "CẢNG HÀNG KHÔNG LƯỠNG DỤNG · ĐB 09/27", 256.0, 78.0, 6.6, 15.0, 1.9, 1.6, c_cream)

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
	_st_add_uv_quad(
		st,
		Vector3(-1.90, 3.38, 3.84),
		Vector3( 1.90, 3.38, 3.84),
		Vector3( 1.90, 4.08, 3.84),
		Vector3(-1.90, 4.08, 3.84),
		Vector3(0.0, 0.0, 1.0),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0),
		Vector2(1.0, 0.0), Vector2(0.0, 0.0)
	)
	var mi := _commit_st_mesh(st, mat, "ATCSignageAtlasMesh", false)
	mi.set_meta("no_batch", true)
	tower_root.add_child(mi)


# ==============================================================================
# 8. DUAL CIVIL-MILITARY ROTATING AERODROME BEACON (WHITE-GREEN, 0 DYNAMIC LIGHTS)
# ==============================================================================
static func _build_dual_aerodrome_beacon(tower_root: Node3D, live_ctrl: ATCLiveDisplayController) -> void:
	var pivot := Node3D.new()
	pivot.name = "ATCAerodromeBeaconPivot"
	pivot.position = Vector3(4.20, 18.24, -4.20)
	pivot.set_meta("no_batch", true)
	tower_root.add_child(pivot)

	# 1. Rotating twin-lens beacon drum (White +Z civil lens & Emerald Green -Z military/aerodrome lens, 1 DC!)
	var st_head := SurfaceTool.new()
	st_head.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_housing := Color(0.20, 0.26, 0.34)
	var c_lens_white := Color(1.0, 0.98, 0.92)
	var c_lens_green := Color(0.14, 1.0, 0.44)
	_st_add_cyl(st_head, Vector3(0.0, 0.0, 0.0), 0.22, 0.22, 0.56, c_housing, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_add_sphere(st_head, Vector3(0.0, 0.0,  0.30), 0.21, c_lens_white, 10, 6)
	_st_add_sphere(st_head, Vector3(0.0, 0.0, -0.30), 0.21, c_lens_green, 10, 6)

	var mat_head := StandardMaterial3D.new()
	mat_head.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_head.vertex_color_use_as_albedo = true
	mat_head.albedo_color = Color(1.35, 1.35, 1.35)
	var mi_head := _commit_st_mesh(st_head, mat_head, "ATCAerodromeBeaconHead", false)
	mi_head.set_meta("no_batch", true)
	pivot.add_child(mi_head)

	# 2. Additive dual white-green light cones visible at dusk/night/storm/override (0 dynamic lights, 1 DC when visible!)
	var st_beam := SurfaceTool.new()
	st_beam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b_segs := 10
	var b_len := 11.5
	var r_near := 0.20
	var r_far := 1.65
	for dir_sign: float in [1.0, -1.0]:
		var base_c := Color(0.98, 0.96, 0.85, 0.34) if dir_sign > 0.0 else Color(0.16, 0.98, 0.48, 0.34)
		var tip_c := Color(base_c.r, base_c.g, base_c.b, 0.0)
		var z0 := dir_sign * 0.34
		var z1 := dir_sign * (0.34 + b_len)
		for si in range(b_segs):
			var a0 := (float(si) / float(b_segs)) * TAU
			var a1 := (float(si + 1) / float(b_segs)) * TAU
			var c0 := cos(a0); var s0 := sin(a0)
			var c1 := cos(a1); var s1 := sin(a1)
			var p00 := Vector3(c0 * r_near, s0 * r_near, z0)
			var p10 := Vector3(c1 * r_near, s1 * r_near, z0)
			var p01 := Vector3(c0 * r_far,  s0 * r_far,  z1)
			var p11 := Vector3(c1 * r_far,  s1 * r_far,  z1)
			st_beam.set_color(base_c); st_beam.set_normal(Vector3(c0, s0, 0.0)); st_beam.add_vertex(p00)
			st_beam.set_color(base_c); st_beam.set_normal(Vector3(c1, s1, 0.0)); st_beam.add_vertex(p10)
			st_beam.set_color(tip_c);  st_beam.set_normal(Vector3(c1, s1, 0.0)); st_beam.add_vertex(p11)
			st_beam.set_color(base_c); st_beam.set_normal(Vector3(c0, s0, 0.0)); st_beam.add_vertex(p00)
			st_beam.set_color(tip_c);  st_beam.set_normal(Vector3(c1, s1, 0.0)); st_beam.add_vertex(p11)
			st_beam.set_color(tip_c);  st_beam.set_normal(Vector3(c0, s0, 0.0)); st_beam.add_vertex(p01)

	var mat_beam := StandardMaterial3D.new()
	mat_beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_beam.vertex_color_use_as_albedo = true
	mat_beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_beam.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_beam.albedo_color = Color(1.0, 1.0, 1.0, 0.85)

	var mi_beam := _commit_st_mesh(st_beam, mat_beam, "ATCAerodromeBeaconBeams", false)
	mi_beam.set_meta("no_batch", true)
	mi_beam.visibility_range_end = 900.0
	mi_beam.visible = false
	pivot.add_child(mi_beam)

	live_ctrl.bind_aerodrome_beacon(pivot, mat_head, mi_beam, mat_beam)


# ==============================================================================
# 9. LIVE 2 HZ CPU-RASTERIZED FIDS LOBBY BOARD & 4-SCREEN RADAR CONSOLE CONTROLLER
#    (512x256 RGBA8 x 2 = 1.0 MB VRAM, 0 SubViewport, full cleanup in _exit_tree!)
# ==============================================================================
class ATCLiveDisplayController extends Node:
	const TEX_W: int = 512
	const TEX_H: int = 256
	const REFRESH_INTERVAL: float = 0.50 # 2 Hz live update
	const ACTIVE_DIST_SQ: float = 52.0 * 52.0 # Pause CPU rasterization when player is > 52m away!

	const VN_LOWER_TO_UPPER: Dictionary = {
		"a": "A", "b": "B", "c": "C", "d": "D", "e": "E", "f": "F", "g": "G", "h": "H", "i": "I",
		"j": "J", "k": "K", "l": "L", "m": "M", "n": "N", "o": "O", "p": "P", "q": "Q", "r": "R",
		"s": "S", "t": "T", "u": "U", "v": "V", "w": "W", "x": "X", "y": "Y", "z": "Z",
		"á": "Á", "à": "À", "ả": "Ả", "ã": "Ã", "ạ": "Ạ",
		"ă": "Ă", "ắ": "Ắ", "ằ": "Ằ", "ẳ": "Ẳ", "ẵ": "Ẵ", "ặ": "Ặ",
		"â": "Â", "ấ": "Ấ", "ầ": "Ầ", "ẩ": "Ẩ", "ẫ": "Ẫ", "ậ": "Ậ",
		"đ": "Đ",
		"é": "É", "è": "È", "ẻ": "Ẻ", "ẽ": "Ẽ", "ẹ": "Ẹ",
		"ê": "Ê", "ế": "Ế", "ề": "Ề", "ể": "Ể", "ễ": "Ễ", "ệ": "Ệ",
		"í": "Í", "ì": "Ì", "ỉ": "Ỉ", "ĩ": "Ĩ", "ị": "Ị",
		"ó": "Ó", "ò": "Ò", "ỏ": "Ỏ", "õ": "Õ", "ọ": "Ọ",
		"ô": "Ô", "ố": "Ố", "ồ": "Ồ", "ổ": "Ổ", "ỗ": "Ỗ", "ộ": "Ộ",
		"ơ": "Ơ", "ớ": "Ớ", "ờ": "Ờ", "ở": "Ở", "ỡ": "Ỡ", "ợ": "Ợ",
		"ú": "Ú", "ù": "Ù", "ủ": "Ủ", "ũ": "Ũ", "ụ": "Ụ",
		"ư": "Ư", "ứ": "Ứ", "ừ": "Ừ", "ử": "Ử", "ữ": "Ữ", "ự": "Ự",
		"ý": "Ý", "ỳ": "Ỳ", "ỷ": "Ỷ", "ỹ": "Ỹ", "ỵ": "Ỵ",
	}

	# Zero-alloc constant Vietnamese diacritic decomposition: [base_char, mod_code, tone_code]
	# mod_code: 0=none, 1=bar(D), 2=circ(^), 3=breve(u), 4=horn(o/u)
	# tone_code: 0=none, 1=acute, 2=grave, 3=hook, 4=tilde, 5=dot
	const VN_DECOMP: Dictionary = {
		"Á": ["A", 0, 1], "À": ["A", 0, 2], "Ả": ["A", 0, 3], "Ã": ["A", 0, 4], "Ạ": ["A", 0, 5],
		"Ă": ["A", 3, 0], "Ắ": ["A", 3, 1], "Ằ": ["A", 3, 2], "Ẳ": ["A", 3, 3], "Ẵ": ["A", 3, 4], "Ặ": ["A", 3, 5],
		"Â": ["A", 2, 0], "Ấ": ["A", 2, 1], "Ầ": ["A", 2, 2], "Ẩ": ["A", 2, 3], "Ẫ": ["A", 2, 4], "Ậ": ["A", 2, 5],
		"Đ": ["D", 1, 0],
		"É": ["E", 0, 1], "È": ["E", 0, 2], "Ẻ": ["E", 0, 3], "Ẽ": ["E", 0, 4], "Ẹ": ["E", 0, 5],
		"Ê": ["E", 2, 0], "Ế": ["E", 2, 1], "Ề": ["E", 2, 2], "Ể": ["E", 2, 3], "Ễ": ["E", 2, 4], "Ệ": ["E", 2, 5],
		"Í": ["I", 0, 1], "Ì": ["I", 0, 2], "Ỉ": ["I", 0, 3], "Ĩ": ["I", 0, 4], "Ị": ["I", 0, 5],
		"Ó": ["O", 0, 1], "Ò": ["O", 0, 2], "Ỏ": ["O", 0, 3], "Õ": ["O", 0, 4], "Ọ": ["O", 0, 5],
		"Ô": ["O", 2, 0], "Ố": ["O", 2, 1], "Ồ": ["O", 2, 2], "Ổ": ["O", 2, 3], "Ỗ": ["O", 2, 4], "Ộ": ["O", 2, 5],
		"Ơ": ["O", 4, 0], "Ớ": ["O", 4, 1], "Ờ": ["O", 4, 2], "Ở": ["O", 4, 3], "Ỡ": ["O", 4, 4], "Ợ": ["O", 4, 5],
		"Ú": ["U", 0, 1], "Ù": ["U", 0, 2], "Ủ": ["U", 0, 3], "Ũ": ["U", 0, 4], "Ụ": ["U", 0, 5],
		"Ư": ["U", 4, 0], "Ứ": ["U", 4, 1], "Ừ": ["U", 4, 2], "Ử": ["U", 4, 3], "Ữ": ["U", 4, 4], "Ự": ["U", 4, 5],
		"Ý": ["Y", 0, 1], "Ỳ": ["Y", 0, 2], "Ỷ": ["Y", 0, 3], "Ỹ": ["Y", 0, 4], "Ỵ": ["Y", 0, 5],
	}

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
		",": [0x00, 0x00, 0x00, 0x00, 0x04, 0x04, 0x08],
		"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
		"+": [0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00],
		"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
		"(": [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02],
		")": [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08],
		"[": [0x0E, 0x08, 0x08, 0x08, 0x08, 0x08, 0x0E],
		"]": [0x0E, 0x02, 0x02, 0x02, 0x02, 0x02, 0x0E],
		"|": [0x04, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
		"%": [0x19, 0x1A, 0x02, 0x04, 0x08, 0x0B, 0x13],
		"#": [0x0A, 0x1F, 0x0A, 0x0A, 0x1F, 0x0A, 0x00],
		"&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
		"!": [0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04],
		"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
		"°": [0x06, 0x09, 0x06, 0x00, 0x00, 0x00, 0x00],
	}

	var _tower_root: Node3D = null
	var _atc: AirfieldATCController = null
	var _c4isr_net: Node = null
	var _game_state: Node = null
	var _c295_transport_ref: Node = null
	var _c295_aewc_ref: Node = null
	var _player_ref: Node3D = null
	var _c295_ref_poll_t: float = 0.0
	var _c295_last_sync_t: float = -10.0
	var _c295_tr_moving: bool = false
	var _c295_tr_airborne: bool = false
	var _c295_tr_pos: Vector3 = Vector3.ZERO
	var _c295_aw_moving: bool = false
	var _c295_aw_airborne: bool = false
	var _c295_aw_pos: Vector3 = Vector3.ZERO

	var _fids_bg: Image = null
	var _fids_img: Image = null
	var _fids_tex: ImageTexture = null
	var _fids_mat: StandardMaterial3D = null

	var _radar_bg: Image = null
	var _radar_img: Image = null
	var _radar_tex: ImageTexture = null
	var _radar_mat: StandardMaterial3D = null

	var _beacon_pivot: Node3D = null
	var _beacon_head_mat: StandardMaterial3D = null
	var _beacon_beam_mi: MeshInstance3D = null
	var _beacon_beam_mat: StandardMaterial3D = null

	var _refresh_accum: float = 0.0
	var _sweep_angle: float = 0.0
	var _beacon_bright_last: int = -1
	var _initialized_once: bool = false


	func _exit_tree() -> void:
		if _fids_mat != null:
			_fids_mat.albedo_texture = null
		if _radar_mat != null:
			_radar_mat.albedo_texture = null
		_fids_bg = null
		_fids_img = null
		_fids_tex = null
		_fids_mat = null
		_radar_bg = null
		_radar_img = null
		_radar_tex = null
		_radar_mat = null
		_beacon_pivot = null
		_beacon_head_mat = null
		_beacon_beam_mi = null
		_beacon_beam_mat = null
		_tower_root = null
		_atc = null
		_c4isr_net = null
		_game_state = null
		_c295_transport_ref = null
		_c295_aewc_ref = null
		_player_ref = null


	func sync_controller_world_cache(anim_t: float) -> void:
		if anim_t - _c295_last_sync_t < 0.0001 and _c295_last_sync_t >= 0.0:
			return
		var dt := clampf(anim_t - _c295_last_sync_t, 0.016, 0.15) if _c295_last_sync_t >= 0.0 else 0.016
		_c295_last_sync_t = anim_t

		if _game_state == null:
			_game_state = get_node_or_null("/root/GameState")

		var need_tr := (_c295_transport_ref == null or not is_instance_valid(_c295_transport_ref))
		var need_aw := (_c295_aewc_ref == null or not is_instance_valid(_c295_aewc_ref))
		var need_pl := (_player_ref == null or not is_instance_valid(_player_ref))
		if need_tr or need_aw or need_pl:
			_c295_ref_poll_t -= dt
			if _c295_ref_poll_t <= 0.0:
				_c295_ref_poll_t = 0.65
				var tree := get_tree()
				if tree != null:
					if need_tr:
						_c295_transport_ref = tree.get_first_node_in_group("c295_transport")
					if need_aw:
						_c295_aewc_ref = tree.get_first_node_in_group("c295_aewc")
					if need_pl:
						var p := tree.get_first_node_in_group("player")
						if p is Node3D:
							_player_ref = p as Node3D

		if _c295_transport_ref != null and is_instance_valid(_c295_transport_ref):
			var ph1 := int(_c295_transport_ref.get("_phase"))
			var spd1 := float(_c295_transport_ref.get("_speed"))
			_c295_tr_moving = (ph1 == 2 or ph1 == 4 or ph1 == 5 or ph1 == 6 or ph1 == 7 or ph1 == 8 or (ph1 == 3 and spd1 > 0.5))
			if _c295_tr_moving:
				var c1 := _c295_transport_ref as C295TransportAviation
				_c295_tr_airborne = c1.is_airborne() if c1 != null else (ph1 == 5 or ph1 == 6)
				_c295_tr_pos = c1.get_aircraft_world_pos() if c1 != null else (_c295_transport_ref as Node3D).global_position
				_c295_tr_pos.y += 2.4
			else:
				_c295_tr_airborne = false
		else:
			_c295_tr_moving = false
			_c295_tr_airborne = false

		if _c295_aewc_ref != null and is_instance_valid(_c295_aewc_ref):
			var ph2 := int(_c295_aewc_ref.get("_phase"))
			var spd2 := float(_c295_aewc_ref.get("_speed"))
			_c295_aw_moving = (ph2 == 2 or ph2 == 4 or ph2 == 5 or ph2 == 6 or ph2 == 7 or ph2 == 8 or ph2 == 9 or (ph2 == 3 and spd2 > 0.5))
			if _c295_aw_moving:
				var c2 := _c295_aewc_ref as C295AewcAviation
				_c295_aw_airborne = c2.is_airborne() if c2 != null else (ph2 == 5 or ph2 == 6 or ph2 == 7)
				_c295_aw_pos = c2.get_aircraft_world_pos() if c2 != null else (_c295_aewc_ref as Node3D).global_position
				_c295_aw_pos.y += 2.4
			else:
				_c295_aw_airborne = false
		else:
			_c295_aw_moving = false
			_c295_aw_airborne = false


	func bind_aerodrome_beacon(pivot: Node3D, head_mat: StandardMaterial3D, beam_mi: MeshInstance3D, beam_mat: StandardMaterial3D) -> void:
		_beacon_pivot = pivot
		_beacon_head_mat = head_mat
		_beacon_beam_mi = beam_mi
		_beacon_beam_mat = beam_mat


	func set_atc_controller(atc: AirfieldATCController) -> void:
		_atc = atc
		_refresh_live_textures()


	func setup_live_displays(tower_root: Node3D) -> void:
		_tower_root = tower_root
		_game_state = tower_root.get_node_or_null("/root/GameState") if tower_root != null else null

		# Pre-allocate 2 static templates + 2 dynamic 512x256 RGBA8 buffers (0 mipmaps -> exactly 1.0 MB GPU VRAM!)
		_fids_bg = _build_fids_template()
		_fids_img = Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
		_fids_img.copy_from(_fids_bg)
		_fids_tex = ImageTexture.create_from_image(_fids_img)

		_radar_bg = _build_radar_template()
		_radar_img = Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
		_radar_img.copy_from(_radar_bg)
		_radar_tex = ImageTexture.create_from_image(_radar_img)

		# 1. Ground Lobby Live FIDS Display Mesh (East wall South of window: x = +3.46, y in [1.24..2.24], z in [1.35..3.25])
		_fids_mat = StandardMaterial3D.new()
		_fids_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fids_mat.albedo_color = Color.WHITE
		_fids_mat.albedo_texture = _fids_tex
		_fids_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

		var st_fids := SurfaceTool.new()
		st_fids.begin(Mesh.PRIMITIVE_TRIANGLES)
		ATCTowerBuilder._st_add_uv_quad(
			st_fids,
			Vector3(3.46, 1.24, 3.25),
			Vector3(3.46, 1.24, 1.35),
			Vector3(3.46, 2.24, 1.35),
			Vector3(3.46, 2.24, 3.25),
			Vector3(-1.0, 0.0, 0.0),
			Vector2(1.0, 1.0), Vector2(0.0, 1.0),
			Vector2(0.0, 0.0), Vector2(1.0, 0.0)
		)
		var mi_fids := ATCTowerBuilder._commit_st_mesh(st_fids, _fids_mat, "ATCLobbyFIDSMesh", false)
		mi_fids.set_meta("no_batch", true)
		tower_root.add_child(mi_fids)

		# 2. Floor 4 Console 4-Screen Live Radar / METAR / Flight Strips / Sector Map Mesh (1 DC!)
		_radar_mat = StandardMaterial3D.new()
		_radar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_radar_mat.albedo_color = Color.WHITE
		_radar_mat.albedo_texture = _radar_tex
		_radar_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

		var st_rad := SurfaceTool.new()
		st_rad.begin(Mesh.PRIMITIVE_TRIANGLES)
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
			var ctr := Vector3(screen_xs[i], ATCTowerBuilder.FLOOR4_Y + 0.985, -3.952)
			var p0 := ctr + b_tilt * Vector3(-hw, -hh, 0.0)
			var p1 := ctr + b_tilt * Vector3( hw, -hh, 0.0)
			var p2 := ctr + b_tilt * Vector3( hw,  hh, 0.0)
			var p3 := ctr + b_tilt * Vector3(-hw,  hh, 0.0)
			var ur := uv_rects[i]
			ATCTowerBuilder._st_add_uv_quad(
				st_rad, p0, p1, p2, p3, n_scr,
				Vector2(ur.position.x, ur.end.y),
				Vector2(ur.end.x, ur.end.y),
				Vector2(ur.end.x, ur.position.y),
				Vector2(ur.position.x, ur.position.y)
			)
		var mi_rad := ATCTowerBuilder._commit_st_mesh(st_rad, _radar_mat, "ATCRadarScreensMesh", false)
		mi_rad.set_meta("no_batch", true)
		tower_root.add_child(mi_rad)

		_refresh_live_textures()
		_initialized_once = true


	func tick_live_displays(delta: float, _anim_t: float, radar_yaw: float, player_pos: Vector3) -> void:
		if _game_state == null:
			_game_state = get_node_or_null("/root/GameState")

		# 1. Rotate Dual Civil-Military Aerodrome Beacon (White-Green) smoothly every frame (zero alloc!)
		if _beacon_pivot != null:
			_beacon_pivot.rotation.y += delta * 2.35
			var is_bright := false
			if _atc != null:
				is_bright = _atc.are_runway_lights_bright()
			elif _game_state != null:
				is_bright = float(_game_state.get("night_factor")) > 0.22 or float(_game_state.get("storm_factor")) > 0.35
			var bright_flag := 1 if is_bright else 0
			if bright_flag != _beacon_bright_last:
				_beacon_bright_last = bright_flag
				if _beacon_head_mat != null:
					var m_c := 3.6 if is_bright else 1.35
					_beacon_head_mat.albedo_color = Color(m_c, m_c, m_c)
				if _beacon_beam_mi != null:
					_beacon_beam_mi.visible = is_bright

		# 2. Refresh 512x256 CPU-rasterized FIDS & 4 Radar Monitors at 2 Hz when player/camera is within 52m!
		_sweep_angle = fposmod(radar_yaw, TAU)
		_refresh_accum += delta
		if _refresh_accum < REFRESH_INTERVAL:
			return
		_refresh_accum = 0.0

		if _initialized_once and _tower_root != null:
			var d_sq := player_pos.distance_squared_to(_tower_root.global_position)
			if d_sq > ACTIVE_DIST_SQ:
				# Also check active camera distance (supports Flycam/Drone inspection of ATC Tower!)
				var vp := get_viewport()
				var cam := vp.get_camera_3d() if vp != null else null
				if cam == null or cam.global_position.distance_squared_to(_tower_root.global_position) > ACTIVE_DIST_SQ:
					return

		_refresh_live_textures()


	func _refresh_live_textures() -> void:
		if _fids_img == null or _radar_img == null or _fids_tex == null or _radar_tex == null:
			return
		_render_fids_live()
		_fids_tex.update(_fids_img)
		_render_radar_live()
		_radar_tex.update(_radar_img)


	func _build_fids_template() -> Image:
		var img := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
		var c_bg := Color(0.035, 0.075, 0.145, 1.0)
		var c_hdr := Color(0.065, 0.135, 0.260, 1.0)
		var c_sub := Color(0.045, 0.100, 0.195, 1.0)
		var c_gold := Color(0.98, 0.84, 0.24, 1.0)
		var c_line := Color(0.14, 0.30, 0.48, 1.0)
		var c_col_hdr := Color(0.68, 0.84, 0.96, 1.0)

		img.fill(c_bg)
		# Header band (24px tall)
		img.fill_rect(Rect2i(0, 0, TEX_W, 24), c_hdr)
		img.fill_rect(Rect2i(0, 0, TEX_W, 2), c_gold)
		img.fill_rect(Rect2i(0, 22, TEX_W, 2), c_gold)
		_draw_text_5x7(img, "LỊCH BAY LIVE · SÂN BAY TRƯỜNG SA (RWY 09/27)", 10, 8, 1, c_gold)

		# Weather & Mode status band (21px tall)
		img.fill_rect(Rect2i(0, 24, TEX_W, 21), c_sub)
		img.fill_rect(Rect2i(0, 44, TEX_W, 1), c_line)

		# Column header bar (13px tall)
		img.fill_rect(Rect2i(6, 46, TEX_W - 12, 13), Color(0.08, 0.16, 0.28, 1.0))
		_draw_text_5x7(img, "TÀU BAY", 12, 49, 1, c_col_hdr)
		_draw_text_5x7(img, "GIỜ BAY", 98, 49, 1, c_col_hdr)
		_draw_text_5x7(img, "NHIỆM VỤ", 176, 49, 1, c_col_hdr)
		_draw_text_5x7(img, "TRẠNG THÁI LIVE", 330, 49, 1, c_col_hdr)

		# Alternating 10-row zebra stripes (all 10 fleet aircraft incl. Su-30MK2 8581/8582, Ka-27PL, CSB SAR-01 -> Y=60..227)
		for ri in range(10):
			var ry := 60 + ri * 17
			var rc := Color(0.055, 0.110, 0.205, 1.0) if (ri % 2 == 0) else Color(0.040, 0.085, 0.160, 1.0)
			img.fill_rect(Rect2i(6, ry, TEX_W - 12, 15), rc)

		# Footer band
		img.fill_rect(Rect2i(0, 230, TEX_W, 26), c_hdr)
		img.fill_rect(Rect2i(0, 230, TEX_W, 1), c_gold)
		return img


	func _render_fids_live() -> void:
		_fids_img.copy_from(_fids_bg)
		var c_gold := Color(0.98, 0.84, 0.24, 1.0)
		var c_cream := Color(0.94, 0.96, 0.98, 1.0)
		var c_green := Color(0.24, 0.96, 0.48, 1.0)
		var c_cyan := Color(0.30, 0.88, 0.98, 1.0)
		var c_amber := Color(0.98, 0.76, 0.18, 1.0)
		var c_red := Color(1.0, 0.28, 0.22, 1.0)

		var time_str := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"
		var weather_vi := str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
		var w_dir := _atc.get_wind_dir_deg() if _atc != null else 45
		var w_kmh := roundi(_atc.get_wind_kmh()) if _atc != null else (roundi(float(_game_state.get("wind_speed_kmh"))) if _game_state != null else 24)
		var qnh := _atc.get_qnh_hpa() if _atc != null else 1013
		var mode_short := _atc.get_airspace_mode_short_vi() if _atc != null else "DÂN SỰ - QS"
		var mode_col := c_green
		if _atc != null:
			if _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
				mode_col = c_red
			elif _atc.airspace_mode == AirfieldATCController.MODE_MILITARY_LOCKDOWN:
				mode_col = c_amber

		# Live Clock top-right (2x crisp!)
		_draw_text_5x7(_fids_img, time_str, 444, 5, 2, c_cream)

		# Live Weather + Wind (100% Metric KMH) + QNH + Airspace Mode Badge
		_draw_text_5x7(_fids_img, "%s · GIÓ %03d/%02d KMH · QNH %d" % [weather_vi, w_dir, w_kmh, qnh], 10, 31, 1, c_cyan)
		_fids_img.fill_rect(Rect2i(362, 27, 142, 15), Color(0.07, 0.14, 0.24, 1.0))
		_draw_rect_outline(_fids_img, 362, 27, 142, 15, mode_col)
		_draw_text_5x7(_fids_img, "KP: %s" % mode_short, 370, 31, 1, mode_col)

		# Live Flight Rows from AirfieldATCController (ALL 10 fleet aircraft)
		var count := _atc.get_fleet_count() if _atc != null else 0
		if count > 0:
			var show_n := mini(count, 10)
			for i in range(show_n):
				var rec := _atc.get_fleet_record_at(i)
				var ry := 64 + i * 17
				var cs := str(rec.get("short_callsign", rec.get("callsign", "")))
				var sch := str(rec.get("schedule", ""))
				var mis := str(rec.get("mission_vi", ""))
				var st_lbl := str(rec.get("phase_vi", rec.get("status_short", "SẴN SÀNG")))
				if cs.length() > 13:
					cs = cs.substr(0, 13)
				if sch.length() > 12:
					sch = sch.substr(0, 12)
				if mis.length() > 24:
					mis = mis.substr(0, 23)
				if st_lbl.length() > 28:
					st_lbl = st_lbl.substr(0, 27)
				var ctag := str(rec.get("color_tag", "green"))
				var scol := c_green
				if ctag == "amber":
					scol = c_amber
				elif ctag == "cyan":
					scol = c_cyan
				elif ctag == "red":
					scol = c_red
				_draw_text_5x7(_fids_img, cs, 12, ry, 1, c_cream)
				_draw_text_5x7(_fids_img, sch, 98, ry, 1, c_gold)
				_draw_text_5x7(_fids_img, mis, 176, ry, 1, c_cream)
				_draw_text_5x7(_fids_img, st_lbl, 330, ry, 1, scol)
		else:
			# Fallback before ATC binding
			_draw_text_5x7(_fids_img, "CASA-212", 12, 64, 1, c_cream)
			_draw_text_5x7(_fids_img, "07:30", 98, 64, 1, c_gold)
			_draw_text_5x7(_fids_img, "TUẦN TRA BIỂN", 176, 64, 1, c_cream)
			_draw_text_5x7(_fids_img, "ĐẬU SÂN ĐỖ", 330, 64, 1, c_green)
			_draw_text_5x7(_fids_img, "VN-8618", 12, 81, 1, c_cream)
			_draw_text_5x7(_fids_img, "09:30/15:30", 98, 81, 1, c_gold)
			_draw_text_5x7(_fids_img, "TIẾP TẾ DK1/15", 176, 81, 1, c_cream)
			_draw_text_5x7(_fids_img, "ĐẬU SÂN ĐỖ TIẾP TẾ", 330, 81, 1, c_green)

		# Footer: Live Runway 09/27 status & ATC frequency
		var rwy_txt := _atc.get_runway_status_vi() if _atc != null else "TRỐNG · THÔNG THOÁNG"
		var rwy_col := c_red if (_atc != null and _atc.get_hold_short_red()) else c_green
		_draw_text_5x7(_fids_img, "ATC 118.5 MHZ | RWY 09/27:", 10, 239, 1, c_gold)
		_draw_text_5x7(_fids_img, rwy_txt, 174, 239, 1, rwy_col)


	func _build_radar_template() -> Image:
		var img := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
		var c_bg := Color(0.025, 0.068, 0.095, 1.0)
		var c_bg_b := Color(0.032, 0.075, 0.125, 1.0)
		var c_grid := Color(0.09, 0.30, 0.22, 1.0)
		var c_hdr := Color(0.06, 0.16, 0.26, 1.0)
		var c_green := Color(0.22, 0.96, 0.48, 1.0)
		var c_cyan := Color(0.28, 0.86, 0.98, 1.0)
		var c_amber := Color(0.98, 0.78, 0.18, 1.0)
		var c_white := Color(0.92, 0.96, 0.98, 1.0)

		img.fill(c_bg)
		# Q1 Top-Left [0..256, 0..128]: PPI Radar static grid
		var rcx := 128
		var rcy := 68
		_draw_circle_outline(img, rcx, rcy, 18, c_grid)
		_draw_circle_outline(img, rcx, rcy, 36, c_grid)
		_draw_circle_outline(img, rcx, rcy, 54, c_grid)
		_draw_line(img, rcx - 58, rcy, rcx + 58, rcy, c_grid)
		_draw_line(img, rcx, rcy - 54, rcx, rcy + 54, c_grid)
		_draw_text_5x7(img, "PPI RADAR 360", 8, 6, 1, c_green)
		_draw_text_5x7(img, "1.2KM", 214, 6, 1, c_amber)

		# Q2 Top-Right [256..512, 0..128]: RWY 09/27, Runway Queue & METAR static frame
		img.fill_rect(Rect2i(256, 0, 256, 128), c_bg_b)
		img.fill_rect(Rect2i(262, 5, 244, 15), c_hdr)
		_draw_text_5x7(img, "RWY 09/27 METAR LIVE", 270, 9, 1, c_cyan)
		# Mini runway asphalt strip
		img.fill_rect(Rect2i(274, 24, 220, 20), Color(0.14, 0.18, 0.24, 1.0))
		for di in range(6):
			img.fill_rect(Rect2i(302 + di * 28, 33, 16, 2), c_white)
		_draw_text_5x7(img, "09", 280, 30, 1, c_amber)
		_draw_text_5x7(img, "27", 476, 30, 1, c_amber)

		# Q3 Bottom-Left [0..256, 128..256]: Flight Strips static frame (ALL 10 fleet aircraft)
		img.fill_rect(Rect2i(0, 128, 256, 128), c_bg_b)
		img.fill_rect(Rect2i(6, 130, 244, 11), c_hdr)
		_draw_text_5x7(img, "ATC FLIGHT STRIPS (10)", 10, 132, 1, c_amber)
		for si in range(10):
			var sc := Color(0.065, 0.125, 0.215, 1.0) if (si % 2 == 0) else Color(0.048, 0.098, 0.175, 1.0)
			img.fill_rect(Rect2i(6, 143 + si * 11, 244, 10), sc)

		# Q4 Bottom-Right [256..512, 128..256]: Wide Sector Map static grid
		img.fill_rect(Rect2i(256, 128, 256, 128), c_bg)
		var scx := 384
		var scy := 196
		_draw_circle_outline(img, scx, scy, 18, c_grid)
		_draw_circle_outline(img, scx, scy, 36, c_grid)
		_draw_circle_outline(img, scx, scy, 52, c_grid)
		_draw_line(img, 266, scy, 502, scy, c_grid)
		_draw_line(img, scx, 140, scx, 250, c_grid)
		_draw_filled_circle(img, scx, scy, 3, c_amber)
		_draw_filled_circle(img, scx + 42, scy + 28, 3, c_cyan)
		_draw_text_5x7(img, "TRUONG SA SECTOR", 264, 134, 1, c_cyan)
		_draw_text_5x7(img, "DK1", 432, 224, 1, c_cyan)

		# Crisp quadrant dividers
		img.fill_rect(Rect2i(255, 0, 2, TEX_H), c_grid)
		img.fill_rect(Rect2i(0, 127, TEX_W, 2), c_grid)
		return img


	static func _short_queue_cs(cs: String) -> String:
		var u := cs.strip_edges().to_upper()
		if u.contains("8581"):
			return "SU8581"
		if u.contains("8582"):
			return "SU8582"
		if u.contains("CASA") or u.contains("8981"):
			return "C212"
		if u.contains("AEW") or u.contains("8904"):
			return "AEW8904"
		if u.contains("C-295") or u.contains("8901"):
			return "C295M"
		if u.contains("KA-27") or u.contains("7543"):
			return "KA27"
		if u.contains("SAR"):
			return "SAR01"
		if u.contains("UAV"):
			return "UAV01"
		if u.contains("VN-8618"):
			return "VN8618"
		if u.contains("EC-225"):
			return "EC225"
		return u.substr(0, mini(7, u.length()))


	func _render_radar_live() -> void:
		_radar_img.copy_from(_radar_bg)
		var c_green := Color(0.22, 0.98, 0.48, 1.0)
		var c_green_dim := Color(0.12, 0.56, 0.30, 1.0)
		var c_cyan := Color(0.28, 0.88, 0.98, 1.0)
		var c_amber := Color(0.98, 0.78, 0.18, 1.0)
		var c_orange := Color(1.0, 0.56, 0.16, 1.0)
		var c_red := Color(1.0, 0.24, 0.18, 1.0)
		var c_white := Color(0.94, 0.97, 0.99, 1.0)

		var busy := _atc != null and _atc.is_runway_busy()
		var hold_red := _atc != null and _atc.get_hold_short_red()
		var time_str := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"

		# --- Q1: Live PPI Radar Sweep & Real Aircraft Blips (all 10 fleet aircraft) ---
		var rcx := 128
		var rcy := 68
		var rwy_col := c_red if hold_red else c_green
		_radar_img.fill_rect(Rect2i(rcx - 18, rcy - 1, 36, 3), rwy_col)
		# Rotating radar sweep arm + phosphor echo line
		var sx1 := rcx + int(round(sin(_sweep_angle) * 53.0))
		var sy1 := rcy - int(round(cos(_sweep_angle) * 53.0))
		var sx0 := rcx + int(round(sin(_sweep_angle - 0.24) * 51.0))
		var sy0 := rcy - int(round(cos(_sweep_angle - 0.24) * 51.0))
		_draw_line(_radar_img, rcx, rcy, sx0, sy0, c_green_dim)
		_draw_line(_radar_img, rcx, rcy, sx1, sy1, c_green)
		_draw_text_5x7(_radar_img, time_str, 8, 114, 1, c_cyan)

		var count := _atc.get_fleet_count() if _atc != null else 0
		for i in range(count):
			var rec := _atc.get_fleet_record_at(i)
			var pos: Vector3 = rec.get("pos", Vector3.ZERO) as Vector3
			var aid := str(rec.get("id", ""))
			var bcol := c_amber
			if aid == "casa212" or aid == "c295_aewc":
				bcol = c_green
			elif aid == "uav01" or aid == "c295m" or aid == "ka27pl":
				bcol = c_cyan
			elif aid == "su30_1" or aid == "su30_2":
				bcol = c_orange
			elif aid == "csb_sar":
				bcol = c_white
			# Q1 local airfield radar (range 1250m centered at (0, -326))
			var bx := clampi(rcx + int(round((pos.x / 1250.0) * 52.0)), 14, 240)
			var by := clampi(rcy + int(round(((pos.z + 326.0) / 1250.0) * 52.0)), 18, 112)
			_draw_filled_circle(_radar_img, bx, by, 2, bcol)
			var tag := "C212"
			if aid == "vn8618":
				tag = "VN18"
			elif aid == "ec225":
				tag = "EC25"
			elif aid == "uav01":
				tag = "UAV1"
			elif aid == "c295m":
				tag = "C295"
			elif aid == "c295_aewc":
				tag = "AEWC"
			elif aid == "su30_1":
				tag = "SU81"
			elif aid == "su30_2":
				tag = "SU82"
			elif aid == "ka27pl":
				tag = "KA27"
			elif aid == "csb_sar":
				tag = "SAR1"
			else:
				var scs := str(rec.get("short_callsign", "AC"))
				tag = scs.substr(0, mini(4, scs.length()))
			_draw_text_5x7(_radar_img, tag, clampi(bx + 4, 8, 224), clampi(by - 3, 18, 112), 1, bcol)

			# Q4 wide sector map (range 2200m centered at Truong Sa (0, -200))
			var wx := clampi(384 + int(round((pos.x / 2200.0) * 50.0)), 268, 498)
			var wy := clampi(196 + int(round(((pos.z + 200.0) / 2200.0) * 50.0)), 148, 242)
			_draw_filled_circle(_radar_img, wx, wy, 2, bcol)

		# Live C4ISR Dynamic Tracks (BOGEY-AIR / CIVIL-UNID / BOGEY-SEA) from AirspaceC4ISRNetwork
		var c4_cnt := 0
		var c4_threat_cnt := 0
		if (_c4isr_net == null or not is_instance_valid(_c4isr_net)) and get_tree() != null:
			_c4isr_net = get_tree().get_first_node_in_group("airspace_c4isr_network")
		if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("get_c4isr_snapshot"):
			var c4_v: Variant = _c4isr_net.call("get_c4isr_snapshot")
			if c4_v is Dictionary:
				var tr_v: Variant = (c4_v as Dictionary).get("active_tracks", [])
				if tr_v is Array:
					for item_v: Variant in (tr_v as Array):
						if not (item_v is Dictionary):
							continue
						var tr := item_v as Dictionary
						c4_cnt += 1
						var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
						var iff_s := str(tr.get("iff", "UNKNOWN"))
						if iff_s != "CIVIL_SAFE":
							c4_threat_cnt += 1
						var tcol := c_red if iff_s == "HOSTILE" else (c_green if iff_s == "CIVIL_SAFE" else c_amber)
						var tx := clampi(384 + int(round((tp.x / 3200.0) * 52.0)), 268, 498)
						var ty := clampi(196 + int(round(((tp.z + 240.0) / 3200.0) * 52.0)), 148, 236)
						_radar_img.fill_rect(Rect2i(tx - 2, ty - 2, 5, 5), tcol)
						if str(tr.get("domain", "")) == "AIR":
							var q1x := clampi(rcx + int(round((tp.x / 3000.0) * 52.0)), 14, 240)
							var q1y := clampi(rcy + int(round(((tp.z + 326.0) / 3000.0) * 52.0)), 18, 112)
							_radar_img.fill_rect(Rect2i(q1x - 2, q1y - 2, 5, 5), tcol)
							_draw_text_5x7(_radar_img, str(tr.get("callsign", "TRK")).left(6), clampi(q1x + 4, 8, 212), clampi(q1y - 3, 18, 112), 1, tcol)

		# --- Q2: Live RWY 09/27 Lock, Runway Queue Strip & 100% Metric METAR Telemetry ---
		# Stop-bar indicator pill under mini runway
		_radar_img.fill_rect(Rect2i(274, 44, 220, 3), c_red if hold_red else c_green)
		if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
			_draw_text_5x7(_radar_img, "RWY 09/27: HOÃN BÃO", 266, 51, 1, c_red)
		elif busy:
			var lby := _atc.runway_locked_by
			if lby.length() > 14:
				lby = lby.substr(0, 14)
			_draw_text_5x7(_radar_img, "RWY: BẬN (%s)" % lby, 266, 51, 1, c_amber)
		else:
			_draw_text_5x7(_radar_img, "RWY 09/27: TRỐNG", 266, 51, 1, c_green)

		# Live Runway Queue Strip pulled directly from AirfieldATCController.get_runway_queue_snapshot()
		var q_str := "HÀNG ĐỢI: TRỐNG"
		var q_col := c_green_dim
		if _atc != null:
			var q_snap := _atc.get_runway_queue_snapshot()
			if not q_snap.is_empty():
				q_col = c_amber
				var e0: Dictionary = q_snap[0]
				var cs0 := _short_queue_cs(str(e0.get("callsign", "")))
				if bool(e0.get("is_held", false)):
					cs0 += "(H)"
				if q_snap.size() >= 2:
					var e1: Dictionary = q_snap[1]
					var cs1 := _short_queue_cs(str(e1.get("callsign", "")))
					if bool(e1.get("is_held", false)):
						cs1 += "(H)"
					q_str = "HÀNG ĐỢI: #1 %s / #2 %s" % [cs0, cs1]
				else:
					q_str = "HÀNG ĐỢI: #1 %s" % cs0
		if q_str.length() > 39:
			q_str = q_str.substr(0, 39)
		_draw_text_5x7(_radar_img, q_str, 266, 63, 1, q_col)

		var w_dir := _atc.get_wind_dir_deg() if _atc != null else 45
		var w_kmh := roundi(_atc.get_wind_kmh()) if _atc != null else (roundi(float(_game_state.get("wind_speed_kmh"))) if _game_state != null else 24)
		var qnh := _atc.get_qnh_hpa() if _atc != null else 1013
		var vis := _atc.get_visibility_str() if _atc != null else "10KM CLR"
		var mode_s := _atc.get_airspace_mode_short_vi() if _atc != null else "DÂN SỰ - QS"
		_draw_text_5x7(_radar_img, "GIÓ %03d/%02d KMH" % [w_dir, w_kmh], 266, 76, 1, c_green)
		_draw_text_5x7(_radar_img, "QNH %d HPA" % qnh, 266, 89, 1, c_cyan)
		_draw_text_5x7(_radar_img, "VIS %s" % vis, 266, 102, 1, c_amber)
		_draw_text_5x7(_radar_img, "MODE: %s" % mode_s, 266, 115, 1, c_red if mode_s == "HOÃN BÃO" else c_white)

		# --- Q3: Live ATC Flight Strips (ALL 10 fleet aircraft, 100% Metric KMH) ---
		var strip_n := mini(count, 10)
		for si in range(strip_n):
			var srec := _atc.get_fleet_record_at(si)
			var sy := 145 + si * 11
			var scs := str(srec.get("short_callsign", ""))
			if scs.length() > 10:
				scs = scs.substr(0, 10)
			var alt_i := roundi(float(srec.get("alt_m", 0.0)))
			var kmh_i := roundi(float(srec.get("speed_kmh", 0.0)))
			var st_s := str(srec.get("status_short", "SẴN SÀNG"))
			if st_s.length() > 15:
				st_s = st_s.substr(0, 15)
			var stag := str(srec.get("color_tag", "green"))
			var scol := c_green if stag == "green" else (c_cyan if stag == "cyan" else (c_red if stag == "red" else c_amber))
			_draw_text_5x7(_radar_img, scs, 10, sy, 1, c_white)
			_draw_text_5x7(_radar_img, "%03dM" % alt_i, 72, sy, 1, c_cyan)
			_draw_text_5x7(_radar_img, "%03d KMH" % kmh_i, 100, sy, 1, c_amber)
			_draw_text_5x7(_radar_img, st_s, 150, sy, 1, scol)

		# --- Q4: Live Lights & C4ISR Track Status Footer ---
		var lights_s := ("C4ISR: %d MỤC TIÊU!" % c4_threat_cnt) if c4_threat_cnt > 0 else (("C4ISR: %d AN TOÀN" % c4_cnt) if c4_cnt > 0 else ("ĐÈN ĐB: BẬT CƯỠNG BỨC" if (_atc != null and _atc.is_runway_lights_forced()) else "ĐÈN ĐB: TỰ ĐỘNG"))
		_draw_text_5x7(_radar_img, lights_s, 264, 242, 1, c_red if c4_threat_cnt > 0 else (c_green if c4_cnt > 0 else (c_amber if (_atc != null and _atc.is_runway_lights_forced()) else c_green)))


	# Fast 5x7 Vietnamese bitmap rasterizer (zero heap Array allocations per glyph!)
	static func _put_px(img: Image, x: int, y: int, col: Color) -> void:
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, col)


	static func _put_block(img: Image, x: int, y: int, sc: int, col: Color) -> void:
		if sc <= 1:
			_put_px(img, x, y, col)
			return
		var w := img.get_width()
		var h := img.get_height()
		for dy in range(sc):
			var py := y + dy
			if py < 0 or py >= h:
				continue
			for dx in range(sc):
				var px := x + dx
				if px >= 0 and px < w:
					img.set_pixel(px, py, col)


	static func _draw_text_5x7(img: Image, raw_text: String, x0: int, y0: int, sc: int, col: Color) -> void:
		var cx := x0
		var adv := 6 * sc
		var n := raw_text.length()
		for i in range(n):
			var ch := raw_text.substr(i, 1)
			if ch == " ":
				cx += 4 * sc
				continue
			var up_v: Variant = VN_LOWER_TO_UPPER.get(ch, ch)
			var up_ch: String = str(up_v)
			var base_ch := up_ch
			var mod := 0
			var tone := 0
			var dec_v: Variant = VN_DECOMP.get(up_ch, null)
			if dec_v is Array:
				var dec := dec_v as Array
				base_ch = str(dec[0])
				mod = int(dec[1])
				tone = int(dec[2])

			var rows_v: Variant = FONT_5X7.get(base_ch, null)
			if rows_v is Array:
				var rows := rows_v as Array
				for r in range(7):
					var bits: int = int(rows[r])
					if bits == 0:
						continue
					for c in range(5):
						if (bits & (1 << (4 - c))) != 0:
							_put_block(img, cx + c * sc, y0 + r * sc, sc, col)

			var tone_y := y0 - 2 * sc
			if mod == 1: # Đ bar
				for bi in range(4):
					_put_block(img, cx + (bi - 1) * sc, y0 + 3 * sc, sc, col)
			elif mod == 2: # circumflex ^
				_put_block(img, cx + 1 * sc, y0 - 1 * sc, sc, col)
				_put_block(img, cx + 2 * sc, y0 - 2 * sc, sc, col)
				_put_block(img, cx + 3 * sc, y0 - 1 * sc, sc, col)
				tone_y = y0 - 3 * sc
			elif mod == 3: # breve
				_put_block(img, cx + 1 * sc, y0 - 2 * sc, sc, col)
				_put_block(img, cx + 2 * sc, y0 - 1 * sc, sc, col)
				_put_block(img, cx + 3 * sc, y0 - 2 * sc, sc, col)
				tone_y = y0 - 3 * sc
			elif mod == 4: # horn
				_put_block(img, cx + 5 * sc, y0, sc, col)
				_put_block(img, cx + 5 * sc, y0 + sc, sc, col)

			if tone == 1: # acute
				_put_block(img, cx + 3 * sc, tone_y, sc, col)
				_put_block(img, cx + 4 * sc, tone_y - sc, sc, col)
			elif tone == 2: # grave
				_put_block(img, cx + 1 * sc, tone_y - sc, sc, col)
				_put_block(img, cx + 2 * sc, tone_y, sc, col)
			elif tone == 3: # hook
				_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
				_put_block(img, cx + 3 * sc, tone_y - sc, sc, col)
				_put_block(img, cx + 2 * sc, tone_y, sc, col)
			elif tone == 4: # tilde
				_put_block(img, cx + 1 * sc, tone_y, sc, col)
				_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
				_put_block(img, cx + 3 * sc, tone_y, sc, col)
			elif tone == 5: # dot below
				_put_block(img, cx + 2 * sc, y0 + 8 * sc, sc, col)

			cx += adv


	static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
		var dx := absi(x1 - x0)
		var sx := 1 if x0 < x1 else -1
		var dy := -absi(y1 - y0)
		var sy := 1 if y0 < y1 else -1
		var err := dx + dy
		var cx := x0
		var cy := y0
		while true:
			_put_px(img, cx, cy, col)
			if cx == x1 and cy == y1:
				break
			var e2 := 2 * err
			if e2 >= dy:
				err += dy
				cx += sx
			if e2 <= dx:
				err += dx
				cy += sy


	static func _draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
		img.fill_rect(Rect2i(x, y, w, 1), col)
		img.fill_rect(Rect2i(x, y + h - 1, w, 1), col)
		img.fill_rect(Rect2i(x, y, 1, h), col)
		img.fill_rect(Rect2i(x + w - 1, y, 1, h), col)


	static func _draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
		var x := r
		var y := 0
		var err := 1 - x
		while x >= y:
			_put_px(img, cx + x, cy + y, col)
			_put_px(img, cx + y, cy + x, col)
			_put_px(img, cx - y, cy + x, col)
			_put_px(img, cx - x, cy + y, col)
			_put_px(img, cx - x, cy - y, col)
			_put_px(img, cx - y, cy - x, col)
			_put_px(img, cx + y, cy - x, col)
			_put_px(img, cx + x, cy - y, col)
			y += 1
			if err < 0:
				err += 2 * y + 1
			else:
				x -= 1
				err += 2 * (y - x) + 1


	static func _draw_filled_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
		var r2 := r * r
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy <= r2:
					_put_px(img, cx + dx, cy + dy, col)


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
