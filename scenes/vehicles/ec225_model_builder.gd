extends RefCounted
class_name EC225ModelBuilder

## V6.0 Wave 3 -- Photorealistic Procedural Airbus H225 / EC-225 Super Puma Builder (Metal iOS 60 FPS)
## Exact 1:1 coordinate contract drop-in replacement for EC225_Heli.glb:
## - Nose = -Z, Tail = +Z, landing gear tires rest cleanly at Y = 0.0, total length ~16.70m.
## - Fuselage cabin half-width = 1.18m (<= 1.22m at 1.0x so CSBSarHeli at 0.86x fits CSB 8002 helideck).
## - MainRotorHub at (0.0, 4.25, -0.65); TailRotorHub at (-0.34, 3.60, +9.15).
## - Panoramic cockpit windshield (alpha = 0.24) with ZERO opaque bulkhead blocking _cabin_pivot (0, 2.22, -3.55),
##   revealing sculpted 2 pilot seats, cyclic sticks, collective pedestal & softly emissive MFD avionics dash!
## - 3 authentic Vietnamese liveries via livery_id:
##     "sar_island"  -> HelicopterEC225 (White + Navy Blue + Rescue Orange)
##     "csb_sar"     -> CSBSarHeli      (White + Coast Guard Red-Orange + Vietnam Coast Guard Blue)
##     "navy_vn8618" -> DK1ResupplyHeli (White + Naval Blue + Crimson VN-8618 stripe)
##
## Mobile Performance Guardrails:
## - Strictly 5 Draw Calls per helicopter (4 DC beyond 45m):
##     1) AirframeMesh (opaque matte PBR, roughness 0.76, metallic_specular 0.20)
##     2) CockpitGlassMesh (transparent aviation glass, alpha 0.24)
##     3) AvionicsGlowMesh (unshaded MFD panels, culled > 45m -> 0 DC at distance)
##     4) MainRotorMesh (5-blade Spheriflex hub + swashplate + tapered warning-striped blades)
##     5) TailRotorMesh (4-blade port tail rotor with warning-striped tips)
## - Static ArrayMesh / Material cache per livery_id (RefCounted Resources only -> 0 ObjectDB leaks).
## - cast_shadow = SHADOW_CASTING_SETTING_OFF on all helicopter meshes; 0 dynamic lights.

const MAIN_ROTOR_HUB_POS := Vector3(0.0, 4.25, -0.65)
const TAIL_ROTOR_HUB_POS := Vector3(-0.34, 3.60, 9.15)
const FUSELAGE_HALF_WIDTH: float = 1.18
const TOTAL_LENGTH: float = 16.70

const RING_SEGS: int = 20

static var _livery_mesh_cache: Dictionary = {}  # livery_id -> {"airframe": ArrayMesh, "glass": ArrayMesh, "avionics": ArrayMesh}
static var _cached_main_rotor_mesh: ArrayMesh = null
static var _cached_tail_rotor_mesh: ArrayMesh = null

static var _cached_airframe_mat: StandardMaterial3D = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_avionics_mat: StandardMaterial3D = null
static var _cached_rotor_mat: StandardMaterial3D = null


static func _get_airframe_mat() -> StandardMaterial3D:
	if _cached_airframe_mat != null:
		return _cached_airframe_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.76
	m.metallic = 0.14
	m.metallic_specular = 0.20
	_cached_airframe_mat = m
	return m


static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.10
	m.metallic = 0.14
	m.metallic_specular = 0.52
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 1
	_cached_glass_mat = m
	return m


static func _get_avionics_mat() -> StandardMaterial3D:
	if _cached_avionics_mat != null:
		return _cached_avionics_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cached_avionics_mat = m
	return m


static func _get_rotor_mat() -> StandardMaterial3D:
	if _cached_rotor_mat != null:
		return _cached_rotor_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.74
	m.metallic = 0.18
	m.metallic_specular = 0.22
	_cached_rotor_mat = m
	return m


static func clear_caches() -> void:
	_livery_mesh_cache.clear()
	_cached_main_rotor_mesh = null
	_cached_tail_rotor_mesh = null
	_cached_airframe_mat = null
	_cached_glass_mat = null
	_cached_avionics_mat = null
	_cached_rotor_mat = null


## Spawns a complete photorealistic EC-225 Super Puma under `parent` using cached ArrayMeshes (5 Draw Calls).
## Returns {"root": Node3D, "main_rotor": Node3D, "tail_rotor": Node3D}.
static func spawn_ec225(parent: Node3D, livery_id: String = "sar_island") -> Dictionary:
	var lid := _normalize_livery_id(livery_id)
	var meshes := _get_or_build_livery_meshes(lid)

	var root := Node3D.new()
	root.name = "EC225_%s" % lid
	root.set_meta("no_batch", true)
	if parent != null:
		parent.add_child(root)

	# 1. Airframe + Nacelles + Sponsons + Landing Gear + Cockpit Interior + 2 Pilots + Tail Fin (1 DC)
	var body_mi := MeshInstance3D.new()
	body_mi.name = "AirframeMesh"
	body_mi.mesh = meshes["airframe"] as ArrayMesh
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_mi.visibility_range_end = 2400.0
	body_mi.visibility_range_end_margin = 160.0
	body_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	body_mi.set_meta("no_batch", true)
	root.add_child(body_mi)

	# 2. Panoramic Transparent Cockpit Windshield + Oval Cabin Windows (1 DC)
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "CockpitGlassMesh"
	glass_mi.mesh = meshes["glass"] as ArrayMesh
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.visibility_range_end = 750.0
	glass_mi.visibility_range_end_margin = 60.0
	glass_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	glass_mi.set_meta("no_batch", true)
	root.add_child(glass_mi)

	# 3. Softly Emissive Cockpit MFD Avionics Panels (1 DC, culled cleanly > 45m -> 0 DC far!)
	var av_mi := MeshInstance3D.new()
	av_mi.name = "AvionicsGlowMesh"
	av_mi.mesh = meshes["avionics"] as ArrayMesh
	av_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	av_mi.visibility_range_end = 45.0
	av_mi.visibility_range_end_margin = 6.0
	av_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	av_mi.set_meta("no_batch", true)
	root.add_child(av_mi)

	# 4. 5-Blade Spheriflex Main Rotor Hub (1 DC)
	var main_rotor := Node3D.new()
	main_rotor.name = "MainRotorHub"
	main_rotor.position = MAIN_ROTOR_HUB_POS
	main_rotor.set_meta("no_batch", true)
	root.add_child(main_rotor)

	var mr_mi := MeshInstance3D.new()
	mr_mi.name = "MainRotorMesh"
	mr_mi.mesh = _get_or_build_main_rotor_mesh()
	mr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mr_mi.visibility_range_end = 2200.0
	main_rotor.add_child(mr_mi)

	# 5. 4-Blade Port Tail Rotor Hub (1 DC)
	var tail_rotor := Node3D.new()
	tail_rotor.name = "TailRotorHub"
	tail_rotor.position = TAIL_ROTOR_HUB_POS
	tail_rotor.set_meta("no_batch", true)
	root.add_child(tail_rotor)

	var tr_mi := MeshInstance3D.new()
	tr_mi.name = "TailRotorMesh"
	tr_mi.mesh = _get_or_build_tail_rotor_mesh()
	tr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tr_mi.visibility_range_end = 1400.0
	tail_rotor.add_child(tr_mi)

	return {
		"root": root,
		"main_rotor": main_rotor,
		"tail_rotor": tail_rotor,
	}


static func _normalize_livery_id(livery_id: String) -> String:
	match livery_id:
		"csb_sar", "navy_vn8618", "sar_island":
			return livery_id
		_:
			return "sar_island"


