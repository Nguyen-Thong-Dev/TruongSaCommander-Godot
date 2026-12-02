# PROJECT_CONTEXT.md — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 Native)

> **Đường dẫn dự án:** `C:\TruongSaCommander_Godot4`  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)  
> **Repository:** `https://github.com/Nguyen-Thong-Dev/TruongSaCommander-Godot.git`  
> **SideStore Source URL:** `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json`  
> **Trạng thái hiện tại:** **RELEASE `v1.0.0` (Wave 1–6 Hoàn Chỉnh) — Đảo Trường Sa Lớn 3D Metal 60 FPS, 16 PBR `.glb` Assets (`16.3 MB` << `150 MB`, VRAM ETC2/ASTC), 4 Phương Tiện Tự Lái, 20 Nội Thất LightmapGI, 56 NPC 24h + 3 Chiến Sĩ DK1/15, Đại Dương Mở & Rãnh 250m, Màn Hình Chào Đón `v1.0.0` Tại Hiên Gỗ Nhà Đảo Trưởng, Ứng Phó Bão Nhiệt Đới 4 Giai Đoạn + Cầu Vồng 3D, Chuỗi 4 Kiện Quà HQ-561, 8 Tình Huống Dân Vận, 30 Dòng Nhật Ký Đảo Trưởng, 3D Spatial Audio Tổng Hợp & Save/Load Tự Động Toàn Diện**

---

## 1. Kiến Trúc & Cấu Hình Cốt Lõi (`project.godot`)

- **Features:** `4.7`, `Mobile`
- **Renderer:** `mobile` (`rendering/rendering_device/driver.ios="metal"`, Vulkan trên Windows)
- **Physics 3D:** `Jolt Physics`
- **Occlusion Culling:** `rendering/occlusion_culling/use_occlusion_culling=true` (`OccluderInstance3D` + `ArrayOccluder3D` hợp nhất từ toàn bộ công trình Đảo, Cảng, Căn cứ Lữ đoàn 147, Nhà Ở Riêng Đảo Trưởng & Nhà Giàn DK1/15)
- **Metal iOS 60 FPS Guardrails:**
  - **Ngoài trời:** Đúng **1 `DirectionalLight3D`** (`directional_shadow_max_distance = 110.0m`, `0` `OmniLight3D` / `SpotLight3D` — mọi đèn pha, hải đăng, đèn hiên Nhà Đảo Trưởng, đèn báo động, đèn tàu bay và cầu vồng sau bão dùng emissive + shader additive), `cast_shadow = OFF` trên tàu/máy bay/biển/56 NPC, `MultiMeshInstance3D` + `visibility_range_end` trên toàn bộ cây xanh/prop lặp.
  - **Nội thất:** Toàn bộ 20 không gian nội thất được tải động tại `InteriorStage` (`Y = -180.0m`), ẩn hoàn toàn cảnh ngoài trời + `SunLight` + `WorldEnvironment` ngoài trời để `LightmapGI` (`interior=true`, `bounces=2`, `BAKE_QUALITY_LOW`, `denoiser=true`) + 2–4 đèn tĩnh không đổ bóng (`BAKE_STATIC`) & `InteriorWorldEnvironment` chạy riêng biệt ở 60 FPS Metal ổn định, giải phóng sạch (`0` node rò rỉ sau stress test vào/ra liên tiếp 10 phòng).
  - **NPC 3-Tier Metal LOD:** `<45m` (hoặc trong cùng phòng nội thất) cập nhật 60Hz đầy đủ + đạo cụ + bong bóng thoại `<22m`; `45–120m` tiết lưu 15Hz; `>120m` hoặc đang trong tòa nhà khác → ẩn mesh, tắt RVO avoidance, logic 2Hz (zero-allocation trong `_physics_process`).
  - **Dung lượng & VRAM:** Tổng mã nguồn + tài sản dự án chỉ **~16.3 MB** (`< 150 MB` `.ipa`), toàn bộ 9 texture 3D `.webp` bật nén VRAM `compress/mode=2` (`ETC2/ASTC` + mipmaps), âm thanh tổng hợp 100% bằng GDScript (0 MB file âm thanh nặng).
