"""
V10.0 Character PBR Texture & UV Contract Generator
Project: Truong Sa: Chi Huy Truong (Godot 4.7.2-stable Metal/Vulkan)
Author: W1-TEX (2D Character PBR Texture Artist)

Generates all V10.0 character textures (2x supersampled -> LANCZOS) in assets/textures/characters/:
  1. 13 Vietnamese Faces (512x512 RGB):
     - 12 upgraded existing faces + NEW exclusive face_phuong_anh.png (RGB 236,196,167)
     - Strict uniform V10 UV coordinates documented in assets/textures/characters/v10_face_uv_contract.json
     - 100% pristine pure skin corner [0.00..0.06] (guarded through [0.00..0.09])
  2. 4 Exclusive Outfits + Apron for Wife Phuong Anh (512x512 RGB):
     - outfit_pa_ao_dai.png, outfit_pa_island_midi.png, outfit_pa_home_chef.png,
       prop_pa_apron_tex.png, outfit_pa_evening_silk.png
  3. 14 Coastal Vietnamese Civilian & Volleyball Styles (512x512 RGB):
     - civ_ao_ba_ba_pastel.png .. civ_volleyball_blue.png
  4. Sharp Upgraded PBR Cloth Maps & Military/Service Uniforms:
     - fabric_cloth_normal.png (512x512 RGB), fabric_cloth_rough.png (256x256 L),
       trousers_fabric.png (512x512 RGB), uniform_casual_polo.png (512x512 RGB)
     - All 14 other existing uniform_*.png upgraded cleanly to crisp 512x512 RGB
  5. Contact Sheet Preview:
     - docs/v10_previews/texture_contact_sheet.png
"""

import json
import math
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(r"C:\TruongSaCommander_Godot4")
TEX_DIR = ROOT / "assets" / "textures" / "characters"
PREVIEW_DIR = ROOT / "docs" / "v10_previews"
CONTRACT_PATH = TEX_DIR / "v10_face_uv_contract.json"
CONTACT_SHEET_PATH = PREVIEW_DIR / "texture_contact_sheet.png"

TEX_DIR.mkdir(parents=True, exist_ok=True)
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

# ==============================================================================
# V10.0 FACE UV CONTRACT (SYNCED 1:1 WITH W1-BLENDER & WAVE 2 BLINK/EXPR SHADER)
# ==============================================================================
FACE_UV_CONTRACT = {
    "version": "10.0.0",
    "texture_size": [512, 512],
    "uv_convention": {
        "u_origin": "left (u=0.0 -> x=0)",
        "v_origin": "top (v=0.0 -> y=0, Godot/glTF image top-left)",
        "front_face_u_range": [0.08, 0.92],
        "front_face_v_range": [0.08, 0.92],
        "notes": "Neck, ears, hands, and back of head sample pure_skin_sample_uv inside pure_skin_rect.",
    },
    "pure_skin_rect": [0.00, 0.00, 0.06, 0.06],
    "pure_skin_guard_rect": [0.00, 0.00, 0.09, 0.09],
    "pure_skin_sample_uv": [0.02, 0.02],
    "brow_band_v": [0.352, 0.396],
    "brow_left_rect": [0.285, 0.352, 0.440, 0.396],
    "brow_right_rect": [0.560, 0.352, 0.715, 0.396],
    "brow_center_v": 0.376,
    "eye_left_rect": [0.295, 0.400, 0.435, 0.470],
    "eye_right_rect": [0.565, 0.400, 0.705, 0.470],
    "eye_left_center": [0.365, 0.435],
    "eye_right_center": [0.635, 0.435],
    "nose_center": [0.500, 0.548],
    "nose_rect": [0.445, 0.458, 0.555, 0.576],
    "mouth_rect": [0.415, 0.620, 0.585, 0.686],
    "mouth_center": [0.500, 0.653],
    "cheek_left_center": [0.312, 0.555],
    "cheek_right_center": [0.688, 0.555],
}

# Exact 13 Vietnamese skin tones (12 existing synced 1:1 with HumanoidRigHelper.SKIN_TONES + Phuong Anh)
FACE_SPECS: List[Tuple[str, Tuple[int, int, int], str, int]] = [
    ("face_phuong_anh.png",    (236, 196, 167), "phuong_anh",   100),
    ("face_male_fair.png",     (228, 184, 152), "male",         101),
    ("face_male_medium.png",   (212, 162, 126), "male",         102),
    ("face_male_tanned.png",   (192, 138, 102), "male_tanned",  103),
    ("face_male_deep.png",     (168, 114,  82), "male_deep",    104),
    ("face_female_fair.png",   (234, 192, 162), "female",       105),
    ("face_female_medium.png", (216, 168, 134), "female",       106),
    ("face_teen_male.png",     (218, 170, 136), "teen_male",    107),
    ("face_teen_female.png",   (230, 186, 154), "teen_female",  108),
    ("face_child.png",         (226, 178, 144), "child",        109),
    ("face_monk.png",          (204, 154, 118), "monk",         110),
    ("face_elder_male.png",    (196, 146, 112), "elder_male",   111),
    ("face_elder_female.png",  (214, 168, 136), "elder_female", 112),
]


# ==============================================================================
# UTILITY HELPERS
# ==============================================================================
def clampf(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else (hi if x > hi else x)


def clamp_rgb(r: float, g: float, b: float) -> Tuple[int, int, int]:
    return (int(round(clampf(r, 0, 255))), int(round(clampf(g, 0, 255))), int(round(clampf(b, 0, 255))))


def lerp_rgb(c0: Tuple[int, int, int], c1: Tuple[int, int, int], t: float) -> Tuple[int, int, int]:
    t = clampf(t, 0.0, 1.0)
    return clamp_rgb(c0[0] + (c1[0] - c0[0]) * t, c0[1] + (c1[1] - c0[1]) * t, c0[2] + (c1[2] - c0[2]) * t)


def shift_rgb(c: Tuple[int, int, int], dr: float, dg: Optional[float] = None, db: Optional[float] = None) -> Tuple[int, int, int]:
    if dg is None:
        dg = dr
    if db is None:
        db = dr
    return clamp_rgb(c[0] + dr, c[1] + dg, c[2] + db)


def star_points(cx: float, cy: float, r_outer: float, r_inner: float, points: int = 5) -> List[Tuple[float, float]]:
    pts = []
    for i in range(points * 2):
        ang = -math.pi * 0.5 + i * (math.pi / points)
        r = r_outer if (i % 2 == 0) else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def save_512(img: Image.Image, filename: str) -> None:
    out = img.convert("RGB")
    if out.size != (512, 512):
        out = out.resize((512, 512), Image.Resampling.LANCZOS)
    out.save(TEX_DIR / filename, optimize=True)


# ==============================================================================
# PART 1: 13 HIGH-DETAIL VIETNAMESE FACES (512x512, 2x SUPERSAMPLED)
# ==============================================================================
def _almond_eye_points(cx: float, cy: float, rx: float, ry: float, sign: int,
                       outer_lift: float = 0.14) -> List[Tuple[float, float]]:
    """
    Smooth semi-realistic Vietnamese almond eye outline.
    sign = -1 for viewer-left eye (u=0.365), +1 for viewer-right eye (u=0.635).
    Inner canthus points toward nose center (cx - sign*rx), outer canthus lifts gently (cx + sign*rx).
    """
    pts = []
    # Upper lid: inner -> outer (24 steps)
    for i in range(25):
        t = i / 24.0
        x = cx + sign * (-rx + 2.0 * rx * t)
        arch = (math.sin(t * math.pi) ** 0.86) * (1.0 + 0.06 * math.sin((t - 0.18) * math.pi))
        lift = -outer_lift * ry * (t ** 1.55)
        y = cy - ry * 1.00 * arch + lift
        pts.append((x, y))
    # Lower lid: outer -> inner (24 steps)
    for i in range(1, 24):
        t = 1.0 - (i / 24.0)
        x = cx + sign * (-rx + 2.0 * rx * t)
        drop = (math.sin(t * math.pi) ** 1.12) * 0.78
        lift = -outer_lift * ry * (t ** 1.55)
        y = cy + ry * drop + lift
        pts.append((x, y))
    return pts


def generate_face_texture_v10(
    filename: str,
    skin_rgb: Tuple[int, int, int],
    style: str = "male",
    seed: int = 100,
) -> None:
    """
    Generates a crisp 512x512 Vietnamese face texture (rendered at 1024x1024 -> LANCZOS)
    strictly conforming to FACE_UV_CONTRACT.
    """
    S = 512
    W = 1024  # 2x supersampling workspace
    sr, sg, sb = skin_rgb
    rng = np.random.default_rng(seed)

    is_pa = (style == "phuong_anh")
    is_fem = style in ("phuong_anh", "female", "teen_female", "elder_female")
    is_young_fem = style in ("phuong_anh", "female", "teen_female")
    is_child = (style == "child")
    is_teen = style in ("teen_male", "teen_female")
    is_elder = style in ("elder_male", "elder_female", "monk")
    is_rugged_male = style in ("male_tanned", "male_deep")

    # ------------------------------------------------------------------
    # 1. Silky analytic NumPy float32 skin shading (strictly inside [0.10..0.90])
    # ------------------------------------------------------------------
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    base_arr = np.empty((W, W, 3), dtype=np.float32)
    base_arr[:, :, 0] = float(sr)
    base_arr[:, :, 1] = float(sg)
    base_arr[:, :, 2] = float(sb)

    def add_gauss(cx: float, cy: float, rx: float, ry: float, dr: float, dg: float, db: float) -> None:
        g = np.exp(-(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2))
        base_arr[:, :, 0] += g * dr
        base_arr[:, :, 1] += g * dg
        base_arr[:, :, 2] += g * db

    # Forehead sunlight, nose bridge light, cheekbone highlights & chin warmth
    add_gauss(0.500, 0.275, 0.140, 0.068, 10.5, 8.8, 7.2)
    add_gauss(0.500, 0.492, 0.020, 0.056, 14.5, 12.0, 9.2)
    add_gauss(0.500, 0.538, 0.016, 0.015, 11.0, 9.0, 7.2)   # Nose tip soft gleam
    add_gauss(0.500, 0.785, 0.046, 0.036, 7.5, 6.0, 4.8)    # Chin highlight
    # Subtle cheekbone sunlit plane (just above blush)
    ck_hi = 1.05 if is_pa else (0.90 if is_fem else 0.55)
    add_gauss(0.325, 0.515, 0.056, 0.032, 7.5 * ck_hi, 6.2 * ck_hi, 5.2 * ck_hi)
    add_gauss(0.675, 0.515, 0.056, 0.032, 7.5 * ck_hi, 6.2 * ck_hi, 5.2 * ck_hi)

    # Gentle sculpted temple & lower-jaw contour (smooth, zero blotches!)
    jaw_sh = 0.78 if (is_pa or is_child) else (0.90 if is_fem else 1.05)
    add_gauss(0.205, 0.435, 0.064, 0.130, -10.5 * jaw_sh, -9.5 * jaw_sh, -8.2 * jaw_sh)
    add_gauss(0.795, 0.435, 0.064, 0.130, -10.5 * jaw_sh, -9.5 * jaw_sh, -8.2 * jaw_sh)
    add_gauss(0.295, 0.730, 0.072, 0.072, -8.0 * jaw_sh, -7.2 * jaw_sh, -6.2 * jaw_sh)
    add_gauss(0.705, 0.730, 0.072, 0.072, -8.0 * jaw_sh, -7.2 * jaw_sh, -6.2 * jaw_sh)

    # Subtle healthy coastal Vietnamese cheek blush
    if is_pa:
        # Very subtle, refined rosy-peach blush for Phuong Anh
        add_gauss(0.312, 0.552, 0.076, 0.052, 13.5, -5.8, -4.8)
        add_gauss(0.688, 0.552, 0.076, 0.052, 13.5, -5.8, -4.8)
    elif is_child:
        add_gauss(0.315, 0.555, 0.078, 0.054, 17.5, -8.2, -7.2)
        add_gauss(0.685, 0.555, 0.078, 0.054, 17.5, -8.2, -7.2)
    elif is_young_fem:
        add_gauss(0.312, 0.555, 0.074, 0.052, 14.5, -7.2, -6.2)
        add_gauss(0.688, 0.555, 0.074, 0.052, 14.5, -7.2, -6.2)
    elif style == "elder_female":
        add_gauss(0.315, 0.558, 0.070, 0.050, 9.5, -4.8, -4.2)
        add_gauss(0.685, 0.558, 0.070, 0.050, 9.5, -4.8, -4.2)
    else:
        add_gauss(0.315, 0.558, 0.072, 0.050, 6.2, -2.8, -2.5)
        add_gauss(0.685, 0.558, 0.072, 0.050, 6.2, -2.8, -2.5)

    # Soft orbital socket shading centered around exact V10 eyes (u=0.365/0.635, v=0.435)
    soc_k = 0.78 if (is_pa or is_child) else (0.90 if is_fem else 1.08)
    add_gauss(0.365, 0.422, 0.068, 0.032, -13.5 * soc_k, -12.0 * soc_k, -10.5 * soc_k)
    add_gauss(0.635, 0.422, 0.068, 0.032, -13.5 * soc_k, -12.0 * soc_k, -10.5 * soc_k)
    # Soft warm rosy eyelid wash on Phuong Anh & young females
    if is_young_fem:
        eyewash = 1.0 if is_pa else 0.75
        add_gauss(0.365, 0.415, 0.055, 0.016, 4.0 * eyewash, -5.5 * eyewash, -4.5 * eyewash)
        add_gauss(0.635, 0.415, 0.055, 0.016, 4.0 * eyewash, -5.5 * eyewash, -4.5 * eyewash)
    # Delicate under-eye contour
    add_gauss(0.365, 0.468, 0.052, 0.015, -7.5 * soc_k, -6.8 * soc_k, -5.8 * soc_k)
    add_gauss(0.635, 0.468, 0.052, 0.015, -7.5 * soc_k, -6.8 * soc_k, -5.8 * soc_k)

    # Nose bridge lateral shading, under-nose shadow, philtrum hollow & lower-lip shadow
    add_gauss(0.468, 0.500, 0.016, 0.050, -12.5, -11.0, -9.5)
    add_gauss(0.532, 0.500, 0.016, 0.050, -12.5, -11.0, -9.5)
    add_gauss(0.500, 0.562, 0.028, 0.015, -17.0, -15.0, -13.0)
    add_gauss(0.500, 0.598, 0.010, 0.025, -8.5, -7.5, -6.5)
    add_gauss(0.500, 0.684, 0.038, 0.013, -14.5, -13.0, -11.5)

    # Very subtle mature lower-jaw warmth on tanned/deep coastal sailors (zero harsh dots!)
    if is_rugged_male:
        add_gauss(0.500, 0.745, 0.115, 0.078, -6.5, -6.0, -5.0)

    # Smooth edge fade mask so [0..0.10] and [0.90..1.0] stay 100.0% pure skin_rgb!
    mx = np.clip((np.minimum(xx, 1.0 - xx) - 0.10) / 0.08, 0.0, 1.0)
    my_m = np.clip((np.minimum(yy, 1.0 - yy) - 0.10) / 0.08, 0.0, 1.0)
    mask = (mx * my_m)[:, :, None]
    pure = np.array([float(sr), float(sg), float(sb)], dtype=np.float32)[None, None, :]
    blended = pure * (1.0 - mask) + np.clip(base_arr, 0.0, 255.0) * mask
    img = Image.fromarray(np.clip(blended, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")

    # ------------------------------------------------------------------
    # 2. Expressive Semi-Realistic Vietnamese Eyes (u=0.365/0.635, v=0.435)
    # ------------------------------------------------------------------
    eye_y = W * 0.435
    eye_dx = W * 0.135  # u_left=0.365, u_right=0.635!
    if is_pa:
        eye_rx = W * 0.060
        eye_ry = W * 0.0265
        outer_lift = 0.16
    elif is_child:
        eye_rx = W * 0.059
        eye_ry = W * 0.0280
        outer_lift = 0.10
    elif is_young_fem:
        eye_rx = W * 0.058
        eye_ry = W * 0.0250
        outer_lift = 0.15
    elif style == "elder_female":
        eye_rx = W * 0.055
        eye_ry = W * 0.0220
        outer_lift = 0.08
    elif style in ("elder_male", "monk"):
        eye_rx = W * 0.054
        eye_ry = W * 0.0202
        outer_lift = 0.06
    else:
        eye_rx = W * 0.056
        eye_ry = W * 0.0228
        outer_lift = 0.11

    for sign in (-1, 1):
        cx = W * 0.500 + sign * eye_dx
        almond_pts = _almond_eye_points(cx, eye_y, eye_rx, eye_ry, sign, outer_lift=outer_lift)
        upper_pts = almond_pts[:25]
        lower_pts = [almond_pts[0]] + list(reversed(almond_pts[25:])) + [almond_pts[24]]

        # Softly anti-aliased eye mask
        eye_mask = Image.new("L", (W, W), 0)
        ImageDraw.Draw(eye_mask).polygon(almond_pts, fill=255)
        eye_mask = eye_mask.filter(ImageFilter.GaussianBlur(radius=0.8))

        eye_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        el_d = ImageDraw.Draw(eye_layer, "RGBA")

        # 3D-shaded natural warm sclera (brighter center, gently shadowed edges)
        el_d.polygon(almond_pts, fill=(230, 224, 220, 255))
        sclera_core = _almond_eye_points(cx, eye_y + 1.0, eye_rx * 0.80, eye_ry * 0.88, sign, outer_lift=outer_lift)
        el_d.polygon(sclera_core, fill=(246, 243, 240, 255))

        # Delicate inner pink lacrimal caruncle + tiny wet specular dot
        car_x = cx - sign * (eye_rx * 0.88)
        el_d.ellipse([car_x - 7, eye_y - 4.5, car_x + 7, eye_y + 5.5], fill=(214, 146, 138, 200))
        el_d.ellipse([car_x - 2, eye_y - 1.5, car_x + 2, eye_y + 2.0], fill=(248, 222, 218, 170))

        # Rich Vietnamese deep espresso-chestnut iris tucked slightly beneath upper lid
        iris_r = eye_ry * (1.10 if (is_pa or is_child) else 1.04)
        iy_c = eye_y - eye_ry * 0.05
        # Soft dark limbal ring
        el_d.ellipse([cx - iris_r, iy_c - iris_r, cx + iris_r, iy_c + iris_r], fill=(28, 18, 14, 255))
        # Outer espresso iris
        ir_mid = iris_r * 0.88
        el_d.ellipse([cx - ir_mid, iy_c - ir_mid, cx + ir_mid, iy_c + ir_mid], fill=(52, 31, 21, 255))
        # Warm backlit lower iris crescent (adds luminous life!)
        ir_warm = iris_r * 0.76
        el_d.ellipse([cx - ir_warm, iy_c - ir_warm * 0.55, cx + ir_warm, iy_c + ir_warm * 1.08],
                     fill=(88, 54, 34, 235))
        if is_pa or is_child or is_young_fem:
            ir_amber = iris_r * 0.58
            el_d.ellipse([cx - ir_amber, iy_c + ir_amber * 0.05, cx + ir_amber, iy_c + ir_amber * 1.15],
                         fill=(116, 74, 46, 175))

        # Fine radial iris fibers around pupil
        for k in range(28):
            ang = (k / 28.0) * math.tau + (0.12 if sign > 0 else 0.0)
            r0 = iris_r * 0.44
            r1 = iris_r * (0.84 if k % 2 == 0 else 0.74)
            fcol = (112, 72, 44, 105) if (k % 2 == 0) else (34, 20, 14, 115)
            el_d.line([
                (cx + math.cos(ang) * r0, iy_c + math.sin(ang) * r0),
                (cx + math.cos(ang) * r1, iy_c + math.sin(ang) * r1),
            ], fill=fcol, width=2)

        # Deep crisp velvet pupil
        pup_r = iris_r * (0.47 if is_pa else (0.50 if is_child else 0.44))
        el_d.ellipse([cx - pup_r, iy_c - pup_r, cx + pup_r, iy_c + pup_r], fill=(12, 9, 9, 255))

        # Translucent soft shadow cast by upper lashes across top 30% of eye
        sh_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        sh_d = ImageDraw.Draw(sh_layer, "RGBA")
        sh_d.rectangle([cx - eye_rx - 6, eye_y - eye_ry - 8, cx + eye_rx + 6, eye_y - eye_ry * 0.30],
                       fill=(22, 16, 18, 86))
        sh_layer = sh_layer.filter(ImageFilter.GaussianBlur(radius=3.5))
        eye_layer = Image.alpha_composite(eye_layer, sh_layer)
        el_d = ImageDraw.Draw(eye_layer, "RGBA")

        # Rich expressive catchlights (key sunlit oval upper-left + soft bounce lower-right + rim sparkle!)
        cl_rx = max(3.6, iris_r * (0.24 if is_pa else (0.25 if is_child else 0.21)))
        cl_ry = cl_rx * 0.85
        clx = cx - iris_r * 0.34
        cly = iy_c - iris_r * 0.28
        el_d.ellipse([clx - cl_rx, cly - cl_ry, clx + cl_rx, cly + cl_ry], fill=(255, 254, 250, 248))
        # Tiny pinpoint sparkle next to key light on Phuong Anh / child / young female
        if is_pa or is_child or is_young_fem:
            sp_r = cl_rx * 0.42
            el_d.ellipse([clx + cl_rx * 1.15 - sp_r, cly - cl_ry * 0.6 - sp_r,
                          clx + cl_rx * 1.15 + sp_r, cly - cl_ry * 0.6 + sp_r], fill=(255, 252, 245, 210))
        # Soft lower-right ambient bounce light
        cl2_r = max(2.2, iris_r * 0.13)
        el_d.ellipse([cx + iris_r * 0.30 - cl2_r, iy_c + iris_r * 0.28 - cl2_r,
                      cx + iris_r * 0.30 + cl2_r, iy_c + iris_r * 0.28 + cl2_r], fill=(255, 248, 236, 185))

        img.paste(eye_layer, (0, 0), eye_mask)

        # Soft lid crease & lash line drawn on a slightly feathered RGBA overlay
        lid_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lid_layer, "RGBA")

        # Natural Vietnamese upper eyelid crease (soft feathered fold strictly below brow_band_v!)
        crease_off = 8.0 if is_pa else (7.4 if is_fem else (6.5 if is_child else 6.8))
        crease_pts = []
        for i, (px, py) in enumerate(upper_pts[2:-1]):
            frac = i / max(1, len(upper_pts[2:-1]) - 1)
            # Taper softly toward inner corner (natural Vietnamese tapered double eyelid!)
            taper = 0.55 + 0.45 * math.sin(frac * math.pi * 0.85 + 0.15)
            crease_pts.append((px, py - crease_off * taper))
        crease_col = (*clamp_rgb(sr - 58, sg - 52, sb - 46), 148 if is_fem else 135)
        ld.line(crease_pts, fill=crease_col, width=3, joint="curve")

        # Subtle lower lash margin (soft warm taupe, fading toward inner corner)
        lower_col = (*clamp_rgb(sr - 64, sg - 58, sb - 52), 125)
        ld.line(lower_pts[4:-2], fill=lower_col, width=3, joint="curve")

        lid_layer = lid_layer.filter(ImageFilter.GaussianBlur(radius=1.4))
        img = Image.alpha_composite(img, lid_layer)

        # Crisp tapered upper lash line + delicate individual eyelashes!
        lash_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        lash_d = ImageDraw.Draw(lash_layer, "RGBA")
        lash_w_base = 8 if is_pa else (7 if is_young_fem else (6 if is_child else 5))
        # Taper thickness across upper lid (thinner inner corner, fuller mid-outer lash line)
        for i in range(len(upper_pts) - 1):
            t_l = i / max(1, len(upper_pts) - 2)
            seg_w = max(2, int(round(lash_w_base * (0.48 + 0.65 * math.sin(t_l * math.pi * 0.82 + 0.12)))))
            lash_d.line([upper_pts[i], upper_pts[i + 1]], fill=(22, 16, 15, 248), width=seg_w)

        if is_pa or is_young_fem:
            # Graceful tapered outer lash sweep + short delicate curved wisps hugging outer 35% of upper lid
            ox, oy = upper_pts[-1]
            # Soft velvety outer wing lift (no spiky vertical lines!)
            lash_d.line([upper_pts[-3], upper_pts[-1], (ox + sign * 8.5, oy - 4.2)],
                        fill=(24, 17, 15, 222 if is_pa else 198), width=5 if is_pa else 4, joint="curve")
            n_lashes = 6 if is_pa else 5
            for li in range(n_lashes):
                idx = int(17 + (li / max(1, n_lashes - 1)) * 7)
                lx0, ly0 = upper_pts[idx]
                prog = li / max(1, n_lashes - 1)
                llen = (5.0 + 4.8 * prog) * (1.06 if is_pa else 0.90)
                # Sweeps tangentially outward & slightly upward (hugging lid curve, never crossing crease!)
                ang_rad = math.radians(-30 + prog * 14)
                dx_l = sign * math.cos(ang_rad) * llen
                dy_l = math.sin(ang_rad) * llen
                lash_d.line([(lx0, ly0), (lx0 + dx_l * 0.55, ly0 + dy_l * 0.45), (lx0 + dx_l, ly0 + dy_l)],
                            fill=(26, 18, 16, int(175 - 25 * prog)), width=2, joint="curve")
        elif style == "elder_female":
            ox, oy = upper_pts[-1]
            lash_d.line([(ox - sign * 2, oy), (ox + sign * 5, oy - 2)], fill=(36, 28, 26, 155), width=2)

        lash_layer = lash_layer.filter(ImageFilter.GaussianBlur(radius=0.6))
        img = Image.alpha_composite(img, lash_layer)

        # ------------------------------------------------------------------
        # 3. Softly Feathered Natural Vietnamese Eyebrows (strictly inside brow_band_v!)
        # ------------------------------------------------------------------
        brow_y = W * (0.375 if is_child else (0.376 if is_fem else 0.377))
        if style in ("elder_male", "elder_female"):
            brow_base = (104, 99, 95)
            brow_hi = (138, 134, 128)
            brow_alpha = 205
        elif style == "monk":
            brow_base = (86, 80, 76)
            brow_hi = (118, 112, 106)
            brow_alpha = 210
        elif is_pa:
            brow_base = (40, 26, 20)
            brow_hi = (66, 46, 35)
            brow_alpha = 220
        elif is_fem:
            brow_base = (38, 26, 20)
            brow_hi = (64, 46, 34)
            brow_alpha = 222
        elif is_child:
            brow_base = (48, 35, 26)
            brow_hi = (74, 56, 42)
            brow_alpha = 198
        else:
            brow_base = (26, 18, 14)
            brow_hi = (48, 35, 28)
            brow_alpha = 236

        h_head = 13.5 if style in ("male", "male_tanned", "male_deep", "elder_male") else (
            8.6 if is_pa else (8.8 if is_fem else (8.0 if is_child else 10.6))
        )
        h_arch = h_head * 0.78
        h_tail = 2.6
        arch_lift = 12.2 if is_pa else (11.0 if is_fem else (7.2 if is_teen else 5.8))

        bx0 = cx - sign * (eye_rx * 1.04)  # medial brow head
        bx1 = cx + sign * (eye_rx * 0.28)  # graceful arch peak
        bx2 = cx + sign * (eye_rx * 1.18)  # tapered lateral tail
        by0 = brow_y + 4.8
        by1 = brow_y - arch_lift
        by2 = brow_y + (2.0 if is_fem else 4.8)

        def _brow_spine(t: float) -> Tuple[float, float, float]:
            # Quadratic Bezier along brow arch + smooth half-height
            u1 = 1.0 - t
            px = u1 * u1 * bx0 + 2 * u1 * t * bx1 + t * t * bx2
            py = u1 * u1 * by0 + 2 * u1 * t * by1 + t * t * by2
            hh = (u1 * h_head * 0.56 + t * h_tail * 0.56) * (0.96 + 0.16 * math.sin(t * math.pi))
            if t < 0.18:
                hh *= (0.80 + 0.20 * (t / 0.18))
            return px, py, hh

        # (a) Soft feathered under-tint layer
        brow_soft = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        bsd = ImageDraw.Draw(brow_soft, "RGBA")
        top_edge, bot_edge = [], []
        for i in range(17):
            t = i / 16.0
            px, py, hh = _brow_spine(t)
            top_edge.append((px, py - hh))
            bot_edge.append((px, py + hh))
        bsd.polygon(top_edge + list(reversed(bot_edge)), fill=(*brow_base, int(brow_alpha * 0.74)))
        brow_soft = brow_soft.filter(ImageFilter.GaussianBlur(radius=2.8))
        img = Image.alpha_composite(img, brow_soft)

        # (b) Fine directional individual brow hairs!
        brow_hairs = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        bhd = ImageDraw.Draw(brow_hairs, "RGBA")
        n_hairs = 46 if not is_fem else 40
        for hi in range(n_hairs):
            t = hi / max(1, n_hairs - 1)
            px, py, hh = _brow_spine(t)
            jitter_y = float(rng.uniform(-0.32, 0.32)) * hh
            hx0 = px - sign * (4.0 + 3.0 * (1.0 - t))
            hy0 = py + jitter_y + (hh * 0.44 if t < 0.35 else hh * 0.14)
            hx1 = px + sign * (7.5 + 5.0 * t)
            hy1 = py + jitter_y - (hh * 0.52 if t < 0.35 else (hh * 0.18 if t < 0.72 else -hh * 0.34))
            col_h = brow_hi if (hi % 3 == 0) else brow_base
            fade_edge = min(1.0, t / 0.12) * min(1.0, (1.0 - t) / 0.15 + 0.25)
            alpha_h = int(brow_alpha * 0.84 * clampf(fade_edge, 0.28, 1.0))
            bhd.line([(hx0, hy0), (hx1, hy1)], fill=(*col_h, alpha_h), width=2)
        brow_hairs = brow_hairs.filter(ImageFilter.GaussianBlur(radius=0.80))
        img = Image.alpha_composite(img, brow_hairs)

        # Subtle warm crow's-feet laugh lines on elder_male, elder_female, monk
        if is_elder:
            age_l = Image.new("RGBA", (W, W), (0, 0, 0, 0))
            ad = ImageDraw.Draw(age_l, "RGBA")
            cf_col = (*clamp_rgb(sr - 38, sg - 34, sb - 30), 76)
            ox, oy = upper_pts[-1]
            ad.line([(ox + sign * 6, oy - 1), (ox + sign * 22, oy - 8)], fill=cf_col, width=2)
            ad.line([(ox + sign * 8, oy + 4), (ox + sign * 23, oy + 4)], fill=cf_col, width=2)
            ad.line([(ox + sign * 6, oy + 9), (ox + sign * 20, oy + 14)], fill=cf_col, width=2)
            age_l = age_l.filter(ImageFilter.GaussianBlur(radius=2.2))
            img = Image.alpha_composite(img, age_l)

    # ------------------------------------------------------------------
    # 4. Sculpted Nose Nostrils & Alar Wing Shading (u=0.500, v=0.548)
    # ------------------------------------------------------------------
    ny = W * 0.548
    nose_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    nd = ImageDraw.Draw(nose_layer, "RGBA")
    nostril_col = (*clamp_rgb(sr - 72, sg - 63, sb - 55), 165)
    wing_col = (*clamp_rgb(sr - 46, sg - 41, sb - 36), 118)
    nw = 22 if is_fem or is_child else 25
    # Delicate teardrop nostrils
    nd.ellipse([W * 0.5 - nw * 0.95, ny - 4, W * 0.5 - nw * 0.34, ny + 7], fill=nostril_col)
    nd.ellipse([W * 0.5 + nw * 0.34, ny - 4, W * 0.5 + nw * 0.95, ny + 7], fill=nostril_col)
    # Subtle alar crease curves
    nd.arc([W * 0.5 - nw * 1.55, ny - 15, W * 0.5 - nw * 0.45, ny + 10], start=105, end=235, fill=wing_col, width=3)
    nd.arc([W * 0.5 + nw * 0.45, ny - 15, W * 0.5 + nw * 1.55, ny + 10], start=305, end=75, fill=wing_col, width=3)
    # Soft under-columella arc
    nd.arc([W * 0.5 - nw * 0.80, ny - 7, W * 0.5 + nw * 0.80, ny + 12], start=20, end=160,
           fill=(*clamp_rgb(sr - 50, sg - 44, sb - 39), 115), width=3)
    nose_layer = nose_layer.filter(ImageFilter.GaussianBlur(radius=1.6))
    img = Image.alpha_composite(img, nose_layer)

    # ------------------------------------------------------------------
    # 5. Soft Natural Lips with Cupid's Bow & Satin Sheen (u=0.500, v=0.653)
    # ------------------------------------------------------------------
    my = W * 0.653
    mw = W * (0.068 if is_pa else (0.067 if is_child else (0.065 if is_fem else 0.070)))
    if is_pa:
        # Graceful warm peach-pink lips for Phuong Anh
        up_lip_col = (196, 108, 102, 232)
        lo_lip_col = (216, 128, 122, 228)
        lip_hi = (246, 186, 178, 175)
        smile_lift = 3.2
    elif is_young_fem:
        up_lip_col = (188, 92, 92, 230)
        lo_lip_col = (210, 114, 112, 226)
        lip_hi = (238, 162, 158, 165)
        smile_lift = 2.6
    elif style == "elder_female":
        up_lip_col = (172, 96, 94, 215)
        lo_lip_col = (192, 116, 112, 210)
        lip_hi = (216, 148, 144, 125)
        smile_lift = 2.4
    elif is_child:
        up_lip_col = (192, 104, 98, 222)
        lo_lip_col = (214, 128, 122, 218)
        lip_hi = (238, 170, 162, 150)
        smile_lift = 3.2
    else:
        # Natural warm terracotta-brown skin-harmonized male/elder/monk lips
        up_lip_col = (*clamp_rgb(sr - 44, sg - 58, sb - 52), 218)
        lo_lip_col = (*clamp_rgb(sr - 24, sg - 42, sb - 38), 208)
        lip_hi = (*clamp_rgb(sr - 2, sg - 20, sb - 18), 115)
        smile_lift = 2.4 if style == "monk" else 1.5

    lip_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    lpd = ImageDraw.Draw(lip_layer, "RGBA")

    # Upper lip polygon with sculpted Cupid's bow
    up_poly = [
        (W * 0.5 - mw,        my + 2.5 - smile_lift),
        (W * 0.5 - mw * 0.44, my - 10.5),
        (W * 0.5 - mw * 0.17, my - 14.2),
        (W * 0.5,             my - 10.0),  # Cupid's bow valley
        (W * 0.5 + mw * 0.17, my - 14.2),
        (W * 0.5 + mw * 0.44, my - 10.5),
        (W * 0.5 + mw,        my + 2.5 - smile_lift),
        (W * 0.5 + mw * 0.48, my + 5.6),
        (W * 0.5,             my + 6.6),
        (W * 0.5 - mw * 0.48, my + 5.6),
    ]
    lpd.polygon(up_poly, fill=up_lip_col)

    # Lower lip polygon (softly full & naturally shaded)
    lo_poly = [
        (W * 0.5 - mw * 0.88, my + 3.2 - smile_lift * 0.7),
        (W * 0.5 - mw * 0.48, my + 5.8),
        (W * 0.5,             my + 6.8),
        (W * 0.5 + mw * 0.48, my + 5.8),
        (W * 0.5 + mw * 0.88, my + 3.2 - smile_lift * 0.7),
        (W * 0.5 + mw * 0.52, my + 20.0),
        (W * 0.5,             my + 23.0),
        (W * 0.5 - mw * 0.52, my + 20.0),
    ]
    lpd.polygon(lo_poly, fill=lo_lip_col)

    # Soft sunlit lower-lip center sheen
    lpd.ellipse([W * 0.5 - mw * 0.36, my + 9.2, W * 0.5 + mw * 0.36, my + 18.2], fill=lip_hi)
    # Delicate Cupid's bow upper rim highlight
    lpd.line([
        (W * 0.5 - mw * 0.24, my - 13.0),
        (W * 0.5 - mw * 0.14, my - 14.8),
        (W * 0.5,             my - 11.2),
        (W * 0.5 + mw * 0.14, my - 14.8),
        (W * 0.5 + mw * 0.24, my - 13.0),
    ], fill=(*clamp_rgb(sr + 22, sg + 18, sb + 15), 130), width=3, joint="curve")

    # Softly blur lip silhouette into skin (zero sticker edge!)
    lip_layer = lip_layer.filter(ImageFilter.GaussianBlur(radius=1.8))
    img = Image.alpha_composite(img, lip_layer)

    # Crisp subtle lip parting crease (feathered cleanly without corner dots!) & velvety under-lip contour
    crease_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    cd = ImageDraw.Draw(crease_layer, "RGBA")
    crease_col = (*clamp_rgb(sr - 88, sg - 82, sb - 74), 192)
    smile_pts = [
        (W * 0.5 - mw + 1.0,  my + 1.2 - smile_lift),
        (W * 0.5 - mw * 0.50, my + 5.8),
        (W * 0.5,             my + 6.8),
        (W * 0.5 + mw * 0.50, my + 5.8),
        (W * 0.5 + mw - 1.0,  my + 1.2 - smile_lift),
    ]
    cd.line(smile_pts, fill=crease_col, width=3, joint="curve")
    crease_layer = crease_layer.filter(ImageFilter.GaussianBlur(radius=1.2))
    img = Image.alpha_composite(img, crease_layer)

    # Velvety soft shadow directly under lower lip (broad Gaussian blur -> zero hard outline!)
    ul_shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ulsd = ImageDraw.Draw(ul_shadow, "RGBA")
    ulsd.arc([W * 0.5 - mw * 0.54, my + 16.0, W * 0.5 + mw * 0.54, my + 31.0],
             start=26, end=154, fill=(*clamp_rgb(sr - 48, sg - 43, sb - 39), 96), width=5)
    ul_shadow = ul_shadow.filter(ImageFilter.GaussianBlur(radius=3.4))
    img = Image.alpha_composite(img, ul_shadow)

    # Gentle age lines (soft outward-curving nasolabial smile folds + subtle forehead wisdom lines)
    if is_elder:
        el_age = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        ead = ImageDraw.Draw(el_age, "RGBA")
        nl_col = (*clamp_rgb(sr - 36, sg - 32, sb - 28), 68)
        for sgn in (-1, 1):
            # Starts gracefully outside nose wing and arcs gently outward around cheek toward mouth corner
            nl_pts = [
                (W * 0.5 + sgn * 44.0, ny + 6.0),
                (W * 0.5 + sgn * 72.0, (ny + my) * 0.5 + 2.0),
                (W * 0.5 + sgn * 90.0, my + 2.0),
                (W * 0.5 + sgn * 94.0, my + 18.0),
            ]
            ead.line(nl_pts, fill=nl_col, width=4, joint="curve")
        # Very subtle warm forehead wisdom lines
        fh_col = (*clamp_rgb(sr - 26, sg - 22, sb - 19), 52)
        for fy_uv in (0.262, 0.296):
            fy = W * fy_uv
            ead.arc([W * 0.36, fy - 12, W * 0.64, fy + 22], start=208, end=332, fill=fh_col, width=3)
        el_age = el_age.filter(ImageFilter.GaussianBlur(radius=3.8))
        img = Image.alpha_composite(img, el_age)

    # ------------------------------------------------------------------
    # 6. Strictly enforce 100% pristine pure skin corner [0.00..0.09]
    # ------------------------------------------------------------------
    draw_f = ImageDraw.Draw(img, "RGBA")
    pad = int(W * 0.095)
    draw_f.rectangle([0, 0, pad, pad], fill=(sr, sg, sb, 255))

    out = img.convert("RGB").resize((S, S), Image.Resampling.LANCZOS)
    # Re-stamp exact uniform pure skin_rgb over [0:46, 0:46] (0.00..0.090) after LANCZOS!
    arr = np.array(out, dtype=np.uint8)
    arr[0:46, 0:46, 0] = sr
    arr[0:46, 0:46, 1] = sg
    arr[0:46, 0:46, 2] = sb
    Image.fromarray(arr, mode="RGB").save(TEX_DIR / filename, optimize=True)


# ==============================================================================
# PART 2: SHARP PBR CLOTH MAPS (512x512 NORMAL, 256x256 ROUGHNESS, 512x512 TROUSERS)
# ==============================================================================
def generate_cloth_pbr_maps_v10() -> None:
    """
    1. fabric_cloth_normal.png (512x512 RGB): ultra-fine seamless diagonal cotton twill weave
       normal map without pitting, blotches, or cardboard 45-deg stripes.
    2. fabric_cloth_rough.png (256x256 L): seamless matte cotton micro-roughness (0.76..0.88).
    3. trousers_fabric.png (512x512 RGB): 100% seamless periodic woven gabardine twill
       with soft seamless vertical weave/crease (safe at uv1_scale=3x3 across trousers, robes, hats).
    """
    # 1. 512x512 Fine Cotton Twill Normal Map (strictly periodic modulo 512)
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    # Interlocking 2/2 twill micro-weave (period 4px & 8px yarns -> fine & ultra-clean at uv1_scale=1..3!)
    kx = xx * (2.0 * math.pi / 4.0)
    ky = yy * (2.0 * math.pi / 4.0)
    twill_phase = (xx + yy) * (2.0 * math.pi / 8.0)
    # Subtle smooth harmonic weave (zero high-freq pitting or blotchy low-freq blobs)
    height = (
        0.34 * np.sin(kx) * np.sin(ky)
        + 0.22 * np.cos(kx)
        + 0.22 * np.cos(ky)
        + 0.16 * np.sin(twill_phase)
        + 0.06 * np.cos((xx - yy) * (2.0 * math.pi / 16.0))
        + 0.04 * np.sin(xx * (2.0 * math.pi / 64.0)) * np.cos(yy * (2.0 * math.pi / 64.0))
    )
    gx = 0.5 * (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1))
    gy = 0.5 * (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0))
    strength = 0.24
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([(nx / ln) * 0.5 + 0.5, (ny / ln) * 0.5 + 0.5, (nz / ln) * 0.5 + 0.5], axis=-1)
    Image.fromarray(np.clip(nrm * 255.0, 0, 255).astype(np.uint8), mode="RGB").save(
        TEX_DIR / "fabric_cloth_normal.png", optimize=True
    )

    # 2. 256x256 Seamless Matte Cloth Roughness Map
    R = 256
    ry, rx = np.mgrid[0:R, 0:R].astype(np.float32)
    r_weave = (
        0.40 * np.sin((rx + ry) * (2.0 * math.pi / 4.0))
        + 0.30 * np.sin(rx * (2.0 * math.pi / 4.0)) * np.cos(ry * (2.0 * math.pi / 4.0))
        + 0.20 * np.sin(rx * (2.0 * math.pi / 16.0)) * np.cos(ry * (2.0 * math.pi / 16.0))
        + 0.10 * np.cos((rx - ry) * (2.0 * math.pi / 64.0))
    )
    rough = np.clip(0.82 + r_weave * 0.048, 0.75, 0.89)
    Image.fromarray((rough * 255.0).astype(np.uint8), mode="L").save(
        TEX_DIR / "fabric_cloth_rough.png", optimize=True
    )

    # 3. 512x512 100% Strictly Seamless Woven Gabardine Twill (tiles cleanly at uv1_scale=3x3!)
    #    Used across Mat_Trousers, Mat_Shin, Monk robe, Kasaya sash, backpacks & boonie hats:
    #    ZERO isolated pocket slashes or horizontal hem bars; every harmonic is integer-periodic mod 512!
    ST = 512
    yy_t, xx_t = np.mgrid[0:ST, 0:ST].astype(np.float32)
    u_t = xx_t / float(ST)
    v_t = yy_t / float(ST)
    # Crisp 2/2 diagonal gabardine twill micro-weave (periods 4px, 8px, 16px -- all divide 512 evenly!)
    tw_fine = np.sin((xx_t + yy_t) * (2.0 * math.pi / 4.0)) * 2.6
    tw_cross = np.sin(xx_t * (2.0 * math.pi / 4.0)) * np.cos(yy_t * (2.0 * math.pi / 4.0)) * 1.7
    tw_rib = np.sin((xx_t + yy_t * 2.0) * (2.0 * math.pi / 8.0)) * 1.1
    # Subtle periodic vertical gabardine weave/crease sheen + gentle cloth drape (strictly seamless X & Y!)
    vert_crease = (
        np.cos(u_t * math.tau * 2.0) * 3.4
        + np.sin(u_t * math.tau * 4.0) * 1.4
        + np.cos(u_t * math.tau * 16.0) * 0.8
    )
    soft_drape = (
        np.cos(v_t * math.tau * 2.0) * 1.6
        + np.sin((u_t - v_t) * math.tau * 2.0) * 1.2
        + np.sin(u_t * math.tau * 8.0) * np.cos(v_t * math.tau * 8.0) * 1.1
    )
    arr = np.empty((ST, ST, 3), dtype=np.float32)
    for c, base_c in enumerate((224.0, 226.0, 230.0)):
        arr[:, :, c] = base_c + tw_fine + tw_cross + tw_rib + vert_crease + soft_drape
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").save(
        TEX_DIR / "trousers_fabric.png", optimize=True
    )


