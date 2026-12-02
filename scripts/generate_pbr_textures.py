#!/usr/bin/env python3
"""
V2.0 Phase 2 — High-Quality Seamless PBR Texture & Vietnamese Signage Generator
Generates 18 seamless 512x512 PBR material sets (Albedo + Sobel Normal + Roughness),
ocean normal/foam/V-wake textures, exact 2:3 Vietnam National Flag, National Emblem,
and high-resolution Vietnamese architectural plaques into assets/textures/.

All tiled textures are strictly periodic (toroidal wrapping = zero visible seams).
Normal maps follow Godot 4 OpenGL tangent-space convention (+X right, +Y up in image).
"""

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


def save_u8_rgb(name: str, u8: np.ndarray) -> None:
    Image.fromarray(u8, mode="RGB").save(os.path.join(OUT_DIR, name), optimize=True)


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
# OCEAN NORMAL MAP, LACY FOAM TEXTURE & SOFT V-WAKE TEXTURE
# ==============================================================================

def gen_ocean_and_wake_textures() -> None:
    S = 512
    # 19. ocean_normal.png — Strictly periodic multi-directional capillary ripple spectrum (FFT-like sum of periodic waves!)
    y = np.linspace(0.0, 2.0 * math.pi, S, endpoint=False, dtype=np.float32)
    x = np.linspace(0.0, 2.0 * math.pi, S, endpoint=False, dtype=np.float32)
    yy, xx = np.meshgrid(y, x, indexing="ij")

    rng = np.random.default_rng(2026)
    h = np.zeros((S, S), dtype=np.float32)
    # 36 integer-frequency periodic wavelets across multiple scales -> mathematically 100% seamless & organic!
    for _ in range(36):
        kx = int(rng.integers(-18, 19))
        ky = int(rng.integers(-18, 19))
        if kx == 0 and ky == 0:
            continue
        kmag = math.hypot(kx, ky)
        if kmag < 2.0 or kmag > 22.0:
            continue
        amp = 1.0 / (kmag ** 1.38)
        ph = float(rng.uniform(0.0, 2.0 * math.pi))
        # Slightly sharp trocoidal wave crests (sin + 0.22*cos(2x))
        arg = kx * xx + ky * yy + ph
        h += amp * (np.sin(arg) + 0.22 * np.cos(2.0 * arg))
    # Add fine capillary fBm detail
    h = (h - h.min()) / (h.max() - h.min() + 1e-6)
    h = h * 0.78 + fbm_tileable(S, 16, 16, 4, 0.55, 2027) * 0.22
    ocean_norm = height_to_normal_opengl(h, strength=4.2)
    save_u8_rgb("ocean_normal.png", ocean_norm)
    print("  [OCEAN] ocean_normal.png (512x512 seamless capillary wave normal map)")

    # 20. ocean_foam.png — Lacy bubbly cellular sea-foam mask (seamless grayscale)
    d1_a, edge_a, _ = worley_tileable(S, 10, 10, 2101)
    d1_b, edge_b, _ = worley_tileable(S, 24, 24, 2102)
    n_f = fbm_tileable(S, 12, 12, 4, 0.55, 2103)
    lace_a = np.clip(1.0 - edge_a / 0.16, 0.0, 1.0)
    lace_b = np.clip(1.0 - edge_b / 0.22, 0.0, 1.0)
    foam = np.clip(lace_a * 0.55 + lace_b * 0.45 + (n_f - 0.45) * 0.55, 0.0, 1.0)
    save_gray("ocean_foam.png", foam)
    print("  [OCEAN] ocean_foam.png (512x512 seamless cellular sea foam)")

    # 21. wake_v_foam.png — Soft feathery V-shaped Kelvin wake + stern propeller wash (RGBA transparent!)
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

    # Organic foam breakup noise
    w_noise = fbm_tileable(S, 10, 14, 4, 0.55, 2201)
    w_lace = np.clip(foam * 0.55 + w_noise * 0.45, 0.0, 1.0)

    alpha = np.clip((v_arms * 0.88 + prop_wash * 0.92) * v_fade * side_fade * (0.48 + 0.72 * w_lace), 0.0, 1.0)
    # Slight turquoise tint at faint wake edges, bright aerated white at dense core
    rgb = lerp_rgb((0.76, 0.93, 0.96), (0.97, 0.99, 1.0), np.clip(alpha * 1.4, 0.0, 1.0))
    rgba = np.concatenate([
        np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8),
        np.clip(alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)[..., None],
    ], axis=-1)
    Image.fromarray(rgba, mode="RGBA").save(os.path.join(OUT_DIR, "wake_v_foam.png"), optimize=True)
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
    ensure_dir(OUT_DIR)
    print(f"Generating V2.0 Phase 2 PBR texture library in {OUT_DIR} ...")
    gen_all_pbr_materials()
    gen_ocean_and_wake_textures()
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
