extends Node

## V8.2.0 — Zero-Emoji Procedural Vector Tactical Navy Icon Atlas (Autoload: UIIcons)
## Generates & caches ~100 crisp 48x48 anti-aliased RGBA8 maritime/military vector ImageTextures
## so iPhone Metal builds NEVER render missing-glyph tofu boxes. Zero external assets, zero leaks.

const ICON_RES: int = 48
const MAX_TINT_CACHE_SIZE: int = 96

var _white_tex_cache: Dictionary = {} # icon_id -> white-alpha GPU ImageTexture (CPU Image freed immediately)
var _tex_cache: Dictionary = {}       # "icon_id_rrggbbaa" -> ImageTexture (bounded fallback tint cache)
var _tex_cache_order: Array[String] = []


func _exit_tree() -> void:
	_white_tex_cache.clear()
	_tex_cache.clear()
	_tex_cache_order.clear()


## Contract #4 (v8.5.0): Returns a single shared white-alpha 48x48 GPU ImageTexture per `icon_id`.
## CPU Image is freed immediately after GPU upload; UI callers tint on GPU via modulate / draw_texture_rect(..., color).
func get_white_icon(icon_id: String) -> Texture2D:
	var key_id := resolve_icon_id(icon_id)
	if _white_tex_cache.has(key_id):
		return _white_tex_cache[key_id] as Texture2D
	var img := _build_base_image(key_id)
	var tex := ImageTexture.create_from_image(img)
	_white_tex_cache[key_id] = tex
	return tex


## Returns a cached 48x48 anti-aliased ImageTexture for `id`, tinted by `tint`.
## Preserved for backwards compatibility; Color.WHITE delegates to get_white_icon() and tinted variants are capped.
func get_icon(id: String, tint: Color = Color.WHITE) -> Texture2D:
	var key_id := resolve_icon_id(id)
	if tint.is_equal_approx(Color.WHITE):
		return get_white_icon(key_id)
	var cache_key := "%s_%08x" % [key_id, tint.to_rgba32()]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D

	var out_img := _build_base_image(key_id)
	for y in range(ICON_RES):
		for x in range(ICON_RES):
			var p := out_img.get_pixel(x, y)
			if p.a > 0.001:
				out_img.set_pixel(x, y, Color(p.r * tint.r, p.g * tint.g, p.b * tint.b, p.a * tint.a))
	var tex := ImageTexture.create_from_image(out_img)
	if _tex_cache.size() >= MAX_TINT_CACHE_SIZE and not _tex_cache_order.is_empty():
		var oldest_key: String = _tex_cache_order.pop_front()
		_tex_cache.erase(oldest_key)
	_tex_cache[cache_key] = tex
	_tex_cache_order.append(cache_key)
	return tex


## Applies a crisp vector icon to any Godot Button with GPU tinting (single white-alpha texture + icon_*_color overrides).
func apply_button_icon(btn: Button, icon_id: String, icon_size: int = 18, tint: Color = Color.WHITE) -> void:
	if btn == null:
		return
	if icon_id.is_empty():
		btn.icon = null
		return
	btn.icon = get_white_icon(icon_id)
	btn.add_theme_color_override("icon_normal_color", tint)
	btn.add_theme_color_override("icon_hover_color", tint)
	btn.add_theme_color_override("icon_pressed_color", tint)
	btn.add_theme_color_override("icon_focus_color", tint)
	btn.add_theme_color_override("icon_hover_pressed_color", tint)
	btn.add_theme_color_override("icon_disabled_color", Color(tint.r, tint.g, tint.b, tint.a * 0.45))
	btn.expand_icon = true
	btn.add_theme_constant_override("icon_max_width", icon_size)
	btn.add_theme_constant_override("h_separation", 6)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if btn.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT


## Creates a standalone TextureRect displaying a cached white-alpha vector icon tinted on GPU via self_modulate.
func make_icon_rect(icon_id: String, icon_size: int = 16, tint: Color = Color.WHITE) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_white_icon(icon_id)
	tr.self_modulate = tint
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(float(icon_size), float(icon_size))
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Updates an existing TextureRect icon cleanly via GPU self_modulate (zero double-modulation, zero tinted texture alloc).
func set_icon_rect(tr: TextureRect, icon_id: String, tint: Color = Color.WHITE) -> void:
	if tr == null:
		return
	var tex := get_white_icon(icon_id)
	if tr.texture != tex:
		tr.texture = tex
	if tr.self_modulate != tint:
		tr.self_modulate = tint


## Builds an HBoxContainer containing a vector icon TextureRect + styled Label.
func make_icon_label(icon_id: String, text: String, font_size: int = 13, color: Color = Color.WHITE, icon_tint: Color = Color(-1.0, -1.0, -1.0, -1.0), icon_size: int = 0) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var use_tint := color if icon_tint.r < 0.0 else icon_tint
	var sz := icon_size if icon_size > 0 else maxi(14, font_size + 3)
	var tr := make_icon_rect(icon_id, sz, use_tint)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(tr)
	var lbl := Label.new()
	lbl.text = text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lbl)
	return hb


## Normalizes aliases or legacy string keys into canonical vector icon IDs.
func resolve_icon_id(raw_id: String) -> String:
	var k := raw_id.strip_edges().to_lower()
	match k:
		"vessel", "ferry", "hq561", "hq179", "flagship", "frigate":
			return "ship"
		"sub", "kilo", "ssn189":
			return "submarine"
		"csb8002", "coastguard":
			return "csb"
		"cq", "cq01", "canoe":
			return "boat"
		"car", "uaz", "vehicle":
			return "jeep"
		"truck", "ural", "kamaz", "lorry", "cargo_truck":
			return "truck"
		"sprint", "run", "running", "dash":
			return "sprint"
		"binoculars", "bino", "recon", "scope":
			return "binoculars"
		"warehouse", "depot", "storage", "logistics", "crate", "crates":
			return "warehouse"
		"heli", "ec225", "sar":
			return "helicopter"
		"plane", "aircraft", "casa212", "airfield":
			return "plane"
		"fighter", "jet", "su30", "su30mk2", "interceptor":
			return "fighter"
		"patrol", "mission", "target":
			return "patrol"
		"island", "archipelago":
			return "island"
		"eye", "view", "tpp", "fpp":
			return "eye"
		"salute", "medal", "command":
			return "hq"
		"chat", "talk", "dialogue":
			return "chat"
		"clipboard", "report", "civic", "list":
			return "clipboard"
		"book", "diary", "library", "archive":
			return "book"
		"lock", "locked":
			return "lock"
		"heart", "morale":
			return "heart"
		"bolt", "stamina", "energy", "fast_travel":
			return "bolt"
		"sos", "rescue", "lifebuoy":
			return "sos"
		"coffee", "tea", "cafe":
			return "coffee"
		"wardrobe", "outfit", "uniform":
			return "wardrobe"
		"trophy", "award":
			return "trophy"
		"fire", "hype":
			return "fire"
		"sparkle", "wonder":
			return "star"
		"sound", "volume", "audio":
			return "sound"
		"joystick", "touch":
			return "joystick"
		"chart", "perf", "analytics":
			return "chart"
		"door", "enter":
			return "door"
		"cook", "kitchen", "meal":
			return "cook"
		"leaf", "garden", "veg":
			return "leaf"
		"ice", "cold":
			return "ice"
		"hook", "fishing":
			return "fish"
		"land", "recall":
			return "land"
		"fast_forward", "ff":
			return "fast_forward"
		"alert", "siren":
			return "warning"
		"peace", "normal":
			return "shield"
		"reef", "coral", "wave", "ocean":
			return "swim"
		"dog", "pet", "puppy", "vang":
			return "dog"
		"cctv", "surveillance", "security_cam":
			return "cctv"
		"rank_star", "rank", "insignia", "epaulette":
			return "rank_star"
		"promotion", "promote", "rank_up":
			return "promotion"
		"hug", "affection", "embrace", "family_hug":
			return "hug"
		"oil_rig", "rig", "derrick", "oil_gas", "offshore_rig":
			return "oil_rig"
		"":
			return "gps"
	# Fallback if non-ASCII legacy emoji came from an old save file
	for i in range(k.length()):
		if k.unicode_at(i) > 127:
			return "gps"
	return k