static func _get_livery_palette(livery_id: String) -> Dictionary:
	# Authentic Matte AgX PBR Aviation Palettes
	var base := {
		"upper": Color(0.90, 0.91, 0.92),
		"lower": Color(0.09, 0.19, 0.36),
		"accent": Color(0.92, 0.34, 0.08),
		"accent2": Color(0.09, 0.19, 0.36),
		"nacelle": Color(0.86, 0.88, 0.90),
		"boom_upper": Color(0.90, 0.91, 0.92),
		"boom_lower": Color(0.09, 0.19, 0.36),
		"fin": Color(0.92, 0.34, 0.08),
		"stab": Color(0.90, 0.91, 0.92),
		"winglet": Color(0.92, 0.34, 0.08),
		"sponson": Color(0.09, 0.19, 0.36),
		"sponson_top": Color(0.88, 0.89, 0.90),
		"radome": Color(0.15, 0.17, 0.20),
		"dark": Color(0.14, 0.15, 0.17),
		"metal": Color(0.56, 0.60, 0.65),
		"chrome": Color(0.78, 0.82, 0.86),
		"exhaust": Color(0.28, 0.27, 0.26),
		"interior": Color(0.20, 0.22, 0.25),
		"seat": Color(0.24, 0.28, 0.34),
		"seat_trim": Color(0.76, 0.32, 0.12),
		"pilot_suit": Color(0.86, 0.36, 0.10),
		"pilot_vest": Color(0.14, 0.20, 0.30),
		"pilot_board": Color(0.10, 0.16, 0.26),
		"pilot_gold": Color(0.95, 0.80, 0.18),
		"pilot_helmet": Color(0.92, 0.94, 0.96),
		"pilot_visor": Color(0.08, 0.11, 0.16),
		"mode": livery_id,
	}
	match livery_id:
		"csb_sar":
			# Vietnam Coast Guard SAR: Crisp White + Red-Orange + Coast Guard Blue
			base["upper"] = Color(0.91, 0.92, 0.93)
			base["lower"] = Color(0.10, 0.24, 0.46)
			base["accent"] = Color(0.92, 0.28, 0.08)
			base["accent2"] = Color(0.10, 0.24, 0.46)
			base["nacelle"] = Color(0.90, 0.91, 0.92)
			base["boom_upper"] = Color(0.91, 0.92, 0.93)
			base["boom_lower"] = Color(0.10, 0.24, 0.46)
			base["fin"] = Color(0.92, 0.28, 0.08)
			base["stab"] = Color(0.91, 0.92, 0.93)
			base["winglet"] = Color(0.92, 0.28, 0.08)
			base["sponson"] = Color(0.10, 0.24, 0.46)
			base["sponson_top"] = Color(0.91, 0.92, 0.93)
			base["seat_trim"] = Color(0.90, 0.30, 0.10)
			base["pilot_suit"] = Color(0.88, 0.32, 0.09)
			base["pilot_vest"] = Color(0.12, 0.22, 0.38)
			base["pilot_board"] = Color(0.10, 0.18, 0.32)
		"navy_vn8618":
			# Vietnam People's Navy Air Force VN-8618: Crisp White + Deep Naval Blue + Crimson Red stripe
			base["upper"] = Color(0.90, 0.92, 0.94)
			base["lower"] = Color(0.08, 0.17, 0.34)
			base["accent"] = Color(0.78, 0.13, 0.14)
			base["accent2"] = Color(0.92, 0.94, 0.96)
			base["nacelle"] = Color(0.09, 0.19, 0.36)
			base["boom_upper"] = Color(0.10, 0.20, 0.38)
			base["boom_lower"] = Color(0.08, 0.17, 0.34)
			base["fin"] = Color(0.09, 0.19, 0.36)
			base["stab"] = Color(0.09, 0.19, 0.36)
			base["winglet"] = Color(0.78, 0.13, 0.14)
			base["sponson"] = Color(0.08, 0.17, 0.34)
			base["sponson_top"] = Color(0.78, 0.13, 0.14)
			base["seat_trim"] = Color(0.76, 0.16, 0.16)
			base["pilot_suit"] = Color(0.24, 0.32, 0.22)
			base["pilot_vest"] = Color(0.14, 0.18, 0.24)
			base["pilot_board"] = Color(0.10, 0.16, 0.28)
	return base


static func _get_or_build_livery_meshes(livery_id: String) -> Dictionary:
	if _livery_mesh_cache.has(livery_id):
		return _livery_mesh_cache[livery_id] as Dictionary

	var pal := _get_livery_palette(livery_id)
	var st_body := SurfaceTool.new()
	st_body.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_glass := SurfaceTool.new()
	st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_av := SurfaceTool.new()
	st_av.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_lofted_fuselage_and_glass(st_body, st_glass, pal)
	_build_cockpit_interior(st_body, st_av, pal)
	_build_twin_makila_nacelles(st_body, pal)
	_build_lateral_sponsons(st_body, pal)
	_build_landing_gear(st_body, pal)
	_build_doors_windows_and_steps(st_body, st_glass, pal)
	_build_flir_and_antennas(st_body, st_av, pal)
	_build_tail_surfaces(st_body, pal)

	var airframe_mesh := st_body.commit()
	if airframe_mesh != null and airframe_mesh.get_surface_count() > 0:
		airframe_mesh.surface_set_material(0, _get_airframe_mat())

	var glass_mesh := st_glass.commit()
	if glass_mesh != null and glass_mesh.get_surface_count() > 0:
		glass_mesh.surface_set_material(0, _get_glass_mat())

	var avionics_mesh := st_av.commit()
	if avionics_mesh != null and avionics_mesh.get_surface_count() > 0:
		avionics_mesh.surface_set_material(0, _get_avionics_mat())

	var entry := {
		"airframe": airframe_mesh,
		"glass": glass_mesh,
		"avionics": avionics_mesh,
	}
	_livery_mesh_cache[livery_id] = entry
	return entry


