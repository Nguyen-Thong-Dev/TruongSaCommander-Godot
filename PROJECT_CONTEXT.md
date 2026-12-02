# PROJECT_CONTEXT.md — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 Native)

> **Đường dẫn dự án:** `C:\TruongSaCommander_Godot4`  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)  
> **Repository:** `https://github.com/Nguyen-Thong-Dev/TruongSaCommander-Godot.git`  
> **SideStore Source URL:** `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json`  
> **Trạng thái hiện tại:** **Wave 3 — Commander Residence Villa, 20 Walkable LightmapGI Interiors, InteriorManager Streaming, 4 Naval Outfits, Commander Life Stats & Interactive Modals (15 PBR `.glb` Assets, 4 Controllable Vehicles, 20 Enterable Interiors, 1,646-Poly Baked NavMesh & Hardware Occlusion)**

---

## 1. Kiến Trúc & Cấu Hình Cốt Lõi (`project.godot`)

- **Features:** `4.7`, `Mobile`
- **Renderer:** `mobile` (`rendering/rendering_device/driver.ios="metal"`, Vulkan trên Windows)
- **Physics 3D:** `Jolt Physics`
- **Occlusion Culling:** `rendering/occlusion_culling/use_occlusion_culling=true` (`OccluderInstance3D` + `ArrayOccluder3D` hợp nhất từ toàn bộ công trình Đảo, Cảng, Căn cứ Lữ đoàn 147, Nhà Ở Riêng Đảo Trưởng & Nhà Giàn DK1/15)
- **Metal iOS 60 FPS Guardrails:**
  - **Ngoài trời:** Đúng **1 `DirectionalLight3D`** (`0` `OmniLight3D` / `SpotLight3D` — mọi đèn pha, hải đăng, đèn hiên Nhà Đảo Trưởng, đèn báo động, đèn tàu bay dùng emissive + volumetric shader additive), `cast_shadow = OFF` trên tàu/máy bay/biển, `MultiMeshInstance3D` cho cây xanh/hàng rào/tetrapod/cọc bích/đèn đường băng/20 tấm ngưỡng cửa vàng.
  - **Nội thất:** Toàn bộ 20 không gian nội thất được tải động tại `InteriorStage` (`Y = -180.0m`), ẩn hoàn toàn cảnh ngoài trời + `SunLight` + `WorldEnvironment` ngoài trời để `LightmapGI` (`interior=true`, `bounces=2`, `BAKE_QUALITY_LOW`, `denoiser=true`) + 2–4 đèn tĩnh không đổ bóng (`BAKE_STATIC`) & `InteriorWorldEnvironment` chạy riêng biệt ở 60 FPS Metal ổn định.
  - **Dung lượng:** Tổng thư mục `assets/` chỉ **14.88 MB** (`< 150 MB` `.ipa`).
- **Autoloads:**
  - `GameState` (`res://autoload/GameState.gd`) — Đồng hồ 24h (`00:00–23:59`, mặc định `06:45`), 3 trạng thái thời tiết (`calm`, `rain`, `storm`), quỹ đạo Mặt trời/Mặt trăng, chu kỳ nở hoa Bàng Vuông đêm (`18:30–05:30`), đèn Hải Đăng đêm, telemetry rẽ sóng Kelvin cho `SSN-189` / `CQ-01`, cùng các chỉ số đời sống Chỉ huy trưởng Wave 3 (`stamina`, `current_outfit` 0..3, `active_buff`, `buff_timer`, `radar_long_scan_timer`, `trophies_log`).
  - `OceanPhysics` (`res://autoload/OceanPhysics.gd`) — Phổ **6 sóng Gerstner** đồng bộ toán học 1:1 với GPU (`sample_wave_height`, `sample_wave_normal`), đường bờ siêu elip Đảo Trường Sa Lớn (`truong_sa_shore_radius`, `sample_truong_sa_terrain_y`) và tọa độ khu đất Nhà Đảo Trưởng.
  - `InteriorManager` (`res://autoload/InteriorManager.gd`) — Quản lý streaming 20 nội thất (fade mượt `0.25s` qua `CanvasLayer` layer `95`, chống bấm đúp `is_transitioning`, chuyển cảnh nội bộ `transfer_to_interior`, cô lập hoàn toàn ngoài trời/mưa/ánh sáng, và hook `sync_npcs_for_building` sẵn sàng cho NPC Wave 4).
