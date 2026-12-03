# PROJECT_CONTEXT.md — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 Native)

> **Đường dẫn dự án:** `C:\TruongSaCommander_Godot4`  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)  
> **Repository:** `https://github.com/Nguyen-Thong-Dev/TruongSaCommander-Godot.git`  
> **SideStore Source URL:** `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json`  
> **Trạng thái hiện tại:** **RELEASE `v2.0.0` SẴN SÀNG — HOÀN TẤT TOÀN BỘ V2.0 (PHASE 1 → PHASE 5)**! Vừa hoàn tất **V2.0 — PHASE 5 (Lifelike Characters, Natural 17-Bone Animations & True Living Island AI)**: thay thế hoàn toàn ma-nơ-canh cũ bằng **4 biến thể mô hình 3D skinning đa xương mượt (`HumanoidRig.glb`, `HumanoidFemale.glb`, `HumanoidChild.glb`, `HumanoidMonk.glb` — chỉ ~582 KB tổng cộng)** cùng **20 texture khuôn mặt & quân phục/trang phục PBR `512×512`** nén VRAM `ETC2/ASTC` (**120 PNGs = `17.18 MB`**, **19 GLBs = `14.49 MB`**, tổng dự án chỉ **`34.80 MB` `<< 150 MB`**!). Kích hoạt đầy đủ **17/17 xương** (thêm `Neck`, `HandL/R`, `FootL/R`), sửa triệt để chào điều lệnh (tự đeo súng sau lưng), ngồi bám ghế/chân chạm đất `Y = 0`, nằm thẳng trên nệm giường, đàn Guitar gắn `Chest`, bóng chuyền `SphereMesh` nhảy đúng nhịp, dáng nấu ăn/phân cá/đóng dấu thư/chắp tay niệm Phật riêng biệt, đi bộ tới cửa nhà mới vào nội thất (0 tàng hình giữa trời), va chạm thân người mềm (0 đi xuyên NPC), bổ sung **5 Thủy thủ đoàn Tàu ngầm `SSN-189` (tổng 61 NPC có danh tính)**, tài xế `CommanderJeep` 17 xương đồng bộ quân phục sống, và **Hộp Thoại NPC tương tác cuối màn hình** kèm 2 nút phản hồi nhanh. Đã kiểm định **11 ảnh cận cảnh 2.2m GPU Vulkan Forward Mobile** & kiểm tra `--headless` đạt **`0` lỗi / `0` cảnh báo / `0` ObjectDB leak** — sẵn sàng gắn tag `v2.0.0`!

---

## 1. Kiến Trúc & Cấu Hình Cốt Lõi (`project.godot`)

- **Features:** `4.7`, `Mobile`
- **Renderer:** `mobile` (`rendering/rendering_device/driver.ios="metal"`, Vulkan trên Windows)
- **Physics 3D:** `Jolt Physics`
- **Occlusion Culling:** `rendering/occlusion_culling/use_occlusion_culling=true` (`OccluderInstance3D` + `ArrayOccluder3D` hợp nhất từ toàn bộ công trình Đảo, Cảng, Căn cứ Lữ đoàn 147, Nhà Ở Riêng Đảo Trưởng & Nhà Giàn DK1/15)
- **Metal iOS 60 FPS Guardrails:**
  - **Ngoài trời:** Đúng **1 `DirectionalLight3D`** (`directional_shadow_max_distance = 165.0m` / 3-split PSSM trên Desktop, `130.0m` / `110.0m` 2-split PSSM trên iOS Mobile, `shadow_bias = 0.03`, `shadow_normal_bias = 1.5`, `0` `OmniLight3D` / `SpotLight3D` ngoài trời — mọi đèn pha, hải đăng, đèn hiên Nhà Đảo Trưởng, đèn báo động, đèn tàu bay dùng emissive + bloom dịu `glow_intensity=0.35, glow_bloom=0.08, glow_hdr_threshold=1.15` + shader additive), `cast_shadow = ON` trên công trình chính, Nhà Đảo Trưởng, Hải đăng, xe quân sự, máy bay `CASA-212`/`EC-225`, trận địa `S-400`/`Bastion-P`, cây Bàng Vuông/Dừa/Phi Lao; giữ `cast_shadow = OFF` trên 3 tàu `.glb` poly cao (~80K–112K tris), 56 NPC, cầu vồng 3D và mặt biển.
  - **Nội thất:** Toàn bộ 20 không gian nội thất được tải động tại `InteriorStage` (`Y = -180.0m`), ẩn hoàn toàn cảnh ngoài trời + `SunLight` + `WorldEnvironment` ngoài trời để tận dụng trọn vẹn sức mạnh GPU cho **1–2 đèn `OmniLight3D` (`DUAL_PARABOLOID`) / `SpotLight3D` đổ bóng mềm thật (`shadow_blur = 2.0`)** + 1 đèn fill + `InteriorWorldEnvironment` (ACES + Bloom ấm + SSAO an toàn, `0` `LightmapGI` giả rỗng) cùng cửa sổ đại dương sống động (`scenic_window.gdshader`), giải phóng sạch (`0` node rò rỉ sau stress test vào/ra liên tiếp 14 phòng).
  - **NPC 3-Tier Metal LOD:** `<45m` (hoặc trong cùng phòng nội thất) cập nhật 60Hz đầy đủ + đạo cụ + bong bóng thoại `<22m`; `45–120m` tiết lưu 15Hz; `>120m` hoặc đang trong tòa nhà khác → ẩn mesh, tắt RVO avoidance, logic 2Hz (zero-allocation trong `_physics_process`).
  - **Dung lượng & VRAM:** Tổng mã nguồn + tài sản dự án **~34.80 MB** (`<< 150 MB` `.ipa`), toàn bộ **120 texture `.png`** trong `assets/textures/` (`17.18 MB`: 64 PBR/biển hiệu Phase 2 + 20 biển hiệu/lá cây/áp-phích Phase 3 + 16 tranh/bản đồ/gạch bông nội thất Phase 4 + **20 texture khuôn mặt/quân phục/vải PBR Phase 5**) + 9 texture `.webp` bật nén VRAM `compress/mode=2` (`ETC2/ASTC` + `mipmaps/generate=true` + Anisotropic `8×` + `compress/normal_map=1` cho mọi normal map), **19 mô hình `.glb`** (`14.49 MB`, gồm 4 bộ nhân vật skinning mượt chỉ `582 KB`), âm thanh tổng hợp 100% bằng GDScript (0 MB file âm thanh nặng).
