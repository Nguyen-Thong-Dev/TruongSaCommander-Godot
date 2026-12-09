extends RefCounted
class_name C295ModelBuilder

## V6.2.2 Wave 3 - Procedural Airbus C-295M (8901) & C-295 AEW&C (8904) Builder (Metal iOS 60 FPS)
## Coordinate Contract (matches CASA-212 & EC-225):
## - Nose = -Z, Tail = +Z, Port wing = -X, Starboard wing = +X, Up = +Y.
## - Landing gear tires rest cleanly at local Y = 0.0.
## - Full-scale 1.0x geometry: wingspan 25.8m (X in [-12.9..+12.9]), length 24.4m (Z in [-12.2..+12.2]),
##   T-tail height 8.70m. At default scale_factor = 0.88: wingspan 22.7m, length 21.5m, tail height 7.66m
##   (AEW&C Rotodome top = 7.53m at 1.0x -> 6.63m at 0.88x, clearing Stand 2 Alert Shelter 11.9m crown).
##
## Strict Metal iOS 60 FPS Guardrails:
## - Strictly 7 visible daytime 3D Draw Calls per aircraft (6 DC in flight when GearRoot retracts):
##     1) AirframeMesh (1 DC: lofted fuselage, high wings, winglets, PW127G nacelles, T-tail,
##        VPAF tactical blue-grey/silver-grey livery, Vietnam Air Force roundels, crisp 8901/8904 numbers,
##        cockpit interior + 2 static seated VPAF pilots + portholes, plus variant cargo bay or rotodome pylons/SATCOM/ESM pods)
##     2) CockpitGlassMesh (1 DC: semi-transparent nose & side cockpit glazing stations 4->6, statically cached)
##     3) PropLeftMesh (1 DC: 6-blade swept scimitar composite prop + spinner + yellow safety tips)
##     4) PropRightMesh (1 DC: 6-blade swept scimitar composite prop + spinner + yellow safety tips)
##     5) GearMesh (1 DC on ground, 0 DC in flight: twin nose + twin-tandem main gear tires at Y = 0.0)
##     6) RearRampMesh (transport_8901) OR RotodomeMesh (aewc_8904) (1 DC animated pivot)
##     7) AviationLightsMesh (1 DC: port red, starboard green, white strobes, red beacons via 4x1 palette)
##   + LandingBeamCone (hidden daytime = 0 DC daytime / +1 DC night/storm, additive shader, 0 SpotLight).
## - cast_shadow = SHADOW_CASTING_SETTING_OFF on ALL meshes; 0 dynamic lights; 0 external .glb files.
## - Static cached ArrayMesh / Material resources per variant_id (RefCounted only, cleaned in clear_caches() -> 0 ObjectDB leaks).

const VARIANT_TRANSPORT := "transport_8901"
const VARIANT_AEWC := "aewc_8904"

const RING_SEGS: int = 24
const PROP_LEFT_POS := Vector3(-3.85, 3.60, -4.72)
const PROP_RIGHT_POS := Vector3(3.85, 3.60, -4.72)
const REAR_RAMP_HINGE_POS := Vector3(0.0, 1.42, 4.10)
const ROTODOME_PIVOT_POS := Vector3(0.0, 6.95, 0.60)

# Unobstructed observer camera offsets clear of airframe in both root (0.88x) & parent (1.0x) frames
const COCKPIT_CAM_LOCAL := Vector3(0.0, 3.48, -10.35)
const TAIL_CAM_LOCAL := Vector3(0.0, 10.60, 25.50)

# Static RefCounted caches (zero GPU readback, cleaned in clear_caches() -> 0 ObjectDB leaks)
static var _variant_mesh_cache: Dictionary = {}  # variant_id -> {airframe, gear, lights, animated}
static var _cached_prop_mesh: ArrayMesh = null
static var _cached_cockpit_glass_mesh: ArrayMesh = null
static var _cached_airframe_mat: StandardMaterial3D = null
static var _cached_cockpit_glass_mat: StandardMaterial3D = null
static var _cached_prop_mat: StandardMaterial3D = null
static var _cached_gear_mat: StandardMaterial3D = null
static var _cached_nav_palette_tex: ImageTexture = null
static var _cached_beam_mesh: CylinderMesh = null
static var _cached_beam_mat: ShaderMaterial = null


static func clear_caches() -> void:
	_variant_mesh_cache.clear()
	_cached_prop_mesh = null
	_cached_cockpit_glass_mesh = null
	_cached_airframe_mat = null
	_cached_cockpit_glass_mat = null
	_cached_prop_mat = null
	_cached_gear_mat = null
	_cached_nav_palette_tex = null
	_cached_beam_mesh = null
	_cached_beam_mat = null


# ==============================================================================
# PUBLIC API
# ==============================================================================

static func build_c295(
	parent: Node3D,
	variant_id: String = "transport_8901",
	scale_factor: float = 0.88
) -> Dictionary:
	var vid := _normalize_variant_id(variant_id)
	var sf := clampf(scale_factor, 0.1, 4.0)
	var meshes := _get_or_build_variant_meshes(vid)
	var prop_mesh := _get_or_build_prop_mesh()

	var root := Node3D.new()
	root.name = "C295_%s" % vid
	root.scale = Vector3.ONE * sf
	root.set_meta("no_batch", true)
	if parent != null:
		parent.add_child(root)

	# 1. Main Airframe + Cockpit Interior + 2 Static VPAF Pilots (1 DC)
	var airframe_mi := MeshInstance3D.new()
	airframe_mi.name = "AirframeMesh"
	airframe_mi.mesh = meshes["airframe"] as ArrayMesh
	airframe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	airframe_mi.visibility_range_end = 3600.0
	airframe_mi.visibility_range_end_margin = 220.0
	airframe_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	airframe_mi.set_meta("no_batch", true)
	root.add_child(airframe_mi)

	# 2. Semi-Transparent Nose & Side Cockpit Glazing (stations 4->6, +1 DC per aircraft, statically cached)
	var cockpit_glass_mi := MeshInstance3D.new()
	cockpit_glass_mi.name = "CockpitGlassMesh"
	cockpit_glass_mi.mesh = _cached_cockpit_glass_mesh
	cockpit_glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cockpit_glass_mi.visibility_range_end = 780.0
	cockpit_glass_mi.visibility_range_end_margin = 60.0
	cockpit_glass_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	cockpit_glass_mi.set_meta("no_batch", true)
	root.add_child(cockpit_glass_mi)

	# 2. Port 6-Blade Scimitar Propeller (1 DC)
	var prop_left := Node3D.new()
	prop_left.name = "PropLeft"
	prop_left.position = PROP_LEFT_POS
	prop_left.set_meta("no_batch", true)
	root.add_child(prop_left)

	var prop_left_mi := MeshInstance3D.new()
	prop_left_mi.name = "PropLeftMesh"
	prop_left_mi.mesh = prop_mesh
	prop_left_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop_left_mi.visibility_range_end = 3200.0
	prop_left_mi.visibility_range_end_margin = 180.0
	prop_left_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	prop_left.add_child(prop_left_mi)

	# 3. Starboard 6-Blade Scimitar Propeller (1 DC)
	var prop_right := Node3D.new()
	prop_right.name = "PropRight"
	prop_right.position = PROP_RIGHT_POS
	prop_right.set_meta("no_batch", true)
	root.add_child(prop_right)

	var prop_right_mi := MeshInstance3D.new()
	prop_right_mi.name = "PropRightMesh"
	prop_right_mi.mesh = prop_mesh
	prop_right_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop_right_mi.visibility_range_end = 3200.0
	prop_right_mi.visibility_range_end_margin = 180.0
	prop_right_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	prop_right.add_child(prop_right_mi)

	# 4. Retractable Landing Gear (1 DC on ground, hidden in flight -> 0 DC airborne)
	var gear_root := Node3D.new()
	gear_root.name = "GearRoot"
	gear_root.set_meta("no_batch", true)
	root.add_child(gear_root)

	var gear_mi := MeshInstance3D.new()
	gear_mi.name = "GearMesh"
	gear_mi.mesh = meshes["gear"] as ArrayMesh
	gear_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gear_mi.visibility_range_end = 520.0
	gear_mi.visibility_range_end_margin = 45.0
	gear_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	gear_root.add_child(gear_mi)

	# 5. Variant-Specific Animated Assembly (1 DC)
	var rear_ramp_pivot: Node3D = null
	var rotodome_pivot: Node3D = null
	if vid == VARIANT_TRANSPORT:
		rear_ramp_pivot = Node3D.new()
		rear_ramp_pivot.name = "RearRampPivot"
		rear_ramp_pivot.position = REAR_RAMP_HINGE_POS
		rear_ramp_pivot.set_meta("no_batch", true)
		root.add_child(rear_ramp_pivot)

		var ramp_mi := MeshInstance3D.new()
		ramp_mi.name = "RearRampMesh"
		ramp_mi.mesh = meshes["animated"] as ArrayMesh
		ramp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ramp_mi.visibility_range_end = 3600.0
		ramp_mi.visibility_range_end_margin = 220.0
		ramp_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		rear_ramp_pivot.add_child(ramp_mi)
	else:
		rotodome_pivot = Node3D.new()
		rotodome_pivot.name = "RotodomePivot"
		rotodome_pivot.position = ROTODOME_PIVOT_POS
		rotodome_pivot.set_meta("no_batch", true)
		root.add_child(rotodome_pivot)

		var dome_mi := MeshInstance3D.new()
		dome_mi.name = "RotodomeMesh"
		dome_mi.mesh = meshes["animated"] as ArrayMesh
		dome_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dome_mi.visibility_range_end = 3600.0
		dome_mi.visibility_range_end_margin = 220.0
		dome_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		rotodome_pivot.add_child(dome_mi)

	# 6. Consolidated Aviation Nav Lights, Strobes & Anti-Collision Beacons (1 DC)
	var strobe_mat := _create_nav_strobe_mat()

	var lights_mi := MeshInstance3D.new()
	lights_mi.name = "AviationLightsMesh"
	lights_mi.mesh = meshes["lights"] as ArrayMesh
	lights_mi.material_override = strobe_mat
	lights_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights_mi.visibility_range_end = 960.0
	lights_mi.visibility_range_end_margin = 80.0
	lights_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(lights_mi)

	# Additive Volumetric Landing/Taxi Beam Cone (hidden daytime = 0 DC daytime, +1 DC night/storm; 0 SpotLight!)
	var landing_beam := MeshInstance3D.new()
	landing_beam.name = "LandingBeamCone"
	landing_beam.mesh = _get_or_build_beam_mesh()
	landing_beam.position = Vector3(0.0, 1.05, -28.0)
	landing_beam.rotation.x = PI * 0.5 + 0.06
	landing_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	landing_beam.visible = false
	root.add_child(landing_beam)

	var dc_count := _count_visible_draw_calls(root)

	return {
		"root": root,
		"prop_left": prop_left,
		"prop_right": prop_right,
		"gear_root": gear_root,
		"strobe_mat": strobe_mat,
		"landing_beam": landing_beam,
		"rear_ramp_pivot": rear_ramp_pivot,
		"rotodome_pivot": rotodome_pivot,
		"cockpit_cam_local": COCKPIT_CAM_LOCAL,
		"tail_cam_local": TAIL_CAM_LOCAL,
		"draw_call_count": dc_count,
	}


static func _normalize_variant_id(variant_id: String) -> String:
	if variant_id == VARIANT_AEWC:
		return VARIANT_AEWC
	return VARIANT_TRANSPORT


static func _count_visible_draw_calls(root: Node3D) -> int:
	var total := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				total += mi.mesh.get_surface_count()
		for child in n.get_children():
			stack.push_back(child)
	return total


# ==============================================================================
# MATERIALS & TINY 4x1 EMISSIVE NAV PALETTE TEXTURE (16 BYTES VRAM)
# ==============================================================================

static func _get_airframe_mat() -> StandardMaterial3D:
	if _cached_airframe_mat != null:
		return _cached_airframe_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.78
	m.metallic = 0.14
	m.metallic_specular = 0.20
	_cached_airframe_mat = m
	return m