# ==============================================================================
# 1. 16-STATION SMOOTH LOFTED FUSELAGE + CURVED PANORAMIC COCKPIT WINDSHIELD
# ==============================================================================
static func _build_lofted_fuselage_and_glass(st_body: SurfaceTool, st_glass: SurfaceTool, pal: Dictionary) -> void:
	# 16 stations: [z, y_bot, y_top, half_w, superellipse_power]
	# Cabin half-width peaks at 1.18m (<= 1.22m), nose at -6.75m, tail boom end at +8.85m (fin to +9.95m -> 16.70m)
	var stations: Array[Array] = [
		[-6.75, 1.24, 1.32, 0.08, 2.0],  # 0: Nose radome tip
		[-6.50, 1.00, 1.56, 0.44, 2.0],  # 1: Radome nose curve
		[-6.05, 0.80, 1.72, 0.78, 2.2],  # 2: Radome bulkhead seam
		[-5.40, 0.69, 1.82, 0.98, 2.5],  # 3: Nose brow / windshield lower sill
		[-4.65, 0.65, 2.40, 1.11, 2.8],  # 4: Forward cockpit panoramic sweep
		[-3.85, 0.65, 2.80, 1.16, 3.0],  # 5: Mid cockpit / windshield header
		[-2.95, 0.65, 2.88, 1.18, 3.2],  # 6: Aft cockpit B-pillar
		[-2.15, 0.65, 2.90, 1.18, 3.2],  # 7: Forward main cabin
		[-0.65, 0.65, 2.90, 1.18, 3.2],  # 8: Mid cabin (under MainRotorHub)
		[ 0.95, 0.67, 2.88, 1.16, 3.1],  # 9: Aft cabin / sponson trailing edge
		[ 2.15, 0.86, 2.82, 1.02, 2.8],  # 10: Aft belly upsweep start
		[ 3.35, 1.38, 2.74, 0.72, 2.4],  # 11: Rear cargo fairing taper
		[ 4.65, 1.76, 2.66, 0.48, 2.1],  # 12: Forward tail boom
		[ 6.10, 1.88, 2.60, 0.37, 2.0],  # 13: Mid tail boom
		[ 7.55, 1.96, 2.56, 0.29, 2.0],  # 14: Aft tail boom
		[ 8.85, 2.04, 2.52, 0.22, 2.0],  # 15: Tail boom end cap under tail fin
	]

	var n_st := stations.size()
	var rings: Array[Array] = []
	var ring_centers: Array[Vector3] = []
	for si in range(n_st):
		var st_def: Array = stations[si]
		var z: float = float(st_def[0])
		var y_bot: float = float(st_def[1])
		var y_top: float = float(st_def[2])
		var hw: float = float(st_def[3])
		var pwr: float = float(st_def[4])
		var y_mid := (y_bot + y_top) * 0.5
		var hh := (y_top - y_bot) * 0.5
		var exp_s := 2.0 / pwr
		var pts: Array[Vector3] = []
		for k in range(RING_SEGS):
			var th := (float(k) / float(RING_SEGS)) * TAU
			var sx := sin(th)
			var cy := cos(th)
			var px := signf(sx) * pow(absf(sx), exp_s) * hw
			var py := y_mid + signf(cy) * pow(absf(cy), exp_s) * hh
			pts.append(Vector3(px, py, z))
		rings.append(pts)
		ring_centers.append(Vector3(0.0, y_mid, z))

	# Precompute smooth outward vertex normals across the 16x20 grid
	var normals: Array[Array] = []
	for si in range(n_st):
		var n_row: Array[Vector3] = []
		var ring: Array = rings[si]
		var center: Vector3 = ring_centers[si]
		for k in range(RING_SEGS):
			var kp := (k - 1 + RING_SEGS) % RING_SEGS
			var kn := (k + 1) % RING_SEGS
			var t_ring := (ring[kn] as Vector3) - (ring[kp] as Vector3)
			var p_prev: Vector3 = rings[maxi(si - 1, 0)][k]
			var p_next: Vector3 = rings[mini(si + 1, n_st - 1)][k]
			var t_long := p_next - p_prev
			var nrm := t_long.cross(t_ring)
			var radial := (ring[k] as Vector3) - center
			if nrm.length_squared() < 1e-8:
				nrm = radial
			if nrm.dot(radial) < 0.0:
				nrm = -nrm
			n_row.append(nrm.normalized() if nrm.length_squared() > 1e-8 else Vector3.UP)
		normals.append(n_row)

	var c_glass := Color(0.28, 0.44, 0.56, 0.24)
	var c_interior: Color = pal["interior"]
	var c_dark: Color = pal["dark"]

	# Emit lofted fuselage panels + routed curved panoramic cockpit windshield glass!
	for si in range(n_st - 1):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var nr0: Array = normals[si]
		var nr1: Array = normals[si + 1]
		var c0: Vector3 = ring_centers[si]
		var c1: Vector3 = ring_centers[si + 1]
		var seg_center := (c0 + c1) * 0.5

		for k in range(RING_SEGS):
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
			var out_hint := (mid - seg_center).normalized()

			# Route curved panoramic cockpit windshield & side cockpit windows to st_glass (alpha = 0.24)!
			# Stations 3->4 and 4->5: full upper panoramic windshield (k in 0..4 and 15..19 -> zero center post!)
			# Station 5->6: side cockpit door windows (k in 2..4 and 15..17) while roof crown (18,19,0,1) stays opaque!
			var is_glass := false
			if (si == 3 or si == 4) and (k <= 4 or k >= 15):
				is_glass = true
			elif si == 5 and ((k >= 2 and k <= 4) or (k >= 15 and k <= 17)):
				is_glass = true

			if is_glass:
				_st_quad_smooth_outward(st_glass, p00, n00, p01, n01, p11, n11, p10, n10, c_glass, out_hint)
			else:
				var col := _sample_fuselage_livery_color(mid, k, si, pal)
				_st_quad_smooth_outward(st_body, p00, n00, p01, n01, p11, n11, p10, n10, col, out_hint)

				# Add solid inner cockpit charcoal lining along stations 3..6 so interior camera sees ZERO backface holes!
				if si >= 3 and si <= 5:
					var inset := 0.045
					var ip00 := p00 - n00 * inset
					var ip01 := p01 - n01 * inset
					var ip11 := p11 - n11 * inset
					var ip10 := p10 - n10 * inset
					_st_quad_smooth_outward(st_body, ip00, -n00, ip10, -n10, ip11, -n11, ip01, -n01, c_interior, -out_hint)

	# Close rounded weather-radar nose cone tip (station 0)
	var nose_tip := Vector3(0.0, 1.28, -6.82)
	var r_nose: Array = rings[0]
	var c_radome: Color = pal["radome"]
	for k in range(RING_SEGS):
		var kn := (k + 1) % RING_SEGS
		_st_tri_outward(st_body, nose_tip, r_nose[k], r_nose[kn], c_radome, Vector3(0.0, 0.0, -1.0))

	# Close aft tail boom end cap (station 15)
	var tail_tip := Vector3(0.0, 2.28, 9.02)
	var r_tail: Array = rings[n_st - 1]
	var c_boom: Color = pal["boom_upper"]
	for k in range(RING_SEGS):
		var kn := (k + 1) % RING_SEGS
		_st_tri_outward(st_body, tail_tip, r_tail[kn], r_tail[k], c_boom, Vector3(0.0, 0.0, 1.0))

	# Slender aerodynamic cockpit windshield mullions (A-pillars at k=2 & k=18, sills at k=5 & k=15, header arch at st 5)
	# Kept strictly offset at |x| >= 0.72 so center forward view from _cabin_pivot (0, 2.22, -3.55) is 100% panoramic!
	for pillar_k: int in [2, 5, 15, 18]:
		var pa: Vector3 = rings[3][pillar_k]
		var pb: Vector3 = rings[4][pillar_k]
		var pc: Vector3 = rings[5][pillar_k]
		var pd: Vector3 = rings[6][pillar_k]
		var thick := 0.055 if (pillar_k == 2 or pillar_k == 18) else 0.060
		_st_beam(st_body, pa, pb, thick, thick, c_dark)
		_st_beam(st_body, pb, pc, thick, thick, c_dark)
		if pillar_k == 2 or pillar_k == 18:
			_st_beam(st_body, pc, pd, 0.055, 0.055, c_dark)
	# Windshield lower brow frame (st 3) and upper roof arch frame (st 5)
	for fk: int in [15, 16, 17, 18, 19, 0, 1, 2, 3, 4]:
		var fkn := (fk + 1) % RING_SEGS
		_st_beam(st_body, rings[3][fk], rings[3][fkn], 0.055, 0.055, c_dark)
		_st_beam(st_body, rings[5][fk], rings[5][fkn], 0.055, 0.055, c_dark)
	# Cockpit door vertical aft B-pillars (station 6, k = 2..5 and 15..18)
	for bk: int in [2, 3, 4, 15, 16, 17]:
		var bkn := (bk + 1) % RING_SEGS
		_st_beam(st_body, rings[6][bk], rings[6][bkn], 0.065, 0.065, c_dark)


static func _sample_fuselage_livery_color(mid: Vector3, k: int, si: int, pal: Dictionary) -> Color:
	var mode: String = str(pal["mode"])
	var c_upper: Color = pal["upper"]
	var c_lower: Color = pal["lower"]
	var c_accent: Color = pal["accent"]
	var c_accent2: Color = pal["accent2"]
	var c_radome: Color = pal["radome"]

	# Weather radar dark nose tip cone (stations 0..1)
	if si == 0:
		return c_radome
	if si == 1:
		return c_accent if (mode != "navy_vn8618" and mid.y > 1.24) else c_radome
	# Anti-glare matte black nose top deck right ahead of windshield (station 2..3 top)
	if si == 2 and (k <= 2 or k >= 18):
		return pal["dark"]

	# Tail boom (stations 11..14)
	if si >= 11:
		if mode == "sar_island":
			if si == 13 or (si == 14 and mid.y > 2.22):
				return c_accent  # High-vis orange SAR tail-boom band
			return pal["boom_upper"] if mid.y >= 2.18 else pal["boom_lower"]
		elif mode == "csb_sar":
			if si == 13:
				return c_accent  # Bold Coast Guard orange tail band
			return pal["boom_upper"] if mid.y >= 2.15 else pal["boom_lower"]
		else:
			# navy_vn8618: naval blue tail boom with crisp crimson mid band
			if si == 13:
				return c_accent
			return pal["boom_upper"] if mid.y >= 2.20 else pal["boom_lower"]

	# Main cabin & forward fuselage (stations 2..10)
	if mode == "csb_sar":
		# Coast Guard iconic slanted red-orange & blue racing slash across cabin sides!
		var slash_u := mid.z + (mid.y - 1.55) * 0.72
		if mid.y > 1.05 and mid.y < 2.68 and absf(mid.x) > 0.70:
			if slash_u > -1.35 and slash_u < -0.15:
				return c_accent   # Bold red-orange Coast Guard slash
			if slash_u >= -0.15 and slash_u < 0.30:
				return c_accent2  # Companion Vietnam Coast Guard Blue stripe
		return c_lower if mid.y < 1.18 else c_upper
	elif mode == "navy_vn8618":
		# Navy transport: White upper cabin, Crimson cheatline band, Deep Naval Blue lower hull!
		if mid.y >= 1.38 and mid.y <= 1.66 and mid.z > -5.2 and mid.z < 2.6:
			return c_accent
		return c_lower if mid.y < 1.38 else c_upper
	else:
		# sar_island: White upper, Navy lower belly, High-vis Rescue Orange diagonal flash + nose band
		var sar_u := mid.z + (mid.y - 1.55) * 0.58
		if mid.y > 1.15 and mid.y < 2.62 and absf(mid.x) > 0.70 and sar_u > -0.75 and sar_u < 0.45:
			return c_accent
		if si == 2 and mid.y >= 1.12 and mid.y <= 1.48:
			return c_accent
		return c_lower if mid.y < 1.24 else c_upper


