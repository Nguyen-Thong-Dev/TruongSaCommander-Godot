# PROJECT_CONTEXT.md — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 Native)

> **Đường dẫn dự án:** `C:\TruongSaCommander_Godot4`  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)  
> **Repository:** `https://github.com/Nguyen-Thong-Dev/TruongSaCommander-Godot.git`  
> **SideStore Source URL:** `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json`  
> **Trạng thái hiện tại:** **Wave 2 — Integrated Vehicles, Naval Fleet, Air Wing, Marine Brigade 147, Air/Coastal Defense & Offshore DK1/15 Platform (15 PBR `.glb` Assets, 4 Controllable Vehicles, Unified `[E]` Interaction + Commander Orders HUD, 1,579-Poly Baked NavMesh & Hardware Occlusion)**

---

## 1. Kiến Trúc & Cấu Hình Cốt Lõi (`project.godot`)

- **Features:** `4.7`, `Mobile`
- **Renderer:** `mobile` (`rendering/rendering_device/driver.ios="metal"`, Vulkan trên Windows)
- **Physics 3D:** `Jolt Physics`
- **Occlusion Culling:** `rendering/occlusion_culling/use_occlusion_culling=true` (`OccluderInstance3D` + `ArrayOccluder3D` hợp nhất từ toàn bộ công trình Đảo, Cảng, Căn cứ Lữ đoàn 147 & Nhà Giàn DK1/15)
- **Metal iOS 60 FPS Guardrails:** Đúng **1 `DirectionalLight3D`** ngoài trời (`0` `OmniLight3D` / `SpotLight3D` — mọi đèn pha, hải đăng, đèn báo động, đèn tàu bay dùng emissive + volumetric shader additive), `cast_shadow = OFF` trên tàu/máy bay/biển, `MultiMeshInstance3D` cho cây xanh/hàng rào/tetrapod/cọc bích/đèn đường băng, tổng thư mục `assets/` chỉ **14.88 MB** (`< 150 MB` `.ipa`).
- **Autoloads:**
  - `GameState` (`res://autoload/GameState.gd`) — Đồng hồ 24h (`00:00–23:59`, mặc định `06:45`), 3 trạng thái thời tiết (`calm`, `rain`, `storm`), quỹ đạo Mặt trời/Mặt trăng, chu kỳ nở hoa Bàng Vuông đêm (`18:30–05:30`), đèn Hải Đăng đêm & telemetry rẽ sóng Kelvin cho `SSN-189` và `CQ-01`.
  - `OceanPhysics` (`res://autoload/OceanPhysics.gd`) — Phổ **6 sóng Gerstner** đồng bộ toán học 1:1 với GPU (`sample_wave_height`, `sample_wave_normal`), đường bờ siêu elip Đảo Trường Sa Lớn (`truong_sa_shore_radius`, `sample_truong_sa_terrain_y`) và vùng đệm Nhà Đảo Trưởng.
- **Display & Mobile UX:** `1280×720`, `canvas_items` + `expand`, `window/handheld/orientation=4` (Sensor Landscape), `ETC2/ASTC` enabled, `MSAA 3D = 2x`, `emulate_touch_from_mouse=true`.

---

## 2. Cấu Trúc Thư Mục Dự Án (Wave 1 + Wave 2)