- **Autoloads (7 hệ thống):**
  - `GameState` (`res://autoload/GameState.gd`) — Đồng hồ 24h (`00:00–23:59`, mặc định `06:45`, tốc độ `1x–10x`), 3 trạng thái thời tiết, chỉ số Đảo Trưởng (`⚡ Thể lực`, `⭐ Uy tín`, `❤️ Quân Dân`), kho vật tư/quà đất liền, hệ thống ghim GPS, danh mục **7 Kỳ Quan Trường Sa** & Album Ảnh (`user://photos/`), Cài đặt đồ họa/cảm ứng/âm thanh.
  - `OceanPhysics` (`res://autoload/OceanPhysics.gd`) — Phổ **6 sóng Gerstner** đồng bộ toán học 1:1 với GPU (`sample_wave_height`, `sample_wave_normal`), đường bờ siêu elip Đảo Trường Sa Lớn và tọa độ khu đất Nhà Đảo Trưởng.
  - `InteriorManager` (`res://autoload/InteriorManager.gd`) — Quản lý streaming 20 nội thất (fade `0.25s`, cô lập hoàn toàn ngoài trời/đại dương/mưa/ánh sáng, đồng bộ NPC vào `ActivitySlot`).
  - `IslandCommandManager` (`res://autoload/IslandCommandManager.gd`) — Quản lý toàn quyền **5 Lệnh Chỉ Huy Bộ Đội Trên Đảo** (hiệu ứng 3D tức thì), **5 Lệnh Điều Động Hạm Đội & Không Quân tự hành** (SSN-189, HQ-015, HQ-377, HQ-561, CASA-212, EC-225), và các Thỉnh Nguyện Mở Rộng.
  - `AudioManager` (`res://autoload/AudioManager.gd`) — Hệ thống **3D Spatial Audio** tổng hợp 16-bit PCM `AudioStreamWAV` siêu nhẹ (1 tầng âm lượng bus `Master`, tích phân pha FM chuẩn, crossfade mượt 150ms mọi vòng lặp, `0` ObjectDB leak): sóng biển, gió bão, **mưa rơi nhiệt đới**, kèn Chào Cờ sáng (`06:15`), còi tàu SSN-189 & HQ-561, động cơ & còi Jeep UAZ-469, `AudioStreamPlayer3D` gắn lên trực thăng EC-225, CASA-212 & **xuồng CQ-01**, Sonar ping, Cá Voi Xanh, Guitar đêm, **bước chân (cỏ/bê tông/gỗ)**, **đóng/mở cửa gỗ**, **click UI dịu nhẹ**, **phóng VLS/ngư lôi** và **đập bóng chuyền**.
  - `IslandLifeEvents` (`res://autoload/IslandLifeEvents.gd`) — Quản lý **Sự kiện Ứng Phó Bão Nhiệt Đới 4 giai đoạn** (gọi 4 tàu cá vào Âu Tàu, HQĐB 147 chằng mái nhà, trực cứu hộ → bão đổ bộ → Cầu Vồng 3D sau bão + thưởng lớn), **Chuỗi phát 4 kiện Quà & Thư Đất Liền HQ-561** (giới hạn 1 lần/ngày khi HQ-561 đậu cảng hoặc gọi tiếp tế khẩn, giao tận tay qua tương tác/trò chuyện), **8 Tình Huống Dân Vận Hữu Cơ (`Sổ Dân Vận`)**, đời sống thư giãn (Quán Nước, Guitar đêm, Câu cá, Bóng chuyền 3v3 `d24`), và **30 dòng Nhật Ký Đảo Trưởng**.
  - `SaveManager` (`res://autoload/SaveManager.gd`) — Hệ thống Lưu/Tải JSON toàn diện (`user://truongsa_save.json` schema v6): tự động lưu khi ngủ, khi rời phòng, khi iOS/Android chuyển nền (`NOTIFICATION_APPLICATION_PAUSED`) hoặc đóng app (bỏ ghi đè khi Alt-Tab Windows!), và nút Lưu thủ công trên Tablet — khôi phục đầy đủ đồng hồ, thời tiết, vị trí Đảo Trưởng, Xe Jeep, toàn bộ hạm đội (kể cả SSN-189 `_ap_phase`/`_ap_wp_idx`/`_ap_route_id` & HQ-377 `_hq377_wp_idx`/`_hq377_docking`), lệnh `active_order`, đặt lại civic tasks chưa xong về `"active"`, và dọn sạch bão/cầu vồng khi load save.
- **Display & Mobile UX:** `1280×720`, `canvas_items` + `expand`, `window/handheld/orientation=4` (Sensor Landscape), `ETC2/ASTC` enabled, `MSAA 3D = 2x`, `emulate_touch_from_mouse=false` (PC dùng chuột phải kéo + phím `Q`/`E`/`R`; cảm ứng đa điểm tự bật trên iOS/Android hoặc chạm màn hình thật).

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
│   ├── atmospheric_sky.gdshader           # Sky shader Rayleigh/Mie + mây cumulus fBm highp 5 lớp + silver lining + cirrus + sao đêm + Mặt trăng
│   ├── gerstner_ocean.gdshader            # Đại dương 6 sóng Gerstner + Beer-Lambert khúc xạ trong suốt + 2 lớp normal sóng + Snell's window + bọt đa đảo/DK1
│   ├── island_terrain.gdshader            # Texture splatting 3 lớp (cỏ nhiệt đới, đá kè, cát san hô + cát ướt ven sóng) chống lặp vĩ mô
│   ├── foliage_wind.gdshader              # Gió biển GPU cho MultiMesh alpha-cutout lá cây, cỏ 3D ghim gốc & nở hoa Bàng Vuông đêm
│   ├── flag_wind.gdshader                 # Cờ vải GPU 16×10 gợn sóng đa hài theo gió biển (ghim cán cờ, pháp tuyến nếp vải thật)
│   ├── seagull_flap.gdshader              # Vỗ cánh Hải Âu GPU trên MultiMesh theo pha không gian từng cá thể
│   └── scenic_window.gdshader             # Cảnh quan biển trời Trường Sa + mây + mặt trời/trăng + mưa/bão sống động qua cửa sổ nội thất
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
│   │   ├── FloraMultiMesh.tscn / .gd      # 100% GPU MultiMesh cây lá alpha-cutout (Bàng Vuông, Phi Lao, Dừa, Phong Ba), 3.150 bụi cỏ 3D chia chunk, đá san hô, bọt sóng & TreeTrunkColliders
│   │   ├── IslandStreetLife.tscn / .gd    # Tiểu cảnh đường phố & cảng (23 draw calls MultiMesh, 0 OmniLight): bó vỉa đỏ-trắng, vạch kẻ, 85 đèn mặt trời, cột điện+dây võng, ghế đá, chậu hoa, xe máy/đạp, 4 bảng tuyên truyền & đạo cụ cầu cảng
│   │   ├── satellite_islands_builder.gd   # Bộ dựng địa hình 3 lớp, đê đá, cầu cảng, Đài Chỉ Huy 2 tầng, Bia Chủ Quyền, Cờ bay & Hải đăng 36m cho 3 đảo vệ tinh
│   │   └── truong_sa_navmesh.tres         # NavigationMesh nướng sạch tầng mặt đất/cầu cảng Y∈[2.25, 3.40] (2.066 đỉnh, 2.791 đa giác, 0 đỉnh nóc nhà)
│   ├── interiors/                         # 9 cảnh nội thất đổ bóng mềm thật (0 LightmapGI) + InteriorVisualUtils bao phủ đủ 20 building_id:
│   │   ├── interior_visual_utils.gd              # Bộ công cụ chung: đèn đổ bóng mềm DUAL_PARABOLOID, cửa sổ scenic đồng bộ ngày-đêm/thời tiết, khung tranh, quạt trần, cây xanh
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
│   ├── generate_pbr_textures.py           # Sinh 64 texture PBR liền mạch (18 bộ Albedo+Normal+Roughness, ocean/foam/wake, Quốc kỳ, Quốc Huy, 5 biển hiệu)
│   └── update_apps_json.py                # Cập nhật apps.json đúng từng byte cho SideStore
└── assets/
    ├── models/                            # 16 file PBR .glb không nén Draco (14.5 MB tổng, gồm HumanoidRig.glb 121KB / 2.264 tris / 17 xương)
    ├── textures/                          # 64 PNG PBR VRAM ETC2/ASTC + Mipmaps (9.92 MB tổng: 18 bộ PBR + ocean/foam/wake + Quốc kỳ/Quốc Huy + 5 biển hiệu)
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

# Nướng lại NavigationMesh (1.780 đỉnh / 2.329 đa giác / Y=[2.45..3.55] / 0 đỉnh nóc nhà)
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" -- --bake-navmesh

