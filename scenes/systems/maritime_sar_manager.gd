extends Node3D
class_name MaritimeSarManager

## V11.0.0 Wave 2 - Random Maritime Search & Rescue Mission Director ("He Thong Cuu Ho Bien Ngau Nhien SAR 24/7")
## Coordinates open-ocean fisherman distress missions across the Truong Sa Archipelago:
## - Rejection-sampled open-ocean SOS coordinates (450..2200m) excluding Truong Sa Lon, 6 satellite islands, DK1/15, Dai Hung Rig, FSO & SPM
## - 8 realistic Vietnamese fisherman scenarios (1-2 victims, Quang Ngai / Binh Dinh / Khanh Hoa / Phu Yen / Ninh Thuan)
## - 3D SarVictimCluster (<= 4 Draw Calls, 0 outdoor dynamic lights, 0 shader discard):
##   DC1: 1-2 animated waving fishermen in international-orange lifejackets (3-bone Skeleton3D + 1 ArrayMesh)
##   DC2: Overturned wooden fishing hull + 1-2 orange-white lifebuoys + floating SOS flare canister
##   DC3: Emissive red-orange SOS flare flame (visible day & night, 0 OmniLight3D)
##   DC4: Wind-tilted orange SOS smoke GPUParticles3D (<= 36 particles, visible > 900m)
## - Dispatches all 4 Wave 1 rescue assets (EC-225, VN-8618, CSB 8002, CSB 8005) + seamless manual rescue
## - Hands off landed/docked victims to HospitalAmbulance 115 -> medical_clinic Bed 1 (IslandLifeEvents)
## - Provides seamless 360-degree tracking camera pose (auto-switching from unit/RHIB/hoist to Ambulance 115)
##
## Metal iOS 30/60 FPS Guardrails:
## - 0 dynamic outdoor lights, 0 shader discard, 0 Unicode emojis, 0 non-ASCII arrows, 100% metric units (m, km, km/h).
## - Zero per-frame heap allocations in _process(), full cleanup in _exit_tree() -> 0 ObjectDB leaks.

signal sar_state_changed(snapshot: Dictionary)
signal sar_announced(msg: String)
signal sar_mission_completed(result: Dictionary)

enum SarState {
	IDLE = 0,
	WAITING_DISPATCH = 1,
	EN_ROUTE = 2,
	RESCUING = 3,
	RETURNING = 4,
	AMBULANCE_PICKUP = 5,
	AMBULANCE_TO_HOSPITAL = 6,
}

const STEP_LABELS_VI: PackedStringArray = [
	"Tiếp cận",
	"Cẩu/Vớt",
	"Về đảo",
	"Xe Cấp Cứu đón",
	"Nhập Bệnh Viện",
]

const PRIORITY_TIMEOUT_SEC: float = 600.0 # 10 minutes
const FAST_BONUS_WINDOW_SEC: float = 300.0 # 5 minutes -> +25 Uy tin, +15 Tinh Quan Dan
const AMBULANCE_FALLBACK_SEC: float = 6.0
const TREATMENT_DURATION_SEC: float = 300.0 # 5 minutes in medical_clinic Bed 1

const SAMPLE_MIN_R_M: float = 450.0
const SAMPLE_MAX_R_M: float = 2200.0
const SAMPLE_MAX_ATTEMPTS: int = 32

## Exclusion radii (strictly matching Wave 2 spec + Truong Sa Lon plateau/pier safety)
const ORIGIN_EXCLUSION_R_M: float = 420.0
const TRUONG_SA_CENTER_XZ := Vector2(0.0, -240.0)
const TRUONG_SA_EXCLUSION_R_M: float = 420.0
const FLAGSHIP_PIER_XZ := Vector2(411.0, 148.5)
const FLAGSHIP_PIER_EXCLUSION_R_M: float = 140.0

const SATELLITE_ISLANDS_XZ: Array[Vector2] = [
	Vector2(-720.0, -1650.0),   # Song Tu Tay
	Vector2(1320.0, 340.0),     # Sinh Ton
	Vector2(-1350.0, -280.0),   # Nam Yet
	Vector2(2850.0, -2450.0),   # Da Lon
	Vector2(-2950.0, 1450.0),   # Da Tay
	Vector2(3250.0, 2150.0),    # An Bang
]
const SATELLITE_EXCLUSION_R_M: float = 280.0

const OFFSHORE_STRUCTURES_XZ: Array[Vector2] = [
	Vector2(1555.0, 1315.0),    # DK1/15
	Vector2(220.0, 2620.0),     # Gian Dai Hung-TS
	Vector2(550.0, 2710.0),     # FSO Truong Sa-01
	Vector2(475.0, 2690.0),     # SPM Buoy
]
const OFFSHORE_EXCLUSION_R_M: float = 220.0

const FALLBACK_OPEN_OCEAN_POINTS: Array[Vector2] = [
	Vector2(-860.0, 640.0),
	Vector2(740.0, -820.0),
	Vector2(-680.0, -920.0),
	Vector2(880.0, 760.0),
]

## Pickup / dropoff reference coordinates for the 4 rescue assets
const EC225_PICKUP_POS := Vector3(120.5, 2.62, -260.0)
const VN8618_PICKUP_POS := Vector3(143.5, 2.62, -260.0)
const CSB8002_PICKUP_POS := Vector3(219.5, 2.85, 54.0)
const CSB8005_PICKUP_POS := Vector3(216.5, 2.85, 54.0)
const HOSPITAL_CANOPY_POS := Vector3(-124.0, 2.48, -160.8)

## 8 Realistic Vietnamese Fisherman SOS Scenarios
const SAR_SCENARIOS: Array[Dictionary] = [
	{
		"id": "qng_basket_capsize",
		"name": "Nguyễn Văn Hòa & Phạm Văn Dũng",
		"vessel_name": "Tàu cá QNg-90418 TS",
		"province": "Quảng Ngãi",
		"victim_count": 2,
		"incident": "Lật thuyền thúng khi thu lưới, 2 ngư dân ôm phao tròn phát pháo khói SOS",
	},
	{
		"id": "bd_man_overboard",
		"name": "Trần Minh Sơn",
		"vessel_name": "Tàu cá BĐ-96245 TS",
		"province": "Bình Định",
		"victim_count": 1,
		"incident": "Trượt chân rơi xuống biển trong sóng lớn, mặc áo phao cam bám mảnh gỗ",
	},
	{
		"id": "kh_engine_drift",
		"name": "Lê Thanh Tùng & Võ Văn Khanh",
		"vessel_name": "Tàu cá KH-91572 TS",
		"province": "Khánh Hòa",
		"victim_count": 2,
		"incident": "Tàu hỏng máy bị sóng đánh lật, 2 ngư dân kiệt sức vẫy tay cầu cứu",
	},
	{
		"id": "py_hull_swamped",
		"name": "Huỳnh Tấn Đạt",
		"vessel_name": "Tàu cá PY-92814 TS",
		"province": "Phú Yên",
		"victim_count": 1,
		"incident": "Thuyền câu bị sóng lớn đánh chìm, ngư dân nổi bằng phao cứu sinh",
	},
	{
		"id": "nt_anchor_snap",
		"name": "Đặng Quốc Bảo & Ngô Văn Lợi",
		"vessel_name": "Tàu cá NT-90736 TS",
		"province": "Ninh Thuận",
		"victim_count": 2,
		"incident": "Đứt dây neo trôi dạt xa tàu mẹ, 2 ngư dân đốt pháo sáng cam báo vị trí",
	},
	{
		"id": "qng_diver_exhaustion",
		"name": "Bùi Văn Thắng",
		"vessel_name": "Tàu cá QNg-95109 TS",
		"province": "Quảng Ngãi",
		"victim_count": 1,
		"incident": "Ngư dân kiệt sức trên biển, bám phao tròn cần cấp cứu y tế khẩn",
	},
	{
		"id": "bd_reef_capsize",
		"name": "Phan Văn Hải & Đỗ Hoàng Nam",
		"vessel_name": "Tàu cá BĐ-97412 TS",
		"province": "Bình Định",
		"victim_count": 2,
		"incident": "Lật thuyền gỗ gần vùng biển sâu, 2 ngư dân mặc áo phao chờ tiếp ứng",
	},
	{
		"id": "kh_gearbox_mob",
		"name": "Trương Văn Phúc",
		"vessel_name": "Tàu cá KH-94083 TS",
		"province": "Khánh Hòa",
		"victim_count": 1,
		"incident": "Tàu hỏng hộp số mất lái, ngư dân rơi xuống biển khi thả neo khẩn cấp",
	},
]