```text
C:\TruongSaCommander_Godot4\
├── project.godot                          # Cấu hình Godot 4.7.2 Metal iOS, Jolt Physics, Autoloads & Occlusion
├── export_presets.cfg                     # Preset 0: iOS (unsigned .xcodeproj), Preset 1: Windows Desktop
├── apps.json                              # SideStore / AltStore Source feed (tự cập nhật từ CI)
├── ChayThuGame.bat                        # Phím tắt nhấp đúp chơi thử 1280×720 trên Windows
├── GEMINI.md                              # 6 quy tắc hiệu năng Metal iOS & lệnh kiểm định bắt buộc
├── PROJECT_CONTEXT.md                     # Tài liệu kiến trúc & bản đồ tọa độ (file này)
├── .github/workflows/build-ios-ipa.yml    # CI macOS tự biên dịch .ipa unsigned + Release + cập nhật apps.json
├── autoload/
│   ├── GameState.gd                       # Đồng hồ 24h, thời tiết calm/rain/storm, quỹ đạo mặt trời/trăng, Kelvin wake
│   └── OceanPhysics.gd                    # 6 sóng Gerstner CPU/GPU, siêu elip đảo & địa hình mẫu
├── shaders/
│   ├── atmospheric_sky.gdshader           # Sky shader Rayleigh/Mie + mây cumulus + sao đêm + Mặt trăng
│   ├── gerstner_ocean.gdshader            # Đại dương 6 sóng Gerstner + Fresnel + SSS ngọc bích + Kelvin + Early-Z cutout
│   └── foliage_wind.gdshader              # Gió biển GPU cho MultiMesh + nở hoa Bàng Vuông phát sáng đêm
├── scenes/
│   ├── main.tscn                          # Cảnh tổng hợp Wave 1 + Wave 2 (Sky, 1 SunLight, Ocean, NavRegion + 9 cảnh Wave 2)
│   ├── world/
│   │   ├── main_world.gd                  # Điều phối khí quyển 24h, Occluder, [E] boarding/stations, Lệnh Chỉ Huy, Toast & --bake-navmesh
│   │   ├── world_builder_utils.gd         # Cache vật liệu PBR, lưới Tetrapod 4 chân, chuẩn hóa GLB & Occluder box
│   │   ├── radial_ocean.gd                # Lưới đại dương xuyên tâm bám camera hiện hành (4–12m gần, giãn ra 8km chân trời)
│   │   ├── TruongSaIsland.tscn / .gd      # Địa hình siêu elip, kè Tetrapod, 9 công trình trung tâm, Sân bay 09/27 & đường chạy 1.05km
│   │   ├── NavalDockyard.tscn / .gd       # Quân Cảng Chính + Xưởng Đông + Đê SE + Cẩu trục + Xưởng mái vòm (đã gỡ tàu tĩnh Wave 1)
│   │   ├── MainlandPort.tscn / .gd        # Cảng Khách & Hàng Hóa Đất Liền + Cầu nhánh Tây + Nhà Ga + Cẩu container
│   │   ├── FishingLockAndTown.tscn / .gd  # Âu Tàu Ngư Dân (4 TauCa.glb lịch 24h có LOD) + Thị trấn dân cư đầy đủ dịch vụ
│   │   ├── MarineBaseAndDefense.tscn /.gd # Căn cứ Lữ đoàn HQĐB 147 + 2 trận địa S-400 + Bastion-P SE + 3 trạm kiểm tra SSCĐ [E]
│   │   ├── DK1Platform.tscn / .gd         # Nhà Giàn DK1/15 ngoài khơi (1555, 0, 1315): sàn Y=12m, cầu thang đi bộ, Helipad Y=17.5m
│   │   ├── FloraMultiMesh.tscn / .gd      # 100% GPU MultiMesh: Bàng Vuông, Phong Ba, Phi Lao, Dừa, Rau Muống Biển
│   │   └── truong_sa_navmesh.tres         # NavigationMesh nướng sẵn toàn đảo, 3 cảng & Lữ đoàn 147 (1.579 đa giác, 1.449 đỉnh)
│   ├── vehicles/
│   │   ├── CommanderJeep.tscn / commander_jeep.gd     # Xe chỉ huy UAZ-469 4x4 (VehicleBody3D Jolt), còi 15m, cabin/chase cam, đèn pha
│   │   ├── IslandTraffic.tscn / island_traffic.gd     # Giao thông AI tự hành: Kamaz 6x6, Xe bồn sân bay, BTR-60PB (nhường đường <10m)
│   │   ├── CQBoat.tscn / cq_boat.gd                   # Xuồng tuần tra CQ-01 tự lái 36kt, 2 động cơ quay + chân vịt, Gerstner + Kelvin wake
│   │   ├── SSN189Submarine.tscn / ssn189_submarine.gd # Tàu ngầm hạt nhân SSN-189 6-DOF (lặn 360m, VLS/ngư lôi, kính tiềm vọng, AI XO tuần tra)
│   │   ├── SurfaceFleet.tscn / surface_fleet.gd       # Biên đội tàu mặt nước: HQ-015 Trần Hưng Đạo, TT-400TP HQ-377 (tuần tra DK1), HQ-561 (lịch 24h)
│   │   ├── Casa212Aviation.tscn / casa212_aviation.gd # Máy bay tuần thám CASA-212 tự hành 9 pha trên đường băng 09/27
│   │   └── HelicopterEC225.tscn / helicopter_ec225.gd # Trực thăng EC-225 Super Puma: bay ngắm đảo 45s & bay khứ hồi Trường Sa <-> DK1/15
│   ├── characters/
│   │   └── player.tscn / player_controller.gd # CharacterBody3D (group "player"), FPP/TPP, set_player_active(), teleport_to(), PC/Touch
│   ├── ui/
│   │   └── touch_hud.tscn / touch_hud.gd  # Safe-Area iPhone, Joystick, nút [E] ngữ cảnh, thanh hành động phương tiện, menu "Lệnh", Toast 4s
│   └── interiors/                         # Sẵn sàng Wave 3 (LightmapGI)
├── scripts/
│   └── update_apps_json.py                # Cập nhật apps.json đúng từng byte cho SideStore
└── assets/
    ├── models/                            # 15 file PBR .glb không nén Draco (14.4 MB tổng):
    │                                      #   Wave 1: TauNgam, TauKhuTruc, TauCa
    │                                      #   Wave 2 Land: UAZ469_Jeep, Kamaz6x6, FuelTruck, BTR60PB
    │                                      #   Wave 2 Naval: CQ01_Boat, TT400TP_HQ377, HQ561_Vessel
    │                                      #   Wave 2 Air & Defense: EC225_Heli, CASA212_Plane, S400_TEL, BastionP_TEL, PT76_Tank
    └── icons/                             # icon-512.png, icon-192.png, apple-touch-icon.png, icon-1024.png (RGB8)
```

