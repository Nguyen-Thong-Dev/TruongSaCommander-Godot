# PROJECT_CONTEXT.md — Kiến Trúc & Bản Đồ Hệ Thống (Trường Sa: Chỉ Huy Trưởng `v5.0.1`)

> **Dự án:** Trường Sa: Chỉ Huy Trưởng (`C:\TruongSaCommander_Godot4`)  
> **Phiên bản:** **`v5.0.1`** (mã nguồn chốt tại commit `bd8e1c8`)  
> **Engine:** Godot `4.7.2-stable` (`Forward Mobile` -> `Metal` iOS / `Vulkan` Windows) | **Physics:** `Jolt Physics`  
> **Trạng thái kiểm toán `v5.0.1`:** `67` script `.gd`, `39` scene `.tscn`, `8` shader `.gdshader` | Tài sản repo `~29.96 MB` (`.ipa` `< 58 MB`) | GPU ngoài trời `57–282 DC` (`< 300 DC`) | `0` đèn động ngoài trời | `0/67` file `.gd` chứa Unicode emoji | `0` ObjectDB leak | NavMesh offline `3,170` đỉnh / `4,490` đa giác.

---

## 1. Cấu Hình Lõi & 8 Autoloads (`project.godot`)

- **Display & Input:** `1280x720` (`canvas_items`, `expand`), Landscape khóa ngang (`orientation=4`), `emulate_touch_from_mouse=false`, `import_etc2_astc=true`, `msaa_3d=1`, `use_occlusion_culling=true`.
- **Physics Layers:** Layer 1 `World`, Layer 2 `Vehicles_Player`, Layer 4 `NPCs`.
- **8 Autoloads (theo thứ tự khởi chạy):**
  1. `UIIcons` (`autoload/UIIcons.gd`) — Bộ 92 biểu tượng vector/procedural thuần mã cho toàn bộ HUD, Tablet, Minimap & Toast (**Zero Unicode Emoji trên iOS**).
  2. `GameState` (`autoload/GameState.gd`) — Thời gian 24h, thời tiết, chu kỳ nắng/trăng AgX (`1.48` trưa / `0.46` đêm; ambient `0.48 / 0.42 / 0.36`), trạng thái phương tiện & chế độ chơi.
  3. `OceanPhysics` (`autoload/OceanPhysics.gd`) — Hàm sóng Gerstner đồng bộ CPU/GPU, mặt nước & lực nổi cho tàu, bơi và nhà giàn.
  4. `InteriorManager` (`autoload/InteriorManager.gd`) — Quản lý 22 nội thất cô lập tại `InteriorStage` (`Y = -180m`), chuyển cảnh mượt 0.25s, cách ly Visual Layer 1/2 cho `uav_ops` & đồng bộ NPC theo khung giờ.
  5. `IslandCommandManager` (`autoload/IslandCommandManager.gd`) — Lệnh trực chiến toàn đảo, điều động tàu `HQ-571`, trực thăng tiếp tế `VN-8618`, báo động S-400/Bastion-P & nhiệm vụ chỉ huy.
  6. `AudioManager` (`autoload/AudioManager.gd`) — Tổng hợp âm thanh PCM thuần GDScript (biển, gió, động cơ, còi tàu, sonar, súng/trực thăng, nhạc đệm) với `0` file âm thanh nặng và `0` ObjectDB leak.
  7. `IslandLifeEvents` (`autoload/IslandLifeEvents.gd`) — Lịch sinh hoạt quân dân, sự kiện cầu cảng, phiên chợ sáng/chiều & thông báo phát thanh đảo.
  8. `SaveManager` (`autoload/SaveManager.gd`) — Lưu/nạp JSON tại `user://truongsa_save.json` (tự lưu khi ngủ, rời nội thất và `NOTIFICATION_APPLICATION_PAUSED`).

---

## 2. Cây Thư Mục Thực Tế (`v5.0.1`)

