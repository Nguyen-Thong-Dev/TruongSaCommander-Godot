# GEMINI.md — Quy Tắc Hệ Thống & Hiệu Năng iOS Metal (Trường Sa: Chỉ Huy Trưởng `v5.0.1`)

> **Dự án:** Trường Sa: Chỉ Huy Trưởng (`C:\TruongSaCommander_Godot4`)  
> **Phiên bản hiện tại:** **`v5.0.1`** (mã nguồn chốt tại commit `bd8e1c8`)  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`) — Renderer `mobile` (`Metal` trên iOS, `Vulkan` trên Windows)  
> **Physics:** `Jolt Physics`  
> **Shell cục bộ:** Windows PowerShell 5.1 — **bắt buộc dùng `; if ($?) { ... }`, tuyệt đối không dùng `&&`**  
> **Mục tiêu:** 60 FPS ổn định trên iPhone (Metal Native, Landscape Safe-Area), `.ipa` unsigned `< 58 MB` biên dịch tự động qua GitHub Actions + SideStore.

---

## 1. Đường Dẫn Công Cụ & Quy Trình Xác Minh Bắt Buộc

- **Godot CLI cục bộ (Windows):**
  - Bản chính: `C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe`
  - Bản gốc dự phòng: `C:\Users\Administrator\Downloads\Godot_v4.7.2-stable_win64_console.exe`
- **Bảo vệ dự án cũ:** **Không sửa/xóa** bất kỳ file nào thuộc dự án web cũ `C:\SSN189BachDang`. Dự án web chỉ dùng để tham khảo thiết kế ban đầu.
- **Lệnh kiểm tra bắt buộc sau mọi chỉnh sửa script/shader/scene (PowerShell 5.1):**
  ```powershell
  & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import; if ($?) { & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 3 }
  ```
  Phải đạt **0 lỗi** GDScript, shader, tài nguyên, scene và **0 ObjectDB leak** trước khi commit.
- **Lệnh nướng lại NavMesh offline khi thay đổi địa hình/công trình trên đảo:**
  ```powershell
  & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh
  ```
  Xuất ra [truong_sa_navmesh.tres](file:///C:/TruongSaCommander_Godot4/scenes/world/truong_sa_navmesh.tres).

---

## 2. Quy Tắc Bất Biến Hiệu Năng Metal iOS & Trải Nghiệm V5.0.1 (60 FPS Guardrails)

### 2.1. Ánh Sáng Ngoài Trời, Nội Thất Cô Lập & 0 `LightmapGI`
- **Đúng 1 `DirectionalLight3D` ngoài trời (`directional_shadow_max_distance <= 110m`):**
  - Dùng duy nhất 1 `DirectionalLight3D` (`SHADOW_PARALLEL_2_SPLITS`, `95m` ở mức chất lượng thấp / `110m` mức chuẩn) kết hợp `WorldEnvironment` (`atmospheric_sky.gdshader` + `ambient_light_sky_contribution = 0.62`).
  - **Ngoài trời tuyệt đối 0 `OmniLight3D`/`SpotLight3D` bật mặc định.** Mọi đèn cột, đèn hàng hải, đèn chân đài đều dùng vật liệu phát sáng emissive. Chỉ cho phép đèn tầm ngắn **tắt mặc định** (`visible = false`) bên trong cabin đi bộ liền mạch của `CSB 8002` và `DK1/15` (chỉ bật khi Thủ Trưởng ở trong cabin).
  - Tắt đổ bóng (`cast_shadow = SHADOW_CASTING_SETTING_OFF`) trên các tàu poly cao, 56 NPC, cầu vồng 3D, mặt biển và chi tiết nhỏ.
- **0 `LightmapGI` — Chuẩn Nội Thất Cô Lập (`InteriorStage`):**
  - **Không dùng `LightmapGI`.** Toàn bộ 22 nội thất cô lập được nạp tại `InteriorStage` (`Y = -180m`) qua `InteriorManager`, sử dụng `InteriorVisualUtils` kết hợp 1–2 đèn động mềm cục bộ và ẩn hoàn toàn ngoại thất + `DirectionalLight3D` khi ở trong phòng.
  - Riêng phòng điều hành `uav_ops` (#21) dùng cơ chế cách ly **Visual Layer 1 / Layer 2** để giữ đảo thật, đại dương và `UAV-01` sống trên Layer 1 cho Live Video Feed, trong khi phòng `uav_ops`, Thủ Trưởng và NPC phòng trực chỉ render trên Layer 2.

### 2.2. Ánh Sáng AgX & Vật Liệu Matte PBR Chuẩn Màn Hình iPhone
- **Tonemapping & Phơi sáng (`main_world.gd` + `GameState.gd`):**
  - `tonemap_mode = 4` (`Environment.TONE_MAPPER_AGX`)
  - `tonemap_exposure = 1.05`
  - Nắng đỉnh trưa `light_energy = 1.48` / ánh trăng đêm `0.46`
  - `ambient_light_energy`: ngày `0.48` / hoàng hôn `0.42` / đêm `0.36` (bù sáng phản xạ mặt đất ven biển `ambient_light_color`, không để bóng đêm đen bệt)
  - `glow_bloom = 0.0` vào ban ngày (`0.04` vào ban đêm để giữ hình ảnh trong trẻo, không lóa sương mù).
- **Matte PBR cho toàn bộ công trình & tàu chiến ngoài trời:**
  - `roughness = 0.72–0.84`, `metallic_specular = 0.16–0.24` — tuyệt đối không để bề mặt sơn tàu, bê tông hay thép bóng loáng như nhựa.

### 2.3. Ngân Sách Draw Call, Batching CPU & Dung Lượng `.ipa`
- **Ngân sách Draw Calls ngoài trời:** Luôn giữ **`< 300 Draw Calls`** trên mọi góc nhìn ngoài trời (mức đo thực tế `v5.0.1`: `57–282 DC`).
- **Batch tĩnh bằng CPU (`0` GPU readback):** Gộp toàn bộ hình khối tĩnh kiến trúc, cầu cảng, thân tàu và trận địa bằng `WorldBuilderUtils.batch_static_meshes` / `SurfaceTool` cached `ArrayMesh` (mỗi lớp tàu lớn chỉ tiêu tốn ~6–16 Draw Calls).
- **Gộp đối tượng lặp bằng `MultiMeshInstance3D`:** Cây xanh (Bàng Vuông, Phong Ba, Phi Lao), cỏ, cọc bích, khối Tetrapod, đèn đường băng, tiểu cảnh bờ biển bắt buộc dùng `MultiMeshInstance3D`.
- **Điều hướng NPC & LOD:** 56 NPC dùng `NavigationServer3D` / `NavigationAgent3D` theo NavMesh nướng offline ([truong_sa_navmesh.tres](file:///C:/TruongSaCommander_Godot4/scenes/world/truong_sa_navmesh.tres)), giảm tần suất cập nhật theo khoảng cách và giữ zero-allocation trong `_physics_process`.
- **Ngân sách dung lượng:** Bật nén VRAM `ETC2/ASTC` (`import_etc2_astc=true`), giữ texture hợp lý (`<= 1024²` hero, `<= 512²` prop), âm thanh tổng hợp PCM thuần GDScript (0 MB file nặng) để giữ tổng `.ipa` **`< 58 MB`** (dư địa lớn dưới trần `< 150 MB` của SideStore).

### 2.4. Zero Unicode Emoji Trên iOS
- **Tuyệt đối không dùng bất kỳ ký tự Unicode emoji nào** (kể cả ký hiệu biểu tượng hay mũi tên non-ASCII như `→`, `↔`) trong mọi file `.gd` của UI, HUD, Minimap, Tablet, nhãn 3D hay Toast thông báo (iOS font hệ thống / Godot fallback dễ vỡ ký tự hoặc lệch baseline).
- Mọi biểu tượng bắt buộc lấy từ Autoload **`UIIcons`** (`res://autoload/UIIcons.gd`, 92 icon vector/procedural); ký tự mũi tên trong chuỗi chỉ dùng ASCII (`->`, `<->`).

