extends RefCounted
class_name Kilo636Builder

## V4.0 Wave 3 — Authentic Vietnam People's Navy Project 636.1 Varshavyanka (Kilo-Class) Exterior Builder
## Specifications: Length 73.8m, Beam 9.9m, Teardrop Anechoic Rubber Hull, 6x 533mm Bow Torpedo Tubes,
## Articulated Bow Hydroplanes, Sleek Offset Sail with Recessed Bridge Windshield, 3 Retractable Sail Masts,
## Fold-Down Dorsal Safety Railings, Cruciform Stern & 7-Bladed Skewed Bronze Propeller.
##
## Metal iOS 60 FPS Architecture:
## - Cached shared procedural ArrayMeshes across drivable HQ-182, static HQ-183, and Trophy Miniature
## - 4-6 Draw Calls per full submarine, cast_shadow = OFF, 0 outdoor dynamic lights
## - Matte Wave-1 PBR acoustic rubber anechoic tiles (albedo 0.11/0.12/0.135, rough 0.86, spec 0.18)
##   with procedural tiled normal map, dark oxide-red antifouling lower hull, crisp white boot stripe!

const SHIP_LENGTH: float = 73.8
const SHIP_BEAM: float = 9.9
const KEEL_BOTTOM_Y: float = -6.00
const DECK_TOP_Y: float = 2.72
const SAIL_CENTER_Z: float = -11.50
const SAIL_TOP_Y: float = 7.65
const PROP_AXIS_Y: float = -1.60
const PROP_CENTER_Z: float = 35.85
const STERN_RUDDER_PIVOT_POS := Vector3(0.0, 0.0, 32.60)
const STERN_PLANES_PIVOT_POS := Vector3(0.0, PROP_AXIS_Y, 32.60)
const BOW_PLANES_PIVOT_POS := Vector3(0.0, 0.55, -26.20)

# Exact dorsal mooring cleat stations (matched by both HQ-182 Main Pier 1 and HQ-183 Finger Pier 2 West!)
const CLEAT_STATIONS: Array[Array] = [
	[-27.0, 1.75, 2.66],  # Bow cleat
	[-16.0, 2.15, 2.78],  # Forward spring cleat
	[  8.0, 2.15, 2.78],  # Aft spring cleat
	[ 27.0, 1.55, 2.58],  # Stern cleat
]

static var _cached_hull_mesh: ArrayMesh = null
static var _cached_static_hull_mesh: ArrayMesh = null
static var _cached_stern_rudder_mesh: ArrayMesh = null
static var _cached_stern_planes_mesh: ArrayMesh = null
static var _cached_bow_planes_mesh: ArrayMesh = null
static var _cached_prop_mesh: ArrayMesh = null
static var _cached_periscope_mesh: ArrayMesh = null
static var _cached_radar_mast_mesh: ArrayMesh = null
static var _cached_snorkel_mesh: ArrayMesh = null
static var _cached_railings_mesh: ArrayMesh = null
static var _cached_static_trim_mesh: ArrayMesh = null

static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_prop_mat: StandardMaterial3D = null
static var _cached_mast_mat: StandardMaterial3D = null
static var _cached_rope_mat: StandardMaterial3D = null
static var _cached_anechoic_nrm: ImageTexture = null


# ==============================================================================
# SHARED MATTE WAVE-1 PBR MATERIALS (0 EXTERNAL TEXTURE BLOAT!)
# ==============================================================================

static func _get_anechoic_tile_normal() -> ImageTexture:
	if _cached_anechoic_nrm != null:
		return _cached_anechoic_nrm
	# 128x128 procedural tangent-space normal map depicting staggered acoustic rubber anechoic tile seams
	const SZ := 128
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	for y in range(SZ):
		var row := y / 16
		var ly := y % 16
		var x_off := (row % 2) * 16
		for x in range(SZ):
			var lx := (x + x_off) % 32
			var nx := 0.0
			var ny := 0.0
			# Subtle beveled tile joints along horizontal (16px) and vertical (32px) seams
			if ly == 0:
				ny = -0.34
			elif ly == 1:
				ny = 0.28
			elif ly == 15:
				ny = -0.22
			if lx == 0:
				nx = -0.34
			elif lx == 1:
				nx = 0.28
			elif lx == 31:
				nx = -0.22
			# Subtle matte rubber micro-grain hash
			var h: float = sin(float(x * 127 + y * 311)) * 43758.5453
			var micro: float = (h - floorf(h) - 0.5) * 0.08
			nx += micro
			ny += micro * 0.8
			var nz := sqrt(maxf(0.1, 1.0 - nx * nx - ny * ny))
			img.set_pixel(x, y, Color(nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5, 1.0))
	img.generate_mipmaps()
	_cached_anechoic_nrm = ImageTexture.create_from_image(img)
	return _cached_anechoic_nrm


static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.86
	m.metallic = 0.06
	m.metallic_specular = 0.18
	m.normal_enabled = true
	m.normal_texture = _get_anechoic_tile_normal()
	m.normal_scale = 0.52
	m.uv1_scale = Vector3(0.42, 0.42, 0.42)
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 5.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_hull_mat = m
	return m


static func _get_prop_mat() -> StandardMaterial3D:
	if _cached_prop_mat != null:
		return _cached_prop_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.36
	m.metallic = 0.72
	m.metallic_specular = 0.55
	_cached_prop_mat = m
	return m


static func _get_mast_mat() -> StandardMaterial3D:
	if _cached_mast_mat != null:
		return _cached_mast_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.62
	m.metallic = 0.28
	m.metallic_specular = 0.32
	_cached_mast_mat = m
	return m


static func _get_rope_mat() -> StandardMaterial3D:
	if _cached_rope_mat != null:
		return _cached_rope_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.66, 0.59, 0.44)
	m.roughness = 0.92
	m.metallic_specular = 0.14
	_cached_rope_mat = m
	return m


# ==============================================================================
# PUBLIC SPAWNERS: FULL KILO 636, TROPHY MINIATURE & BERTH MOORING / GANGWAY
# ==============================================================================