- **Autoloads (7 hệ thống):**
  - `GameState` (`res://autoload/GameState.gd`) — Đồng hồ 24h (`00:00–23:59`, mặc định `06:45`, tốc độ `1x–10x`), 3 trạng thái thời tiết, chỉ số Đảo Trưởng (`⚡ Thể lực`, `⭐ Uy tín`, `❤️ Quân Dân`), kho vật tư/quà đất liền, hệ thống ghim GPS, danh mục **7 Kỳ Quan Trường Sa** & Album Ảnh (`user://photos/`), Cài đặt đồ họa/cảm ứng/âm thanh.
  - `OceanPhysics` (`res://autoload/OceanPhysics.gd`) — Phổ **6 sóng Gerstner** đồng bộ toán học 1:1 với GPU (`sample_wave_height`, `sample_wave_normal`), đường bờ siêu elip Đảo Trường Sa Lớn và tọa độ khu đất Nhà Đảo Trưởng.
  - `InteriorManager` (`res://autoload/InteriorManager.gd`) — Quản lý streaming 20 nội thất (fade `0.25s`, cô lập hoàn toàn ngoài trời/đại dương/mưa/ánh sáng, đồng bộ NPC vào `ActivitySlot`).
  - `IslandCommandManager` (`res://autoload/IslandCommandManager.gd`) — Quản lý toàn quyền **5 Lệnh Chỉ Huy Bộ Đội Trên Đảo** (hiệu ứng 3D tức thì), **5 Lệnh Điều Động Hạm Đội & Không Quân tự hành** (SSN-189, HQ-015, HQ-377, HQ-561, CASA-212, EC-225), và các Thỉnh Nguyện Mở Rộng.
  - `AudioManager` (`res://autoload/AudioManager.gd`) — Hệ thống **3D Spatial Audio** tổng hợp 16-bit PCM `AudioStreamWAV` siêu nhẹ: sóng biển vỗ bờ, gió bão rít, kèn Chào Cờ sáng (`06:15`), còi tàu SSN-189 & HQ-561, tiếng động cơ & còi Jeep UAZ-469, `AudioStreamPlayer3D` gắn trực tiếp lên cánh quạt trực thăng EC-225 & động cơ cánh quạt CASA-212, tiếng Sonar ping & tiếng hát Cá Voi Xanh dưới đáy biển, và tiếng đàn Guitar mộc ấm áp trong Nhà Văn Hóa ban đêm.
  - `IslandLifeEvents` (`res://autoload/IslandLifeEvents.gd`) — Quản lý **Sự kiện Ứng Phó Bão Nhiệt Đới 4 giai đoạn** (gọi 4 tàu cá vào Âu Tàu, HQĐB 147 chằng mái nhà, trực cứu hộ → bão đổ bộ → Cầu Vồng 3D sau bão + thưởng lớn), **Chuỗi phát 4 kiện Quà & Thư Đất Liền HQ-561**, **8 Tình Huống Dân Vận Hữu Cơ (`Sổ Dân Vận`)** (gồm lựa chọn kép tự lái cứu hộ hoặc cử HQ-015/SSN-189 cho tàu cá hỏng máy), đời sống thư giãn (manh mối Kỳ Quan tại Quán Nước, Guitar đêm, Câu cá Cầu Cảng/Âu Tàu), và **30 dòng Nhật Ký Đảo Trưởng** tự động mở khóa.
  - `SaveManager` (`res://autoload/SaveManager.gd`) — Hệ thống Lưu/Tải JSON toàn diện (`user://truongsa_save.json` schema v6): tự động lưu khi ngủ, khi rời bất kỳ tòa nhà nào, khi iOS chuyển nền (`NOTIFICATION_APPLICATION_PAUSED`/`FOCUS_OUT`), và nút Lưu thủ công trên Tablet — khôi phục đồng hồ, thời tiết, vị trí Đảo Trưởng, Xe Jeep UAZ-469, toàn bộ hạm đội (SSN-189, CQ-01, HQ-015, HQ-377, HQ-561, EC-225), 4 trang phục, chỉ số, kho đồ, 7 Kỳ Quan, Album Ảnh, tiến trình Bão/Quà/8 Dân Vận & 30 dòng Nhật Ký.
- **Display & Mobile UX:** `1280×720`, `canvas_items` + `expand`, `window/handheld/orientation=4` (Sensor Landscape), `ETC2/ASTC` enabled, `MSAA 3D = 2x`, `emulate_touch_from_mouse=true`.

---

## 2. Cấu Trúc Thư Mục Dự Án (Release `v1.0.0` · Wave 1–6)

