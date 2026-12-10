# QA & ARCHITECT PLAYBOOK — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 / Metal iOS)

> Tài liệu chuyển giao "bộ não" Kiến trúc sư & Cổng kiểm định QA từ chuỗi phát hành `v8.7.0 → v13.0.0` sang phiên làm việc mới (chuẩn bị nghiệm thu **`v14.0.0`**). Mọi phiên mới đọc file này là có thể vận hành ngay cùng một tiêu chuẩn khắt khe, không dẫm lại bất kỳ bẫy kỹ thuật nào.

---

## 1. Vai Trò & Tiêu Chuẩn Nghiệm Thu (Lead Architect & Ruthless QA Gatekeeper)

- **Chế độ Đọc-Only tuyệt đối khi QA:** Trong quá trình kiểm toán, **KHÔNG sửa bất kỳ file nào trong `C:\TruongSaCommander_Godot4`**. Mọi script test tạm và ảnh chụp GPU lưu ngoài repo tại `<ArtifactDir>/scratch/` và `<ArtifactDir>/shots_*/`. Chỉ chạm git khi đã đạt 100% để commit/tag/push phát hành (hoặc tạo tài liệu được yêu cầu rõ).
- **Tuyệt đối không tin báo cáo miệng:** Dù agent code hay subagent QA báo "đã sửa / đã đạt", luôn **đối chiếu độc lập** lại mã nguồn, tọa độ thực tế trên NavMesh, log runtime và duyệt mắt trực tiếp ảnh chụp GPU trước khi chốt.
- **Không chấp nhận sửa chắp vá:** Mọi lỗi phải tìm đúng nguyên nhân gốc (root cause) và xử lý triệt để toàn dây chuyền (ví dụ: không chỉ vá 1 chỗ `"sleep_lie"` mà phải gom helper kiểm tra toàn bộ 12 guard + Photo Mode + bắt tay + lịch sống + rig FK).
- **Cổng phát hành (Release Gate — Thiếu 1 điều kiện là HOLD):**
  - `0 P0` (crash/treo/hỏng save), `0 P1` (xuyên tường, lệch NavMesh, hỏng rig/pose, sai vai trò/xưng hô, hỏng tương tác cốt lõi).
  - `EXIT = 0`, `0 ERROR`, `0 WARNING`, `0 SCRIPT ERROR`, `0 ObjectDB/Orphan leaks`.
  - Bắt buộc có **bằng chứng 3 tầng**: (1) Quét bất biến tĩnh toàn repo, (2) Chạy kịch bản runtime trên **Jolt Physics 60 Hz**, (3) Duyệt mắt trực tiếp ảnh render **Vulkan GPU thật** ở cả `1280×720` lẫn `667×375` + đo telemetry VRAM/Draw Call.
- **Quy trình vận hành chuẩn 4 bước cho mỗi bản Major (`vX.Y.Z`):**
  1. **Thiết kế (`/grill-me`):** Khảo sát mã nguồn read-only trước (chỉ hỏi quyết định kiến trúc mà code không tự trả lời được), hỏi **từng câu một** qua `ask_question` kèm phương án `(Recommended)` → chốt `MASTER_PLAN_vX.Y.Z_*.md` (`RequestFeedback: true`).
  2. **Chia Prompt thi công:** Khi user duyệt plan, xuất `PROMPTS_2_WAVES_vX.Y.Z.md` chia sóng song song chuẩn **Zero-File-Overlap** (chạy script Python xác nhận `DUPS = []`), khóa rõ **Shared Contracts** (class/method/tọa độ/tham số mặc định tương thích ngược).
  3. **Kiểm toán sâu (`/boost`):** Dùng `DeepInvestigator` + tự đối chiếu độc lập → xuất `QA_AUDIT_REPORT_vX.Y.Z.md` + `PROMPTS_HOTFIX_vX.Y.Z.md` (Zero-File-Overlap 1 sóng).
  4. **Nghiệm thu & Phát hành SideStore:** Re-verify 100% lỗi hotfix + ảnh GPU → commit/tag/push tường minh → đợi CI xanh → kiểm `apps.json` `MATCH_EXACT = True` → `git pull --ff-only origin main` → xuất `QA_VERIFY_vX.Y.Z.md`.

---

## 2. Quy Trình Kiểm Thử & Phát Hành Bắt Buộc

