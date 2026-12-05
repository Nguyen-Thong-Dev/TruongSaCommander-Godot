# PROJECT_CONTEXT.md — Kiến Trúc & Bản Đồ Hệ Thống (Trường Sa: Chỉ Huy Trưởng `v6.1.1`)

> **Dự án:** Trường Sa: Chỉ Huy Trưởng (`C:\TruongSaCommander_Godot4`)  
> **Phiên bản:** **`v6.1.1`**  
> **Engine:** Godot `4.7.2-stable` (`Forward Mobile` -> `Metal` iOS / `Vulkan` Windows) | **Physics:** `Jolt Physics`  
> **Trạng thái kiểm toán `v6.1.1`:** `78` script `.gd` (+`qa_harness.gd`, +`fishing_boat_builder.gd`), `41` scene `.tscn`, `9` shader `.gdshader` | Thư mục `assets/` **`20.63 MiB` (`276` tệp)** (`.ipa` `< 58 MB`) | Shadow Atlas 16-bit (`2048`/`1024`) kéo VRAM `< 220 MB` | `CSB 8002 = 18 DC` ngoại thất, `CSBRhibCano = 3 DC`, `FishingBoatBuilder = 3 DC / 2,638 tris`, Khuôn viên Trường Tiểu Học `+4 DC`, Công Viên Bóng Chuyền Ven Biển Nam `+0 DC` batched, Doanh Trại Lữ Đoàn 147 chuẩn chính quy QĐNDVN (7 bảng khẩu hiệu/thi đua gộp 1 atlas `+1 DC` có LOD `220m`, hành lang BTR thoáng `>= 2.06m`) | `0` đèn động ngoài trời | `0/78` file `.gd` & `0/41` file `.tscn` chứa Unicode emoji/mũi tên (`UIIcons`) | `0` ObjectDB leak | **25 nội thất cô lập** (5 phòng Layer 1/2 kết nối sống) + **5 khoang `CSB 8002`** + **84 NPC** `LivingIslandAI` (lính gác cổng HQ & Lữ Đoàn 147 khóa khít trên bục solid, `0` kẹt Kamaz 6x6, tự thoát kẹt tường 2 nhánh `island_npc.gd`) + 6 thợ xưởng + 2 KSV ATC + 5 chiến sĩ DK1 | NavMesh offline **`268.1 KB` (`3,577` đỉnh / `5,046` đa giác)**.

---

## 1. Cấu Hình Lõi & 8 Autoloads (`project.godot`)