## Spawns a complete exterior Vietnam People's Navy Project 636.1 Kilo-class submarine.
## Bow points toward local -Z, waterline at local Y = 0.0, dorsal walking deck at Y = 2.72m.
## `static_display = true` adds solid hull+sail Layer-1 colliders and sets harbor mast height.
## Returns dictionary with node refs:
##   {"root", "hull_mesh", "propeller", "stern_rudder_pivot", "stern_planes_pivot", "bow_planes_pivot",
##    "periscope_mast", "radar_mast", "snorkel_mast", "deck_railings", "flag"}
static func spawn_kilo636(
	parent: Node3D,
	hull_number: String = "182",
	world_pos: Vector3 = Vector3.ZERO,
	yaw: float = 0.0,
	static_display: bool = false
) -> Dictionary:
	var root := Node3D.new()
	root.name = "Kilo636_HQ%s" % hull_number
	root.position = world_pos
	root.rotation.y = yaw
	root.set_meta("no_batch", true)
	parent.add_child(root)

	# 1. Shared cached Main Hull + Sail + 6 Bow Torpedo Doors + Fixed Stabilizers + Hatches (1 DC!)
	# Static display vessels (HQ-183) keep neutral rudders & hydroplanes merged in 1 DC (0 extra DC!).
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "KiloHullMesh"
	hull_mi.mesh = _get_or_build_static_hull_mesh() if static_display else _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 2200.0
	hull_mi.visibility_range_end_margin = 160.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(hull_mi)

	# 1B. Articulated Cruciform Stern Rudders, Stern Hydroplanes & Bow Hydroplanes for drivable vessels
	# (Each uses 1 cached ArrayMesh, cast_shadow = OFF, tight visibility_range_end -> 0 DC at far plaza!)
	var stern_rudder_pivot: Node3D = null
	var stern_planes_pivot: Node3D = null
	var bow_planes_pivot: Node3D = null
	if not static_display:
		stern_rudder_pivot = Node3D.new()
		stern_rudder_pivot.name = "SternRudderPivot"
		stern_rudder_pivot.position = STERN_RUDDER_PIVOT_POS
		root.add_child(stern_rudder_pivot)
		var rud_mi := MeshInstance3D.new()
		rud_mi.name = "SternCruciformRudderMesh"
		rud_mi.mesh = _get_or_build_stern_rudder_mesh()
		rud_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rud_mi.visibility_range_end = 180.0
		stern_rudder_pivot.add_child(rud_mi)

		stern_planes_pivot = Node3D.new()
		stern_planes_pivot.name = "SternPlanesPivot"
		stern_planes_pivot.position = STERN_PLANES_PIVOT_POS
		root.add_child(stern_planes_pivot)
		var sp_mi := MeshInstance3D.new()
		sp_mi.name = "SternHydroplanesMesh"
		sp_mi.mesh = _get_or_build_stern_planes_mesh()
		sp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp_mi.visibility_range_end = 160.0
		stern_planes_pivot.add_child(sp_mi)

		bow_planes_pivot = Node3D.new()
		bow_planes_pivot.name = "BowPlanesPivot"
		bow_planes_pivot.position = BOW_PLANES_PIVOT_POS
		root.add_child(bow_planes_pivot)
		var bp_mi := MeshInstance3D.new()
		bp_mi.name = "BowHydroplanesMesh"
		bp_mi.mesh = _get_or_build_bow_planes_mesh()
		bp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bp_mi.visibility_range_end = 160.0
		bow_planes_pivot.add_child(bp_mi)

	# 2. 7-Bladed Skewed Bronze Propeller Pivot at Stern Axis (1 DC!)
	var prop_pivot := Node3D.new()
	prop_pivot.name = "PropellerPivot"
	prop_pivot.position = Vector3(0.0, PROP_AXIS_Y, PROP_CENTER_Z)
	root.add_child(prop_pivot)

	var prop_mi := MeshInstance3D.new()
	prop_mi.name = "SkewedPropeller7Blade"
	prop_mi.mesh = _get_or_build_propeller_mesh()
	prop_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop_mi.visibility_range_end = 520.0
	prop_pivot.add_child(prop_mi)

	# 3 & 4. Retractable Sail Masts + Fold-Down Safety Railings
	# For static display ships (HQ-183), combine the 3 masts + railings into 1 cached ArrayMesh (4 total MeshInstance3D DCs!).
	# For drivable ships (HQ-182), expose individual telescoping masts & hideable railings (4-6 active DCs!).
	var periscope_mast: Node3D = null
	var radar_mast: Node3D = null
	var snorkel_mast: Node3D = null
	var rail_mi: MeshInstance3D = null

	if static_display:
		var trim_mi := MeshInstance3D.new()
		trim_mi.name = "HarborMastsAndRailings"
		trim_mi.mesh = _get_or_build_static_trim_mesh()
		trim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trim_mi.visibility_range_end = 780.0
		root.add_child(trim_mi)
	else:
		periscope_mast = Node3D.new()
		periscope_mast.name = "PeriscopeMast"
		periscope_mast.position = Vector3(0.0, 4.20, -13.35)
		periscope_mast.visible = false
		root.add_child(periscope_mast)
		var peri_mi := MeshInstance3D.new()
		peri_mi.name = "AttackPeriscopeMesh"
		peri_mi.mesh = _get_or_build_periscope_mesh()
		peri_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		peri_mi.visibility_range_end = 680.0
		periscope_mast.add_child(peri_mi)

		radar_mast = Node3D.new()
		radar_mast.name = "SurfaceRadarMast"
		radar_mast.position = Vector3(0.0, 7.55, -11.35)
		root.add_child(radar_mast)
		var rad_mi := MeshInstance3D.new()
		rad_mi.name = "SearchRadarMastMesh"
		rad_mi.mesh = _get_or_build_radar_mast_mesh()
		rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rad_mi.visibility_range_end = 780.0
		radar_mast.add_child(rad_mi)

		snorkel_mast = Node3D.new()
		snorkel_mast.name = "DieselSnorkelMast"
		snorkel_mast.position = Vector3(0.0, 7.15, -9.25)
		root.add_child(snorkel_mast)
		var snk_mi := MeshInstance3D.new()
		snk_mi.name = "SnorkelMastMesh"
		snk_mi.mesh = _get_or_build_snorkel_mesh()
		snk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		snk_mi.visibility_range_end = 680.0
		snorkel_mast.add_child(snk_mi)

		rail_mi = MeshInstance3D.new()
		rail_mi.name = "DeckSafetyRailings"
		rail_mi.mesh = _get_or_build_railings_mesh()
		rail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rail_mi.visibility_range_end = 420.0
		root.add_child(rail_mi)

	# 5. Waving Vietnam National Flag atop Aft Sail Flagstaff (1 DC! Hidden when diving!)
	# add_vietnam_flag anchors hoist at local x = -width*0.5 (-1.05m); rot_y = -PI/2 maps hoist to -Z so offset z by +1.05m!
	var flag := WorldBuilderUtils.add_vietnam_flag(root, Vector3(0.0, 9.05, -4.90), 2.10, 1.40, false)
	flag.name = "KiloVietnamFlag"
	flag.rotation.y = -PI * 0.5
	flag.visibility_range_end = 560.0

	# 6. Crisp Painted Vietnam Navy Sail Hull Numbers ("182" / "183") — flush to sail tumblehome, ZERO clipping!
	# Sail side wall between z=-14.2 and z=-8.4 slopes inward linearly from half_w=1.14m (y=2.55) to 0.96m (y=7.65):
	# Slope angle = atan2(0.18, 5.10) = 0.0353 rad. At y=5.45m, exact wall X = 1.038m -> place at 1.085m!
	for side_sign: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.name = "SailNumber_%s" % ("Port" if side_sign < 0.0 else "Stbd")
		lbl.text = hull_number
		lbl.font_size = 112
		lbl.pixel_size = 0.0112
		lbl.outline_size = 7
		lbl.modulate = Color(0.96, 0.97, 0.96)
		lbl.outline_modulate = Color(0.04, 0.05, 0.06)
		lbl.shaded = false
		lbl.double_sided = false
		lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		lbl.position = Vector3(side_sign * 1.085, 5.45, -11.45)
		lbl.rotation = Vector3(-0.0353, side_sign * PI * 0.5, 0.0)
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visibility_range_end = 155.0
		root.add_child(lbl)

	# 7. Solid Walkable Dorsal Deck + Sail Collider for static display vessel (HQ-183)
	if static_display:
		var sb := StaticBody3D.new()
		sb.name = "KiloStaticHullCollider"
		sb.collision_layer = 1
		sb.collision_mask = 0
		# Walkable hull deck box: top sits cleanly at Y = 2.72m!
		var deck_col := CollisionShape3D.new()
		var deck_sh := BoxShape3D.new()
		deck_sh.size = Vector3(6.6, 8.72, 66.0)
		deck_col.shape = deck_sh
		deck_col.position = Vector3(0.0, -1.64, -1.0)
		sb.add_child(deck_col)
		# Conning tower / sail solid body
		var sail_col := CollisionShape3D.new()
		var sail_sh := BoxShape3D.new()
		sail_sh.size = Vector3(2.2, 4.95, 11.8)
		sail_col.shape = sail_sh
		sail_col.position = Vector3(0.0, 5.18, SAIL_CENTER_Z)
		sb.add_child(sail_col)
		root.add_child(sb)

	return {
		"root": root,
		"hull_mesh": hull_mi,
		"propeller": prop_pivot,
		"stern_rudder_pivot": stern_rudder_pivot,
		"stern_planes_pivot": stern_planes_pivot,
		"bow_planes_pivot": bow_planes_pivot,
		"periscope_mast": periscope_mast,
		"radar_mast": radar_mast,
		"snorkel_mast": snorkel_mast,
		"deck_railings": rail_mi,
		"flag": flag,
	}


## Spawns a clean scaled-down Kilo 636 miniature (~1.15m) for Commander's Trophy Cabinet.
## Zero flag, zero colliders, zero Label3D; reuses the cached static Kilo hull & bronze propeller meshes!
static func spawn_trophy_miniature(
	parent: Node3D,
	pos: Vector3,
	yaw: float = -PI * 0.5,
	target_length: float = 1.15
) -> Node3D:
	var holder := Node3D.new()
	holder.name = "MiniKilo636DisplayModel"
	holder.position = pos
	holder.rotation.y = yaw
	parent.add_child(holder)

	var sc := target_length / SHIP_LENGTH
	var model := Node3D.new()
	model.name = "ScaledKiloHull"
	model.scale = Vector3(sc, sc, sc)
	# Rest hull keel cleanly on plinth support height `pos.y`
	model.position = Vector3(0.0, -KEEL_BOTTOM_Y * sc, 0.0)
	holder.add_child(model)

	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "MiniKiloHull"
	hull_mi.mesh = _get_or_build_static_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(hull_mi)

	var prop_mi := MeshInstance3D.new()
	prop_mi.name = "MiniKiloPropeller"
	prop_mi.mesh = _get_or_build_propeller_mesh()
	prop_mi.position = Vector3(0.0, PROP_AXIS_Y, PROP_CENTER_Z)
	prop_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(prop_mi)

	var peri_mi := MeshInstance3D.new()
	peri_mi.name = "MiniKiloPeriscope"
	peri_mi.mesh = _get_or_build_periscope_mesh()
	peri_mi.position = Vector3(0.0, 5.85, -13.35)
	peri_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(peri_mi)

	return holder