### 2.1 Môi trường & Quy tắc lệnh trên Host Windows
- **Repo duy nhất:** `C:\TruongSaCommander_Godot4` (**TUYỆT ĐỐI không chạm `C:\SSN189BachDang`**).
- **Godot 4.7.2 console:** `C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe` — **LUÔN truyền `--audio-driver Dummy`** để không lỗi/treo audio trên Windows host.
- **Blender 5.3:** `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`.
- **Windows PowerShell 5.1:** Dùng `;` và kiểm `$LASTEXITCODE` (KHÔNG dùng `&&` hay `||`); chạy Python đa dòng bằng `@' ... '@ | python -`.
- **GitHub API:** Host **không cài `gh` CLI** → luôn dùng Python `urllib.request` truy vấn `https://api.github.com/repos/Nguyen-Thong-Dev/TruongSaCommander-Godot/...`.

### 2.2 Pipeline Kiểm Thử 5 Tầng
1. **Tầng 1 — Quét bất biến tĩnh toàn repo (Python):**
   - `project.godot` (`config/version`) và `export_presets.cfg` (`application/version`, `application/short_version`) khớp phiên bản; còn nguyên `UNSIGNED01`; còn `docs/.gdignore`.
   - `MOUSE_FILTER_IGNORE` giữ nguyên trong `welcome_title_screen.gd` & `_bunk_sleep_fade_rect` (`exploration_hud.gd`).
   - `TAB_DEFS.size() == 7` trong `commander_tablet.gd`.
   - Toàn bộ `.gd`: `0` emoji Unicode (`\U0001F300-\U0001FAFF`, `\u2600-\u27BF`), `0` mũi tên non-ASCII (`\u2190-\u21FF`), `0` dấu chấm tròn `•` (`\u2022`), `0` chuỗi `"Trạm Y Tế"` trên đảo (chỉ cho phép ngoài khơi `"Trạm Y Tế Giàn Đại Hùng-TS"`), `0` code `VISIBILITY_RANGE_FADE_SELF`, `0` code `discard` trong `shaders/*.gdshader`, `0` `OmniLight3D`/`SpotLight3D`/`LightmapGI` mới ngoài trời trong `git diff`.
   - Toàn bộ `.import` texture game (trừ `assets/icons/`): `100%` có `compress/mode=2` (hiện `146/146`).
2. **Tầng 2 — Boot Headless & Leak Check:**
   ```powershell
   & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --path "C:\TruongSaCommander_Godot4" --headless --audio-driver Dummy --quit --verbose 2>&1
   ```
   Bắt buộc: **`EXIT=0`**, **`ERR=0`**, **`WARN=0`**, **`LEAK=0`** (không `Orphan`, không `ObjectDB instances leaked`, không `RID allocations`).
3. **Tầng 3 — Kịch bản Runtime Jolt 60 Hz (Headless `--script`):**
   - Quân số cố định `144` `IslandNPC` (`88` quân nhân + `56` dân), `0` vi phạm trần quân hàm.
   - Ma trận sức chứa **16 nội thất × 9 khung giờ** (`5.5, 7.5, 9.5, 11.8, 14.5, 16.8, 18.5, 20.5, 23.0`) trên **CẢ Ngày thường (Day 1 Thứ 2) LẪN Cuối tuần (Day 6 Thứ 7)**: bắt buộc `overloads=0`, `dup_slots=0`, `stacked_pos=0`, `night_eat=0`.
   - Kiểm tra tọa độ mới: `snap_point_to_navmesh` (`nav_d <= 0.5 m`), Jolt raycast mặt đất (`gy >= 2.2 m`), `NavigationServer3D.map_get_path()` thông đường, `_is_clear_of_roads()` sạch đường xe & hành lang Xe 115.
   - Kiểm tra Jolt raycast xuyên tường (`y + 1.35 m`, `mask = 1`) cho mọi cặp giao tiếp nội thất gần nhau (`<= 3.8 m`).
   - Soak 300 frame đo CPU (`avg_utility_slice < 0.25 ms`, `avg_brain_10hz < 0.75 ms`), Save/Load roundtrip + nạp tương thích ngược save cũ + kiểm tra New Game reset sạch.