### 2.5. Cảm Ứng Đa Điểm & Safe-Area Landscape iOS
- **Safe-Area & Kích thước nút chạm:** Mọi HUD tương tác phải tôn trọng `DisplayServer.get_display_safe_area()` (tránh Dynamic Island / tai thỏ và thanh Home Indicator), vùng chạm nút tối thiểu **`>= 44pt`**, toàn bộ khung nền HUD đặt `MOUSE_FILTER_IGNORE` để không cản cử chỉ vuốt xoay camera.
- **Đa điểm thật (`InputEventScreenTouch` / `InputEventScreenDrag`):** Mọi nút giữ đồng thời với Joystick trái hoặc xoay camera phải (như `Ga`/`Phanh`, `+ALT`/`-ALT`, lái tàu/máy bay/UAV) **bắt buộc** xử lý trực tiếp qua `InputEventScreenTouch` theo `event.index` — **không phụ thuộc `BaseButton.button_down` đơn chạm**.
- Giữ `pointing/emulate_touch_from_mouse=false` trong `project.godot` để không sinh sự kiện chạm trùng lặp trên desktop/iOS.

---

## 3. Quy Ước Kỹ Thuật, CI/CD & Đồng Bộ Tài Liệu

- **Khóa phiên bản Godot CI:** `4.7.2-stable` khớp tuyệt đối giữa máy Windows cục bộ và runner `macos-latest` trên GitHub Actions ([build-ios-ipa.yml](file:///C:/TruongSaCommander_Godot4/.github/workflows/build-ios-ipa.yml)).
- **iOS Unsigned Export (`export_presets.cfg`):**
  - Bắt buộc giữ **`application/app_store_team_id="UNSIGNED01"`** cùng **`application/export_project_only=true`** trong [export_presets.cfg](file:///C:/TruongSaCommander_Godot4/export_presets.cfg) để Godot CLI xuất `.xcodeproj` sạch không báo thiếu Team ID; sau đó bước `xcodebuild` trên CI tự ghi đè `DEVELOPMENT_TEAM="" CODE_SIGNING_ALLOWED=NO` để đóng gói `.ipa` unsigned cho SideStore/AltStore mà không cần tài khoản Apple Developer trả phí.
- **SideStore Source (`apps.json`):** Mọi bản phát hành gắn tag `v*` hoặc chạy `workflow_dispatch` đều tự động tạo GitHub Release đính kèm `TruongSaCommander-<ver>.ipa` và cập nhật `apps.json` (`version`, `date`, `downloadURL`, `size` chính xác theo byte) qua `scripts/update_apps_json.py`.
- **Âm Thanh & Lưu Game:** `AudioManager` tổng hợp PCM thuần GDScript (dừng và giải phóng sạch stream trong `_exit_tree()` để đạt `0` ObjectDB leak); `SaveManager` tự lưu JSON (`user://truongsa_save.json`) khi ngủ, khi rời nội thất và khi iOS chuyển nền (`NOTIFICATION_APPLICATION_PAUSED`).
- **Quy tắc chống lỗi thời tài liệu (Doc Sync Guardrail):** Bắt buộc rà soát và cập nhật đồng bộ cả 2 file **`GEMINI.md`** và **`PROJECT_CONTEXT.md`** ở bước chốt mọi bản Release (`v*.*.*`) **trước khi** gắn `git tag` và đẩy lên GitHub.