## Builds 4 taut 3D mooring lines + walkable boarding gangway with handrails bridging Pier <-> Kilo Dorsal Deck.
## Works for any berth orientation (Main Pier 1 along X for HQ-182, Finger Pier 2 West along Z for HQ-183).
## `pier_side_sign`: +1.0 if pier is on submarine's Starboard (+X local), -1.0 if Port (-X local).
## `bollard_world_pts`: 4 world Vector3 points for the pier bollards matching CLEAT_STATIONS (Bow, FwdSpring, AftSpring, Stern).
static func build_berth_mooring_and_gangway(
	parent: Node3D,
	node_name: String,
	ship_pos: Vector3,
	ship_yaw: float,
	pier_side_sign: float,
	bollard_world_pts: Array[Vector3],
	gangway_pier_pt: Vector3,
	gangway_local_z: float,
	keep_no_batch: bool = false
) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	parent.add_child(root)

	var ship_basis := Basis(Vector3.UP, ship_yaw)
	var m_rope := _get_rope_mat()
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_deck := WorldBuilderUtils.get_mat("wood_deck")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")

	# 1. Four taut 3D mooring hawsers connecting exact submarine dorsal cleats -> pier bollards
	var count := mini(CLEAT_STATIONS.size(), bollard_world_pts.size())
	for i in range(count):
		var cs: Array = CLEAT_STATIONS[i]
		var local_cleat := Vector3(pier_side_sign * float(cs[1]), float(cs[2]) + 0.06, float(cs[0]))
		var world_cleat := ship_pos + ship_basis * local_cleat
		var world_bollard := bollard_world_pts[i]
		_add_tension_cable(root, world_cleat, world_bollard, 0.055, m_rope)

	# 2. Walkable Boarding Gangway with Side Stringers, Handrails, Transition Lips & Layer-1 Collider
	var local_deck_pt := Vector3(pier_side_sign * 2.18, DECK_TOP_Y + 0.04, gangway_local_z)
	var gangway_deck_pt := ship_pos + ship_basis * local_deck_pt

	var span := gangway_deck_pt - gangway_pier_pt
	var horiz := Vector3(span.x, 0.0, span.z)
	var h_len := maxf(horiz.length(), 0.25)
	var gw_len := span.length()
	var mid := (gangway_pier_pt + gangway_deck_pt) * 0.5

	# Construct right-handed orthonormal basis: local +X = pier -> ship, +Y = up, +Z = gangway width
	var x_ax := span / maxf(gw_len, 0.001)
	var z_ax := x_ax.cross(Vector3.UP).normalized()
	if z_ax.length_squared() < 0.001:
		z_ax = Vector3.FORWARD
	var y_ax := z_ax.cross(x_ax).normalized()

	var gw := Node3D.new()
	gw.name = "%s_Gangway" % node_name
	gw.transform = Transform3D(Basis(x_ax, y_ax, z_ax), mid)
	root.add_child(gw)

	var gw_w := 1.42
	var half_w := gw_w * 0.5
	# Walkable non-slip timber/aluminum tread deck + solid collider
	WorldBuilderUtils.add_box(gw, Vector3(0.0, -0.05, 0.0), Vector3(gw_len + 0.70, 0.12, gw_w), m_deck, true, false)
	# Pier-side and deck-side transition apron lips for smooth zero-snag walking
	WorldBuilderUtils.add_box(gw, Vector3(-gw_len * 0.5 - 0.36, -0.04, 0.0), Vector3(0.45, 0.08, gw_w), m_steel, true, false)
	WorldBuilderUtils.add_box(gw, Vector3( gw_len * 0.5 + 0.36, -0.04, 0.0), Vector3(0.45, 0.08, gw_w), m_steel, true, false)
	# Twin naval-steel side stringer beams & yellow safety toe-boards
	for sz: float in [-half_w - 0.04, half_w + 0.04]:
		WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.05, sz), Vector3(gw_len + 0.55, 0.22, 0.08), m_steel, false, false)
		WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.18, sz), Vector3(gw_len + 0.40, 0.06, 0.05), m_yellow, false, false)
	# White marine top & mid handrails + vertical stanchion posts along both edges
	var post_count: int = maxi(5, int(ceilf(h_len / 1.45)) + 1)
	for sz: float in [-half_w - 0.02, half_w + 0.02]:
		WorldBuilderUtils.add_box(gw, Vector3(0.0, 1.00, sz), Vector3(gw_len + 0.40, 0.06, 0.06), m_white, false, false)
		WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.54, sz), Vector3(gw_len + 0.40, 0.045, 0.045), m_white, false, false)
		for pi in range(post_count):
			var px := lerpf(-gw_len * 0.48, gw_len * 0.48, float(pi) / float(post_count - 1))
			WorldBuilderUtils.add_box(gw, Vector3(px, 0.52, sz), Vector3(0.055, 0.98, 0.055), m_white, false, false)

	if keep_no_batch:
		WorldBuilderUtils.batch_static_meshes(root, 360.0)
		root.set_meta("no_batch", true)

	return root


## Cleanly enables or disables a drivable submarine's berth mooring ropes & gangway (visuals + colliders).
static func set_mooring_active(mooring_root: Node3D, active: bool) -> void:
	if mooring_root == null or not is_instance_valid(mooring_root):
		return
	mooring_root.visible = active
	_toggle_colliders_recursive(mooring_root, not active)


static func _toggle_colliders_recursive(node: Node, disabled_flag: bool) -> void:
	if node is CollisionShape3D:
		(node as CollisionShape3D).disabled = disabled_flag
	for child in node.get_children():
		_toggle_colliders_recursive(child, disabled_flag)


static func _add_tension_cable(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.05:
		return
	var dir := diff / seg_len
	var mid := (a + b) * 0.5
	var up_ref := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized()
	var z_ax := x_ax.cross(dir).normalized()

	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = seg_len
	cm.radial_segments = 6
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.transform = Transform3D(Basis(x_ax, dir, z_ax), mid)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ==============================================================================
# SURFACETOOL GEOMETRY PRIMITIVES
# ==============================================================================

static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_smooth_quad(
	st: SurfaceTool,
	p0: Vector3, n0: Vector3,
	p1: Vector3, n1: Vector3,
	p2: Vector3, n2: Vector3,
	p3: Vector3, n3: Vector3,
	col: Color
) -> void:
	st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n1); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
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
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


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
		var p_b0 := center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1 := center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0 := center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1 := center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


## Builds a tapered 3D airfoil fin/hydroplane between root chord (x0) and tip chord (x1) or vertical (y0 -> y1).
static func _st_fin_horiz(
	st: SurfaceTool,
	side_sign: float,
	x_root: float,
	x_tip: float,
	y_center: float,
	z_le_root: float,
	z_te_root: float,
	z_le_tip: float,
	z_te_tip: float,
	thick_root: float,
	thick_tip: float,
	col: Color
) -> void:
	var xr := side_sign * x_root
	var xt := side_sign * x_tip
	var hr := thick_root * 0.5
	var ht := thick_tip * 0.5
	var r_le := Vector3(xr, y_center, z_le_root)
	var r_top := Vector3(xr, y_center + hr, lerpf(z_le_root, z_te_root, 0.34))
	var r_bot := Vector3(xr, y_center - hr, lerpf(z_le_root, z_te_root, 0.34))
	var r_te := Vector3(xr, y_center, z_te_root)

	var t_le := Vector3(xt, y_center, z_le_tip)
	var t_top := Vector3(xt, y_center + ht, lerpf(z_le_tip, z_te_tip, 0.34))
	var t_bot := Vector3(xt, y_center - ht, lerpf(z_le_tip, z_te_tip, 0.34))
	var t_te := Vector3(xt, y_center, z_te_tip)

	if side_sign > 0.0:
		_st_quad(st, r_le, t_le, t_top, r_top, col)
		_st_quad(st, r_top, t_top, t_te, r_te, col)
		_st_quad(st, r_te, t_te, t_bot, r_bot, col)
		_st_quad(st, r_bot, t_bot, t_le, r_le, col)
		# Tip cap
		_st_quad(st, t_le, t_bot, t_te, t_top, col)
	else:
		_st_quad(st, t_le, r_le, r_top, t_top, col)
		_st_quad(st, t_top, r_top, r_te, t_te, col)
		_st_quad(st, t_te, r_te, r_bot, t_bot, col)
		_st_quad(st, t_bot, r_bot, r_le, t_le, col)
		# Tip cap
		_st_quad(st, t_le, t_top, t_te, t_bot, col)


static func _st_fin_vert(
	st: SurfaceTool,
	y_root: float,
	y_tip: float,
	z_le_root: float,
	z_te_root: float,
	z_le_tip: float,
	z_te_tip: float,
	thick_root: float,
	thick_tip: float,
	col: Color
) -> void:
	var hr := thick_root * 0.5
	var ht := thick_tip * 0.5
	var y_lo := minf(y_root, y_tip)
	var y_hi := maxf(y_root, y_tip)
	var flip := y_tip < y_root
	var z_le0 := z_le_tip if flip else z_le_root
	var z_te0 := z_te_tip if flip else z_te_root
	var z_le1 := z_le_root if flip else z_le_tip
	var z_te1 := z_te_root if flip else z_te_tip
	var h0 := ht if flip else hr
	var h1 := hr if flip else ht

	var b_le := Vector3(0.0, y_lo, z_le0)
	var b_st := Vector3( h0, y_lo, lerpf(z_le0, z_te0, 0.34))
	var b_pt := Vector3(-h0, y_lo, lerpf(z_le0, z_te0, 0.34))
	var b_te := Vector3(0.0, y_lo, z_te0)

	var u_le := Vector3(0.0, y_hi, z_le1)
	var u_st := Vector3( h1, y_hi, lerpf(z_le1, z_te1, 0.34))
	var u_pt := Vector3(-h1, y_hi, lerpf(z_le1, z_te1, 0.34))
	var u_te := Vector3(0.0, y_hi, z_te1)

	# Starboard (+X) faces
	_st_quad(st, b_le, u_le, u_st, b_st, col)
	_st_quad(st, b_st, u_st, u_te, b_te, col)
	# Port (-X) faces
	_st_quad(st, b_te, u_te, u_pt, b_pt, col)
	_st_quad(st, b_pt, u_pt, u_le, b_le, col)
	# Top & bottom end caps
	_st_quad(st, u_le, u_pt, u_te, u_st, col)
	_st_quad(st, b_le, b_st, b_te, b_pt, col)


# ==============================================================================
# 1. PROCEDURAL PROJECT 636.1 KILO-CLASS HULL, SAIL, TORPEDO DOORS & FINS (1 DC!)
# ==============================================================================

