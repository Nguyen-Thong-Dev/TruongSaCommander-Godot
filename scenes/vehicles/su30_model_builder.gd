extends RefCounted
class_name Su30ModelBuilder

## Wave 1 (W1-A Part 2) - Procedural Sukhoi Su-30MK2 (VPAF 8581 / 8582) 3D Model Builder
## Target: Godot 4.7.2-stable Forward Mobile (Metal iOS 30/60 FPS, Jolt Physics)
##
## Coordinate Contract (1:1 True Real-World Scale):
## - Nose points along -Z, Tail along +Z, Starboard wing +X, Port wing -X, Up +Y.
## - Landing gear tires rest cleanly on Y = 0.000m (fuselage centerline Y ~ 2.05m).
## - Length = 21.94m: Pitot tip Z = -11.40m to Tail Stinger tip Z = +10.54m.
## - Wingspan = 14.70m: Sorbtsiya ECM pod tips X in [-7.35m .. +7.35m].
## - Height = 6.36m: Twin canted vertical tail dielectric tips Y = +6.36m.
##
## Metal iOS Guardrails:
## - ZERO dynamic outdoor OmniLight3D or SpotLight3D (all lights/afterburner/beam use
##   emissive or additive unshaded materials).
## - ZERO VISIBILITY_RANGE_FADE_SELF and ZERO shader discard.
## - ALL MeshInstance3D nodes enforce cast_shadow = SHADOW_CASTING_SETTING_OFF,
##   set_meta("no_batch", true), and matte military PBR on airframe.
## - Static RefCounted caches with clear_caches() -> 0 ObjectDB leaks.

const RING_SEGS: int = 24
const NOSE_RADOME_SECTIONS: int = 14

const CANOPY_PIVOT_POS := Vector3(0.0, 3.04, -2.18)
const TAILERON_LEFT_POS := Vector3(-1.82, 1.98, 6.68)
const TAILERON_RIGHT_POS := Vector3(1.82, 1.98, 6.68)
const NOZZLE_LEFT_POS := Vector3(-1.18, 1.94, 6.85)
const NOZZLE_RIGHT_POS := Vector3(1.18, 1.94, 6.85)
const NOZZLES_PIVOT_POS := Vector3(0.0, 1.94, 6.85)
const AFTERBURNER_ORIGIN_POS := Vector3(0.0, 1.94, 7.86)
const DRAG_CHUTE_ATTACH_POS := Vector3(0.0, 2.15, 10.54)

# Static RefCounted caches (cleared via clear_caches() -> 0 ObjectDB leaks)
static var _airframe_cache: Dictionary = {}   # tail_num -> ArrayMesh
static var _shared_meshes: Dictionary = {}    # mesh_key -> Mesh
static var _shared_mats: Dictionary = {}      # mat_key -> Material
static var _nav_palette_tex: ImageTexture = null


# ==============================================================================
# PUBLIC API
# ==============================================================================

static func build_su30_visuals(tail_num: String = "8581") -> Dictionary:
	var clean_tail := tail_num.strip_edges()
	if clean_tail.is_empty():
		clean_tail = "8581"

	var airframe_mesh := _get_or_build_airframe_mesh(clean_tail)
	var windscreen_mesh := _get_or_build_windscreen_glass_mesh()
	var canopy_frame_mesh := _get_or_build_canopy_frame_mesh()
	var canopy_glass_mesh := _get_or_build_canopy_glass_mesh()
	var ladder_mesh := _get_or_build_ladder_mesh()
	var gear_mesh := _get_or_build_gear_mesh()
	var taileron_l_mesh := _get_or_build_taileron_mesh(-1.0)
	var taileron_r_mesh := _get_or_build_taileron_mesh(1.0)
	var nozzles_mesh := _get_or_build_nozzles_mesh()
	var lights_mesh := _get_or_build_aviation_lights_mesh()
	var afterburner_mesh := _get_or_build_afterburner_mesh()
	var chute_mesh := _get_or_build_drag_chute_mesh()
	var beam_mesh := _get_or_build_landing_beam_mesh()

	# 1. Top-level visual root
	var root := Node3D.new()
	root.name = "Su30MK2_%s" % clean_tail
	root.set_meta("no_batch", true)

	# 2. Main Airframe (1 DC: nose, fuselage, LERX, intakes, nacelles, wings, tails, cockpit+HUD/MFDs, 8 missiles)
	var airframe_mi := _make_mi("AirframeMesh", airframe_mesh, 4200.0, 240.0)
	root.add_child(airframe_mi)

	# Fixed front armored windscreen translucent glass (stays fixed when bubble canopy opens)
	var windscreen_mi := _make_mi("WindscreenGlassMesh", windscreen_mesh, 480.0, 40.0)
	root.add_child(windscreen_mi)

	# 3. Aft-hinged tandem bubble canopy pivot (rotates +X to open cleanly upward)
	var canopy_pivot := Node3D.new()
	canopy_pivot.name = "CanopyPivot"
	canopy_pivot.position = CANOPY_PIVOT_POS
	canopy_pivot.set_meta("no_batch", true)
	root.add_child(canopy_pivot)

	var canopy_frame_mi := _make_mi("CanopyFrameMesh", canopy_frame_mesh, 2600.0, 160.0)
	canopy_pivot.add_child(canopy_frame_mi)

	var canopy_glass_mi := _make_mi("CanopyGlassMesh", canopy_glass_mesh, 720.0, 60.0)
	canopy_pivot.add_child(canopy_glass_mi)

	# 4. Port-side yellow-red boarding ladder (shown parked, hidden during taxi/flight)
	var ladder_node := Node3D.new()
	ladder_node.name = "BoardingLadder"
	ladder_node.set_meta("no_batch", true)
	root.add_child(ladder_node)

	var ladder_mi := _make_mi("LadderMesh", ladder_mesh, 280.0, 30.0)
	ladder_node.add_child(ladder_mi)

	# 5. Retractable tricycle landing gear (visibility_range_end = 560.0, tires at Y = 0.000)
	var gear_root := Node3D.new()
	gear_root.name = "GearRoot"
	gear_root.set_meta("no_batch", true)
	root.add_child(gear_root)

	var gear_mi := _make_mi("GearMesh", gear_mesh, 560.0, 45.0)
	gear_root.add_child(gear_mi)

	# 6 & 7. All-moving left & right horizontal stabilizers (tailerons pivoted on X hinge axis)
	var taileron_left := Node3D.new()
	taileron_left.name = "TaileronLeft"
	taileron_left.position = TAILERON_LEFT_POS
	taileron_left.set_meta("no_batch", true)
	root.add_child(taileron_left)

	var taileron_l_mi := _make_mi("TaileronLeftMesh", taileron_l_mesh, 3600.0, 200.0)
	taileron_left.add_child(taileron_l_mi)

	var taileron_right := Node3D.new()
	taileron_right.name = "TaileronRight"
	taileron_right.position = TAILERON_RIGHT_POS
	taileron_right.set_meta("no_batch", true)
	root.add_child(taileron_right)

	var taileron_r_mi := _make_mi("TaileronRightMesh", taileron_r_mesh, 3600.0, 200.0)
	taileron_right.add_child(taileron_r_mi)

	# 8 & 9. Consolidated Twin AL-31FP titanium petal exhaust nozzles (1 shared NozzlesPivot & 1 DC!)
	var nozzles_pivot := Node3D.new()
	nozzles_pivot.name = "NozzlesPivot"
	nozzles_pivot.position = NOZZLES_PIVOT_POS
	nozzles_pivot.set_meta("no_batch", true)
	root.add_child(nozzles_pivot)

	var nozzles_mi := _make_mi("NozzlesMesh", nozzles_mesh, 2200.0, 140.0)
	nozzles_pivot.add_child(nozzles_mi)

	# 10. Consolidated Aviation Nav Lights & Beacons (1 DC, per-instance lights_mat via 4x1 palette)
	var lights_mat := _create_nav_lights_mat()
	var lights_mi := _make_mi("AviationLightsMesh", lights_mesh, 1600.0, 120.0)
	lights_mi.material_override = lights_mat
	root.add_child(lights_mi)

	# 11. Twin afterburner plumes + 3 orange Mach-diamond rings (anchored at nozzle exit Z=7.86m)
	var afterburner_root := Node3D.new()
	afterburner_root.name = "AfterburnerRoot"
	afterburner_root.position = AFTERBURNER_ORIGIN_POS
	afterburner_root.visible = false
	afterburner_root.set_meta("no_batch", true)
	root.add_child(afterburner_root)

	var afterburner_mi := _make_mi("AfterburnerMesh", afterburner_mesh, 2800.0, 180.0)
	afterburner_root.add_child(afterburner_mi)

	# 12. Twin cruciform PTK-10MK drag chutes at tail stinger tip (hidden by default)
	var drag_chute_root := Node3D.new()
	drag_chute_root.name = "DragChuteRoot"
	drag_chute_root.position = DRAG_CHUTE_ATTACH_POS
	drag_chute_root.visible = false
	drag_chute_root.set_meta("no_batch", true)
	root.add_child(drag_chute_root)

	var chute_mi := _make_mi("DragChuteMesh", chute_mesh, 1800.0, 140.0)
	drag_chute_root.add_child(chute_mi)

	# 13. Nose-gear Fresnel additive landing light cone (hidden by default, 0 SpotLight3D)
	# Apex (+Y=+17m) lands at (0.0, +0.904, -5.589) right on dual nose-gear lamps and slopes down onto runway
	var landing_beam := _make_mi("LandingBeamCone", beam_mesh, 1400.0, 100.0)
	landing_beam.position = Vector3(0.0, 0.36, -22.58)
	landing_beam.rotation = Vector3(PI * 0.5 - 0.032, 0.0, 0.0)
	landing_beam.visible = false
	root.add_child(landing_beam)

	return {
		"root": root,
		"airframe": airframe_mi,
		"canopy_pivot": canopy_pivot,
		"ladder_node": ladder_node,
		"gear_root": gear_root,
		"taileron_left": taileron_left,
		"taileron_right": taileron_right,
		"nozzle_left": nozzles_pivot,
		"nozzle_right": null,
		"lights_mat": lights_mat,
		"afterburner_root": afterburner_root,
		"drag_chute_root": drag_chute_root,
		"landing_beam": landing_beam,
	}


static func clear_caches() -> void:
	_airframe_cache.clear()
	_shared_meshes.clear()
	_shared_mats.clear()
	_nav_palette_tex = null


