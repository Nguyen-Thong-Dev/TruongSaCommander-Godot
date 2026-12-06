#!/usr/bin/env python3
"""
V2.0 Phase 2 — High-Quality Seamless PBR Texture & Vietnamese Signage Generator
Generates 18 seamless 512x512 PBR material sets (Albedo + Sobel Normal + Roughness),
ocean normal/foam/V-wake textures, exact 2:3 Vietnam National Flag, National Emblem,
and high-resolution Vietnamese architectural plaques into assets/textures/.

All tiled textures are strictly periodic (toroidal wrapping = zero visible seams).
Normal maps follow Godot 4 OpenGL tangent-space convention (+X right, +Y up in image).
"""

import argparse
import math
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT_DIR = r"C:\TruongSaCommander_Godot4\assets\textures"
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"
FONT_SERIF_BOLD = r"C:\Windows\Fonts\timesbd.ttf"
FONT_SANS = r"C:\Windows\Fonts\segoeuib.ttf"


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


# ==============================================================================
# PERIODIC (SEAMLESS) VECTORIZED NOISE & NORMAL MAP TOOLKIT
# ==============================================================================

def periodic_value_noise(size: int, freq_x: int, freq_y: int, seed: int) -> np.ndarray:
    """Strictly tileable smooth quintic-interpolated value noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    grid = rng.random((freq_y, freq_x), dtype=np.float32)

    y = np.linspace(0.0, freq_y, size, endpoint=False, dtype=np.float32)
    x = np.linspace(0.0, freq_x, size, endpoint=False, dtype=np.float32)
    yy, xx = np.meshgrid(y, x, indexing="ij")

    x0 = np.floor(xx).astype(np.int32) % freq_x
    y0 = np.floor(yy).astype(np.int32) % freq_y
    x1 = (x0 + 1) % freq_x
    y1 = (y0 + 1) % freq_y

    fx = xx - np.floor(xx)
    fy = yy - np.floor(yy)
    # Quintic smoothstep
    ux = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
    uy = fy * fy * fy * (fy * (fy * 6.0 - 15.0) + 10.0)

    v00 = grid[y0, x0]
    v10 = grid[y0, x1]
    v01 = grid[y1, x0]
    v11 = grid[y1, x1]

    nx0 = v00 * (1.0 - ux) + v10 * ux
    nx1 = v01 * (1.0 - ux) + v11 * ux
    return nx0 * (1.0 - uy) + nx1 * uy


def fbm_tileable(
    size: int,
    base_fx: int,
    base_fy: int,
    octaves: int = 5,
    persistence: float = 0.52,
    seed: int = 42,
) -> np.ndarray:
    """Multi-octave strictly tileable fBm noise normalized to [0, 1]."""
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    total = 0.0
    fx, fy = base_fx, base_fy
    for i in range(octaves):
        if fx >= size or fy >= size:
            break
        acc += amp * periodic_value_noise(size, fx, fy, seed + i * 131)
        total += amp
        amp *= persistence
        fx *= 2
        fy *= 2
    if total > 0.0:
        acc /= total
    return np.clip(acc, 0.0, 1.0)


def worley_tileable(size: int, cells_x: int, cells_y: int, seed: int = 7) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Strictly tileable Worley cellular noise returning (f1_dist, f2_minus_f1_edge, cell_id_val)."""
    rng = np.random.default_rng(seed)
    pts_x = rng.random((cells_y, cells_x), dtype=np.float32)
    pts_y = rng.random((cells_y, cells_x), dtype=np.float32)
    cell_val = rng.random((cells_y, cells_x), dtype=np.float32)

    y = np.linspace(0.0, cells_y, size, endpoint=False, dtype=np.float32)
    x = np.linspace(0.0, cells_x, size, endpoint=False, dtype=np.float32)
    yy, xx = np.meshgrid(y, x, indexing="ij")

    ix = np.floor(xx).astype(np.int32)
    iy = np.floor(yy).astype(np.int32)
    fx = xx - ix
    fy = yy - iy

    f1 = np.full((size, size), 1e9, dtype=np.float32)
    f2 = np.full((size, size), 1e9, dtype=np.float32)
    cid = np.zeros((size, size), dtype=np.float32)

    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            nx = (ix + dx) % cells_x
            ny = (iy + dy) % cells_y
            px = dx + pts_x[ny, nx] - fx
            py = dy + pts_y[ny, nx] - fy
            d2 = px * px + py * py
            closer = d2 < f1
            second = (~closer) & (d2 < f2)
            f2 = np.where(closer, f1, np.where(second, d2, f2))
            f1 = np.where(closer, d2, f1)
            cid = np.where(closer, cell_val[ny, nx], cid)

    d1 = np.sqrt(f1)
    d2 = np.sqrt(f2)
    edge = np.clip(d2 - d1, 0.0, 1.0)
    return np.clip(d1, 0.0, 1.0), edge, cid


def height_to_normal_opengl(height: np.ndarray, strength: float = 3.0) -> np.ndarray:
    """
    Periodic 3x3 Sobel normal map in Godot 4 OpenGL tangent space:
    +X right (R > 128), +Y up on image / -row (G > 128), +Z out (B > 128).
    """
    h = height.astype(np.float32)
    tl = np.roll(np.roll(h, 1, axis=0), 1, axis=1)
    t  = np.roll(h, 1, axis=0)
    tr = np.roll(np.roll(h, 1, axis=0), -1, axis=1)
    l  = np.roll(h, 1, axis=1)
    r  = np.roll(h, -1, axis=1)
    bl = np.roll(np.roll(h, -1, axis=0), 1, axis=1)
    b  = np.roll(h, -1, axis=0)
    br = np.roll(np.roll(h, -1, axis=0), -1, axis=1)

    dh_dx = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl)
    dh_dy = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr)

    nx = -dh_dx * strength
    ny =  dh_dy * strength
    nz = np.ones_like(h, dtype=np.float32)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len

    rgb = np.stack([(nx * 0.5 + 0.5), (ny * 0.5 + 0.5), (nz * 0.5 + 0.5)], axis=-1)
    return np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8)


