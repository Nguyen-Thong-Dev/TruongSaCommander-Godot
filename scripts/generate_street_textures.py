#!/usr/bin/env python3
"""
V2.0 Phase 3 — Truong Sa Island Street Propaganda & Bulletin Board Poster Generator
Generates 2 crisp 1024x512 Vietnamese coastal propaganda / sovereignty bulletin board
poster textures in assets/textures/street/ using 2x supersampling + LANCZOS filtering.

Outputs:
  - assets/textures/street/poster_truong_sa_1.png
  - assets/textures/street/poster_truong_sa_2.png
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = r"C:\TruongSaCommander_Godot4\assets\textures\street"
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"
FONT_SERIF_BOLD = r"C:\Windows\Fonts\timesbd.ttf"


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def star_polygon(cx: float, cy: float, outer_r: float, inner_ratio: float = 0.382) -> list[tuple[float, float]]:
    pts: list[tuple[float, float]] = []
    inner_r = outer_r * inner_ratio
    for i in range(10):
        ang = math.radians(-90.0 + i * 36.0)
        r = outer_r if (i % 2 == 0) else inner_r
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int],
    shadow: tuple[int, int, int] = (58, 8, 8),
    shadow_offset: int = 4,
    stroke_width: int = 0,
    stroke_fill: tuple[int, int, int] | None = None,
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font, stroke_width=stroke_width)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    tx = cx - tw * 0.5 - bbox[0]
    ty = cy - th * 0.5 - bbox[1]
    if shadow_offset > 0:
        draw.text((tx + shadow_offset, ty + shadow_offset), text, font=font, fill=shadow)
    if stroke_width > 0 and stroke_fill is not None:
        draw.text((tx, ty), text, font=font, fill=fill, stroke_width=stroke_width, stroke_fill=stroke_fill)
    else:
        draw.text((tx, ty), text, font=font, fill=fill)


def fit_font(font_path: str, text: str, max_width: float, start_size: int, min_size: int = 24) -> ImageFont.FreeTypeFont:
    tmp = Image.new("RGB", (16, 16))
    dr = ImageDraw.Draw(tmp)
    for sz in range(start_size, min_size - 1, -2):
        f = ImageFont.truetype(font_path, sz)
        bb = dr.textbbox((0, 0), text, font=f)
        if (bb[2] - bb[0]) <= max_width:
            return f
    return ImageFont.truetype(font_path, min_size)


def draw_ornate_border(
    draw: ImageDraw.ImageDraw,
    w: int,
    h: int,
    gold: tuple[int, int, int],
    inner_gold: tuple[int, int, int],
) -> None:
    draw.rectangle((18, 18, w - 19, h - 19), outline=gold, width=12)
    draw.rectangle((42, 42, w - 43, h - 43), outline=inner_gold, width=4)

    c_len = 52
    c_pad = 30
    corners = [
        (c_pad, c_pad, 1, 1),
        (w - c_pad, c_pad, -1, 1),
        (c_pad, h - c_pad, 1, -1),
        (w - c_pad, h - c_pad, -1, -1),
    ]
    for cx, cy, sx, sy in corners:
        draw.line((cx, cy, cx + sx * c_len, cy), fill=gold, width=8)
        draw.line((cx, cy, cx, cy + sy * c_len), fill=gold, width=8)
        draw.ellipse((cx + sx * 18 - 7, cy + sy * 18 - 7, cx + sx * 18 + 7, cy + sy * 18 + 7), fill=gold)


def draw_wave_band(
    draw: ImageDraw.ImageDraw,
    w: int,
    h: int,
    base_y: float,
    amp: float,
    freq: float,
    phase: float,
    fill: tuple[int, int, int],
    crest_color: tuple[int, int, int] | None = None,
    crest_width: int = 6,
) -> None:
    pts: list[tuple[float, float]] = [(0.0, float(h))]
    top_pts: list[tuple[float, float]] = []
    steps = 160
    for i in range(steps + 1):
        u = i / float(steps)
        x = u * w
        y = (
            base_y
            + math.sin(u * freq * math.tau + phase) * amp
            + math.cos(u * freq * 1.9 * math.tau + phase * 0.7) * (amp * 0.28)
        )
        pts.append((x, y))
        top_pts.append((x, y))
    pts.append((float(w), float(h)))
    draw.polygon(pts, fill=fill)
    if crest_color is not None:
        draw.line(top_pts, fill=crest_color, width=crest_width)


def apply_enamel_finish(img: Image.Image, seed: int) -> Image.Image:
    """Adds subtle outdoor printed enamel grain + gentle vignette for authentic coastal signage."""
    arr = np.asarray(img, dtype=np.float32) / 255.0
    h, w, _ = arr.shape
    rng = np.random.default_rng(seed)
    grain = (rng.random((h, w, 1), dtype=np.float32) - 0.5) * 0.024

    yy, xx = np.meshgrid(
        np.linspace(-1.0, 1.0, h, dtype=np.float32),
        np.linspace(-1.0, 1.0, w, dtype=np.float32),
        indexing="ij",
    )
    vignette = 1.0 - 0.08 * (xx * xx * 0.65 + yy * yy * 0.85)
    sheen = 1.0 + 0.04 * np.clip(1.0 - (yy + 1.0) * 0.55, 0.0, 1.0)
    arr = np.clip((arr + grain) * vignette[..., None] * sheen[..., None], 0.0, 1.0)
    return Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), mode="RGB")


def generate_poster_1() -> str:
    """
    poster_truong_sa_1.png (1024x512):
    Red & gold heroic Vietnamese poster:
      "TRƯỜNG SA VÌ CẢ NƯỚC — CẢ NƯỚC VÌ TRƯỜNG SA"
    with golden star, soft sunburst & lighthouse beams, stylized waves, lighthouse & sovereignty stele.
    """
    W, H = 2048, 1024
    yy, xx = np.meshgrid(
        np.linspace(0.0, 1.0, H, dtype=np.float32),
        np.linspace(0.0, 1.0, W, dtype=np.float32),
        indexing="ij",
    )

    # Rich heroic crimson radial glow background + soft golden sunburst
    cx_n, cy_n = 0.50, 0.36
    dist = np.sqrt(((xx - cx_n) * 1.45) ** 2 + ((yy - cy_n) * 1.05) ** 2)
    glow = np.clip(1.0 - dist * 0.78, 0.0, 1.0)
    ang = np.arctan2(yy - cy_n, (xx - cx_n) * (W / float(H)))
    rays = (np.clip(np.cos(ang * 16.0), 0.0, 1.0) ** 3) * glow * 0.22

    # Soft feathered golden lighthouse beams baked cleanly into background radiance!
    lh_x = 188.0
    lh_base_y = H * 0.74
    lantern_y = lh_base_y - 318.0
    dx_lh = xx * W - lh_x
    dy_lh = yy * H - lantern_y
    r_lh = np.sqrt(dx_lh * dx_lh + dy_lh * dy_lh)
    # Two horizontal fanning cones angling slightly upward
    beam_ang = np.arctan2(dy_lh, dx_lh)
    cone_r = np.exp(-((beam_ang + 0.14) / 0.22) ** 2) * np.exp(-r_lh / 270.0) * (dx_lh > 0)
    cone_l = np.exp(-((np.abs(beam_ang) - math.pi + 0.12) / 0.22) ** 2) * np.exp(-r_lh / 160.0) * (dx_lh < 0)
    lh_halo = np.exp(-((r_lh / 68.0) ** 2)) * 0.45
    lh_glow = np.clip((cone_r + cone_l) * 0.55 + lh_halo, 0.0, 1.0)

    bg = np.zeros((H, W, 3), dtype=np.float32)
    bg[..., 0] = np.clip(0.58 + 0.28 * glow + rays * 0.34 + lh_glow * 0.48, 0.0, 1.0)
    bg[..., 1] = np.clip(0.06 + 0.10 * glow + rays * 0.28 + lh_glow * 0.44, 0.0, 1.0)
    bg[..., 2] = np.clip(0.05 + 0.04 * glow + rays * 0.04 + lh_glow * 0.12, 0.0, 1.0)

    img = Image.fromarray((bg * 255.0).astype(np.uint8), mode="RGB")
    draw = ImageDraw.Draw(img)

    gold = (252, 214, 42)
    bright_gold = (255, 232, 82)
    cream = (255, 246, 214)
    deep_red = (132, 16, 14)

    # Stylized lower ocean waves
    draw_wave_band(draw, W, H, H * 0.72, 22.0, 2.2, 0.4, (14, 66, 118), (112, 206, 235), 8)
    draw_wave_band(draw, W, H, H * 0.79, 18.0, 2.8, 1.7, (10, 48, 94), (205, 238, 250), 6)
    draw_wave_band(draw, W, H, H * 0.88, 14.0, 3.2, 3.0, (8, 34, 72), (242, 212, 88), 4)

    # Left landmark: Truong Sa 30m Lighthouse (cleanly inside left margin)
    draw.rectangle((lh_x - 54, lh_base_y - 46, lh_x + 54, lh_base_y + 18), fill=(242, 232, 206), outline=deep_red, width=4)
    bands = 5
    tower_h = 240.0
    for bi in range(bands):
        t0 = bi / float(bands)
        t1 = (bi + 1) / float(bands)
        y0 = lh_base_y - 46 - t0 * tower_h
        y1 = lh_base_y - 46 - t1 * tower_h
        r0 = 36.0 * (1.0 - 0.38 * t0)
        r1 = 36.0 * (1.0 - 0.38 * t1)
        col = (246, 240, 224) if (bi % 2 == 0) else (196, 26, 22)
        draw.polygon([(lh_x - r0, y0), (lh_x + r0, y0), (lh_x + r1, y1), (lh_x - r1, y1)], fill=col)
    gy = lh_base_y - 46 - tower_h
    draw.rectangle((lh_x - 32, gy - 10, lh_x + 32, gy + 4), fill=(32, 46, 68))
    draw.rectangle((lh_x - 20, gy - 40, lh_x + 20, gy - 10), fill=bright_gold)
    draw.polygon([(lh_x - 26, gy - 40), (lh_x + 26, gy - 40), (lh_x, gy - 72)], fill=(196, 24, 20))

    # Right landmark: Cot Moc Chu Quyen + side flagpole (ZERO overlap!)
    st_x = W - 258.0
    st_base_y = H * 0.75
    draw.rectangle((st_x - 62, st_base_y - 24, st_x + 62, st_base_y + 18), fill=(246, 242, 228))
    draw.rectangle((st_x - 44, st_base_y - 50, st_x + 44, st_base_y - 24), fill=(242, 236, 218))
    draw.polygon(
        [
            (st_x - 28, st_base_y - 50),
            (st_x + 28, st_base_y - 50),
            (st_x + 20, st_base_y - 244),
            (st_x, st_base_y - 282),
            (st_x - 20, st_base_y - 244),
        ],
        fill=(248, 244, 230),
        outline=gold,
        width=4,
    )
    draw.rectangle((st_x - 15, st_base_y - 196, st_x + 15, st_base_y - 92), fill=(184, 22, 18), outline=gold, width=3)
    draw.polygon(star_polygon(st_x, st_base_y - 224, 14), fill=bright_gold)

    # Tall flagpole cleanly to the right of the stele, flag flying right inside border!
    fp_x = W - 166.0
    draw.line((fp_x, st_base_y + 14, fp_x, st_base_y - 332), fill=(245, 240, 224), width=7)
    draw.ellipse((fp_x - 8, st_base_y - 342, fp_x + 8, st_base_y - 326), fill=bright_gold)
    flag_pts = [
        (fp_x + 4, st_base_y - 326),
        (fp_x + 112, st_base_y - 314),
        (fp_x + 106, st_base_y - 244),
        (fp_x + 4, st_base_y - 254),
    ]
    draw.polygon(flag_pts, fill=(224, 28, 22), outline=gold, width=3)
    draw.polygon(star_polygon(fp_x + 56, st_base_y - 285, 22), fill=bright_gold)

    # Centered Heroic Golden Star Crest at top
    draw.ellipse((W * 0.5 - 88, 84, W * 0.5 + 88, 260), fill=(154, 18, 16), outline=gold, width=7)
    draw.polygon(star_polygon(W * 0.5, 172, 72), fill=bright_gold)
    draw.line((W * 0.5 - 420, 172, W * 0.5 - 114, 172), fill=gold, width=6)
    draw.line((W * 0.5 + 114, 172, W * 0.5 + 420, 172), fill=gold, width=6)
    draw.polygon(star_polygon(W * 0.5 - 446, 172, 19), fill=gold)
    draw.polygon(star_polygon(W * 0.5 + 446, 172, 19), fill=gold)

    # Main heroic Vietnamese slogan (cleanly centered with generous margins from left & right landmarks!)
    line1 = "TRƯỜNG SA VÌ CẢ NƯỚC"
    line2 = "CẢ NƯỚC VÌ TRƯỜNG SA"
    sub = "QUẦN ĐẢO TRƯỜNG SA  ·  TỔ QUỐC VIỆT NAM"

    f_main = fit_font(FONT_BOLD, line1, W * 0.58, 96, 56)
    f_sub = fit_font(FONT_SERIF_BOLD, sub, W * 0.62, 44, 28)

    draw_centered_text(
        draw, W * 0.5, 366, line1, f_main, bright_gold,
        shadow=(76, 8, 8), shadow_offset=6, stroke_width=3, stroke_fill=(110, 12, 10),
    )
    draw.line((W * 0.5 - 270, 444, W * 0.5 - 30, 444), fill=gold, width=5)
    draw.line((W * 0.5 + 30, 444, W * 0.5 + 270, 444), fill=gold, width=5)
    draw.polygon(star_polygon(W * 0.5, 444, 18), fill=bright_gold)

    draw_centered_text(
        draw, W * 0.5, 532, line2, f_main, cream,
        shadow=(76, 8, 8), shadow_offset=6, stroke_width=3, stroke_fill=(110, 12, 10),
    )

    # Lower banner pill over waves
    pill_w, pill_h = 1120, 80
    px0, py0 = W * 0.5 - pill_w * 0.5, H * 0.845 - pill_h * 0.5
    draw.rounded_rectangle(
        (px0, py0, px0 + pill_w, py0 + pill_h),
        radius=18,
        fill=(146, 18, 16),
        outline=gold,
        width=5,
    )
    draw_centered_text(draw, W * 0.5, H * 0.845, sub, f_sub, bright_gold, shadow=(44, 6, 6), shadow_offset=3)

    draw_ornate_border(draw, W, H, gold, (230, 184, 38))

    out_img = img.resize((1024, 512), Image.Resampling.LANCZOS)
    out_img = apply_enamel_finish(out_img, seed=18901)
    out_path = os.path.join(OUT_DIR, "poster_truong_sa_1.png")
    out_img.save(out_path, optimize=True)
    return out_path


def generate_poster_2() -> str:
    """
    poster_truong_sa_2.png (1024x512):
    Navy / red / gold coastal slogan board:
      "CHỦ QUYỀN BIỂN ĐẢO THIÊNG LIÊNG CỦA TỔ QUỐC · QUYẾT TÂM BẢO VỆ TRƯỜNG SA"
    """
    W, H = 2048, 1024
    yy, xx = np.meshgrid(
        np.linspace(0.0, 1.0, H, dtype=np.float32),
        np.linspace(0.0, 1.0, W, dtype=np.float32),
        indexing="ij",
    )

    horiz = np.exp(-((yy - 0.58) / 0.24) ** 2)
    radial = np.clip(1.0 - np.sqrt(((xx - 0.5) * 1.2) ** 2 + ((yy - 0.42) * 1.2) ** 2) * 0.65, 0.0, 1.0)
    bg = np.zeros((H, W, 3), dtype=np.float32)
    bg[..., 0] = np.clip(0.04 + 0.07 * radial + 0.11 * horiz, 0.0, 1.0)
    bg[..., 1] = np.clip(0.14 + 0.16 * radial + 0.19 * horiz, 0.0, 1.0)
    bg[..., 2] = np.clip(0.30 + 0.24 * radial + 0.16 * horiz, 0.0, 1.0)

    img = Image.fromarray((bg * 255.0).astype(np.uint8), mode="RGB")
    draw = ImageDraw.Draw(img)

    gold = (250, 210, 42)
    bright_gold = (255, 232, 84)
    cream = (252, 246, 222)
    crimson = (176, 22, 18)

    # Crimson heraldic header ribbon across top
    draw.rectangle((42, 42, W - 42, 182), fill=crimson)
    draw.line((42, 182, W - 42, 182), fill=gold, width=8)
    draw.polygon(star_polygon(148, 112, 44), fill=bright_gold)
    draw.polygon(star_polygon(W - 148, 112, 44), fill=bright_gold)
    header_txt = "HẢI QUÂN NHÂN DÂN VIỆT NAM  ·  VÙNG 4 HẢI QUÂN"
    f_hdr = fit_font(FONT_BOLD, header_txt, W * 0.72, 46, 28)
    draw_centered_text(draw, W * 0.5, 112, header_txt, f_hdr, bright_gold, shadow=(76, 8, 8), shadow_offset=3)

    # Left: Stylized golden naval anchor crest
    ax, ay = 205.0, 448.0
    draw.ellipse((ax - 96, ay - 96, ax + 96, ay + 96), fill=(16, 46, 88), outline=gold, width=6)
    draw.ellipse((ax - 22, ay - 76, ax + 22, ay - 32), outline=bright_gold, width=10)
    draw.line((ax, ay - 32, ax, ay + 64), fill=bright_gold, width=14)
    draw.line((ax - 44, ay - 16, ax + 44, ay - 16), fill=bright_gold, width=12)
    draw.arc((ax - 62, ay - 26, ax + 62, ay + 68), start=15, end=165, fill=bright_gold, width=13)
    draw.polygon([(ax - 64, ay + 24), (ax - 44, ay + 14), (ax - 50, ay + 44)], fill=bright_gold)
    draw.polygon([(ax + 64, ay + 24), (ax + 44, ay + 14), (ax + 50, ay + 44)], fill=bright_gold)

    # Right: Stylized crimson & golden star maritime crest
    rx, ry = W - 205.0, 448.0
    draw.ellipse((rx - 96, ry - 96, rx + 96, ry + 96), fill=crimson, outline=gold, width=6)
    draw.polygon(star_polygon(rx, ry - 14, 60), fill=bright_gold)
    draw.arc((rx - 68, ry + 26, rx + 68, ry + 72), start=200, end=340, fill=cream, width=7)
    draw.arc((rx - 52, ry + 42, rx + 52, ry + 84), start=200, end=340, fill=bright_gold, width=6)

    # Stylized waves + naval warship silhouette gliding cleanly ABOVE bottom crimson banner!
    sx, sy = W * 0.5, 622.0
    draw.polygon(
        [(sx - 245, sy + 18), (sx + 230, sy + 18), (sx + 268, sy - 16), (sx - 220, sy - 12)],
        fill=(28, 72, 120),
        outline=(120, 198, 232),
        width=3,
    )
    draw.polygon(
        [(sx - 96, sy - 12), (sx + 82, sy - 12), (sx + 56, sy - 54), (sx - 64, sy - 54)],
        fill=(34, 84, 136),
    )
    draw.line((sx - 8, sy - 54, sx - 8, sy - 102), fill=(138, 212, 240), width=6)
    draw.line((sx - 32, sy - 76, sx + 16, sy - 76), fill=(138, 212, 240), width=5)

    draw_wave_band(draw, W, H, 642.0, 18.0, 2.5, 0.8, (18, 86, 146), (138, 222, 246), 7)
    draw_wave_band(draw, W, H, 726.0, 14.0, 3.0, 2.2, (12, 56, 108), (220, 242, 255), 5)

    # Main bold slogan lines in central navy field
    line1 = "CHỦ QUYỀN BIỂN ĐẢO THIÊNG LIÊNG"
    line2 = "CỦA TỔ QUỐC"
    f_l1 = fit_font(FONT_BOLD, line1, W * 0.66, 80, 48)
    f_l2 = fit_font(FONT_BOLD, line2, W * 0.56, 88, 54)

    draw_centered_text(
        draw, W * 0.5, 298, line1, f_l1, cream,
        shadow=(8, 20, 44), shadow_offset=5, stroke_width=2, stroke_fill=(12, 28, 56),
    )
    draw_centered_text(
        draw, W * 0.5, 412, line2, f_l2, bright_gold,
        shadow=(8, 20, 44), shadow_offset=5, stroke_width=2, stroke_fill=(12, 28, 56),
    )
    draw.line((W * 0.5 - 390, 492, W * 0.5 + 390, 492), fill=gold, width=6)

    # Bottom Crimson Slogan Banner
    bx0, by0, bx1, by1 = 148, 694, W - 148, 926
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=24, fill=crimson, outline=gold, width=8)
    draw.rounded_rectangle((bx0 + 14, by0 + 14, bx1 - 14, by1 - 14), radius=16, outline=(238, 194, 44), width=3)

    line3 = "QUYẾT TÂM BẢO VỆ TRƯỜNG SA"
    f_l3 = fit_font(FONT_BOLD, line3, (bx1 - bx0) * 0.88, 90, 50)
    draw_centered_text(draw, W * 0.5, by0 + 88, line3, f_l3, bright_gold, shadow=(76, 8, 8), shadow_offset=5)

    sub_bot = "VỮNG TAY SÚNG  ·  CHẮC TAY LÁI  ·  GIỮ TRỌN BIỂN TRỜI QUÊ HƯƠNG"
    f_sb = fit_font(FONT_SERIF_BOLD, sub_bot, (bx1 - bx0) * 0.88, 36, 22)
    draw_centered_text(draw, W * 0.5, by1 - 52, sub_bot, f_sb, cream, shadow=(66, 8, 8), shadow_offset=2)

    draw_ornate_border(draw, W, H, gold, (230, 184, 38))

    out_img = img.resize((1024, 512), Image.Resampling.LANCZOS)
    out_img = apply_enamel_finish(out_img, seed=18902)
    out_path = os.path.join(OUT_DIR, "poster_truong_sa_2.png")
    out_img.save(out_path, optimize=True)
    return out_path


def main() -> None:
    ensure_dir(OUT_DIR)
    p1 = generate_poster_1()
    p2 = generate_poster_2()
    for p in (p1, p2):
        sz_kb = os.path.getsize(p) / 1024.0
        with Image.open(p) as im:
            print(f"  [STREET POSTER] {os.path.basename(p)} -> {im.size[0]}x{im.size[1]} ({sz_kb:.1f} KB)")
    print("DONE: 2 Vietnamese street propaganda poster textures generated.")


if __name__ == "__main__":
    main()