```text
C:\TruongSaCommander_Godot4\
├── project.godot                  # Config Godot 4.7.2, Jolt, Metal iOS, 8 Autoloads
├── export_presets.cfg             # Preset iOS (UNSIGNED01 + export_project_only=true) & Windows x64
├── apps.json                      # SideStore/AltStore Source metadata (auto-update bởi CI)
├── GEMINI.md                      # Quy tắc bất biến Metal iOS 60 FPS & quy trình xác minh
├── PROJECT_CONTEXT.md             # Tài liệu kiến trúc & bản đồ tọa độ hệ thống (file này)
├── .github/workflows/
│   └── build-ios-ipa.yml          # CI macos-latest: export Xcode + xcodebuild unsigned .ipa + Release
├── autoload/                      # 8 Autoloads: UIIcons.gd, GameState.gd, OceanPhysics.gd, InteriorManager.gd,
│                                  # IslandCommandManager.gd, AudioManager.gd, IslandLifeEvents.gd, SaveManager.gd
├── shaders/ (8)                   # atmospheric_sky.gdshader, flag_wind.gdshader, foliage_wind.gdshader,
│                                  # gerstner_ocean.gdshader, island_terrain.gdshader, scenic_window.gdshader,
│                                  # seagull_flap.gdshader, wet_pavement.gdshader
├── scenes/
│   ├── main.tscn                  # Root scene khởi chạy MainWorld + HUDs
│   ├── world/
│   │   ├── main_world.gd          # Điều phối thế giới, ánh sáng AgX, camera, bake NavMesh offline
│   │   ├── world_builder_utils.gd # CPU static mesh batcher, Matte PBR cache, collider ramp/box
│   │   ├── radial_ocean.gd        # Lưới đại dương đồng tâm tối ưu LOD theo camera
│   │   ├── TruongSaIsland.tscn + truong_sa_island.gd               # Địa hình đảo, Cột Mốc 13.8m, Cột Cờ 22.5m, Sở Chỉ Huy 3 tầng
│   │   ├── CommanderResidence.tscn + commander_residence.gd        # Nhà Riêng Thủ Trưởng, sân vườn, gara Jeep
│   │   ├── NavalDockyard.tscn + naval_dockyard.gd                  # Quân Cảng 3 cầu tàu + Ụ nổi bảo dưỡng Molniya 375
│   │   ├── MainlandPort.tscn + mainland_port.gd                    # Cảng Hành Khách, Cổng Chào, Nhà Ga & Bưu Cục
│   │   ├── FishingLockAndTown.tscn + fishing_lock_and_town.gd      # Âu Tàu, Khu dân cư, Bệnh xá, Trường học, Nhà Văn hóa
│   │   ├── island_market.gd                                        # Chợ Thị Trấn Trường Sa tại Pocket B (-83, 2.48, -179)
│   │   ├── MarineBaseAndDefense.tscn + marine_base_and_defense.gd  # Lữ đoàn HQĐB 147 + 3 trận địa S-400 NW/NE & Bastion-P SE
│   │   ├── AirfieldSecurityAndUAV.tscn + airfield_security_and_uav.gd # Sân bay, cổng an ninh, Tiểu đoàn UAV & UAV-01 trực chiến
│   │   ├── DK1Platform.tscn + dk1_platform.gd                      # Nhà Giàn DK1/15 Thế Hệ 3 liên hoàn 2 khối + 5 chiến sĩ
│   │   ├── OpenOceanWorld.tscn + open_ocean_world.gd               # Đại dương mở, 3 đảo vệ tinh, rạn san hô, cá voi/cá heo
│   │   ├── satellite_islands_builder.gd                            # Bộ dựng địa hình & kiến trúc đảo vệ tinh (CPU batched)
│   │   ├── molniya_12418_builder.gd                                # Bộ dựng biên đội tên lửa Molniya 1241.8 (HQ-375/377/378)
│   │   ├── FloraMultiMesh.tscn + flora_multimesh.gd                # MultiMesh cây Bàng Vuông, Phong Ba, Phi Lao, cỏ ven biển
│   │   ├── IslandStreetLife.tscn + island_street_life.gd           # Tiểu cảnh đường phố, đèn, băng rôn, ghế nghỉ, cọc bích
│   │   └── truong_sa_navmesh.tres                                  # Offline NavMesh (237.6 KB; 3,170 đỉnh / 4,490 đa giác)
│   ├── interiors/ (11 .tscn + 12 .gd)
│   │   ├── interior_visual_utils.gd                                # Chuẩn chiếu sáng mềm nội thất (0 LightmapGI)
│   │   ├── CommanderHomeInterior.tscn + commander_home_interior.gd
│   │   ├── CommanderOfficeInterior.tscn + commander_office_interior.gd
│   │   ├── HQCommandInterior.tscn + hq_command_interior.gd         # 3 Live Video Wall, Sa bàn 3D quần đảo, 6 sĩ quan trực ban
│   │   ├── RadarOpsRoomInterior.tscn + radar_ops_room_interior.gd
│   │   ├── MarineBarracksInterior.tscn + marine_barracks_interior.gd
│   │   ├── MeteoStationInterior.tscn + meteo_station_interior.gd
│   │   ├── SubmarineInterior.tscn + submarine_interior.gd          # 5 khoang Kilo 636 HQ-182 (lái tàu ngay từ khoang CIC)
│   │   ├── CivilianHousesInterior.tscn + civilian_houses_interior.gd # 7 biến thể (Nhà Khách Thủ Đô + 6 Nhà Dân)
│   │   ├── PublicServicesInterior.tscn + public_services_interior.gd # 6 biến thể (Y tế, Trường, Thư viện, Nhà Ga, Quán, Âu Tàu)
│   │   └── UAVOpsInterior.tscn + UAVBarracksInterior.tscn + uav_battalion_interior.gd
│   ├── vehicles/
│   │   ├── CommanderJeep.tscn + commander_jeep.gd                  # Xe Jeep Thủ Trưởng + Tài xế Hùng (Dijkstra 8 điểm đến)
│   │   ├── IslandTraffic.tscn + island_traffic.gd                  # Xe vận tải Kamaz 6x6, xe tra nạp sân bay, BTR-60PB tuần tra
│   │   ├── CQBoat.tscn + cq_boat.gd                                # Xuồng chủ quyền CQ-01 (tự lái + Outward Heel)
│   │   ├── SSN189Submarine.tscn + ssn189_submarine.gd + kilo_636_builder.gd # Tàu ngầm Kilo 636 HQ-182 Hà Nội (tự lái)
│   │   ├── CSB8002Vessel.tscn + csb8002_vessel.gd + csb8002_model_builder.gd + csb_sar_heli.gd # CSB 8002 + IBS + SAR-01
│   │   ├── SurfaceFleet.tscn + surface_fleet.gd + hq571_model_builder.gd # Tàu vận tải HQ-571 Trường Sa (K122, 5 pha)
│   │   ├── Casa212Aviation.tscn + casa212_aviation.gd              # Máy bay tuần thám biển CASA-212 hoạt động tại sân bay
│   │   ├── HelicopterEC225.tscn + helicopter_ec225.gd              # Trực thăng EC-225 Thủ Trưởng (bay tự do & tuyến DK1/15)
│   │   ├── dk1_resupply_heli.gd                                    # Trực thăng tiếp tế tự hành VN-8618 (09:30 & 15:30 + khẩn)
│   │   └── commander_drone.gd                                      # Flycam cá nhân CommanderDrone (Manual/Orbit/Tour/RTH)
│   ├── characters/
│   │   ├── humanoid_rig_helper.gd                                  # Khung xương nhân vật chuẩn FK (đi bộ, bơi, chào, xà đơn/kép)
│   │   ├── PlayerCommander.tscn + player_commander.gd              # Thủ Trưởng (đi bộ, chạy, bơi biển, leo DK1/cảng, tương tác)
│   │   ├── IslandNPC.tscn + island_npc.gd                          # Hành vi đơn thể NPC, thoại, trang phục học sinh/quân phục
│   │   └── LivingIslandAI.tscn + living_island_ai.gd               # Điều phối 56 NPC có tên riêng theo lịch ngày/đêm & phiên chợ
│   ├── ui/
│   │   ├── WelcomeTitleScreen.tscn + welcome_title_screen.gd       # Màn hình chào, chọn tiếp tục/chơi mới & cài đặt chất lượng
│   │   ├── tactical_hud_widgets.gd                                 # Widget Modern Naval Glass: HeadingTape, EOTSlider, RudderArc
│   │   ├── ExplorationHUD.tscn + exploration_hud.gd                # HUD đi bộ/bơi, joystick đa điểm, nút tương tác/Flycam
│   │   ├── VehicleHUD.tscn + vehicle_hud.gd                        # HUD Jeep, CQ-01, EC-225 (nút Ga/Phanh đa điểm theo touch index)
│   │   ├── SubmarineHUD.tscn + submarine_hud.gd                    # HUD tác chiến Kilo 636 HQ-182 (lặn/nổi, kính tiềm vọng, sonar)
│   │   ├── csb8002_hud.gd                                          # HUD CSB 8002 (Chase/Bridge/Walk, Autopilot, SAR-01, vòi rồng)
│   │   ├── uav_pilot_hud.gd                                        # HUD điều khiển UAV-01 & CommanderDrone (khung ngắm quang điện tử)
│   │   ├── CommanderTablet.tscn + commander_tablet.gd              # Máy tính bảng Chỉ Huy (bản đồ chiến thuật, điều động, dịch chuyển)
│   │   └── perf_analog_hud.gd                                      # Bảng đo FPS/Draw Calls/VRAM thực thời trên iPhone/Desktop
│   ├── minigames/ (3)             # fishing_minigame.gd, guitar_minigame.gd, volleyball_minigame.gd
│   └── systems/ (1)               # sit_chill_controller.gd (ngồi nghỉ băng ghế, ngắm biển/quảng trường)
├── scripts/ (8 Python)            # Sinh texture PBR/biển hiệu/lá cây/nội thất/nhân vật & update_apps_json.py
└── assets/                        # models (40 file, 7.91 MB), textures (241 file, 17.32 MB), icons (0.24 MB)
```