# Phát hành bản v2.0.0 lên GitHub Release & SideStore tự động (chỉ chạy khi người dùng yêu cầu)
git tag v2.0.0
git push origin main --tags
```

---

## 9. Nhật Ký Nâng Cấp V2.0 — PHASE 1 (Core Bugfix, Controls & Audio Overhaul)

Đã kiểm chứng và hoàn tất toàn bộ 5 nhóm cốt lõi với **0 lỗi GDScript / shader / scene / NavMesh / ObjectDB leak**:

1. **Điều Khiển PC & Cảm Ứng iOS + Phân Tầng HUD:**
   - `PlayerCommander`: Tách rạch ròi Đi Bộ (`WALK_SPEED = 3.4 m/s`) và Chạy Nhanh (`SPRINT_SPEED = 6.8 m/s`, chỉ kích hoạt khi giữ `Shift` trên PC hoặc kéo joystick `> 0.90` trên Mobile và buộc dừng khi `stamina <= 10.0`).
   - Tắt `emulate_touch_from_mouse=false` trong `project.godot`; lọc sự kiện giả lập (`DEVICE_ID_EMULATION`) trên bản đồ & cảm ứng; thêm xoay camera **chuột phải kéo** (tự khóa/nhả chuột sạch) + phím xoay (`Q`/`E` khi đi bộ, `Q`/`R` trên phương tiện) cho cả Đảo Trưởng lẫn 4 phương tiện (`CommanderJeep`, `CQBoat`, `SSN189Submarine`, `HelicopterEC225`).
   - Khóa 100% di chuyển/camera/phím tắt khi mở `WelcomeTitleScreen`, `CommanderTablet` (kể cả qua `M`/`Tab`), hoặc Modal qua `GameState.is_gameplay_input_blocked()`.
   - Tách thanh Toast sang `ToastLayer` riêng ở **`layer = 50`** (nổi rõ trên `CommanderTablet` `layer = 30`).
   - Gỡ xung đột phím `P` (trên `SSN189Submarine` phím `P` bật Autopilot, không mở Photo Mode); mở `📷` từ `VehicleHUD`/`SubmarineHUD` ẩn tạm HUD phương tiện; giữ joystick cảm ứng gọn trên Mobile khi lái xe/xuồng/tàu ngầm (không đè thanh ga `SubmarineHUD`).
2. **Bản Đồ, Minimap, Nhiệm Vụ & Quà HQ-561:**
   - Sửa key snapshot hạm đội (`hq015_pos`/`hq377_pos`/`hq561_pos`) trên `CommanderTablet` & `SubmarineHUD` Sonar; Tab 2 đếm ngược lệnh từng giây; Tab 4 cache thumbnail & tải tuần tự tới 24 ảnh không giật khung hình.
   - Sửa chữ `'N'` trên Minimap (`+sin(heading_rad)`).
   - Nối đúng `action_id`: `"medical_checkup"` hoàn thành Dân Vận #1 + Nhật ký `d05`; `"brew_tea"`/`"commander_desk"`/`"inspect_sandtable"` mở khóa `d03`; tương tác sân/NPC bóng chuyền 3v3 hoặc lệnh thể thao ban ngày mở khóa `d24`.
   - Vá lỗ hổng Quà HQ-561: giới hạn 1 lần/ngày khi HQ-561 đang đậu cảng hoặc đã gọi tiếp tế khẩn cấp; bỏ tự giao quà ngay khi bước qua cửa; xóa trừ đúp quà khi giao cho Chiến sĩ DK1/15.
3. **Thế Giới, Đại Dương, Va Chạm & NavMesh Sạch:**
   - Thêm vật liệu `"sand_beach"` & sửa 4 khóa thiếu (`stucco_cream`, `red_crimson`, `gold`, `wood_brown`) cho 3 đảo vệ tinh & Cờ Tổ quốc; thay collider 3 đảo vệ tinh sang khối lồi 16 cạnh khớp bờ oval; sửa đèn Hải Đăng Song Tử Tây tự bật lại mỗi đêm.
   - Vá hố nước `-4.5m` trong Âu Tàu Ngư Dân tại `gerstner_ocean.gdshader` (loại trừ vùng `x ∈ [-288, -144], z ∈ [-122, -40]`) & điều tuyến tàu cá `KH901`/`BD942` vòng qua phía Nam cầu `FishingJettySpur` (`z = -64..-62 > -70`).
   - Tách/nắn sạch đường đâm 5 công trình (`CivilianHouse_6`, `TruongSaLighthouse`, `TruongSaPagoda`, `CulturalHallLibrary`, `TownCafeShop`), phân tầng cao độ `15mm` triệt tiêu toàn bộ 8+ cặp Z-fighting, nâng `MeteoStation` lên `Y = 2.52m`, bổ sung 36 chân trụ đỡ (`MultiMesh`) cho 18 tấm pin mặt trời, dời 2 cây dừa + 2 cây Bàng Vuông khỏi mặt đường/lối đi, sửa Occluder xoay 90° của `CivilianHouse_6`.
   - Đưa `FloraMultiMesh` vào trong `IslandNavRegion`, thêm `TreeTrunkColliders` (`CylinderShape3D` gọn cho mọi cây lớn), giới hạn `filter_baking_aabb` ở `Y ∈ [2.25, 3.40]` (`cell_height = 0.10m`) và nướng lại `truong_sa_navmesh.tres` đạt **1.780 đỉnh / 2.329 đa giác / Y=[2.45..3.55] / 0 đỉnh trên nóc nhà**.
   - Bổ sung tránh va chạm 3 đảo vệ tinh + Cầu dẫn Nam cho `CQBoat`, `SSN189Submarine`, `SurfaceFleet`; sửa `CQBoat._step_auto_dock()` vòng qua Đê SE khi ở phía Nam cầu cảng; nâng cấp `CommanderJeep._find_safe_disembark_position()` kiểm tra tia ngang & khoảng đầu; bổ sung hull collider cơ bản cho tàu & máy bay đậu; đồng bộ trạng thái đèn pha HUD SSN-189 (`depth > 6.0 or nf > 0.55`).
4. **Save/Load & Tàu Ngầm SSN-189:**
   - Lưu & khôi phục trọn vẹn `_ap_phase`, `_ap_wp_idx`, `_ap_route_id`, `_hq377_wp_idx`, `_hq377_docking`, `active_order` (+ timer), đặt lại civic tasks chưa hoàn thành về `"active"`, dọn sạch bão/cầu vồng khi load save, và loại bỏ auto-save ghi đè khi Windows Alt-Tab (`NOTIFICATION_APPLICATION_FOCUS_OUT`).
   - Sửa `SSN189Submarine.exit_vehicle()` đặt lại `_use_throttle_override = false` và XO autopilot chọn điểm lộ trình gần nhất từ vị trí hiện tại của tàu.
5. **Đại Tu Âm Thanh (`AudioManager`):**
   - Bỏ giảm âm lượng 2 lần (chỉ dùng bus `Master`), gỡ còi báo động & tiếng cá voi phát trùng.
   - Sửa tích phân pha FM trong `_gen_storm_wind_loop` và `_gen_flag_bugle_motif`, áp dụng crossfade mượt `150ms` trên mọi vòng lặp WAV.
   - Bổ sung 7 hiệu ứng tổng hợp mới: bước chân (`grass`/`concrete`/`wood`), mở/đóng cửa gỗ, click UI dịu nhẹ, mưa rơi nhiệt đới, động cơ xuồng `CQ-01` 3D, phóng VLS/ngư lôi, và đập bóng chuyền 3v3.

---

## 10. Nhật Ký Nâng Cấp V2.0 — PHASE 2 (AAA Mobile Graphics, PBR Textures, Lighting & Crystal-Clear Ocean)

Đã hoàn tất toàn diện 4 hạng mục đồ họa và nghiệm thu trực tiếp bằng **6 ảnh chụp GPU thực tế** (Vulkan Forward Mobile, `0` lỗi shader/script/leak):

1. **Thư Viện 64 Texture PBR Thật (`assets/textures/`, `9.92 MB` nén VRAM `ETC2/ASTC` + Mipmaps + Anisotropic `8×`):**
   - Sinh 18 bộ PBR liền mạch `512×512` (`*_albedo.png` + Sobel OpenGL `*_normal.png` + `*_rough.png`): `concrete_plaza` (`albedo ~0.545`, hết cháy trắng), `pier_concrete`, `asphalt_road`, `tropical_grass`, `coral_sand`, `seawall_stone`, `red_clay_roof` (ngói sóng Việt Nam), `stucco_cream`, `stucco_white`, `wood_deck`, `wood_interior`, `tile_floor_vn`, `naval_steel`, `camo_military`, `bark_tropical`, `jog_track_red`, `solar_cell`, `corrugated_metal`.
   - Quốc kỳ Việt Nam tỷ lệ chuẩn 2:3 (`vn_flag.png`), Quốc Huy (`national_emblem.png`), và 5 bia/biển hiệu chữ tiếng Việt độ phân giải cao (`sign_sovereignty_stele.png`, `sign_command_hq.png`, `sign_brigade_147.png`, `sign_mainland_port.png`, `sign_dk1_15.png`) gắn lên Cột Mốc Chủ Quyền, Đài Chỉ Huy, Cổng Lữ đoàn 147, Nhà Ga Cảng Khách & Nhà Giàn DK1/15.
   - Nâng cấp `truong_sa_island.gd` + `shaders/island_terrain.gdshader` pha trộn PBR 3 lớp (cỏ nhiệt đới, đá kè biển, cát san hô + cát ướt ven sóng) với vòng trung gian `t = 0.880` tránh lẫn đá kè vào cỏ sân.
   - Nâng cấp `WorldBuilderUtils`: `uv1_triplanar = true` + lọc Anisotropic `8×`, áp dụng gỗ/gạch men PBR vào các nội thất chính, và bỏ `albedo_color.lightened(0.15)` trên các tàu `.glb` (`TauNgam`, `TauCa`; khinh hạm HQ-015 cũ đã gỡ bỏ ở V4.0 Wave 2) giữ độ tương phản sắc nét.
2. **Ánh Sáng Điện Ảnh, Bóng Đổ Thật, Bloom & Mây fBm (`main.tscn`, `main_world.gd`, `GameState.gd`, `atmospheric_sky.gdshader`):**
   - Cân lại `SunLight` & `Env_truongsa` chuẩn PBR (`tonemap_mode=3` ACES, `exposure=0.96`, `ambient_energy` `0.32..0.50`), bóng đổ `165m` (3/4-split PSSM) trên Desktop / `130m` (`110m` Mượt, 2-split) trên iOS Mobile, `shadow_bias=0.03`, `shadow_normal_bias=1.5`.
   - Bật lại `cast_shadow = ON` cho các công trình lớn, Nhà Đảo Trưởng, Hải đăng, xe quân sự, `CASA-212`, `EC-225`, `S-400`/`Bastion-P`/`PT-76`/`BTR-60PB` và cây Bàng Vuông/Dừa/Phi Lao (giữ `OFF` trên 3 tàu `.glb` poly cao & 56 NPC).
   - Bật `glow_enabled = true` (`glow_normalized=true`, `glow_intensity=0.35`, `glow_bloom=0.08`, `glow_hdr_threshold=1.15`, bao gồm cả khoang lò PWR tàu ngầm); bật `ssao_enabled` tự động trên renderer hỗ trợ Forward+/Compatibility (tự tắt sạch không cảnh báo trên `mobile`).
   - Đại tu `shaders/atmospheric_sky.gdshader`: mây cumulus fBm `highp` 5 lớp liên tục + tầng cirrus + self-shadowing theo hướng nắng + viền sáng silver lining đổi màu rực rỡ lúc bình minh `06:45`, hoàng hôn `17:30` và ánh trăng đêm.
3. **Đại Dương Trong Suốt Beer-Lambert & Vệt Sóng Mềm (`gerstner_ocean.gdshader`, `radial_ocean.gd`, `cq_boat.gd`, `surface_fleet.gd`, `open_ocean_world.gd`):**
   - Hỗ trợ độ sâu Reverse-Z & khúc xạ thật (`hint_depth_texture` + `hint_screen_texture`) có lớp bảo vệ chống lem vật trên mặt nước, hấp thụ Beer-Lambert & tia sáng caustics nhìn xuyên xuống đáy cát trắng, 240 san hô & 84 cá rạn tại Bãi San Hô Cạn `(-1275,-1515)`.
   - 2 lớp `ocean_normal.png` xoay góc 37° tỷ lệ bất khả ước tạo ánh nắng lấp lánh không lặp đốm chân trời; `cull_disabled` + hiệu ứng **Snell's window** khi tàu ngầm lặn nhìn ngược lên trời.
   - Bọt sóng cellular (`ocean_foam.png`) quanh Đảo Trường Sa, 3 đảo vệ tinh (Song Tử Tây, Sinh Tồn, Nam Yết), đê Âu Tàu & chân Nhà Giàn DK1/15; thay vệt sóng chữ nhật bằng `wake_v_foam.png` chữ V mềm; đồng bộ `RadialOceanMesh` `SNAP_GRID_M = 4.0m` khớp bước lưới và đầy đủ `ARRAY_TANGENT`.

---

## 11. Nhật Ký Nâng Cấp V2.0 — PHASE 3 (Detailed Vietnamese Architecture, Realistic Foliage/Wildlife & Street Life Clutter)

Triển khai song song qua `/swarm` (1 Coordinator + 3 Workers tách biệt file hoàn toàn) và nghiệm thu trực tiếp bằng **10+ ảnh chụp GPU Vulkan Forward Mobile** (`0` lỗi GDScript/shader/scene/leak, `0` đèn `OmniLight3D`/`SpotLight3D` ngoài trời, tổng dự án **29.74 MB**):

1. **Đại Tu Kiến Trúc Đảo Việt Nam, Cờ Vải Bay & 3 Đảo Vệ Tinh (`world_builder_utils.gd`, `flag_wind.gdshader`, `truong_sa_island.gd`, `fishing_lock_and_town.gd`, `mainland_port.gd`, `naval_dockyard.gd`, `marine_base_and_defense.gd`, `dk1_platform.gd`, `commander_jeep.gd`, `satellite_islands_builder.gd`):**
   - Sinh **12 biển hiệu tiếng Việt sắc nét** (`1024×256` nén VRAM `ETC2/ASTC`) trong `assets/textures/signs/` (`sign_pagoda`, `sign_guest_house`, `sign_school`, `sign_medical_clinic`, `sign_cultural_hall`, `sign_town_cafe`, `sign_fishing_lock`, `sign_seafood_station`, `sign_meteo_station`, `sign_logistics`, `sign_hangar`, `sign_naval_workshop`).
   - Thay toàn bộ Quốc kỳ (Đảo Trường Sa Lớn, DK1/15, Xe Jeep UAZ-469, 3 Đảo vệ tinh) bằng lưới vải `16×10` gắn shader `shaders/flag_wind.gdshader` (`highp`, ghim mép cán cờ `UV.x == 0`, tính pháp tuyến nếp gấp vải động theo tốc độ gió `GameState.wind_strength`).
   - **Cột Mốc Chủ Quyền (`0, -138`):** 3 bậc tam cấp đá granite/trắng có chỉ phào, đỉnh nhọn mạ vàng, Quốc Huy + Bia Tọa Độ 2 mặt, 4 trụ inox góc nối dây xích rủ mềm (`add_catenary_chain`).
   - **Chùa Trường Sa Lớn (`118, -192`):** Nền tam cấp, **mái đao cong 2 tầng** lợp ngói đỏ Việt Nam đầu đao vểnh, hàng cột gỗ tròn sơn son trên chân đá tảng, cửa bức bàn 3 gian & cửa sổ tròn chữ Thọ, **Cổng Tam Quan 3 cửa** mái cong + biển `"CHÙA TRƯỜNG SA LỚN"`, **lư hương đồng** có làn khói nhang `GPUParticles3D` nhẹ (`18` hạt, `0` đèn động).
   - **Toàn bộ công trình (6 Nhà Dân, Đài Chỉ Huy, Nhà Khách Thủ Đô, Trường Học, Trạm Y Tế, Nhà Văn Hóa, Quán Nước, Trạm KTTV, Trạm Hải Sản/Đá Lạnh, Nhà Ga Cảng Khách, Doanh Trại Lữ đoàn 147, Xưởng Bảo Dưỡng, Hangar, Đài Không Lưu & 3 Đảo Vệ Tinh):** Mái ngói dốc 2/4 mái có diềm nhô, cửa gỗ/kính thật có khung nổi & bậc tam cấp (bảo toàn 20/20 tọa độ cửa `InteriorManager`), cửa sổ lõm có khung/chớp trên đủ 4 mặt, ban công tầng 2, cục nóng điều hòa, bồn nước inox mái nhà, và biển hiệu tiếng Việt chuẩn.
2. **Thảm Thực Vật Alpha-Cutout, 3.150 Bụi Cỏ 3D & Sinh Vật Biển Hữu Cơ (`flora_multimesh.gd`, `commander_residence.gd`, `open_ocean_world.gd`, `foliage_wind.gdshader`, `seagull_flap.gdshader`):**
   - Sinh **6 texture lá/hoa alpha-cutout `512×512`** (`1.16 MB`, edge-bleed 64-pass không viền đen mipmap) trong `assets/textures/foliage/`: `bang_vuong_leaf.png`, `phi_lao_branch.png`, `palm_frond.png`, `grass_tuft.png`, `bang_vuong_flower.png`, `rau_muong_vine.png`.
   - Xóa sổ 100% tán hình cầu & hình nón: **20 Bàng Vuông** (+ cây góc Nhà Đảo Trưởng) thân chia 4 cành vỏ cây + 24 thẻ lá rộng tán ô + quả vuông + hoa sao nở phát sáng dịu ban đêm (`18:30–05:30`); **73 Phi Lao** nhiều tầng tán kim rủ; **31 Cây Dừa** thân cong ngấn vỏ + 12 tàu lá răng cưa + buồng dừa xanh; **54 Phong Ba** uốn gió ven kè (đã loại trừ cầu Âu Tàu); cây alpha-cutout trên cả 3 đảo vệ tinh.
   - Rải **3.150 bụi cỏ 3D** chia chunk không gian `75×75m` (culling đúng khoảng cách cục bộ trên Metal GPU, ghim gốc `UV.y >= 0.92`, loại trừ sạch mặt đường/quảng trường/đường băng/nhà cửa), kết hợp thảm **Rau Muống Biển** bám dốc cát, đá san hô & sỏi ven bờ (chia chunk) và **3 cột bọt sóng `GPUParticles3D`** tại mũi Đê SE & cửa Âu Tàu.
   - Đại tu toàn bộ động vật biển: **18 Hải Âu** thân/mỏ/đuôi + cánh vỗ shader `seagull_flap.gdshader`; **240 San Hô** nhiều thùy/nhánh & **84 Cá Rạn** thân thuôn có vây đuôi vẫy shader; **6 Cá Heo**, **3 Cá Đuối Manta** và **Cá Voi Xanh 28m** ghép nhiều vòng loft hữu cơ mượt mà.
3. **Tiểu Cảnh Đời Sống Đường Phố & Cầu Cảng (`IslandStreetLife.tscn` / `island_street_life.gd`, đúng `23` draw calls, `0` OmniLight):**
   - Gắn trực tiếp dưới `IslandNavRegion` trong `main.tscn` (tự động ẩn khi vào 20 nội thất & tự nướng vào `truong_sa_navmesh.tres` đạt **2.066 đỉnh / 2.791 đa giác / 0 đỉnh nóc nhà**), căn tâm từng `MultiMeshInstance3D` theo đúng bounding centroid chống cull sớm.
   - Bao gồm: **~407** khối bó vỉa đỏ-trắng, **98** vạch kẻ tim đường & 5 vạch qua đường, **85** đèn đường năng lượng mặt trời tự phát sáng HDR Bloom ban đêm, **16** cột điện bê tông + **26** nhịp dây điện võng catenary, **25** ghế đá công viên, **30** chậu hoa giấy/dâm bụt, **18** xe máy/xe đạp đỗ gọn, **18** thùng rác xanh + **4** bảng tuyên truyền Trường Sa (`assets/textures/street/poster_truong_sa_{1,2}.png`), cùng đầy đủ **22** cuộn dây thừng & dây quấn cọc bích, **15** phao cứu sinh đỏ-trắng, **31** khay hải sản, **8** thùng đá, **24** thùng phi dầu và **15** pa-lết hàng hóa tại 3 cảng.

---

## 12. Nhật Ký Nâng Cấp V2.0 — PHASE 4 (Richly Furnished Walkable Interiors, Real Soft Shadows & Scenic Windows)

Triển khai song song qua `/swarm` (1 Coordinator + 2 Workers tách biệt file) và nghiệm thu trực tiếp bằng **stress test 14 phòng liên tiếp (`0` `LightmapGI`, `0` node rò rỉ)** + **10 ảnh chụp GPU Vulkan Forward Mobile** (`0` lỗi/cảnh báo/leak, tổng dự án **31.30 MB**, **100 texture `.png` VRAM `ETC2/ASTC`**):

1. **Hạ Tầng Ánh Sáng Đổ Bóng Mềm, Cửa Sổ Biển Trời Sống Động & Sửa Camera/Cửa (`scenic_window.gdshader`, `interior_visual_utils.gd`, `InteriorManager.gd`, `player_commander.gd`):**
   - Xóa sổ 100% `LightmapGI.new()` giả rỗng trên toàn bộ 9 scene nội thất; chuyển sang **1–2 đèn `OmniLight3D` (`DUAL_PARABOLOID`, `shadow_blur = 2.0`) / `SpotLight3D` đổ bóng mềm thật** + 1 đèn fill dịu + `ambient_light_energy = 0.28..0.38` + ACES/Bloom ấm/SSAO an toàn.
   - Tạo `shaders/scenic_window.gdshader` & `InteriorVisualUtils.add_scenic_window()` (khung gỗ lõm, song cửa, rèm vải xếp nếp, cảnh đại dương/mây/mặt trời/trăng/mưa bão và chùm nắng ban ngày xiên vào phòng) đồng bộ tự động mỗi khung hình qua `InteriorManager._process()`.
   - Sửa `PlayerCommander`: tự thu gọn `SpringArm3D` xuống **`1.35m`** trong phòng (`InteriorManager.is_indoors`) và tự chuyển mượt sang FPP khi xuống khoang tàu ngầm hẹp `submarine_interior` (tự khôi phục TPP khi lên đảo).
   - Chuẩn hóa toàn bộ **20/20 `get_spawn_transform()`** bảo đảm Đảo Trưởng bước vào phòng luôn hướng thẳng vào trung tâm căn phòng sáng đẹp.
2. **7 Nội Thất Quân Sự & Tàu Ngầm (`commander_home_interior.gd`, `commander_office_interior.gd`, `hq_command_interior.gd`, `radar_ops_room_interior.gd`, `marine_barracks_interior.gd`, `meteo_station_interior.gd`, `submarine_interior.gd` + 7 texture `assets/textures/interiors/military/`):**
   - **Nhà Đảo Trưởng (`commander_home`):** Sàn gỗ tếch PBR, thảm dệt hoa văn, quạt trần quay êm, sofa đệm gỗ + bàn trà kính, tủ kỷ vật có kính trưng bày **mô hình tàu ngầm `TauNgam.glb` thu nhỏ (1.15m)**, tranh bình minh Trường Sa, bếp gạch men/granite có bồn rửa inox & bếp từ, đèn ngủ ấm, tủ 4 cánh mở hé thấy 4 bộ quân phục, 4 cửa sổ biển có rèm & chùm nắng.
   - **Phòng Làm Việc & Sảnh Đài Chỉ Huy (`commander_office`, `hq_command`):** Tượng bán thân Bác Hồ điêu khắc đồng trên bệ đá đỏ + Quốc Huy + Cờ Tổ Quốc + Cờ Đảng (chỉnh lùi rèm không che khung), bàn chỉ huy gỗ gụ mặt kính có đèn bàn xanh, điện thoại đỏ Hotline Vùng 4, laptop, tủ sách nhiều màu, bản đồ chiến thuật Biển Đông; Sa bàn 3D Quần đảo Trường Sa chi tiết dưới đèn `SpotLight3D` đổ bóng mềm.
   - **Phòng Radar (`radar_ops`), Doanh Trại HQĐB 147 (`marine_barracks`) & Trạm KTTV (`meteo_station`):** Trần ống gió công nghiệp, 3 console nghiêng + cần gạt/bàn phím + 3 màn hình PPI Radar xanh lá phát sáng Bloom + bảng không phận; 6 giường tầng chăn màn gấp vuông + ba lô/giày + tủ súng có 8 khẩu súng trường; Trạm KTTV có bản đồ khí áp, trống khí áp kế quay & cửa sổ phản ứng trực tiếp với bão.
   - **5 Khoang Tàu Ngầm `SSN-189` (`submarine_interior`):** Sàn lưới thép đúc (`art_steel_grating.png`), vách thép xám hải quân + ống dẫn sơn màu + van xoay đỏ + đồng hồ áp suất phát sáng; **vách ngăn đúc bóng cô lập hoàn toàn ánh sáng Cherenkov `#1898ff` trong Khoang 5 (0 xuyên sáng sang Bếp Khoang 4)**; **4 cửa trượt kín nước đặt gọn vào hốc tường không Z-fighting** kèm **khóa an toàn chống kẹt người chơi** khi đứng trong ngưỡng `0.75m`.