## ============================================================================
## 3D SAR VICTIM CLUSTER (REAL 25-BONE SURVIVORS + DEBRIS + SOS FLARE, 0 DYNAMIC LIGHTS)
## - 1-2 real 25-bone HumanoidRigHelper survivors (victim_tread_water + solas_lifejacket)
##   built deterministically from victim_appearance_seed!
## - DebrisAndBuoysMesh (1 ArrayMesh: overturned wooden hull + lifebuoys + canister)
## - FlareFlameMesh (1 ArrayMesh: emissive unshaded red-orange SOS flame)
## - FlareSmokeParticles (1 GPUParticles3D, 36 particles <= 42, wind-tilted orange plume)
## ============================================================================
class SarVictimCluster extends Node3D:
	const SMOKE_PARTICLE_COUNT: int = 36
	const FLARE_LOCAL_POS := Vector3(1.45, 0.06, 0.92)
	const VICTIM_VIS_RANGE_END: float = 180.0
	const VICTIM_ANIM_CULL_DIST_SQ: float = 160.0 * 160.0

	var _victim_count: int = 1
	var _victim_seed: int = 14001
	var _victims_hidden: bool = false
	var _anim_t: float = 0.0
	var _wind_sync_accum: float = 0.5

	var _victims_root: Node3D = null
	var _victim_holders: Array[Node3D] = []
	var _victim_rigs: Array[Dictionary] = []
	var _debris_mi: MeshInstance3D = null
	var _flare_flame_mi: MeshInstance3D = null
	var _flare_smoke: GPUParticles3D = null
	var _smoke_proc_mat: ParticleProcessMaterial = null
	var _smoke_mat: StandardMaterial3D = null
	var _flame_mat: StandardMaterial3D = null
	static var _cached_soft_smoke_tex: Texture2D = null

	func setup_cluster(v_count: int, ocean_phys: Node = null, game_state: Node = null, victim_seed: int = 14001) -> void:
		_victim_count = clampi(v_count, 1, 2)
		_victim_seed = absi(victim_seed) if victim_seed != 0 else 14001
		name = "SarVictimCluster"
		_build_victims_25bone()
		_build_debris_and_buoys_dc2()
		_build_flare_flame_dc3()
		_build_flare_smoke_dc4(ocean_phys, game_state)

	func _exit_tree() -> void:
		if _flare_smoke != null and is_instance_valid(_flare_smoke):
			_flare_smoke.emitting = false
			_flare_smoke.draw_pass_1 = null
			_flare_smoke.process_material = null
		if _smoke_mat != null:
			_smoke_mat.albedo_texture = null
		_victim_rigs.clear()
		_victim_holders.clear()
		_victims_root = null
		_debris_mi = null
		_flare_flame_mi = null
		_flare_smoke = null
		_smoke_proc_mat = null
		_smoke_mat = null
		_flame_mat = null

	func set_victims_rescued_hidden(hidden: bool) -> void:
		_victims_hidden = hidden
		if _victims_root != null and is_instance_valid(_victims_root):
			_victims_root.visible = not hidden
		if _flare_flame_mi != null and is_instance_valid(_flare_flame_mi):
			_flare_flame_mi.visible = not hidden
		if _flare_smoke != null and is_instance_valid(_flare_smoke):
			_flare_smoke.emitting = not hidden
			if hidden:
				_flare_smoke.visible = false

	func get_draw_call_count() -> int:
		var dc := 0
		if not _victims_hidden and _victims_root != null and is_instance_valid(_victims_root) and _victims_root.visible:
			dc += _count_visible_mesh_surfaces(_victims_root)
		if _debris_mi != null and is_instance_valid(_debris_mi) and _debris_mi.visible and _debris_mi.mesh != null:
			dc += _debris_mi.mesh.get_surface_count()
		if _flare_flame_mi != null and is_instance_valid(_flare_flame_mi) and _flare_flame_mi.visible and _flare_flame_mi.mesh != null:
			dc += _flare_flame_mi.mesh.get_surface_count()
		if _flare_smoke != null and is_instance_valid(_flare_smoke) and _flare_smoke.visible:
			dc += 1
		return dc

	static func _count_visible_mesh_surfaces(node: Node) -> int:
		var total := 0
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.visible and mi.mesh != null:
				total += mi.mesh.get_surface_count()
		for c in node.get_children():
			total += _count_visible_mesh_surfaces(c)
		return total

	func update_wave_and_wind(dt: float, ocean_phys: Node, game_state: Node) -> void:
		_anim_t = fmod(_anim_t + dt, TAU * 64.0)
		var wx := global_position.x
		var wz := global_position.z
		var wave_y := 0.0
		var wave_n := Vector3.UP
		if ocean_phys != null and is_instance_valid(ocean_phys):
			if ocean_phys.has_method("get_wave_height"):
				wave_y = float(ocean_phys.call("get_wave_height", wx, wz))
			if ocean_phys.has_method("sample_wave_normal"):
				var wn_v: Variant = ocean_phys.call("sample_wave_normal", wx, wz, 2.5)
				if wn_v is Vector3 and (wn_v as Vector3).is_finite():
					wave_n = (wn_v as Vector3).normalized()

		var bob := sin(_anim_t * 2.9) * 0.07
		global_position.y = wave_y + bob

		# Gently align cluster with live Gerstner wave slope (right-handed Basis, det = +1)
		var up_vec := Vector3(clampf(wave_n.x * 0.72, -0.45, 0.45), 1.0, clampf(wave_n.z * 0.72, -0.45, 0.45)).normalized()
		var fwd_ref := Vector3(0.0, 0.0, -1.0)
		var right_vec := fwd_ref.cross(up_vec).normalized()
		if right_vec.length_squared() < 0.001:
			right_vec = Vector3.RIGHT
		var back_vec := right_vec.cross(up_vec).normalized()
		var tgt_basis := Basis(right_vec, up_vec, back_vec).orthonormalized()
		var k := clampf(dt * 4.5, 0.0, 1.0)
		basis = basis.orthonormalized().slerp(tgt_basis, k)

		# Animate 1-2 real 25-bone ocean survivors treading water & waving both arms for rescue (0 allocations)
		if not _victims_hidden and not _victim_rigs.is_empty():
			var vp := get_viewport()
			var cam := vp.get_camera_3d() if vp != null else null
			var obs_pos: Vector3 = cam.global_position if cam != null else global_position
			var d_sq: float = global_position.distance_squared_to(obs_pos)
			if d_sq <= VICTIM_ANIM_CULL_DIST_SQ:
				var far_lod: bool = d_sq > 3025.0
				for vi in range(_victim_rigs.size()):
					var vrig: Dictionary = _victim_rigs[vi]
					if not vrig.is_empty():
						HumanoidRigHelper.apply_pose(
							vrig,
							"victim_tread_water",
							_anim_t + float(vi) * 1.45,
							0.0,
							0.28,
							0.0,
							0.0,
							0.0,
							0.0,
							0.46,
							dt,
							far_lod
						)

		# Flicker red-orange SOS flare tip (brighter at night, 0 dynamic lights)
		if not _victims_hidden and _flare_flame_mi != null and is_instance_valid(_flare_flame_mi):
			var night_f := float(game_state.get("night_factor")) if (game_state != null and is_instance_valid(game_state)) else 0.0
			var fl := (0.92 + 0.24 * sin(_anim_t * 15.0) + 0.12 * cos(_anim_t * 23.0)) * (1.0 + night_f * 0.55)
			_flare_flame_mi.scale = Vector3(fl, fl * 1.12, fl)

		# Tilt orange smoke plume downwind & moderate night brightness at 2 Hz (0 allocations)
		if not _victims_hidden and _smoke_proc_mat != null:
			_wind_sync_accum += dt
			if _wind_sync_accum >= 0.5:
				_wind_sync_accum = 0.0
				var wv := _sample_wind_vector(ocean_phys, game_state)
				var wx_g := clampf(wv.x * 0.38, -11.0, 11.0)
				var wz_g := clampf(wv.z * 0.38, -11.0, 11.0)
				_smoke_proc_mat.gravity = Vector3(wx_g, 2.35, wz_g)
				if _smoke_mat != null:
					var nf := float(game_state.get("night_factor")) if (game_state != null and is_instance_valid(game_state)) else 0.0
					var dim := lerpf(0.94, 0.52, clampf(nf, 0.0, 1.0))
					_smoke_mat.albedo_color = Color(dim, dim * 0.94, dim * 0.88, 1.0)

	static func _sample_wind_vector(ocean_phys: Node, game_state: Node) -> Vector3:
		if ocean_phys != null and is_instance_valid(ocean_phys):
			if ocean_phys.has_method("get_wind_vector"):
				var wv: Variant = ocean_phys.call("get_wind_vector")
				if wv is Vector3:
					return wv as Vector3
				if wv is Vector2:
					var w2 := wv as Vector2
					return Vector3(w2.x, 0.0, w2.y)
		var wd := Vector2(-0.7071, 0.7071)
		if ocean_phys != null and is_instance_valid(ocean_phys):
			var wd_v: Variant = ocean_phys.get("wind_dir")
			if wd_v is Vector2 and (wd_v as Vector2).length_squared() > 0.001:
				wd = (wd_v as Vector2).normalized()
		elif game_state != null and is_instance_valid(game_state):
			var gwd_v: Variant = game_state.get("wind_dir_xz")
			if gwd_v is Vector2 and (gwd_v as Vector2).length_squared() > 0.001:
				wd = (gwd_v as Vector2).normalized()
		var spd_mps := 6.5
		if game_state != null and is_instance_valid(game_state):
			spd_mps = clampf(float(game_state.get("wind_speed_kmh")) / 3.6, 1.5, 36.0)
		return Vector3(wd.x * spd_mps, 0.0, wd.y * spd_mps)

	func _build_victims_25bone() -> void:
		_victims_root = Node3D.new()
		_victims_root.name = "VictimsRoot"
		_victims_root.set_meta("no_batch", true)
		add_child(_victims_root)

		var spots: Array[Vector3] = [Vector3(-0.68, -1.16, 0.25)]
		var yaws: PackedFloat32Array = PackedFloat32Array([0.35])
		if _victim_count >= 2:
			spots.append(Vector3(0.76, -1.16, -0.22))
			yaws.append(-0.65)

		for idx: int in range(spots.size()):
			var holder := Node3D.new()
			holder.name = "OceanSurvivor25Bone_%d" % idx
			holder.position = spots[idx]
			holder.rotation.y = yaws[idx]
			holder.set_meta("no_batch", true)
			_victims_root.add_child(holder)

			var seed_i: int = _victim_seed if idx == 0 else (_victim_seed + 137 * idx)
			var rig: Dictionary = VehicleCrewVisualMount.build_standalone_avatar(
				holder,
				seed_i,
				"victim_tread_water",
				"solas_lifejacket"
			)
			_apply_ocean_victim_vis_range(holder, VICTIM_VIS_RANGE_END)
			_victim_holders.append(holder)
			_victim_rigs.append(rig)

	static func _apply_ocean_victim_vis_range(node: Node, max_dist: float) -> void:
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = max_dist
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for c in node.get_children():
			_apply_ocean_victim_vis_range(c, max_dist)

	func _build_debris_and_buoys_dc2() -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

		# 1. Overturned wooden fishing boat hull floating nearby
		var c_hull_blue := Color(0.16, 0.42, 0.56)
		var c_hull_red := Color(0.58, 0.20, 0.16)
		var c_wood := Color(0.52, 0.36, 0.22)
		var c_keel := Color(0.84, 0.82, 0.76)
		var boat_c := Vector3(0.05, 0.14, -1.62)
		_st_box_static(st, boat_c + Vector3(0.0, 0.04, 0.0), Vector3(3.40, 0.44, 1.32), c_hull_blue)
		_st_box_static(st, boat_c + Vector3(0.0, 0.28, 0.0), Vector3(2.85, 0.24, 0.96), c_hull_red)
		_st_box_static(st, boat_c + Vector3(0.0, 0.41, 0.0), Vector3(3.15, 0.10, 0.14), c_keel)
		_st_box_static(st, boat_c + Vector3(1.88, 0.06, 0.0), Vector3(0.56, 0.36, 0.76), c_hull_blue)
		_st_box_static(st, boat_c + Vector3(-1.82, 0.02, 0.0), Vector3(0.48, 0.34, 0.92), c_hull_blue)
		# Floating broken wooden oar & plank
		_st_box_static(st, Vector3(-1.65, 0.04, -0.55), Vector3(1.85, 0.06, 0.14), c_wood)
		_st_box_static(st, Vector3(1.75, 0.03, -0.78), Vector3(1.20, 0.05, 0.22), c_wood)

		# 2. 1-2 Orange-and-White Circular Rescue Lifebuoys around fishermen
		_st_lifebuoy(st, Vector3(-0.68, 0.05, 0.25), 0.54, 0.11)
		if _victim_count >= 2:
			_st_lifebuoy(st, Vector3(0.76, 0.05, -0.22), 0.54, 0.11)
		else:
			_st_lifebuoy(st, Vector3(0.68, 0.05, 0.38), 0.46, 0.10)

		# 3. Floating Orange SOS Smoke Flare Canister
		var c_can := Color(0.96, 0.36, 0.05)
		var c_cap := Color(0.18, 0.20, 0.24)
		_st_box_static(st, FLARE_LOCAL_POS + Vector3(0.0, 0.02, 0.0), Vector3(0.28, 0.32, 0.28), c_can)
		_st_box_static(st, FLARE_LOCAL_POS + Vector3(0.0, 0.18, 0.0), Vector3(0.24, 0.07, 0.24), c_cap)

		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color.WHITE
		mat.roughness = 0.80

		var mesh: ArrayMesh = st.commit()
		mesh.surface_set_material(0, mat)

		_debris_mi = MeshInstance3D.new()
		_debris_mi.name = "DebrisAndBuoysMesh"
		_debris_mi.mesh = mesh
		_debris_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_debris_mi.extra_cull_margin = 4.0
		_debris_mi.visibility_range_end = 1600.0
		add_child(_debris_mi)

	func _build_flare_flame_dc3() -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Red-orange SOS flare tip diamond + soft bright outer crown (unshaded emissive, 0 lights)
		_st_octahedron(st, Vector3.ZERO, Vector3(0.26, 0.44, 0.26), Color(1.0, 0.22, 0.06))
		_st_octahedron(st, Vector3(0.0, 0.12, 0.0), Vector3(0.16, 0.28, 0.16), Color(1.0, 0.78, 0.30))

		_flame_mat = StandardMaterial3D.new()
		_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flame_mat.vertex_color_use_as_albedo = true
		_flame_mat.albedo_color = Color.WHITE

		var mesh: ArrayMesh = st.commit()
		mesh.surface_set_material(0, _flame_mat)

		_flare_flame_mi = MeshInstance3D.new()
		_flare_flame_mi.name = "FlareFlameMesh"
		_flare_flame_mi.mesh = mesh
		_flare_flame_mi.position = FLARE_LOCAL_POS + Vector3(0.0, 0.34, 0.0)
		_flare_flame_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flare_flame_mi.visibility_range_end = 2600.0
		add_child(_flare_flame_mi)

	static func _get_or_create_soft_smoke_tex() -> Texture2D:
		if _cached_soft_smoke_tex != null:
			return _cached_soft_smoke_tex
		const SPRAY_TEX_PATH := "res://assets/textures/ocean_spray_puff.png"
		if ResourceLoader.exists(SPRAY_TEX_PATH):
			var loaded := load(SPRAY_TEX_PATH) as Texture2D
			if loaded != null:
				_cached_soft_smoke_tex = loaded
				return _cached_soft_smoke_tex
		const SZ := 64
		var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
		var half := float(SZ - 1) * 0.5
		for y: int in range(SZ):
			for x: int in range(SZ):
				var dx := (float(x) - half) / half
				var dy := (float(y) - half) / half
				var r2 := dx * dx + dy * dy
				var a := exp(-r2 * 3.4) * clampf(1.0 - r2, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
		img.generate_mipmaps()
		_cached_soft_smoke_tex = ImageTexture.create_from_image(img)
		return _cached_soft_smoke_tex

	func _build_flare_smoke_dc4(ocean_phys: Node = null, game_state: Node = null) -> void:
		_smoke_proc_mat = ParticleProcessMaterial.new()
		_smoke_proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		_smoke_proc_mat.emission_sphere_radius = 0.32
		_smoke_proc_mat.direction = Vector3(0.0, 1.0, 0.0)
		_smoke_proc_mat.spread = 15.0
		_smoke_proc_mat.initial_velocity_min = 4.6
		_smoke_proc_mat.initial_velocity_max = 6.8
		var init_wv := _sample_wind_vector(ocean_phys, game_state)
		_smoke_proc_mat.gravity = Vector3(clampf(init_wv.x * 0.38, -11.0, 11.0), 2.35, clampf(init_wv.z * 0.38, -11.0, 11.0))
		_smoke_proc_mat.damping_min = 0.25
		_smoke_proc_mat.damping_max = 0.55
		_smoke_proc_mat.angle_min = -180.0
		_smoke_proc_mat.angle_max = 180.0
		_smoke_proc_mat.scale_min = 0.92
		_smoke_proc_mat.scale_max = 1.32

		var sc_curve := Curve.new()
		sc_curve.add_point(Vector2(0.0, 0.48))
		sc_curve.add_point(Vector2(0.28, 1.85))
		sc_curve.add_point(Vector2(0.72, 3.45))
		sc_curve.add_point(Vector2(1.0, 4.65))
		var sc_tex := CurveTexture.new()
		sc_tex.curve = sc_curve
		_smoke_proc_mat.scale_curve = sc_tex

		var grad := Gradient.new()
		grad.set_color(0, Color(0.95, 0.36, 0.07, 0.80))
		grad.add_point(0.35, Color(0.92, 0.44, 0.13, 0.66))
		grad.add_point(0.75, Color(0.86, 0.50, 0.20, 0.32))
		grad.set_color(grad.get_point_count() - 1, Color(0.82, 0.52, 0.24, 0.0))
		var grad_tex := GradientTexture1D.new()
		grad_tex.gradient = grad
		_smoke_proc_mat.color_ramp = grad_tex

		var puff_mesh := QuadMesh.new()
		puff_mesh.size = Vector2(2.4, 2.4)
		var puff_mat := StandardMaterial3D.new()
		puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		puff_mat.billboard_keep_scale = true
		puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff_mat.vertex_color_use_as_albedo = true
		puff_mat.albedo_texture = _get_or_create_soft_smoke_tex()
		var nf := float(game_state.get("night_factor")) if (game_state != null and is_instance_valid(game_state)) else 0.0
		var dim := lerpf(0.94, 0.52, clampf(nf, 0.0, 1.0))
		puff_mat.albedo_color = Color(dim, dim * 0.94, dim * 0.88, 1.0)
		puff_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		puff_mat.render_priority = 2
		puff_mesh.material = puff_mat
		_smoke_mat = puff_mat

		_flare_smoke = GPUParticles3D.new()
		_flare_smoke.name = "FlareSmokeParticles"
		_flare_smoke.position = FLARE_LOCAL_POS + Vector3(0.0, 0.38, 0.0)
		_flare_smoke.amount = SMOKE_PARTICLE_COUNT
		_flare_smoke.lifetime = 6.5
		_flare_smoke.preprocess = 2.0
		_flare_smoke.fixed_fps = 24
		_flare_smoke.process_material = _smoke_proc_mat
		_flare_smoke.draw_pass_1 = puff_mesh
		_flare_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flare_smoke.visibility_aabb = AABB(Vector3(-120.0, -16.0, -120.0), Vector3(240.0, 140.0, 240.0))
		_flare_smoke.visibility_range_end = 2800.0
		_flare_smoke.emitting = true
		add_child(_flare_smoke)

	static func _st_quad(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, n: Vector3, col: Color, bone_idx: int) -> void:
		var use_skin := bone_idx >= 0
		var bones := PackedInt32Array([bone_idx, 0, 0, 0]) if use_skin else PackedInt32Array()
		var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0]) if use_skin else PackedFloat32Array()
		for v: Vector3 in [v0, v1, v2, v0, v2, v3]:
			if use_skin:
				st.set_bones(bones)
				st.set_weights(weights)
			st.set_normal(n)
			st.set_color(col)
			st.add_vertex(v)

	static func _st_box_skinned(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color, bone_idx: int) -> void:
		var hx := sz.x * 0.5
		var hy := sz.y * 0.5
		var hz := sz.z * 0.5
		var p000 := center + Vector3(-hx, -hy, -hz)
		var p100 := center + Vector3(hx, -hy, -hz)
		var p110 := center + Vector3(hx, hy, -hz)
		var p010 := center + Vector3(-hx, hy, -hz)
		var p001 := center + Vector3(-hx, -hy, hz)
		var p101 := center + Vector3(hx, -hy, hz)
		var p111 := center + Vector3(hx, hy, hz)
		var p011 := center + Vector3(-hx, hy, hz)
		_st_quad(st, p001, p101, p111, p011, Vector3(0, 0, 1), col, bone_idx)
		_st_quad(st, p100, p000, p010, p110, Vector3(0, 0, -1), col, bone_idx)
		_st_quad(st, p010, p011, p111, p110, Vector3(0, 1, 0), col, bone_idx)
		_st_quad(st, p000, p100, p101, p001, Vector3(0, -1, 0), col, bone_idx)
		_st_quad(st, p101, p100, p110, p111, Vector3(1, 0, 0), col, bone_idx)
		_st_quad(st, p000, p001, p011, p010, Vector3(-1, 0, 0), col, bone_idx)

	static func _st_box_static(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color) -> void:
		_st_box_skinned(st, center, sz, col, -1)

	static func _st_lifebuoy(st: SurfaceTool, center: Vector3, major_r: float, minor_r: float) -> void:
		var segs := 12
		var c_orange := Color(1.0, 0.38, 0.05)
		var c_white := Color(0.96, 0.97, 0.98)
		for i: int in range(segs):
			var a0 := (float(i) / float(segs)) * TAU
			var a1 := (float(i + 1) / float(segs)) * TAU
			var am := 0.5 * (a0 + a1)
			var seg_col := c_white if (i % 3 == 0) else c_orange
			var p_mid := center + Vector3(cos(am) * major_r, 0.0, sin(am) * major_r)
			var chord := maxf(0.14, 2.0 * major_r * sin(PI / float(segs)) * 1.04)
			var dir_r := Vector3(cos(am), 0.0, sin(am))
			var dir_t := Vector3(-sin(am), 0.0, cos(am))
			var hx := dir_r * minor_r
			var hz := dir_t * (chord * 0.5)
			var hy := Vector3(0.0, minor_r * 0.85, 0.0)
			var b0 := p_mid - hx - hz - hy
			var b1 := p_mid + hx - hz - hy
			var b2 := p_mid + hx + hz - hy
			var b3 := p_mid - hx + hz - hy
			var t0 := p_mid - hx - hz + hy
			var t1 := p_mid + hx - hz + hy
			var t2 := p_mid + hx + hz + hy
			var t3 := p_mid - hx + hz + hy
			_st_quad(st, t0, t1, t2, t3, Vector3.UP, seg_col, -1)
			_st_quad(st, b3, b2, b1, b0, Vector3.DOWN, seg_col, -1)
			_st_quad(st, b1, b2, t2, t1, dir_r, seg_col, -1)
			_st_quad(st, b3, b0, t0, t3, -dir_r, seg_col, -1)

	static func _st_octahedron(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color) -> void:
		var top := center + Vector3(0.0, radii.y, 0.0)
		var bot := center + Vector3(0.0, -radii.y, 0.0)
		var px := center + Vector3(radii.x, 0.0, 0.0)
		var nx := center + Vector3(-radii.x, 0.0, 0.0)
		var pz := center + Vector3(0.0, 0.0, radii.z)
		var nz := center + Vector3(0.0, 0.0, -radii.z)
		var tris: Array = [
			[top, pz, px], [top, px, nz], [top, nz, nx], [top, nx, pz],
			[bot, px, pz], [bot, nz, px], [bot, nx, nz], [bot, pz, nx],
		]
		for tri: Array in tris:
			var a: Vector3 = tri[0]
			var b: Vector3 = tri[1]
			var c: Vector3 = tri[2]
			var n := (b - a).cross(c - a).normalized()
			for v: Vector3 in [a, b, c]:
				st.set_normal(n)
				st.set_color(col)
				st.add_vertex(v)