```text
C:\TruongSaCommander_Godot4\
├── project.godot                          # Cấu hình Godot 4.7.2 Metal iOS (v1.0.0), Jolt Physics, 7 Autoloads & Occlusion
├── export_presets.cfg                     # Preset 0: iOS v1.0.0 (unsigned .xcodeproj), Preset 1: Windows Desktop
├── apps.json                              # SideStore / AltStore Source feed (tự cập nhật byte size khi gắn tag v1.0.0)
├── ChayThuGame.bat                        # Phím tắt nhấp đúp chơi thử 1280×720 trên Windows
├── GEMINI.md                              # 6 quy tắc hiệu năng Metal iOS & lệnh kiểm định bắt buộc
├── PROJECT_CONTEXT.md                     # Tài liệu kiến trúc & bản đồ tọa độ (file này)
├── .github/workflows/build-ios-ipa.yml    # CI macOS tự biên dịch .ipa unsigned + Release + cập nhật apps.json
├── autoload/
│   ├── GameState.gd                       # Đồng hồ 24h, thời tiết, ⚡⭐❤️, GPS, 7 Kỳ Quan, Album user://photos/, Cài đặt
│   ├── OceanPhysics.gd                    # 6 sóng Gerstner CPU/GPU, siêu elip đảo & địa hình mẫu
│   ├── InteriorManager.gd                 # Streaming & cô lập 20 nội thất, danh mục 20 cửa ngoài đảo, fade 0.25s, đồng bộ NPC
│   ├── IslandCommandManager.gd            # 5 Lệnh Chỉ Huy Bộ Đội (3D tức thì), 5 Lệnh Hạm Đội & Không Quân, Thỉnh Nguyện
│   ├── AudioManager.gd                    # 3D Spatial Audio tổng hợp 16-bit PCM (Sóng, Gió bão, Kèn, Còi tàu/Jeep, EC-225, CASA-212, Sonar, Cá Voi, Guitar)
│   ├── IslandLifeEvents.gd                # Bão 4 giai đoạn + Cầu Vồng 3D, 4 Quà HQ-561, 8 Dân Vận, Câu cá, Quán nước, 30 dòng Nhật Ký
│   └── SaveManager.gd                     # Auto-save (ngủ, ra phòng, iOS background) & Manual JSON Save/Load toàn bộ Đảo, Jeep & Hạm đội
├── shaders/
│   ├── atmospheric_sky.gdshader           # Sky shader Rayleigh/Mie + mây cumulus + sao đêm + Mặt trăng
│   ├── gerstner_ocean.gdshader            # Đại dương 6 sóng Gerstner + Fresnel + SSS ngọc bích + Kelvin + Early-Z cutout
│   └── foliage_wind.gdshader              # Gió biển GPU cho MultiMesh + nở hoa Bàng Vuông phát sáng đêm
├── scenes/
│   ├── main.tscn                          # Cảnh tổng hợp Wave 1–5 (Đảo, Đại dương mở, 20 nội thất, 56 NPC, 4 HUD tách bạch)
│   ├── world/
│   │   ├── main_world.gd                  # Khí quyển 24h + sương mù đáy biển 250m, Occluder, [E], chuyển HUD động, Chụp ảnh 7 Kỳ Quan
│   │   ├── world_builder_utils.gd         # Cache vật liệu PBR, lưới Tetrapod 4 chân, chuẩn hóa GLB & Occluder box
│   │   ├── radial_ocean.gd                # Lưới đại dương xuyên tâm bám camera hiện hành (4–12m gần, giãn ra 8km chân trời)
│   │   ├── TruongSaIsland.tscn / .gd      # Địa hình siêu elip, kè Tetrapod, 9 công trình trung tâm, Sân bay 09/27 & đường chạy 1.05km
│   │   ├── CommanderResidence.tscn / .gd  # Nhà Ở Riêng Đảo Trưởng (120, 2.40, -124): mái ngói đỏ, hiên gỗ view SSN-189, cây Bàng Vuông
│   │   ├── NavalDockyard.tscn / .gd       # Quân Cảng Chính + Xưởng Đông + Đê SE + Cẩu trục + Xưởng mái vòm
│   │   ├── MainlandPort.tscn / .gd        # Cảng Khách & Hàng Hóa Đất Liền + Cầu nhánh Tây + Nhà Ga + Cẩu container
│   │   ├── FishingLockAndTown.tscn / .gd  # Âu Tàu Ngư Dân (4 TauCa.glb lịch 24h LOD) + Thị trấn dân cư 6 nhà dân & dịch vụ công
│   │   ├── MarineBaseAndDefense.tscn /.gd # Căn cứ Lữ đoàn HQĐB 147 + 2 trận địa S-400 + Bastion-P SE + 3 trạm kiểm tra SSCĐ [E]
│   │   ├── DK1Platform.tscn / .gd         # Nhà Giàn DK1/15 ngoài khơi (1555, 0, 1315): sàn Y=12m, cầu thang đi bộ, Helipad Y=17.5m
│   │   ├── OpenOceanWorld.tscn / .gd      # Đại dương mở tải theo khoảng cách: 3 chiến sĩ DK1, Song Tử Tây/Sinh Tồn/Nam Yết, Bãi San Hô (240 san hô + 84 cá), Rãnh 250m & Xác Tàu Cổ (-182m), Cá Voi Xanh (+Sonar song), Manta, Cá Heo, Hải Âu
│   │   ├── FloraMultiMesh.tscn / .gd      # 100% GPU MultiMesh: Bàng Vuông, Phong Ba, Phi Lao, Dừa, Rau Muống Biển
│   │   └── truong_sa_navmesh.tres         # NavigationMesh nướng sẵn toàn đảo + CommanderResidence (1.646 đa giác, 1.513 đỉnh)
│   ├── interiors/                         # 9 cảnh nội thất LightmapGI bao phủ đủ 20 building_id đi bộ được:
│   │   ├── CommanderHomeInterior.tscn / .gd      # Nhà Ở Riêng Đảo Trưởng (15×12m): trà sen, tủ kỷ vật, bếp đảo, giường ngủ, tủ 4 trang phục
│   │   ├── CommanderOfficeInterior.tscn / .gd    # Phòng Làm Việc Đảo Trưởng (14×11m): tượng Bác, hotline Vùng 4, màn hình & bản đồ chiến thuật LIVE, thông Sảnh HQ
│   │   ├── RadarOpsRoomInterior.tscn / .gd       # Phòng Điều Hành Radar bát giác (13m): 3 console PPI Radar SubViewport LIVE + xung quét 360°
│   │   ├── HQCommandInterior.tscn / .gd          # Sảnh Đài Chỉ Huy (18×13m): tượng Bác, Sa bàn 3D Quần đảo Trường Sa phát sáng, thông Văn Phòng Đảo Trưởng
│   │   ├── MarineBarracksInterior.tscn / .gd     # Doanh Trại HQĐB 147 (18×10m): 6 giường tầng chăn màn vuông, tủ sắt, giá súng khóa đỏ
│   │   ├── MeteoStationInterior.tscn / .gd       # Trạm Khí Tượng Thủy Văn (10×8m): màn hình khí áp/sóng/bão LIVE + khí áp kế trống quay
│   │   ├── SubmarineInterior.tscn / .gd          # Tàu Ngầm SSN-189 (52×4.8m, 5 khoang): Ngư lôi, CIC Sonar LIVE, Thuyền trưởng, Bếp, Lò PWR Cherenkov #1898ff + 4 cửa kín nước
│   │   ├── CivilianHousesInterior.tscn / .gd     # 7 biến thể: Nhà Khách Thủ Đô (16×12m) + 6 Nhà Dân Thị Trấn (11×9m, TV VTV1 LIVE, mâm cơm gia đình)
│   │   └── PublicServicesInterior.tscn / .gd     # 6 biến thể: Trạm Y Tế (ECG LIVE), Trường Học, Nhà Văn Hóa & Thư Viện, Nhà Ga Bưu Cục (LED HQ-561 LIVE), Quán Nước, Trạm Hải Sản
│   ├── vehicles/
│   │   ├── CommanderJeep.tscn / commander_jeep.gd     # Xe chỉ huy UAZ-469 4x4 (VehicleBody3D Jolt), còi 15m, cabin/chase cam, đèn pha
│   │   ├── IslandTraffic.tscn / island_traffic.gd     # Giao thông AI tự hành: Kamaz 6x6, Xe bồn sân bay, BTR-60PB (nhường đường <10m)
│   │   ├── CQBoat.tscn / cq_boat.gd                   # Xuồng tuần tra CQ-01 tự lái 36kt, 2 động cơ quay + chân vịt, Gerstner + Kelvin wake
│   │   ├── SSN189Submarine.tscn / ssn189_submarine.gd # Tàu ngầm hạt nhân SSN-189 6-DOF (lặn 360m, VLS/ngư lôi, kính tiềm vọng, AI XO tuần tra)
│   │   ├── SurfaceFleet.tscn / surface_fleet.gd       # Biên đội tàu mặt nước: HQ-015 Trần Hưng Đạo, TT-400TP HQ-377 (tuần tra DK1), HQ-561 (lịch 24h)
│   │   ├── Casa212Aviation.tscn / casa212_aviation.gd # Máy bay tuần thám CASA-212 tự hành 9 pha trên đường băng 09/27
│   │   └── HelicopterEC225.tscn / helicopter_ec225.gd # Trực thăng EC-225 Super Puma: bay ngắm đảo 45s & bay khứ hồi Trường Sa <-> DK1/15
│   ├── characters/
│   │   ├── humanoid_rig_helper.gd         # Bộ khung 17 xương Skeleton3D, 10 đạo cụ BoneAttachment3D, 19 hoạt ảnh procedural zero-alloc, texture rằn ri & kẻ sọc Hải quân
│   │   ├── PlayerCommander.tscn / .gd     # Đảo Trưởng khớp xương mượt, 4 trang phục (ceremonial_white/tactical_khaki/marine_camo/casual_island), FPP/TPP SpringArm3D chống xuyên tường, Chào (F), ngồi trà
│   │   ├── IslandNPC.tscn / .gd           # NPC NavMesh (NavigationAgent3D + RVO + kẹp NavMesh 0 xuyên tường), 3-Tier Metal LOD, chuỗi hành động nhỏ 8–15s, bong bóng thoại & đồng bộ nội thất
│   │   └── LivingIslandAI.tscn / .gd      # Bộ điều phối 56 NPC có danh tính, lịch 24h 8 pha, Radar 3 ca 24/7, Gác đổi ca 4 tiếng 5 chốt, Bóng chuyền 3v3 bóng bay parabol & hội thoại cặp
│   └── ui/
│       ├── WelcomeTitleScreen.tscn / .gd  # Màn hình chào đón v1.0.0 nổi trên nền 3D bình minh 06:45 từ Hiên gỗ Nhà Đảo Trưởng nhìn ra SSN-189 (Bắt Đầu Mới / Tiếp Tục Save)
│       ├── ExplorationHUD.tscn / .gd      # GTA Exploration HUD (>90% thoáng sạch): 1 pill trên-trái, 4 nút trên-phải + Minimap tròn xoay GPS, Joystick động, Chế độ Máy Ảnh 📷 & Modal nội thất
│       ├── VehicleHUD.tscn / .gd          # HUD gọn nhẹ CHỈ hiện khi lái Xe Jeep UAZ-469 / Xuồng CQ-01 / bay Trực thăng EC-225
│       ├── SubmarineHUD.tscn / .gd        # HUD Tàu Ngầm CHỈ hiện khi lái SSN-189: Cần ga, Bánh lái, Độ sâu, Sonar PPI, VLS, Ngư lôi, Đèn pha, Hải đồ & `🏝️ Giao Thuyền Phó`
│       └── CommanderTablet.tscn / .gd     # 📱 Tablet Đảo Trưởng 5 Ứng dụng: Bản Đồ & GPS (2 ngón zoom/pan), Chỉ Huy Đảo & Hạm Đội, Dân Vận (Bão 4 GĐ + 4 Quà HQ-561 + 8 Tình huống), Hồ Sơ/7 Kỳ Quan/30 Nhật Ký/Save-Load, Cài Đặt
├── scripts/
│   └── update_apps_json.py                # Cập nhật apps.json đúng từng byte cho SideStore
└── assets/
    ├── models/                            # 16 file PBR .glb không nén Draco (14.5 MB tổng, gồm HumanoidRig.glb 121KB / 2.264 tris / 17 xương)
    └── icons/                             # icon-512.png, icon-192.png, apple-touch-icon.png, icon-1024.png (RGB8)
```