# ==============================================================================
# SHARED HIGH-CRAFT 2x SUPERSAMPLED GARMENT & MOTIF PRIMITIVES (W = 1024)
# ==============================================================================
def draw_stitched_line(d: ImageDraw.ImageDraw, p0: Tuple[float, float], p1: Tuple[float, float],
                       col: Tuple[int, int, int], dash: int = 10, gap: int = 6, width: int = 2) -> None:
    x0, y0 = p0
    x1, y1 = p1
    dist = math.hypot(x1 - x0, y1 - y0)
    if dist < 1e-3:
        return
    ux, uy = (x1 - x0) / dist, (y1 - y0) / dist
    step = dash + gap
    pos = 0.0
    while pos < dist:
        e = min(dist, pos + dash)
        d.line([(x0 + ux * pos, y0 + uy * pos), (x0 + ux * e, y0 + uy * e)], fill=col, width=width)
        pos += step


def make_woven_fabric(
    W: int,
    base_rgb: Tuple[int, int, int],
    fabric_type: str = "twill",
    weave_amp: float = 3.2,
    fold_amp: float = 5.5,
    seed: int = 42,
) -> Image.Image:
    """
    Creates realistic high-craft fabric base aligned to unified Mat_Shirt UV:
      Torso u in [0.00..0.76] (front center u=0.38, left side u=0.19, right side u=0.57)
      Sleeves u in [0.79..0.99]
    """
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    u = xx / float(W)
    v = yy / float(W)

    if fabric_type == "silk":
        # Luminous vertical sheen + silky flowing folds
        weave = np.sin((xx + yy) * (2.0 * math.pi / 6.0)) * (weave_amp * 0.25)
        sheen = (
            np.exp(-(((u - 0.34) / 0.085) ** 2 + ((v - 0.34) / 0.22) ** 2)) * (fold_amp * 1.35)
            + np.exp(-(((u - 0.42) / 0.085) ** 2 + ((v - 0.34) / 0.22) ** 2)) * (fold_amp * 1.15)
            + np.sin(u * (2.0 * math.pi / 0.19)) * (fold_amp * 0.55)
            + np.cos((u * 3.0 + v * 0.8) * math.pi) * (fold_amp * 0.35)
        )
        delta = weave + sheen
    elif fabric_type == "linen":
        # Authentic organic raw linen slubs (horizontal & vertical fiber variations)
        rng = np.random.default_rng(seed)
        row_slub = rng.normal(0.0, 1.0, size=(W // 2,)).astype(np.float32)
        col_slub = rng.normal(0.0, 1.0, size=(W // 2,)).astype(np.float32)
        row_slub = np.repeat(row_slub, 2)[:, None] * (weave_amp * 0.72)
        col_slub = np.repeat(col_slub, 2)[None, :] * (weave_amp * 0.52)
        cross = np.sin(xx * (2.0 * math.pi / 5.0)) * np.cos(yy * (2.0 * math.pi / 5.0)) * (weave_amp * 0.42)
        folds = np.sin(u * (2.0 * math.pi / 0.19)) * (fold_amp * 0.55) + np.cos(v * math.pi * 2.0) * (fold_amp * 0.30)
        delta = row_slub + col_slub + cross + folds
    elif fabric_type == "pique":
        # Breathable honeycomb polo knit micro-dots
        p1 = np.sin(xx * (2.0 * math.pi / 6.0)) * np.sin(yy * (2.0 * math.pi / 6.0))
        p2 = np.cos((xx + 3.0) * (2.0 * math.pi / 6.0)) * np.cos((yy + 3.0) * (2.0 * math.pi / 6.0))
        weave = (p1 + 0.6 * p2) * (weave_amp * 0.85)
        folds = np.sin(u * (2.0 * math.pi / 0.19)) * (fold_amp * 0.55)
        delta = weave + folds
    elif fabric_type == "jersey":
        # Breathable athletic sports mesh micro-dimples
        mx = np.sin(xx * (2.0 * math.pi / 8.0)) ** 2
        my = np.sin(yy * (2.0 * math.pi / 8.0)) ** 2
        weave = (mx * my - 0.25) * (weave_amp * 1.45)
        folds = np.sin(u * (2.0 * math.pi / 0.19)) * (fold_amp * 0.65)
        delta = weave + folds
    else:
        # Crisp tailored twill / poplin
        twill = np.sin((xx + yy) * (2.0 * math.pi / 6.0)) * (weave_amp * 0.58)
        cross = np.sin(xx * (2.0 * math.pi / 6.0)) * np.cos(yy * (2.0 * math.pi / 6.0)) * (weave_amp * 0.36)
        folds = (
            np.sin(u * (2.0 * math.pi / 0.19)) * (fold_amp * 0.55)
            + np.cos(v * (2.0 * math.pi / 0.48)) * (fold_amp * 0.35)
        )
        delta = twill + cross + folds

    # Gentle anatomical torso shading (subtle side-seam AO at u=0.19/0.57, soft waist shading, light chest plane)
    torso_mask = np.clip((0.765 - u) / 0.02, 0.0, 1.0)
    side_ao = (
        np.exp(-(((u - 0.190) / 0.036) ** 2)) + np.exp(-(((u - 0.570) / 0.036) ** 2))
    ) * np.clip((v - 0.18) / 0.18, 0.0, 1.0) * (-fold_amp * 1.05) * torso_mask
    chest_light = np.exp(-(((u - 0.380) / 0.145) ** 2 + ((v - 0.320) / 0.175) ** 2)) * (fold_amp * 0.72) * torso_mask
    waist_dip = np.exp(-(((v - 0.690) / 0.085) ** 2)) * (-fold_amp * 0.42) * torso_mask
    delta = delta + side_ao + chest_light + waist_dip

    arr = np.empty((W, W, 3), dtype=np.float32)
    for c in range(3):
        arr[:, :, c] = base_rgb[c] + delta
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")


def draw_shadow_rect(im: Image.Image, box: List[int], offset: Tuple[int, int] = (3, 5),
                     alpha: int = 58, blur: float = 3.5) -> Image.Image:
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    x0, y0, x1, y1 = box
    sd.rectangle([x0 + offset[0], y0 + offset[1], x1 + offset[0], y1 + offset[1]], fill=(14, 18, 26, alpha))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=blur))
    return Image.alpha_composite(im.convert("RGBA"), sh).convert("RGB")


def draw_shadow_poly(im: Image.Image, pts: List[Tuple[float, float]], offset: Tuple[int, int] = (3, 5),
                     alpha: int = 62, blur: float = 3.8) -> Image.Image:
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    shifted = [(x + offset[0], y + offset[1]) for x, y in pts]
    sd.polygon(shifted, fill=(14, 18, 26, alpha))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=blur))
    return Image.alpha_composite(im.convert("RGBA"), sh).convert("RGB")


