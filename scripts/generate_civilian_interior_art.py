#!/usr/bin/env python3
"""
V2.0 Phase 4 — Civilian & Public Service Interior Artwork Generator
Generates 9 high-resolution Vietnamese cultural, educational, commercial, and
encaustic tile PNG textures inside assets/textures/interiors/civilian/:
  1. vietnam_tile_hoa.png      (512x512, seamless 4x4 grid aligned with tile_floor_vn_normal.png)
  2. school_chalkboard.png     (1024x512)
  3. school_vietnam_map.png    (512x768)
  4. school_5_dieu_bac_ho.png  (512x640)
  5. portrait_bac_ho.png       (512x640)
  6. family_altar_scroll.png   (512x512)
  7. cafe_menu_board.png       (1024x512)
  8. seafood_price_board.png   (1024x512)
  9. truong_sa_calendar.png    (512x640)
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = r"C:\TruongSaCommander_Godot4\assets\textures\interiors\civilian"
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"
FONT_REG = r"C:\Windows\Fonts\arial.ttf"
FONT_SERIF_BOLD = r"C:\Windows\Fonts\timesbd.ttf"
FONT_SERIF_ITAL = r"C:\Windows\Fonts\timesbi.ttf"


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def load_font(path: str, size: int) -> ImageFont.FreeTypeFont:
    if os.path.exists(path):
        return ImageFont.truetype(path, size)
    return ImageFont.truetype(FONT_BOLD, size)


def fit_font(
    draw: ImageDraw.ImageDraw,
    text: str,
    font_path: str,
    max_w: float,
    start_size: int,
    min_size: int = 14,
) -> ImageFont.FreeTypeFont:
    size = start_size
    while size >= min_size:
        f = load_font(font_path, size)
        bbox = draw.textbbox((0, 0), text, font=f)
        if (bbox[2] - bbox[0]) <= max_w:
            return f
        size -= 2
    return load_font(font_path, min_size)


def draw_centered(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple,
    shadow: tuple | None = None,
    shadow_off: tuple[int, int] = (2, 2),
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    tx = cx - tw * 0.5 - bbox[0]
    ty = cy - th * 0.5 - bbox[1]
    if shadow is not None:
        draw.text((tx + shadow_off[0], ty + shadow_off[1]), text, font=font, fill=shadow)
    draw.text((tx, ty), text, font=font, fill=fill)


def star_poly(cx: float, cy: float, r_outer: float) -> list[tuple[float, float]]:
    r_inner = r_outer * math.sin(math.radians(18.0)) / math.sin(math.radians(126.0))
    pts = []
    for i in range(10):
        ang = math.radians(-90.0 + i * 36.0)
        r = r_outer if (i % 2 == 0) else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def draw_corner_fretwork(
    draw: ImageDraw.ImageDraw, w: int, h: int, color: tuple, pad: int = 24, sz: int = 34
) -> None:
    for sx in (0, 1):
        for sy in (0, 1):
            x0 = pad if sx == 0 else w - pad
            y0 = pad if sy == 0 else h - pad
            dx = 1 if sx == 0 else -1
            dy = 1 if sy == 0 else -1
            draw.line((x0, y0, x0 + dx * sz, y0), fill=color, width=4)
            draw.line((x0, y0, x0, y0 + dy * sz), fill=color, width=4)
            draw.line((x0 + dx * 12, y0 + dy * 12, x0 + dx * sz, y0 + dy * 12), fill=color, width=2)
            draw.line((x0 + dx * 12, y0 + dy * 12, x0 + dx * 12, y0 + dy * sz), fill=color, width=2)


def draw_lotus(
    draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill_col: tuple, outline_col: tuple
) -> None:
    base_y = cy + r * 0.25
    specs = [(-56, 0.85, 0.28), (56, 0.85, 0.28), (-28, 0.98, 0.30), (28, 0.98, 0.30), (0, 1.12, 0.34)]
    for ang_deg, lk, wk in specs:
        ang = math.radians(ang_deg - 90.0)
        dx, dy = math.cos(ang), math.sin(ang)
        nx, ny = -dy, dx
        L, W = r * lk, r * wk
        pts = [
            (cx, base_y),
            (cx + dx * L * 0.42 + nx * W, base_y + dy * L * 0.42 + ny * W),
            (cx + dx * L, base_y + dy * L),
            (cx + dx * L * 0.42 - nx * W, base_y + dy * L * 0.42 - ny * W),
        ]
        draw.polygon(pts, fill=fill_col, outline=outline_col)
    draw.ellipse((cx - r * 0.65, base_y - r * 0.08, cx + r * 0.65, base_y + r * 0.20), fill=fill_col, outline=outline_col, width=2)


def add_subtle_sheen(img: Image.Image, strength: float = 0.05) -> Image.Image:
    arr = np.asarray(img, dtype=np.float32) / 255.0
    h, w = arr.shape[:2]
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    vignette = 1.0 - strength * (((x - 0.5) * 2.0) ** 2 * 0.5 + ((y - 0.5) * 2.0) ** 2 * 0.5)
    top_lift = 1.03 - 0.06 * y
    arr[:, :, :3] = np.clip(arr[:, :, :3] * (vignette * top_lift)[..., None], 0.0, 1.0)
    return Image.fromarray(np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8), mode=img.mode)


# ------------------------------------------------------------------------------
# 1. vietnam_tile_hoa.png (512x512 seamless 4x4 classic Vietnamese gach bong)
#    Aligned 4x4 with tile_floor_vn_normal.png & tile_floor_vn_rough.png!
# ------------------------------------------------------------------------------
def gen_vietnam_tile_hoa() -> None:
    # Supersample 2x (1024x1024 -> 512x512) with 4x4 tiles (256x256 each)
    # Drawn in strict multi-pass order so corner rosettes & grout lines wrap 100% seamlessly!
    S = 1024
    T = 256
    cream = (237, 228, 209)
    cream_hi = (244, 238, 223)
    teal = (43, 108, 112)
    teal_dk = (28, 78, 84)
    terra = (182, 82, 58)
    ochre = (206, 156, 72)
    grout = (146, 138, 124)

    im = Image.new("RGB", (S, S), cream)
    dr = ImageDraw.Draw(im)

    # Pass 1: Tile stoneware base squares + inner geometric frames + center 8-petal floral medallions
    for ty in range(4):
        for tx in range(4):
            x0, y0 = tx * T, ty * T
            cx, cy = x0 + T * 0.5, y0 + T * 0.5

            base_c = cream if (tx + ty) % 2 == 0 else cream_hi
            dr.rectangle((x0, y0, x0 + T - 1, y0 + T - 1), fill=base_c)

            # Inner decorative geometric frames
            dr.rectangle((x0 + 16, y0 + 16, x0 + T - 17, y0 + T - 17), outline=teal, width=4)
            dr.rectangle((x0 + 24, y0 + 24, x0 + T - 25, y0 + T - 25), outline=ochre, width=2)

            # Soft central diamond backing medallion
            diamond = [(cx, cy - 86), (cx + 86, cy), (cx, cy + 86), (cx - 86, cy)]
            dr.polygon(diamond, fill=(228, 217, 194), outline=teal)

            # 8-petal classic Vietnamese encaustic floral medallion
            for pi in range(8):
                ang = math.radians(pi * 45.0)
                dx, dy = math.cos(ang), math.sin(ang)
                nx, ny = -dy, dx
                is_cardinal = (pi % 2 == 0)
                L = 82.0 if is_cardinal else 66.0
                W = 24.0 if is_cardinal else 19.0
                pcol = teal if is_cardinal else terra
                pts = [
                    (cx, cy),
                    (cx + dx * L * 0.45 + nx * W, cy + dy * L * 0.45 + ny * W),
                    (cx + dx * L, cy + dy * L),
                    (cx + dx * L * 0.45 - nx * W, cy + dy * L * 0.45 - ny * W),
                ]
                dr.polygon(pts, fill=pcol, outline=teal_dk if is_cardinal else (130, 52, 36))
                pts_in = [
                    (cx + dx * 18, cy + dy * 18),
                    (cx + dx * L * 0.50 + nx * (W * 0.36), cy + dy * L * 0.50 + ny * (W * 0.36)),
                    (cx + dx * L * 0.78, cy + dy * L * 0.78),
                    (cx + dx * L * 0.50 - nx * (W * 0.36), cy + dy * L * 0.50 - ny * (W * 0.36)),
                ]
                dr.polygon(pts_in, fill=ochre if is_cardinal else cream_hi)

            # Edge mid-point terracotta accent diamonds
            for mx, my in [(cx, y0 + 20), (cx, y0 + T - 20), (x0 + 20, cy), (x0 + T - 20, cy)]:
                dr.polygon([(mx, my - 9), (mx + 9, my), (mx, my + 9), (mx - 9, my)], fill=terra)

            # Center circular core rosette
            dr.ellipse((cx - 20, cy - 20, cx + 20, cy + 20), fill=ochre, outline=teal_dk, width=3)
            dr.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=cream_hi)

    # Pass 2: Corner rosettes on all 5x5 lattice intersections (0..S inclusive -> 100% seamless wrap!)
    for iy in range(5):
        for ix in range(5):
            kx, ky = ix * T, iy * T
            dr.ellipse((kx - 46, ky - 46, kx + 46, ky + 46), fill=teal_dk)
            dr.ellipse((kx - 36, ky - 36, kx + 36, ky + 36), fill=cream_hi)
            dr.ellipse((kx - 25, ky - 25, kx + 25, ky + 25), fill=ochre)
            dr.ellipse((kx - 13, ky - 13, kx + 13, ky + 13), fill=terra)

    # Pass 3: Symmetric seamless grout lines centered cleanly at 0, 256, 512, 768, 1024
    # Matches tile_floor_vn_normal.png (t_edge < 0.018 of tile = ~4.5px half-width at 256px/tile)
    gw = 4
    for i in range(5):
        p = i * T
        dr.rectangle((max(0, p - gw), 0, min(S - 1, p + gw), S - 1), fill=grout)
        dr.rectangle((0, max(0, p - gw), S - 1, min(S - 1, p + gw)), fill=grout)

    # Periodic subtle stoneware micro-grain (100% seamless wrap!)
    arr = np.asarray(im, dtype=np.float32) / 255.0
    u = np.linspace(0.0, 2.0 * math.pi, S, endpoint=False, dtype=np.float32)
    gx = np.sin(u * 4.0)[None, :] * np.cos(u * 4.0)[:, None] * 0.014
    gx += np.sin(u * 12.0 + 0.7)[None, :] * np.sin(u * 8.0 + 1.3)[:, None] * 0.009
    arr = np.clip(arr + gx[..., None], 0.0, 1.0)
    im = Image.fromarray(np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8), mode="RGB")
    im = im.resize((512, 512), Image.Resampling.LANCZOS)
    im.save(os.path.join(OUT_DIR, "vietnam_tile_hoa.png"), optimize=True)
    print("  [ART] vietnam_tile_hoa.png (512x512 seamless 4x4)")


# ------------------------------------------------------------------------------
# 2. school_chalkboard.png (1024x512)
# ------------------------------------------------------------------------------
def gen_school_chalkboard() -> None:
    W, H = 1024, 512
    # Deep authentic dark-green Vietnamese classroom slate with subtle chalk dust clouding
    y = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :]
    dust = (
        0.5
        + 0.25 * np.sin(x * 7.5 + y * 3.2) * np.cos(x * 4.1 - y * 5.0)
        + 0.15 * np.sin(x * 16.0 - y * 9.0)
    )
    vig = 1.0 - 0.26 * (((x - 0.5) * 2.0) ** 2 * 0.55 + ((y - 0.5) * 2.0) ** 2 * 0.45)
    r = np.clip((0.08 + 0.035 * dust) * vig, 0.0, 1.0)
    g = np.clip((0.25 + 0.065 * dust) * vig, 0.0, 1.0)
    b = np.clip((0.16 + 0.045 * dust) * vig, 0.0, 1.0)
    arr = np.stack([r, g, b], axis=-1)
    im = Image.fromarray(np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8), mode="RGB")
    dr = ImageDraw.Draw(im)

    chalk_w = (242, 246, 238)
    chalk_y = (252, 238, 152)
    chalk_c = (176, 232, 246)
    chalk_p = (248, 198, 186)
    chalk_dim = (195, 214, 200)

    # Outer chalk border margin
    dr.rectangle((18, 18, W - 19, H - 19), outline=(145, 184, 158), width=3)

    # Top date & school title row (cleanly inside margins)
    f_top = load_font(FONT_SERIF_ITAL, 23)
    f_school = load_font(FONT_BOLD, 22)
    dr.text((40, 34), "Thứ Hai, ngày 12 tháng 5 năm 2025", font=f_top, fill=chalk_c)
    school_lbl = "TRƯỜNG TIỂU HỌC TRƯỜNG SA"
    sb = dr.textbbox((0, 0), school_lbl, font=f_school)
    dr.text((W - 40 - (sb[2] - sb[0]), 35), school_lbl, font=f_school, fill=chalk_y)
    dr.line((36, 72, W - 36, 72), fill=chalk_dim, width=2)

    # Main lesson title in crisp chalk calligraphy
    lesson_title = "Bài học: Quần đảo Trường Sa thân yêu của Tổ quốc"
    f_title = fit_font(dr, lesson_title, FONT_SERIF_BOLD, W - 90, 36, 22)
    draw_centered(dr, W * 0.5, 108, lesson_title, f_title, chalk_y, shadow=(10, 34, 22), shadow_off=(2, 2))
    dr.line((135, 134, W - 135, 134), fill=chalk_y, width=2)

    # Left half: Reading + Math exercises
    f_sec = load_font(FONT_BOLD, 24)
    f_body = load_font(FONT_REG, 22)
    f_poem = load_font(FONT_SERIF_ITAL, 24)

    dr.text((44, 154), "I. Tập đọc:  Biển đảo quê hương", font=f_sec, fill=chalk_c)
    dr.text((68, 190), '"Trường Sa ơi, biển xanh cát trắng,', font=f_poem, fill=chalk_w)
    dr.text((76, 222), 'Bàng Vuông nở hoa thơm ngát đảo xa.', font=f_poem, fill=chalk_w)
    dr.text((76, 254), 'Em chăm ngoan, yêu chú bộ đội Hải quân!"', font=f_poem, fill=chalk_w)

    dr.text((44, 304), "II. Toán học vui:", font=f_sec, fill=chalk_p)
    dr.text((68, 342), "•  24 + 18 = 42          •  15 × 4 = 60", font=f_body, fill=chalk_w)
    dr.text((68, 378), "•  120 : 6 = 20          •  Chu vi: P = (a + b) × 2", font=f_body, fill=chalk_w)
    dr.text((44, 434), "Ghi nhớ: Hoàng Sa – Trường Sa là máu thịt Việt Nam!", font=load_font(FONT_BOLD, 21), fill=chalk_y)

    # Vertical dotted chalk divider
    for dy in range(152, 468, 18):
        dr.line((612, dy, 612, min(dy + 9, 468)), fill=(150, 185, 162), width=2)

    # Right half: Charming neat chalk drawing of Truong Sa Island!
    draw_centered(dr, 805, 168, "Đảo Trường Sa Lớn", load_font(FONT_SERIF_BOLD, 23), chalk_c)

    # Chalk sun with rays
    sun_x, sun_y = 928, 222
    dr.ellipse((sun_x - 22, sun_y - 22, sun_x + 22, sun_y + 22), outline=chalk_y, width=3)
    for ri in range(8):
        a = ri * math.pi / 4.0
        dr.line(
            (sun_x + math.cos(a) * 28, sun_y + math.sin(a) * 28, sun_x + math.cos(a) * 40, sun_y + math.sin(a) * 40),
            fill=chalk_y,
            width=2,
        )

    # Seagull V-strokes
    for gx, gy in [(672, 224), (708, 206), (748, 232)]:
        dr.arc((gx - 14, gy - 8, gx, gy + 8), 190, 350, fill=chalk_w, width=2)
        dr.arc((gx, gy - 8, gx + 14, gy + 8), 190, 350, fill=chalk_w, width=2)

    # Island mound
    dr.arc((646, 326, 956, 444), 188, 352, fill=chalk_w, width=4)
    dr.line((648, 384, 954, 384), fill=chalk_c, width=3)

    # Sovereignty Flagpole & Flag on island center
    dr.line((786, 336, 786, 236), fill=chalk_w, width=4)
    dr.polygon([(786, 238), (854, 244), (848, 282), (786, 278)], outline=chalk_p, width=3)
    dr.polygon(star_poly(818, 260, 12), fill=chalk_y)

    # Little Lighthouse on right side of island
    dr.polygon([(874, 344), (882, 274), (898, 274), (906, 344)], outline=chalk_w, width=3)
    dr.rectangle((878, 260, 902, 274), outline=chalk_y, width=3)
    dr.line((880, 294, 900, 294), fill=chalk_p, width=3)
    dr.line((877, 316, 903, 316), fill=chalk_p, width=3)

    # Little Bàng Vuông / coconut tree on left side of island
    dr.line((714, 346, 718, 290), fill=chalk_w, width=4)
    dr.ellipse((688, 260, 746, 304), outline=(172, 236, 178), width=3)

    # Chalk ocean waves below island
    for row in range(2):
        wy = 412 + row * 28
        for wx in range(648, 940, 38):
            dr.arc((wx, wy - 10, wx + 38, wy + 12), 190, 350, fill=chalk_c, width=3)

    im.save(os.path.join(OUT_DIR, "school_chalkboard.png"), optimize=True)
    print("  [ART] school_chalkboard.png (1024x512)")


# ------------------------------------------------------------------------------
# 3. school_vietnam_map.png (512x768)
# ------------------------------------------------------------------------------
def gen_school_vietnam_map() -> None:
    W, H = 512, 768
    # Bathymetric East Sea ocean gradient
    y = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :]
    r = np.clip(0.24 - 0.10 * x + 0.04 * (1.0 - y), 0.0, 1.0)
    g = np.clip(0.62 - 0.14 * x + 0.06 * y, 0.0, 1.0)
    b = np.clip(0.86 - 0.08 * x + 0.03 * (1.0 - y), 0.0, 1.0)
    arr = np.stack([r, g, b], axis=-1)
    im = Image.fromarray(np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8), mode="RGB")
    dr = ImageDraw.Draw(im)

    # Subtle map graticule lines
    for gx in range(64, W, 64):
        dr.line((gx, 78, gx, H - 54), fill=(116, 182, 218), width=1)
    for gy in range(110, H - 54, 72):
        dr.line((16, gy, W - 16, gy), fill=(116, 182, 218), width=1)

    # Neighboring muted landmass silhouette on west/north so mainland Vietnam reads geographically!
    west_land = [
        (16, 78), (220, 78), (206, 118), (156, 152), (168, 224),
        (204, 294), (242, 370), (246, 466), (204, 526), (138, 562),
        (100, 616), (16, 616),
    ]
    dr.polygon(west_land, fill=(214, 210, 188), outline=(168, 162, 138))

    # Recognizable S-shaped Mainland Vietnam with vibrant regional cartographic colors
    vn_north = [
        (78, 126), (130, 100), (192, 108), (246, 128), (242, 162),
        (206, 190), (196, 228), (156, 240), (124, 214), (82, 174),
    ]
    vn_central = [
        (156, 240), (196, 228), (204, 286), (254, 344), (288, 412),
        (292, 476), (256, 514), (232, 478), (232, 404), (196, 336), (152, 282),
    ]
    vn_south = [
        (232, 478), (256, 514), (240, 560), (194, 608), (146, 658),
        (114, 646), (124, 604), (166, 566), (196, 520),
    ]
    dr.polygon(vn_north, fill=(246, 198, 110), outline=(146, 72, 34), width=3)
    dr.polygon(vn_central, fill=(244, 216, 118), outline=(146, 72, 34), width=3)
    dr.polygon(vn_south, fill=(198, 222, 124), outline=(146, 72, 34), width=3)

    # Phu Quoc Island
    dr.ellipse((98, 606, 112, 628), fill=(198, 222, 124), outline=(146, 72, 34), width=2)

    # Major Cities
    f_city = load_font(FONT_BOLD, 17)
    f_city_sm = load_font(FONT_BOLD, 15)

    # Ha Noi (Red Star)
    hn = (182, 166)
    dr.circle(hn, 10, fill=(208, 26, 26), outline=(255, 242, 180), width=2)
    dr.polygon(star_poly(hn[0], hn[1], 7.5), fill=(255, 226, 52))
    draw_centered(dr, 126, 166, "HÀ NỘI", f_city, (148, 18, 18), shadow=(255, 248, 220), shadow_off=(1, 1))

    # Da Nang
    dn = (248, 356)
    dr.circle(dn, 6, fill=(204, 34, 28), outline=(255, 255, 255), width=2)
    dr.text((132, 348), "ĐÀ NẴNG", font=f_city_sm, fill=(92, 32, 18))

    # Cam Ranh
    cr = (284, 492)
    dr.circle(cr, 5, fill=(18, 72, 146), outline=(255, 255, 255), width=2)
    dr.text((196, 486), "Cam Ranh", font=load_font(FONT_BOLD, 13), fill=(22, 64, 122))

    # TP. Ho Chi Minh
    hcm = (206, 566)
    dr.circle(hcm, 8, fill=(208, 26, 26), outline=(255, 242, 180), width=2)
    dr.text((54, 568), "TP. HỒ CHÍ MINH", font=f_city, fill=(148, 18, 18))
    dr.line((192, 574, 200, 568), fill=(148, 18, 18), width=2)

    # BIEN DONG water label
    draw_centered(dr, 368, 242, "BIỂN ĐÔNG", load_font(FONT_SERIF_BOLD, 24), (222, 246, 255), shadow=(18, 74, 118))

    # QUAN DAO HOANG SA highlighted frame & islands
    hs_box = (302, 294, 486, 404)
    dr.rounded_rectangle(hs_box, radius=10, fill=(26, 112, 174), outline=(252, 218, 66), width=3)
    hs_islands = [(344, 326), (376, 318), (414, 328), (444, 322), (362, 348), (402, 348), (434, 352)]
    for ix, iy in hs_islands:
        dr.circle((ix, iy), 5, fill=(238, 52, 38), outline=(255, 236, 120), width=1)
    draw_centered(dr, 394, 380, "QUẦN ĐẢO HOÀNG SA", load_font(FONT_BOLD, 15), (255, 242, 118), shadow=(12, 46, 82))

    # QUAN DAO TRUONG SA highlighted frame & islands (prominent!)
    ts_box = (276, 468, 490, 644)
    dr.rounded_rectangle(ts_box, radius=12, fill=(18, 96, 162), outline=(255, 218, 48), width=4)
    ts_islands = [
        (320, 504), (356, 496), (402, 502), (446, 514),
        (336, 542), (384, 546), (432, 554),
        (316, 578), (366, 586), (420, 584), (456, 576),
    ]
    for ix, iy in ts_islands:
        dr.circle((ix, iy), 5, fill=(238, 46, 36), outline=(255, 238, 128), width=1)
    # Golden star on Truong Sa Lon
    dr.circle((384, 546), 11, fill=(214, 24, 24), outline=(255, 224, 58), width=2)
    dr.polygon(star_poly(384, 546, 8), fill=(255, 228, 48))
    draw_centered(dr, 383, 616, "QUẦN ĐẢO TRƯỜNG SA", load_font(FONT_BOLD, 16), (255, 242, 92), shadow=(10, 42, 76))
    # Dashed sea route Cam Ranh -> Truong Sa Lon
    for si in range(6):
        t0 = si / 6.0
        t1 = (si + 0.55) / 6.0
        p0 = (cr[0] + (384 - cr[0]) * t0, cr[1] + (546 - cr[1]) * t0)
        p1 = (cr[0] + (384 - cr[0]) * t1, cr[1] + (546 - cr[1]) * t1)
        dr.line((p0, p1), fill=(255, 232, 110), width=2)

    # Compass Rose (top right ocean)
    cx, cy = 446, 136
    dr.circle((cx, cy), 28, fill=(22, 90, 142), outline=(248, 220, 96), width=2)
    dr.polygon([(cx, cy - 24), (cx + 7, cy), (cx, cy + 24), (cx - 7, cy)], fill=(248, 220, 96))
    dr.polygon([(cx, cy - 24), (cx + 7, cy), (cx, cy)], fill=(224, 42, 34))
    draw_centered(dr, cx, cy - 36, "B", load_font(FONT_BOLD, 14), (255, 246, 190))

    # Top Title Banner & Bottom Sovereignty Footer
    dr.rectangle((10, 10, W - 11, 74), fill=(178, 22, 24), outline=(246, 206, 56), width=4)
    draw_centered(dr, W * 0.5, 32, "BẢN ĐỒ VIỆT NAM", load_font(FONT_BOLD, 28), (255, 232, 74), shadow=(72, 8, 8))
    draw_centered(dr, W * 0.5, 58, "HÀ NỘI · TP. HỒ CHÍ MINH · HOÀNG SA · TRƯỜNG SA", load_font(FONT_BOLD, 14), (255, 248, 228))

    dr.rectangle((10, H - 52, W - 11, H - 10), fill=(18, 66, 118), outline=(246, 206, 56), width=3)
    draw_centered(dr, W * 0.5, H - 31, "CHỦ QUYỀN BIỂN ĐẢO THIÊNG LIÊNG CỦA TỔ QUỐC", load_font(FONT_BOLD, 15), (255, 242, 168))

    dr.rectangle((6, 6, W - 7, H - 7), outline=(242, 198, 54), width=5)

    im = add_subtle_sheen(im, 0.04)
    im.save(os.path.join(OUT_DIR, "school_vietnam_map.png"), optimize=True)
    print("  [ART] school_vietnam_map.png (512x768)")


# ------------------------------------------------------------------------------
# 4. school_5_dieu_bac_ho.png (512x640)
# ------------------------------------------------------------------------------
def gen_school_5_dieu_bac_ho() -> None:
    W, H = 512, 640
    im = Image.new("RGB", (W, H), (166, 20, 24))
    dr = ImageDraw.Draw(im)

    gold = (252, 214, 58)
    gold_soft = (242, 196, 72)
    cream = (255, 246, 214)
    dk_red = (104, 12, 14)

    # Ornate double crimson & gold frame
    dr.rectangle((12, 12, W - 13, H - 13), outline=gold, width=8)
    dr.rectangle((26, 26, W - 27, H - 27), outline=gold_soft, width=3)
    draw_corner_fretwork(dr, W, H, gold, pad=34, sz=32)

    # Top star medallion
    dr.circle((W * 0.5, 74), 32, fill=dk_red, outline=gold, width=3)
    dr.polygon(star_poly(W * 0.5, 74, 24), fill=gold)

    # Header titles
    draw_centered(dr, W * 0.5, 134, "5 ĐIỀU BÁC HỒ DẠY", load_font(FONT_BOLD, 34), gold, shadow=dk_red, shadow_off=(3, 3))
    draw_centered(dr, W * 0.5, 174, "THIẾU NIÊN NHI ĐỒNG", load_font(FONT_BOLD, 26), cream, shadow=dk_red, shadow_off=(2, 2))
    dr.line((64, 202, W - 64, 202), fill=gold, width=3)
    draw_lotus(dr, W * 0.5, 204, 20, gold, dk_red)

    lines = [
        "1. Yêu Tổ quốc, yêu đồng bào",
        "2. Học tập tốt, lao động tốt",
        "3. Đoàn kết tốt, kỷ luật tốt",
        "4. Giữ gìn vệ sinh thật tốt",
        "5. Khiêm tốn, thật thà, dũng cảm",
    ]
    f_line = load_font(FONT_SERIF_BOLD, 27)
    for i, text in enumerate(lines):
        ly = 256 + i * 62
        # Subtle warm dark ribbon behind each item for clarity
        dr.rounded_rectangle((46, ly - 22, W - 46, ly + 22), radius=8, fill=(142, 16, 20), outline=(206, 144, 42), width=1)
        draw_centered(dr, W * 0.5, ly, text, f_line, cream, shadow=dk_red, shadow_off=(2, 2))

    dr.line((96, 562, W - 96, 562), fill=gold_soft, width=2)
    draw_centered(dr, W * 0.5, 592, "— HỒ CHÍ MINH —", load_font(FONT_SERIF_BOLD, 24), gold, shadow=dk_red)

    im = add_subtle_sheen(im, 0.07)
    im.save(os.path.join(OUT_DIR, "school_5_dieu_bac_ho.png"), optimize=True)
    print("  [ART] school_5_dieu_bac_ho.png (512x640)")


# ------------------------------------------------------------------------------
# 5. portrait_bac_ho.png (512x640)
#    Dignified warm sepia ceremonial plaque "CHỦ TỊCH HỒ CHÍ MINH" w/ star & lotus
# ------------------------------------------------------------------------------
def gen_portrait_bac_ho() -> None:
    W, H = 512, 640
    # Rich dignified burgundy ceremonial background with warm radial light
    y = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :]
    rad = np.sqrt(((x - 0.5) * 1.4) ** 2 + ((y - 0.44) * 1.5) ** 2)
    glow = np.clip(1.0 - rad * 0.82, 0.0, 1.0)
    r = np.clip(0.38 + 0.24 * glow, 0.0, 1.0)
    g = np.clip(0.08 + 0.11 * glow, 0.0, 1.0)
    b = np.clip(0.07 + 0.05 * glow, 0.0, 1.0)
    im = Image.fromarray(np.clip(np.stack([r, g, b], axis=-1) * 255.0 + 0.5, 0, 255).astype(np.uint8), mode="RGB")
    dr = ImageDraw.Draw(im)

    gold = (248, 210, 74)
    gold_dk = (176, 128, 34)
    sepia_bg = (232, 212, 176)
    sepia_mid = (168, 134, 92)
    sepia_dk = (82, 54, 34)
    cream = (255, 246, 222)

    # Ornate ceremonial golden frame
    dr.rectangle((14, 14, W - 15, H - 15), outline=gold, width=8)
    dr.rectangle((28, 28, W - 29, H - 29), outline=gold_dk, width=3)
    draw_corner_fretwork(dr, W, H, gold, pad=36, sz=30)

    # Top radiant golden star
    dr.polygon(star_poly(W * 0.5, 76, 30), fill=gold, outline=gold_dk)

    # Central warm archival sepia oval medallion (strictly clipped inside oval mask!)
    ox0, oy0, ox1, oy1 = 104, 118, W - 104, 456
    dr.ellipse((ox0 - 11, oy0 - 11, ox1 + 11, oy1 + 11), fill=gold_dk, outline=gold, width=4)

    medal = Image.new("RGB", (W, H), sepia_bg)
    mdr = ImageDraw.Draw(medal)
    cx = W * 0.5
    cy_m = (oy0 + oy1) * 0.5

    # Warm archival sepia dawn sunburst rays inside medallion
    mdr.ellipse((ox0, oy0, ox1, oy1), fill=(224, 200, 158))
    mdr.ellipse((ox0 + 18, oy0 + 18, ox1 - 18, oy1 - 18), fill=(238, 218, 180))
    for ri in range(24):
        ang = ri * (math.pi * 2.0 / 24.0)
        ang2 = ang + (math.pi / 24.0)
        pts = [
            (cx, cy_m - 12),
            (cx + math.cos(ang) * 210, cy_m - 12 + math.sin(ang) * 210),
            (cx + math.cos(ang2) * 210, cy_m - 12 + math.sin(ang2) * 210),
        ]
        mdr.polygon(pts, fill=(246, 232, 200))
    mdr.ellipse((cx - 94, cy_m - 106, cx + 94, cy_m + 82), fill=(248, 238, 214))

    # Dignified monochrome warm bronze-sepia ceremonial relief portrait inside oval
    # Clean golden radial inner wreath ring (well clear of shoulders)
    mdr.ellipse((ox0 + 14, oy0 + 14, ox1 - 14, oy1 - 14), outline=(196, 152, 62), width=3)

    # Smooth classical warm-bronze bust silhouette (no detached shapes, purely dignified sculptural relief)
    # Rounded tunic shoulders
    mdr.ellipse((cx - 122, 338, cx + 122, 520), fill=(104, 68, 40), outline=(74, 46, 26), width=2)
    mdr.ellipse((cx - 98, 346, cx + 98, 492), fill=(118, 80, 48))
    # High mandarin collar & central tunic line
    mdr.rounded_rectangle((cx - 28, 326, cx + 28, 366), radius=10, fill=(130, 90, 56), outline=(74, 46, 26), width=2)
    mdr.line((cx, 366, cx, 456), fill=(74, 46, 26), width=3)
    for by in (388, 416, 442):
        mdr.circle((cx, by), 4, fill=(176, 134, 82))
    # Neck
    mdr.rounded_rectangle((cx - 20, 300, cx + 20, 340), radius=8, fill=(128, 88, 56))
    # Classic sculptural bust head silhouette (warm bronze-sepia monochrome, soft upper lighting)
    mdr.ellipse((cx - 46, 192, cx + 46, 312), fill=(118, 78, 48), outline=(74, 46, 26), width=2)
    # Soft warm-lit crown/forehead gradient ellipses
    mdr.ellipse((cx - 38, 198, cx + 38, 272), fill=(136, 94, 58))
    mdr.ellipse((cx - 30, 202, cx + 30, 250), fill=(154, 112, 72))
    # Subtle warm-gold sculpted beard contour integrated smoothly into jaw
    mdr.polygon([(cx - 18, 298), (cx + 18, 298), (cx + 11, 332), (cx, 342), (cx - 11, 332)], fill=(166, 132, 96))

    # Strict oval alpha clip mask -> composite onto plaque!
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).ellipse((ox0, oy0, ox1, oy1), fill=255)
    im.paste(medal, (0, 0), mask)
    dr = ImageDraw.Draw(im)
    dr.ellipse((ox0 - 3, oy0 - 3, ox1 + 3, oy1 + 3), outline=gold, width=7)
    dr.ellipse((ox0 + 4, oy0 + 4, ox1 - 4, oy1 - 4), outline=gold_dk, width=2)

    # Lotus emblems flanking bottom of oval
    draw_lotus(dr, 86, 444, 28, gold, (124, 24, 18))
    draw_lotus(dr, W - 86, 444, 28, gold, (124, 24, 18))
    draw_lotus(dr, W * 0.5, 468, 26, gold, (124, 24, 18))

    # Ceremonial Nameplate
    dr.rounded_rectangle((48, 502, W - 48, 598), radius=10, fill=(112, 14, 16), outline=gold, width=3)
    draw_centered(dr, W * 0.5, 530, "CHỦ TỊCH HỒ CHÍ MINH", load_font(FONT_SERIF_BOLD, 30), gold, shadow=(46, 6, 6))
    draw_centered(dr, W * 0.5, 560, "(1890 – 1969)", load_font(FONT_SERIF_BOLD, 20), cream)
    draw_centered(dr, W * 0.5, 584, '"Không có gì quý hơn độc lập, tự do"', load_font(FONT_SERIF_ITAL, 17), (246, 224, 162))

    im = add_subtle_sheen(im, 0.05)
    im.save(os.path.join(OUT_DIR, "portrait_bac_ho.png"), optimize=True)
    print("  [ART] portrait_bac_ho.png (512x640)")


# ------------------------------------------------------------------------------
# 6. family_altar_scroll.png (512x512)
#    Respectful Vietnamese ancestral plaque "ĐỨC LƯU QUANG" + framed family keepsake
# ------------------------------------------------------------------------------
def gen_family_altar_scroll() -> None:
    W, H = 512, 512
    im = Image.new("RGB", (W, H), (118, 16, 20))
    dr = ImageDraw.Draw(im)

    gold = (248, 206, 62)
    gold_dk = (176, 130, 34)
    cream = (252, 238, 198)
    lacquer_dk = (72, 10, 12)

    # Outer carved lacquer & gold border
    dr.rectangle((10, 10, W - 11, H - 11), outline=gold, width=8)
    dr.rectangle((24, 24, W - 25, H - 25), outline=gold_dk, width=3)
    draw_corner_fretwork(dr, W, H, gold, pad=32, sz=28)

    # Upper Hoanh Phi calligraphy board: "ĐỨC LƯU QUANG"
    dr.rounded_rectangle((36, 40, W - 36, 214), radius=10, fill=(142, 18, 22), outline=gold, width=4)
    dr.rounded_rectangle((46, 50, W - 46, 204), radius=6, outline=gold_dk, width=2)
    draw_centered(dr, W * 0.5, 110, "ĐỨC LƯU QUANG", load_font(FONT_SERIF_BOLD, 48), gold, shadow=lacquer_dk, shadow_off=(3, 3))
    dr.line((96, 152, W - 96, 152), fill=gold_dk, width=2)
    draw_centered(dr, W * 0.5, 178, "Uống Nước Nhớ Nguồn · Gia Phong Trường Tồn", load_font(FONT_SERIF_ITAL, 19), cream)

    # Lower framed ancestral family keepsake portrait flanked by golden lotuses
    draw_lotus(dr, 92, 358, 34, gold, lacquer_dk)
    draw_lotus(dr, W - 92, 358, 34, gold, lacquer_dk)

    fx0, fy0, fx1, fy1 = 148, 236, W - 148, 468
    dr.rounded_rectangle((fx0 - 8, fy0 - 8, fx1 + 8, fy1 + 8), radius=8, fill=gold_dk, outline=gold, width=4)
    dr.rectangle((fx0, fy0, fx1, fy1), fill=(242, 228, 198), outline=(146, 112, 68), width=2)
    # Inner archival sepia oval portrait matte (classic Vietnamese family keepsake frame!)
    ox0, oy0, ox1, oy1 = fx0 + 18, fy0 + 14, fx1 - 18, fy1 - 44
    portrait = Image.new("RGB", (W, H), (228, 208, 172))
    pdr = ImageDraw.Draw(portrait)
    pdr.rectangle((ox0, oy0, ox1, oy0 + 106), fill=(238, 218, 180))
    pdr.ellipse((W * 0.5 - 42, oy0 + 42, W * 0.5 + 42, oy0 + 126), fill=(250, 238, 204))
    pdr.rectangle((ox0, oy0 + 104, ox1, oy1), fill=(176, 150, 118))
    # Softly rounded respectful elder couple silhouettes inside matte
    for px, rh, sw in [(W * 0.5 - 38, 21, 44), (W * 0.5 + 38, 19, 40)]:
        pdr.ellipse((px - sw, oy0 + 96, px + sw, oy1 + 48), fill=(86, 58, 38), outline=(58, 36, 22), width=2)
        pdr.rounded_rectangle((px - 10, oy0 + 82, px + 10, oy0 + 106), radius=4, fill=(104, 72, 48))
        pdr.ellipse((px - rh, oy0 + 46, px + rh, oy0 + 46 + rh * 2.15), fill=(94, 64, 42), outline=(58, 36, 22), width=2)
        pdr.ellipse((px - rh * 0.68, oy0 + 52, px + rh * 0.68, oy0 + 76), fill=(116, 82, 54))
    pmask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(pmask).ellipse((ox0, oy0, ox1, oy1), fill=255)
    im.paste(portrait, (0, 0), pmask)
    dr = ImageDraw.Draw(im)
    dr.ellipse((ox0, oy0, ox1, oy1), outline=gold_dk, width=4)
    dr.rounded_rectangle((fx0 + 18, fy1 - 36, fx1 - 18, fy1 - 8), radius=4, fill=(122, 18, 22), outline=gold_dk, width=2)
    draw_centered(dr, W * 0.5, fy1 - 22, "Kính Nhớ Tổ Tiên", load_font(FONT_SERIF_BOLD, 17), gold)

    im = add_subtle_sheen(im, 0.06)
    im.save(os.path.join(OUT_DIR, "family_altar_scroll.png"), optimize=True)
    print("  [ART] family_altar_scroll.png (512x512)")


# ------------------------------------------------------------------------------
# 7. cafe_menu_board.png (1024x512)
# ------------------------------------------------------------------------------
def gen_cafe_menu_board() -> None:
    W, H = 1024, 512
    # Warm dark wood frame + matte dark espresso chalkboard
    im = Image.new("RGB", (W, H), (66, 38, 20))
    dr = ImageDraw.Draw(im)

    dr.rectangle((18, 18, W - 19, H - 19), fill=(28, 33, 35), outline=(196, 146, 68), width=4)
    dr.rectangle((28, 28, W - 29, H - 29), outline=(112, 92, 62), width=2)

    gold = (248, 206, 86)
    cream = (248, 242, 224)
    mint = (158, 228, 198)
    amber = (246, 174, 88)

    # Header
    title = "QUÁN NƯỚC QUÂN DÂN TRƯỜNG SA"
    draw_centered(dr, W * 0.5, 68, title, fit_font(dr, title, FONT_BOLD, 780, 40, 24), gold, shadow=(12, 12, 12))
    draw_centered(dr, W * 0.5, 108, "Cà Phê Phin · Trà Đá · Nước Dừa Tươi · Bánh Kẹo Đất Liền", load_font(FONT_SERIF_ITAL, 23), mint)
    dr.line((68, 134, W - 68, 134), fill=gold, width=3)

    # Coffee cup chalk icon (left header) & Coconut icon (right header)
    # Left coffee phin cup
    dr.rounded_rectangle((68, 54, 118, 96), radius=8, outline=amber, width=4)
    dr.arc((106, 60, 132, 88), -75, 75, fill=amber, width=4)
    dr.line((58, 100, 128, 100), fill=amber, width=4)
    for sx in (80, 94, 108):
        dr.line((sx, 48, sx + 5, 34), fill=cream, width=3)

    # Right coconut drink icon
    dr.circle((W - 92, 82), 24, outline=mint, width=4)
    dr.line((W - 92, 64, W - 74, 38), fill=amber, width=4)
    dr.ellipse((W - 108, 66, W - 76, 78), outline=cream, width=2)

    # Column divider
    dr.line((W * 0.5, 152, W * 0.5, H - 64), fill=(120, 110, 88), width=2)

    f_col = load_font(FONT_BOLD, 24)
    f_item = load_font(FONT_REG, 22)
    f_price = load_font(FONT_BOLD, 22)

    # Left column: Drinks
    dr.text((58, 154), "ĐỒ UỐNG GIẢI KHÁT", font=f_col, fill=amber)
    drinks = [
        ("• Cà Phê Phin Sữa Đá", "15.000đ"),
        ("• Cà Phê Đen Đá Phin", "12.000đ"),
        ("• Trà Đá / Trà Chanh", "5.000đ"),
        ("• Nước Dừa Tươi Đảo", "15.000đ"),
        ("• Sữa Đậu Nành Nóng", "10.000đ"),
    ]
    for i, (name, price) in enumerate(drinks):
        y = 198 + i * 48
        dr.text((58, y), name, font=f_item, fill=cream)
        dr.text((386, y), price, font=f_price, fill=gold)

    # Right column: Snacks & Mainland Groceries
    dr.text((W * 0.5 + 36, 154), "TẠP HÓA & ĐẶC SẢN", font=f_col, fill=mint)
    goods = [
        ("• Bánh Kẹo Đất Liền", "Đủ loại"),
        ("• Trà Sen · Hướng Dương", "10.000đ"),
        ("• Mì Tôm · Sữa Tươi", "Giá bình ổn"),
        ("• Khô Mực Nướng Biển", "Đặc sản"),
        ("• Giao lưu Guitar tối", "Miễn phí!"),
    ]
    for i, (name, price) in enumerate(goods):
        y = 198 + i * 48
        dr.text((W * 0.5 + 36, y), name, font=f_item, fill=cream)
        dr.text((W - 168, y), price, font=f_price, fill=mint if i == 4 else gold)

    # Warm footer strip
    dr.rounded_rectangle((56, H - 62, W - 56, H - 34), radius=6, fill=(58, 42, 26), outline=gold, width=2)
    draw_centered(dr, W * 0.5, H - 48, "Chào mừng cán bộ chiến sĩ, ngư dân & bà con thị trấn Trường Sa!", load_font(FONT_BOLD, 19), cream)

    im = add_subtle_sheen(im, 0.05)
    im.save(os.path.join(OUT_DIR, "cafe_menu_board.png"), optimize=True)
    print("  [ART] cafe_menu_board.png (1024x512)")


# ------------------------------------------------------------------------------
# 8. seafood_price_board.png (1024x512)
# ------------------------------------------------------------------------------
def gen_seafood_price_board() -> None:
    W, H = 1024, 512
    im = Image.new("RGB", (W, H), (240, 246, 250))
    dr = ImageDraw.Draw(im)

    navy = (16, 58, 102)
    ocean = (26, 112, 164)
    gold = (248, 206, 58)
    white = (250, 252, 255)
    ink = (20, 44, 68)
    emerald = (18, 124, 78)

    # Outer maritime blue border
    dr.rectangle((0, 0, W - 1, H - 1), outline=navy, width=14)
    # Navy header band
    dr.rectangle((10, 10, W - 11, 122), fill=navy)
    dr.line((14, 122, W - 14, 122), fill=gold, width=5)

    # Decorative maritime anchor emblems left/right
    for ax in (72, W - 72):
        dr.ellipse((ax - 10, 32, ax + 10, 52), outline=gold, width=4)
        dr.line((ax, 52, ax, 96), fill=gold, width=4)
        dr.line((ax - 20, 66, ax + 20, 66), fill=gold, width=4)
        dr.arc((ax - 28, 60, ax + 28, 100), 15, 165, fill=gold, width=4)

    hdr = "TRẠM THU MUA HẢI SẢN ÂU TÀU TRƯỜNG SA"
    draw_centered(dr, W * 0.5, 52, hdr, fit_font(dr, hdr, FONT_BOLD, 820, 36, 22), gold, shadow=(8, 22, 42))
    draw_centered(dr, W * 0.5, 94, "Cá Ngừ Đại Dương · Mực Nang · Cá Hồng · Đá Lạnh & Nước Ngọt", load_font(FONT_BOLD, 21), white)

    # Table column header bar
    dr.rectangle((28, 138, W - 28, 180), fill=ocean)
    f_th = load_font(FONT_BOLD, 20)
    dr.text((46, 148), "LOẠI HẢI SẢN / DỊCH VỤ", font=f_th, fill=white)
    dr.text((454, 148), "TIÊU CHUẨN", font=f_th, fill=white)
    dr.text((680, 148), "THU MUA & HỖ TRỢ", font=f_th, fill=gold)

    rows = [
        ("1. Cá Ngừ Đại Dương (Vây vàng)", "Loại 1 (> 30 kg)", "420 kg · Thu mua giá cao", ink),
        ("2. Mực Nang & Mực Ống Trường Sa", "Tươi ướp đá xay", "185 kg · Giao tàu HQ-561", ink),
        ("3. Cá Hồng · Cá Thu · Cá Mú Đỏ", "Tươi sống Âu tàu", "315 kg · Đạt chuẩn xuất cảng", ink),
        ("4. Đá Cây Lạnh & Nước Ngọt RO", "Hậu cần nghề cá", "MIỄN PHÍ 100% NGƯ DÂN", emerald),
    ]
    f_row = load_font(FONT_BOLD, 22)
    f_sub = load_font(FONT_REG, 21)
    for i, (col1, col2, col3, c3) in enumerate(rows):
        y0 = 186 + i * 64
        bg_row = (226, 238, 246) if i % 2 == 0 else (246, 250, 252)
        if i == 3:
            bg_row = (224, 244, 234)
        dr.rectangle((28, y0, W - 28, y0 + 58), fill=bg_row, outline=(176, 202, 220), width=1)
        dr.text((46, y0 + 16), col1, font=f_row, fill=ink)
        dr.text((454, y0 + 17), col2, font=f_sub, fill=(44, 72, 98))
        dr.text((680, y0 + 16), col3, font=f_row, fill=c3)

    # Bottom footer banner
    dr.rectangle((14, H - 56, W - 14, H - 14), fill=navy)
    draw_centered(
        dr,
        W * 0.5,
        H - 35,
        "Âu Tàu Hậu Cần Nghề Cá Trường Sa · Tiếp nhận tàu cá KH-901, BD-942, QNg-918, BTh-966",
        load_font(FONT_BOLD, 18),
        (234, 246, 255),
    )

    im = add_subtle_sheen(im, 0.03)
    im.save(os.path.join(OUT_DIR, "seafood_price_board.png"), optimize=True)
    print("  [ART] seafood_price_board.png (1024x512)")


# ------------------------------------------------------------------------------
# 9. truong_sa_calendar.png (512x640)
#    Classic Vietnamese red-gold tear-off wall calendar ("LỊCH TRƯỜNG SA")
# ------------------------------------------------------------------------------
def gen_truong_sa_calendar() -> None:
    W, H = 512, 640
    im = Image.new("RGB", (W, H), (176, 22, 24))
    dr = ImageDraw.Draw(im)

    gold = (252, 212, 56)
    gold_dk = (184, 134, 34)
    cream = (255, 248, 228)
    red_dk = (118, 12, 14)

    # Lucky red calendar board with ornate gold double border
    dr.rectangle((12, 12, W - 13, H - 13), outline=gold, width=7)
    dr.rectangle((24, 24, W - 25, H - 25), outline=gold_dk, width=2)
    draw_corner_fretwork(dr, W, H, gold, pad=30, sz=24)

    # Top Golden Header
    draw_centered(dr, W * 0.5, 58, "LỊCH TRƯỜNG SA", load_font(FONT_SERIF_BOLD, 34), gold, shadow=red_dk, shadow_off=(2, 2))
    draw_centered(dr, W * 0.5, 92, "XUÂN AN KHANG · BIỂN ĐẢO THANH BÌNH", load_font(FONT_BOLD, 16), cream)

    # Scenic Truong Sa Sunrise Painting Panel
    px0, py0, px1, py1 = 44, 114, W - 44, 314
    dr.rectangle((px0 - 4, py0 - 4, px1 + 4, py1 + 4), outline=gold, width=4)
    # Sky gradient bands
    sky_bands = [(250, 148, 72), (252, 186, 98), (252, 224, 144), (110, 192, 226)]
    bh = (py1 - py0 - 70) // len(sky_bands)
    for idx, col in enumerate(sky_bands):
        dr.rectangle((px0, py0 + idx * bh, px1, py0 + (idx + 1) * bh + 2), fill=col)
    # Golden rising sun
    dr.circle((W * 0.5, py0 + 114), 38, fill=(255, 244, 168))
    dr.circle((W * 0.5, py0 + 114), 28, fill=(255, 250, 214))
    # Turquoise ocean
    dr.rectangle((px0, py0 + 116, px1, py1), fill=(26, 134, 174))
    for wy in (py0 + 138, py0 + 162, py0 + 184):
        dr.line((px0 + 36, wy, px1 - 36, wy), fill=(146, 220, 238), width=3)
    # Island silhouette with red flag & lighthouse
    dr.polygon([(px0 + 18, py0 + 128), (px0 + 110, py0 + 106), (px0 + 230, py0 + 108), (px0 + 300, py0 + 128)], fill=(38, 108, 66))
    dr.line((px0 + 148, py0 + 112, px0 + 148, py0 + 52), fill=(246, 246, 244), width=4)
    dr.rectangle((px0 + 148, py0 + 54, px0 + 198, py0 + 82), fill=(214, 24, 24))
    dr.polygon(star_poly(px0 + 173, py0 + 68, 9), fill=gold)
    # Lighthouse silhouette
    dr.polygon([(px1 - 92, py0 + 120), (px1 - 84, py0 + 58), (px1 - 70, py0 + 58), (px1 - 62, py0 + 120)], fill=(244, 244, 240))
    dr.rectangle((px1 - 86, py0 + 74, px1 - 68, py0 + 88), fill=(208, 34, 28))

    # Tear-off Daily Paper Block (Bloc Lich)
    bx0, by0, bx1, by1 = 68, 342, W - 68, 602
    # Paper stack shadow & gold metal binding bar
    dr.rectangle((bx0 + 6, by0 + 8, bx1 + 6, by1 + 6), fill=red_dk)
    dr.rectangle((bx0, by0, bx1, by1), fill=(252, 250, 244), outline=(188, 174, 152), width=3)
    dr.rounded_rectangle((bx0 - 6, by0 - 12, bx1 + 6, by0 + 16), radius=5, fill=gold, outline=gold_dk, width=2)
    for rx in (bx0 + 60, bx1 - 60):
        dr.circle((rx, by0 + 2), 6, fill=red_dk)

    # Month header inside bloc
    dr.rectangle((bx0 + 14, by0 + 24, bx1 - 14, by0 + 64), fill=(192, 24, 26))
    draw_centered(dr, W * 0.5, by0 + 44, "THÁNG 5  ·  NĂM 2025", load_font(FONT_BOLD, 22), cream)

    # Giant crisp lucky red calendar day number
    draw_centered(dr, W * 0.5, by0 + 134, "19", load_font(FONT_BOLD, 112), (206, 22, 24), shadow=(232, 212, 200), shadow_off=(3, 3))

    # Day of week & lunar date
    dr.line((bx0 + 28, by0 + 198, bx1 - 28, by0 + 198), fill=(208, 176, 134), width=2)
    draw_centered(dr, W * 0.5, by0 + 216, "THỨ HAI  ·  22/4 ÂM LỊCH", load_font(FONT_BOLD, 18), (32, 58, 96))
    draw_centered(dr, W * 0.5, by0 + 242, '"Vì biển đảo quê hương thân yêu"', load_font(FONT_SERIF_ITAL, 17), (146, 36, 28))

    im = add_subtle_sheen(im, 0.05)
    im.save(os.path.join(OUT_DIR, "truong_sa_calendar.png"), optimize=True)
    print("  [ART] truong_sa_calendar.png (512x640)")


def main() -> None:
    ensure_dir(OUT_DIR)
    print(f"Generating 9 Phase 4 civilian/public interior textures in {OUT_DIR} ...")
    gen_vietnam_tile_hoa()
    gen_school_chalkboard()
    gen_school_vietnam_map()
    gen_school_5_dieu_bac_ho()
    gen_portrait_bac_ho()
    gen_family_altar_scroll()
    gen_cafe_menu_board()
    gen_seafood_price_board()
    gen_truong_sa_calendar()
    print("All 9 Phase 4 interior textures generated successfully!")


if __name__ == "__main__":
    main()