static func _sample_hull_section(half_b: float, y_bot: float, y_top: float, deck_hw: float) -> Array[Dictionary]:
	# Returns 11 right-half (+X) profile points from keel centerline (idx 0) to dorsal deck centerline (idx 10),
	# with exact horizontal bands at waterline boot stripe y = -0.20m and y = +0.08m!
	var pts: Array[Dictionary] = []
	var yc := (y_bot + y_top) * 0.5
	var ry := maxf((y_top - y_bot) * 0.5, 0.08)

	var y_wl_bot := clampf(-0.20, y_bot + 0.04, y_top - 0.10)
	var y_wl_top := clampf( 0.08, y_wl_bot + 0.02, y_top - 0.05)
	var camber := minf(0.035, half_b * 0.018)

	var y_list: Array[float] = [
		y_bot,
		lerpf(y_bot, y_wl_bot, 0.24),
		lerpf(y_bot, y_wl_bot, 0.56),
		lerpf(y_bot, y_wl_bot, 0.84),
		y_wl_bot,
		y_wl_top,
		lerpf(y_wl_top, y_top, 0.34),
		lerpf(y_wl_top, y_top, 0.68),
		y_top - minf(0.18, (y_top - y_wl_top) * 0.18),
		y_top,
		y_top + camber,
	]

	for k in range(y_list.size()):
		var yy := y_list[k]
		var xx := 0.0
		var nrm := Vector3.UP
		if k == 0:
			xx = 0.0
			nrm = Vector3(0.0, -1.0, 0.0)
		elif k == 10:
			xx = 0.0
			nrm = Vector3(0.0, 1.0, 0.0)
		elif k == 9:
			xx = deck_hw
			nrm = Vector3(0.24, 0.97, 0.0).normalized()
		elif half_b <= 0.001:
			xx = 0.0
			nrm = Vector3(0.0, clampf((yy - yc) / ry * 0.35, -0.5, 0.5), -1.0).normalized()
		else:
			var t := clampf((yy - yc) / ry, -0.995, 0.995)
			var el_x := half_b * sqrt(maxf(0.0001, 1.0 - t * t))
			if k == 8:
				# Kilo signature upper casing shoulder knuckle
				xx = maxf(deck_hw + minf(0.32, half_b * 0.14), el_x * 0.92)
				nrm = Vector3(0.76, 0.65, 0.0).normalized()
			elif k >= 6:
				# Smooth fairing blending elliptical pressure hull into dorsal superstructure casing
				var blend := 0.24 if k == 6 else 0.45
				var target_x := lerpf(el_x, maxf(el_x, deck_hw + 0.52), blend)
				xx = minf(half_b, target_x)
				nrm = Vector3(xx / maxf(half_b, 0.05), (yy - yc) / ry * 0.82, 0.0).normalized()
			else:
				xx = el_x
				nrm = Vector3(xx / maxf(half_b, 0.05), (yy - yc) / ry, 0.0).normalized()
		pts.append({"x": xx, "y": yy, "n": nrm})
	return pts


## Helper: interpolates half-width of one hull cross-section at height `target_y` (-1.0 if outside [y_bot, y_top]).
static func _section_half_w_at_y(sec: Array, target_y: float) -> float:
	var y_min := float(sec[0]["y"])
	var y_max := float(sec[sec.size() - 1]["y"])
	if target_y < y_min - 0.001 or target_y > y_max + 0.001:
		return -1.0
	var yc := clampf(target_y, y_min, y_max)
	for k in range(sec.size() - 1):
		var y0 := float(sec[k]["y"])
		var y1 := float(sec[k + 1]["y"])
		if yc >= y0 - 0.0005 and yc <= y1 + 0.0005:
			var u := clampf((yc - y0) / maxf(y1 - y0, 0.0001), 0.0, 1.0)
			return lerpf(float(sec[k]["x"]), float(sec[k + 1]["x"]), u)
	return 0.0


## Helper: queries the EXACT lofted bow hull surface Z coordinate at any (target_x, target_y).
static func _query_bow_z(stations: Array[Array], sections: Array[Array], target_x: float, target_y: float) -> float:
	var ax := absf(target_x)
	var max_bow_i := mini(7, stations.size() - 1)
	for i in range(max_bow_i):
		var z0 := float(stations[i][0])
		var z1 := float(stations[i + 1][0])
		var w0 := _section_half_w_at_y(sections[i], target_y)
		var w1 := _section_half_w_at_y(sections[i + 1], target_y)
		if w1 < ax - 0.001:
			continue
		if w0 >= 0.0 and w0 <= ax + 0.001:
			var u := clampf((ax - w0) / maxf(w1 - w0, 0.001), 0.0, 1.0)
			return lerpf(z0, z1, u)
		elif w0 < 0.0 and w1 >= 0.0:
			var yb0 := float(stations[i][2]); var yb1 := float(stations[i + 1][2])
			var yt0 := float(stations[i][3]); var yt1 := float(stations[i + 1][3])
			var uy := 0.0
			if target_y < yb0:
				uy = clampf((yb0 - target_y) / maxf(yb0 - yb1, 0.001), 0.0, 1.0)
			else:
				uy = clampf((target_y - yt0) / maxf(yt1 - yt0, 0.001), 0.0, 1.0)
			var z_edge := lerpf(z0, z1, uy)
			var ux := clampf(ax / maxf(w1, 0.001), 0.0, 1.0)
			return lerpf(z_edge, z1, ux)
	return float(stations[0][0])


## Helper: returns exact bow surface position & outward unit normal at (target_x, target_y).
static func _query_bow_surface(stations: Array[Array], sections: Array[Array], target_x: float, target_y: float) -> Dictionary:
	var zc := _query_bow_z(stations, sections, target_x, target_y)
	var eps := 0.14
	var sx := 1.0 if target_x >= 0.0 else -1.0
	var ax := absf(target_x)
	var dz_dax := (_query_bow_z(stations, sections, ax + eps, target_y) - zc) / eps
	var dz_dy := (_query_bow_z(stations, sections, ax, target_y + eps) - _query_bow_z(stations, sections, ax, target_y - eps)) / (2.0 * eps)
	var dx_comp := (sx * dz_dax) if ax > 0.05 else 0.0
	var nrm := Vector3(dx_comp, dz_dy, -1.0).normalized()
	return {
		"pos": Vector3(target_x, target_y, zc),
		"normal": nrm,
	}