4. **Tầng 4 — Chụp ảnh Vulkan GPU thật (`NVIDIA GRID V100DX-1Q`, Forward Mobile) & Telemetry:**
   - **2 độ phân giải bắt buộc:**
     - `1280×720`: cận cảnh 3D model, pose 25-xương, props, nội thất, tàu/máy bay, cắt cảnh bắt tay/họp.
     - **`667×375` (iPhone SE ngang):** kiểm tra HUD, hộp thoại `[E]`, 7 tab `CommanderTablet`, thanh hội nghị không bị cắt/rớt dòng.
   - **Kỹ thuật viết script chụp ảnh Vulkan ổn định (KHÔNG bị treo):**
     - Dùng `DisplayServer.window_set_size(Vector2i(1280, 720))` / `Vector2i(667, 375)`.
     - Gọi `mw.call("_on_title_new_game")`, ẩn `mw.get("_title_screen")`, set `GameState.title_screen_open = false`, `GameState.cinematic_playing = false`, kích hoạt `Player`.
     - Chụp bằng `await process_frame` (4–5 frame) rồi `root.get_texture().get_image().save_png(...)` — **KHÔNG dùng `await RenderingServer.frame_post_draw`** (rất dễ treo script!).
     - Khi dựng studio pose: tạm tắt `living_ai.set_process(false)` và xoay `yaw = PI` để nhân vật quay mặt về camera đặt phía `+Z`.
   - **Ngưỡng Telemetry Metal iOS:**
     - `VideoMem`: baseline `v13.0.0` = `397–401 MB`, trần mục tiêu **`< 420 MB`** (`TextureMem ≈ 173 MB`).
     - `Draw Calls`: trên đảo bình thường **`< 190–210 DC`** (`Prims < 500k`), `0` outdoor dynamic lights mới.
5. **Tầng 5 — Quy trình phát hành SideStore:**
   - `git add -A` → `git commit` → `git tag -a vX.Y.Z -m "..."` → **`git push origin main vX.Y.Z`** (**TUYỆT ĐỐI KHÔNG dùng `git push --tags`**!).
   - Đặt `schedule` timer `~330 s` (build iOS macOS runner mất ~5–6 phút) kiểm tra workflow `Build iOS Unsigned IPA & Update SideStore` đạt **`completed / success`**.
   - Đối chiếu `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json` khớp từng byte `version`, `size`, `downloadURL` với GitHub Release IPA (`MATCH_EXACT = True`).
   - Chạy **`git pull --ff-only origin main`** để kéo commit `chore(sidestore): update apps.json` về local sạch sẽ trước khi sang phiên bản tiếp theo.

---

## 3. Kiến Trúc Cốt Lõi & Bất Biến (Invariants Tuyệt Đối Không Phá Vỡ)