3. **13 Nội Thất Dân Sinh & Dịch Vụ Công (`civilian_houses_interior.gd`, `public_services_interior.gd` + 9 texture `assets/textures/interiors/civilian/`):**
   - **Nhà Khách Thủ Đô & 6 Nhà Dân (`guest_house`, `civilian_house_1..6`):** Nền *gạch bông Việt Nam* (`vietnam_tile_hoa.png`) liền mạch khớp normal/roughness, quạt trần quay, salon gỗ, TV VTV1 sắc nét, bàn thờ gia tiên trang nghiêm (`"ĐỨC LƯU QUANG"`, bát hương đồng, lọ hoa, nến), mâm cơm cá kho tộ/canh chua hấp dẫn, góc học tập trẻ em có đèn bàn & sách vở, lịch tường Trường Sa & cửa sổ rèm biển.
   - **6 Công Trình Dịch Vụ Công (`medical_clinic`, `school`, `library_hall`, `mainland_terminal`, `town_cafe`, `seafood_house`):** Trạm Y Tế tủ thuốc ~96 chai lọ `MultiMesh` + cọc truyền dịch + màn hình ECG `72 BPM`; Trường Tiểu Học bảng xanh phấn trắng + ảnh Bác + 5 Điều Bác Hồ dạy + Bản đồ Việt Nam (Hoàng Sa & Trường Sa) + quả địa cầu quay + 6 bộ bàn ghế có sách vở; Nhà Văn Hóa kệ 180 cuốn sách `MultiMesh` + sân khấu nhung đỏ đèn `SpotLight3D` + micro/loa/đàn Guitar điêu khắc; Nhà Ga Cảng LED HQ-561 + cửa sổ cảng; Quán Nước phin cà phê/trà đá/kệ tạp hóa `MultiMesh` + menu; Trạm Hải Sản bàn inox bóng, khay đá chứa cá ngừ/mực điêu khắc `MultiMesh`, cân treo & lưới cá.