---

## 3. Bản Đồ Tọa Độ Thế Giới & Công Trình Trọng Điểm

### 3.1. Đảo Trường Sa Lớn — Quảng Trường, Chỉ Huy & Đời Sống
| Khu vực / Công trình | Tọa độ thế giới `(X, Y, Z)` | Chi tiết kiến trúc & tương tác `v5.0.1` |
|---|---|---|
| **Cột Mốc Chủ Quyền** | `(0.0, 2.52, -138.0)` | Đài granite 4 bậc `10.4m x 10.4m`, 8 trụ inox dây xích catenary, thân bia cao `13.8m` |
| **Cột Cờ Tổ Quốc** | `(0.0, 2.52, -155.0)` | Đài lan can trắng-đỏ, phù điêu mỏ neo Hải Quân, cột inox cao `22.5m` + lá cờ shader gió |
| **Sở Chỉ Huy Liên Hợp (3 tầng)** | `(0.0, 2.52, -218.0)` | Cửa chính `hq_command` `(0, 2.52, -207.2)`, Cánh Đông `commander_office` `(14, 2.52, -209.0)`; 3 màn hình Live Video Wall, Sa bàn 3D, 6 sĩ quan |
| **Chợ Thị Trấn Trường Sa** | `(-83.0, 2.48, -179.0)` | Pocket B (`18m x 14m`), lối nối mở rộng `9m` ra đường trục, tiểu thương cố định & lịch đi chợ theo khung giờ |
| **Nhà Riêng Thủ Trưởng** | `(115.85, 2.85, -125.2)` | Gara xe Jeep, giường ngủ (lưu game & qua ngày), sân vườn ven bờ Đông |
| **Doanh Trại Lữ Đoàn HQĐB 147** | `x ∈ [148..246], z ∈ [-245.5..-150.5]` | Cửa `(196, 2.80, -219.2)`, bãi vượt vật cản & khu xà đơn/xà kép hoạt ảnh chuẩn FK |
| **Trận địa `S-400` Tây Bắc (NW)** | `(-221.0, 2.46, -280.0)` | Khuôn viên kiên cố `54m x 40m`, cổng & bục kiểm tra phía Đông `(-195.5, 2.48, -280.0)` |
| **Trận địa `S-400` Đông Bắc (NE)** | `(221.0, 2.46, -278.0)` | Khuôn viên kiên cố `54m x 44m`, cổng & bục kiểm tra phía Tây `(195.5, 2.48, -278.0)` |
| **Trận địa `Bastion-P` Đông Nam (SE)** | `(169.0, 2.46, -134.0)` | Khuôn viên `54m x 26m` (`z <= -118`), cổng & bục kiểm tra Tây Bắc `(144.0, 2.48, -138.0)` |
| **Sân Bay & Tiểu Đoàn UAV** | Cổng `(24.0, 2.52, -254.0)` | Đường băng CASA-212, bãi EC-225 `(128, 2.66, -266)`, bãi riêng tiếp tế `HelipadH_Supply` `(156, 2.66, -266)` cho `VN-8618`, hangar UAV `(-116, 2.52, -274.5)` |