## Infers a clean tactical icon ID from a Vietnamese prompt or toast message.
func infer_icon_from_text(msg: String) -> String:
	var lo := msg.to_lower()
	if lo.contains("báo động") or lo.contains("cảnh báo") or lo.contains("nguy") or lo.contains("căng đỏ"):
		return "warning"
	if lo.contains("cứu hộ") or lo.contains("qng-918") or lo.contains("sar"):
		return "sos"
	if lo.contains("bão") or lo.contains("giông"):
		return "storm"
	if lo.contains("mưa") or lo.contains("khí tượng"):
		return "rain"
	if lo.contains("flycam") or lo.contains("drone"):
		return "drone"
	if lo.contains("uav") or lo.contains("không phận"):
		return "uav"
	if lo.contains("radar") or lo.contains("không lưu"):
		return "radar"
	if lo.contains("sonar"):
		return "sonar"
	if lo.contains("tàu ngầm") or lo.contains("kilo") or lo.contains("ssn-189"):
		return "submarine"
	if lo.contains("csb 8002") or lo.contains("cảnh sát biển"):
		return "csb"
	if lo.contains("trực thăng") or lo.contains("ec-225"):
		return "helicopter"
	if lo.contains("su-30") or lo.contains("su30") or lo.contains("tiêm kích") or lo.contains("qra"):
		return "fighter"
	if lo.contains("casa-212") or lo.contains("sân bay") or lo.contains("đường băng"):
		return "plane"
	if lo.contains("xuồng") or lo.contains("cq-01") or lo.contains("tàu cá"):
		return "boat"
	if lo.contains("hq-571") or lo.contains("hq-561") or lo.contains("tàu ") or lo.contains("cầu cảng") or lo.contains("quân cảng"):
		return "ship"
	if lo.contains("tuần tra") or lo.contains("đánh chặn"):
		return "patrol"
	if lo.contains("xe tải") or lo.contains("vận tải") or lo.contains("ural") or lo.contains("kamaz"):
		return "truck"
	if lo.contains("uaz") or lo.contains("jeep") or lo.contains("xe ") or lo.contains("công vụ") or lo.contains("ghế phụ"):
		return "jeep"
	if lo.contains("quà") or lo.contains("kiện") or lo.contains("tặng"):
		return "gift"
	if lo.contains("câu cá") or lo.contains("hải sản") or lo.contains("âu tàu"):
		return "fish"
	if lo.contains("guitar") or lo.contains("văn nghệ"):
		return "guitar"
	if lo.contains("bóng chuyền"):
		return "volleyball"
	if lo.contains("ảnh") or lo.contains("kỳ quan") or lo.contains("album"):
		return "photo"
	if lo.contains("lưu"):
		return "save"
	if lo.contains("khôi phục") or lo.contains("tải save"):
		return "load"
	if lo.contains("gps") or lo.contains("ghim"):
		return "gps"
	if lo.contains("ngồi") or lo.contains("ghế") or lo.contains("hóng gió"):
		return "sit"
	if lo.contains("ngủ") or lo.contains("nghỉ ngơi") or lo.contains("thức dậy"):
		return "sleep"
	if lo.contains("trang phục") or lo.contains("quân phục") or lo.contains("tủ"):
		return "wardrobe"
	if lo.contains("kỷ vật") or lo.contains("nhật ký") or lo.contains("thi đua"):
		return "trophy"
	if lo.contains("trà") or lo.contains("cà phê") or lo.contains("quán nước"):
		return "coffee"
	if lo.contains("nấu") or lo.contains("bữa") or lo.contains("cơm"):
		return "cook"
	if lo.contains("chợ "):
		return "market"
	if lo.contains("quảng trường") or lo.contains("cột mốc") or lo.contains("cột cờ"):
		return "flag"
	if lo.contains("y tế") or lo.contains("bác sĩ") or lo.contains("khám"):
		return "clinic"
	if lo.contains("trường học") or lo.contains("tiểu học") or lo.contains("lớp học"):
		return "school"
	if lo.contains("chùa") or lo.contains("dâng hương"):
		return "pagoda"
	if lo.contains("hải đăng"):
		return "lighthouse"
	if lo.contains("giàn khoan") or lo.contains("đại hùng") or lo.contains("dầu khí") or lo.contains("scada"):
		return "oil_rig"
	if lo.contains("dk1") or lo.contains("nhà giàn"):
		return "dk1"
	if lo.contains("lữ đoàn") or lo.contains("hqđb") or lo.contains("doanh trại"):
		return "soldier"
	if lo.contains("chỉ huy") or lo.contains("chào cờ") or lo.contains("duyệt binh") or lo.contains("chào điều lệnh"):
		return "hq"
	if lo.contains("trò chuyện"):
		return "chat"
	if lo.contains("ra ngoài") or lo.contains("lên tháp") or lo.contains("rời"):
		return "exit"
	if lo.contains("vào ") or lo.contains("ghé thăm") or lo.contains("cửa"):
		return "door"
	if lo.contains("rau") or lo.contains("vườn"):
		return "leaf"
	if lo.contains("đá lạnh") or lo.contains("dầu"):
		return "fuel"
	if lo.contains("điện mặt trời") or lo.contains("pin"):
		return "sun"
	if lo.contains("thư viện") or lo.contains("hồ sơ") or lo.contains("sổ"):
		return "book"
	if lo.contains("hoàn thành") or lo.contains("thành công") or lo.contains("tuyệt vời"):
		return "check"
	if lo.contains("pháo"):
		return "cannon"
	if lo.contains("vòi rồng"):
		return "water_cannon"
	if lo.contains("cầm lái") or lo.contains("buồng lái"):
		return "helm"
	if lo.contains("tự lái") or lo.contains("cic"):
		return "compass"
	if lo.contains("ống nhòm"):
		return "binoculars"
	if lo.contains("cctv") or lo.contains("camera an ninh"):
		return "cctv"
	if lo.contains("thăng hàm") or lo.contains("thăng cấp"):
		return "promotion"
	if lo.contains("quân hàm") or lo.contains("cấp bậc") or lo.contains("quân lực"):
		return "rank_star"
	if lo.contains("chú chó") or lo.contains("cậu vàng") or lo.contains("con chó") or lo.contains("vuốt ve"):
		return "dog"
	if lo.contains("ôm ") or lo.contains("hôn ") or lo.contains("tình cảm"):
		return "hug"
	if lo.contains("nhà kho") or lo.contains("kho hàng") or lo.contains("kho hậu cần"):
		return "warehouse"
	if lo.contains("chạy nhanh") or lo.contains("nước rút"):
		return "sprint"
	if lo.contains("đi dạo"):
		return "walk"
	if lo.contains("iphone") or lo.contains("tablet"):
		return "tablet"
	return "star"