---

## 13. Nhật Ký Nâng Cấp V2.0 — PHASE 5 (Lifelike Characters, Natural 17-Bone Animations & True Living Island AI) · Release `v2.0.0` Ready

Đã hoàn tất đại tu toàn diện hệ thống nhân vật, diễn hoạt 17 xương và AI đời sống 61 quân dân, kiểm định trực tiếp bằng **11 ảnh cận cảnh `2.2m` GPU Vulkan Forward Mobile** (`0` lỗi/cảnh báo/ObjectDB leak, tổng dự án **`34.80 MB` `<< 150 MB`**):

1. **4 Biến Thể Mô Hình Nhân Vật 3D Skinning Đa Xương Mượt & 20 Texture Khuôn Mặt/Quân Phục PBR (`scripts/generate_character_assets.py`, `assets/models/Humanoid*.glb`, `assets/textures/characters/`):**
   - Sinh 4 bộ rig `.glb` 17 xương chuẩn **Multi-Bone Linear Blend Skinning** mượt tại vai, khuỷu, cổ tay, hông, gối, cổ chân & lưng (lòng bàn chân chạm chuẩn `Y = 0.000`, mặt điêu khắc mũi/má/cằm/tai thật + wrap-lighting da ấm chống tối cằm):
     1. **`male_adult` (`HumanoidRig.glb`, `145.8 KB`):** Vai cân đối, tóc cắt gọn quân đội/dân sự.
     2. **`female_adult` (`HumanoidFemale.glb`, `154.1 KB`):** Dáng mảnh mai, **tóc dài buộc đuôi ngựa / búi sau gáy**, vạt áo dài cách tân / blouse y tế không xuyên hông (dùng cho Y tá, NSƯT, các chị/cô Thị trấn, Khí tượng & Cảng).
     3. **`child` (`HumanoidChild.glb`, `156.0 KB`):** Tỷ lệ trẻ em tiểu học chuẩn (`1.24m`), tóc ngắn / tóc hai bím gắn nơ đỏ (`pigtails`), **ba lô cặp sách tiểu học 3D** nhiều màu, áo trắng **Khăn Quàng Đỏ**.
     4. **`monk_elder` (`HumanoidMonk.glb`, `126.6 KB`):** **Đầu trọc sạch không tóc**, mặc **áo tràng nâu vàng dáng dài** skinning mượt theo chân cho Trụ trì Chùa Trường Sa Lớn (`Thầy Thích Minh Tâm`).
   - Sinh **20 texture `512×512` nén VRAM `ETC2/ASTC`**: 8 khuôn mặt có mắt (lòng trắng + tròng nâu + điểm sáng catchlight), lông mày, mũi, miệng cười tươi theo **4 tông da Việt Nam tự nhiên** (`fair`, `medium`, `tanned`, `deep` + nữ/trẻ em/sư thầy), 10 mẫu quân phục & trang phục (`ceremonial_white`, `khaki`, `marine_camo`, `sailor_stripe`, `medical_blouse`, `school_student`, `monk_robe`, `ao_dai`, `civilian`, `trousers_fabric`) kèm bản đồ `fabric_cloth_normal.png` & `fabric_cloth_rough.png`.
   - Nâng cấp mũ kê-pi Hải quân (`peaked_cap` lưỡi trai đen bóng + dây quai vàng + sao vàng nền đỏ), mũ sắt rằn ri (`helmet`), nón lá Việt Nam có quai lụa (`fisherman_hat`).