## Helper: builds a cylinder whose local +Y axis is aligned directly along `axis_dir` (right-handed Basis!).
static func _st_cyl_aligned(
	st: SurfaceTool,
	center: Vector3,
	axis_dir: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 12
) -> void:
	var y_ax := axis_dir.normalized()
	var ref := Vector3.RIGHT if absf(y_ax.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var x_ax := ref.cross(y_ax).normalized()
	var z_ax := x_ax.cross(y_ax).normalized()
	var b := Basis(x_ax, y_ax, z_ax)

	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := center + b * Vector3(0.0, y0, 0.0)
	var c_top := center + b * Vector3(0.0, y1, 0.0)
	var n_bot := -y_ax
	var n_top := y_ax

	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p_b0 := center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1 := center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0 := center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1 := center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


## Helper: builds a proud rectangular bar hugging a curved surface between `p0` and `p1` with outward normal `n_out`.
static func _st_curved_bar(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	n_out: Vector3,
	bar_h: float,
	bar_d: float,
	col: Color
) -> void:
	var seg := p1 - p0
	var slen := seg.length()
	if slen < 0.01:
		return
	var x_ax := seg / slen
	var z_ax := n_out.normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	z_ax = x_ax.cross(y_ax).normalized()
	var b := Basis(x_ax, y_ax, z_ax)
	var mid := (p0 + p1) * 0.5
	var hx := slen * 0.5 + 0.02
	var hy := bar_h * 0.5
	var hz := bar_d * 0.5
	var v: Array[Vector3] = [
		mid + b * Vector3(-hx, -hy,  hz),
		mid + b * Vector3(-hx,  hy,  hz),
		mid + b * Vector3( hx,  hy,  hz),
		mid + b * Vector3( hx, -hy,  hz),
		mid + b * Vector3(-hx, -hy, -hz),
		mid + b * Vector3(-hx,  hy, -hz),
		mid + b * Vector3( hx,  hy, -hz),
		mid + b * Vector3( hx, -hy, -hz),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_hull_base_geometry(st)
	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = m
	return m


static func _get_or_build_static_hull_mesh() -> ArrayMesh:
	if _cached_static_hull_mesh != null:
		return _cached_static_hull_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_hull_base_geometry(st)
	_append_stern_rudder_geometry(st, STERN_RUDDER_PIVOT_POS)
	_append_stern_planes_geometry(st, STERN_PLANES_PIVOT_POS)
	_append_bow_planes_geometry(st, BOW_PLANES_PIVOT_POS)
	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_static_hull_mesh = m
	return m


static func _get_or_build_stern_rudder_mesh() -> ArrayMesh:
	if _cached_stern_rudder_mesh != null:
		return _cached_stern_rudder_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_stern_rudder_geometry(st, Vector3.ZERO)
	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_stern_rudder_mesh = m
	return m


static func _get_or_build_stern_planes_mesh() -> ArrayMesh:
	if _cached_stern_planes_mesh != null:
		return _cached_stern_planes_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_stern_planes_geometry(st, Vector3.ZERO)
	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_stern_planes_mesh = m
	return m


static func _get_or_build_bow_planes_mesh() -> ArrayMesh:
	if _cached_bow_planes_mesh != null:
		return _cached_bow_planes_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_bow_planes_geometry(st, Vector3.ZERO)
	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_bow_planes_mesh = m
	return m


static func _append_stern_rudder_geometry(st: SurfaceTool, offset: Vector3) -> void:
	# Articulated upper & lower vertical cruciform rudder blades hinged around vertical Y stock at local (0, y, 0).
	# Trailing edge extends aft (+Z local): positive rotation.y swings trailing edge Starboard (+X) -> Right turn!
	var c_anechoic_hi := Color(0.132, 0.142, 0.158)
	var c_antifoul    := Color(0.36, 0.11, 0.10)
	# Upper rudder stock barrel & dorsal blade (clears hull spine y=0.30 and towed-array pod bottom y=3.94)
	_st_cyl(st, offset + Vector3(0.0, 1.90, 0.0), 0.13, 0.10, 4.02, c_anechoic_hi, 8)
	_st_fin_vert(st, offset.y + 0.34, offset.y + 3.90, offset.z - 0.06, offset.z + 2.00, offset.z - 0.06, offset.z + 1.82, 0.34, 0.20, c_anechoic_hi)
	# Lower ventral keel rudder stock barrel & oxide-red blade (clears hull keel y=-2.72 and propeller z=35.85)
	_st_cyl(st, offset + Vector3(0.0, -3.60, 0.0), 0.10, 0.13, 2.95, c_antifoul, 8)
	_st_fin_vert(st, offset.y - 2.74, offset.y - 5.08, offset.z - 0.06, offset.z + 1.85, offset.z - 0.06, offset.z + 1.65, 0.32, 0.18, c_antifoul)


static func _append_stern_planes_geometry(st: SurfaceTool, offset: Vector3) -> void:
	# Articulated port & starboard stern horizontal diving planes hinged around horizontal X stock at local (x, 0, 0).
	# Trailing edge extends aft (+Z local): positive rotation.x dips trailing edge down -> lifts stern -> bow pitches DOWN!
	var c_antifoul := Color(0.36, 0.11, 0.10)
	_st_cyl(st, offset, 0.11, 0.11, 8.84, c_antifoul, 8, Vector3(0.0, 0.0, PI * 0.5))
	for side_sign: float in [-1.0, 1.0]:
		_st_fin_horiz(st, side_sign, 1.38, 4.46, offset.y, offset.z - 0.06, offset.z + 1.65, offset.z - 0.06, offset.z + 1.45, 0.28, 0.15, c_antifoul)


static func _append_bow_planes_geometry(st: SurfaceTool, offset: Vector3) -> void:
	# Articulated port & starboard all-moving bow hydroplanes hinged around horizontal X stock at local (x, 0, 0).
	# Negative rotation.x dips leading edge (-Z) down -> forces bow DOWN (diving), opposing stern planes!
	var c_anechoic_hi := Color(0.132, 0.142, 0.158)
	for side_sign: float in [-1.0, 1.0]:
		# Cylindrical stock pin seated cleanly inside static hull hinge boss fairing (|x| = 4.30..4.86)
		_st_cyl(st, offset + Vector3(side_sign * 4.58, 0.0, 0.0), 0.13, 0.13, 0.56, c_anechoic_hi, 8, Vector3(0.0, 0.0, PI * 0.5))
		# Tapered airfoil diving plane clearing boss outer wall (|x| = 4.725) cleanly to |x| = 6.45m
		_st_fin_horiz(st, side_sign, 4.74, 6.45, offset.y, offset.z - 1.02, offset.z + 1.04, offset.z - 0.40, offset.z + 0.94, 0.28, 0.13, c_anechoic_hi)


static func _append_hull_base_geometry(st: SurfaceTool) -> void:

	# Authentic Vietnam People's Navy Project 636.1 Kilo Color Palette (Matte Wave-1 PBR!)
	var c_anechoic    := Color(0.11, 0.12, 0.135)   # Matte black-charcoal acoustic rubber tiles
	var c_anechoic_hi := Color(0.132, 0.142, 0.158) # Subtle tiled seam contrast panel
	var c_anechoic_lo := Color(0.095, 0.104, 0.118) # Deep shadowed rubber panel
	var c_deck_tread  := Color(0.135, 0.145, 0.160) # Dorsal non-skid walking casing
	var c_boot_white  := Color(0.84, 0.86, 0.85)    # Crisp thin white waterline boot stripe
	var c_antifoul    := Color(0.36, 0.11, 0.10)    # Dark oxide-red antifouling lower hull
	var c_sonar_dome  := Color(0.24, 0.27, 0.30)    # Bow MGK-400 Rubikon sonar acoustic grille (clearly readable)
	var c_sonar_back  := Color(0.08, 0.09, 0.105)   # Dark sonar recess housing
	var c_tube_door   := Color(0.34, 0.38, 0.42)    # Contrasted naval steel 533mm torpedo tube shutter doors
	var c_tube_bevel  := Color(0.46, 0.50, 0.54)    # Embossed 533mm shutter rim / latch accent
	var c_tube_ring   := Color(0.06, 0.066, 0.078)  # Deep dark rubber bezel framing each tube door
	var c_hatch_steel := Color(0.22, 0.24, 0.27)    # Access/loading hatch covers & mooring cleats
	var c_bridge_win  := Color(0.055, 0.12, 0.175)  # Armored sail bridge windshield glass
	var c_emblem_red  := Color(0.76, 0.16, 0.14)    # Vietnam Navy emblem crimson shield
	var c_emblem_gold := Color(0.90, 0.74, 0.22)    # Vietnam Navy emblem gold anchor/star accent
	var c_draft_mark  := Color(0.80, 0.82, 0.80)    # White hull draft marks
	var c_nav_red     := Color(0.88, 0.18, 0.14)
	var c_nav_green   := Color(0.16, 0.78, 0.34)
	var c_nav_white   := Color(0.94, 0.96, 0.94)

	# ==========================================================================
	# 1. LOFTED 22-STATION TEARDROP KILO 636 HULL (Length 73.8m, Beam 9.9m!)
	#    Each station: [z, half_beam, y_bottom, y_deck, deck_half_w]
	#    Station 0 spans Y=[-0.95..+0.95] at x=0.0 so the white waterline stripe
	#    wraps continuously around the rounded bow prow with ZERO red wedges or crease!
	# ==========================================================================
	var stations: Array[Array] = [
		[-36.90, 0.00, -0.95,  0.95, 0.00],  # Seamless rounded Kilo bow prow (spans waterline cleanly!)
		[-36.72, 1.05, -1.85,  1.42, 0.36],  # Blunt vertical bow nose curve
		[-36.25, 2.08, -2.95,  1.88, 0.72],  # Bow torpedo tube outer curve
		[-35.30, 3.05, -4.05,  2.22, 1.08],  # Forward sonar dome shoulder
		[-33.60, 3.88, -4.95,  2.46, 1.44],  # Rounded bow crown
		[-31.00, 4.46, -5.56,  2.60, 1.76],
		[-27.50, 4.80, -5.88,  2.68, 1.98],  # Bow hydroplane station
		[-22.50, 4.92, -5.98,  2.72, 2.22],  # Klub-S loading hatch station
		[-17.00, 4.95, -6.00,  2.72, 2.34],  # Forward sail root (Max beam 9.90m!)
		[-11.00, 4.95, -6.00,  2.72, 2.36],  # Mid-sail max parallel body
		[ -4.50, 4.95, -6.00,  2.72, 2.34],  # Aft sail root
		[  2.50, 4.92, -5.98,  2.72, 2.28],
		[  9.50, 4.80, -5.88,  2.72, 2.18],
		[ 15.50, 4.52, -5.62,  2.70, 2.02],
		[ 20.50, 4.04, -5.18,  2.66, 1.80],
		[ 24.50, 3.40, -4.60,  2.58, 1.48],  # Beginning of stern taper
		[ 27.80, 2.66, -3.96,  2.20, 1.05],
		[ 30.50, 1.92, -3.32,  1.35, 0.62],  # Cruciform tail root
		[ 32.80, 1.24, -2.72,  0.30, 0.30],
		[ 34.40, 0.72, -2.26, -0.78, 0.14],
		[ 35.40, 0.44, -2.02, -1.18, 0.08],  # Propeller shaft boss cone
		[ 35.70, 0.16, -1.76, -1.44, 0.02],  # Closed stern tail cap
	]

	var sections: Array[Array] = []
	for s in stations:
		sections.append(_sample_hull_section(float(s[1]), float(s[2]), float(s[3]), float(s[4])))

	# Compute true 3D smooth outward surface normals across the lofted hull grid (eliminates bow nose seam!)
	var n_sta := stations.size()
	var n_prof := (sections[0] as Array).size()
	var smooth_norms: Array[Array] = []
	for i in range(n_sta):
		var row_n: Array[Vector3] = []
		var zi := float(stations[i][0])
		var i_prev := maxi(0, i - 1)
		var i_next := mini(n_sta - 1, i + 1)
		var z_prev := float(stations[i_prev][0])
		var z_next := float(stations[i_next][0])
		for k in range(n_prof):
			var k_prev := maxi(0, k - 1)
			var k_next := mini(n_prof - 1, k + 1)
			var p_zp := Vector3(float(sections[i_prev][k]["x"]), float(sections[i_prev][k]["y"]), z_prev)
			var p_zn := Vector3(float(sections[i_next][k]["x"]), float(sections[i_next][k]["y"]), z_next)
			var p_kp := Vector3(float(sections[i][k_prev]["x"]), float(sections[i][k_prev]["y"]), zi)
			var p_kn := Vector3(float(sections[i][k_next]["x"]), float(sections[i][k_next]["y"]), zi)
			var tz := p_zn - p_zp
			var tk := p_kn - p_kp
			var n3 := tk.cross(tz)
			if n3.length_squared() < 1e-6:
				n3 = sections[i][k]["n"]
			else:
				n3 = n3.normalized()
			if i == 0:
				# Symmetric seamless forward-pointing normal along bow stem x == 0
				n3 = Vector3(0.0, n3.y, -absf(n3.z) - 0.35).normalized()
			elif k == 0:
				n3 = Vector3(0.0, -1.0, n3.z * 0.25).normalized()
			elif k == n_prof - 1:
				n3 = Vector3(0.0, 1.0, 0.0)
			row_n.append(n3)
		smooth_norms.append(row_n)

	for i in range(n_sta - 1):
		var z0: float = float(stations[i][0])
		var z1: float = float(stations[i + 1][0])
		var sec0: Array = sections[i]
		var sec1: Array = sections[i + 1]
		var nr0: Array = smooth_norms[i]
		var nr1: Array = smooth_norms[i + 1]

		for k in range(n_prof - 1):
			var a0: Dictionary = sec0[k]
			var a1: Dictionary = sec0[k + 1]
			var b0: Dictionary = sec1[k]
			var b1: Dictionary = sec1[k + 1]

			var y_mid := (float(a0["y"]) + float(a1["y"]) + float(b0["y"]) + float(b1["y"])) * 0.25
			var band_col := c_anechoic
			if k <= 3 or y_mid < -0.21:
				band_col = c_antifoul
			elif k == 4 and y_mid >= -0.22 and y_mid <= 0.12:
				band_col = c_boot_white
			elif k >= 9:
				band_col = c_deck_tread if ((i % 2) == 0) else c_anechoic_hi
			else:
				# Subtle staggered acoustic rubber anechoic tile variation
				var tile_mod := (i + k) % 3
				band_col = c_anechoic if tile_mod == 0 else (c_anechoic_hi if tile_mod == 1 else c_anechoic_lo)

			# Starboard (+X): outward normal +X -> quad order (b0, b1, a1, a0)
			var ps_b0 := Vector3(float(b0["x"]), float(b0["y"]), z1)
			var ps_b1 := Vector3(float(b1["x"]), float(b1["y"]), z1)
			var ps_a1 := Vector3(float(a1["x"]), float(a1["y"]), z0)
			var ps_a0 := Vector3(float(a0["x"]), float(a0["y"]), z0)
			var ns_b0: Vector3 = nr1[k]
			var ns_b1: Vector3 = nr1[k + 1]
			var ns_a1: Vector3 = nr0[k + 1]
			var ns_a0: Vector3 = nr0[k]
			if k >= 9:
				_st_quad(st, ps_b0, ps_b1, ps_a1, ps_a0, band_col)
			else:
				_st_smooth_quad(st, ps_b0, ns_b0, ps_b1, ns_b1, ps_a1, ns_a1, ps_a0, ns_a0, band_col)

			# Port (-X): outward normal -X -> quad order (a0, a1, b1, b0)
			var pp_a0 := Vector3(-float(a0["x"]), float(a0["y"]), z0)
			var pp_a1 := Vector3(-float(a1["x"]), float(a1["y"]), z0)
			var pp_b1 := Vector3(-float(b1["x"]), float(b1["y"]), z1)
			var pp_b0 := Vector3(-float(b0["x"]), float(b0["y"]), z1)
			var np_a0 := Vector3(-ns_a0.x, ns_a0.y, ns_a0.z)
			var np_a1 := Vector3(-ns_a1.x, ns_a1.y, ns_a1.z)
			var np_b1 := Vector3(-ns_b1.x, ns_b1.y, ns_b1.z)
			var np_b0 := Vector3(-ns_b0.x, ns_b0.y, ns_b0.z)
			if k >= 9:
				_st_quad(st, pp_a0, pp_a1, pp_b1, pp_b0, band_col)
			else:
				_st_smooth_quad(st, pp_a0, np_a0, pp_a1, np_a1, pp_b1, np_b1, pp_b0, np_b0, band_col)

	# Close stern hub cap (+Z) watertight (bow prow meets seamlessly at x == 0.0!)
	_st_cyl(st, Vector3(0.0, PROP_AXIS_Y, 35.62), 0.34, 0.24, 0.32, c_antifoul, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# ==========================================================================
	# 2. BOW: 6x 533mm TORPEDO TUBE DOORS (2x3) + MGK-400 SONAR DOME GRILLE + BOW HYDROPLANES
	#    Queried directly against the exact lofted bow hull surface so ALL 6 doors
	#    & ALL curved sonar grille bars sit +0.08..+0.14m PROUD with ZERO burial!
	# ==========================================================================
	# Top row y = +0.58m (clearly readable above white waterline on moored closeups!),
	# Bottom row y = -0.58m (clearly readable underwater below white waterline!), 3 cols x = -1.15, 0.0, +1.15
	var torp_rows: Array[float] = [0.58, -0.58]
	var torp_cols: Array[float] = [-1.15, 0.0, 1.15]
	for ry_t in torp_rows:
		for rx_t in torp_cols:
			var surf := _query_bow_surface(stations, sections, rx_t, ry_t)
			var spos: Vector3 = surf["pos"]
			var snrm: Vector3 = surf["normal"]
			# Dark recessed rubber collar ring + proud naval-steel 533mm shutter door + silver latch boss
			_st_cyl_aligned(st, spos + snrm * 0.05, snrm, 0.42, 0.40, 0.16, c_tube_ring, 12)
			_st_cyl_aligned(st, spos + snrm * 0.10, snrm, 0.34, 0.32, 0.12, c_tube_door, 12)
			_st_cyl_aligned(st, spos + snrm * 0.15, snrm, 0.25, 0.22, 0.05, c_tube_bevel, 10)

	# Bow MGK-400 Rubikon cylindrical sonar dome acoustic grille strictly PROUD below lower torpedo tubes (y in [-1.55..-2.95])
	for gi in range(5):
		var gy := -1.55 - float(gi) * 0.35
		var half_span := 1.85 - float(gi) * 0.18
		const BAR_SEGS := 6
		for bi in range(BAR_SEGS):
			var xa := lerpf(-half_span, half_span, float(bi) / float(BAR_SEGS))
			var xb := lerpf(-half_span, half_span, float(bi + 1) / float(BAR_SEGS))
			var sa := _query_bow_surface(stations, sections, xa, gy)
			var sb := _query_bow_surface(stations, sections, xb, gy)
			var na: Vector3 = sa["normal"]
			var nb: Vector3 = sb["normal"]
			var pa: Vector3 = (sa["pos"] as Vector3) + na * 0.09
			var pb: Vector3 = (sb["pos"] as Vector3) + nb * 0.09
			var nm := (na + nb).normalized()
			# Dark backing strip + proud slate-steel acoustic louver rib
			_st_curved_bar(st, pa - nm * 0.03, pb - nm * 0.03, nm, 0.20, 0.08, c_sonar_back)
			_st_curved_bar(st, pa + nm * 0.02, pb + nm * 0.02, nm, 0.11, 0.09, c_sonar_dome)
	# Twin vertical sonar-array cheek framing ribs locked cleanly to bar endpoints (gi=0..4)
	for side_sign: float in [-1.0, 1.0]:
		var s_top := _query_bow_surface(stations, sections, side_sign * 1.85, -1.55)
		var s_bot := _query_bow_surface(stations, sections, side_sign * 1.13, -2.95)
		var nt: Vector3 = s_top["normal"]
		var nb2: Vector3 = s_bot["normal"]
		_st_curved_bar(st, (s_top["pos"] as Vector3) + nt * 0.09, (s_bot["pos"] as Vector3) + nb2 * 0.09, (nt + nb2).normalized(), 0.14, 0.10, c_sonar_dome)

	# Bow Hydroplane Fixed Hinge Boss Fairings on Hull Sides at z = -26.2, y = +0.55
	# (Articulated airfoil blades live on BowPlanesPivot for drivable vessels, merged on static display!)
	for side_sign: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side_sign * 4.45, 0.55, -26.2), Vector3(0.55, 0.46, 2.35), c_anechoic_hi)

	# ==========================================================================
	# 3. SLEEK ELONGATED CONNING TOWER / SAIL (z in [-17.4, -5.6], top y = 7.65m!)
	# ==========================================================================
	# 10-station horizontal airfoil contour lofted vertically from y=2.55 -> y=7.65 with authentic slight tumblehome!
	# Each sail station: [z, half_w_at_base]
	var sail_stations: Array[Array] = [
		[-17.40, 0.10],  # Sharp rounded leading edge
		[-16.75, 0.64],
		[-15.65, 1.02],
		[-14.20, 1.14],  # Full parallel sail body (hull number zone!)
		[-11.40, 1.14],
		[ -8.40, 1.12],
		[ -7.00, 0.92],
		[ -6.10, 0.64],
		[ -5.60, 0.22],  # Sleek tapered trailing edge
	]
	var sy_bot := 2.55
	var sy_top := SAIL_TOP_Y  # 7.65m
	var top_taper := 0.842    # 1.14 * 0.842 = 0.960m at top (exact 0.0365 rad tumblehome!)

	for i in range(sail_stations.size() - 1):
		var sz0: float = float(sail_stations[i][0])
		var sw0: float = float(sail_stations[i][1])
		var sz1: float = float(sail_stations[i + 1][0])
		var sw1: float = float(sail_stations[i + 1][1])
		var sw0_t := sw0 * top_taper
		var sw1_t := sw1 * top_taper
		var scol := c_anechoic if (i % 2 == 0) else c_anechoic_lo

		# Starboard sail wall (+X)
		_st_quad(st, Vector3(sw1, sy_bot, sz1), Vector3(sw1_t, sy_top, sz1), Vector3(sw0_t, sy_top, sz0), Vector3(sw0, sy_bot, sz0), scol)
		# Port sail wall (-X)
		_st_quad(st, Vector3(-sw0, sy_bot, sz0), Vector3(-sw0_t, sy_top, sz0), Vector3(-sw1_t, sy_top, sz1), Vector3(-sw1, sy_bot, sz1), scol)
		# Sail roof cap (+Y)
		_st_quad(st, Vector3(-sw0_t, sy_top, sz0), Vector3(sw0_t, sy_top, sz0), Vector3(sw1_t, sy_top, sz1), Vector3(-sw1_t, sy_top, sz1), c_anechoic_hi)

	# Close sail leading nose & trailing edge watertight
	var sf_w := float(sail_stations[0][1])
	var sf_z := float(sail_stations[0][0])
	_st_quad(st, Vector3(-sf_w, sy_bot, sf_z), Vector3(sf_w, sy_bot, sf_z), Vector3(sf_w * top_taper, sy_top, sf_z), Vector3(-sf_w * top_taper, sy_top, sf_z), c_anechoic)
	var sl_w := float(sail_stations[sail_stations.size() - 1][1])
	var sl_z := float(sail_stations[sail_stations.size() - 1][0])
	_st_quad(st, Vector3(-sl_w, sy_bot, sl_z), Vector3(-sl_w * top_taper, sy_top, sl_z), Vector3(sl_w * top_taper, sy_top, sl_z), Vector3(sl_w, sy_bot, sl_z), c_anechoic)

	# Flared root fillet collar around sail base
	_st_box(st, Vector3(0.0, 2.86, -11.55), Vector3(2.44, 0.34, 11.4), c_anechoic_lo)

	# Recessed Surfaced Bridge Windshield Bay at forward upper sail (z = -17.0..-15.4, y = 6.3..7.25)
	_st_box(st, Vector3(0.0, 6.82, -16.95), Vector3(1.18, 0.72, 0.24), c_bridge_win, Vector3(-0.14, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 7.22, -16.82), Vector3(1.36, 0.14, 0.56), c_anechoic_hi) # Bridge spray eyebrow
	_st_box(st, Vector3(0.0, 6.42, -16.85), Vector3(1.34, 0.12, 0.48), c_anechoic_hi) # Lower sill
	for mx: float in [-0.36, 0.36]:
		_st_box(st, Vector3(mx, 6.82, -17.06), Vector3(0.07, 0.72, 0.08), c_hatch_steel) # Windshield mullions
	for side_sign: float in [-1.0, 1.0]:
		# Side bridge look-out window strips
		_st_box(st, Vector3(side_sign * 0.90, 6.82, -15.85), Vector3(0.12, 0.64, 1.38), c_bridge_win, Vector3(0.0, side_sign * 0.24, 0.0))
		# Sail navigation light housings (Port red, Stbd green)
		_st_box(st, Vector3(side_sign * 1.04, 6.85, -14.55), Vector3(0.18, 0.24, 0.34), c_anechoic_hi)
		_st_box(st, Vector3(side_sign * 1.12, 6.85, -14.70), Vector3(0.12, 0.16, 0.12), c_nav_red if side_sign < 0.0 else c_nav_green)
		# Vietnam People's Navy Emblem Shield Accent on forward sail flanks (flush at z=-14.2, y=5.45)
		_st_box(st, Vector3(side_sign * 1.06, 5.45, -14.10), Vector3(0.04, 0.72, 0.62), c_emblem_red, Vector3(0.0, 0.0, side_sign * 0.0365))
		_st_box(st, Vector3(side_sign * 1.08, 5.45, -14.10), Vector3(0.03, 0.34, 0.32), c_emblem_gold, Vector3(0.0, 0.0, side_sign * 0.0365))
		# Subtle white vertical draft marks on bow & stern flanks
		for di in range(4):
			_st_box(st, Vector3(side_sign * 3.45, -0.5 + float(di) * 0.45, -33.6), Vector3(0.08, 0.12, 0.32), c_draft_mark)
			_st_box(st, Vector3(side_sign * 2.55, -0.5 + float(di) * 0.45,  27.8), Vector3(0.08, 0.12, 0.32), c_draft_mark)

	# Upper Sail Bridge Access Hatch Rim, Mast Wells & Aft Flagstaff Pole
	_st_box(st, Vector3(0.0, 7.82, -15.25), Vector3(1.42, 0.34, 1.85), c_anechoic_hi) # Open bridge cockpit coaming
	_st_cyl(st, Vector3(0.0, 7.72, -15.35), 0.48, 0.48, 0.22, c_hatch_steel, 10)     # Conning tower upper access hatch
	for mz: float in [-13.35, -11.35, -9.25]:
		_st_cyl(st, Vector3(0.0, 7.72, mz), 0.30, 0.28, 0.24, c_hatch_steel, 8)       # 3 mast deck collars
	# Aft sail masthead lamp & angled Vietnam National Flagstaff pole (flag attaches at z=-5.95, y=9.05!)
	_st_box(st, Vector3(0.0, 7.85, -7.2), Vector3(0.18, 0.26, 0.18), c_nav_white)
	_st_cyl(st, Vector3(0.0, 8.65, -5.95), 0.045, 0.032, 2.30, c_hatch_steel, 6)

	# ==========================================================================
	# 4. DORSAL DECK ACCESS HATCHES, KLUB-S LOADING HATCH, FLOOD SLOTS & CLEATS
	# ==========================================================================
	# Forward inclined torpedo / Klub-S loading hatch at z = -23.5
	_st_box(st, Vector3(0.0, 2.80, -23.5), Vector3(1.55, 0.18, 3.20), c_hatch_steel, Vector3(-0.08, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 2.86, -23.5), Vector3(1.25, 0.10, 2.85), c_anechoic_hi, Vector3(-0.08, 0.0, 0.0))
	# Forward & Aft circular escape/boarding hatches
	for hz: float in [-20.0, -3.2, 6.2, 16.5]:
		_st_cyl(st, Vector3(0.0, 2.78, hz), 0.56, 0.52, 0.16, c_hatch_steel, 12)
		_st_cyl(st, Vector3(0.0, 2.88, hz), 0.42, 0.40, 0.08, c_anechoic_hi, 12)
	# Dorsal deck center non-skid walkway guide lines & classic Kilo side limber flood slots
	for side_sign: float in [-1.0, 1.0]:
		for fz in range(-28, 22, 4):
			_st_box(st, Vector3(side_sign * 3.85, 1.55, float(fz)), Vector3(0.10, 0.24, 1.45), c_tube_ring)
	# Sculpted heavy steel mooring cleats matching CLEAT_STATIONS on BOTH Port & Starboard
	for cs in CLEAT_STATIONS:
		var cz := float(cs[0])
		var cx := float(cs[1])
		var cy := float(cs[2])
		for side_sign: float in [-1.0, 1.0]:
			_st_box(st, Vector3(side_sign * cx, cy, cz), Vector3(0.24, 0.22, 0.68), c_hatch_steel)
			_st_cyl(st, Vector3(side_sign * cx, cy + 0.12, cz - 0.18), 0.08, 0.08, 0.24, c_hatch_steel, 6)
			_st_cyl(st, Vector3(side_sign * cx, cy + 0.12, cz + 0.18), 0.08, 0.08, 0.24, c_hatch_steel, 6)

	# ==========================================================================
	# 5. CRUCIFORM STERN: FIXED FORWARD STABILIZERS, TOWED-ARRAY POD & ENDPLATES
	#    (Articulated rudder & stern diving flaps live on SternRudderPivot / SternPlanesPivot!)
	# ==========================================================================
	# Upper vertical fixed stabilizer fin (rising from hull spine up to y=+4.15) + towed-array pod bulb
	_st_fin_vert(st, -1.20, 4.15, 28.4, 32.48, 31.1, 32.48, 0.52, 0.24, c_anechoic_hi)
	_st_cyl(st, Vector3(0.0, 4.18, 32.20), 0.26, 0.22, 3.10, c_anechoic, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Lower vertical fixed keel stabilizer fin (extending down to y=-5.15, oxide-red lower section)
	_st_fin_vert(st, -2.10, -5.15, 28.8, 32.48, 31.0, 32.48, 0.48, 0.22, c_antifoul)
	# Port & Starboard fixed forward horizontal stern stabilizers (at y = PROP_AXIS_Y = -1.60, span +-4.55m) + endplates
	for side_sign: float in [-1.0, 1.0]:
		_st_fin_horiz(st, side_sign, 1.05, 4.55, PROP_AXIS_Y, 29.0, 32.48, 30.8, 32.48, 0.42, 0.18, c_antifoul)
		# Vertical wingtip stabilizer endplates framing fixed stabilizer & stern diving flap tip
		_st_box(st, Vector3(side_sign * 4.58, PROP_AXIS_Y, 32.15), Vector3(0.12, 1.25, 2.75), c_antifoul)


# ==============================================================================
# 2. 7-BLADED SKEWED BRONZE PROPELLER MESH (1 DC, CACHED!)
# ==============================================================================

static func _get_or_build_propeller_mesh() -> ArrayMesh:
	if _cached_prop_mesh != null:
		return _cached_prop_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_bronze     := Color(0.68, 0.52, 0.24)
	var c_bronze_tip := Color(0.76, 0.60, 0.30)
	var c_hub        := Color(0.56, 0.42, 0.20)

	# Streamlined conical propeller hub & tail fairing boss along local Z
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.42, 0.36, 0.88, c_hub, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 0.68), 0.36, 0.06, 0.58, c_bronze, 12, Vector3(PI * 0.5, 0.0, 0.0))

	# 7 Highly Skewed Crescent Blades (signature quiet Varshavyanka propulsion!)
	const BLADES := 7
	for bi in range(BLADES):
		var base_ang := (float(bi) / float(BLADES)) * TAU
		# Build each skewed crescent blade as 3 swept segments radiating outward from r=0.35 -> r=2.05m
		var radii := [0.34, 0.92, 1.52, 2.02]
		var widths := [0.22, 0.42, 0.36, 0.14]
		var skews := [0.00, 0.18, 0.46, 0.78]
		var pitches := [0.58, 0.48, 0.36, 0.26]

		for si in range(3):
			var r0 := float(radii[si]); var r1 := float(radii[si + 1])
			var w0 := float(widths[si]); var w1 := float(widths[si + 1])
			var a0 := base_ang + float(skews[si]); var a1 := base_ang + float(skews[si + 1])
			var p0 := float(pitches[si]); var p1 := float(pitches[si + 1])

			var c0 := Vector3(cos(a0) * r0, sin(a0) * r0, 0.0)
			var c1 := Vector3(cos(a1) * r1, sin(a1) * r1, 0.0)
			var t0 := Vector3(-sin(a0), cos(a0), 0.0)
			var t1 := Vector3(-sin(a1), cos(a1), 0.0)
			var off0 := t0 * (w0 * cos(p0)) + Vector3(0.0, 0.0, w0 * sin(p0))
			var off1 := t1 * (w1 * cos(p1)) + Vector3(0.0, 0.0, w1 * sin(p1))

			var v_le0 := c0 - off0; var v_te0 := c0 + off0
			var v_le1 := c1 - off1; var v_te1 := c1 + off1
			var thick := Vector3(0.0, 0.0, 0.055 if si == 0 else 0.032)
			var bcol := c_bronze_tip if si == 2 else c_bronze

			# Front & back blade faces (solid double-sided thick foil)
			_st_quad(st, v_le0 + thick, v_le1 + thick, v_te1 + thick, v_te0 + thick, bcol)
			_st_quad(st, v_te0 - thick, v_te1 - thick, v_le1 - thick, v_le0 - thick, c_hub)
			_st_quad(st, v_le0 - thick, v_le1 - thick, v_le1 + thick, v_le0 + thick, bcol)
			_st_quad(st, v_te0 + thick, v_te1 + thick, v_te1 - thick, v_te0 - thick, bcol)
			if si == 2:
				_st_quad(st, v_le1 - thick, v_te1 - thick, v_te1 + thick, v_le1 + thick, bcol)

	var m := st.commit()
	m.surface_set_material(0, _get_prop_mat())
	_cached_prop_mesh = m
	return m