def draw_3d_button(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float,
                   fill_col: Tuple[int, int, int], rim_col: Tuple[int, int, int],
                   hi_col: Optional[Tuple[int, int, int]] = None) -> None:
    if hi_col is None:
        hi_col = shift_rgb(fill_col, 34, 34, 34)
    # Tiny drop shadow
    d.ellipse([cx - r + 1.5, cy - r + 2.2, cx + r + 1.5, cy + r + 2.2], fill=shift_rgb(rim_col, -18, -18, -18))
    # Main disc + rim
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill_col, outline=rim_col, width=2)
    # Inner bevel highlight
    ir = max(1.5, r * 0.62)
    d.arc([cx - ir, cy - ir, cx + ir, cy + ir], start=200, end=340, fill=hi_col, width=2)
    # Tiny center thread cross
    tr = max(1.2, r * 0.28)
    d.line([(cx - tr, cy - tr), (cx + tr, cy + tr)], fill=rim_col, width=1)
    d.line([(cx - tr, cy + tr), (cx + tr, cy - tr)], fill=rim_col, width=1)


def draw_frog_button(d: ImageDraw.ImageDraw, cx: float, cy: float,
                     col: Tuple[int, int, int], hi_col: Tuple[int, int, int],
                     dk_col: Tuple[int, int, int], scale: float = 1.0) -> None:
    """Traditional Vietnamese cloth frog button (khuy tau) with braided loops & central knot."""
    hw = 17.0 * scale
    hh = 4.5 * scale
    # Shadow
    d.line([(cx - hw, cy + 2.5), (cx + hw, cy + 2.5)], fill=dk_col, width=int(max(2, 4 * scale)))
    # Horizontal braided bar & tiny side trefoil loops
    d.rounded_rectangle([cx - hw, cy - hh, cx + hw, cy + hh], radius=hh, fill=col, outline=dk_col, width=2)
    d.line([(cx - hw + 3, cy - 1), (cx + hw - 3, cy - 1)], fill=hi_col, width=max(1, int(2 * scale)))
    # Central knot bead
    kr = 5.5 * scale
    d.ellipse([cx - kr, cy - kr, cx + kr, cy + kr], fill=hi_col, outline=dk_col, width=2)
    d.ellipse([cx - kr * 0.45, cy - kr * 0.45, cx + kr * 0.15, cy + kr * 0.15], fill=shift_rgb(hi_col, 24))


def draw_pocket(im: Image.Image, cx: int, cy: int, pw: int, ph: int,
                line_col: Tuple[int, int, int], fill_col: Tuple[int, int, int],
                btn_col: Optional[Tuple[int, int, int]] = None,
                flap_col: Optional[Tuple[int, int, int]] = None,
                rounded: bool = False) -> Image.Image:
    x0, y0, x1, y1 = cx - pw // 2, cy - ph // 2, cx + pw // 2, cy + ph // 2
    im = draw_shadow_rect(im, [x0, y0, x1, y1], (3, 5), 54, 3.2)
    d = ImageDraw.Draw(im)
    if rounded:
        d.rounded_rectangle([x0, y0, x1, y1], radius=14, fill=fill_col, outline=line_col, width=3)
    else:
        d.rectangle([x0, y0, x1, y1], fill=fill_col, outline=line_col, width=3)
    # Crisp fine inner topstitch + box pleat
    st_c = lerp_rgb(line_col, fill_col, 0.35)
    draw_stitched_line(d, (x0 + 6, y0 + 8), (x0 + 6, y1 - 8), st_c, dash=8, gap=5, width=2)
    draw_stitched_line(d, (x1 - 6, y0 + 8), (x1 - 6, y1 - 8), st_c, dash=8, gap=5, width=2)
    draw_stitched_line(d, (x0 + 8, y1 - 6), (x1 - 8, y1 - 6), st_c, dash=8, gap=5, width=2)
    # Box pleat center shadow
    d.rectangle([cx - 7, y0 + int(ph * 0.32), cx + 7, y1 - 4], fill=shift_rgb(fill_col, -8), outline=st_c, width=1)
    # Pointed pocket flap with soft shadow
    flap_pts = [
        (x0 - 2, y0), (x1 + 2, y0),
        (x1 + 2, y0 + int(ph * 0.28)),
        (cx, y0 + int(ph * 0.45)),
        (x0 - 2, y0 + int(ph * 0.28)),
    ]
    im = draw_shadow_poly(im, flap_pts, (0, 5), 60, 2.8)
    d = ImageDraw.Draw(im)
    fc = flap_col if flap_col else shift_rgb(fill_col, 4)
    d.polygon(flap_pts, fill=fc, outline=line_col)
    d.line(flap_pts + [flap_pts[0]], fill=line_col, width=3)
    # Flap edge stitch
    draw_stitched_line(d, (x0 + 5, y0 + int(ph * 0.25)), (cx, y0 + int(ph * 0.40)), st_c, dash=7, gap=5, width=2)
    draw_stitched_line(d, (cx, y0 + int(ph * 0.40)), (x1 - 5, y0 + int(ph * 0.25)), st_c, dash=7, gap=5, width=2)
    if btn_col:
        by = y0 + int(ph * 0.28)
        draw_3d_button(d, cx, by, 6.2, btn_col, line_col)
    return im


def draw_epaulettes(im: Image.Image, W: int, board_col: Tuple[int, int, int],
                    border_col: Tuple[int, int, int], stripe_col: Tuple[int, int, int],
                    btn_col: Tuple[int, int, int] = (238, 202, 70),
                    stars: int = 2, piping_col: Optional[Tuple[int, int, int]] = None) -> Image.Image:
    """Epaulettes strictly on TOP OF SHOULDERS: u=0.19 & 0.57, v in [0.066..0.126]."""
    y_in = int(W * 0.066)
    y_out = int(W * 0.126)
    hw = int(W * 0.036)
    for u_c in (0.19, 0.57):
        cx = int(W * u_c)
        pts = [
            (cx - hw, y_out),
            (cx + hw, y_out),
            (cx + hw, y_in + 14),
            (cx, y_in),
            (cx - hw, y_in + 14),
        ]
        im = draw_shadow_poly(im, pts, (0, 4), 58, 2.6)
        d = ImageDraw.Draw(im)
        d.polygon(pts, fill=board_col)
        d.line(pts + [pts[0]], fill=border_col, width=3)
        if piping_col:
            inner_pts = [
                (cx - hw + 5, y_out - 4),
                (cx - hw + 5, y_in + 16),
                (cx, y_in + 5),
                (cx + hw - 5, y_in + 16),
                (cx + hw - 5, y_out - 4),
            ]
            d.line(inner_pts, fill=piping_col, width=4)
        # Crisp rank bars
        d.rectangle([cx - hw + 6, y_out - 12, cx + hw - 6, y_out - 6], fill=stripe_col)
        d.rectangle([cx - hw + 6, y_out - 23, cx + hw - 6, y_out - 18], fill=stripe_col)
        if stars >= 1:
            sy = (y_in + y_out) // 2 - 4
            if stars == 2:
                for sx_o in (-12, 12):
                    d.polygon(star_points(cx + sx_o, sy, 8.2, 3.6), fill=btn_col, outline=shift_rgb(btn_col, -60))
            else:
                d.polygon(star_points(cx, sy, 8.8, 3.8), fill=btn_col, outline=shift_rgb(btn_col, -60))
        # Inner collar stud button
        draw_3d_button(d, cx, y_in + 11, 4.5, btn_col, shift_rgb(btn_col, -70))
    return im


def draw_nametag(d: ImageDraw.ImageDraw, W: int,
                 bg_col=(188, 28, 30), border_col=(238, 200, 68), text_col=(250, 228, 122)) -> None:
    cx, cy = int(W * 0.465), int(W * 0.285)
    hw, hh = int(W * 0.033), int(W * 0.0115)
    d.rectangle([cx - hw + 2, cy - hh + 3, cx + hw + 2, cy + hh + 3], fill=(22, 24, 30))
    d.rectangle([cx - hw, cy - hh, cx + hw, cy + hh], fill=bg_col, outline=border_col, width=3)
    d.line([(cx - hw + 10, cy - 2), (cx + hw - 10, cy - 2)], fill=text_col, width=4)
    d.line([(cx - hw + 15, cy + 5), (cx + hw - 15, cy + 5)], fill=text_col, width=2)


