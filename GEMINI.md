# GEMINI.md — Quy Tắc Hệ Thống & Hiệu Năng iOS Metal (Trường Sa: Chỉ Huy Trưởng `v6.0.1`)

> **Dự án:** Trường Sa: Chỉ Huy Trưởng (`C:\TruongSaCommander_Godot4`)  
> **Phiên bản hiện tại:** **`v6.0.1`**  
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
  Xuất ra [truong_sa_navmesh.tres](file:///C:/TruongSaCommander_Godot4/scenes/world/truong_sa_navmesh.tres) (`3,268` đỉnh / `4,624` đa giác).

---

## 2. Quy Tắc Bất Biến Hiệu Năng Metal iOS & Chuẩn Trải Nghiệm V6.0 (60 FPS Guardrails)

### 2.1. Ánh Sáng Ngoài Trời, Nội Thất Cô Lập & 0 `LightmapGI`
- **Đúng 1 `DirectionalLight3D` ngoài trời (`directional_shadow_max_distance <= 110m`):**
  - Dùng duy nhất 1 `DirectionalLight3D` (`SHADOW_PARALLEL_2_SPLITS`, `95m` ở mức chất lượng thấp / `110m` mức chuẩn) kết hợp `WorldEnvironment` (`atmospheric_sky.gdshader` + `ambient_light_sky_contribution = 0.62`).
  - **Ngoài trời tuyệt đối 0 `OmniLight3D`/`SpotLight3D` bật mặc định.** Toàn bộ đèn cổng Sở Chỉ Huy, đèn công trường & hồ quang hàn tại xưởng Molniya, đèn đỉnh & màn hình radar Tháp ATC 4 tầng, đèn trực thăng `EC225ModelBuilder`, đèn hàng hải đều dùng vật liệu emissive/unshaded. Chỉ cho phép đèn tầm ngắn **tắt mặc định** (`visible = false`) bên trong cabin đi bộ liền mạch của `CSB 8002` (tầng Buồng Lái `Y = 13.65m` & khoang trong) và `DK1/15` (chỉ bật khi Thủ Trưởng ở trong cabin).
  - Tắt đổ bóng (`cast_shadow = SHADOW_CASTING_SETTING_OFF`) trên các tàu poly cao, cả 3 trực thăng `EC225ModelBuilder`, toàn bộ NPC (`LivingIslandAI` + 6 thợ xưởng `NavalDockyard` + 2 KSV Không Lưu Tháp ATC), hạt bọt/tia lửa `GPUParticles3D`, kính 360° Tháp ATC, mặt biển và chi tiết nhỏ.
- **0 `LightmapGI` — Chuẩn Nội Thất Cô Lập (`InteriorStage`) & Cách Ly Layer 1/2:**
  - **Không dùng `LightmapGI`.** Toàn bộ 22 nội thất cô lập được nạp tại `InteriorStage` (`Y = -180m`) qua `InteriorManager`, sử dụng `InteriorVisualUtils` kết hợp 1–2 đèn động mềm cục bộ và ẩn hoàn toàn ngoại thất + `DirectionalLight3D` khi ở trong phòng.
  - **2 phòng dùng cơ chế cách ly Visual Layer 1 / Layer 2** (`InteriorManager._uses_live_layer_isolation`):
    - **`uav_ops` (#21):** Giữ đảo thật, đại dương và `UAV-01` sống trên Layer 1 cho Live Video Feed; phòng điều hành, Thủ Trưởng và NPC trực chỉ render trên Layer 2.
    - **`commander_home` (#1):** Giữ Quân Cảng & đại dương sống trên Layer 1 (đồng bộ khí quyển không bị sương đáy biển ở `Y = -180m`) cho 1 `SubViewport` nhẹ (`512×288`, `MSAA_DISABLED`, `positional_shadow_atlas_size = 0`, cập nhật `15 Hz`) chiếu trực tiếp qua 2 cửa sổ mặt Nam kèm hiệu ứng parallax mượt `±0.9m`, dọn sạch trong `_exit_tree()`.

### 2.2. Ánh Sáng AgX, Vật Liệu Matte PBR & 5 Cấp Độ Sóng Biển Đồng Bộ 1:1
- **Tonemapping & Phơi sáng (`main_world.gd` + `GameState.gd`):**
  - `tonemap_mode = 4` (`Environment.TONE_MAPPER_AGX`), `tonemap_exposure = 1.05`
  - Nắng đỉnh trưa `light_energy = 1.48` / ánh trăng đêm `0.46`
  - `ambient_light_energy`: ngày `0.48` / hoàng hôn `0.42` / đêm `0.36`; `glow_bloom = 0.0` ban ngày (`0.04` ban đêm).
- **Matte PBR cho toàn bộ công trình, trực thăng & tàu chiến ngoài trời:**
  - `roughness = 0.72–0.84`, `metallic_specular = 0.16–0.24` — giữ chất sơn hải quân, bê tông, thép thật, không bóng nhựa.
- **5 Cấp Độ Sóng Biển (`GameState.wave_scale_level` `0..4`) đồng bộ tuyệt đối CPU <-> GPU + Chắn Sóng Quân Cảng 1:1:**
  - 5 cấp: `0` Êm Ả (`0.35x`), `1` Sóng Nhẹ (`0.65x`), `2` Tiêu Chuẩn (`1.00x`), `3` Sóng Lớn (`1.55x`), `4` Biển Động (`2.15x`), kẹp biên độ an toàn `[0.18m, 4.20m]` (`u_wave_height : hint_range(0.0, 4.5)`), chuyển cấp mượt `~1.2s`.
  - Bộ giới hạn độ dốc Trochoidal (`sum(Q*k*A) <= 0.72`), đảo ngược dịch ngang Gerstner 1 bước (`sample_wave_height`), vùng chắn sóng `harbor_calm` (`0.24` trong đê chắn sóng Quân Cảng & Cảng Dân Sự -> `1.0` ngoài khơi) và chuẩn hóa bọt đỉnh sóng (`h_norm = v_wave_y / max(u_wave_height, 0.65)`, `whitecap <= 0.78`) khớp 1:1 giữa [OceanPhysics.gd](file:///C:/TruongSaCommander_Godot4/autoload/OceanPhysics.gd) và [gerstner_ocean.gdshader](file:///C:/TruongSaCommander_Godot4/shaders/gerstner_ocean.gdshader) — **0 đỉnh sóng xoắn ngược, 0 bão hòa mạng nhện/hố đen, 0 tràn cầu cảng** ngay cả ở Cấp 4 Bão `4.20m`.

### 2.3. Ngân Sách Draw Call, Batching CPU & Dung Lượng `.ipa`
- **Ngân sách Draw Calls 3D ngoài trời:** Luôn giữ **`< 300 3D Draw Calls`** trên mọi góc máy gameplay (đo thực tế GPU Vulkan `v6.0.1`: `32–207 3D DC`; `ATCTowerBuilder` `11 DC < 14`, `EC225ModelBuilder` `5 DC < 7`, `NavalDockyard` gộp 100% thiết bị tĩnh mới).
- **Batch tĩnh bằng CPU (`0` GPU readback) & Bảo vệ Kính Trong Suốt:**
  - Gộp hình khối tĩnh bằng `WorldBuilderUtils.batch_static_meshes` / `SurfaceTool` cached `ArrayMesh` (kính trong suốt 360° Tháp ATC, vọng gác Sở Chỉ Huy và cửa sổ sống bắt buộc gắn `set_meta("no_batch", true)` để không bị gộp mất độ trong suốt).
- **Gộp đối tượng lặp bằng `MultiMeshInstance3D`:** Cây xanh, cỏ, cọc bích, khối Tetrapod, đèn đường băng, tiểu cảnh bờ biển, hàng rào song sắt Sở Chỉ Huy bắt buộc dùng `MultiMeshInstance3D`.
- **Điều hướng NPC & LOD:** **84 NPC** `LivingIslandAI` (gồm 4 chiến sĩ vệ binh `hq_guard_1..4` tại Sở Chỉ Huy với 2 lính gác cổng `(±5.20, 2.52, -202.25)` nằm trọn trên NavMesh) dùng `NavigationServer3D` theo NavMesh nướng offline; 6 kỹ sư xưởng `NavalDockyard` (`< 95m`) và 2 KSV Không Lưu Tháp ATC (`< 60m`) dùng `HumanoidRigHelper` không cần NavMesh, zero-allocation trong `_process`/`_physics_process`.
- **Ngân sách dung lượng:** Nén VRAM `ETC2/ASTC` (`import_etc2_astc=true`), âm thanh tổng hợp PCM thuần GDScript (`0 MB` file nặng, mưa lọc noise tự nhiên không xung sine, máy tàu diesel `+5 dB` tròn bội chu kỳ sóng cơ bản), giữ tổng `.ipa` **`< 58 MB`**.

### 2.4. Zero Unicode Emoji Trên iOS
- **Tuyệt đối không dùng bất kỳ ký tự Unicode emoji nào** (kể cả ký hiệu biểu tượng hay mũi tên non-ASCII như `→`, `↔`) trong mọi file `.gd` của UI, HUD, Minimap, Tablet, nhãn 3D hay Toast thông báo.
- Mọi biểu tượng bắt buộc lấy từ Autoload **`UIIcons`** (`res://autoload/UIIcons.gd`, **94** icon vector/procedural); ký tự mũi tên trong chuỗi chỉ dùng ASCII (`->`, `<->`).

### 2.5. Cảm Ứng Đa Điểm Đặc Thù Từng Phương Tiện & Safe-Area Landscape iOS
- **Safe-Area & Vùng chạm (`844×390` & `812×375` tai thỏ 47pt):** Mọi HUD tương tác tôn trọng `DisplayServer.get_display_safe_area()`, tự thu gọn đáp ứng khi `safe_w < 860` (`>= 12px` khe ngang cạnh `HeadingTape`, `>= 10px` khe dọc trên `RudderHelmControl`), nút chạm tối thiểu **`>= 44pt`**, khung nền đặt `MOUSE_FILTER_IGNORE`, giữ `pointing/emulate_touch_from_mouse=false`.
- **Chuẩn xử lý `InputEventScreenTouch`/`InputEventScreenDrag` trên iPhone thật:** Mọi widget cảm ứng tùy biến (`EOTThrottleSlider`, `RudderHelmControl`, `ArchipelagoMapCanvas`, `VehicleHUD`) bắt buộc xử lý sự kiện cảm ứng thực trong `_input(event)` (hit-test `get_global_rect().has_point(...)`, lọc `device != DEVICE_ID_EMULATION`), tuyệt đối không dựa vào `_gui_input()` cho cảm ứng iOS.
- **Ẩn hoàn toàn Joystick 4 hướng khi lái phương tiện (`vehicle` / `submarine`), CHỈ hiện lại khi bật *Đi Dạo Khoang* (`onboard_walk`) trên `CSB 8002`:**
  - **Xe Jeep UAZ-469 & Xuồng CQ-01 (`VehicleHUD`):** Cụm 2 nút rẽ đa chạm `TRÁI` / `PHẢI` (`>= 72×68pt`) + chỉ báo góc vô-lăng ở góc dưới-trái, cụm bàn đạp đa chạm `PHANH / LÙI` & `GA` ở góc dưới-phải; ẩn cả 2 cụm ở chế độ trực thăng `EC-225`.
  - **Tàu `CSB 8002` & Tàu ngầm `Kilo 636` (`CSB8002HUD` / `SubmarineHUD`):** Cần ga `EOTThrottleSlider` bên trái (gạt về `STOP 0%` hủy tự lái vô điều kiện) + bánh lái đa chạm `RudderHelmControl` (`-35°..+35°`, 3 nút `TRÁI / GIỮA 0° / PHẢI`, tự reset neutral khi kích hoạt tự lái) ở góc dưới-phải + 2 nút riêng `Chạy GPS` & `Neo Cảng`.
  - **Camera tự động bám đuôi mượt:** Mọi phương tiện dùng `lerp_angle` tự động xoay `_orbit_yaw` về sau đuôi sau `1.35s` thả tay (`2.0s` cho `EC-225`); riêng Buồng Lái `CSB 8002` mở xoay trọn 360° (`wrapf(..., -PI, PI)`).

---

## 3. Quy Ước Kỹ Thuật, CI/CD & Đồng Bộ Tài Liệu

- **Khóa phiên bản Godot CI:** `4.7.2-stable` khớp tuyệt đối giữa Windows cục bộ và runner `macos-latest` ([build-ios-ipa.yml](file:///C:/TruongSaCommander_Godot4/.github/workflows/build-ios-ipa.yml)).
- **iOS Unsigned Export (`export_presets.cfg`):** Bắt buộc giữ **`application/app_store_team_id="UNSIGNED01"`** cùng **`application/export_project_only=true`** trong [export_presets.cfg](file:///C:/TruongSaCommander_Godot4/export_presets.cfg).
- **SideStore Source (`apps.json`):** Mọi bản phát hành gắn tag `v*` tự động dựng GitHub Release đính kèm `TruongSaCommander-<ver>.ipa` và cập nhật `apps.json` qua `scripts/update_apps_json.py`.
- **Âm Thanh & Lưu Game:** `AudioManager` tổng hợp PCM thuần GDScript (giải phóng sạch trong `_exit_tree()` -> `0` ObjectDB leak); `SaveManager` tự lưu JSON (`user://truongsa_save.json`, bảo toàn `wave_scale_level` với mặc định `2` cho save cũ v4/v5, hỗ trợ lưu an toàn trên tầng 4 Tháp ATC, khuôn viên Sở Chỉ Huy và khu xưởng Zone B Molniya).
- **Quy tắc chống lỗi thời tài liệu (Doc Sync Guardrail):** Bắt buộc rà soát và cập nhật đồng bộ cả **`GEMINI.md`** và **`PROJECT_CONTEXT.md`** ở bước chốt mọi bản Release (`v*.*.*`) **trước khi** gắn `git tag` và đẩy lên GitHub.