static func _make_mi(
	node_name: String,
	mesh_res: Mesh,
	vis_end: float,
	vis_margin: float
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh_res
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vis_end
	mi.visibility_range_end_margin = vis_margin
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	return mi


# ==============================================================================
# SHARED MATTE PBR MATERIALS & 4x1 NAV PALETTE TEXTURE (16 BYTES VRAM)
# ==============================================================================

static func _get_palette() -> Dictionary:
	return {
		# 3-tone South China Sea VPAF Su-30MK2 maritime camouflage
		"camo_navy": Color(0.149, 0.251, 0.353),       # #26405A Deep Navy Blue
		"camo_slate": Color(0.290, 0.427, 0.549),      # #4A6D8C Sea Slate Blue
		"camo_belly": Color(0.557, 0.702, 0.800),      # #8EB3CC Pale Sky Belly
		# Structural & tactical details
		"radome": Color(0.863, 0.890, 0.918),          # #DCE3EA White-grey Bars N011M radome
		"antiglare": Color(0.11, 0.13, 0.16),          # Flat matte black anti-glare panel
		"dielectric_green": Color(0.19, 0.37, 0.23),   # Russian military green dielectric tips
		"titanium": Color(0.239, 0.267, 0.306),        # #3D444E Bare titanium aft shroud
		"heat_collar": Color(0.373, 0.349, 0.333),     # #5F5955 Heat-tint exhaust collar
		"gunmetal": Color(0.20, 0.22, 0.26),           # Dark actuator & gun blast steel
		"duct_dark": Color(0.05, 0.06, 0.08),          # Deep recessed FOD air intake interior
		"cockpit_tub": Color(0.17, 0.22, 0.26),        # Russian cockpit blue-grey tub liner
		"seat_black": Color(0.12, 0.13, 0.15),         # K-36DM ejection seat frame
		"seat_cushion": Color(0.28, 0.33, 0.23),       # K-36DM harness & cushion
		"pilot_suit": Color(0.24, 0.31, 0.26),         # VPAF flight suit
		"helmet_white": Color(0.92, 0.94, 0.96),       # White ZSh-7 pilot helmet
		"visor_dark": Color(0.07, 0.09, 0.13),         # Dark smoked helmet visor
		"hud_green": Color(0.24, 0.98, 0.44),          # Glowing green HUD / MFD avionics
		"metal": Color(0.64, 0.68, 0.72),              # Brushed alloy / gear strut / pitot
		"chrome": Color(0.84, 0.87, 0.90),             # Oleo hydraulic chrome piston
		"wheel_green": Color(0.18, 0.37, 0.22),        # Classic Sukhoi military green wheel hubs
		"tire": Color(0.12, 0.13, 0.14),               # Matte aviation rubber tire
		"primer": Color(0.56, 0.58, 0.28),             # Gear bay zinc-chromate primer
		"lamp_white": Color(0.96, 0.95, 0.88),         # Nose strut landing/taxi lamp lens
		# Insignia, tail numbers & ordnance
		"vn_red": Color(0.86, 0.13, 0.12),             # VPAF insignia red
		"vn_gold": Color(0.96, 0.81, 0.12),            # VPAF gold star & trim
		"num_gold": Color(0.97, 0.84, 0.22),           # Crisp high-contrast bort number gold
		"num_shadow": Color(0.09, 0.13, 0.19),         # Subtle bort number backing outline
		"missile_white": Color(0.91, 0.93, 0.95),      # Ordnance missile body white
		"missile_dark": Color(0.13, 0.15, 0.18),       # Lattice fins, seeker band, dark trim
		"kh31_red": Color(0.80, 0.15, 0.13),           # Kh-31A red active seeker nose
		"pylon_grey": Color(0.36, 0.44, 0.52),         # Underwing weapon pylon grey-slate
		"ladder_yellow": Color(0.93, 0.74, 0.10),      # Boarding ladder aviation yellow
		"ladder_red": Color(0.84, 0.16, 0.14),         # Boarding ladder hazard red
		"chute_white": Color(0.94, 0.95, 0.96),        # PTK-10MK drag chute white cloth
		"chute_orange": Color(0.95, 0.37, 0.10),       # PTK-10MK drag chute orange cloth
		"nozzle_glow": Color(0.42, 0.12, 0.08),        # Faint hot red turbine core interior
	}


static func _get_airframe_mat() -> StandardMaterial3D:
	if _shared_mats.has("airframe"):
		return _shared_mats["airframe"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.75
	m.metallic = 0.20
	m.metallic_specular = 0.22
	_shared_mats["airframe"] = m
	return m


static func _get_canopy_glass_mat() -> StandardMaterial3D:
	if _shared_mats.has("canopy_glass"):
		return _shared_mats["canopy_glass"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.66, 0.58, 0.36, 0.34)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.14
	m.metallic = 0.25
	m.metallic_specular = 0.56
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 1
	_shared_mats["canopy_glass"] = m
	return m


static func _get_gear_mat() -> StandardMaterial3D:
	if _shared_mats.has("gear"):
		return _shared_mats["gear"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.76
	m.metallic = 0.22
	m.metallic_specular = 0.24
	_shared_mats["gear"] = m
	return m


static func _get_nozzle_mat() -> StandardMaterial3D:
	if _shared_mats.has("nozzle"):
		return _shared_mats["nozzle"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.62
	m.metallic = 0.42
	m.metallic_specular = 0.32
	_shared_mats["nozzle"] = m
	return m


static func _get_chute_mat() -> StandardMaterial3D:
	if _shared_mats.has("chute"):
		return _shared_mats["chute"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.88
	m.metallic = 0.04
	m.metallic_specular = 0.12
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shared_mats["chute"] = m
	return m


static func _get_nav_palette_tex() -> ImageTexture:
	if _nav_palette_tex != null:
		return _nav_palette_tex
	var img := Image.create(4, 1, false, Image.FORMAT_RGBA8)
	# Texel 0: White Tail Strobe | Texel 1: Port Red | Texel 2: Starboard Green | Texel 3: Red Beacon
	img.set_pixel(0, 0, Color(1.0, 0.98, 0.92, 1.0))
	img.set_pixel(1, 0, Color(1.0, 0.12, 0.08, 1.0))
	img.set_pixel(2, 0, Color(0.10, 0.96, 0.28, 1.0))
	img.set_pixel(3, 0, Color(1.0, 0.15, 0.06, 1.0))
	_nav_palette_tex = ImageTexture.create_from_image(img)
	return _nav_palette_tex


static func _create_nav_lights_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.32
	m.metallic = 0.0
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = _get_nav_palette_tex()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.emission_energy_multiplier = 2.8
	return m


static func _get_afterburner_mat() -> ShaderMaterial:
	if _shared_mats.has("afterburner"):
		return _shared_mats["afterburner"] as ShaderMaterial
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
void fragment() {
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);
	ALBEDO = COLOR.rgb * 1.45;
	ALPHA = clamp(COLOR.a * mix(0.45, 1.0, fres), 0.0, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_shared_mats["afterburner"] = m
	return m


static func _get_landing_beam_mat() -> ShaderMaterial:
	if _shared_mats.has("landing_beam"):
		return _shared_mats["landing_beam"] as ShaderMaterial
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.85) * smoothstep(0.0, 0.08, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = vec3(1.0, 0.96, 0.84);
	ALPHA = 0.24 * len_fade * edge_fade;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_shared_mats["landing_beam"] = m
	return m


# ==============================================================================
# 3-TONE SOUTH CHINA SEA VPAF CAMOUFLAGE SAMPLER
# ==============================================================================

static func _sample_camo_upper(p: Vector3, pal: Dictionary) -> Color:
	# Multi-band organic maritime camouflage: Deep Navy (#26405A), Sea Slate (#4A6D8C), Pale Sky (#8EB3CC)
	var u := p.x * 0.42 + p.z * 0.24
	var v := p.z * 0.34 - p.x * 0.28 + p.y * 0.16
	var w1 := sin(u * 1.15 + cos(v * 0.85) * 1.30)
	var w2 := cos(v * 1.05 - sin(u * 0.72) * 1.10)
	var field := w1 * 0.58 + w2 * 0.42
	if field > 0.22:
		return pal["camo_navy"] as Color
	if field < -0.44:
		return pal["camo_belly"] as Color
	return pal["camo_slate"] as Color


# ==============================================================================
# 1. CONSOLIDATED MAIN AIRFRAME MESH (1 DC, CACHED PER TAIL NUMBER)
# ==============================================================================

static func _get_or_build_airframe_mesh(tail_num: String) -> ArrayMesh:
	if _airframe_cache.has(tail_num):
		return _airframe_cache[tail_num] as ArrayMesh

	var pal := _get_palette()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_radome_and_fuselage(st, pal)
	_build_lerx_strakes(st, pal)
	_build_air_intakes_and_nacelles(st, pal)
	_build_swept_main_wings_and_ecm(st, pal)
	_build_twin_vertical_tails(st, pal)
	_build_recessed_tandem_cockpit(st, pal)
	_build_ordnance_8_stations(st, pal)
	_build_vpaf_insignia_and_numbers(st, pal, tail_num)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_airframe_mat())
	_airframe_cache[tail_num] = mesh
	return mesh


# ==============================================================================
# 1A. 14-SECTION BARS N011M RADOME + PITOT + BLENDED FUSELAGE + TAIL STINGER
# ==============================================================================

static func _get_fuselage_stations() -> Array[Array]:
	# Each entry: [z, y_bot, y_top, half_w, superellipse_power, is_radome, is_cockpit_open]
	var out: Array[Array] = []

	# 14 smooth cross-sections for Bars N011M dielectric radar nose cone (Z = -10.50 .. -6.70)
	for i in range(NOSE_RADOME_SECTIONS):
		var t := float(i) / float(NOSE_RADOME_SECTIONS - 1)
		var z := lerpf(-10.50, -6.70, t)
		var prof := pow(t, 0.72)
		var rx := lerpf(0.036, 0.56, prof)
		var ry := lerpf(0.036, 0.54, prof)
		var yc := lerpf(1.88, 1.98, pow(t, 0.85))
		var pwr := lerpf(2.0, 2.2, t)
		out.append([z, yc - ry, yc + ry, rx, pwr, true, false])

	# Forward fuselage, recessed cockpit bay, blended wing-body spine & rear tail stinger -> Z = +10.54m
	var body_defs: Array[Array] = [
		[-6.30, 1.42, 2.58, 0.64, 2.25, false, false], # 14: Windscreen sill & OLS-30 mount
		[-5.60, 1.44, 2.66, 0.73, 2.30, false, true],  # 15: Front pilot cockpit
		[-4.65, 1.48, 2.74, 0.79, 2.35, false, true],  # 16: Mid tandem cockpit
		[-3.45, 1.52, 2.86, 0.84, 2.40, false, true],  # 17: Rear WSO cockpit
		[-2.20, 1.56, 3.04, 0.88, 2.40, false, false], # 18: Aft canopy hinge bulkhead
		[-1.40, 1.62, 3.10, 1.04, 2.45, false, false], # 19: High Flanker turtleback spine
		[-0.20, 1.70, 3.02, 1.32, 2.50, false, false], # 20: Dorsal airbrake / wingbox blend
		[ 1.20, 1.78, 2.88, 1.44, 2.55, false, false], # 21: Broad lifting centerbody
		[ 2.80, 1.84, 2.74, 1.38, 2.50, false, false], # 22: Centerbody between twin nacelles
		[ 4.40, 1.88, 2.60, 1.18, 2.40, false, false], # 23: Aft centerbody taper
		[ 5.65, 1.92, 2.50, 0.76, 2.25, false, false], # 24: Transition into rear tail stinger
		[ 6.85, 1.94, 2.44, 0.50, 2.15, false, false], # 25: Stinger between engine nozzles
		[ 8.20, 1.97, 2.38, 0.40, 2.10, false, false], # 26: Aft stinger past nozzles
		[ 9.45, 2.00, 2.32, 0.30, 2.05, false, false], # 27: Chaff/flare dispenser stinger section
		[10.25, 2.03, 2.26, 0.21, 2.00, false, false], # 28: Drag chute housing collar
		[10.54, 2.06, 2.23, 0.15, 2.00, false, false], # 29: Exact Tail Stinger Tip (Z = +10.54m)
	]
	for b: Array in body_defs:
		out.append(b)
	return out


static func _build_radome_and_fuselage(st: SurfaceTool, pal: Dictionary) -> void:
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

	# Smooth outward vertex normals across loft grid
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
	var c_belly: Color = pal["camo_belly"]
	var c_antiglare: Color = pal["antiglare"]
	var c_titanium: Color = pal["titanium"]
	var c_gunmetal: Color = pal["gunmetal"]
	var c_metal: Color = pal["metal"]
	var c_dgreen: Color = pal["dielectric_green"]

	for si in range(n_st - 1):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var nr0: Array = normals[si]
		var nr1: Array = normals[si + 1]
		var seg_ctr := (ring_centers[si] + ring_centers[si + 1]) * 0.5
		var is_rad0: bool = bool(stations[si][5])
		var is_rad1: bool = bool(stations[si + 1][5])
		var is_ck_open: bool = bool(stations[si][6]) or bool(stations[si + 1][6])

		for k in range(RING_SEGS):
			# Leave top cockpit cutout open (k in 0..2 and 21..23) for recessed tandem tub
			if is_ck_open and (k <= 2 or k >= 21):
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

			var col: Color
			if is_rad0 and is_rad1:
				col = c_radome
			elif is_rad0 and not is_rad1:
				# Radome bulkhead transition collar + top anti-glare panel
				if k <= 2 or k >= 21:
					col = c_antiglare
				elif mid.y < 1.98:
					col = c_belly
				else:
					col = _sample_camo_upper(mid, pal)
			elif si >= 27:
				# Rear dielectric tail stinger radome / drag chute housing
				col = c_radome if (k <= 5 or k >= 19) else c_belly
			elif si >= 24 and (k >= 8 and k <= 15):
				col = c_titanium
			else:
				var split_y := 2.02 if mid.z < 0.0 else 2.08
				if mid.y < split_y:
					col = c_belly
				else:
					col = _sample_camo_upper(mid, pal)

			_st_quad_smooth_outward(st, p00, n00, p01, n01, p11, n11, p10, n10, col, out_hint)

	# Close radome nose tip around pitot collar
	var nose_cap := Vector3(0.0, 1.88, -10.52)
	var r_nose: Array = rings[0]
	for k in range(RING_SEGS):
		var kn := (k + 1) % RING_SEGS
		_st_tri_outward(st, nose_cap, r_nose[k], r_nose[kn], c_radome, Vector3.FORWARD)

	# Stepped metallic Pitot probe extending from Z = -10.50 to exact Z = -11.40m (21.94m total length!)
	_st_cyl(st, Vector3(0.0, 1.88, -10.72), 0.022, 0.036, 0.44, c_metal, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 1.88, -11.17), 0.008, 0.020, 0.46, c_metal, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Pitot static vane fins near nose base
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 0.045, 1.88, -10.68), Vector3(0.05, 0.012, 0.09), c_gunmetal)

	# Close rear tail stinger tip at exact Z = +10.54m (with recessed chute bay door panel)
	var tail_cap := Vector3(0.0, 2.15, 10.54)
	var r_tail: Array = rings[n_st - 1]
	for k in range(RING_SEGS):
		var kn := (k + 1) % RING_SEGS
		_st_tri_outward(st, tail_cap, r_tail[kn], r_tail[k], c_gunmetal, Vector3.BACK)

	# Dorsal speedbrake outline seam & APP-50 chaff/flare dispenser strips atop tail stinger
	_st_box(st, Vector3(0.0, 3.06, -0.45), Vector3(0.76, 0.03, 2.25), c_gunmetal, Vector3(-0.04, 0.0, 0.0))
	for sz: float in [7.25, 8.10, 8.95]:
		_st_box(st, Vector3(0.0, 2.40 - (sz - 7.25) * 0.035, sz), Vector3(0.28, 0.05, 0.62), c_gunmetal)
	# Rear RWR dielectric cap band on stinger belly
	_st_box(st, Vector3(0.0, 1.98, 9.65), Vector3(0.22, 0.04, 0.72), c_dgreen)

	# Retractable Inflight Refueling Probe aerodynamic fairing on Port forward nose (Su-30MK2 signature!)
	_st_box(st, Vector3(-0.67, 2.28, -5.65), Vector3(0.10, 0.14, 1.12), pal["camo_slate"], Vector3(0.04, -0.08, 0.0))
	_st_cyl(st, Vector3(-0.70, 2.28, -6.22), 0.025, 0.042, 0.22, c_metal, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Radome-to-fuselage dark dielectric ring collar at Z = -6.70
	_st_cyl(st, Vector3(0.0, 1.98, -6.70), 0.568, 0.568, 0.06, c_gunmetal, 20, Vector3(PI * 0.5, 0.0, 0.0))


# ==============================================================================
# 1B. SMOOTH 3D LERX (LEADING-EDGE ROOT EXTENSIONS) + GSh-30-1 CANNON PORT
# ==============================================================================

static func _build_lerx_strakes(st: SurfaceTool, pal: Dictionary) -> void:
	var c_belly: Color = pal["camo_belly"]
	var c_gunmetal: Color = pal["gunmetal"]
	var c_titanium: Color = pal["titanium"]

	# [z, inner_abs_x, outer_abs_x, y_mid, half_thick]
	var lerx_st: Array[Array] = [
		[-5.75, 0.64, 0.72, 2.18, 0.040],
		[-4.95, 0.70, 1.04, 2.16, 0.080],
		[-4.00, 0.76, 1.38, 2.15, 0.120],
		[-2.95, 0.80, 1.72, 2.14, 0.155],
		[-1.95, 0.88, 2.04, 2.13, 0.185],
		[-0.90, 1.06, 2.35, 2.12, 0.205],
		[ 0.25, 1.24, 2.35, 2.11, 0.205],
	]

	for side: float in [-1.0, 1.0]:
		for i in range(lerx_st.size() - 1):
			var a: Array = lerx_st[i]
			var b: Array = lerx_st[i + 1]
			var za: float = float(a[0])
			var zb: float = float(b[0])
			var ain_x := side * float(a[1])
			var aout_x := side * float(a[2])
			var bin_x := side * float(b[1])
			var bout_x := side * float(b[2])
			var ya: float = float(a[3])
			var yb: float = float(b[3])
			var ha: float = float(a[4])
			var hb: float = float(b[4])

			var amid_x := (ain_x + aout_x) * 0.5
			var bmid_x := (bin_x + bout_x) * 0.5

			var a_in_t := Vector3(ain_x, ya + ha, za)
			var a_md_t := Vector3(amid_x, ya + ha * 0.78, za)
			var a_out := Vector3(aout_x, ya, za)
			var a_md_b := Vector3(amid_x, ya - ha * 0.58, za)
			var a_in_b := Vector3(ain_x, ya - ha * 0.78, za)

			var b_in_t := Vector3(bin_x, yb + hb, zb)
			var b_md_t := Vector3(bmid_x, yb + hb * 0.78, zb)
			var b_out := Vector3(bout_x, yb, zb)
			var b_md_b := Vector3(bmid_x, yb - hb * 0.58, zb)
			var b_in_b := Vector3(bin_x, yb - hb * 0.78, zb)

			var c_top_in := _sample_camo_upper((a_in_t + b_md_t) * 0.5, pal)
			var c_top_out := _sample_camo_upper((a_md_t + b_out) * 0.5, pal)

			_st_quad_outward(st, a_in_t, b_in_t, b_md_t, a_md_t, c_top_in, Vector3.UP)
			_st_quad_outward(st, a_md_t, b_md_t, b_out, a_out, c_top_out, Vector3(side * 0.35, 0.90, -0.25))
			_st_quad_outward(st, a_out, b_out, b_md_b, a_md_b, c_belly, Vector3(side * 0.35, -0.90, -0.20))
			_st_quad_outward(st, a_md_b, b_md_b, b_in_b, a_in_b, c_belly, Vector3.DOWN)

		# Close forward LERX apex tip cleanly
		var f0: Array = lerx_st[0]
		var zf: float = float(f0[0])
		var yf: float = float(f0[3])
		var hf: float = float(f0[4])
		_st_tri_outward(
			st,
			Vector3(side * float(f0[1]), yf + hf, zf),
			Vector3(side * float(f0[2]), yf, zf),
			Vector3(side * float(f0[1]), yf - hf * 0.75, zf),
			c_belly,
			Vector3.FORWARD
		)

	# Starboard LERX GSh-30-1 30mm cannon stainless steel blast plate & muzzle recess
	_st_box(st, Vector3(1.14, 2.28, -2.55), Vector3(0.24, 0.04, 1.35), c_titanium, Vector3(0.0, -0.14, 0.0))
	_st_cyl(st, Vector3(1.06, 2.26, -3.22), 0.042, 0.042, 0.24, c_gunmetal, 8, Vector3(PI * 0.5, 0.0, 0.0))


# ==============================================================================
# 1C. TWIN CANTED UNDERWING AIR INTAKES + SPLITTER PLATES + AL-31FP NACELLES
# ==============================================================================

static func _build_air_intakes_and_nacelles(st: SurfaceTool, pal: Dictionary) -> void:
	var c_belly: Color = pal["camo_belly"]
	var c_duct: Color = pal["duct_dark"]
	var c_titanium: Color = pal["titanium"]
	var c_heat: Color = pal["heat_collar"]
	var c_gunmetal: Color = pal["gunmetal"]
	var c_slate: Color = pal["camo_slate"]

	for side: float in [-1.0, 1.0]:
		var nx := side * 1.18

		# --- A. Trapezoidal Canted Supersonic Air Intake Hood (Z = -2.55 .. -1.25) ---
		# Oblique swept intake lip: top edge forward (Z=-2.55), bottom edge aft (Z=-1.90)
		var x_in_t := side * 0.64
		var x_out_t := side * 1.72
		var x_in_b := side * 0.72
		var x_out_b := side * 1.62
		var y_top := 2.02
		var y_bot := 1.24

		var f_it := Vector3(x_in_t, y_top, -2.55)
		var f_ot := Vector3(x_out_t, y_top, -2.55)
		var f_ob := Vector3(x_out_b, y_bot, -1.90)
		var f_ib := Vector3(x_in_b, y_bot, -1.90)

		var a_it := Vector3(x_in_t, y_top + 0.04, -1.10)
		var a_ot := Vector3(x_out_t, y_top + 0.04, -1.10)
		var a_ob := Vector3(x_out_b, y_bot, -1.10)
		var a_ib := Vector3(x_in_b, y_bot, -1.10)

		# Outer casing walls of trapezoidal intake box
		_st_quad_outward(st, f_it, a_it, a_ot, f_ot, c_slate, Vector3.UP)
		_st_quad_outward(st, f_ot, a_ot, a_ob, f_ob, c_belly, Vector3(side, -0.12, 0.0))
		_st_quad_outward(st, f_ob, a_ob, a_ib, f_ib, c_belly, Vector3.DOWN)
		_st_quad_outward(st, f_ib, a_ib, a_it, f_it, c_belly, Vector3(-side, -0.12, 0.0))

		# Sharp metallic lip frame bevel + recessed dark FOD intake duct interior
		var d_it := Vector3(side * 0.70, y_top - 0.06, -2.42)
		var d_ot := Vector3(side * 1.66, y_top - 0.06, -2.42)
		var d_ob := Vector3(side * 1.56, y_bot + 0.06, -1.85)
		var d_ib := Vector3(side * 0.78, y_bot + 0.06, -1.85)

		var back_z := -0.85
		var b_it := Vector3(side * 0.74, y_top - 0.12, back_z)
		var b_ot := Vector3(side * 1.62, y_top - 0.12, back_z)
		var b_ob := Vector3(side * 1.54, y_bot + 0.10, back_z)
		var b_ib := Vector3(side * 0.82, y_bot + 0.10, back_z)

		# Intake lip bevels (connecting outer rim to dark inner mouth)
		_st_quad_outward(st, f_it, f_ot, d_ot, d_it, c_gunmetal, Vector3.FORWARD)
		_st_quad_outward(st, f_ot, f_ob, d_ob, d_ot, c_gunmetal, Vector3.FORWARD)
		_st_quad_outward(st, f_ob, f_ib, d_ib, d_ob, c_gunmetal, Vector3.FORWARD)
		_st_quad_outward(st, f_ib, f_it, d_it, d_ib, c_gunmetal, Vector3.FORWARD)

		# Recessed dark FOD duct walls & deep angled FOD compression screen bulkhead
		_st_quad_outward(st, d_it, d_ot, b_ot, b_it, c_duct, Vector3.DOWN)
		_st_quad_outward(st, d_ot, d_ob, b_ob, b_ot, c_duct, Vector3(-side, 0.0, 0.0))
		_st_quad_outward(st, d_ob, d_ib, b_ib, b_ob, c_duct, Vector3.UP)
		_st_quad_outward(st, d_ib, d_it, b_it, b_ib, c_duct, Vector3(side, 0.0, 0.0))
		_st_quad_outward(st, b_it, b_ot, b_ob, b_ib, c_duct, Vector3.FORWARD)

		# Boundary-layer splitter plate wedge between upper intake lip and LERX underside
		_st_box(st, Vector3(nx, y_top + 0.065, -2.28), Vector3(1.06, 0.032, 0.86), c_titanium)
		# Lower intake auxiliary FOD bypass louver slots (5 dark louvers on bottom ramp)
		for li in range(5):
			var lz := -1.55 + float(li) * 0.16
			_st_box(st, Vector3(nx, y_bot - 0.012, lz), Vector3(0.62, 0.022, 0.06), c_gunmetal)

		# --- B. Separated AL-31FP Engine Nacelle Loft (Z = -1.12 .. +6.85) ---
		# [z, y_bot, y_top, half_w, pwr, material_zone] (0=camo, 1=titanium, 2=heat_collar)
		var nac_defs: Array[Array] = [
			[-1.12, 1.24, 2.12, 0.52, 2.7, 0],
			[ 0.20, 1.24, 2.28, 0.56, 2.5, 0],
			[ 1.80, 1.26, 2.38, 0.58, 2.3, 0],
			[ 3.40, 1.30, 2.44, 0.58, 2.15, 0],
			[ 4.60, 1.34, 2.46, 0.57, 2.05, 0],
			[ 4.65, 1.34, 2.46, 0.57, 2.05, 1], # Bare titanium aft shroud begins
			[ 5.65, 1.37, 2.48, 0.56, 2.00, 1],
			[ 6.35, 1.39, 2.48, 0.55, 2.00, 1],
			[ 6.38, 1.39, 2.48, 0.55, 2.00, 2], # Heat-tint exhaust collar begins
			[ 6.85, 1.40, 2.48, 0.54, 2.00, 2], # Meets NozzleLeft/NozzleRight pivot cleanly!
		]
		var n_rings: Array[Array] = []
		var n_ctrs: Array[Vector3] = []
		const N_SEGS := 16
		for nd: Array in nac_defs:
			var z: float = float(nd[0])
			var yb: float = float(nd[1])
			var yt: float = float(nd[2])
			var hw: float = float(nd[3])
			var pwr: float = float(nd[4])
			var ym := (yb + yt) * 0.5
			var hh := (yt - yb) * 0.5
			var exp_s := 2.0 / pwr
			var rpts: Array[Vector3] = []
			for k in range(N_SEGS):
				var th := (float(k) / float(N_SEGS)) * TAU
				var sx := sin(th)
				var cy := cos(th)
				var px := nx + signf(sx) * pow(absf(sx), exp_s) * hw
				var py := ym + signf(cy) * pow(absf(cy), exp_s) * hh
				rpts.append(Vector3(px, py, z))
			n_rings.append(rpts)
			n_ctrs.append(Vector3(nx, ym, z))

		for ni in range(nac_defs.size() - 1):
			var r0: Array = n_rings[ni]
			var r1: Array = n_rings[ni + 1]
			var ctr := (n_ctrs[ni] + n_ctrs[ni + 1]) * 0.5
			var zone: int = int(nac_defs[ni][5])
			for k in range(N_SEGS):
				var kn := (k + 1) % N_SEGS
				var p00: Vector3 = r0[k]
				var p01: Vector3 = r0[kn]
				var p11: Vector3 = r1[kn]
				var p10: Vector3 = r1[k]
				var mid := (p00 + p01 + p11 + p10) * 0.25
				var col: Color
				if zone == 1:
					col = c_titanium
				elif zone == 2:
					col = c_heat
				else:
					col = c_belly if mid.y < 1.98 else _sample_camo_upper(mid, pal)
				_st_quad_outward(st, p00, p01, p11, p10, col, mid - ctr)

		# Close aft engine shroud bulkhead behind nozzle socket (dark recess)
		var cb: Vector3 = n_ctrs[nac_defs.size() - 1]
		var r_end: Array = n_rings[nac_defs.size() - 1]
		for k in range(N_SEGS):
			var kn := (k + 1) % N_SEGS
			_st_tri_outward(st, cb, r_end[kn], r_end[k], c_duct, Vector3.BACK)

		# Outer tailboom shoulder fairing supporting twin vertical fins & taileron spindle
		_st_box(st, Vector3(side * 1.64, 2.08, 5.15), Vector3(0.42, 0.52, 3.85), c_slate)
		# Titanium taileron spindle housing boss at |X| = 1.80, Z = +6.68
		_st_cyl(st, Vector3(side * 1.78, 1.98, 6.68), 0.16, 0.16, 0.20, c_titanium, 10, Vector3(0.0, 0.0, PI * 0.5))

		# Iconic Su-30MK2 Swept Ventral Stabilizing Fin under each nacelle (clears runway during 12.5 deg rotation!)
		var vf_x := side * 1.54
		_st_fin_at_x(
			st,
			vf_x, 1.42, 3.35, 6.10, 0.055,
			vf_x + side * 0.08, 1.08, 4.15, 6.20, 0.025,
			c_belly, c_gunmetal
		)


# ==============================================================================
# 1D. 42-DEGREE SWEPT 3D AIRFOIL MAIN WINGS + SLATS + SORBTSIYA ECM PODS
# ==============================================================================

static func _get_wing_stations() -> Array[Array]:
	# [abs_x, y_mid, z_le, z_te, half_thick]
	# Leading edge sweep = atan2(3.47 - (-0.90), 7.20 - 2.35) = atan2(4.37, 4.85) = 42.02 deg!
	# Wingtip at |X| = 7.20m + Sorbtsiya ECM pod radius 0.15m -> exact wingspan 14.70m ([-7.35..+7.35])!
	return [
		[1.40, 2.12, -1.25, 3.85, 0.215],
		[2.35, 2.11, -0.90, 3.95, 0.195],
		[3.35, 2.08,  0.00, 4.08, 0.172],
		[4.35, 2.05,  0.90, 4.21, 0.148],
		[5.35, 2.02,  1.80, 4.35, 0.125],
		[6.30, 1.99,  2.66, 4.49, 0.102],
		[7.20, 1.96,  3.47, 4.65, 0.084],
	]


static func _build_swept_main_wings_and_ecm(st: SurfaceTool, pal: Dictionary) -> void:
	var c_belly: Color = pal["camo_belly"]
	var c_slate: Color = pal["camo_slate"]
	var c_navy: Color = pal["camo_navy"]
	var c_dgreen: Color = pal["dielectric_green"]
	var c_radome: Color = pal["radome"]
	var c_gunmetal: Color = pal["gunmetal"]
	var c_titanium: Color = pal["titanium"]

	var wst := _get_wing_stations()
	for side: float in [-1.0, 1.0]:
		for i in range(wst.size() - 1):
			var a: Array = wst[i]
			var b: Array = wst[i + 1]
			var xa := side * float(a[0])
			var xb := side * float(b[0])
			_st_wing_camo_airfoil_seg(
				st,
				xa, float(a[1]), float(a[2]), float(a[3]), float(a[4]),
				xb, float(b[1]), float(b[2]), float(b[3]), float(b[4]),
				pal,
				c_belly,
				i >= 1
			)

		# Leading-edge droop slat seam strip & trailing-edge flaperon hinge detail
		var slat_p0 := Vector3(side * 2.40, 2.26, -0.58)
		var slat_p1 := Vector3(side * 7.12, 2.03, 3.68)
		_st_beam(st, slat_p0, slat_p1, 0.032, 0.020, c_gunmetal)

		var flap_p0 := Vector3(side * 2.40, 2.18, 3.18)
		var flap_p1 := Vector3(side * 7.05, 2.01, 4.18)
		_st_beam(st, flap_p0, flap_p1, 0.028, 0.018, c_gunmetal)

		# Underwing flaperon actuator canoe fairings (3 per wing)
		for fi in range(3):
			var frac := float(fi) / 2.0
			var fx := side * lerpf(2.85, 5.85, frac)
			var fz := lerpf(3.45, 4.10, frac)
			var fy := lerpf(1.94, 1.88, frac)
			_st_box(st, Vector3(fx, fy, fz), Vector3(0.11, 0.11, 0.68), c_belly)

		# Twin Cylindrical Wingtip Sorbtsiya-S (L005) ECM Pods (outer edge at exact |X| = 7.350m!)
		var px := side * 7.20
		var py := 1.96
		# Main cylindrical ECM pod body (Z = +2.45 .. +5.45, radius = 0.148m, mid band 0.150m -> |X|_max = 7.350m)
		_st_cyl(st, Vector3(px, py, 3.95), 0.148, 0.148, 3.00, c_slate, 12, Vector3(PI * 0.5, 0.0, 0.0))
		# Tactical dark navy midsection cooling band & mounting collar
		_st_cyl(st, Vector3(px, py, 3.95), 0.150, 0.150, 0.85, c_navy, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st, Vector3(side * 7.10, py, 4.05), Vector3(0.24, 0.10, 1.25), c_titanium)
		# Forward & aft dielectric radar radome caps on Sorbtsiya ECM pod
		_st_cyl(st, Vector3(px, py, 2.30), 0.09, 0.148, 0.32, c_radome, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_sphere(st, Vector3(px, py, 2.15), Vector3(0.09, 0.09, 0.16), c_dgreen, 10, 6)
		_st_cyl(st, Vector3(px, py, 5.60), 0.148, 0.09, 0.32, c_radome, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_sphere(st, Vector3(px, py, 5.75), Vector3(0.09, 0.09, 0.16), c_dgreen, 10, 6)


static func _st_wing_camo_airfoil_seg(
	st: SurfaceTool,
	x0: float, y0: float, z0_le: float, z0_te: float, ht0: float,
	x1: float, y1: float, z1_le: float, z1_te: float, ht1: float,
	pal: Dictionary,
	c_bot: Color,
	has_slat_trim: bool
) -> void:
	# 8-point genuine 3D NACA-like cambered airfoil section (NOT a flat card!)
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var c_le_metal: Color = pal["titanium"]

	# Upper airfoil profile: LE (0%) -> slat crest (14%) -> max camber (35%) -> aft camber (68%) -> TE (100%)
	var a0 := Vector3(x0, y0, z0_le)
	var a1 := Vector3(x0, y0 + ht0 * 0.72, z0_le + c0 * 0.14)
	var a2 := Vector3(x0, y0 + ht0 * 1.00, z0_le + c0 * 0.35)
	var a3 := Vector3(x0, y0 + ht0 * 0.62, z0_le + c0 * 0.68)
	var a4 := Vector3(x0, y0, z0_te)
	# Lower airfoil profile
	var a5 := Vector3(x0, y0 - ht0 * 0.42, z0_le + c0 * 0.68)
	var a6 := Vector3(x0, y0 - ht0 * 0.70, z0_le + c0 * 0.35)
	var a7 := Vector3(x0, y0 - ht0 * 0.52, z0_le + c0 * 0.14)

	var b0 := Vector3(x1, y1, z1_le)
	var b1 := Vector3(x1, y1 + ht1 * 0.72, z1_le + c1 * 0.14)
	var b2 := Vector3(x1, y1 + ht1 * 1.00, z1_le + c1 * 0.35)
	var b3 := Vector3(x1, y1 + ht1 * 0.62, z1_le + c1 * 0.68)
	var b4 := Vector3(x1, y1, z1_te)
	var b5 := Vector3(x1, y1 - ht1 * 0.42, z1_le + c1 * 0.68)
	var b6 := Vector3(x1, y1 - ht1 * 0.70, z1_le + c1 * 0.35)
	var b7 := Vector3(x1, y1 - ht1 * 0.52, z1_le + c1 * 0.14)

	var c_u1 := c_le_metal if has_slat_trim else _sample_camo_upper((a0 + b1) * 0.5, pal)
	var c_u2 := _sample_camo_upper((a1 + b2) * 0.5, pal)
	var c_u3 := _sample_camo_upper((a2 + b3) * 0.5, pal)
	var c_u4 := _sample_camo_upper((a3 + b4) * 0.5, pal)

	_st_quad_outward(st, a0, a1, b1, b0, c_u1, Vector3(0.0, 0.70, -0.70))
	_st_quad_outward(st, a1, a2, b2, b1, c_u2, Vector3(0.0, 0.96, -0.25))
	_st_quad_outward(st, a2, a3, b3, b2, c_u3, Vector3.UP)
	_st_quad_outward(st, a3, a4, b4, b3, c_u4, Vector3(0.0, 0.92, 0.38))

	_st_quad_outward(st, a0, b0, b7, a7, c_bot, Vector3(0.0, -0.70, -0.70))
	_st_quad_outward(st, a7, b7, b6, a6, c_bot, Vector3(0.0, -0.96, -0.25))
	_st_quad_outward(st, a6, b6, b5, a5, c_bot, Vector3.DOWN)
	_st_quad_outward(st, a5, b5, b4, a4, c_bot, Vector3(0.0, -0.92, 0.38))


# ==============================================================================
# 1E. TWIN SLIGHTLY CANTED VERTICAL TAILS (EXACT HEIGHT Y = 6.36m)
# ==============================================================================

static func _get_fin_stations() -> Array[Array]:
	# [y, abs_x, z_le, z_te, half_thick, is_dielectric_tip]
	# Canted ~4 deg outward from root |X|=1.62m to tip |X|=1.88m, crown exact Y = 6.36m!
	return [
		[2.38, 1.62, 3.55, 7.35, 0.145, false],
		[3.35, 1.68, 4.45, 7.66, 0.128, false],
		[4.35, 1.75, 5.36, 7.96, 0.110, false],
		[5.35, 1.82, 6.26, 8.24, 0.094, false],
		[5.96, 1.86, 6.80, 8.40, 0.082, false],
		[6.36, 1.88, 7.10, 8.46, 0.070, true],
	]


static func _build_twin_vertical_tails(st: SurfaceTool, pal: Dictionary) -> void:
	var c_dgreen: Color = pal["dielectric_green"]
	var c_gunmetal: Color = pal["gunmetal"]
	var c_metal: Color = pal["metal"]
	var c_slate: Color = pal["camo_slate"]

	var fst := _get_fin_stations()
	for side: float in [-1.0, 1.0]:
		# Forward dorsal fin fillet fairing sweeping smoothly into tailboom
		_st_fin_at_x(
			st,
			side * 1.62, 2.34, 2.75, 4.20, 0.14,
			side * 1.66, 2.95, 4.05, 4.65, 0.11,
			c_slate, c_gunmetal
		)

		for i in range(fst.size() - 1):
			var a: Array = fst[i]
			var b: Array = fst[i + 1]
			var is_tip: bool = bool(b[5])
			_st_fin_camo_seg(
				st,
				side,
				float(a[1]), float(a[0]), float(a[2]), float(a[3]), float(a[4]),
				float(b[1]), float(b[0]), float(b[2]), float(b[3]), float(b[4]),
				pal,
				is_tip
			)

		# Flat cropped Su-30MK2 dielectric green top cap closing exact Y = 6.36m
		var top_s: Array = fst[fst.size() - 1]
		var tx := side * float(top_s[1])
		var ty: float = float(top_s[0])
		var tz_le: float = float(top_s[2])
		var tz_te: float = float(top_s[3])
		var tht: float = float(top_s[4])
		var tc := tz_te - tz_le
		var p_le := Vector3(tx, ty, tz_le)
		var p_l := Vector3(tx - tht, ty, tz_le + tc * 0.34)
		var p_r := Vector3(tx + tht, ty, tz_le + tc * 0.34)
		var p_te := Vector3(tx, ty, tz_te)
		_st_tri_outward(st, p_le, p_r, p_l, c_dgreen, Vector3.UP)
		_st_tri_outward(st, p_te, p_l, p_r, c_dgreen, Vector3.UP)

		# Forward-pointing RWR / IFF fin-tip probe antennas & leading-edge dielectric panels
		_st_cyl(st, Vector3(tx, 6.24, 6.86), 0.014, 0.022, 0.56, c_metal, 6, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st, Vector3(tx, 5.15, 6.18), Vector3(0.18, 0.56, 0.16), c_dgreen, Vector3(0.68, 0.0, 0.0))

		# Rudder hinge seam lines on both faces of each vertical tail
		for fside: float in [-1.0, 1.0]:
			var off := fside * 0.088
			_st_beam(
				st,
				Vector3(side * 1.66 + off, 2.65, 6.45),
				Vector3(side * 1.85 + off * 0.75, 5.88, 7.62),
				0.022,
				0.022,
				c_gunmetal
			)


static func _st_fin_camo_seg(
	st: SurfaceTool,
	side: float,
	ax0: float, y0: float, z0_le: float, z0_te: float, ht0: float,
	ax1: float, y1: float, z1_le: float, z1_te: float, ht1: float,
	pal: Dictionary,
	is_dielectric_tip: bool
) -> void:
	var x0 := side * ax0
	var x1 := side * ax1
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var c_dgreen: Color = pal["dielectric_green"]

	var a_le := Vector3(x0, y0, z0_le)
	var a_l1 := Vector3(x0 - ht0, y0, z0_le + c0 * 0.30)
	var a_l2 := Vector3(x0 - ht0 * 0.72, y0, z0_le + c0 * 0.68)
	var a_te := Vector3(x0, y0, z0_te)
	var a_r2 := Vector3(x0 + ht0 * 0.72, y0, z0_le + c0 * 0.68)
	var a_r1 := Vector3(x0 + ht0, y0, z0_le + c0 * 0.30)

	var b_le := Vector3(x1, y1, z1_le)
	var b_l1 := Vector3(x1 - ht1, y1, z1_le + c1 * 0.30)
	var b_l2 := Vector3(x1 - ht1 * 0.72, y1, z1_le + c1 * 0.68)
	var b_te := Vector3(x1, y1, z1_te)
	var b_r2 := Vector3(x1 + ht1 * 0.72, y1, z1_le + c1 * 0.68)
	var b_r1 := Vector3(x1 + ht1, y1, z1_le + c1 * 0.30)

	var c1_col := c_dgreen if is_dielectric_tip else _sample_camo_upper((a_le + b_l1) * 0.5, pal)
	var c2_col := c_dgreen if is_dielectric_tip else _sample_camo_upper((a_l1 + b_l2) * 0.5, pal)
	var c3_col := c_dgreen if is_dielectric_tip else _sample_camo_upper((a_l2 + b_te) * 0.5, pal)

	# Port (-X) faces of this fin
	_st_quad_outward(st, a_le, b_le, b_l1, a_l1, c1_col, Vector3(-0.7, 0.0, -0.7))
	_st_quad_outward(st, a_l1, b_l1, b_l2, a_l2, c2_col, Vector3.LEFT)
	_st_quad_outward(st, a_l2, b_l2, b_te, a_te, c3_col, Vector3(-0.85, 0.0, 0.5))
	# Starboard (+X) faces of this fin
	_st_quad_outward(st, a_le, a_r1, b_r1, b_le, c1_col, Vector3(0.7, 0.0, -0.7))
	_st_quad_outward(st, a_r1, a_r2, b_r2, b_r1, c2_col, Vector3.RIGHT)
	_st_quad_outward(st, a_r2, a_te, b_te, b_r2, c3_col, Vector3(0.85, 0.0, 0.5))


# ==============================================================================
# 1F. RECESSED TANDEM 2-SEAT COCKPIT, 2x K-36DM SEATS, 2 VPAF PILOTS & WINDSCREEN
# ==============================================================================

static func _build_recessed_tandem_cockpit(st: SurfaceTool, pal: Dictionary) -> void:
	var c_tub: Color = pal["cockpit_tub"]
	var c_seat: Color = pal["seat_black"]
	var c_cush: Color = pal["seat_cushion"]
	var c_suit: Color = pal["pilot_suit"]
	var c_helm: Color = pal["helmet_white"]
	var c_visor: Color = pal["visor_dark"]
	var c_dark: Color = pal["antiglare"]
	var c_gun: Color = pal["gunmetal"]
	var c_metal: Color = pal["metal"]
	var c_gold: Color = pal["vn_gold"]

	# 1. Recessed Tandem Cockpit Tub Floor, Side Consoles & Bulkheads (Z = -6.28 .. -2.20)
	_st_box(st, Vector3(0.0, 2.06, -4.24), Vector3(0.92, 0.08, 4.06), c_tub)
	# Forward & aft cockpit pressure bulkheads
	_st_box(st, Vector3(0.0, 2.38, -6.26), Vector3(0.96, 0.62, 0.12), c_tub)
	_st_box(st, Vector3(0.0, 2.56, -2.20), Vector3(1.04, 0.96, 0.14), c_tub)
	# Inner sidewalls & angled side avionics instrument consoles
	for side: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side * 0.48, 2.44, -4.24), Vector3(0.08, 0.72, 4.04), c_tub)
		_st_box(st, Vector3(side * 0.38, 2.26, -4.24), Vector3(0.18, 0.24, 3.85), c_dark)
		# Cockpit rim sill ledges matching fuselage cutout edge cleanly
		_st_box(st, Vector3(side * 0.50, 2.74, -4.24), Vector3(0.14, 0.08, 4.06), c_gun, Vector3(-0.085, 0.0, 0.0))

	# 2. Front & Rear Stepped Instrument Coamings / Glare Shields + Center Control Sticks
	# Front pilot glare shield at Z = -5.92 (clears cockpit observer cam at (0, 3.05, -5.25)!)
	_st_box(st, Vector3(0.0, 2.60, -5.92), Vector3(0.68, 0.34, 0.42), c_dark)
	_st_box(st, Vector3(0.0, 2.79, -5.95), Vector3(0.60, 0.06, 0.46), c_dark, Vector3(0.08, 0.0, 0.0))
	# Front HUD projector housing & frame pillars (lowered -0.045m & shifted +0.06m aft -> 100% inside windscreen!)
	_st_box(st, Vector3(0.0, 2.84, -5.82), Vector3(0.22, 0.10, 0.20), c_gun)
	for sx: float in [-0.11, 0.11]:
		_st_beam(st, Vector3(sx, 2.86, -5.76), Vector3(sx, 3.055, -5.88), 0.015, 0.015, c_gun)
	# Merged bright avionics green HUD combiner open rim + reticle & twin tactical MFDs (0 extra DC, 100% clear cockpit cam!)
	var c_hud_bright: Color = pal["hud_green"]
	var c_hud_sym := Color(0.48, 1.00, 0.64)
	var c_mfd_screen := Color(0.18, 0.86, 0.42)
	var f_hud := Vector3(0.0, 2.955, -5.82)
	# Open thin HUD combiner glass frame bars (avoids solid opaque quad blocking cockpit observer cam!)
	_st_beam(st, f_hud + Vector3(-0.095, -0.080, 0.030), f_hud + Vector3(-0.095, 0.080, -0.036), 0.008, 0.008, c_hud_bright)
	_st_beam(st, f_hud + Vector3( 0.095, -0.080, 0.030), f_hud + Vector3( 0.095, 0.080, -0.036), 0.008, 0.008, c_hud_bright)
	_st_beam(st, f_hud + Vector3(-0.095,  0.080, -0.036), f_hud + Vector3( 0.095, 0.080, -0.036), 0.008, 0.008, c_hud_bright)
	_st_beam(st, f_hud + Vector3(-0.095, -0.080,  0.030), f_hud + Vector3( 0.095, -0.080, 0.030), 0.008, 0.008, c_hud_bright)
	_st_box(st, f_hud + Vector3(0.0, 0.0, 0.004), Vector3(0.072, 0.007, 0.006), c_hud_sym)
	_st_box(st, f_hud + Vector3(0.0, 0.032, -0.010), Vector3(0.046, 0.005, 0.006), c_hud_sym)
	_st_box(st, f_hud + Vector3(0.0, -0.032, 0.014), Vector3(0.046, 0.005, 0.006), c_hud_sym)
	for sx: float in [-0.17, 0.17]:
		_st_box(st, Vector3(sx, 2.63, -5.70), Vector3(0.18, 0.15, 0.015), c_mfd_screen, Vector3(-0.20, 0.0, 0.0))
	# Front center flight stick
	_st_cyl(st, Vector3(0.0, 2.34, -5.42), 0.022, 0.018, 0.38, c_gun, 6, Vector3(0.15, 0.0, 0.0))

	# Rear WSO stepped instrument coaming (+0.20m higher, Z = -4.26) + merged repeater HUD & twin MFDs
	_st_box(st, Vector3(0.0, 2.78, -4.26), Vector3(0.66, 0.38, 0.38), c_dark)
	_st_box(st, Vector3(0.0, 2.98, -4.28), Vector3(0.58, 0.06, 0.42), c_dark, Vector3(0.08, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 3.04, -4.24), Vector3(0.20, 0.08, 0.16), c_gun)
	var r_hud := Vector3(0.0, 3.145, -4.23)
	_st_beam(st, r_hud + Vector3(-0.085, -0.068, 0.024), r_hud + Vector3(-0.085, 0.068, -0.028), 0.008, 0.008, c_hud_bright)
	_st_beam(st, r_hud + Vector3( 0.085, -0.068, 0.024), r_hud + Vector3( 0.085, 0.068, -0.028), 0.008, 0.008, c_hud_bright)
	_st_beam(st, r_hud + Vector3(-0.085,  0.068, -0.028), r_hud + Vector3( 0.085, 0.068, -0.028), 0.008, 0.008, c_hud_bright)
	_st_box(st, r_hud + Vector3(0.0, 0.0, 0.002), Vector3(0.064, 0.006, 0.006), c_hud_sym)
	for sx: float in [-0.16, 0.16]:
		_st_box(st, Vector3(sx, 2.82, -4.06), Vector3(0.17, 0.15, 0.015), c_mfd_screen, Vector3(-0.20, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 2.50, -3.90), 0.022, 0.018, 0.36, c_gun, 6, Vector3(0.15, 0.0, 0.0))

	# Twin fixed aft hydraulic canopy lift jacks anchored inside rear cockpit tub (never float when canopy rotates!)
	for side: float in [-1.0, 1.0]:
		_st_beam(st, Vector3(side * 0.24, 2.50, -2.36), Vector3(side * 0.24, 2.74, -2.48), 0.036, 0.036, c_gun)
		_st_beam(st, Vector3(side * 0.24, 2.74, -2.48), Vector3(side * 0.24, 2.90, -2.56), 0.020, 0.020, c_metal)

	# 3. Two Detailed K-36DM Ejection Seats & Two VPAF Pilots (Front & Stepped Rear WSO)
	# Note: Front pilot helmet center at Z=-4.96 (front face Z=-5.10) leaves 0.15m clearance
	# behind cockpit observer camera at (0.0, 3.05, -5.25)!
	var crew_specs: Array[Array] = [
		[-4.82, 2.12], # Front Pilot (seat back Z=-4.82, floor Y=2.12 -> helmet center (0, 2.95, -4.96))
		[-3.36, 2.33], # Rear WSO (+0.21m stepped higher -> helmet center (0, 3.16, -3.50))
	]
	for cs: Array in crew_specs:
		var sz: float = float(cs[0])
		var sy: float = float(cs[1])

		# K-36DM Ejection Seat frame, tilted backrest, armored headrest box & rails
		_st_box(st, Vector3(0.0, sy + 0.14, sz - 0.12), Vector3(0.46, 0.16, 0.46), c_seat)
		_st_box(st, Vector3(0.0, sy + 0.56, sz + 0.08), Vector3(0.44, 0.78, 0.12), c_seat, Vector3(-0.22, 0.0, 0.0))
		_st_box(st, Vector3(0.0, sy + 0.96, sz + 0.17), Vector3(0.32, 0.24, 0.16), c_seat)
		_st_box(st, Vector3(0.0, sy + 0.50, sz + 0.02), Vector3(0.36, 0.56, 0.07), c_cush, Vector3(-0.22, 0.0, 0.0))
		# Twin K-36DM telescopic stabilization booms flanking headrest + yellow-black ejection pull handle
		for sx: float in [-0.18, 0.18]:
			_st_cyl(st, Vector3(sx, sy + 0.94, sz + 0.20), 0.026, 0.026, 0.34, c_metal, 6, Vector3(-0.20, 0.0, 0.0))
		_st_box(st, Vector3(0.0, sy + 0.20, sz - 0.34), Vector3(0.14, 0.05, 0.06), c_gold)

		# VPAF Pilot torso, shoulders, arms & thighs in flight suit
		_st_box(st, Vector3(0.0, sy + 0.48, sz - 0.08), Vector3(0.38, 0.44, 0.24), c_suit, Vector3(-0.18, 0.0, 0.0))
		for sx: float in [-0.13, 0.13]:
			# Harness shoulder straps
			_st_box(st, Vector3(sx * 0.75, sy + 0.52, sz - 0.18), Vector3(0.06, 0.36, 0.04), c_cush, Vector3(-0.18, 0.0, 0.0))
			# Pilot upper arms reaching forward to stick/throttle
			_st_beam(
				st,
				Vector3(sx * 1.45, sy + 0.62, sz - 0.08),
				Vector3(sx * 1.15, sy + 0.40, sz - 0.36),
				0.09,
				0.09,
				c_suit
			)
		# Crisp white ZSh-7 pilot helmet + dark smoked visor + oxygen mask
		var head_pos := Vector3(0.0, sy + 0.83, sz - 0.14)
		_st_sphere(st, head_pos, Vector3(0.13, 0.14, 0.145), c_helm, 12, 8)
		_st_sphere(st, head_pos + Vector3(0.0, 0.015, -0.055), Vector3(0.115, 0.085, 0.105), c_visor, 10, 6)
		_st_box(st, head_pos + Vector3(0.0, -0.065, -0.115), Vector3(0.08, 0.07, 0.08), c_seat)

	# 4. Fixed Front Armored Windscreen Frame + Iconic Offset OLS-30 IRST Optical Ball!
	# Windscreen bow arch at Z = -5.45 (where movable CanopyPivot front bow meets seamlessly)
	var arch_pts: Array[Vector3] = [
		Vector3(-0.50, 2.66, -5.45),
		Vector3(-0.46, 3.06, -5.45),
		Vector3(-0.28, 3.36, -5.45),
		Vector3( 0.00, 3.45, -5.45),
		Vector3( 0.28, 3.36, -5.45),
		Vector3( 0.46, 3.06, -5.45),
		Vector3( 0.50, 2.66, -5.45),
	]
	for ai in range(arch_pts.size() - 1):
		_st_beam(st, arch_pts[ai], arch_pts[ai + 1], 0.048, 0.048, c_gun)
	# Windscreen lower sill & slanted quarter-frame rails down to Z = -6.32
	for side: float in [-1.0, 1.0]:
		_st_beam(st, Vector3(side * 0.46, 2.58, -6.28), Vector3(side * 0.50, 2.66, -5.45), 0.048, 0.048, c_gun)
		_st_beam(st, Vector3(side * 0.36, 2.66, -6.22), Vector3(side * 0.30, 3.35, -5.45), 0.042, 0.042, c_gun)
	_st_beam(st, Vector3(-0.44, 2.60, -6.30), Vector3(0.44, 2.60, -6.30), 0.048, 0.048, c_gun)

	# Iconic Su-30MK2 Starboard-Offset OLS-30 IRST Laser/IR Sensor Dome right ahead of windscreen!
	_st_cyl(st, Vector3(0.18, 2.61, -6.42), 0.11, 0.095, 0.14, c_gun, 10)
	_st_sphere(st, Vector3(0.18, 2.69, -6.42), Vector3(0.095, 0.095, 0.095), c_visor, 10, 6)


# ==============================================================================
# 1G. FULL 8 UNDERWING & UNDER-INTAKE WEAPON PYLONS + REALISTIC ORDNANCE
#     2x R-73 (outer), 2x R-77 (mid), 2x Kh-31A (inner), 2x R-27ER (under-intake)
# ==============================================================================

static func _build_ordnance_8_stations(st: SurfaceTool, pal: Dictionary) -> void:
	for side: float in [-1.0, 1.0]:
		# 1. Outer Wing Station: R-73 Archer IR AAM (|X| = 5.65m; py_top = 2.005 seated into wingbox, py_bot = 1.630)
		_build_pylon(st, Vector3(side * 5.65, 1.8175, 3.15), 0.10, 0.375, 1.55, pal)
		_build_missile_r73(st, Vector3(side * 5.65, 1.54, 3.15), pal)

		# 2. Mid Wing Station: R-77 Adder BVR AAM with black lattice tail fins (|X| = 4.35m; py_top = 2.025, shoe bot 1.5425)
		_build_pylon(st, Vector3(side * 4.35, 1.7975, 2.45), 0.12, 0.455, 2.10, pal)
		_build_missile_r77(st, Vector3(side * 4.35, 1.445, 2.45), pal)

		# 3. Inner Wing Station: Kh-31A Supersonic Anti-Ship Missile (|X| = 2.95m; py_top = 2.045, AKU-58 shoe bot 1.4825)
		_build_pylon(st, Vector3(side * 2.95, 1.7775, 1.65), 0.16, 0.535, 2.65, pal)
		_build_missile_kh31a(st, Vector3(side * 2.95, 1.305, 1.65), pal)

		# 4. Under-Intake Station: R-27ER Alamo Extended-Range AAM (|X| = 1.18m)
		_build_pylon(st, Vector3(side * 1.18, 1.16, -0.10), 0.13, 0.24, 2.40, pal)
		_build_missile_r27er(st, Vector3(side * 1.18, 0.90, -0.10), pal)


static func _build_pylon(st: SurfaceTool, center: Vector3, width: float, height: float, length: float, pal: Dictionary) -> void:
	var c_pyl: Color = pal["pylon_grey"]
	var c_dark: Color = pal["gunmetal"]
	_st_box(st, center, Vector3(width, height, length), c_pyl)
	# Lower ejector launch rail shoe
	_st_box(st, center + Vector3(0.0, -height * 0.50, 0.0), Vector3(width * 1.25, 0.055, length * 1.06), c_dark)
	# Aerodynamic slanted leading edge fairing
	_st_box(
		st,
		center + Vector3(0.0, 0.04, -length * 0.52),
		Vector3(width * 0.85, height * 0.72, 0.28),
		c_pyl,
		Vector3(0.42, 0.0, 0.0)
	)


static func _build_missile_r73(st: SurfaceTool, ctr: Vector3, pal: Dictionary) -> void:
	var c_w: Color = pal["missile_white"]
	var c_d: Color = pal["missile_dark"]
	var c_m: Color = pal["metal"]
	# Length = 2.90m, radius = 0.085m
	_st_cyl(st, ctr, 0.085, 0.085, 2.50, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Rounded IR seeker dome nose (-Z)
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.36), 0.042, 0.085, 0.22, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_sphere(st, ctr + Vector3(0.0, 0.0, -1.46), Vector3(0.042, 0.042, 0.055), c_d, 8, 4)
	# Rear thrust-vectoring exhaust nozzle ring
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 1.32), 0.082, 0.068, 0.16, c_d, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Tactical stripe bands
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -0.78), 0.087, 0.087, 0.09, c_d, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# 4 forward canard control fins + 4 rear clipped-delta tail fins (45 deg cruciform)
	for k in range(4):
		var ang := (float(k) * 0.5 + 0.25) * PI
		var rot_f := Vector3(0.0, 0.0, ang)
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		# Forward canard
		_st_box(st, ctr + dir * 0.14 + Vector3(0.0, 0.0, -0.92), Vector3(0.16, 0.014, 0.20), c_m, rot_f)
		# Rear cruciform delta wing
		_st_box(st, ctr + dir * 0.20 + Vector3(0.0, 0.0, 0.96), Vector3(0.28, 0.016, 0.44), c_d, rot_f)


static func _build_missile_r77(st: SurfaceTool, ctr: Vector3, pal: Dictionary) -> void:
	var c_w: Color = pal["missile_white"]
	var c_d: Color = pal["missile_dark"]
	# Length = 3.60m, radius = 0.10m (White body + distinctive BLACK LATTICE tail fins!)
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 0.12), 0.10, 0.10, 2.95, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Tapered white active-radar ogive nose (-Z)
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.55), 0.055, 0.10, 0.42, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.84), 0.010, 0.055, 0.18, c_w, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Black nose collar & aft motor band
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.15), 0.102, 0.102, 0.08, c_d, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 1.62), 0.095, 0.082, 0.14, c_d, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# 4 mid-body cruciform long strake wings + 4 iconic BLACK LATTICE / WAFFLE TAIL FINS!
	for k in range(4):
		var ang := (float(k) * 0.5 + 0.25) * PI
		var rot_f := Vector3(0.0, 0.0, ang)
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		var tan_v := Vector3(-sin(ang), cos(ang), 0.0)

		# Mid-body long low-aspect cruciform wing
		_st_box(st, ctr + dir * 0.18 + Vector3(0.0, 0.0, 0.05), Vector3(0.22, 0.018, 1.18), c_w, rot_f)

		# Iconic R-77 Black Lattice Grid Tail Fin (open rectangular frame + internal grid crossbars!)
		var l_base := ctr + dir * 0.22 + Vector3(0.0, 0.0, 1.48)
		# Outer rectangular lattice frame (radial span 0.26m x tangential width 0.20m)
		_st_box(st, l_base + dir * 0.12, Vector3(0.022, 0.20, 0.10), c_d, rot_f)
		_st_box(st, l_base - dir * 0.11, Vector3(0.022, 0.20, 0.10), c_d, rot_f)
		_st_box(st, l_base + tan_v * 0.095, Vector3(0.25, 0.022, 0.10), c_d, rot_f)
		_st_box(st, l_base - tan_v * 0.095, Vector3(0.25, 0.022, 0.10), c_d, rot_f)
		# Internal lattice grid ribs
		_st_box(st, l_base, Vector3(0.24, 0.016, 0.09), c_d, rot_f)
		_st_box(st, l_base, Vector3(0.016, 0.19, 0.09), c_d, rot_f)