---

## 3. Bản Đồ Tọa Độ Thế Giới (Wave 1 + Wave 2)

*(Hệ trục Godot 3D: `+X` Đông, `-X` Tây, `-Z` Bắc, `+Z` Nam, `Y = 0` mực nước biển)*

### A. Hạ tầng Đảo Trường Sa Lớn & 3 Cảng (Wave 1)

| Phân khu / Công trình | Tọa độ `(X, Z)` | Cao độ `Y` & Ghi chú |
| :--- | :--- | :--- |
| **Tâm Đảo Trường Sa Lớn (Siêu elip)** | `(0, -240)` | `rx = 304m`, `rz = 162..184m` (`p = 2.45`), cỏ `+2.40m`, đường `+2.48m`, quảng trường `+2.52m`, kè `+2.60m` |
| **Cột Mốc Chủ Quyền / Cột Cờ (`19.5m`)** | `(0, -138)` / `(0, -155)` | Trung tâm Quảng trường quân sự (`x ∈ [-57, 57], z ∈ [-232, -108]`) |
| **Đài Chỉ Huy / Nhà Khách / Radar** | `(0, -218)` / `(-46, -172)` / `(-64, -226)` | Công trình chỉ huy trung tâm có đèn cửa sổ đêm & Occluder |
| **Chùa Trường Sa / Hải Đăng (`30m`)** | `(118, -192)` / `(86, -192)` | Hải đăng có nón sáng thể tích quay 360° ban đêm (0 đèn động) |
| **Sân Bay `09/27` & Helipad `H`** | Đường băng `(0, -326)` (`340×24m`); Helipad `(128, -266)` | Hangar `(-14, -278)`, Đài Không Lưu `(46, -274)`, đèn đường băng `MultiMesh` |
| **Đường Chạy Bộ `1.05km`** | `x ∈ [-186, +186], z ∈ [-356, -248]` | Mặt đường đất đỏ `Y = 2.58m`, 10 cột mốc `100m..1000m` |
| **Ô Trống Chờ Nhà Đảo Trưởng** | `(120, -124)` (`x ∈ [108, 132], z ∈ [-134, -114]`) | **Giữ sạch 100%** ven biển Đông Nam (đã xác minh `nav_err = 0.00m`, `CLEAR`) |
| **Quân Cảng Chính & Xưởng Đông** | Chính `x ∈ [10, 126], z ∈ [-10, 6]`; Đông `x ∈ [126, 224], z ∈ [-14, 4]` | Mặt cầu `+2.85m`, Đê SE `x ∈ [220, 236], z ∈ [-14, 36]`, Cẩu `(162, -6)`, Xưởng mái vòm `(198, -8.5)` |
| **Cảng Khách & Hàng Đất Liền** | Cầu `x ∈ [-110, -18], z ∈ [-48, -32]` | Cầu nhánh Tây `x ∈ [-29, -19], z ∈ [-108, -48]`, Nhà Ga `(-56, -44.5)`, Cẩu container `(-84, -39)` |
| **Âu Tàu Ngư Dân & Thị Trấn Tây** | Âu `x ∈ [-285, -148], z ∈ [-118, -42]`; Thị trấn `x ∈ [-255, -80], z ∈ [-262, -145]` | 4 tàu cá `TauCa.glb` lịch 24h, Trường Học, Trạm Y Tế `(-124, -168)`, Nhà Văn Hóa, Điện Mặt Trời & Lọc RO |

