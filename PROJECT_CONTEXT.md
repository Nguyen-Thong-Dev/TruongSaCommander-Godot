# PROJECT_CONTEXT.md — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 Native)

> **Đường dẫn dự án:** `C:\TruongSaCommander_Godot4`  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)  
> **Repository:** `https://github.com/Nguyen-Thong-Dev/TruongSaCommander-Godot.git`  
> **SideStore Source URL:** `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json`  
> **Trạng thái hiện tại:** **Wave 1 — Core World & Environment (Đảo Trường Sa Lớn, Bầu Trời 24h, Đại Dương 6 Sóng Gerstner 8km, 3 Cảng Biển, Thị Trấn, Thảm Thực Vật 100% GPU MultiMesh, NavMesh Nướng Sẵn & OccluderInstance3D)**

---

## 1. Kiến Trúc & Cấu Hình Cốt Lõi (`project.godot`)

- **Features:** `4.7`, `Mobile`
- **Renderer:** `mobile` (`rendering/rendering_device/driver.ios="metal"`, Vulkan trên Windows)
- **Physics 3D:** `Jolt Physics`
- **Occlusion Culling:** `rendering/occlusion_culling/use_occlusion_culling=true` (`OccluderInstance3D` + `ArrayOccluder3D`)
- **Autoloads:**
  - `GameState` (`res://autoload/GameState.gd`) — Đồng hồ 24h (`00:00–23:59`, mặc định `06:45`), 3 trạng thái thời tiết (`calm`, `rain`, `storm`), quỹ đạo Mặt trời/Mặt trăng, chu kỳ nở hoa Bàng Vuông đêm (`18:30–05:30`), đèn Hải Đăng đêm & telemetry rẽ sóng Kelvin.
  - `OceanPhysics` (`res://autoload/OceanPhysics.gd`) — Phổ **6 sóng Gerstner** đồng bộ toán học 1:1 với GPU (`sample_wave_height`, `sample_wave_normal`), hàm đường bờ siêu elip Đảo Trường Sa Lớn (`truong_sa_shore_radius`, `sample_truong_sa_terrain_y`) và vùng đệm Nhà Đảo Trưởng.
- **Display & Mobile UX:** `1280×720`, `canvas_items` + `expand`, `window/handheld/orientation=4` (Sensor Landscape), `ETC2/ASTC` enabled, `MSAA 3D = 2x`, `emulate_touch_from_mouse=true`.

---

## 2. Cấu Trúc Thư Mục Dự Án (Wave 1)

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
│   ├── GameState.gd                       # Đồng hồ 24h, thời tiết calm/rain/storm, quỹ đạo mặt trời/trăng
│   └── OceanPhysics.gd                    # 6 sóng Gerstner CPU/GPU, siêu elip đảo & địa hình mẫu
├── shaders/
│   ├── atmospheric_sky.gdshader           # Sky shader Rayleigh/Mie + mây cumulus + sao đêm + Mặt trăng
│   ├── gerstner_ocean.gdshader            # Đại dương 6 sóng Gerstner + Fresnel + SSS ngọc bích + Kelvin + Early-Z cutout
│   └── foliage_wind.gdshader              # Gió biển GPU cho MultiMesh + nở hoa Bàng Vuông phát sáng đêm
├── scenes/
│   ├── main.tscn                          # Cảnh tổng hợp: Sky, 1 DirectionalLight3D, RadialOcean, NavRegion, Flora, Occluder, Player, HUD
│   ├── world/
│   │   ├── main_world.gd                  # Đồng bộ khí quyển 24h, hạt mưa GPUParticles3D, Occluder & lệnh --bake-navmesh
│   │   ├── world_builder_utils.gd         # Cache vật liệu PBR, lưới Tetrapod 4 chân, chuẩn hóa GLB & Occluder box
│   │   ├── radial_ocean.gd                # Lưới đại dương xuyên tâm bám camera (4–12m gần, giãn ra 8km chân trời)
│   │   ├── TruongSaIsland.tscn / .gd      # Địa hình siêu elip, kè Tetrapod, 9 công trình trung tâm, Sân bay 09/27 & đường chạy 1.05km
│   │   ├── NavalDockyard.tscn / .gd       # Quân Cảng Chính (SSN-189, CQ-01) + Xưởng Đông + Đê SE + Cẩu trục + Xưởng mái vòm
│   │   ├── MainlandPort.tscn / .gd        # Cảng Khách & Hàng Hóa Đất Liền + Cầu nhánh Tây + Nhà Ga + Cẩu container
│   │   ├── FishingLockAndTown.tscn / .gd  # Âu Tàu Ngư Dân (4 TauCa.glb lịch 24h có LOD) + Thị trấn dân cư đầy đủ dịch vụ
│   │   ├── FloraMultiMesh.tscn / .gd      # 100% GPU MultiMesh: Bàng Vuông, Phong Ba, Phi Lao, Dừa, Rau Muống Biển
│   │   └── truong_sa_navmesh.tres         # NavigationMesh nướng sẵn toàn đảo & 3 cảng (1.168 đa giác)
│   ├── characters/
│   │   ├── player.tscn / player_controller.gd  # CharacterBody3D FPP/TPP, WASD/Touch, phím T (+2h) / Y (tốc độ giờ) / G (thời tiết)
│   ├── ui/
│   │   ├── touch_hud.tscn / touch_hud.gd  # Safe-Area iPhone, Virtual Joystick, FPS/Driver, Đồng hồ 24h, nút +2h & Thời tiết
│   ├── interiors/                         # Sẵn sàng Wave sau (LightmapGI)
│   └── vehicles/                          # Sẵn sàng Wave sau
├── scripts/
│   └── update_apps_json.py                # Cập nhật apps.json đúng từng byte cho SideStore
└── assets/
    ├── models/                            # TauNgam.glb, TauKhuTruc.glb, TauCa.glb (đã giải nén Draco, giữ WebP)
    └── icons/                             # icon-512.png, icon-192.png, apple-touch-icon.png, icon-1024.png (RGB8)