static func _build_missile_kh31a(st: SurfaceTool, ctr: Vector3, pal: Dictionary) -> void:
	var c_w: Color = pal["missile_white"]
	var c_r: Color = pal["kh31_red"]
	var c_d: Color = pal["missile_dark"]
	var c_m: Color = pal["metal"]
	# Massive supersonic Kh-31A Anti-Ship Missile: length = 4.70m, radius = 0.18m
	# White body + bright RED seeker nose + 4 cruciform ramjet air intakes!
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 0.25), 0.18, 0.18, 3.45, c_w, 12, Vector3(PI * 0.5, 0.0, 0.0))
	# Red active-radar seeker ogive nose cone (-Z)
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.78), 0.105, 0.18, 0.62, c_r, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -2.24), 0.012, 0.105, 0.34, c_r, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Metallic seeker bulkhead collar + dark ramjet exhaust tailcone
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.46), 0.184, 0.184, 0.08, c_m, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 2.15), 0.18, 0.135, 0.38, c_d, 12, Vector3(PI * 0.5, 0.0, 0.0))

	# 4 Cruciform Ramjet Air Intakes + 4 Mid Wings + 4 Aft Control Fins (45/135/225/315 deg)
	for k in range(4):
		var ang := (float(k) * 0.5 + 0.25) * PI
		var rot_f := Vector3(0.0, 0.0, ang)
		var dir := Vector3(cos(ang), sin(ang), 0.0)

		# Iconic Kh-31A Side-Mounted Ramjet Intake Duct + dark front intake scoop opening!
		_st_box(st, ctr + dir * 0.22 + Vector3(0.0, 0.0, 0.62), Vector3(0.14, 0.13, 2.05), c_w, rot_f)
		_st_box(st, ctr + dir * 0.23 + Vector3(0.0, 0.0, -0.40), Vector3(0.11, 0.10, 0.14), c_d, rot_f)
		# Forward shock-cone inlet spike protruding from each ramjet duct
		_st_box(st, ctr + dir * 0.22 + Vector3(0.0, 0.0, -0.52), Vector3(0.07, 0.07, 0.18), c_m, rot_f)

		# Mid-body cruciform stabilizing wings
		_st_box(st, ctr + dir * 0.36 + Vector3(0.0, 0.0, 0.55), Vector3(0.32, 0.022, 0.62), c_w, rot_f)
		# Aft cruciform control fins
		_st_box(st, ctr + dir * 0.32 + Vector3(0.0, 0.0, 1.90), Vector3(0.26, 0.020, 0.38), c_d, rot_f)