---

## 3. Bản Đồ Tọa Độ Thế Giới (Wave 1 + Wave 2 + Wave 3)

*(Hệ trục Godot 3D: `+X` Đông, `-X` Tây, `-Z` Bắc, `+Z` Nam, `Y = 0` mực nước biển)*

### A. Hạ tầng Đảo Trường Sa Lớn, Nhà Đảo Trưởng & 3 Cảng

| Phân khu / Công trình | Tọa độ `(X, Z)` | Cao độ `Y` & Ghi chú |
| :--- | :--- | :--- |
| **Tâm Đảo Trường Sa Lớn (Siêu elip)** | `(0, -240)` | `rx = 304m`, `rz = 162..184m` (`p = 2.45`), cỏ `+2.40m`, đường `+2.48m`, quảng trường `+2.52m`, kè `+2.60m` |
| **Cột Mốc Chủ Quyền / Cột Cờ (`19.5m`)** | `(0, -138)` / `(0, -155)` | Trung tâm Quảng trường quân sự (`x ∈ [-57, 57], z ∈ [-232, -108]`) |
| **Đài Chỉ Huy / Nhà Khách / Radar** | `(0, -218)` / `(-46, -172)` / `(-64, -226)` | Công trình chỉ huy trung tâm có cửa vào nội thất, đèn cửa sổ đêm & Occluder |
| **Chùa Trường Sa / Hải Đăng (`30m`)** | `(118, -192)` / `(86, -192)` | Hải đăng có nón sáng thể tích quay 360° ban đêm (0 đèn động) |
| **Nhà Ở Riêng Đảo Trưởng (`CommanderResidence`)** | `(120, -124)` (`x ∈ [108, 132], z ∈ [-134, -114]`) | Biệt thự mái ngói đỏ ven biển Đông Nam, hiên gỗ + bộ bàn trà nhìn thẳng `SSN-189`, hàng rào trắng, hòm thư Hải Quân, cây Bàng Vuông nở hoa đêm (0 đèn động) |
| **Sân Bay `09/27` & Helipad `H`** | Đường băng `(0, -326)` (`340×24m`); Helipad `(128, -266)` | Hangar `(-14, -278)`, Đài Không Lưu `(46, -274)`, đèn đường băng `MultiMesh` |
| **Đường Chạy Bộ `1.05km`** | `x ∈ [-186, +186], z ∈ [-356, -248]` | Mặt đường đất đỏ `Y = 2.58m`, 10 cột mốc `100m..1000m` |
| **Quân Cảng Chính & Xưởng Đông** | Chính `x ∈ [10, 126], z ∈ [-10, 6]`; Đông `x ∈ [126, 224], z ∈ [-14, 4]` | Mặt cầu `+2.85m`, Đê SE `x ∈ [220, 236], z ∈ [-14, 36]`, Cẩu `(162, -6)`, Xưởng mái vòm `(198, -8.5)` |
| **Cảng Khách & Hàng Đất Liền** | Cầu `x ∈ [-110, -18], z ∈ [-48, -32]` | Cầu nhánh Tây `x ∈ [-29, -19], z ∈ [-108, -48]`, Nhà Ga `(-56, -44.5)`, Cẩu container `(-84, -39)` |
| **Âu Tàu Ngư Dân & Thị Trấn Tây** | Âu `x ∈ [-285, -148], z ∈ [-118, -42]`; Thị trấn `x ∈ [-255, -80], z ∈ [-262, -145]` | 4 tàu cá `TauCa.glb` lịch 24h, 6 Nhà dân, Trường Học, Trạm Y Tế `(-124, -168)`, Nhà Văn Hóa, Quán Nước, Trạm KTTV, Điện Mặt Trời & RO |