static func _get_cockpit_glass_mat() -> StandardMaterial3D:
	if _cached_cockpit_glass_mat != null:
		return _cached_cockpit_glass_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = false
	m.albedo_color = Color(0.18, 0.34, 0.44, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.10
	m.metallic = 0.14
	m.metallic_specular = 0.50
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 1
	_cached_cockpit_glass_mat = m
	return m


static func _get_prop_mat() -> StandardMaterial3D:
	if _cached_prop_mat != null:
		return _cached_prop_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.72
	m.metallic = 0.18
	m.metallic_specular = 0.22
	_cached_prop_mat = m
	return m


static func _get_gear_mat() -> StandardMaterial3D:
	if _cached_gear_mat != null:
		return _cached_gear_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.80
	m.metallic = 0.16
	m.metallic_specular = 0.20
	_cached_gear_mat = m
	return m


static func _get_nav_palette_tex() -> ImageTexture:
	if _cached_nav_palette_tex != null:
		return _cached_nav_palette_tex
	var img := Image.create(4, 1, false, Image.FORMAT_RGBA8)
	# Texel 0: White Strobe | Texel 1: Port Red | Texel 2: Starboard Green | Texel 3: Red Beacon
	img.set_pixel(0, 0, Color(1.0, 0.98, 0.92, 1.0))
	img.set_pixel(1, 0, Color(1.0, 0.12, 0.08, 1.0))
	img.set_pixel(2, 0, Color(0.10, 0.96, 0.28, 1.0))
	img.set_pixel(3, 0, Color(1.0, 0.15, 0.06, 1.0))
	_cached_nav_palette_tex = ImageTexture.create_from_image(img)
	return _cached_nav_palette_tex


static func _create_nav_strobe_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.35
	m.metallic = 0.0
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = _get_nav_palette_tex()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.emission_energy_multiplier = 2.8
	return m


static func _get_or_build_beam_mesh() -> CylinderMesh:
	if _cached_beam_mesh != null:
		return _cached_beam_mesh
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.8) * smoothstep(0.0, 0.1, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = vec3(1.0, 0.96, 0.82);
	ALPHA = 0.24 * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	_cached_beam_mat = beam_mat

	var cone := CylinderMesh.new()
	cone.top_radius = 0.22
	cone.bottom_radius = 3.8
	cone.height = 38.0
	cone.radial_segments = 12
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = beam_mat
	_cached_beam_mesh = cone
	return cone


# ==============================================================================
# VARIANT PALETTE & STATIC MESH BUILDER CACHE
# ==============================================================================

static func _get_palette() -> Dictionary:
	return {
		"upper": Color(0.54, 0.60, 0.65),       # VPAF tactical blue-grey upper livery
		"upper_shade": Color(0.47, 0.53, 0.58), # Subtle panel contrast shade
		"belly": Color(0.76, 0.78, 0.80),       # Silver-grey belly
		"radome": Color(0.16, 0.18, 0.21),      # Matte dark charcoal nose radome & de-ice boots
		"antiglare": Color(0.13, 0.14, 0.16),   # Flat black anti-glare nose deck
		"glass": Color(0.11, 0.18, 0.26),       # Deep tinted aviation cockpit windshield
		"glass_hi": Color(0.22, 0.34, 0.45),    # Subtle upper windshield sky glint
		"mullion": Color(0.17, 0.19, 0.22),     # Windshield & door framing
		"stencil": Color(0.11, 0.14, 0.18),     # Crisp dark tactical tail/fuselage numbers
		"metal": Color(0.60, 0.64, 0.68),       # Bare brushed alloy / gear strut
		"chrome": Color(0.80, 0.83, 0.86),      # Oleo piston chrome
		"exhaust": Color(0.27, 0.25, 0.24),     # Burnt titanium turboprop exhaust stubs
		"tire": Color(0.13, 0.14, 0.15),        # Matte aviation rubber tires
		"cargo_deck": Color(0.28, 0.31, 0.34),  # Non-slip ribbed aluminum cargo deck
		"cargo_wall": Color(0.40, 0.44, 0.46),  # Cargo hold inner wall liner
		"crate_olive": Color(0.32, 0.38, 0.25), # Military relief supply crate
		"crate_tan": Color(0.66, 0.58, 0.42),   # Wooden/composite logistics pallet box
		"med_white": Color(0.90, 0.91, 0.92),   # Humanitarian medical supply crate
		"vn_red": Color(0.84, 0.13, 0.12),      # Vietnam Air Force roundel & fin flash red
		"vn_gold": Color(0.95, 0.80, 0.12),     # Vietnam Air Force gold star & trim
		"radome_white": Color(0.84, 0.86, 0.88),# EL/W-2090 radar-transparent white-grey band
		"dome_band": Color(0.22, 0.26, 0.32),   # EL/W-2090 phased-array aperture stripe
		"walkway": Color(0.30, 0.34, 0.38),     # Non-slip dorsal & wing walkway strips
	}


static func _get_or_build_variant_meshes(vid: String) -> Dictionary:
	if _variant_mesh_cache.has(vid):
		return _variant_mesh_cache[vid] as Dictionary

	var pal := _get_palette()
	var is_aewc := (vid == VARIANT_AEWC)
	var tail_num := "8904" if is_aewc else "8901"

	var st_air := SurfaceTool.new()
	st_air.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_glass: SurfaceTool = null
	if _cached_cockpit_glass_mesh == null:
		st_glass = SurfaceTool.new()
		st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_fuselage_and_cockpit(st_air, st_glass, pal, is_aewc)
	_build_cockpit_interior_and_pilots(st_air, pal)
	_build_sponsons_and_wingbox(st_air, pal)
	_build_high_wings_and_winglets(st_air, pal, is_aewc)
	_build_pw127g_nacelles(st_air, pal)
	_build_t_tail(st_air, pal)
	_build_doors_windows_and_antennas(st_air, pal, is_aewc)
	if is_aewc:
		_build_aewc_pylons_and_sensors(st_air, pal)
	else:
		_build_transport_cargo_bay(st_air, pal)
	_build_vpaf_roundels_and_numbers(st_air, pal, tail_num)

	var airframe_mesh := st_air.commit()
	if airframe_mesh != null and airframe_mesh.get_surface_count() > 0:
		airframe_mesh.surface_set_material(0, _get_airframe_mat())

	if st_glass != null:
		var glass_mesh := st_glass.commit()
		if glass_mesh != null and glass_mesh.get_surface_count() > 0:
			glass_mesh.surface_set_material(0, _get_cockpit_glass_mat())
		_cached_cockpit_glass_mesh = glass_mesh

	# Landing gear cached mesh (resting cleanly at Y = 0.0)
	var st_gear := SurfaceTool.new()
	st_gear.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_landing_gear(st_gear, pal)
	var gear_mesh := st_gear.commit()
	if gear_mesh != null and gear_mesh.get_surface_count() > 0:
		gear_mesh.surface_set_material(0, _get_gear_mat())

	# Variant animated mesh (Rear loading ramp OR EL/W-2090 Rotodome)
	var st_anim := SurfaceTool.new()
	st_anim.begin(Mesh.PRIMITIVE_TRIANGLES)
	if is_aewc:
		_build_elw2090_rotodome(st_anim, pal)
	else:
		_build_rear_loading_ramp(st_anim, pal)
	var anim_mesh := st_anim.commit()
	if anim_mesh != null and anim_mesh.get_surface_count() > 0:
		anim_mesh.surface_set_material(0, _get_airframe_mat())

	# Consolidated Aviation Nav / Strobe / Beacon Lights Mesh (1 DC)
	var st_lights := SurfaceTool.new()
	st_lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_aviation_lights(st_lights)
	var lights_mesh := st_lights.commit()

	var entry := {
		"airframe": airframe_mesh,
		"gear": gear_mesh,
		"animated": anim_mesh,
		"lights": lights_mesh,
	}
	_variant_mesh_cache[vid] = entry
	return entry


# ==============================================================================
# 1. 21-STATION LOFTED PRESSURIZED FUSELAGE + 6-PANE AIRBUS C-295 COCKPIT
# ==============================================================================

static func _get_fuselage_stations() -> Array[Array]:
	# [z, y_bot, y_top, half_w, superellipse_power]
	return [
		[-12.12, 2.28, 2.42, 0.14, 2.0],  # 0: Nose radome tip ring
		[-11.80, 2.04, 2.66, 0.46, 2.0],  # 1: Radome nose curve
		[-11.20, 1.80, 2.86, 0.78, 2.1],  # 2: Radome bulkhead seam
		[-10.40, 1.62, 3.04, 1.02, 2.2],  # 3: Forward nose & anti-glare deck
		[ -9.55, 1.50, 3.16, 1.18, 2.3],  # 4: Cockpit windshield lower sill
		[ -8.75, 1.45, 3.82, 1.30, 2.5],  # 5: Stepped cockpit windshield header
		[ -7.80, 1.43, 4.24, 1.36, 2.5],  # 6: Cockpit roof & side window aft
		[ -6.80, 1.42, 4.36, 1.38, 2.5],  # 7: Forward pressurized cabin
		[ -5.20, 1.42, 4.38, 1.38, 2.5],  # 8: Forward cabin / crew door
		[ -3.20, 1.42, 4.38, 1.38, 2.5],  # 9: Prop plane zone
		[ -1.20, 1.42, 4.44, 1.38, 2.5],  # 10: Wingbox forward
		[  0.80, 1.42, 4.44, 1.38, 2.5],  # 11: Wingbox aft / rotodome pylons
		[  2.60, 1.42, 4.38, 1.38, 2.5],  # 12: Aft main cabin
		[  4.10, 1.42, 4.34, 1.35, 2.5],  # 13: Rear ramp hinge sill
		[  5.40, 1.74, 4.28, 1.24, 2.4],  # 14: Upswept beaver tail mid-fwd
		[  6.70, 2.06, 4.20, 1.06, 2.3],  # 15: Upswept beaver tail mid-aft
		[  8.00, 2.38, 4.10, 0.86, 2.2],  # 16: Ramp aft closure sill
		[  9.20, 2.74, 4.00, 0.64, 2.1],  # 17: Aft tailcone under fin
		[ 10.40, 3.06, 3.90, 0.44, 2.0],  # 18: Tailcone aft
		[ 11.45, 3.30, 3.78, 0.26, 2.0],  # 19: Tailcone tip ring
		[ 12.05, 3.44, 3.66, 0.12, 2.0],  # 20: Tail strobe cone
	]


static func _build_fuselage_and_cockpit(st: SurfaceTool, st_glass: SurfaceTool, pal: Dictionary, is_aewc: bool) -> void:
	var stations := _get_fuselage_stations()
	var n_st := stations.size()
	var rings: Array[Array] = []
	var ring_centers: Array[Vector3] = []

	for si in range(n_st):
		var sd: Array = stations[si]
		var z: float = float(sd[0])
		var yb: float = float(sd[1])
		var yt: float = float(sd[2])
		var hw: float = float(sd[3])
		var pwr: float = float(sd[4])
		var ym := (yb + yt) * 0.5
		var hh := (yt - yb) * 0.5
		var exp_s := 2.0 / pwr
		var pts: Array[Vector3] = []
		for k in range(RING_SEGS):
			var th := (float(k) / float(RING_SEGS)) * TAU
			var sx := sin(th)
			var cy := cos(th)
			var px := signf(sx) * pow(absf(sx), exp_s) * hw
			var py := ym + signf(cy) * pow(absf(cy), exp_s) * hh
			pts.append(Vector3(px, py, z))
		rings.append(pts)
		ring_centers.append(Vector3(0.0, ym, z))

	# Smooth outward vertex normals across 21x24 loft grid
	var normals: Array[Array] = []
	for si in range(n_st):
		var n_row: Array[Vector3] = []
		var ring: Array = rings[si]
		var ctr: Vector3 = ring_centers[si]
		for k in range(RING_SEGS):
			var kp := (k - 1 + RING_SEGS) % RING_SEGS
			var kn := (k + 1) % RING_SEGS
			var t_ring := (ring[kn] as Vector3) - (ring[kp] as Vector3)
			var p_prev: Vector3 = rings[maxi(si - 1, 0)][k]
			var p_next: Vector3 = rings[mini(si + 1, n_st - 1)][k]
			var t_long := p_next - p_prev
			var nrm := t_long.cross(t_ring)
			var radial := (ring[k] as Vector3) - ctr
			if nrm.length_squared() < 1e-8:
				nrm = radial
			if nrm.dot(radial) < 0.0:
				nrm = -nrm
			n_row.append(nrm.normalized() if nrm.length_squared() > 1e-8 else Vector3.UP)
		normals.append(n_row)

	var c_radome: Color = pal["radome"]
	var c_upper: Color = pal["upper"]
	var c_belly: Color = pal["belly"]
	var c_mullion: Color = pal["mullion"]

	for si in range(n_st - 1):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var nr0: Array = normals[si]
		var nr1: Array = normals[si + 1]
		var seg_ctr := ((ring_centers[si] as Vector3) + (ring_centers[si + 1] as Vector3)) * 0.5

		for k in range(RING_SEGS):
			# Leave lower aft cargo bay recessed open on C-295M transport (stations 13->16, bottom arc k=9..14)
			if not is_aewc and si >= 13 and si <= 15 and k >= 9 and k <= 14:
				continue

			var kn := (k + 1) % RING_SEGS
			var p00: Vector3 = r0[k]
			var p01: Vector3 = r0[kn]
			var p11: Vector3 = r1[kn]
			var p10: Vector3 = r1[k]
			var n00: Vector3 = nr0[k]
			var n01: Vector3 = nr0[kn]
			var n11: Vector3 = nr1[kn]
			var n10: Vector3 = nr1[k]

			var mid := (p00 + p01 + p11 + p10) * 0.25
			var out_hint := (mid - seg_ctr).normalized()

			# Route nose & side cockpit windshield faces (stations 4->6) into CockpitGlassMesh (+1 DC)!
			var is_cockpit_glass := (
				(si == 4 and (k <= 5 or k >= 18))
				or (si == 5 and ((k >= 3 and k <= 5) or (k >= 18 and k <= 20)))
			)
			if is_cockpit_glass:
				if st_glass != null:
					_st_quad_smooth_outward(st_glass, p00, n00, p01, n01, p11, n11, p10, n10, Color.WHITE, out_hint)
			else:
				var col := _sample_fuselage_color(si, k, mid, pal)
				_st_quad_smooth_outward(st, p00, n00, p01, n01, p11, n11, p10, n10, col, out_hint)
				# Add inward dark charcoal cockpit lining on stations 4->6 so transparent glazing sees zero backface holes!
				if si == 4 or si == 5:
					var inset := 0.045
					var ip00 := p00 - n00 * inset
					var ip01 := p01 - n01 * inset
					var ip11 := p11 - n11 * inset
					var ip10 := p10 - n10 * inset
					_st_quad_smooth_outward(st, ip00, -n00, ip10, -n10, ip11, -n11, ip01, -n01, c_mullion, -out_hint)

	# Close rounded weather radar nose cone tip
	var nose_tip := Vector3(0.0, 2.35, -12.20)
	var r_nose: Array = rings[0]
	for k in range(RING_SEGS):
		var kn := (k + 1) % RING_SEGS
		_st_tri_outward(st, nose_tip, r_nose[k], r_nose[kn], c_radome, Vector3(0.0, 0.0, -1.0))

	# Close aft tailcone tip
	var tail_tip := Vector3(0.0, 3.55, 12.18)
	var r_tail: Array = rings[n_st - 1]
	for k in range(RING_SEGS):
		var kn := (k + 1) % RING_SEGS
		var tcol := c_upper if (k <= 6 or k >= 18) else c_belly
		_st_tri_outward(st, tail_tip, r_tail[kn], r_tail[k], tcol, Vector3(0.0, 0.0, 1.0))

	# Sculpted 6-pane cockpit windshield mullions, brow frame, side frames & twin wiper arms
	var ws_pillars: Array[int] = [0, 2, 4, 6, 18, 20, 22]
	for pk: int in ws_pillars:
		var pa: Vector3 = rings[4][pk]
		var pb: Vector3 = rings[5][pk]
		var thick := 0.055 if pk == 0 else 0.050
		_st_beam(st, pa, pb, thick, thick, c_mullion)
	# Windshield lower sill (station 4) & upper header arch (station 5)
	for fk: int in [18, 19, 20, 21, 22, 23, 0, 1, 2, 3, 4, 5]:
		var fkn := (fk + 1) % RING_SEGS
		_st_beam(st, rings[4][fk], rings[4][fkn], 0.052, 0.052, c_mullion)
		_st_beam(st, rings[5][fk], rings[5][fkn], 0.052, 0.052, c_mullion)
	# Side cockpit sliding window aft frames (station 5 -> 6, k = 3..6 and 18..21)
	for side_k: int in [3, 6, 18, 21]:
		_st_beam(st, rings[5][side_k], rings[6][side_k], 0.048, 0.048, c_mullion)
	for bk: int in [3, 4, 5, 18, 19, 20]:
		var bkn := (bk + 1) % RING_SEGS
		_st_beam(st, rings[6][bk], rings[6][bkn], 0.048, 0.048, c_mullion)
	# Twin cockpit windshield wiper arms resting cleanly on lower sill
	for sx: float in [-1.0, 1.0]:
		_st_beam(
			st,
			Vector3(sx * 0.14, 3.16, -9.58),
			Vector3(sx * 0.56, 3.32, -9.40),
			0.025,
			0.025,
			c_mullion
		)


# ==============================================================================
# 1B. COCKPIT INTERIOR, INSTRUMENT PANEL, 2 SEATS & 2 STATIC VPAF PILOTS (+0 DC)
#     Pilots centered at z = -8.65, x = +-0.52, y = 3.25 (strictly behind COCKPIT_CAM_LOCAL z = -10.35!)
# ==============================================================================

static func _build_cockpit_interior_and_pilots(st: SurfaceTool, pal: Dictionary) -> void:
	var c_int := Color(0.17, 0.20, 0.24)
	var c_dark: Color = pal["antiglare"]
	var c_seat := Color(0.22, 0.26, 0.31)
	var c_metal: Color = pal["metal"]
	var c_mfd_cyan := Color(0.20, 0.68, 0.78)
	var c_mfd_green := Color(0.22, 0.74, 0.38)

	# Cockpit floor deck (Y = 2.46, Z = -9.35..-7.82) & aft bulkhead sealing flight deck at Z = -7.84
	_st_box(st, Vector3(0.0, 2.42, -8.58), Vector3(2.22, 0.08, 1.54), c_int)
	_st_box(st, Vector3(0.0, 3.00, -7.84), Vector3(2.14, 1.12, 0.12), c_int)
	_st_box(st, Vector3(0.0, 3.76, -7.84), Vector3(1.66, 0.48, 0.12), c_int)

	# Forward instrument panel, angled glare shield, 4 glass-cockpit MFDs & center throttle pedestal
	_st_box(st, Vector3(0.0, 2.74, -9.24), Vector3(1.74, 0.56, 0.42), c_dark)
	_st_box(st, Vector3(0.0, 3.04, -9.20), Vector3(1.56, 0.06, 0.44), c_int, Vector3(0.10, 0.0, 0.0))
	var mfd_xs: Array[float] = [-0.62, -0.24, 0.24, 0.62]
	for mi in range(mfd_xs.size()):
		var col := c_mfd_cyan if (mi == 0 or mi == 3) else c_mfd_green
		_st_box(st, Vector3(mfd_xs[mi], 2.86, -9.02), Vector3(0.24, 0.18, 0.02), col, Vector3(-0.18, 0.0, 0.0))
	# Center avionics & twin PW127G throttle quadrant pedestal
	_st_box(st, Vector3(0.0, 2.72, -8.78), Vector3(0.30, 0.50, 0.76), c_dark)
	for tx: float in [-0.055, 0.055]:
		_st_cyl(st, Vector3(tx, 3.02, -8.90), 0.015, 0.015, 0.16, c_metal, 6, Vector3(0.24, 0.0, 0.0))
		_st_box(st, Vector3(tx, 3.10, -8.88), Vector3(0.045, 0.032, 0.045), c_dark)

	# 2 Pilot Seats, Twin Control Yokes & 2 Seated VPAF Pilots (x = +-0.52, y = 3.25, z = -8.65)
	for sx: float in [-1.0, 1.0]:
		var px := sx * 0.52
		# Seat pedestal, cushioned seat pan, backrest & headrest
		_st_box(st, Vector3(px, 2.62, -8.68), Vector3(0.40, 0.30, 0.42), c_dark)
		_st_box(st, Vector3(px, 2.80, -8.70), Vector3(0.44, 0.10, 0.46), c_seat)
		_st_box(st, Vector3(px, 3.18, -8.44), Vector3(0.42, 0.68, 0.10), c_seat, Vector3(-0.12, 0.0, 0.0))
		_st_box(st, Vector3(px, 3.55, -8.38), Vector3(0.24, 0.18, 0.09), c_dark, Vector3(-0.08, 0.0, 0.0))
		# Control yoke column & twin horn grips
		_st_cyl(st, Vector3(px, 2.76, -9.00), 0.022, 0.020, 0.60, c_metal, 6, Vector3(-0.14, 0.0, 0.0))
		_st_box(st, Vector3(px, 3.06, -8.97), Vector3(0.30, 0.045, 0.045), c_dark)
		_st_box(st, Vector3(px - 0.13, 3.12, -8.97), Vector3(0.040, 0.13, 0.045), c_dark)
		_st_box(st, Vector3(px + 0.13, 3.12, -8.97), Vector3(0.040, 0.13, 0.045), c_dark)
		# Seated VPAF Pilot merged into AirframeMesh (+0 DC, strictly behind COCKPIT_CAM_LOCAL z = -10.35)
		_st_add_seated_pilot(st, Vector3(px, 3.25, -8.65), sx)


## Minimalist procedural seated VPAF C-295 pilot (24 vertex-colored boxes, +0 DC).
## Centered around pilot_mid = ( +-0.52, 3.25, -8.65 ) with helmet top Y=3.64 < roof Y=3.78.
static func _st_add_seated_pilot(st: SurfaceTool, pilot_mid: Vector3, side_sign: float) -> void:
	var c_suit  := Color(0.24, 0.32, 0.23)  # Olive-green VPAF military flight suit
	var c_vest  := Color(0.15, 0.18, 0.22)  # Flight harness straps
	var c_board := Color(0.11, 0.17, 0.26)  # Shoulder boards
	var c_gold  := Color(0.95, 0.80, 0.18)  # Gold rank stripes
	var c_helm  := Color(0.92, 0.94, 0.96)  # White aviation flight helmet
	var c_visor := Color(0.08, 0.11, 0.16)  # Dark smoked visor
	var c_dark  := Color(0.13, 0.14, 0.16)  # Flight gloves, boots & boom mic

	var px := pilot_mid.x
	var sy := pilot_mid.y - 0.45  # Seat pan reference Y = 2.80
	var sz := pilot_mid.z         # Z = -8.65

	# 1. Pelvis, thighs, lower legs & flight boots resting on cockpit floor Y=2.46 (7 boxes)
	_st_box(st, Vector3(px, sy + 0.10, sz - 0.04), Vector3(0.34, 0.12, 0.28), c_suit)
	for lx: float in [-0.10, 0.10]:
		_st_box(st, Vector3(px + lx, sy + 0.11, sz - 0.23), Vector3(0.12, 0.11, 0.32), c_suit)
		_st_box(st, Vector3(px + lx, sy - 0.07, sz - 0.41), Vector3(0.10, 0.26, 0.10), c_suit, Vector3(0.22, 0.0, 0.0))
		_st_box(st, Vector3(px + lx, sy - 0.21, sz - 0.47), Vector3(0.10, 0.07, 0.15), c_dark)

	# 2. Reclined torso, harness straps, shoulder boards & gold rank stripes (7 boxes)
	_st_box(st, Vector3(px, sy + 0.35, sz + 0.02), Vector3(0.35, 0.40, 0.20), c_suit, Vector3(-0.10, 0.0, 0.0))
	for sx_h: float in [-0.10, 0.10]:
		_st_box(st, Vector3(px + sx_h, sy + 0.37, sz - 0.08), Vector3(0.052, 0.32, 0.026), c_vest, Vector3(-0.10, 0.0, 0.0))
	for sx_s: float in [-0.125, 0.125]:
		_st_box(st, Vector3(px + sx_s, sy + 0.555, sz + 0.03), Vector3(0.105, 0.022, 0.054), c_board, Vector3(-0.08, 0.0, 0.0))
		_st_box(st, Vector3(px + sx_s, sy + 0.568, sz + 0.03), Vector3(0.082, 0.011, 0.020), c_gold, Vector3(-0.08, 0.0, 0.0))

	# 3. Arms reaching forward onto twin yoke grips & throttle levers + dark flight gloves (6 boxes)
	var out_sh := Vector3(px + side_sign * 0.18, sy + 0.47, sz + 0.01)
	var out_el := Vector3(px + side_sign * 0.20, sy + 0.30, sz - 0.16)
	var out_hd := Vector3(px + side_sign * 0.13, sy + 0.32, sz - 0.32)
	_st_beam(st, out_sh, out_el, 0.084, 0.084, c_suit)
	_st_beam(st, out_el, out_hd, 0.070, 0.070, c_suit)
	_st_box(st, out_hd, Vector3(0.064, 0.062, 0.076), c_dark)

	var in_sh := Vector3(px - side_sign * 0.18, sy + 0.47, sz + 0.01)
	var in_el := Vector3(px - side_sign * 0.19, sy + 0.30, sz - 0.16)
	var in_hd := Vector3(px - side_sign * 0.13, sy + 0.32, sz - 0.32)
	_st_beam(st, in_sh, in_el, 0.084, 0.084, c_suit)
	_st_beam(st, in_el, in_hd, 0.070, 0.070, c_suit)
	_st_box(st, in_hd, Vector3(0.064, 0.062, 0.076), c_dark)

	# 4. Crisp white aviation helmet, crown dome, dark smoked visor & mic guard (4 boxes -> 24 total)
	_st_box(st, Vector3(px, sy + 0.71, sz - 0.01), Vector3(0.20, 0.19, 0.21), c_helm)
	_st_box(st, Vector3(px, sy + 0.815, sz - 0.01), Vector3(0.15, 0.040, 0.16), c_helm)
	_st_box(st, Vector3(px, sy + 0.72, sz - 0.105), Vector3(0.18, 0.090, 0.062), c_visor)
	_st_box(st, Vector3(px, sy + 0.635, sz - 0.105), Vector3(0.072, 0.052, 0.060), c_dark)


static func _sample_fuselage_color(si: int, k: int, mid: Vector3, pal: Dictionary) -> Color:
	# Weather radar dark charcoal nose radome (stations 0..1)
	if si <= 1:
		return pal["radome"] as Color
	# Flat black anti-glare panel directly ahead of cockpit windshield (stations 2..3 top)
	if (si == 2 or si == 3) and (k <= 2 or k >= 21):
		return pal["antiglare"] as Color
	# Stepped 6-pane cockpit windshield (station 4->5, upper arc k in 0..5 and 18..23)
	if si == 4 and (k <= 5 or k >= 18):
		if k <= 1 or k >= 22:
			return pal["glass_hi"] as Color
		return pal["glass"] as Color
	# Cockpit side sliding windows (station 5->6, k in 3..5 and 18..20)
	if si == 5 and ((k >= 3 and k <= 5) or (k >= 18 and k <= 20)):
		return pal["glass"] as Color
	# Non-slip dark dorsal maintenance walkway strip along cabin crown (stations 8..12)
	if si >= 8 and si <= 12 and (k == 0 or k == 23):
		return pal["walkway"] as Color
	# Two-tone VPAF tactical livery split: blue-grey upper / crisp silver-grey belly
	var split_y := 2.48
	if si >= 14:
		split_y = lerpf(2.48, 3.50, clampf((mid.z - 4.10) / 8.0, 0.0, 1.0))
	if mid.y < split_y:
		return pal["belly"] as Color
	return pal["upper"] as Color


# ==============================================================================
# 2. MAIN LANDING GEAR CHEEK SPONSONS & DORSAL WINGBOX FAIRING
# ==============================================================================

static func _build_sponsons_and_wingbox(st: SurfaceTool, pal: Dictionary) -> void:
	var c_upper: Color = pal["upper"]
	var c_belly: Color = pal["belly"]
	var c_dark: Color = pal["radome"]
	var c_shade: Color = pal["upper_shade"]

	# Port & Starboard aerodynamic main landing gear cheek sponsons (iconic C-295 bulges!)
	# Local loft in Y-Z around X = side * 1.62m
	var sp_defs: Array[Array] = [
		[-2.35, 1.56, 1.80, 0.08],
		[-1.80, 1.38, 2.08, 0.34],
		[-0.95, 1.32, 2.28, 0.52],
		[ 0.10, 1.30, 2.34, 0.56],
		[ 1.45, 1.30, 2.34, 0.56],
		[ 2.55, 1.36, 2.24, 0.48],
		[ 3.35, 1.50, 2.04, 0.28],
		[ 3.90, 1.66, 1.86, 0.08],
	]
	for side: float in [-1.0, 1.0]:
		var cx := side * 1.54
		_build_offset_loft_two_tone(st, sp_defs, cx, 12, c_upper, c_belly, 1.82)
		# Dark recessed wheel well bay underside + sponson ventilation louvre
		_st_box(st, Vector3(side * 1.72, 1.30, 0.75), Vector3(0.42, 0.06, 2.15), c_dark)
		_st_box(st, Vector3(side * 2.08, 1.88, -0.55), Vector3(0.05, 0.16, 0.42), c_dark)

	# Streamlined dorsal wingbox-to-fuselage aerodynamic fairing canoe
	var wb_defs: Array[Array] = [
		[-4.10, 4.24, 4.38, 0.24],
		[-3.15, 4.18, 4.58, 0.92],
		[-2.10, 4.12, 4.68, 1.32],
		[ 0.90, 4.12, 4.68, 1.32],
		[ 2.25, 4.18, 4.56, 0.88],
		[ 3.45, 4.24, 4.38, 0.24],
	]
	_build_offset_loft_two_tone(st, wb_defs, 0.0, 14, c_upper, c_shade, 4.32)


# ==============================================================================
# 3. HIGH-MOUNTED STRAIGHT/TAPERED WINGS, FLAP FAIRINGS & C-295W WINGLETS
# ==============================================================================

static func _build_high_wings_and_winglets(st: SurfaceTool, pal: Dictionary, is_aewc: bool) -> void:
	var c_top: Color = pal["upper"]
	var c_bot: Color = pal["belly"]
	var c_le: Color = pal["radome"]
	var c_shade: Color = pal["upper_shade"]
	var c_walk: Color = pal["walkway"]

	# Half-wing airfoil stations: [abs_x, y_mid, z_le, z_te, half_thick]
	# Total span = 25.80m (X in [-12.90..+12.90] including blended winglets!)
	var wing_st: Array[Array] = [
		[ 0.00, 4.18, -2.35, 0.95, 0.24],
		[ 1.40, 4.16, -2.35, 0.95, 0.23],
		[ 3.85, 4.14, -2.35, 0.95, 0.21],
		[ 5.10, 4.14, -2.35, 0.95, 0.19],
		[ 9.00, 4.18, -1.92, 0.58, 0.14],
		[12.55, 4.24, -1.45, 0.25, 0.09],
	]

	for side: float in [-1.0, 1.0]:
		for i in range(wing_st.size() - 1):
			var a: Array = wing_st[i]
			var b: Array = wing_st[i + 1]
			var xa := side * float(a[0])
			var xb := side * float(b[0])
			var le_col := c_le if i >= 1 else c_top
			_st_wing_airfoil_seg(
				st,
				xa, float(a[1]), float(a[2]), float(a[3]), float(a[4]),
				xb, float(b[1]), float(b[2]), float(b[3]), float(b[4]),
				c_top, c_bot, le_col
			)

		# Upturned C-295W Blended Winglet (reaches exact X = +-12.90m, Y = 5.42m!)
		_st_winglet_seg(
			st,
			side,
			12.55, 4.24, -1.45, 0.25, 0.085,
			12.76, 4.62, -1.24, 0.34, 0.068,
			c_top, c_bot, c_le
		)
		_st_winglet_seg(
			st,
			side,
			12.76, 4.62, -1.24, 0.34, 0.068,
			12.90, 5.42, -0.72, 0.44, 0.042,
			c_top, c_top, c_le
		)
		# Winglet tip cap
		_st_box(st, Vector3(side * 12.90, 5.43, -0.14), Vector3(0.08, 0.05, 1.12), c_top)

		# Underwing aerodynamic flap-track canoe fairings (4 per wing)
		var ftf_xs: Array[float] = [2.45, 5.35, 7.65, 9.95]
		for fi in range(ftf_xs.size()):
			var fx := side * ftf_xs[fi]
			var fz := lerpf(0.65, 0.22, float(fi) / 3.0)
			var fy := lerpf(3.96, 4.04, float(fi) / 3.0)
			_st_box(st, Vector3(fx, fy, fz), Vector3(0.18, 0.16, 1.15), c_shade)
			_st_cyl(st, Vector3(fx, fy, fz + 0.62), 0.01, 0.08, 0.34, c_shade, 6, Vector3(-PI * 0.5, 0.0, 0.0))

		# Non-slip wing-root maintenance walkway strips
		_st_box(st, Vector3(side * 2.50, 4.38, -0.65), Vector3(1.85, 0.016, 1.10), c_walk)

		# AEW&C Wingtip ESM / ELINT Sensor Pods (mounted cleanly at X = +-12.68m, within +-12.90m span!)
		if is_aewc:
			var px := side * 12.66
			_st_cyl(st, Vector3(px, 4.18, -0.62), 0.15, 0.15, 2.15, c_shade, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_st_sphere(st, Vector3(px, 4.18, -1.72), Vector3(0.15, 0.15, 0.34), c_le, 10, 6)
			_st_sphere(st, Vector3(px, 4.18,  0.48), Vector3(0.15, 0.15, 0.30), c_le, 10, 6)
			_st_box(st, Vector3(px, 4.18, -0.62), Vector3(0.32, 0.05, 0.85), c_le)


# ==============================================================================
# 4. TWIN PRATT & WHITNEY PW127G TURBOPROP NACELLES & EXHAUST STUBS
# ==============================================================================

static func _build_pw127g_nacelles(st: SurfaceTool, pal: Dictionary) -> void:
	var c_upper: Color = pal["upper"]
	var c_belly: Color = pal["belly"]
	var c_dark: Color = pal["radome"]
	var c_exh: Color = pal["exhaust"]
	var c_metal: Color = pal["metal"]

	var nac_defs: Array[Array] = [
		[-4.68, 3.30, 3.90, 0.32],  # Forward gearbox collar right behind spinner
		[-4.30, 3.04, 4.02, 0.52],  # Front cowling + intake lip
		[-3.45, 2.94, 4.14, 0.62],  # Max engine cowling depth
		[-2.10, 2.98, 4.22, 0.60],  # Under wing leading edge
		[-0.35, 3.12, 4.20, 0.54],  # Mid-wing nacelle fairing
		[ 0.90, 3.44, 4.16, 0.42],  # Aft wing trailing edge
		[ 1.65, 3.74, 4.10, 0.16],  # Tapered aft tailpipe fairing
	]

	for side: float in [-1.0, 1.0]:
		var nx := side * 3.85
		_build_offset_loft_two_tone(st, nac_defs, nx, 14, c_upper, c_belly, 3.56)

		# Distinctive PW127G chin oil-cooler & turbine air intake scoop (dark recessed aperture)
		_st_box(st, Vector3(nx, 3.10, -4.22), Vector3(0.46, 0.24, 0.62), c_upper)
		_st_box(st, Vector3(nx, 3.08, -4.52), Vector3(0.36, 0.16, 0.08), c_dark)

		# Engine cowling dark intake louvers & service seam band
		_st_box(st, Vector3(nx, 3.55, -3.05), Vector3(1.26, 0.04, 0.06), c_dark)

		# Twin metallic canted turboprop exhaust stub pipes (outboard & inboard aft cowling)
		for eside: float in [-1.0, 1.0]:
			var ex := nx + eside * 0.56
			_st_cyl(
				st,
				Vector3(ex, 3.44, -1.18),
				0.10,
				0.12,
				0.52,
				c_exh,
				8,
				Vector3(PI * 0.5 - 0.12, eside * 0.28, 0.0)
			)
			_st_cyl(
				st,
				Vector3(ex + eside * 0.05, 3.42, -0.96),
				0.08,
				0.08,
				0.06,
				c_dark,
				8,
				Vector3(PI * 0.5 - 0.12, eside * 0.28, 0.0)
			)

		# Propeller shaft collar ring
		_st_cyl(st, Vector3(nx, 3.60, -4.69), 0.24, 0.24, 0.10, c_metal, 12, Vector3(PI * 0.5, 0.0, 0.0))


# ==============================================================================
# 5. ICONIC T-TAIL VERTICAL FIN & HIGH SWEPT HORIZONTAL STABILIZER (H = 8.70m)
# ==============================================================================

static func _build_t_tail(st: SurfaceTool, pal: Dictionary) -> void:
	var c_upper: Color = pal["upper"]
	var c_belly: Color = pal["belly"]
	var c_le: Color = pal["radome"]
	var c_shade: Color = pal["upper_shade"]

	# Forward dorsal fin fillet smoothly ramping up from fuselage crown
	_st_fin_airfoil_seg(
		st,
		4.00, 5.75, 8.20, 0.26,
		4.65, 7.65, 11.45, 0.24,
		c_upper, c_le
	)
	# Main tall swept vertical stabilizer rising cleanly to Y = 8.68m
	_st_fin_airfoil_seg(
		st,
		4.65, 7.65, 11.45, 0.24,
		6.65, 8.80, 11.82, 0.19,
		c_upper, c_le
	)
	_st_fin_airfoil_seg(
		st,
		6.65, 8.80, 11.82, 0.19,
		8.66, 9.92, 12.16, 0.14,
		c_upper, c_le
	)

	# Rudder hinge trim seam & rudder tab strips
	for side: float in [-1.0, 1.0]:
		_st_beam(
			st,
			Vector3(side * 0.16, 4.45, 10.65),
			Vector3(side * 0.11, 8.38, 11.42),
			0.025,
			0.025,
			c_shade
		)

	# Aerodynamic T-tail top bullet fairing (crown at Y = 8.70m!)
	var bullet_defs: Array[Array] = [
		[ 9.45, 8.40, 8.58, 0.06],
		[ 9.95, 8.28, 8.68, 0.22],
		[11.30, 8.26, 8.70, 0.24],
		[12.18, 8.38, 8.64, 0.12],
	]
	_build_offset_loft_two_tone(st, bullet_defs, 0.0, 10, c_upper, c_shade, 8.45)

	# High-Mounted T-Tail Swept Horizontal Stabilizer (span = 9.20m, Y = 8.42m)
	for side: float in [-1.0, 1.0]:
		_st_wing_airfoil_seg(
			st,
			0.0, 8.44, 9.85, 12.02, 0.14,
			side * 4.60, 8.42, 10.72, 11.98, 0.07,
			c_upper, c_belly, c_le
		)
		# Horizontal stabilizer tip cap
		_st_box(st, Vector3(side * 4.60, 8.42, 11.35), Vector3(0.06, 0.12, 1.24), c_upper)


# ==============================================================================
# 6. DOORS, CABIN PORTHOLES, PITOT PROBES & ANTENNAS
# ==============================================================================

static func _build_doors_windows_and_antennas(st: SurfaceTool, pal: Dictionary, is_aewc: bool) -> void:
	var c_glass: Color = pal["glass"]
	var c_mullion: Color = pal["mullion"]
	var c_metal: Color = pal["metal"]
	var c_dark: Color = pal["radome"]
	var c_upper: Color = pal["upper"]
	var c_red: Color = pal["vn_red"]

	# 4 Oval Cabin Side Porthole Windows per side (zero overlap with crew door, numbers & roundel!)
	var win_zs: Array[float] = [-3.15, -1.95, -0.75, 0.45]
	for side: float in [-1.0, 1.0]:
		for wz: float in win_zs:
			var wy := 2.98
			var wx := side * (_fuselage_half_x_at_y(wy, 1.42, 4.38, 1.38, 2.5) + 0.012)
			_st_box(st, Vector3(wx, wy, wz), Vector3(0.025, 0.34, 0.28), c_mullion)
			_st_box(st, Vector3(wx + side * 0.008, wy, wz), Vector3(0.020, 0.26, 0.20), c_glass)

	# Forward Port Crew/Passenger Entry Door outline (Z = -6.25m, facing GSE Stairs at Stand 1!)
	var dx_p := -(_fuselage_half_x_at_y(2.55, 1.42, 4.38, 1.38, 2.5) + 0.014)
	_st_box(st, Vector3(dx_p, 2.55, -6.25), Vector3(0.022, 1.62, 0.86), c_mullion)
	_st_box(st, Vector3(dx_p - 0.005, 2.55, -6.25), Vector3(0.018, 1.52, 0.76), c_upper)
	_st_box(st, Vector3(dx_p - 0.010, 2.98, -6.25), Vector3(0.018, 0.28, 0.22), c_glass)
	# Emergency exit red stencil stripe around port & starboard aft jump doors (Z = +3.50m)
	for side: float in [-1.0, 1.0]:
		var jx := side * (_fuselage_half_x_at_y(2.55, 1.42, 4.38, 1.38, 2.5) + 0.012)
		_st_box(st, Vector3(jx, 2.55, 3.50), Vector3(0.020, 1.42, 0.76), c_mullion)
		_st_box(st, Vector3(jx + side * 0.005, 2.55, 3.50), Vector3(0.016, 1.32, 0.66), c_upper)
		_st_box(st, Vector3(jx + side * 0.009, 2.92, 3.50), Vector3(0.016, 0.24, 0.20), c_glass)
		_st_box(st, Vector3(jx + side * 0.010, 3.24, 3.50), Vector3(0.014, 0.05, 0.54), c_red)

	# Twin forward nose Pitot-Static probes + AoA vanes
	for side: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(side * 1.12, 2.52, -10.15), 0.016, 0.024, 0.36, c_metal, 6, Vector3(PI * 0.5, 0.0, 0.0))

	# Dorsal VHF/UHF blade antennas (kept clear of AEW&C SATCOM & Rotodome pylons!)
	var ant_zs: PackedFloat32Array = (
		PackedFloat32Array([-7.10, 4.65])
		if is_aewc
		else PackedFloat32Array([-6.90, -4.20, 4.55])
	)
	for az: float in ant_zs:
		_st_box(st, Vector3(0.0, 4.58, az), Vector3(0.05, 0.44, 0.24), c_dark, Vector3(-0.22, 0.0, 0.0))

	# Nose chin EO/IR FLIR turret pod (tactical maritime recon ball on C-295M)
	if not is_aewc:
		_st_cyl(st, Vector3(0.0, 1.46, -10.48), 0.16, 0.20, 0.20, c_dark, 10)
		_st_sphere(st, Vector3(0.0, 1.28, -10.48), Vector3(0.20, 0.20, 0.20), c_dark, 10, 6)
		_st_sphere(st, Vector3(0.0, 1.26, -10.65), Vector3(0.09, 0.08, 0.06), c_glass, 8, 4)


# ==============================================================================
# 7A. AEW&C 8904 DORSAL ROTODOME PYLONS, SATCOM RADOME & VENTRAL ESM CANOE
# ==============================================================================

static func _build_aewc_pylons_and_sensors(st: SurfaceTool, pal: Dictionary) -> void:
	var c_upper: Color = pal["upper"]
	var c_shade: Color = pal["upper_shade"]
	var c_radome_w: Color = pal["radome_white"]
	var c_dark: Color = pal["radome"]
	var c_metal: Color = pal["metal"]

	# Twin canted aerodynamic rotodome support pylons rising from dorsal spine to Y = 6.72m!
	for side: float in [-1.0, 1.0]:
		var p_root_x := side * 0.90
		var p_top_x := side * 0.58
		_st_slanted_pylon(
			st,
			p_root_x, 4.34, -0.35, 1.55, 0.15,
			p_top_x,  6.72, -0.10, 1.30, 0.11,
			c_upper, c_dark
		)
		# Aerodynamic pylon-to-fuselage root fillet
		_st_box(st, Vector3(p_root_x, 4.44, 0.60), Vector3(0.38, 0.26, 2.10), c_shade)

	# Central rotodome pedestal hub collar & slip-ring housing right below RotodomePivot (Y = 6.95m)
	_st_cyl(st, Vector3(0.0, 6.62, 0.60), 0.68, 0.58, 0.34, c_shade, 16)
	_st_cyl(st, Vector3(0.0, 6.84, 0.60), 0.52, 0.48, 0.14, c_metal, 14)

	# Forward dorsal SATCOM fairing dome (Z = -4.55m, Y = 4.40..5.02m)
	var sat_defs: Array[Array] = [
		[-6.05, 4.38, 4.48, 0.12],
		[-5.45, 4.38, 4.86, 0.42],
		[-4.55, 4.38, 5.02, 0.52],
		[-3.65, 4.38, 4.84, 0.40],
		[-3.05, 4.38, 4.48, 0.12],
	]
	_build_offset_loft_two_tone(st, sat_defs, 0.0, 12, c_radome_w, c_upper, 4.52)

	# Ventral Link-T / IFF / ESM canoe fairing & dual blade datalink antennas
	var vent_defs: Array[Array] = [
		[-3.20, 1.36, 1.44, 0.10],
		[-2.20, 1.12, 1.44, 0.38],
		[ 1.80, 1.12, 1.44, 0.38],
		[ 2.90, 1.34, 1.44, 0.12],
	]
	_build_offset_loft_two_tone(st, vent_defs, 0.0, 10, c_upper, c_radome_w, 1.24)
	_st_box(st, Vector3(0.0, 1.02, -0.45), Vector3(0.06, 0.34, 0.28), c_dark, Vector3(0.18, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 1.02,  1.15), Vector3(0.06, 0.34, 0.28), c_dark, Vector3(0.18, 0.0, 0.0))

	# Aft flank chaff/flare countermeasure dispenser pods
	for side: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side * 1.24, 2.38, 5.15), Vector3(0.18, 0.22, 0.86), c_dark)