static func _build_missile_r27er(st: SurfaceTool, ctr: Vector3, pal: Dictionary) -> void:
	var c_w: Color = pal["missile_white"]
	var c_d: Color = pal["missile_dark"]
	var c_m: Color = pal["metal"]
	# Extended-range R-27ER Alamo AAM: length = 4.70m, radius = 0.13m (wider booster aft)
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -0.55), 0.115, 0.115, 2.05, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 1.25), 0.132, 0.132, 1.75, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Tapered booster transition collar
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 0.42), 0.115, 0.132, 0.16, c_d, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Long pointed semi-active radar radome nose (-Z)
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -1.92), 0.058, 0.115, 0.72, c_w, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, ctr + Vector3(0.0, 0.0, -2.42), 0.010, 0.058, 0.28, c_m, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Motor nozzle cap
	_st_cyl(st, ctr + Vector3(0.0, 0.0, 2.20), 0.128, 0.102, 0.16, c_d, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# 4 forward destabilizer strakes + 4 iconic large mid butterfly control fins + 4 rear wings
	for k in range(4):
		var ang := (float(k) * 0.5 + 0.25) * PI
		var rot_f := Vector3(0.0, 0.0, ang)
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		# Small forward destabilizer strakes
		_st_box(st, ctr + dir * 0.16 + Vector3(0.0, 0.0, -1.25), Vector3(0.11, 0.015, 0.28), c_d, rot_f)
		# Iconic R-27 large mid-body reverse-tapered butterfly control fins
		_st_box(st, ctr + dir * 0.28 + Vector3(0.0, 0.0, 0.08), Vector3(0.36, 0.020, 0.54), c_w, rot_f)
		# Rear cruciform stabilizing wings
		_st_box(st, ctr + dir * 0.25 + Vector3(0.0, 0.0, 1.82), Vector3(0.28, 0.020, 0.52), c_d, rot_f)


# ==============================================================================
# 1H. VPAF INSIGNIA (UPPER WINGS + VERTICAL FINS) & VECTOR TAIL NUMBERS
# ==============================================================================

static func _build_vpaf_insignia_and_numbers(st: SurfaceTool, pal: Dictionary, tail_num: String) -> void:
	var c_red: Color = pal["vn_red"]
	var c_gold: Color = pal["vn_gold"]
	var c_num: Color = pal["num_gold"]
	var c_num_sh: Color = pal["num_shadow"]

	# 1. Both Upper Wings VPAF Insignia (Yellow Star on Red Disc + Flanking Red-Yellow Bars)
	# Every vertex conforms directly to exact curved wing upper surface _wing_upper_y_at(absf(x), z) + 0.008..0.019!
	for side: float in [-1.0, 1.0]:
		var wx := side * 4.65
		var wz := 2.68
		var w_nrm := Vector3(side * 0.03, 0.999, 0.0).normalized()
		_st_draw_wing_vpaf_insignia(st, wx, wz, w_nrm, 0.52, c_red, c_gold)

	# 2. Both Outer Vertical Tail Faces: Surface-Conforming VPAF Insignia (upper) + Raised Vector Tail Number (mid)
	for side: float in [-1.0, 1.0]:
		var fin_nrm := Vector3(side * 0.999, -0.046, 0.0).normalized()
		var fin_axis_u := Vector3(0.0, 0.0, -side) # Reads left-to-right from outside on both sides!
		var fin_axis_v := Vector3(0.0, 1.0, 0.0)

		# Upper vertical fin VPAF insignia conformed to tapered fin airfoil (Y = 5.42, Z = +7.34)
		_st_draw_fin_vpaf_insignia(st, side, 5.42, 7.34, fin_nrm, 0.30, c_red, c_gold)

		# Mid vertical fin crisp raised vector tail number ("8581" / "8582") conformed to exact fin thickness at (y, z) + 0.008!
		var fin_ctr := Vector3(0.0, 4.18, 6.62)
		_st_draw_conformed_numeral_string(
			st, tail_num,
			fin_ctr - fin_axis_v * 0.018 + fin_axis_u * 0.014,
			fin_axis_u, fin_axis_v, fin_nrm,
			0.58, 0.31, 0.075, c_num_sh,
			side, "fin", 0.008
		)
		_st_draw_conformed_numeral_string(
			st, tail_num,
			fin_ctr,
			fin_axis_u, fin_axis_v, fin_nrm,
			0.58, 0.31, 0.075, c_num,
			side, "fin", 0.011
		)

	# 3. Both Forward Nose Sides: Crisp Raised Vector Tail Number ("8581" / "8582")
	# Every vertex conforms directly to superellipse nose fuselage radius at (y, z) + 0.008!
	for side: float in [-1.0, 1.0]:
		var n_nrm := Vector3(side * 0.989, 0.0, -0.146).normalized()
		var n_u := Vector3(0.0, 0.0, -side) # Reads left-to-right from outside on both Port & Starboard!
		var n_v := Vector3(0.0, 1.0, 0.0)
		var nose_ctr := Vector3(0.0, 1.96, -6.10)
		_st_draw_conformed_numeral_string(
			st, tail_num,
			nose_ctr - n_v * 0.012 + n_u * 0.010,
			n_u, n_v, n_nrm,
			0.34, 0.19, 0.050, c_num_sh,
			side, "nose", 0.008
		)
		_st_draw_conformed_numeral_string(
			st, tail_num,
			nose_ctr,
			n_u, n_v, n_nrm,
			0.34, 0.19, 0.050, c_num,
			side, "nose", 0.011
		)


static func _wing_upper_y_at(abs_x: float, z: float) -> float:
	var wst := _get_wing_stations()
	var ax := clampf(abs_x, float(wst[0][0]), float(wst[wst.size() - 1][0]))
	for i in range(wst.size() - 1):
		var x0: float = float(wst[i][0])
		var x1: float = float(wst[i + 1][0])
		if ax >= x0 and ax <= x1:
			var t := clampf((ax - x0) / maxf(x1 - x0, 0.001), 0.0, 1.0)
			var ym := lerpf(float(wst[i][1]), float(wst[i + 1][1]), t)
			var zle := lerpf(float(wst[i][2]), float(wst[i + 1][2]), t)
			var zte := lerpf(float(wst[i][3]), float(wst[i + 1][3]), t)
			var ht := lerpf(float(wst[i][4]), float(wst[i + 1][4]), t)
			var cf := clampf((z - zle) / maxf(zte - zle, 0.01), 0.0, 1.0)
			var h_mult := 1.0
			if cf < 0.14:
				h_mult = lerpf(0.0, 0.72, cf / 0.14)
			elif cf < 0.35:
				h_mult = lerpf(0.72, 1.0, (cf - 0.14) / 0.21)
			elif cf < 0.68:
				h_mult = lerpf(1.0, 0.62, (cf - 0.35) / 0.33)
			else:
				h_mult = lerpf(0.62, 0.0, (cf - 0.68) / 0.32)
			return ym + ht * h_mult
	return 2.15


static func _fin_outer_abs_x_at(y: float, z: float) -> float:
	var fst := _get_fin_stations()
	var cy := clampf(y, float(fst[0][0]), float(fst[fst.size() - 1][0]))
	for i in range(fst.size() - 1):
		var y0: float = float(fst[i][0])
		var y1: float = float(fst[i + 1][0])
		if cy >= y0 and cy <= y1:
			var t := clampf((cy - y0) / maxf(y1 - y0, 0.001), 0.0, 1.0)
			var cx := lerpf(float(fst[i][1]), float(fst[i + 1][1]), t)
			var zle := lerpf(float(fst[i][2]), float(fst[i + 1][2]), t)
			var zte := lerpf(float(fst[i][3]), float(fst[i + 1][3]), t)
			var ht := lerpf(float(fst[i][4]), float(fst[i + 1][4]), t)
			var cf := clampf((z - zle) / maxf(zte - zle, 0.01), 0.0, 1.0)
			var thick_m := 0.0
			if cf < 0.30:
				thick_m = lerpf(0.0, 1.0, cf / 0.30)
			elif cf < 0.68:
				thick_m = lerpf(1.0, 0.72, (cf - 0.30) / 0.38)
			else:
				thick_m = lerpf(0.72, 0.0, (cf - 0.68) / 0.32)
			return cx + ht * thick_m
	return 1.80


static func _fuselage_outer_abs_x_at(y: float, z: float) -> float:
	var stations := _get_fuselage_stations()
	var cz := clampf(z, float(stations[0][0]), float(stations[stations.size() - 1][0]))
	for i in range(stations.size() - 1):
		var z0: float = float(stations[i][0])
		var z1: float = float(stations[i + 1][0])
		if cz >= z0 and cz <= z1:
			var t := clampf((cz - z0) / maxf(z1 - z0, 0.0001), 0.0, 1.0)
			var yb := lerpf(float(stations[i][1]), float(stations[i + 1][1]), t)
			var yt := lerpf(float(stations[i][2]), float(stations[i + 1][2]), t)
			var hw := lerpf(float(stations[i][3]), float(stations[i + 1][3]), t)
			var pwr := lerpf(float(stations[i][4]), float(stations[i + 1][4]), t)
			var ym := (yb + yt) * 0.5
			var hh := maxf((yt - yb) * 0.5, 0.001)
			var ny := clampf(absf(y - ym) / hh, 0.0, 0.995)
			return hw * pow(maxf(1.0 - pow(ny, pwr), 0.0), 1.0 / pwr)
	return 0.64


static func _wing_pt(x: float, z: float, y_off: float) -> Vector3:
	return Vector3(x, _wing_upper_y_at(absf(x), z) + y_off, z)


static func _st_draw_wing_vpaf_insignia(
	st: SurfaceTool,
	cx: float,
	cz: float,
	nrm: Vector3,
	rad: float,
	c_red: Color,
	c_gold: Color
) -> void:
	# 1. Flanking Red-Yellow Horizontal Bars (subdivided into 4 quads along X to drape smoothly over wing camber!)
	var bar_in := rad * 0.72
	var bar_out := rad * 1.82
	var bar_hh := rad * 0.23
	var str_hh := rad * 0.08
	const BAR_SUBS := 4
	for dir: float in [-1.0, 1.0]:
		for si in range(BAR_SUBS):
			var u0 := lerpf(dir * bar_in, dir * bar_out, float(si) / float(BAR_SUBS))
			var u1 := lerpf(dir * bar_in, dir * bar_out, float(si + 1) / float(BAR_SUBS))
			var x0 := cx + u0
			var x1 := cx + u1
			_st_quad_outward(
				st,
				_wing_pt(x0, cz + bar_hh, 0.008),
				_wing_pt(x0, cz - bar_hh, 0.008),
				_wing_pt(x1, cz - bar_hh, 0.008),
				_wing_pt(x1, cz + bar_hh, 0.008),
				c_red, nrm
			)
			_st_quad_outward(
				st,
				_wing_pt(x0, cz + str_hh, 0.011),
				_wing_pt(x0, cz - str_hh, 0.011),
				_wing_pt(x1, cz - str_hh, 0.011),
				_wing_pt(x1, cz + str_hh, 0.011),
				c_gold, nrm
			)

	# 2. Crimson Red Disc (16-gon conformed vertex-by-vertex to wing camber)
	const DISC_SEGS := 16
	var d_ctr := _wing_pt(cx, cz, 0.013)
	for i in range(DISC_SEGS):
		var a0 := (float(i) / float(DISC_SEGS)) * TAU
		var a1 := (float(i + 1) / float(DISC_SEGS)) * TAU
		var pa := _wing_pt(cx + cos(a0) * rad, cz - sin(a0) * rad, 0.013)
		var pb := _wing_pt(cx + cos(a1) * rad, cz - sin(a1) * rad, 0.013)
		_st_tri_outward(st, d_ctr, pa, pb, c_red, nrm)

	# 3. Crisp Gold Outer Ring
	var r_in := rad * 0.83
	var r_out := rad * 0.94
	for i in range(DISC_SEGS):
		var a0 := (float(i) / float(DISC_SEGS)) * TAU
		var a1 := (float(i + 1) / float(DISC_SEGS)) * TAU
		var i0 := _wing_pt(cx + cos(a0) * r_in, cz - sin(a0) * r_in, 0.016)
		var i1 := _wing_pt(cx + cos(a1) * r_in, cz - sin(a1) * r_in, 0.016)
		var o1 := _wing_pt(cx + cos(a1) * r_out, cz - sin(a1) * r_out, 0.016)
		var o0 := _wing_pt(cx + cos(a0) * r_out, cz - sin(a0) * r_out, 0.016)
		_st_quad_outward(st, i0, o0, o1, i1, c_gold, nrm)

	# 4. Bold 5-Pointed Gold Star
	var star_ctr := _wing_pt(cx, cz, 0.019)
	var r_out_s := rad * 0.72
	var r_in_s := rad * 0.28
	var s_pts: Array[Vector3] = []
	for i in range(10):
		var ang := PI * 0.5 + (float(i) / 10.0) * TAU
		var sr := r_out_s if (i % 2 == 0) else r_in_s
		s_pts.append(_wing_pt(cx + cos(ang) * sr, cz - sin(ang) * sr, 0.019))
	for i in range(10):
		var inext := (i + 1) % 10
		_st_tri_outward(st, star_ctr, s_pts[i], s_pts[inext], c_gold, nrm)


static func _fin_pt(side: float, y: float, z: float, x_off: float) -> Vector3:
	return Vector3(side * (_fin_outer_abs_x_at(y, z) + x_off), y, z)


static func _st_draw_fin_vpaf_insignia(
	st: SurfaceTool,
	side: float,
	cy: float,
	cz: float,
	nrm: Vector3,
	rad: float,
	c_red: Color,
	c_gold: Color
) -> void:
	# Horizontal axis along Z (-side reads left-to-right), vertical axis along Y; every vertex hugs fin airfoil!
	var bar_in := rad * 0.72
	var bar_out := rad * 1.82
	var bar_hh := rad * 0.23
	var str_hh := rad * 0.08
	const BAR_SUBS := 4
	for dir: float in [-1.0, 1.0]:
		for si in range(BAR_SUBS):
			var u0 := lerpf(dir * bar_in, dir * bar_out, float(si) / float(BAR_SUBS))
			var u1 := lerpf(dir * bar_in, dir * bar_out, float(si + 1) / float(BAR_SUBS))
			var z0 := cz - side * u0
			var z1 := cz - side * u1
			_st_quad_outward(
				st,
				_fin_pt(side, cy - bar_hh, z0, 0.008),
				_fin_pt(side, cy + bar_hh, z0, 0.008),
				_fin_pt(side, cy + bar_hh, z1, 0.008),
				_fin_pt(side, cy - bar_hh, z1, 0.008),
				c_red, nrm
			)
			_st_quad_outward(
				st,
				_fin_pt(side, cy - str_hh, z0, 0.010),
				_fin_pt(side, cy + str_hh, z0, 0.010),
				_fin_pt(side, cy + str_hh, z1, 0.010),
				_fin_pt(side, cy - str_hh, z1, 0.010),
				c_gold, nrm
			)

	const DISC_SEGS := 16
	var d_ctr := _fin_pt(side, cy, cz, 0.012)
	for i in range(DISC_SEGS):
		var a0 := (float(i) / float(DISC_SEGS)) * TAU
		var a1 := (float(i + 1) / float(DISC_SEGS)) * TAU
		var pa := _fin_pt(side, cy + sin(a0) * rad, cz - side * cos(a0) * rad, 0.012)
		var pb := _fin_pt(side, cy + sin(a1) * rad, cz - side * cos(a1) * rad, 0.012)
		_st_tri_outward(st, d_ctr, pa, pb, c_red, nrm)

	var r_in := rad * 0.83
	var r_out := rad * 0.94
	for i in range(DISC_SEGS):
		var a0 := (float(i) / float(DISC_SEGS)) * TAU
		var a1 := (float(i + 1) / float(DISC_SEGS)) * TAU
		var i0 := _fin_pt(side, cy + sin(a0) * r_in, cz - side * cos(a0) * r_in, 0.014)
		var i1 := _fin_pt(side, cy + sin(a1) * r_in, cz - side * cos(a1) * r_in, 0.014)
		var o1 := _fin_pt(side, cy + sin(a1) * r_out, cz - side * cos(a1) * r_out, 0.014)
		var o0 := _fin_pt(side, cy + sin(a0) * r_out, cz - side * cos(a0) * r_out, 0.014)
		_st_quad_outward(st, i0, o0, o1, i1, c_gold, nrm)

	var star_ctr := _fin_pt(side, cy, cz, 0.016)
	var r_out_s := rad * 0.72
	var r_in_s := rad * 0.28
	var s_pts: Array[Vector3] = []
	for i in range(10):
		var ang := PI * 0.5 + (float(i) / 10.0) * TAU
		var sr := r_out_s if (i % 2 == 0) else r_in_s
		s_pts.append(_fin_pt(side, cy + sin(ang) * sr, cz - side * cos(ang) * sr, 0.016))
	for i in range(10):
		var inext := (i + 1) % 10
		_st_tri_outward(st, star_ctr, s_pts[i], s_pts[inext], c_gold, nrm)


static func _conform_side_pt(p: Vector3, side: float, surf_mode: String, surf_off: float) -> Vector3:
	if surf_mode == "fin":
		return Vector3(side * (_fin_outer_abs_x_at(p.y, p.z) + surf_off), p.y, p.z)
	return Vector3(side * (_fuselage_outer_abs_x_at(p.y, p.z) + surf_off), p.y, p.z)


static func _st_draw_conformed_numeral_string(
	st: SurfaceTool,
	text: String,
	center: Vector3,
	axis_u: Vector3,
	axis_v: Vector3,
	nrm: Vector3,
	char_h: float,
	char_w: float,
	gap: float,
	col: Color,
	side: float,
	surf_mode: String,
	surf_off: float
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
		_st_draw_conformed_stencil_digit(st, ch, origin, axis_u, axis_v, nrm, char_w, char_h, col, side, surf_mode, surf_off)


static func _st_draw_conformed_stencil_digit(
	st: SurfaceTool,
	ch: String,
	origin: Vector3,
	axis_u: Vector3,
	axis_v: Vector3,
	nrm: Vector3,
	w: float,
	h: float,
	col: Color,
	side: float,
	surf_mode: String,
	surf_off: float
) -> void:
	var t := 0.22
	var tv := 0.15
	var bars: Array[Array] = []
	match ch:
		"0":
			bars = [[0.0, 1.0 - tv, 1.0, 1.0], [0.0, 0.0, 1.0, tv], [0.0, 0.0, t, 1.0], [1.0 - t, 0.0, 1.0, 1.0]]
		"1":
			bars = [[0.42, 0.0, 0.42 + t, 1.0], [0.16, 0.78, 0.42 + t, 0.93], [0.14, 0.0, 0.88, tv]]
		"2":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0], [1.0 - t, 0.48, 1.0, 1.0],
				[0.0, 0.45, 1.0, 0.45 + tv], [0.0, 0.0, t, 0.55], [0.0, 0.0, 1.0, tv],
			]
		"3":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0], [0.15, 0.45, 1.0, 0.45 + tv],
				[0.0, 0.0, 1.0, tv], [1.0 - t, 0.0, 1.0, 1.0],
			]
		"4":
			bars = [[0.0, 0.42, t, 1.0], [0.0, 0.42, 1.0, 0.42 + tv], [0.72, 0.0, 0.72 + t, 1.0]]
		"5":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0], [0.0, 0.45, t, 1.0],
				[0.0, 0.45, 1.0, 0.45 + tv], [1.0 - t, 0.0, 1.0, 0.56], [0.0, 0.0, 1.0, tv],
			]
		"6":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0], [0.0, 0.0, t, 1.0],
				[0.0, 0.45, 1.0, 0.45 + tv], [1.0 - t, 0.0, 1.0, 0.55], [0.0, 0.0, 1.0, tv],
			]
		"7":
			bars = [[0.0, 1.0 - tv, 1.0, 1.0], [1.0 - t, 0.0, 1.0, 1.0]]
		"8":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0], [0.0, 0.45, 1.0, 0.45 + tv],
				[0.0, 0.0, 1.0, tv], [0.0, 0.0, t, 1.0], [1.0 - t, 0.0, 1.0, 1.0],
			]
		"9":
			bars = [
				[0.0, 1.0 - tv, 1.0, 1.0], [0.0, 0.45, 1.0, 0.45 + tv],
				[0.0, 0.0, 1.0, tv], [0.0, 0.45, t, 1.0], [1.0 - t, 0.0, 1.0, 1.0],
			]
		"-":
			bars = [[0.15, 0.44, 0.85, 0.56]]
		_:
			return

	for b: Array in bars:
		var u0: float = float(b[0]) * w
		var v0: float = float(b[1]) * h
		var u1: float = float(b[2]) * w
		var v1: float = float(b[3]) * h
		var du := u1 - u0
		var dv := v1 - v0
		var sub_u: int = 3 if du >= dv else 1
		var sub_v: int = 3 if dv > du else 1
		for iu in range(sub_u):
			var su0 := lerpf(u0, u1, float(iu) / float(sub_u))
			var su1 := lerpf(u0, u1, float(iu + 1) / float(sub_u))
			for iv in range(sub_v):
				var sv0 := lerpf(v0, v1, float(iv) / float(sub_v))
				var sv1 := lerpf(v0, v1, float(iv + 1) / float(sub_v))
				var p0 := _conform_side_pt(origin + axis_u * su0 + axis_v * sv0, side, surf_mode, surf_off)
				var p1 := _conform_side_pt(origin + axis_u * su0 + axis_v * sv1, side, surf_mode, surf_off)
				var p2 := _conform_side_pt(origin + axis_u * su1 + axis_v * sv1, side, surf_mode, surf_off)
				var p3 := _conform_side_pt(origin + axis_u * su1 + axis_v * sv0, side, surf_mode, surf_off)
				_st_quad_outward(st, p0, p1, p2, p3, col, nrm)