### 3.2. Hạm Đội, Quân Cảng Mở Rộng & Cảng Hành Khách
| Khu vực / Tàu | Tọa độ `(X, Y, Z)` | Vai trò & khả năng vận hành |
|---|---|---|
| **Quân Cảng — Cầu 1** | `x ∈ [10..126], z ∈ [-10..6]` | Bến tàu ngầm **`Kilo 636 HQ-182 Hà Nội`** tại `(68, 0, 16.5)` (tự lái từ cầu cảng, khoang CIC hoặc Tablet; cửa xuống 5 khoang `(58, 2.85, 4.4)`), bến **`CQ-01`** `(106, -11.4)`, điểm câu cá `(48, 2.85, 3.0)` |
| **Quân Cảng — Cầu 2** | `x ∈ [142..158], z ∈ [6..100]` | Mạn Tây: **`Kilo 636 HQ-183`** (tĩnh); Mạn Đông: tàu tên lửa **`Molniya 1241.8 HQ-377`** |
| **Quân Cảng — Cầu 3** | `x ∈ [210..226], z ∈ [6..108]` | Mạn Tây: **`Molniya 1241.8 HQ-378`**; Mạn Đông: tàu cảnh sát biển **`CSB 8002`** (DN-2000) tại `(236.5, 0, 58)` — tự lái, Buồng lái IBS 270°, đi bộ liền mạch trên tàu kể cả khi chạy `18+ knots`, kèm trực thăng **`SAR-01`** |
| **Khu Kỹ Thuật & Ụ Nổi** | `x ∈ [292..314], z ∈ [20..96]` | Ụ nổi nâng **`Molniya 1241.8 HQ-375`** tại `(303, 1.8, 58)` trên đà kê sống đáy + 2 cẩu xoay & giàn giáo 2 tầng |
| **Cảng Hành Khách Đất Liền** | Nhà ga `(-56.0, 2.85, -38.8)` | Cổng Chào Cảng Hành Khách + tàu vận tải Hải Quân **`HQ-571 Trường Sa`** (lớp K122, `68m x 12.6m`) tự hành 5 pha spline & chân vịt ngang cập bến `(-66.0, 0.0, -24.8)` |