| Miền | Bất biến & Quy ước cốt lõi đang vận hành ổn định |
|---|---|
| **Engine & Scene** | Godot `4.7.2-stable`, `Forward Mobile / Metal iOS`, `Jolt Physics 60 Hz`, main scene `res://scenes/main.tscn`, node người chơi tên **`Player`** (KHÔNG phải `PlayerCommander`). Nhánh `main` sạch tại `de50bf6` (`v13.0.0` LIVE, `47.41 MB`). |
| **Metal iOS TBDR** | `0` outdoor dynamic lights mới, `0` `VISIBILITY_RANGE_FADE_SELF`, `0` `LightmapGI`, `0` ocean shader `discard` (giữ Early-Z/HSR), `0` heap alloc trong `_process()`, `100%` VRAM-compressed game textures, `docs/.gdignore`, `export_presets.cfg` còn `UNSIGNED01`. |
| **Khoang Tàu Khô (No Discard)** | Dùng `RadialOcean.set_hull_cutout(active, world_xz, fwd_xz, half_w, fwd_len, aft_len, depress_y)` (vertex depression trên shader biển, chuẩn `hq179_vessel.gd:6121`) để giữ khoang tầng dưới tàu chiến/CSB khô ráo 100% trong bão cấp 12 mà không dùng `discard`. |
| **Live Feed Trong Phòng Kín** | Chuẩn **Visual Layer 1/2 Isolation** (`InteriorManager._is_live_ops_room()`): thế giới ngoài ở Layer 1, nội thất/đèn/NPC ở Layer 2; dùng 1 `SubViewport 384×240`, `own_world_3d = false`, `msaa = DISABLED`, `positional_shadow_atlas_size = 0`, `UPDATE_ONCE @ 8 Hz` chỉ khi ở đúng khoang, null texture & disable ở `_exit_tree()` (đã chứng minh trên `hq_command_interior.gd` & `hq179_interior.gd`). |
| **Sơn Hiệu Tàu 1-DC** | Không dùng `Label3D` nổi tốn DC & cull sớm: dùng 1 atlas procedural `1024×1024` Lanczos → `512×512` mipmaps + `TRANSPARENCY_ALPHA_SCISSOR (0.42)` với font stencil tiếng Việt đậm (chuẩn `csb8002_model_builder.gd`). |
| **Nhân Sự & Đảo** | Quy hoạch mặt bằng đảo đóng băng (`v8.6.0+`); cố định **`144` `IslandNPC`** (`88` quân nhân 10 đơn vị + `56` dân); Thủ Trưởng **Đại Tá Quốc Thông** (`dai_ta`, 2 vạch 4 sao); lịch dương `Thứ 2, 04/05/2026`, ban ngày chậm gấp 2 (`clock_rate = 1/6`, `72m` ngày / `12m` đêm), Thứ 7/CN có lịch cuối tuần thật; `Save Schema v13` (tương thích ngược `v1..v13`). |
| **Utility AI 2.0** | `NPCBrainDirector` time-sliced `12 NPC/frame` (`0.139 ms`), tiếp tục chạy khi xem HQ CCTV 8 kênh (`InteriorManager.is_cctv_outdoor_view_active()`), `MAX_CLUSTERS = 10`, `_veh_buf = 8` (có Xe 115), ghế đá 2 chỗ `±0.42 m` (`0.840 m`), `NPCSocialMemory` 4-slot ký ức + lan truyền tin đồn tối đa 3 hop + top 60 cặp bạn thân (`< 12 KB` JSON). |
| **UI & Ngôn Ngữ** | Đúng **`7` tab top** (`TAB_DEFS`) trong `CommanderTablet`; `MOUSE_FILTER_IGNORE` giữ nguyên trên `WelcomeTitleScreen` & `_bunk_sleep_fade_rect`; `100%` đơn vị hệ mét (`km/h`, `m`, `km`); `0` emoji Unicode / mũi tên non-ASCII / `•` (`U+2022`) / `"Trạm Y Tế"` trên đảo. |

---

## 4. Danh Sách Bẫy Kỹ Thuật Đã Gặp, Cách Viết Prompt & Bàn Giao `v14.0.0`

### 4.1 Các Bẫy Kỹ Thuật Từng Xảy Ra (Phải Chủ Động Phòng Tránh)
- **Rig 25-xương & Pose (`humanoid_rig_helper.gd`):**
  - Tên xương trong `Skeleton3D` **không có dấu gạch dưới** (`HandR`, `FootL`, `Chest`, KHÔNG phải `Hand_R`); `apply_pose()` nhận **11 tham số**.
  - Khi nhân vật nằm ngửa (`hips_e.x = PI * 0.5`), góc gập `fore_*_e.x` lớn (`~0.9 rad`) làm 2 cẳng tay **chĩa thẳng đứng lên trời** — phải giữ thấp (`~0.20..0.24`).
  - Mọi pose nằm giường mới (`bed_rest`) phải đưa vào helper `_is_bed_lying_pose()` ở đủ toàn bộ guard của `island_npc.gd` + `_resolve_indoor_slot_activity_and_prop()` + Photo Mode + `FamilyLifeDirector._is_npc_lying_in_bed()` (nhưng KHÔNG đưa vào `_is_eyes_closed_pose()` nếu nhân vật đang mở mắt).
  - Pose di chuyển chào (`walk_nod_greet`) phải khóa `amp = 0.0` khi `move_ratio < 0.08` (chống moonwalk) và chặn giơ tay vẫy khi đang cầm `rifle`/`broom`/`watering_can`/`fishing_rod`/`guitar`/`camera_dslr`.
  - Khi thêm prop cầm tay (`camera_dslr`), phải nhớ ẩn phụ kiện gắn sẵn tương ứng trên ngực (nếu có); và kiểm tra **Reachability** trong `living_island_ai.gd` để pose mới không biến thành dead-code!