# ==============================================================================
# 3. FIXED WINDSCREEN GLASS + AFT-HINGED BUBBLE CANOPY FRAME & TRANSLUCENT GLASS
# ==============================================================================

static func _get_or_build_windscreen_glass_mesh() -> ArrayMesh:
	if _shared_meshes.has("windscreen_glass"):
		return _shared_meshes["windscreen_glass"] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tint := Color(0.86, 0.80, 0.56, 1.0)

	# Lofted curved front armored windscreen from Z = -6.30 sill to Z = -5.45 arch bow
	var ws_st: Array[Array] = [
		[-6.30, 2.58, 2.66, 0.44],
		[-5.92, 2.62, 3.12, 0.47],
		[-5.45, 2.66, 3.45, 0.50],
	]
	_build_canopy_arch_loft(st, ws_st, 12, c_tint)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_canopy_glass_mat())
	_shared_meshes["windscreen_glass"] = mesh
	return mesh


static func _get_canopy_local_stations() -> Array[Array]:
	# Local to CANOPY_PIVOT_POS (0.0, 3.04, -2.18)
	# [z_local, y_sill_local, y_crown_local, half_w]
	return [
		[-3.27, -0.38, 0.41, 0.50], # Front bow meeting fixed windscreen at Z_world = -5.45
		[-2.62, -0.33, 0.53, 0.52], # Over front pilot
		[-1.72, -0.25, 0.58, 0.52], # Peak teardrop crown over tandem WSO
		[-0.86, -0.15, 0.45, 0.46], # Sloping down aft of WSO
		[ 0.00,  0.00, 0.08, 0.34], # Aft hinge at Z_world = -2.18, Y_world = 3.04
	]


