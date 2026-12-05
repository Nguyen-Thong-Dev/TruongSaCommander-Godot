# GEMINI.md — Quy Tắc Hệ Thống & Hiệu Năng iOS Metal (Trường Sa: Chỉ Huy Trưởng `v6.2.0`)

> **Dự án:** Trường Sa: Chỉ Huy Trưởng (`C:\TruongSaCommander_Godot4`)  
> **Phiên bản hiện tại:** **`v6.2.0`**  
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
- **Lệnh nướng lại NavMesh offline & kiểm thử on-demand (`scenes/debug/qa_harness.gd`):**
  ```powershell
  & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh
  ```
  Xuất ra [truong_sa_navmesh.tres](file:///C:/TruongSaCommander_Godot4/scenes/world/truong_sa_navmesh.tres) (`268.1 KB`; `3,577` đỉnh / `5,046` đa giác). Toàn bộ công cụ QA (`--bake-navmesh`, `--capture-*`, `--benchmark-*`, `--verify-*`) đã tách khỏi `main_world.gd` sang `scenes/debug/qa_harness.gd` (`QAHarness`) và chỉ được nạp khi có cờ CLI tương ứng (`0` chi phí runtime ở bản phát hành).

---

## 2. Quy Tắc Bất Biến Hiệu Năng Metal iOS & Chuẩn Trải Nghiệm V6.0 (60 FPS Guardrails)

### 2.1. Ánh Sáng Ngoài Trời, Nội Thất Cô Lập & 0 `LightmapGI`
- **Đúng 1 `DirectionalLight3D` ngoài trời (`directional_shadow_max_distance <= 110m`):**
  - Dùng duy nhất 1 `DirectionalLight3D` (`SHADOW_PARALLEL_2_SPLITS`, `95m` ở mức chất lượng thấp / `110m` mức chuẩn) kết hợp `WorldEnvironment` (`atmospheric_sky.gdshader` + `ambient_light_sky_contribution = 0.62`).
  - **Ngoài trời tuyệt đối 0 `OmniLight3D`/`SpotLight3D` bật mặc định.** Toàn bộ đèn cổng Sở Chỉ Huy, đèn công trường & hồ quang hàn tại xưởng Molniya, đèn đỉnh/đèn xoay lưỡng dụng trắng-xanh lá & màn hình FIDS/radar sống Tháp ATC 4 tầng (`512×256 @ 2 Hz`, `0` SubViewport), đèn đường băng `09/27`, đèn ngưỡng xanh/cuối đỏ, đèn Stop Bar đỏ-xanh, 2 cụm đèn góc hạ cánh `PAPI-4`, 2 đèn đỉnh ống gió `Windsock`, 4 đèn pha Công Viên Bóng Chuyền Ven Biển Nam `(-116.0, 2.52, -125.0)`, 13 đèn đường & 4 đèn pha chòi gác Lữ Đoàn HQĐB 147, đèn trực thăng `EC225ModelBuilder`, đèn hàng hải đều dùng vật liệu emissive/unshaded. Chỉ cho phép đèn tầm ngắn **tắt mặc định** (`visible = false`) bên trong cabin đi bộ liền mạch của `CSB 8002` (tầng Buồng Lái `Y = 13.65m` & khoang trong) và `DK1/15` (chỉ bật khi Thủ Trưởng ở trong cabin).
  - Tắt đổ bóng (`cast_shadow = SHADOW_CASTING_SETTING_OFF`) trên các tàu poly cao, cả 3 trực thăng `EC225ModelBuilder`, toàn bộ NPC (`LivingIslandAI` + 6 thợ xưởng `NavalDockyard` + 2 KSV Không Lưu Tháp ATC), hạt bọt/tia lửa `GPUParticles3D`, kính 360° Tháp ATC, mặt biển và chi tiết nhỏ.
- **0 `LightmapGI` — Chuẩn Nội Thất Cô Lập (`InteriorStage`) & Cách Ly Layer 1/2:**
  - **Không dùng `LightmapGI`.** Toàn bộ **25 nội thất cô lập** được nạp tại `InteriorStage` (`Y = -180m`) qua `InteriorManager`, sử dụng `InteriorVisualUtils` kết hợp 1–2 đèn động mềm cục bộ và ẩn hoàn toàn ngoại thất + `DirectionalLight3D` khi ở trong phòng.
  - **5 phòng dùng cơ chế cách ly Visual Layer 1 / Layer 2** (`InteriorManager._uses_live_layer_isolation`):
    - **`uav_ops` (#21):** Giữ đảo thật, đại dương và `UAV-01` sống trên Layer 1 cho Live Video Feed; phòng điều hành, Thủ Trưởng và NPC trực chỉ render trên Layer 2.
    - **`commander_home` (#1):** Giữ Quân Cảng & đại dương sống trên Layer 1 (đồng bộ khí quyển không bị sương đáy biển ở `Y = -180m`) cho 1 `SubViewport` nhẹ (`512×288`, `MSAA_DISABLED`, `positional_shadow_atlas_size = 0`, cập nhật `15 Hz`) chiếu trực tiếp qua 2 cửa sổ mặt Nam kèm hiệu ứng parallax mượt `±0.9m`, dọn sạch trong `_exit_tree()`.
    - **`bastion_ops` (#23), `s400_ops_nw` (#24) & `s400_ops_ne` (#25):** 3 hầm chỉ huy hỏa lực tên lửa (`0` `WorldEnvironment`, 2 đèn mềm Layer 2 `light_cull_mask = 2`) kết nối sống qua group `missile_defense_simulator` / `marine_base_defense` (radar tường `bastion_ops` hiển thị tọa độ tàu ta `CSB 8002` & `Kilo 636`), dùng 2 `SubViewport` siêu nhẹ (`384×240 @ 8 Hz` live trận địa Layer 1 + radar 2D `10 Hz`, dọn sạch trong `_exit_tree()`), chuyển mượt sang góc nhìn phóng tên lửa thực địa Layer 1 (`InteriorManager.set_external_uav_pilot_view(true/false)` đồng bộ khôi phục âm thanh ngoài trời `AudioManager`, `_far_island_culled = false` và ẩn `DoorThresholdMarkers`).
  - **Chuyển cảnh mượt Ngoài <-> Khoang Nội Thất FPP (`Kilo 636` & `CSB 8002`):** `InteriorManager.enter_building_with_swap()` và `exit_to_vehicle_with_swap()` cho phép đi dạo 5 khoang FPP `Kilo 636 HQ-182` ngay cả khi đang chạy/lặn sâu; trên **`CSB 8002`** đi bộ 360° quanh pháo mũi 76mm & **5 khoang nội thất liền mạch** (CIC với 3 ghế tác chiến 76mm / 23mm / 2 vòi rồng trái-phải độc lập, Phòng Nghỉ, Phòng Ăn, Phòng Hậu Cần, Phòng Máy — khóa cứng 100% đèn nội thất tắt khi ra boong ngoài/đài ngắm CIC/bàn giao Flycam, giảm `_walk_cam.far = 45m` khi vào khoang tầng dưới kín & khôi phục `4500m` khi bước ra), thả/leo **Thang Dây Mạn Trái** (khóa leo xuống khi tàu chạy `> 2.5 m/s`, bám sóng động) & vận hành cần cẩu davit hạ/cẩu **Canô RHIB `CSB 8002-01`** (`3 DC`, `0` đèn động, mớn nước nông `t=1.095`/`1.07`, Thủy Thủ Lái 8 đích bám đuổi `16.5–18.0 m/s` + vòng mạn trái an toàn) cùng **Flycam Hạm Đội** phóng từ pad thoáng thoát cánh quạt `SAR-01` lên `Y >= 11.2m` (Thuyền Phó AI giữ hải trình tự né đảo `120m`, RTH vượt cột radar `34.0m` kèm failsafe `60s` cả 3 pha).

### 2.2. Full HD+ MetalFX, Tản Nhiệt iPhone 13, Ánh Sáng AgX & 5 Cấp Độ Sóng Biển 1:1
- **Độ phân giải Full HD+ MetalFX & Chống khựng biên dịch Metal PSO (`GameState.gd` + `export_presets.cfg`):**
  - Trên iOS Metal (`OS.has_feature("ios") and drv == "metal"` + `RenderingDevice.SUPPORTS_METALFX_SPATIAL`) bật `Viewport.SCALING_3D_MODE_METALFX_SPATIAL` (fallback `BILINEAR` trên PC/Vulkan); preset `0 Mượt` (`0.75` mobile / `MSAA_DISABLED` + `ocean_battery_saver = true`), `1 Cao · Mặc định` (`0.85` mobile Full HD+ / `MSAA_2X` + Ocean Fast Shader trên mobile, tắt trên PC), `2 Tối Đa` (`0.95` mobile / `MSAA_2X` trên mobile, `1.00` / `MSAA_4X` trên PC + `ocean_battery_saver = false`); hỗ trợ chọn `resolution_3d_scale` (`0.65..1.00`) và `fps_cap` (`30`/`60 FPS`).
  - `export_presets.cfg` bật `shader_baker/enabled=true` & `capabilities/performance_gaming_tier=true` giúp loại bỏ khựng biên dịch Metal PSO và kích hoạt Game Mode tản nhiệt trên iPhone 13 A15.
- **Ocean Fast Shader 0 TBDR Flush (`shaders/gerstner_ocean_mobile_fast.gdshader` + `radial_ocean.gd`):**
  - Bản di động tái hiện 1:1 6 sóng Gerstner, chắn sóng Quân Cảng `0.24`, chuẩn hóa bọt Cấp 4 `h_norm`, Langmuir, Kelvin V-wake & Snell's Window nhưng **tuyệt đối không dùng `hint_screen_texture`/`hint_depth_texture`** (loại 100% lệnh copy/flush TBDR mỗi frame trên Metal), kết hợp `RADIAL_SECTORS = 96` trên mobile và `Sky.PROCESS_MODE_REALTIME`.
- **Tonemapping & Phơi sáng (`main_world.gd` + `GameState.gd`):**
  - `tonemap_mode = 4` (`Environment.TONE_MAPPER_AGX`), `tonemap_exposure = 1.05`
  - Nắng đỉnh trưa `light_energy = 1.48` / ánh trăng đêm `0.46`
  - `ambient_light_energy`: ngày `0.48` / hoàng hôn `0.42` / đêm `0.36`; `glow_bloom = 0.0` ban ngày (`0.04` ban đêm).
- **Matte PBR cho toàn bộ công trình, trực thăng & tàu chiến ngoài trời:**
  - `roughness = 0.72–0.84`, `metallic_specular = 0.16–0.24` — giữ chất sơn hải quân, bê tông, thép thật, không bóng nhựa.
- **5 Cấp Độ Sóng Biển (`GameState.wave_scale_level` `0..4`) đồng bộ tuyệt đối CPU <-> GPU + Chắn Sóng Quân Cảng 1:1:**
  - 5 cấp: `0` Êm Ả (`0.35x`), `1` Sóng Nhẹ (`0.65x`), `2` Tiêu Chuẩn (`1.00x`), `3` Sóng Lớn (`1.55x`), `4` Biển Động (`2.15x`), kẹp biên độ an toàn `[0.18m, 4.20m]` (`u_wave_height : hint_range(0.0, 4.5)`), chuyển cấp mượt `~1.2s`.
  - Bộ giới hạn độ dốc Trochoidal (`sum(Q*k*A) <= 0.72`), đảo ngược dịch ngang Gerstner 1 bước (`sample_wave_height`), vùng chắn sóng `harbor_calm` (`0.24` trong đê chắn sóng Quân Cảng & Cảng Dân Sự -> `1.0` ngoài khơi) và chuẩn hóa bọt đỉnh sóng (`h_norm = v_wave_y / max(u_wave_height, 0.65)`, `whitecap <= 0.78`) khớp 1:1 giữa [OceanPhysics.gd](file:///C:/TruongSaCommander_Godot4/autoload/OceanPhysics.gd) và [gerstner_ocean.gdshader](file:///C:/TruongSaCommander_Godot4/shaders/gerstner_ocean.gdshader) — **0 đỉnh sóng xoắn ngược, 0 bão hòa mạng nhện/hố đen, 0 tràn cầu cảng** ngay cả ở Cấp 4 Bão `4.20m`.

### 2.3. Ngân Sách Draw Call, Shadow Atlas VRAM, Batching CPU, Hardware Occluder & Dung Lượng `.ipa`
- **Ngân sách Draw Calls 3D ngoài trời:** Luôn giữ **`< 300 3D Draw Calls`** trên mọi góc máy gameplay (`CSB 8002` ngoại thất **`18 DC < 25`** kèm `ArrayOccluder3D` thân/thượng tầng & hạ `far = 45m` trong Phòng Máy/Hậu Cần; `CSBRhibCano` `3 DC`; `FishingBoatBuilder` `3 DC / 2,638 tris` thay `TauCa.glb` `78,924 tris`; `ATCTowerBuilder` `<= 13 DC < 14` với 2 màn hình CPU `512×256` RGBA8 `1.0 MB` VRAM & Đèn Xoay Lưỡng Dụng Trắng-Xanh Lá; Cảng Hàng Không Lưỡng Dụng `09/27` mở rộng Sân Đỗ Hạng Nặng Đông `X[60..172], Z[-311..-280]` `Y=2.585` `+0 DC`, hệ thống sơn ICAO/Stop Bar/Threshold/PAPI-4/2 Windsock gộp MultiMesh `+5 DC`; `EC225ModelBuilder` `5 DC < 7`; `NavalDockyard` gộp 100% thiết bị tĩnh mới; Khuôn viên Trường Tiểu Học Việt Nam `X[-159.0..-124.5], Z[-244.6..-229.0]` chỉ `+4 DC` nhờ gộp toàn bộ bảng tên/bảng tin vào 1 atlas `1024×512` & 3 Phượng Vĩ/hàng rào MultiMesh; Sân Bóng Chuyền 3v3 Công Viên Ven Biển Nam `(-116.0, 2.52, -125.0)` `+0 DC` batched; Đại nâng cấp Lữ Đoàn HQĐB 147 gộp 7 bảng khẩu hiệu/thi đua vào 1 atlas `1024×1024` & 2 ụ bao cát thành 1 mesh, bảo toàn hành lang tuần tra BTR `>= 2.86m`).
- **Ngân sách VRAM (`< 220 MB`):** Cấu hình Shadow Atlas 16-bit trong `project.godot` (`directional_shadow/size=2048` + `16_bits=true`, `positional_shadow/atlas_size=1024` + `atlas_16_bits=true` cho cả PC & mobile) kéo tổng Texture VRAM từ `221–255 MB` xuống **`< 180 MB`** mà vẫn giữ bóng mềm nội thất sắc nét.
- **Batch tĩnh bằng CPU (`0` GPU readback), Occluder chuẩn CW & Bảo vệ Kính Trong Suốt:**
  - Gộp hình khối tĩnh bằng `WorldBuilderUtils.batch_static_meshes` / `SurfaceTool` cached `ArrayMesh` (kính trong suốt 360° Tháp ATC, kính Buồng Lái `CSB 8002`, vọng gác Sở Chỉ Huy và cửa sổ sống bắt buộc gắn `set_meta("no_batch", true)` để không bị gộp mất độ trong suốt); `ArrayOccluder3D` xuất tam giác chuẩn chiều kim đồng hồ (CW hướng ra ngoài).
- **Gộp đối tượng lặp bằng `MultiMeshInstance3D`:** Cây xanh, cỏ, 25 ghế đá (đồng bộ 25/25 bóng tiếp xúc mặt đất), cọc bích, khối Tetrapod, đèn đường băng, tiểu cảnh bờ biển, hàng rào song sắt Sở Chỉ Huy, hàng rào & 3 cây Phượng Vĩ Trường Tiểu Học bắt buộc dùng `MultiMeshInstance3D`.
- **Điều hướng NPC & LOD theo Camera hoạt động:** **84 NPC** `LivingIslandAI` (gồm 4 chiến sĩ vệ binh `hq_guard_1..4` tại Sở Chỉ Huy với 2 lính gác cổng đứng khít trên 2 bục danh dự solid `(±5.40, 2.582, -199.30)` cách tim Kamaz `3.30m`, 1 lính gác bục tiêu binh Cổng Tây Lữ Đoàn 147 `(151.05, 2.78, -198.35)` + 2 lính tuần tra 4 điểm tiền sảnh thoáng và 6 chiến sĩ phân ca trực ban ngày/báo động tại 3 hầm `bastion_ops`, `s400_ops_nw`, `s400_ops_ne` — giữ nguyên tổng `84` NPC) tính khoảng cách LOD theo **camera đang hoạt động** (đảm bảo NPC luôn hiển thị rõ khi bay Flycam/UAV lại gần), tách nhịp NavMesh/RVO/tách đàn/pose 30 Hz (LOD0) & 12 Hz (LOD1) khỏi `move_and_slide()` 60 Hz cho NPC đang di chuyển (bỏ qua hoàn toàn khi đứng yên/ngồi/tập cố định -> đúng 100% tốc độ, 0 trượt chân) kèm cơ chế tự thoát kẹt tường 2 nhánh zero-alloc trong `island_npc.gd` (`path_desired_distance = 0.85` chạy / `0.48` đi bộ, kéo về NavMesh hoặc né vuông góc `±0.35m` & chốt đích an toàn khi tắc `>= 3` lần); 6 kỹ sư xưởng `NavalDockyard` (`< 95m`) và 2 KSV Không Lưu Tháp ATC (`< 60m`) dùng `HumanoidRigHelper` không cần NavMesh, zero-allocation trong `_process`/`_physics_process`.
- **Ngân sách dung lượng:** Nén VRAM `ETC2/ASTC` (`import_etc2_astc=true`), thay thế toàn bộ `TauCa.glb` bằng `FishingBoatBuilder` và dọn sạch 7 asset mồ côi/thay thế (thư mục `assets/` giảm từ `25.47 MiB` xuống **`20.63 MiB` / `276` tệp** — tiết kiệm `-4.84 MiB`), âm thanh tổng hợp PCM thuần GDScript (`0 MB` file nặng), giữ tổng `.ipa` **`< 58 MB`**.

### 2.4. Zero Unicode Emoji Trên iOS
- **Tuyệt đối không dùng bất kỳ ký tự Unicode emoji nào** (kể cả ký hiệu biểu tượng hay mũi tên non-ASCII như `→`, `↔`) trong mọi file `.gd` của UI, HUD, Minimap, Tablet, nhãn 3D hay Toast thông báo.
- Mọi biểu tượng bắt buộc lấy từ Autoload **`UIIcons`** (`res://autoload/UIIcons.gd`, **94** icon vector/procedural); ký tự mũi tên trong chuỗi chỉ dùng ASCII (`->`, `<->`).

### 2.5. Chuẩn Tay Bấm iPhone 13, Joystick Cố Định Tùy Chỉnh & Safe-Area Landscape iOS
- **Cỡ Giao Diện HUD (`hud_ui_scale`), Safe-Area & 0px Chồng Lấn (`844×390` & `812×375` tai thỏ 47pt):**
  - `GameState.apply_hud_ui_scale()` đặt `get_window().content_scale_factor` (`0.90` Nhỏ / `1.00` Chuẩn PC / **`1.15` Lớn mặc định trên mobile & `--iphone-test`** / `1.30` Rất Lớn — chỉ scale UI 2D, giữ nguyên độ nét 3D), tự động co gọn đáp ứng đảm bảo **`0px` chồng lấn** trên mọi HUD ở cả `1.15x` và `1.30x`.
  - Mọi chữ tối thiểu `12–14 px`, nút cơ bản `48–54 px` (`56–62 px` cho Nhảy/Chào/Tương tác), khung nền đặt `MOUSE_FILTER_IGNORE`, giữ `pointing/emulate_touch_from_mouse=false`.
- **Joystick Cố Định Tùy Chỉnh Trực Tiếp (`ExplorationHUD`, `UAVPilotHUD`, `JoystickCustomizerOverlay`):**
  - Mặc định `joystick_fixed = true`: khóa tâm tại `joystick_offset` trong vùng an toàn góc dưới-trái; chạm trong bán kính `1.45×r` điều khiển Joystick tức thì, chạm bất kỳ vùng trống nào ngoài `1.45×r` (kể cả nửa trái màn hình!) sẽ xoay camera mượt.
  - `JoystickCustomizerOverlay` (`layer = 48`, mở từ cả Menu Chính và Tablet Tab 5) cho phép kéo thả đặt vị trí Joystick trực tiếp, chỉnh cỡ `75%..150%`, đổi Cố Định/Di Động và lưu tức thì vào `user://truongsa_settings.json`.
- **Chuẩn xử lý `InputEventScreenTouch`/`InputEventScreenDrag` & `ScrollContainer` trên iPhone thật:** Mọi widget cảm ứng tùy biến (`EOTThrottleSlider`, `RudderHelmControl`, `ArchipelagoMapCanvas`, `RotatingMinimapControl`, `_btn_cic_fire_23`, `VehicleHUD`, `DefenseFireControlHUD`, `JoystickCustomizerOverlay`, `PerfAnalogHUD`) bắt buộc xử lý sự kiện cảm ứng thực trong `_input(event)` (hit-test `get_global_rect().has_point(...)`, lọc `device != DEVICE_ID_EMULATION`) và đăng ký vào `ExplorationHUD.register_sibling_hud()`, tuyệt đối không dựa vào `_gui_input()` cho cảm ứng iOS. Mọi `ScrollContainer` (`SettingsPanelView`, `WelcomeTitleScreen`, `CommanderTablet` Tab 2/3/4, `DefenseFireControlHUD`, modal `ExplorationHUD`) đặt `scroll_deadzone = 12`, mọi thẻ/nhãn/nút con đặt `MOUSE_FILTER_PASS` và chỉ giữ `MOUSE_FILTER_STOP` trên `HSlider` để vuốt cuộn mượt mà trên màn hình cảm ứng iPhone. Khi mở Photo Mode (`GameState.photo_mode_open == true`), khóa toàn bộ input hành động (`[E]`/`[C]`/`[F]`/`[R]`/`[Space]`/`[G]` & bắn pháo CIC), chỉ giữ xoay camera chụp ảnh.
- **Ẩn hoàn toàn Joystick 4 hướng khi lái phương tiện (`vehicle` / `submarine`), CHỈ hiện lại khi bật *Đi Dạo Khoang* (`onboard_walk`) trên `CSB 8002`:**
  - **Xe Jeep UAZ-469, Xuồng CQ-01 & Canô RHIB `CSB 8002-01` (`VehicleHUD`):** Cụm 2 nút rẽ đa chạm `TRÁI` / `PHẢI` (`88×74pt`) + chỉ báo góc vô-lăng/bánh lái ở góc dưới-trái, cụm bàn đạp đa chạm `PHANH / LÙI` & `GA` (`94×74pt`) ở góc dưới-phải (tự tách 2 hàng `_action_bar` cho 4 nút RHIB trên màn nhỏ, `0px` chồng lấn); ẩn cả 2 cụm ở chế độ trực thăng `EC-225`. Riêng Jeep & RHIB hỗ trợ nút chuyển nhanh sang chế độ **Tài Xế Hùng / Thủy Thủ Lái** dùng chung `ExplorationHUD.set_chauffeur_profile()` (bổ sung nút ngữ cảnh *Cẩu Lên Tàu* khi `can_hoist == true`).
  - **Tàu `CSB 8002` & Tàu ngầm `Kilo 636` (`CSB8002HUD` / `SubmarineHUD`):** Cần ga `EOTThrottleSlider` (`96×244`) bên trái (gạt về `STOP 0%` hủy tự lái vô điều kiện) + bánh lái đa chạm `RudderHelmControl` (`240×102`, giữ cứng `helm_h >= 102px`, `-35°..+35°`, 3 nút `52px` `TRÁI / GIỮA 0° / PHẢI`, tự reset neutral khi kích hoạt tự lái) ở góc dưới-phải + 2 nút riêng `Chạy GPS` & `Neo Cảng` + `SurfaceRadarMini` cập nhật `15 Hz` zero-alloc (`font >= 12px`).
  - **Camera tự động bám đuôi mượt:** Mọi phương tiện dùng `lerp_angle` tự động xoay `_orbit_yaw` về sau đuôi sau `1.35s` thả tay (`2.0s` cho `EC-225`); riêng Buồng Lái `CSB 8002` mở xoay trọn 360° (`wrapf(..., -PI, PI)`).

---

## 3. Quy Ước Kỹ Thuật, CI/CD & Đồng Bộ Tài Liệu

- **Khóa phiên bản Godot CI:** `4.7.2-stable` khớp tuyệt đối giữa Windows cục bộ và runner `macos-latest` ([build-ios-ipa.yml](file:///C:/TruongSaCommander_Godot4/.github/workflows/build-ios-ipa.yml)).
- **iOS Unsigned Export (`export_presets.cfg`):** Bắt buộc giữ **`application/app_store_team_id="UNSIGNED01"`**, **`application/export_project_only=true`**, **`shader_baker/enabled=true`** và **`capabilities/performance_gaming_tier=true`** trong [export_presets.cfg](file:///C:/TruongSaCommander_Godot4/export_presets.cfg).
- **SideStore Source (`apps.json`):** Mọi bản phát hành gắn tag `v*` tự động dựng GitHub Release đính kèm `TruongSaCommander-<ver>.ipa` và cập nhật `apps.json` qua `scripts/update_apps_json.py`.
- **Âm Thanh, Cài Đặt & Lưu Game:** `AudioManager` tổng hợp PCM thuần GDScript (`0` ObjectDB leak, `tanh()` soft-clip pháo 76mm, ramp `1.5ms` cold-launch, kênh kép `_missile_sfx_player_2` chống cắt ramjet, mở âm thanh ngoài trời khi bật Live Cam); `GameState` lưu/đọc cấu hình độc lập bền vững tại `user://truongsa_settings.json` (dùng chung giữa Menu Chính `WelcomeTitleScreen` & Tablet Tab 5 qua `SettingsPanelView`, không bị ghi đè khi bấm Tiếp Tục Save); `SaveManager` tự lưu JSON (`user://truongsa_save.json`, tương thích save cũ v4/v5/v6, hỗ trợ đầy đủ trạng thái `csb_rhib`, chặn ghi đè autosave bằng `suppress_next_exit_autosave` khi `load_game()`, kiểm tra `has_save_file()` trước khi dọn cảnh, hỗ trợ *Lưu & Về Menu Chính* và lưu an toàn trên Tháp ATC, Sở Chỉ Huy, xưởng Zone B Molniya).
- **Quy tắc chống lỗi thời tài liệu (Doc Sync Guardrail):** Bắt buộc rà soát và cập nhật đồng bộ cả **`GEMINI.md`** và **`PROJECT_CONTEXT.md`** ở bước chốt mọi bản Release (`v*.*.*`) **trước khi** gắn `git tag` và đẩy lên GitHub.