## ============================================================================
## RUNTIME STATE & REFERENCES
## ============================================================================
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _game_state: Node = null
var _ocean_phys: Node = null
var _life_events: Node = null
var _cmd_mgr: Node = null
var _audio_mgr: Node = null
var _phys_ops: Node = null
var _daily_life: Node = null

var _ec225: Node = null
var _vn8618: Node = null
var _csb8002: Node = null
var _csb8005: Node = null
var _rhib8002: Node = null
var _rhib8005: Node = null
var _ambulance: Node = null
var _patrol_mgr: Node = null
var _living_ai: Node = null
var _active_victim_seed: int = 14001

var _state: int = SarState.IDLE
var _mission_seq: int = 0
var _scenario_cursor: int = 0
var _completed_count: int = 0

var _active_mission: Dictionary = {}
var _target_xz: Vector2 = Vector2.ZERO
var _dispatched_unit_id: String = ""
var _dispatched_unit_label: String = ""
var _manual_rescue_unit_id: String = ""
var _manual_rescue_via_rhib: bool = false
var _stage_detail_vi: String = ""
var _handoff_started: bool = false
var _victims_picked_up: bool = false
var _elapsed_sec: float = 0.0
var _remaining_sec: float = PRIORITY_TIMEOUT_SEC
var _priority_expired: bool = false
var _sar_fast_buff_active: bool = false
var _ambulance_fallback_timer: float = -1.0
var _auto_spawn_timer: float = 420.0
var _poll_accum: float = 0.0
var _ref_poll_counter: int = 0

var _victim_cluster: SarVictimCluster = null

## Pre-allocated zero-alloc telemetry caches
var _map_marker_cache: Dictionary = {
	"active": false,
	"pos": Vector3.ZERO,
	"label": "SOS CỨU HỘ",
	"victim_name": "",
	"vessel_name": "",
	"remaining_sec": 0.0,
	"step_idx": 0,
}
var _cam_pose_cache: Dictionary = {
	"active": false,
	"pos": Vector3.ZERO,
	"look_at": Vector3.ZERO,
	"yaw": 0.0,
	"default_dist": 18.0,
	"label": "",
	"stage": "",
	"target_kind": "",
}


func _ready() -> void:
	name = "MaritimeSarManager"
	add_to_group("maritime_sar_manager")
	_rng.randomize()
	_game_state = get_node_or_null("/root/GameState")
	_ocean_phys = get_node_or_null("/root/OceanPhysics")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	_daily_life = get_node_or_null("/root/DailyLifeDirector")
	_auto_spawn_timer = _compute_next_spawn_delay_sec()
	_resolve_missing_refs()
	_connect_unit_signals()
	set_process(true)


func _exit_tree() -> void:
	set_process(false)
	_disconnect_unit_signals()
	_clear_ec225_manual_target()
	_destroy_victim_cluster()
	_active_mission.clear()
	_map_marker_cache.clear()
	_cam_pose_cache.clear()
	_game_state = null
	_ocean_phys = null
	_life_events = null
	_cmd_mgr = null
	_audio_mgr = null
	_phys_ops = null
	_daily_life = null
	_ec225 = null
	_vn8618 = null
	_csb8002 = null
	_csb8005 = null
	_rhib8002 = null
	_rhib8005 = null
	_ambulance = null
	_patrol_mgr = null
	_living_ai = null


# ==============================================================================
# WORLD BINDING & RESET
# ==============================================================================
func setup_world_refs(
	ec225: Node,
	vn8618: Node,
	csb8002: Node,
	csb8005: Node,
	rhib8002: Node = null,
	rhib8005: Node = null,
	ambulance: Node = null
) -> void:
	_disconnect_unit_signals()
	_ec225 = ec225
	_vn8618 = vn8618
	_csb8002 = csb8002
	_csb8005 = csb8005
	_rhib8002 = rhib8002
	_rhib8005 = rhib8005
	if ambulance != null:
		_ambulance = ambulance
	_resolve_missing_refs()
	_connect_unit_signals()


func bind_ambulance(ambulance: Node) -> void:
	if _ambulance == ambulance:
		return
	_disconnect_ambulance_signals()
	_ambulance = ambulance
	_connect_ambulance_signals()


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai


func reset_for_new_game() -> void:
	_abort_dispatched_unit_if_any()
	for unit_node: Node in [_ec225, _vn8618, _csb8002, _csb8005]:
		if unit_node != null and is_instance_valid(unit_node):
			if unit_node.has_method("is_busy_with_sar") and bool(unit_node.call("is_busy_with_sar")):
				if unit_node.has_method("abort_maritime_sar"):
					unit_node.call("abort_maritime_sar")
	_clear_ec225_manual_target()
	_destroy_victim_cluster()
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.get("gps_active") and str(_game_state.get("gps_label")).begins_with("SOS"):
			if _game_state.has_method("clear_gps_pin"):
				_game_state.call("clear_gps_pin")
	_state = SarState.IDLE
	_active_mission.clear()
	_target_xz = Vector2.ZERO
	_dispatched_unit_id = ""
	_dispatched_unit_label = ""
	_manual_rescue_unit_id = ""
	_manual_rescue_via_rhib = false
	_stage_detail_vi = ""
	_handoff_started = false
	_victims_picked_up = false
	_elapsed_sec = 0.0
	_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
	_remaining_sec = _effective_priority_timeout_sec()
	_priority_expired = false
	_ambulance_fallback_timer = -1.0
	_completed_count = 0
	_mission_seq = 0
	_active_victim_seed = 14001
	_propagate_victim_appearance_seed(14001)
	_auto_spawn_timer = _compute_next_spawn_delay_sec()
	_sync_map_marker_cache()
	sar_state_changed.emit(get_sar_ui_snapshot())


func get_save_state() -> Dictionary:
	return {
		"completed_count": _completed_count,
		"mission_seq": _mission_seq,
	}


func restore_save_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	_completed_count = maxi(0, int(data.get("completed_count", 0)))
	_mission_seq = maxi(0, int(data.get("mission_seq", 0)))
	sar_state_changed.emit(get_sar_ui_snapshot())


# ==============================================================================
# COORDINATE GENERATION & EXCLUSION CHECK (OPEN OCEAN ONLY)
# ==============================================================================
static func is_valid_sar_ocean_xz(xz: Vector2) -> bool:
	if not xz.is_finite():
		return false
	# 1. Origin (0,0) >= 420m & Truong Sa Lon center (0,-240) >= 420m & Flagship Pier >= 140m
	if xz.length() < ORIGIN_EXCLUSION_R_M:
		return false
	if xz.distance_to(TRUONG_SA_CENTER_XZ) < TRUONG_SA_EXCLUSION_R_M:
		return false
	if xz.distance_to(FLAGSHIP_PIER_XZ) < FLAGSHIP_PIER_EXCLUSION_R_M:
		return false
	# 1b. Exclude North Harbor basin & Flagship HQ-179 Pier rectangle
	if xz.x >= -20.0 and xz.x <= 520.0 and xz.y >= -130.0 and xz.y <= 240.0:
		return false
	# 2. All 6 Satellite Islands >= 280m
	for i: int in range(SATELLITE_ISLANDS_XZ.size()):
		if xz.distance_to(SATELLITE_ISLANDS_XZ[i]) < SATELLITE_EXCLUSION_R_M:
			return false
	# 3. DK1/15, Dai Hung Rig, FSO & SPM >= 220m
	for j: int in range(OFFSHORE_STRUCTURES_XZ.size()):
		if xz.distance_to(OFFSHORE_STRUCTURES_XZ[j]) < OFFSHORE_EXCLUSION_R_M:
			return false
	return true