2. **Đại Tu Diễn Hoạt 17/17 Xương, Sửa Lỗi Tư Thế & Đảo Trưởng TPP (`humanoid_rig_helper.gd`, `player_commander.gd`):**
   - Kích hoạt toàn bộ **17/17 xương** (bổ sung `Neck`, `HandL/R` chuyển động cổ tay, `FootL/R` gập/duỗi cổ chân khi bước) kèm chuyển pha mượt bằng **Quaternion SLERP**.
   - **Sửa sạch mọi tư thế lỗi:** Chào điều lệnh (`salute`) tính toán FK chính xác bàn tay chạm vành mũ phải & **tự động đeo súng trường chéo sau lưng**; đi/chạy/diễu hành khóa chặt tần số bước chân theo vận tốc thực (`moving_speed / stride_length`, **0% trượt chân**); `PlayerCommander` TPP tự xoay thân theo hướng di chuyển ngang/lùi (không đi giật lùi!) và có dáng nhảy/rơi (`jump`/`fall`); ngồi ghế (`sit_chair`, `drink_tea`, `type_radar`, `read_book`, `study_class`, `eat_meal`, `steer_wheel`) hạ hông chuẩn theo `thigh_len * 0.94` đặt phẳng cả hai bàn chân tại `Y = 0.00`; nằm ngủ (`sleep_lie`) khớp thẳng mặt nệm giường trên toàn bộ doanh trại & nhà dân.
   - **Đạo cụ & Nghề nghiệp chuẩn xác:** Đàn Guitar gắn vào xương **`Chest`** (ôm ngang ngực, tay trái bấm phím, chỉ cổ tay phải gảy nhịp!); bóng chuyền dùng **`SphereMesh`** chuẩn đồng bộ cú nhảy đập bóng trước khi bóng tới `0.38s`; bổ sung dáng riêng `cook_stir` (đứng bếp khuấy nồi), `sort_fish` (phân loại hải sản), `sort_mail` (đóng dấu thư bưu cục), `meditate_pray` (chắp tay niệm Phật trước Chùa — xóa lỗi ngồi ghế vô hình ngoài trời!), `patrol_talk` (cử chỉ tay tự nhiên), thở nhẹ liên tục trên ngực và **liếc đầu/cổ mượt theo `PlayerCommander` trong phạm vi `6m`**!