# ==============================================================================
# 7B. TRANSPORT 8901 RECESSED AFT CARGO BAY & STRAPPED RELIEF CARGO CRATES
# ==============================================================================

static func _build_transport_cargo_bay(st: SurfaceTool, pal: Dictionary) -> void:
	var c_deck: Color = pal["cargo_deck"]
	var c_wall: Color = pal["cargo_wall"]
	var c_dark: Color = pal["radome"]
	var c_olive: Color = pal["crate_olive"]
	var c_tan: Color = pal["crate_tan"]
	var c_med: Color = pal["med_white"]
	var c_red: Color = pal["vn_red"]
	var c_gold: Color = pal["vn_gold"]

	# Flat interior non-slip cargo hold floor (Z = +1.80..+4.15, Y = 1.46m)
	_st_box(st, Vector3(0.0, 1.46, 2.98), Vector3(2.04, 0.08, 2.38), c_deck)
	# Longitudinal aluminum roller conveyor tracks on cargo floor
	for rx: float in [-0.66, -0.22, 0.22, 0.66]:
		_st_box(st, Vector3(rx, 1.51, 2.98), Vector3(0.08, 0.025, 2.28), c_dark)

	# Forward interior cargo bulkhead (seals cabin interior at Z = +1.80)
	_st_box(st, Vector3(0.0, 2.82, 1.80), Vector3(2.24, 2.68, 0.14), c_wall)
	# Aft sloped interior ceiling liner & port/starboard cargo bay sidewalls (Z = +1.80..+8.00)
	_st_box(st, Vector3(0.0, 3.88, 4.90), Vector3(1.88, 0.10, 6.10), c_wall, Vector3(-0.04, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		# Forward cargo bay inner walls (Z = +1.80..+4.15)
		_st_box(st, Vector3(side * 1.04, 2.72, 2.98), Vector3(0.10, 2.44, 2.38), c_wall)
		# Aft tapered inner cheek walls framing the open ramp bay (Z = +4.10..+8.00)
		_st_quad_outward(
			st,
			Vector3(side * 1.02, 1.46, 4.10),
			Vector3(side * 1.02, 3.86, 4.10),
			Vector3(side * 0.67, 3.80, 8.00),
			Vector3(side * 0.67, 2.40, 8.00),
			c_wall,
			Vector3(-side, 0.0, 0.0)
		)
	# Aft upper cargo door frame bulkhead at Z = +8.00
	_st_box(st, Vector3(0.0, 3.16, 8.02), Vector3(1.42, 1.48, 0.14), c_wall)

	# Overhead structural fuselage ribs visible inside open cargo bay
	for rz: float in [2.60, 3.45, 4.45, 5.55, 6.75]:
		_st_box(st, Vector3(0.0, 3.80, rz), Vector3(1.62, 0.08, 0.10), c_dark)

	# Strapped Truong Sa Military & Humanitarian Relief Cargo Pallets (clearly visible when ramp lowers!)
	# Pallet 1 (Port): Olive-drab logistics crate + yellow tie-down straps
	_st_box(st, Vector3(-0.46, 1.56, 3.12), Vector3(0.84, 0.10, 1.18), c_tan)
	_st_box(st, Vector3(-0.46, 2.02, 3.12), Vector3(0.76, 0.82, 1.08), c_olive)
	_st_box(st, Vector3(-0.46, 2.02, 3.36), Vector3(0.79, 0.85, 0.06), c_gold)
	_st_box(st, Vector3(-0.46, 2.02, 2.86), Vector3(0.79, 0.85, 0.06), c_gold)

	# Pallet 2 (Starboard): White MEDEVAC / humanitarian relief crate with crisp Red Cross emblem!
	_st_box(st, Vector3(0.46, 1.56, 3.22), Vector3(0.82, 0.10, 1.02), c_tan)
	_st_box(st, Vector3(0.46, 1.96, 3.22), Vector3(0.74, 0.70, 0.94), c_med)
	# Crisp Red Cross on aft-facing face (+Z) of medical crate
	_st_box(st, Vector3(0.46, 1.98, 3.70), Vector3(0.32, 0.10, 0.03), c_red)
	_st_box(st, Vector3(0.46, 1.98, 3.70), Vector3(0.10, 0.32, 0.03), c_red)
	# Strapped tie-down band
	_st_box(st, Vector3(0.46, 1.96, 3.00), Vector3(0.77, 0.73, 0.05), c_gold)


# ==============================================================================
# 8A. ANIMATED REAR LOADING RAMP (RearRampPivot at (0.0, 1.42, 4.10))
#     Closed (rotation.x = 0.0): flush with upswept belly (0,0,0) -> (0,+0.96,+3.90)
#     Open (+34 deg): lowers smoothly so ramp toe meets tarmac cleanly at Y = +0.035m!
# ==============================================================================

static func _build_rear_loading_ramp(st: SurfaceTool, pal: Dictionary) -> void:
	var c_belly: Color = pal["belly"]
	var c_deck: Color = pal["cargo_deck"]
	var c_dark: Color = pal["radome"]
	var c_gold: Color = pal["vn_gold"]
	var c_metal: Color = pal["metal"]

	var z0 := 0.0
	var z1 := 3.90
	var y0 := 0.0
	var y1 := 0.96
	var hw0 := 1.03
	var hw1 := 0.69
	var th := 0.14  # Ramp slab thickness

	# Ramp tangent normal (perpendicular to slope dy=0.96, dz=3.90)
	var up_n := Vector3(0.0, z1, -y1).normalized()
	var dn_n := -up_n

	var t_fl := Vector3(-hw0, y0, z0) + up_n * 0.03
	var t_fr := Vector3( hw0, y0, z0) + up_n * 0.03
	var t_br := Vector3( hw1, y1, z1) + up_n * 0.03
	var t_bl := Vector3(-hw1, y1, z1) + up_n * 0.03

	var b_fl := t_fl - up_n * th
	var b_fr := t_fr - up_n * th
	var b_br := t_br - up_n * th
	var b_bl := t_bl - up_n * th

	# Top interior non-slip cargo deck surface + bottom silver-grey exterior belly skin
	_st_quad_outward(st, t_fl, t_bl, t_br, t_fr, c_deck, up_n)
	_st_quad_outward(st, b_fl, b_fr, b_br, b_bl, c_belly, dn_n)
	# Side & end thickness walls
	_st_quad_outward(st, b_fl, b_bl, t_bl, t_fl, c_belly, Vector3.LEFT)
	_st_quad_outward(st, b_fr, t_fr, t_br, b_br, c_belly, Vector3.RIGHT)
	_st_quad_outward(st, b_bl, b_br, t_br, t_bl, c_dark, Vector3.BACK)
	_st_quad_outward(st, b_fl, t_fl, t_fr, b_fr, c_dark, Vector3.FORWARD)

	# Interior transverse anti-slip loading ribs & yellow safety edge stripes
	var slope_pitch := -atan2(y1, z1)
	for ri in range(8):
		var frac := lerpf(0.10, 0.90, float(ri) / 7.0)
		var ry := lerpf(y0, y1, frac)
		var rz := lerpf(z0, z1, frac)
		var rw := lerpf(hw0, hw1, frac) * 1.72
		var p_rib := Vector3(0.0, ry, rz) + up_n * 0.045
		_st_box(st, p_rib, Vector3(rw, 0.03, 0.09), c_dark, Vector3(slope_pitch, 0.0, 0.0))

	# Raised side curb rails + yellow safety hazard edge rails
	for side: float in [-1.0, 1.0]:
		var p_a := Vector3(side * (hw0 - 0.06), y0, z0 + 0.10) + up_n * 0.09
		var p_b := Vector3(side * (hw1 - 0.06), y1, z1 - 0.12) + up_n * 0.09
		_st_beam(st, p_a, p_b, 0.09, 0.11, c_gold)
		# Hydraulic ramp lowering stay arm
		_st_beam(st, Vector3(side * (hw0 - 0.04), y0 + 0.04, 0.45), Vector3(side * (hw1 - 0.04), y1 - 0.04, 2.35), 0.05, 0.05, c_metal)


# ==============================================================================
# 8B. ANIMATED EL/W-2090 360-DEGREE RADAR ROTODOME (RotodomePivot at (0, 6.95, 0.60))
#     Diameter = 5.30m (radius 2.65m), lenticular profile, top Y = 6.95 + 0.58 = 7.53m
# ==============================================================================

static func _build_elw2090_rotodome(st: SurfaceTool, pal: Dictionary) -> void:
	var c_radome_w: Color = pal["radome_white"]
	var c_upper: Color = pal["upper"]
	var c_band: Color = pal["dome_band"]
	var c_dark: Color = pal["radome"]
	var c_red: Color = pal["vn_red"]

	# Lenticular saucer profile rings: [radius, y_local] from bottom hub -> rim -> top center
	var prof: Array[Array] = [
		[0.00, -0.44],
		[0.62, -0.42],
		[1.45, -0.34],
		[2.22, -0.20],
		[2.62, -0.06],
		[2.65,  0.04],
		[2.56,  0.14],
		[2.16,  0.30],
		[1.42,  0.46],
		[0.65,  0.55],
		[0.00,  0.58],
	]
	const SEGS := 24
	var p_cnt := prof.size()
	for pi in range(p_cnt - 1):
		var r0: float = float(prof[pi][0])
		var y0: float = float(prof[pi][1])
		var r1: float = float(prof[pi + 1][0])
		var y1: float = float(prof[pi + 1][1])
		var is_rim := (pi == 4 or pi == 5)
		var is_upper := (pi >= 6)

		for s in range(SEGS):
			var a0 := (float(s) / float(SEGS)) * TAU
			var a1 := (float(s + 1) / float(SEGS)) * TAU
			var am := (a0 + a1) * 0.5
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var mid := (p00 + p01 + p11 + p10) * 0.25
			var hint := Vector3(cos(am), 0.35 if is_upper else -0.35, sin(am))
			if pi == 0:
				hint = Vector3.DOWN
			elif pi == p_cnt - 2:
				hint = Vector3.UP

			# Characteristic EL/W-2090 visual livery: white-grey dielectric radome + dark rim trim
			# + opposing twin phased-array aperture bands so 360-degree spin is unmistakably visible!
			var col := c_radome_w
			if is_rim:
				# Alternating tactical dark charcoal rim + 4 crimson safety hazard markers
				col = c_red if (s % 6 == 0) else c_dark
			else:
				var abs_x := absf(mid.x)
				var abs_z := absf(mid.z)
				if abs_x < 0.62 and abs_z > 0.55:
					col = c_band  # Bold longitudinal phased-array antenna aperture band!
				elif pi == 1 or pi == 2:
					col = c_upper

			if r0 < 0.001:
				_st_tri_outward(st, p00, p11, p10, col, hint)
			elif r1 < 0.001:
				_st_tri_outward(st, p10, p00, p01, col, hint)
			else:
				_st_quad_outward(st, p00, p01, p11, p10, col, hint)

	# Central dorsal IFF dome cap & alignment rib bar atop rotodome (makes spin ultra crisp!)
	_st_cyl(st, Vector3(0.0, 0.58, 0.0), 0.42, 0.32, 0.10, c_dark, 14)
	_st_box(st, Vector3(0.0, 0.56, 0.0), Vector3(0.18, 0.08, 3.60), c_band)


# ==============================================================================
# 9. RETRACTABLE LANDING GEAR (Nose Twin + Main Twin-Tandem Tires at Y = 0.0!)
# ==============================================================================

static func _build_landing_gear(st: SurfaceTool, pal: Dictionary) -> void:
	var c_tire: Color = pal["tire"]
	var c_metal: Color = pal["metal"]
	var c_chrome: Color = pal["chrome"]
	var c_upper: Color = pal["upper"]
	var c_belly: Color = pal["belly"]
	var c_dark: Color = pal["radome"]

	# --- A. NOSE TWIN-WHEEL LANDING GEAR (Z = -9.65m, bottom tangent Y = 0.000!) ---
	var nz := -9.65
	var n_rad := 0.34
	# Main vertical nose shock strut + chrome lower oleo piston + torque scissor link
	_st_cyl(st, Vector3(0.0, 1.24, nz), 0.085, 0.095, 0.86, c_metal, 10)
	_st_cyl(st, Vector3(0.0, 0.62, nz), 0.062, 0.062, 0.54, c_chrome, 10)
	_st_beam(st, Vector3(0.0, 1.46, nz + 0.58), Vector3(0.0, 0.82, nz + 0.05), 0.055, 0.055, c_metal)
	_st_box(st, Vector3(0.0, 0.34, nz), Vector3(0.56, 0.07, 0.09), c_metal)
	# Twin nose wheels (center Y = 0.34, radius = 0.34 -> tire bottom = 0.000!)
	for nsx: float in [-0.23, 0.23]:
		_st_cyl(st, Vector3(nsx, n_rad, nz), n_rad, n_rad, 0.15, c_tire, 14, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(nsx, n_rad, nz), 0.17, 0.17, 0.165, c_metal, 10, Vector3(0.0, 0.0, PI * 0.5))
	# Dual nose strut landing/taxi lamp housings
	_st_box(st, Vector3(0.0, 0.94, nz - 0.11), Vector3(0.28, 0.11, 0.10), c_dark)
	# Open twin nose gear bay doors flanking the bay
	for side: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side * 0.38, 1.32, nz + 0.25), Vector3(0.04, 0.36, 1.15), c_belly)

	# --- B. PORT & STARBOARD TWIN-TANDEM MAIN LANDING GEAR (bottom tangent Y = 0.000!) ---
	# Authentic C-295 tandem wheels recessed cleanly beneath the cheek sponsons!
	var m_rad := 0.52
	var m_zs: Array[float] = [0.15, 1.35]
	for side: float in [-1.0, 1.0]:
		var mx := side * 1.72
		for mz: float in m_zs:
			# Rubber tire + metallic wheel hub (center Y = 0.52, radius = 0.52 -> bottom = 0.000!)
			_st_cyl(st, Vector3(mx, m_rad, mz), m_rad, m_rad, 0.28, c_tire, 16, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl(st, Vector3(mx, m_rad, mz), 0.25, 0.25, 0.30, c_metal, 10, Vector3(0.0, 0.0, PI * 0.5))
			# Vertical oleo shock strut + chrome lower piston + inboard side brace
			_st_cyl(st, Vector3(mx, 1.18, mz), 0.09, 0.10, 0.68, c_metal, 10)
			_st_cyl(st, Vector3(mx, 0.72, mz), 0.068, 0.068, 0.42, c_chrome, 10)
			_st_beam(st, Vector3(mx - side * 0.38, 1.40, mz), Vector3(mx, 0.76, mz), 0.06, 0.06, c_metal)

		# Tandem bogie stabilizer linkage & open sponson main gear bay door
		_st_box(st, Vector3(mx - side * 0.18, 0.96, 0.75), Vector3(0.07, 0.08, 1.24), c_metal)
		_st_box(st, Vector3(side * 2.02, 1.10, 0.75), Vector3(0.045, 0.46, 2.05), c_upper)


# ==============================================================================
# 10. 6-BLADE SWEPT SCIMITAR COMPOSITE PROPELLER (HS-568F-5, radius = 1.94m)
# ==============================================================================

static func _get_or_build_prop_mesh() -> ArrayMesh:
	if _cached_prop_mesh != null:
		return _cached_prop_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_spinner := Color(0.76, 0.79, 0.82)
	var c_hub := Color(0.24, 0.27, 0.31)
	var c_blade := Color(0.14, 0.15, 0.17)
	var c_le := Color(0.58, 0.62, 0.66)
	var c_tip_y := Color(0.96, 0.80, 0.10)
	var c_tip_w := Color(0.93, 0.94, 0.95)

	# Streamlined pointed spinner cone extending forward along -Z
	var sp_rings: Array[Array] = [
		[ 0.12, 0.34],
		[-0.08, 0.32],
		[-0.32, 0.24],
		[-0.54, 0.12],
		[-0.68, 0.03],
	]
	const SP_SEGS := 14
	for i in range(sp_rings.size() - 1):
		var z0: float = float(sp_rings[i][0])
		var r0: float = float(sp_rings[i][1])
		var z1: float = float(sp_rings[i + 1][0])
		var r1: float = float(sp_rings[i + 1][1])
		var scol := c_hub if i == 0 else c_spinner
		for s in range(SP_SEGS):
			var a0 := (float(s) / float(SP_SEGS)) * TAU
			var a1 := (float(s + 1) / float(SP_SEGS)) * TAU
			var am := (a0 + a1) * 0.5
			var p00 := Vector3(cos(a0) * r0, sin(a0) * r0, z0)
			var p01 := Vector3(cos(a1) * r0, sin(a1) * r0, z0)
			var p11 := Vector3(cos(a1) * r1, sin(a1) * r1, z1)
			var p10 := Vector3(cos(a0) * r1, sin(a0) * r1, z1)
			_st_quad_outward(st, p00, p01, p11, p10, scol, Vector3(cos(am), sin(am), -0.35))
	# Close spinner nose tip & backplate
	var tip_p := Vector3(0.0, 0.0, -0.71)
	var back_p := Vector3(0.0, 0.0, 0.12)
	for s in range(SP_SEGS):
		var a0 := (float(s) / float(SP_SEGS)) * TAU
		var a1 := (float(s + 1) / float(SP_SEGS)) * TAU
		_st_tri_outward(
			st,
			tip_p,
			Vector3(cos(a0) * 0.03, sin(a0) * 0.03, -0.68),
			Vector3(cos(a1) * 0.03, sin(a1) * 0.03, -0.68),
			c_spinner,
			Vector3.FORWARD
		)
		_st_tri_outward(
			st,
			back_p,
			Vector3(cos(a1) * 0.34, sin(a1) * 0.34, 0.12),
			Vector3(cos(a0) * 0.34, sin(a0) * 0.34, 0.12),
			c_hub,
			Vector3.BACK
		)

	# 6 Curved Scimitar Composite Blades in local X-Y plane (radius = 1.94m, yellow-white-yellow tips!)
	const BLADE_COUNT := 6
	# Segment def: [r0, r1, chord0, chord1, sweep0, sweep1, pitch0, pitch1, col]
	var blade_segs: Array[Array] = [
		[0.26, 0.56, 0.16, 0.25, 0.00,  0.02, 0.58, 0.44, c_hub],
		[0.56, 1.24, 0.25, 0.27, 0.02,  0.06, 0.44, 0.30, c_blade],
		[1.24, 1.62, 0.27, 0.21, 0.06, -0.02, 0.30, 0.22, c_blade],
		[1.62, 1.74, 0.21, 0.18, -0.02, -0.06, 0.22, 0.19, c_tip_y],
		[1.74, 1.84, 0.18, 0.14, -0.06, -0.10, 0.19, 0.16, c_tip_w],
		[1.84, 1.94, 0.14, 0.08, -0.10, -0.15, 0.16, 0.14, c_tip_y],
	]

	for bi in range(BLADE_COUNT):
		var ang := (float(bi) / float(BLADE_COUNT)) * TAU
		var rot_z := Basis(Vector3.BACK, ang)
		for seg: Array in blade_segs:
			var r0: float = float(seg[0])
			var r1: float = float(seg[1])
			var hc0: float = float(seg[2]) * 0.5
			var hc1: float = float(seg[3]) * 0.5
			var sw0: float = float(seg[4])
			var sw1: float = float(seg[5])
			var pt0: float = float(seg[6])
			var pt1: float = float(seg[7])
			var bcol: Color = seg[8] as Color
			var th0 := 0.026 if r0 < 0.6 else 0.018
			var th1 := 0.016 if r1 < 1.6 else 0.010

			var a_le := rot_z * Vector3(sw0 + hc0 * cos(pt0), r0, -hc0 * sin(pt0))
			var a_te := rot_z * Vector3(sw0 - hc0 * cos(pt0), r0,  hc0 * sin(pt0))
			var a_ft := rot_z * Vector3(sw0, r0, -th0)
			var a_bk := rot_z * Vector3(sw0, r0,  th0)

			var b_le := rot_z * Vector3(sw1 + hc1 * cos(pt1), r1, -hc1 * sin(pt1))
			var b_te := rot_z * Vector3(sw1 - hc1 * cos(pt1), r1,  hc1 * sin(pt1))
			var b_ft := rot_z * Vector3(sw1, r1, -th1)
			var b_bk := rot_z * Vector3(sw1, r1,  th1)

			var le_c := c_le if bcol == c_blade else bcol
			_st_quad_outward(st, a_le, b_le, b_ft, a_ft, le_c, Vector3.FORWARD)
			_st_quad_outward(st, a_ft, b_ft, b_te, a_te, bcol, Vector3.FORWARD)
			_st_quad_outward(st, a_le, a_bk, b_bk, b_le, le_c, Vector3.BACK)
			_st_quad_outward(st, a_bk, a_te, b_te, b_bk, bcol, Vector3.BACK)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_prop_mat())
	_cached_prop_mesh = mesh
	return mesh