func sample_open_ocean_sar_xz() -> Vector2:
	var has_ocean := (_ocean_phys != null and is_instance_valid(_ocean_phys))
	for _attempt: int in range(SAMPLE_MAX_ATTEMPTS):
		var theta := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(SAMPLE_MIN_R_M, SAMPLE_MAX_R_M)
		var cand := Vector2(cos(theta) * radius, sin(theta) * radius)
		if not is_valid_sar_ocean_xz(cand):
			continue
		if has_ocean:
			if _ocean_phys.has_method("sample_seabed_depth") and float(_ocean_phys.call("sample_seabed_depth", cand.x, cand.y)) < 14.0:
				continue
			if _ocean_phys.has_method("get_normalized_island_t") and float(_ocean_phys.call("get_normalized_island_t", cand.x, cand.y)) < 1.50:
				continue
			if _ocean_phys.has_method("clamp_marine_destination"):
				var clamped := _ocean_phys.call("clamp_marine_destination", cand, false, false) as Vector2
				if clamped.distance_to(cand) > 5.0:
					continue
		return cand
	var fb_idx := _rng.randi_range(0, FALLBACK_OPEN_OCEAN_POINTS.size() - 1)
	return FALLBACK_OPEN_OCEAN_POINTS[fb_idx]


# ==============================================================================
# PUBLIC QUERIES & MISSION TRIGGERING / DISPATCH API
# ==============================================================================
func is_mission_active() -> bool:
	return _state != SarState.IDLE


func is_waiting_dispatch() -> bool:
	return _state == SarState.WAITING_DISPATCH


func get_completed_count() -> int:
	return _completed_count


func get_active_victim_cluster() -> Node3D:
	return _victim_cluster


func trigger_manual_sar_mission() -> Dictionary:
	if _state != SarState.IDLE:
		var busy_msg := "[CỨU HỘ SAR] Đang có ca cứu hộ biển SOS #%d (%s) đang xử lý!" % [
			int(_active_mission.get("seq", _mission_seq)),
			str(_active_mission.get("name", "Ngư dân")),
		]
		return {
			"ok": false,
			"message": busy_msg,
			"mission": get_sar_ui_snapshot(),
		}
	return _spawn_sar_mission(true)


func _has_meeting_buff(buff_id: String) -> bool:
	if not is_inside_tree():
		return false
	var tree := get_tree()
	if tree == null:
		return false
	var mm: Node = tree.get_first_node_in_group("hq_meeting_manager")
	if mm != null and is_instance_valid(mm) and mm.has_method("has_active_buff"):
		return bool(mm.call("has_active_buff", buff_id))
	return false


func _effective_priority_timeout_sec() -> float:
	return PRIORITY_TIMEOUT_SEC + (60.0 if _sar_fast_buff_active else 0.0)


func get_dispatch_options() -> Array[Dictionary]:
	_resolve_missing_refs()
	_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
	var air_spd_mult: float = 1.20 if _sar_fast_buff_active else 1.0
	var tgt_xz := _target_xz if _state != SarState.IDLE else Vector2(850.0, 450.0)
	var out: Array[Dictionary] = []

	# 1. EC-225 SAR Helicopter
	var ec_pos := _get_unit_xz(_ec225, Vector2(EC225_PICKUP_POS.x, EC225_PICKUP_POS.z))
	var ec_d := ec_pos.distance_to(tgt_xz)
	var ec_ret := tgt_xz.distance_to(Vector2(EC225_PICKUP_POS.x, EC225_PICKUP_POS.z))
	var ec_eta := maxi(30, roundi((ec_d + ec_ret) / (48.0 * air_spd_mult) + 38.0))
	var ec_rdy_info := _check_ec225_ready()
	out.append({
		"id": "ec225",
		"label": "Trực thăng SAR EC-225",
		"button_label": "Cử EC-225",
		"ready": bool(ec_rdy_info["ready"]),
		"status": "ready" if bool(ec_rdy_info["ready"]) else "busy",
		"reason": str(ec_rdy_info["reason"]),
		"distance_m": ec_d,
		"distance_text": _format_metric_distance(ec_d),
		"eta_sec": ec_eta,
		"eta_text": _format_mmss(float(ec_eta)),
		"pickup_kind": "ec225_pad",
		"pickup_label": "Sân bay Trường Sa · Sân đỗ H EC-225",
		"dropoff_pos": EC225_PICKUP_POS,
		"sar_fast_response": _sar_fast_buff_active,
	})

	# 2. VN-8618 Naval Helicopter
	var vn_pos := _get_unit_xz(_vn8618, Vector2(VN8618_PICKUP_POS.x, VN8618_PICKUP_POS.z))
	var vn_d := vn_pos.distance_to(tgt_xz)
	var vn_ret := tgt_xz.distance_to(Vector2(VN8618_PICKUP_POS.x, VN8618_PICKUP_POS.z))
	var vn_eta := maxi(35, roundi((vn_d + vn_ret) / (36.0 * air_spd_mult) + 42.0))
	var vn_rdy_info := _check_vn8618_ready()
	out.append({
		"id": "vn8618",
		"label": "Trực thăng Hải quân VN-8618",
		"button_label": "Cử VN-8618",
		"ready": bool(vn_rdy_info["ready"]),
		"status": "ready" if bool(vn_rdy_info["ready"]) else "busy",
		"reason": str(vn_rdy_info["reason"]),
		"distance_m": vn_d,
		"distance_text": _format_metric_distance(vn_d),
		"eta_sec": vn_eta,
		"eta_text": _format_mmss(float(vn_eta)),
		"pickup_kind": "vn8618_pad",
		"pickup_label": "Sân bay Trường Sa · Sân đỗ VN-8618",
		"dropoff_pos": VN8618_PICKUP_POS,
		"sar_fast_response": _sar_fast_buff_active,
	})

	# 3. CSB 8002 Coast Guard Ship + RHIB
	var c2_pos := _get_unit_xz(_csb8002, Vector2(CSB8002_PICKUP_POS.x, CSB8002_PICKUP_POS.z))
	var c2_d := c2_pos.distance_to(tgt_xz)
	var c2_ret := tgt_xz.distance_to(Vector2(CSB8002_PICKUP_POS.x, CSB8002_PICKUP_POS.z))
	var c2_eta := maxi(65, roundi((c2_d + c2_ret) / 10.4 + 54.0))
	var c2_rdy_info := _check_csb_ready(_csb8002, "CSB 8002")
	out.append({
		"id": "csb8002",
		"label": "Tàu CSB 8002 (Xuồng RHIB)",
		"button_label": "Cử CSB 8002",
		"ready": bool(c2_rdy_info["ready"]),
		"status": "ready" if bool(c2_rdy_info["ready"]) else "busy",
		"reason": str(c2_rdy_info["reason"]),
		"distance_m": c2_d,
		"distance_text": _format_metric_distance(c2_d),
		"eta_sec": c2_eta,
		"eta_text": _format_mmss(float(c2_eta)),
		"pickup_kind": "pier3_csb8002",
		"pickup_label": "Cầu cảng 3 Đông · CSB 8002",
		"dropoff_pos": CSB8002_PICKUP_POS,
	})

	# 4. CSB 8005 Damen OPV 1800 + RHIB
	var c5_pos := _get_unit_xz(_csb8005, Vector2(CSB8005_PICKUP_POS.x, CSB8005_PICKUP_POS.z))
	var c5_d := c5_pos.distance_to(tgt_xz)
	var c5_ret := tgt_xz.distance_to(Vector2(CSB8005_PICKUP_POS.x, CSB8005_PICKUP_POS.z))
	var c5_eta := maxi(60, roundi((c5_d + c5_ret) / 11.4 + 52.0))
	var c5_rdy_info := _check_csb_ready(_csb8005, "CSB 8005")
	out.append({
		"id": "csb8005",
		"label": "Tàu CSB 8005 · Damen OPV 1800",
		"button_label": "Cử CSB 8005",
		"ready": bool(c5_rdy_info["ready"]),
		"status": "ready" if bool(c5_rdy_info["ready"]) else "busy",
		"reason": str(c5_rdy_info["reason"]),
		"distance_m": c5_d,
		"distance_text": _format_metric_distance(c5_d),
		"eta_sec": c5_eta,
		"eta_text": _format_mmss(float(c5_eta)),
		"pickup_kind": "pier3_csb8005",
		"pickup_label": "Cầu cảng 3 Tây · CSB 8005",
		"dropoff_pos": CSB8005_PICKUP_POS,
	})

	return out


func dispatch_asset(asset_id: String) -> bool:
	if _state != SarState.WAITING_DISPATCH:
		return false
	_resolve_missing_refs()
	_connect_unit_signals()
	var norm := asset_id.strip_edges().to_lower()
	_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
	var v_info := _build_victim_payload(norm)
	_propagate_victim_appearance_seed(int(v_info.get("appearance_seed", _active_victim_seed)))
	v_info["sar_fast_response"] = _sar_fast_buff_active
	v_info["speed_mult"] = 1.20 if _sar_fast_buff_active else 1.0
	var ok := false
	var unit_label := ""

	match norm:
		"ec225":
			unit_label = "Trực thăng SAR EC-225"
			if _ec225 != null and is_instance_valid(_ec225) and _ec225.has_method("dispatch_maritime_sar"):
				_clear_ec225_manual_target()
				ok = bool(_ec225.call("dispatch_maritime_sar", _target_xz, v_info, Callable(self, "_on_victim_picked_up_at_sea")))
		"vn8618":
			unit_label = "Trực thăng Hải quân VN-8618"
			if _vn8618 != null and is_instance_valid(_vn8618) and _vn8618.has_method("dispatch_maritime_sar"):
				ok = bool(_vn8618.call("dispatch_maritime_sar", _target_xz, v_info, Callable(self, "_on_victim_picked_up_at_sea")))
		"csb8002":
			unit_label = "Tàu CSB 8002"
			if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("dispatch_maritime_sar"):
				v_info["on_picked_up"] = Callable(self, "_on_victim_picked_up_at_sea")
				ok = bool(_csb8002.call("dispatch_maritime_sar", _target_xz, v_info))
		"csb8005":
			unit_label = "Tàu CSB 8005 · OPV 1800"
			if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("dispatch_maritime_sar"):
				v_info["on_picked_up"] = Callable(self, "_on_victim_picked_up_at_sea")
				ok = bool(_csb8005.call("dispatch_maritime_sar", _target_xz, v_info))
		_:
			return false

	if not ok:
		if norm == "ec225":
			_register_ec225_manual_target()
		var fail_msg := "[CỨU HỘ SAR] %s hiện đang bận hoặc do Thủ trưởng tự lái, hãy chọn đơn vị khác!" % unit_label
		sar_announced.emit(fail_msg)
		return false

	# Clear EC-225 manual SAR target in ALL AI dispatch branches (P1-10)
	_clear_ec225_manual_target()
	_dispatched_unit_id = norm
	_dispatched_unit_label = unit_label
	_active_mission["rescue_unit_id"] = norm
	_active_mission["rescue_unit_label"] = unit_label
	_state = SarState.EN_ROUTE
	_stage_detail_vi = "%s đang xuất kích khẩn ra hiện trường SOS!" % unit_label
	if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("play_radar_lock_tone"):
		_audio_mgr.call("play_radar_lock_tone")
	var sar_buff_note := " [Buff Ứng trực SAR: +60s mốc nhanh | +50% thưởng]" if _sar_fast_buff_active else ""
	var disp_msg := "[CỨU HỘ SAR] Đã điều động %s ra tọa độ (%.0f, %.0f) cứu %s.%s" % [
		unit_label,
		_target_xz.x,
		_target_xz.y,
		str(_active_mission.get("name", "ngư dân")),
		sar_buff_note,
	]
	_log_sar_quiet(disp_msg)
	_report_op_maritime_sar(3, 25.0, "%s đang xuất kích ra tọa độ (%.0f, %.0f) cứu %s." % [
		unit_label,
		_target_xz.x,
		_target_xz.y,
		str(_active_mission.get("name", "ngư dân")),
	])
	_sync_map_marker_cache()
	sar_state_changed.emit(get_sar_ui_snapshot())
	return true


func get_step_index() -> int:
	match _state:
		SarState.WAITING_DISPATCH, SarState.EN_ROUTE:
			return 0
		SarState.RESCUING:
			return 1
		SarState.RETURNING:
			return 2
		SarState.AMBULANCE_PICKUP:
			return 3
		SarState.AMBULANCE_TO_HOSPITAL:
			return 4
		_:
			return -1