3. **AI Đời Sống Thật 61 NPC, Thủy Thủ Đoàn SSN-189, Tài Xế Jeep & Hộp Thoại Tương Tác (`island_npc.gd`, `living_island_ai.gd`, `commander_jeep.gd`, `exploration_hud.gd`, `main_world.gd`, `marine_barracks_interior.gd`, `civilian_houses_interior.gd`, `public_services_interior.gd`, `submarine_interior.gd`):**
   - **Xóa tàng hình giữa trời:** NPC khi chuyển vào `indoor` đi bộ thật qua NavMesh tới đúng cửa tòa nhà rồi mới bước vào, và xuất hiện ngay trước cửa khi đi ra ngoài; gắn thân va chạm `StaticBody3D` capsule nhẹ (tự tắt khi ẩn/ngủ) để Đảo Trưởng không đi xuyên người NPC; khóa NavMesh `Y >= 2.22m` không bao giờ rơi xuống biển; mở rộng Doanh trại HQĐB 147 đủ **12 giường tầng (`bunk_1..12`) + 6 chỗ ngồi ăn trưa (`seat_1..6`)** hết chồng lấn.
   - **Sống động từ giây `0` (`06:45`) & 5 Thủy thủ Tàu ngầm `SSN-189`:** Bố trí Tham mưu trưởng & Chủ nhiệm Hậu cần chào đón/kiểm tra ngay khu Nhà Đảo Trưởng – Quân Cảng lúc `06:45`, đồng thời bổ sung **5 Thủy thủ đoàn Tàu ngầm (`sub_1..5`, tổng 61 NPC)** túc trực trong cả 5 khoang `submarine_interior` (Ngư lôi, CIC Lái tàu, CIC Sonar, Bếp nấu ăn, Kỹ sư Lò hạt nhân PWR).
   - **Tài xế Xe Jeep UAZ-469 (`CommanderJeep`):** Thay hộp trắng cũ bằng nhân vật 17 xương `HumanoidRigHelper` đồng bộ trực tiếp theo `GameState.current_outfit`, ngồi tự nhiên cầm và xoay vô-lăng theo góc lái!
   - **Hội thoại xoay vòng & Hộp Thoại NPC Cuối Màn Hình:** Sửa `_trigger_random_paired_conversation()` xoay ngẫu nhiên khắp tất cả các cặp gần nhau, mở rộng mỗi NPC có 4–6 câu thoại tiếng Việt theo bối cảnh; nhấn `[E]` mở **Hộp Thoại NPC** chuẩn Safe-Area cuối màn hình (tự đẩy thanh Toast lên trên không che chữ!) gồm 2 nút nhanh **`💬 Thăm hỏi / Động viên (+Uy tín)`** và **`📋 Nghe báo cáo khu vực`**.
4. **Sẵn Sàng Phát Hành `v2.0.0`:** Toàn bộ 5 Phase của lộ trình V2.0 đã hoàn tất và xác minh sạch (`0` lỗi/cảnh báo/leak).

---

## 14. Nhật Ký Nâng Cấp V2.1 (Hotfix, Nén Draw Calls Metal 60 FPS & Release `v2.0.0`)

Đợt hoàn thiện tiền phát hành `v2.0.0` xử lý dứt điểm lỗi crash hội thoại NPC, nén Draw Calls ngoài trời giảm **> 90% (`1.927 → 127–202 DC`)** đạt 60 FPS bền vững trên iPhone Metal, tối ưu shader tiết kiệm pin iOS, và tinh chỉnh toàn bộ 10 chi tiết từ kiểm định thực tế:

1. **Vá Crash & Đồng Bộ Khóa Input UI (`island_npc.gd`, `main_world.gd`, `exploration_hud.gd`):**
   - Sửa crash `GameState.add_reputation(1.0)` (không tồn tại) thành `GameState.add_prestige(1.0)` tại `island_npc.gd:900` (đã xác minh live: `[V21_QA] respond_encourage OK! prestige=85.0->86.0 morale=80.0->82.0`).
   - Tự động đóng Hộp Thoại NPC (`close_npc_dialogue()`) khi mở Tablet Đảo Trưởng hoặc Modal nội thất, đồng thời đồng bộ `GameState.modal_open = is_npc_dialogue_open()` trong `close_modal()` để khóa input không bao giờ lệch trạng thái.