- **Nội Thất, NavMesh, Collider & Kíp Tàu:**
  - **Chat xuyên tường:** Khoảng cách `<= 3.8 m` giữa 2 phòng liền kề (như HQ F2 P.203 ↔ P.204 cách `2.65 m`) sẽ khiến NPC nói chuyện xuyên tường nếu thiếu Jolt raycast `y+1.35 m, mask=1`.
  - **Sức chứa nội thất:** `marine_barracks` chỉ có `12` giường (không phải 16) — không dồn overflow vào đó; luôn test ma trận sức chứa cả Thứ 2 lẫn Thứ 7.
  - **NavMesh đứt đoạn & hành lang xe:** Cầu nối bến HQ-179 bị đứt NavMesh đoạn `X = 384..404` (phải test `NavigationServer3D.map_get_path()`, không chỉ `snap_point_to_navmesh()`); hành lang Xe 115 `Z = -256.8` (`X ∈ [-130..150]`) phải khóa trong `_is_clear_of_roads()`; sửa tọa độ ngoài trời phải sửa cả lịch ngày thường lẫn cuối tuần.
  - **Kíp tàu biến mất khi ra khơi:** `island_npc.gd:2471` ẩn mọi NPC đang `CREW_BOARDED_ON_DUTY` — phải có ngoại lệ tường minh khi người chơi bước vào đúng nội thất/boong của tàu đó (Kilo 636, CSB-8005...).
  - **Đi bộ trên tàu biển:** Tuyệt đối không dùng `if/else` clamp tọa độ thô như `OPV1800` cũ (gây giật teleport 2.5m khỏi 2 cánh quan sát); dùng hệ `walk_zones` + `stairs` + `walk_blockers` wall-slide như `CSB-8002` và collider thân tàu kín nước bên dưới `Y = 4.15 m`.
- **Thoại, Sự Kiện, Save/Load & UI `667×375`:**
  - Không bao giờ nhận diện vai trò bằng tiền tố tên chung chung (`begins_with("Thầy ")` từng khiến thầy giáo nam `sch_teacher_2` tụng `"A Di Đà Phật"`!) — luôn phân loại bằng `body_type` / `faction_group` / `is_child`.
  - Trẻ em 7 tuổi không được xưng `"tôi"` với Đại tá; cụm thoại cuối tuần T7/CN phải gắn `weekday_only` cho các kịch bản đi học; tách lời thoại `fam_wife` khỏi `fam_son`/`fam_daughter`.
  - `import_save_dict()` khi emit signal phải kèm cờ `from_save_load: true` để không bắn ký ức/rapport giả; `conclude_meeting()` phải lưu `last_concluded_short_title` **trước** khi xóa `_active_type = ""`.
  - Biến `static` (như `IslandPetDog._shared_following`) bắt buộc reset trong `_cleanup_v604_active_systems(true)` khi New Game.
  - Trên `667×375`, nhãn nút thoại `[E]` quá ~22 ký tự sẽ rớt dòng xấu (ví dụ `"Thăm hỏi / Động viên (+Uy tín)"` → phải rút còn `"Động viên (+Uy tín)"`).
  - Khi test cutsene `FamilyLifeDirector.play_handshake_scene()`, phải ẩn `WelcomeTitleScreen` và bật `Player.visible = true` + `set_player_active(true)` nếu không guard sẽ trả `false`.

### 4.2 Cách Lên Kiến Trúc & Viết Prompt Chuẩn Zero-File-Overlap
1. **Khảo sát trước, hỏi sau:** Dùng 3 subagent `research` song song quét tọa độ, đường dẫn, tên hàm thật rồi mới hỏi `/grill-me` (1 câu/lần).
2. **Phân mảnh file độc quyền tuyệt đối:** Mỗi file chỉ thuộc **duy nhất 1 Agent** xuyên suốt cả Wave 1 và Wave 2; chạy script Python kiểm tra `DUPS = []` trước khi giao.
3. **Khóa Shared Contracts ở đầu bộ Prompt:** Ghi rõ tên file mới, `class_name`, chữ ký hàm (thêm tham số mới luôn có giá trị mặc định để Wave 1 compile sạch trước khi Wave 2 chạy), hằng số tọa độ/tên prop dùng chung, và bắt buộc mỗi Agent chạy Godot headless `--quit --verbose` đạt `EXIT=0` cuối prompt.