func get_sar_ui_snapshot() -> Dictionary:
	var wind_kmh := float(_game_state.get("wind_speed_kmh")) if (_game_state != null and is_instance_valid(_game_state)) else 24.0
	var wind_bft := int(_game_state.get("wind_beaufort_level")) if (_game_state != null and is_instance_valid(_game_state)) else 4
	var dist_origin_m := _target_xz.length() if _state != SarState.IDLE else 0.0
	var step_idx := get_step_index()
	return {
		"active": _state != SarState.IDLE,
		"state": _state,
		"state_name": _get_state_name(_state),
		"step_idx": step_idx,
		"step_label": STEP_LABELS_VI[clampi(step_idx, 0, STEP_LABELS_VI.size() - 1)] if step_idx >= 0 else "",
		"stage_detail": _stage_detail_vi,
		"completed_count": _completed_count,
		"mission_seq": int(_active_mission.get("seq", _mission_seq)),
		"name": str(_active_mission.get("name", "")),
		"vessel_name": str(_active_mission.get("vessel_name", "")),
		"province": str(_active_mission.get("province", "")),
		"victim_count": int(_active_mission.get("victim_count", 1)),
		"appearance_seed": int(_active_mission.get("appearance_seed", _active_victim_seed)),
		"incident": str(_active_mission.get("incident", "")),
		"target_xz": _target_xz,
		"target_pos": Vector3(_target_xz.x, 0.5, _target_xz.y),
		"distance_m": dist_origin_m,
		"distance_text": _format_metric_distance(dist_origin_m),
		"wind_kmh": wind_kmh,
		"wind_beaufort": wind_bft,
		"elapsed_sec": _elapsed_sec,
		"remaining_sec": maxf(0.0, _remaining_sec),
		"remaining_text": _format_mmss(maxf(0.0, _remaining_sec)),
		"priority_expired": _priority_expired,
		"rescue_unit_id": _dispatched_unit_id,
		"rescue_unit_label": _dispatched_unit_label,
		"victims_picked_up": _victims_picked_up,
		"can_track_camera": _state != SarState.IDLE,
		"sar_fast_response": _sar_fast_buff_active,
		"fast_bonus_window_sec": FAST_BONUS_WINDOW_SEC + (60.0 if _sar_fast_buff_active else 0.0),
	}


func get_map_marker_info() -> Dictionary:
	_sync_map_marker_cache()
	return _map_marker_cache


func get_active_sar_camera_pose() -> Dictionary:
	if _state == SarState.IDLE:
		_cam_pose_cache["active"] = false
		_cam_pose_cache["target_kind"] = ""
		return _cam_pose_cache

	# Phase 4-5: Seamless handoff to Hospital Ambulance 115!
	if _state == SarState.AMBULANCE_PICKUP or _state == SarState.AMBULANCE_TO_HOSPITAL:
		_resolve_missing_refs()
		if _ambulance != null and is_instance_valid(_ambulance) and _ambulance.has_method("get_chase_camera_pose"):
			var amb_v: Variant = _ambulance.call("get_chase_camera_pose")
			if amb_v is Dictionary and not (amb_v as Dictionary).is_empty():
				var ad := amb_v as Dictionary
				var look_p: Vector3 = ad.get("look_at", HOSPITAL_CANOPY_POS) as Vector3
				var cam_p: Vector3 = ad.get("pos", look_p + Vector3(10.0, 5.2, 10.0)) as Vector3
				var amb_yaw := (_ambulance as Node3D).global_rotation.y if _ambulance is Node3D else 0.0
				var st_lbl := str(_ambulance.call("get_state_label_vi")) if _ambulance.has_method("get_state_label_vi") else _stage_detail_vi
				_cam_pose_cache["active"] = true
				_cam_pose_cache["pos"] = cam_p
				_cam_pose_cache["look_at"] = look_p
				_cam_pose_cache["yaw"] = amb_yaw
				_cam_pose_cache["default_dist"] = 13.5
				_cam_pose_cache["label"] = "%s · %s" % [str(ad.get("label", "Xe Cấp Cứu 115")), st_lbl]
				_cam_pose_cache["stage"] = st_lbl
				_cam_pose_cache["target_kind"] = "ambulance"
				return _cam_pose_cache
		# Fallback focus on Hospital Canopy if HospitalAmbulance is not yet mounted
		_cam_pose_cache["active"] = true
		_cam_pose_cache["pos"] = HOSPITAL_CANOPY_POS + Vector3(11.0, 5.5, 11.0)
		_cam_pose_cache["look_at"] = HOSPITAL_CANOPY_POS + Vector3(0.0, 1.5, 0.0)
		_cam_pose_cache["yaw"] = 0.0
		_cam_pose_cache["default_dist"] = 14.0
		_cam_pose_cache["label"] = "Bệnh Viện Quân Dân Y · Tiếp Nhận Cấp Cứu 115"
		_cam_pose_cache["stage"] = _stage_detail_vi
		_cam_pose_cache["target_kind"] = "ambulance"
		return _cam_pose_cache

	# Phase 1-3: Track active SAR aircraft / Coast Guard vessel / deployed RHIB
	var unit_node := _get_dispatched_unit_node()
	if unit_node != null and is_instance_valid(unit_node) and unit_node.has_method("get_sar_observer_camera_pose"):
		var pose_v: Variant = unit_node.call("get_sar_observer_camera_pose")
		if pose_v is Dictionary and not (pose_v as Dictionary).is_empty():
			var pd := pose_v as Dictionary
			var look_u: Vector3 = pd.get("look_at", (unit_node as Node3D).global_position if unit_node is Node3D else Vector3.ZERO) as Vector3
			var cam_u: Vector3 = pd.get("pos", look_u + Vector3(16.0, 7.0, 16.0)) as Vector3
			var def_d := clampf(cam_u.distance_to(look_u), 13.0, 62.0)
			var u_yaw := _extract_node_yaw(unit_node)
			var u_lbl := str(pd.get("label", ""))
			if u_lbl.is_empty():
				u_lbl = "%s · %s" % [_dispatched_unit_label, _stage_detail_vi]
			_cam_pose_cache["active"] = true
			_cam_pose_cache["pos"] = cam_u
			_cam_pose_cache["look_at"] = look_u
			_cam_pose_cache["yaw"] = u_yaw
			_cam_pose_cache["default_dist"] = def_d
			_cam_pose_cache["label"] = u_lbl
			_cam_pose_cache["stage"] = str(pd.get("stage", _stage_detail_vi))
			_cam_pose_cache["target_kind"] = _dispatched_unit_id
			return _cam_pose_cache

	# Waiting dispatch: orbit the floating victim cluster & orange SOS smoke flare
	var wave_y := _sample_wave_y(_target_xz.x, _target_xz.y)
	var v_pivot := Vector3(_target_xz.x, wave_y + 1.4, _target_xz.y)
	_cam_pose_cache["active"] = true
	_cam_pose_cache["pos"] = v_pivot + Vector3(14.0, 6.5, 14.0)
	_cam_pose_cache["look_at"] = v_pivot
	_cam_pose_cache["yaw"] = 0.0
	_cam_pose_cache["default_dist"] = 18.0
	_cam_pose_cache["label"] = "Hiện trường SOS · %s (%s)" % [str(_active_mission.get("name", "Ngư dân")), str(_active_mission.get("vessel_name", ""))]
	_cam_pose_cache["stage"] = _stage_detail_vi
	_cam_pose_cache["target_kind"] = "victims"
	return _cam_pose_cache


# ==============================================================================
# ZERO-ALLOCATION SIMULATION LOOP
# ==============================================================================
func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var dt := minf(delta, 0.05)

	# Update 3D floating victim cluster smoothly every frame when active & visible
	if _victim_cluster != null and is_instance_valid(_victim_cluster) and _victim_cluster.visible:
		_victim_cluster.update_wave_and_wind(dt, _ocean_phys, _game_state)

	var paused_or_cin := _is_simulation_paused()
	if paused_or_cin:
		return

	if _state == SarState.IDLE:
		_tick_auto_spawn(dt)
		return

	# Active SAR Mission countdown & fallback transfer
	_elapsed_sec += dt
	_remaining_sec = maxf(0.0, _effective_priority_timeout_sec() - _elapsed_sec)

	if _ambulance_fallback_timer > 0.0:
		_ambulance_fallback_timer -= dt
		if _ambulance_fallback_timer <= 0.0:
			_ambulance_fallback_timer = -1.0
			_complete_sar_mission(_active_mission.duplicate(true))
			return

	if _remaining_sec <= 0.0 and not _priority_expired:
		_priority_expired = true
		if _state == SarState.WAITING_DISPATCH or _state == SarState.EN_ROUTE or _state == SarState.RESCUING:
			_handle_timeout_backup_rescue()
			return

	# Lightweight 2 Hz polling for lazy refs & manual Coast Guard ship rescue detection
	_poll_accum += dt
	if _poll_accum >= 0.5:
		_poll_accum = 0.0
		_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
		_ref_poll_counter += 1
		if _ref_poll_counter >= 4:
			_ref_poll_counter = 0
			_resolve_missing_refs()
			_connect_unit_signals()
		_poll_manual_surface_rescue()
		_sync_map_marker_cache()


func _tick_auto_spawn(dt: float) -> void:
	# v15.0.0: Natural SAR pacing is handed over to PhysicalOperationsDirector (1 op / 1-2 in-game days via Op #3)
	if _phys_ops != null and is_instance_valid(_phys_ops):
		return
	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po != null:
		_phys_ops = po
		return
	# Respect storm stage and avoid competing bursts
	if _life_events != null and is_instance_valid(_life_events):
		var st := int(_life_events.get("storm_stage"))
		if st in [1, 2, 3]:
			return
	_auto_spawn_timer -= dt
	if _auto_spawn_timer > 0.0:
		return
	# Avoid overlapping with active patrol surge or major-event cooldown
	if _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("can_trigger_major_event"):
		if not bool(_game_state.call("can_trigger_major_event", 90.0)):
			_auto_spawn_timer = 35.0
			return
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr) and _patrol_mgr.has_method("get_active_missions"):
		var pm_v: Variant = _patrol_mgr.call("get_active_missions")
		if pm_v is Array and (pm_v as Array).size() >= 2:
			_auto_spawn_timer = 45.0
			return
	var res := _spawn_sar_mission(false)
	if bool(res.get("ok", false)) and _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("mark_major_event_triggered"):
		_game_state.call("mark_major_event_triggered")


func _spawn_sar_mission(is_manual: bool) -> Dictionary:
	_resolve_missing_refs()
	_connect_unit_signals()
	_mission_seq += 1
	var scen_idx := (_scenario_cursor + _rng.randi_range(0, 2)) % SAR_SCENARIOS.size() if not is_manual else (_scenario_cursor % SAR_SCENARIOS.size())
	_scenario_cursor = (scen_idx + 1) % SAR_SCENARIOS.size()
	var sc: Dictionary = SAR_SCENARIOS[scen_idx]

	_target_xz = sample_open_ocean_sar_xz()
	_state = SarState.WAITING_DISPATCH
	_dispatched_unit_id = ""
	_dispatched_unit_label = ""
	_manual_rescue_unit_id = ""
	_manual_rescue_via_rhib = false
	_handoff_started = false
	_victims_picked_up = false
	_elapsed_sec = 0.0
	_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
	_remaining_sec = _effective_priority_timeout_sec()
	_priority_expired = false
	_ambulance_fallback_timer = -1.0
	_stage_detail_vi = "Đang chờ Thủ trưởng chọn lực lượng cứu hộ hoặc tự lái ra ứng cứu!"

	var day_n: int = int(_game_state.get("day_count")) if (_game_state != null and is_instance_valid(_game_state)) else 1
	var scen_hash: int = absi(str(sc["id"]).hash())
	var victim_seed: int = ((_mission_seq * 7919 + day_n * 104729 + scen_hash) & 0x7FFFFFFF)
	if victim_seed == 0:
		victim_seed = 14001 + _mission_seq
	_active_victim_seed = victim_seed

	_active_mission = {
		"seq": _mission_seq,
		"scenario_id": str(sc["id"]),
		"name": str(sc["name"]),
		"vessel_name": str(sc["vessel_name"]),
		"province": str(sc["province"]),
		"victim_count": int(sc["victim_count"]),
		"appearance_seed": victim_seed,
		"incident": str(sc["incident"]),
		"target_xz": _target_xz,
		"rescue_unit_id": "",
		"rescue_unit_label": "",
	}

	_propagate_victim_appearance_seed(victim_seed)
	_spawn_victim_cluster(int(sc["victim_count"]), victim_seed)
	_register_ec225_manual_target()
	_sync_map_marker_cache()

	if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("play_radar_lock_tone"):
		_audio_mgr.call("play_radar_lock_tone")

	var dist_txt := _format_metric_distance(_target_xz.length())
	var msg := "[SOS CỨU HỘ BIỂN #%d] %s (%s - %s) gặp nạn cách Trường Sa %s! Mở Tablet -> Tab 4 (Sự Kiện) để điều lực lượng cứu hộ ngay!" % [
		_mission_seq,
		str(sc["name"]),
		str(sc["vessel_name"]),
		str(sc["province"]),
		dist_txt,
	]
	_log_sar_quiet(msg)
	_report_op_maritime_sar(2, 10.0, "Phát hiện tín hiệu SOS: %s (%s) cách Trường Sa %s." % [str(sc["name"]), str(sc["vessel_name"]), dist_txt])
	sar_announced.emit(msg)
	sar_state_changed.emit(get_sar_ui_snapshot())
	return {
		"ok": true,
		"message": msg,
		"mission": get_sar_ui_snapshot(),
	}


func _spawn_victim_cluster(victim_count: int, victim_seed: int = 14001) -> void:
	_destroy_victim_cluster()
	_victim_cluster = SarVictimCluster.new()
	_victim_cluster.setup_cluster(victim_count, _ocean_phys, _game_state, victim_seed)
	var wy := _sample_wave_y(_target_xz.x, _target_xz.y)
	_victim_cluster.position = Vector3(_target_xz.x, wy, _target_xz.y)
	add_child(_victim_cluster)
	_victim_cluster.update_wave_and_wind(0.0, _ocean_phys, _game_state)