# ==============================================================================
# 2. COCKPIT INTERIOR (2 Pilot Seats, Cyclic Sticks, Pedestal & Emissive MFDs)
#    Strictly clear around _cabin_pivot = (0.0, 2.22, -3.55)!
# ==============================================================================
static func _build_cockpit_interior(st_body: SurfaceTool, st_av: SurfaceTool, pal: Dictionary) -> void:
	var c_int: Color = pal["interior"]
	var c_dark: Color = pal["dark"]
	var c_seat: Color = pal["seat"]
	var c_trim: Color = pal["seat_trim"]
	var c_metal: Color = pal["metal"]

	# Cockpit floor deck & aft cabin bulkhead (at z = -2.55, well behind camera z = -3.55!)
	_st_box(st_body, Vector3(0.0, 1.10, -3.85), Vector3(1.96, 0.08, 2.55), c_int)
	# Aft cabin bulkhead flanking left/right with dark central cabin passage
	_st_box(st_body, Vector3(-0.76, 1.98, -2.58), Vector3(0.56, 1.68, 0.12), c_int)
	_st_box(st_body, Vector3( 0.76, 1.98, -2.58), Vector3(0.56, 1.68, 0.12), c_int)
	_st_box(st_body, Vector3( 0.00, 2.62, -2.58), Vector3(1.04, 0.40, 0.12), c_int)
	_st_box(st_body, Vector3( 0.00, 1.92, -1.95), Vector3(1.40, 1.56, 0.08), c_dark)  # Dark cabin backdrop

	# Forward avionics glare-shield dash (y = 1.14..1.72, z = -4.85..-4.22 -> cleanly BELOW camera y = 2.22!)
	_st_box(st_body, Vector3(0.0, 1.42, -4.55), Vector3(1.82, 0.56, 0.58), c_dark)
	_st_box(st_body, Vector3(0.0, 1.72, -4.52), Vector3(1.88, 0.06, 0.68), c_int, Vector3(0.10, 0.0, 0.0))
	# Center avionics pedestal / throttle & FMS console between pilots
	_st_box(st_body, Vector3(0.0, 1.32, -3.82), Vector3(0.32, 0.38, 1.05), c_dark)
	# Twin throttle/collective levers beside pedestal
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st_body, Vector3(sx * 0.21, 1.46, -3.65), 0.018, 0.018, 0.42, c_metal, 6, Vector3(0.92, 0.0, 0.0))
		_st_cyl(st_body, Vector3(sx * 0.21, 1.58, -3.84), 0.030, 0.028, 0.14, c_dark, 6, Vector3(0.92, 0.0, 0.0))

	# 2 Sculpted Pilot Seats (Port & Starboard at x = +-0.48, backrest at z = -3.12 -> clear of camera (0, 2.22, -3.55)!)
	for sx: float in [-1.0, 1.0]:
		var px := sx * 0.48
		# Pedestal base + cushioned seat pan
		_st_box(st_body, Vector3(px, 1.24, -3.44), Vector3(0.42, 0.24, 0.46), c_dark)
		_st_box(st_body, Vector3(px, 1.40, -3.46), Vector3(0.46, 0.10, 0.48), c_seat)
		# Contoured backrest + winged lumbar bolsters + headrest
		_st_box(st_body, Vector3(px, 1.78, -3.18), Vector3(0.44, 0.68, 0.11), c_seat, Vector3(-0.14, 0.0, 0.0))
		_st_box(st_body, Vector3(px, 2.18, -3.12), Vector3(0.28, 0.22, 0.10), c_dark, Vector3(-0.10, 0.0, 0.0))
		# Safety shoulder harness accents
		_st_box(st_body, Vector3(px - 0.11, 1.80, -3.24), Vector3(0.05, 0.56, 0.02), c_trim, Vector3(-0.14, 0.0, 0.0))
		_st_box(st_body, Vector3(px + 0.11, 1.80, -3.24), Vector3(0.05, 0.56, 0.02), c_trim, Vector3(-0.14, 0.0, 0.0))
		# Curved Cyclic Control Stick rising between pilot knees!
		_st_cyl(st_body, Vector3(px, 1.38, -3.92), 0.020, 0.018, 0.54, c_metal, 6, Vector3(-0.22, 0.0, 0.0))
		_st_cyl(st_body, Vector3(px, 1.66, -3.85), 0.028, 0.024, 0.14, c_dark, 6, Vector3(0.18, 0.0, 0.0))
		_st_box(st_body, Vector3(px, 1.72, -3.86), Vector3(0.05, 0.04, 0.06), c_trim)
		# Seated Pilot merged directly into AirframeMesh (+0 DC, clear of _cabin_pivot (0.0, 2.22, -3.55)!)
		_st_add_seated_pilot(st_body, Vector3(px, 1.40, -3.30), sx, pal)

	# Overhead cockpit switch panel (at y = 2.66, z = -3.72 -> well ABOVE camera y = 2.22!)
	_st_box(st_body, Vector3(0.0, 2.68, -3.62), Vector3(0.46, 0.08, 0.64), c_dark, Vector3(0.12, 0.0, 0.0))

	# Softly Emissive Glass-Cockpit 4x MFD Avionics Displays + Center Warning Strip (0 dynamic lights!)
	var c_mfd_cyan := Color(0.22, 0.82, 0.96)
	var c_mfd_green := Color(0.26, 0.90, 0.44)
	var c_mfd_amber := Color(0.96, 0.74, 0.20)
	var mfd_xs: Array[float] = [-0.64, -0.24, 0.24, 0.64]
	for mi in range(mfd_xs.size()):
		var mx: float = mfd_xs[mi]
		var col := c_mfd_cyan if (mi == 0 or mi == 3) else c_mfd_green
		# Tilted MFD glass panel facing aft (+Z) toward pilots & camera!
		_st_box(st_av, Vector3(mx, 1.54, -4.24), Vector3(0.28, 0.21, 0.02), col, Vector3(-0.22, 0.0, 0.0))
		# Soft horizon/gauge highlight bar
		_st_box(st_av, Vector3(mx, 1.58, -4.225), Vector3(0.22, 0.03, 0.012), c_mfd_amber, Vector3(-0.22, 0.0, 0.0))
	# Center FMS keypad glow & annunciator strip
	_st_box(st_av, Vector3(0.0, 1.52, -3.96), Vector3(0.20, 0.018, 0.26), c_mfd_green)
	_st_box(st_av, Vector3(0.0, 1.67, -4.23), Vector3(0.28, 0.04, 0.015), c_mfd_amber)


## Minimalist procedural seated pilot (22 vertex-colored boxes, +0 DC merged into AirframeMesh).
## Seat anchor: seat_pos = ( +-0.48, 1.40, -3.30 ). Helmet front Z = -3.44 sits strictly behind
## _cabin_pivot (0.0, 2.22, -3.55) and laterally offset |x| >= 0.37m -> zero camera obstruction.
static func _st_add_seated_pilot(st: SurfaceTool, seat_pos: Vector3, side_sign: float, pal: Dictionary) -> void:
	var c_suit: Color = pal["pilot_suit"]
	var c_vest: Color = pal["pilot_vest"]
	var c_board: Color = pal["pilot_board"]
	var c_gold: Color = pal["pilot_gold"]
	var c_helm: Color = pal["pilot_helmet"]
	var c_visor: Color = pal["pilot_visor"]
	var c_dark: Color = pal["dark"]

	var px := seat_pos.x
	var sy := seat_pos.y
	var sz := seat_pos.z

	# 1. Pelvis / seated hips + thighs + lower legs with boots (7 boxes)
	_st_box(st, Vector3(px, sy + 0.10, sz - 0.04), Vector3(0.34, 0.13, 0.28), c_suit)
	for lx: float in [-0.10, 0.10]:
		_st_box(st, Vector3(px + lx, sy + 0.11, sz - 0.24), Vector3(0.125, 0.12, 0.34), c_suit)
		_st_box(st, Vector3(px + lx, sy - 0.08, sz - 0.43), Vector3(0.105, 0.28, 0.11), c_suit, Vector3(0.24, 0.0, 0.0))
		_st_box(st, Vector3(px + lx, sy - 0.23, sz - 0.49), Vector3(0.105, 0.08, 0.16), c_dark)

	# 2. Reclined flight-suit torso, harness straps, shoulder boards & gold rank stripes (7 boxes)
	_st_box(st, Vector3(px, sy + 0.34, sz + 0.01), Vector3(0.34, 0.41, 0.20), c_suit, Vector3(-0.12, 0.0, 0.0))
	for sx_h: float in [-0.10, 0.10]:
		_st_box(st, Vector3(px + sx_h, sy + 0.36, sz - 0.09), Vector3(0.055, 0.34, 0.028), c_vest, Vector3(-0.12, 0.0, 0.0))
	for sx_s: float in [-0.125, 0.125]:
		_st_box(st, Vector3(px + sx_s, sy + 0.545, sz + 0.03), Vector3(0.105, 0.024, 0.055), c_board, Vector3(-0.10, 0.0, 0.0))
		_st_box(st, Vector3(px + sx_s, sy + 0.560, sz + 0.03), Vector3(0.082, 0.012, 0.022), c_gold, Vector3(-0.10, 0.0, 0.0))

	# 3. Arms reaching forward to cyclic stick & collective lever + flight gloves (6 boxes)
	var out_sh := Vector3(px + side_sign * 0.18, sy + 0.47, sz)
	var out_el := Vector3(px + side_sign * 0.20, sy + 0.28, sz - 0.25)
	var out_hd := Vector3(px + side_sign * 0.02, sy + 0.31, sz - 0.53)
	_st_beam(st, out_sh, out_el, 0.088, 0.088, c_suit)
	_st_beam(st, out_el, out_hd, 0.074, 0.074, c_suit)
	_st_box(st, out_hd, Vector3(0.068, 0.064, 0.084), c_dark)

	var in_sh := Vector3(px - side_sign * 0.18, sy + 0.47, sz)
	var in_el := Vector3(px - side_sign * 0.20, sy + 0.26, sz - 0.22)
	var in_hd := Vector3(side_sign * 0.23, sy + 0.20, sz - 0.46)
	_st_beam(st, in_sh, in_el, 0.088, 0.088, c_suit)
	_st_beam(st, in_el, in_hd, 0.074, 0.074, c_suit)
	_st_box(st, in_hd, Vector3(0.068, 0.064, 0.084), c_dark)

	# 4. Crisp white aviation helmet, crown dome, dark smoked visor & mic boom guard (4 boxes -> 24 total)
	_st_box(st, Vector3(px, sy + 0.70, sz - 0.01), Vector3(0.21, 0.20, 0.22), c_helm)
	_st_box(st, Vector3(px, sy + 0.81, sz - 0.01), Vector3(0.16, 0.045, 0.17), c_helm)
	_st_box(st, Vector3(px, sy + 0.71, sz - 0.105), Vector3(0.185, 0.095, 0.065), c_visor)
	_st_box(st, Vector3(px, sy + 0.62, sz - 0.105), Vector3(0.075, 0.055, 0.065), c_dark)