### 4.3 Hiện Trạng Bàn Giao Bản Cập Nhật `v14.0.0` (Sẵn Sàng Thi Công & Chờ QA Phiên Mới)
- **Nền tảng Git:** `v13.0.0` đã LIVE trên SideStore (`Run #48494404436`, `47.41 MB`, `MATCH_EXACT=True`), nhánh `main` local sạch ở **`de50bf6`**.
- **Tài liệu đã được người dùng duyệt & xuất đủ:**
  - Kiến trúc tổng thể: `C:\Users\Administrator\.gemini\antigravity\brain\04d447a8-be50-46f2-b7d8-c02972cd458b\MASTER_PLAN_v14.0.0_REAL_CREW_MEETINGS_OPV1800_OILFLEET_KILO636.md`
  - Bộ Prompt 2 sóng — **8 Agent song song (58 file độc quyền, `DUPS = 0`)**: `C:\Users\Administrator\.gemini\antigravity\brain\04d447a8-be50-46f2-b7d8-c02972cd458b\PROMPTS_2_WAVES_v14.0.0.md`
- **6 Trụ cột trọng tâm phiên mới cần kiểm toán gắt khi các agent hoàn tất `v14.0.0`:**
  1. **Kíp NPC 25-xương thật (`VehicleCrewVisualMount`):** Không còn dummy box trên 8 phương tiện bay, Xe 115 (`med_medic` + `med_nurse_2`, giữ nguyên `144` NPC), lính đu dây SAR & nạn nhân biển (cùng `victim_appearance_seed` từ Biển → Cáp → Cáng → Giường 1); trống buồng lái khi phi công/kíp xe nghỉ trên đảo.
  2. **Hội nghị 3D Sở Chỉ Huy Tầng 2:** Ngồi thật Ghế Chủ Tọa từ mọi phía, Camera 3D xoay mượt tới sĩ quan phát biểu/phản biện, kho **24 chuyên đề** xoay vòng chống lặp (Save `v14`), thanh hội nghị đáy màn hình chuẩn `667×375`, Màn chiếu lớn cập nhật theo phiên.
  3. **Đại tu `CSB-8005 OPV 1800`:** Atlas 1-DC chuẩn `CSB-8002` (`"CẢNH SÁT BIỂN VIỆT NAM"`, 2 sọc nghiêng mũi `16.4°`, huy hiệu CSB, cờ ống khói, `0 Label3D`), collider kín chống xuyên thân & đi bộ chuẩn 2 cánh quan sát (0 teleport), nội thất liền mạch 5 phòng khô ráo (`RadialOcean.set_hull_cutout`), **5 `IslandNPC` thật** (gồm nữ Quân y Nguyễn Ngọc Ánh) làm việc & trò chuyện `[E]` trên tàu.
  4. **Ngoại thất Hạm đội Dầu khí (0 nội thất, LOD ẩn khi ở đảo):** Đại tu `FSO Trường Sa-01` & `PSV Trường Sa-09` (thân cong, chữ 1-DC, cầu thang/cẩu lattice/xuồng davit, `PSVHullCollider` → `AnimatableBody3D`) + thêm Tàu xuất dầu `PVTrans Trường Sa` tự hành cập đuôi FSO khi xuất dầu + Tàu kéo neo `AHTS PVS Trường Sa-05` tuần tra/phun nước FiFi-1.
  5. **Dời Tàu Ngầm Kilo 636 `HQ-182`:** Xóa hẳn Kilo tĩnh `HQ-183`; dời `HQ-182` + cầu thang + cửa nội thất + Autopilot + Intro Shot `8A` + Fast Travel sang **Finger Pier 2 West `(133.5, 0.0, 58.0, yaw = PI)`** hướng thẳng Nam ra biển; thu gọn push-out Finger Pier 2; auto-migrate Save cũ `v1..v13`.
  6. **Nội thất Kilo 636 Thân Trụ Cong & Cam Mũi LIVE:** 5 khoang sườn trụ cong giữ nguyên `BULKHEAD_Z = [+15.5, +4.5, -5.5, -15.5]`; Khoang 2 đặt **2 ghế lái hướng thẳng mũi tàu `+Z`**, phía trên là **Màn hình Camera Mũi Tàu LIVE (`SubViewport 384×240 @ 8 Hz`, Visual Layer 1/2, `[E]` đổi 3 góc Mũi / Tiềm Vọng / Đuôi)**; giữ đủ **6 `sub_crew` thật** làm việc sống động cả khi tàu đang lặn ngoài biển.