### B. Phương Tiện, Hải Quân, Không Quân, Căn Cứ & Nhà Giàn DK1

| Đối tượng / Phân khu | Tọa độ `(X, Y, Z)` | Chức năng & Tương tác |
| :--- | :--- | :--- |
| **Xe Chỉ Huy UAZ-469 (`CommanderJeep`)** | `(108.0, 2.65, -135.0)` | Tự lái 4×4 Jolt Physics (`[E]`, `radius = 5.5m`), còi 15m (`H`/`"horn"`), góc nhìn Cabin/Góc 3 (`V`/`"cam"`), đèn pha (`L`/`"lights"`) |
| **Giao Thông Quân Sự (`IslandTraffic`)** | Kamaz 6×6 (vòng đảo), FuelTruck (sân đỗ), BTR-60PB (`x[156,241], z[-241,-157]`) | Chạy kín theo `Path3D`, tự phanh nhường `<10m` cho `"player"`, `"island_npcs"`, `"interactable_vehicles"` |
| **Xuồng Tuần Tra `CQ-01` (`CQBoat`)** | `(106.0, 0.0, -17.6)` (lên từ cầu `(106, 2.85, -9.5)`) | Tự lái 36kt (`[E]`, `radius = 12m`), 2 động cơ xoay + chân vịt, tránh đảo/cầu cảng, nút `cam` / `beacon` / `dock` |
| **Tàu Ngầm `SSN-189 Bạch Đằng`** | `(68.0, 0.0, 18.0)` (lái từ `(68, 2.85, 5.0)`, xuống 5 khoang tại `(58, 2.85, 4.4)`) | Tự lái 6-DOF (`[E]`, `radius = 22m`), lặn `0→360m`, lò PWR%, kính tiềm vọng, phóng VLS/ngư lôi, đèn đáy biển, **AI XO Tuần tra** |
| **Biên Đội Mặt Nước (`SurfaceFleet`)** | **HQ-015**, **HQ-377** (`(178, 0, 16)` ↔ DK1), **HQ-561** (`(-66, 0, -18)`) | HQ-377 có tia hàn bảo dưỡng & xuất kích tuần tra DK1/15; HQ-561 cập Cảng Đất Liền `08:30–11:30` & `15:00–18:00` |
| **Máy Bay `CASA-212` (`Casa212Aviation`)** | Sân đỗ `(16.0, 2.57, -294.0)` ↔ Đường băng `09/27` (`z = -326`) | Chu trình 9 pha tự hành liên tục: đậu → lăn Tây → cất cánh hướng Đông → tuần thám `95m` → hạ cánh trục 09 → lăn về sân đỗ |
| **Trực Thăng `EC-225` (`HelicopterEC225`)** | Sân đỗ `H` `(128.0, 2.66, -266.0)` ↔ DK1 `(1555.0, 17.5, 1315.0)` | Lên khoang (`[E]`, `radius = 10m`): `Bay ngắm đảo (45s)` cao `55m`, `Bay Nhà Giàn DK1 / Bay về Trường Sa`, `Bỏ qua nhanh`, `Góc nhìn` |
| **Căn Cứ Lữ Đoàn HQĐB 147** | `x ∈ [148, 246], z ∈ [-245.5, -150.5]` | Cổng Tây `(149.4, -192)` rộng `11.4m`, Doanh trại 2 tầng `(196, -228)` (vào được!), Bãi vượt vật cản, Nhà xe Tăng-Thiết giáp (`PT-76` + `BTR-60PB`) |
| **Trận Địa S-400 & Bastion-P** | S-400 NW `(-218, -286)` · NE `(212, -286)` · Bastion-P SE `(168, -130)` | Tự nâng ống phóng `0°→90°` lúc `14:00–14:30` hoặc `[E]` tại 3 trạm `(-203.4, -285.5)`, `(197.4, -286.5)`, `(159.9, -138.1)` |
| **Nhà Giàn `DK1/15` (`DK1Platform`)** | `(1555.0, 0.0, 1315.0)` | Sàn công tác đi bộ `Y = 12.0m`, nhà chỉ huy, pin mặt trời, radar, cờ Tổ quốc, cầu thang 2 nhịp lên Helipad `Y = 17.5m` |

---

## 4. Danh Mục 20 Cửa Vào Nội Thất & Không Gian Đi Bộ (Wave 3)

*(Mọi ngưỡng cửa được đánh dấu bằng 1 `MultiMeshInstance3D` tấm ngưỡng vàng phát sáng — `0` đèn động, `1` draw call — và tất cả 20 tọa độ cửa/trả về đều cách tường tĩnh `>= 1.0m`, đã kiểm định không va chạm capsule Jolt Physics 20/20.)*