def draw_ribbon_bar(d: ImageDraw.ImageDraw, W: int) -> None:
    cx, cy = int(W * 0.295), int(W * 0.285)
    cols = [(206, 34, 34), (238, 196, 48), (32, 114, 188), (42, 150, 74)]
    rw = 16
    rx0 = cx - (len(cols) * rw) // 2
    d.rectangle([rx0 - 1, cy - 9, rx0 + len(cols) * rw + 3, cy + 12], fill=(24, 26, 32))
    for i, rc in enumerate(cols):
        x0 = rx0 + i * rw
        d.rectangle([x0, cy - 10, x0 + rw, cy + 10], fill=rc, outline=(36, 38, 46), width=2)
        # Fine gold center thread on ribbon
        d.line([(x0 + rw // 2, cy - 8), (x0 + rw // 2, cy + 8)], fill=shift_rgb(rc, 45), width=2)


def draw_csb_shield(d: ImageDraw.ImageDraw, cx: int, cy: int, rx: int, ry: int) -> None:
    pts = [
        (cx - rx, cy - ry),
        (cx + rx, cy - ry),
        (cx + rx, cy + int(ry * 0.22)),
        (cx, cy + ry),
        (cx - rx, cy + int(ry * 0.22)),
    ]
    d.polygon(pts, fill=(18, 46, 98))
    d.rectangle([cx - rx + 5, cy - ry + 5, cx + rx - 5, cy - int(ry * 0.34)], fill=(198, 32, 32))
    d.polygon(star_points(cx, cy - int(ry * 0.64), max(5.0, rx * 0.36), max(2.2, rx * 0.16)), fill=(250, 218, 64))
    # Stylized anchor
    d.line([(cx, cy - int(ry * 0.16)), (cx, cy + int(ry * 0.62))], fill=(240, 202, 62), width=max(2, rx // 7))
    d.line([(cx - int(rx * 0.45), cy + int(ry * 0.10)), (cx + int(rx * 0.45), cy + int(ry * 0.10))],
           fill=(240, 202, 62), width=max(2, rx // 8))
    d.arc([cx - int(rx * 0.50), cy + int(ry * 0.16), cx + int(rx * 0.50), cy + int(ry * 0.68)],
          start=15, end=165, fill=(240, 202, 62), width=max(2, rx // 8))
    d.line(pts + [pts[0]], fill=(240, 202, 62), width=max(3, rx // 6))


def draw_vietnam_flag_patch(d: ImageDraw.ImageDraw, W: int) -> None:
    cx, cy = int(W * 0.89), int(W * 0.22)
    hw, hh = int(W * 0.034), int(W * 0.023)
    d.rectangle([cx - hw + 2, cy - hh + 3, cx + hw + 2, cy + hh + 3], fill=(20, 26, 20))
    d.rectangle([cx - hw, cy - hh, cx + hw, cy + hh], fill=(210, 28, 28), outline=(242, 202, 60), width=4)
    d.polygon(star_points(cx, cy, hh * 0.68, hh * 0.29), fill=(252, 220, 56))


def draw_petro_emblem(d: ImageDraw.ImageDraw, cx: int, cy: int, r: int) -> None:
    """PetroVietnam / Dai Hung-TS offshore flame roundel."""
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(24, 62, 138), outline=(242, 198, 56), width=max(3, r // 7))
    d.ellipse([cx - int(r * 0.80), cy - int(r * 0.80), cx + int(r * 0.80), cy + int(r * 0.80)],
              fill=(24, 62, 138), outline=(238, 242, 248), width=max(2, r // 11))
    # Flame tear
    flame_o = [(cx, cy - int(r * 0.62)), (cx + int(r * 0.36), cy + int(r * 0.12)),
               (cx, cy + int(r * 0.42)), (cx - int(r * 0.36), cy + int(r * 0.12))]
    flame_i = [(cx, cy - int(r * 0.30)), (cx + int(r * 0.18), cy + int(r * 0.12)),
               (cx, cy + int(r * 0.32)), (cx - int(r * 0.18), cy + int(r * 0.12))]
    d.polygon(flame_o, fill=(224, 42, 34))
    d.polygon(flame_i, fill=(250, 212, 58))
    # Tiny wave bar
    d.line([(cx - int(r * 0.46), cy + int(r * 0.50)), (cx + int(r * 0.46), cy + int(r * 0.50))],
           fill=(238, 244, 250), width=max(2, r // 10))


def cubic_bezier(p0: Tuple[float, float], p1: Tuple[float, float],
                 p2: Tuple[float, float], p3: Tuple[float, float], steps: int = 32) -> List[Tuple[float, float]]:
    pts = []
    for i in range(steps + 1):
        t = i / steps
        u = 1.0 - t
        x = u**3 * p0[0] + 3 * u**2 * t * p1[0] + 3 * u * t**2 * p2[0] + t**3 * p3[0]
        y = u**3 * p0[1] + 3 * u**2 * t * p1[1] + 3 * u * t**2 * p2[1] + t**3 * p3[1]
        pts.append((x, y))
    return pts


def draw_hoa_sen(im: Image.Image, cx: float, cy: float, scale: float = 1.0,
                 angle_deg: float = 0.0, palette: str = "pink") -> Image.Image:
    """Finely painted Vietnamese Lotus blossom with layered shaded petals & smooth Bezier stem."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")

    if palette == "gold":
        p_out = (204, 154, 46, 235)
        p_mid = (232, 186, 70, 242)
        p_hi = (252, 224, 128, 248)
        p_line = (146, 98, 22, 225)
        leaf_c = (182, 138, 42, 210)
        leaf_l = (128, 86, 20, 210)
        center_c = (254, 232, 134, 255)
    elif palette == "pearl":
        p_out = (232, 234, 240, 238)
        p_mid = (244, 245, 249, 246)
        p_hi = (254, 254, 255, 252)
        p_line = (196, 200, 212, 225)
        leaf_c = (208, 220, 212, 220)
        leaf_l = (176, 192, 182, 220)
        center_c = (246, 234, 188, 255)
    else:  # soft lotus pink-ivory (for Phuong Anh Ao Dai)
        p_out = (224, 140, 158, 238)
        p_mid = (242, 178, 192, 246)
        p_hi = (254, 232, 236, 252)
        p_line = (186, 102, 122, 215)
        leaf_c = (124, 166, 136, 228)
        leaf_l = (84, 126, 98, 225)
        center_c = (246, 210, 102, 255)

    def _rot(dx: float, dy: float) -> Tuple[float, float]:
        ar = math.radians(angle_deg)
        ca, sa = math.cos(ar), math.sin(ar)
        return (cx + dx * ca - dy * sa, cy + dx * sa + dy * ca)

    # Graceful smooth cubic-Bezier lotus stem & sculpted oval leaf below blossom
    stem_pts = cubic_bezier(_rot(0, 12 * scale), _rot(-12 * scale, 52 * scale),
                            _rot(14 * scale, 96 * scale), _rot(-4 * scale, 136 * scale), steps=24)
    d.line(stem_pts, fill=leaf_l, width=max(2, int(4.2 * scale)), joint="curve")
    # Smooth curved botanical lotus leaf
    l_pts = []
    for i in range(20):
        a = (i / 20.0) * math.tau
        lx = 24 * scale + math.cos(a) * 19 * scale
        ly = 58 * scale + math.sin(a) * 12 * scale
        l_pts.append(_rot(lx, ly))
    d.polygon(l_pts, fill=leaf_c, outline=leaf_l)
    d.line([_rot(6 * scale, 58 * scale), _rot(40 * scale, 58 * scale)], fill=leaf_l, width=max(1, int(2 * scale)))

    def _petal(p_ang: float, length: float, width: float, fill_c, tip_c=None) -> None:
        ar = math.radians(p_ang + angle_deg)
        dx, dy = math.sin(ar), -math.cos(ar)
        px, py = math.cos(ar), math.sin(ar)
        bx, by = _rot(0, 14 * scale)
        L = length * scale
        W_p = width * scale
        pts = [
            (bx, by),
            (bx + dx * L * 0.34 - px * W_p, by + dy * L * 0.34 - py * W_p),
            (bx + dx * L * 0.74 - px * W_p * 0.68, by + dy * L * 0.74 - py * W_p * 0.68),
            (bx + dx * L, by + dy * L),
            (bx + dx * L * 0.74 + px * W_p * 0.68, by + dy * L * 0.74 + py * W_p * 0.68),
            (bx + dx * L * 0.34 + px * W_p, by + dy * L * 0.34 + py * W_p),
        ]
        d.polygon(pts, fill=fill_c, outline=p_line)
        if tip_c is not None:
            tip_pts = [
                (bx + dx * L * 0.56 - px * W_p * 0.42, by + dy * L * 0.56 - py * W_p * 0.42),
                (bx + dx * L, by + dy * L),
                (bx + dx * L * 0.56 + px * W_p * 0.42, by + dy * L * 0.56 + py * W_p * 0.42),
                (bx + dx * L * 0.42, by + dy * L * 0.42),
            ]
            d.polygon(tip_pts, fill=tip_c)
        # Delicate central petal vein
        d.line([(bx + dx * L * 0.14, by + dy * L * 0.14), (bx + dx * L * 0.78, by + dy * L * 0.78)],
               fill=p_line, width=max(1, int(1.5 * scale)))

    # Back wide outer petals -> mid petals -> luminous inner crown
    for a, l, w in [(-66, 46, 14), (66, 46, 14), (-40, 56, 16), (40, 56, 16)]:
        _petal(a, l, w, p_out)
    for a, l, w in [(-22, 64, 17), (22, 64, 17), (0, 68, 18)]:
        _petal(a, l, w, p_mid, p_hi)
    # Golden lotus heart / stamens
    hx, hy = _rot(0, 6 * scale)
    r_c = 10 * scale
    d.ellipse([hx - r_c, hy - r_c * 0.7, hx + r_c, hy + r_c * 0.7], fill=center_c, outline=p_line, width=2)
    return Image.alpha_composite(im.convert("RGBA"), layer).convert("RGB")


def draw_hoa_bang_vuong(im: Image.Image, cx: float, cy: float, scale: float = 1.0,
                        angle_deg: float = 0.0) -> Image.Image:
    """
    Iconic Truong Sa 'Hoa Bang Vuong' (Barringtonia asiatica):
    4 glossy broad white square-oval petals, lush emerald leaves, and radiant
    starburst filaments tipped in soft magenta-rose!
    """
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")

    # 3 glossy dark-emerald smooth botanical paddle leaves fanning behind blossom
    for leaf_ang in (-135, -30, 105):
        ar = math.radians(leaf_ang + angle_deg)
        dx, dy = math.cos(ar), math.sin(ar)
        px, py = -dy, dx
        L = 64 * scale
        W_l = 21 * scale
        pts = []
        for s_side in (1.0, -1.0):
            rng_i = range(13) if s_side > 0 else range(12, -1, -1)
            for i in rng_i:
                t = i / 12.0
                w_prof = math.sin(t * math.pi) ** 0.78 * (0.72 + 0.28 * t)
                pts.append((cx + dx * L * t + s_side * px * W_l * w_prof,
                            cy + dy * L * t + s_side * py * W_l * w_prof))
        d.polygon(pts, fill=(96, 146, 110, 232), outline=(66, 108, 78, 220))
        d.line([(cx + dx * L * 0.08, cy + dy * L * 0.08), (cx + dx * L * 0.88, cy + dy * L * 0.88)],
               fill=(138, 186, 146, 205), width=max(1, int(2.2 * scale)))

    # 4 iconic broad pearly-white rounded square petals in a smooth botanical cross
    for p_ang in (45, 135, 225, 315):
        ar = math.radians(p_ang + angle_deg)
        dx, dy = math.cos(ar), math.sin(ar)
        px, py = -dy, dx
        L = 46 * scale
        W_p = 19 * scale
        pts = []
        for s_side in (1.0, -1.0):
            rng_i = range(11) if s_side > 0 else range(10, -1, -1)
            for i in rng_i:
                t = i / 10.0
                w_prof = math.sin(t * math.pi) ** 0.72
                pts.append((cx + dx * L * t + s_side * px * W_p * w_prof,
                            cy + dy * L * t + s_side * py * W_p * w_prof))
        d.polygon(pts, fill=(253, 251, 248, 248), outline=(214, 198, 206, 215))

    # Signature starburst of 28 delicate radiating filaments tipped with soft rose-magenta!
    n_fil = 28
    for i in range(n_fil):
        ar = (i / n_fil) * math.tau + math.radians(angle_deg)
        flen = (32 + (i % 3) * 6) * scale
        mx = cx + math.cos(ar) * flen * 0.62
        my = cy + math.sin(ar) * flen * 0.62
        ex = cx + math.cos(ar) * flen
        ey = cy + math.sin(ar) * flen
        # White base filament -> magenta-pink outer half -> golden anther dot
        d.line([(cx, cy), (mx, my)], fill=(254, 248, 250, 235), width=max(1, int(2.0 * scale)))
        d.line([(mx, my), (ex, ey)], fill=(214, 98, 148, 235), width=max(1, int(2.2 * scale)))
        dot_r = max(1.8, 2.8 * scale)
        d.ellipse([ex - dot_r, ey - dot_r, ex + dot_r, ey + dot_r], fill=(246, 208, 92, 248))

    # Pale golden-emerald center stigma
    cr = 7.5 * scale
    d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=(244, 222, 134, 250), outline=(188, 152, 72, 220))
    return Image.alpha_composite(im.convert("RGBA"), layer).convert("RGB")


def draw_dong_son_drum_motif(im: Image.Image, cx: float, cy: float, radius: float,
                             gold_hi=(252, 224, 120), gold_mid=(224, 176, 62), gold_dk=(156, 108, 26)) -> Image.Image:
    """Bronze-gold Dong Son drum sunburst medallion + concentric geometric rings + Lac birds."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")
    g_hi = (*gold_hi, 248)
    g_mid = (*gold_mid, 240)
    g_dk = (*gold_dk, 225)

    # Outer concentric ceremonial drum rings
    for r_f, w in [(1.00, 4), (0.91, 2), (0.64, 3), (0.56, 2), (0.36, 2)]:
        rr = radius * r_f
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=g_mid if w > 2 else g_hi, width=w)

    # Sawtooth geometric ring between 0.56 and 0.64
    n_teeth = 32
    for i in range(n_teeth):
        a0 = (i / n_teeth) * math.tau
        a1 = ((i + 0.5) / n_teeth) * math.tau
        a2 = ((i + 1.0) / n_teeth) * math.tau
        pts = [
            (cx + math.cos(a0) * radius * 0.57, cy + math.sin(a0) * radius * 0.57),
            (cx + math.cos(a1) * radius * 0.635, cy + math.sin(a1) * radius * 0.635),
            (cx + math.cos(a2) * radius * 0.57, cy + math.sin(a2) * radius * 0.57),
        ]
        d.polygon(pts, fill=g_hi)

    # Ring of stylized flying Lac birds between 0.68 and 0.88!
    n_birds = 8
    for i in range(n_birds):
        a = (i / n_birds) * math.tau
        r_b = radius * 0.78
        tx, ty = -math.sin(a), math.cos(a)   # tangent flight direction
        nx, ny = math.cos(a), math.sin(a)    # radial outward
        bx = cx + nx * r_b
        by = cy + ny * r_b
        # Slender flying bird silhouette: long beak forward, sweeping wings, forked tail
        bird_pts = [
            (bx + tx * radius * 0.14, by + ty * radius * 0.14),  # beak tip
            (bx + tx * radius * 0.04 + nx * radius * 0.03, by + ty * radius * 0.04 + ny * radius * 0.03),
            (bx - tx * radius * 0.02 + nx * radius * 0.09, by - ty * radius * 0.02 + ny * radius * 0.09),  # outer wing
            (bx - tx * radius * 0.06 + nx * radius * 0.02, by - ty * radius * 0.06 + ny * radius * 0.02),
            (bx - tx * radius * 0.14 + nx * radius * 0.04, by - ty * radius * 0.14 + ny * radius * 0.04),  # tail top
            (bx - tx * radius * 0.10, by - ty * radius * 0.10),
            (bx - tx * radius * 0.14 - nx * radius * 0.04, by - ty * radius * 0.14 - ny * radius * 0.04),  # tail bot
            (bx - tx * radius * 0.02 - nx * radius * 0.08, by - ty * radius * 0.02 - ny * radius * 0.08),  # inner wing
            (bx + tx * radius * 0.04 - nx * radius * 0.02, by + ty * radius * 0.04 - ny * radius * 0.02),
        ]
        d.polygon(bird_pts, fill=g_hi, outline=g_dk)

    # Dotted bronze beads in outer rim (0.955)
    for i in range(36):
        a = (i / 36.0) * math.tau
        px = cx + math.cos(a) * radius * 0.955
        py = cy + math.sin(a) * radius * 0.955
        d.ellipse([px - 2.4, py - 2.4, px + 2.4, py + 2.4], fill=g_hi)

    # Iconic 12-point central Dong Son sunburst star!
    sun_pts = star_points(cx, cy, radius * 0.53, radius * 0.18, points=12)
    d.polygon(sun_pts, fill=g_mid, outline=g_dk)
    sun_in = star_points(cx, cy, radius * 0.44, radius * 0.14, points=12)
    d.polygon(sun_in, fill=g_hi)
    d.ellipse([cx - radius * 0.11, cy - radius * 0.11, cx + radius * 0.11, cy + radius * 0.11],
              fill=g_mid, outline=g_dk, width=2)
    return Image.alpha_composite(im.convert("RGBA"), layer).convert("RGB")


def draw_small_blossom(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float,
                       petal_col: Tuple[int, int, int], center_col: Tuple[int, int, int],
                       leaf_col: Optional[Tuple[int, int, int]] = None, n_petals: int = 5,
                       rot_deg: float = 0.0) -> None:
    if leaf_col:
        for la in (rot_deg + 45, rot_deg + 195):
            ar = math.radians(la)
            lx = cx + math.cos(ar) * r * 1.45
            ly = cy + math.sin(ar) * r * 1.45
            d.ellipse([lx - r * 0.55, ly - r * 0.32, lx + r * 0.55, ly + r * 0.32], fill=leaf_col)
    for i in range(n_petals):
        ar = math.radians(rot_deg + i * (360.0 / n_petals))
        px = cx + math.cos(ar) * r * 0.72
        py = cy + math.sin(ar) * r * 0.72
        pr = r * 0.58
        d.ellipse([px - pr, py - pr, px + pr, py + pr], fill=petal_col, outline=shift_rgb(petal_col, -28))
    cr = r * 0.38
    d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=center_col)


def draw_base_shirt_structure(
    im: Image.Image, W: int, seam_col, btn_col, collar_col, pocket_fill,
    tie_col=None, lapel_mode: str = "collar", open_v_col=None,
    buttons_start_v: float = 0.20, show_pockets: bool = True,
) -> Image.Image:
    cf = int(W * 0.38)
    torso_end = int(W * 0.765)
    d = ImageDraw.Draw(im)

    # Clean Collar Band (v in [0.00..0.064]) with crisp topstitching
    col_y = int(W * 0.064)
    d.rectangle([0, 0, torso_end, col_y], fill=collar_col)
    d.line([(0, col_y), (torso_end, col_y)], fill=seam_col, width=4)
    draw_stitched_line(d, (0, col_y - 9), (torso_end, col_y - 9), lerp_rgb(seam_col, collar_col, 0.35), dash=10, gap=6, width=2)

    # Center Placket (strictly below lapel V so buttons NEVER collide with tie!)
    plack_top = int(W * (0.40 if lapel_mode == "tunic_lapel" else 0.13))
    d.rectangle([cf - 14, plack_top, cf + 14, int(W * 0.96)], fill=shift_rgb(collar_col, -4), outline=seam_col, width=3)
    draw_stitched_line(d, (cf - 10, plack_top + 6), (cf - 10, int(W * 0.95)), lerp_rgb(seam_col, collar_col, 0.35), dash=9, gap=6, width=2)
    draw_stitched_line(d, (cf + 10, plack_top + 6), (cf + 10, int(W * 0.95)), lerp_rgb(seam_col, collar_col, 0.35), dash=9, gap=6, width=2)

    btn_y0 = int(W * buttons_start_v)
    step = max(48, int(W * 0.115))
    for by in range(btn_y0, int(W * 0.90), step):
        draw_3d_button(d, cf, by, 7.8, btn_col, seam_col)

    if lapel_mode == "tunic_lapel":
        v_bot = int(W * 0.37)
        v_w = int(W * 0.036)
        d.polygon([(cf - v_w, col_y), (cf + v_w, col_y), (cf, v_bot)], fill=(246, 248, 252))
        if tie_col:
            tie_pts = [
                (cf - 12, col_y + 4), (cf + 12, col_y + 4),
                (cf + 8, col_y + 32), (cf + 15, v_bot - 28),
                (cf, v_bot - 4), (cf - 15, v_bot - 28),
                (cf - 8, col_y + 32),
            ]
            im = draw_shadow_poly(im, tie_pts, (2, 4), 52, 2.5)
            d = ImageDraw.Draw(im)
            d.polygon(tie_pts, fill=tie_col)
            # Subtle silk tie highlight & dimpled Windsor knot
            d.line([(cf - 3, col_y + 36), (cf - 5, v_bot - 36)], fill=shift_rgb(tie_col, 24), width=3)
            knot_pts = [(cf - 12, col_y + 4), (cf + 12, col_y + 4), (cf + 8, col_y + 28), (cf - 8, col_y + 28)]
            d.polygon(knot_pts, fill=shift_rgb(tie_col, 14), outline=shift_rgb(tie_col, -14))
        # Crisp notched jacket lapels with drop shadow
        l_lapel = [(cf - v_w, col_y), (cf - v_w - 26, int(W * 0.16)), (cf - v_w - 14, int(W * 0.21)),
                   (cf - v_w - 28, int(W * 0.24)), (cf - 6, v_bot + 8), (cf - 2, v_bot)]
        r_lapel = [(cf + v_w, col_y), (cf + v_w + 26, int(W * 0.16)), (cf + v_w + 14, int(W * 0.21)),
                   (cf + v_w + 28, int(W * 0.24)), (cf + 6, v_bot + 8), (cf + 2, v_bot)]
        im = draw_shadow_poly(im, l_lapel, (-4, 6), 58, 3.2)
        im = draw_shadow_poly(im, r_lapel, (4, 6), 58, 3.2)
        d = ImageDraw.Draw(im)
        d.polygon(l_lapel, fill=collar_col)
        d.line(l_lapel + [l_lapel[0]], fill=seam_col, width=3)
        d.polygon(r_lapel, fill=collar_col)
        d.line(r_lapel + [r_lapel[0]], fill=seam_col, width=3)
    else:
        if open_v_col:
            d.polygon([(cf - 36, col_y), (cf + 36, col_y), (cf, int(W * 0.16))], fill=open_v_col)
        l_col = [(cf - 68, col_y), (cf - 8, col_y), (cf - 16, int(W * 0.135)), (cf - 60, int(W * 0.115))]
        r_col = [(cf + 8, col_y), (cf + 68, col_y), (cf + 60, int(W * 0.115)), (cf + 16, int(W * 0.135))]
        im = draw_shadow_poly(im, l_col, (-2, 6), 54, 3.0)
        im = draw_shadow_poly(im, r_col, (2, 6), 54, 3.0)
        d = ImageDraw.Draw(im)
        d.polygon(l_col, fill=collar_col)
        d.line(l_col + [l_col[0]], fill=seam_col, width=3)
        d.polygon(r_col, fill=collar_col)
        d.line(r_col + [r_col[0]], fill=seam_col, width=3)
        # Collar edge stitch
        st_c = lerp_rgb(seam_col, collar_col, 0.35)
        draw_stitched_line(d, (cf - 56, int(W * 0.109)), (cf - 19, int(W * 0.127)), st_c, dash=8, gap=5, width=2)
        draw_stitched_line(d, (cf + 56, int(W * 0.109)), (cf + 19, int(W * 0.127)), st_c, dash=8, gap=5, width=2)

    if show_pockets:
        pw, ph = int(W * 0.082), int(W * 0.105)
        cy_p = int(W * 0.375)
        im = draw_pocket(im, int(W * 0.295), cy_p, pw, ph, seam_col, pocket_fill, btn_col)
        im = draw_pocket(im, int(W * 0.465), cy_p, pw, ph, seam_col, pocket_fill, btn_col)
    return im


# ==============================================================================
# PART 3: 4 EXCLUSIVE OUTFITS + APRON FOR WIFE PHUONG ANH (512x512)
# ==============================================================================
def generate_phuong_anh_outfits() -> None:
    W = 1024
    cf = int(W * 0.38)
    torso_end = int(W * 0.765)
    pa_skin = (236, 196, 167)

    # ------------------------------------------------------------------
    # 1. outfit_pa_ao_dai.png -- Pastel Blush-Pink / Pearl-White Silk Ao Dai
    #    Mandarin collar, snap buttons, painted Hoa Bang Vuong & Lotus motifs
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (246, 226, 232), fabric_type="silk", weave_amp=2.0, fold_amp=6.5, seed=201)
    # Soft luminous vertical silk drapery & delicate waist darts
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    arr = np.array(im, dtype=np.float32)
    # Gentle pearl-white gradient toward upper bodice & hem
    pearl_glow = np.exp(-(((xx - 0.38) / 0.24) ** 2 + ((yy - 0.36) / 0.28) ** 2)) * 10.0
    arr[:, :, 0] += pearl_glow * 0.7
    arr[:, :, 1] += pearl_glow * 1.15
    arr[:, :, 2] += pearl_glow * 1.10
    for u_d in (0.305, 0.455, 0.078, 0.682):
        g_dart = np.exp(-(((xx - u_d) / 0.015) ** 2 + ((yy - 0.65) / 0.125) ** 2))
        arr -= g_dart[:, :, None] * 9.0
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    # Silky S-curving cubic-Bezier botanical vine linking Hoa Bang Vuong & Hoa Sen across front bodice -> waist -> lower panel!
    vine_layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    vd = ImageDraw.Draw(vine_layer, "RGBA")
    vine_pts = cubic_bezier(
        (W * 0.298, W * 0.345), (W * 0.302, W * 0.515),
        (W * 0.415, W * 0.625), (W * 0.432, W * 0.905), steps=36
    )
    vd.line(vine_pts, fill=(108, 152, 118, 185), width=4, joint="curve")
    branch_pts = cubic_bezier(
        (W * 0.365, W * 0.585), (W * 0.320, W * 0.655),
        (W * 0.305, W * 0.730), (W * 0.295, W * 0.805), steps=24
    )
    vd.line(branch_pts, fill=(108, 152, 118, 170), width=3, joint="curve")
    # Delicate attached pink lotus buds nestled directly onto curved vine sprigs
    for (sx, sy), (bx, by) in [
        ((W * 0.300, W * 0.370), (W * 0.282, W * 0.335)),
        ((W * 0.388, W * 0.665), (W * 0.422, W * 0.635)),
        ((W * 0.312, W * 0.720), (W * 0.335, W * 0.742)),
        ((W * 0.430, W * 0.880), (W * 0.452, W * 0.865)),
    ]:
        vd.line([(sx, sy), (bx, by)], fill=(104, 148, 114, 185), width=3)
        vd.ellipse([bx - 7, by - 11, bx + 7, by + 11], fill=(238, 162, 178, 232), outline=(186, 108, 126, 200))
        vd.pieslice([bx - 7, by - 2, bx + 7, by + 11], start=15, end=165, fill=(102, 146, 112, 225))
    im = Image.alpha_composite(im.convert("RGBA"), vine_layer).convert("RGB")

    # Painted Hoa Bang Vuong (Truong Sa iconic flower!) + Vietnamese Lotus cascading gracefully across bodice & hem
    im = draw_hoa_sen(im, W * 0.308, W * 0.415, scale=0.96, angle_deg=-10, palette="pink")
    im = draw_hoa_bang_vuong(im, W * 0.365, W * 0.585, scale=0.92, angle_deg=14)
    im = draw_hoa_sen(im, W * 0.425, W * 0.775, scale=0.84, angle_deg=12, palette="pink")
    im = draw_hoa_bang_vuong(im, W * 0.295, W * 0.805, scale=0.66, angle_deg=-22)
    # Delicate matching floral accents near left & right sleeve cuffs!
    im = draw_hoa_bang_vuong(im, W * 0.890, W * 0.388, scale=0.56, angle_deg=12)
    im = draw_hoa_sen(im, W * 0.890, W * 0.865, scale=0.54, angle_deg=-10, palette="pink")

    d = ImageDraw.Draw(im)
    col_y = int(W * 0.066)
    # 2cm Standing Mandarin Collar with pearl-white silk piping & soft shadow
    d.rectangle([0, 0, torso_end, col_y], fill=(252, 240, 243))
    d.line([(0, col_y - 5), (torso_end, col_y - 5)], fill=(255, 252, 253), width=4)
    d.line([(0, col_y), (torso_end, col_y)], fill=(208, 174, 186), width=4)
    d.line([(0, col_y + 4), (torso_end, col_y + 4)], fill=(228, 198, 208), width=3)
    # Tiny central Mandarin collar pearl clasp
    draw_3d_button(d, cf, col_y - 16, 6.0, (254, 250, 244), (196, 166, 176), (255, 255, 255))

    # Authentic Vietnamese Ao Dai diagonal raglan closure sweeping from collar -> right underarm -> side flank!
    raglan = [(cf, col_y), (int(W * 0.515), int(W * 0.235)), (int(W * 0.562), int(W * 0.96))]
    d.line(raglan, fill=(214, 182, 192), width=3)
    draw_stitched_line(d, (cf + 5, col_y + 4), (int(W * 0.518), int(W * 0.236)), (252, 246, 248), dash=8, gap=6, width=2)
    for bi in range(5):
        t_b = (bi + 0.55) / 5.2
        bx = cf + t_b * (W * 0.515 - cf)
        by = col_y + t_b * (W * 0.235 - col_y)
        draw_3d_button(d, bx + 4, by - 2, 5.5, (254, 251, 246), (196, 168, 178), (255, 255, 255))
    # Subtle pearl-piped sleeve hems
    for hy in (int(W * 0.46), int(W * 0.95)):
        d.rectangle([int(W * 0.785), hy, W, hy + 10], fill=(252, 244, 246))
        d.line([(int(W * 0.785), hy), (W, hy)], fill=(210, 178, 188), width=3)
    save_512(im, "outfit_pa_ao_dai.png")

    # ------------------------------------------------------------------
    # 2. outfit_pa_island_midi.png -- Soft Sky-Blue Island A-Line Midi Dress
    #    Cream trim, elegant square/sweetheart neckline, cinched waist sash
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (158, 204, 236), fabric_type="poplin", weave_amp=2.4, fold_amp=6.0, seed=202)
    # Soft pleated A-line skirt fold highlights below waist (v=0.72..1.0)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    arr = np.array(im, dtype=np.float32)
    skirt_m = np.clip((yy - 0.70) / 0.08, 0.0, 1.0) * np.clip((0.765 - xx) / 0.02, 0.0, 1.0)
    pleats = np.sin(xx * math.tau * 10.5) * 9.5 * skirt_m
    arr += pleats[:, :, None]
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    d = ImageDraw.Draw(im)

    cream = (250, 244, 232)
    cream_line = (212, 198, 176)
    sky_dk = (110, 158, 196)

    # Elegant sweetheart / square neckline (reveals graceful warm neck/collarbone tone inside neckline!)
    neck_poly = [
        (cf - 88, 0), (cf + 88, 0),
        (cf + 82, int(W * 0.165)),
        (cf + 36, int(W * 0.185)),
        (cf, int(W * 0.212)),
        (cf - 36, int(W * 0.185)),
        (cf - 82, int(W * 0.165)),
    ]
    d.polygon(neck_poly, fill=pa_skin)
    # Subtle soft skin collar shadow at neckline
    d.line([(cf - 82, int(W * 0.165)), (cf - 36, int(W * 0.185)), (cf, int(W * 0.212)),
            (cf + 36, int(W * 0.185)), (cf + 82, int(W * 0.165))], fill=(214, 170, 144), width=6)
    # Cream scalloped/piped neckline trim
    trim_pts = [(cf - 88, 0), (cf - 82, int(W * 0.165)), (cf - 36, int(W * 0.185)),
                (cf, int(W * 0.212)), (cf + 36, int(W * 0.185)), (cf + 82, int(W * 0.165)), (cf + 88, 0)]
    d.line(trim_pts, fill=cream, width=14, joint="curve")
    d.line(trim_pts, fill=cream_line, width=3, joint="curve")
    # Clean back neckline scoop (straddling u=0.00 and u=0.76)
    d.polygon([(0, 0), (62, 0), (48, int(W * 0.105)), (0, int(W * 0.125))], fill=pa_skin)
    d.polygon([(torso_end - 62, 0), (torso_end, 0), (torso_end, int(W * 0.125)), (torso_end - 48, int(W * 0.105))], fill=pa_skin)
    d.line([(62, 0), (48, int(W * 0.105)), (0, int(W * 0.125))], fill=cream, width=12)
    d.line([(torso_end - 62, 0), (torso_end - 48, int(W * 0.105)), (torso_end, int(W * 0.125))], fill=cream, width=12)

    # Subtle refined tonal princess seams on bodice
    d.line([(cf - 58, int(W * 0.185)), (cf - 46, int(W * 0.642))], fill=(134, 182, 218), width=2)
    d.line([(cf + 58, int(W * 0.185)), (cf + 46, int(W * 0.642))], fill=(134, 182, 218), width=2)
    # Delicate decorative cream fabric buttons down bodice front
    for by_f in (0.27, 0.36, 0.45, 0.54):
        draw_3d_button(d, cf, int(W * by_f), 6.0, cream, cream_line)

    # Cinched cream fabric waist sash (v=0.645..0.725) + graceful side-front bow!
    sy0, sy1 = int(W * 0.648), int(W * 0.722)
    im = draw_shadow_rect(im, [0, sy0, torso_end, sy1], (0, 6), 54, 4.0)
    d = ImageDraw.Draw(im)
    d.rectangle([0, sy0, torso_end, sy1], fill=cream, outline=cream_line, width=3)
    d.line([(0, sy0 + 18), (torso_end, sy0 + 18)], fill=(238, 230, 214), width=3)
    d.line([(0, sy1 - 18), (torso_end, sy1 - 18)], fill=(232, 222, 204), width=3)
    # Charming sash bow & fluttering ribbon tails at u=0.33
    bx, by = int(W * 0.335), (sy0 + sy1) // 2
    bow_l = [(bx, by), (bx - 42, by - 24), (bx - 48, by), (bx - 36, by + 22)]
    bow_r = [(bx, by), (bx + 42, by - 24), (bx + 48, by), (bx + 36, by + 22)]
    tail_l = [(bx - 6, by + 6), (bx - 28, by + 76), (bx - 12, by + 84), (bx + 4, by + 12)]
    tail_r = [(bx + 6, by + 6), (bx + 28, by + 78), (bx + 12, by + 86), (bx - 2, by + 12)]
    im = draw_shadow_poly(im, tail_l, (2, 5), 48, 3.0)
    im = draw_shadow_poly(im, tail_r, (2, 5), 48, 3.0)
    d = ImageDraw.Draw(im)
    for poly in (tail_l, tail_r, bow_l, bow_r):
        d.polygon(poly, fill=cream, outline=cream_line)
    d.rounded_rectangle([bx - 11, by - 12, bx + 11, by + 12], radius=6, fill=(244, 236, 220), outline=cream_line, width=2)

    # Cream border trim along bottom dress hem & sleeves
    d.rectangle([0, int(W * 0.942), torso_end, int(W * 0.976)], fill=cream, outline=cream_line, width=2)
    for hy in (int(W * 0.43), int(W * 0.92)):
        d.rectangle([int(W * 0.785), hy, W, hy + 22], fill=cream, outline=cream_line, width=2)
    save_512(im, "outfit_pa_island_midi.png")

    # ------------------------------------------------------------------
    # 3. outfit_pa_home_chef.png -- Warm Cream 3/4-Sleeve Blouse w/ Ruffled Collar
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (246, 238, 222), fabric_type="linen", weave_amp=2.4, fold_amp=4.8, seed=203)
    d = ImageDraw.Draw(im)
    seam_c = (206, 194, 174)
    lace_hi = (254, 250, 242)
    col_y = int(W * 0.066)

    # Dainty ruffled round collar sweeping softly around neck & shoulders!
    d.rectangle([0, 0, torso_end, col_y], fill=lace_hi)
    # Scalloped ruffle waves along collar border (v=0.066..0.135)
    ruffle_y_base = int(W * 0.118)
    ruffle_poly = [(0, col_y), (torso_end, col_y)]
    n_sc = 28
    for i in range(n_sc, -1, -1):
        rx = (i / n_sc) * torso_end
        # Deeper ruffle dip at front chest u=0.38
        front_dip = 16.0 * math.exp(-(((rx / W) - 0.38) / 0.14) ** 2)
        wave = abs(math.sin(i * math.pi * 1.0)) * 10.0
        ruffle_poly.append((rx, ruffle_y_base + front_dip + (10.0 if i % 2 == 1 else 0.0)))
    im = draw_shadow_poly(im, ruffle_poly, (0, 5), 44, 3.2)
    d = ImageDraw.Draw(im)
    d.polygon(ruffle_poly, fill=lace_hi, outline=seam_c)
    # Delicate eyelet dots inside ruffled collar
    for i in range(1, n_sc):
        rx = (i / n_sc) * torso_end
        front_dip = 16.0 * math.exp(-(((rx / W) - 0.38) / 0.14) ** 2)
        d.ellipse([rx - 3, ruffle_y_base + front_dip - 10, rx + 3, ruffle_y_base + front_dip - 4],
                  fill=(226, 214, 194))

    # Fine chest pintuck pleats flanking center button placket
    for off in (-64, -50, -36, 36, 50, 64):
        draw_stitched_line(d, (cf + off, int(W * 0.155)), (cf + off, int(W * 0.365)), seam_c, dash=6, gap=4, width=2)
    # Delicate center placket & mother-of-pearl buttons
    d.rectangle([cf - 12, int(W * 0.135), cf + 12, int(W * 0.94)], fill=lace_hi, outline=seam_c, width=2)
    for by_f in (0.19, 0.29, 0.39, 0.49, 0.59, 0.69, 0.79):
        draw_3d_button(d, cf, int(W * by_f), 6.2, (252, 248, 240), (196, 184, 166), (255, 255, 255))
    # Soft gathered 3/4 sleeve cuff bands with scalloped trim
    for hy in (int(W * 0.42), int(W * 0.89)):
        d.rectangle([int(W * 0.785), hy, W, hy + 28], fill=lace_hi, outline=seam_c, width=2)
        draw_stitched_line(d, (int(W * 0.790), hy + 14), (W - 6, hy + 14), seam_c, dash=8, gap=5, width=2)
    save_512(im, "outfit_pa_home_chef.png")

    # ------------------------------------------------------------------
    # 4. prop_pa_apron_tex.png -- Pastel Sage Green Kitchen Apron w/ Floral Pocket Embroidery!
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (168, 200, 170), fabric_type="linen", weave_amp=2.8, fold_amp=5.0, seed=204)
    # Soft natural apron skirt folds below waist (v=0.48..1.0)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    arr = np.array(im, dtype=np.float32)
    ap_m = np.clip((yy - 0.48) / 0.08, 0.0, 1.0)
    arr += (np.sin(xx * math.tau * 5.0) * 6.5 * ap_m)[:, :, None]
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    d = ImageDraw.Draw(im)

    sage_dk = (118, 152, 122)
    sage_pk = (182, 212, 184)
    trim_cream = (248, 243, 232)

    # Cream cotton bias-tape edging around top bib, sides & bottom hem
    d.rectangle([0, 0, W, 24], fill=trim_cream, outline=sage_dk, width=2)
    d.rectangle([0, W - 28, W, W], fill=trim_cream, outline=sage_dk, width=2)
    d.rectangle([0, 0, 20, W], fill=trim_cream, outline=sage_dk, width=2)
    d.rectangle([W - 20, 0, W, W], fill=trim_cream, outline=sage_dk, width=2)
    draw_stitched_line(d, (26, 30), (W - 26, 30), sage_dk, dash=10, gap=6, width=2)
    draw_stitched_line(d, (26, W - 36), (W - 26, W - 36), sage_dk, dash=10, gap=6, width=2)

    # Waist sash tie band across mid-apron (v=0.43..0.495)
    wy0, wy1 = int(W * 0.435), int(W * 0.495)
    im = draw_shadow_rect(im, [0, wy0, W, wy1], (0, 6), 48, 3.8)
    d = ImageDraw.Draw(im)
    d.rectangle([0, wy0, W, wy1], fill=(150, 184, 152), outline=sage_dk, width=3)
    draw_stitched_line(d, (16, wy0 + 10), (W - 16, wy0 + 10), trim_cream, dash=12, gap=7, width=2)
    draw_stitched_line(d, (16, wy1 - 10), (W - 16, wy1 - 10), trim_cream, dash=12, gap=7, width=2)

    # Centered stitched front pocket (u=0.31..0.69, v=0.54..0.79) with fine floral embroidery!
    px0, py0, px1, py1 = int(W * 0.305), int(W * 0.545), int(W * 0.695), int(W * 0.795)
    im = draw_shadow_rect(im, [px0, py0, px1, py1], (4, 7), 56, 4.0)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([px0, py0, px1, py1], radius=24, fill=sage_pk, outline=sage_dk, width=4)
    # Cream lace pocket top trim
    d.rectangle([px0 + 4, py0 + 4, px1 - 4, py0 + 24], fill=trim_cream, outline=sage_dk, width=2)
    draw_stitched_line(d, (px0 + 14, py0 + 32), (px0 + 14, py1 - 18), sage_dk, dash=10, gap=6, width=2)
    draw_stitched_line(d, (px1 - 14, py0 + 32), (px1 - 14, py1 - 18), sage_dk, dash=10, gap=6, width=2)
    draw_stitched_line(d, (px0 + 22, py1 - 14), (px1 - 22, py1 - 14), sage_dk, dash=10, gap=6, width=2)

    # Delicate hand-embroidered botanical wreath & tiny blossoms right on the front pocket!
    pcx, pcy = (px0 + px1) // 2, (py0 + py1) // 2 + 12
    # Embroidered curved sage-emerald vine stems
    d.arc([pcx - 130, pcy - 68, pcx + 130, pcy + 74], start=15, end=165, fill=(78, 122, 86), width=4)
    d.line([(pcx - 95, pcy + 12), (pcx - 132, pcy - 28)], fill=(78, 122, 86), width=3)
    d.line([(pcx + 95, pcy + 12), (pcx + 132, pcy - 28)], fill=(78, 122, 86), width=3)
    d.line([(pcx, pcy + 58), (pcx, pcy - 24)], fill=(78, 122, 86), width=3)
    # Fine embroidered blossoms: white daisies, blush rosebuds, pale lavender & buttercup buds!
    draw_small_blossom(d, pcx, pcy - 18, 22, (254, 248, 242), (242, 198, 76), (86, 134, 94), n_petals=6, rot_deg=15)
    draw_small_blossom(d, pcx - 74, pcy + 14, 18, (242, 166, 178), (248, 214, 102), (86, 134, 94), n_petals=5, rot_deg=25)
    draw_small_blossom(d, pcx + 74, pcy + 14, 18, (242, 166, 178), (248, 214, 102), (86, 134, 94), n_petals=5, rot_deg=-15)
    draw_small_blossom(d, pcx - 122, pcy - 24, 14, (206, 182, 232), (250, 224, 118), (94, 142, 100), n_petals=5, rot_deg=10)
    draw_small_blossom(d, pcx + 122, pcy - 24, 14, (206, 182, 232), (250, 224, 118), (94, 142, 100), n_petals=5, rot_deg=35)
    draw_small_blossom(d, pcx - 36, pcy + 42, 12, (252, 232, 142), (222, 152, 74), (86, 134, 94), n_petals=5, rot_deg=40)
    draw_small_blossom(d, pcx + 36, pcy + 42, 12, (252, 232, 142), (222, 152, 74), (86, 134, 94), n_petals=5, rot_deg=-20)
    # Tiny embroidered mini-sprig centered on upper bib (v=0.22)
    draw_small_blossom(d, W * 0.50, W * 0.22, 14, (252, 246, 238), (240, 196, 78), (86, 134, 94), n_petals=5, rot_deg=0)
    save_512(im, "prop_pa_apron_tex.png")

    # ------------------------------------------------------------------
    # 5. outfit_pa_evening_silk.png -- Pastel Lavender Silk Home/Sleepwear Set
    #    Pearl-white collar piping, tiny pearl buttons, soft silk folds
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (208, 192, 230), fabric_type="silk", weave_amp=1.8, fold_amp=7.2, seed=205)
    d = ImageDraw.Draw(im)
    lav_col = (218, 204, 238)
    lav_dk = (160, 142, 186)
    pearl = (250, 248, 254)

    # Tasteful notched silk pajama collar with crisp pearl-white piping!
    col_y = int(W * 0.064)
    d.rectangle([0, 0, torso_end, col_y], fill=lav_col)
    d.line([(0, col_y), (torso_end, col_y)], fill=pearl, width=5)
    # Soft open V showing warm skin/collarbone gracefully
    v_bot = int(W * 0.255)
    d.polygon([(cf - 44, col_y), (cf + 44, col_y), (cf, v_bot)], fill=pa_skin)
    l_lap = [(cf - 44, col_y), (cf - 88, int(W * 0.145)), (cf - 66, int(W * 0.175)),
             (cf - 82, int(W * 0.205)), (cf - 8, v_bot + 10), (cf, v_bot)]
    r_lap = [(cf + 44, col_y), (cf + 88, int(W * 0.145)), (cf + 66, int(W * 0.175)),
             (cf + 82, int(W * 0.205)), (cf + 8, v_bot + 10), (cf, v_bot)]
    im = draw_shadow_poly(im, l_lap, (-3, 5), 48, 3.2)
    im = draw_shadow_poly(im, r_lap, (3, 5), 48, 3.2)
    d = ImageDraw.Draw(im)
    d.polygon(l_lap, fill=lav_col)
    d.line(l_lap + [l_lap[0]], fill=pearl, width=5)
    d.line(l_lap + [l_lap[0]], fill=lav_dk, width=2)
    d.polygon(r_lap, fill=lav_col)
    d.line(r_lap + [r_lap[0]], fill=pearl, width=5)
    d.line(r_lap + [r_lap[0]], fill=lav_dk, width=2)

    # Center placket edged in pearl-white silk piping + tiny pearl buttons
    d.rectangle([cf - 13, v_bot, cf + 13, int(W * 0.96)], fill=lav_col, outline=lav_dk, width=2)
    d.line([(cf + 13, v_bot), (cf + 13, int(W * 0.96))], fill=pearl, width=5)
    for by_f in (0.31, 0.43, 0.55, 0.67, 0.79, 0.90):
        draw_3d_button(d, cf, int(W * by_f), 6.2, pearl, lav_dk, (255, 255, 255))

    # Small left chest silk pocket with pearl-white top piping (u=0.295, v=0.33..0.43)
    px_c, py_c = int(W * 0.295), int(W * 0.385)
    im = draw_shadow_rect(im, [px_c - 38, py_c - 44, px_c + 38, py_c + 44], (2, 4), 46, 3.0)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([px_c - 38, py_c - 44, px_c + 38, py_c + 44], radius=14, fill=lav_col, outline=lav_dk, width=2)
    d.line([(px_c - 36, py_c - 38), (px_c + 36, py_c - 38)], fill=pearl, width=5)
    # Pearl-piped silk sleeve cuffs
    for hy in (int(W * 0.435), int(W * 0.925)):
        d.line([(int(W * 0.785), hy), (W, hy)], fill=pearl, width=6)
        d.line([(int(W * 0.785), hy + 6), (W, hy + 6)], fill=lav_dk, width=2)
    save_512(im, "outfit_pa_evening_silk.png")


# ==============================================================================
# PART 4: 14 COASTAL VIETNAMESE CIVILIAN & VOLLEYBALL STYLES (512x512)
# ==============================================================================
def generate_civilian_outfits_v10() -> None:
    W = 1024
    cf = int(W * 0.38)
    torso_end = int(W * 0.765)

    # ------------------------------------------------------------------
    # 1. civ_ao_ba_ba_pastel.png -- Southern Ao Ba Ba (light neutral tintable base!)
    #    Round neckline, center button placket, raglan seams, 2 lower patch pockets
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (238, 239, 241), fabric_type="silk", weave_amp=2.2, fold_amp=5.2, seed=301)
    d = ImageDraw.Draw(im)
    seam_c = (182, 186, 194)
    hi_c = (250, 251, 253)

    # Clean narrow piped round neckline (v=0.00..0.072)
    col_y = int(W * 0.068)
    d.rectangle([0, 0, torso_end, col_y], fill=(246, 247, 249))
    d.line([(0, col_y), (torso_end, col_y)], fill=seam_c, width=4)
    d.line([(0, col_y - 5), (torso_end, col_y - 5)], fill=hi_c, width=3)
    # Signature diagonal raglan seams (neck -> armpits)
    d.line([(cf - 44, col_y), (int(W * 0.19), int(W * 0.25))], fill=seam_c, width=3)
    d.line([(cf + 44, col_y), (int(W * 0.57), int(W * 0.25))], fill=seam_c, width=3)
    # Narrow refined Ao Ba Ba center placket + 6 pearlescent shell buttons
    d.rectangle([cf - 11, col_y, cf + 11, int(W * 0.96)], fill=(244, 245, 247), outline=seam_c, width=2)
    draw_stitched_line(d, (cf - 7, col_y + 8), (cf - 7, int(W * 0.94)), seam_c, dash=8, gap=5, width=2)
    draw_stitched_line(d, (cf + 7, col_y + 8), (cf + 7, int(W * 0.94)), seam_c, dash=8, gap=5, width=2)
    for by_f in (0.14, 0.26, 0.38, 0.50, 0.62, 0.74):
        draw_3d_button(d, cf, int(W * by_f), 6.5, (250, 250, 252), seam_c, (255, 255, 255))
    # 2 Iconic Southern Ao Ba Ba rounded lower patch pockets (u=0.285 & 0.475, v=0.68..0.86)
    for px_u in (0.282, 0.478):
        px, py = int(W * px_u), int(W * 0.765)
        im = draw_shadow_rect(im, [px - 46, py - 58, px + 46, py + 58], (3, 5), 44, 3.0)
        d = ImageDraw.Draw(im)
        d.rounded_rectangle([px - 46, py - 58, px + 46, py + 58], radius=22, fill=(242, 243, 245), outline=seam_c, width=3)
        d.line([(px - 44, py - 46), (px + 44, py - 46)], fill=seam_c, width=2)
        draw_stitched_line(d, (px - 40, py - 40), (px - 40, py + 42), seam_c, dash=7, gap=5, width=2)
        draw_stitched_line(d, (px + 40, py - 40), (px + 40, py + 42), seam_c, dash=7, gap=5, width=2)
    # Subtle side-slit hem lines at u=0.19 and 0.57
    for sx_u in (0.19, 0.57):
        d.line([(int(W * sx_u), int(W * 0.78)), (int(W * sx_u), int(W * 0.98))], fill=seam_c, width=3)
    save_512(im, "civ_ao_ba_ba_pastel.png")

    # ------------------------------------------------------------------
    # 2. civ_floral_midi.png -- Gentle Small-Floral Island Midi Dress
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (246, 238, 226), fabric_type="poplin", weave_amp=2.2, fold_amp=5.0, seed=302)
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(3020)
    fl_palettes = [
        ((236, 134, 146), (250, 214, 102)),  # coral-rose
        ((134, 184, 224), (252, 228, 126)),  # coastal blue
        ((244, 198, 104), (218, 138, 76)),   # sunny buttercup
        ((210, 162, 218), (250, 226, 124)),  # soft lilac
    ]
    # Organic small floral print across torso & sleeves
    for gx in range(14):
        for gy in range(14):
            fx = (gx + 0.5 + float(rng.uniform(-0.34, 0.34))) * (W / 14.0)
            fy = (gy + 0.5 + float(rng.uniform(-0.34, 0.34))) * (W / 14.0)
            if fy < W * 0.08:
                continue
            pc, cc = fl_palettes[(gx * 5 + gy * 3) % len(fl_palettes)]
            rad = float(rng.uniform(9.0, 13.5))
            draw_small_blossom(d, fx, fy, rad, pc, cc, (118, 162, 124), n_petals=5, rot_deg=float(rng.uniform(0, 72)))
    # Cream bias neckline & dusty-coral cinched waist sash
    col_y = int(W * 0.068)
    d.rectangle([0, 0, torso_end, col_y], fill=(250, 244, 236))
    d.line([(0, col_y), (torso_end, col_y)], fill=(214, 124, 134), width=5)
    wy0, wy1 = int(W * 0.655), int(W * 0.712)
    im = draw_shadow_rect(im, [0, wy0, torso_end, wy1], (0, 5), 50, 3.2)
    d = ImageDraw.Draw(im)
    d.rectangle([0, wy0, torso_end, wy1], fill=(216, 118, 130), outline=(176, 86, 98), width=3)
    d.rectangle([0, int(W * 0.948), torso_end, int(W * 0.976)], fill=(224, 134, 144))
    save_512(im, "civ_floral_midi.png")

    # ------------------------------------------------------------------
    # 3. civ_collar_blouse.png -- Elegant Peter Pan Collar Blouse (Meteorology / Terminal)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (224, 238, 248), fabric_type="poplin", weave_amp=2.2, fold_amp=4.8, seed=303)
    d = ImageDraw.Draw(im)
    seam_b = (156, 178, 202)
    navy_pip = (42, 76, 128)
    col_y = int(W * 0.064)
    d.rectangle([0, 0, torso_end, col_y], fill=(248, 250, 254))
    d.line([(0, col_y), (torso_end, col_y)], fill=seam_b, width=3)

    # Rounded White Peter Pan Collar with delicate navy piping!
    l_pp = []
    r_pp = []
    for i in range(17):
        t = i / 16.0
        ang = math.pi * t
        lx = cf - 6 - math.sin(ang) * 76
        ly = col_y + math.sin(ang * 0.85) * 66
        l_pp.append((lx, ly))
        r_pp.append((cf + 6 + math.sin(ang) * 76, ly))
    l_pp = [(cf - 76, col_y), (cf - 4, col_y)] + [(cf - 6 - 72 * math.cos(t * math.pi * 0.5), col_y + 68 * math.sin(t * math.pi * 0.5)) for t in np.linspace(0, 1, 14)]
    # Better symmetric rounded Peter Pan lobes
    l_lobe = [(cf - 86, col_y)]
    r_lobe = [(cf + 86, col_y)]
    for i in range(15):
        t = i / 14.0  # 0 outer -> 1 center
        x_off = 86 * (1.0 - t) + 4 * t
        y_off = math.sin(t * math.pi) ** 0.72 * 64
        l_lobe.append((cf - x_off, col_y + y_off))
        r_lobe.append((cf + x_off, col_y + y_off))
    l_lobe.append((cf - 4, col_y))
    r_lobe.append((cf + 4, col_y))
    im = draw_shadow_poly(im, l_lobe, (-2, 5), 48, 3.0)
    im = draw_shadow_poly(im, r_lobe, (2, 5), 48, 3.0)
    d = ImageDraw.Draw(im)
    d.polygon(l_lobe, fill=(250, 252, 255))
    d.line(l_lobe + [l_lobe[0]], fill=navy_pip, width=4)
    d.polygon(r_lobe, fill=(250, 252, 255))
    d.line(r_lobe + [r_lobe[0]], fill=navy_pip, width=4)

    # Neat front placket & small pearl buttons + terminal/meteorology staff ID clip
    d.rectangle([cf - 11, col_y + 38, cf + 11, int(W * 0.95)], fill=(234, 244, 252), outline=seam_b, width=2)
    for by_f in (0.18, 0.29, 0.40, 0.51, 0.62, 0.73, 0.84):
        draw_3d_button(d, cf, int(W * by_f), 5.8, (250, 252, 255), seam_b)
    # Neat staff ID badge on left chest (u=0.295, v=0.31)
    bx, by = int(W * 0.295), int(W * 0.315)
    d.rounded_rectangle([bx - 30, by - 14, bx + 30, by + 14], radius=5, fill=(248, 251, 255), outline=navy_pip, width=3)
    d.rectangle([bx - 27, by - 11, bx + 27, by - 3], fill=navy_pip)
    d.line([(bx - 20, by + 5), (bx + 18, by + 5)], fill=(120, 146, 178), width=3)
    # Crisp white navy-piped cuffs
    for hy in (int(W * 0.43), int(W * 0.92)):
        d.rectangle([int(W * 0.785), hy, W, hy + 24], fill=(250, 252, 255), outline=navy_pip, width=3)
    save_512(im, "civ_collar_blouse.png")

    # ------------------------------------------------------------------
    # 4. civ_home_linen.png -- Airy Ditsy-Floral Linen Homewear
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (238, 241, 232), fabric_type="linen", weave_amp=3.0, fold_amp=4.6, seed=304)
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(3040)
    ditsy_cols = [((226, 150, 158), (248, 224, 120)), ((148, 190, 214), (250, 230, 134)), ((238, 206, 124), (210, 154, 92))]
    for gx in range(18):
        for gy in range(18):
            fx = (gx + 0.5 + float(rng.uniform(-0.36, 0.36))) * (W / 18.0)
            fy = (gy + 0.5 + float(rng.uniform(-0.36, 0.36))) * (W / 18.0)
            if fy < W * 0.075:
                continue
            pc, cc = ditsy_cols[(gx * 7 + gy * 5) % len(ditsy_cols)]
            draw_small_blossom(d, fx, fy, float(rng.uniform(5.5, 8.2)), pc, cc, (132, 168, 130), n_petals=5,
                               rot_deg=float(rng.uniform(0, 72)))
    col_y = int(W * 0.068)
    d.rectangle([0, 0, torso_end, col_y], fill=(244, 246, 238))
    d.line([(0, col_y), (torso_end, col_y)], fill=(182, 192, 174), width=4)
    # Relaxed notched neckline & 3 wooden-shell homewear buttons
    d.polygon([(cf - 22, col_y), (cf + 22, col_y), (cf, int(W * 0.14))], fill=(224, 188, 160))
    d.line([(cf - 22, col_y), (cf, int(W * 0.14)), (cf + 22, col_y)], fill=(176, 188, 168), width=5)
    for by_f in (0.18, 0.27, 0.36):
        draw_3d_button(d, cf, int(W * by_f), 5.6, (226, 214, 192), (168, 158, 138))
    # Cute rounded chest patch pocket
    px_c, py_c = int(W * 0.295), int(W * 0.385)
    d.rounded_rectangle([px_c - 38, py_c - 42, px_c + 38, py_c + 42], radius=16, outline=(168, 180, 160), width=3)
    d.line([(px_c - 36, py_c - 32), (px_c + 36, py_c - 32)], fill=(246, 248, 242), width=6)
    save_512(im, "civ_home_linen.png")

    # ------------------------------------------------------------------
    # 5. civ_plaid_shirt.png -- Youthful Men's Short-Sleeve Plaid Shirt w/ Chest Pocket
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (226, 234, 242), fabric_type="twill", weave_amp=2.6, fold_amp=4.5, seed=305)
    arr = np.array(im, dtype=np.float32)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.int32)
    P = 64  # crisp woven plaid repeat
    xm = xx % P
    ym = yy % P
    # Coastal navy + cerulean + warm coral-terracotta Madras plaid!
    stripe_defs = [
        (0, 18, (44, 84, 134), 0.56),
        (24, 32, (86, 144, 194), 0.42),
        (42, 46, (208, 86, 68), 0.52),
        (54, 58, (34, 62, 102), 0.48),
    ]
    for s0, s1, col, a in stripe_defs:
        col_v = np.array(col, dtype=np.float32)
        mx = ((xm >= s0) & (xm < s1))[:, :, None].astype(np.float32) * a
        my = ((ym >= s0) & (ym < s1))[:, :, None].astype(np.float32) * a
        arr = arr * (1.0 - mx) + col_v * mx
        arr = arr * (1.0 - my) + col_v * my
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    im = draw_base_shirt_structure(
        im, W, seam_col=(36, 58, 90), btn_col=(234, 228, 214), collar_col=(62, 102, 148),
        pocket_fill=(76, 114, 158), lapel_mode="collar", open_v_col=(236, 240, 244),
        buttons_start_v=0.20, show_pockets=False,
    )
    # Bias-cut plaid left chest pocket (u=0.295, v=0.37)
    pcx, pcy = int(W * 0.295), int(W * 0.375)
    pw, ph = int(W * 0.080), int(W * 0.095)
    im = draw_shadow_rect(im, [pcx - pw // 2, pcy - ph // 2, pcx + pw // 2, pcy + ph // 2], (3, 5), 54, 3.0)
    d = ImageDraw.Draw(im)
    d.rectangle([pcx - pw // 2, pcy - ph // 2, pcx + pw // 2, pcy + ph // 2], fill=(82, 118, 160), outline=(36, 58, 90), width=3)
    # Diagonal bias stripe detail inside pocket
    for off in range(-60, 80, 18):
        d.line([(max(pcx - pw // 2 + 2, pcx - pw // 2 + off), pcy - ph // 2 + 2),
                (min(pcx + pw // 2 - 2, pcx - pw // 2 + off + ph // 2), pcy + ph // 2 - 2)],
               fill=(210, 224, 238), width=3)
    d.rectangle([pcx - pw // 2, pcy - ph // 2, pcx + pw // 2, pcy + ph // 2], outline=(36, 58, 90), width=3)
    draw_3d_button(d, pcx, pcy - ph // 2 + 16, 5.5, (234, 228, 214), (36, 58, 90))
    save_512(im, "civ_plaid_shirt.png")

    # ------------------------------------------------------------------
    # 6. civ_coastal_stripe.png -- Energetic Horizontal Coastal Stripe Tee
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (244, 246, 248), fabric_type="pique", weave_amp=2.4, fold_amp=5.0, seed=306)
    arr = np.array(im, dtype=np.float32)
    for y0 in range(0, W, 48):
        arr[y0:min(W, y0 + 20), :, 0] = arr[y0:min(W, y0 + 20), :, 0] * 0.12 + 26.0 * 0.88
        arr[y0:min(W, y0 + 20), :, 1] = arr[y0:min(W, y0 + 20), :, 1] * 0.12 + 124.0 * 0.88
        arr[y0:min(W, y0 + 20), :, 2] = arr[y0:min(W, y0 + 20), :, 2] * 0.12 + 178.0 * 0.88
        # Energetic sunny coral accent pinstripe
        y_ac = y0 + 24
        if y_ac + 4 < W:
            arr[y_ac:y_ac + 4, :, 0] = 232.0
            arr[y_ac:y_ac + 4, :, 1] = 104.0
            arr[y_ac:y_ac + 4, :, 2] = 74.0
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    d = ImageDraw.Draw(im)
    # Crisp navy ribbed crew neckline (v=0.00..0.072)
    col_y = int(W * 0.070)
    d.rectangle([0, 0, torso_end, col_y], fill=(24, 62, 114))
    d.line([(0, col_y), (torso_end, col_y)], fill=(242, 246, 250), width=4)
    # Small crisp stitched coastal wave & anchor emblem on left chest (u=0.295, v=0.33)
    ax, ay = int(W * 0.295), int(W * 0.335)
    d.ellipse([ax - 22, ay - 22, ax + 22, ay + 22], fill=(24, 62, 114), outline=(246, 248, 252), width=3)
    d.line([(ax, ay - 12), (ax, ay + 12)], fill=(246, 206, 68), width=4)
    d.line([(ax - 9, ay - 4), (ax + 9, ay - 4)], fill=(246, 206, 68), width=3)
    d.arc([ax - 12, ay - 2, ax + 12, ay + 14], start=15, end=165, fill=(246, 206, 68), width=3)
    # Crisp sleeve cuff ribbing
    for hy in (int(W * 0.435), int(W * 0.925)):
        d.rectangle([int(W * 0.785), hy, W, hy + 20], fill=(24, 62, 114))
    save_512(im, "civ_coastal_stripe.png")

    # ------------------------------------------------------------------
    # 7. civ_fisherman_sunshirt.png -- Salt-Faded Long-Sleeve Fisherman Sun Shirt
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (94, 134, 152), fabric_type="twill", weave_amp=3.2, fold_amp=6.0, seed=307)
    # Authentic coastal sun-bleaching & salt fade on shoulders, upper chest & elbows!
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    arr = np.array(im, dtype=np.float32)
    sun_fade = np.exp(-(((yy - 0.14) / 0.18) ** 2)) * 22.0 + np.exp(-(((yy - 0.35) / 0.16) ** 2)) * 10.0
    # Sleeve elbow/forearm horizontal creases (u=0.79..1.0)
    slv_m = np.clip((xx - 0.78) / 0.02, 0.0, 1.0)
    creases = (np.sin(yy * math.tau * 18.0) * 6.5 * np.exp(-(((yy - 0.56) / 0.16) ** 2))
               + np.sin(yy * math.tau * 14.0) * 5.0 * np.exp(-(((yy - 0.80) / 0.14) ** 2))) * slv_m
    arr[:, :, 0] += sun_fade * 0.95 + creases
    arr[:, :, 1] += sun_fade * 0.98 + creases
    arr[:, :, 2] += sun_fade * 0.92 + creases
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    im = draw_base_shirt_structure(
        im, W, seam_col=(56, 84, 98), btn_col=(206, 200, 186), collar_col=(88, 126, 144),
        pocket_fill=(86, 124, 142), lapel_mode="collar", open_v_col=(218, 224, 228),
        buttons_start_v=0.22, show_pockets=False,
    )
    # Sturdy utility chest pocket + reinforced flat-felled shoulder yoke stitching
    im = draw_pocket(im, int(W * 0.295), int(W * 0.375), int(W * 0.088), int(W * 0.108),
                     (56, 84, 98), (88, 126, 144), (206, 200, 186), rounded=True)
    d = ImageDraw.Draw(im)
    draw_stitched_line(d, (0, int(W * 0.175)), (torso_end, int(W * 0.175)), (146, 178, 192), dash=10, gap=5, width=2)
    draw_stitched_line(d, (0, int(W * 0.183)), (torso_end, int(W * 0.183)), (56, 84, 98), dash=10, gap=5, width=2)
    # Durable buttoned sun-shirt wrist cuff band (u=0.79..1.0, v=0.91..0.98)
    d.rectangle([int(W * 0.785), int(W * 0.915), W, int(W * 0.985)], fill=(78, 114, 132), outline=(52, 78, 92), width=3)
    draw_3d_button(d, int(W * 0.89), int(W * 0.95), 6.0, (206, 200, 186), (52, 78, 92))
    save_512(im, "civ_fisherman_sunshirt.png")

    # ------------------------------------------------------------------
    # 8. civ_elder_linen_male.png -- Raw Linen Mandarin-Collar Shirt (Ong Do Van Bay)
    #    Frog buttons (khuy tau), natural raw linen slub, lower patch pockets
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (216, 204, 182), fabric_type="linen", weave_amp=4.4, fold_amp=5.4, seed=308)
    d = ImageDraw.Draw(im)
    lin_dk = (148, 134, 112)
    lin_col = (206, 192, 168)
    lin_hi = (232, 222, 204)

    # Standing Mandarin Collar ("Co Tru")
    col_y = int(W * 0.068)
    d.rectangle([0, 0, torso_end, col_y], fill=lin_col)
    d.line([(0, col_y), (torso_end, col_y)], fill=lin_dk, width=4)
    draw_stitched_line(d, (0, col_y - 10), (torso_end, col_y - 10), lin_dk, dash=10, gap=6, width=2)

    # Traditional vertical center opening + 5 braided cloth frog buttons!
    d.line([(cf, col_y), (cf, int(W * 0.96))], fill=lin_dk, width=4)
    draw_stitched_line(d, (cf - 10, col_y + 6), (cf - 10, int(W * 0.95)), lin_dk, dash=8, gap=5, width=2)
    draw_stitched_line(d, (cf + 10, col_y + 6), (cf + 10, int(W * 0.95)), lin_dk, dash=8, gap=5, width=2)
    for by_f in (0.125, 0.255, 0.385, 0.515, 0.645):
        draw_frog_button(d, cf, int(W * by_f), (168, 152, 128), (196, 180, 154), (108, 94, 74), scale=1.12)

    # Dignified twin lower patch pockets (v=0.69..0.87)
    for px_u in (0.282, 0.478):
        px, py = int(W * px_u), int(W * 0.775)
        im = draw_shadow_rect(im, [px - 48, py - 58, px + 48, py + 58], (3, 5), 48, 3.2)
        d = ImageDraw.Draw(im)
        d.rounded_rectangle([px - 48, py - 58, px + 48, py + 58], radius=16, fill=lin_col, outline=lin_dk, width=3)
        draw_stitched_line(d, (px - 42, py - 46), (px + 42, py - 46), lin_dk, dash=9, gap=5, width=2)
        draw_stitched_line(d, (px - 42, py - 40), (px - 42, py + 46), lin_dk, dash=9, gap=5, width=2)
        draw_stitched_line(d, (px + 42, py - 40), (px + 42, py + 46), lin_dk, dash=9, gap=5, width=2)
    save_512(im, "civ_elder_linen_male.png")

    # ------------------------------------------------------------------
    # 9. civ_elder_baba_female.png -- Refined Elder Ao Ba Ba (Ba Pham Thi Tu)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (134, 96, 108), fabric_type="silk", weave_amp=2.6, fold_amp=6.0, seed=309)
    # Subtle tone-on-tone brocade silk sheen motif
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    arr = np.array(im, dtype=np.float32)
    jac = (np.sin(xx * (2.0 * math.pi / 48.0)) * np.sin(yy * (2.0 * math.pi / 48.0))) ** 2 * 5.0
    arr += jac[:, :, None]
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    d = ImageDraw.Draw(im)
    plum_dk = (92, 62, 72)
    plum_hi = (168, 128, 140)
    col_y = int(W * 0.068)
    d.rectangle([0, 0, torso_end, col_y], fill=(144, 104, 118))
    d.line([(0, col_y), (torso_end, col_y)], fill=plum_dk, width=4)
    d.line([(0, col_y - 5), (torso_end, col_y - 5)], fill=plum_hi, width=3)
    # Raglan shoulder seams + satin center placket + pearl-cream shell buttons
    d.line([(cf - 44, col_y), (int(W * 0.19), int(W * 0.25))], fill=plum_dk, width=3)
    d.line([(cf + 44, col_y), (int(W * 0.57), int(W * 0.25))], fill=plum_dk, width=3)
    d.rectangle([cf - 11, col_y, cf + 11, int(W * 0.96)], fill=(144, 104, 118), outline=plum_dk, width=2)
    for by_f in (0.14, 0.26, 0.38, 0.50, 0.62, 0.74):
        draw_3d_button(d, cf, int(W * by_f), 6.2, (238, 228, 224), plum_dk, (254, 248, 246))
    # 2 classic refined lower rounded patch pockets
    for px_u in (0.282, 0.478):
        px, py = int(W * px_u), int(W * 0.765)
        im = draw_shadow_rect(im, [px - 46, py - 58, px + 46, py + 58], (3, 5), 52, 3.2)
        d = ImageDraw.Draw(im)
        d.rounded_rectangle([px - 46, py - 58, px + 46, py + 58], radius=22, fill=(142, 102, 116), outline=plum_dk, width=3)
        d.line([(px - 42, py - 46), (px + 42, py - 46)], fill=plum_hi, width=2)
    save_512(im, "civ_elder_baba_female.png")

    # ------------------------------------------------------------------
    # 10. civ_artist_aodai_red.png -- Deep Crimson Performance Ao Dai (NSUT Pham Ngoc Anh)
    #     Bronze-gold Dong Son drum medallion + golden lotus motifs!
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (166, 22, 32), fabric_type="silk", weave_amp=2.0, fold_amp=7.5, seed=310)
    # Rich crimson-ruby silk highlights & waist darts
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    arr = np.array(im, dtype=np.float32)
    ruby_hi = np.exp(-(((xx - 0.38) / 0.19) ** 2 + ((yy - 0.35) / 0.25) ** 2)) * 22.0
    arr[:, :, 0] += ruby_hi * 1.15
    arr[:, :, 1] += ruby_hi * 0.28
    arr[:, :, 2] += ruby_hi * 0.25
    for u_d in (0.305, 0.455, 0.078, 0.682):
        g_dart = np.exp(-(((xx - u_d) / 0.015) ** 2 + ((yy - 0.66) / 0.13) ** 2))
        arr -= g_dart[:, :, None] * 12.0
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    # Iconic Bronze-Gold Dong Son Drum Medallion centered majestically on front bodice (u=0.38, v=0.355)!
    im = draw_dong_son_drum_motif(im, W * 0.380, W * 0.355, radius=W * 0.096)
    # Flowing silky cubic-Bezier golden filigree scroll & cascading golden lotus blossoms across lower bodice & skirt!
    g_vine = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gvd = ImageDraw.Draw(g_vine, "RGBA")
    gv_pts = cubic_bezier(
        (W * 0.305, W * 0.625), (W * 0.330, W * 0.735),
        (W * 0.435, W * 0.705), (W * 0.448, W * 0.765), steps=32
    )
    gv_pts2 = cubic_bezier(
        (W * 0.448, W * 0.765), (W * 0.460, W * 0.840),
        (W * 0.390, W * 0.895), (W * 0.345, W * 0.865), steps=28
    )
    gvd.line(gv_pts, fill=(232, 184, 66, 185), width=4, joint="curve")
    gvd.line(gv_pts2, fill=(232, 184, 66, 165), width=3, joint="curve")
    im = Image.alpha_composite(im.convert("RGBA"), g_vine).convert("RGB")
    im = draw_hoa_sen(im, W * 0.305, W * 0.625, scale=0.92, angle_deg=-12, palette="gold")
    im = draw_hoa_sen(im, W * 0.450, W * 0.760, scale=0.86, angle_deg=14, palette="gold")
    im = draw_hoa_sen(im, W * 0.345, W * 0.865, scale=0.68, angle_deg=-6, palette="gold")
    # Small matching Dong Son mini-sunburst on sleeve cuffs!
    im = draw_dong_son_drum_motif(im, W * 0.890, W * 0.385, radius=W * 0.044)
    im = draw_dong_son_drum_motif(im, W * 0.890, W * 0.860, radius=W * 0.044)

    d = ImageDraw.Draw(im)
    gold_hi = (250, 218, 108)
    gold_mid = (224, 174, 56)
    gold_dk = (146, 98, 22)
    col_y = int(W * 0.068)

    # Standing Mandarin Collar with gilded brocade piping
    d.rectangle([0, 0, torso_end, col_y], fill=(154, 18, 28))
    d.rectangle([0, col_y - 10, torso_end, col_y], fill=gold_mid)
    d.line([(0, col_y - 10), (torso_end, col_y - 10)], fill=gold_hi, width=3)
    d.line([(0, col_y), (torso_end, col_y)], fill=gold_dk, width=3)
    # Authentic diagonal raglan brocade closure -> right underarm -> side flank (zero overlap with Dong Son drum!)
    d.line([(cf, col_y), (int(W * 0.515), int(W * 0.235)), (int(W * 0.562), int(W * 0.94))], fill=gold_mid, width=4)
    for bi in range(5):
        t_b = (bi + 0.55) / 5.2
        bx = cf + t_b * (W * 0.515 - cf)
        by = col_y + t_b * (W * 0.235 - col_y)
        draw_3d_button(d, bx + 4, by - 2, 5.8, gold_hi, gold_dk, (255, 246, 188))
    # Gilded geometric hem band on bottom & sleeve cuffs
    d.rectangle([0, int(W * 0.944), torso_end, int(W * 0.968)], fill=gold_mid, outline=gold_dk, width=2)
    for hy in (int(W * 0.455), int(W * 0.945)):
        d.rectangle([int(W * 0.785), hy, W, hy + 18], fill=gold_mid, outline=gold_dk, width=2)
    save_512(im, "civ_artist_aodai_red.png")

    # ------------------------------------------------------------------
    # 11. civ_press_vest.png -- Multi-Pocket Journalist Utility Vest + Press ID Badge
    #     (Nha bao Tran Thanh Tung)
    # ------------------------------------------------------------------
    # Base slate-blue field shirt (shows on collar, V-neck & sleeves u=0.79..1.0!)
    im = make_woven_fabric(W, (78, 108, 138), fabric_type="twill", weave_amp=2.8, fold_amp=4.8, seed=311)
    # Khaki-tan photojournalist utility vest panel across torso (u=0.00..0.765, v=0.085..0.965)
    vest_base = make_woven_fabric(W, (168, 152, 118), fabric_type="twill", weave_amp=3.4, fold_amp=5.2, seed=3110)
    im.paste(vest_base.crop((0, int(W * 0.085), torso_end, int(W * 0.975))), (0, int(W * 0.085)))
    d = ImageDraw.Draw(im)

    vest_dk = (106, 92, 66)
    vest_pk = (156, 140, 106)
    shirt_dk = (48, 70, 96)
    col_y = int(W * 0.064)

    # Underlying slate-blue shirt collar & V-opening
    d.rectangle([0, 0, torso_end, int(W * 0.086)], fill=(72, 100, 130))
    d.line([(0, col_y), (torso_end, col_y)], fill=shirt_dk, width=3)
    v_bot = int(W * 0.265)
    d.polygon([(cf - 58, int(W * 0.085)), (cf + 58, int(W * 0.085)), (cf, v_bot)], fill=(78, 108, 138))
    d.line([(cf - 58, int(W * 0.085)), (cf, v_bot), (cf + 58, int(W * 0.085))], fill=vest_dk, width=6)
    # Folded shirt collar points inside vest V
    d.polygon([(cf - 48, col_y), (cf - 6, col_y), (cf - 12, int(W * 0.13)), (cf - 44, int(W * 0.115))],
              fill=(84, 114, 144), outline=shirt_dk)
    d.polygon([(cf + 6, col_y), (cf + 48, col_y), (cf + 44, int(W * 0.115)), (cf + 12, int(W * 0.13))],
              fill=(84, 114, 144), outline=shirt_dk)

    # Heavy center utility zipper (u=0.38, v=0.26..0.96)
    d.rectangle([cf - 10, v_bot, cf + 10, int(W * 0.97)], fill=(54, 52, 48), outline=(34, 34, 32), width=2)
    for zy in range(v_bot + 6, int(W * 0.965), 11):
        d.rectangle([cf - 4, zy, cf + 4, zy + 4], fill=(176, 178, 182))
    # Zipper pull tab
    d.rounded_rectangle([cf - 7, v_bot + 6, cf + 7, v_bot + 26], radius=3, fill=(196, 198, 202), outline=(42, 42, 42), width=2)

    # 4 Multi-pocket journalist cargo pockets (2 upper chest + 2 large lower lens/gear bellows pockets!)
    im = draw_pocket(im, int(W * 0.468), int(W * 0.380), int(W * 0.090), int(W * 0.112), vest_dk, vest_pk, (72, 66, 54))
    im = draw_pocket(im, int(W * 0.292), int(W * 0.425), int(W * 0.090), int(W * 0.095), vest_dk, vest_pk, (72, 66, 54))
    # Large lower dual-gusset camera-lens utility pockets (v=0.62..0.85)
    im = draw_pocket(im, int(W * 0.285), int(W * 0.725), int(W * 0.116), int(W * 0.165), vest_dk, vest_pk, (68, 62, 50))
    im = draw_pocket(im, int(W * 0.475), int(W * 0.725), int(W * 0.116), int(W * 0.165), vest_dk, vest_pk, (68, 62, 50))
    # Pen slots & D-ring detail on right chest
    d = ImageDraw.Draw(im)
    d.rectangle([int(W * 0.440), int(W * 0.265), int(W * 0.495), int(W * 0.282)], fill=(52, 54, 58))
    d.arc([int(W * 0.456), int(W * 0.280), int(W * 0.478), int(W * 0.305)], start=0, end=180, fill=(198, 200, 206), width=4)

    # Crisp Hanging PRESS / BAO CHI Lanyard ID Badge on Left Chest (u=0.295, v=0.23..0.37)!
    lx0, ly0 = int(W * 0.295), int(W * 0.305)
    # Navy lanyard strap from neck to clip
    d.line([(cf - 34, col_y + 4), (lx0 - 6, ly0 - 54)], fill=(26, 52, 104), width=7)
    d.line([(cf + 12, col_y + 4), (lx0 + 6, ly0 - 54)], fill=(26, 52, 104), width=7)
    # Metal clip + crisp laminated PRESS badge
    im = draw_shadow_rect(im, [lx0 - 38, ly0 - 48, lx0 + 38, ly0 + 52], (3, 5), 68, 3.0)
    d = ImageDraw.Draw(im)
    d.rectangle([lx0 - 9, ly0 - 58, lx0 + 9, ly0 - 46], fill=(192, 196, 204), outline=(56, 60, 68), width=2)
    d.rounded_rectangle([lx0 - 38, ly0 - 48, lx0 + 38, ly0 + 52], radius=6, fill=(248, 250, 252), outline=(36, 48, 72), width=3)
    # Bold Crimson PRESS header bar
    d.rectangle([lx0 - 35, ly0 - 45, lx0 + 35, ly0 - 20], fill=(208, 28, 32))
    # High-contrast bold bars representing "PRESS" lettering
    for px_b in range(lx0 - 25, lx0 + 24, 11):
        d.rectangle([px_b, ly0 - 38, px_b + 7, ly0 - 26], fill=(252, 252, 254))
    # Photo portrait box + text lines + barcode
    d.rectangle([lx0 - 29, ly0 - 13, lx0 - 1, ly0 + 22], fill=(64, 106, 154), outline=(42, 62, 92), width=2)
    d.ellipse([lx0 - 22, ly0 - 8, lx0 - 8, ly0 + 6], fill=(224, 180, 148))
    d.pieslice([lx0 - 26, ly0 + 6, lx0 - 4, ly0 + 28], start=180, end=360, fill=(40, 56, 82))
    d.line([(lx0 + 5, ly0 - 6), (lx0 + 30, ly0 - 6)], fill=(38, 48, 64), width=4)
    d.line([(lx0 + 5, ly0 + 4), (lx0 + 26, ly0 + 4)], fill=(96, 108, 124), width=3)
    d.line([(lx0 + 5, ly0 + 13), (lx0 + 29, ly0 + 13)], fill=(96, 108, 124), width=3)
    # Barcode strip along bottom
    for bx_c in range(lx0 - 28, lx0 + 28, 5):
        d.line([(bx_c, ly0 + 31), (bx_c, ly0 + 44)], fill=(30, 34, 42), width=2 if (bx_c % 2 == 0) else 1)
    save_512(im, "civ_press_vest.png")

    # ------------------------------------------------------------------
    # 12. civ_vendor_pattern.png -- Lightly Patterned Civilian Shirt + Cho Truong Sa Vendor Apron
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (244, 234, 218), fabric_type="poplin", weave_amp=2.4, fold_amp=4.6, seed=312)
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(3120)
    # Cheerful light coastal leaf/blossom print on shirt & sleeves
    for gx in range(14):
        for gy in range(14):
            fx = (gx + 0.5 + float(rng.uniform(-0.3, 0.3))) * (W / 14.0)
            fy = (gy + 0.5 + float(rng.uniform(-0.3, 0.3))) * (W / 14.0)
            if fy < W * 0.08:
                continue
            col_p = (224, 134, 96) if (gx + gy) % 2 == 0 else (112, 168, 152)
            draw_small_blossom(d, fx, fy, 9.5, col_p, (248, 222, 122), (102, 148, 114), n_petals=5,
                               rot_deg=float(rng.uniform(0, 72)))
    # Shirt collar
    col_y = int(W * 0.066)
    d.rectangle([0, 0, torso_end, col_y], fill=(248, 240, 226))
    d.line([(0, col_y), (torso_end, col_y)], fill=(192, 174, 148), width=3)

    # Rich Coastal-Teal Cho Truong Sa Market Vendor Bib Apron overlaid on front torso!
    ap_col = (38, 108, 104)
    ap_dk = (24, 74, 72)
    ap_trim = (238, 214, 156)
    # Apron neck strap loops + waist tie wrapping cleanly around back
    d.line([(cf - 62, int(W * 0.072)), (cf - 72, int(W * 0.25))], fill=ap_col, width=16)
    d.line([(cf + 62, int(W * 0.072)), (cf + 72, int(W * 0.25))], fill=ap_col, width=16)
    d.rectangle([0, int(W * 0.625), torso_end, int(W * 0.665)], fill=ap_col, outline=ap_dk, width=3)
    # Front bib & skirt panel (u=0.225..0.535, v=0.235..0.985)
    ax0, ay0, ax1, ay1 = int(W * 0.228), int(W * 0.240), int(W * 0.532), int(W * 0.988)
    bib_poly = [(cf - 88, ay0), (cf + 88, ay0), (ax1, int(W * 0.615)), (ax1, ay1), (ax0, ay1), (ax0, int(W * 0.615))]
    im = draw_shadow_poly(im, bib_poly, (0, 6), 62, 4.0)
    d = ImageDraw.Draw(im)
    d.polygon(bib_poly, fill=ap_col)
    d.line(bib_poly + [bib_poly[0]], fill=ap_dk, width=4)
    # Warm ochre-cream trim piping along apron top & sides
    d.line([(cf - 86, ay0 + 8), (cf + 86, ay0 + 8)], fill=ap_trim, width=5)
    # Spacious dual-compartment vendor coin/change pocket (v=0.68..0.88)
    pk0, pky0, pk1, pky1 = int(W * 0.258), int(W * 0.695), int(W * 0.502), int(W * 0.885)
    im = draw_shadow_rect(im, [pk0, pky0, pk1, pky1], (3, 6), 54, 3.2)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([pk0, pky0, pk1, pky1], radius=16, fill=(46, 122, 118), outline=ap_dk, width=4)
    d.line([(pk0 + 6, pky0 + 12), (pk1 - 6, pky0 + 12)], fill=ap_trim, width=5)
    # Center divider seam for bills/coins
    d.line([(cf, pky0 + 14), (cf, pky1 - 6)], fill=ap_dk, width=3)
    draw_stitched_line(d, (cf - 6, pky0 + 22), (cf - 6, pky1 - 12), ap_trim, dash=8, gap=6, width=2)
    draw_stitched_line(d, (cf + 6, pky0 + 22), (cf + 6, pky1 - 12), ap_trim, dash=8, gap=6, width=2)
    save_512(im, "civ_vendor_pattern.png")

    # ------------------------------------------------------------------
    # 13 & 14. civ_volleyball_red.png & civ_volleyball_blue.png
    #          Sporty jerseys with crisp horizontally symmetric numbers ("8" & "11")
    #          so they read 100% upright on any 3D UV wrap direction!
    # ------------------------------------------------------------------
    def _draw_athletic_8(d: ImageDraw.ImageDraw, cx: int, cy: int, scale: float,
                         fill_c: Tuple[int, int, int], out_c: Tuple[int, int, int]) -> None:
        hw, hh = int(42 * scale), int(76 * scale)
        r_out = int(20 * scale)
        w_stroke = int(17 * scale)
        # Draw bold outline pass then crisp inner pass
        for pad, col in ((5, out_c), (0, fill_c)):
            # Upper loop
            d.rounded_rectangle([cx - hw - pad, cy - hh - pad, cx + hw + pad, cy + int(8 * scale) + pad],
                                radius=r_out + pad, fill=col)
            # Lower loop (slightly wider athletic stance)
            d.rounded_rectangle([cx - hw - int(4 * scale) - pad, cy - int(8 * scale) - pad,
                                 cx + hw + int(4 * scale) + pad, cy + hh + pad],
                                radius=r_out + pad, fill=col)
        # Cut inner holes matching jersey background? Better: draw thick strokes via outline!
        # Let's punch clean athletic inner holes in out_c + bg_col passed in!

    def _build_volleyball_jersey(
        filename: str,
        base_col: Tuple[int, int, int],
        stripe1: Tuple[int, int, int],
        stripe2: Tuple[int, int, int],
        num_fill: Tuple[int, int, int],
        num_out: Tuple[int, int, int],
        jersey_digit: str,
        seed: int,
    ) -> None:
        im = make_woven_fabric(W, base_col, fabric_type="jersey", weave_amp=3.4, fold_amp=5.8, seed=seed)
        d = ImageDraw.Draw(im)
        col_y = int(W * 0.068)

        # Sporty athletic V-neck collar trim
        d.rectangle([0, 0, torso_end, col_y], fill=stripe1)
        d.line([(0, col_y), (torso_end, col_y)], fill=stripe2, width=5)
        v_pts = [(cf - 62, col_y), (cf, int(W * 0.175)), (cf + 62, col_y)]
        d.polygon(v_pts, fill=(224, 184, 152))  # sporty open V-neck skin peek
        d.line([(cf - 62, col_y), (cf, int(W * 0.175)), (cf + 62, col_y)], fill=stripe1, width=16, joint="curve")
        d.line([(cf - 62, col_y), (cf, int(W * 0.175)), (cf + 62, col_y)], fill=stripe2, width=5, joint="curve")

        # Dynamic sporty shoulder & side-flank speed stripes (u=0.19 & u=0.57)
        for sx_u, sgn in ((0.190, 1), (0.570, -1)):
            sx = int(W * sx_u)
            # Bold flank athletic panel
            d.polygon([(sx - 30, int(W * 0.070)), (sx + 30, int(W * 0.070)),
                       (sx + 20, int(W * 0.985)), (sx - 20, int(W * 0.985))], fill=shift_rgb(base_col, -28))
            d.line([(sx - 28, int(W * 0.072)), (sx - 18, int(W * 0.985))], fill=stripe1, width=9)
            d.line([(sx + 28, int(W * 0.072)), (sx + 18, int(W * 0.985))], fill=stripe1, width=9)
            d.line([(sx, int(W * 0.072)), (sx, int(W * 0.985))], fill=stripe2, width=5)

        # Dynamic subtle athletic chest chevron speed band behind number
        chev = [(cf - 140, int(W * 0.235)), (cf, int(W * 0.285)), (cf + 140, int(W * 0.235)),
                (cf + 140, int(W * 0.265)), (cf, int(W * 0.315)), (cf - 140, int(W * 0.265))]
        d.polygon(chev, fill=shift_rgb(base_col, -22))
        d.line([(cf - 140, int(W * 0.265)), (cf, int(W * 0.315)), (cf + 140, int(W * 0.265))], fill=stripe2, width=4)

        # Crisp Athletic Jersey Number on Front Chest (u=0.38, v=0.45) -- 100% horizontally symmetric!
        ncx, ncy = cf, int(W * 0.455)
        if jersey_digit == "8":
            # Bold athletic block "8" with crisp border & clean jersey-colored inner holes
            hw, hh = 46, 78
            # Outer border
            d.rounded_rectangle([ncx - hw - 6, ncy - hh - 6, ncx + hw + 6, ncy + 10 + 6], radius=24, fill=num_out)
            d.rounded_rectangle([ncx - hw - 10, ncy - 10 - 6, ncx + hw + 10, ncy + hh + 6], radius=26, fill=num_out)
            # Crisp main fill
            d.rounded_rectangle([ncx - hw, ncy - hh, ncx + hw, ncy + 10], radius=20, fill=num_fill)
            d.rounded_rectangle([ncx - hw - 4, ncy - 10, ncx + hw + 4, ncy + hh], radius=22, fill=num_fill)
            # Clean center holes (outlined by num_out)
            d.rounded_rectangle([ncx - 22, ncy - 54, ncx + 22, ncy - 12], radius=8, fill=base_col, outline=num_out, width=4)
            d.rounded_rectangle([ncx - 26, ncy + 12, ncx + 26, ncy + 54], radius=9, fill=base_col, outline=num_out, width=4)
        else:
            # Bold athletic block "11" (perfectly symmetric!)
            for dx in (-34, 34):
                bx = ncx + dx
                # Border
                d.rounded_rectangle([bx - 19, ncy - 82, bx + 19, ncy + 82], radius=5, fill=num_out)
                d.rounded_rectangle([bx - 26, ncy + 62, bx + 26, ncy + 82], radius=4, fill=num_out)
                d.rounded_rectangle([bx - 24, ncy - 82, bx + 24, ncy - 62], radius=4, fill=num_out)
                # Fill
                d.rounded_rectangle([bx - 13, ncy - 76, bx + 13, ncy + 76], radius=3, fill=num_fill)
                d.rounded_rectangle([bx - 20, ncy + 67, bx + 20, ncy + 76], radius=2, fill=num_fill)
                d.rounded_rectangle([bx - 18, ncy - 76, bx + 18, ncy - 67], radius=2, fill=num_fill)

        # Small gold/white star team crest on upper chest (u=0.295, v=0.215)
        d.polygon(star_points(int(W * 0.295), int(W * 0.215), 16.0, 6.8), fill=stripe2, outline=stripe1)
        # Back-center symmetric athletic chevron & gold star straddling u=0.00 / u=0.76
        d.polygon([(0, int(W * 0.29)), (76, int(W * 0.24)), (76, int(W * 0.275)), (0, int(W * 0.325))], fill=stripe1)
        d.polygon([(torso_end, int(W * 0.29)), (torso_end - 76, int(W * 0.24)),
                   (torso_end - 76, int(W * 0.275)), (torso_end, int(W * 0.325))], fill=stripe1)
        # Sporty trim stripes on sleeves (u=0.79..1.0)
        for hy in (int(W * 0.42), int(W * 0.90)):
            d.rectangle([int(W * 0.785), hy, W, hy + 18], fill=stripe1)
            d.rectangle([int(W * 0.785), hy + 18, W, hy + 28], fill=stripe2)
        save_512(im, filename)

    _build_volleyball_jersey(
        "civ_volleyball_red.png",
        base_col=(204, 30, 36), stripe1=(248, 248, 252), stripe2=(244, 202, 58),
        num_fill=(250, 250, 252), num_out=(126, 16, 20), jersey_digit="8", seed=313,
    )
    _build_volleyball_jersey(
        "civ_volleyball_blue.png",
        base_col=(24, 52, 108), stripe1=(244, 202, 58), stripe2=(248, 250, 254),
        num_fill=(250, 252, 255), num_out=(232, 188, 48), jersey_digit="11", seed=314,
    )


# ==============================================================================
# PART 5: ALL 15 UPGRADED MILITARY / SERVICE / EXISTING UNIFORMS (512x512, 2x SS)
# ==============================================================================
def generate_upgraded_uniforms_v10() -> None:
    W = 1024
    cf = int(W * 0.38)
    torso_end = int(W * 0.765)

    # ------------------------------------------------------------------
    # 1. uniform_ceremonial_white.png (Navy K08 Ceremonial White)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (238, 241, 246), fabric_type="twill", weave_amp=2.2, fold_amp=4.2, seed=401)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(176, 184, 198), btn_col=(236, 196, 62), collar_col=(245, 247, 251),
        pocket_fill=(234, 237, 244), tie_col=(18, 38, 80),
        lapel_mode="tunic_lapel", buttons_start_v=0.45, show_pockets=True,
    )
    im = draw_epaulettes(im, W, (18, 34, 68), (236, 198, 66), (246, 210, 78), stars=2)
    d = ImageDraw.Draw(im)
    draw_ribbon_bar(d, W)
    draw_nametag(d, W)
    # Gleaming gold naval anchor belt buckle (u=0.38, v=0.905..0.972)
    d.rectangle([cf - 44, int(W * 0.905), cf + 44, int(W * 0.972)], fill=(228, 188, 58), outline=(144, 110, 26), width=4)
    d.rectangle([cf - 38, int(W * 0.912), cf + 38, int(W * 0.965)], outline=(248, 224, 118), width=2)
    d.line([(cf, int(W * 0.916)), (cf, int(W * 0.960))], fill=(116, 86, 18), width=6)
    d.line([(cf - 18, int(W * 0.930)), (cf + 18, int(W * 0.930))], fill=(116, 86, 18), width=4)
    d.arc([cf - 22, int(W * 0.934), cf + 22, int(W * 0.964)], start=15, end=165, fill=(116, 86, 18), width=4)
    save_512(im, "uniform_ceremonial_white.png")

    # ------------------------------------------------------------------
    # 2. uniform_navy_k82.png (Dark Navy K82 Working Uniform)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (36, 52, 82), fabric_type="twill", weave_amp=2.8, fold_amp=4.6, seed=402)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(20, 32, 54), btn_col=(32, 48, 76), collar_col=(32, 46, 74),
        pocket_fill=(33, 48, 76), lapel_mode="collar", open_v_col=(234, 240, 248),
        buttons_start_v=0.22, show_pockets=True,
    )
    d = ImageDraw.Draw(im)
    col_y_k = int(W * 0.064)
    v_end_k = int(W * 0.155)
    for sy in range(col_y_k + 16, v_end_k - 8, 16):
        frac_v = clampf((sy - col_y_k) / max(1.0, float(v_end_k - col_y_k)), 0.0, 1.0)
        hw_v = max(2, int(min(8.0 + frac_v * 8.0, (1.0 - frac_v) * 28.0)))
        d.line([(cf - hw_v, sy), (cf + hw_v, sy)], fill=(22, 56, 118), width=6)
    im = draw_epaulettes(im, W, (24, 38, 66), (76, 102, 142), (226, 192, 68), stars=1)
    d = ImageDraw.Draw(im)
    draw_nametag(d, W, bg_col=(24, 42, 74), border_col=(222, 190, 72), text_col=(244, 246, 250))
    # Embroidered gold anchor roundel badge above left pocket
    lx, ly = int(W * 0.295), int(W * 0.285)
    d.ellipse([lx - 20, ly - 20, lx + 20, ly + 20], fill=(20, 36, 66), outline=(232, 196, 66), width=4)
    d.line([(lx, ly - 12), (lx, ly + 12)], fill=(240, 204, 72), width=4)
    d.line([(lx - 10, ly - 4), (lx + 10, ly - 4)], fill=(240, 204, 72), width=4)
    d.arc([lx - 12, ly - 2, lx + 12, ly + 14], start=20, end=160, fill=(240, 204, 72), width=4)
    # Left upper sleeve Vietnamese Navy roundel patch (u=0.89, v=0.22)
    sx_p, sy_p = int(W * 0.89), int(W * 0.22)
    d.ellipse([sx_p - 30, sy_p - 30, sx_p + 30, sy_p + 30], fill=(18, 42, 84), outline=(238, 200, 62), width=5)
    d.polygon(star_points(sx_p, sy_p - 6, 14.0, 6.0), fill=(248, 212, 62))
    d.arc([sx_p - 18, sy_p + 2, sx_p + 18, sy_p + 22], start=15, end=165, fill=(238, 200, 62), width=4)
    save_512(im, "uniform_navy_k82.png")

    # ------------------------------------------------------------------
    # 3. uniform_sailor_stripe.png (Sailor Stripes + Square Collar w/ 3 White Stripes)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (240, 244, 250), fabric_type="pique", weave_amp=2.2, fold_amp=4.0, seed=403)
    d = ImageDraw.Draw(im)
    for y in range(0, W, 44):
        d.rectangle([0, y, W, y + 20], fill=(22, 56, 118))
    navy_col = (18, 40, 86)
    w_stripe = (246, 249, 254)
    d.rectangle([0, 0, torso_end, int(W * 0.112)], fill=navy_col)
    fl_pts = [(cf - 124, int(W * 0.085)), (cf - 68, int(W * 0.085)), (cf, int(W * 0.28)), (cf - 44, int(W * 0.28))]
    fr_pts = [(cf + 68, int(W * 0.085)), (cf + 124, int(W * 0.085)), (cf + 44, int(W * 0.28)), (cf, int(W * 0.28))]
    im = draw_shadow_poly(im, fl_pts, (-2, 6), 60, 3.6)
    im = draw_shadow_poly(im, fr_pts, (2, 6), 60, 3.6)
    d = ImageDraw.Draw(im)
    d.polygon(fl_pts, fill=navy_col)
    d.polygon(fr_pts, fill=navy_col)
    for k in range(3):
        off = 10 + k * 10
        d.line([(cf - 124 + off, int(W * 0.095)), (cf - 44 + off * 0.7, int(W * 0.272))], fill=w_stripe, width=4)
        d.line([(cf + 124 - off, int(W * 0.095)), (cf + 44 - off * 0.7, int(W * 0.272))], fill=w_stripe, width=4)
    # Back square sailor flap straddling u=0.00 & u=0.76
    bw = int(W * 0.115)
    by0, by1 = int(W * 0.085), int(W * 0.345)
    im = draw_shadow_rect(im, [0, by0, bw, by1], (4, 8), 66, 4.0)
    im = draw_shadow_rect(im, [torso_end - bw, by0, torso_end, by1], (-4, 8), 66, 4.0)
    d = ImageDraw.Draw(im)
    d.rectangle([0, by0, bw, by1], fill=navy_col)
    d.rectangle([torso_end - bw, by0, torso_end, by1], fill=navy_col)
    for k in range(3):
        ins = 12 + k * 12
        d.line([(0, by1 - ins), (bw - ins, by1 - ins), (bw - ins, by0 + 8)], fill=w_stripe, width=4)
        d.line([(torso_end, by1 - ins), (torso_end - bw + ins, by1 - ins), (torso_end - bw + ins, by0 + 8)], fill=w_stripe, width=4)
    save_512(im, "uniform_sailor_stripe.png")

    # ------------------------------------------------------------------
    # 4. uniform_marine_camo.png (Sharp Angular K20 Camo + Vietnam Flag Sleeve)
    # ------------------------------------------------------------------
    rng = np.random.default_rng(2025)
    im = make_woven_fabric(W, (74, 96, 62), fabric_type="twill", weave_amp=2.8, fold_amp=3.6, seed=404)
    d = ImageDraw.Draw(im)
    k20_layers = [
        ((52, 74, 44), 52, 68, 124),
        ((122, 120, 82), 48, 52, 104),
        ((38, 52, 36), 54, 36, 76),
        ((88, 108, 68), 44, 32, 68),
        ((142, 134, 94), 38, 22, 48),
    ]
    for col, count, r_min, r_max in k20_layers:
        for _ in range(count):
            cx_c = float(rng.integers(0, W))
            cy_c = float(rng.integers(0, W))
            n_v = int(rng.integers(5, 9))
            ang_base = float(rng.uniform(0.0, math.tau))
            pts = []
            for vi in range(n_v):
                a = ang_base + (vi / n_v) * math.tau + float(rng.uniform(-0.22, 0.22))
                rad = float(rng.uniform(r_min, r_max)) * (1.28 if vi % 2 == 0 else 0.72)
                pts.append((cx_c + math.cos(a) * rad, cy_c + math.sin(a) * rad * 0.78))
            d.polygon(pts, fill=col)
            for dx in (-W, 0, W):
                for dy in (-W, 0, W):
                    if dx == 0 and dy == 0:
                        continue
                    if (dx != 0 and (cx_c < r_max or cx_c > W - r_max)) or (dy != 0 and (cy_c < r_max or cy_c > W - r_max)):
                        d.polygon([(px + dx, py + dy) for px, py in pts], fill=col)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(30, 40, 26), btn_col=(44, 54, 38), collar_col=(60, 78, 48),
        pocket_fill=(68, 88, 56), lapel_mode="collar", buttons_start_v=0.22, show_pockets=True,
    )
    im = draw_epaulettes(im, W, (54, 72, 44), (34, 46, 30), (138, 132, 88), btn_col=(42, 52, 36), stars=0)
    d = ImageDraw.Draw(im)
    draw_nametag(d, W, bg_col=(44, 58, 38), border_col=(28, 38, 24), text_col=(192, 188, 148))
    draw_vietnam_flag_patch(d, W)
    save_512(im, "uniform_marine_camo.png")

    # ------------------------------------------------------------------
    # 5. uniform_air_force.png (PK-KQ Steel-Blue Uniform)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (74, 104, 136), fabric_type="twill", weave_amp=2.6, fold_amp=4.5, seed=405)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(44, 66, 92), btn_col=(234, 198, 66), collar_col=(68, 98, 130),
        pocket_fill=(68, 98, 130), lapel_mode="collar", open_v_col=(238, 244, 250),
        buttons_start_v=0.22, show_pockets=True,
    )
    im = draw_epaulettes(
        im, W,
        board_col=(46, 72, 104), border_col=(132, 198, 246), stripe_col=(240, 204, 68),
        piping_col=(138, 204, 250), stars=2,
    )
    d = ImageDraw.Draw(im)
    # Sharp red-gold Air Force collar insignia tabs
    for sign in (-1, 1):
        tx = cf + sign * 40
        ty = int(W * 0.088)
        d.rectangle([tx - 16, ty - 10, tx + 16, ty + 10], fill=(198, 30, 32), outline=(242, 202, 62), width=3)
        d.polygon(star_points(tx, ty, 6.0, 2.6), fill=(250, 218, 68))
    # Sculpted Gold Flight Wings insignia above left chest pocket
    wx, wy = int(W * 0.295), int(W * 0.280)
    for sgn in (-1, 1):
        wing = [(wx + sgn * 46, wy - 8), (wx + sgn * 10, wy - 2), (wx + sgn * 14, wy + 10), (wx + sgn * 38, wy + 4)]
        d.polygon(wing, fill=(242, 204, 66), outline=(146, 114, 28))
        d.line([(wx + sgn * 14, wy + 1), (wx + sgn * 40, wy - 3)], fill=(176, 138, 36), width=2)
    d.polygon(star_points(wx, wy, 13.5, 5.8), fill=(252, 222, 74), outline=(146, 114, 28))
    draw_nametag(d, W)
    # Air Defense - Air Force sleeve roundel (u=0.89, v=0.22)
    sx_a, sy_a = int(W * 0.89), int(W * 0.22)
    d.ellipse([sx_a - 30, sy_a - 30, sx_a + 30, sy_a + 30], fill=(40, 74, 116), outline=(138, 204, 250), width=5)
    d.ellipse([sx_a - 20, sy_a - 20, sx_a + 20, sy_a + 20], fill=(200, 32, 32))
    d.polygon(star_points(sx_a, sy_a, 15.0, 6.4), fill=(252, 220, 62))
    save_512(im, "uniform_air_force.png")

    # ------------------------------------------------------------------
    # 6. uniform_coast_guard.png (CSB 8002 Cobalt-Blue Uniform)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (44, 90, 154), fabric_type="twill", weave_amp=2.6, fold_amp=4.5, seed=406)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(24, 54, 102), btn_col=(236, 198, 62), collar_col=(38, 82, 144),
        pocket_fill=(40, 84, 146), lapel_mode="collar", open_v_col=(240, 244, 250),
        buttons_start_v=0.22, show_pockets=True,
    )
    im = draw_epaulettes(im, W, (18, 36, 74), (240, 202, 62), (246, 212, 76), stars=2)
    d = ImageDraw.Draw(im)
    draw_csb_shield(d, int(W * 0.295), int(W * 0.278), 22, 26)
    draw_nametag(d, W, bg_col=(18, 36, 74), border_col=(240, 202, 62), text_col=(250, 246, 226))
    draw_csb_shield(d, int(W * 0.89), int(W * 0.22), 30, 36)
    save_512(im, "uniform_coast_guard.png")

    # ------------------------------------------------------------------
    # 7. uniform_medical_blouse.png (White Lab Coat + Teal Scrub + Red Cross)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (242, 246, 250), fabric_type="poplin", weave_amp=2.0, fold_amp=4.0, seed=407)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(184, 196, 210), btn_col=(230, 236, 244), collar_col=(247, 250, 253),
        pocket_fill=(236, 241, 247), tie_col=None,
        lapel_mode="tunic_lapel", buttons_start_v=0.45, show_pockets=True,
    )
    d = ImageDraw.Draw(im)
    col_y = int(W * 0.064)
    v_bot = int(W * 0.37)
    v_w = int(W * 0.036)
    d.polygon([(cf - v_w, col_y), (cf + v_w, col_y), (cf, v_bot)], fill=(42, 140, 148))
    d.line([(cf - v_w + 8, col_y), (cf, int(W * 0.22)), (cf + v_w - 8, col_y)], fill=(26, 100, 108), width=6)
    l_lapel = [(cf - v_w, col_y), (cf - v_w - 26, int(W * 0.16)), (cf - v_w - 14, int(W * 0.21)),
               (cf - v_w - 28, int(W * 0.24)), (cf - 6, v_bot + 8), (cf - 2, v_bot)]
    r_lapel = [(cf + v_w, col_y), (cf + v_w + 26, int(W * 0.16)), (cf + v_w + 14, int(W * 0.21)),
               (cf + v_w + 28, int(W * 0.24)), (cf + 6, v_bot + 8), (cf + 2, v_bot)]
    im = draw_shadow_poly(im, l_lapel, (-3, 5), 48, 3.0)
    im = draw_shadow_poly(im, r_lapel, (3, 5), 48, 3.0)
    d = ImageDraw.Draw(im)
    d.polygon(l_lapel, fill=(247, 250, 253))
    d.line(l_lapel + [l_lapel[0]], fill=(184, 196, 210), width=3)
    d.polygon(r_lapel, fill=(247, 250, 253))
    d.line(r_lapel + [r_lapel[0]], fill=(184, 196, 210), width=3)
    # Crisp Red Cross emblem on left chest pocket
    rx_c, ry_c = int(W * 0.295), int(W * 0.392)
    d.rectangle([rx_c - 8, ry_c - 24, rx_c + 8, ry_c + 24], fill=(216, 30, 32))
    d.rectangle([rx_c - 24, ry_c - 8, rx_c + 24, ry_c + 8], fill=(216, 30, 32))
    draw_nametag(d, W, bg_col=(40, 134, 146), border_col=(188, 206, 218), text_col=(248, 252, 254))
    save_512(im, "uniform_medical_blouse.png")

    # ------------------------------------------------------------------
    # 8. uniform_school_student.png (White Shirt + Red Pioneer Scarf + School Crest)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (244, 246, 250), fabric_type="poplin", weave_amp=2.2, fold_amp=4.0, seed=408)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(190, 196, 210), btn_col=(228, 232, 240), collar_col=(248, 250, 253),
        pocket_fill=(238, 241, 248), lapel_mode="collar", buttons_start_v=0.45, show_pockets=True,
    )
    scarf_hi = (226, 30, 32)
    scarf_mid = (204, 22, 26)
    scarf_dk = (150, 14, 18)
    d = ImageDraw.Draw(im)
    d.rectangle([0, int(W * 0.062), torso_end, int(W * 0.114)], fill=scarf_mid)
    d.line([(0, int(W * 0.088)), (torso_end, int(W * 0.088))], fill=scarf_dk, width=4)
    front_v = [(cf - 76, int(W * 0.095)), (cf + 76, int(W * 0.095)), (cf + 24, int(W * 0.22)), (cf - 24, int(W * 0.22))]
    tail_l = [(cf - 20, int(W * 0.21)), (cf - 2, int(W * 0.21)), (cf - 36, int(W * 0.43)), (cf - 62, int(W * 0.40))]
    tail_r = [(cf + 2, int(W * 0.21)), (cf + 22, int(W * 0.21)), (cf + 60, int(W * 0.41)), (cf + 34, int(W * 0.44))]
    im = draw_shadow_poly(im, front_v, (0, 6), 60, 3.6)
    im = draw_shadow_poly(im, tail_l, (-2, 6), 62, 3.6)
    im = draw_shadow_poly(im, tail_r, (4, 6), 62, 3.6)
    d = ImageDraw.Draw(im)
    d.polygon(front_v, fill=scarf_hi)
    d.line(front_v + [front_v[0]], fill=scarf_dk, width=3)
    d.polygon(tail_l, fill=scarf_hi)
    d.line(tail_l + [tail_l[0]], fill=scarf_dk, width=3)
    d.polygon(tail_r, fill=scarf_mid)
    d.line(tail_r + [tail_r[0]], fill=scarf_dk, width=3)
    d.line([(cf - 14, int(W * 0.23)), (cf - 46, int(W * 0.40))], fill=(244, 72, 68), width=4)
    d.line([(cf + 12, int(W * 0.23)), (cf + 44, int(W * 0.41))], fill=scarf_dk, width=4)
    knot_pts = [(cf - 22, int(W * 0.185)), (cf + 22, int(W * 0.185)), (cf + 16, int(W * 0.236)), (cf - 16, int(W * 0.236))]
    d.polygon(knot_pts, fill=(192, 18, 22))
    d.line(knot_pts + [knot_pts[0]], fill=scarf_dk, width=3)
    d.line([(cf - 18, int(W * 0.205)), (cf + 14, int(W * 0.222))], fill=scarf_dk, width=4)
    # Back triangle straddling u=0.00 / u=0.76
    bt_w = int(W * 0.105)
    bt_l = [(0, int(W * 0.095)), (bt_w, int(W * 0.095)), (0, int(W * 0.34))]
    bt_r = [(torso_end - bt_w, int(W * 0.095)), (torso_end, int(W * 0.095)), (torso_end, int(W * 0.34))]
    im = draw_shadow_poly(im, bt_l, (2, 8), 54, 4.0)
    im = draw_shadow_poly(im, bt_r, (-2, 8), 54, 4.0)
    d = ImageDraw.Draw(im)
    d.polygon(bt_l, fill=scarf_hi)
    d.polygon(bt_r, fill=scarf_hi)
    d.line([(bt_w, int(W * 0.095)), (0, int(W * 0.34))], fill=scarf_dk, width=4)
    d.line([(torso_end - bt_w, int(W * 0.095)), (torso_end, int(W * 0.34))], fill=scarf_dk, width=4)
    # Truong Sa School Emblem on Upper Outer Left Sleeve (u=0.89, v=0.22)
    sx_s, sy_s = int(W * 0.89), int(W * 0.22)
    d.ellipse([sx_s - 30, sy_s - 30, sx_s + 30, sy_s + 30], fill=(30, 92, 176), outline=(242, 202, 56), width=5)
    d.polygon([(sx_s - 18, sy_s + 12), (sx_s, sy_s + 6), (sx_s + 18, sy_s + 12),
               (sx_s + 18, sy_s - 2), (sx_s, sy_s - 6), (sx_s - 18, sy_s - 2)], fill=(246, 250, 254))
    d.polygon(star_points(sx_s, sy_s - 14, 10.0, 4.4), fill=(250, 216, 56))
    save_512(im, "uniform_school_student.png")

    # ------------------------------------------------------------------
    # 9. uniform_khaki.png (QDNDVN Olive-Khaki Officer Uniform)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (170, 152, 110), fabric_type="twill", weave_amp=2.8, fold_amp=4.6, seed=409)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(110, 94, 64), btn_col=(92, 78, 52), collar_col=(158, 140, 100),
        pocket_fill=(162, 144, 102), lapel_mode="collar", buttons_start_v=0.22, show_pockets=True,
    )
    im = draw_epaulettes(im, W, (124, 108, 72), (232, 194, 58), (242, 206, 68), stars=2)
    d = ImageDraw.Draw(im)
    for sign in (-1, 1):
        tx = cf + sign * 40
        ty = int(W * 0.088)
        d.rectangle([tx - 16, ty - 10, tx + 16, ty + 10], fill=(200, 32, 32), outline=(238, 200, 58), width=3)
        d.polygon(star_points(tx, ty, 5.5, 2.4), fill=(248, 216, 66))
    draw_ribbon_bar(d, W)
    draw_nametag(d, W)
    save_512(im, "uniform_khaki.png")

    # ------------------------------------------------------------------
    # 10. uniform_casual_polo.png (UPGRADED 256 -> 512x512 Neutral Pique Polo)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (234, 236, 238), fabric_type="pique", weave_amp=3.0, fold_amp=4.6, seed=410)
    col_y = int(W * 0.068)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, torso_end, col_y], fill=(242, 244, 247))
    d.line([(0, col_y), (torso_end, col_y)], fill=(180, 184, 192), width=4)
    # Crisp 3-button knitted polo placket
    d.rectangle([cf - 18, col_y, cf + 18, int(W * 0.33)], fill=(240, 242, 246), outline=(182, 186, 196), width=3)
    draw_stitched_line(d, (cf - 13, col_y + 8), (cf - 13, int(W * 0.32)), (192, 196, 204), dash=8, gap=5, width=2)
    draw_stitched_line(d, (cf + 13, col_y + 8), (cf + 13, int(W * 0.32)), (192, 196, 204), dash=8, gap=5, width=2)
    for by_f in (0.14, 0.215, 0.29):
        draw_3d_button(d, cf, int(W * by_f), 7.2, (226, 228, 234), (166, 170, 178))
    # Folded knit polo collar tips with soft shadow
    l_pc = [(cf - 76, col_y), (cf - 8, col_y), (cf - 18, int(W * 0.142)), (cf - 68, int(W * 0.120))]
    r_pc = [(cf + 8, col_y), (cf + 76, col_y), (cf + 68, int(W * 0.120)), (cf + 18, int(W * 0.142))]
    im = draw_shadow_poly(im, l_pc, (-2, 5), 48, 3.0)
    im = draw_shadow_poly(im, r_pc, (2, 5), 48, 3.0)
    d = ImageDraw.Draw(im)
    d.polygon(l_pc, fill=(244, 246, 249))
    d.line(l_pc + [l_pc[0]], fill=(180, 184, 192), width=3)
    d.polygon(r_pc, fill=(244, 246, 249))
    d.line(r_pc + [r_pc[0]], fill=(180, 184, 192), width=3)
    # Neat left chest pocket
    px_c, py_c = int(W * 0.295), int(W * 0.380)
    im = draw_shadow_rect(im, [px_c - 38, py_c - 44, px_c + 38, py_c + 44], (2, 4), 44, 3.0)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([px_c - 38, py_c - 44, px_c + 38, py_c + 44], radius=8, fill=(228, 230, 235), outline=(180, 184, 192), width=3)
    d.line([(px_c - 36, py_c - 28), (px_c + 36, py_c - 28)], fill=(180, 184, 192), width=3)
    # Ribbed polo sleeve cuff bands
    for hy in (int(W * 0.425), int(W * 0.905)):
        d.rectangle([int(W * 0.785), hy, W, hy + 28], fill=(220, 222, 228), outline=(182, 186, 194), width=2)
    save_512(im, "uniform_casual_polo.png")

    # ------------------------------------------------------------------
    # 11. uniform_ao_dai.png (Neutral Tintable Pearl-White Silk Ao Dai)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (238, 238, 240), fabric_type="silk", weave_amp=2.0, fold_amp=5.2, seed=411)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / float(W)
    arr = np.array(im, dtype=np.float32)
    for u_d in (0.30, 0.46, 0.075, 0.685):
        g_dart = np.exp(-(((xx - u_d) / 0.013) ** 2 + ((yy - 0.66) / 0.125) ** 2))
        arr -= g_dart[:, :, None] * 14.0
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    im = draw_hoa_sen(im, W * 0.305, W * 0.450, scale=0.92, angle_deg=-6, palette="pearl")
    d = ImageDraw.Draw(im)
    col_y = int(W * 0.066)
    d.rectangle([0, 0, torso_end, col_y], fill=(247, 247, 249))
    d.line([(0, col_y), (torso_end, col_y)], fill=(192, 192, 200), width=4)
    d.line([(cf, col_y), (int(W * 0.515), int(W * 0.235)), (int(W * 0.562), int(W * 0.95))], fill=(198, 198, 206), width=3)
    for bi in range(4):
        t_b = (bi + 0.6) / 4.4
        bx = cf + t_b * (W * 0.515 - cf)
        by = col_y + t_b * (W * 0.235 - col_y)
        draw_3d_button(d, bx, by, 5.5, (252, 248, 238), (180, 174, 166), (255, 255, 255))
    save_512(im, "uniform_ao_dai.png")

    # ------------------------------------------------------------------
    # 12. uniform_civilian_shirt.png (Neutral Crisp Button-Up Shirt, Tintable)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (232, 234, 236), fabric_type="twill", weave_amp=2.6, fold_amp=4.4, seed=412)
    im = draw_base_shirt_structure(
        im, W,
        seam_col=(178, 182, 190), btn_col=(214, 216, 222), collar_col=(240, 242, 246),
        pocket_fill=(226, 228, 232), lapel_mode="collar", buttons_start_v=0.20, show_pockets=True,
    )
    save_512(im, "uniform_civilian_shirt.png")

    # ------------------------------------------------------------------
    # 13. uniform_monk_robe.png (Buddhist Monk Robe "Ao Trang Nau Vang")
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (138, 96, 56), fabric_type="linen", weave_amp=3.8, fold_amp=6.2, seed=413)
    d = ImageDraw.Draw(im)
    d.polygon([(cf - 44, int(W * 0.062)), (cf + 44, int(W * 0.062)), (cf, int(W * 0.19))], fill=(216, 194, 154))
    lapel_r = [(cf + 68, int(W * 0.062)), (cf + 92, int(W * 0.062)), (cf - 8, int(W * 0.28)), (cf - 28, int(W * 0.25))]
    lapel_l = [(cf - 92, int(W * 0.062)), (cf - 64, int(W * 0.062)), (cf + 68, int(W * 0.44)), (cf + 44, int(W * 0.47))]
    im = draw_shadow_poly(im, lapel_r, (0, 6), 58, 3.6)
    im = draw_shadow_poly(im, lapel_l, (2, 6), 68, 3.6)
    d = ImageDraw.Draw(im)
    d.polygon(lapel_r, fill=(96, 64, 34))
    d.polygon(lapel_l, fill=(90, 58, 30))
    draw_stitched_line(d, (cf - 76, int(W * 0.072)), (cf + 54, int(W * 0.445)), (128, 88, 48), dash=10, gap=6, width=2)
    d.line([(cf + 56, int(W * 0.45)), (cf + 56, int(W * 0.96))], fill=(92, 60, 32), width=8)
    save_512(im, "uniform_monk_robe.png")

    # ------------------------------------------------------------------
    # 14. uniform_oil_engineer_orange.png (UPGRADED 256 -> 512x512 Hi-Vis Coverall)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (226, 94, 24), fabric_type="twill", weave_amp=2.6, fold_amp=4.2, seed=414)
    d = ImageDraw.Draw(im)
    dark_navy = (28, 36, 48)
    lime = (206, 240, 56)
    silver = (224, 236, 242)

    def _draw_refl_h(y0: int, y1: int, x0: int, x1: int, border_c, core_c) -> None:
        d.rectangle([x0, y0, x1, y1], fill=border_c)
        d.rectangle([x0, y0 + 6, x1, y1 - 6], fill=core_c)
        for sx in range(x0, x1, 28):
            d.line([(sx, y1 - 6), (sx + 14, y0 + 6)], fill=(246, 250, 254), width=3)
        d.line([(x0, y1), (x1, y1)], fill=(24, 30, 38), width=3)

    def _draw_refl_v(x0: int, x1: int, y0: int, y1: int, border_c, core_c) -> None:
        d.rectangle([x0, y0, x1, y1], fill=border_c)
        d.rectangle([x0 + 5, y0, x1 - 5, y1], fill=core_c)
        for sy in range(y0, y1, 28):
            d.line([(x0 + 5, sy), (x1 - 5, sy + 14)], fill=(246, 250, 254), width=3)

    # Dark navy upper shoulder yoke & collar
    d.rectangle([0, 0, torso_end, int(W * 0.120)], fill=dark_navy)
    d.line([(0, int(W * 0.044)), (torso_end, int(W * 0.044))], fill=(212, 92, 28), width=4)
    # Shoulder reflective tabs
    for u_s in (0.19, 0.57):
        sx = int(W * u_s)
        _draw_refl_h(int(W * 0.075), int(W * 0.108), sx - 36, sx + 36, lime, silver)
    # Vertical torso reflective bands + waist & lower reflective bands
    for vx_u in (0.085, 0.232, 0.526, 0.674):
        vx = int(W * vx_u)
        _draw_refl_v(vx - 14, vx + 14, int(W * 0.120), int(W * 0.432), lime, silver)
    _draw_refl_h(int(W * 0.430), int(W * 0.474), 0, torso_end, lime, silver)
    _draw_refl_h(int(W * 0.732), int(W * 0.782), 0, W, lime, silver)
    # Sleeve upper reflective band
    _draw_refl_h(int(W * 0.275), int(W * 0.326), int(W * 0.782), W, lime, silver)
    # Heavy front zipper & collar tabs
    d.polygon([(cf - 66, int(W * 0.062)), (cf + 66, int(W * 0.062)), (cf + 58, int(W * 0.126)),
               (cf, int(W * 0.145)), (cf - 58, int(W * 0.126))], fill=(34, 44, 58), outline=(18, 24, 34))
    d.rectangle([cf - 22, int(W * 0.126), cf + 22, int(W * 0.960)], fill=dark_navy, outline=(18, 24, 34), width=3)
    for zy in range(int(W * 0.140), int(W * 0.955), 14):
        d.rectangle([cf - 6, zy, cf + 6, zy + 5], fill=(224, 232, 240))
    d.rectangle([cf - 8, int(W * 0.144), cf + 8, int(W * 0.174)], fill=(238, 242, 248))
    # Chest pockets with dark navy flaps & lime corner bartacks
    for px_u in (0.295, 0.465):
        im = draw_pocket(im, int(W * px_u), int(W * 0.355), int(W * 0.084), int(W * 0.098),
                         (132, 52, 12), (218, 88, 20), (236, 240, 246), flap_col=dark_navy)
    d = ImageDraw.Draw(im)
    # PetroVietnam emblem on left chest & outer left sleeve + navy-gold nametag
    draw_petro_emblem(d, int(W * 0.295), int(W * 0.258), 30)
    draw_petro_emblem(d, int(W * 0.890), int(W * 0.188), 38)
    draw_nametag(d, W, bg_col=(28, 44, 76), border_col=(244, 204, 58), text_col=(244, 248, 252))
    # Bottom dark hem trim
    d.rectangle([0, int(W * 0.955), W, W], fill=dark_navy)
    save_512(im, "uniform_oil_engineer_orange.png")

    # ------------------------------------------------------------------
    # 15. uniform_oil_ops_navy.png (UPGRADED 256 -> 512x512 Offshore Ops Coverall)
    # ------------------------------------------------------------------
    im = make_woven_fabric(W, (26, 44, 72), fabric_type="twill", weave_amp=2.6, fold_amp=4.2, seed=415)
    d = ImageDraw.Draw(im)
    ops_dk = (18, 30, 50)
    hi_orange = (238, 124, 28)
    hi_cyan = (154, 234, 248)

    d.rectangle([0, 0, torso_end, int(W * 0.118)], fill=ops_dk)
    d.line([(0, int(W * 0.056)), (torso_end, int(W * 0.056))], fill=hi_cyan, width=6)
    for u_s in (0.19, 0.57):
        sx = int(W * u_s)
        _draw_refl_h(int(W * 0.075), int(W * 0.106), sx - 34, sx + 34, hi_orange, hi_cyan)
    for vx_u in (0.085, 0.232, 0.526, 0.674):
        vx = int(W * vx_u)
        _draw_refl_v(vx - 14, vx + 14, int(W * 0.118), int(W * 0.430), hi_orange, hi_cyan)
    _draw_refl_h(int(W * 0.428), int(W * 0.470), 0, torso_end, hi_orange, hi_cyan)
    _draw_refl_h(int(W * 0.732), int(W * 0.780), 0, W, hi_orange, hi_cyan)
    _draw_refl_h(int(W * 0.275), int(W * 0.324), int(W * 0.782), W, hi_orange, hi_cyan)
    # Center placket & metallic snap studs
    d.rectangle([cf - 18, int(W * 0.118), cf + 18, int(W * 0.960)], fill=ops_dk, outline=(12, 20, 36), width=3)
    for by_f in (0.23, 0.36, 0.54, 0.68, 0.85):
        draw_3d_button(d, cf, int(W * by_f), 6.5, (238, 244, 250), (32, 48, 72))
    # Chest pockets
    for px_u in (0.295, 0.465):
        im = draw_pocket(im, int(W * px_u), int(W * 0.355), int(W * 0.084), int(W * 0.098),
                         (14, 24, 42), (32, 52, 84), (236, 242, 248), flap_col=ops_dk)
    d = ImageDraw.Draw(im)
    draw_petro_emblem(d, int(W * 0.295), int(W * 0.258), 30)
    # Orange-lanyard Offshore Ops Photo ID badge on right chest (u=0.465, v=0.25)
    bx, by = int(W * 0.462), int(W * 0.248)
    d.line([(cf - 24, int(W * 0.065)), (cf - 4, int(W * 0.135)), (bx, by - 44)], fill=hi_orange, width=8)
    d.line([(cf + 44, int(W * 0.065)), (bx + 6, by - 44)], fill=hi_orange, width=8)
    d.rounded_rectangle([bx - 32, by - 38, bx + 32, by + 40], radius=5, fill=(244, 248, 252), outline=hi_cyan, width=3)
    d.rectangle([bx - 29, by - 35, bx + 29, by - 22], fill=(22, 68, 138))
    d.rectangle([bx - 29, by - 22, bx + 29, by - 14], fill=hi_orange)
    d.rectangle([bx - 24, by - 8, bx - 4, by + 18], fill=(34, 62, 108))
    d.ellipse([bx - 19, by - 3, bx - 9, by + 7], fill=(226, 186, 152))
    d.line([(bx + 2, by - 2), (bx + 24, by - 2)], fill=(44, 58, 78), width=4)
    d.line([(bx + 2, by + 8), (bx + 22, by + 8)], fill=(198, 52, 48), width=3)
    d.line([(bx + 2, by + 17), (bx + 24, by + 17)], fill=(96, 112, 132), width=3)
    # Diamond sleeve patch on upper outer left sleeve (u=0.89, v=0.188)
    dx_s, dy_s = int(W * 0.890), int(W * 0.188)
    d.polygon([(dx_s, dy_s - 40), (dx_s + 38, dy_s), (dx_s, dy_s + 40), (dx_s - 38, dy_s)],
              fill=(22, 66, 134), outline=hi_cyan)
    d.line([(dx_s, dy_s - 40), (dx_s + 38, dy_s), (dx_s, dy_s + 40), (dx_s - 38, dy_s), (dx_s, dy_s - 40)],
           fill=hi_cyan, width=5)
    d.polygon([(dx_s, dy_s - 24), (dx_s + 16, dy_s + 2), (dx_s, dy_s + 22), (dx_s - 16, dy_s + 2)], fill=hi_orange)
    d.polygon(star_points(dx_s, dy_s + 2, 10.0, 4.2), fill=(252, 224, 66))
    d.rectangle([0, int(W * 0.955), W, W], fill=ops_dk)
    save_512(im, "uniform_oil_ops_navy.png")