# ==============================================================================
# 3. THREE RETRACTABLE SAIL MASTS (ATTACK PERISCOPE, RADAR MAST, DIESEL SNORKEL)
# ==============================================================================

static func _get_or_build_periscope_mesh() -> ArrayMesh:
	if _cached_periscope_mesh != null:
		return _cached_periscope_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tube := Color(0.24, 0.27, 0.30)
	var c_head := Color(0.14, 0.16, 0.19)
	var c_lens := Color(0.16, 0.72, 0.64)
	# Slender tapered stainless optical column (0..3.6m above pivot)
	_st_cyl(st, Vector3(0.0, 1.70, 0.0), 0.14, 0.10, 3.40, c_tube, 10)
	# Armored optronic attack periscope hood at y = 3.55
	_st_box(st, Vector3(0.0, 3.56, -0.10), Vector3(0.28, 0.34, 0.56), c_head)
	_st_box(st, Vector3(0.0, 3.58, -0.40), Vector3(0.18, 0.16, 0.06), c_lens)
	_st_cyl(st, Vector3(0.0, 3.82, 0.02), 0.06, 0.04, 0.26, c_tube, 6) # ESM tip sensor
	var m := st.commit()
	m.surface_set_material(0, _get_mast_mat())
	_cached_periscope_mesh = m
	return m