| # | `building_id` | Tên Tiếng Việt | Cảnh Nội Thất (`.tscn`) | Cửa Vào `(X, Y, Z)` | Điểm Ra `(X, Y, Z)` | Tương Tác & Điểm Nhấn |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `commander_home` | Nhà Ở Riêng Đảo Trưởng | `CommanderHomeInterior.tscn` | `(115.85, 2.85, -125.20)` | `(113.20, 2.62, -125.20)` | Trà sen (+35⚡), Nấu ăn (+45⚡ + Buff), Tủ kỷ vật (`trophy_diary`), Giường (`sleep_picker`), Tủ 4 trang phục (`outfit_picker`) |
| 2 | `commander_office` | Phòng Làm Việc Đảo Trưởng | `CommanderOfficeInterior.tscn` | `(14.0, 2.52, -209.0)` | `(14.0, 2.65, -206.6)` | Tượng Bác, Hotline Vùng 4, Bản đồ chiến thuật & Màn hình LIVE, Bàn Chỉ Huy (`commander_ops`), cửa thông `hq_command` |
| 3 | `hq_command` | Sảnh Đài Chỉ Huy Trường Sa | `HQCommandInterior.tscn` | `(0.0, 2.52, -207.2)` | `(0.0, 2.65, -204.5)` | Sảnh nghi lễ, Sa bàn 3D Quần đảo Trường Sa phát sáng (`inspect_sandtable`), cửa thông `commander_office` |
| 4 | `radar_ops` | Phòng Điều Hành Trạm Radar | `RadarOpsRoomInterior.tscn` | `(-64.0, 2.52, -219.5)` | `(-64.0, 2.65, -217.0)` | Phòng bát giác CIC, 3 màn hình PPI Radar LIVE (10Hz), Quét Radar Tầm Xa 360° (`radar_scan` modal + xung sáng) |
| 5 | `marine_barracks` | Doanh Trại Lữ Đoàn HQĐB 147 | `MarineBarracksInterior.tscn` | `(196.0, 2.80, -219.2)` | `(196.0, 2.65, -216.6)` | 6 giường tầng chăn màn vuông, tủ quân tư trang, giá súng khóa đỏ (`inspect_barracks`) |
| 6 | `meteo_station` | Trạm Khí Tượng Thủy Văn | `MeteoStationInterior.tscn` | `(-174.0, 2.48, -252.8)` | `(-174.0, 2.65, -250.4)` | Màn hình khí áp/gió/sóng/bão LIVE đồng bộ `GameState`, trống khí áp kế quay (`meteo_forecast`) |
| 7 | `submarine_interior` | Tàu Ngầm SSN-189 Bạch Đằng | `SubmarineInterior.tscn` | `(58.0, 2.85, 4.4)` | `(58.0, 3.02, 2.2)` | 5 khoang dài 52m (Ngư lôi, CIC Sonar LIVE, Thuyền trưởng, Bếp +40⚡, Lò PWR Cherenkov `#1898ff`), 4 cửa kín nước đóng/mở `[E]` |
| 8 | `guest_house` | Nhà Khách Thủ Đô | `CivilianHousesInterior.tscn` | `(-34.2, 2.52, -172.0)` | `(-31.8, 2.65, -172.0)` | Quầy lễ tân (`guest_register`), Trà sen (+30⚡), Giường khách (`sleep_picker`), Tủ 4 trang phục (`outfit_picker`) |
| 9 | `civilian_house_1` | Nhà Dân Số 1 (Anh Minh) | `CivilianHousesInterior.tscn` | `(-104.0, 2.48, -213.0)` | `(-104.0, 2.62, -210.4)` | Bàn thờ gia tiên, TV VTV1 LIVE (10Hz), Quạt trần, Mâm cơm gia đình (+35⚡ + Buff) |
| 10 | `civilian_house_2` | Nhà Dân Số 2 (Chị Lan) | `CivilianHousesInterior.tscn` | `(-124.0, 2.48, -213.0)` | `(-124.0, 2.62, -210.4)` | Bảng màu & bố cục đối xứng riêng, TV VTV1 LIVE, Mâm cơm cá hồng hấp (+35⚡) |
| 11 | `civilian_house_3` | Nhà Dân Số 3 (Chú Hải) | `CivilianHousesInterior.tscn` | `(-168.0, 2.48, -213.0)` | `(-168.0, 2.62, -210.4)` | Bảng màu biển xanh, TV VTV1 LIVE, Mâm cơm mực nang xào (+35⚡) |
| 12 | `civilian_house_4` | Nhà Dân Số 4 (Cô Hoa) | `CivilianHousesInterior.tscn` | `(-104.0, 2.48, -177.0)` | `(-104.0, 2.62, -179.6)` | Tông đào ấm áp, TV VTV1 LIVE, Mâm cơm cá mú nấu ngót (+35⚡) |
| 13 | `civilian_house_5` | Nhà Dân Số 5 (Anh Tuấn) | `CivilianHousesInterior.tscn` | `(-168.0, 2.48, -177.0)` | `(-168.0, 2.62, -179.6)` | Tông kem vàng, TV VTV1 LIVE, Mâm cơm cá bóp kho riềng (+35⚡) |
| 14 | `civilian_house_6` | Nhà Dân Số 6 (Chú Sơn) | `CivilianHousesInterior.tscn` | `(-195.8, 2.48, -196.0)` | `(-193.2, 2.62, -196.0)` | Tông ngọc bích, TV VTV1 LIVE, Mâm cơm cá chim nướng (+35⚡) |
| 15 | `medical_clinic` | Trạm Y Tế Quân Dân Y | `PublicServicesInterior.tscn` | `(-132.0, 2.48, -168.0)` | `(-134.8, 2.62, -168.0)` | Màn hình nhịp tim ECG PQRST LIVE (12Hz, 72 BPM), 2 giường bệnh + rèm xanh, khám hồi phục 100%⚡ + Buff |
| 16 | `school` | Trường Tiểu Học Trường Sa | `PublicServicesInterior.tscn` | `(-142.0, 2.52, -232.6)` | `(-142.0, 2.65, -230.0)` | Bảng xanh phấn trắng, Bản đồ Hoàng Sa–Trường Sa, Quả địa cầu tự quay, 6 bàn học (`inspect_class`) |
| 17 | `library_hall` | Nhà Văn Hóa & Thư Viện | `PublicServicesInterior.tscn` | `(-209.0, 2.48, -218.0)` | `(-206.4, 2.62, -218.0)` | Tủ sách MultiMesh, Tủ Truyền thống (`read_archive`), Sân khấu rèm đỏ & Đàn Guitar (`play_guitar` +25⚡) |
| 18 | `mainland_terminal` | Nhà Ga Cảng Khách & Bưu Cục | `PublicServicesInterior.tscn` | `(-56.0, 2.85, -38.8)` | `(-56.0, 3.02, -36.0)` | Bảng LED lịch tàu HQ-561 LIVE đồng bộ `GameState` (08:30 & 15:00), Quầy vé & Bưu cục gửi thư (`check_ferry`) |
| 19 | `town_cafe` | Quán Nước & Tạp Hóa Quân Dân | `PublicServicesInterior.tscn` | `(-210.8, 2.48, -172.0)` | `(-208.2, 2.62, -172.0)` | Quầy nước, kệ tạp hóa MultiMesh, đèn lồng ấm, uống cà phê đá (+30⚡ + Buff) |
| 20 | `seafood_house` | Trạm Thu Mua Hải Sản Âu Tàu | `PublicServicesInterior.tscn` | `(-174.0, 2.65, -122.85)` | `(-174.0, 2.82, -120.2)` | Cân bàn/cân treo, 6 thùng đá hải sản, bảng sản lượng Âu tàu (`inspect_seafood`), dây thừng & lưới |