# ==============================================================================
# 3. TWIN ROOF MAKILA 2A TURBOSHAFT ENGINE NACELLES, MGB COWLING & EXHAUSTS
# ==============================================================================
static func _build_twin_makila_nacelles(st: SurfaceTool, pal: Dictionary) -> void:
	var c_nac: Color = pal["nacelle"]
	var c_dark: Color = pal["dark"]
	var c_metal: Color = pal["metal"]
	var c_exh: Color = pal["exhaust"]
	var c_upper: Color = pal["upper"]
	var c_acc: Color = pal["accent"]

	# Central Main Gearbox (MGB) sculpted doghouse cowling under MainRotorHub (0, 4.25, -0.65)
	var mgb_stations: Array[Array] = [
		[-2.40, 2.80, 3.06, 0.42],
		[-1.75, 2.82, 3.54, 0.64],
		[-0.65, 2.82, 3.64, 0.72],
		[ 0.65, 2.82, 3.58, 0.66],
		[ 1.85, 2.80, 3.46, 0.52],
		[ 2.85, 2.74, 3.16, 0.34],
		[ 3.80, 2.66, 2.78, 0.16],
	]
	_build_simple_loft(st, mgb_stations, 12, c_nac)
	# Rotor mast collar pedestal & aft beacon pad at (0, 3.54, 2.25)
	_st_cyl(st, Vector3(0.0, 3.66, -0.65), 0.34, 0.44, 0.28, c_dark, 12)
	_st_cyl(st, Vector3(0.0, 3.52, 2.25), 0.12, 0.16, 0.18, c_upper, 8)

	# Twin Port & Starboard Makila 2A Turboshaft Engine Nacelles + Intakes + Angled Exhausts
	for sx: float in [-1.0, 1.0]:
		var ex := sx * 0.56
		# Sculpted tubular engine nacelle housing
		_st_cyl(st, Vector3(ex, 3.18, -0.25), 0.34, 0.34, 3.70, c_nac, 12, Vector3(PI * 0.5, 0.0, 0.0))
		# Tapered forward air intake scoop fairing
		_st_cyl(st, Vector3(ex, 3.18, -2.38), 0.26, 0.34, 0.60, c_nac, 12, Vector3(PI * 0.5, 0.0, 0.0))
		# Dark recessed intake lip & protective FOD intake grille
		_st_cyl(st, Vector3(ex, 3.18, -2.68), 0.23, 0.23, 0.08, c_dark, 12, Vector3(PI * 0.5, 0.0, 0.0))
		for gi in range(-2, 3):
			_st_box(st, Vector3(ex + float(gi) * 0.075, 3.18, -2.71), Vector3(0.018, 0.36, 0.03), c_metal)
		# Aft nacelle taper cone
		_st_cyl(st, Vector3(ex, 3.18, 1.88), 0.34, 0.24, 0.62, c_nac, 12, Vector3(PI * 0.5, 0.0, 0.0))
		# Twin angled round metallic exhaust nozzles ejecting aft & slightly outward (+-24 deg)
		_st_cyl(st, Vector3(ex + sx * 0.18, 3.18, 2.34), 0.20, 0.23, 0.72, c_metal, 12, Vector3(PI * 0.5, sx * 0.42, 0.0))
		_st_cyl(st, Vector3(ex + sx * 0.31, 3.18, 2.62), 0.16, 0.16, 0.14, c_exh, 10, Vector3(PI * 0.5, sx * 0.42, 0.0))
		# Side engine inspection access louvres & accent stripe
		_st_box(st, Vector3(ex + sx * 0.33, 3.20, -0.40), Vector3(0.04, 0.20, 1.35), c_dark)
		_st_box(st, Vector3(ex + sx * 0.32, 3.36, -0.25), Vector3(0.04, 0.08, 2.85), c_acc)


# ==============================================================================
# 4. SCULPTED LATERAL SPONSON PODS (Housing Main Gear & Nav Lamp Tips +-1.80m)
# ==============================================================================
static func _build_lateral_sponsons(st: SurfaceTool, pal: Dictionary) -> void:
	var c_spon: Color = pal["sponson"]
	var c_top: Color = pal["sponson_top"]
	var c_dark: Color = pal["dark"]

	for sx: float in [-1.0, 1.0]:
		# 6-station teardrop sponson pod protruding cleanly from cabin side x=1.08 out to tip x=1.80!
		var sp_st: Array[Array] = [
			[-1.68, 0.88, 1.12, 1.08, 1.24],
			[-1.25, 0.68, 1.32, 1.06, 1.66],
			[-0.55, 0.62, 1.36, 1.04, 1.80],
			[ 0.15, 0.62, 1.34, 1.04, 1.78],
			[ 0.68, 0.72, 1.26, 1.04, 1.56],
			[ 1.08, 0.88, 1.12, 1.04, 1.18],
		]
		var s_segs := 10
		var sp_rings: Array[Array] = []
		var sp_ctrs: Array[Vector3] = []
		for i in range(sp_st.size()):
			var d: Array = sp_st[i]
			var z: float = float(d[0])
			var yb: float = float(d[1])
			var yt: float = float(d[2])
			var x_in: float = float(d[3])
			var x_out: float = float(d[4])
			var ym := (yb + yt) * 0.5
			var hh := (yt - yb) * 0.5
			var xm := (x_in + x_out) * 0.5
			var hw := (x_out - x_in) * 0.5
			var ring: Array[Vector3] = []
			for k in range(s_segs):
				var th := (float(k) / float(s_segs)) * TAU
				var rx := xm + cos(th) * hw
				var ry := ym + sin(th) * hh
				ring.append(Vector3(sx * rx, ry, z))
			sp_rings.append(ring)
			sp_ctrs.append(Vector3(sx * xm, ym, z))

		for i in range(sp_st.size() - 1):
			var r0: Array = sp_rings[i]
			var r1: Array = sp_rings[i + 1]
			var ctr := (sp_ctrs[i] + sp_ctrs[i + 1]) * 0.5
			for k in range(s_segs):
				var kn := (k + 1) % s_segs
				var p00: Vector3 = r0[k]
				var p01: Vector3 = r0[kn]
				var p11: Vector3 = r1[kn]
				var p10: Vector3 = r1[k]
				var mid := (p00 + p01 + p11 + p10) * 0.25
				var col := c_top if mid.y > 1.16 else c_spon
				_st_quad_outward(st, p00, p01, p11, p10, col, mid - ctr)

		# Close fore & aft sponson tips + recessed wheel well dark plate underneath
		var p_fore := Vector3(sx * 1.16, 1.00, -1.78)
		var p_aft := Vector3(sx * 1.12, 1.00, 1.16)
		for k in range(s_segs):
			var kn := (k + 1) % s_segs
			_st_tri_outward(st, p_fore, sp_rings[0][k], sp_rings[0][kn], c_spon, Vector3(0.0, 0.0, -1.0))
			_st_tri_outward(st, p_aft, sp_rings[sp_st.size() - 1][kn], sp_rings[sp_st.size() - 1][k], c_spon, Vector3(0.0, 0.0, 1.0))
		_st_box(st, Vector3(sx * 1.46, 0.62, -0.25), Vector3(0.46, 0.06, 0.88), c_dark)