def save_rgb(name: str, arr_01: np.ndarray) -> None:
    u8 = np.clip(arr_01 * 255.0 + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(u8, mode="RGB").save(os.path.join(OUT_DIR, name), optimize=True)


def save_u8_rgb(name: str, u8: np.ndarray, compress_level: int = 9) -> None:
    Image.fromarray(u8, mode="RGB").save(
        os.path.join(OUT_DIR, name),
        optimize=True,
        compress_level=compress_level,
    )


def save_u8_rgba(name: str, u8: np.ndarray, compress_level: int = 9) -> None:
    Image.fromarray(u8, mode="RGBA").save(
        os.path.join(OUT_DIR, name),
        optimize=True,
        compress_level=compress_level,
    )


def save_gray(name: str, arr_01: np.ndarray) -> None:
    u8 = np.clip(arr_01 * 255.0 + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(u8, mode="L").save(os.path.join(OUT_DIR, name), optimize=True)


def save_pbr_set(prefix: str, albedo: np.ndarray, height: np.ndarray, rough: np.ndarray, normal_strength: float = 2.6) -> None:
    save_rgb(f"{prefix}_albedo.png", albedo)
    save_u8_rgb(f"{prefix}_normal.png", height_to_normal_opengl(height, normal_strength))
    save_gray(f"{prefix}_rough.png", rough)
    print(f"  [PBR] {prefix} (albedo mean={albedo.mean():.3f}, rough mean={rough.mean():.3f})")


def lerp_rgb(c0: tuple[float, float, float], c1: tuple[float, float, float], t: np.ndarray) -> np.ndarray:
    tt = np.clip(t, 0.0, 1.0)[..., None]
    a = np.array(c0, dtype=np.float32)[None, None, :]
    b = np.array(c1, dtype=np.float32)[None, None, :]
    return a * (1.0 - tt) + b * tt


# ==============================================================================
# 18 SEAMLESS 512x512 PBR MATERIAL GENERATORS
# ==============================================================================

def gen_all_pbr_materials() -> None:
    S = 512
    yy, xx = np.meshgrid(np.arange(S, dtype=np.float32), np.arange(S, dtype=np.float32), indexing="ij")
    u = xx / S
    v = yy / S

    # 1. concrete_plaza — Moderate warm grey (~0.56-0.59, NEVER clipped white!) with 4x4 paver joints & sea-salt patina
    n_macro = fbm_tileable(S, 4, 4, 5, 0.52, 101)
    n_fine = fbm_tileable(S, 32, 32, 4, 0.55, 102)
    n_salt = fbm_tileable(S, 6, 6, 4, 0.50, 103)
    # 4x4 concrete pavers with subtle per-tile tone variation & chamfered grout joints
    tile_x = (xx * 4.0 / S)
    tile_y = (yy * 4.0 / S)
    fx = tile_x - np.floor(tile_x)
    fy = tile_y - np.floor(tile_y)
    ix = np.floor(tile_x).astype(np.int32) % 4
    iy = np.floor(tile_y).astype(np.int32) % 4
    rng = np.random.default_rng(104)
    tile_tone = rng.uniform(-0.032, 0.032, (4, 4)).astype(np.float32)[iy, ix]
    dist_edge = np.minimum(np.minimum(fx, 1.0 - fx), np.minimum(fy, 1.0 - fy))
    grout = np.clip(1.0 - dist_edge / 0.024, 0.0, 1.0)
    bevel = np.clip(dist_edge / 0.045, 0.0, 1.0)
    salt_mask = np.clip((n_salt - 0.58) * 3.0, 0.0, 1.0) * 0.14
    albedo = lerp_rgb((0.50, 0.495, 0.475), (0.62, 0.61, 0.585), n_macro * 0.68 + n_fine * 0.32)
    albedo += tile_tone[..., None]
    albedo = albedo * (1.0 - salt_mask[..., None]) + np.array([0.67, 0.66, 0.63], dtype=np.float32) * salt_mask[..., None]
    albedo = albedo * (1.0 - grout[..., None] * 0.24)
    height = bevel * 0.35 + n_fine * 0.20 + n_macro * 0.12 - grout * 0.28
    rough = np.clip(0.76 + (n_fine - 0.5) * 0.16 + grout * 0.15 - salt_mask * 0.25, 0.55, 0.96)
    save_pbr_set("concrete_plaza", albedo, height, rough, 1.6)

    # 2. pier_concrete — Darker marine pier concrete (~0.40-0.46) with heavy slabs, wet patches & salt grime
    n1 = fbm_tileable(S, 4, 4, 5, 0.55, 201)
    n2 = fbm_tileable(S, 24, 24, 4, 0.55, 202)
    n_damp = fbm_tileable(S, 3, 6, 4, 0.52, 203)
    sx = (xx * 2.0 / S) % 1.0
    sy = (yy * 4.0 / S) % 1.0
    seam = np.clip(1.0 - np.minimum(np.minimum(sx, 1.0 - sx) * 2.0, np.minimum(sy, 1.0 - sy)) / 0.022, 0.0, 1.0)
    damp_mask = np.clip((n_damp - 0.56) * 2.8, 0.0, 1.0)
    albedo = lerp_rgb((0.35, 0.36, 0.355), (0.49, 0.495, 0.48), n1 * 0.65 + n2 * 0.35)
    albedo *= (1.0 - damp_mask[..., None] * 0.24)
    albedo *= (1.0 - seam[..., None] * 0.48)
    height = 0.60 + n2 * 0.28 + n1 * 0.12 - seam * 0.52
    rough = np.clip(0.84 + (n2 - 0.5) * 0.14 - damp_mask * 0.36 + seam * 0.10, 0.38, 0.96)
    save_pbr_set("pier_concrete", albedo, height, rough, 3.2)

    # 3. asphalt_road — Dark fine-aggregate tarmac with subtle wheel-track polish & micro speckles
    n_agg = fbm_tileable(S, 64, 64, 3, 0.60, 301)
    n_med = fbm_tileable(S, 12, 12, 4, 0.52, 302)
    n_mac = fbm_tileable(S, 4, 4, 3, 0.50, 303)
    # Subtle longitudinal tire tracks along U
    tracks = np.exp(-((v - 0.28) / 0.11) ** 2) + np.exp(-((v - 0.72) / 0.11) ** 2)
    tracks = np.clip(tracks * 0.65, 0.0, 1.0)
    speck = (periodic_value_noise(S, 128, 128, 304) > 0.86).astype(np.float32) * 0.06
    albedo = lerp_rgb((0.155, 0.165, 0.180), (0.245, 0.255, 0.270), n_med * 0.55 + n_agg * 0.45)
    albedo += speck[..., None]
    albedo *= (1.0 - tracks[..., None] * 0.12)
    height = n_agg * 0.65 + n_med * 0.25 + n_mac * 0.10
    rough = np.clip(0.88 + (n_agg - 0.5) * 0.14 - tracks * 0.16, 0.62, 0.97)
    save_pbr_set("asphalt_road", albedo, height, rough, 2.4)

    # 4. tropical_grass — Natural coastal olive-emerald turf (NO flat mint!) with organic tufts & dry soil flecks
    g_macro = fbm_tileable(S, 4, 4, 5, 0.55, 401)
    g_tuft = fbm_tileable(S, 18, 18, 4, 0.55, 402)
    # Fine anisotropic blades blended in two cross directions so it stays natural from all views
    blades1 = fbm_tileable(S, 64, 16, 3, 0.55, 403)
    blades2 = fbm_tileable(S, 16, 64, 3, 0.55, 404)
    blades = blades1 * 0.55 + blades2 * 0.45
    soil_patch = np.clip((0.36 - g_macro) * 3.2, 0.0, 1.0)
    sun_dry = np.clip((g_macro - 0.64) * 2.8, 0.0, 1.0)
    albedo = lerp_rgb((0.15, 0.33, 0.11), (0.28, 0.48, 0.17), g_tuft * 0.55 + blades * 0.45)
    # Warm sun-kissed olive tips + occasional coral-soil peeks
    albedo = albedo * (1.0 - sun_dry[..., None] * 0.34) + np.array([0.36, 0.44, 0.18], dtype=np.float32) * (sun_dry[..., None] * 0.34)
    albedo = albedo * (1.0 - soil_patch[..., None] * 0.32) + np.array([0.34, 0.30, 0.20], dtype=np.float32) * (soil_patch[..., None] * 0.32)
    height = blades * 0.52 + g_tuft * 0.32 + g_macro * 0.16
    rough = np.clip(0.88 + (1.0 - blades) * 0.09, 0.78, 0.98)
    save_pbr_set("tropical_grass", albedo, height, rough, 1.05)

    # 5. coral_sand — Warm ivory tropical coral sand with wind-blown ripples & fine shell flecks
    s_macro = fbm_tileable(S, 4, 4, 4, 0.52, 501)
    s_grain = fbm_tileable(S, 64, 64, 3, 0.60, 502)
    warp = fbm_tileable(S, 6, 6, 3, 0.50, 503) * 0.42
    # Periodic wind ripples (6 full cycles vertically + subtle diagonal)
    phase = 2.0 * math.pi * (6.0 * v + 1.0 * u + warp)
    ripples = 0.5 + 0.5 * np.sin(phase)
    ripples = ripples ** 1.25
    shells = (periodic_value_noise(S, 128, 128, 504) > 0.91).astype(np.float32)
    albedo = lerp_rgb((0.64, 0.57, 0.44), (0.76, 0.70, 0.56), ripples * 0.42 + s_macro * 0.38 + s_grain * 0.20)
    albedo = albedo * (1.0 - shells[..., None] * 0.35) + np.array([0.84, 0.81, 0.74], dtype=np.float32) * (shells[..., None] * 0.35)
    height = ripples * 0.62 + s_grain * 0.26 + s_macro * 0.12
    rough = np.clip(0.86 + (s_grain - 0.5) * 0.12 - shells * 0.12, 0.72, 0.97)
    save_pbr_set("coral_sand", albedo, height, rough, 2.6)

    # 6. seawall_stone — Rugged stone/concrete coastal revetment blocks with crevices & dark sea-moss
    d1, edge, cid = worley_tileable(S, 6, 6, 601)
    st_fine = fbm_tileable(S, 24, 24, 4, 0.56, 602)
    st_moss = fbm_tileable(S, 6, 6, 4, 0.52, 603)
    stone_face = np.clip(edge / 0.11, 0.0, 1.0)
    mortar = 1.0 - stone_face
    moss_mask = np.clip((st_moss - 0.52) * 3.0 + mortar * 0.55, 0.0, 1.0) * 0.58
    albedo = lerp_rgb((0.30, 0.30, 0.28), (0.49, 0.48, 0.44), cid * 0.55 + st_fine * 0.45)
    albedo = albedo * (1.0 - moss_mask[..., None]) + np.array([0.14, 0.24, 0.12], dtype=np.float32) * moss_mask[..., None]
    albedo *= (1.0 - mortar[..., None] * 0.48)
    height = stone_face * (0.62 + st_fine * 0.30 + cid * 0.08)
    rough = np.clip(0.86 + (st_fine - 0.5) * 0.14 + mortar * 0.08 - moss_mask * 0.12, 0.68, 0.98)
    save_pbr_set("seawall_stone", albedo, height, rough, 4.6)

    # 7. red_clay_roof — Authentic Vietnamese wavy terracotta clay roof tiles (clear rows + scalloped ridges!)
    rows = 8.0
    cols = 10.0
    rv = (v * rows) % 1.0
    row_idx = np.floor(v * rows).astype(np.int32)
    # Offset alternate rows slightly for authentic interlocking clay feel
    cu = ((u * cols) + (row_idx % 2) * 0.0) % 1.0
    col_idx = np.floor(u * cols).astype(np.int32) % int(cols)
    rng_r = np.random.default_rng(701)
    per_tile = rng_r.uniform(-0.055, 0.055, (int(rows), int(cols))).astype(np.float32)[row_idx % int(rows), col_idx]
    # Sinusoidal terracotta arch cross-section + stepped overlapping row lip!
    arch = 0.5 + 0.5 * np.cos((cu - 0.5) * 2.0 * math.pi)
    lap_slope = 0.25 + 0.75 * rv  # rises gently toward lower overlap edge
    lip_shadow = np.clip((0.12 - rv) / 0.12, 0.0, 1.0)  # dark shadow tucked under tile above
    flute_shadow = np.clip((0.18 - arch) / 0.18, 0.0, 1.0)
    n_clay = fbm_tileable(S, 16, 16, 4, 0.55, 702)
    n_weather = fbm_tileable(S, 5, 5, 3, 0.50, 703)
    albedo = lerp_rgb((0.44, 0.145, 0.095), (0.62, 0.225, 0.145), arch * 0.45 + n_clay * 0.35 + n_weather * 0.20)
    albedo += np.stack([per_tile, per_tile * 0.55, per_tile * 0.35], axis=-1)
    albedo *= (1.0 - lip_shadow[..., None] * 0.52)
    albedo *= (1.0 - flute_shadow[..., None] * 0.22)
    height = (arch * 0.55 + lap_slope * 0.45) * (1.0 - lip_shadow * 0.55) + (n_clay - 0.5) * 0.08
    rough = np.clip(0.68 + (n_clay - 0.5) * 0.18 + lip_shadow * 0.18, 0.50, 0.92)
    save_pbr_set("red_clay_roof", albedo, height, rough, 4.4)

    # 8. stucco_cream — Warm Vietnamese coastal cream plaster (~0.71, fine subtle troweled grain)
    st1 = fbm_tileable(S, 6, 6, 4, 0.52, 801)
    st2 = fbm_tileable(S, 40, 40, 3, 0.58, 802)
    albedo = lerp_rgb((0.70, 0.655, 0.575), (0.77, 0.73, 0.65), st1 * 0.65 + st2 * 0.35)
    height = st2 * 0.68 + st1 * 0.32
    rough = np.clip(0.80 + (st2 - 0.5) * 0.12, 0.68, 0.94)
    save_pbr_set("stucco_cream", albedo, height, rough, 0.55)

    # 9. stucco_white — Crisp coastal off-white plaster (~0.75, subtle fine plaster, NEVER rocky!)
    sw1 = fbm_tileable(S, 6, 6, 4, 0.52, 901)
    sw2 = fbm_tileable(S, 40, 40, 3, 0.58, 902)
    albedo = lerp_rgb((0.72, 0.735, 0.74), (0.79, 0.80, 0.805), sw1 * 0.60 + sw2 * 0.40)
    height = sw2 * 0.68 + sw1 * 0.32
    rough = np.clip(0.76 + (sw2 - 0.5) * 0.12, 0.64, 0.92)
    save_pbr_set("stucco_white", albedo, height, rough, 0.45)

    # 10. wood_deck — Weathered coastal teak deck planks (6 planks along V, staggered end-joints, rich wood grain)
    n_planks = 6
    pv = (v * n_planks) % 1.0
    p_idx = np.floor(v * n_planks).astype(np.int32) % n_planks
    # Staggered vertical plank end seams
    end_off = (p_idx * 0.37) % 1.0
    pu = (u + end_off) % 1.0
    seam_h = np.clip(1.0 - np.minimum(pv, 1.0 - pv) / 0.032, 0.0, 1.0)
    seam_v = np.clip(1.0 - np.minimum(pu, 1.0 - pu) / 0.008, 0.0, 1.0)
    seam = np.maximum(seam_h, seam_v)
    rng_w = np.random.default_rng(1001)
    plank_shift = rng_w.uniform(-0.045, 0.045, n_planks).astype(np.float32)[p_idx]
    grain_warp = fbm_tileable(S, 4, 16, 4, 0.55, 1002)
    grain_wave = 0.5 + 0.5 * np.sin((v * 38.0 + grain_warp * 5.2 + p_idx * 1.7) * 2.0 * math.pi)
    grain_fine = fbm_tileable(S, 8, 64, 3, 0.55, 1003)
    albedo = lerp_rgb((0.30, 0.19, 0.11), (0.48, 0.32, 0.19), grain_wave * 0.52 + grain_fine * 0.48)
    albedo += np.stack([plank_shift, plank_shift * 0.72, plank_shift * 0.45], axis=-1)
    albedo *= (1.0 - seam[..., None] * 0.65)
    height = (0.65 + grain_wave * 0.18 + grain_fine * 0.17) * (1.0 - seam * 0.72)
    rough = np.clip(0.70 + (1.0 - grain_wave) * 0.14 + seam * 0.18, 0.52, 0.94)
    save_pbr_set("wood_deck", albedo, height, rough, 3.0)

    # 11. wood_interior — Polished warm mahogany/teak interior floor & paneling
    n_planks_i = 8
    pvi = (v * n_planks_i) % 1.0
    pi_idx = np.floor(v * n_planks_i).astype(np.int32) % n_planks_i
    pui = (u + (pi_idx * 0.41) % 1.0) % 1.0
    si_h = np.clip(1.0 - np.minimum(pvi, 1.0 - pvi) / 0.022, 0.0, 1.0)
    si_v = np.clip(1.0 - np.minimum(pui, 1.0 - pui) / 0.006, 0.0, 1.0)
    si = np.maximum(si_h, si_v)
    rng_wi = np.random.default_rng(1101)
    ps_i = rng_wi.uniform(-0.035, 0.035, n_planks_i).astype(np.float32)[pi_idx]
    gw_i = fbm_tileable(S, 4, 20, 4, 0.52, 1102)
    g_ring = 0.5 + 0.5 * np.sin((v * 44.0 + gw_i * 6.0 + pi_idx * 2.1) * 2.0 * math.pi)
    g_fin = fbm_tileable(S, 8, 64, 3, 0.52, 1103)
    albedo = lerp_rgb((0.26, 0.145, 0.08), (0.44, 0.26, 0.145), g_ring * 0.55 + g_fin * 0.45)
    albedo += np.stack([ps_i, ps_i * 0.65, ps_i * 0.35], axis=-1)
    albedo *= (1.0 - si[..., None] * 0.55)
    height = (0.72 + g_ring * 0.16 + g_fin * 0.12) * (1.0 - si * 0.55)
    rough = np.clip(0.44 + (1.0 - g_ring) * 0.16 + si * 0.32, 0.30, 0.88)
    save_pbr_set("wood_interior", albedo, height, rough, 2.2)

    # 12. tile_floor_vn — Crisp Vietnamese glazed ceramic floor tiles (4x4 per tile, subtle stone veining, glossy)
    tu = (u * 4.0) % 1.0
    tv = (v * 4.0) % 1.0
    t_edge = np.minimum(np.minimum(tu, 1.0 - tu), np.minimum(tv, 1.0 - tv))
    t_grout = np.clip(1.0 - t_edge / 0.018, 0.0, 1.0)
    vein_w = fbm_tileable(S, 5, 5, 4, 0.55, 1201)
    vein = np.abs(np.sin((u * 3.0 + v * 2.0 + vein_w * 2.8) * math.pi))
    vein = vein ** 0.35
    albedo = lerp_rgb((0.68, 0.67, 0.64), (0.79, 0.785, 0.76), vein * 0.65 + vein_w * 0.35)
    albedo = albedo * (1.0 - t_grout[..., None]) + np.array([0.46, 0.46, 0.45], dtype=np.float32) * t_grout[..., None]
    height = (0.75 + vein * 0.08) * (1.0 - t_grout * 0.55)
    rough = np.clip(0.32 + (1.0 - vein) * 0.12 + t_grout * 0.52, 0.24, 0.92)
    save_pbr_set("tile_floor_vn", albedo, height, rough, 2.0)

    # 13. naval_steel — Naval grey-blue welded steel hull plates with panel seams, rivets & salt brush
    su = (u * 2.0) % 1.0
    sv = (v * 4.0) % 1.0
    p_seam = np.clip(1.0 - np.minimum(np.minimum(su, 1.0 - su) * 2.0, np.minimum(sv, 1.0 - sv)) / 0.018, 0.0, 1.0)
    # Rivet dots near horizontal plate seams
    riv_u = ((u * 32.0) % 1.0) - 0.5
    riv_v1 = np.abs(sv - 0.065) * 4.0
    riv_v2 = np.abs(sv - 0.935) * 4.0
    riv_d = np.sqrt(riv_u * riv_u + np.minimum(riv_v1, riv_v2) ** 2 * 12.0)
    rivets = np.clip(1.0 - riv_d / 0.22, 0.0, 1.0)
    brushed = fbm_tileable(S, 32, 8, 4, 0.55, 1301)
    patina = fbm_tileable(S, 5, 5, 4, 0.52, 1302)
    albedo = lerp_rgb((0.20, 0.28, 0.36), (0.31, 0.39, 0.48), brushed * 0.55 + patina * 0.45)
    albedo *= (1.0 - p_seam[..., None] * 0.42)
    albedo += rivets[..., None] * 0.06
    height = 0.55 + brushed * 0.15 - p_seam * 0.42 + rivets * 0.28
    rough = np.clip(0.46 + (patina - 0.5) * 0.22 + p_seam * 0.24, 0.32, 0.85)
    save_pbr_set("naval_steel", albedo, height, rough, 2.8)

    # 14. camo_military — Authentic Vietnamese HQĐB military camouflage (4 organic tones + weave grain)
    c_n1 = fbm_tileable(S, 4, 4, 4, 0.52, 1401)
    c_n2 = fbm_tileable(S, 5, 5, 4, 0.52, 1402)
    c_n3 = fbm_tileable(S, 6, 6, 3, 0.50, 1403)
    weave = fbm_tileable(S, 48, 48, 3, 0.58, 1404)
    albedo = np.full((S, S, 3), np.array([0.23, 0.30, 0.16], dtype=np.float32))
    # Forest dark olive
    m1 = (c_n1 > 0.52).astype(np.float32)[..., None]
    albedo = albedo * (1.0 - m1) + np.array([0.13, 0.21, 0.12], dtype=np.float32) * m1
    # Earth khaki brown
    m2 = (c_n2 > 0.58).astype(np.float32)[..., None]
    albedo = albedo * (1.0 - m2) + np.array([0.33, 0.27, 0.17], dtype=np.float32) * m2
    # Deep charcoal accent
    m3 = (c_n3 > 0.68).astype(np.float32)[..., None]
    albedo = albedo * (1.0 - m3) + np.array([0.10, 0.12, 0.10], dtype=np.float32) * m3
    albedo *= (0.90 + weave[..., None] * 0.20)
    height = weave * 0.72 + c_n1 * 0.28
    rough = np.clip(0.84 + (weave - 0.5) * 0.14, 0.70, 0.96)
    save_pbr_set("camo_military", albedo, height, rough, 2.0)

    # 15. bark_tropical — Vertical furrowed coastal tree bark (Bàng Vuông / Dừa / Phi Lao)
    b_ridge = fbm_tileable(S, 16, 4, 5, 0.56, 1501)
    b_fine = fbm_tileable(S, 48, 16, 3, 0.58, 1502)
    fissure = np.clip((b_ridge - 0.38) / 0.45, 0.0, 1.0)
    albedo = lerp_rgb((0.20, 0.145, 0.10), (0.40, 0.31, 0.22), fissure * 0.70 + b_fine * 0.30)
    height = fissure * 0.72 + b_fine * 0.28
    rough = np.clip(0.88 + (1.0 - fissure) * 0.08, 0.76, 0.98)
    save_pbr_set("bark_tropical", albedo, height, rough, 4.0)

    # 16. jog_track_red — Rubberized terracotta-red athletic jogging track
    j1 = fbm_tileable(S, 48, 48, 3, 0.60, 1601)
    j2 = fbm_tileable(S, 8, 8, 4, 0.52, 1602)
    albedo = lerp_rgb((0.46, 0.18, 0.13), (0.58, 0.24, 0.175), j2 * 0.55 + j1 * 0.45)
    height = j1 * 0.75 + j2 * 0.25
    rough = np.clip(0.84 + (j1 - 0.5) * 0.14, 0.70, 0.96)
    save_pbr_set("jog_track_red", albedo, height, rough, 2.2)

    # 17. solar_cell — Monocrystalline navy photovoltaic array with crisp silver grid lines
    cu_s = (u * 8.0) % 1.0
    cv_s = (v * 8.0) % 1.0
    frame_d = np.minimum(np.minimum(cu_s, 1.0 - cu_s), np.minimum(cv_s, 1.0 - cv_s))
    silver_grid = np.clip(1.0 - frame_d / 0.032, 0.0, 1.0)
    sub_bus = np.clip(1.0 - np.abs(((u * 32.0) % 1.0) - 0.5) / 0.04, 0.0, 1.0) * 0.55
    s_var = fbm_tileable(S, 8, 8, 3, 0.50, 1701)
    albedo = lerp_rgb((0.045, 0.10, 0.25), (0.08, 0.17, 0.38), s_var)
    grid_mask = np.clip(np.maximum(silver_grid, sub_bus), 0.0, 1.0)[..., None]
    albedo = albedo * (1.0 - grid_mask) + np.array([0.74, 0.79, 0.85], dtype=np.float32) * grid_mask
    height = 0.50 + silver_grid * 0.35 + sub_bus * 0.12
    rough = np.clip(0.18 + silver_grid * 0.18, 0.14, 0.42)
    save_pbr_set("solar_cell", albedo, height, rough, 2.2)

    # 18. corrugated_metal — Industrial ribbed roof sheet with clean specular ridges
    rib = 0.5 + 0.5 * np.sin(u * 18.0 * 2.0 * math.pi)
    cm_n = fbm_tileable(S, 6, 6, 4, 0.52, 1801)
    albedo = lerp_rgb((0.40, 0.46, 0.52), (0.56, 0.62, 0.68), rib * 0.55 + cm_n * 0.45)
    height = rib * 0.85 + cm_n * 0.15
    rough = np.clip(0.42 + (cm_n - 0.5) * 0.18, 0.28, 0.68)
    save_pbr_set("corrugated_metal", albedo, height, rough, 4.2)


# ==============================================================================
# AAA OCEAN ATLAS HELPERS (FFT PHILLIPS/JONSWAP, PERIODIC WARP, ORGANIC BUBBLES)
# ==============================================================================

def _smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / max(edge1 - edge0, 1e-8), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _periodic_bicubic_sample(arr: np.ndarray, x_coord: np.ndarray, y_coord: np.ndarray) -> np.ndarray:
    """Strictly periodic 2D Catmull-Rom cubic resampling on a toroidal grid."""
    h, w = arr.shape
    x = np.mod(x_coord, float(w))
    y = np.mod(y_coord, float(h))
    ix = np.floor(x).astype(np.int32)
    iy = np.floor(y).astype(np.int32)
    fx = (x - ix).astype(np.float32)
    fy = (y - iy).astype(np.float32)

    def catmull_weights(t: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
        t2 = t * t
        t3 = t2 * t
        w0 = -0.5 * t3 + t2 - 0.5 * t
        w1 = 1.5 * t3 - 2.5 * t2 + 1.0
        w2 = -1.5 * t3 + 2.0 * t2 + 0.5 * t
        w3 = 0.5 * t3 - 0.5 * t2
        return w0, w1, w2, w3

    wx = catmull_weights(fx)
    wy = catmull_weights(fy)

    xs = [(ix + d) % w for d in (-1, 0, 1, 2)]
    ys = [(iy + d) % h for d in (-1, 0, 1, 2)]

    out = np.zeros_like(arr, dtype=np.float32)
    for j in range(4):
        row_acc = np.zeros_like(arr, dtype=np.float32)
        yj = ys[j]
        for i in range(4):
            row_acc += wx[i] * arr[yj, xs[i]]
        out += wy[j] * row_acc
    return out


def _fft_band_field(
    size: int,
    k_low: float,
    k_high: float,
    beta: float,
    seed: int,
    wind_dir: tuple[float, float] | None = None,
    aniso: float = 0.0,
) -> np.ndarray:
    """Strictly periodic band-limited Gaussian field via np.fft.ifft2, zero-mean unit-std."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((size, size)).astype(np.float64)
    z_k = np.fft.fft2(white) / float(size)

    freq = np.fft.fftfreq(size, d=1.0 / size).astype(np.float64)
    ky, kx = np.meshgrid(freq, freq, indexing="ij")
    kmag = np.hypot(kx, ky)
    k_safe = np.maximum(kmag, 1e-6)

    band = _smoothstep(k_low * 0.55, k_low * 1.25, kmag) * np.exp(-((kmag / max(k_high, 1.0)) ** 2.6))
    spec = band / (k_safe ** beta)
    spec[0, 0] = 0.0

    if wind_dir is not None and aniso > 0.0:
        wx, wy = wind_dir
        inv_w = 1.0 / max(math.hypot(wx, wy), 1e-6)
        wx *= inv_w
        wy *= inv_w
        cos_t = (kx * wx + ky * wy) / k_safe
        # Elongate structures along wind_dir => more power perpendicular to wind_dir
        perp_t = np.sqrt(np.maximum(0.0, 1.0 - cos_t * cos_t))
        spec *= (1.0 - aniso) + aniso * (0.25 + 1.55 * (perp_t ** 2))

    field = np.fft.ifft2(z_k * np.sqrt(np.maximum(spec, 0.0))).real.astype(np.float32)
    std = float(field.std())
    if std > 1e-6:
        field = (field - float(field.mean())) / std
    return field


def _periodic_curl_flow(size: int, k_low: float, k_high: float, beta: float, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """Divergence-free strictly periodic 2D curl flow (vx, vy) with unit RMS magnitude."""
    psi = _fft_band_field(size, k_low, k_high, beta, seed)
    psi_k = np.fft.fft2(psi.astype(np.float64))
    freq = np.fft.fftfreq(size, d=1.0 / size).astype(np.float64)
    ky, kx = np.meshgrid(freq, freq, indexing="ij")
    scale = 2.0 * math.pi / float(size)
    # Curl of scalar streamfunction psi: vx = dpsi/dy, vy = -dpsi/dx
    vx = np.fft.ifft2(1j * ky * scale * psi_k).real.astype(np.float32)
    vy = np.fft.ifft2(-1j * kx * scale * psi_k).real.astype(np.float32)
    rms = float(np.sqrt(np.mean(vx * vx + vy * vy)))
    if rms > 1e-8:
        vx /= rms
        vy /= rms
    return vx, vy


def _organic_bubble_layer(
    size: int,
    cells_x: int,
    cells_y: int,
    seed: int,
    r_min: float,
    r_max: float,
    rim_width: float = 0.24,
    fill_prob: float = 0.90,
    flow_angle_rad: float = 0.47,
    ovoid_stretch: float = 0.22,
) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """
    Strictly periodic organic round/ovoid bubble cavities & rims (ZERO Voronoi straight lines).
    Returns (cavity_hole, bubble_rim, bubble_dome) each in [0, 1].
    """
    rng = np.random.default_rng(seed)
    # Mild jitter (0.18..0.82) gives organic Poisson-like packing without harsh grid lines
    pts_x = rng.uniform(0.18, 0.82, (cells_y, cells_x)).astype(np.float32)
    pts_y = rng.uniform(0.18, 0.82, (cells_y, cells_x)).astype(np.float32)
    rad = rng.uniform(r_min, r_max, (cells_y, cells_x)).astype(np.float32)
    active = (rng.random((cells_y, cells_x)) < fill_prob).astype(np.float32)
    weight = active * rng.uniform(0.68, 1.0, (cells_y, cells_x)).astype(np.float32)
    ang = (flow_angle_rad + rng.uniform(-0.55, 0.55, (cells_y, cells_x))).astype(np.float32)
    cos_a = np.cos(ang)
    sin_a = np.sin(ang)
    elong = rng.uniform(1.0 - ovoid_stretch, 1.0 + ovoid_stretch, (cells_y, cells_x)).astype(np.float32)

    y = np.linspace(0.0, float(cells_y), size, endpoint=False, dtype=np.float32)
    x = np.linspace(0.0, float(cells_x), size, endpoint=False, dtype=np.float32)
    yy, xx = np.meshgrid(y, x, indexing="ij")
    ix = np.floor(xx).astype(np.int32)
    iy = np.floor(yy).astype(np.int32)
    fx = xx - ix
    fy = yy - iy

    cavity = np.zeros((size, size), dtype=np.float32)
    rim = np.zeros((size, size), dtype=np.float32)
    dome = np.zeros((size, size), dtype=np.float32)

    inv_rim_w = 1.0 / max(rim_width, 1e-4)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            nx = (ix + dx) % cells_x
            ny = (iy + dy) % cells_y
            px = (float(dx) + pts_x[ny, nx]) - fx
            py = (float(dy) + pts_y[ny, nx]) - fy

            ca = cos_a[ny, nx]
            sa = sin_a[ny, nx]
            rx = px * ca + py * sa
            ry = -px * sa + py * ca
            el = elong[ny, nx]
            # Ovoid distance normalized by per-bubble radius
            u = np.sqrt((rx / el) ** 2 + (ry * el) ** 2) / rad[ny, nx]

            w = weight[ny, nx]
            # Smooth round/ovoid popped hole inside u < 0.92
            c_loc = (1.0 - _smoothstep(0.36, 0.96, u)) * w
            # Curved frothy bubble ring right around the bubble rim u ~ 0.95
            r_loc = np.exp(-(((u - 0.95) * inv_rim_w) ** 2)) * w
            # Raised micro-bubble dome peaking at center u = 0
            d_loc = (1.0 - _smoothstep(0.0, 0.98, u)) ** 1.35 * w

            cavity = np.maximum(cavity, c_loc)
            rim = np.maximum(rim, r_loc)
            dome = np.maximum(dome, d_loc)

    return np.clip(cavity, 0.0, 1.0), np.clip(rim, 0.0, 1.0), np.clip(dome, 0.0, 1.0)


def _gen_ocean_normal_fft(size: int = 1024) -> np.ndarray:
    """
    Synthesizes 1024x1024 seamless OpenGL tangent-space ocean normal map directly via
    np.fft.ifft2() from a 2D directional Phillips/JONSWAP gravity + capillary spectrum
    with choppy crest sharpening and subtle wind-axis asymmetry.
    """
    patch_m = 48.0
    dk = 2.0 * math.pi / patch_m
    freq = np.fft.fftfreq(size, d=1.0 / size).astype(np.float64)
    ky_idx, kx_idx = np.meshgrid(freq, freq, indexing="ij")
    kx = kx_idx * dk
    ky = ky_idx * dk
    k_cyc = np.hypot(kx_idx, ky_idx)
    k = k_cyc * dk
    k_safe = np.maximum(k, 1e-6)

    # Dominant wind axis aligned with default ocean shader u_wind_dir = (0.891, 0.454)
    wx, wy = 0.891, 0.454
    w_len = math.hypot(wx, wy)
    wx /= w_len
    wy /= w_len

    k_dot_w = (kx * wx + ky * wy) / k_safe
    k_cross_w = (ky * wx - kx * wy) / k_safe
    theta = np.arctan2(k_cross_w, k_dot_w)

    # 1. Mid-frequency directional JONSWAP + Phillips gravity wave spectrum
    k_p_cyc = 7.5
    k_p = k_p_cyc * dk
    # Suppress lowest modes k_cyc < 3 to prevent large-scale square tile repetition
    low_cut = _smoothstep(2.5, 5.5, k_cyc)
    s_pm = np.exp(-1.25 * (k_p / k_safe) ** 4) / (k_safe ** 4)
    sigma = np.where(k_safe <= k_p, 0.075, 0.095)
    r_j = np.exp(-0.5 * ((np.sqrt(k_safe / k_p) - 1.0) / sigma) ** 2)
    jonswap_peak = 3.0 ** r_j
    grav_hi_cut = np.exp(-((k_cyc / 62.0) ** 2.6))

    fwd = np.maximum(k_dot_w, 0.0)
    bwd = np.maximum(-k_dot_w, 0.0)
    # Directional wind lobe + bimodal short-crested oblique wave facets (+-36 deg)
    bimodal = 0.34 * (
        np.exp(-(((theta - 0.63) / 0.42) ** 2))
        + np.exp(-(((theta + 0.63) / 0.42) ** 2))
    )
    d_grav = (fwd ** 2.8) + bimodal + 0.06 * (bwd ** 2.0)
    psi_grav = low_cut * s_pm * jonswap_peak * grav_hi_cut * d_grav
    psi_grav[0, 0] = 0.0

    # 2. High-frequency wind-driven capillary & short-gravity ripples (cleanly band-limited)
    cap_band = _smoothstep(16.0, 38.0, k_cyc) * np.exp(-((k_cyc / 116.0) ** 2.8))
    d_cap = 0.56 * (np.abs(k_dot_w) ** 1.6) + 0.24 * (fwd ** 1.45) + 0.20 * (
        np.exp(-(((np.abs(theta) - 0.55) / 0.44) ** 2))
    ) + 0.10
    psi_cap = cap_band / (k_safe ** 3.05) * d_cap
    psi_cap[0, 0] = 0.0

    # Balance gravity vs capillary slope variance (k^2 * Psi) cleanly
    grav_slope_var = float(np.sum((k_safe ** 2) * psi_grav))
    cap_slope_var = float(np.sum((k_safe ** 2) * psi_cap))
    psi_grav_n = psi_grav / max(grav_slope_var, 1e-12)
    psi_cap_n = psi_cap / max(cap_slope_var, 1e-12)
    psi_total = 0.68 * psi_grav_n + 0.32 * psi_cap_n

    # Hermitian-symmetric complex Gaussian spectrum from real white noise FFT
    rng = np.random.default_rng(7501)
    white = rng.standard_normal((size, size)).astype(np.float64)
    z_k = np.fft.fft2(white) / float(size)

    h_grav_k = z_k * np.sqrt(np.maximum(0.68 * psi_grav_n, 0.0))
    h_total_k = z_k * np.sqrt(np.maximum(psi_total, 0.0))

    h_base = np.fft.ifft2(h_total_k).real.astype(np.float32)
    h_grav = np.fft.ifft2(h_grav_k).real.astype(np.float32)
    h_grav_std = float(h_grav.std())
    h_grav_unit = h_grav / max(h_grav_std, 1e-6)

    # 3. Tessendorf choppy horizontal displacement (sharp crests, broad rounded troughs)
    #    plus subtle wind-axis leaning asymmetry (steeper downwind face)
    dx_k = -1j * (kx / k_safe) * h_grav_k
    dy_k = -1j * (ky / k_safe) * h_grav_k
    dx_k[0, 0] = 0.0
    dy_k[0, 0] = 0.0
    disp_x = np.fft.ifft2(dx_k).real.astype(np.float32)
    disp_y = np.fft.ifft2(dy_k).real.astype(np.float32)

    # Bound choppy displacement Jacobian strictly below folding threshold
    d_scale = 2.0 * math.pi / float(size)
    ddx = np.fft.ifft2(1j * kx_idx * d_scale * np.fft.fft2(disp_x.astype(np.float64))).real
    ddy = np.fft.ifft2(1j * ky_idx * d_scale * np.fft.fft2(disp_y.astype(np.float64))).real
    max_div = float(np.max(np.abs(ddx) + np.abs(ddy)))
    lam_chop = 0.44 / max(max_div, 1e-6)

    # Wind-axis wave steepening: pull-advection (+lam_chop*disp) sharpens Tessendorf crests;
    # downwind skew (-skew_px*h*w) leans crests subtly forward for realistic slope skewness
    skew_px = 1.65
    yy, xx = np.meshgrid(np.arange(size, dtype=np.float32), np.arange(size, dtype=np.float32), indexing="ij")
    adv_x = xx + lam_chop * disp_x - skew_px * h_grav_unit * float(wx)
    adv_y = yy + lam_chop * disp_y - skew_px * h_grav_unit * float(wy)
    h_sharp = _periodic_bicubic_sample(h_base, adv_x, adv_y)

    # Add crisp secondary parasitic capillary ripples concentrated on wave crests/fronts
    rng_p = np.random.default_rng(7502)
    z_p = np.fft.fft2(rng_p.standard_normal((size, size)).astype(np.float64)) / float(size)
    para_band = _smoothstep(48.0, 80.0, k_cyc) * np.exp(-((k_cyc / 132.0) ** 3.0))
    para_spec = para_band / (k_safe ** 2.75) * (0.42 + 0.58 * (fwd ** 1.6))
    para_spec[0, 0] = 0.0
    para_h = np.fft.ifft2(z_p * np.sqrt(np.maximum(para_spec, 0.0))).real.astype(np.float32)
    para_h /= max(float(para_h.std()), 1e-6)
    crest_gate = _smoothstep(-0.20, 1.35, h_grav_unit)
    h_final = h_sharp + para_h * (float(h_sharp.std()) * 0.052) * (0.30 + 0.70 * crest_gate)

    # 4. Exact spectral spatial derivatives matching Godot 4 OpenGL tangent-space convention:
    #    +X right (R > 128), +Y up on image / -row (G > 128), +Z out (B > 128).
    h_fin_k = np.fft.fft2(h_final.astype(np.float64))
    anti_ring = np.exp(-((k_cyc / 165.0) ** 4.0))
    dh_dx = np.fft.ifft2(1j * (kx_idx * d_scale) * h_fin_k * anti_ring).real.astype(np.float32)
    dh_dy_down = np.fft.ifft2(1j * (ky_idx * d_scale) * h_fin_k * anti_ring).real.astype(np.float32)

    # Normalize slope amplitude to match AAA multi-octave shader calibration
    rms_slope = float(np.sqrt(0.5 * (np.mean(dh_dx * dh_dx) + np.mean(dh_dy_down * dh_dy_down))))
    target_slope = 0.270
    gain = target_slope / max(rms_slope, 1e-8)

    nx = -dh_dx * gain
    ny = dh_dy_down * gain
    # Soft tanh limiter prevents extreme spikes while keeping crisp faceted glints (B strictly > 128)
    slope_mag = np.hypot(nx, ny)
    max_slope = 1.15
    soft_scale = np.where(slope_mag > 1e-6, (max_slope * np.tanh(slope_mag / max_slope)) / np.maximum(slope_mag, 1e-6), 1.0)
    nx *= soft_scale
    ny *= soft_scale
    nz = np.ones_like(nx, dtype=np.float32)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len

    rgb = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5], axis=-1)
    return np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8)


def _gen_ocean_foam_rgba(size: int = 1024) -> np.ndarray:
    """
    Synthesizes 1024x1024 seamless 4-channel RGBA ocean foam atlas:
      R: Dense Creamy Whitecap (thick billowy foam cores with organic frothy margins)
      G: Organic Eroded Lace (multi-scale domain-warped round/ovoid bubbles, wide [0,1] contrast)
      B: Subsurface Aerated Bubble Cloud (soft swirling underwater aerated clouds wider than R)
      A: Micro-Bubbles & Foam Thickness Height (micro-bubbles + raised heightfield aligned with R/G)
    """
    yy, xx = np.meshgrid(np.arange(size, dtype=np.float32), np.arange(size, dtype=np.float32), indexing="ij")
    wind_dir = (0.891, 0.454)
    flow_ang = math.atan2(wind_dir[1], wind_dir[0])

    freq = np.fft.fftfreq(size, d=1.0 / size).astype(np.float64)
    ky_f, kx_f = np.meshgrid(freq, freq, indexing="ij")
    k_rad = np.hypot(kx_f, ky_f)

    # Graceful 2-scale strictly periodic curl flow (deforms bubbles organically without turning them into smoke)
    curl1_x, curl1_y = _periodic_curl_flow(size, k_low=2.0, k_high=9.0, beta=2.05, seed=7601)
    curl2_x, curl2_y = _periodic_curl_flow(size, k_low=7.0, k_high=24.0, beta=1.90, seed=7602)

    warp_macro_x = xx + curl1_x * 16.0 + curl2_x * 5.0
    warp_macro_y = yy + curl1_y * 16.0 + curl2_y * 5.0
    warp_lg_x = xx + curl1_x * 11.5 + curl2_x * 3.2
    warp_lg_y = yy + curl1_y * 11.5 + curl2_y * 3.2
    warp_md_x = xx + curl1_x * 7.5 + curl2_x * 2.2
    warp_md_y = yy + curl1_y * 7.5 + curl2_y * 2.2
    warp_sm_x = xx + curl1_x * 4.2 + curl2_x * 1.4
    warp_sm_y = yy + curl1_y * 4.2 + curl2_y * 1.4

    # Macro billowy breaking-foam cloud envelope (anisotropically sheared along wind/current)
    macro_raw = _fft_band_field(size, k_low=2.0, k_high=11.0, beta=2.25, seed=7610, wind_dir=wind_dir, aniso=0.32)
    med_raw = _fft_band_field(size, k_low=6.0, k_high=28.0, beta=2.00, seed=7611, wind_dir=wind_dir, aniso=0.22)
    fine_raw = _fft_band_field(size, k_low=18.0, k_high=64.0, beta=1.85, seed=7612)

    macro_w = _periodic_bicubic_sample(macro_raw, warp_macro_x, warp_macro_y)
    med_w = _periodic_bicubic_sample(med_raw, warp_lg_x, warp_lg_y)
    fine_w = _periodic_bicubic_sample(fine_raw, warp_sm_x, warp_sm_y)
    macro_01 = np.clip(0.50 + 0.28 * macro_w + 0.13 * med_w, 0.0, 1.0)

    # Multi-scale organic round/ovoid bubble cavities & curved frothy rims (ZERO straight Voronoi lines)
    cav_xl, rim_xl, _ = _organic_bubble_layer(
        size, 8, 8, seed=7619, r_min=0.38, r_max=0.62, rim_width=0.26, fill_prob=0.84,
        flow_angle_rad=flow_ang, ovoid_stretch=0.24,
    )
    cav_lg, rim_lg, _ = _organic_bubble_layer(
        size, 15, 15, seed=7620, r_min=0.34, r_max=0.58, rim_width=0.24, fill_prob=0.92,
        flow_angle_rad=flow_ang, ovoid_stretch=0.20,
    )
    cav_md, rim_md, dome_md = _organic_bubble_layer(
        size, 28, 28, seed=7621, r_min=0.30, r_max=0.54, rim_width=0.25, fill_prob=0.93,
        flow_angle_rad=flow_ang, ovoid_stretch=0.17,
    )
    cav_sm, rim_sm, dome_sm = _organic_bubble_layer(
        size, 52, 52, seed=7622, r_min=0.26, r_max=0.46, rim_width=0.28, fill_prob=0.90,
        flow_angle_rad=flow_ang, ovoid_stretch=0.14,
    )
    _, _, dome_micro = _organic_bubble_layer(
        size, 80, 80, seed=7623, r_min=0.28, r_max=0.46, rim_width=0.30, fill_prob=0.94,
        flow_angle_rad=flow_ang, ovoid_stretch=0.10,
    )

    # Gently warp each bubble scale along flow so bubbles remain recognizable curved ovoids & rings
    cav_xl_w = _periodic_bicubic_sample(cav_xl, warp_lg_x, warp_lg_y)
    rim_xl_w = _periodic_bicubic_sample(rim_xl, warp_lg_x, warp_lg_y)
    cav_lg_w = _periodic_bicubic_sample(cav_lg, warp_lg_x, warp_lg_y)
    rim_lg_w = _periodic_bicubic_sample(rim_lg, warp_lg_x, warp_lg_y)
    cav_md_w = _periodic_bicubic_sample(cav_md, warp_md_x, warp_md_y)
    rim_md_w = _periodic_bicubic_sample(rim_md, warp_md_x, warp_md_y)
    cav_sm_w = _periodic_bicubic_sample(cav_sm, warp_sm_x, warp_sm_y)
    rim_sm_w = _periodic_bicubic_sample(rim_sm, warp_sm_x, warp_sm_y)
    dome_md_w = _periodic_bicubic_sample(dome_md, warp_md_x, warp_md_y)
    dome_sm_w = _periodic_bicubic_sample(dome_sm, warp_sm_x, warp_sm_y)
    dome_micro_w = _periodic_bicubic_sample(dome_micro, warp_sm_x, warp_sm_y)

    # ------------------------------------------------------------------
    # Channel G: Organic Eroded Lace (distinct curved round/ovoid bubble lace, wide [0, 1] contrast)
    # ------------------------------------------------------------------
    # Multi-scale popped bubble cavities carve dark round/ovoid water holes; bright curved rims form lace bridges
    web_holes = (1.0 - 0.72 * cav_xl_w) * (1.0 - 0.66 * cav_lg_w) * (1.0 - 0.50 * cav_md_w) * (1.0 - 0.24 * cav_sm_w)
    curved_rims = rim_xl_w * 0.34 + rim_lg_w * 0.44 + rim_md_w * 0.36 + rim_sm_w * 0.18
    lace_flow_mod = 0.68 + 0.32 * macro_01 + 0.14 * np.clip(0.5 + 0.35 * med_w, 0.0, 1.0)
    lace_raw = (web_holes * 0.52 + curved_rims * 0.62) * lace_flow_mod + fine_w * 0.035
    # Mild anti-aliasing low-pass keeps bubble edges crisp with smooth mipmaps and compact PNG size
    lace_k = np.fft.fft2(lace_raw.astype(np.float64))
    lace_aa = np.fft.ifft2(lace_k * np.exp(-((k_rad / 108.0) ** 3.0))).real.astype(np.float32)
    p2, p985 = np.percentile(lace_aa, [2.0, 98.5])
    foam_lace = np.clip((lace_aa - p2) / max(float(p985 - p2), 1e-5), 0.0, 1.0).astype(np.float32)

    # ------------------------------------------------------------------
    # Channel R: Dense Creamy Whitecap (soft billowy puffy foam mounds + frothy bubbly margins)
    # ------------------------------------------------------------------
    billow_cloud = macro_01 * 0.68 + np.clip(0.5 + 0.30 * med_w, 0.0, 1.0) * 0.32
    # Gradual billowy dome response (rich creamy mid-tones, NEVER flat binary ink blobs!)
    core_soft = _smoothstep(0.28, 0.84, billow_cloud)
    core_puff = np.power(core_soft, 0.85)
    # Frothy margins chewed organically by round/ovoid bubble cavities & lace bridges
    margin_mask = _smoothstep(0.02, 0.32, core_puff) * (1.0 - _smoothstep(0.55, 0.90, core_puff))
    bubble_bite = 0.56 * cav_lg_w + 0.44 * cav_md_w + 0.24 * cav_sm_w
    creamy_detail = 0.82 + 0.18 * np.clip(0.5 + 0.28 * fine_w + 0.24 * rim_md_w, 0.0, 1.0)
    foam_thick = core_puff * creamy_detail * (1.0 - margin_mask * 0.54 * np.clip(bubble_bite, 0.0, 1.0))
    # Connect strongest lacy foam knots smoothly into creamy cores
    foam_thick = np.clip(
        foam_thick + _smoothstep(0.58, 0.92, foam_lace) * 0.28 * _smoothstep(0.18, 0.54, billow_cloud),
        0.0,
        1.0,
    )
    thick_k_raw = np.fft.fft2(foam_thick.astype(np.float64))
    foam_thick = np.fft.ifft2(thick_k_raw * np.exp(-((k_rad / 92.0) ** 3.0))).real.astype(np.float32)
    pt1, pt99 = np.percentile(foam_thick, [1.5, 99.4])
    foam_thick = np.clip((foam_thick - pt1) / max(float(pt99 - pt1), 1e-5), 0.0, 1.0).astype(np.float32)

    # ------------------------------------------------------------------
    # Channel B: Subsurface Aerated Bubble Cloud (soft swirling clouds extending wider than R)
    # ------------------------------------------------------------------
    sub_turb = _fft_band_field(size, k_low=2.0, k_high=14.0, beta=2.30, seed=7630, wind_dir=wind_dir, aniso=0.46)
    sub_plume = _fft_band_field(size, k_low=4.5, k_high=22.0, beta=2.20, seed=7631, wind_dir=wind_dir, aniso=0.52)
    sub_w1 = _periodic_bicubic_sample(sub_turb, warp_macro_x + curl1_x * 10.0, warp_macro_y + curl1_y * 10.0)
    sub_w2 = _periodic_bicubic_sample(sub_plume, warp_lg_x, warp_lg_y)

    # Wide soft underwater halo around creamy cores via FFT Gaussian dilation
    thick_k = np.fft.fft2(foam_thick.astype(np.float64))
    thick_halo = np.fft.ifft2(thick_k * np.exp(-((k_rad / 10.5) ** 2))).real.astype(np.float32)
    thick_halo = np.clip(thick_halo * 1.48, 0.0, 1.0)

    sub_clouds = np.clip(0.50 + 0.28 * sub_w1 + 0.16 * sub_w2, 0.0, 1.0)
    foam_sub = np.clip(thick_halo * 0.52 + sub_clouds * 0.56 - 0.10, 0.0, 1.0)
    sub_k = np.fft.fft2(foam_sub.astype(np.float64))
    foam_sub = np.fft.ifft2(sub_k * np.exp(-((k_rad / 38.0) ** 2.6))).real.astype(np.float32)
    ps1, ps99 = np.percentile(foam_sub, [1.5, 99.0])
    foam_sub = np.clip((foam_sub - ps1) / max(float(ps99 - ps1), 1e-5), 0.0, 1.0).astype(np.float32)

    # ------------------------------------------------------------------
    # Channel A: Micro-Bubbles & Foam Thickness Height (aligned with R & G for dFdx/dFdy bevels)
    # ------------------------------------------------------------------
    thick_mound = np.fft.ifft2(thick_k * np.exp(-((k_rad / 28.0) ** 2.4))).real.astype(np.float32)
    thick_mound = np.clip(thick_mound, 0.0, 1.0)
    lace_k2 = np.fft.fft2(foam_lace.astype(np.float64))
    lace_relief = np.fft.ifft2(lace_k2 * np.exp(-((k_rad / 72.0) ** 2.6))).real.astype(np.float32)
    lace_relief = np.clip(lace_relief, 0.0, 1.0)

    # Raised 3D pillowy mounds under R + medium ridges along G lace strands
    base_height = np.clip(thick_mound * 0.52 + lace_relief * 0.44 + foam_thick * 0.12, 0.0, 1.0)
    micro_bubbles = dome_micro_w * 0.48 + dome_sm_w * 0.34 + dome_md_w * 0.18
    foam_presence = _smoothstep(0.05, 0.32, np.maximum(foam_thick, foam_lace * 0.90))
    foam_height = np.clip(
        base_height * (0.72 + 0.34 * micro_bubbles) + micro_bubbles * 0.18 * foam_presence,
        0.0,
        1.0,
    )
    fh_k = np.fft.fft2(foam_height.astype(np.float64))
    foam_height = np.fft.ifft2(fh_k * np.exp(-((k_rad / 102.0) ** 3.0))).real.astype(np.float32)
    ph1, ph99 = np.percentile(foam_height, [1.5, 99.2])
    foam_height = np.clip((foam_height - ph1) / max(float(ph99 - ph1), 1e-5), 0.0, 1.0).astype(np.float32)

    rgba = np.stack([foam_thick, foam_lace, foam_sub, foam_height], axis=-1)
    return np.clip(rgba * 255.0 + 0.5, 0, 255).astype(np.uint8)


def _gen_ocean_spray_puff_rgba(size: int = 512) -> np.ndarray:
    """
    Synthesizes 512x512 RGBA radial-soft sea-spray mist & flying droplet sheet.
    Fades smoothly to strictly alpha = 0 well before all 4 borders (zero square edges).
    """
    lin = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    yy, xx = np.meshgrid(lin, lin, indexing="ij")
    rr = np.hypot(xx, yy)

    # Gentle organic curl warp so sea-spray reads as airy billowing mist (not swirly smoke)
    cx, cy = _periodic_curl_flow(size, k_low=2.0, k_high=10.0, beta=2.1, seed=7701)
    px_y, px_x = np.meshgrid(np.arange(size, dtype=np.float32), np.arange(size, dtype=np.float32), indexing="ij")
    w_x = px_x + cx * 9.5
    w_y = px_y + cy * 9.5

    n_cloud = _fft_band_field(size, k_low=2.0, k_high=12.0, beta=2.25, seed=7702)
    n_wisp = _fft_band_field(size, k_low=5.0, k_high=30.0, beta=2.00, seed=7703)
    n_fine = _fft_band_field(size, k_low=14.0, k_high=64.0, beta=1.90, seed=7704)

    cloud_w = _periodic_bicubic_sample(n_cloud, w_x, w_y)
    wisp_w = _periodic_bicubic_sample(n_wisp, w_x, w_y)
    fine_w = _periodic_bicubic_sample(n_fine, px_x + cx * 4.5, px_y + cy * 4.5)
    mist_tex = np.clip(0.58 + 0.22 * cloud_w + 0.14 * wisp_w + 0.06 * fine_w, 0.0, 1.0)

    # Asymmetric cluster of soft billowy sea-spray mist puffs
    lobes = [
        (0.00,  0.01, 0.45, 0.88),
        (-0.17, -0.05, 0.35, 0.68),
        (0.19, -0.07, 0.33, 0.66),
        (-0.09,  0.16, 0.31, 0.60),
        (0.14,  0.14, 0.29, 0.56),
        (0.02, -0.19, 0.28, 0.54),
    ]
    puff_env = np.zeros((size, size), dtype=np.float32)
    for lx, ly, lrad, lamp in lobes:
        d = np.hypot(xx - lx, yy - ly) / lrad
        puff_env += lamp * np.exp(-(d * d) * 1.48)
    puff_env = np.clip(puff_env / 1.44, 0.0, 1.0)

    # Billowing airy mist core alpha (soft wispy edges, never a flat circle)
    mist_alpha = puff_env * (0.46 + 0.72 * mist_tex) * _smoothstep(0.14, 0.58, puff_env + mist_tex * 0.34)
    mist_alpha = np.clip(mist_alpha * 0.84, 0.0, 0.86)

    # Scattered crisp fine water droplets & micro-flecks flying outward from the mist core
    rng = np.random.default_rng(7710)
    droplets = np.zeros((size, size), dtype=np.float32)
    num_drops = 115
    for i in range(num_drops):
        ang = float(rng.uniform(0.0, 2.0 * math.pi))
        # Concentrate droplets around the bursting spray rim (0.14..0.74), strictly inside 0.78
        dist = float(0.14 + 0.60 * (rng.random() ** 0.68))
        dx = math.cos(ang) * dist
        dy = math.sin(ang) * dist
        # Mix of crisp tiny micro-flecks (1.4px..3px) and occasional splash drops (3.5px..5.5px)
        is_fine = (i % 3 != 0)
        dr = float(rng.uniform(0.0055, 0.0115) if is_fine else rng.uniform(0.012, 0.020)) * (1.0 - 0.28 * dist)
        elong = float(rng.uniform(1.0, 1.55))
        ca, sa = math.cos(ang), math.sin(ang)
        rx = (xx - dx) * ca + (yy - dy) * sa
        ry = -(xx - dx) * sa + (yy - dy) * ca
        du = np.sqrt((rx / (dr * elong)) ** 2 + (ry / dr) ** 2)
        amp = float(rng.uniform(0.55, 0.95)) * (1.0 - 0.30 * dist)
        drop_blob = (1.0 - _smoothstep(0.32, 1.0, du)) * amp
        droplets = np.maximum(droplets, drop_blob)

    # Strict radial border guard -> guaranteed alpha == 0 for r >= 0.84 (38+ px margin on all 4 borders!)
    border_guard = 1.0 - _smoothstep(0.56, 0.84, rr)
    alpha = np.clip(np.maximum(mist_alpha, droplets * 0.94) * border_guard, 0.0, 1.0)
    alpha = np.where(rr >= 0.84, 0.0, alpha)

    # Soft volumetric sea-spray RGB (luminous mist core & glistening white droplets, never dark behind alpha)
    shade = np.clip(0.58 - 0.22 * yy + 0.18 * mist_tex + 0.20 * droplets, 0.0, 1.0)
    rgb = lerp_rgb((0.85, 0.92, 0.968), (0.98, 0.992, 1.0), shade)

    rgba = np.concatenate([
        np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8),
        np.clip(alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)[..., None],
    ], axis=-1)
    return rgba


# ==============================================================================
# OCEAN NORMAL MAP, 4-CHANNEL FOAM ATLAS, SPRAY PUFF & SOFT V-WAKE TEXTURE
# ==============================================================================

def gen_ocean_and_wake_textures(include_wake: bool = True) -> None:
    # 19. ocean_normal.png (1024x1024 RGB seamless FFT Phillips/JONSWAP + capillary ripples)
    ocean_norm = _gen_ocean_normal_fft(1024)
    save_u8_rgb("ocean_normal.png", ocean_norm, compress_level=9)
    print("  [OCEAN] ocean_normal.png (1024x1024 RGB seamless FFT Phillips/JONSWAP normal map)")

    # 20. ocean_foam.png (1024x1024 RGBA 4-channel organic sea foam atlas)
    ocean_foam_rgba = _gen_ocean_foam_rgba(1024)
    save_u8_rgba("ocean_foam.png", ocean_foam_rgba, compress_level=9)
    print("  [OCEAN] ocean_foam.png (1024x1024 RGBA seamless 4-channel foam atlas: R=thick G=lace B=sub A=height)")

    # 21. ocean_spray_puff.png (512x512 RGBA radial-soft mist & flying droplets)
    spray_rgba = _gen_ocean_spray_puff_rgba(512)
    save_u8_rgba("ocean_spray_puff.png", spray_rgba, compress_level=9)
    print("  [OCEAN] ocean_spray_puff.png (512x512 RGBA radial-soft mist & droplet spray sheet)")

    if not include_wake:
        return

    # 22. wake_v_foam.png — Soft feathery V-shaped Kelvin wake + stern propeller wash (RGBA transparent!)
    S = 512
    u = np.linspace(0.0, 1.0, S, dtype=np.float32)
    v = np.linspace(0.0, 1.0, S, dtype=np.float32)  # v=0 near stern, v=1 far trailing end
    vv, uu = np.meshgrid(v, u, indexing="ij")
    dx = np.abs(uu - 0.5) * 2.0  # 0 at centerline, 1 at left/right edge

    # V-arms spread outward from dx=0.06 at v=0.05 to dx=0.82 at v=0.92
    arm_center = 0.06 + vv * 0.78
    arm_width = 0.065 + vv * 0.135
    v_arms = np.exp(-((dx - arm_center) / arm_width) ** 2)
    # Central turbulent propeller rooster-tail wash fading cleanly backward
    prop_wash = np.exp(-(dx / (0.14 + vv * 0.16)) ** 2) * np.clip(1.0 - vv * 1.15, 0.0, 1.0)
    # Smooth fade-in at bow/stern entry (v=0..0.10) & fade-out at tail (v=0.45..1.0) and side edges
    v_fade = np.clip(vv / 0.10, 0.0, 1.0) * np.clip((1.0 - vv) / 0.55, 0.0, 1.0) ** 1.25
    side_fade = np.clip((1.0 - dx) / 0.14, 0.0, 1.0)

    # Organic foam breakup using downsampled 512x512 organic foam lace channel
    foam_512 = ocean_foam_rgba[::2, ::2, 1].astype(np.float32) / 255.0
    w_noise = fbm_tileable(S, 10, 14, 4, 0.55, 2201)
    w_lace = np.clip(foam_512 * 0.55 + w_noise * 0.45, 0.0, 1.0)

    alpha = np.clip((v_arms * 0.88 + prop_wash * 0.92) * v_fade * side_fade * (0.48 + 0.72 * w_lace), 0.0, 1.0)
    # Slight turquoise tint at faint wake edges, bright aerated white at dense core
    rgb = lerp_rgb((0.76, 0.93, 0.96), (0.97, 0.99, 1.0), np.clip(alpha * 1.4, 0.0, 1.0))
    rgba = np.concatenate([
        np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8),
        np.clip(alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)[..., None],
    ], axis=-1)
    save_u8_rgba("wake_v_foam.png", rgba, compress_level=9)
    print("  [OCEAN] wake_v_foam.png (512x512 RGBA soft feathery Kelvin V-wake)")


# ==============================================================================
# NATIONAL FLAG (EXACT 2:3), NATIONAL EMBLEM & VIETNAMESE SIGNAGE PLAQUES
# ==============================================================================

def star_polygon(cx: float, cy: float, r_outer: float) -> list[tuple[float, float]]:
    """Mathematically exact 5-pointed star (Vietnam National Flag golden ratio inner radius)."""
    r_inner = r_outer * math.sin(math.radians(18.0)) / math.sin(math.radians(126.0))
    pts = []
    for i in range(10):
        ang = math.radians(-90.0 + i * 36.0)
        r = r_outer if (i % 2 == 0) else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def gen_vietnam_flag() -> None:
    """Exact 3:2 Vietnam National Flag (600x400) with official crimson #DA251D, golden star #FFDE00 & subtle cloth weave."""
    W, H = 600, 400
    # Render 2x supersampled for razor-sharp star edges
    img = Image.new("RGB", (W * 2, H * 2), (212, 32, 26))
    draw = ImageDraw.Draw(img)
    # Official Vietnam flag spec: star outer radius = 3/5 of half-height = 0.30 * H (diameter = 0.60 * H)
    pts = star_polygon(W, H, 0.30 * (H * 2))
    draw.polygon(pts, fill=(250, 218, 18))
    img = img.resize((W, H), Image.Resampling.LANCZOS)

    # Subtle woven fabric fold/thread sheen
    arr = np.asarray(img, dtype=np.float32) / 255.0
    yy, xx = np.meshgrid(np.arange(H, dtype=np.float32), np.arange(W, dtype=np.float32), indexing="ij")
    weave = 1.0 + 0.025 * np.sin(xx * 1.4) * np.cos(yy * 1.4) + 0.045 * np.sin(xx / W * 3.0 * math.pi + yy / H * 0.8)
    arr = np.clip(arr * weave[..., None], 0.0, 1.0)
    save_rgb("vn_flag.png", arr)
    print("  [DECAL] vn_flag.png (600x400 exact 3:2 Vietnam National Flag)")


def draw_national_emblem_on(draw: ImageDraw.ImageDraw, cx: float, cy: float, radius: float) -> None:
    """Draws a crisp, recognizable Socialist Republic of Vietnam National Emblem (Quốc Huy)."""
    # Outer golden ring & crimson disc
    r_disc = radius * 0.82
    draw.ellipse((cx - r_disc, cy - r_disc, cx + r_disc, cy + r_disc), fill=(198, 24, 20), outline=(238, 190, 28), width=max(3, int(radius * 0.045)))

    # Golden cogwheel at lower center
    cog_cy = cy + radius * 0.44
    cog_r = radius * 0.23
    for ti in range(10):
        ang = math.radians(-165.0 + ti * (150.0 / 9.0))
        x1 = cx + math.cos(ang) * (cog_r * 0.82)
        y1 = cog_cy + math.sin(ang) * (cog_r * 0.82)
        x2 = cx + math.cos(ang) * (cog_r * 1.18)
        y2 = cog_cy + math.sin(ang) * (cog_r * 1.18)
        draw.line((x1, y1, x2, y2), fill=(242, 196, 32), width=max(3, int(radius * 0.065)))
    draw.ellipse((cx - cog_r, cog_cy - cog_r, cx + cog_r, cog_cy + cog_r), fill=(242, 196, 32))
    draw.ellipse((cx - cog_r * 0.45, cog_cy - cog_r * 0.45, cx + cog_r * 0.45, cog_cy + cog_r * 0.45), fill=(198, 24, 20))

    # Twin symmetrical golden rice stalks framing the circular emblem
    for side in (-1.0, 1.0):
        pts_stalk = []
        for k in range(16):
            t = k / 15.0
            ang = math.radians(108.0 - t * 172.0)  # bottom -> outer curve -> near top
            rr = radius * (0.86 + 0.04 * math.sin(t * math.pi))
            px = cx + side * math.cos(ang) * rr
            py = cy + math.sin(ang) * rr
            pts_stalk.append((px, py))
            # Golden rice grains flanking stalk
            if 1 <= k <= 14:
                gr = radius * 0.075
                draw.ellipse((px - gr, py - gr * 0.65, px + gr, py + gr * 0.65), fill=(246, 204, 38), outline=(176, 128, 12), width=1)
        draw.line(pts_stalk, fill=(230, 180, 24), width=max(2, int(radius * 0.035)))

    # Centered 5-pointed golden star in upper crimson field
    draw.polygon(star_polygon(cx, cy - radius * 0.14, radius * 0.40), fill=(252, 222, 24))

    # Red scroll banner wrapping base
    bw, bh = radius * 0.96, radius * 0.24
    by = cy + radius * 0.68
    draw.rounded_rectangle((cx - bw * 0.5, by - bh * 0.5, cx + bw * 0.5, by + bh * 0.5), radius=int(bh * 0.3), fill=(192, 22, 18), outline=(242, 196, 32), width=max(2, int(radius * 0.03)))


def gen_national_emblem() -> None:
    S = 512
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw_national_emblem_on(draw, S, S, S * 0.88)
    img = img.resize((S, S), Image.Resampling.LANCZOS)
    img.save(os.path.join(OUT_DIR, "national_emblem.png"), optimize=True)
    print("  [DECAL] national_emblem.png (512x512 RGBA Quốc Huy Việt Nam)")


def _draw_centered_text(draw: ImageDraw.ImageDraw, cx: float, cy: float, text: str, font: ImageFont.FreeTypeFont, fill: tuple, shadow: tuple = (70, 8, 8)) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    tx = cx - tw * 0.5 - bbox[0]
    ty = cy - th * 0.5 - bbox[1]
    draw.text((tx + 2, ty + 2), text, font=font, fill=shadow)
    draw.text((tx, ty), text, font=font, fill=fill)


def gen_vietnamese_signage() -> None:
    # 1. Bia Cột Mốc Chủ Quyền (512x1024)
    W, H = 512, 1024
    img = Image.new("RGB", (W, H), (174, 22, 18))
    draw = ImageDraw.Draw(img)
    # Ornate double golden border
    draw.rectangle((14, 14, W - 15, H - 15), outline=(238, 196, 44), width=8)
    draw.rectangle((30, 30, W - 31, H - 31), outline=(238, 196, 44), width=3)

    draw_national_emblem_on(draw, W * 0.5, 175, 110)

    f_title = ImageFont.truetype(FONT_SERIF_BOLD, 34)
    f_big = ImageFont.truetype(FONT_BOLD, 42)
    f_med = ImageFont.truetype(FONT_BOLD, 31)
    f_coord = ImageFont.truetype(FONT_BOLD, 28)
    f_small = ImageFont.truetype(FONT_BOLD, 23)

    gold = (252, 220, 48)
    white_gold = (252, 244, 206)

    _draw_centered_text(draw, W * 0.5, 342, "CỘNG HÒA XÃ HỘI CHỦ NGHĨA", f_small, white_gold)
    _draw_centered_text(draw, W * 0.5, 382, "VIỆT NAM", f_title, gold)
    draw.line((76, 422, W - 76, 422), fill=gold, width=3)

    _draw_centered_text(draw, W * 0.5, 482, "QUẦN ĐẢO TRƯỜNG SA", f_med, gold)
    _draw_centered_text(draw, W * 0.5, 558, "ĐẢO TRƯỜNG SA", f_big, (255, 232, 66))
    draw.line((96, 616, W - 96, 616), fill=gold, width=3)

    _draw_centered_text(draw, W * 0.5, 686, "VĨ ĐỘ:  08°38'30\" BẮC", f_coord, white_gold)
    _draw_centered_text(draw, W * 0.5, 748, "KINH ĐỘ: 111°55'55\" ĐÔNG", f_coord, white_gold)

    draw.line((96, 816, W - 96, 816), fill=gold, width=3)
    _draw_centered_text(draw, W * 0.5, 872, "CHỦ QUYỀN THIÊNG LIÊNG", f_small, gold)
    _draw_centered_text(draw, W * 0.5, 912, "CỦA TỔ QUỐC VIỆT NAM", f_small, gold)
    img.save(os.path.join(OUT_DIR, "sign_sovereignty_stele.png"), optimize=True)
    print("  [SIGN] sign_sovereignty_stele.png (512x1024)")

    # Helper for 1024x256 horizontal naval signboards
    def make_banner(filename: str, line1: str, line2: str, bg: tuple, border: tuple, fg1: tuple, fg2: tuple) -> None:
        bw, bh = 1024, 256
        im = Image.new("RGB", (bw, bh), bg)
        dr = ImageDraw.Draw(im)
        dr.rectangle((10, 10, bw - 11, bh - 11), outline=border, width=7)
        dr.rectangle((24, 24, bw - 25, bh - 25), outline=border, width=2)
        # Small golden star crests left & right
        dr.polygon(star_polygon(82, bh * 0.5, 34), fill=border)
        dr.polygon(star_polygon(bw - 82, bh * 0.5, 34), fill=border)
        f1 = ImageFont.truetype(FONT_BOLD, 46)
        f2 = ImageFont.truetype(FONT_BOLD, 27)
        _draw_centered_text(dr, bw * 0.5, 96, line1, f1, fg1)
        _draw_centered_text(dr, bw * 0.5, 172, line2, f2, fg2)
        im.save(os.path.join(OUT_DIR, filename), optimize=True)
        print(f"  [SIGN] {filename} ({bw}x{bh})")

    crimson = (168, 22, 18)
    navy_bg = (18, 48, 86)
    gold = (252, 218, 44)
    cream = (250, 244, 218)

    make_banner(
        "sign_command_hq.png",
        "BAN CHỈ HUY ĐẢO TRƯỜNG SA",
        "VÙNG 4 HẢI QUÂN · QUÂN ĐỘI NHÂN DÂN VIỆT NAM",
        crimson, gold, gold, cream,
    )
    make_banner(
        "sign_brigade_147.png",
        "LỮ ĐOÀN HẢI QUÂN ĐÁNH BỘ 147",
        "TRUNG THÀNH · DŨNG CẢM · SẴN SÀNG CHIẾN ĐẤU",
        crimson, gold, gold, cream,
    )
    make_banner(
        "sign_mainland_port.png",
        "CẢNG KHÁCH & BƯU CỤC TRƯỜNG SA",
        "TUYẾN TÀU TIẾP TẾ ĐẤT LIỀN HQ-561",
        navy_bg, gold, cream, gold,
    )
    make_banner(
        "sign_dk1_15.png",
        "NHÀ GIÀN DK1/15",
        "CÒN NGƯỜI CÒN NHÀ GIÀN · VỮNG CHẮC BIỂN ĐÔNG",
        crimson, gold, gold, cream,
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Truong Sa Commander Seamless PBR & AAA Ocean Texture Atlas Generator"
    )
    parser.add_argument(
        "--ocean-only",
        action="store_true",
        help="Regenerate ONLY the AAA ocean texture atlas (ocean_normal.png, ocean_foam.png, ocean_spray_puff.png)",
    )
    args = parser.parse_args()

    ensure_dir(OUT_DIR)
    if args.ocean_only:
        print(f"Generating v7.5.0 Wave 1 AAA Ocean Texture Atlas (--ocean-only) in {OUT_DIR} ...")
        gen_ocean_and_wake_textures(include_wake=False)
        ocean_files = ("ocean_normal.png", "ocean_foam.png", "ocean_spray_puff.png")
        ocean_bytes = sum(os.path.getsize(os.path.join(OUT_DIR, f)) for f in ocean_files)
        print(f"DONE (ocean-only): {len(ocean_files)} PNG textures generated, total = {ocean_bytes / (1024 * 1024):.2f} MB")
        return

    print(f"Generating V2.0 Phase 2 PBR + v7.5.0 Ocean texture library in {OUT_DIR} ...")
    gen_all_pbr_materials()
    gen_ocean_and_wake_textures(include_wake=True)
    gen_vietnam_flag()
    gen_national_emblem()
    gen_vietnamese_signage()

    total_bytes = sum(
        os.path.getsize(os.path.join(OUT_DIR, f))
        for f in os.listdir(OUT_DIR)
        if f.endswith(".png")
    )
    png_count = sum(1 for f in os.listdir(OUT_DIR) if f.endswith(".png"))
    print(f"DONE: {png_count} PNG textures generated, total disk size = {total_bytes / (1024 * 1024):.2f} MB")


if __name__ == "__main__":
    main()