func _propagate_victim_appearance_seed(victim_seed: int) -> void:
	if _ec225 != null and is_instance_valid(_ec225) and _ec225.has_method("set_sar_victim_appearance_seed"):
		_ec225.call("set_sar_victim_appearance_seed", victim_seed)
	if _vn8618 != null and is_instance_valid(_vn8618) and _vn8618.has_method("set_sar_victim_appearance_seed"):
		_vn8618.call("set_sar_victim_appearance_seed", victim_seed)
	if _ambulance != null and is_instance_valid(_ambulance) and _ambulance.has_method("set_victim_appearance_seed"):
		_ambulance.call("set_victim_appearance_seed", victim_seed)
	var csb_heli: Node = null
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_sar_heli"):
		var h_v: Variant = _csb8002.call("get_sar_heli")
		if h_v is Node and is_instance_valid(h_v as Node):
			csb_heli = h_v as Node
	if csb_heli == null and is_inside_tree():
		var tree := get_tree()
		if tree != null:
			csb_heli = tree.get_first_node_in_group("csb_sar_heli")
	if csb_heli != null and is_instance_valid(csb_heli) and csb_heli.has_method("set_victim_appearance_seed"):
		csb_heli.call("set_victim_appearance_seed", victim_seed)


func _destroy_victim_cluster() -> void:
	if _victim_cluster != null and is_instance_valid(_victim_cluster):
		_victim_cluster.queue_free()
	_victim_cluster = null


# ==============================================================================
# RESCUE LIFECYCLE CALLBACKS & AMBULANCE 115 HANDOFF
# ==============================================================================
func _on_victim_picked_up_at_sea() -> void:
	_handle_victim_picked_up_at_sea(true)


func _handle_victim_picked_up_at_sea(emit_milestone_toast: bool) -> void:
	if _state == SarState.IDLE or _victims_picked_up:
		return
	_victims_picked_up = true
	if _manual_rescue_unit_id != "ec225":
		_clear_ec225_manual_target()
	if _victim_cluster != null and is_instance_valid(_victim_cluster):
		_victim_cluster.set_victims_rescued_hidden(true)
	var u_lbl := _dispatched_unit_label if not _dispatched_unit_label.is_empty() else "Lực lượng SAR"
	var v_name := str(_active_mission.get("name", "ngư dân"))
	if _state == SarState.WAITING_DISPATCH or _state == SarState.EN_ROUTE:
		_state = SarState.RESCUING
		_stage_detail_vi = "%s đã tiếp cận nạn nhân, đang kéo cáp / đưa lên tàu an toàn!" % u_lbl
	var hoist_msg := "[CỨU HỘ SAR] %s đã cẩu/vớt an toàn %s khỏi mặt biển, đang khẩn trương đưa về đảo!" % [u_lbl, v_name]
	_log_sar_quiet(hoist_msg)
	_report_op_maritime_sar(3, 55.0, "%s đã cẩu/vớt an toàn %s lên phương tiện cứu hộ." % [u_lbl, v_name])
	if emit_milestone_toast:
		sar_announced.emit(hoist_msg)
	_sync_map_marker_cache()
	sar_state_changed.emit(get_sar_ui_snapshot())


func _on_manual_ec225_victim_attached() -> void:
	if _state == SarState.IDLE:
		return
	if _dispatched_unit_id.is_empty():
		_dispatched_unit_id = "ec225"
		_dispatched_unit_label = "Trực thăng SAR EC-225 (Thủ trưởng lái)"
		_manual_rescue_unit_id = "ec225"
		_active_mission["rescue_unit_id"] = "ec225"
		_active_mission["rescue_unit_label"] = _dispatched_unit_label
	_on_victim_picked_up_at_sea()


func _on_manual_ec225_victim_delivered() -> void:
	if _state == SarState.IDLE or _handoff_started:
		return
	_begin_ambulance_handoff("ec225", _active_mission.duplicate(true))


func _on_unit_sar_state_changed(unit_id: String, stage: String, detail: String) -> void:
	if _state == SarState.IDLE:
		return
	var uid := unit_id.strip_edges().to_lower()
	# Accept updates from dispatched unit or manual EC-225
	if not _dispatched_unit_id.is_empty() and uid != _dispatched_unit_id:
		return
	if _dispatched_unit_id.is_empty() and uid == "ec225" and (stage == "hoisting" or stage == "securing" or stage == "victim_onboard"):
		_dispatched_unit_id = "ec225"
		_dispatched_unit_label = "Trực thăng SAR EC-225 (Thủ trưởng lái)"
		_manual_rescue_unit_id = "ec225"
		_active_mission["rescue_unit_id"] = "ec225"
		_active_mission["rescue_unit_label"] = _dispatched_unit_label

	if not detail.is_empty():
		_stage_detail_vi = detail

	match stage:
		"spool_up", "takeoff", "outbound", "transit", "aligning":
			if _state < SarState.EN_ROUTE:
				_state = SarState.EN_ROUTE
				_log_sar_quiet("[CỨU HỘ SAR] %s" % _stage_detail_vi)
		"hoisting", "rhib_launch", "securing", "victim_picked_up":
			if _state < SarState.RESCUING:
				_state = SarState.RESCUING
				_log_sar_quiet("[CỨU HỘ SAR] %s" % _stage_detail_vi)
				_report_op_maritime_sar(3, 42.0, _stage_detail_vi)
			if stage == "securing" or stage == "victim_picked_up":
				_on_victim_picked_up_at_sea()
		"victim_onboard", "returning", "returning_port":
			_on_victim_picked_up_at_sea()
			if _state < SarState.RETURNING:
				_state = SarState.RETURNING
				_log_sar_quiet("[CỨU HỘ SAR] %s" % _stage_detail_vi)
				_report_op_maritime_sar(3, 68.0, _stage_detail_vi)
		"aborted":
			if not _victims_picked_up and _state in [SarState.EN_ROUTE, SarState.RESCUING]:
				_dispatched_unit_id = ""
				_dispatched_unit_label = ""
				_state = SarState.WAITING_DISPATCH
				_stage_detail_vi = "Đơn vị trước đã hủy lệnh - Thủ trưởng hãy cử lực lượng khác!"
				_log_sar_quiet("[CỨU HỘ SAR] %s" % _stage_detail_vi)
				_register_ec225_manual_target()

	_sync_map_marker_cache()
	sar_state_changed.emit(get_sar_ui_snapshot())


func _on_heli_victim_landed(unit_id: String, _pickup_pos: Vector3, victim_info: Dictionary) -> void:
	if _state == SarState.IDLE or _handoff_started:
		return
	var uid := unit_id.strip_edges().to_lower()
	if not _dispatched_unit_id.is_empty() and uid != _dispatched_unit_id:
		return
	_begin_ambulance_handoff(uid, victim_info)


func _on_ship_victim_docked(vessel_id: String, _pier_pickup_pos: Vector3, victim_info: Dictionary) -> void:
	if _state == SarState.IDLE or _handoff_started:
		return
	var uid := vessel_id.strip_edges().to_lower()
	if not _dispatched_unit_id.is_empty() and uid != _dispatched_unit_id:
		return
	_begin_ambulance_handoff(uid, victim_info)


func _poll_manual_surface_rescue() -> void:
	if _state == SarState.IDLE or _handoff_started:
		return
	# Case 1: Player manually driving CSB 8002 / CSB 8005 / RHIB approaches victim at sea
	if not _victims_picked_up and _state == SarState.WAITING_DISPATCH:
		var pickup_unit := ""
		var pickup_lbl := ""
		var via_rhib := false
		if _is_player_controlling_node(_rhib8002) and _get_unit_xz(_rhib8002, Vector2.INF).distance_to(_target_xz) <= 28.0:
			pickup_unit = "csb8002"
			pickup_lbl = "Xuồng CSB 8002-01 (Thủ trưởng lái)"
			via_rhib = true
		elif _is_player_controlling_node(_csb8002) and _get_unit_xz(_csb8002, Vector2.INF).distance_to(_target_xz) <= 52.0:
			pickup_unit = "csb8002"
			pickup_lbl = "Tàu CSB 8002 (Thủ trưởng lái)"
		elif _is_player_controlling_node(_rhib8005) and _get_unit_xz(_rhib8005, Vector2.INF).distance_to(_target_xz) <= 28.0:
			pickup_unit = "csb8005"
			pickup_lbl = "Xuồng CSB 8005-01 (Thủ trưởng lái)"
			via_rhib = true
		elif _is_player_controlling_node(_csb8005) and _get_unit_xz(_csb8005, Vector2.INF).distance_to(_target_xz) <= 52.0:
			pickup_unit = "csb8005"
			pickup_lbl = "Tàu CSB 8005 (Thủ trưởng lái)"

		if not pickup_unit.is_empty():
			_dispatched_unit_id = pickup_unit
			_dispatched_unit_label = pickup_lbl
			_manual_rescue_unit_id = pickup_unit
			_manual_rescue_via_rhib = via_rhib
			_active_mission["rescue_unit_id"] = pickup_unit
			_active_mission["rescue_unit_label"] = pickup_lbl
			_clear_ec225_manual_target()
			_handle_victim_picked_up_at_sea(false)
			_state = SarState.RETURNING
			_stage_detail_vi = "%s đã vớt an toàn ngư dân, đang khẩn trương đưa về Cầu cảng 3!" % pickup_lbl
			_sync_map_marker_cache()
			sar_state_changed.emit(get_sar_ui_snapshot())
			var pier_name := "Cầu cảng 3 Đông" if pickup_unit == "csb8002" else "Cầu cảng 3 Tây"
			sar_announced.emit("[CỨU HỘ SAR] %s đã vớt an toàn %s! Đưa tàu về %s để bàn giao Xe Cấp Cứu 115." % [
				pickup_lbl,
				str(_active_mission.get("name", "ngư dân")),
				pier_name,
			])
			return

	# Case 2: Player manually driving rescued victims back to Pier 3 on RHIB or mother ship (CSB 8002 / CSB 8005)
	if _victims_picked_up and _state == SarState.RETURNING and (_manual_rescue_unit_id == "csb8002" or _manual_rescue_unit_id == "csb8005"):
		var ship_node := _csb8002 if _manual_rescue_unit_id == "csb8002" else _csb8005
		var rhib_node := _rhib8002 if _manual_rescue_unit_id == "csb8002" else _rhib8005
		var pier_xz := Vector2(CSB8002_PICKUP_POS.x, CSB8002_PICKUP_POS.z) if _manual_rescue_unit_id == "csb8002" else Vector2(CSB8005_PICKUP_POS.x, CSB8005_PICKUP_POS.z)
		if _manual_rescue_via_rhib:
			var rhib_deployed := (
				rhib_node != null
				and is_instance_valid(rhib_node)
				and rhib_node.has_method("is_deployed")
				and bool(rhib_node.call("is_deployed"))
			)
			if not rhib_deployed or _is_player_controlling_node(ship_node):
				# Victims transferred aboard mother ship after RHIB recovery / ship boarding
				_manual_rescue_via_rhib = false
			else:
				var rhib_xz := _get_unit_xz(rhib_node, Vector2.INF)
				if rhib_xz.distance_to(pier_xz) <= 42.0:
					_begin_ambulance_handoff(_manual_rescue_unit_id, _active_mission.duplicate(true))
				return
		if ship_node != null and is_instance_valid(ship_node):
			var ship_xz := _get_unit_xz(ship_node, Vector2.INF)
			var is_moored := (
				(ship_node.has_method("is_moored") and bool(ship_node.call("is_moored")))
				or bool(ship_node.get("_is_moored_at_berth"))
			)
			if is_moored or ship_xz.distance_to(pier_xz) <= 62.0:
				_begin_ambulance_handoff(_manual_rescue_unit_id, _active_mission.duplicate(true))