### 3.3. Đại Dương Mở, Nhà Giàn `DK1/15` & 3 Đảo Vệ Tinh
| Điểm đến ngoài khơi | Tọa độ `(X, Y, Z)` | Chi tiết |
|---|---|---|
| **Nhà Giàn `DK1/15` Thế Hệ 3** | `(1555.0, 0.0, 1315.0)` | Cấu trúc liên hoàn 2 khối có cầu nối: sàn đáp trực thăng `Y=17.5m`, cabin 2 phòng đi bộ liền mạch `Y=13.5m`, 5 chiến sĩ trực chiến, cầu thang cập xuồng + **leo `[E]` trực tiếp từ trạng thái bơi** |
| **Cầu Hàng Không Tiếp Tế `VN-8618`** | `(156, 2.66, -266) <-> DK1/15` | Trực thăng vận tải tự hành 8 pha bay tự động `09:30` & `15:30` (hoặc gọi khẩn trên Tablet); tự động chuyển **hover-sling** thả hàng tại `(1566, 25.5, 1315)` nếu bãi đáp DK1 đang có EC-225 |
| **Đảo Song Tử Tây** | `(-720.0, 0.0, -1650.0)` | Đảo vệ tinh phía Bắc — địa hình hữu cơ, kè chắn sóng, đài chỉ huy & hải đăng |
| **Đảo Sinh Tồn** | `(1320.0, 0.0, 340.0)` | Đảo vệ tinh phía Đông — tuần tra tàu mặt nước/tàu ngầm |
| **Đảo Nam Yết** | `(-1350.0, 0.0, -280.0)` | Đảo vệ tinh phía Tây |
| **Rạn San Hô & Đáy Biển** | Rạn `(-1275, 0, -1515)` · Xác tàu `(2260, -182, -2500)` | Mục tiêu lặn thám hiểm Kilo 636, cùng Cá Voi Xanh `(580, -4.5, 680)` & đàn Cá Heo `(340, 0, 260)` |

