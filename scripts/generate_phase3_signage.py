#!/usr/bin/env python3
"""
V2.0 Phase 3 — High-Resolution Vietnamese Architectural Signage Generator
Generates 12 crisp 1024x256 Vietnamese building signboards into assets/textures/signs/
with authentic Vietnamese coastal, naval, temple, civic, and maritime visual identities.
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = r"C:\TruongSaCommander_Godot4\assets\textures\signs"
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"
FONT_SERIF_BOLD = r"C:\Windows\Fonts\timesbd.ttf"


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def star_polygon(cx: float, cy: float, r_outer: float) -> list[tuple[float, float]]:
    r_inner = r_outer * math.sin(math.radians(18.0)) / math.sin(math.radians(126.0))
    pts = []
    for i in range(10):
        ang = math.radians(-90.0 + i * 36.0)
        r = r_outer if (i % 2 == 0) else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def add_subtle_patina(img: Image.Image, seed: int, strength: float = 0.04) -> Image.Image:
    """Adds smooth coastal sheen gradient (lean PNG size, zero noisy speckles under PBR light)."""
    arr = np.asarray(img, dtype=np.float32) / 255.0
    h, w = arr.shape[:2]
    # Soft vertical coastal sheen + gentle horizontal highlight band (super clean & PNG-compressible!)
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    grad_y = 1.05 - 0.11 * y
    sheen_x = 1.0 + 0.025 * np.sin((x + (seed % 7) * 0.13) * math.pi)
    mod = (grad_y * sheen_x)[..., None]
    arr[:, :, :3] = np.clip(arr[:, :, :3] * mod, 0.0, 1.0)
    u8 = np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(u8, mode=img.mode)


def fit_font(draw: ImageDraw.ImageDraw, text: str, font_path: str, max_w: float, start_size: int, min_size: int = 20) -> ImageFont.FreeTypeFont:
    size = start_size
    while size >= min_size:
        f = ImageFont.truetype(font_path, size)
        bbox = draw.textbbox((0, 0), text, font=f)
        if (bbox[2] - bbox[0]) <= max_w:
            return f
        size -= 2
    return ImageFont.truetype(font_path, min_size)


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple,
    shadow: tuple | None = (20, 12, 12),
    shadow_offset: int = 3,
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    tx = cx - tw * 0.5 - bbox[0]
    ty = cy - th * 0.5 - bbox[1]
    if shadow is not None:
        draw.text((tx + shadow_offset, ty + shadow_offset), text, font=font, fill=shadow)
    draw.text((tx, ty), text, font=font, fill=fill)


def draw_corner_ornaments(draw: ImageDraw.ImageDraw, w: int, h: int, color: tuple, pad: int = 22, size: int = 28) -> None:
    """Traditional Vietnamese architectural corner fretwork (hoa văn chữ Công góc bảng)."""
    for sx in (0, 1):
        for sy in (0, 1):
            x0 = pad if sx == 0 else w - pad
            y0 = pad if sy == 0 else h - pad
            dx = 1 if sx == 0 else -1
            dy = 1 if sy == 0 else -1
            draw.line((x0, y0, x0 + dx * size, y0), fill=color, width=4)
            draw.line((x0, y0, x0, y0 + dy * size), fill=color, width=4)
            draw.line((x0 + dx * 12, y0 + dy * 12, x0 + dx * size, y0 + dy * 12), fill=color, width=3)
            draw.line((x0 + dx * 12, y0 + dy * 12, x0 + dx * 12, y0 + dy * size), fill=color, width=3)


def draw_lotus_emblem(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple, accent: tuple) -> None:
    """Stylized golden Vietnamese lotus (hoa sen) with fanned pointed petals for Chùa Trường Sa Lớn."""
    base_y = cy + r * 0.28
    petals = [(-58, 0.86, 0.28), (58, 0.86, 0.28), (-30, 0.98, 0.31), (30, 0.98, 0.31), (0, 1.12, 0.34)]
    for ang_deg, length_k, width_k in petals:
        ang = math.radians(ang_deg - 90.0)
        dx, dy = math.cos(ang), math.sin(ang)
        nx, ny = -dy, dx
        L = r * length_k
        W = r * width_k
        pts = [
            (cx, base_y),
            (cx + dx * L * 0.42 + nx * W, base_y + dy * L * 0.42 + ny * W),
            (cx + dx * L, base_y + dy * L),
            (cx + dx * L * 0.42 - nx * W, base_y + dy * L * 0.42 - ny * W),
        ]
        draw.polygon(pts, fill=color, outline=accent)
    draw.ellipse((cx - r * 0.72, base_y - r * 0.08, cx + r * 0.72, base_y + r * 0.24), fill=color, outline=accent, width=2)


def draw_red_cross(draw: ImageDraw.ImageDraw, cx: float, cy: float, size: float, bg_circle: bool = True) -> None:
    if bg_circle:
        draw.ellipse((cx - size * 0.68, cy - size * 0.68, cx + size * 0.68, cy + size * 0.68), fill=(252, 252, 254), outline=(204, 26, 26), width=5)
    arm_w = size * 0.34
    arm_l = size * 0.96
    draw.rectangle((cx - arm_w * 0.5, cy - arm_l * 0.5, cx + arm_w * 0.5, cy + arm_l * 0.5), fill=(210, 24, 24))
    draw.rectangle((cx - arm_l * 0.5, cy - arm_w * 0.5, cx + arm_l * 0.5, cy + arm_w * 0.5), fill=(210, 24, 24))


def draw_anchor_icon(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple) -> None:
    w = max(4, int(r * 0.16))
    draw.ellipse((cx - r * 0.24, cy - r * 0.88, cx + r * 0.24, cy - r * 0.40), outline=color, width=w)
    draw.line((cx, cy - r * 0.42, cx, cy + r * 0.72), fill=color, width=w)
    draw.line((cx - r * 0.52, cy - r * 0.15, cx + r * 0.52, cy - r * 0.15), fill=color, width=w)
    draw.arc((cx - r * 0.72, cy - r * 0.10, cx + r * 0.72, cy + r * 0.76), start=15, end=165, fill=color, width=w)


def draw_waves_icon(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple) -> None:
    for row in (-1, 0, 1):
        y0 = cy + row * r * 0.42
        pts = []
        for i in range(17):
            t = i / 16.0
            x = cx - r * 0.75 + t * r * 1.50
            y = y0 + math.sin(t * math.pi * 3.0) * (r * 0.14)
            pts.append((x, y))
        draw.line(pts, fill=color, width=5)


def draw_wings_icon(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple) -> None:
    draw.polygon([
        (cx, cy - r * 0.25),
        (cx + r * 0.85, cy - r * 0.45),
        (cx + r * 0.62, cy + r * 0.18),
        (cx, cy + r * 0.10),
        (cx - r * 0.62, cy + r * 0.18),
        (cx - r * 0.85, cy - r * 0.45),
    ], fill=color)
    draw.polygon(star_polygon(cx, cy - r * 0.02, r * 0.30), fill=(214, 30, 24))


def draw_book_icon(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple, accent: tuple) -> None:
    draw.polygon([(cx, cy - r * 0.42), (cx - r * 0.78, cy - r * 0.58), (cx - r * 0.78, cy + r * 0.42), (cx, cy + r * 0.58)], fill=color, outline=accent, width=3)
    draw.polygon([(cx, cy - r * 0.42), (cx + r * 0.78, cy - r * 0.58), (cx + r * 0.78, cy + r * 0.42), (cx, cy + r * 0.58)], fill=color, outline=accent, width=3)
    draw.line((cx, cy - r * 0.42, cx, cy + r * 0.58), fill=accent, width=4)


def draw_coffee_cup_icon(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple) -> None:
    draw.rounded_rectangle((cx - r * 0.52, cy - r * 0.22, cx + r * 0.38, cy + r * 0.52), radius=10, fill=color)
    draw.arc((cx + r * 0.16, cy - r * 0.12, cx + r * 0.68, cy + r * 0.36), start=-75, end=75, fill=color, width=6)
    draw.rectangle((cx - r * 0.68, cy + r * 0.54, cx + r * 0.54, cy + r * 0.66), fill=color)
    for sx in (-0.25, 0.0, 0.20):
        x = cx + sx * r
        draw.line((x, cy - r * 0.32, x + 5, cy - r * 0.62), fill=color, width=4)


def make_signboard(
    filename: str,
    title: str,
    subtitle: str,
    bg: tuple,
    border: tuple,
    fg_title: tuple,
    fg_sub: tuple,
    seed: int,
    style: str = "standard",
    use_serif: bool = False,
    shadow_col: tuple | None = (24, 14, 12),
) -> None:
    W, H = 1024, 256
    im = Image.new("RGB", (W, H), bg)
    dr = ImageDraw.Draw(im)

    # Subtle inset header band for rich architectural depth
    if style == "clinic":
        dr.rectangle((0, 0, W, 24), fill=(208, 26, 26))
        dr.rectangle((0, H - 24, W, H), fill=(208, 26, 26))
        dr.rectangle((14, 34, W - 15, H - 35), outline=border, width=5)
    elif style == "pagoda":
        dr.rectangle((10, 10, W - 11, H - 11), outline=border, width=9)
        dr.rectangle((26, 26, W - 27, H - 27), outline=border, width=3)
        draw_corner_ornaments(dr, W, H, border, pad=34, size=34)
    else:
        dr.rectangle((10, 10, W - 11, H - 11), outline=border, width=8)
        dr.rectangle((24, 24, W - 25, H - 25), outline=border, width=2)

    # Side emblems (keeping central 740px clear for crisp legible Vietnamese text)
    if style == "pagoda":
        draw_lotus_emblem(dr, 98, H * 0.52, 42, border, (148, 22, 16))
        draw_lotus_emblem(dr, W - 98, H * 0.52, 42, border, (148, 22, 16))
    elif style == "clinic":
        draw_red_cross(dr, 98, H * 0.5, 58, True)
        draw_red_cross(dr, W - 98, H * 0.5, 58, True)
    elif style == "anchor":
        draw_anchor_icon(dr, 88, H * 0.5, 42, border)
        draw_anchor_icon(dr, W - 88, H * 0.5, 42, border)
    elif style == "waves":
        draw_waves_icon(dr, 88, H * 0.5, 42, border)
        draw_waves_icon(dr, W - 88, H * 0.5, 42, border)
    elif style == "aviation":
        draw_wings_icon(dr, 92, H * 0.5, 46, border)
        draw_wings_icon(dr, W - 92, H * 0.5, 46, border)
    elif style == "school":
        draw_book_icon(dr, 90, H * 0.5, 40, (254, 250, 232), border)
        draw_book_icon(dr, W - 90, H * 0.5, 40, (254, 250, 232), border)
    elif style == "cafe":
        draw_coffee_cup_icon(dr, 90, H * 0.5, 42, border)
        draw_coffee_cup_icon(dr, W - 90, H * 0.5, 42, border)
    else:
        dr.polygon(star_polygon(86, H * 0.5, 34), fill=border)
        dr.polygon(star_polygon(W - 86, H * 0.5, 34), fill=border)

    font_path = FONT_SERIF_BOLD if use_serif else FONT_BOLD
    f_title = fit_font(dr, title, font_path, 730.0, 56 if use_serif else 48, 26)
    f_sub = fit_font(dr, subtitle, FONT_BOLD, 730.0, 27, 18)

    # Thin decorative divider line between title & subtitle
    dr.line((185, 146, W - 185, 146), fill=border, width=2)

    draw_centered_text(dr, W * 0.5, 92, title, f_title, fg_title, shadow_col, 3 if shadow_col else 0)
    draw_centered_text(dr, W * 0.5, 184, subtitle, f_sub, fg_sub, shadow_col, 2 if shadow_col else 0)

    im = add_subtle_patina(im, seed, 0.025)
    out_path = os.path.join(OUT_DIR, filename)
    im.save(out_path, optimize=True)
    print(f"  [SIGN] signs/{filename} ({W}x{H}) -> {title}")


def main() -> None:
    ensure_dir(OUT_DIR)
    print(f"Generating 12 Phase 3 Vietnamese architectural signboards in {OUT_DIR} ...")

    gold = (250, 214, 52)
    warm_gold = (244, 198, 66)
    cream = (252, 246, 224)
    white = (248, 250, 252)

    # 1. Chùa Trường Sa Lớn
    make_signboard(
        "sign_pagoda.png",
        "CHÙA TRƯỜNG SA LỚN",
        "TÂM LINH BIỂN ĐẢO · HỘ QUỐC AN DÂN",
        bg=(148, 18, 16), border=gold, fg_title=gold, fg_sub=cream,
        seed=301, style="pagoda", use_serif=True,
    )
    # 2. Nhà Khách Thủ Đô
    make_signboard(
        "sign_guest_house.png",
        "NHÀ KHÁCH THỦ ĐÔ",
        "ĐẢNG BỘ & NHÂN DÂN HÀ NỘI TRAO TẶNG",
        bg=(18, 46, 86), border=warm_gold, fg_title=gold, fg_sub=cream,
        seed=302, style="standard", use_serif=False,
    )
    # 3. Trường Tiểu Học Trường Sa
    make_signboard(
        "sign_school.png",
        "TRƯỜNG TIỂU HỌC TRƯỜNG SA",
        "TIÊN HỌC LỄ · HẬU HỌC VĂN · ƯƠM MẦM BIỂN ĐẢO",
        bg=(22, 86, 164), border=gold, fg_title=white, fg_sub=gold,
        seed=303, style="school", use_serif=False,
    )
    # 4. Trạm Y Tế Quân Dân Y
    make_signboard(
        "sign_medical_clinic.png",
        "TRẠM Y TẾ QUÂN DÂN Y",
        "BỆNH XÁ ĐẢO TRƯỜNG SA · TRỰC CẤP CỨU 24/24",
        bg=(244, 247, 250), border=(208, 26, 26), fg_title=(192, 20, 20), fg_sub=(22, 58, 108),
        seed=304, style="clinic", use_serif=False, shadow_col=None,
    )
    # 5. Nhà Văn Hóa · Thư Viện Trường Sa
    make_signboard(
        "sign_cultural_hall.png",
        "NHÀ VĂN HÓA · THƯ VIỆN TRƯỜNG SA",
        "KHÔNG GIAN VĂN HÓA · ĐỌC SÁCH · GIAO LƯU QUÂN DÂN",
        bg=(164, 24, 20), border=gold, fg_title=gold, fg_sub=cream,
        seed=305, style="standard", use_serif=False,
    )
    # 6. Quán Nước & Tạp Hóa Quân Dân
    make_signboard(
        "sign_town_cafe.png",
        "QUÁN NƯỚC & TẠP HÓA QUÂN DÂN",
        "CÀ PHÊ ĐÁ · TRÀ BÀNG VUÔNG · ĐỜI SỐNG THỊ TRẤN ĐẢO",
        bg=(18, 102, 104), border=(248, 224, 152), fg_title=cream, fg_sub=(252, 224, 128),
        seed=306, style="cafe", use_serif=False,
    )
    # 7. Âu Tàu Hậu Cần Nghề Cá Trường Sa
    make_signboard(
        "sign_fishing_lock.png",
        "ÂU TÀU HẬU CẦN NGHỀ CÁ TRƯỜNG SA",
        "TRÁNH TRÚ BÃO AN TOÀN · TIẾP TẾ NGƯ DÂN VƯƠN KHƠI",
        bg=(16, 44, 82), border=white, fg_title=white, fg_sub=gold,
        seed=307, style="anchor", use_serif=False,
    )
    # 8. Trạm Thu Mua Hải Sản Âu Tàu
    make_signboard(
        "sign_seafood_station.png",
        "TRẠM THU MUA HẢI SẢN ÂU TÀU",
        "DỊCH VỤ HẬU CẦN NGHỀ CÁ · CẤP ĐÁ LẠNH & NHIÊN LIỆU",
        bg=(18, 76, 134), border=gold, fg_title=gold, fg_sub=white,
        seed=308, style="waves", use_serif=False,
    )
    # 9. Trạm Khí Tượng Thủy Văn Trường Sa
    make_signboard(
        "sign_meteo_station.png",
        "TRẠM KHÍ TƯỢNG THỦY VĂN TRƯỜNG SA",
        "QUAN TRẮC BÃO · SÓNG BIỂN · DỰ BÁO THỜI TIẾT BIỂN ĐÔNG",
        bg=(32, 108, 178), border=white, fg_title=white, fg_sub=(236, 246, 255),
        seed=309, style="waves", use_serif=False,
    )
    # 10. Kho Hậu Cần Đảo Trường Sa
    make_signboard(
        "sign_logistics.png",
        "KHO HẬU CẦN ĐẢO TRƯỜNG SA",
        "BẢO ĐẢM VẬT TƯ · LƯƠNG THỰC · KỸ THUẬT QUÂN ĐỘI",
        bg=(52, 74, 42), border=gold, fg_title=gold, fg_sub=cream,
        seed=310, style="standard", use_serif=False,
    )
    # 11. Sân Bay Trường Sa · Nhà Chứa Máy Bay
    make_signboard(
        "sign_hangar.png",
        "SÂN BAY TRƯỜNG SA · NHÀ CHỨA MÁY BAY",
        "ĐƯỜNG BĂNG 09/27 · KHÔNG QUÂN HẢI QUÂN NHÂN DÂN VIỆT NAM",
        bg=(20, 62, 126), border=(252, 212, 34), fg_title=(254, 224, 54), fg_sub=white,
        seed=311, style="aviation", use_serif=False,
    )
    # 12. Xưởng Bảo Dưỡng Tàu Hải Quân
    make_signboard(
        "sign_naval_workshop.png",
        "XƯỞNG BẢO DƯỠNG TÀU HẢI QUÂN",
        "QUÂN CẢNG ĐÔNG · SỬA CHỮA KỸ THUẬT TÀU MẶT NƯỚC & TÀU NGẦM",
        bg=(20, 44, 78), border=warm_gold, fg_title=gold, fg_sub=white,
        seed=312, style="anchor", use_serif=False,
    )

    total_kb = sum(
        os.path.getsize(os.path.join(OUT_DIR, f))
        for f in os.listdir(OUT_DIR)
        if f.endswith(".png")
    ) / 1024.0
    print(f"DONE: 12 signboards generated in {OUT_DIR} ({total_kb:.1f} KB total)")


if __name__ == "__main__":
    main()