# ==============================================================================
# 11. VIETNAM PEOPLE'S AIR FORCE ROUNDELS, FIN FLASH & CRISP 8901 / 8904 NUMBERS
# ==============================================================================

static func _build_vpaf_roundels_and_numbers(st: SurfaceTool, pal: Dictionary, tail_num: String) -> void:
	var c_red: Color = pal["vn_red"]
	var c_gold: Color = pal["vn_gold"]
	var c_num: Color = pal["stencil"]

	# 1. Wing Upper & Lower Vietnam People's Air Force Roundels (Port & Starboard)
	for side: float in [-1.0, 1.0]:
		var wx := side * 8.40
		var wz := -0.72
		var wy_top := 4.342
		var wy_bot := 4.045
		_st_draw_vn_roundel(
			st,
			Vector3(wx, wy_top, wz),
			Vector3(1.0, 0.0, 0.0),
			Vector3(0.0, 0.0, -1.0),
			Vector3.UP,
			0.74,
			c_red,
			c_gold
		)
		_st_draw_vn_roundel(
			st,
			Vector3(wx, wy_bot, wz),
			Vector3(-1.0, 0.0, 0.0),
			Vector3(0.0, 0.0, -1.0),
			Vector3.DOWN,
			0.68,
			c_red,
			c_gold
		)

	# 2. Aft Fuselage Side Vietnam Air Force Roundels (Port & Starboard, zero overlap with portholes/doors!)
	for side: float in [-1.0, 1.0]:
		var ry := 2.94
		var rz := 1.95
		var rx := side * (_fuselage_half_x_at_y(ry, 1.42, 4.38, 1.38, 2.5) + 0.015)
		var axis_u := Vector3(0.0, 0.0, side)  # Starboard: -Z->+Z; Port: +Z->-Z
		_st_draw_vn_roundel(
			st,
			Vector3(rx, ry, rz),
			axis_u,
			Vector3.UP,
			Vector3(side, 0.0, 0.0),
			0.44,
			c_red,
			c_gold
		)

	# 3. Bold Crisp Procedural Fuselage Side Numbers ("8901" or "8904") on BOTH sides (clear of door & portholes!)
	for side: float in [-1.0, 1.0]:
		var fy := 2.96
		var fx := side * (_fuselage_half_x_at_y(fy, 1.42, 4.38, 1.38, 2.5) + 0.022)
		var axis_u := Vector3(0.0, 0.0, -side)  # Left->Right when viewed from outside on both Port (-X) & Starboard (+X)
		_st_draw_numeral_string(
			st,
			tail_num,
			Vector3(fx, fy, -4.75),
			axis_u,
			Vector3.UP,
			Vector3(side, 0.0, 0.0),
			0.56,
			0.32,
			0.09,
			c_num
		)

	# 4. Bold Crisp Procedural Vertical Tail Fin Numbers ("8901" or "8904") + Red-Gold Fin Flash!
	for side: float in [-1.0, 1.0]:
		var nrm := Vector3(side, 0.0, 0.0)
		var axis_u := Vector3(0.0, 0.0, -side)
		# Crisp red/gold Vietnam Air Force tactical fin flash high on vertical stabilizer
		var fl_y := 7.58
		var fl_x := side * (_fin_half_x_at_y(fl_y - 0.24) + 0.014)
		_st_quad_outward(
			st,
			Vector3(fl_x, fl_y - 0.22, 9.75),
			Vector3(fl_x, fl_y + 0.22, 9.75),
			Vector3(fl_x, fl_y + 0.22, 11.42),
			Vector3(fl_x, fl_y - 0.22, 11.42),
			c_red,
			nrm
		)
		_st_quad_outward(
			st,
			Vector3(fl_x + side * 0.004, fl_y - 0.065, 9.82),
			Vector3(fl_x + side * 0.004, fl_y + 0.065, 9.82),
			Vector3(fl_x + side * 0.004, fl_y + 0.065, 11.35),
			Vector3(fl_x + side * 0.004, fl_y - 0.065, 11.35),
			c_gold,
			nrm
		)
		# Large high-contrast tail fin number ("8901" / "8904") centered strictly inside vertical stabilizer chord
		var ty := 6.28
		var tx := side * (_fin_half_x_at_y(ty - 0.37) + 0.016)
		_st_draw_numeral_string(
			st,
			tail_num,
			Vector3(tx, ty, 10.48),
			axis_u,
			Vector3.UP,
			nrm,
			0.74,
			0.36,
			0.08,
			c_num
		)