static func _get_or_build_radar_mast_mesh() -> ArrayMesh:
	if _cached_radar_mast_mesh != null:
		return _cached_radar_mast_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tube := Color(0.22, 0.25, 0.28)
	var c_drum := Color(0.15, 0.18, 0.21)
	var c_bar  := Color(0.76, 0.78, 0.78)
	# Robust MRK-50 Kaskad / Albatros surface search radar mast (0..3.4m)
	_st_cyl(st, Vector3(0.0, 1.55, 0.0), 0.17, 0.14, 3.10, c_tube, 10)
	_st_cyl(st, Vector3(0.0, 3.24, 0.0), 0.32, 0.28, 0.42, c_drum, 10)
	_st_box(st, Vector3(0.0, 3.30, -0.16), Vector3(1.18, 0.26, 0.22), c_bar) # Slotted X-band radar array
	_st_cyl(st, Vector3(0.0, 3.68, 0.0), 0.04, 0.025, 0.52, c_tube, 6)      # IFF whip
	var m := st.commit()
	m.surface_set_material(0, _get_mast_mat())
	_cached_radar_mast_mesh = m
	return m


static func _get_or_build_snorkel_mesh() -> ArrayMesh:
	if _cached_snorkel_mesh != null:
		return _cached_snorkel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_pipe := Color(0.20, 0.23, 0.26)
	var c_cap  := Color(0.13, 0.15, 0.17)
	var c_band := Color(0.72, 0.58, 0.18)
	# Iconic Kilo RDP diesel air-induction snorkel trunk + float-valve mushroom intake head
	_st_cyl(st, Vector3(0.0, 1.35, 0.0), 0.19, 0.18, 2.70, c_pipe, 10)
	_st_cyl(st, Vector3(0.0, 2.86, 0.0), 0.34, 0.30, 0.48, c_cap, 10)  # Float-valve head
	_st_cyl(st, Vector3(0.0, 3.16, 0.0), 0.36, 0.24, 0.18, c_pipe, 10) # Wave splash cap
	_st_cyl(st, Vector3(0.0, 2.55, 0.0), 0.21, 0.21, 0.14, c_band, 10) # Safety visibility collar
	var m := st.commit()
	m.surface_set_material(0, _get_mast_mat())
	_cached_snorkel_mesh = m
	return m