- **Display & Mobile UX:** `1280×720`, `canvas_items` + `expand`, `window/handheld/orientation=4` (Sensor Landscape), `ETC2/ASTC` enabled, `MSAA 3D = 2x`, `emulate_touch_from_mouse=true`.

---

## 2. Cấu Trúc Thư Mục Dự Án (Wave 1 + Wave 2 + Wave 3)

```text
C:\TruongSaCommander_Godot4\
├── project.godot                          # Cấu hình Godot 4.7.2 Metal iOS, Jolt Physics, 3 Autoloads & Occlusion
├── export_presets.cfg                     # Preset 0: iOS (unsigned .xcodeproj), Preset 1: Windows Desktop
├── apps.json                              # SideStore / AltStore Source feed (tự cập nhật từ CI)
├── ChayThuGame.bat                        # Phím tắt nhấp đúp chơi thử 1280×720 trên Windows
├── GEMINI.md                              # 6 quy tắc hiệu năng Metal iOS & lệnh kiểm định bắt buộc
├── PROJECT_CONTEXT.md                     # Tài liệu kiến trúc & bản đồ tọa độ (file này)
├── .github/workflows/build-ios-ipa.yml    # CI macOS tự biên dịch .ipa unsigned + Release + cập nhật apps.json
├── autoload/
│   ├── GameState.gd                       # Đồng hồ 24h, thời tiết, thiên văn, Kelvin wake, stamina/4 outfits/buff/radar/trophies
│   ├── OceanPhysics.gd                    # 6 sóng Gerstner CPU/GPU, siêu elip đảo & địa hình mẫu
│   └── InteriorManager.gd                 # Streaming & cô lập 20 nội thất, danh mục 20 cửa ngoài đảo, fade 0.25s, hook NPC Wave 4
├── shaders/
│   ├── atmospheric_sky.gdshader           # Sky shader Rayleigh/Mie + mây cumulus + sao đêm + Mặt trăng
│   ├── gerstner_ocean.gdshader            # Đại dương 6 sóng Gerstner + Fresnel + SSS ngọc bích + Kelvin + Early-Z cutout
│   └── foliage_wind.gdshader              # Gió biển GPU cho MultiMesh + nở hoa Bàng Vuông phát sáng đêm
├── scenes/
│   ├── main.tscn                          # Cảnh tổng hợp Wave 1–3 (Sky, 1 SunLight, Ocean, NavRegion + CommanderResidence + InteriorStage)
│   ├── world/
│   │   ├── main_world.gd                  # Khí quyển 24h, Occluder, 20 cửa MultiMesh, [E] phương tiện/trạm/cửa/phòng, Lệnh & --bake-navmesh
│   │   ├── world_builder_utils.gd         # Cache vật liệu PBR, lưới Tetrapod 4 chân, chuẩn hóa GLB & Occluder box
│   │   ├── radial_ocean.gd                # Lưới đại dương xuyên tâm bám camera hiện hành (4–12m gần, giãn ra 8km chân trời)
│   │   ├── TruongSaIsland.tscn / .gd      # Địa hình siêu elip, kè Tetrapod, 9 công trình trung tâm, Sân bay 09/27 & đường chạy 1.05km
│   │   ├── CommanderResidence.tscn / .gd  # Nhà Ở Riêng Đảo Trưởng (120, 2.40, -124): mái ngói đỏ, hiên gỗ view SSN-189, hòm thư, cây Bàng Vuông
│   │   ├── NavalDockyard.tscn / .gd       # Quân Cảng Chính + Xưởng Đông + Đê SE + Cẩu trục + Xưởng mái vòm
│   │   ├── MainlandPort.tscn / .gd        # Cảng Khách & Hàng Hóa Đất Liền + Cầu nhánh Tây + Nhà Ga + Cẩu container
│   │   ├── FishingLockAndTown.tscn / .gd  # Âu Tàu Ngư Dân (4 TauCa.glb lịch 24h LOD) + Thị trấn dân cư 6 nhà dân & dịch vụ công
│   │   ├── MarineBaseAndDefense.tscn /.gd # Căn cứ Lữ đoàn HQĐB 147 + 2 trận địa S-400 + Bastion-P SE + 3 trạm kiểm tra SSCĐ [E]
│   │   ├── DK1Platform.tscn / .gd         # Nhà Giàn DK1/15 ngoài khơi (1555, 0, 1315): sàn Y=12m, cầu thang đi bộ, Helipad Y=17.5m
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
│   │   └── player.tscn / player_controller.gd # CharacterBody3D ("player"), FPP/TPP, guard Y=-180 nội thất, 4 bộ trang phục AvatarRoot, buff +15% tốc độ
│   └── ui/
│       └── touch_hud.tscn / touch_hud.gd  # Safe-Area iPhone, Joystick, Stamina ⚡, nút [E], Lệnh (thêm dịch chuyển Nhà/VP Đảo Trưởng), Toast 4s & 5 Modal tương tác
├── scripts/
│   └── update_apps_json.py                # Cập nhật apps.json đúng từng byte cho SideStore
└── assets/
    ├── models/                            # 15 file PBR .glb không nén Draco (14.4 MB tổng)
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
- **4 Trang Phục Chỉ Huy Trưởng (`GameState.set_outfit(0..3)`):** `Lễ phục Trắng`, `Dã chiến K07`, `Công tác Xanh`, `Thường phục Đảo` — tự động cập nhật màu áo/quần/mũ/cầu vai `AvatarRoot` (quan sát ở góc nhìn TPP `[V]`). Buff ẩm thực/sức khỏe (`GameState.buff_timer > 0`) cộng **+15% tốc độ di chuyển**.
- **HUD Safe-Area (`TouchHUD`) & 5 Modal Tương Tác (`ModalPanel`):**
  - Thanh trên trái hiển thị FPS, Driver, Giờ/Thời tiết, **Thể lực (`⚡ 100%`)**, trạng thái Buff (`★`) và tên phòng nội thất (`🏠 ...`) khi đang ở trong nhà.
  - Menu **`Lệnh`** (góc trên phải): Điều khiển **SSN-189**, **HQ-377**, **Báo động SSCĐ**, cùng 4 nút dịch chuyển nhanh: **Xe Jeep UAZ-469**, **Sân đỗ EC-225**, **Nhà Đảo Trưởng**, **Văn Phòng Chỉ Huy** (tự động thoát nội thất sạch sẽ trước khi dịch chuyển nếu đang ở trong nhà).
  - **5 Modal chuẩn Safe-Area** (tự khóa cảm ứng Joystick/Xoay camera khi mở, bấm `Đóng` hoặc `ESC` để tắt):
    1. `sleep_picker` — 5 mốc thức dậy (`05:30 Chào cờ`, `08:15 Đón HQ-561`, `13:50 Diễn tập S-400`, `16:30 Thể thao`, `19:00 Hoa Bàng Vuông đêm`), hồi 100% Thể lực.
    2. `outfit_picker` — Chọn nhanh 4 bộ quân phục & thường phục Đảo Trưởng.
    3. `commander_ops` — Trạng thái đảo trực tiếp + 4 nút lệnh (`SSN-189 Tuần tra AI`, `TT-400TP Xuất kích DK1`, `Báo động S-400/Bastion 90°`, `Quét Radar Tầm Xa`).
    4. `trophy_diary` — Hiển thị toàn bộ `GameState.trophies_log` (Mô hình SSN-189, Kỳ quan Trường Sa, Hoa Bàng Vuông, Thư Đất Liền, Nhật ký Đảo Trưởng).
    5. `radar_scan` — Báo cáo khóa mục tiêu Radar 360° trực tiếp (SSN-189, CQ-01, HQ-377, DK1/15) & gia hạn xung quét tầm xa.

---

## 6. Lệnh Kiểm Định & Nướng Lại NavMesh

```powershell
# Kiểm định bắt buộc sau mọi chỉnh sửa (0 lỗi GDScript / shader / GLB / scene)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 5

# Nướng lại NavigationMesh (1.646 đa giác) & xác minh đủ 8 tuyến thông suốt + Cửa Nhà Đảo Trưởng
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh
```