static func _st_draw_vn_roundel(
	st: SurfaceTool,
	center: Vector3,
	axis_u: Vector3,
	axis_v: Vector3,
	nrm: Vector3,
	rad: float,
	c_red: Color,
	c_gold: Color
) -> void:
	# 1. Horizontal Vietnam Air Force side wing bars (red bar + golden center stripe)
	var b_off := center + nrm * 0.002
	var bar_in := rad * 0.70
	var bar_out := rad * 1.78
	var bar_hh := rad * 0.22
	var str_hh := rad * 0.075
	for dir: float in [-1.0, 1.0]:
		var u0 := axis_u * (dir * bar_in)
		var u1 := axis_u * (dir * bar_out)
		var p0 := b_off + u0 - axis_v * bar_hh
		var p1 := b_off + u0 + axis_v * bar_hh
		var p2 := b_off + u1 + axis_v * bar_hh
		var p3 := b_off + u1 - axis_v * bar_hh
		_st_quad_outward(st, p0, p1, p2, p3, c_red, nrm)

		var s_off := center + nrm * 0.004
		var q0 := s_off + u0 - axis_v * str_hh
		var q1 := s_off + u0 + axis_v * str_hh
		var q2 := s_off + u1 + axis_v * str_hh
		var q3 := s_off + u1 - axis_v * str_hh
		_st_quad_outward(st, q0, q1, q2, q3, c_gold, nrm)

	# 2. Crimson Red Roundel Disc (16-gon)
	var d_off := center + nrm * 0.006
	const DISC_SEGS := 16
	for i in range(DISC_SEGS):
		var a0 := (float(i) / float(DISC_SEGS)) * TAU
		var a1 := (float(i + 1) / float(DISC_SEGS)) * TAU
		var pa := d_off + axis_u * (cos(a0) * rad) + axis_v * (sin(a0) * rad)
		var pb := d_off + axis_u * (cos(a1) * rad) + axis_v * (sin(a1) * rad)
		_st_tri_outward(st, d_off, pa, pb, c_red, nrm)

	# 3. Crisp Narrow Gold Outer Ring (0.83R .. 0.94R)
	var r_off := center + nrm * 0.008
	var r_in := rad * 0.83
	var r_out := rad * 0.94
	for i in range(DISC_SEGS):
		var a0 := (float(i) / float(DISC_SEGS)) * TAU
		var a1 := (float(i + 1) / float(DISC_SEGS)) * TAU
		var i0 := r_off + axis_u * (cos(a0) * r_in) + axis_v * (sin(a0) * r_in)
		var i1 := r_off + axis_u * (cos(a1) * r_in) + axis_v * (sin(a1) * r_in)
		var o1 := r_off + axis_u * (cos(a1) * r_out) + axis_v * (sin(a1) * r_out)
		var o0 := r_off + axis_u * (cos(a0) * r_out) + axis_v * (sin(a0) * r_out)
		_st_quad_outward(st, i0, o0, o1, i1, c_gold, nrm)

	# 4. Bold 5-Pointed Gold Star (10 alternating outer/inner radial triangles)
	var star_off := center + nrm * 0.010
	var r_star_out := rad * 0.72
	var r_star_in := rad * 0.28
	var star_pts: Array[Vector3] = []
	for i in range(10):
		var ang := PI * 0.5 + (float(i) / 10.0) * TAU
		var sr := r_star_out if (i % 2 == 0) else r_star_in
		star_pts.append(star_off + axis_u * (cos(ang) * sr) + axis_v * (sin(ang) * sr))
	for i in range(10):
		var inext := (i + 1) % 10
		_st_tri_outward(st, star_off, star_pts[i], star_pts[inext], c_gold, nrm)