# ==============================================================================
# PART 6: WRITE UV CONTRACT JSON + AUTOMATED SELF-VALIDATION
# ==============================================================================
def write_and_validate_contract() -> Dict[str, object]:
    contract = dict(FACE_UV_CONTRACT)
    faces_meta = {}
    for fname, rgb, style, _seed in FACE_SPECS:
        faces_meta[fname] = {
            "skin_rgb": list(rgb),
            "skin_color_norm": [round(rgb[0] / 255.0, 3), round(rgb[1] / 255.0, 3), round(rgb[2] / 255.0, 3)],
            "style": style,
        }
    contract["faces"] = faces_meta

    with open(CONTRACT_PATH, "w", encoding="utf-8") as f:
        json.dump(contract, f, indent=2, ensure_ascii=False)

    # Strict validation over all 13 face PNGs
    u0, v0, u1, v1 = contract["pure_skin_rect"]
    el = contract["eye_left_rect"]
    er = contract["eye_right_rect"]
    bv = contract["brow_band_v"]
    mr = contract["mouth_rect"]

    report = {"faces_checked": 0, "errors": []}
    for fname, expected_rgb, style, _ in FACE_SPECS:
        fpath = TEX_DIR / fname
        im = Image.open(fpath)
        if im.size != (512, 512) or im.mode != "RGB":
            report["errors"].append(f"{fname}: bad size/mode {im.size}/{im.mode}")
            continue
        arr = np.array(im, dtype=np.float32)

        # 1. Pure skin corner check [0.00..0.06]
        cx0, cy0, cx1, cy1 = int(u0 * 512), int(v0 * 512), int(math.ceil(u1 * 512)), int(math.ceil(v1 * 512))
        corner = arr[cy0:cy1, cx0:cx1, :]
        std_max = float(corner.std(axis=(0, 1)).max())
        mean_rgb = [round(float(x), 2) for x in corner.mean(axis=(0, 1))]
        if std_max > 0.01:
            report["errors"].append(f"{fname}: pure skin corner std={std_max:.4f} > 0")
        if max(abs(mean_rgb[i] - expected_rgb[i]) for i in range(3)) > 0.5:
            report["errors"].append(f"{fname}: corner RGB {mean_rgb} != expected {expected_rgb}")

        # 2. Verify high-contrast dark features (iris/lash, brow, mouth) sit squarely inside contract rects!
        skin_v = np.array(expected_rgb, dtype=np.float32)[None, None, :]
        diff = np.linalg.norm(arr - skin_v, axis=-1)

        def _box_peak_uv(rect):
            x0, y0, x1, y1 = int(rect[0] * 512), int(rect[1] * 512), int(rect[2] * 512), int(rect[3] * 512)
            sub = diff[y0:y1, x0:x1]
            # Weighted centroid of strongest pixels (top 15% contrast)
            thr = max(35.0, float(np.percentile(sub, 88)))
            ys, xs = np.where(sub >= thr)
            if len(xs) < 10:
                return None, float(sub.max())
            return ((x0 + float(xs.mean())) / 512.0, (y0 + float(ys.mean())) / 512.0), float(sub.max())

        el_c, el_mx = _box_peak_uv(el)
        er_c, er_mx = _box_peak_uv(er)
        bl_c, bl_mx = _box_peak_uv(contract["brow_left_rect"])
        br_c, br_mx = _box_peak_uv(contract["brow_right_rect"])
        mo_c, mo_mx = _box_peak_uv(mr)

        if el_c is None or abs(el_c[0] - 0.365) > 0.015 or abs(el_c[1] - 0.435) > 0.015:
            report["errors"].append(f"{fname}: eye_left centroid {el_c} drifted from (0.365, 0.435) (max_diff={el_mx:.1f})")
        if er_c is None or abs(er_c[0] - 0.635) > 0.015 or abs(er_c[1] - 0.435) > 0.015:
            report["errors"].append(f"{fname}: eye_right centroid {er_c} drifted from (0.635, 0.435) (max_diff={er_mx:.1f})")
        if bl_c is None or not (bv[0] <= bl_c[1] <= bv[1]):
            report["errors"].append(f"{fname}: brow_left centroid {bl_c} outside brow_band_v {bv}")
        if br_c is None or not (bv[0] <= br_c[1] <= bv[1]):
            report["errors"].append(f"{fname}: brow_right centroid {br_c} outside brow_band_v {bv}")
        if mo_c is None or abs(mo_c[0] - 0.500) > 0.015 or abs(mo_c[1] - 0.653) > 0.016:
            report["errors"].append(f"{fname}: mouth centroid {mo_c} drifted from (0.500, 0.653) (max_diff={mo_mx:.1f})")

        report["faces_checked"] += 1

    return report