---

## 5. Hợp Đồng Tương Tác `[E]`, 5 Modal Nội Thất & HUD Safe-Area

- **Shared Interior Room Contract (9 scenes / 20 variants):** Mọi nội thất triển khai đồng nhất `get_building_id()`, `get_building_name()`, `configure_variant(building_id)` (gọi trước `add_child()`), `get_spawn_transform()`, `get_activity_slots()`, `get_interactables()`, `trigger_room_interact(action_id) -> Dictionary` (`toast`, `modal`, `stamina_delta`, `buff_name`, `portal_target`).
- **Shared Vehicle Contract (`group: "interactable_vehicles"`):** `CommanderJeep`, `CQBoat`, `SSN189Submarine`, `HelicopterEC225`.
- **Trạm Kiểm Tra (`group: "interactable_stations"`):** 3 bục kiểm tra trận địa S-400 & Bastion-P.
- **4 Trang Phục Chỉ Huy Trưởng (`GameState.OUTFIT_IDS` / `PlayerCommander.apply_outfit_by_id`):**
  1. `ceremonial_white` — Quân phục Lễ nghi Trắng + Mũ kê-pi + Cầu vai vàng.
  2. `tactical_khaki` — Quân phục Kaki Công tác + Mũ mềm dã ngoại.
  3. `marine_camo` — Quân phục Dã chiến Rằn ri HQĐB + Mũ sắt tác chiến.
  4. `casual_island` — Thường phục Áo phông kẻ sọc Hải quân + Quần short đi dạo/chạy bộ.
  Buff ẩm thực/sức khỏe (`GameState.buff_timer > 0`) cộng **+15% tốc độ di chuyển**. Phím **`F`** (hoặc nút cảm ứng **`CHÀO`**) thực hiện động tác Chào điều lệnh khiến toàn bộ quân dân `<18m` nghiêm chào/vẫy tay đáp lễ.

---

## 6. Hệ Thống 56 NPC Sống Động & Lịch Sinh Hoạt 24h GTA (Wave 4)

- **Phân bổ 56 NPC có danh tính riêng (`LivingIslandAI`):**
  - **Ban Chỉ Huy (4):** Thiếu tá Tham mưu trưởng Nguyễn Quang Hùng (`commander_office` `chief_of_staff_stand`), Chính trị viên, Trực ban Tác chiến, Chủ nhiệm Hậu cần.
  - **Trạm Radar 3 Ca Trực 24/7 (6):** 3 kíp × 2 trắc thủ luân phiên `00–08h / 08–16h / 16–24h` bảo đảm luôn có 2 chiến sĩ gõ bàn điều khiển trong `radar_ops`.
  - **Hải Quân Đánh Bộ Lữ Đoàn 147 (10):** Chia 2 kíp gác luân phiên mỗi 4 giờ giữ kín **5 chốt trọng yếu 24/7** (Cột Mốc Chủ Quyền, Cổng Tây Lữ đoàn 147, S-400 Tây Bắc, S-400 Đông Bắc, Bastion-P Đông Nam); kíp dự bị tập bãi vật cản, chống đẩy, sửa xe PT-76/BTR-60PB bằng cờ lê, diễn tập 14h & đánh bóng chuyền 3v3.
  - **Không Lưu / Khí Tượng / Nhà Ga Bưu Cục (6):** Chỉ huy bay, Kỹ thuật CASA-212, 2 quan trắc viên `meteo_station`, nhân viên vé & bưu tá `mainland_terminal`.
  - **Đoàn Khách Đất Liền HQ-561 (4):** Nhà báo, NSƯT Văn công (hát Đêm Văn Nghệ `library_hall`), Kỹ sư Hà Nội, Đại biểu TP.HCM — nghỉ `guest_house`, cập cảng `08:30`, tham quan đảo.
  - **Ngư Dân Âu Tàu (8):** 05:15 bốc đá ra khơi, 5 ngư dân đánh bắt xa bờ + 3 ngư dân sửa lưới/khám bệnh/cà phê, `15:00` toàn bộ 8 ngư dân cập Âu tàu cân & phân loại cá tại `seafood_house`.
  - **Dịch Vụ Công & Văn Hóa (11):** Bác sĩ + Y tá (`medical_clinic`), Thầy giáo + **6 Học sinh Tiểu học** (tỷ lệ `0.76x` học tại `school` `desk_1..6`, sống tại `civilian_house_1..6`), Thủ thư Nghệ sĩ Guitar (`library_hall` `stage_guitar`), Chủ Quán Nước (`town_cafe`).
  - **6 Hộ Dân Thị Trấn & Chùa Trường Sa (7):** Chăm vườn rau bằng bình tưới, nấu ăn/ăn trưa, xem VTV1, đi dạo ngắm Hoa Bàng Vuông đêm, cùng Trụ trì Chùa Trường Sa Lớn `(114, -192)`.