# ==============================================================================
# 4. FOLD-DOWN DORSAL SAFETY STANCHION RAILINGS (1 DC, CACHED!)
#    Leaves clean 2.4m boarding gate openings at z=-10.0 (HQ-182) & z=+6.0 (HQ-183)!
# ==============================================================================

static func _get_or_build_railings_mesh() -> ArrayMesh:
	if _cached_railings_mesh != null:
		return _cached_railings_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_post := Color(0.78, 0.80, 0.80)
	var c_wire := Color(0.64, 0.68, 0.70)

	# 3 continuous railing spans along both Port (-X) and Starboard (+X) dorsal casing edges:
	#   Span A: z in [-25.5, -11.4]  (leaves clean 2.6m boarding gate at z=-10.0 for HQ-182!)
	#   Span B: z in [ -8.6,   4.6]  (leaves clean 2.6m boarding gate at z=+6.0 for HQ-183!)
	#   Span C: z in [  7.4,  19.5]
	var spans: Array[Array] = [
		[-25.5, -11.4, 2.02, 2.26],
		[ -8.6,   4.6, 2.26, 2.20],
		[  7.4,  19.5, 2.16, 1.76],
	]
	var deck_y := DECK_TOP_Y
	for side_sign: float in [-1.0, 1.0]:
		for sp in spans:
			var z0: float = float(sp[0])
			var z1: float = float(sp[1])
			var x0: float = side_sign * float(sp[2])
			var x1: float = side_sign * float(sp[3])
			var seg_vec := Vector3(x1 - x0, 0.0, z1 - z0)
			var seg_len := seg_vec.length()
			var mid := Vector3((x0 + x1) * 0.5, deck_y, (z0 + z1) * 0.5)
			var yaw_r := atan2(seg_vec.x, seg_vec.z)
			# Upper & middle safety wire lifelines
			_st_box(st, mid + Vector3(0.0, 0.94, 0.0), Vector3(0.035, 0.035, seg_len), c_wire, Vector3(0.0, yaw_r, 0.0))
			_st_box(st, mid + Vector3(0.0, 0.48, 0.0), Vector3(0.030, 0.030, seg_len), c_wire, Vector3(0.0, yaw_r, 0.0))
			# Vertical fold-down stanchion posts every ~2.6m
			var n_posts: int = maxi(3, int(roundf(seg_len / 2.6)) + 1)
			for pi in range(n_posts):
				var u := float(pi) / float(n_posts - 1)
				var px := lerpf(x0, x1, u)
				var pz := lerpf(z0, z1, u)
				_st_box(st, Vector3(px, deck_y + 0.48, pz), Vector3(0.045, 0.96, 0.045), c_post)

	var m := st.commit()
	m.surface_set_material(0, _get_mast_mat())
	_cached_railings_mesh = m
	return m


## Combined 1-DC harbor masts + fold-down dorsal railings mesh for static display submarines (HQ-183 -> 4 DCs total!)
static func _get_or_build_static_trim_mesh() -> ArrayMesh:
	if _cached_static_trim_mesh != null:
		return _cached_static_trim_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var parts: Array[Array] = [
		[_get_or_build_periscope_mesh(), Vector3(0.0, 5.45, -13.35)],
		[_get_or_build_radar_mast_mesh(), Vector3(0.0, 7.55, -11.35)],
		[_get_or_build_snorkel_mesh(), Vector3(0.0, 6.95, -9.25)],
		[_get_or_build_railings_mesh(), Vector3.ZERO],
	]
	for part in parts:
		var src_mesh: ArrayMesh = part[0]
		var off: Vector3 = part[1]
		var arrs := src_mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		var cols: PackedColorArray = arrs[Mesh.ARRAY_COLOR]
		for vi in range(verts.size()):
			st.set_color(cols[vi])
			st.set_normal(norms[vi])
			st.add_vertex(verts[vi] + off)

	var m := st.commit()
	m.surface_set_material(0, _get_mast_mat())
	_cached_static_trim_mesh = m
	return m