# ==============================================================================
# PART 7: LABELED STUDIO CONTACT SHEET (docs/v10_previews/texture_contact_sheet.png)
# ==============================================================================
def _load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    candidates = (
        ["C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"]
        if bold else
        ["C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"]
    )
    for p in candidates:
        if Path(p).exists():
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()


def build_contact_sheet() -> None:
    sections = [
        (
            "1. 13 VIETNAMESE FACES (512x512 | Uniform V10 UV Contract + Pristine [0..0.06] Skin Corner)",
            [f for f, _, _, _ in FACE_SPECS],
            7,
        ),
        (
            "2. WIFE PHUONG ANH EXCLUSIVE WARDROBE (4 Outfits + Sage Floral Apron, 512x512)",
            [
                "outfit_pa_ao_dai.png",
                "outfit_pa_island_midi.png",
                "outfit_pa_home_chef.png",
                "prop_pa_apron_tex.png",
                "outfit_pa_evening_silk.png",
            ],
            7,
        ),
        (
            "3. 14 COASTAL VIETNAMESE CIVILIAN & VOLLEYBALL STYLES (512x512)",
            [
                "civ_ao_ba_ba_pastel.png",
                "civ_floral_midi.png",
                "civ_collar_blouse.png",
                "civ_home_linen.png",
                "civ_plaid_shirt.png",
                "civ_coastal_stripe.png",
                "civ_fisherman_sunshirt.png",
                "civ_elder_linen_male.png",
                "civ_elder_baba_female.png",
                "civ_artist_aodai_red.png",
                "civ_press_vest.png",
                "civ_vendor_pattern.png",
                "civ_volleyball_red.png",
                "civ_volleyball_blue.png",
            ],
            7,
        ),
        (
            "4. UPGRADED QDNDVN UNIFORMS & PBR CLOTH MAPS (512x512 | fabric_cloth_rough 256x256)",
            [
                "uniform_ceremonial_white.png",
                "uniform_khaki.png",
                "uniform_marine_camo.png",
                "uniform_navy_k82.png",
                "uniform_air_force.png",
                "uniform_coast_guard.png",
                "uniform_medical_blouse.png",
                "uniform_school_student.png",
                "uniform_sailor_stripe.png",
                "uniform_ao_dai.png",
                "uniform_casual_polo.png",
                "uniform_civilian_shirt.png",
                "uniform_monk_robe.png",
                "uniform_oil_engineer_orange.png",
                "uniform_oil_ops_navy.png",
                "trousers_fabric.png",
                "fabric_cloth_normal.png",
                "fabric_cloth_rough.png",
            ],
            7,
        ),
    ]

    tile = 216
    pad_x = 18
    pad_y = 34
    margin = 36
    hdr_h = 42
    top_banner = 74
    cols = 7

    total_w = margin * 2 + cols * tile + (cols - 1) * pad_x
    total_h = top_banner + margin
    for _title, items, c in sections:
        rows = math.ceil(len(items) / c)
        total_h += hdr_h + rows * (tile + pad_y) + 22

    canvas = Image.new("RGB", (total_w, total_h), (20, 24, 32))
    d = ImageDraw.Draw(canvas)

    f_banner = _load_font(28, bold=True)
    f_sub = _load_font(15, bold=False)
    f_hdr = _load_font(19, bold=True)
    f_lbl = _load_font(13, bold=False)

    # Top studio title bar
    d.rectangle([0, 0, total_w, top_banner], fill=(28, 35, 48))
    d.line([(0, top_banner - 2), (total_w, top_banner - 2)], fill=(216, 178, 86), width=3)
    d.text((margin, 14), "TRUONG SA: CHI HUY TRUONG v10.0 -- CHARACTER PBR TEXTURE CONTACT SHEET (50 ASSETS)",
           fill=(246, 248, 252), font=f_banner)
    d.text((margin, 48), "W1-TEX Studio Preview | 13 Faces (512x512) | 4 Phuong Anh Outfits + Apron | 14 Civilian/Volleyball | 15 Upgraded Uniforms + 3 Cloth PBR Maps",
           fill=(176, 192, 214), font=f_sub)

    cur_y = top_banner + 20
    for title, items, c in sections:
        # Section header bar
        d.rectangle([margin, cur_y, total_w - margin, cur_y + 32], fill=(34, 43, 58))
        d.rectangle([margin, cur_y, margin + 6, cur_y + 32], fill=(230, 188, 78))
        d.text((margin + 16, cur_y + 5), title, fill=(242, 246, 252), font=f_hdr)
        cur_y += hdr_h

        for idx, fname in enumerate(items):
            row = idx // c
            col = idx % c
            tx = margin + col * (tile + pad_x)
            ty = cur_y + row * (tile + pad_y)

            fpath = TEX_DIR / fname
            im_t = Image.open(fpath).convert("RGB")
            orig_sz = f"{im_t.size[0]}x{im_t.size[1]}"
            thumb = im_t.resize((tile, tile), Image.Resampling.LANCZOS)

            # Highlight Phuong Anh exclusive assets with subtle rose-gold border
            is_highlight = ("phuong_anh" in fname or "_pa_" in fname)
            border_c = (238, 178, 192) if is_highlight else (74, 88, 112)
            d.rectangle([tx - 2, ty - 2, tx + tile + 1, ty + tile + 1], outline=border_c, width=2)
            canvas.paste(thumb, (tx, ty))

            # Clean readable label underneath
            short_lbl = fname.replace(".png", "")
            d.text((tx + 2, ty + tile + 5), f"{short_lbl} ({orig_sz})",
                   fill=(248, 224, 232) if is_highlight else (216, 226, 238), font=f_lbl)

        rows = math.ceil(len(items) / c)
        cur_y += rows * (tile + pad_y) + 22

    canvas.save(CONTACT_SHEET_PATH, optimize=True)