# ==============================================================================
# ANTI-ALIASED 48x48 GEOMETRIC VECTOR RASTERIZER
# ==============================================================================
func _build_base_image(id: String) -> Image:
	var img := Image.create(ICON_RES, ICON_RES, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	_draw_icon_geometry(img, id)
	return img


func _blend_px(img: Image, x: int, y: int, alpha: float, lum: float = 1.0) -> void:
	if x < 0 or x >= ICON_RES or y < 0 or y >= ICON_RES or alpha <= 0.002:
		return
	var a := clampf(alpha, 0.0, 1.0)
	var dst := img.get_pixel(x, y)
	var out_a := a + dst.a * (1.0 - a)
	if out_a <= 0.001:
		return
	var out_l := (lum * a + dst.r * dst.a * (1.0 - a)) / out_a
	img.set_pixel(x, y, Color(out_l, out_l, out_l, out_a))


func _erase_disk(img: Image, cx: float, cy: float, r: float) -> void:
	var x0 := maxi(0, int(floor(cx - r - 1.5)))
	var x1 := mini(ICON_RES - 1, int(ceil(cx + r + 1.5)))
	var y0 := maxi(0, int(floor(cy - r - 1.5)))
	var y1 := mini(ICON_RES - 1, int(ceil(cy + r + 1.5)))
	for y in range(y0, y1 + 1):
		var dy := float(y) + 0.5 - cy
		for x in range(x0, x1 + 1):
			var dx := float(x) + 0.5 - cx
			var d := sqrt(dx * dx + dy * dy) - r
			if d < 1.0:
				var keep := clampf(d + 0.5, 0.0, 1.0)
				var dst := img.get_pixel(x, y)
				if dst.a > 0.001:
					img.set_pixel(x, y, Color(dst.r, dst.g, dst.b, dst.a * keep))


func _aa_disk(img: Image, cx: float, cy: float, r: float, lum: float = 1.0, alpha: float = 1.0) -> void:
	var x0 := maxi(0, int(floor(cx - r - 1.5)))
	var x1 := mini(ICON_RES - 1, int(ceil(cx + r + 1.5)))
	var y0 := maxi(0, int(floor(cy - r - 1.5)))
	var y1 := mini(ICON_RES - 1, int(ceil(cy + r + 1.5)))
	for y in range(y0, y1 + 1):
		var dy := float(y) + 0.5 - cy
		for x in range(x0, x1 + 1):
			var dx := float(x) + 0.5 - cx
			var d := sqrt(dx * dx + dy * dy) - r
			if d < 1.0:
				_blend_px(img, x, y, clampf(0.5 - d, 0.0, 1.0) * alpha, lum)


func _aa_ring(img: Image, cx: float, cy: float, r: float, half_w: float, lum: float = 1.0, alpha: float = 1.0) -> void:
	var outer := r + half_w + 1.5
	var x0 := maxi(0, int(floor(cx - outer)))
	var x1 := mini(ICON_RES - 1, int(ceil(cx + outer)))
	var y0 := maxi(0, int(floor(cy - outer)))
	var y1 := mini(ICON_RES - 1, int(ceil(cy + outer)))
	for y in range(y0, y1 + 1):
		var dy := float(y) + 0.5 - cy
		for x in range(x0, x1 + 1):
			var dx := float(x) + 0.5 - cx
			var d := absf(sqrt(dx * dx + dy * dy) - r) - half_w
			if d < 1.0:
				_blend_px(img, x, y, clampf(0.5 - d, 0.0, 1.0) * alpha, lum)


func _aa_arc(img: Image, cx: float, cy: float, r: float, a0: float, a1: float, half_w: float, lum: float = 1.0, alpha: float = 1.0, segs: int = 16) -> void:
	var prev := Vector2(cx + cos(a0) * r, cy + sin(a0) * r)
	for i in range(1, segs + 1):
		var ang := lerpf(a0, a1, float(i) / float(segs))
		var cur := Vector2(cx + cos(ang) * r, cy + sin(ang) * r)
		_aa_line(img, prev, cur, half_w, lum, alpha)
		prev = cur


func _aa_line(img: Image, a: Vector2, b: Vector2, half_w: float, lum: float = 1.0, alpha: float = 1.0) -> void:
	var pad := half_w + 1.5
	var x0 := maxi(0, int(floor(minf(a.x, b.x) - pad)))
	var x1 := mini(ICON_RES - 1, int(ceil(maxf(a.x, b.x) + pad)))
	var y0 := maxi(0, int(floor(minf(a.y, b.y) - pad)))
	var y1 := mini(ICON_RES - 1, int(ceil(maxf(a.y, b.y) + pad)))
	var ab := b - a
	var ab_len2 := maxf(ab.length_squared(), 0.0001)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var h := clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
			var d := (p - (a + ab * h)).length() - half_w
			if d < 1.0:
				_blend_px(img, x, y, clampf(0.5 - d, 0.0, 1.0) * alpha, lum)


func _aa_rrect(img: Image, cx: float, cy: float, half_x: float, half_y: float, rad: float = 2.0, lum: float = 1.0, alpha: float = 1.0) -> void:
	var cr := minf(rad, minf(half_x, half_y))
	var x0 := maxi(0, int(floor(cx - half_x - 1.5)))
	var x1 := mini(ICON_RES - 1, int(ceil(cx + half_x + 1.5)))
	var y0 := maxi(0, int(floor(cy - half_y - 1.5)))
	var y1 := mini(ICON_RES - 1, int(ceil(cy + half_y + 1.5)))
	var bx := half_x - cr
	var by := half_y - cr
	for y in range(y0, y1 + 1):
		var dy := absf(float(y) + 0.5 - cy) - by
		for x in range(x0, x1 + 1):
			var dx := absf(float(x) + 0.5 - cx) - bx
			var ox := maxf(dx, 0.0)
			var oy := maxf(dy, 0.0)
			var d := sqrt(ox * ox + oy * oy) + minf(maxf(dx, dy), 0.0) - cr
			if d < 1.0:
				_blend_px(img, x, y, clampf(0.5 - d, 0.0, 1.0) * alpha, lum)


func _aa_rrect_outline(img: Image, cx: float, cy: float, half_x: float, half_y: float, rad: float, half_w: float, lum: float = 1.0, alpha: float = 1.0) -> void:
	var cr := minf(rad, minf(half_x, half_y))
	var pad := half_w + 1.5
	var x0 := maxi(0, int(floor(cx - half_x - pad)))
	var x1 := mini(ICON_RES - 1, int(ceil(cx + half_x + pad)))
	var y0 := maxi(0, int(floor(cy - half_y - pad)))
	var y1 := mini(ICON_RES - 1, int(ceil(cy + half_y + pad)))
	var bx := half_x - cr
	var by := half_y - cr
	for y in range(y0, y1 + 1):
		var dy := absf(float(y) + 0.5 - cy) - by
		for x in range(x0, x1 + 1):
			var dx := absf(float(x) + 0.5 - cx) - bx
			var ox := maxf(dx, 0.0)
			var oy := maxf(dy, 0.0)
			var d := absf(sqrt(ox * ox + oy * oy) + minf(maxf(dx, dy), 0.0) - cr) - half_w
			if d < 1.0:
				_blend_px(img, x, y, clampf(0.5 - d, 0.0, 1.0) * alpha, lum)


func _aa_poly(img: Image, pts: PackedVector2Array, lum: float = 1.0, alpha: float = 1.0) -> void:
	var n := pts.size()
	if n < 3:
		return
	var min_x := 999.0; var max_x := -999.0
	var min_y := 999.0; var max_y := -999.0
	for pt in pts:
		min_x = minf(min_x, pt.x); max_x = maxf(max_x, pt.x)
		min_y = minf(min_y, pt.y); max_y = maxf(max_y, pt.y)
	var x0 := maxi(0, int(floor(min_x - 1.5)))
	var x1 := mini(ICON_RES - 1, int(ceil(max_x + 1.5)))
	var y0 := maxi(0, int(floor(min_y - 1.5)))
	var y1 := mini(ICON_RES - 1, int(ceil(max_y + 1.5)))
	for y in range(y0, y1 + 1):
		var py := float(y) + 0.5
		for x in range(x0, x1 + 1):
			var px := float(x) + 0.5
			var p := Vector2(px, py)
			var inside := false
			var min_d2 := 9999.0
			var j := n - 1
			for i in range(n):
				var vi := pts[i]
				var vj := pts[j]
				if ((vi.y > py) != (vj.y > py)) and (px < (vj.x - vi.x) * (py - vi.y) / ((vj.y - vi.y) + 1e-7) + vi.x):
					inside = not inside
				var e := vj - vi
				var h := clampf((p - vi).dot(e) / maxf(e.length_squared(), 1e-6), 0.0, 1.0)
				var d2 := (p - (vi + e * h)).length_squared()
				if d2 < min_d2:
					min_d2 = d2
				j = i
			var sd := -sqrt(min_d2) if inside else sqrt(min_d2)
			if sd < 1.0:
				_blend_px(img, x, y, clampf(0.5 - sd, 0.0, 1.0) * alpha, lum)


func _aa_star(img: Image, cx: float, cy: float, r_out: float, r_in: float, pts_n: int = 5, lum: float = 1.0) -> void:
	var poly := PackedVector2Array()
	for i in range(pts_n * 2):
		var ang := -PI * 0.5 + float(i) * PI / float(pts_n)
		var rad := r_out if (i % 2 == 0) else r_in
		poly.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
	_aa_poly(img, poly, lum, 1.0)


func _aa_wave(img: Image, y_base: float, x0: float, x1: float, amp: float, half_w: float, lum: float = 0.88) -> void:
	var prev := Vector2(x0, y_base)
	for i in range(1, 15):
		var u := float(i) / 14.0
		var x := lerpf(x0, x1, u)
		var y := y_base + sin(u * TAU * 2.0) * amp
		var cur := Vector2(x, y)
		_aa_line(img, prev, cur, half_w, lum, 0.95)
		prev = cur


# ==============================================================================
# ~85 TACTICAL NAVY & ISLAND LIFE ICON DEFINITIONS (48x48 COORDINATES)
# ==============================================================================
func _draw_icon_geometry(img: Image, id: String) -> void:
	match id:
		"ship":
			# Naval patrol / supply ship side silhouette + water line
			_aa_poly(img, PackedVector2Array([Vector2(6, 28), Vector2(43, 28), Vector2(38, 36), Vector2(10, 36)]), 1.0)
			_aa_rrect(img, 22, 23, 8, 4.5, 1.5, 0.92)
			_aa_rrect(img, 20, 16, 4.5, 3.0, 1.0, 0.98)
			_aa_line(img, Vector2(20, 13), Vector2(20, 7), 1.3, 1.0)
			_aa_line(img, Vector2(16, 10), Vector2(24, 10), 1.1, 0.9)
			_aa_wave(img, 40, 6, 42, 1.6, 1.3, 0.85)
		"csb":
			# Coast Guard DN-2000 cutter silhouette with iconic slanted hull stripe + helideck
			_aa_poly(img, PackedVector2Array([Vector2(5, 29), Vector2(43, 27), Vector2(39, 36), Vector2(9, 36)]), 1.0)
			_aa_rrect(img, 25, 22, 7.5, 4.5, 1.5, 0.92)
			_aa_line(img, Vector2(27, 17), Vector2(27, 9), 1.3, 1.0)
			_aa_line(img, Vector2(24, 12), Vector2(30, 12), 1.1, 0.92)
			_aa_line(img, Vector2(34, 29), Vector2(31, 35), 1.7, 0.52)
			_aa_line(img, Vector2(6, 25), Vector2(14, 25), 1.4, 0.92) # aft helideck
			_aa_wave(img, 40, 6, 42, 1.5, 1.3, 0.85)
		"submarine":
			# Kilo 636 submarine silhouette (teardrop hull + sail + periscope + dive planes)
			_aa_rrect(img, 24, 29, 17, 5.5, 5.5, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(6, 25), Vector2(11, 29), Vector2(6, 33)]), 0.9)
			_aa_rrect(img, 26, 20, 4.5, 4.0, 1.5, 0.96)
			_aa_line(img, Vector2(27, 16), Vector2(27, 10), 1.3, 1.0)
			_aa_line(img, Vector2(27, 10), Vector2(31, 10), 1.2, 1.0)
			_aa_wave(img, 39, 7, 41, 1.4, 1.2, 0.82)
		"boat":
			# Fast CQ-01 patrol motorboat
			_aa_poly(img, PackedVector2Array([Vector2(7, 29), Vector2(42, 26), Vector2(36, 35), Vector2(10, 35)]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(17, 28), Vector2(24, 20), Vector2(31, 20), Vector2(33, 28)]), 0.9)
			_aa_wave(img, 39, 6, 42, 1.8, 1.3, 0.85)
		"jeep":
			# Military UAZ-469 Jeep side profile
			_aa_rrect(img, 24, 26, 15, 5.5, 2.0, 0.96)
			_aa_poly(img, PackedVector2Array([Vector2(13, 21), Vector2(16, 13), Vector2(29, 13), Vector2(33, 21)]), 0.92)
			_erase_disk(img, 14, 33, 5.8)
			_erase_disk(img, 34, 33, 5.8)
			_aa_ring(img, 14, 33, 4.4, 1.8, 1.0)
			_aa_ring(img, 34, 33, 4.4, 1.8, 1.0)
			_aa_disk(img, 14, 33, 1.4, 0.9)
			_aa_disk(img, 34, 33, 1.4, 0.9)
		"helicopter":
			# EC-225 / SAR helicopter profile
			_aa_line(img, Vector2(7, 12), Vector2(41, 12), 1.8, 1.0)
			_aa_line(img, Vector2(24, 12), Vector2(24, 19), 1.6, 1.0)
			_aa_rrect(img, 26, 25, 11, 6.0, 5.5, 0.96)
			_aa_line(img, Vector2(16, 25), Vector2(7, 23), 2.1, 0.94)
			_aa_line(img, Vector2(7, 19), Vector2(7, 27), 1.5, 1.0)
			_aa_line(img, Vector2(17, 35), Vector2(37, 35), 1.6, 0.92)
			_aa_line(img, Vector2(21, 31), Vector2(20, 35), 1.4, 0.9)
			_aa_line(img, Vector2(31, 31), Vector2(32, 35), 1.4, 0.9)
		"plane":
			# CASA-212 maritime patrol aircraft top-down silhouette
			_aa_line(img, Vector2(24, 6), Vector2(24, 41), 2.8, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 16), Vector2(43, 24), Vector2(43, 28), Vector2(24, 24), Vector2(5, 28), Vector2(5, 24)]), 0.96)
			_aa_poly(img, PackedVector2Array([Vector2(24, 35), Vector2(33, 40), Vector2(33, 42), Vector2(24, 39), Vector2(15, 42), Vector2(15, 40)]), 0.92)
		"fighter":
			# Su-30MK2 Flanker-G twin-engine swept-wing fighter silhouette + twin vertical tails & exhaust nozzles
			_aa_poly(img, PackedVector2Array([
				Vector2(24.0, 4.0), Vector2(26.2, 11.2), Vector2(28.4, 15.8), Vector2(30.4, 19.2),
				Vector2(43.0, 29.0), Vector2(43.0, 32.0), Vector2(31.2, 31.0), Vector2(30.8, 34.2),
				Vector2(37.6, 38.6), Vector2(37.6, 41.0), Vector2(30.2, 39.2), Vector2(29.8, 41.2),
				Vector2(26.2, 41.2), Vector2(25.4, 38.4), Vector2(24.0, 43.2), Vector2(22.6, 38.4),
				Vector2(21.8, 41.2), Vector2(18.2, 41.2), Vector2(17.8, 39.2), Vector2(10.4, 41.0),
				Vector2(10.4, 38.6), Vector2(17.2, 34.2), Vector2(16.8, 31.0), Vector2(5.0, 32.0),
				Vector2(5.0, 29.0), Vector2(17.6, 19.2), Vector2(19.6, 15.8), Vector2(21.8, 11.2),
			]), 0.98)
			# Wingtip missile rails
			_aa_line(img, Vector2(5.0, 27.0), Vector2(5.0, 33.4), 1.0, 0.95)
			_aa_line(img, Vector2(43.0, 27.0), Vector2(43.0, 33.4), 1.0, 0.95)
			# Tandem cockpit canopy cutout
			_aa_rrect(img, 24.0, 14.8, 1.5, 4.2, 1.4, 0.30)
			# Twin canted vertical tails with dark contrast channels
			_aa_line(img, Vector2(19.8, 28.4), Vector2(19.4, 38.6), 1.25, 0.34)
			_aa_line(img, Vector2(28.2, 28.4), Vector2(28.6, 38.6), 1.25, 0.34)
			_aa_line(img, Vector2(18.5, 29.4), Vector2(18.1, 39.0), 1.2, 1.0)
			_aa_line(img, Vector2(29.5, 29.4), Vector2(29.9, 39.0), 1.2, 1.0)
			# Twin AL-31FP exhaust nozzles & afterburner cores
			_aa_rrect(img, 20.0, 41.4, 1.9, 1.4, 0.6, 0.62)
			_aa_rrect(img, 28.0, 41.4, 1.9, 1.4, 0.6, 0.62)
			_aa_disk(img, 20.0, 43.3, 1.35, 1.0)
			_aa_disk(img, 28.0, 43.3, 1.35, 1.0)
		"patrol":
			# Tactical radar reticle ring with clockwise orbital patrol arrow
			_aa_arc(img, 24.0, 24.0, 16.5, -0.25, TAU - 1.05, 1.85, 1.0, 1.0, 28)
			# Arrowhead at ang = -1.05 rad (upper-right, pointing clockwise)
			_aa_poly(img, PackedVector2Array([
				Vector2(36.2, 12.1), Vector2(31.2, 5.2), Vector2(27.5, 12.6),
			]), 1.0)
			# Inner reticle ring + 4 cardinal crosshair ticks + center lock dot
			_aa_ring(img, 24.0, 24.0, 9.0, 1.4, 0.88)
			_aa_line(img, Vector2(24.0, 11.2), Vector2(24.0, 17.6), 1.25, 0.96)
			_aa_line(img, Vector2(24.0, 30.4), Vector2(24.0, 36.8), 1.25, 0.96)
			_aa_line(img, Vector2(11.2, 24.0), Vector2(17.6, 24.0), 1.25, 0.96)
			_aa_line(img, Vector2(30.4, 24.0), Vector2(36.8, 24.0), 1.25, 0.96)
			_aa_disk(img, 24.0, 24.0, 2.6, 1.0)
		"uav":
			# Tactical fixed-wing twin-boom recon UAV (V-tail)
			_aa_line(img, Vector2(24, 9), Vector2(24, 35), 2.5, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 18), Vector2(44, 23), Vector2(44, 26), Vector2(24, 23), Vector2(4, 26), Vector2(4, 23)]), 0.98)
			_aa_line(img, Vector2(16, 22), Vector2(16, 37), 1.4, 0.88)
			_aa_line(img, Vector2(32, 22), Vector2(32, 37), 1.4, 0.88)
			_aa_line(img, Vector2(15, 37), Vector2(33, 37), 1.6, 0.95)
			_aa_disk(img, 24, 15, 2.2, 0.65)
		"drone":
			# Quadcopter tactical drone
			_aa_line(img, Vector2(12, 12), Vector2(36, 36), 1.8, 0.94)
			_aa_line(img, Vector2(36, 12), Vector2(12, 36), 1.8, 0.94)
			_aa_rrect(img, 24, 24, 5.5, 4.0, 2.0, 1.0)
			for pt in [Vector2(12, 12), Vector2(36, 12), Vector2(12, 36), Vector2(36, 36)]:
				_aa_ring(img, pt.x, pt.y, 5.5, 1.4, 0.95)
				_aa_disk(img, pt.x, pt.y, 1.8, 1.0)
		"anchor":
			_aa_ring(img, 24, 10, 4.0, 1.6, 1.0)
			_aa_line(img, Vector2(24, 14), Vector2(24, 39), 2.0, 1.0)
			_aa_line(img, Vector2(15, 19), Vector2(33, 19), 1.8, 0.95)
			_aa_arc(img, 24, 27, 13.0, 0.25, PI - 0.25, 2.0, 1.0, 1.0, 18)
			_aa_poly(img, PackedVector2Array([Vector2(9, 28), Vector2(14, 31), Vector2(12, 35)]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(39, 28), Vector2(34, 31), Vector2(36, 35)]), 1.0)
		"helm":
			# Ship steering wheel
			_aa_ring(img, 24, 24, 12.0, 2.0, 1.0)
			_aa_ring(img, 24, 24, 4.0, 1.6, 0.95)
			for i in range(8):
				var ang := float(i) * TAU / 8.0
				var p0 := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 4.5
				var p1 := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 18.0
				_aa_line(img, p0, p1, 1.4, 0.96)
		"compass":
			_aa_ring(img, 24, 24, 17.0, 1.8, 0.95)
			_aa_poly(img, PackedVector2Array([Vector2(24, 10), Vector2(28, 24), Vector2(20, 24)]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 38), Vector2(28, 24), Vector2(20, 24)]), 0.62)
			_aa_disk(img, 24, 24, 2.2, 1.0)
		"radar":
			_aa_ring(img, 24, 24, 17.0, 1.6, 0.92)
			_aa_ring(img, 24, 24, 10.5, 1.2, 0.72)
			_aa_line(img, Vector2(24, 7), Vector2(24, 41), 0.9, 0.55)
			_aa_line(img, Vector2(7, 24), Vector2(41, 24), 0.9, 0.55)
			_aa_line(img, Vector2(24, 24), Vector2(36, 12), 2.0, 1.0)
			_aa_disk(img, 32, 19, 2.4, 1.0)
			_aa_disk(img, 18, 15, 1.9, 0.92)
		"sonar":
			_aa_disk(img, 24, 24, 3.2, 1.0)
			_aa_arc(img, 24, 24, 9.0, -0.95, 0.95, 1.6, 0.96)
			_aa_arc(img, 24, 24, 9.0, PI - 0.95, PI + 0.95, 1.6, 0.96)
			_aa_arc(img, 24, 24, 15.5, -1.05, 1.05, 1.6, 0.85)
			_aa_arc(img, 24, 24, 15.5, PI - 1.05, PI + 1.05, 1.6, 0.85)
		"periscope":
			_aa_line(img, Vector2(22, 40), Vector2(22, 13), 2.8, 0.96)
			_aa_line(img, Vector2(22, 13), Vector2(33, 13), 2.8, 1.0)
			_aa_rrect(img, 35, 13, 3.2, 4.5, 1.2, 1.0)
			_aa_line(img, Vector2(14, 34), Vector2(30, 34), 1.6, 0.85)
			_aa_wave(img, 40, 8, 40, 1.4, 1.2, 0.82)
		"missile":
			# Angled naval cruise missile (Klub-S / Bastion-P)
			_aa_line(img, Vector2(13, 35), Vector2(34, 14), 3.4, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(38, 10), Vector2(35, 19), Vector2(29, 13)]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(18, 30), Vector2(11, 27), Vector2(14, 34)]), 0.88)
			_aa_poly(img, PackedVector2Array([Vector2(18, 30), Vector2(21, 37), Vector2(14, 34)]), 0.88)
			_aa_line(img, Vector2(9, 39), Vector2(13, 35), 1.8, 0.72)
		"torpedo":
			_aa_rrect(img, 25, 24, 14, 4.5, 4.5, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(8, 17), Vector2(14, 24), Vector2(8, 31)]), 0.88)
			_aa_line(img, Vector2(32, 19), Vector2(32, 29), 1.4, 0.55)
			_aa_line(img, Vector2(6, 20), Vector2(6, 28), 1.5, 0.92)
		"cannon":
			# Naval 23mm autocannon turret + muzzle flash
			_aa_rrect(img, 17, 31, 9, 5.5, 3.0, 0.95)
			_aa_line(img, Vector2(21, 27), Vector2(36, 15), 2.5, 1.0)
			_aa_line(img, Vector2(19, 25), Vector2(34, 13), 1.4, 0.82)
			_aa_line(img, Vector2(38, 11), Vector2(42, 8), 1.3, 1.0)
			_aa_line(img, Vector2(39, 14), Vector2(43, 15), 1.2, 0.9)
			_aa_line(img, Vector2(35, 10), Vector2(35, 6), 1.2, 0.9)
		"water_cannon":
			# High-pressure water jet arc + droplets
			_aa_rrect(img, 11, 33, 5, 4.5, 1.5, 0.92)
			_aa_line(img, Vector2(13, 30), Vector2(21, 24), 2.2, 1.0)
			_aa_arc(img, 30, 34, 15.0, -2.35, -0.55, 2.0, 0.95)
			_aa_arc(img, 31, 37, 15.0, -2.25, -0.45, 1.3, 0.78)
			_aa_disk(img, 40, 26, 2.0, 1.0)
			_aa_disk(img, 42, 32, 1.7, 0.9)
		"shield":
			_aa_poly(img, PackedVector2Array([
				Vector2(24, 6), Vector2(39, 12), Vector2(37, 27),
				Vector2(24, 42), Vector2(11, 27), Vector2(9, 12),
			]), 0.96)
			_aa_star(img, 24, 22, 6.5, 2.8, 5, 0.42)
		"star":
			_aa_star(img, 24, 24, 17.5, 7.2, 5, 1.0)
		"flag":
			_aa_line(img, Vector2(11, 8), Vector2(11, 41), 2.0, 1.0)
			_aa_rrect(img, 26, 17, 13.5, 8.5, 1.5, 0.96)
			_aa_star(img, 26, 17, 5.6, 2.3, 5, 0.36)
		"home":
			_aa_poly(img, PackedVector2Array([Vector2(24, 7), Vector2(42, 22), Vector2(6, 22)]), 1.0)
			_aa_rrect(img, 24, 31, 12, 9, 1.5, 0.94)
			_aa_rrect(img, 24, 34, 3.8, 5.5, 1.0, 0.35)
		"hq":
			# Command star inside tactical octagon crest
			_aa_ring(img, 24, 24, 17.0, 1.9, 0.95)
			_aa_star(img, 24, 24, 12.0, 5.0, 5, 1.0)
		"market":
			# Awning + shopfront
			_aa_poly(img, PackedVector2Array([Vector2(9, 12), Vector2(39, 12), Vector2(42, 21), Vector2(6, 21)]), 1.0)
			_aa_rrect(img, 24, 31, 14, 9, 1.5, 0.9)
			_aa_rrect(img, 24, 33, 5.0, 5.0, 1.0, 0.35)
		"clinic":
			# Medical cross inside rounded badge
			_aa_rrect_outline(img, 24, 24, 16, 16, 5.0, 1.8, 0.92)
			_aa_rrect(img, 24, 24, 10.5, 3.6, 1.2, 1.0)
			_aa_rrect(img, 24, 24, 3.6, 10.5, 1.2, 1.0)
		"school":
			# School pediment + columns
			_aa_poly(img, PackedVector2Array([Vector2(24, 8), Vector2(41, 18), Vector2(7, 18)]), 1.0)
			_aa_line(img, Vector2(9, 38), Vector2(39, 38), 2.0, 1.0)
			for cx in [13.0, 20.5, 27.5, 35.0]:
				_aa_line(img, Vector2(cx, 20), Vector2(cx, 36), 2.1, 0.94)
		"pagoda":
			# Multi-tiered curved Vietnamese pagoda roof
			_aa_line(img, Vector2(24, 6), Vector2(24, 11), 1.6, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 10), Vector2(36, 18), Vector2(12, 18)]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 18), Vector2(41, 27), Vector2(7, 27)]), 0.96)
			_aa_rrect(img, 24, 34, 11, 6.5, 1.0, 0.9)
			_aa_rrect(img, 24, 36, 3.5, 4.0, 1.0, 0.35)
		"lighthouse":
			_aa_poly(img, PackedVector2Array([Vector2(20, 16), Vector2(28, 16), Vector2(32, 41), Vector2(16, 41)]), 0.96)
			_aa_rrect(img, 24, 12, 5.0, 3.8, 1.2, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 5), Vector2(31, 9), Vector2(17, 9)]), 1.0)
			_aa_line(img, Vector2(31, 12), Vector2(42, 9), 1.6, 0.9)
			_aa_line(img, Vector2(31, 13), Vector2(42, 16), 1.5, 0.82)
			_aa_line(img, Vector2(17, 12), Vector2(6, 9), 1.6, 0.9)
			_aa_line(img, Vector2(17, 13), Vector2(6, 16), 1.5, 0.82)
		"oil_rig":
			# Offshore oil production platform: tapered derrick tower, flare boom, deck & battered jacket legs
			_aa_rrect(img, 24.0, 28.0, 13.0, 2.4, 1.0, 1.0)
			_aa_line(img, Vector2(18.5, 26.0), Vector2(22.0, 8.5), 1.6, 1.0)
			_aa_line(img, Vector2(29.5, 26.0), Vector2(26.0, 8.5), 1.6, 1.0)
			_aa_rrect(img, 24.0, 8.0, 3.4, 1.4, 0.8, 1.0)
			_aa_line(img, Vector2(19.6, 22.0), Vector2(27.8, 16.0), 1.0, 0.88)
			_aa_line(img, Vector2(28.4, 22.0), Vector2(20.2, 16.0), 1.0, 0.88)
			_aa_line(img, Vector2(20.6, 15.0), Vector2(26.6, 10.8), 0.95, 0.84)
			_aa_line(img, Vector2(27.4, 15.0), Vector2(21.4, 10.8), 0.95, 0.84)
			_aa_line(img, Vector2(33.5, 26.0), Vector2(41.5, 17.5), 1.4, 0.94)
			_aa_poly(img, PackedVector2Array([
				Vector2(42.5, 11.0), Vector2(44.8, 15.0), Vector2(42.5, 17.2), Vector2(40.2, 15.0),
			]), 1.0)
			_aa_line(img, Vector2(14.5, 30.2), Vector2(11.5, 39.8), 1.8, 0.94)
			_aa_line(img, Vector2(33.5, 30.2), Vector2(36.5, 39.8), 1.8, 0.94)
			_aa_line(img, Vector2(13.6, 33.0), Vector2(35.2, 38.2), 1.1, 0.78)
			_aa_line(img, Vector2(34.4, 33.0), Vector2(12.8, 38.2), 1.1, 0.78)
			_aa_wave(img, 41.0, 6.0, 42.0, 1.5, 1.3, 0.85)
		"dk1":
			# Offshore DK1 steel rig on ocean stilts + helipad
			_aa_rrect(img, 24, 19, 15, 5.0, 1.5, 1.0)
			_aa_rrect(img, 19, 12, 5.0, 3.0, 1.0, 0.92)
			_aa_line(img, Vector2(34, 14), Vector2(34, 7), 1.4, 1.0)
			for sx in [12.0, 20.0, 28.0, 36.0]:
				_aa_line(img, Vector2(sx, 24), Vector2(sx, 39), 1.8, 0.92)
			_aa_line(img, Vector2(12, 26), Vector2(20, 36), 1.1, 0.75)
			_aa_line(img, Vector2(36, 26), Vector2(28, 36), 1.1, 0.75)
			_aa_wave(img, 40, 6, 42, 1.5, 1.3, 0.85)
		"port":
			# Harbor bollard + crane + quay
			_aa_line(img, Vector2(8, 36), Vector2(40, 36), 2.4, 1.0)
			_aa_line(img, Vector2(16, 36), Vector2(16, 12), 2.2, 0.96)
			_aa_line(img, Vector2(14, 13), Vector2(36, 13), 2.0, 1.0)
			_aa_line(img, Vector2(33, 13), Vector2(33, 25), 1.4, 0.9)
			_aa_rrect(img, 33, 28, 4.5, 3.2, 1.0, 0.94)
		"map":
			# Tri-fold nautical map
			_aa_poly(img, PackedVector2Array([Vector2(7, 12), Vector2(18, 9), Vector2(18, 36), Vector2(7, 39)]), 0.94)
			_aa_poly(img, PackedVector2Array([Vector2(19, 9), Vector2(29, 13), Vector2(29, 39), Vector2(19, 36)]), 0.78)
			_aa_poly(img, PackedVector2Array([Vector2(30, 13), Vector2(41, 9), Vector2(41, 36), Vector2(30, 39)]), 0.96)
		"gps":
			# Map location pin teardrop
			_aa_disk(img, 24, 18, 10.5, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(14.5, 22), Vector2(33.5, 22), Vector2(24, 41)]), 1.0)
			_erase_disk(img, 24, 18, 4.2)
		"tablet":
			_aa_rrect_outline(img, 24, 24, 13.5, 17.0, 3.2, 2.0, 1.0)
			_aa_rrect(img, 24, 21, 9.5, 10.5, 1.2, 0.35)
			_aa_disk(img, 24, 36.5, 1.6, 1.0)
		"camera", "photo":
			_aa_rrect(img, 24, 26, 16.5, 11.0, 3.2, 0.96)
			_aa_poly(img, PackedVector2Array([Vector2(16, 15), Vector2(19, 10), Vector2(29, 10), Vector2(32, 15)]), 0.98)
			_erase_disk(img, 24, 26, 6.2)
			_aa_ring(img, 24, 26, 5.2, 1.6, 1.0)
			_aa_disk(img, 35, 20, 1.6, 0.45)
		"settings":
			# Precision 8-tooth mechanical gear
			_aa_ring(img, 24, 24, 11.5, 3.2, 1.0)
			for i in range(8):
				var ang := float(i) * TAU / 8.0
				var p0 := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 12.5
				var p1 := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 17.2
				_aa_line(img, p0, p1, 2.4, 1.0)
			_erase_disk(img, 24, 24, 5.5)
		"save":
			# Floppy disk save icon
			_aa_poly(img, PackedVector2Array([
				Vector2(9, 9), Vector2(34, 9), Vector2(39, 14),
				Vector2(39, 39), Vector2(9, 39),
			]), 0.96)
			_aa_rrect(img, 23, 14, 7.0, 4.2, 1.0, 0.35)
			_aa_rrect(img, 24, 31, 9.5, 6.0, 1.2, 0.35)
		"load":
			# Folder open icon
			_aa_poly(img, PackedVector2Array([
				Vector2(7, 13), Vector2(19, 13), Vector2(22, 17),
				Vector2(39, 17), Vector2(39, 37), Vector2(7, 37),
			]), 0.95)
			_aa_line(img, Vector2(10, 23), Vector2(41, 23), 1.5, 0.45)
		"sun":
			_aa_disk(img, 24, 24, 8.2, 1.0)
			for i in range(8):
				var ang := float(i) * TAU / 8.0
				var p0 := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 12.0
				var p1 := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 17.5
				_aa_line(img, p0, p1, 1.7, 1.0)
		"moon":
			_aa_disk(img, 24, 24, 14.0, 1.0)
			_erase_disk(img, 30, 19, 11.5)
		"cloud":
			_aa_disk(img, 17, 28, 7.5, 0.96)
			_aa_disk(img, 25, 22, 9.2, 1.0)
			_aa_disk(img, 33, 28, 6.8, 0.96)
			_aa_rrect(img, 25, 31, 12, 4.5, 3.0, 0.98)
		"rain":
			_aa_disk(img, 17, 21, 6.2, 0.96)
			_aa_disk(img, 25, 16, 7.8, 1.0)
			_aa_disk(img, 33, 21, 5.8, 0.96)
			_aa_rrect(img, 25, 24, 11, 3.5, 2.5, 0.98)
			for rx in [15.0, 23.0, 31.0]:
				_aa_line(img, Vector2(rx + 2, 31), Vector2(rx - 1, 39), 1.6, 0.92)
		"storm":
			_aa_disk(img, 17, 19, 6.0, 0.92)
			_aa_disk(img, 25, 15, 7.5, 0.96)
			_aa_disk(img, 33, 19, 5.6, 0.92)
			_aa_rrect(img, 25, 22, 10.5, 3.2, 2.2, 0.95)
			_aa_poly(img, PackedVector2Array([
				Vector2(26, 25), Vector2(18, 34), Vector2(24, 34),
				Vector2(20, 42), Vector2(31, 31), Vector2(25, 31),
			]), 1.0)
		"wind":
			_aa_line(img, Vector2(7, 17), Vector2(32, 17), 1.8, 1.0)
			_aa_arc(img, 32, 13, 4.0, -PI * 0.5, PI * 0.5, 1.7, 1.0)
			_aa_line(img, Vector2(7, 25), Vector2(37, 25), 1.8, 0.96)
			_aa_arc(img, 37, 29, 4.0, -PI * 0.5, PI * 0.5, 1.7, 0.96)
			_aa_line(img, Vector2(11, 33), Vector2(27, 33), 1.7, 0.88)
		"clock":
			_aa_ring(img, 24, 24, 16.0, 2.0, 1.0)
			_aa_line(img, Vector2(24, 24), Vector2(24, 13), 1.9, 1.0)
			_aa_line(img, Vector2(24, 24), Vector2(32, 27), 1.8, 0.94)
			_aa_disk(img, 24, 24, 2.0, 1.0)
		"walk":
			_aa_disk(img, 25, 10, 4.0, 1.0)
			_aa_line(img, Vector2(24, 15), Vector2(22, 27), 2.3, 1.0)
			_aa_line(img, Vector2(24, 18), Vector2(32, 23), 1.7, 0.95)
			_aa_line(img, Vector2(23, 18), Vector2(15, 24), 1.7, 0.9)
			_aa_line(img, Vector2(22, 27), Vector2(30, 39), 2.0, 1.0)
			_aa_line(img, Vector2(22, 27), Vector2(15, 39), 2.0, 0.95)
		"swim":
			_aa_wave(img, 34, 6, 42, 2.2, 1.7, 0.92)
			_aa_wave(img, 25, 8, 40, 2.2, 1.7, 1.0)
			_aa_wave(img, 16, 12, 36, 1.8, 1.5, 0.82)
		"sit":
			# Person relaxing in chair
			_aa_disk(img, 18, 11, 3.8, 1.0)
			_aa_line(img, Vector2(18, 16), Vector2(18, 28), 2.3, 1.0)
			_aa_line(img, Vector2(18, 28), Vector2(31, 28), 2.2, 1.0)
			_aa_line(img, Vector2(31, 28), Vector2(33, 39), 2.0, 1.0)
			_aa_line(img, Vector2(12, 19), Vector2(12, 39), 1.7, 0.78)
			_aa_line(img, Vector2(12, 32), Vector2(28, 32), 1.7, 0.78)
		"sleep":
			# Bed + moon
			_aa_line(img, Vector2(7, 34), Vector2(7, 18), 2.0, 1.0)
			_aa_line(img, Vector2(41, 34), Vector2(41, 25), 2.0, 1.0)
			_aa_line(img, Vector2(7, 31), Vector2(41, 31), 2.4, 1.0)
			_aa_rrect(img, 14, 26, 4.5, 2.6, 1.8, 0.95)
			_aa_rrect(img, 29, 26, 9.5, 3.2, 2.2, 0.92)
			_aa_disk(img, 34, 13, 4.5, 0.95)
			_erase_disk(img, 36.5, 11.5, 3.8)
		"fish":
			_aa_poly(img, PackedVector2Array([
				Vector2(14, 24), Vector2(24, 15), Vector2(38, 24), Vector2(24, 33),
			]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(15, 24), Vector2(7, 16), Vector2(7, 32)]), 0.94)
			_aa_disk(img, 32, 22, 1.8, 0.35)
		"guitar":
			# Acoustic guitar angled
			_aa_disk(img, 17, 31, 8.2, 0.98)
			_aa_disk(img, 23, 25, 5.8, 0.96)
			_aa_line(img, Vector2(26, 22), Vector2(39, 9), 2.1, 1.0)
			_aa_rrect(img, 39, 9, 2.8, 2.8, 1.0, 1.0)
			_erase_disk(img, 19, 29, 2.6)
		"volleyball":
			_aa_ring(img, 24, 24, 16.0, 2.0, 1.0)
			_aa_arc(img, 24, 40, 18.0, -2.25, -0.90, 1.5, 0.92)
			_aa_arc(img, 9, 15, 18.0, -0.35, 1.10, 1.5, 0.92)
			_aa_arc(img, 39, 15, 18.0, 2.05, 3.45, 1.5, 0.92)
		"phone":
			_aa_arc(img, 28, 20, 14.0, 2.0, 3.6, 3.0, 1.0)
			_aa_rrect(img, 16, 13, 3.8, 4.2, 1.8, 1.0)
			_aa_rrect(img, 34, 33, 4.2, 3.8, 1.8, 1.0)
			_aa_arc(img, 26, 22, 10.0, -1.2, -0.2, 1.4, 0.85)
			_aa_arc(img, 26, 22, 15.0, -1.25, -0.15, 1.4, 0.72)
		"radio":
			# Tactical walkie-talkie / radio waves
			_aa_rrect(img, 24, 28, 8.5, 11.5, 2.5, 0.96)
			_aa_line(img, Vector2(19, 16), Vector2(19, 7), 1.8, 1.0)
			_aa_rrect(img, 24, 22, 5.5, 3.2, 1.0, 0.35)
			_aa_line(img, Vector2(20, 30), Vector2(28, 30), 1.2, 0.35)
			_aa_line(img, Vector2(20, 34), Vector2(28, 34), 1.2, 0.35)
		"warning":
			_aa_poly(img, PackedVector2Array([Vector2(24, 7), Vector2(42, 39), Vector2(6, 39)]), 1.0)
			_aa_line(img, Vector2(24, 18), Vector2(24, 29), 2.1, 0.25)
			_aa_disk(img, 24, 34.5, 2.0, 0.25)
		"check":
			_aa_line(img, Vector2(10, 25), Vector2(19, 34), 2.8, 1.0)
			_aa_line(img, Vector2(19, 34), Vector2(38, 13), 2.8, 1.0)
		"close":
			_aa_line(img, Vector2(12, 12), Vector2(36, 36), 2.6, 1.0)
			_aa_line(img, Vector2(36, 12), Vector2(12, 36), 2.6, 1.0)
		"exit":
			_aa_line(img, Vector2(10, 9), Vector2(24, 9), 2.0, 0.92)
			_aa_line(img, Vector2(10, 9), Vector2(10, 39), 2.0, 0.92)
			_aa_line(img, Vector2(10, 39), Vector2(24, 39), 2.0, 0.92)
			_aa_line(img, Vector2(19, 24), Vector2(38, 24), 2.3, 1.0)
			_aa_line(img, Vector2(31, 17), Vector2(38, 24), 2.3, 1.0)
			_aa_line(img, Vector2(31, 31), Vector2(38, 24), 2.3, 1.0)
		"arrow_up":
			_aa_line(img, Vector2(24, 38), Vector2(24, 11), 2.6, 1.0)
			_aa_line(img, Vector2(13, 22), Vector2(24, 11), 2.6, 1.0)
			_aa_line(img, Vector2(35, 22), Vector2(24, 11), 2.6, 1.0)
		"arrow_down":
			_aa_line(img, Vector2(24, 10), Vector2(24, 37), 2.6, 1.0)
			_aa_line(img, Vector2(13, 26), Vector2(24, 37), 2.6, 1.0)
			_aa_line(img, Vector2(35, 26), Vector2(24, 37), 2.6, 1.0)
		"arrow_left":
			_aa_line(img, Vector2(37, 24), Vector2(11, 24), 2.6, 1.0)
			_aa_line(img, Vector2(22, 13), Vector2(11, 24), 2.6, 1.0)
			_aa_line(img, Vector2(22, 35), Vector2(11, 24), 2.6, 1.0)
		"arrow_right":
			_aa_line(img, Vector2(11, 24), Vector2(37, 24), 2.6, 1.0)
			_aa_line(img, Vector2(26, 13), Vector2(37, 24), 2.6, 1.0)
			_aa_line(img, Vector2(26, 35), Vector2(37, 24), 2.6, 1.0)
		"pause":
			_aa_rrect(img, 16.5, 24, 4.0, 13.0, 1.5, 1.0)
			_aa_rrect(img, 31.5, 24, 4.0, 13.0, 1.5, 1.0)
		"play":
			_aa_poly(img, PackedVector2Array([Vector2(14, 10), Vector2(39, 24), Vector2(14, 38)]), 1.0)
		"fast_forward":
			_aa_poly(img, PackedVector2Array([Vector2(8, 12), Vector2(24, 24), Vector2(8, 36)]), 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(24, 12), Vector2(40, 24), Vector2(24, 36)]), 1.0)
		"user":
			_aa_disk(img, 24, 15, 7.0, 1.0)
			_aa_poly(img, PackedVector2Array([
				Vector2(10, 39), Vector2(12, 29), Vector2(18, 25),
				Vector2(30, 25), Vector2(36, 29), Vector2(38, 39),
			]), 0.96)
		"soldier":
			# Military helmet + visor + shoulders
			_aa_disk(img, 24, 17, 9.5, 1.0)
			_aa_rrect(img, 24, 20, 11.5, 2.5, 1.2, 0.98)
			_aa_rrect(img, 24, 25, 6.2, 3.8, 2.0, 0.78)
			_aa_poly(img, PackedVector2Array([
				Vector2(10, 40), Vector2(13, 31), Vector2(35, 31), Vector2(38, 40),
			]), 0.94)
		"gift":
			_aa_rrect(img, 24, 29, 13.5, 10.0, 2.0, 0.95)
			_aa_rrect(img, 24, 19, 15.5, 3.2, 1.2, 1.0)
			_aa_line(img, Vector2(24, 16), Vector2(24, 39), 2.0, 0.42)
			_aa_ring(img, 19, 13, 3.6, 1.4, 1.0)
			_aa_ring(img, 29, 13, 3.6, 1.4, 1.0)
		"fuel":
			_aa_rrect(img, 20, 26, 10.0, 13.0, 2.2, 0.96)
			_aa_rrect(img, 20, 19, 6.5, 4.0, 1.0, 0.35)
			_aa_line(img, Vector2(30, 18), Vector2(36, 22), 1.8, 0.96)
			_aa_line(img, Vector2(36, 22), Vector2(36, 35), 1.8, 0.96)
			_aa_line(img, Vector2(36, 35), Vector2(31, 35), 1.8, 0.96)
		"battery":
			_aa_rrect_outline(img, 22, 24, 14.0, 9.5, 2.2, 1.9, 0.96)
			_aa_rrect(img, 38.5, 24, 2.2, 4.2, 1.0, 1.0)
			_aa_rrect(img, 14, 24, 3.0, 5.2, 0.8, 1.0)
			_aa_rrect(img, 22, 24, 3.0, 5.2, 0.8, 1.0)
			_aa_rrect(img, 30, 24, 3.0, 5.2, 0.8, 0.88)
		"depth":
			_aa_wave(img, 12, 8, 40, 1.8, 1.5, 0.92)
			_aa_line(img, Vector2(24, 17), Vector2(24, 38), 2.4, 1.0)
			_aa_line(img, Vector2(16, 30), Vector2(24, 38), 2.4, 1.0)
			_aa_line(img, Vector2(32, 30), Vector2(24, 38), 2.4, 1.0)
		"speed":
			_aa_arc(img, 24, 30, 16.0, PI, TAU, 2.2, 0.94)
			_aa_line(img, Vector2(24, 30), Vector2(34, 18), 2.2, 1.0)
			_aa_disk(img, 24, 30, 3.0, 1.0)
		"light":
			_aa_disk(img, 24, 19, 8.8, 1.0)
			_aa_rrect(img, 24, 31, 4.8, 4.5, 1.2, 0.92)
			_aa_line(img, Vector2(20, 38), Vector2(28, 38), 1.8, 0.9)
		"horn":
			_aa_poly(img, PackedVector2Array([
				Vector2(10, 21), Vector2(18, 21), Vector2(33, 12),
				Vector2(33, 36), Vector2(18, 27), Vector2(10, 27),
			]), 0.98)
			_aa_arc(img, 34, 24, 6.0, -0.8, 0.8, 1.5, 0.92)
			_aa_arc(img, 34, 24, 10.5, -0.85, 0.85, 1.4, 0.78)
		"eye":
			_aa_arc(img, 24, 33, 18.0, -2.35, -0.80, 2.1, 1.0)
			_aa_arc(img, 24, 15, 18.0, 0.80, 2.35, 2.1, 1.0)
			_aa_ring(img, 24, 24, 6.0, 1.9, 1.0)
			_aa_disk(img, 24, 24, 2.6, 1.0)
		"chat":
			_aa_rrect(img, 24, 21, 15.5, 10.5, 5.0, 0.96)
			_aa_poly(img, PackedVector2Array([Vector2(14, 30), Vector2(22, 30), Vector2(11, 39)]), 0.96)
			_aa_disk(img, 18, 21, 1.8, 0.32)
			_aa_disk(img, 24, 21, 1.8, 0.32)
			_aa_disk(img, 30, 21, 1.8, 0.32)
		"clipboard":
			_aa_rrect_outline(img, 24, 26, 12.5, 14.0, 2.2, 1.8, 0.96)
			_aa_rrect(img, 24, 11, 5.5, 2.8, 1.2, 1.0)
			_aa_line(img, Vector2(17, 21), Vector2(31, 21), 1.5, 0.92)
			_aa_line(img, Vector2(17, 27), Vector2(31, 27), 1.5, 0.92)
			_aa_line(img, Vector2(17, 33), Vector2(26, 33), 1.5, 0.88)
		"book":
			_aa_rrect(img, 16, 24, 8.0, 13.0, 2.0, 0.94)
			_aa_rrect(img, 32, 24, 8.0, 13.0, 2.0, 0.84)
			_aa_line(img, Vector2(24, 11), Vector2(24, 37), 1.5, 0.35)
		"lock":
			_aa_arc(img, 24, 19, 7.5, PI, TAU, 2.1, 0.96)
			_aa_rrect(img, 24, 30, 11.5, 9.0, 2.2, 1.0)
			_aa_disk(img, 24, 29, 2.2, 0.3)
		"heart":
			_aa_disk(img, 17, 18, 7.8, 1.0)
			_aa_disk(img, 31, 18, 7.8, 1.0)
			_aa_poly(img, PackedVector2Array([Vector2(10.5, 22), Vector2(37.5, 22), Vector2(24, 39)]), 1.0)
		"bolt":
			_aa_poly(img, PackedVector2Array([
				Vector2(27, 6), Vector2(12, 26), Vector2(22, 26),
				Vector2(19, 42), Vector2(36, 21), Vector2(25, 21),
			]), 1.0)
		"island":
			# Tropical island mound + palm + sea
			_aa_arc(img, 24, 38, 14.0, PI, TAU, 4.5, 0.92)
			_aa_line(img, Vector2(24, 26), Vector2(22, 13), 1.9, 0.96)
			_aa_line(img, Vector2(22, 13), Vector2(12, 16), 1.7, 1.0)
			_aa_line(img, Vector2(22, 13), Vector2(33, 15), 1.7, 1.0)
			_aa_line(img, Vector2(22, 13), Vector2(16, 9), 1.5, 0.94)
			_aa_line(img, Vector2(22, 13), Vector2(30, 9), 1.5, 0.94)
			_aa_wave(img, 39, 6, 42, 1.5, 1.4, 0.85)
		"sos":
			# Maritime rescue lifebuoy ring
			_aa_ring(img, 24, 24, 13.5, 4.2, 1.0)
			_aa_line(img, Vector2(24, 7), Vector2(24, 14), 2.0, 0.35)
			_aa_line(img, Vector2(24, 34), Vector2(24, 41), 2.0, 0.35)
			_aa_line(img, Vector2(7, 24), Vector2(14, 24), 2.0, 0.35)
			_aa_line(img, Vector2(34, 24), Vector2(41, 24), 2.0, 0.35)
		"coffee":
			_aa_rrect(img, 21, 27, 10.0, 9.0, 2.5, 0.96)
			_aa_arc(img, 32, 27, 5.2, -PI * 0.5, PI * 0.5, 1.9, 0.96)
			_aa_line(img, Vector2(12, 39), Vector2(32, 39), 1.8, 0.9)
			_aa_line(img, Vector2(18, 14), Vector2(19, 9), 1.4, 0.85)
			_aa_line(img, Vector2(24, 14), Vector2(25, 9), 1.4, 0.85)
		"wardrobe":
			# Uniform tunic / shirt silhouette
			_aa_poly(img, PackedVector2Array([
				Vector2(17, 10), Vector2(24, 15), Vector2(31, 10),
				Vector2(41, 17), Vector2(37, 25), Vector2(33, 22),
				Vector2(33, 39), Vector2(15, 39), Vector2(15, 22),
				Vector2(11, 25), Vector2(7, 17),
			]), 0.96)
		"trophy":
			_aa_poly(img, PackedVector2Array([
				Vector2(13, 10), Vector2(35, 10), Vector2(32, 24),
				Vector2(24, 28), Vector2(16, 24),
			]), 1.0)
			_aa_arc(img, 13, 16, 5.0, PI * 0.5, PI * 1.5, 1.6, 0.92)
			_aa_arc(img, 35, 16, 5.0, -PI * 0.5, PI * 0.5, 1.6, 0.92)
			_aa_line(img, Vector2(24, 27), Vector2(24, 36), 2.4, 0.96)
			_aa_rrect(img, 24, 38, 8.5, 2.4, 1.0, 1.0)
		"fire":
			_aa_poly(img, PackedVector2Array([
				Vector2(24, 7), Vector2(34, 20), Vector2(35, 31),
				Vector2(29, 39), Vector2(19, 39), Vector2(13, 31), Vector2(15, 21),
			]), 0.96)
			_aa_disk(img, 24, 32, 5.0, 0.42)
		"sound":
			_aa_poly(img, PackedVector2Array([
				Vector2(9, 19), Vector2(17, 19), Vector2(27, 11),
				Vector2(27, 37), Vector2(17, 29), Vector2(9, 29),
			]), 1.0)
			_aa_arc(img, 28, 24, 6.0, -0.85, 0.85, 1.7, 0.95)
			_aa_arc(img, 28, 24, 11.0, -0.95, 0.95, 1.6, 0.82)
		"joystick":
			_aa_ring(img, 24, 24, 16.0, 1.9, 0.92)
			_aa_disk(img, 24, 24, 6.2, 1.0)
			_aa_line(img, Vector2(24, 10), Vector2(24, 14), 1.5, 0.9)
			_aa_line(img, Vector2(24, 34), Vector2(24, 38), 1.5, 0.9)
			_aa_line(img, Vector2(10, 24), Vector2(14, 24), 1.5, 0.9)
			_aa_line(img, Vector2(34, 24), Vector2(38, 24), 1.5, 0.9)
		"chart":
			_aa_rrect(img, 13, 31, 3.5, 7.0, 1.0, 0.9)
			_aa_rrect(img, 24, 24, 3.5, 14.0, 1.0, 1.0)
			_aa_rrect(img, 35, 27, 3.5, 11.0, 1.0, 0.95)
			_aa_line(img, Vector2(7, 39), Vector2(41, 39), 1.6, 0.9)
		"door":
			_aa_rrect_outline(img, 24, 24, 11.0, 16.0, 1.5, 2.0, 0.96)
			_aa_disk(img, 30, 25, 2.0, 1.0)
		"cook":
			_aa_rrect(img, 24, 29, 13.0, 8.5, 2.5, 0.96)
			_aa_line(img, Vector2(9, 20), Vector2(39, 20), 2.2, 1.0)
			_aa_line(img, Vector2(19, 15), Vector2(19, 10), 1.5, 0.85)
			_aa_line(img, Vector2(29, 15), Vector2(29, 10), 1.5, 0.85)
		"leaf":
			_aa_poly(img, PackedVector2Array([
				Vector2(12, 36), Vector2(13, 18), Vector2(24, 9),
				Vector2(37, 11), Vector2(35, 26), Vector2(25, 36),
			]), 0.96)
			_aa_line(img, Vector2(10, 38), Vector2(31, 17), 1.7, 0.35)
		"ice":
			# Snowflake / ice crystal
			for i in range(3):
				var ang := float(i) * PI / 3.0
				var d := Vector2(cos(ang), sin(ang)) * 15.0
				_aa_line(img, Vector2(24, 24) - d, Vector2(24, 24) + d, 1.7, 1.0)
			_aa_disk(img, 24, 24, 3.0, 1.0)
		"land":
			# Landing pad H + downward arrow
			_aa_line(img, Vector2(10, 38), Vector2(38, 38), 2.2, 1.0)
			_aa_line(img, Vector2(24, 9), Vector2(24, 30), 2.3, 1.0)
			_aa_line(img, Vector2(16, 22), Vector2(24, 30), 2.3, 1.0)
			_aa_line(img, Vector2(32, 22), Vector2(24, 30), 2.3, 1.0)
		"truck":
			# 6x6 military cargo truck side profile (canvas canopy + cab + 3 tandem/front axles)
			_aa_rrect(img, 16.5, 20.5, 11.5, 7.5, 2.2, 0.94)
			_aa_line(img, Vector2(12, 14), Vector2(12, 26), 1.0, 0.55)
			_aa_line(img, Vector2(21, 14), Vector2(21, 26), 1.0, 0.55)
			_aa_poly(img, PackedVector2Array([
				Vector2(29.5, 28.0), Vector2(29.5, 16.5), Vector2(36.5, 16.5),
				Vector2(39.0, 22.0), Vector2(43.0, 23.0), Vector2(43.0, 28.5),
			]), 0.98)
			_aa_poly(img, PackedVector2Array([
				Vector2(31.5, 22.5), Vector2(31.5, 18.2), Vector2(35.6, 18.2), Vector2(37.2, 22.5),
			]), 0.34)
			_aa_rrect(img, 24.0, 29.5, 19.0, 3.0, 1.2, 1.0)
			for wx in [11.0, 21.5, 36.5]:
				_erase_disk(img, wx, 34.5, 4.9)
				_aa_ring(img, wx, 34.5, 3.5, 1.4, 1.0)
				_aa_disk(img, wx, 34.5, 1.2, 0.92)
		"sprint":
			# Dynamic sprinting figure leaning forward + 3 tactical speed lines
			_aa_line(img, Vector2(6, 16), Vector2(15, 16), 1.4, 0.82)
			_aa_line(img, Vector2(4, 23), Vector2(14, 23), 1.5, 0.90)
			_aa_line(img, Vector2(7, 30), Vector2(14, 30), 1.3, 0.78)
			_aa_disk(img, 33.5, 10.5, 3.8, 1.0)
			_aa_line(img, Vector2(30.5, 16.0), Vector2(23.5, 25.5), 2.4, 1.0)
			_aa_line(img, Vector2(30.0, 17.0), Vector2(36.0, 20.5), 1.7, 0.96)
			_aa_line(img, Vector2(36.0, 20.5), Vector2(40.5, 16.5), 1.6, 0.96)
			_aa_line(img, Vector2(29.5, 17.5), Vector2(22.5, 18.5), 1.7, 0.90)
			_aa_line(img, Vector2(22.5, 18.5), Vector2(18.5, 23.0), 1.6, 0.88)
			_aa_line(img, Vector2(23.5, 25.5), Vector2(33.5, 29.0), 2.1, 1.0)
			_aa_line(img, Vector2(33.5, 29.0), Vector2(37.5, 39.0), 2.0, 1.0)
			_aa_line(img, Vector2(23.5, 25.5), Vector2(19.0, 33.5), 2.1, 0.95)
			_aa_line(img, Vector2(19.0, 33.5), Vector2(11.5, 37.5), 1.9, 0.94)
		"binoculars":
			# Dual-tube naval optical binoculars with focus bridge and objective lens reflections
			_aa_poly(img, PackedVector2Array([
				Vector2(11.0, 11.0), Vector2(19.5, 11.0), Vector2(21.5, 29.5), Vector2(6.5, 29.5),
			]), 0.94)
			_aa_poly(img, PackedVector2Array([
				Vector2(28.5, 11.0), Vector2(37.0, 11.0), Vector2(41.5, 29.5), Vector2(26.5, 29.5),
			]), 0.94)
			_aa_rrect(img, 15.2, 10.5, 4.4, 2.5, 1.2, 1.0)
			_aa_rrect(img, 32.8, 10.5, 4.4, 2.5, 1.2, 1.0)
			_aa_rrect(img, 24.0, 17.5, 5.5, 2.6, 1.0, 0.98)
			_aa_rrect(img, 24.0, 23.5, 4.5, 2.2, 1.0, 0.88)
			_aa_disk(img, 24.0, 17.5, 2.6, 1.0)
			_aa_disk(img, 14.0, 31.0, 8.2, 1.0)
			_aa_disk(img, 34.0, 31.0, 8.2, 1.0)
			_aa_disk(img, 14.0, 31.0, 5.4, 0.28)
			_aa_disk(img, 34.0, 31.0, 5.4, 0.28)
			_aa_arc(img, 14.0, 31.0, 3.3, -2.55, -1.35, 1.1, 0.96, 1.0, 10)
			_aa_arc(img, 34.0, 31.0, 3.3, -2.55, -1.35, 1.1, 0.96, 1.0, 10)
		"warehouse":
			# Logistics warehouse gable roof + open loading bay + stacked cargo crates
			_aa_poly(img, PackedVector2Array([
				Vector2(24, 7), Vector2(43, 18), Vector2(43, 21), Vector2(5, 21), Vector2(5, 18),
			]), 1.0)
			_aa_rrect(img, 24, 30, 16.0, 10.0, 1.2, 0.94)
			_aa_rrect(img, 24, 31.5, 11.0, 8.5, 1.0, 0.28)
			_aa_line(img, Vector2(13.5, 24.0), Vector2(34.5, 24.0), 1.2, 0.88)
			_aa_rrect(img, 19.0, 36.2, 4.0, 3.0, 0.8, 0.98)
			_aa_rrect(img, 29.0, 36.2, 4.0, 3.0, 0.8, 0.96)
			_aa_rrect(img, 24.0, 29.5, 4.2, 2.8, 0.8, 1.0)
			_aa_line(img, Vector2(24.0, 27.2), Vector2(24.0, 31.8), 0.9, 0.45)
			_aa_line(img, Vector2(19.0, 33.8), Vector2(19.0, 38.6), 0.9, 0.45)
			_aa_line(img, Vector2(29.0, 33.8), Vector2(29.0, 38.6), 0.9, 0.45)
			_aa_line(img, Vector2(6, 40.5), Vector2(42, 40.5), 1.5, 0.92)
		"dog":
			# Phu Quoc island dog silhouette: alert pointed ears, snout, collar, seated body & curled tail
			_aa_poly(img, PackedVector2Array([
				Vector2(15.0, 13.5), Vector2(12.5, 6.5), Vector2(19.0, 11.0),
			]), 1.0)
			_aa_poly(img, PackedVector2Array([
				Vector2(21.0, 12.0), Vector2(23.5, 6.5), Vector2(26.0, 13.5),
			]), 0.94)
			_aa_disk(img, 18.0, 16.5, 5.6, 1.0)
			_aa_rrect(img, 11.8, 17.8, 4.5, 2.8, 1.8, 0.98)
			_aa_disk(img, 8.2, 16.6, 1.4, 0.42)
			_erase_disk(img, 16.2, 15.2, 1.25)
			_aa_poly(img, PackedVector2Array([
				Vector2(16.0, 21.5), Vector2(24.5, 21.5), Vector2(33.5, 29.5),
				Vector2(34.5, 39.5), Vector2(16.5, 39.5), Vector2(15.0, 30.0),
			]), 0.96)
			_aa_line(img, Vector2(16.0, 22.8), Vector2(24.2, 22.8), 1.35, 0.45)
			_aa_line(img, Vector2(18.5, 31.0), Vector2(18.5, 40.0), 2.1, 1.0)
			_aa_line(img, Vector2(24.0, 32.0), Vector2(24.0, 40.0), 1.9, 0.92)
			_aa_rrect(img, 17.5, 40.2, 3.0, 1.5, 1.0, 1.0)
			_aa_rrect(img, 32.0, 40.2, 3.8, 1.6, 1.0, 0.96)
			_aa_arc(img, 35.5, 25.5, 6.0, -1.85, 0.65, 1.85, 1.0, 1.0, 14)
		"cctv":
			# Wall-mounted security CCTV camera: bracket plate, swivel arm, hooded body, lens & LED
			_aa_rrect(img, 7.5, 25.0, 2.4, 8.5, 1.2, 0.96)
			_aa_line(img, Vector2(9.5, 25.0), Vector2(15.5, 25.0), 1.7, 0.92)
			_aa_line(img, Vector2(15.5, 25.0), Vector2(19.5, 21.0), 1.7, 0.94)
			_aa_disk(img, 15.5, 25.0, 2.2, 1.0)
			_aa_poly(img, PackedVector2Array([
				Vector2(13.5, 12.0), Vector2(40.5, 18.5), Vector2(38.0, 27.5), Vector2(11.5, 21.2),
			]), 1.0)
			_aa_line(img, Vector2(14.5, 11.2), Vector2(42.5, 17.8), 1.35, 0.96)
			_aa_poly(img, PackedVector2Array([
				Vector2(37.5, 19.8), Vector2(42.5, 21.2), Vector2(40.8, 27.5), Vector2(36.0, 26.2),
			]), 0.88)
			_erase_disk(img, 39.2, 23.6, 2.0)
			_aa_ring(img, 39.2, 23.6, 2.3, 0.85, 0.98)
			_aa_disk(img, 20.5, 16.4, 1.35, 0.35)
			_aa_line(img, Vector2(15.5, 36.5), Vector2(39.5, 36.5), 1.0, 0.45)
			_aa_arc(img, 39.2, 23.6, 6.2, 0.15, 1.25, 1.1, 0.78, 0.9, 10)
		"rank_star":
			# VPA military shoulder board (epaulette) with 5-point star & rank stripe
			_aa_poly(img, PackedVector2Array([
				Vector2(24.0, 6.5), Vector2(35.0, 12.5), Vector2(35.0, 41.5),
				Vector2(13.0, 41.5), Vector2(13.0, 12.5),
			]), 0.96)
			_aa_poly(img, PackedVector2Array([
				Vector2(24.0, 9.2), Vector2(32.5, 14.0), Vector2(32.5, 39.0),
				Vector2(15.5, 39.0), Vector2(15.5, 14.0),
			]), 0.28)
			_aa_disk(img, 24.0, 12.8, 1.7, 1.0)
			_aa_star(img, 24.0, 23.5, 6.8, 2.9, 5, 1.0)
			_aa_rrect(img, 24.0, 34.5, 7.6, 1.9, 0.8, 1.0)
		"promotion":
			# Ascending rank promotion emblem: radiant 5-point star above double upward chevrons
			_aa_star(img, 24.0, 15.5, 7.6, 3.2, 5, 1.0)
			_aa_line(img, Vector2(11.0, 10.5), Vector2(14.5, 12.2), 1.2, 0.85)
			_aa_line(img, Vector2(37.0, 10.5), Vector2(33.5, 12.2), 1.2, 0.85)
			_aa_line(img, Vector2(9.5, 18.0), Vector2(13.2, 17.5), 1.1, 0.78)
			_aa_line(img, Vector2(38.5, 18.0), Vector2(34.8, 17.5), 1.1, 0.78)
			_aa_line(img, Vector2(12.0, 31.5), Vector2(24.0, 23.8), 2.3, 1.0)
			_aa_line(img, Vector2(24.0, 23.8), Vector2(36.0, 31.5), 2.3, 1.0)
			_aa_line(img, Vector2(12.0, 39.5), Vector2(24.0, 31.8), 2.3, 0.92)
			_aa_line(img, Vector2(24.0, 31.8), Vector2(36.0, 39.5), 2.3, 0.92)
		"hug":
			# Warm family embrace: two leaning figures + small heart accent above
			_aa_disk(img, 21.5, 10.5, 3.1, 1.0)
			_aa_disk(img, 26.5, 10.5, 3.1, 1.0)
			_aa_poly(img, PackedVector2Array([
				Vector2(18.6, 11.8), Vector2(29.4, 11.8), Vector2(24.0, 17.6),
			]), 1.0)
			_aa_disk(img, 16.5, 22.0, 4.1, 0.98)
			_aa_disk(img, 31.5, 22.0, 4.1, 0.98)
			_aa_poly(img, PackedVector2Array([
				Vector2(9.0, 39.5), Vector2(10.5, 28.5), Vector2(17.5, 26.5),
				Vector2(24.0, 29.0), Vector2(23.2, 39.5),
			]), 0.94)
			_aa_poly(img, PackedVector2Array([
				Vector2(39.0, 39.5), Vector2(37.5, 28.5), Vector2(30.5, 26.5),
				Vector2(24.0, 29.0), Vector2(24.8, 39.5),
			]), 0.94)
			_aa_arc(img, 24.0, 31.5, 8.2, 0.15, PI - 0.15, 2.0, 1.0, 1.0, 14)
		_:
			# Fallback tactical diamond reticle
			_aa_ring(img, 24, 24, 12.0, 1.8, 0.92)
			_aa_disk(img, 24, 24, 4.0, 1.0)