---

## 4. Danh Mục Nội Thất (22 Nội Thất Cô Lập + 2 Nội Thất Đi Bộ Liền Mạch)

### 4.1. 22 Nội Thất Cô Lập Quản Lý Bởi `InteriorManager` (`InteriorStage` tại `Y = -180m`, 0 `LightmapGI`)
| # | `building_id` | Tên công trình | Tọa độ cửa ngoài `(X, Y, Z)` | Scene |
|---|---|---|---|---|
| 1 | `commander_home` | Nhà Riêng Thủ Trưởng | `(115.85, 2.85, -125.20)` | `CommanderHomeInterior.tscn` |
| 2 | `commander_office` | Phòng Làm Việc Thủ Trưởng | `(14.0, 2.52, -209.0)` | `CommanderOfficeInterior.tscn` |
| 3 | `hq_command` | Sảnh Đài Chỉ Huy Trường Sa | `(0.0, 2.52, -207.2)` | `HQCommandInterior.tscn` |
| 4 | `radar_ops` | Phòng Điều Hành Trạm Radar | `(-64.0, 2.52, -219.5)` | `RadarOpsRoomInterior.tscn` |
| 5 | `marine_barracks` | Doanh Trại Lữ Đoàn HQĐB 147 | `(196.0, 2.80, -219.2)` | `MarineBarracksInterior.tscn` |
| 6 | `meteo_station` | Trạm Khí Tượng Thủy Văn | `(-174.0, 2.48, -252.8)` | `MeteoStationInterior.tscn` |
| 7 | `submarine_interior` | Khoang Tàu Ngầm Kilo 636 HQ-182 (5 khoang) | `(58.0, 2.85, 4.4)` | `SubmarineInterior.tscn` |
| 8 | `guest_house` | Nhà Khách Thủ Đô | `(-34.2, 2.52, -172.0)` | `CivilianHousesInterior.tscn` |
| 9–14 | `civilian_house_1..6` | 6 Nhà Dân Thị Trấn (Anh Minh -> Chú Sơn) | `x ∈ [-195.8..-104.0], z ∈ [-213..-177]` | `CivilianHousesInterior.tscn` |
| 15 | `medical_clinic` | Trạm Y Tế Quân Dân Y | `(-132.0, 2.48, -168.0)` | `PublicServicesInterior.tscn` |
| 16 | `school` | Trường Tiểu Học Trường Sa | `(-142.0, 2.52, -232.6)` | `PublicServicesInterior.tscn` |
| 17 | `library_hall` | Nhà Văn Hóa & Thư Viện | `(-209.0, 2.48, -218.0)` | `PublicServicesInterior.tscn` |
| 18 | `mainland_terminal` | Nhà Ga Cảng Khách & Bưu Cục | `(-56.0, 2.85, -38.8)` | `PublicServicesInterior.tscn` |
| 19 | `town_cafe` | Quán Nước & Tạp Hóa Quân Dân | `(-210.8, 2.48, -172.0)` | `PublicServicesInterior.tscn` |
| 20 | `seafood_house` | Trạm Thu Mua Hải Sản Âu Tàu | `(-174.0, 2.65, -122.85)` | `PublicServicesInterior.tscn` |
| 21 | `uav_ops` | Nhà Điều Hành Tiểu Đoàn UAV *(Layer 1/2 Live Feed)* | `(-84.0, 2.52, -264.0)` | `UAVOpsInterior.tscn` |
| 22 | `uav_barracks` | Nhà Ở Bộ Đội Tiểu Đoàn UAV | `(-146.0, 2.52, -264.0)` | `UAVBarracksInterior.tscn` |