# ==============================================================================
# 5. 3 ARTICULATED LANDING GEAR STRUTS (Oleo Shock Pistons + Rubber Tires Y=0.0)
# ==============================================================================
static func _build_landing_gear(st: SurfaceTool, pal: Dictionary) -> void:
	var c_tire: Color = pal["dark"]
	var c_strut: Color = pal["metal"]
	var c_chrome: Color = pal["chrome"]

	# A. Nose Twin-Wheel Articulated Landing Gear at z = -4.65 (tires radius 0.24 -> touch Y = 0.00!)
	var nz := -4.65
	_st_box(st, Vector3(0.0, 0.68, nz), Vector3(0.46, 0.12, 0.56), c_tire)  # Nose gear bay recess
	_st_cyl(st, Vector3(0.0, 0.62, nz), 0.055, 0.062, 0.36, c_strut, 8)     # Upper cylinder barrel
	_st_cyl(st, Vector3(0.0, 0.36, nz), 0.038, 0.038, 0.26, c_chrome, 8)    # Chrome oleo shock piston
	_st_beam(st, Vector3(0.0, 0.44, nz + 0.04), Vector3(0.0, 0.72, nz + 0.38), 0.045, 0.045, c_strut)  # Drag brace
	# Torque scissor links
	_st_beam(st, Vector3(0.0, 0.52, nz + 0.05), Vector3(0.0, 0.40, nz + 0.15), 0.030, 0.030, c_strut)
	_st_beam(st, Vector3(0.0, 0.40, nz + 0.15), Vector3(0.0, 0.28, nz + 0.05), 0.030, 0.030, c_strut)
	# Axle + twin rubber nose tires (center y = 0.24, radius = 0.24 -> bottom at exact Y = 0.00!)
	_st_cyl(st, Vector3(0.0, 0.24, nz), 0.032, 0.032, 0.44, c_strut, 8, Vector3(0.0, 0.0, PI * 0.5))
	for wx: float in [-0.15, 0.15]:
		_st_cyl(st, Vector3(wx, 0.24, nz), 0.24, 0.24, 0.14, c_tire, 14, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(wx, 0.24, nz), 0.11, 0.11, 0.155, c_chrome, 10, Vector3(0.0, 0.0, PI * 0.5))

	# B. Port & Starboard Main Articulated Landing Gear under Sponsons (z = -0.25, tires radius 0.31 -> Y = 0.00!)
	var mz := -0.25
	for sx: float in [-1.0, 1.0]:
		var mx := sx * 1.48
		# Upper main strut & diagonal retract actuator into sponson
		_st_cyl(st, Vector3(mx, 0.72, mz), 0.068, 0.075, 0.44, c_strut, 8, Vector3(0.0, 0.0, sx * 0.12))
		_st_cyl(st, Vector3(mx + sx * 0.02, 0.44, mz), 0.046, 0.046, 0.28, c_chrome, 8)  # Oleo shock piston
		_st_beam(st, Vector3(mx, 0.48, mz), Vector3(sx * 1.08, 0.82, mz - 0.36), 0.050, 0.050, c_strut)  # Side stay
		_st_beam(st, Vector3(mx, 0.48, mz), Vector3(sx * 1.24, 0.82, mz + 0.38), 0.045, 0.045, c_strut)  # Aft brace
		# Axle + twin main rubber tires (center y = 0.31, radius = 0.31 -> bottom at exact Y = 0.00!)
		_st_cyl(st, Vector3(mx, 0.31, mz), 0.040, 0.040, 0.48, c_strut, 8, Vector3(0.0, 0.0, PI * 0.5))
		for dw: float in [-0.13, 0.13]:
			_st_cyl(st, Vector3(mx + dw, 0.31, mz), 0.31, 0.31, 0.17, c_tire, 14, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl(st, Vector3(mx + dw, 0.31, mz), 0.14, 0.14, 0.185, c_chrome, 10, Vector3(0.0, 0.0, PI * 0.5))


# ==============================================================================
# 6. SLIDING SIDE CABIN DOORS, OVAL PASSENGER WINDOWS & BOARDING STEPS
# ==============================================================================
static func _build_doors_windows_and_steps(st_body: SurfaceTool, st_glass: SurfaceTool, pal: Dictionary) -> void:
	var c_dark: Color = pal["dark"]
	var c_metal: Color = pal["metal"]
	var c_win_glass := Color(0.18, 0.32, 0.44, 0.58)
	var c_cab_back := Color(0.07, 0.11, 0.16)

	for sx: float in [-1.0, 1.0]:
		var wall_x := sx * 1.185
		# Sliding cabin door outline seams & external upper/lower slide rails (z = -1.95..+1.85)
		_st_box(st_body, Vector3(wall_x + sx * 0.012, 2.52, -0.05), Vector3(0.032, 0.045, 3.85), c_metal)  # Top door rail
		_st_box(st_body, Vector3(wall_x + sx * 0.012, 1.38,  0.42), Vector3(0.030, 0.040, 2.95), c_dark)   # Mid slide track
		# Door vertical panel trim edges (z = -1.95 and z = +0.15)
		_st_box(st_body, Vector3(wall_x, 1.88, -1.95), Vector3(0.020, 1.24, 0.032), c_dark)
		_st_box(st_body, Vector3(wall_x, 1.88,  0.15), Vector3(0.020, 1.24, 0.032), c_dark)
		# External brushed-metal sliding door handle
		_st_box(st_body, Vector3(wall_x + sx * 0.022, 1.62, -1.72), Vector3(0.036, 0.06, 0.24), c_metal)
		# Cockpit pilot door handle
		_st_box(st_body, Vector3(sx * 1.16, 1.54, -3.05), Vector3(0.032, 0.05, 0.18), c_metal)

		# Boarding steps beneath cabin doors (clear above ground & ahead of sponson!)
		_st_box(st_body, Vector3(sx * 1.25, 0.64, -2.18), Vector3(0.24, 0.04, 0.72), c_dark)
		_st_beam(st_body, Vector3(sx * 1.08, 0.76, -2.48), Vector3(sx * 1.32, 0.64, -2.48), 0.035, 0.035, c_metal)
		_st_beam(st_body, Vector3(sx * 1.08, 0.76, -1.88), Vector3(sx * 1.32, 0.64, -1.88), 0.035, 0.035, c_metal)

		# 4 Rounded-Oval Cabin Passenger Windows per side (raised dark rubber bezel + dark cabin backing + glossy pane!)
		var win_zs: Array[float] = [-2.28, -1.28, -0.28, 0.72]
		for wz in win_zs:
			var wy := 2.02
			var rx_z := 0.32
			var ry_y := 0.24
			var w_segs := 12
			var bx := wall_x + sx * 0.008
			var gx := wall_x + sx * 0.018
			var out_n := Vector3(sx, 0.0, 0.0)
			var ctr_b := Vector3(bx, wy, wz)
			var ctr_g := Vector3(gx, wy, wz)
			for wi in range(w_segs):
				var a0 := (float(wi) / float(w_segs)) * TAU
				var a1 := (float(wi + 1) / float(w_segs)) * TAU
				var p0_in := Vector3(bx, wy + sin(a0) * ry_y, wz + cos(a0) * rx_z)
				var p1_in := Vector3(bx, wy + sin(a1) * ry_y, wz + cos(a1) * rx_z)
				var p0_out := Vector3(bx + sx * 0.010, wy + sin(a0) * (ry_y + 0.055), wz + cos(a0) * (rx_z + 0.055))
				var p1_out := Vector3(bx + sx * 0.010, wy + sin(a1) * (ry_y + 0.055), wz + cos(a1) * (rx_z + 0.055))
				# Dark rubber bezel frame + recessed cabin interior backing in AirframeMesh
				_st_quad_outward(st_body, p0_in, p1_in, p1_out, p0_out, c_dark, out_n)
				_st_tri_outward(st_body, ctr_b, p0_in, p1_in, c_cab_back, out_n)
				# Glossy translucent passenger glass pane in CockpitGlassMesh
				var g0 := Vector3(gx, wy + sin(a0) * ry_y, wz + cos(a0) * rx_z)
				var g1 := Vector3(gx, wy + sin(a1) * ry_y, wz + cos(a1) * rx_z)
				_st_tri_outward(st_glass, ctr_g, g0, g1, c_win_glass, out_n)

	# Starboard upper cabin external SAR Rescue Hoist motor pod (above sliding door, x = +1.28, y = 2.68, z = -1.15)
	_st_cyl(st_body, Vector3(1.26, 2.68, -1.15), 0.14, 0.14, 0.62, pal["accent"], 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_beam(st_body, Vector3(1.06, 2.74, -1.35), Vector3(1.28, 2.68, -1.35), 0.05, 0.05, c_metal)
	_st_beam(st_body, Vector3(1.06, 2.74, -0.95), Vector3(1.28, 2.68, -0.95), 0.05, 0.05, c_metal)


# ==============================================================================
# 7. UNDER-NOSE FLIR EO/IR TURRET, WIRE-STRIKE CUTTERS & BLADE ANTENNAS
# ==============================================================================
static func _build_flir_and_antennas(st_body: SurfaceTool, st_av: SurfaceTool, pal: Dictionary) -> void:
	var c_dark: Color = pal["dark"]
	var c_metal: Color = pal["metal"]
	var c_upper: Color = pal["upper"]
	var c_lens := Color(0.16, 0.44, 0.62)

	# Gimballed Under-Nose FLIR Electro-Optical / Infrared Turret at (0.0, 0.52, -5.62)
	_st_cyl(st_body, Vector3(0.0, 0.72, -5.62), 0.15, 0.18, 0.18, c_dark, 10)
	_st_box(st_body, Vector3(0.0, 0.56, -5.62), Vector3(0.42, 0.24, 0.16), c_dark)  # Gimbal yoke arms
	_st_sphere(st_body, Vector3(0.0, 0.46, -5.62), Vector3(0.18, 0.18, 0.19), c_dark, 12, 8)
	# Multi-sensor EO/IR optical window facing forward (-Z)
	_st_cyl(st_body, Vector3(0.0, 0.46, -5.80), 0.085, 0.095, 0.05, c_metal, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st_av, Vector3(0.0, 0.46, -5.825), 0.068, 0.068, 0.018, c_lens, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Twin Pitot-Static Probes on forward nose flanks
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st_body, Vector3(sx * 0.78, 1.48, -5.88), 0.014, 0.018, 0.42, c_metal, 6, Vector3(PI * 0.5, 0.0, 0.0))

	# Upper & Lower Wire-Strike Protection System (WSPS) Cable Cutters
	_st_box(st_body, Vector3(0.0, 3.04, -3.62), Vector3(0.035, 0.36, 0.28), c_dark, Vector3(-0.45, 0.0, 0.0))
	_st_box(st_body, Vector3(0.0, 0.52, -4.12), Vector3(0.035, 0.28, 0.24), c_dark, Vector3(0.45, 0.0, 0.0))

	# Ventral VHF/UHF Swept Blade Antennas + Tail Boom Towel-Bar HF Antenna
	_st_box(st_body, Vector3(0.0, 0.42, 0.55), Vector3(0.030, 0.44, 0.22), c_upper, Vector3(-0.32, 0.0, 0.0))
	_st_box(st_body, Vector3(0.0, 1.54, 4.90), Vector3(0.028, 0.42, 0.18), c_upper, Vector3(-0.35, 0.0, 0.0))
	# Dorsal GPS/SATCOM fin + starboard tail-boom towel-bar antenna
	_st_box(st_body, Vector3(0.0, 2.74, 4.45), Vector3(0.04, 0.24, 0.34), c_upper, Vector3(-0.28, 0.0, 0.0))
	_st_beam(st_body, Vector3(0.32, 2.26, 4.40), Vector3(0.48, 2.26, 4.55), 0.025, 0.025, c_metal)
	_st_beam(st_body, Vector3(0.48, 2.26, 4.55), Vector3(0.44, 2.26, 7.15), 0.025, 0.025, c_metal)
	_st_beam(st_body, Vector3(0.44, 2.26, 7.15), Vector3(0.28, 2.26, 7.25), 0.025, 0.025, c_metal)


# ==============================================================================
# 8. HORIZONTAL STABILIZERS + ENDPLATE WINGLETS + SWEPT AERODYNAMIC TAIL FIN
# ==============================================================================
static func _build_tail_surfaces(st: SurfaceTool, pal: Dictionary) -> void:
	var c_fin: Color = pal["fin"]
	var c_stab: Color = pal["stab"]
	var c_wlet: Color = pal["winglet"]
	var c_acc: Color = pal["accent"]
	var c_dark: Color = pal["dark"]
	var c_metal: Color = pal["metal"]

	# A. Swept Aerodynamic Vertical Tail Fin (rises smoothly from tail boom z=7.45..8.95 up to top y=4.46, z=8.95..9.95!)
	var fin_sections: Array[Array] = [
		[2.16, 7.35, 8.95, 0.18],  # Root junction on tail boom
		[2.75, 7.82, 9.28, 0.15],
		[3.55, 8.35, 9.65, 0.13],  # Tail rotor gearbox level (y=3.60, z=9.15)
		[4.28, 8.85, 9.90, 0.10],
		[4.46, 9.02, 9.88, 0.07],  # Rounded top fin cap right beneath tail strobe (0, 4.48, 9.35)!
	]
	for fi in range(fin_sections.size() - 1):
		var s0: Array = fin_sections[fi]
		var s1: Array = fin_sections[fi + 1]
		var col_seg := c_acc if (pal["mode"] == "navy_vn8618" and fi >= 2) else c_fin
		_build_airfoil_fin_span(st, s0, s1, col_seg)
	# Close top fin cap
	var tf: Array = fin_sections[fin_sections.size() - 1]
	_st_box(st, Vector3(0.0, float(tf[0]), (float(tf[1]) + float(tf[2])) * 0.5), Vector3(float(tf[3]) * 1.4, 0.06, float(tf[2]) - float(tf[1])), c_fin)

	# Port-side Tail Rotor Gearbox Fairing connecting fin to TailRotorHub (-0.34, 3.60, 9.15)
	_st_cyl(st, Vector3(-0.18, 3.60, 9.15), 0.18, 0.24, 0.24, c_dark, 10, Vector3(0.0, 0.0, PI * 0.5))
	# Ventral tail bumper guard skid beneath aft tail boom
	_st_beam(st, Vector3(0.0, 2.04, 7.85), Vector3(0.0, 1.56, 8.65), 0.05, 0.05, c_metal)
	_st_beam(st, Vector3(0.0, 1.56, 8.65), Vector3(0.0, 2.08, 8.95), 0.05, 0.05, c_metal)

	# B. Tapered Horizontal Tail Stabilizers (y = 2.28, z = 8.25, span +-1.80m) + Vertical Endplate Winglets!
	for sx: float in [-1.0, 1.0]:
		var root_x := sx * 0.24
		var tip_x := sx * 1.80
		var y_st := 2.28
		# Airfoil slab loft from root chord (7.75..8.72) to tip chord (8.02..8.68)
		var r_le := Vector3(root_x, y_st, 7.75)
		var r_mid_t := Vector3(root_x, y_st + 0.085, 8.10)
		var r_mid_b := Vector3(root_x, y_st - 0.065, 8.10)
		var r_te := Vector3(root_x, y_st, 8.72)

		var t_le := Vector3(tip_x, y_st + 0.04, 8.02)
		var t_mid_t := Vector3(tip_x, y_st + 0.095, 8.26)
		var t_mid_b := Vector3(tip_x, y_st - 0.035, 8.26)
		var t_te := Vector3(tip_x, y_st + 0.04, 8.68)

		_st_quad_outward(st, r_le, r_mid_t, t_mid_t, t_le, c_stab, Vector3(0.0, 1.0, -0.3))
		_st_quad_outward(st, r_mid_t, r_te, t_te, t_mid_t, c_stab, Vector3(0.0, 1.0, 0.3))
		_st_quad_outward(st, r_le, t_le, t_mid_b, r_mid_b, c_stab, Vector3(0.0, -1.0, -0.3))
		_st_quad_outward(st, r_mid_b, t_mid_b, t_te, r_te, c_stab, Vector3(0.0, -1.0, 0.3))

		# Vertical Endplate Winglets at stabilizer tips (distinctive EC-225 silhouette!)
		_st_box(st, Vector3(tip_x, y_st + 0.14, 8.38), Vector3(0.06, 0.72, 0.68), c_wlet, Vector3(-0.18, 0.0, 0.0))


static func _build_airfoil_fin_span(st: SurfaceTool, s0: Array, s1: Array, col: Color) -> void:
	var y0: float = float(s0[0]); var le0: float = float(s0[1]); var te0: float = float(s0[2]); var w0: float = float(s0[3])
	var y1: float = float(s1[0]); var le1: float = float(s1[1]); var te1: float = float(s1[2]); var w1: float = float(s1[3])
	var m0 := lerpf(le0, te0, 0.34)
	var m1 := lerpf(le1, te1, 0.34)

	var p0_le := Vector3(0.0, y0, le0)
	var p1_le := Vector3(0.0, y1, le1)
	var p0_te := Vector3(0.0, y0, te0)
	var p1_te := Vector3(0.0, y1, te1)
	for sx: float in [-1.0, 1.0]:
		var p0_m := Vector3(sx * w0, y0, m0)
		var p1_m := Vector3(sx * w1, y1, m1)
		_st_quad_outward(st, p0_le, p1_le, p1_m, p0_m, col, Vector3(sx, 0.0, -0.4))
		_st_quad_outward(st, p0_m, p1_m, p1_te, p0_te, col, Vector3(sx, 0.0, 0.4))


# ==============================================================================
# 9. 5-BLADE SPHERIFLEX MAIN ROTOR (Swashplate, Hub, Blade Grips, Tapered Blades)
# ==============================================================================
static func _get_or_build_main_rotor_mesh() -> ArrayMesh:
	if _cached_main_rotor_mesh != null:
		return _cached_main_rotor_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_blade := Color(0.15, 0.16, 0.18)
	var c_le := Color(0.32, 0.35, 0.38)     # Titanium erosion strip along leading edge
	var c_hub := Color(0.24, 0.27, 0.31)
	var c_metal := Color(0.56, 0.60, 0.65)
	var c_warn_y := Color(0.95, 0.78, 0.12)
	var c_warn_r := Color(0.88, 0.18, 0.12)

	# Main Rotor Mast Shaft descending cleanly into MGB doghouse (hub origin y = 0.0 -> down to -0.78)
	_st_cyl(st, Vector3(0.0, -0.42, 0.0), 0.13, 0.14, 0.76, c_metal, 12)
	# Stationary lower & rotating upper Swashplate assembly
	_st_cyl(st, Vector3(0.0, -0.44, 0.0), 0.36, 0.38, 0.07, c_hub, 14)
	_st_cyl(st, Vector3(0.0, -0.33, 0.0), 0.35, 0.35, 0.06, c_metal, 14)
	# Iconic Airbus H225 Spheriflex Domed Composite Hub Cap (Beanie fairing)
	_st_cyl(st, Vector3(0.0, 0.02, 0.0), 0.44, 0.48, 0.16, c_hub, 16)
	_st_sphere(st, Vector3(0.0, 0.12, 0.0), Vector3(0.45, 0.17, 0.45), c_hub, 14, 6)

	# 5 Tapered Spheriflex Rotor Blades (radius = 7.60m, subtle upward aerodynamic cone + yellow-red warning tips!)
	const BLADE_COUNT := 5
	for bi in range(BLADE_COUNT):
		var ang := (float(bi) / float(BLADE_COUNT)) * TAU
		var rot_b := Basis(Vector3.UP, ang)

		# Pitch control pushrod from swashplate up to blade pitch horn
		var p_sw := rot_b * Vector3(0.30, -0.32, 0.10)
		var p_ph := rot_b * Vector3(0.42, 0.00, 0.12)
		_st_beam(st, p_sw, p_ph, 0.028, 0.028, c_metal)

		# Elastomeric Spheriflex blade sleeve, grip fork & lead-lag damper
		_st_box_xform(st, Transform3D(rot_b, rot_b * Vector3(0.68, 0.01, 0.0)), Vector3(0.72, 0.10, 0.22), c_hub)
		_st_box_xform(st, Transform3D(rot_b, rot_b * Vector3(0.56, 0.02, 0.17)), Vector3(0.36, 0.06, 0.07), c_metal)

		# 4-segment tapered airfoil blade: main body -> yellow warning -> red warning -> swept parabolic tip!
		# [r0, r1, c0, c1, sweep0, sweep1, col]
		var blade_segs: Array[Array] = [
			[1.02, 6.20, 0.42, 0.39, 0.00, 0.00, c_blade],
			[6.20, 6.68, 0.39, 0.38, 0.00, 0.00, c_warn_y],
			[6.68, 7.12, 0.38, 0.36, 0.00, 0.02, c_warn_r],
			[7.12, 7.62, 0.36, 0.22, 0.02, 0.18, c_blade],  # Swept parabolic Blue Edge tip
		]
		var cone_slope := 0.032
		for bs: Array in blade_segs:
			var r0: float = float(bs[0])
			var r1: float = float(bs[1])
			var hc0: float = float(bs[2]) * 0.5
			var hc1: float = float(bs[3]) * 0.5
			var sw0: float = float(bs[4])
			var sw1: float = float(bs[5])
			var bcol: Color = bs[6] as Color
			var y0 := (r0 - 0.8) * cone_slope
			var y1 := (r1 - 0.8) * cone_slope
			var th := 0.028

			var a_le := rot_b * Vector3(r0, y0, -hc0 + sw0)
			var a_te := rot_b * Vector3(r0, y0,  hc0 + sw0)
			var a_top := rot_b * Vector3(r0, y0 + th, -hc0 * 0.25 + sw0)
			var a_bot := rot_b * Vector3(r0, y0 - th, -hc0 * 0.25 + sw0)

			var b_le := rot_b * Vector3(r1, y1, -hc1 + sw1)
			var b_te := rot_b * Vector3(r1, y1,  hc1 + sw1)
			var b_top := rot_b * Vector3(r1, y1 + th * 0.85, -hc1 * 0.25 + sw1)
			var b_bot := rot_b * Vector3(r1, y1 - th * 0.85, -hc1 * 0.25 + sw1)

			var le_col := c_le if bcol == c_blade else bcol
			_st_quad_outward(st, a_le, a_top, b_top, b_le, le_col, Vector3.UP)
			_st_quad_outward(st, a_top, a_te, b_te, b_top, bcol, Vector3.UP)
			_st_quad_outward(st, a_le, b_le, b_bot, a_bot, le_col, Vector3.DOWN)
			_st_quad_outward(st, a_bot, b_bot, b_te, a_te, bcol, Vector3.DOWN)

		# Close blade tip cap
		var tip_p := rot_b * Vector3(7.62, (7.62 - 0.8) * cone_slope, 0.18)
		_st_box_xform(st, Transform3D(rot_b, tip_p), Vector3(0.05, 0.04, 0.22), c_blade)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_rotor_mat())
	_cached_main_rotor_mesh = mesh
	return mesh


# ==============================================================================
# 10. 4-BLADE PORT TAIL ROTOR (Local X Spin Axis, Warning-Striped Tapered Blades)
# ==============================================================================
static func _get_or_build_tail_rotor_mesh() -> ArrayMesh:
	if _cached_tail_rotor_mesh != null:
		return _cached_tail_rotor_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_blade := Color(0.15, 0.16, 0.18)
	var c_hub := Color(0.28, 0.31, 0.35)
	var c_metal := Color(0.58, 0.62, 0.68)
	var c_warn_y := Color(0.95, 0.78, 0.12)
	var c_warn_r := Color(0.88, 0.18, 0.12)

	# Drive shaft extending inward (+X) to fin gearbox + streamlined port spinner cone (-X)
	_st_cyl(st, Vector3(0.08, 0.0, 0.0), 0.07, 0.09, 0.24, c_metal, 10, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st, Vector3(-0.08, 0.0, 0.0), 0.04, 0.13, 0.18, c_hub, 10, Vector3(0.0, 0.0, PI * 0.5))

	# 4 Tapered Tail Rotor Blades in local Y-Z plane (radius 1.48m, yellow-red tip warning bands!)
	for bi in range(4):
		var ang := (float(bi) / 4.0) * TAU + 0.18
		var rot_x := Basis(Vector3.RIGHT, ang)
		# Blade root grip
		_st_box_xform(st, Transform3D(rot_x, rot_x * Vector3(0.0, 0.22, 0.0)), Vector3(0.07, 0.24, 0.12), c_hub)
		# Main composite blade body + yellow & red tip warning stripes
		_st_box_xform(st, Transform3D(rot_x, rot_x * Vector3(-0.01, 0.72, 0.0)), Vector3(0.036, 0.86, 0.17), c_blade)
		_st_box_xform(st, Transform3D(rot_x, rot_x * Vector3(-0.01, 1.24, 0.0)), Vector3(0.034, 0.18, 0.155), c_warn_y)
		_st_box_xform(st, Transform3D(rot_x, rot_x * Vector3(-0.01, 1.40, 0.0)), Vector3(0.032, 0.16, 0.140), c_warn_r)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_rotor_mat())
	_cached_tail_rotor_mesh = mesh
	return mesh