# ==============================================================================
# MAIN ENTRYPOINT
# ==============================================================================
def main() -> None:
    print("[W1-TEX] Generating 13 Vietnamese 512x512 face textures (2x supersampled)...")
    for fname, rgb, style, seed in FACE_SPECS:
        generate_face_texture_v10(fname, rgb, style, seed)

    print("[W1-TEX] Generating PBR cloth normal (512x512), roughness (256x256) & trousers (512x512)...")
    generate_cloth_pbr_maps_v10()

    print("[W1-TEX] Generating 4 exclusive Phuong Anh outfits + sage floral apron (512x512)...")
    generate_phuong_anh_outfits()

    print("[W1-TEX] Generating 14 coastal Vietnamese civilian & volleyball textures (512x512)...")
    generate_civilian_outfits_v10()

    print("[W1-TEX] Upgrading all 15 existing military/service uniforms to crisp 512x512...")
    generate_upgraded_uniforms_v10()

    print("[W1-TEX] Writing v10_face_uv_contract.json & running strict pixel validation...")
    report = write_and_validate_contract()
    print(f"[W1-TEX] Validation: faces_checked={report['faces_checked']}, errors={len(report['errors'])}")
    for err in report["errors"]:
        print(f"  [ERROR] {err}")

    print("[W1-TEX] Building labeled contact sheet at docs/v10_previews/texture_contact_sheet.png...")
    build_contact_sheet()

    # Final resolution & count summary
    all_pngs = sorted(TEX_DIR.glob("*.png"))
    bad_res = []
    for p in all_pngs:
        sz = Image.open(p).size
        exp = (256, 256) if p.name == "fabric_cloth_rough.png" else (512, 512)
        if sz != exp:
            bad_res.append((p.name, sz, exp))
    print(f"[W1-TEX] Total PNGs in {TEX_DIR}: {len(all_pngs)} | Bad resolutions: {len(bad_res)}")
    if bad_res:
        for b in bad_res:
            print(f"  [BAD RES] {b}")
    if report["errors"] or bad_res:
        raise SystemExit(1)
    print("[W1-TEX] ALL V10.0 CHARACTER TEXTURES GENERATED & VALIDATED SUCCESSFULLY!")


if __name__ == "__main__":
    main()