### B. Phương Tiện, Hải Quân, Không Quân, Căn Cứ & Nhà Giàn DK1 (Wave 2)

| Đối tượng / Phân khu | Tọa độ `(X, Y, Z)` | Chức năng & Tương tác |
| :--- | :--- | :--- |
| **Xe Chỉ Huy UAZ-469 (`CommanderJeep`)** | `(108.0, 2.65, -135.0)` | Tự lái 4×4 Jolt Physics (`[E]`, `radius = 5.5m`), còi 15m (`H`/`"horn"`), góc nhìn Cabin/Góc 3 (`V`/`"cam"`), đèn pha (`L`/`"lights"`) |
| **Giao Thông Quân Sự (`IslandTraffic`)** | Kamaz 6×6 (vòng đảo), FuelTruck (sân đỗ), BTR-60PB (`x[156,241], z[-241,-157]`) | Chạy kín theo `Path3D`, bánh quay + lái cầu trước, tự phanh nhường `<10m` cho `"player"`, `"island_npcs"`, `"interactable_vehicles"` |
| **Xuồng Tuần Tra `CQ-01` (`CQBoat`)** | `(106.0, 0.0, -17.6)` (lên từ cầu `(106, 2.85, -9.5)`) | Tự lái 36kt (`[E]`, `radius = 12m`), 2 động cơ xoay + chân vịt, tránh đảo/cầu cảng, nút `cam` / `beacon` / `dock` |
| **Tàu Ngầm `SSN-189 Bạch Đằng`** | `(68.0, 0.0, 18.0)` (lên từ cầu `(68, 2.85, 5.0)`) | Tự lái 6-DOF (`[E]`, `radius = 22m`), lặn `0→360m`, lò PWR%, kính tiềm vọng, phóng VLS/ngư lôi, đèn đáy biển, **AI XO Tuần tra** |
| **Biên Đội Mặt Nước (`SurfaceFleet`)** | **HQ-015** (tuần tra / tiếp tế `(210, 0, 58)`), **HQ-377** (`(178, 0, 16)` ↔ DK1), **HQ-561** (`(-66, 0, -18)`) | HQ-377 có tia hàn bảo dưỡng khi neo & xuất kích tuần tra DK1/15; HQ-561 cập Cảng Đất Liền `08:30–11:30` & `15:00–18:00` (hạ cầu thang + cẩu hàng) |
| **Máy Bay `CASA-212` (`Casa212Aviation`)** | Sân đỗ `(16.0, 2.57, -294.0)` ↔ Đường băng `09/27` (`z = -326`) | Chu trình 9 pha tự hành liên tục: đậu → lăn Tây → cất cánh hướng Đông → tuần thám `95m` → hạ cánh trục 09 → lăn về sân đỗ |
| **Trực Thăng `EC-225` (`HelicopterEC225`)** | Sân đỗ `H` `(128.0, 2.66, -266.0)` ↔ DK1 `(1555.0, 17.5, 1315.0)` | Lên khoang (`[E]`, `radius = 10m`): `Bay ngắm đảo (45s)` ở cao độ `55m`, `Bay Nhà Giàn DK1 / Bay về Trường Sa`, `Bỏ qua nhanh`, `Góc nhìn` |
| **Căn Cứ Lữ Đoàn HQĐB 147** | `x ∈ [148, 246], z ∈ [-245.5, -150.5]` | Cổng Tây `(149.4, -192)` rộng `11.4m`, Doanh trại 2 tầng `(196, -228)`, Bãi vượt vật cản `(184, -184)`, Nhà xe Tăng-Thiết giáp `(226, -186)` (`PT-76` + `BTR-60PB` + tia hàn) |
| **Trận Địa S-400 & Bastion-P** | S-400 NW `(-218, -286)` · NE `(212, -286)` · Bastion-P SE `(168, -130)` | Tự nâng ống phóng `0°→90°` + nháy đèn đỏ lúc `14:00–14:30` hoặc bấm `[E]` tại 3 trạm kiểm tra `(-203.4, -285.5)`, `(197.4, -286.5)`, `(159.9, -138.1)` |
| **Nhà Giàn `DK1/15` (`DK1Platform`)** | `(1555.0, 0.0, 1315.0)` | Giàn chân đế thép ngập `-16m`, sàn công tác đi bộ `Y = 12.0m`, nhà chỉ huy, pin mặt trời, radar, cờ Tổ quốc, cầu thang 2 nhịp lên Helipad `Y = 17.5m` |