2. **Nén Draw Calls Ngoài Trời `1.927 → 127–202 DC` Cho iPhone Metal 60 FPS (`world_builder_utils.gd`, `island_street_life.gd`, `truong_sa_island.gd`, `fishing_lock_and_town.gd`, `marine_base_and_defense.gd`, `commander_residence.gd`, `naval_dockyard.gd`, `mainland_port.gd`, `open_ocean_world.gd`, `dk1_platform.gd`, `main.tscn`):**
   - Xây dựng `WorldBuilderUtils.batch_static_meshes(root_node, detail_vis_end)` gom toàn bộ `MeshInstance3D` tĩnh bằng bộ sinh & ghép mảng đỉnh thuần CPU (`BoxMesh`, `CylinderMesh`, `QuadMesh`, `SphereMesh` + `cpu_arrays` cho mái vát/mái đao cong/dây xích — **0 lệnh gọi `surface_get_arrays()` / `get_mesh_arrays()` đọc ngược GPU**, xóa triệt để lỗi treo khởi động >95 giây trên Vulkan Windows & nguy cơ timeout watchdog 20 giây khi mở app trên iOS Metal, khởi động sạch chỉ ~13–14 giây!), bảo toàn 100% collider & loại trừ sạch các pivot chuyển động (`no_batch`), đồng thời tắt bóng + chia ô culling `120m` (`visibility_range_end = 150–260m`) cho chi tiết kiến trúc nhỏ.
   - Chia lưới không gian `3×3` cho các cụm tiểu cảnh trải rộng trên `IslandStreetLife` và khóa `SunLight.directional_shadow_max_distance = 110.0m` đúng quy chuẩn `GEMINI.md`.
   - **Kết quả đo GPU thực tế (Vulkan Forward Mobile `1280×720`, VSync 60 Hz):**
     - **Quảng trường Trung tâm (`Plaza`):** **`171.0 DC`** (Max `171`, `328.6K` tris) — **`59.8 FPS`** (giảm **91.1%** từ `~1.927 DC`).
     - **Thị trấn & Cảng cá (`Town`):** **`200.7 DC`** (Max `202`, `363.5K` tris) — **`60.1 FPS`** (giảm **89.6%**).
     - **Cầu cảng Quân sự (`Pier`):** **`170.3 DC`** (Max `171`, `174.7K` tris) — **`59.6 FPS`** (giảm **91.2%**).
     - **Chùa Trường Sa Lớn (`Pagoda`):** **`127.0 DC`** (Max `127`, `329.1K` tris) — **`60.0 FPS`** (giảm **93.4%**).
3. **Tối Ưu GPU Sky/Ocean/Terrain & Chế Độ Biển Tiết Kiệm Pin iOS (`main.tscn`, `atmospheric_sky.gdshader`, `gerstner_ocean.gdshader`, `island_terrain.gdshader`, `radial_ocean.gd`, `GameState.gd`, `commander_tablet.gd`, `SaveManager.gd`):**
   - Đặt `Sky.process_mode = 2` (Incremental) và bỏ qua vòng lặp mây 3D trong `AT_CUBEMAP_PASS` của `atmospheric_sky.gdshader`.
   - `gerstner_ocean.gdshader`: chuyển `screen_tex` sang `filter_linear` (không mipmap), bảo vệ chia `0` / `NaN` bằng guard `w`, thêm `uniform float u_battery_saver` tắt khúc xạ đáy/caustics khi bật chế độ tiết kiệm pin.
   - `island_terrain.gdshader`: thêm branch-guard `if (w_* > 0.005)` bỏ qua texture sampling không dùng ở từng vùng sinh thái.
   - Bổ sung nút gạt **`🔋 Chế độ Biển Tiết Kiệm Pin iOS`** trong Tab `⚙️ Cài Đặt` của `CommanderTablet` và tự động lưu bền vững trong `SaveManager`.
4. **Hoàn Thiện 10 Chi Tiết Đồ Họa, Nội Thất, Nhân Vật & NavMesh Đơn Thành Phần:**
   - **Trạm Y Tế (`public_services_interior.gd`):** Bổ sung ghế khám bệnh bên cạnh Giường 1 (`bed_1` ngồi ghế không xuyên khung giường) và đặt `bed_2` nằm chuẩn trên mặt nệm `(4.55, 0.60, 1.35)` xoay `+PI/2`.
   - **Chiến sĩ Nhà Giàn DK1/15 (`open_ocean_world.gd`):** Sửa tham số thứ 5 `blend_alpha` trong `apply_pose()`, bổ sung `display_name`, `role_title`, `respond_encourage()`, `respond_area_report()` và tách sạch câu thoại trong `interact_with_commander()`.
   - **Ống Nghe Y Tế & Ba Lô Học Sinh (`humanoid_rig_helper.gd`, `generate_character_assets.py`, `HumanoidChild.glb`):** Thêm ống nghe y tế điêu khắc màu bạc-đen (`"stethoscope"`) đeo quanh cổ Bác sĩ/Y tá; tách ba lô cặp sách thành node gắn `ChestAttach` tự động ẩn khi ăn cơm (`eat_meal`) hoặc nằm ngủ (`sleep_lie`).
   - **Vị Trí Ngồi Phòng Làm Việc & Phòng Radar (`commander_office_interior.gd`, `radar_ops_room_interior.gd`):** Căn chỉnh `briefing_guest_1/2`, `chief_of_staff_stand` và cả 3 vị trí ngồi trực `radar_console_1..3` khớp tâm mặt ghế, chấm dứt xuyên tựa lưng.
   - **Khói Nhang Chùa Trường Sa (`truong_sa_island.gd`):** Thay cầu xám cứng bằng làn khói mềm `QuadMesh` billboard gradient mờ xuyên tâm (`blend_mix`).
   - **Hoa Bàng Vuông Ban Ngày (`flora_multimesh.gd`, `commander_residence.gd`):** Ẩn tuyệt đối (`visible = false`) toàn bộ hoa Bàng Vuông khi trời sáng `06:00–18:15` (xác minh live: `flora=false residence=false`).
   - **Vòng Đánh Dấu Cửa Nội Thất Gọn Gàng (`main_world.gd`):** Thay tấm bản vàng rải khắp đảo bằng vòng đồng mảnh tinh tế chỉ hiển thị khi Đảo Trưởng lại gần cửa `< 12m`.
   - **NavMesh 1 Thành Phần Liên Thông 100% (`truong_sa_navmesh.tres`, `main_world.gd`, `truong_sa_island.gd`):** Nối sân Chùa qua lối dốc Cổng Tam Quan phía Tây và lọc BFS loại bỏ sạch **37 hốc rỗng cô lập** trong lòng nhà/tấm pin mặt trời (`1.915` đỉnh, `2.718` đa giác, **`1` thành phần liên thông duy nhất**, `0` đỉnh nóc nhà).
   - **Nén Normal Map & Hoàn Thiện Phát Hành:** Bật `compress/normal_map=1` cho `fabric_cloth_normal.png`, nâng cấp banner `WelcomeTitleScreen` lên `v2.0.0 · 61 NPC 24h · Đồ Họa PBR & Đổ Bóng Mềm`, đặt `PlayerCommander` `Camera3D.near = 0.12`, và lưu bền vững `_last_urgent_supply_day` trong `SaveManager`.
5. **Sẵn Sàng Phát Hành `v2.0.0`:** Toàn bộ kiểm thử headless (`--import`, `--quit-after 5`), kiểm định GPU thực tế và ảnh chụp 7 khu vực/nội thất đạt **`0` lỗi, `0` cảnh báo, `0` ObjectDB leak**. Người dùng chỉ cần chạy `git push origin main` và gắn tag `v2.0.0` để GitHub Actions tự động biên dịch `.ipa` SideStore!