func _begin_ambulance_handoff(unit_id: String, incoming_info: Dictionary) -> void:
	if _handoff_started or _state == SarState.IDLE:
		return
	_handoff_started = true
	_victims_picked_up = true
	_clear_ec225_manual_target()
	if _victim_cluster != null and is_instance_valid(_victim_cluster):
		_victim_cluster.set_victims_rescued_hidden(true)

	var pickup_kind := "ec225_pad"
	var pickup_label := "Sân bay Trường Sa · Sân đỗ H EC-225"
	var default_unit_label := "Trực thăng SAR EC-225"
	match unit_id:
		"vn8618":
			pickup_kind = "vn8618_pad"
			pickup_label = "Sân bay Trường Sa · Sân đỗ VN-8618"
			default_unit_label = "Trực thăng Hải quân VN-8618"
		"csb8002":
			pickup_kind = "pier3_csb8002"
			pickup_label = "Cầu cảng 3 Đông · CSB 8002"
			default_unit_label = "Tàu CSB 8002"
		"csb8005":
			pickup_kind = "pier3_csb8005"
			pickup_label = "Cầu cảng 3 Tây · CSB 8005"
			default_unit_label = "Tàu CSB 8005 · OPV 1800"

	if _dispatched_unit_id.is_empty():
		_dispatched_unit_id = unit_id
	if _dispatched_unit_label.is_empty():
		_dispatched_unit_label = default_unit_label

	var merged_info := _active_mission.duplicate(true)
	for k: Variant in incoming_info.keys():
		if str(k) != "on_picked_up":
			merged_info[k] = incoming_info[k]
	merged_info["rescue_unit_id"] = _dispatched_unit_id
	merged_info["rescue_unit_label"] = _dispatched_unit_label
	merged_info["pickup_kind"] = pickup_kind
	merged_info["pickup_label"] = pickup_label
	var v_seed: int = int(merged_info.get("appearance_seed", _active_victim_seed))
	if v_seed == 0:
		v_seed = _active_victim_seed
	merged_info["appearance_seed"] = v_seed

	_state = SarState.AMBULANCE_PICKUP
	_stage_detail_vi = "Xe Cấp Cứu 115 xuất kích tới %s tiếp nhận ngư dân!" % pickup_label

	_resolve_missing_refs()
	_connect_ambulance_signals()
	var dispatched_amb := false
	if _ambulance != null and is_instance_valid(_ambulance):
		if _ambulance.has_method("set_victim_appearance_seed"):
			_ambulance.call("set_victim_appearance_seed", v_seed)
		if _ambulance.has_method("dispatch_pickup"):
			dispatched_amb = bool(_ambulance.call("dispatch_pickup", pickup_kind, pickup_label, merged_info))

	if dispatched_amb:
		var amb_note := "[CẤP CỨU 115] Xe Cấp Cứu 115 xuất kích ra %s đón %s về Bệnh Viện Quân Dân Y." % [
			pickup_label,
			str(merged_info.get("name", "ngư dân")),
		]
		_log_sar_quiet(amb_note)
		_report_op_maritime_sar(3, 78.0, "Xe Cấp Cứu 115 đang ra %s tiếp nhận %s." % [pickup_label, str(merged_info.get("name", "ngư dân"))])
	else:
		# Clean fallback if HospitalAmbulance is absent or temporarily busy
		_ambulance_fallback_timer = AMBULANCE_FALLBACK_SEC
		_stage_detail_vi = "Tổ Quân Y 115 đang tiếp nhận & chuyển %s về Bệnh Viện Quân Dân Y!" % str(merged_info.get("name", "ngư dân"))
		_log_sar_quiet("[CẤP CỨU 115] Tổ Quân Y cơ động tiếp nhận %s tại %s đưa về Bệnh Viện Quân Dân Y." % [
			str(merged_info.get("name", "ngư dân")),
			pickup_label,
		])
		_report_op_maritime_sar(3, 82.0, _stage_detail_vi)

	_sync_map_marker_cache()
	sar_state_changed.emit(get_sar_ui_snapshot())


func _on_ambulance_status_changed(_state_name: String, message: String) -> void:
	if _state != SarState.AMBULANCE_PICKUP and _state != SarState.AMBULANCE_TO_HOSPITAL:
		return
	if not message.is_empty():
		_stage_detail_vi = message
	sar_state_changed.emit(get_sar_ui_snapshot())


func _on_ambulance_patient_picked_up(_pickup_kind: String, _victim_info: Dictionary) -> void:
	if _state != SarState.AMBULANCE_PICKUP and _state != SarState.AMBULANCE_TO_HOSPITAL:
		return
	_state = SarState.AMBULANCE_TO_HOSPITAL
	_stage_detail_vi = "Xe Cấp Cứu 115 đã đưa nạn nhân lên xe, chạy ưu tiên về Bệnh Viện Quân Dân Y!"
	_log_sar_quiet("[CẤP CỨU 115] %s" % _stage_detail_vi)
	_report_op_maritime_sar(3, 90.0, "Xe Cấp Cứu 115 đang chở %s về Bệnh Viện Quân Dân Y." % str(_active_mission.get("name", "ngư dân")))
	_sync_map_marker_cache()
	sar_state_changed.emit(get_sar_ui_snapshot())


func _on_ambulance_patient_admitted(victim_info: Dictionary) -> void:
	if _state == SarState.IDLE:
		return
	_ambulance_fallback_timer = -1.0
	_complete_sar_mission(victim_info)


func _complete_sar_mission(victim_info: Dictionary) -> void:
	if _state == SarState.IDLE:
		return
	var merged := _active_mission.duplicate(true)
	for k: Variant in victim_info.keys():
		if str(k) != "on_picked_up":
			merged[k] = victim_info[k]
	if not merged.has("appearance_seed") or int(merged.get("appearance_seed", 0)) == 0:
		merged["appearance_seed"] = _active_victim_seed
	var unit_lbl := str(merged.get("rescue_unit_label", _dispatched_unit_label))
	if unit_lbl.is_empty():
		unit_lbl = "Lực lượng SAR Trường Sa"

	var has_sar_buff: bool = _sar_fast_buff_active or _has_meeting_buff("sar_fast_response")
	var fast_window_sec: float = FAST_BONUS_WINDOW_SEC + (60.0 if has_sar_buff else 0.0)
	var prio_window_sec: float = PRIORITY_TIMEOUT_SEC + (60.0 if has_sar_buff else 0.0)
	var p_bonus := 0.0
	var m_bonus := 0.0
	var tier_vi := "Hoàn thành ngoài mốc ưu tiên"
	if _elapsed_sec <= fast_window_sec:
		p_bonus = 25.0
		m_bonus = 15.0
		tier_vi = "XUẤT SẮC (< 6 phút · Buff SAR)" if has_sar_buff else "XUẤT SẮC (< 5 phút)"
	elif _elapsed_sec <= prio_window_sec:
		p_bonus = 15.0
		m_bonus = 10.0
		tier_vi = "HOÀN THÀNH (< 11 phút · Buff SAR)" if has_sar_buff else "HOÀN THÀNH (< 10 phút)"
	if has_sar_buff:
		p_bonus = snappedf(p_bonus * 1.5, 0.5)
		m_bonus = snappedf(m_bonus * 1.5, 0.5)

	if _game_state != null and is_instance_valid(_game_state):
		if p_bonus > 0.0 and _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", p_bonus)
		if m_bonus > 0.0 and _game_state.has_method("add_morale"):
			_game_state.call("add_morale", m_bonus)
		if _game_state.get("gps_active") and str(_game_state.get("gps_label")).begins_with("SOS"):
			if _game_state.has_method("clear_gps_pin"):
				_game_state.call("clear_gps_pin")

	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_method("set_active_sar_patient"):
			_life_events.call("set_active_sar_patient", merged, unit_lbl, TREATMENT_DURATION_SEC)
		if _life_events.has_method("unlock_diary"):
			_life_events.call("unlock_diary", "d38")

	_completed_count += 1
	var result := {
		"ok": true,
		"timed_out": false,
		"name": str(merged.get("name", "Ngư dân")),
		"vessel_name": str(merged.get("vessel_name", "")),
		"province": str(merged.get("province", "")),
		"rescue_unit_id": str(merged.get("rescue_unit_id", _dispatched_unit_id)),
		"rescue_unit_label": unit_lbl,
		"elapsed_sec": _elapsed_sec,
		"prestige_delta": p_bonus,
		"morale_delta": m_bonus,
		"tier": tier_vi,
		"completed_count": _completed_count,
		"sar_fast_response": has_sar_buff,
	}

	var p_fmt := ("%.1f" % p_bonus) if absf(p_bonus - roundf(p_bonus)) > 0.05 else ("%.0f" % p_bonus)
	var m_fmt := ("%.1f" % m_bonus) if absf(m_bonus - roundf(m_bonus)) > 0.05 else ("%.0f" % m_bonus)
	var sar_buff_done := " · Buff Ứng trực SAR +50%" if has_sar_buff else ""
	var bonus_txt := (" (+%s Uy tín, +%s Tình Quân Dân%s)" % [p_fmt, m_fmt, sar_buff_done]) if (p_bonus > 0.0 or m_bonus > 0.0) else ""
	var done_msg := "[CỨU HỘ SAR THÀNH CÔNG · %s] %s đã nhập Bệnh Viện Quân Dân Y Trường Sa an toàn nhờ %s & Xe Cấp Cứu 115%s! Ghé Bệnh Viện thăm hỏi ngư dân." % [
		tier_vi,
		str(merged.get("name", "Ngư dân")),
		unit_lbl,
		bonus_txt,
	]

	_clear_ec225_manual_target()
	_destroy_victim_cluster()
	_state = SarState.IDLE
	_active_mission.clear()
	_dispatched_unit_id = ""
	_dispatched_unit_label = ""
	_manual_rescue_unit_id = ""
	_manual_rescue_via_rhib = false
	_stage_detail_vi = ""
	_handoff_started = false
	_victims_picked_up = false
	_elapsed_sec = 0.0
	_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
	_remaining_sec = _effective_priority_timeout_sec()
	_priority_expired = false
	_ambulance_fallback_timer = -1.0
	_auto_spawn_timer = _compute_next_spawn_delay_sec()
	_sync_map_marker_cache()

	_log_sar_quiet(done_msg)
	sar_announced.emit(done_msg)
	sar_mission_completed.emit(result)
	sar_state_changed.emit(get_sar_ui_snapshot())
	_report_op_maritime_sar(4, 100.0, "%s đã nhập Giường 1 Bệnh Viện Quân Dân Y an toàn nhờ %s và Xe Cấp Cứu 115." % [
		str(merged.get("name", "Ngư dân")),
		unit_lbl,
	])


func _handle_timeout_backup_rescue() -> void:
	var v_name := str(_active_mission.get("name", "Ngư dân"))
	var ship_name := str(_active_mission.get("vessel_name", ""))
	_abort_dispatched_unit_if_any()
	_clear_ec225_manual_target()
	_destroy_victim_cluster()
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.get("gps_active") and str(_game_state.get("gps_label")).begins_with("SOS"):
			if _game_state.has_method("clear_gps_pin"):
				_game_state.call("clear_gps_pin")

	var res := {
		"ok": false,
		"timed_out": true,
		"name": v_name,
		"vessel_name": ship_name,
		"prestige_delta": 0.0,
		"morale_delta": 0.0,
		"completed_count": _completed_count,
	}
	_state = SarState.IDLE
	_active_mission.clear()
	_dispatched_unit_id = ""
	_dispatched_unit_label = ""
	_manual_rescue_unit_id = ""
	_manual_rescue_via_rhib = false
	_stage_detail_vi = ""
	_handoff_started = false
	_victims_picked_up = false
	_elapsed_sec = 0.0
	_sar_fast_buff_active = _has_meeting_buff("sar_fast_response")
	_remaining_sec = _effective_priority_timeout_sec()
	_priority_expired = false
	_ambulance_fallback_timer = -1.0
	_auto_spawn_timer = _compute_next_spawn_delay_sec()
	_sync_map_marker_cache()

	var timeout_msg := "[CỨU HỘ SAR] Quá mốc ưu tiên 10 phút - Lực lượng ứng cứu dự phòng Vùng 4 đã tiếp quản và đưa %s (%s) an toàn về bờ (mất thưởng ưu tiên)." % [v_name, ship_name]
	_log_sar_quiet(timeout_msg)
	sar_announced.emit(timeout_msg)
	sar_mission_completed.emit(res)
	sar_state_changed.emit(get_sar_ui_snapshot())
	_report_op_maritime_sar(4, 100.0, "Lực lượng dự phòng Vùng 4 đã đưa %s về bờ an toàn." % v_name)


# ==============================================================================
# INTERNAL HELPERS & SIGNAL WIRING
# ==============================================================================
func _compute_next_spawn_delay_sec() -> float:
	var mode := "balanced"
	var bft := 4
	if _game_state != null and is_instance_valid(_game_state):
		mode = str(_game_state.get("event_pacing_mode")).strip_edges().to_lower()
		bft = int(_game_state.get("wind_beaufort_level"))
	var min_s := 360.0
	var max_s := 600.0
	match mode:
		"relaxed":
			min_s = 540.0
			max_s = 840.0
		"intense":
			min_s = 240.0
			max_s = 420.0
		_:
			min_s = 360.0
			max_s = 600.0
	var delay := _rng.randf_range(min_s, max_s)
	if bft >= 6:
		delay *= 0.8
	return delay


func _is_simulation_paused() -> bool:
	if _game_state == null or not is_instance_valid(_game_state):
		return false
	return (
		bool(_game_state.get("title_screen_open"))
		or bool(_game_state.get("cinematic_playing"))
		or bool(_game_state.get("time_paused"))
	)


func _register_ec225_manual_target() -> void:
	if _ec225 == null or not is_instance_valid(_ec225):
		return
	if _ec225.has_method("set_manual_sar_target"):
		_ec225.call(
			"set_manual_sar_target",
			true,
			_target_xz,
			_build_victim_payload("ec225"),
			Callable(self, "_on_manual_ec225_victim_attached"),
			Callable(self, "_on_manual_ec225_victim_delivered")
		)


func _clear_ec225_manual_target() -> void:
	if _ec225 != null and is_instance_valid(_ec225) and _ec225.has_method("set_manual_sar_target"):
		_ec225.call("set_manual_sar_target", false, Vector2.ZERO)


func _abort_dispatched_unit_if_any() -> void:
	var node := _get_dispatched_unit_node()
	if node != null and is_instance_valid(node) and node.has_method("abort_maritime_sar"):
		node.call("abort_maritime_sar")


func _get_dispatched_unit_node() -> Node:
	match _dispatched_unit_id:
		"ec225":
			return _ec225
		"vn8618":
			return _vn8618
		"csb8002":
			return _csb8002
		"csb8005":
			return _csb8005
		_:
			return null