static func _st_draw_numeral_string(
	st: SurfaceTool,
	text: String,
	center: Vector3,
	axis_u: Vector3,
	axis_v: Vector3,
	nrm: Vector3,
	char_h: float,
	char_w: float,
	gap: float,
	col: Color
) -> void:
	var n := text.length()
	if n == 0:
		return
	var total_w := float(n) * char_w + float(n - 1) * gap
	var start_u := -total_w * 0.5
	for i in range(n):
		var ch := text.substr(i, 1)
		var cu := start_u + float(i) * (char_w + gap)
		var origin := center + axis_u * cu - axis_v * (char_h * 0.5)
		_st_draw_stencil_digit(st, ch, origin, axis_u, axis_v, nrm, char_w, char_h, col)


static func _st_draw_stencil_digit(
	st: SurfaceTool,
	ch: String,
	origin: Vector3,
	axis_u: Vector3,
	axis_v: Vector3,
	nrm: Vector3,
	w: float,
	h: float,
	col: Color
) -> void:
	# Normalized [u0, v0, u1, v1] aviation stencil bars in [0..1]x[0..1]
	var t := 0.20  # Horizontal thickness fraction
	var tv := 0.14 # Vertical bar thickness fraction
	var bars: Array[Array] = []
	match ch:
		"0":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0],
				[0.0, 0.0, 1.0, tv],
				[0.0, 0.0, t, 1.0],
				[1.0 - t, 0.0, 1.0, 1.0],
			]
		"1":
			bars = [
				[0.44, 0.0, 0.44 + t, 1.0],
				[0.18, 0.78, 0.44 + t, 0.92],
				[0.14, 0.0, 0.88, tv],
			]
		"4":
			bars = [
				[0.0, 0.40, t, 1.0],
				[0.0, 0.40, 1.0, 0.40 + tv],
				[0.72, 0.0, 0.72 + t, 1.0],
			]
		"8":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0],
				[0.0, 0.45, 1.0, 0.45 + tv],
				[0.0, 0.0, 1.0, tv],
				[0.0, 0.0, t, 1.0],
				[1.0 - t, 0.0, 1.0, 1.0],
			]
		"9":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0],
				[0.0, 0.45, 1.0, 0.45 + tv],
				[0.0, 0.0, 1.0, tv],
				[0.0, 0.45, t, 1.0],
				[1.0 - t, 0.0, 1.0, 1.0],
			]
		_:
			return

	for b: Array in bars:
		var u0: float = float(b[0]) * w
		var v0: float = float(b[1]) * h
		var u1: float = float(b[2]) * w
		var v1: float = float(b[3]) * h
		var p0 := origin + axis_u * u0 + axis_v * v0
		var p1 := origin + axis_u * u0 + axis_v * v1
		var p2 := origin + axis_u * u1 + axis_v * v1
		var p3 := origin + axis_u * u1 + axis_v * v0
		_st_quad_outward(st, p0, p1, p2, p3, col, nrm)