```

---

## 3. Bản Đồ Tọa Độ Thế Giới Wave 1 (Đảo Trường Sa Lớn)

*(Hệ trục Godot 3D: `+X` Đông, `-X` Tây, `-Z` Bắc, `+Z` Nam, `Y = 0` mực nước biển)*

| Phân khu / Công trình | Tọa độ `(X, Z)` | Cao độ `Y` & Ghi chú |
| :--- | :--- | :--- |
| **Tâm Đảo Trường Sa Lớn (Siêu elip)** | `(0, -240)` | `rx = 304m`, `rz = 162..184m` (`p = 2.45`), cỏ `+2.40m`, đường `+2.48m`, quảng trường `+2.52m`, kè `+2.60m` |
| **Cột Mốc Chủ Quyền** | `(0, -138)` | Trung tâm Quảng trường quân sự (`x ∈ [-57, 57], z ∈ [-232, -108]`) |
| **Cột Cờ Tổ Quốc (`19.5m`)** | `(0, -155)` | Cờ đỏ sao vàng bay theo `GameState.wind_strength` |
| **Đài Chỉ Huy** | `(0, -218)` | Trụ sở chính 2 tầng mái ngói đỏ (có cửa sổ sáng đêm & Occluder) |
| **Nhà Khách Thủ Đô** | `(-46, -172)` | Phía Tây Quảng trường |
| **Trạm Radar** | `(-64, -226)` | Vòm Radome trắng + thanh radar quay liên tục |
| **Chùa Trường Sa** | `(118, -192)` | Mái cong nhiều tầng + cổng Tam Quan hướng Tây |
| **Ngọn Hải Đăng (`30m`)** | `(86, -192)` | Tháp sọc đỏ–trắng + nón sáng thể tích quay 360° ban đêm (0 đèn động) |
| **Sân Bóng Chuyền / Kho Hậu Cần** | `(-16, -153)` / `(42, -136)` | Khu thể thao & hậu cần quân sự |
| **Sân Bay `09/27` & Helipad `H`** | Đường băng `(0, -326)` (`340×24m`); Helipad `(128, -266)` | Hangar `(-14, -278)`, Đài Không Lưu `(46, -274)`, đèn đường băng `MultiMesh` |
| **Đường Chạy Bộ `1.05km`** | `x ∈ [-186, +186], z ∈ [-356, -248]` | Mặt đường đất đỏ `Y = 2.58m` (0 Z-fighting), 10 cột mốc `100m..1000m` |
| **Ô Trống Chờ Nhà Đảo Trưởng** | `(120, -124)` (`x ∈ [108, 132], z ∈ [-134, -114]`) | **Giữ sạch 100%** ven biển Đông Nam (0 công trình, 0 cây, 0 vật cản) |
| **Quân Cảng Chính & Xưởng Đông** | Chính `x ∈ [10, 126], z ∈ [-10, 6]`; Đông `x ∈ [126, 224], z ∈ [-14, 4]` | Mặt cầu `+2.85m`; **SSN-189** `(68, 18)`, **CQ-01** `(106, -16.5)` thoáng Đông Bắc, Đê SE `x ∈ [220, 236], z ∈ [-14, 36]`, Cẩu `(162, -6)`, Xưởng mái vòm `(198, -8.5)` |
| **Cảng Khách & Hàng Đất Liền** | Cầu `x ∈ [-110, -18], z ∈ [-48, -32]` | Cầu nhánh Tây `x ∈ [-29, -19], z ∈ [-108, -48]`, Nhà Ga `(-56, -44.5)`, Cẩu container `(-84, -39)` |
| **Âu Tàu Ngư Dân Tây Nam** | Âu `x ∈ [-285, -148], z ∈ [-118, -42]` | Cửa âu rộng `26m` tại `(-285, -78)` (đèn Đỏ `-94` / Xanh `-62`), Cầu `+2.65m`, Hải Sản `(-174, -128)`, Đá/Dầu `(-204, -128)`, Phơi Lưới `(-230, -128)`, **4 tàu cá `TauCa.glb`** ra khơi `05:30` & về âu `~15:00` (`visibility_range_end = 420m`) |
| **Thị Trấn Dân Cư & Dịch Vụ** | `x ∈ [-255, -80], z ∈ [-262, -145]` | 6 nhà dân mái ngói đỏ, Trường Tiểu Học `(-142, -238)`, **Trạm Y Tế `(-124, -168)`** (sạch đại lộ Bắc–Nam `x ∈ [-145.8, -138.2]`), Vườn Rau `(-94, -246)`, Nhà Văn Hóa `(-218, -218)`, Quán Nước `(-218, -172)`, Trạm Khí Tượng `(-174, -257)`, Điện Mặt Trời & Lọc RO `(-242, -246)` |

---

## 4. Lệnh Kiểm Định & Nướng Lại NavMesh

```powershell
# Kiểm định bắt buộc sau mọi chỉnh sửa
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 3

# Nướng lại NavigationMesh & kiểm tra 6 tuyến thông suốt toàn đảo
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh
```