### 4.2. 2 Cụm Nội Thất Đi Bộ Liền Mạch Gắn Trực Tiếp Trên Ngoại Thất
- **Tàu `CSB 8002` (DN-2000):** Đi bộ không giật (Zero-Drift) giữa Buồng lái IBS 270°, cánh gà đài lái, cầu thang, Phòng CIC, Phòng sinh hoạt/Y tế & Sàn đáp đuôi `SAR-01` ngay cả khi tàu hành trình `18+ knots` (tối đa 2 `OmniLight3D` tầm ngắn chỉ bật khi ở trong khoang).
- **Nhà Giàn `DK1/15` Thế Hệ 3:** Đi bộ liền mạch giữa khối nhà chính 2 phòng (trực ban chỉ huy + sinh hoạt bộ đội), hành lang, cầu nối sang khối phụ, sân trực thăng `Y=17.5m` và cầu thang xuống bến mặt nước.

---

## 5. Gameplay, Bầu Trời, Vật Lý & Giao Diện V5

- **`UAV-01` Trực Chiến & Tự Lái:** Tuần tra trực quan trên quỹ đạo elip `RX=210m, RZ=165m`, tâm `(0, 71, -180)`, cao độ `66.8–75.2m`. Vào phòng `uav_ops` ngồi ghế điều khiển để trực tiếp lái `UAV-01` bay khắp quần đảo qua `UAVPilotHUD`; khi rời ghế `UAV-01` tự động quay lại quỹ đạo tuần tra (chặn mở Tablet khi đang bay để tránh xung đột hiển thị đảo).
- **Flycam Cá Nhân (`CommanderDrone`):** Khởi phóng trực tiếp từ `ExplorationHUD`, 4 chế độ (`Manual`, `Orbit`, `Tour Đảo` `55–85m`, `RTH`), tốc độ ngang `22 m/s`, trần `220m`, tầm xa `1200m`.
- **Thủ Trưởng Bơi Biển:** Chuyển trạng thái bơi mượt khi xuống nước, kẹp camera TPP trên mặt sóng tránh nhìn xuyên lòng biển, leo trực tiếp `[E]` lên Nhà Giàn `DK1/15` hoặc cầu cảng.
- **Vật Lý Phương Tiện & AI Đường Bộ:**
  - **Outward Ship Heel:** Tàu `CSB 8002`, `HQ-182`, `CQ-01` nghiêng thực tế ngược hướng rẽ theo tốc độ và góc bánh lái.
  - **Tài xế Hùng (`CommanderJeep`):** Điều hướng đồ thị đường bộ Dijkstra bám đúng tim đường nhựa tới **8 điểm đến** (`Nhà Riêng`, `Đài Chỉ Huy`, `Sân Bay / UAV`, `Chợ Đảo`, `Bệnh Xá / Thị Trấn`, `Quân Cảng`, `Cảng Khách`, `Âu Tàu`).
  - **56 NPC Đảo Sống (`LivingIslandAI`):** Phối hợp tuần tra, canh cổng, trực phòng HQ/UAV/Radar, đi học, đánh bóng chuyền, bán hàng & đi chợ theo khung giờ thực.