# ==============================================================================
# 12. CONSOLIDATED AVIATION NAV, STROBE & ANTI-COLLISION BEACON LIGHTS (1 DC)
# ==============================================================================

static func _build_aviation_lights(st: SurfaceTool) -> void:
	# UV.x selects exact 4x1 palette texel (EMISSION_OP_MULTIPLY, TEXTURE_FILTER_NEAREST):
	# 0.125 = White Strobe | 0.375 = Port Red | 0.625 = Starboard Green | 0.875 = Red Beacon
	var uv_strobe := Vector2(0.125, 0.5)
	var uv_red := Vector2(0.375, 0.5)
	var uv_green := Vector2(0.625, 0.5)
	var uv_beacon := Vector2(0.875, 0.5)

	var c_white := Color(1.0, 0.98, 0.92)
	var c_red := Color(1.0, 0.14, 0.10)
	var c_green := Color(0.12, 0.96, 0.28)
	var c_bcn := Color(1.0, 0.16, 0.08)

	# Port red (-X) & Starboard green (+X) wingtip navigation lights
	_st_sphere_uv(st, Vector3(-12.76, 4.30, -1.16), Vector3(0.15, 0.13, 0.18), c_red, uv_red, 8, 4)
	_st_sphere_uv(st, Vector3( 12.76, 4.30, -1.16), Vector3(0.15, 0.13, 0.18), c_green, uv_green, 8, 4)

	# Wingtip & Tail-fin White Anti-Collision Strobes
	_st_sphere_uv(st, Vector3(-12.82, 4.32, -0.32), Vector3(0.14, 0.12, 0.16), c_white, uv_strobe, 8, 4)
	_st_sphere_uv(st, Vector3( 12.82, 4.32, -0.32), Vector3(0.14, 0.12, 0.16), c_white, uv_strobe, 8, 4)
	_st_sphere_uv(st, Vector3(  0.00, 8.56, 12.24), Vector3(0.16, 0.16, 0.18), c_white, uv_strobe, 8, 4)

	# Ventral & Dorsal Red Anti-Collision Beacons (clear of AEW&C SATCOM & wingbox)
	_st_sphere_uv(st, Vector3(0.0, 1.38, -2.10), Vector3(0.15, 0.13, 0.18), c_bcn, uv_beacon, 8, 4)
	_st_sphere_uv(st, Vector3(0.0, 4.44, -6.30), Vector3(0.15, 0.13, 0.18), c_bcn, uv_beacon, 8, 4)


# ==============================================================================
# SURFACE TOOL GEOMETRY HELPERS (Guaranteed Outward Winding, Zero GPU Readback)
# ==============================================================================

static func _fuselage_half_x_at_y(y: float, y_bot: float, y_top: float, hw: float, pwr: float) -> float:
	var ym := (y_bot + y_top) * 0.5
	var hh := maxf((y_top - y_bot) * 0.5, 0.01)
	var yn := clampf(absf(y - ym) / hh, 0.0, 0.995)
	return hw * pow(maxf(1.0 - pow(yn, pwr), 0.0), 1.0 / pwr)


static func _fin_half_x_at_y(y: float) -> float:
	return lerpf(0.24, 0.14, clampf((y - 4.65) / 4.01, 0.0, 1.0))