---

## 4. Hợp Đồng Tương Tác `[E]`, Điều Khiển Đa Điểm & Menu Lệnh

- **Shared Vehicle Contract (`group: "interactable_vehicles"`):** `CommanderJeep`, `CQBoat`, `SSN189Submarine`, `HelicopterEC225` đều triển khai đồng nhất `get_interact_prompt()`, `get_interact_world_pos()`, `get_interact_radius()`, `enter_vehicle(player)`, `exit_vehicle() -> Vector3`, `is_player_controlling()`, `set_touch_input(move_vec, look_delta)`, `get_hud_telemetry()`, `get_action_buttons()`, `trigger_action(action_id)`.
- **Trạm Kiểm Tra (`group: "interactable_stations"`):** 3 bục kiểm tra trận địa S-400 & Bastion-P triển khai `get_interact_prompt()`, `get_interact_world_pos()`, `get_interact_radius()`, `trigger_interact() -> String`.
- **Phím PC & Cảm Ứng iPhone (Safe-Area):**
  - `WASD` / Joystick trái: Di chuyển (đi bộ) hoặc Lái/Ga/Rẽ (phương tiện).
  - Kéo nửa phải màn hình (hoặc chuột phải PC): Xoay góc nhìn song song khi đang đẩy joystick (giữ nguyên vector ga khi xoay camera).
  - `E` / Nút xanh nổi góc dưới phải: Lên/Xuống phương tiện hoặc Kiểm tra trận địa SSCĐ.
  - `V` / Nút `FPP/TPP/Cam`: Đổi góc nhìn (đi bộ hoặc góc nhìn Cabin/Kính tiềm vọng của phương tiện).
  - `T` (`+2h`), `Y` (tốc độ giờ), `G` (thời tiết), `R` (`Cầu Cảng`).
  - Nút **`Lệnh`** (góc trên phải): Mở bảng lệnh Chỉ Huy Trưởng điều khiển từ xa **SSN-189 xuất kích/thu hồi**, **HQ-377 tuần tra DK1/15**, **Báo động SSCĐ toàn đảo**, và di chuyển nhanh tới **Xe Jeep UAZ-469** / **Sân đỗ EC-225**.
  - Mọi tín hiệu thông báo (`horn_honked`, `boat_announcement`, `submarine_announcement`, `hq561_announcement`, `fleet_announcement`, `combat_alert_changed`, `flight_announcement`) hiển thị qua banner Toast tự mờ 4 giây trong `SafeRoot` (0 đè HUD).

---

## 5. Lệnh Kiểm Định & Nướng Lại NavMesh

```powershell
# Kiểm định bắt buộc sau mọi chỉnh sửa (0 lỗi GDScript / shader / GLB / scene)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 5

# Nướng lại NavigationMesh & xác minh 7 tuyến thông suốt + Ô trống Nhà Đảo Trưởng
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh
```