- **Modern Naval Glass HUD:** Nền kính xanh đen mờ `Color(0.03, 0.09, 0.16, 0.84)`, viền cyan/vàng đồng `1px`, chiếm `< 14%` màn hình, tái sử dụng `HeadingTapeControl`, `EOTThrottleSlider` & `RudderArcControl` (`tactical_hud_widgets.gd`), xử lý nút giữ đa điểm theo `event.index` và 100% icon qua `UIIcons`.

---

## 6. Lịch Sử Phiên Bản Tóm Tắt

- **V1.0–V1.5:** Nền tảng Godot 4.7.2 + Jolt Physics + đại dương Gerstner + Đảo Trường Sa Lớn + biên dịch `.ipa` unsigned qua GitHub Actions/SideStore.
- **V2.0:** Xây dựng hệ thống nội thất cô lập, 56 NPC `LivingIslandAI`, minigame (câu cá, guitar, bóng chuyền), trực thăng `EC-225` & `CommanderTablet`.
- **V3.0:** Mở rộng Quân Cảng 3 cầu + Ụ nổi, biên đội `Molniya 1241.8`, tàu cảnh sát biển `CSB 8002` + `SAR-01`, tàu ngầm `Kilo 636 HQ-182/183`, Tiểu đoàn UAV (`uav_ops` & `uav_barracks`).
- **V4.0–V4.1:** Chuẩn hóa ánh sáng AgX + Matte PBR cho màn hình iPhone OLED, CPU static batching (`< 300 DC`), tối ưu VRAM/ASTC & SideStore `apps.json`.
- **V5.0.0:** Đại tu 6 Wave — Zero Unicode Emoji (`UIIcons`), Modern Naval Glass HUD, Outward Heel, Tài xế Hùng Dijkstra, bơi biển, đại tu 3 lớp tàu (`CSB 8002`, `Kilo 636`, `HQ-571 Trường Sa`), `UAV-01` tự lái & `CommanderDrone`, Chợ Trường Sa & 3 trận địa tên lửa mở rộng, Cột Mốc `13.8m`/Cột Cờ `22.5m`/Sở Chỉ Huy 3 tầng, `DK1/15` Thế Hệ 3 & trực thăng tiếp tế `VN-8618`, nướng offline NavMesh mới.
- **V5.0.1 (`bd8e1c8`):** Hotfix QA 20 hạng mục trên GPU Vulkan — sửa lỗi ẩn đảo khi mở Tablet lúc lái UAV, leo `DK1/15` từ mặt nước & lưới bảo vệ, bãi đỗ `VN-8618`, đa chạm nút `Ga`/`Phanh` & `+ALT`/`-ALT`, lái EOT, giá đỡ S-400, lộ trình Hùng & nhãn bản đồ `HQ-571`.

---

## 7. Lệnh Kiểm Định & Phát Hành (PowerShell 5.1)

```powershell
# 1. Kiểm tra import & chạy không lỗi (bắt buộc 0 error, 0 ObjectDB leak)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import; if ($?) { & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 3 }

# 2. Nướng lại NavMesh offline khi sửa địa hình/công trình đảo
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh

# 3. Gắn tag & kích hoạt GitHub Actions dựng .ipa + cập nhật SideStore apps.json
git tag v5.0.1; if ($?) { git push origin main --tags }
```