static func _get_or_build_canopy_frame_mesh() -> ArrayMesh:
	if _shared_meshes.has("canopy_frame"):
		return _shared_meshes["canopy_frame"] as ArrayMesh

	var pal := _get_palette()
	var c_frame: Color = pal["gunmetal"]
	var c_camo: Color = pal["camo_navy"]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var cst := _get_canopy_local_stations()
	# Left & right lower canopy sill rails
	for side: float in [-1.0, 1.0]:
		for i in range(cst.size() - 1):
			var a: Array = cst[i]
			var b: Array = cst[i + 1]
			_st_beam(
				st,
				Vector3(side * float(a[3]), float(a[1]), float(a[0])),
				Vector3(side * float(b[3]), float(b[1]), float(b[0])),
				0.052, 0.056, c_frame
			)

	# Front bow hoop, central divider hoop (between front & rear cockpit), & rear hinge arch
	for idx: int in [0, 2, 4]:
		var sd: Array = cst[idx]
		var zl: float = float(sd[0])
		var ys: float = float(sd[1])
		var yc: float = float(sd[2])
		var hw: float = float(sd[3])
		var hh := maxf(yc - ys, 0.06)
		const SEGS := 10
		for k in range(SEGS):
			var a0 := lerpf(-PI * 0.5, PI * 0.5, float(k) / float(SEGS))
			var a1 := lerpf(-PI * 0.5, PI * 0.5, float(k + 1) / float(SEGS))
			var p0 := Vector3(sin(a0) * hw, ys + cos(a0) * hh, zl)
			var p1 := Vector3(sin(a1) * hw, ys + cos(a1) * hh, zl)
			_st_beam(st, p0, p1, 0.044, 0.044, c_frame)

	# Aft turtleback hinge fairing cap (hydraulic lift jacks are fixed inside static cockpit tub -> 0 floating struts!)
	_st_box(st, Vector3(0.0, 0.04, -0.18), Vector3(0.64, 0.14, 0.42), c_camo)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_airframe_mat())
	_shared_meshes["canopy_frame"] = mesh
	return mesh


static func _get_or_build_canopy_glass_mesh() -> ArrayMesh:
	if _shared_meshes.has("canopy_glass"):
		return _shared_meshes["canopy_glass"] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tint := Color(0.92, 0.84, 0.58, 1.0)
	_build_canopy_arch_loft(st, _get_canopy_local_stations(), 14, c_tint)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_canopy_glass_mat())
	_shared_meshes["canopy_glass"] = mesh
	return mesh


static func _build_canopy_arch_loft(st: SurfaceTool, stations: Array[Array], arc_segs: int, col: Color) -> void:
	var rings: Array[Array] = []
	for sd: Array in stations:
		var z: float = float(sd[0])
		var ys: float = float(sd[1])
		var yc: float = float(sd[2])
		var hw: float = float(sd[3])
		var hh := maxf(yc - ys, 0.04)
		var pts: Array[Vector3] = []
		for k in range(arc_segs + 1):
			var a := lerpf(-PI * 0.5, PI * 0.5, float(k) / float(arc_segs))
			pts.append(Vector3(sin(a) * hw, ys + cos(a) * hh, z))
		rings.append(pts)

	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var ys_mid := (float(stations[i][1]) + float(stations[i + 1][1])) * 0.5
		var z_mid := (float(stations[i][0]) + float(stations[i + 1][0])) * 0.5
		var ctr := Vector3(0.0, ys_mid - 0.15, z_mid)
		for k in range(arc_segs):
			var p00: Vector3 = r0[k]
			var p01: Vector3 = r0[k + 1]
			var p11: Vector3 = r1[k + 1]
			var p10: Vector3 = r1[k]
			var mid := (p00 + p01 + p11 + p10) * 0.25
			_st_quad_outward(st, p00, p01, p11, p10, col, mid - ctr)


# ==============================================================================
# 4. PORT-SIDE YELLOW-RED BOARDING LADDER (RESTS ON Y = 0.000)
# ==============================================================================