# ==============================================================================
# SURFACE TOOL GEOMETRY HELPERS (Guaranteed Outward Winding, Zero GPU Readback)
# ==============================================================================
static func _build_simple_loft(st: SurfaceTool, defs: Array[Array], segs: int, col: Color) -> void:
	# Each def: [z, y_bot, y_top, half_w]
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
			ring.append(Vector3(sin(th) * hw, ym + cos(th) * hh, z))
		rings.append(ring)
		ctrs.append(Vector3(0.0, ym, z))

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
			_st_quad_outward(st, p00, p01, p11, p10, col, mid - ctr)

	# Cap front and back of loft
	var cf: Vector3 = ctrs[0]
	var cb: Vector3 = ctrs[defs.size() - 1]
	for k in range(segs):
		var kn := (k + 1) % segs
		_st_tri_outward(st, cf, rings[0][k], rings[0][kn], col, Vector3(0.0, 0.0, -1.0))
		_st_tri_outward(st, cb, rings[defs.size() - 1][kn], rings[defs.size() - 1][k], col, Vector3(0.0, 0.0, 1.0))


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


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg := b - a
	var seg_len := seg.length()
	if seg_len < 0.004:
		return
	var mid := (a + b) * 0.5
	var yaw_s := atan2(seg.x, seg.z)
	var pit_s := -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))
