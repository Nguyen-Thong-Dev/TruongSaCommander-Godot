# PROJECT_CONTEXT.md — Trường Sa: Chỉ Huy Trưởng (Godot 4.7.2 Native)

> **Đường dẫn dự án:** `C:\TruongSaCommander_Godot4`  
> **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)  
> **Repository:** `https://github.com/Nguyen-Thong-Dev/TruongSaCommander-Godot.git`  
> **SideStore Source URL:** `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json`  
> **Trạng thái hiện tại:** **Wave 0 — Bootstrap, Cảnh Chơi Thử 3D & Đường Ống iOS CI/SideStore**

---

## 1. Tầm Nhìn & Kiến Trúc Tổng Thể

**Trường Sa: Chỉ Huy Trưởng** là bản chuyển thể & nâng cấp **Native 3D (Godot 4.7.2 + Apple Metal + Jolt Physics)** từ nguyên mẫu web `C:\SSN189BachDang`, hướng tới trải nghiệm **60 FPS ổn định trên iPhone**, điều khiển cảm ứng đa điểm mượt mà, và phân phối tự động qua **GitHub Actions → GitHub Releases → SideStore (`apps.json`)**.

### Cấu hình cốt lõi (`project.godot`)
- **Features:** `4.7`, `Mobile`
- **Renderer:** `mobile` (`rendering/rendering_device/driver.ios="metal"`)
- **Physics 3D:** `Jolt Physics`
- **Display:** `1280×720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, `window/handheld/orientation=4` (Sensor Landscape)
- **VRAM & AA:** `ETC2/ASTC` enabled, `MSAA 3D = 2x`
- **Dev Input:** `emulate_touch_from_mouse=true` cho test cảm ứng ngay trên PC

---

## 2. Cấu Trúc Thư Mục Dự Án

```text
C:\TruongSaCommander_Godot4\
├── project.godot                     # Cấu hình Godot 4.7.2 Metal iOS & Jolt Physics
├── export_presets.cfg                # Preset 0: iOS (unsigned .xcodeproj), Preset 1: Windows Desktop
├── apps.json                         # SideStore / AltStore Source feed (tự động cập nhật từ CI)
├── GEMINI.md                         # 6 quy tắc hiệu năng Metal iOS & quy trình xác minh
├── PROJECT_CONTEXT.md                # Tài liệu bối cảnh & kiến trúc (file này)
├── .gitignore                        # Bỏ qua .godot/, build/, *.ipa, *.tmp
├── .github/workflows/
│   └── build-ios-ipa.yml             # CI macOS tự build .ipa unsigned + Release + cập nhật apps.json
├── autoload/                         # Autoload singletons cho các Wave tiếp theo
├── shaders/
│   └── gerstner_ocean.gdshader       # Shader sóng biển Gerstner 4 lớp + Fresnel + bọt sóng
├── scenes/
│   ├── main.tscn                     # Cảnh chơi thử Wave 0 (Đảo + Biển + Cầu cảng + TauNgam + Player + HUD)
│   ├── world/
│   │   └── main_world.gd             # Khởi tạo Đảo Trường Sa, Cầu cảng, Tàu ngầm & đồng bộ sóng
│   ├── interiors/                    # Nội thất khoang tàu & công trình đảo (Wave sau, dùng LightmapGI)
│   ├── vehicles/                     # Điều khiển Tàu ngầm, Xuồng CQ, Khu trục (Wave sau)
│   ├── characters/
│   │   ├── player.tscn               # Nhân vật CharacterBody3D (FPP/TPP)
│   │   └── player_controller.gd      # Di chuyển Joystick + xoay Camera + chuyển FPP/TPP + WASD PC
│   └── ui/
│       ├── touch_hud.tscn            # HUD cảm ứng đa điểm + hiển thị FPS / Driver Metal
│       └── touch_hud.gd              # Safe-Area iPhone + Virtual Joystick trái + Touch Look phải
├── scripts/
│   └── update_apps_json.py           # Script Python của CI cập nhật apps.json chính xác từng byte
└── assets/
    ├── models/                       # TauNgam.glb, TauKhuTruc.glb, TauCa.glb
    ├── icons/                        # icon-512.png, icon-192.png, apple-touch-icon.png, icon-1024.png
    ├── textures/
    └── audio/
```

---

## 3. Tọa Độ Thế Giới Wave 0 (Khớp Hệ Quy Chiếu Trường Sa)

Hệ trục Godot 3D (`+X` Đông, `-X` Tây, `-Z` Bắc, `+Z` Nam, `Y = 0` mực nước biển):
- **Mặt biển:** `Y = 0.0`, lưới động dùng `res://shaders/gerstner_ocean.gdshader`.
- **Cầu cảng bê tông phía Nam:** `X ∈ [18, 124]`, `Z ∈ [-14, 4]`, mặt sàn `Y = 2.85m`.
- **Khối nền Đảo Trường Sa Lớn (Wave 0 prototype):** Tâm `(0, 0, -140)`, mặt đảo `Y = 2.40m`, nối liền cầu cảng qua đường dẫn bộ.
- **Tàu ngầm SSN-189 Bạch Đằng (`TauNgam.glb`):** Neo mạn cầu cảng tại `(68, 0, 18)`, chuẩn hóa chiều dài `82m`, lắc nhẹ theo sóng biển *(3 bản sao `.glb` trong `assets/models/` đã được giải nén Draco giữ nguyên texture WebP bằng Blender để tương thích hoàn toàn bộ nạp glTF native của Godot 4.7.2; dự án web cũ `C:\SSN189BachDang` giữ nguyên 100%)*.
- **Điểm xuất phát nhân vật (Chỉ Huy Trưởng):** Trên cầu cảng tại `(44, 3.05, -7)` nhìn góc 3/4 ra toàn cảnh tàu ngầm SSN-189 và đại dương phía Nam.

---

## 4. Đường Ống CI/CD iOS Unsigned & SideStore

1. Đẩy mã nguồn lên nhánh `main` (hoặc gắn tag `v0.1.0` / chạy thủ công `workflow_dispatch` trong tab **Actions**).
2. Job `build-ios-ipa` trên `macos-latest` tải & cache Godot `4.7.2-stable` + Export Templates `4.7.2.stable`.
3. Chạy `godot --headless --import` và `godot --headless --export-release "iOS" build/ios/TruongSaCommander.xcodeproj`.
4. Biên dịch unsigned bằng `xcodebuild` (`CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO`), đóng gói `Payload/TruongSaCommander.app` thành `TruongSaCommander-<version>.ipa`.
5. Đăng tải lên **GitHub Release** và tự động chạy `scripts/update_apps_json.py` cập nhật `apps.json` (kích thước byte thật, `downloadURL`, `version`, `date`) rồi commit lên `main`.
6. Trên iPhone: thêm nguồn `https://raw.githubusercontent.com/Nguyen-Thong-Dev/TruongSaCommander-Godot/main/apps.json` vào **SideStore** để cài và cập nhật 1 chạm.