static func _get_or_build_ladder_mesh() -> ArrayMesh:
	if _shared_meshes.has("ladder"):
		return _shared_meshes["ladder"] as ArrayMesh

	var pal := _get_palette()
	var c_yel: Color = pal["ladder_yellow"]
	var c_red: Color = pal["ladder_red"]
	var c_dark: Color = pal["tire"]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Port (-X) cockpit side at Z = -5.48m (Z[-5.78..-5.18], foot shifted outward -0.08m -> >= 5cm clear of LERX!)
	var z_ctr := -5.48
	var half_w := 0.24
	var top_pt := Vector3(-0.84, 2.66, z_ctr)
	var bot_pt := Vector3(-1.74, 0.02, z_ctr)

	for sz: float in [-half_w, half_w]:
		var pa := top_pt + Vector3(0.0, 0.0, sz)
		var pb := bot_pt + Vector3(0.0, 0.0, sz)
		# Main tubular yellow side rail
		_st_beam(st, pa, pb, 0.048, 0.048, c_yel)
		# Top red curved safety handrail & cockpit rim hook bracket
		_st_beam(st, pa, pa + Vector3(0.24, 0.12, 0.0), 0.042, 0.042, c_red)
		_st_beam(st, pa + Vector3(0.24, 0.12, 0.0), pa + Vector3(0.32, 0.02, 0.0), 0.042, 0.042, c_red)
		# Fuselage standoff rubber bumper strut
		var mid_p := pa.lerp(pb, 0.34)
		_st_beam(st, mid_p, mid_p + Vector3(0.42, 0.04, 0.0), 0.036, 0.036, c_red)
		# Bottom rubber footpad resting cleanly at Y = 0.000
		_st_box(st, Vector3(pb.x, 0.02, pb.z), Vector3(0.14, 0.04, 0.10), c_dark)

	# 8 serrated rungs (alternating yellow & red safety visibility)
	for ri in range(8):
		var t := lerpf(0.10, 0.90, float(ri) / 7.0)
		var rp := bot_pt.lerp(top_pt, t)
		var rcol := c_red if (ri == 0 or ri == 7) else c_yel
		_st_box(st, rp, Vector3(0.09, 0.032, half_w * 2.02), rcol)

	# Top red cross-bar grab rail & bottom red tie bar
	_st_box(st, top_pt + Vector3(-0.04, 0.08, 0.0), Vector3(0.045, 0.045, half_w * 2.15), c_red)
	_st_box(st, bot_pt + Vector3(0.0, 0.06, 0.0), Vector3(0.045, 0.045, half_w * 2.10), c_red)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_gear_mat())
	_shared_meshes["ladder"] = mesh
	return mesh


# ==============================================================================
# 5. RETRACTABLE LANDING GEAR (TIRES TOUCHING Y = 0.000 EXACTLY)
#    Twin Nosewheel + Mudguard + Dual Lamps + Tall Main Gear Struts & Bay Doors
# ==============================================================================

static func _get_or_build_gear_mesh() -> ArrayMesh:
	if _shared_meshes.has("gear"):
		return _shared_meshes["gear"] as ArrayMesh

	var pal := _get_palette()
	var c_tire: Color = pal["tire"]
	var c_hub: Color = pal["wheel_green"]
	var c_metal: Color = pal["metal"]
	var c_chrome: Color = pal["chrome"]
	var c_belly: Color = pal["camo_belly"]
	var c_primer: Color = pal["primer"]
	var c_dark: Color = pal["gunmetal"]
	var c_lamp: Color = pal["lamp_white"]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# --- A. NOSE TWIN-WHEEL LANDING GEAR (Z = -5.45m, tire bottom = 0.000m!) ---
	var nz := -5.45
	var n_rad := 0.34
	# Main heavy nose shock strut (slightly raked forward) + gleaming chrome lower oleo piston
	_st_cyl(st, Vector3(0.0, 1.18, nz + 0.06), 0.075, 0.088, 0.86, c_metal, 10, Vector3(0.06, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.60, nz + 0.01), 0.056, 0.056, 0.52, c_chrome, 10)
	# Rearward-angled folding drag brace & hydraulic steering cylinder
	_st_beam(st, Vector3(0.0, 1.48, nz + 0.72), Vector3(0.0, 0.82, nz + 0.06), 0.052, 0.052, c_metal)
	_st_beam(st, Vector3(0.0, 0.88, nz + 0.08), Vector3(0.0, 0.64, nz + 0.22), 0.036, 0.036, c_dark)
	_st_beam(st, Vector3(0.0, 0.64, nz + 0.22), Vector3(0.0, 0.44, nz + 0.04), 0.036, 0.036, c_dark)
	# Horizontal twin nosewheel axle
	_st_box(st, Vector3(0.0, n_rad, nz), Vector3(0.56, 0.07, 0.08), c_metal)

	# Twin nose wheels (center Y = 0.34, radius = 0.34 -> bottom tangent Y = 0.000!)
	for nsx: float in [-0.21, 0.21]:
		_st_cyl(st, Vector3(nsx, n_rad, nz), n_rad, n_rad, 0.145, c_tire, 16, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(nsx, n_rad, nz), 0.175, 0.175, 0.16, c_hub, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(nsx, n_rad, nz), 0.06, 0.06, 0.18, c_metal, 8, Vector3(0.0, 0.0, PI * 0.5))

	# Iconic Sukhoi Flanker Nosewheel FOD Mudguard / Debris Deflector Cage behind twin wheels!
	_st_box(st, Vector3(0.0, 0.66, nz + 0.22), Vector3(0.58, 0.04, 0.42), c_dark, Vector3(-0.34, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 0.42, nz + 0.40), Vector3(0.58, 0.34, 0.04), c_dark, Vector3(0.18, 0.0, 0.0))
	for msx: float in [-0.29, 0.29]:
		_st_beam(st, Vector3(msx, 0.34, nz), Vector3(msx, 0.44, nz + 0.38), 0.028, 0.028, c_metal)

	# Dual Nose Strut Taxi & Landing Lamps (mounted on forward bracket, emissive-tinted lenses, 0 SpotLight!)
	_st_box(st, Vector3(0.0, 0.90, nz - 0.11), Vector3(0.32, 0.10, 0.09), c_dark)
	for lx: float in [-0.095, 0.095]:
		_st_cyl(st, Vector3(lx, 0.90, nz - 0.15), 0.056, 0.056, 0.07, c_metal, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(lx, 0.90, nz - 0.185), 0.046, 0.046, 0.02, c_lamp, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Open Nose Gear Bay Doors flanking nose well (Pale Sky exterior + primer interior)
	for side: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side * 0.39, 1.24, nz + 0.28), Vector3(0.036, 0.42, 1.48), c_belly)
		_st_box(st, Vector3(side * 0.37, 1.24, nz + 0.28), Vector3(0.014, 0.38, 1.42), c_primer)

	# --- B. PORT & STARBOARD TALL MAIN LANDING GEAR (Z = +1.65m, tire bottom = 0.000m!) ---
	var mz := 1.65
	var m_rad := 0.54
	for side: float in [-1.0, 1.0]:
		var mx_hub := side * 2.18
		var mx_top := side * 1.96

		# Large heavy-duty main wheel tire + classic military green rim + axle hub (Y = 0.54 -> bottom = 0.000!)
		_st_cyl(st, Vector3(mx_hub, m_rad, mz), m_rad, m_rad, 0.35, c_tire, 18, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(mx_hub, m_rad, mz), 0.28, 0.28, 0.37, c_hub, 12, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(mx_hub, m_rad, mz), 0.10, 0.10, 0.40, c_metal, 8, Vector3(0.0, 0.0, PI * 0.5))

		# Tall splayed main shock strut + lower chrome oleo cylinder + stub axle fork
		_st_beam(st, Vector3(mx_top, 1.96, mz), Vector3(mx_hub - side * 0.14, 0.86, mz), 0.13, 0.13, c_metal)
		_st_cyl(st, Vector3(mx_hub - side * 0.16, 0.72, mz), 0.068, 0.068, 0.44, c_chrome, 10)
		_st_box(st, Vector3(mx_hub - side * 0.10, m_rad, mz), Vector3(0.24, 0.12, 0.14), c_metal)

		# Diagonal inboard retraction hydraulic actuator & forward drag brace
		_st_beam(st, Vector3(side * 1.48, 1.76, mz), Vector3(mx_hub - side * 0.18, 0.96, mz), 0.062, 0.062, c_metal)
		_st_beam(st, Vector3(side * 1.66, 1.62, mz), Vector3(mx_hub - side * 0.18, 1.10, mz), 0.044, 0.044, c_chrome)
		_st_beam(st, Vector3(mx_top, 1.88, mz - 0.88), Vector3(mx_hub - side * 0.14, 1.05, mz - 0.04), 0.060, 0.060, c_metal)

		# Torque scissor links on aft face of main strut
		_st_beam(st, Vector3(mx_hub - side * 0.16, 0.96, mz + 0.06), Vector3(mx_hub - side * 0.16, 0.76, mz + 0.22), 0.036, 0.036, c_dark)
		_st_beam(st, Vector3(mx_hub - side * 0.16, 0.76, mz + 0.22), Vector3(mx_hub - side * 0.16, 0.56, mz + 0.06), 0.036, 0.036, c_dark)

		# Open Main Gear Bay Doors (outer strut door + inner fuselage bay door offset 55mm clear of nacelle wall 1.76!)
		_st_box(st, Vector3(side * 2.46, 1.44, mz - 0.15), Vector3(0.042, 0.82, 1.32), c_belly, Vector3(0.0, 0.0, side * 0.12))
		_st_box(st, Vector3(side * 2.43, 1.44, mz - 0.15), Vector3(0.014, 0.76, 1.26), c_primer, Vector3(0.0, 0.0, side * 0.12))
		_st_box(st, Vector3(side * 1.815, 1.50, mz - 0.22), Vector3(0.038, 0.64, 1.42), c_belly)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_gear_mat())
	_shared_meshes["gear"] = mesh
	return mesh


# ==============================================================================
# 6 & 7. ALL-MOVING HORIZONTAL STABILIZERS (TAILERONS, PIVOTED ON X AXIS)
# ==============================================================================

static func _get_or_build_taileron_mesh(side: float) -> ArrayMesh:
	var key := "taileron_l" if side < 0.0 else "taileron_r"
	if _shared_meshes.has(key):
		return _shared_meshes[key] as ArrayMesh

	var pal := _get_palette()
	var c_belly: Color = pal["camo_belly"]
	var c_titanium: Color = pal["titanium"]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Local to TAILERON_LEFT_POS (-1.82, 1.98, 6.68) / TAILERON_RIGHT_POS (+1.82, 1.98, 6.68)
	# Pivots cleanly around local X axis (0, 0, 0)! Span = 2.65m per side, ~45 deg sweep
	var tst: Array[Array] = [
		[0.02, 0.00, -1.35, 1.25, 0.092],
		[0.90, -0.02, -0.45, 1.40, 0.075],
		[1.82, -0.04,  0.48, 1.56, 0.058],
		[2.65, -0.06,  1.28, 1.78, 0.040],
	]
	for i in range(tst.size() - 1):
		var a: Array = tst[i]
		var b: Array = tst[i + 1]
		_st_wing_camo_airfoil_seg(
			st,
			side * float(a[0]), float(a[1]), float(a[2]), float(a[3]), float(a[4]),
			side * float(b[0]), float(b[1]), float(b[2]), float(b[3]), float(b[4]),
			pal, c_belly, i >= 1
		)

	# Close tip cap & metallic spindle torque tube at pivot origin
	var tip: Array = tst[tst.size() - 1]
	_st_box(st, Vector3(side * float(tip[0]), float(tip[1]), (float(tip[2]) + float(tip[3])) * 0.5), Vector3(0.04, 0.07, 0.50), c_titanium)
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.11, 0.11, 0.24, c_titanium, 10, Vector3(0.0, 0.0, PI * 0.5))

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_airframe_mat())
	_shared_meshes[key] = mesh
	return mesh


# ==============================================================================
# 8 & 9. CONSOLIDATED TWIN TITANIUM PETAL AL-31FP EXHAUST NOZZLES (1 DC!)
# ==============================================================================

static func _get_or_build_nozzles_mesh() -> ArrayMesh:
	if _shared_meshes.has("nozzles"):
		return _shared_meshes["nozzles"] as ArrayMesh

	var pal := _get_palette()
	var c_ti: Color = pal["titanium"]
	var c_heat: Color = pal["heat_collar"]
	var c_gun: Color = pal["gunmetal"]
	var c_duct: Color = pal["duct_dark"]
	var c_glow: Color = pal["nozzle_glow"]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Local to NOZZLES_PIVOT_POS (0.0, 1.94, 6.85): Port at X=-1.18, Starboard at X=+1.18, Z = 0.0 .. +1.08m
	const PETALS := 16
	var r0 := 0.535
	var r1 := 0.425
	var r_in0 := 0.45
	var r_in1 := 0.39
	var z0 := 0.0
	var z_mid := 0.34
	var z1 := 1.08

	for side: float in [-1.0, 1.0]:
		var ox := side * 1.18

		# Forward gimbal transition ring (Z = 0.0 .. +0.34)
		for s in range(PETALS):
			var a0 := (float(s) / float(PETALS)) * TAU
			var a1 := (float(s + 1) / float(PETALS)) * TAU
			var am := (a0 + a1) * 0.5
			var p00 := Vector3(ox + cos(a0) * r0, sin(a0) * r0, z0)
			var p01 := Vector3(ox + cos(a1) * r0, sin(a1) * r0, z0)
			var p11 := Vector3(ox + cos(a1) * (r0 * 0.96), sin(a1) * (r0 * 0.96), z_mid)
			var p10 := Vector3(ox + cos(a0) * (r0 * 0.96), sin(a0) * (r0 * 0.96), z_mid)
			_st_quad_outward(st, p00, p01, p11, p10, c_heat, Vector3(cos(am), sin(am), 0.0))

		# 16 articulated overlapping titanium turkey-feather exhaust petals (Z = +0.34 .. +1.08)
		for s in range(PETALS):
			var a0 := (float(s) / float(PETALS)) * TAU
			var a1 := (float(s + 1) / float(PETALS)) * TAU
			var am := (a0 + a1) * 0.5
			var pcol := c_ti if (s % 2 == 0) else c_gun
			var ro_f := (r0 * 0.96) + (0.012 if s % 2 == 0 else 0.0)
			var ro_a := r1 + (0.012 if s % 2 == 0 else 0.0)

			var p00 := Vector3(ox + cos(a0) * ro_f, sin(a0) * ro_f, z_mid)
			var p01 := Vector3(ox + cos(a1) * ro_f, sin(a1) * ro_f, z_mid)
			var p11 := Vector3(ox + cos(a1) * ro_a, sin(a1) * ro_a, z1)
			var p10 := Vector3(ox + cos(a0) * ro_a, sin(a0) * ro_a, z1)
			_st_quad_outward(st, p00, p01, p11, p10, pcol, Vector3(cos(am), sin(am), 0.12))

			# Thick beveled nozzle exit lip connecting outer petal to inner ceramic liner
			var q0 := Vector3(ox + cos(a0) * r_in1, sin(a0) * r_in1, z1)
			var q1 := Vector3(ox + cos(a1) * r_in1, sin(a1) * r_in1, z1)
			_st_quad_outward(st, p10, p11, q1, q0, c_gun, Vector3.BACK)

			# Inner recessed dark ceramic exhaust tunnel wall (facing inward!)
			var qi0 := Vector3(ox + cos(a0) * r_in0, sin(a0) * r_in0, z0 + 0.05)
			var qi1 := Vector3(ox + cos(a1) * r_in0, sin(a1) * r_in0, z0 + 0.05)
			var inner_col := c_duct if (s % 2 == 0) else Color(0.11, 0.08, 0.08)
			_st_quad_outward(st, q0, q1, qi1, qi0, inner_col, Vector3(-cos(am), -sin(am), 0.0))

		# Deep turbine flameholder bulkhead disc with faint hot red-amber core ring
		var core_ctr := Vector3(ox, 0.0, z0 + 0.08)
		for s in range(PETALS):
			var a0 := (float(s) / float(PETALS)) * TAU
			var a1 := (float(s + 1) / float(PETALS)) * TAU
			var m0 := Vector3(ox + cos(a0) * 0.24, sin(a0) * 0.24, z0 + 0.08)
			var m1 := Vector3(ox + cos(a1) * 0.24, sin(a1) * 0.24, z0 + 0.08)
			var o0 := Vector3(ox + cos(a0) * r_in0, sin(a0) * r_in0, z0 + 0.06)
			var o1 := Vector3(ox + cos(a1) * r_in0, sin(a1) * r_in0, z0 + 0.06)
			_st_tri_outward(st, core_ctr, m1, m0, c_glow, Vector3.BACK)
			_st_quad_outward(st, m0, m1, o1, o0, c_duct, Vector3.BACK)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_nozzle_mat())
	_shared_meshes["nozzles"] = mesh
	return mesh


# ==============================================================================
# 10. CONSOLIDATED AVIATION NAV LIGHTS, STROBES & ANTI-COLLISION BEACONS (1 DC)
# ==============================================================================

