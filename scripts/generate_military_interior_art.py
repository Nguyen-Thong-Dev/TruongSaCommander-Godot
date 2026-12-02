#!/usr/bin/env python3
"""
V2.0 Phase 4 — High-Resolution Military & Submarine Interior Artwork Generator
Generates 7 crisp PNG textures into assets/textures/interiors/military/:
  1. art_truong_sa_sunrise.png   (1024x512) — Painterly Truong Sa Lon sunrise & lighthouse painting
  2. art_tactical_east_sea_map.png (1024x512) — Strategic East Sea / Hoang Sa & Truong Sa chart
  3. art_party_flag.png          (512x340)  — Ceremonial Communist Party of Vietnam flag
  4. art_airspace_status.png     (1024x512) — Illuminated dark-emerald Radar Airspace Status Board
  5. art_meteo_chart.png         (1024x512) — East Sea synoptic isobar & typhoon weather map
  6. art_rug_pattern.png         (512x512)  — Woven cream-navy-gold bordered living-room rug
  7. art_steel_grating.png       (512x512)  — Seamless submarine diamond-plate / perforated grating
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = r"C:\TruongSaCommander_Godot4\assets\textures\interiors\military"
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"
FONT_REG = r"C:\Windows\Fonts\arial.ttf"
FONT_SERIF = r"C:\Windows\Fonts\timesbd.ttf"


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def load_font(path: str, size: int) -> ImageFont.FreeTypeFont:
    if os.path.exists(path):
        return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple,
    shadow: tuple | None = None,
    shadow_offset: int = 2,
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    tx = cx - tw * 0.5 - bbox[0]
    ty = cy - th * 0.5 - bbox[1]
    if shadow is not None:
        draw.text((tx + shadow_offset, ty + shadow_offset), text, font=font, fill=shadow)
    draw.text((tx, ty), text, font=font, fill=fill)


def star_pts(cx: float, cy: float, r_outer: float) -> list[tuple[float, float]]:
    r_inner = r_outer * math.sin(math.radians(18.0)) / math.sin(math.radians(126.0))
    pts = []
    for i in range(10):
        ang = math.radians(-90.0 + i * 36.0)
        r = r_outer if (i % 2 == 0) else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def draw_compass_rose(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, primary: tuple, accent: tuple) -> None:
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=primary, width=2)
    draw.ellipse((cx - r * 0.78, cy - r * 0.78, cx + r * 0.78, cy + r * 0.78), outline=primary, width=1)
    for i in range(8):
        ang = math.radians(i * 45.0 - 90.0)
        ln = r * (0.95 if i % 2 == 0 else 0.62)
        side = r * (0.16 if i % 2 == 0 else 0.11)
        px = cx + math.cos(ang) * ln
        py = cy + math.sin(ang) * ln
        nx = -math.sin(ang) * side
        ny = math.cos(ang) * side
        col = accent if i == 0 else primary
        draw.polygon([(cx, cy), (cx + nx, cy + ny), (px, py)], fill=col)
        draw.polygon([(cx, cy), (cx - nx, cy - ny), (px, py)], fill=(int(col[0] * 0.65), int(col[1] * 0.65), int(col[2] * 0.65)))
    f_dir = load_font(FONT_BOLD, max(12, int(r * 0.34)))
    draw_centered_text(draw, cx, cy - r - 12, "B", f_dir, accent)
    draw_centered_text(draw, cx, cy + r + 11, "N", f_dir, primary)
    draw_centered_text(draw, cx + r + 12, cy, "Đ", f_dir, primary)
    draw_centered_text(draw, cx - r - 12, cy, "T", f_dir, primary)


# ---------------------------------------------------------------------------
# 1. art_truong_sa_sunrise.png (1024x512)
# ---------------------------------------------------------------------------
def gen_truong_sa_sunrise() -> None:
    w, h = 1024, 512
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    horizon = 0.56

    img_arr = np.zeros((h, w, 3), dtype=np.float32)

    # Sky: deep twilight sapphire zenith -> apricot coral -> luminous golden horizon
    sky_t = np.clip(y / horizon, 0.0, 1.0)
    c_zen = np.array([28.0, 74.0, 138.0], dtype=np.float32)
    c_mid = np.array([228.0, 118.0, 78.0], dtype=np.float32)
    c_hor = np.array([255.0, 214.0, 128.0], dtype=np.float32)
    t1 = np.clip(sky_t / 0.65, 0.0, 1.0)[..., None]
    t2 = np.clip((sky_t - 0.50) / 0.50, 0.0, 1.0)[..., None]
    sky = c_zen * (1.0 - t1) + c_mid * t1
    sky = sky * (1.0 - t2) + c_hor * t2

    # Warm rising sun orb & atmospheric halo at (0.64, 0.44)
    sx, sy = 0.64, 0.43
    dx = (x - sx) * (w / float(h))
    dy = y - sy
    dist = np.sqrt(dx * dx + dy * dy)
    halo = np.exp(-dist * 3.6)[..., None] * np.array([255.0, 210.0, 120.0]) * 0.65
    sun_disc = np.clip((0.095 - dist) / 0.015, 0.0, 1.0)[..., None] * np.array([255.0, 248.0, 210.0])
    sky = np.clip(sky + halo + sun_disc, 0.0, 255.0)

    # Soft painterly sunlit clouds
    cloud_wave = (
        np.sin(x * 11.0 + y * 6.0) * 0.45
        + np.cos(x * 23.0 - y * 14.0) * 0.35
        + np.sin(x * 37.0 + y * 25.0) * 0.20
    )
    cloud_band = np.exp(-((y - 0.25) / 0.14) ** 2) * np.clip((cloud_wave + 0.15) * 1.1, 0.0, 1.0)
    cloud_col = np.array([255.0, 206.0, 152.0], dtype=np.float32)
    sky = sky * (1.0 - cloud_band[..., None] * 0.48) + cloud_col * (cloud_band[..., None] * 0.48)

    # Ocean below horizon: warm coral horizon bounce -> emerald-turquoise -> deep cobalt
    sea_t = np.clip((y - horizon) / (1.0 - horizon), 0.0, 1.0)
    s_far = np.array([220.0, 148.0, 108.0], dtype=np.float32)
    s_mid = np.array([18.0, 114.0, 134.0], dtype=np.float32)
    s_near = np.array([10.0, 62.0, 96.0], dtype=np.float32)
    st1 = np.clip(sea_t * 3.2, 0.0, 1.0)[..., None]
    st2 = np.clip((sea_t - 0.25) / 0.75, 0.0, 1.0)[..., None]
    sea = s_far * (1.0 - st1) + s_mid * st1
    sea = sea * (1.0 - st2) + s_near * st2

    # Painterly ocean waves + glittering golden sunrise reflection path
    rip = 0.5 + 0.5 * np.sin(x * 58.0 + np.sin(y * 90.0) * 1.8) * np.cos(y * 120.0 + x * 14.0)
    sea = sea + rip[..., None] * np.array([14.0, 28.0, 32.0], dtype=np.float32) * (0.4 + 0.6 * sea_t[..., None])
    glint_w = 0.045 + 0.15 * sea_t
    glint = np.exp(-((x - sx) / glint_w) ** 2) * (0.45 + 0.55 * rip)
    sea = np.clip(sea + glint[..., None] * np.array([255.0, 212.0, 118.0], dtype=np.float32) * 0.92, 0.0, 255.0)

    mask_sea = (y >= horizon)[..., None]
    img_arr = np.where(mask_sea, sea, sky)

    # Smooth warm painterly oil-canvas glow (no high-frequency grid moire!)
    brush = 1.0 + 0.014 * np.sin(y * 78.0 + np.sin(x * 16.0) * 1.4)
    img_arr = np.clip(img_arr * brush[..., None], 0.0, 255.0).astype(np.uint8)

    img = Image.fromarray(img_arr, mode="RGB")
    draw = ImageDraw.Draw(img, "RGBA")

    # Distant coral reef turquoise shoal & Trường Sa Lớn island silhouette (left-center)
    hy = int(h * horizon)
    draw.ellipse((60, hy - 6, 610, hy + 46), fill=(36, 178, 172, 115))
    # Coral sand beach + lush green island body
    island_poly = [
        (85, hy + 14), (150, hy - 14), (245, hy - 26), (370, hy - 28),
        (480, hy - 18), (555, hy + 10), (490, hy + 24), (170, hy + 24),
    ]
    draw.polygon(island_poly, fill=(232, 212, 166, 255))
    foliage_poly = [
        (115, hy + 4), (165, hy - 24), (235, hy - 34), (340, hy - 36),
        (445, hy - 26), (520, hy + 2), (460, hy + 10), (165, hy + 10),
    ]
    draw.polygon(foliage_poly, fill=(32, 92, 54, 255))

    # Painterly Bàng Vuông & Coconut Palm clusters
    for tx, ty, rad in [(155, hy - 26, 20), (195, hy - 32, 24), (252, hy - 34, 22), (435, hy - 28, 22), (478, hy - 20, 18)]:
        draw.ellipse((tx - rad, ty - rad * 0.72, tx + rad, ty + rad * 0.72), fill=(26, 84, 48, 255))
        draw.ellipse((tx - rad * 0.6, ty - rad * 0.6, tx + rad * 0.8, ty + rad * 0.3), fill=(54, 128, 66, 210))

    # Red-tiled coastal villas & Pagoda roof
    draw.rectangle((266, hy - 24, 314, hy - 4), fill=(238, 224, 198, 255))
    draw.polygon([(258, hy - 24), (290, hy - 42), (322, hy - 24)], fill=(184, 54, 38, 255))
    draw.rectangle((400, hy - 20, 444, hy - 4), fill=(242, 232, 210, 255))
    draw.polygon([(392, hy - 20), (422, hy - 35), (452, hy - 20)], fill=(176, 48, 34, 255))

    # Iconic Trường Sa Lighthouse (tall white tower + red bands + glowing golden lantern)
    lx = 356
    draw.polygon([(lx - 14, hy - 4), (lx - 9, hy - 118), (lx + 9, hy - 118), (lx + 14, hy - 4)], fill=(246, 242, 234, 255))
    draw.rectangle((lx - 11, hy - 82, lx + 11, hy - 64), fill=(198, 42, 36, 255))
    draw.rectangle((lx - 12, hy - 44, lx + 12, hy - 28), fill=(198, 42, 36, 255))
    draw.rectangle((lx - 13, hy - 124, lx + 13, hy - 116), fill=(182, 40, 34, 255))
    draw.rectangle((lx - 8, hy - 138, lx + 8, hy - 124), fill=(255, 246, 178, 255))
    draw.polygon([(lx - 10, hy - 138), (lx, hy - 152), (lx + 10, hy - 138)], fill=(194, 42, 36, 255))
    # Soft lighthouse light beams
    draw.polygon([(lx + 8, hy - 134), (lx + 190, hy - 168), (lx + 190, hy - 112), (lx + 8, hy - 126)], fill=(255, 244, 175, 58))
    draw.polygon([(lx - 8, hy - 134), (lx - 170, hy - 158), (lx - 170, hy - 114), (lx - 8, hy - 126)], fill=(255, 244, 175, 42))

    # Sovereignty Monument + Waving Vietnam Flag on left plaza
    fx = 224
    draw.rectangle((fx - 8, hy - 26, fx + 8, hy - 4), fill=(236, 232, 222, 255))
    draw.line((fx, hy - 26, fx, hy - 86), fill=(230, 210, 140, 255), width=3)
    draw.polygon([(fx, hy - 86), (fx + 36, hy - 82), (fx + 34, hy - 60), (fx, hy - 64)], fill=(216, 32, 28, 255))
    draw.polygon(star_pts(fx + 17, hy - 73, 7.5), fill=(255, 224, 34, 255))

    # Silhouette of SSN-189 Submarine patrolling proudly on the sunlit right foreground sea
    sub_y = hy + 72
    draw.polygon([(660, sub_y + 6), (705, sub_y - 6), (868, sub_y - 6), (904, sub_y + 4), (870, sub_y + 12), (690, sub_y + 12)], fill=(24, 38, 52, 245))
    draw.polygon([(762, sub_y - 6), (770, sub_y - 30), (802, sub_y - 30), (808, sub_y - 6)], fill=(24, 38, 52, 245))
    draw.line((782, sub_y - 30, 782, sub_y - 44), fill=(30, 46, 62, 255), width=2)
    draw.line((650, sub_y + 12, 922, sub_y + 12), fill=(240, 246, 248, 170), width=3)

    # Soaring white seagulls
    for gx, gy, gs in [(510, 128, 11), (546, 108, 9), (585, 134, 8), (812, 116, 10), (848, 138, 7)]:
        draw.arc((gx - gs * 2, gy - gs, gx, gy + gs), 205, 345, fill=(255, 248, 236, 230), width=2)
        draw.arc((gx, gy - gs, gx + gs * 2, gy + gs), 195, 335, fill=(255, 248, 236, 230), width=2)

    # Subtle bottom-right golden painterly title
    f_sig = load_font(FONT_SERIF, 22)
    draw.text((28, h - 42), "BÌNH MINH TRƯỜNG SA LỚN", font=f_sig, fill=(255, 236, 176, 220))

    img.save(os.path.join(OUT_DIR, "art_truong_sa_sunrise.png"), optimize=True)


# ---------------------------------------------------------------------------
# 2. art_tactical_east_sea_map.png (1024x512)
# ---------------------------------------------------------------------------
def gen_tactical_east_sea_map() -> None:
    w, h = 1024, 512
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]

    # Deep bathymetric East Sea navy-teal canvas
    r = np.broadcast_to(10.0 + 14.0 * (1.0 - x * 0.5), (h, w)).copy()
    g = np.broadcast_to(34.0 + 28.0 * (1.0 - np.abs(y - 0.55)), (h, w)).copy()
    b = np.broadcast_to(58.0 + 36.0 * (1.0 - y * 0.4), (h, w)).copy()
    arr = np.stack([r, g, b], axis=-1)
    # Bathymetric shelf lighter glow near Vietnam & archipelagos
    shelf = np.exp(-((x - 0.25) / 0.22) ** 2) * 18.0
    arr[:, :, 1] += shelf
    arr[:, :, 2] += shelf * 1.2
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    draw = ImageDraw.Draw(img, "RGBA")

    # Lat/Lon Grid (104°E..120°E, 6°N..22°N)
    f_grid = load_font(FONT_REG, 12)
    for gi in range(1, 10):
        gx = int(gi * w / 10)
        draw.line((gx, 54, gx, h - 32), fill=(52, 134, 168, 85), width=1)
        lon = 104 + gi * 1.6
        draw.text((gx + 4, h - 26), f"{lon:.0f}°Đ", font=f_grid, fill=(138, 206, 228, 210))
    for gj in range(1, 6):
        gy = 54 + int(gj * (h - 86) / 6)
        draw.line((18, gy, w - 18, gy), fill=(52, 134, 168, 85), width=1)
        lat = 21 - gj * 2.5
        draw.text((22, gy - 15), f"{lat:.0f}°B", font=f_grid, fill=(138, 206, 228, 210))

    # Stylized Vietnam S-Coastline on West side (crisp military olive-tan landmass)
    vn_land = [
        (18, 54), (275, 54), (255, 86), (222, 118), (208, 152),
        (256, 186), (294, 216), (318, 256), (324, 302), (308, 344),
        (272, 376), (222, 408), (178, 434), (156, 462), (18, 462),
    ]
    draw.polygon(vn_land, fill=(44, 86, 68, 235), outline=(146, 218, 172, 230))

    # Hainan & Luzon distant reference contours (subtle dark olive)
    draw.ellipse((355, 68, 422, 118), fill=(34, 62, 58, 195), outline=(88, 146, 138, 160))
    draw.polygon([(878, 118), (978, 112), (1006, 255), (986, 375), (904, 342), (885, 225)], fill=(34, 62, 58, 185), outline=(88, 146, 138, 150))

    # Key Vietnam Coastal Naval Bases
    f_city = load_font(FONT_BOLD, 13)
    cities = [
        (228, 92, "HẢI PHÒNG"),
        (272, 212, "ĐÀ NẴNG"),
        (308, 318, "CAM RANH (VÙNG 4)"),
        (216, 392, "TP. HỒ CHÍ MINH"),
    ]
    for cx, cy, label in cities:
        draw.ellipse((cx - 4, cy - 4, cx + 4, cy + 4), fill=(255, 218, 72, 255))
        draw.text((cx - 124 if "HỒ" not in label else cx - 120, cy - 8), label, font=f_city, fill=(238, 246, 232, 240))

    # Quần Đảo Hoàng Sa (Việt Nam)
    hs_cx, hs_cy = 505, 186
    draw.arc((hs_cx - 64, hs_cy - 44, hs_cx + 64, hs_cy + 44), 0, 360, fill=(255, 214, 72, 165), width=2)
    for ox, oy in [(-24, -10), (14, -14), (28, 6), (-8, 16), (6, 2)]:
        draw.ellipse((hs_cx + ox - 4, hs_cy + oy - 4, hs_cx + ox + 4, hs_cy + oy + 4), fill=(255, 222, 82, 255))
    f_arch = load_font(FONT_BOLD, 16)
    draw_centered_text(draw, hs_cx, hs_cy - 56, "QUẦN ĐẢO HOÀNG SA (VIỆT NAM)", f_arch, (255, 226, 108, 255), (8, 18, 28, 220))

    # Quần Đảo Trường Sa (Việt Nam) — Primary Strategic Patrol Hub!
    ts_cx, ts_cy = 636, 344
    for rad in (52, 104, 156):
        draw.ellipse((ts_cx - rad, ts_cy - rad * 0.78, ts_cx + rad, ts_cy + rad * 0.78), outline=(56, 226, 232, 130), width=2)

    # Dashed strategic patrol lanes (Cam Ranh -> Truong Sa Lon -> DK1 -> Song Tu Tay)
    routes = [
        ((312, 318), (ts_cx, ts_cy)),
        ((ts_cx, ts_cy), (534, 412)),  # DK1/15
        ((ts_cx, ts_cy), (602, 266)),  # Song Tu Tay
        ((ts_cx, ts_cy), (696, 318)),  # Sinh Ton
    ]
    for (x0, y0), (x1, y1) in routes:
        steps = 16
        for k in range(0, steps, 2):
            t0 = k / float(steps)
            t1 = min(1.0, (k + 1) / float(steps))
            draw.line(
                (x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0, x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1),
                fill=(255, 214, 84, 210),
                width=2,
            )

    # Individual Trường Sa islands & DK1/15
    f_isl = load_font(FONT_BOLD, 12)
    islands = [
        (602, 266, "SONG TỬ TÂY", (74, 245, 168, 255)),
        (696, 318, "SINH TỒN", (74, 245, 168, 255)),
        (572, 314, "NAM YẾT", (74, 245, 168, 255)),
        (652, 286, "SƠN CA", (74, 245, 168, 255)),
        (534, 412, "NHÀ GIÀN DK1/15", (255, 186, 62, 255)),
    ]
    for ix, iy, nm, col in islands:
        draw.ellipse((ix - 5, iy - 5, ix + 5, iy + 5), fill=col, outline=(255, 255, 255, 230), width=1)
        if "DK1" in nm:
            draw.text((ix - 122, iy - 8), nm, font=f_isl, fill=col)
        else:
            draw.text((ix + 9, iy - 7), nm, font=f_isl, fill=col)

    # Hero Star Marker: Đảo Trường Sa Lớn
    draw.polygon(star_pts(ts_cx, ts_cy, 12.0), fill=(255, 68, 58, 255), outline=(255, 238, 120, 255))
    draw.text((ts_cx + 15, ts_cy - 10), "ĐẢO TRƯỜNG SA LỚN", font=load_font(FONT_BOLD, 15), fill=(255, 240, 120, 255))
    draw_centered_text(draw, ts_cx + 16, ts_cy + 94, "QUẦN ĐẢO TRƯỜNG SA (VIỆT NAM)", f_arch, (255, 226, 108, 255), (8, 18, 28, 220))

    # Compass Rose + Header Bar + Border Frame
    draw_compass_rose(draw, 854, 408, 46, (108, 218, 236, 235), (255, 206, 68, 255))

    draw.rectangle((0, 0, w, 50), fill=(12, 32, 54, 245))
    draw.line((0, 50, w, 50), fill=(238, 194, 68, 255), width=3)
    draw.polygon(star_pts(38, 25, 14.0), fill=(255, 220, 44, 255))
    draw.text((66, 12), "HẢI ĐỒ CHIẾN LƯỢC BIỂN ĐÔNG · BỘ TƯ LỆNH VÙNG 4 HẢI QUÂN", font=load_font(FONT_BOLD, 22), fill=(255, 236, 148, 255))
    draw.text((w - 220, 16), "TỶ LỆ 1:2.500.000 · MẬT", font=load_font(FONT_BOLD, 15), fill=(92, 236, 248, 240))
    draw.rectangle((3, 3, w - 4, h - 4), outline=(228, 186, 68, 235), width=4)

    img.save(os.path.join(OUT_DIR, "art_tactical_east_sea_map.png"), optimize=True)


# ---------------------------------------------------------------------------
# 3. art_party_flag.png (512x340) — Communist Party of Vietnam Flag
# ---------------------------------------------------------------------------
def gen_party_flag() -> None:
    w, h = 512, 340
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]

    # Deep ceremonial crimson red (#DA251D) with gentle vertical ceremonial fabric folds
    fold = 1.0 + 0.055 * np.sin(x * math.pi * 6.0) + 0.025 * np.cos(y * math.pi * 3.0)
    base = np.array([216.0, 30.0, 26.0], dtype=np.float32)
    arr = np.clip(base * fold[..., None], 0.0, 255.0).astype(np.uint8)
    img = Image.fromarray(arr, mode="RGB")

    # Draw crisp high-res golden Hammer & Sickle at 2x supersampling then downsample cleanly
    ss = 2
    ow, oh = w * ss, h * ss
    ov = Image.new("RGBA", (ow, oh), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov, "RGBA")
    gold = (255, 222, 34, 255)
    gold_edge = (224, 174, 14, 255)

    cx, cy = ow * 0.50, oh * 0.50
    R = min(ow, oh) * 0.30

    # 1. Curved crescent sickle blade (parametric polygon so crescent tapers cleanly to a sharp tip!)
    outer_pts = []
    inner_pts = []
    steps = 48
    # Sweep from bottom-left (~135 deg) around right/top to upper-left (~-125 deg)
    a_start = math.radians(136.0)
    a_end = math.radians(-128.0)
    for i in range(steps + 1):
        t = i / float(steps)
        ang = a_start + (a_end - a_start) * t
        # Outer arc centered slightly offset
        ox = cx + math.cos(ang) * R * 1.00
        oy = cy + math.sin(ang) * R * 1.00
        outer_pts.append((ox, oy))
        # Tapered inner crescent thickness: thickest in middle-right, sharp tip at top-left
        thick = R * (0.28 * math.sin(t * math.pi) ** 0.72 + 0.04 * (1.0 - t))
        ix = cx + math.cos(ang) * (R * 1.00 - thick)
        iy = cy + math.sin(ang) * (R * 1.00 - thick)
        inner_pts.append((ix, iy))
    sickle_blade = outer_pts + list(reversed(inner_pts))
    d.polygon(sickle_blade, fill=gold, outline=gold_edge)

    # Sickle handle extending down-left at ~135 deg
    sh_ang = math.radians(135.0)
    sh_dx, sh_dy = math.cos(sh_ang), math.sin(sh_ang)
    sh_nx, sh_ny = -sh_dy, sh_dx
    p0x, p0y = cx + sh_dx * R * 0.86, cy + sh_dy * R * 0.86
    p1x, p1y = cx + sh_dx * R * 1.38, cy + sh_dy * R * 1.38
    w0, w1 = R * 0.085, R * 0.13
    d.polygon(
        [
            (p0x + sh_nx * w0, p0y + sh_ny * w0),
            (p1x + sh_nx * w1, p1y + sh_ny * w1),
            (p1x - sh_nx * w1, p1y - sh_ny * w1),
            (p0x - sh_nx * w0, p0y - sh_ny * w0),
        ],
        fill=gold,
        outline=gold_edge,
    )
    d.ellipse((p1x - w1 * 0.95, p1y - w1 * 0.95, p1x + w1 * 0.95, p1y + w1 * 0.95), fill=gold)

    # 2. Diagonal Hammer shaft (bottom-right to upper-left at -135 deg)
    ha = math.radians(45.0)
    hdx, hdy = math.cos(ha), math.sin(ha)
    hnx, hny = -hdy, hdx
    hs0x, hs0y = cx - hdx * R * 0.76, cy - hdy * R * 0.76
    hs1x, hs1y = cx + hdx * R * 1.18, cy + hdy * R * 1.18
    hw = R * 0.105
    d.polygon(
        [
            (hs0x + hnx * hw, hs0y + hny * hw),
            (hs1x + hnx * hw, hs1y + hny * hw),
            (hs1x - hnx * hw, hs1y - hny * hw),
            (hs0x - hnx * hw, hs0y - hny * hw),
        ],
        fill=gold,
        outline=gold_edge,
    )

    # Hammer rectangular beveled head perpendicular to shaft at upper-left
    hcx, hcy = cx - hdx * R * 0.62, cy - hdy * R * 0.62
    hl_back = R * 0.42
    hl_front = R * 0.56
    hh_w = R * 0.24
    head_poly = [
        (hcx - hnx * hl_back - hdx * hh_w, hcy - hny * hl_back - hdy * hh_w),
        (hcx + hnx * hl_front - hdx * hh_w, hcy + hny * hl_front - hdy * hh_w),
        (hcx + hnx * (hl_front * 0.72) + hdx * hh_w, hcy + hny * (hl_front * 0.72) + hdy * hh_w),
        (hcx - hnx * hl_back + hdx * hh_w, hcy - hny * hl_back + hdy * hh_w),
    ]
    d.polygon(head_poly, fill=gold, outline=gold_edge)

    ov_sm = ov.resize((w, h), Image.Resampling.LANCZOS)
    img.paste(ov_sm, (0, 0), ov_sm)
    img.save(os.path.join(OUT_DIR, "art_party_flag.png"), optimize=True)


# ---------------------------------------------------------------------------
# 4. art_airspace_status.png (1024x512) — Radar Airspace & Maritime Board
# ---------------------------------------------------------------------------
def gen_airspace_status() -> None:
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (4, 18, 16))
    draw = ImageDraw.Draw(img, "RGBA")

    # Subtle phosphor grid
    for gx in range(0, w, 32):
        draw.line((gx, 56, gx, h - 32), fill=(12, 58, 46, 110), width=1)
    for gy in range(56, h - 28, 32):
        draw.line((0, gy, w, gy), fill=(12, 58, 46, 110), width=1)

    # Header & Border
    draw.rectangle((0, 0, w, 52), fill=(6, 42, 34, 255))
    draw.line((0, 52, w, 52), fill=(36, 244, 152, 255), width=3)
    draw.text((22, 13), "TRẠM RADAR TRƯỜNG SA · BẢNG TÌNH BÁO KHÔNG PHẬN & VÙNG BIỂN 24/7", font=load_font(FONT_BOLD, 21), fill=(72, 255, 174, 255))
    draw.rectangle((w - 178, 11, w - 18, 41), fill=(16, 112, 56, 255), outline=(88, 255, 162, 255), width=2)
    draw_centered_text(draw, w - 98, 26, "SSCĐ: CẤP 1", load_font(FONT_BOLD, 16), (225, 255, 232, 255))

    # Left Half: Phosphor Sector PPI Scope (350 km Coverage)
    rcx, rcy, rr = 248, 272, 184
    draw.ellipse((rcx - rr, rcy - rr, rcx + rr, rcy + rr), fill=(3, 28, 22, 255), outline=(42, 242, 148, 255), width=3)
    for k in (1, 2, 3):
        r_i = rr * k / 4.0
        draw.ellipse((rcx - r_i, rcy - r_i, rcx + r_i, rcy + r_i), outline=(24, 146, 98, 175), width=1)
    for deg in range(0, 360, 30):
        a = math.radians(deg - 90)
        draw.line((rcx, rcy, rcx + math.cos(a) * rr, rcy + math.sin(a) * rr), fill=(20, 120, 82, 120), width=1)
        if deg % 90 == 0:
            lbl = {0: "000°", 90: "090°", 180: "180°", 270: "270°"}[deg]
            draw_centered_text(draw, rcx + math.cos(a) * (rr + 18), rcy + math.sin(a) * (rr + 14), lbl, load_font(FONT_BOLD, 12), (82, 240, 172, 235))

    # Sweep wedge glow
    draw.pieslice((rcx - rr, rcy - rr, rcx + rr, rcy + rr), -58, -14, fill=(36, 248, 152, 46))
    a_sw = math.radians(-14)
    draw.line((rcx, rcy, rcx + math.cos(a_sw) * rr, rcy + math.sin(a_sw) * rr), fill=(138, 255, 204, 255), width=3)

    # Plotted Friendly Air/Sea Tracks
    f_trk = load_font(FONT_BOLD, 12)
    tracks = [
        (0, 0, "TS-LỚN", (92, 255, 168, 255)),
        (56, 48, "SSN-189", (58, 238, 255, 255)),
        (-86, -64, "CASA-212", (130, 255, 130, 255)),
        (106, -54, "HQ-015", (58, 238, 255, 255)),
        (114, 96, "DK1/15", (255, 212, 72, 255)),
        (-98, 72, "HQ-377", (72, 252, 182, 255)),
        (24, -124, "EC-225", (142, 255, 148, 255)),
    ]
    for dx, dy, lbl, col in tracks:
        px, py = rcx + dx, rcy + dy
        draw.ellipse((px - 5, py - 5, px + 5, py + 5), fill=col)
        draw.ellipse((px - 10, py - 10, px + 10, py + 10), outline=col, width=1)
        draw.text((px + 12, py - 7), lbl, font=f_trk, fill=col)

    # Right Half: Status Telemetry Table & Readiness Cards
    rx0 = 492
    draw.rectangle((rx0, 72, w - 24, 296), fill=(6, 26, 24, 240), outline=(36, 198, 144, 220), width=2)
    draw.rectangle((rx0, 72, w - 24, 106), fill=(10, 56, 44, 255))
    draw.text((rx0 + 14, 80), "BẢNG THEO DÕI MỤC TIÊU KHÔNG PHẬN & MẶT BIỂN", font=load_font(FONT_BOLD, 15), fill=(112, 255, 194, 255))

    rows = [
        ("KHU BẮC (SONG TỬ TÂY)", "AN TOÀN · 0 XÂM PHẠM", (78, 255, 148, 255)),
        ("TRUNG TÂM (TRƯỜNG SA)", "CASA-212 & EC-225 TUẦN THÁM", (72, 240, 255, 255)),
        ("KHU NAM (NHÀ GIÀN DK1/15)", "HQ-377 & SSN-189 TRỰC CHIẾN", (255, 224, 92, 255)),
        ("TRẬN ĐỊA S-400 & BASTION-P", "SẴN SÀNG CHIẾN ĐẤU · CẤP 1", (78, 255, 148, 255)),
        ("NHẬN DIỆN IFF / SONAR", "ĐỒNG BỘ VÙNG 4 · 100% TỐT", (82, 244, 212, 255)),
    ]
    f_row_l = load_font(FONT_BOLD, 13)
    f_row_r = load_font(FONT_BOLD, 13)
    for i, (k, v, col) in enumerate(rows):
        ry = 118 + i * 34
        draw.line((rx0 + 10, ry + 26, w - 34, ry + 26), fill=(18, 76, 62, 165), width=1)
        draw.ellipse((rx0 + 14, ry + 4, rx0 + 26, ry + 16), fill=col)
        draw.text((rx0 + 34, ry + 2), k, font=f_row_l, fill=(214, 246, 232, 245))
        draw.text((rx0 + 276, ry + 3), v, font=f_row_r, fill=col)

    # Bottom Right: Signal Spectrum Bar Graph
    draw.rectangle((rx0, 314, w - 24, 464), fill=(6, 26, 24, 240), outline=(36, 198, 144, 220), width=2)
    draw.text((rx0 + 14, 322), "PHỔ TÍN HIỆU RADAR TẦM XA 350 KM (BĂNG TẦN S / X)", font=load_font(FONT_BOLD, 13), fill=(92, 244, 196, 255))
    for bi in range(28):
        bh = int(28 + 68 * abs(math.sin(bi * 0.42 + 0.8) * math.cos(bi * 0.19)))
        bx = rx0 + 18 + bi * 17
        by = 450 - bh
        bcol = (44, 245, 152, 235) if bh < 76 else (58, 236, 255, 245)
        draw.rectangle((bx, by, bx + 12, 450), fill=bcol)

    draw.rectangle((0, h - 30, w, h), fill=(6, 36, 30, 255))
    draw.text((20, h - 24), "TRỰC BAN 3 CA 24/7  ·  PHẠM VI PHỦ SÓNG 350 KM  ·  LIÊN KẾT DỮ LIỆU ĐÀI CHỈ HUY & SSN-189", font=load_font(FONT_BOLD, 13), fill=(138, 248, 206, 240))
    draw.rectangle((3, 3, w - 4, h - 4), outline=(44, 242, 156, 255), width=3)

    img.save(os.path.join(OUT_DIR, "art_airspace_status.png"), optimize=True)


# ---------------------------------------------------------------------------
# 5. art_meteo_chart.png (1024x512) — Synoptic East Sea Isobar & Typhoon Map
# ---------------------------------------------------------------------------
def gen_meteo_chart() -> None:
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (222, 238, 246))
    draw = ImageDraw.Draw(img, "RGBA")

    # Fine nautical coordinate grid
    for gx in range(32, w, 64):
        draw.line((gx, 52, gx, h - 28), fill=(154, 194, 214, 180), width=1)
    for gy in range(52, h - 24, 56):
        draw.line((14, gy, w - 14, gy), fill=(154, 194, 214, 180), width=1)

    # Landmass outlines (Vietnam West, Luzon East)
    vn_land = [
        (14, 52), (242, 52), (218, 108), (206, 162), (262, 208),
        (292, 266), (296, 326), (254, 378), (192, 424), (144, 476), (14, 476),
    ]
    draw.polygon(vn_land, fill=(214, 224, 186, 255), outline=(88, 120, 92, 255))
    draw.polygon([(858, 102), (986, 98), (1010, 268), (976, 404), (886, 360), (866, 212)], fill=(214, 224, 186, 255), outline=(88, 120, 92, 255))

    # Concentric Synoptic Isobars around Typhoon Low ("L" 986 hPa) at (705, 256)
    tcx, tcy = 708, 256
    isobars = [
        (46, "988", (196, 36, 32, 240), 3),
        (86, "994", (214, 72, 34, 225), 2),
        (132, "1000", (204, 108, 36, 210), 2),
        (184, "1006", (46, 114, 164, 205), 2),
        (244, "1012", (36, 94, 148, 195), 2),
    ]
    f_iso = load_font(FONT_BOLD, 13)
    for rad, hpa, col, lw in isobars:
        draw.ellipse((tcx - rad * 1.18, tcy - rad * 0.86, tcx + rad * 1.18, tcy + rad * 0.86), outline=col, width=lw)
        draw.rectangle((tcx - 22, tcy - int(rad * 0.86) - 9, tcx + 22, tcy - int(rad * 0.86) + 9), fill=(222, 238, 246, 235))
        draw_centered_text(draw, tcx, tcy - rad * 0.86, hpa, f_iso, col)

    # High-pressure ridge "H" 1018 hPa in North-West
    hcx, hcy = 374, 148
    draw.ellipse((hcx - 88, hcy - 54, hcx + 88, hcy + 54), outline=(28, 92, 168, 210), width=2)
    draw_centered_text(draw, hcx, hcy - 6, "H", load_font(FONT_BOLD, 34), (24, 86, 168, 255))
    draw_centered_text(draw, hcx, hcy + 22, "1018 hPa", f_iso, (24, 86, 168, 255))

    # Tropical Cyclone "L" spiral marker & forecast cone track westward toward East Sea
    # Forecast uncertainty cone + dashed trajectory (drawn underneath L label!)
    cone_pts = [(tcx, tcy), (566, 228), (424, 212), (380, 296), (552, 298)]
    draw.polygon(cone_pts, fill=(235, 92, 62, 54), outline=(212, 66, 44, 180))
    track_pts = [(822, 294), (tcx, tcy), (600, 260), (496, 254), (402, 252)]
    for i in range(len(track_pts) - 1):
        draw.line((track_pts[i], track_pts[i + 1]), fill=(204, 28, 26, 240), width=3)
    for tx, ty in track_pts[2:]:
        draw.ellipse((tx - 6, ty - 6, tx + 6, ty + 6), fill=(255, 220, 62, 255), outline=(196, 24, 22, 255), width=2)
    draw.ellipse((tcx - 28, tcy - 28, tcx + 28, tcy + 28), fill=(222, 238, 246, 210))
    draw_centered_text(draw, tcx, tcy - 8, "L", load_font(FONT_BOLD, 34), (206, 26, 24, 255))
    draw_centered_text(draw, tcx, tcy + 18, "986 hPa", f_iso, (196, 24, 22, 255))

    # Monsoon wind arrows
    for wx, wy, ang_deg in [(440, 386, 215), (528, 366, 205), (618, 412, 195), (346, 242, 165), (492, 146, 140)]:
        a = math.radians(ang_deg)
        ex, ey = wx + math.cos(a) * 34, wy + math.sin(a) * 34
        draw.line((wx, wy, ex, ey), fill=(20, 102, 138, 225), width=3)
        draw.line((ex, ey, ex - math.cos(a - 0.5) * 11, ey - math.sin(a - 0.5) * 11), fill=(20, 102, 138, 225), width=3)
        draw.line((ex, ey, ex - math.cos(a + 0.5) * 11, ey - math.sin(a + 0.5) * 11), fill=(20, 102, 138, 225), width=3)

    # Trường Sa Lớn Meteo Station Pin
    mx, my = 562, 344
    draw.polygon(star_pts(mx, my, 11.0), fill=(214, 34, 28, 255), outline=(255, 255, 255, 255))
    draw.text((mx + 14, my - 9), "TRẠM KTTV TRƯỜNG SA", font=load_font(FONT_BOLD, 14), fill=(18, 52, 86, 255))

    # Top Header & Bottom Legend
    draw.rectangle((0, 0, w, 50), fill=(18, 66, 108, 255))
    draw.line((0, 50, w, 50), fill=(242, 196, 62, 255), width=3)
    draw.text((22, 12), "BẢN ĐỒ KHÍ ÁP ĐẲNG ÁP & QUỸ ĐẠO BÃO BIỂN ĐÔNG · TRẠM KTTV TRƯỜNG SA", font=load_font(FONT_BOLD, 20), fill=(255, 250, 232, 255))
    draw.rectangle((0, h - 30, w, h), fill=(20, 62, 98, 245))
    draw.text((22, h - 24), "ĐƯỜNG ĐẲNG ÁP (hPa)  |  VÙNG ÁP THẤP BÃO (L)  |  GIÓ MÙA ĐÔNG BẮC / TÂY NAM  |  CẢNH BÁO SÓNG LỚN", font=load_font(FONT_BOLD, 13), fill=(214, 242, 252, 245))
    draw.rectangle((3, 3, w - 4, h - 4), outline=(28, 76, 118, 255), width=4)

    img.save(os.path.join(OUT_DIR, "art_meteo_chart.png"), optimize=True)


# ---------------------------------------------------------------------------
# 6. art_rug_pattern.png (512x512) — Woven Cream-Navy-Gold Living-Room Rug
# ---------------------------------------------------------------------------
def gen_rug_pattern() -> None:
    w, h = 512, 512
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]

    # Warm woven cream-sand textile base
    base = np.array([222.0, 209.0, 184.0], dtype=np.float32)
    weave = 1.0 + 0.032 * np.sin(x * math.pi * 128.0) * np.cos(y * math.pi * 96.0) + 0.018 * np.sin(y * math.pi * 256.0)
    arr = np.clip(base * weave[..., None], 0.0, 255.0).astype(np.uint8)
    img = Image.fromarray(arr, mode="RGB")
    draw = ImageDraw.Draw(img, "RGBA")

    navy = (28, 52, 82, 248)
    gold = (196, 152, 64, 248)
    burgundy = (138, 42, 38, 235)
    cream = (226, 214, 190, 255)

    # Outer woven fringe edge & rich navy/gold double borders
    draw.rectangle((8, 8, w - 9, h - 9), outline=navy, width=22)
    draw.rectangle((26, 26, w - 27, h - 27), outline=gold, width=6)
    draw.rectangle((38, 38, w - 39, h - 39), outline=navy, width=10)
    draw.rectangle((54, 54, w - 55, h - 55), outline=gold, width=3)

    # Repeating geometric diamond motifs inside outer navy frame
    for pos in range(44, w - 36, 28):
        for (px, py) in [(pos, 19), (pos, h - 20), (19, pos), (w - 20, pos)]:
            draw.polygon([(px, py - 5), (px + 5, py), (px, py + 5), (px - 5, py)], fill=gold)

    # Vietnamese corner fretwork ornaments
    for sx in (0, 1):
        for sy in (0, 1):
            x0 = 66 if sx == 0 else w - 66
            y0 = 66 if sy == 0 else h - 66
            dx = 1 if sx == 0 else -1
            dy = 1 if sy == 0 else -1
            draw.line((x0, y0, x0 + dx * 44, y0), fill=navy, width=5)
            draw.line((x0, y0, x0, y0 + dy * 44), fill=navy, width=5)
            draw.line((x0 + dx * 14, y0 + dy * 14, x0 + dx * 38, y0 + dy * 14), fill=gold, width=4)
            draw.line((x0 + dx * 14, y0 + dy * 14, x0 + dx * 14, y0 + dy * 38), fill=gold, width=4)

    # Subtle central navy-gold lotus medallion
    cx, cy = w * 0.5, h * 0.5
    draw.ellipse((cx - 88, cy - 88, cx + 88, cy + 88), outline=navy, width=4)
    draw.ellipse((cx - 76, cy - 76, cx + 76, cy + 76), fill=(214, 200, 174, 180), outline=gold, width=3)
    for i in range(8):
        a = math.radians(i * 45.0)
        px = cx + math.cos(a) * 62
        py = cy + math.sin(a) * 62
        nx = -math.sin(a) * 14
        ny = math.cos(a) * 14
        draw.polygon([(cx, cy), (cx + math.cos(a) * 28 + nx, cy + math.sin(a) * 28 + ny), (px, py), (cx + math.cos(a) * 28 - nx, cy + math.sin(a) * 28 - ny)], fill=navy if i % 2 == 0 else gold)
    draw.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), fill=burgundy, outline=gold, width=3)
    draw.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=cream)

    # Re-apply subtle fabric weave over artwork so borders look genuinely woven
    final_arr = np.asarray(img, dtype=np.float32)
    final_arr = np.clip(final_arr * (0.985 + 0.03 * np.sin(x * math.pi * 160.0)[..., None]), 0.0, 255.0).astype(np.uint8)
    Image.fromarray(final_arr, mode="RGB").save(os.path.join(OUT_DIR, "art_rug_pattern.png"), optimize=True)


# ---------------------------------------------------------------------------
# 7. art_steel_grating.png (512x512) — Seamless Submarine Steel Deck Grating
# ---------------------------------------------------------------------------
def gen_steel_grating() -> None:
    w, h = 512, 512
    y = np.linspace(0.0, 1.0, h, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, endpoint=False, dtype=np.float32)[None, :]

    # Brushed naval gunmetal steel base (tileable periodic waves!)
    grain = (
        np.sin(x * math.tau * 24.0) * 0.35
        + np.sin(y * math.tau * 64.0) * 0.45
        + np.cos((x + y) * math.tau * 16.0) * 0.20
    )
    base = np.zeros((h, w, 3), dtype=np.float32)
    base[:, :, 0] = 62.0 + grain * 4.5
    base[:, :, 1] = 72.0 + grain * 5.0
    base[:, :, 2] = 82.0 + grain * 5.5
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), mode="RGB")
    draw = ImageDraw.Draw(img, "RGBA")

    # 8x8 tileable non-slip diamond tread & recessed drainage perforations
    cells = 8
    step = w // cells  # 64 px
    for iy in range(cells):
        for ix in range(cells):
            cx = ix * step + step // 2
            cy = iy * step + step // 2
            # Recessed dark perforation slot at cell corner (skip exact plate bolt corners!)
            if not ((ix % 4 == 0 and iy % 4 == 0)):
                px = ix * step + 10
                py = iy * step + 10
                draw.ellipse((px - 5, py - 5, px + 5, py + 5), fill=(18, 22, 28, 255), outline=(106, 120, 134, 210), width=1)
            # Alternating perpendicular raised diamond tread lugs (classic submarine deck plate!)
            horiz = ((ix + iy) % 2 == 0)
            if horiz:
                pts = [(cx - 20, cy), (cx, cy - 7), (cx + 20, cy), (cx, cy + 7)]
                hi = [(cx - 18, cy - 1), (cx, cy - 6), (cx + 18, cy - 1)]
                sh = [(cx - 18, cy + 2), (cx, cy + 7), (cx + 18, cy + 2)]
            else:
                pts = [(cx, cy - 20), (cx + 7, cy), (cx, cy + 20), (cx - 7, cy)]
                hi = [(cx - 1, cy - 18), (cx - 6, cy), (cx - 1, cy + 18)]
                sh = [(cx + 2, cy - 18), (cx + 7, cy), (cx + 2, cy + 18)]
            draw.polygon(pts, fill=(92, 105, 118, 255))
            draw.line(hi, fill=(144, 158, 174, 235), width=2)
            draw.line(sh, fill=(32, 38, 46, 235), width=2)

    # Deck plate expansion seam cross & hex bolts (seamlessly wraps at edges!)
    for seam in (0, w // 2):
        draw.line((seam, 0, seam, h), fill=(26, 32, 38, 255), width=4)
        draw.line((seam + 3, 0, seam + 3, h), fill=(112, 126, 140, 175), width=1)
        draw.line((0, seam, w, seam), fill=(26, 32, 38, 255), width=4)
        draw.line((0, seam + 3, w, seam + 3), fill=(112, 126, 140, 175), width=1)

    # Corner hex bolts on each 256x256 panel
    for bx_base in (0, w // 2):
        for by_base in (0, h // 2):
            for dx, dy in [(16, 16), (240, 16), (16, 240), (240, 240)]:
                bx, by = bx_base + dx, by_base + dy
                draw.ellipse((bx - 6, by - 6, bx + 6, by + 6), fill=(118, 130, 142, 255), outline=(28, 34, 40, 255), width=2)

    img.save(os.path.join(OUT_DIR, "art_steel_grating.png"), optimize=True)


def main() -> None:
    ensure_dir(OUT_DIR)
    gen_truong_sa_sunrise()
    gen_tactical_east_sea_map()
    gen_party_flag()
    gen_airspace_status()
    gen_meteo_chart()
    gen_rug_pattern()
    gen_steel_grating()
    print("Generated 7 military interior textures in:", OUT_DIR)
    for fn in sorted(os.listdir(OUT_DIR)):
        fp = os.path.join(OUT_DIR, fn)
        if fn.endswith(".png"):
            im = Image.open(fp)
            print(f"  - {fn}: {im.size[0]}x{im.size[1]} ({os.path.getsize(fp) / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