- **Lịch Trình 24h Đồng Bộ (`LivingIslandAI`):** `05:15–06:15` Chạy bộ 1.05km + ngư dân ra khơi → `06:15–07:00` **Lễ Chào Cờ Quảng trường** → `07:00–11:30` Làm việc / học tập / `08:30` đón khách HQ-561 → `11:30–13:30` Cơm trưa & nghỉ trong nhà → `13:30–16:15` `14:00` diễn tập S-400 & Bastion-P + `15:00` tàu cá về Âu tàu → `16:15–18:15` **Bóng chuyền 3v3 có bóng 3D bay parabol qua lưới** tại sân `(-16, 2.52, -153)` + chạy bộ + dạo hoàng hôn → `18:15–21:30` **Đêm Văn Nghệ Guitar & Ca hát** trong `library_hall` + ngắm Hoa Bàng Vuông đêm → `21:30–05:15` Dân & học sinh ngủ trong nhà, 5 chốt gác & Radar 3 ca trực sáng đêm.
- **Tương Tác Đa Chiều:** Nhấn **`[E]`** trò chuyện tiếng Việt theo ngữ cảnh (thời tiết/giờ/vai trò) với mọi NPC cả ngoài trời lẫn bên trong 19 nội thất; bấm còi Xe Jeep UAZ-469 (`H`, `<15m`) hoặc Chào điều lệnh (`F`, `<18m`) khiến NPC lập tức quay mặt nghiêm chào / vẫy tay!

---

## 7. Giao Diện GTA Wave 5, Chỉ Huy Hạm Đội & Đại Dương Mở

- **Phân Tách 3 HUD Chuẩn Safe-Area iPhone (`>= 44×44 pt`):**
  - `ExplorationHUD.tscn`: >90% không gian 3D thoáng sạch, 1 thanh pill mảnh (`06:45 ☀️ • Vị trí • ⚡95% ⭐85 ❤️80`), 4 nút (`📱 Tablet`, `📷`, `👁️`, `⚙️`) + **Minimap tròn xoay theo hướng nhìn** (chạm mở Bản Đồ GPS), Joystick ảo động, nút `[E]` & thanh phụ đề tạm thời.
  - `VehicleHUD.tscn`: Chỉ hiển thị khi lái `CommanderJeep`, `CQBoat`, `HelicopterEC225`.
  - `SubmarineHUD.tscn`: **Chỉ hiển thị khi trực tiếp lái `SSN-189`** — Cần ga, Bánh lái, Độ sâu `0..360m`, Sonar PPI tròn trực tiếp, VLS, Ngư lôi, Đèn pha đáy biển, Hải đồ & nút **`🏝️ Giao Thuyền Phó`** (giao quyền AI XO tuần tra và đưa Đảo trưởng về đảo!).
- **Tọa Độ Đại Dương Mở (`OpenOceanWorld.tscn` — 0 đèn động, tải theo khoảng cách):**
  - **Nhà Giàn DK1/15 & 3 Chiến sĩ DK1 `[E]`:** `(1555, 12.0, 1315)` (nhận quà đất liền từ kho Đảo Trưởng).
  - **Đảo Song Tử Tây (Hải đăng 36m):** `(-720, 0, -1650)` · **Đảo Sinh Tồn:** `(1320, 0, 340)` · **Đảo Nam Yết:** `(-1350, 0, -280)`.
  - **Bãi San Hô Cạn & Cá Rạn / Cá Đuối Manta:** `(-1275, -4.0, -1515)` (`240` san hô + `84` cá rạn `MultiMesh`).
  - **Rãnh Đại Dương 250m & Xác Tàu Cổ:** `(2260, -182, -2500)` (sương mù đáy biển tối đen, khám phá bằng đèn pha SSN-189).
  - **Cá Voi Xanh (+ Sonar Whale Song):** `(580, -4.5, 680)` · **Đàn Cá Heo nhảy sóng:** `(340, 0, 260)` · **18 Hải Âu `MultiMesh`**.

---

## 8. Đời Sống Sống Động Wave 6, Điểm Khởi Đầu `v1.0.0` & Lệnh Kiểm Định

- **Điểm Khởi Đầu Chuẩn `v1.0.0`:** Khi mở game, màn hình chào đón **`WelcomeTitleScreen`** hiện trang nhã trên nền 3D bình minh **`06:45`** nhìn trực diện từ **hiên gỗ hướng biển Nhà Ở Riêng Đảo Trưởng `(116.8, 2.95, -119.6)` (`yaw = +2.801 rad`)** thẳng ra tàu ngầm **`SSN-189 Bạch Đằng`** neo tại Quân Cảng `(68, 0, 18)`.
- **Điểm Tương Tác Đời Sống & Dân Vận Ngoài Trời (`[E]`):**
  - **Câu cá thư giãn:** Cầu Cảng Quân sự `(48, 2.85, 3)` & Âu Tàu `(-192, 2.65, -120.5)`.
  - **Nhận 4 kiện Quà & Thư Đất Liền HQ-561:** Cầu Cảng Đất Liền `(-56, 2.85, -35)` (hoặc trực tiếp từ Tablet Tab 3) → giao tận tay `school`, `civilian_house_1..6`, `seafood_house`, và Chiến sĩ Nhà Giàn `DK1/15`.
  - **Trạm Dân Vận Ngoài Trời:** Điện Mặt Trời & Lọc RO `(-242, -246)`, Đá Lạnh & Dầu Âu Tàu `(-204, -124)`, Hải Đăng 30m `(86, -184)`, Chùa Trường Sa `(114, -184)`, Vườn Rau Tăng Gia `(-94, -244)`, và vùng cứu hộ tàu cá hỏng máy ngoài khơi `(-480, 0, 140)`.
  - **Kích hoạt diễn tập Bão Nhiệt Đới 4 giai đoạn:** Bảng theo dõi bão trong `Trạm Khí Tượng Thủy Văn (meteo_station)` hoặc Tablet Tab 3.

```powershell
# Kiểm định bắt buộc sau mọi chỉnh sửa (0 lỗi GDScript / shader / GLB / scene / 0 ObjectDB leak)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 5

# Nướng lại NavigationMesh (1.646 đa giác) & xác minh đủ 8 tuyến thông suốt + Cửa Nhà Đảo Trưởng
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh

# Phát hành bản v1.0.0 lên GitHub Release & SideStore tự động
git tag v1.0.0
git push origin main --tags
```
