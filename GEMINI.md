# GEMINI.md — Quy Tắc Hệ Thống & Hiệu Năng iOS Metal (Trường Sa: Chỉ Huy Trưởng)

> **Dự án:** Trường Sa: Chỉ Huy Trưởng (`C:\TruongSaCommander_Godot4`)  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`) — Renderer `mobile` (`Metal` trên iOS, `Vulkan` trên Windows)  
> **Physics:** `Jolt Physics`  
> **Mục tiêu:** 60 FPS ổn định trên iPhone (Metal Native, Landscape Safe-Area), biên dịch `.ipa` unsigned tự động qua GitHub Actions + SideStore.

---

## 1. Đường Dẫn Công Cụ & Quy Trình Xác Minh Bắt Buộc

- **Godot CLI cục bộ (Windows):**
  - Bản chính: `C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe`
  - Bản gốc dự phòng: `C:\Users\Administrator\Downloads\Godot_v4.7.2-stable_win64_console.exe`
- **Không sửa/xóa** bất kỳ file nào thuộc dự án web cũ `C:\SSN189BachDang`. Dự án web chỉ dùng để tham khảo thiết kế & sao chép tài sản ban đầu.
- **Lệnh kiểm tra bắt buộc sau mọi chỉnh sửa script/shader/scene:**
  ```powershell
  & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --import
  & "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\TruongSaCommander_Godot4" --quit-after 3
  ```
  Phải đạt **0 lỗi** GDScript, shader, tài nguyên và scene trước khi commit.

---

## 2. 6 Quy Tắc Bất Biến Hiệu Năng Metal iOS (60 FPS Guardrails)

1. **Đúng 1 `DirectionalLight3D` ngoài trời (`directional_shadow_max_distance <= 110m`):**
   - Tuyệt đối không đặt nhiều đèn thời gian thực hoặc `OmniLight3D` / `SpotLight3D` đổ bóng động ngoài trời. Mọi ánh sáng mặt trời/mặt trăng dùng duy nhất 1 `DirectionalLight3D` (`directional_shadow_max_distance = 110.0`) kết hợp `WorldEnvironment` (`ShaderMaterial` khí quyển + `ambient_light_sky_contribution`).
   - Tắt đổ bóng (`cast_shadow = SHADOW_CASTING_SETTING_OFF`) trên các tàu `.glb` poly cao (~80K–112K tris), 56 NPC, cầu vồng 3D và mặt biển để giữ pass shadow nhẹ trên GPU Apple A-series.
2. **Nội thất dùng `LightmapGI` nướng sẵn (Baked Lighting):**
   - Toàn bộ khoang tàu ngầm & công trình nội thất trên đảo phải ưu tiên ánh sáng nướng tĩnh (`LightmapGI`) và tách biệt không gian/visibility với cảnh ngoài trời để tránh tăng draw calls & overdraw.
3. **Gộp đối tượng lặp bằng `MultiMeshInstance3D`:**
   - Cây xanh (Bàng Vuông, Phong Ba, Phi Lao), cọc bích, khối Tetrapod chắn sóng, đèn đường băng, cỏ/đá ven bờ bắt buộc dùng `MultiMeshInstance3D` (1 draw call cho hàng trăm đối tượng).
4. **Điều hướng NPC bằng `NavigationRegion3D` (NavMesh) & LOD:**
   - Mọi NPC trên đảo dùng `NavigationServer3D` / `NavigationAgent3D` theo NavMesh nướng sẵn và giảm tần suất cập nhật theo khoảng cách (zero-allocation trong `_physics_process`).
5. **Tổng dung lượng file `.ipa` dưới 150 MB (`< 150MB`):**
   - Bật nén VRAM `ETC2/ASTC` (`rendering/textures/vram_compression/import_etc2_astc=true`), giữ texture hợp lý (`≤ 1024²` cho hero asset, `≤ 512²` cho prop), nén âm thanh `.ogg` nhẹ để đảm bảo tốc độ tải & cài đặt mượt qua SideStore/AltStore.
6. **UI Landscape chuẩn Safe-Area & Cảm Ứng Đa Điểm:**
   - Mọi HUD tương tác phải tôn trọng `DisplayServer.get_display_safe_area()` (tránh Dynamic Island / tai thỏ và thanh Home Indicator của iPhone).
   - Xử lý cảm ứng qua `InputEventScreenTouch` / `InputEventScreenDrag` theo từng `event.index` (tách biệt ngón tay Joystick trái và ngón tay xoay Camera phải), không để sự kiện chuột trùng lặp khi bật `emulate_touch_from_mouse=true`.

---

## 3. Quy Ước Kỹ Thuật & CI/CD

- **Khóa phiên bản Godot CI:** `4.7.2-stable` khớp tuyệt đối giữa máy Windows và runner `macos-latest` trên GitHub Actions.
- **iOS Unsigned Export:** Luôn giữ `application/export_project_only=true` và `application/app_store_team_id=""` trong `export_presets.cfg` để `xcodebuild` đóng gói `.ipa` unsigned sạch cho SideStore mà không cần tài khoản Apple Developer trả phí.
- **SideStore Source (`v1.0.0` Ready):** Mọi bản phát hành gắn tag `v*` (vd: `git tag v1.0.0 && git push origin main --tags`) hoặc chạy `workflow_dispatch` đều tự động đính kèm `TruongSaCommander-<ver>.ipa` lên GitHub Release và cập nhật `apps.json` (đúng `size` theo byte, `downloadURL`, `version`, `date`).
- **Âm Thanh & Lưu Game:** Sử dụng `AudioManager` tổng hợp PCM thuần GDScript (0 MB file âm thanh nặng, dừng sạch stream trong `_exit_tree()` để đạt `0` ObjectDB leak) và `SaveManager` tự lưu JSON (`user://truongsa_save.json`) khi ngủ, khi rời nội thất và khi iOS chuyển nền (`NOTIFICATION_APPLICATION_PAUSED`).