func _build_victim_payload(unit_id: String) -> Dictionary:
	var u_lbl := "Trực thăng SAR EC-225"
	match unit_id:
		"vn8618":
			u_lbl = "Trực thăng Hải quân VN-8618"
		"csb8002":
			u_lbl = "Tàu CSB 8002"
		"csb8005":
			u_lbl = "Tàu CSB 8005 · OPV 1800"
	return {
		"seq": int(_active_mission.get("seq", _mission_seq)),
		"name": str(_active_mission.get("name", "Ngư dân gặp nạn")),
		"vessel_name": str(_active_mission.get("vessel_name", "Tàu cá Trường Sa")),
		"province": str(_active_mission.get("province", "Khánh Hòa")),
		"victim_count": int(_active_mission.get("victim_count", 1)),
		"appearance_seed": int(_active_mission.get("appearance_seed", _active_victim_seed)),
		"incident": str(_active_mission.get("incident", "")),
		"rescue_unit_id": unit_id,
		"rescue_unit_label": u_lbl,
	}


func _check_ec225_ready() -> Dictionary:
	if _ec225 == null or not is_instance_valid(_ec225):
		return {"ready": false, "reason": "Chưa có EC-225"}
	if _is_player_controlling_node(_ec225):
		return {"ready": false, "reason": "Thủ trưởng đang tự lái"}
	if _ec225.has_method("is_busy_with_sar") and bool(_ec225.call("is_busy_with_sar")):
		return {"ready": false, "reason": "Đang bay SAR"}
	var fm: Variant = _ec225.get("_flight_mode")
	if fm != null and int(fm) != 0:
		return {"ready": false, "reason": "Đang làm nhiệm vụ bay"}
	return {"ready": true, "reason": "Sẵn sàng cất cánh"}


func _check_vn8618_ready() -> Dictionary:
	if _vn8618 == null or not is_instance_valid(_vn8618):
		return {"ready": false, "reason": "Chưa có VN-8618"}
	if _vn8618.has_method("is_busy_with_sar") and bool(_vn8618.call("is_busy_with_sar")):
		return {"ready": false, "reason": "Đang bay SAR"}
	var ph := str(_vn8618.call("get_phase")) if _vn8618.has_method("get_phase") else "parked_island"
	if ph == "spool_up":
		var agl := 0.0
		if _vn8618.has_method("_get_current_agl"):
			agl = float(_vn8618.call("_get_current_agl"))
		elif _vn8618 is Node3D:
			agl = maxf(0.0, (_vn8618 as Node3D).global_position.y - 2.62)
		if agl <= 1.2:
			return {"ready": true, "reason": "Sẵn sàng (ưu tiên SAR)"}
	if ph != "parked_island":
		return {"ready": false, "reason": "Đang bay tiếp tế"}
	return {"ready": true, "reason": "Sẵn sàng cất cánh"}


func _check_csb_ready(ship: Node, label: String) -> Dictionary:
	if ship == null or not is_instance_valid(ship):
		return {"ready": false, "reason": "Chưa có %s" % label}
	if _is_player_controlling_node(ship):
		return {"ready": false, "reason": "Thủ trưởng đang tự lái"}
	if ship.has_method("is_busy_with_sar") and bool(ship.call("is_busy_with_sar")):
		return {"ready": false, "reason": "Đang làm nhiệm vụ SAR"}
	return {"ready": true, "reason": "Sẵn sàng rời cảng"}


func _is_player_controlling_node(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_method("is_player_controlling") and bool(node.call("is_player_controlling")):
		return true
	if node.has_method("is_controlling") and bool(node.call("is_controlling")):
		return true
	return false


func _get_unit_xz(node: Node, fallback: Vector2) -> Vector2:
	if node != null and is_instance_valid(node) and node is Node3D:
		var gp := (node as Node3D).global_position
		if gp.is_finite():
			return Vector2(gp.x, gp.z)
	return fallback


func _extract_node_yaw(node: Node) -> float:
	if node == null or not is_instance_valid(node):
		return 0.0
	var cy: Variant = node.get("_cur_yaw")
	if cy is float or cy is int:
		return float(cy)
	var sy: Variant = node.get("_yaw")
	if sy is float or sy is int:
		return float(sy)
	if node is Node3D:
		return (node as Node3D).global_rotation.y
	return 0.0


func _sample_wave_y(wx: float, wz: float) -> float:
	if _ocean_phys != null and is_instance_valid(_ocean_phys) and _ocean_phys.has_method("get_wave_height"):
		return float(_ocean_phys.call("get_wave_height", wx, wz))
	return 0.0


func _sync_map_marker_cache() -> void:
	var active := (_state != SarState.IDLE)
	_map_marker_cache["active"] = active
	_map_marker_cache["pos"] = Vector3(_target_xz.x, 0.5, _target_xz.y) if active else Vector3.ZERO
	_map_marker_cache["label"] = "SOS CỨU HỘ"
	_map_marker_cache["victim_name"] = str(_active_mission.get("name", "")) if active else ""
	_map_marker_cache["vessel_name"] = str(_active_mission.get("vessel_name", "")) if active else ""
	_map_marker_cache["remaining_sec"] = maxf(0.0, _remaining_sec) if active else 0.0
	_map_marker_cache["step_idx"] = get_step_index()


func _resolve_missing_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if (_ec225 == null or not is_instance_valid(_ec225)) and _cmd_mgr != null:
		var hv: Variant = _cmd_mgr.get("_helicopter")
		if hv is Node and is_instance_valid(hv as Node):
			_ec225 = hv as Node
	if (_vn8618 == null or not is_instance_valid(_vn8618)) and _cmd_mgr != null:
		var dv: Variant = _cmd_mgr.get("_dk1_resupply_heli")
		if dv is Node and is_instance_valid(dv as Node):
			_vn8618 = dv as Node
	if _csb8002 == null or not is_instance_valid(_csb8002):
		if _cmd_mgr != null:
			var c2v: Variant = _cmd_mgr.get("_csb8002")
			if c2v is Node and is_instance_valid(c2v as Node):
				_csb8002 = c2v as Node
		if _csb8002 == null:
			for n: Node in tree.get_nodes_in_group("coast_guard_sar_ship"):
				if n != null and is_instance_valid(n) and not n.is_in_group("csb8005_vessel"):
					_csb8002 = n
					break
	if _csb8005 == null or not is_instance_valid(_csb8005):
		_csb8005 = tree.get_first_node_in_group("csb8005_vessel")
	if (_rhib8002 == null or not is_instance_valid(_rhib8002)) and _csb8002 != null and is_instance_valid(_csb8002):
		var r2: Variant = _csb8002.get("_rhib_cano")
		if r2 is Node and is_instance_valid(r2 as Node):
			_rhib8002 = r2 as Node
	if (_rhib8005 == null or not is_instance_valid(_rhib8005)) and _csb8005 != null and is_instance_valid(_csb8005):
		if _csb8005.has_method("get_rhib_cano"):
			var r5: Variant = _csb8005.call("get_rhib_cano")
			if r5 is Node and is_instance_valid(r5 as Node):
				_rhib8005 = r5 as Node
	if _ambulance == null or not is_instance_valid(_ambulance):
		_ambulance = tree.get_first_node_in_group("hospital_ambulance")
	if _patrol_mgr == null or not is_instance_valid(_patrol_mgr):
		_patrol_mgr = tree.get_first_node_in_group("patrol_mission_manager")
	if _phys_ops == null or not is_instance_valid(_phys_ops):
		_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	if _daily_life == null or not is_instance_valid(_daily_life):
		_daily_life = get_node_or_null("/root/DailyLifeDirector")


func _log_sar_quiet(msg: String) -> void:
	if _daily_life == null or not is_instance_valid(_daily_life):
		_daily_life = get_node_or_null("/root/DailyLifeDirector")
	if _daily_life != null and is_instance_valid(_daily_life) and _daily_life.has_method("add_command_log"):
		_daily_life.call("add_command_log", "sar", msg, false)


func _report_op_maritime_sar(stage: int, progress_pct: float, note: String) -> void:
	if _phys_ops == null or not is_instance_valid(_phys_ops):
		_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	if _phys_ops != null and is_instance_valid(_phys_ops) and _phys_ops.has_method("report_external_op_progress"):
		_phys_ops.call("report_external_op_progress", "op_maritime_sar", stage, progress_pct, note)


func _connect_unit_signals() -> void:
	_connect_heli_signals(_ec225)
	_connect_heli_signals(_vn8618)
	_connect_ship_signals(_csb8002)
	_connect_ship_signals(_csb8005)
	_connect_ambulance_signals()


func _connect_heli_signals(heli: Node) -> void:
	if heli == null or not is_instance_valid(heli):
		return
	if heli.has_signal("sar_mission_state_changed") and not heli.is_connected("sar_mission_state_changed", _on_unit_sar_state_changed):
		heli.connect("sar_mission_state_changed", _on_unit_sar_state_changed)
	if heli.has_signal("sar_victim_landed_at_airfield") and not heli.is_connected("sar_victim_landed_at_airfield", _on_heli_victim_landed):
		heli.connect("sar_victim_landed_at_airfield", _on_heli_victim_landed)


func _connect_ship_signals(ship: Node) -> void:
	if ship == null or not is_instance_valid(ship):
		return
	if ship.has_signal("sar_mission_state_changed") and not ship.is_connected("sar_mission_state_changed", _on_unit_sar_state_changed):
		ship.connect("sar_mission_state_changed", _on_unit_sar_state_changed)
	if ship.has_signal("sar_victim_docked_at_pier") and not ship.is_connected("sar_victim_docked_at_pier", _on_ship_victim_docked):
		ship.connect("sar_victim_docked_at_pier", _on_ship_victim_docked)


func _disconnect_unit_signals() -> void:
	_disconnect_heli_signals(_ec225)
	_disconnect_heli_signals(_vn8618)
	_disconnect_ship_signals(_csb8002)
	_disconnect_ship_signals(_csb8005)
	_disconnect_ambulance_signals()


func _disconnect_heli_signals(heli: Variant) -> void:
	if heli == null or not is_instance_valid(heli) or not (heli is Node):
		return
	var h := heli as Node
	if h.has_signal("sar_mission_state_changed") and h.is_connected("sar_mission_state_changed", _on_unit_sar_state_changed):
		h.disconnect("sar_mission_state_changed", _on_unit_sar_state_changed)
	if h.has_signal("sar_victim_landed_at_airfield") and h.is_connected("sar_victim_landed_at_airfield", _on_heli_victim_landed):
		h.disconnect("sar_victim_landed_at_airfield", _on_heli_victim_landed)


func _disconnect_ship_signals(ship: Variant) -> void:
	if ship == null or not is_instance_valid(ship) or not (ship is Node):
		return
	var s := ship as Node
	if s.has_signal("sar_mission_state_changed") and s.is_connected("sar_mission_state_changed", _on_unit_sar_state_changed):
		s.disconnect("sar_mission_state_changed", _on_unit_sar_state_changed)
	if s.has_signal("sar_victim_docked_at_pier") and s.is_connected("sar_victim_docked_at_pier", _on_ship_victim_docked):
		s.disconnect("sar_victim_docked_at_pier", _on_ship_victim_docked)


func _connect_ambulance_signals() -> void:
	if _ambulance == null or not is_instance_valid(_ambulance):
		return
	if _ambulance.has_signal("ambulance_status_changed") and not _ambulance.is_connected("ambulance_status_changed", _on_ambulance_status_changed):
		_ambulance.connect("ambulance_status_changed", _on_ambulance_status_changed)
	if _ambulance.has_signal("patient_picked_up") and not _ambulance.is_connected("patient_picked_up", _on_ambulance_patient_picked_up):
		_ambulance.connect("patient_picked_up", _on_ambulance_patient_picked_up)
	if _ambulance.has_signal("patient_admitted_to_hospital") and not _ambulance.is_connected("patient_admitted_to_hospital", _on_ambulance_patient_admitted):
		_ambulance.connect("patient_admitted_to_hospital", _on_ambulance_patient_admitted)


func _disconnect_ambulance_signals() -> void:
	if _ambulance == null or not is_instance_valid(_ambulance):
		return
	if _ambulance.has_signal("ambulance_status_changed") and _ambulance.is_connected("ambulance_status_changed", _on_ambulance_status_changed):
		_ambulance.disconnect("ambulance_status_changed", _on_ambulance_status_changed)
	if _ambulance.has_signal("patient_picked_up") and _ambulance.is_connected("patient_picked_up", _on_ambulance_patient_picked_up):
		_ambulance.disconnect("patient_picked_up", _on_ambulance_patient_picked_up)
	if _ambulance.has_signal("patient_admitted_to_hospital") and _ambulance.is_connected("patient_admitted_to_hospital", _on_ambulance_patient_admitted):
		_ambulance.disconnect("patient_admitted_to_hospital", _on_ambulance_patient_admitted)


static func _format_metric_distance(dist_m: float) -> String:
	var d := maxf(0.0, dist_m if is_finite(dist_m) else 0.0)
	if d < 1000.0:
		return "%d m" % roundi(d)
	return "%.2f km" % (d * 0.001)


static func _format_mmss(sec: float) -> String:
	var total := maxi(0, int(ceilf(sec)))
	return "%02d:%02d" % [int(total / 60), total % 60]


static func _get_state_name(st: int) -> String:
	match st:
		SarState.WAITING_DISPATCH:
			return "waiting_dispatch"
		SarState.EN_ROUTE:
			return "en_route"
		SarState.RESCUING:
			return "rescuing"
		SarState.RETURNING:
			return "returning"
		SarState.AMBULANCE_PICKUP:
			return "ambulance_pickup"
		SarState.AMBULANCE_TO_HOSPITAL:
			return "ambulance_to_hospital"
		_:
			return "idle"