static func _st_wing_airfoil_seg(
	st: SurfaceTool,
	x0: float, y0: float, z0_le: float, z0_te: float, ht0: float,
	x1: float, y1: float, z1_le: float, z1_te: float, ht1: float,
	c_top: Color, c_bot: Color, c_le: Color
) -> void:
	# 6-point sleek aerodynamic airfoil section (LE -> upper_crest -> upper_aft -> TE -> lower_aft -> lower_crest)
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var a0 := Vector3(x0, y0, z0_le)
	var a1 := Vector3(x0, y0 + ht0, z0_le + c0 * 0.28)
	var a2 := Vector3(x0, y0 + ht0 * 0.62, z0_le + c0 * 0.68)
	var a3 := Vector3(x0, y0, z0_te)
	var a4 := Vector3(x0, y0 - ht0 * 0.45, z0_le + c0 * 0.68)
	var a5 := Vector3(x0, y0 - ht0 * 0.72, z0_le + c0 * 0.28)

	var b0 := Vector3(x1, y1, z1_le)
	var b1 := Vector3(x1, y1 + ht1, z1_le + c1 * 0.28)
	var b2 := Vector3(x1, y1 + ht1 * 0.62, z1_le + c1 * 0.68)
	var b3 := Vector3(x1, y1, z1_te)
	var b4 := Vector3(x1, y1 - ht1 * 0.45, z1_le + c1 * 0.68)
	var b5 := Vector3(x1, y1 - ht1 * 0.72, z1_le + c1 * 0.28)

	_st_quad_outward(st, a0, a1, b1, b0, c_le,  Vector3(0.0,  0.65, -0.75))
	_st_quad_outward(st, a1, a2, b2, b1, c_top, Vector3.UP)
	_st_quad_outward(st, a2, a3, b3, b2, c_top, Vector3(0.0,  0.85,  0.52))
	_st_quad_outward(st, a0, b0, b5, a5, c_le,  Vector3(0.0, -0.65, -0.75))
	_st_quad_outward(st, a5, b5, b4, a4, c_bot, Vector3.DOWN)
	_st_quad_outward(st, a4, b4, b3, a3, c_bot, Vector3(0.0, -0.85,  0.52))


static func _st_winglet_seg(
	st: SurfaceTool,
	side: float,
	ax0: float, y0: float, z0_le: float, z0_te: float, ht0: float,
	ax1: float, y1: float, z1_le: float, z1_te: float, ht1: float,
	c_out: Color, c_in: Color, c_le: Color
) -> void:
	var x0 := side * ax0
	var x1 := side * ax1
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var a_le := Vector3(x0, y0, z0_le)
	var a_out := Vector3(x0 + side * ht0, y0, z0_le + c0 * 0.34)
	var a_in := Vector3(x0 - side * ht0, y0, z0_le + c0 * 0.34)
	var a_te := Vector3(x0, y0, z0_te)

	var b_le := Vector3(x1, y1, z1_le)
	var b_out := Vector3(x1 + side * ht1, y1, z1_le + c1 * 0.34)
	var b_in := Vector3(x1 - side * ht1, y1, z1_le + c1 * 0.34)
	var b_te := Vector3(x1, y1, z1_te)

	var out_n := Vector3(side, 0.0, 0.0)
	_st_quad_outward(st, a_le, b_le, b_out, a_out, c_le,  (out_n + Vector3.FORWARD).normalized())
	_st_quad_outward(st, a_out, b_out, b_te, a_te, c_out, out_n)
	_st_quad_outward(st, a_le, a_in, b_in, b_le, c_le,  (-out_n + Vector3.FORWARD).normalized())
	_st_quad_outward(st, a_in, a_te, b_te, b_in, c_in,  -out_n)


static func _st_fin_airfoil_seg(
	st: SurfaceTool,
	y0: float, z0_le: float, z0_te: float, ht0: float,
	y1: float, z1_le: float, z1_te: float, ht1: float,
	c_main: Color, c_le: Color
) -> void:
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var a_le := Vector3(0.0, y0, z0_le)
	var a_lp := Vector3(-ht0, y0, z0_le + c0 * 0.30)
	var a_la := Vector3(-ht0 * 0.70, y0, z0_le + c0 * 0.70)
	var a_te := Vector3(0.0, y0, z0_te)
	var a_ra := Vector3( ht0 * 0.70, y0, z0_le + c0 * 0.70)
	var a_rp := Vector3( ht0, y0, z0_le + c0 * 0.30)

	var b_le := Vector3(0.0, y1, z1_le)
	var b_lp := Vector3(-ht1, y1, z1_le + c1 * 0.30)
	var b_la := Vector3(-ht1 * 0.70, y1, z1_le + c1 * 0.70)
	var b_te := Vector3(0.0, y1, z1_te)
	var b_ra := Vector3( ht1 * 0.70, y1, z1_le + c1 * 0.70)
	var b_rp := Vector3( ht1, y1, z1_le + c1 * 0.30)

	# Port (-X) faces
	_st_quad_outward(st, a_le, b_le, b_lp, a_lp, c_le,   Vector3(-0.7, 0.0, -0.7))
	_st_quad_outward(st, a_lp, b_lp, b_la, a_la, c_main, Vector3.LEFT)
	_st_quad_outward(st, a_la, b_la, b_te, a_te, c_main, Vector3(-0.85, 0.0, 0.5))
	# Starboard (+X) faces
	_st_quad_outward(st, a_le, a_rp, b_rp, b_le, c_le,   Vector3(0.7, 0.0, -0.7))
	_st_quad_outward(st, a_rp, a_ra, b_ra, b_rp, c_main, Vector3.RIGHT)
	_st_quad_outward(st, a_ra, a_te, b_te, b_ra, c_main, Vector3(0.85, 0.0, 0.5))


static func _st_slanted_pylon(
	st: SurfaceTool,
	x0: float, y0: float, z0_le: float, z0_te: float, ht0: float,
	x1: float, y1: float, z1_le: float, z1_te: float, ht1: float,
	c_main: Color, c_le: Color
) -> void:
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var a_le := Vector3(x0, y0, z0_le)
	var a_l := Vector3(x0 - ht0, y0, z0_le + c0 * 0.36)
	var a_r := Vector3(x0 + ht0, y0, z0_le + c0 * 0.36)
	var a_te := Vector3(x0, y0, z0_te)

	var b_le := Vector3(x1, y1, z1_le)
	var b_l := Vector3(x1 - ht1, y1, z1_le + c1 * 0.36)
	var b_r := Vector3(x1 + ht1, y1, z1_le + c1 * 0.36)
	var b_te := Vector3(x1, y1, z1_te)

	_st_quad_outward(st, a_le, b_le, b_l, a_l, c_le,   Vector3(-0.7, 0.0, -0.7))
	_st_quad_outward(st, a_l, b_l, b_te, a_te, c_main, Vector3.LEFT)
	_st_quad_outward(st, a_le, a_r, b_r, b_le, c_le,   Vector3(0.7, 0.0, -0.7))
	_st_quad_outward(st, a_r, a_te, b_te, b_r, c_main, Vector3.RIGHT)


static func _build_offset_loft_two_tone(
	st: SurfaceTool,
	defs: Array[Array],
	center_x: float,
	segs: int,
	col_top: Color,
	col_bot: Color,
	split_y: float
) -> void:
	var rings: Array[Array] = []
	var ctrs: Array[Vector3] = []
	for i in range(defs.size()):
		var d: Array = defs[i]
		var z: float = float(d[0])
		var yb: float = float(d[1])
		var yt: float = float(d[2])
		var hw: float = float(d[3])
		var ym := (yb + yt) * 0.5
		var hh := (yt - yb) * 0.5
		var ring: Array[Vector3] = []
		for k in range(segs):
			var th := (float(k) / float(segs)) * TAU
			ring.append(Vector3(center_x + sin(th) * hw, ym + cos(th) * hh, z))
		rings.append(ring)
		ctrs.append(Vector3(center_x, ym, z))

	for i in range(defs.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var ctr := (ctrs[i] + ctrs[i + 1]) * 0.5
		for k in range(segs):
			var kn := (k + 1) % segs
			var p00: Vector3 = r0[k]
			var p01: Vector3 = r0[kn]
			var p11: Vector3 = r1[kn]
			var p10: Vector3 = r1[k]
			var mid := (p00 + p01 + p11 + p10) * 0.25
			var col := col_top if mid.y >= split_y else col_bot
			_st_quad_outward(st, p00, p01, p11, p10, col, mid - ctr)

	var cf: Vector3 = ctrs[0]
	var cb: Vector3 = ctrs[defs.size() - 1]
	for k in range(segs):
		var kn := (k + 1) % segs
		var col_f := col_top if cf.y >= split_y else col_bot
		var col_b := col_top if cb.y >= split_y else col_bot
		_st_tri_outward(st, cf, rings[0][k], rings[0][kn], col_f, Vector3.FORWARD)
		_st_tri_outward(st, cb, rings[defs.size() - 1][kn], rings[defs.size() - 1][k], col_b, Vector3.BACK)


static func _st_tri_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, hint: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(hint) < 0.0
	var nrm := (-n if flip else n).normalized()
	st.set_color(col); st.set_normal(nrm); st.add_vertex(a)
	if flip:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(c)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(b)
	else:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(b)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(c)


static func _st_quad_outward(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, hint: Vector3) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = (p3 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(hint) < 0.0
	var nrm := (-n if flip else n).normalized()
	if flip:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p3)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p1)
	else:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p1)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p3)


static func _st_quad_smooth_outward(
	st: SurfaceTool,
	p0: Vector3, n0: Vector3,
	p1: Vector3, n1: Vector3,
	p2: Vector3, n2: Vector3,
	p3: Vector3, n3: Vector3,
	col: Color,
	hint: Vector3
) -> void:
	var fn := (p2 - p0).cross(p1 - p0)
	if fn.length_squared() < 1e-10:
		fn = (p3 - p0).cross(p2 - p0)
	var flip := fn.dot(hint) < 0.0
	if flip:
		st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
		st.set_color(col); st.set_normal(n3); st.add_vertex(p3)
		st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
		st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
		st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
		st.set_color(col); st.set_normal(n1); st.add_vertex(p1)
	else:
		st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(p1)
		st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
		st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
		st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
		st.set_color(col); st.set_normal(n3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_box_xform(st, Transform3D(Basis.from_euler(rot_euler), center), size, col)


static func _st_box_xform(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v: Array[Vector3] = [
		xf * Vector3(-hx, -hy,  hz),
		xf * Vector3(-hx,  hy,  hz),
		xf * Vector3( hx,  hy,  hz),
		xf * Vector3( hx, -hy,  hz),
		xf * Vector3(-hx, -hy, -hz),
		xf * Vector3(-hx,  hy, -hz),
		xf * Vector3( hx,  hy, -hz),
		xf * Vector3( hx, -hy, -hz),
	]
	_st_quad_outward(st, v[0], v[1], v[2], v[3], col, xf.basis * Vector3.BACK)
	_st_quad_outward(st, v[7], v[6], v[5], v[4], col, xf.basis * Vector3.FORWARD)
	_st_quad_outward(st, v[3], v[2], v[6], v[7], col, xf.basis * Vector3.RIGHT)
	_st_quad_outward(st, v[4], v[5], v[1], v[0], col, xf.basis * Vector3.LEFT)
	_st_quad_outward(st, v[1], v[5], v[6], v[2], col, xf.basis * Vector3.UP)
	_st_quad_outward(st, v[4], v[0], v[3], v[7], col, xf.basis * Vector3.DOWN)


static func _st_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := center + b * Vector3(0.0, y0, 0.0)
	var c_top := center + b * Vector3(0.0, y1, 0.0)
	var n_bot := (b * Vector3.DOWN).normalized()
	var n_top := (b * Vector3.UP).normalized()

	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var am := (a0 + a1) * 0.5
		var p_b0 := center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1 := center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0 := center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1 := center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		var side_hint := b * Vector3(cos(am), 0.0, sin(am))
		_st_quad_outward(st, p_b0, p_t0, p_t1, p_b1, col, side_hint)
		if r_top > 0.001:
			_st_tri_outward(st, c_top, p_t0, p_t1, col, n_top)
		if r_bot > 0.001:
			_st_tri_outward(st, c_bot, p_b1, p_b0, col, n_bot)


static func _st_sphere(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, lon_segs: int = 12, lat_segs: int = 6) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			var mid := (p00 + p10 + p01 + p11) * 0.25
			var hint := mid - center
			if li > 0 and li < lat_segs - 1:
				_st_quad_outward(st, p10, p11, p01, p00, col, hint)
			elif li == 0:
				_st_tri_outward(st, p10, p11, p01, col, hint)
			else:
				_st_tri_outward(st, p10, p11, p00, col, hint)


static func _st_tri_uv_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, uv: Vector2, hint: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(hint) < 0.0
	var nrm := (-n if flip else n).normalized()
	st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(a)
	if flip:
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(c)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(b)
	else:
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(b)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(c)


static func _st_quad_uv_outward(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, uv: Vector2, hint: Vector3) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = (p3 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(hint) < 0.0
	var nrm := (-n if flip else n).normalized()
	if flip:
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p3)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p1)
	else:
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p1)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_uv(uv); st.set_normal(nrm); st.add_vertex(p3)


static func _st_sphere_uv(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, uv: Vector2, lon_segs: int = 8, lat_segs: int = 4) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			var mid := (p00 + p10 + p01 + p11) * 0.25
			var hint := mid - center
			if li > 0 and li < lat_segs - 1:
				_st_quad_uv_outward(st, p10, p11, p01, p00, col, uv, hint)
			elif li == 0:
				_st_tri_uv_outward(st, p10, p11, p01, col, uv, hint)
			else:
				_st_tri_uv_outward(st, p10, p11, p00, col, uv, hint)


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg := b - a
	var seg_len := seg.length()
	if seg_len < 0.004:
		return
	var mid := (a + b) * 0.5
	var yaw_s := atan2(seg.x, seg.z)
	var pit_s := -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))