- **Display, VRAM & Input:** `1280x720` (`canvas_items`, `expand`), Landscape khóa ngang (`orientation=4`), `emulate_touch_from_mouse=false`, `import_etc2_astc=true`, `msaa_3d=1`, `use_occlusion_culling=true`, Shadow Atlas 16-bit (`directional_shadow/size=2048`, `16_bits=true`, `positional_shadow/atlas_size=1024`, `atlas_16_bits=true`) kéo Texture VRAM `< 220 MB`.
- **Physics Layers:** Layer 1 `World`, Layer 2 `Vehicles_Player`, Layer 4 `NPCs`.
- **8 Autoloads (theo thứ tự khởi chạy):**
  1. `UIIcons` (`autoload/UIIcons.gd`) — Bộ **94** biểu tượng vector/procedural thuần mã (gồm `arrow_left`, `arrow_right`, `gps`, `anchor`, `radar`, ...) cho toàn bộ HUD, Tablet, Minimap & Toast (**Zero Unicode Emoji trên iOS**).
  2. `GameState` (`autoload/GameState.gd`) — Thời gian 24h, thời tiết, **5 cấp độ sóng biển (`wave_scale_level` `0..4`)**, **Full HD+ MetalFX (`resolution_3d_scale`, `fps_cap` 30/60)**, **cài đặt độc lập bền vững (`user://truongsa_settings.json`: `hud_ui_scale`, `joystick_fixed`, `joystick_scale`, `joystick_offset`)**, cờ khóa input `photo_mode_open`, chu kỳ nắng/trăng AgX, GPS pin & trạng thái phương tiện.
  3. `OceanPhysics` (`autoload/OceanPhysics.gd`) — 6 sóng Gerstner Trochoidal (`sum(Q*k*A) <= 0.72` khớp 1:1 GPU shader), lực nổi 4 điểm cho tàu/bơi và **bộ định tuyến biển tránh vật cản dùng chung** (`const` typed arrays zero-alloc, `clamp_marine_destination`, `build_safe_marine_route` hỗ trợ profile mớn nước nông `"rhib"` cập sát bãi cát Trường Sa `t=1.095`, cầu cảng 6 đảo vệ tinh `1.07` & bờ Tây DK1 `R=19.5m`).
  4. `InteriorManager` (`autoload/InteriorManager.gd`) — Quản lý **25 nội thất cô lập** tại `InteriorStage` (`Y = -180m`), chuyển cảnh mượt 0.25s, **chuyển đổi liền mạch Ngoài <-> 5 Khoang FPP `Kilo 636` đang hành trình/lặn (`enter_building_with_swap` / `exit_to_vehicle_with_swap`)**, **cách ly Visual Layer 1/2 cho 5 phòng (`commander_home` #1, `uav_ops` #21, `bastion_ops` #23, `s400_ops_nw` #24, `s400_ops_ne` #25)**, ẩn chính xác `DoorThresholdMarkers` & tổng quát hóa `set_external_uav_pilot_view()` cho cả UAV lẫn quan sát phóng tên lửa thực địa.
  5. `IslandCommandManager` (`autoload/IslandCommandManager.gd`) — Lệnh trực chiến toàn đảo, điều động tàu `HQ-571`, trực thăng tiếp tế `VN-8618`, báo động S-400/Bastion-P & nhiệm vụ chỉ huy.
  6. `AudioManager` (`autoload/AudioManager.gd`) — Tổng hợp âm thanh PCM thuần GDScript (biển vỗ êm dịu, động cơ ấm trầm, pháo hạm 76mm `tanh()` soft-clip, phóng lạnh ramp `1.5ms`, động cơ xoay hướng, kích nổ ramjet kênh kép `_missile_sfx_player_2`, khóa radar, vụ nổ tên lửa/cột nước, mở lại âm thanh ngoài trời khi bật Live Cam) với `0` file âm thanh nặng và `0` ObjectDB leak.
  7. `IslandLifeEvents` (`autoload/IslandLifeEvents.gd`) — Lịch sinh hoạt quân dân, sự kiện cầu cảng, phiên chợ sáng/chiều & thông báo phát thanh đảo.
  8. `SaveManager` (`autoload/SaveManager.gd`) — Lưu/nạp JSON tại `user://truongsa_save.json` (lưu bền vững `wave_scale_level` & trạng thái `csb_rhib`, chặn ghi đè autosave bằng `suppress_next_exit_autosave` trong `load_game()`, hỗ trợ lưu an toàn trên tầng 4 Tháp ATC, khuôn viên Sở Chỉ Huy và khu xưởng Zone B Molniya).

---

## 2. Cây Thư Mục Thực Tế (`v6.1.1`)

```text
C:\TruongSaCommander_Godot4\
├── project.godot                  # Config Godot 4.7.2, v6.1.1, Jolt, Metal iOS, Shadow Atlas 16-bit, 8 Autoloads
├── export_presets.cfg             # Preset iOS (UNSIGNED01 + export_project_only + shader_baker + gaming_tier, v6.1.1) & Windows x64
├── apps.json                      # SideStore/AltStore Source metadata (auto-update bởi CI)
├── GEMINI.md                      # Quy tắc bất biến Metal iOS 60 FPS & quy trình xác minh v6.1.1
├── PROJECT_CONTEXT.md             # Tài liệu kiến trúc & bản đồ tọa độ hệ thống v6.1.1 (file này)
├── .github/workflows/
│   └── build-ios-ipa.yml          # CI macos-latest: export Xcode + xcodebuild unsigned .ipa + Release
├── autoload/ (8)                  # UIIcons.gd, GameState.gd, OceanPhysics.gd, InteriorManager.gd,
│                                  # IslandCommandManager.gd, AudioManager.gd, IslandLifeEvents.gd, SaveManager.gd
├── shaders/ (9)                   # atmospheric_sky.gdshader, flag_wind.gdshader, foliage_wind.gdshader,
│                                  # gerstner_ocean.gdshader, gerstner_ocean_mobile_fast.gdshader (0 screen/depth TBDR flush),
│                                  # island_terrain.gdshader, scenic_window.gdshader, seagull_flap.gdshader, wet_pavement.gdshader
├── scenes/
│   ├── main.tscn                  # Root scene khởi chạy MainWorld + HUDs
│   ├── debug/
│   │   └── qa_harness.gd          # [V6.0.5] QAHarness tách khỏi main_world.gd, chỉ nạp khi có cờ QA CLI (--bake-navmesh/--verify-*/--capture-*/--benchmark-*)
│   ├── world/
│   │   ├── main_world.gd          # Điều phối thế giới, ánh sáng AgX, khóa Photo Mode, [E] Báo Cáo ATC, gọi QAHarness theo cờ CLI
│   │   ├── world_builder_utils.gd # CPU static mesh batcher (tôn trọng no_batch), Matte PBR cache, collider ramp/box
│   │   ├── radial_ocean.gd        # Lưới đại dương đồng tâm tối ưu LOD theo camera
│   │   ├── TruongSaIsland.tscn + truong_sa_island.gd               # [V6.1.0] Địa hình đảo, Cột Mốc 13.8m, Cột Cờ 22.5m, Cổng/Bục gác Sở Chỉ Huy & Công Viên Bóng Chuyền Ven Biển Nam (-116,-125)
│   │   ├── atc_tower_builder.gd                                    # [V6.0] Tháp ATC 4 tầng đi bộ liền mạch, kính 360° thật, 2 KSV Không Lưu (11 DC)
│   │   ├── CommanderResidence.tscn + commander_residence.gd        # Nhà Riêng Thủ Trưởng, sân vườn, gara Jeep
│   │   ├── NavalDockyard.tscn + naval_dockyard.gd                  # [V6.0] Quân Cảng 3 cầu + Xưởng & Ụ nổi Molniya 375 (6 thợ 17 xương, 3 điểm hàn, bãi Đông)
│   │   ├── MainlandPort.tscn + mainland_port.gd                    # Cảng Hành Khách, Cổng Chào, Nhà Ga & Bưu Cục
│   │   ├── FishingLockAndTown.tscn + fishing_lock_and_town.gd      # [V6.1.0] Âu Tàu (FishingBoatBuilder), Khu dân cư, Bệnh xá, Khuôn viên Trường Tiểu Học Việt Nam chuẩn mở rộng, Nhà Văn hóa
│   │   ├── fishing_boat_builder.gd                                 # [V6.0.5] Bộ dựng tàu cá vỏ gỗ VN procedural SurfaceTool (3 DC / 2,638 tris, 4 biến thể QNg-918/BĐ-954/KH-902/PY-936)
│   │   ├── island_market.gd                                        # Chợ Thị Trấn Trường Sa tại Pocket B (-83, 2.48, -179)
│   │   ├── MarineBaseAndDefense.tscn + marine_base_and_defense.gd  # [V6.1.0] Đại nâng cấp Lữ Đoàn HQĐB 147 chính quy QĐNDVN (4 chòi gác, Nhà Chỉ Huy 2F, Kho/Nhà Xe, Lễ Đài, 7 bảng atlas, 2 ụ bao cát) + 3 trận địa tên lửa
│   │   ├── AirfieldSecurityAndUAV.tscn + airfield_security_and_uav.gd # Sân bay, cổng an ninh, Tiểu đoàn UAV & UAV-01 trực chiến
│   │   ├── DK1Platform.tscn + dk1_platform.gd                      # Nhà Giàn DK1/15 Thế Hệ 3 liên hoàn 2 khối + 5 chiến sĩ
│   │   ├── OpenOceanWorld.tscn + open_ocean_world.gd               # Đại dương mở, 3 đảo vệ tinh, rạn san hô, cá voi/cá heo
│   │   ├── satellite_islands_builder.gd                            # Bộ dựng địa hình & kiến trúc đảo vệ tinh (CPU batched)
│   │   ├── molniya_12418_builder.gd                                # Bộ dựng biên đội tên lửa Molniya 1241.8 (HQ-375/377/378)
│   │   ├── FloraMultiMesh.tscn + flora_multimesh.gd                # [V6.1.0] MultiMesh cây/cỏ (tránh Trường Tiểu Học & Công Viên Bóng Chuyền) + đồng bộ 25/25 bóng tiếp xúc ghế đá
│   │   ├── IslandStreetLife.tscn + island_street_life.gd           # [V6.1.1] Tiểu cảnh đường phố, đèn, băng rôn, 25 ghế đá căn chỉnh, chậu hoa & 2 xe đạp sân trường chuẩn vị trí
│   │   └── truong_sa_navmesh.tres                                  # [V6.1.1] Offline NavMesh (268.1 KB; 3,577 đỉnh / 5,046 đa giác)
│   ├── interiors/ (13 .tscn + 13 .gd)
│   │   ├── interior_visual_utils.gd                                # Chuẩn chiếu sáng mềm nội thất (0 LightmapGI)
│   │   ├── CommanderHomeInterior.tscn + commander_home_interior.gd # [V6.0] 2 cửa sổ Nam SubViewport 512x288 15Hz nhìn Quân Cảng thật + parallax
│   │   ├── CommanderOfficeInterior.tscn + commander_office_interior.gd
│   │   ├── HQCommandInterior.tscn + hq_command_interior.gd         # [V6.0] 3 Live Video Wall, Sa bàn 3D, Hải Đồ Đông thoáng (cột dời z=+1.32)
│   │   ├── RadarOpsRoomInterior.tscn + radar_ops_room_interior.gd
│   │   ├── MarineBarracksInterior.tscn + marine_barracks_interior.gd
│   │   ├── MeteoStationInterior.tscn + meteo_station_interior.gd
│   │   ├── SubmarineInterior.tscn + submarine_interior.gd          # 5 khoang Kilo 636 HQ-182 (lái tàu ngay từ khoang CIC)
│   │   ├── CivilianHousesInterior.tscn + civilian_houses_interior.gd # 7 biến thể (Nhà Khách Thủ Đô + 6 Nhà Dân)
│   │   ├── PublicServicesInterior.tscn + public_services_interior.gd # 6 biến thể (Y tế, Trường, Thư viện, Nhà Ga, Quán, Âu Tàu)
│   │   ├── UAVOpsInterior.tscn + UAVBarracksInterior.tscn + uav_battalion_interior.gd
│   │   ├── BastionOpsInterior.tscn + bastion_ops_interior.gd       # [V6.0.5] Hầm Bastion-P Layer 1/2 kết nối sống group + tàu ta thực trên radar Monolit-B
│   │   └── S400OpsInterior.tscn + s400_ops_interior.gd             # [V6.0.5] Hầm S-400 NW/NE Layer 1/2 kết nối sống group (SubViewport 384x240 8Hz + 55K6E)
│   ├── vehicles/
│   │   ├── CommanderJeep.tscn + commander_jeep.gd                  # Jeep UAZ-469 (nút lái Trái/Phải + Ga/Phanh đa chạm, bám đuôi mượt, Tài xế Hùng)
│   │   ├── IslandTraffic.tscn + island_traffic.gd                  # Xe vận tải Kamaz 6x6, xe tra nạp sân bay, BTR-60PB tuần tra
│   │   ├── CQBoat.tscn + cq_boat.gd                                # [V6.0] Xuồng CQ-01 (lướt bật đỉnh sóng, GPS Autopilot + Neo Cảng)
│   │   ├── SSN189Submarine.tscn + ssn189_submarine.gd + kilo_636_builder.gd # [V6.0] Kilo 636 HQ-182 (bọt cắt mũi nổi, lặn <-10m êm, GPS Autopilot + Neo Cảng)
│   │   ├── CSB8002Vessel.tscn + csb8002_vessel.gd + csb8002_model_builder.gd + csb_sar_heli.gd # [V6.0.5] 18 DC ngoại thất + ArrayOccluder3D + far=45m khoang tầng dưới kín, Pháo 76mm/23mm/2 vòi rồng CIC, 5 khoang bịt kín vách sau, thang dây khóa >2.5m/s, dọn sạch restore_save_state
│   │   ├── csb_rhib_cano.gd                                        # [V6.0.5] Canô RHIB CSB 8002-01 (3 DC, 0 đèn động, UV nhãn chuẩn 2 mạn, cáp davit động, Thủy Thủ Lái bám đuổi 16.5-18m/s + vòng mạn trái + anti-stuck)
│   │   ├── ec225_model_builder.gd                                  # [V6.0] Airbus H225/EC-225 siêu thực 16 mặt cắt, 3 livery cached (5 DC)
│   │   ├── SurfaceFleet.tscn + surface_fleet.gd + hq571_model_builder.gd # Tàu vận tải HQ-571 Trường Sa (K122, 5 pha)
│   │   ├── Casa212Aviation.tscn + casa212_aviation.gd              # Máy bay tuần thám biển CASA-212 hoạt động tại sân bay
│   │   ├── HelicopterEC225.tscn + helicopter_ec225.gd              # Trực thăng EC-225 Thủ Trưởng (dùng EC225ModelBuilder, HUD thoáng)
│   │   ├── dk1_resupply_heli.gd                                    # Trực thăng tiếp tế tự hành VN-8618 (dùng EC225ModelBuilder)
│   │   └── commander_drone.gd                                      # [V6.0.5] Flycam cá nhân & Hạm Đội (pad cất cánh thoáng khỏi SAR-01 lên Y>=11.2m, RTH 34.0m + omega x r + failsafe 60s cả 3 pha)
│   ├── characters/
│   │   ├── humanoid_rig_helper.gd                                  # Khung xương 17 xương chuẩn FK (đi bộ, bơi, chào, hàn điện, gõ radar)
│   │   ├── PlayerCommander.tscn + player_commander.gd              # Thủ Trưởng (đi bộ, chạy, bơi biển, leo cầu thang ATC/DK1/CSB, tương tác)
│   │   ├── IslandNPC.tscn + island_npc.gd                          # [V6.1.1] Hành vi NPC, khóa khít bục gác tiêu binh, tự thoát kẹt tường 2 nhánh zero-alloc & path_desired động (0.48/0.85m)
│   │   └── LivingIslandAI.tscn + living_island_ai.gd               # [V6.1.1] 84 NPC (2 lính gác cổng HQ (±5.40,2.582,-199.30), lính bục Cổng Tây LĐ 147 (151.05,2.78,-198.35), học sinh & bóng chuyền)
│   ├── ui/
│   │   ├── WelcomeTitleScreen.tscn + welcome_title_screen.gd       # [V6.1.1] Menu Chính chuẩn AAA (badge v6.1.1) + TitleScenicCamera
│   │   ├── settings_panel_view.gd                                  # [V6.0.2] Giao diện Cài Đặt 4 nhóm dùng chung (Menu Chính & Tablet Tab 5), lưu user://truongsa_settings.json
│   │   ├── joystick_customizer_overlay.gd                          # [V6.0.2] Lớp kéo thả vị trí & cỡ Joystick 75%-150% trực tiếp (layer=48)
│   │   ├── tactical_hud_widgets.gd                                 # [V6.0.5] Widget Modern Naval Glass chuẩn iPhone 13: HeadingTape 296x44, EOT 96x244, RudderHelm 240x102 + khóa input modal
│   │   ├── ExplorationHUD.tscn + exploration_hud.gd                # [V6.1.1] HUD đi bộ/bơi, Minimap _input(), Photo Mode lock, nút Cẩu Lên Tàu RHIB & nhãn "Công Viên Thể Thao"
│   │   ├── VehicleHUD.tscn + vehicle_hud.gd                        # [V6.0.5] Căn giữa HeadingTape, _action_bar tự tách 2 hàng cho 4 nút RHIB (0px chồng lấn)
│   │   ├── SubmarineHUD.tscn + submarine_hud.gd                    # [V6.0.2] EOT + RudderHelm + nút Vào Khoang [C] + preset độ sâu 64x48 + Sonar 108x108
│   │   ├── csb8002_hud.gd                                          # [V6.0.5] Đa chạm _input() cho 23mm, RudderHelm>=102px, SurfaceRadarMini 15Hz zero-alloc, chống tràn 1.30x
│   │   ├── defense_fire_control_hud.gd                             # [V6.0.5] Bảng hỏa lực Bastion-P/S-400 thu gọn <640px, ẩn chrome/Toast ExplorationHUD, hỗ trợ hủy nâng bệ giữa chừng
│   │   ├── uav_pilot_hud.gd                                        # [V6.0.5] HUD điều khiển UAV-01 & CommanderDrone thu gọn tape_hw chống đè callsign ở 812x375 @ 1.30x
│   │   ├── CommanderTablet.tscn + commander_tablet.gd              # [V6.1.1] Bản đồ GPS (+POI Công Viên Thể Thao & Bóng Chuyền 3v3, Bastion-P, S-400 NW/NE), Chỉ Huy, Dân Vận, Hồ Sơ, Tab 5
│   │   └── perf_analog_hud.gd                                      # [V6.0.2] Bảng đo FPS/Draw Calls/VRAM thực thời (font 12-14px, nút 38x36)
│   ├── minigames/ (3)             # fishing_minigame.gd, guitar_minigame.gd, volleyball_minigame.gd
│   └── systems/ (2)               # sit_chill_controller.gd (ngồi nghỉ), missile_defense_simulator.gd ([V6.0.5] group sống, mũi Bastion 5.90/5.45 + ref_up, hàng đợi _pending_by_site, dọn trail & nạp im lặng)
├── scripts/ (8 Python)            # Sinh texture PBR/biển hiệu/lá cây/nội thất/nhân vật & update_apps_json.py
└── assets/                        # models, textures, icons (20.63 MiB / 276 tệp)
```

---

## 3. Bản Đồ Tọa Độ Thế Giới & Công Trình Trọng Điểm (`v6.1.1`)

### 3.1. Đảo Trường Sa Lớn — Quảng Trường, Sở Chỉ Huy, Sân Bay & Đời Sống
| Khu vực / Công trình | Tọa độ thế giới `(X, Y, Z)` | Chi tiết kiến trúc & tương tác `v6.1.1` |
|---|---|---|
| **Cột Mốc Chủ Quyền** | `(0.0, 2.52, -138.0)` | Đài granite 4 bậc `10.4m x 10.4m`, 8 trụ inox dây xích catenary, thân bia cao `13.8m` |
| **Cột Cờ Tổ Quốc** | `(0.0, 2.52, -155.0)` | Đài lan can trắng-đỏ, phù điêu mỏ neo Hải Quân, cột inox cao `22.5m` + lá cờ shader gió |
| **Sở Chỉ Huy, Cổng & Khuôn Viên** | Tòa `(0.0, 2.52, -218.0)` · Cổng `(0.0, 2.52, -200.4)` | Hàng rào quân đội `x ∈ [-20.8..+20.8], z ∈ [-228.8..-200.4]`, Cổng Chính rộng `9.0m` có biển **`SỞ CHỈ HUY QUẦN ĐẢO TRƯỜNG SA`**, 2 vọng gác `(±7.0, 2.52, -201.8)`, **2 bục danh dự solid & 2 vệ binh gác cổng đặt ngoài cổng `(±5.40, 2.582, -199.30)`** (cách tim Kamaz `3.30m`) + 2 vệ binh tuần tra 4 điểm tiền sảnh `Z[-206.4..-204.5]`; Sảnh `hq_command` thoáng 100% Hải Đồ Biển Đông |
| **Tháp Kiểm Soát Không Lưu (ATC) 4 Tầng** | `(46.0, 2.52, -274.0)` | Tháp rỗng đi bộ liền mạch `4` tầng (`Y = 2.52 -> 18.24m`), 8 nhịp thang dốc `24.26°` mượt, Tầng 4 kính 360° nghiêng ngược trong suốt thật + hành lang quan sát `11.4m x 11.4m`, 2 KSV Không Lưu `HumanoidRigHelper`, radar quay `Y = 21.12m` & điểm tương tác `[E] Nghe Báo Cáo Không Lưu Sân Bay` tại `(46.0, 15.32, -277.2)` |
| **Trường Tiểu Học Trường Sa** | Sân `X[-159.0..-124.5], Z[-244.6..-229.0]` · Cổng `(-142.0, 2.52, -229.15)` | Khuôn viên chuẩn trường học Việt Nam `34.5m x 15.6m` (`top_y=2.52`): hàng rào 4 mặt `1.85m`, cổng chính rộng `7.6m` biển `"TRƯỜNG TIỂU HỌC TRƯỜNG SA"` / `"TIÊN HỌC LỄ - HẬU HỌC VĂN"` + bảng tin `"NGHÌN VIỆC TỐT"` gộp 1 atlas `1024×512`, **3 cây Phượng Vĩ hoa đỏ** (`MultiMesh`), cột cờ `8.5m`, trống trường, nhà xe đạp mái tôn xanh phía Tây, khu vui chơi học sinh phía Đông (xích đu, cầu trượt, bập bênh) & ghế đá #14/#15 |
| **Công Viên Thể Thao Ven Biển Nam (Sân Bóng Chuyền 3v3)** | `(-116.0, 2.52, -125.0)` · Lối đi `X[-118..-114], Z[-143.5..-133.0]` | Di dời hoàn toàn khỏi Quảng trường: mặt sân bê tông `24×16m` chuẩn FIVB, lưới đan mờ xuyên sáng, đường dốc gạch nối đại lộ ven biển, 2 khán đài gỗ-thép mini phía Bắc (`Z = -131.6`), 4 cột đèn pha emissive (`0` đèn động) & trận 3v3/minigame `[E]` sống động cùng khán giả |
| **Chợ Thị Trấn Trường Sa** | `(-83.0, 2.48, -179.0)` | Pocket B (`18m x 14m`), lối nối mở rộng `9m` ra đường trục, tiểu thương cố định & lịch đi chợ theo khung giờ |
| **Nhà Riêng Thủ Trưởng** | `(115.85, 2.85, -125.2)` | Gara Jeep, giường ngủ (lưu game & qua ngày), **2 cửa sổ mặt Nam nhìn trực tiếp ra Quân Cảng thật** (`SubViewport 512×288 @ 15 Hz` + parallax) |
| **Doanh Trại Lữ Đoàn HQĐB 147** | `x ∈ [148.5..246.0], z ∈ [-245.5..-150.5]` | Nâng cấp chính quy QĐNDVN: **4 chòi gác góc `8.5m`**, cổng Tây `(149.4, -192.0)` đối xứng 2 nhà gác + 2 bục danh dự, **Nhà Chỉ Huy & Phòng Truyền Thống 2 tầng** (NW `13.6×22m`), **Kho Vũ Khí / Nhà Ăn & Nhà Xe Quân Sự có mái che** (NE, đậu `Kamaz6x6` & `UAZ469`), **Cột Cờ `16.5m` & Lễ Đài Duyệt Đội Ngũ** `(181.0, 2.48, -209.5)`, **7 bảng khẩu hiệu/thi đua QĐNDVN** gộp 1 atlas `1024×1024`, **2 ụ bao cát phòng thủ**, 13 cột đèn emissive & 8 bồn hoa; bảo toàn cửa doanh trại `(196, 2.80, -219.2)`, bãi vượt vật cản/xà đơn/xà kép và hành lang tuần tra `BTR-60PB` thông thoáng `>= 2.86m` |
| **3 Trận Địa Tên Lửa (`S-400` & `Bastion-P`)** | NW `(-221, -280)` · NE `(221, -278)` · SE `(169, -134)` | Khuôn viên kiên cố có **3 cửa hầm chỉ huy Layer 1/2 (`bastion_ops`, `s400_ops_nw`, `s400_ops_ne`)** kết nối sống group + 6 chiến sĩ ca trực, bệ phóng K-340P & 5P85SM nâng hạ 90° thật, 3 điểm đi nhanh Tab 1 trên NavMesh: `(146, 2.65, -138)`, `(-198, 2.65, -280)` & `(198, 2.65, -278)` |
| **Sân Bay & Tiểu Đoàn UAV** | Cổng `(24.0, 2.52, -254.0)` | Đường băng `09/27` CASA-212, bãi `EC-225` `(128, 2.66, -266)`, bãi tiếp tế `VN-8618` `(156, 2.66, -266)` (cả 2 dùng `EC225ModelBuilder`), hangar UAV `(-116, 2.52, -274.5)` |

### 3.2. Hạm Đội, Quân Cảng Mở Rộng & Khu Xưởng Sửa Chữa Molniya
| Khu vực / Tàu | Tọa độ `(X, Y, Z)` | Vai trò & khả năng vận hành `v6.0.0` |
|---|---|---|
| **Quân Cảng — Cầu 1** | `x ∈ [10..126], z ∈ [-10..6]` | Bến tàu ngầm **`Kilo 636 HQ-182`** `(68, 0, 16.5)` (bọt cắt mũi nổi, lặn dưới `-10m` êm tuyệt đối, GPS Autopilot cả nổi/lặn + 1 chạm Neo Cảng), bến **`CQ-01`** `(106, 0, -17.6)` (lướt bật đỉnh sóng, GPS + Neo Cảng) |
| **Quân Cảng — Cầu 2** | `x ∈ [142..158], z ∈ [6..100]` | Mạn Tây: **`Kilo 636 HQ-183`** (tĩnh); Mạn Đông: **`Molniya 1241.8 HQ-377`** |
| **Quân Cảng — Cầu 3** | `x ∈ [210..226], z ∈ [6..108]` | Mạn Tây: **`Molniya 1241.8 HQ-378`**; Mạn Đông: **`CSB 8002` (DN-2000)** `(236.5, 0, 58)` (`18 DC` ngoại thất + `ArrayOccluder3D` + `far=45m` khoang tầng dưới kín) — **Buồng Lái kính 360° (`Y = 11.40m`), tháp pháo hạm 76mm mũi tàu, lối đi 360° quanh thân, 5 khoang nội thất (CIC 3 ghế vũ khí / Phòng Nghỉ / Phòng Ăn / Hậu Cần / Phòng Máy), Thang Dây & Cần Cẩu Davit hạ/cẩu Canô RHIB `CSB 8002-01` (`3 DC`), phóng Flycam từ tàu đang chạy & trực thăng `EC-225 SAR-01`** |
| **Khu Xưởng Bảo Dưỡng & Ụ Nổi `Molniya`** | Ụ nổi `(303, 58)` · Bãi Đông `x[315.5..344.5], z[-1.8..4.8]` · Bãi Phụ Tùng `x[315.5..322.5], z[-12.5..-5.5]` | Ụ nổi nâng **`HQ-375`** có giàn giáo 2 tầng ôm mũi/đuôi, đà kê & thanh chống mạn, **3 điểm hàn điện (tia lửa + hồ quang unshaded) + 1 vòi phun rửa vỏ tàu**, **6 kỹ sư/thợ máy 17 xương `HumanoidRigHelper`**, lán hàn, 2 xe oxy–axetylen, máy phát, giá chân vịt/mỏ neo dự phòng — **giữ trống 100% hành lang ray cần cẩu `x ∈ [263.5..344.5], z ∈ [5.6..13.6]`** |
| **Cảng Hành Khách Đất Liền** | Nhà ga `(-56.0, 2.85, -38.8)` | Tàu vận tải **`HQ-571 Trường Sa`** (K122, `68m x 12.6m`) tự hành 5 pha spline cập bến `(-66.0, 0.0, -24.8)` |

### 3.3. Đại Dương Mở, Nhà Giàn `DK1/15` & 3 Đảo Vệ Tinh
| Điểm đến ngoài khơi | Tọa độ `(X, Y, Z)` | Chi tiết |
|---|---|---|
| **Nhà Giàn `DK1/15` Thế Hệ 3** | `(1555.0, 0.0, 1315.0)` | Liên hoàn 2 khối có cầu nối, sàn đáp `Y=17.5m`, cabin 2 phòng đi bộ `Y=13.5m`, 5 chiến sĩ, leo `[E]` từ mặt nước |
| **Cầu Hàng Không `VN-8618`** | `(156, 2.66, -266) <-> DK1/15` | Trực thăng `EC225ModelBuilder` (`navy_vn8618`) bay tự động `09:30` & `15:30` (+ hover-sling dự phòng) |
| **3 Đảo Vệ Tinh** | Song Tử Tây `(-720, -1650)` · Sinh Tồn `(1320, 340)` · Nam Yết `(-1350, -280)` | Tự động được vòng tránh an toàn bởi bộ định tuyến biển `OceanPhysics.build_safe_marine_route` |
| **Rạn San Hô & Đáy Biển** | Rạn `(-1275, 0, -1515)` · Xác tàu `(2260, -182, -2500)` | Mục tiêu lặn thám hiểm Kilo 636, Cá Voi Xanh `(580, -4.5, 680)` & Cá Heo `(340, 0, 260)` |

---

## 4. Danh Mục Nội Thất (25 Nội Thất Cô Lập + 3 Cụm Đi Bộ Liền Mạch Ngoài Trời)

### 4.1. 25 Nội Thất Cô Lập Quản Lý Bởi `InteriorManager` (`InteriorStage` tại `Y = -180m`, 0 `LightmapGI`)
- `#1 commander_home` *(Layer 1/2 Live Port Windows 15 Hz)*, `#2 commander_office`, `#3 hq_command` *(Hải Đồ Đông thoáng 100%)*, `#4 radar_ops`, `#5 marine_barracks`, `#6 meteo_station`, `#7 submarine_interior` *(5 khoang Kilo 636)*, `#8 guest_house`, `#9–14 civilian_house_1..6`, `#15 medical_clinic`, `#16 school`, `#17 library_hall`, `#18 mainland_terminal`, `#19 town_cafe`, `#20 seafood_house`, `#21 uav_ops` *(Layer 1/2 Live UAV Feed)*, `#22 uav_barracks`, `#23 bastion_ops` *(Layer 1/2 Bastion-P Live TEL + Monolit-B)*, `#24 s400_ops_nw` *(Layer 1/2 S-400 Tây Bắc 55K6E)*, `#25 s400_ops_ne` *(Layer 1/2 S-400 Đông Bắc 55K6E)*.

### 4.2. 3 Cụm Nội Thất Đi Bộ Liền Mạch Gắn Trực Tiếp Trên Ngoại Thất
1. **Tàu `CSB 8002` (DN-2000):** Đi bộ 360° ngoài trời (Mũi pháo 76mm <-> Hành lang mạn 1.5m <-> Sàn đáp đuôi `SAR-01`) & **5 khoang nội thất liền mạch** (**Buồng Lái 360° `Y=11.40m` <-> Phòng CIC `5.20m` với 3 ghế tác chiến 76mm/23mm/2 vòi rồng độc lập <-> Phòng Nghỉ & Phòng Ăn `5.20m` <-> Phòng Hậu Cần & Phòng Máy `1.90m`**) + Thang Dây & Bảng Điều Khiển Cần Cẩu Canô RHIB mạn trái ngay cả khi hành trình `18+ knots`.
2. **Tháp Kiểm Soát Không Lưu `ATC` 4 Tầng:** Đi bộ liền mạch từ sảnh trệt (`2.52m`) qua 8 nhịp cầu thang xoắn (`24.26°`) lên Đài Chỉ Huy kính 360° Tầng 4 (`15.32m`) và bước ra hành lang quan sát bên ngoài (`11.4m x 11.4m`).
3. **Nhà Giàn `DK1/15` Thế Hệ 3:** Đi bộ liền mạch 2 khối cabin, hành lang, cầu nối, sàn trực thăng `Y = 17.5m` & cầu thang xuống bến mặt nước.

---

## 5. Điểm Nổi Bật Hệ Thống V6.0

- **Điều Khiển Mobile Đặc Thù Từng Phương Tiện:** Bỏ hẳn Joystick 4 hướng khi lái xe/tàu (`VehicleHUD` 2 nút `TRÁI/PHẢI` + `GA/PHANH` đa chạm theo `event.index`; `CSB8002HUD` & `SubmarineHUD` kết hợp `EOTThrottleSlider` + `RudderHelmControl` độc lập); Joystick 4 hướng chỉ hiện khi đi bộ/bơi và bật *Đi Dạo Khoang* (`onboard_walk`).
- **Camera Tự Động Bám Đuôi & Âm Thanh PCM Tinh Chỉnh:** Cả 5 phương tiện tự xoay mượt `_orbit_yaw` về đuôi bằng `lerp_angle` sau `1.35s` thả tay (`2.0s` cho `EC-225`); `AudioManager` đã triệt tiêu tiếng bíp cao tần, làm ấm tiếng động cơ và cân bằng tiếng sóng biển tự nhiên.
- **5 Cấp Độ Sóng Biển & Thủy Động Lực Học Nâng Cao:** Chọn nhanh `Êm Ả | Nhẹ | Chuẩn | Lớn | Biển Động` ngay trên Tab 5 `CommanderTablet` (lưu trong `SaveManager`), kích hoạt đập mũi/lực cản sóng đối đầu/đuôi bọt cong trên `CSB 8002`, lăn thân trụ & bọt cắt mũi mặt nước (tắt hoàn toàn dưới `-10m`) trên `Kilo 636`, và hiệu ứng lướt bật đỉnh sóng trên `CQ-01`.
- **Tự Lái GPS Tránh Chướng Ngại Vật & 1 Chạm *Neo Cảng*:** `OceanPhysics.build_safe_marine_route` tự lập lộ trình vòng tránh Đảo Trường Sa, cầu cảng, 3 đảo vệ tinh và DK1/15 cho cả `CSB 8002`, `Kilo 636` (giữ nguyên độ sâu lặn/nổi) và `CQ-01`; bấm `Chạy GPS` chưa có ghim sẽ tự mở Bản Đồ Tab 1 kèm hướng dẫn.

---

## 6. Lịch Sử Phiên Bản Tóm Tắt

- **V1.0–V4.1:** Nền tảng Godot 4.7.2 + Jolt + Gerstner + Quân Cảng 3 cầu + ánh sáng AgX/Matte PBR + CPU batching + SideStore CI.
- **V5.0.0–V5.0.1 (`bd8e1c8`):** Zero Unicode Emoji (`UIIcons`), Modern Naval Glass HUD, Outward Heel, Tài xế Hùng Dijkstra, bơi biển, đại tu 3 lớp tàu, `UAV-01` & `CommanderDrone`, Chợ Trường Sa, 3 trận địa tên lửa, `DK1/15` Thế Hệ 3 & `VN-8618`, hotfix QA 20 hạng mục trên GPU Vulkan.
- **V6.0.0:** Đại nâng cấp 5 Wave — Bộ điều khiển đa chạm đặc thù từng phương tiện (bỏ Joystick 4 hướng), camera bám đuôi `lerp_angle` & tinh chỉnh âm thanh PCM; 5 cấp sóng biển + thủy động lực học cưỡi sóng/bọt đập mũi + GPS Autopilot & 1 chạm Neo Cảng; Buồng Lái kính 360° `CSB 8002` nâng vượt ống khói + cầu thang 2 nhịp; `EC225ModelBuilder` siêu thực cho cả 3 trực thăng + sửa hướng đậu tiến trên `CSB 8002`; Xưởng & Ụ nổi `Molniya HQ-375` sống động (6 kỹ sư, 3 điểm hàn, 2 bãi xưởng); Cửa sổ Nhà Thủ Trưởng nhìn Quân Cảng thật 15 Hz, dời cột Hải Đồ Sở Chỉ Huy, Cổng/Khuôn viên & 4 vệ binh HQ, Tháp ATC 4 tầng đi bộ kính 360° kèm báo cáo không lưu `[E]` và nướng lại NavMesh offline toàn đảo.
- **V6.0.1:** Bản vá toàn diện 19 hạng mục (4 CRITICAL, 11 HIGH, 10 MEDIUM/LOW) trước phát hành `.ipa` — sửa cảm ứng iPhone thật qua `_input()` cho `EOTThrottleSlider` & `ArchipelagoMapCanvas` + mở khóa xoay camera đa chạm trên `ExplorationHUD`; sửa `Neo Cảng`/`Chạy GPS` sống qua Frame 1 & gạt `STOP (0%)` hủy tự lái vô điều kiện; chuẩn hóa bọt sóng Cấp 4 `h_norm` hết mạng nhện/hố đen + chắn sóng Quân Cảng/Cảng Dân Sự 1:1 (`0.24`) + đảo ngược dịch ngang Gerstner + phát hiện dưới nước theo mặt sóng động + khử xung sine tiếng mưa & tăng `+5 dB` máy tàu diesel; thu gọn HUD đáp ứng chống chồng cho iPhone tai thỏ `844×390` & `812×375`; định tuyến biển 2 chiều qua cổng Đông vịnh CQ & pha cuối cập cảng song song/lùi đuôi sạch 100%; sửa cổ bê tông rỗng cầu thang tầng 3->4 Tháp ATC + dời biển tên/bảng lịch bay + bịt khe cửa tầng 4; dời sàn kỹ thuật đuôi `HQ-375`, vạch `CW1` Sở Chỉ Huy, mở cánh cổng ra ngoài & lính gác cổng trên NavMesh; dời cần tời/nhãn `EC-225` + ẩn rotor blur disc khi đậu; dịch camera cửa sổ Nhà Thủ Trưởng qua hàng cột hiên & bịt kín khe góc vát cầu lái `CSB 8002`.
- **V6.0.2:** 3 Wave nâng cấp toàn diện hiệu năng MetalFX 1080p, nội thất FPP khi đang hành trình & UX chuẩn tay bấm iPhone 13:
  - *Wave 1 (Hiệu Năng Full HD+ MetalFX, Tản Nhiệt iPhone 13 & Fix Drone NPC/Occluder):* Bật `SCALING_3D_MODE_METALFX_SPATIAL` (`0.84` chuẩn 1080p mặc định mobile), `fps_cap` 30/60, `shader_baker/enabled=true` & `performance_gaming_tier=true` chống khựng PSO; tách `gerstner_ocean_mobile_fast.gdshader` 0 TBDR flush (`RADIAL_SECTORS = 96`), `Sky.PROCESS_MODE_REALTIME`, sửa LOD NPC theo camera hoạt động (bay Drone sát Quảng trường thấy rõ 20+ NPC) và đảo chiều CW chuẩn cho `ArrayOccluder3D`.
  - *Wave 2 (Xem Khoang Nội Thất FPP Khi Đang Hành Trình/Lặn cho Cả `Kilo 636` & `CSB 8002`):* Thêm `InteriorManager.enter_building_with_swap` / `exit_to_vehicle_with_swap` giúp vào/ra 5 khoang FPP `Kilo 636` ngay cả khi đang chạy/lặn sâu `-45m..-250m` không mất tốc độ hay độ sâu; thống nhất phím `[C]` & nút `Vào Khoang` / `Lái Ngoài Tàu` kèm thanh trạng thái sống ở góc trên; chuyển phím lặn xuống sang `[Z]`/`[PageDown]`.
  - *Wave 3 (UX Tay Bấm iPhone 13, Joystick Cố Định Tùy Chỉnh & Menu Chính AAA):* Lưu cài đặt độc lập tại `user://truongsa_settings.json` (`hud_ui_scale` mặc định `1.15x` mobile, hỗ trợ lên `1.30x` với `0px` chồng lấn trên mọi HUD); nâng cỡ chữ `>= 12-14px` & nút `48-62px` toàn bộ giao diện; mặc định Joystick Cố Định (`1.45×r` điều khiển, vùng trống ngoài vòng kể cả bên trái đều xoay camera) + `JoystickCustomizerOverlay` kéo thả vị trí & chỉnh cỡ `75%..150%` trực tiếp; dựng Menu Chính chuẩn AAA (`WelcomeTitleScreen` + `TitleScenicCamera` lướt Quân Cảng bình minh + hộp thoại xác nhận Chơi Mới + Hướng Dẫn) dùng chung `SettingsPanelView` với Tablet Tab 5 và nút *Lưu & Về Menu Chính*.
- **V6.0.3 (Hotfix Kiểm Toán iPhone 13 & NPC):** Xử lý triệt để 3 lỗi CRITICAL, 9 lỗi HIGH và 5 nhóm MEDIUM/LOW trước phát hành `.ipa`:
  - *3 CRITICAL:* Mở khóa kéo cuộn cảm ứng iPhone (`MOUSE_FILTER_PASS` + `scroll_deadzone = 12`, giữ `HSlider` ở `MOUSE_FILTER_STOP`) trên toàn bộ `ScrollContainer` (`SettingsPanelView`, `WelcomeTitleScreen`, `CommanderTablet` Tab 2/3/4); tách nhịp `move_and_slide()` 60 Hz (`_cached_horiz_vel` + `_is_phys_stationary`) cho NPC đang di chuyển giúp 84 NPC đạt đúng 100% tốc độ ở cả LOD0/LOD1 (0 trượt chân, 0 timeout cửa nhà, 0 `move_and_slide` khi đứng yên); khôi phục toàn bộ 6 signal bị cắt ngang về đúng `CommanderTablet._ready()` bằng hàm thành viên có tên kèm `disconnect` sạch trong `_exit_tree()`.
  - *9 HIGH:* Di trú đầy đủ cài đặt save cũ trong `SaveManager.load_game()` chỉ ghi đĩa 1 lần; thêm `SSN189Submarine.clear_interior_walk_and_throttle()` xóa ga tồn đọng ở mọi đường rời khoang; gỡ khóa cứng `ocean_battery_saver = true` khi chuyển chất lượng đồ họa; sửa `UAVPilotHUD._is_point_over_interactive_ui()` kiểm tra `is_visible_in_tree()` + `has_point(pos)`; reset toàn diện `GameState`/phương tiện/NPC khi bấm *Bắt Đầu Hải Trình Mới* sau *Lưu & Về Menu Chính*; chống double-save & ghi đè save khi khóa máy ngoài Menu Chính; khóa `GameState.modal_open` & chặn chạm rơi trên `JoystickCustomizerOverlay`; chặn race condition `InteriorManager.is_transitioning` & tự đóng Photo Mode khi nhấn `[C]`; sửa công thức khóa ga lùi chia đúng `MAX_REVERSE_MPS` trên cả `Kilo 636` và `CSB 8002`.
  - *5 MEDIUM/LOW:* Lưu `base_min_w` chống teo nút `VehicleHUD`, tối ưu kéo `HSlider` chỉ ghi đĩa ở `drag_ended` & cache profile đồ họa ở `MainWorld._apply_graphics_profile()`; tách cờ CLI `--perf-panel` không làm bẩn cấu hình PC & bảo vệ JSON rỗng/sai kiểu; nâng ngưỡng compact `UAVPilotHUD` (`1220px`), `VehicleHUD` (`1060px`), bật `clip_text` cho `_lbl_map_sel`, safe-area + kéo cảm ứng `_input()` cho `PerfAnalogHUD`, nâng Toast `+14px` ở chế độ `submarine` `1.30x`; đồng bộ điều kiện cửa Pier 1 / nắp Kilo 636 (`speed < 0.8`), chạy `on_black` trước `interior_exited` + đồng bộ `_player`, chặn `KEY_F`/`KEY_R` khi đi dạo `CSB 8002`, chuẩn hóa `resolution_3d_scale` mobile `0.75/0.85/0.95` + kiểm tra `SUPPORTS_METALFX_SPATIAL`, miễn trừ `is_external_uav_pilot_view_active()` ở `OpenOceanWorld`, dừng đồng hồ & hiển thị giờ/thời tiết thực tại Menu Chính.

- **V6.0.4 (CSB 8002 76mm/5 Khoang/Canô RHIB/Flycam Hạm Đội & Động Cơ Tên Lửa Phóng Lạnh `Bastion-P`/`S-400`):** 3 Wave mở rộng tác chiến hải quân & phòng không bờ biển chuẩn Metal iOS 60 FPS (**71/71** Live GPU Vulkan PASS, Peak **`199 DC < 300`**, `0` đèn động ngoài trời, `0` emoji Unicode, `0` ObjectDB leak):
  - *Wave 1 (`CSB 8002` Thân/76mm/360°/5 Khoang/Thang Dây & Động Cơ Tên Lửa Phóng Lạnh):* Nâng cấp thân tàu DN-2000 & Buồng Lái 360°, lắp tháp pháo hạm 76mm tàng hình ở mũi tàu (`Turret76mm` giật nòng `0.38m`), mở thông suốt hành lang đi bộ 360° quanh thân tàu & hoàn thiện **5 khoang nội thất** (CIC, Phòng Nghỉ, Phòng Ăn, Phòng Hậu Cần, Phòng Máy) với khóa đèn nội thất tuyệt đối, bổ sung Thang Dây & Cần Cẩu Davit mạn trái (`24 DC < 25`); xây dựng **`MissileDefenseSimulator`** (6 pha phóng lạnh `P-800 Oniks`: nâng 90° -> phóng lạnh -> tia phụt vector xoay hướng -> văng chóp -> đốt ramjet/bám biển -> đánh chìm bia tàu/GPS cột nước 32m; & đánh chặn tên lửa `S-400 48N6E3` dẫn đường tỉ lệ 3D bắn hạ máy bay bia trên không trung), **`DefenseFireControlHUD`** cảm ứng iOS + 3 góc máy `Mặt Đất <-> Bám Tên Lửa <-> Đầu Dò` và tổng hợp 6 SFX tên lửa/pháo 76mm trong `AudioManager`.
  - *Wave 2 (CIC Tác Chiến, Flycam Hạm Đội, Canô RHIB Mớn Nước Nông & 2 Hầm Tên Lửa Layer 1/2):* Kích hoạt 3 ghế CIC `CSB 8002` (EO/FCS 76mm đạn cầu vồng + cột nước 14m, pháo 23mm, **2 vòi rồng Trái/Phải hoàn toàn độc lập phun 2 hướng cùng lúc**), Thuyền Phó AI giữ hướng/tốc độ tự né đảo `120m` khi phóng **Flycam (`CommanderDrone`)** từ tàu đang chạy (RTH leo vượt cột radar `24.8m` bám đuổi bắt kịp `14.5 m/s`); xây dựng **`CSBRhibCano`** (`3 DC`, `0` đèn động, hạ/cẩu cáp `2.2s`, profile `"rhib"` cập sát bãi cát Trường Sa `t=1.095` & cầu tàu đảo vệ tinh `1.07` + **Thủy Thủ Lái** 8 đích dùng chung `ExplorationHUD.set_chauffeur_profile()`); dựng **3 cửa hầm & 2 phòng chỉ huy cách ly Layer 1/2** (`BastionOpsInterior` #23, `S400OpsInterior` #24/#25 với live feed `384×240 @ 8 Hz`, `0` `WorldEnvironment`).
  - *Wave 3 (Tích Hợp `MainWorld` & Nghiệm Thu Live GPU Vulkan):* Đấu nối toàn bộ Davit/RHIB/Hoist/Thang Dây mạn trái leo ngược từ mặt biển, tổng quát hóa Chauffeur Jeep+RHIB, phóng/RTH Flycam từ `CSB 8002`, mở bảng hỏa lực `Bastion-P`/`S-400` + chuyển mượt góc máy thực địa Layer 1 (khôi phục `_far_island_culled = false` trước khi trở lại hầm), thêm 2 điểm đi nhanh Tab 1 (`Trận Địa Bastion-P` & `Trận Địa S-400`) và dọn sạch trạng thái ở mọi đường Menu/Fast-Travel/Load/New Game.

- **V6.0.5 (Hotfix Tác Chiến, Tối Ưu Draw Calls / Shadow Atlas VRAM / `.ipa` & HUD iPhone 13):**
  - *Hầm Tên Lửa Layer 1/2, Động Cơ Tên Lửa & Âm Thanh:* Đăng ký group sống `missile_defense_simulator` & `marine_base_defense`, nối thông radar 3 hầm (`bastion_ops` hiển thị tàu ta thực `CSB 8002` & `Kilo 636`); sửa camera Đầu Dò Bastion-P (`nose_off = 5.90/5.45` + `ref_up = m["up"]` chống giật roll + billboard khói hướng đúng CCTV); lão hóa vệt khói bia S-400 trước early-return, tách hàng đợi `_pending_by_site`, thêm `is_site_elevated_requested()` & dọn/nạp im lặng cả 3 trận địa trong `reset_active_engagements()`; khôi phục âm thanh ngoài trời khi bật Live Cam, thêm `tanh()` 76mm, ramp `1.5ms` cold-launch & kênh kép `_missile_sfx_player_2`; dời đèn LED 3 cửa hầm ra mép dầm, sửa `DoorThresholdMarkers` trong `InteriorManager` và phân ca trực ban ngày/báo động tại 3 hầm cho 6 chiến sĩ sẵn có (giữ nguyên `84` NPC).
  - *CSB 8002, Canô RHIB, Flycam Hạm Đội & Tối Ưu 3D Draw Calls:* Nâng Thủy Thủ Lái RHIB `16.5–18.0 m/s` + feedforward vận tốc tàu mẹ + tự vòng mũi/đuôi sang mạn trái + anti-stuck `3.5s` + siết `can_hoist_now()` + sửa smart disembark Cầu 3, đảo UV nhãn `"CSB 8002-01"` hết lật ngược & chỉ bật cáp davit lúc `LOWERING`/`HOISTING`; dời pad phóng Flycam `CSB 8002` thoát cánh quạt `SAR-01` lên `Y >= 11.2m`, nâng RTH `34.0m` tính vận tốc `omega x r` + failsafe `60s` cả 3 pha + đồng bộ avatar Thủ Trưởng khi `_drone_remote_paused`; gắn `ArrayOccluder3D` cho `CSB 8002` (`18 DC` ngoại thất) + giảm `far = 45m` trong Phòng Máy/Hậu Cần kín, dời dải chữ mạn trái, bịt kín vách sau Phòng Ăn, tinh chỉnh camera 76mm/vòi rồng, khóa thang dây `> 2.5 m/s` + khóa bắn khi Photo Mode, dọn triệt để `restore_save_state({})`, zero-alloc `_physics_process` (`OceanPhysics` `const` typed arrays) & `_exit_tree()`.
  - *Tách `QAHarness`, Save/Load RHIB, Photo Mode Lock & HUD iPhone 13:* Tách toàn bộ ~1,000 dòng harness QA sang `scenes/debug/qa_harness.gd` (chỉ nạp theo cờ CLI, thoát an toàn `quit(2)` nếu script ngoài lỗi); bảo vệ `SaveManager.load_game()` với `suppress_next_exit_autosave`, lưu/nạp `csb_rhib`, kiểm `has_save_file()` trước khi dọn cảnh; cập nhật điểm đi nhanh `s400_site` `(-198, 2.65, -280)` & bổ sung `s400_site_ne` `(198, 2.65, -278)` trên NavMesh; khóa toàn bộ phím/nút hành động qua `GameState.photo_mode_open`; sửa `0px` chồng lấn & đa chạm `_input()` cho `csb8002_hud` (`_btn_cic_fire_23`, `RudderHelm >= 102px`, `SurfaceRadarMini 15 Hz` zero-alloc), `vehicle_hud` (căn giữa HeadingTape, 2 hàng 4 nút RHIB), `defense_fire_control_hud` (thu gọn `< 640px`, ẩn chrome/Toast), `exploration_hud` (Minimap `_input()`, nút *Cẩu Lên Tàu* Chauffeur RHIB), `uav_pilot_hud` (`tape_hw` ở `812x375 @ 1.30x`) & cập nhật hướng dẫn `welcome_title_screen`.
  - *Tối Ưu `.ipa` (-4.84 MiB) & Shadow Atlas VRAM (`< 220 MB`):* Dựng `scenes/world/fishing_boat_builder.gd` procedural (`3 DC`, `2,638 tris/tàu`, 4 biến thể `QNg-918`/`BĐ-954`/`KH-902`/`PY-936`) thay `TauCa.glb` (`-305,144 tris`), xóa sạch 7 asset mồ côi + `.import` (thư mục `assets/` từ `25.47 MiB` -> **`20.63 MiB`**), bật Shadow Atlas 16-bit (`2048`/`1024`) trong `project.godot` và nâng phiên bản `6.0.5`.
- **V6.1.0 (Nâng Cấp Cảnh Quan Đảo, Doanh Trại Lữ Đoàn 147 Chính Quy, Trường Tiểu Học Việt Nam, Di Dời Sân Bóng Chuyền Ven Biển & Chống Kẹt NPC Toàn Đảo):**
  - *Khuôn Viên Trường Tiểu Học Việt Nam (`fishing_lock_and_town.gd`):* Mở rộng sân trường `X[-159.0..-124.5], Z[-244.6..-229.0]` (`34.5×15.6m`, lát gạch đỏ-kem), xây hàng rào 4 mặt `1.85m`, cổng chính `(-142.0, -229.15)` rộng `7.6m` có bảng tên `"TRƯỜNG TIỂU HỌC TRƯỜNG SA"` / `"TIÊN HỌC LỄ - HẬU HỌC VĂN"` + bảng tin `"NGHÌN VIỆC TỐT"` gộp vào 1 atlas `1024×512`, trồng **3 cây Phượng Vĩ hoa đỏ** (`MultiMesh`), dựng cột cờ `8.5m`, trống trường, nhà xe đạp mái tôn xanh phía Tây (che trọn 2 xe đạp), sân chơi học sinh phía Đông (xích đu đôi, cầu trượt mini, bập bênh) — tổng cộng chỉ `+4 DC`, `0` đèn động.
  - *Di Dời Sân Bóng Chuyền 3v3 Ra Công Viên Thể Thao Ven Biển Nam (`truong_sa_island.gd`, `volleyball_minigame.gd`, `main_world.gd`, `IslandCommandManager.gd`, `living_island_ai.gd`):* Dỡ sân cũ khỏi Quảng trường `(-16, -153)`, dựng mới tại **`(-116.0, 2.52, -125.0)`** (`24×16m` chuẩn FIVB, lưới đan trong suốt, lối đi gạch `X[-118..-114], Z[-143.5..-133.0]`, 2 khán đài mini phía Bắc `Z=-131.6`, 4 cột đèn pha emissive `+0 DC` batched), đồng bộ hoàn toàn minigame `[E]`, ghim GPS, 6 tuyển thủ & 6 cụm khán giả (thoáng 100% góc máy phát sóng Tây Nam).
  - *Căn Chỉnh 25 Ghế Đá & Đồng Bộ 25/25 Bóng Tiếp Xúc (`island_street_life.gd`, `flora_multimesh.gd`):* Sửa vị trí `13` ghế đá bị lệch (`#7-#9`, `#14-#21`, `#24-#25`) cùng `sittable_anchors`/colliders, dời `Bin_PlazaS` `(-44.0, -111.5)` & thùng rác sân trường `(-130.5, -230.0)` tránh va chạm, đồng bộ `25/25` `CONTACT_SHADOW_BENCHES`, dời cây dừa sang `(-161.2, -228.0)` và mở rộng vùng loại trừ cây/cỏ cho cả Trường Tiểu Học & Công Viên Bóng Chuyền.
  - *Đại Nâng Cấp Doanh Trại Lữ Đoàn HQĐB 147 Chuẩn Chính Quy QĐNDVN (`marine_base_and_defense.gd`):* Xây **4 chòi gác góc `8.5m`**, cổng Tây đối xứng 2 nhà gác + 2 bục danh dự & quốc huy, **Nhà Chỉ Huy & Phòng Truyền Thống 2 tầng** (NW `13.6×22m`, có `occluder_boxes`), **Kho Vũ Khí/Nhà Ăn & Nhà Xe Quân Sự có mái che** (NE, đậu `Kamaz6x6` & `UAZ469` `vis_end=260m`), **Cột Cờ `16.5m` & Lễ Đài Duyệt Đội Ngũ** `(181.0, 2.48, -209.5)` kèm lưới đội hình diễu duyệt, gộp **7 bảng khẩu hiệu/thi đua QĐNDVN** (đủ dấu tiếng Việt hoa) vào 1 atlas `1024×1024` (`+1 DC`), dựng **2 ụ bao cát phòng thủ** (`+1 DC`), 13 cột đèn emissive & 8 bồn hoa; kiểm chứng toán học khoảng cách tới trục `BTR-60PB` đạt tối thiểu `2.861m` (`>= 2.0m`).
  - *Dời Vệ Binh Sở Chỉ Huy Ra Ngoài Cổng & Sửa Tận Gốc Kẹt Tường NPC (`truong_sa_island.gd`, `living_island_ai.gd`, `island_npc.gd`):* Đặt 2 bục danh dự đỏ-vàng ngoài Cổng Chính Sở Chỉ Huy tại **`(±5.40, 2.52, -198.95)`** cho 2 vệ binh gác cổng, chuyển vòng tuần tra `hq_guard_3/4` sang 4 điểm tiền sảnh thoáng `Z[-206.4..-204.5]`, cập nhật học sinh `stu_1,3,5` vui chơi trong sân trường mới; hạ `path_desired_distance = 0.45` / `target_desired_distance = 0.50` / `arrive_r = 0.55` và bổ sung cơ chế tự thoát kẹt tường zero-alloc (`_wall_stuck_timer > 1.8s` -> kéo về NavMesh + tính lại đường / tự chuyển waypoint); nướng lại NavMesh offline toàn đảo **`268.1 KB` (`3,578` đỉnh / `5,046` đa giác)** phủ 100% mọi công trình mới.
- **V6.1.1 (Hotfix Nghiệm Thu Toàn Diện `v6.1.0` — 7 HIGH + 8 MEDIUM + 4 LOW):**
  - *Lữ Đoàn HQĐB 147 (`marine_base_and_defense.gd`):* Tách 2 Chòi Gác Cổng Tây (`x=1.40, z=±9.35`, lõi `2.6×3.1×2.8m`) & 2 bồn hoa (`x=1.40, z=±12.15`) khỏi trụ cổng và cách bao quét BTR-60PB `>= 2.06m`, bật collider bục gác tiêu binh solid (`top Y=2.78m`); xoay đúng hướng mái tam giác mặt tiền Đông Nhà Chỉ Huy (`pos=(6.75, 9.02, 0.0)`, `along_x=true`) nâng trọn huy hiệu Quốc huy; nâng 3 tấm thảm đỏ Lễ Đài lên `0.662 / 0.442 / 0.242` nổi rõ 12mm trên viền vàng; thu gọn khung vạch Sân Duyệt Đội Ngũ `X[175.8..210.0], Z[-214.0..-206.75]` + vạch Tây `176.5`; gắn `visibility_range_end=220m` cho `Brigade147SignboardsAll`/`Brigade147Fortifications` và tắt đổ bóng phụ (`cast_shadow=false`) cho chân chòi canh, cột nhà xe, 3 bậc lễ đài & bảng thi đua.
  - *Trường Tiểu Học, Đồ Phố & Thảm Thực Vật (`fishing_lock_and_town.gd`, `island_street_life.gd`, `flora_multimesh.gd`):* Bổ sung `_exit_tree()` giải phóng tài nguyên/atlas; nâng nền trường học & occluder lên `py=2.52m` hết chìm bậc thềm 3cm; dời `SchoolBulletinBoard` + quad atlas sang `(-148.35, -230.15)`, `FlowerPotW` sang `x=-148.1`, 2 xe đạp sân trường sang `x=-155.4` gọn dưới mái nhà xe, đệm UV `2px` chống lem mipmap biên `v=0.5`; đồng bộ 5 tọa độ đèn đường Quảng trường và nới biên loại trừ cỏ Trường Tiểu Học `X[-160.0..-123.5], Z[-245.5..-228.0]` & Công Viên Thể Thao `X[-129.0..-103.0], Z[-143.5..-115.9]`.
  - *Lính Gác Cổng, Triệt Tiêu Kẹt Kamaz 6x6, AI Gỡ Kẹt Tường 2 Nhánh, HUD & NavMesh (`truong_sa_island.gd`, `living_island_ai.gd`, `island_npc.gd`, `IslandNPC.tscn`, `exploration_hud.gd`, `commander_tablet.gd`):* Dời `GUARD_POSTS[1]` vào bục gác tiêu binh phía Bắc Cổng Tây LĐ 147 `(151.05, 2.78, -198.35)` (`patrol_radius=0.0`, cách Kamaz `8.05m` & BTR `4.95m`) và lùi 2 bục danh dự Cổng Sở Chỉ Huy solid lên `Z=-199.30` (`HQ_GATE_SENTRY_W/E = (±5.40, 2.582, -199.30)`, cách tim Kamaz `3.30m > 3.15m`) -> `0` frame nhường đường Kamaz; thêm `_is_exact_podium_post()` khóa khít tọa độ đứng bục (0 lún/bay/trôi); bổ sung nhánh `else` gỡ kẹt tường zero-alloc (né vuông góc `±0.35m` luân phiên + chốt đích ở lần tắc 3); đặt động `path_desired_distance = 0.85` (chạy) / `0.48` (đi bộ) đồng bộ `IslandNPC.tscn`; dời `stu_1/3/5` ra chơi thoáng cổng sắt; bổ sung nhãn HUD `"Công Viên Thể Thao"` + POI `"volleyball"` trên `CommanderTablet`, nâng CI/version `6.1.1` và nướng lại NavMesh offline **`268.1 KB` (`3,577` đỉnh / `5,046` đa giác)**.

---

## 7. Lệnh Kiểm Định & Phát Hành (PowerShell 5.1)

```powershell
# 1. Kiểm tra import & chạy không lỗi (bắt buộc 0 error, 0 ObjectDB leak)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import; if ($?) { & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 3 }

# 2. Nướng lại NavMesh offline khi sửa địa hình/công trình đảo (định tuyến qua QAHarness)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh

# 3. Gắn tag & kích hoạt GitHub Actions dựng TruongSaCommander-6.1.1.ipa + cập nhật SideStore apps.json
git tag v6.1.1; if ($?) { git push origin main --tags }
```