static func _get_or_build_aviation_lights_mesh() -> ArrayMesh:
	if _shared_meshes.has("aviation_lights"):
		return _shared_meshes["aviation_lights"] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# UV.x selects exact 4x1 palette texel (TEXTURE_FILTER_NEAREST):
	# 0.125 = White Tail Strobe | 0.375 = Port Red | 0.625 = Starboard Green | 0.875 = Red Beacon
	var uv_strobe := Vector2(0.125, 0.5)
	var uv_red := Vector2(0.375, 0.5)
	var uv_green := Vector2(0.625, 0.5)
	var uv_beacon := Vector2(0.875, 0.5)

	var c_white := Color(1.0, 0.98, 0.92)
	var c_red := Color(1.0, 0.14, 0.10)
	var c_green := Color(0.12, 0.96, 0.28)
	var c_bcn := Color(1.0, 0.16, 0.08)

	# Port red (-X) & Starboard green (+X) wingtip navigation lights on Sorbtsiya pod shoulders
	_st_sphere_uv(st, Vector3(-7.22, 2.04, 3.12), Vector3(0.13, 0.11, 0.16), c_red, uv_red, 8, 4)
	_st_sphere_uv(st, Vector3( 7.22, 2.04, 3.12), Vector3(0.13, 0.11, 0.16), c_green, uv_green, 8, 4)

	# White tail strobe at stinger tip + twin vertical tail aft white navigation strobes
	_st_sphere_uv(st, Vector3( 0.00, 2.15, 10.56), Vector3(0.12, 0.12, 0.14), c_white, uv_strobe, 8, 4)
	_st_sphere_uv(st, Vector3(-1.88, 6.22,  8.48), Vector3(0.11, 0.11, 0.13), c_white, uv_strobe, 8, 4)
	_st_sphere_uv(st, Vector3( 1.88, 6.22,  8.48), Vector3(0.11, 0.11, 0.13), c_white, uv_strobe, 8, 4)

	# Dorsal & Ventral Red Anti-Collision Beacons
	_st_sphere_uv(st, Vector3(0.0, 3.12, -1.15), Vector3(0.12, 0.11, 0.15), c_bcn, uv_beacon, 8, 4)
	_st_sphere_uv(st, Vector3(0.0, 1.74,  0.85), Vector3(0.12, 0.11, 0.15), c_bcn, uv_beacon, 8, 4)

	var mesh := st.commit()
	_shared_meshes["aviation_lights"] = mesh
	return mesh


# ==============================================================================
# 11. TWIN AFTERBURNER PLUMES (BLUE-VIOLET CORE + 3 ORANGE MACH-DIAMOND RINGS)
# ==============================================================================

static func _get_or_build_afterburner_mesh() -> ArrayMesh:
	if _shared_meshes.has("afterburner"):
		return _shared_meshes["afterburner"] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	const SEGS := 12
	var c_throat := Color(1.00, 0.84, 0.45, 0.92)
	var c_bv0 := Color(0.45, 0.56, 1.00, 0.78)
	var c_bv1 := Color(0.56, 0.36, 0.98, 0.48)
	var c_bv2 := Color(0.38, 0.20, 0.85, 0.22)
	var c_bv3 := Color(0.18, 0.10, 0.55, 0.00)

	var c_core0 := Color(0.76, 0.86, 1.00, 0.75)
	var c_core1 := Color(0.55, 0.62, 1.00, 0.36)
	var c_core2 := Color(0.32, 0.28, 0.90, 0.00)

	# Outer blue-violet plasma plume rings [z_offset_from_nozzle_exit, radius, Color]
	var outer_rings: Array[Array] = [
		[0.00, 0.39, c_bv0],
		[0.85, 0.43, c_bv0],
		[2.40, 0.37, c_bv1],
		[4.30, 0.24, c_bv2],
		[6.15, 0.04, c_bv3],
	]
	var inner_rings: Array[Array] = [
		[0.00, 0.30, c_core0],
		[1.80, 0.23, c_core1],
		[3.90, 0.03, c_core2],
	]

	# 3 bright orange Mach shock-diamond bicones [z_center_offset, half_len, max_rad, Color]
	var diamonds: Array[Array] = [
		[0.72, 0.54, 0.31, Color(1.00, 0.66, 0.18, 0.94)],
		[2.05, 0.48, 0.25, Color(1.00, 0.54, 0.12, 0.84)],
		[3.32, 0.42, 0.18, Color(1.00, 0.44, 0.08, 0.68)],
	]

	for side: float in [-1.0, 1.0]:
		var cx := side * 1.18
		var cy := 0.0
		var z_exit := 0.0  # Local to AFTERBURNER_ORIGIN_POS (0.0, 1.94, 7.86) so TVC pitch & scale.z stay pinned at nozzle exit!

		# Bright glowing burner throat disc inside nozzle exit
		var d_ctr := Vector3(cx, cy, z_exit - 0.14)
		for s in range(SEGS):
			var a0 := (float(s) / float(SEGS)) * TAU
			var a1 := (float(s + 1) / float(SEGS)) * TAU
			var p0 := Vector3(cx + cos(a0) * 0.35, cy + sin(a0) * 0.35, z_exit - 0.14)
			var p1 := Vector3(cx + cos(a1) * 0.35, cy + sin(a1) * 0.35, z_exit - 0.14)
			_st_tri_outward(st, d_ctr, p1, p0, c_throat, Vector3.BACK)

		# Outer blue-violet sheath + inner bright core
		_build_grad_cone_loft(st, cx, cy, z_exit, outer_rings, SEGS)
		_build_grad_cone_loft(st, cx, cy, z_exit, inner_rings, SEGS)

		# 3 Bright Orange Mach-Diamond Rings (biconical shock cells)
		for dm: Array in diamonds:
			var zc := z_exit + float(dm[0])
			var hl: float = float(dm[1])
			var mr: float = float(dm[2])
			var col_hi: Color = dm[3] as Color
			var col_tip := Color(col_hi.r, col_hi.g * 0.7, col_hi.b * 0.5, 0.08)
			var p_fwd := Vector3(cx, cy, zc - hl)
			var p_aft := Vector3(cx, cy, zc + hl)
			for s in range(SEGS):
				var a0 := (float(s) / float(SEGS)) * TAU
				var a1 := (float(s + 1) / float(SEGS)) * TAU
				var am := (a0 + a1) * 0.5
				var r0 := Vector3(cx + cos(a0) * mr, cy + sin(a0) * mr, zc)
				var r1 := Vector3(cx + cos(a1) * mr, cy + sin(a1) * mr, zc)
				var h_fwd := Vector3(cos(am), sin(am), -0.45).normalized()
				var h_aft := Vector3(cos(am), sin(am), 0.45).normalized()
				_st_tri_grad_outward(st, p_fwd, col_tip, r0, col_hi, r1, col_hi, h_fwd)
				_st_tri_grad_outward(st, p_aft, col_tip, r1, col_hi, r0, col_hi, h_aft)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_afterburner_mat())
	_shared_meshes["afterburner"] = mesh
	return mesh


static func _build_grad_cone_loft(
	st: SurfaceTool,
	cx: float,
	cy: float,
	z_start: float,
	rings_def: Array[Array],
	segs: int
) -> void:
	for ri in range(rings_def.size() - 1):
		var z0 := z_start + float(rings_def[ri][0])
		var r0: float = float(rings_def[ri][1])
		var c0: Color = rings_def[ri][2] as Color
		var z1 := z_start + float(rings_def[ri + 1][0])
		var r1: float = float(rings_def[ri + 1][1])
		var c1: Color = rings_def[ri + 1][2] as Color
		for s in range(segs):
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(s + 1) / float(segs)) * TAU
			var am := (a0 + a1) * 0.5
			var p00 := Vector3(cx + cos(a0) * r0, cy + sin(a0) * r0, z0)
			var p01 := Vector3(cx + cos(a1) * r0, cy + sin(a1) * r0, z0)
			var p11 := Vector3(cx + cos(a1) * r1, cy + sin(a1) * r1, z1)
			var p10 := Vector3(cx + cos(a0) * r1, cy + sin(a0) * r1, z1)
			var nrm := Vector3(cos(am), sin(am), 0.08).normalized()
			_st_quad_grad_outward(st, p00, c0, p01, c0, p11, c1, p10, c1, nrm)


# ==============================================================================
# 12. TWIN INFLATED WHITE-ORANGE CRUCIFORM PTK-10MK DRAG CHUTES (AT STINGER TIP)
# ==============================================================================

static func _get_or_build_drag_chute_mesh() -> ArrayMesh:
	if _shared_meshes.has("drag_chute"):
		return _shared_meshes["drag_chute"] as ArrayMesh

	var pal := _get_palette()
	var c_w: Color = pal["chute_white"]
	var c_o: Color = pal["chute_orange"]
	var c_cable: Color = pal["metal"]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Local to DRAG_CHUTE_ATTACH_POS (0.0, 2.15, +10.54)
	# Central braided tow bridle cable -> Y-split -> twin risers -> twin cruciform canopies
	var p_att := Vector3.ZERO
	var p_split := Vector3(0.0, 0.14, 2.65)
	_st_beam(st, p_att, p_split, 0.045, 0.045, c_cable)

	for side: float in [-1.0, 1.0]:
		var cx := side * 2.05
		var cy := 0.45
		var p_apex := Vector3(cx * 0.72, cy * 0.75, 5.45)
		_st_beam(st, p_split, p_apex, 0.036, 0.036, c_cable)

		# Cruciform PTK-10MK canopy: center hub + 4 billowing cross arms (Up, Down, Left, Right)
		var z_mouth := 8.85
		var z_crown := 10.65
		var arm_w := 0.56   # Half-width of each cross arm (1.12m wide arm)
		var arm_l := 1.48   # Radial extent of each cross arm (2.96m total chute span!)

		# Center square billow crown (orange center patch)
		var c_m0 := Vector3(cx - arm_w, cy - arm_w, z_crown - 0.18)
		var c_m1 := Vector3(cx - arm_w, cy + arm_w, z_crown - 0.18)
		var c_m2 := Vector3(cx + arm_w, cy + arm_w, z_crown - 0.18)
		var c_m3 := Vector3(cx + arm_w, cy - arm_w, z_crown - 0.18)
		var c_peak := Vector3(cx, cy, z_crown + 0.18)
		_st_tri_outward(st, c_peak, c_m0, c_m1, c_o, Vector3.BACK)
		_st_tri_outward(st, c_peak, c_m1, c_m2, c_w, Vector3.BACK)
		_st_tri_outward(st, c_peak, c_m2, c_m3, c_o, Vector3.BACK)
		_st_tri_outward(st, c_peak, c_m3, c_m0, c_w, Vector3.BACK)

		# 4 cruciform billowing skirt arms + 8 taut shroud lines connecting p_apex -> skirt corners
		var arm_dirs: Array[Vector2] = [
			Vector2( 0.0,  1.0), # Top arm
			Vector2( 1.0,  0.0), # Right arm
			Vector2( 0.0, -1.0), # Bottom arm
			Vector2(-1.0,  0.0), # Left arm
		]
		for ai in range(4):
			var d: Vector2 = arm_dirs[ai]
			var perp := Vector2(-d.y, d.x)
			var col_a := c_o if (ai % 2 == 0) else c_w
			var col_b := c_w if (ai % 2 == 0) else c_o

			# Root edge attached to center square
			var r_a := Vector3(cx + (d.x * arm_w - perp.x * arm_w), cy + (d.y * arm_w - perp.y * arm_w), z_crown - 0.18)
			var r_b := Vector3(cx + (d.x * arm_w + perp.x * arm_w), cy + (d.y * arm_w + perp.y * arm_w), z_crown - 0.18)
			# Mid-billow bulge curve
			var m_a := Vector3(cx + (d.x * (arm_l * 0.88) - perp.x * (arm_w * 1.06)), cy + (d.y * (arm_l * 0.88) - perp.y * (arm_w * 1.06)), lerpf(z_crown, z_mouth, 0.42))
			var m_b := Vector3(cx + (d.x * (arm_l * 0.88) + perp.x * (arm_w * 1.06)), cy + (d.y * (arm_l * 0.88) + perp.y * (arm_w * 1.06)), lerpf(z_crown, z_mouth, 0.42))
			# Forward open skirt lip
			var f_a := Vector3(cx + (d.x * arm_l - perp.x * arm_w), cy + (d.y * arm_l - perp.y * arm_w), z_mouth)
			var f_b := Vector3(cx + (d.x * arm_l + perp.x * arm_w), cy + (d.y * arm_l + perp.y * arm_w), z_mouth)

			var out_n := Vector3(d.x, d.y, 0.35).normalized()
			_st_quad_outward(st, r_a, r_b, m_b, m_a, col_a, out_n)
			_st_quad_outward(st, m_a, m_b, f_b, f_a, col_b, out_n)

			# Twin taut shroud lines from riser apex to both outer lip corners of this cruciform arm
			_st_beam(st, p_apex, f_a, 0.018, 0.018, c_cable)
			_st_beam(st, p_apex, f_b, 0.018, 0.018, c_cable)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_chute_mat())
	_shared_meshes["drag_chute"] = mesh
	return mesh


# ==============================================================================
# 13. NOSE-GEAR FRESNEL ADDITIVE LANDING BEAM CONE (0 SpotLight3D!)
# ==============================================================================

static func _get_or_build_landing_beam_mesh() -> CylinderMesh:
	if _shared_meshes.has("landing_beam"):
		return _shared_meshes["landing_beam"] as CylinderMesh

	var cone := CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = 3.20
	cone.height = 34.0
	cone.radial_segments = 12
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _get_landing_beam_mat()
	_shared_meshes["landing_beam"] = cone
	return cone


# ==============================================================================
# SURFACE TOOL GEOMETRY PRIMITIVES (GUARANTEED OUTWARD WINDING, 0 GPU READBACK)
# ==============================================================================

static func _st_fin_at_x(
	st: SurfaceTool,
	x0: float, y0: float, z0_le: float, z0_te: float, ht0: float,
	x1: float, y1: float, z1_le: float, z1_te: float, ht1: float,
	c_main: Color, c_le: Color
) -> void:
	var c0 := z0_te - z0_le
	var c1 := z1_te - z1_le
	var a_le := Vector3(x0, y0, z0_le)
	var a_l := Vector3(x0 - ht0, y0, z0_le + c0 * 0.34)
	var a_r := Vector3(x0 + ht0, y0, z0_le + c0 * 0.34)
	var a_te := Vector3(x0, y0, z0_te)

	var b_le := Vector3(x1, y1, z1_le)
	var b_l := Vector3(x1 - ht1, y1, z1_le + c1 * 0.34)
	var b_r := Vector3(x1 + ht1, y1, z1_le + c1 * 0.34)
	var b_te := Vector3(x1, y1, z1_te)

	_st_quad_outward(st, a_le, b_le, b_l, a_l, c_le, Vector3(-0.7, 0.0, -0.7))
	_st_quad_outward(st, a_l, b_l, b_te, a_te, c_main, Vector3.LEFT)
	_st_quad_outward(st, a_le, a_r, b_r, b_le, c_le, Vector3(0.7, 0.0, -0.7))
	_st_quad_outward(st, a_r, a_te, b_te, b_r, c_main, Vector3.RIGHT)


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


static func _st_tri_grad_outward(
	st: SurfaceTool,
	a: Vector3, ca: Color,
	b: Vector3, cb: Color,
	c: Vector3, cc: Color,
	hint: Vector3
) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(hint) < 0.0
	var nrm := (-n if flip else n).normalized()
	st.set_color(ca); st.set_normal(nrm); st.add_vertex(a)
	if flip:
		st.set_color(cc); st.set_normal(nrm); st.add_vertex(c)
		st.set_color(cb); st.set_normal(nrm); st.add_vertex(b)
	else:
		st.set_color(cb); st.set_normal(nrm); st.add_vertex(b)
		st.set_color(cc); st.set_normal(nrm); st.add_vertex(c)


static func _st_quad_outward(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	col: Color, hint: Vector3
) -> void:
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


static func _st_quad_grad_outward(
	st: SurfaceTool,
	p0: Vector3, c0: Color,
	p1: Vector3, c1: Color,
	p2: Vector3, c2: Color,
	p3: Vector3, c3: Color,
	hint: Vector3
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = (p3 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(hint) < 0.0
	var nrm := (-n if flip else n).normalized()
	if flip:
		st.set_color(c0); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(c3); st.set_normal(nrm); st.add_vertex(p3)
		st.set_color(c2); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(c0); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(c2); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(c1); st.set_normal(nrm); st.add_vertex(p1)
	else:
		st.set_color(c0); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(c1); st.set_normal(nrm); st.add_vertex(p1)
		st.set_color(c2); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(c0); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(c2); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(c3); st.set_normal(nrm); st.add_vertex(p3)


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


static func _st_box(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	col: Color,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var xf := Transform3D(Basis.from_euler(rot_euler), center)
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


static func _st_sphere(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	col: Color,
	lon_segs: int = 12,
	lat_segs: int = 6
) -> void:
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


static func _st_tri_uv_outward(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3,
	col: Color, uv: Vector2, hint: Vector3
) -> void:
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


static func _st_quad_uv_outward(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	col: Color, uv: Vector2, hint: Vector3
) -> void:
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


static func _st_sphere_uv(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	col: Color,
	uv: Vector2,
	lon_segs: int = 8,
	lat_segs: int = 4
) -> void:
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
