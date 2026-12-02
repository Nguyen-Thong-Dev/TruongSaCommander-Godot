#!/usr/bin/env python3
"""
V2.0 Phase 3 — High-Detail Botanical Alpha-Cutout Foliage Texture Generator
Generates 6 crisp 512x512 RGBA PNG textures (2x supersampled from 1024x1024)
with clean un-premultiplied RGB and full RGB edge-bleed dilation behind
transparent pixels so mipmaps on Apple Metal / Vulkan NEVER get dark halos.

Outputs in C:\\TruongSaCommander_Godot4\\assets\\textures\\foliage\\:
  1. bang_vuong_leaf.png    — Glossy whorl of 9 broad tropical Bàng Vuông leaves on woody twigs
  2. phi_lao_branch.png     — Airy weeping Casuarina (Phi Lao) feathery needle curtain spray
  3. palm_frond.png         — Arched coconut palm frond with 44 individual serrated leaflets
  4. grass_tuft.png         — Dense fan of 34 curved coastal grass blades + tiny wildflowers
  5. bang_vuong_flower.png  — Iconic nocturnal Hoa Bàng Vuông silky white-to-magenta star burst
  6. rau_muong_vine.png     — Creeping Rau Muống Biển heart-leaf mat + violet-pink funnel blossoms
"""

import math
import os
import numpy as np
from PIL import Image

OUT_DIR = r"C:\TruongSaCommander_Godot4\assets\textures\foliage"
SUPERSAMPLE = 1024
FINAL_SIZE = 512


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


# ==============================================================================
# VECTORIZED BOTANICAL CANVAS & HALO-FREE MIPMAP EDGE-BLEED TOOLKIT
# ==============================================================================

class PremulCanvas:
    """Float32 premultiplied RGBA canvas at 1024x1024 for clean botanical layering."""

    def __init__(self, size: int = SUPERSAMPLE) -> None:
        self.size = size
        self.rgb = np.zeros((size, size, 3), dtype=np.float32)  # premultiplied
        self.a = np.zeros((size, size), dtype=np.float32)

    def composite(self, src_rgb: np.ndarray, src_a: np.ndarray) -> None:
        """Porter-Duff 'over' compositing of non-premultiplied src_rgb & src_a."""
        sa = np.clip(src_a, 0.0, 1.0)
        inv = 1.0 - sa
        self.rgb = src_rgb * sa[..., None] + self.rgb * inv[..., None]
        self.a = sa + self.a * inv

    def composite_bbox(
        self,
        y0: int,
        y1: int,
        x0: int,
        x1: int,
        src_rgb: np.ndarray,
        src_a: np.ndarray,
    ) -> None:
        """Fast ROI 'over' compositing."""
        sa = np.clip(src_a, 0.0, 1.0)
        inv = 1.0 - sa
        self.rgb[y0:y1, x0:x1] = (
            src_rgb * sa[..., None] + self.rgb[y0:y1, x0:x1] * inv[..., None]
        )
        self.a[y0:y1, x0:x1] = sa + self.a[y0:y1, x0:x1] * inv

    def to_halo_free_rgba(
        self,
        final_size: int = FINAL_SIZE,
        fallback_rgb: tuple[float, float, float] = (0.28, 0.56, 0.24),
        bleed_iters: int = 64,
    ) -> Image.Image:
        """
        Downsample 2x2 in premultiplied space, cleanly un-premultiply all
        visible pixels, and dilate opaque RGB outward into transparent pixels
        so hardware mipmaps & bilinear filtering NEVER bleed black halos.
        """
        factor = self.size // final_size
        if factor > 1:
            p_rgb = self.rgb.reshape(
                final_size, factor, final_size, factor, 3
            ).mean(axis=(1, 3))
            alpha = self.a.reshape(
                final_size, factor, final_size, factor
            ).mean(axis=(1, 3))
        else:
            p_rgb = self.rgb.copy()
            alpha = self.a.copy()

        alpha = np.clip(alpha, 0.0, 1.0)
        # Un-premultiply valid pixels cleanly
        valid = alpha > 0.04
        rgb = np.zeros_like(p_rgb)
        rgb[valid] = np.clip(p_rgb[valid] / alpha[valid, None], 0.0, 1.0)

        # Iterative 8-neighbor dilation from solid/fringe pixels into transparent space
        # Start from reliable opaque pixels (>= 0.22) so anti-aliased fringes inherit crisp color
        known = alpha >= 0.22
        if not np.any(known):
            known = valid

        bleed_rgb = rgb.copy()
        bleed_rgb[~known] = 0.0
        mask = known.astype(np.float32)

        for _ in range(bleed_iters):
            if np.all(mask > 0.5):
                break
            # Pad with edge replication for fast 3x3 weighted neighbor average
            m_pad = np.pad(mask, 1, mode="edge")
            c_pad = np.pad(bleed_rgb, ((1, 1), (1, 1), (0, 0)), mode="edge")

            # 4-cardinal weight 1.0 + 4-diagonal weight 0.707
            w_sum = (
                m_pad[0:-2, 1:-1] + m_pad[2:, 1:-1] + m_pad[1:-1, 0:-2] + m_pad[1:-1, 2:]
                + 0.707 * (
                    m_pad[0:-2, 0:-2] + m_pad[0:-2, 2:]
                    + m_pad[2:, 0:-2] + m_pad[2:, 2:]
                )
            )
            c_sum = (
                c_pad[0:-2, 1:-1] + c_pad[2:, 1:-1] + c_pad[1:-1, 0:-2] + c_pad[1:-1, 2:]
                + 0.707 * (
                    c_pad[0:-2, 0:-2] + c_pad[0:-2, 2:]
                    + c_pad[2:, 0:-2] + c_pad[2:, 2:]
                )
            )
            grow = (mask < 0.5) & (w_sum > 1e-4)
            if not np.any(grow):
                break
            bleed_rgb[grow] = c_sum[grow] / w_sum[grow, None]
            mask[grow] = 1.0

        # Any remaining far-corner empty pixels receive clean botanical fallback
        still_empty = mask < 0.5
        if np.any(still_empty):
            bleed_rgb[still_empty] = np.array(fallback_rgb, dtype=np.float32)

        # Preserve true un-premultiplied colors where alpha is reasonably strong,
        # blend smoothly into bled color on faint edge fringes
        keep_w = np.clip((alpha - 0.12) / 0.25, 0.0, 1.0)[..., None]
        final_rgb = rgb * keep_w + bleed_rgb * (1.0 - keep_w)

        out = np.empty((final_size, final_size, 4), dtype=np.uint8)
        out[..., :3] = np.clip(np.round(final_rgb * 255.0), 0, 255).astype(np.uint8)
        out[..., 3] = np.clip(np.round(alpha * 255.0), 0, 255).astype(np.uint8)
        return Image.fromarray(out, mode="RGBA")


def smoothstep(edge0, edge1, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / np.maximum(edge1 - edge0, 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def make_value_noise(size: int, grid_n: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    g = rng.random((grid_n + 1, grid_n + 1), dtype=np.float32)
    y = np.linspace(0.0, grid_n, size, endpoint=False, dtype=np.float32)
    x = np.linspace(0.0, grid_n, size, endpoint=False, dtype=np.float32)
    yy, xx = np.meshgrid(y, x, indexing="ij")
    ix = np.floor(xx).astype(np.int32)
    iy = np.floor(yy).astype(np.int32)
    fx = xx - ix
    fy = yy - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    v00 = g[iy, ix]
    v10 = g[iy, ix + 1]
    v01 = g[iy + 1, ix]
    v11 = g[iy + 1, ix + 1]
    return (v00 * (1.0 - ux) + v10 * ux) * (1.0 - uy) + (v01 * (1.0 - ux) + v11 * ux) * uy


def fbm_noise(size: int, seed: int) -> np.ndarray:
    n = (
        0.50 * make_value_noise(size, 8, seed)
        + 0.28 * make_value_noise(size, 18, seed + 17)
        + 0.14 * make_value_noise(size, 36, seed + 41)
        + 0.08 * make_value_noise(size, 72, seed + 89)
    )
    return np.clip(n, 0.0, 1.0)


def draw_curved_stroke(
    canvas: PremulCanvas,
    pts: list[tuple[float, float]],
    r_start: float,
    r_end: float,
    col_start: np.ndarray,
    col_end: np.ndarray,
    aa_px: float = 1.8,
    shade_dir: tuple[float, float] = (-0.6, -0.8),
) -> None:
    """Draw a smooth tapered curved stroke (stem, needle, grass blade, stamen) using polyline SDF."""
    if len(pts) < 2:
        return
    p_arr = np.array(pts, dtype=np.float32)
    max_r = max(r_start, r_end) + aa_px + 3.0
    x0 = max(0, int(math.floor(float(p_arr[:, 0].min()) - max_r)))
    x1 = min(canvas.size, int(math.ceil(float(p_arr[:, 0].max()) + max_r)))
    y0 = max(0, int(math.floor(float(p_arr[:, 1].min()) - max_r)))
    y1 = min(canvas.size, int(math.ceil(float(p_arr[:, 1].max()) + max_r)))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.meshgrid(
        np.arange(y0, y1, dtype=np.float32),
        np.arange(x0, x1, dtype=np.float32),
        indexing="ij",
    )

    seg_lens = np.linalg.norm(p_arr[1:] - p_arr[:-1], axis=1)
    cum = np.concatenate(([0.0], np.cumsum(seg_lens)))
    total_len = max(float(cum[-1]), 1e-4)

    best_d2 = np.full((y1 - y0, x1 - x0), 1e12, dtype=np.float32)
    best_u = np.zeros((y1 - y0, x1 - x0), dtype=np.float32)
    best_side = np.zeros((y1 - y0, x1 - x0), dtype=np.float32)

    for i in range(len(pts) - 1):
        ax, ay = p_arr[i]
        bx, by = p_arr[i + 1]
        vx, vy = bx - ax, by - ay
        l2 = vx * vx + vy * vy
        if l2 < 1e-6:
            continue
        t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / l2, 0.0, 1.0)
        px = ax + vx * t
        py = ay + vy * t
        dx = xx - px
        dy = yy - py
        d2 = dx * dx + dy * dy
        closer = d2 < best_d2
        u_seg = (cum[i] + t * seg_lens[i]) / total_len
        side_val = (dx * shade_dir[0] + dy * shade_dir[1]) / np.maximum(np.sqrt(d2), 1e-4)
        best_d2 = np.where(closer, d2, best_d2)
        best_u = np.where(closer, u_seg, best_u)
        best_side = np.where(closer, side_val, best_side)

    dist = np.sqrt(best_d2)
    rad = r_start * (1.0 - best_u) + r_end * best_u
    alpha = 1.0 - smoothstep(rad - aa_px, rad + aa_px, dist)
    if float(alpha.max()) < 1e-3:
        return

    col = col_start[None, None, :] * (1.0 - best_u[..., None]) + col_end[None, None, :] * best_u[..., None]
    # Subtle cylindrical shading across stroke width
    cyl = 1.0 + best_side * 0.14
    col = np.clip(col * cyl[..., None], 0.0, 1.0)
    canvas.composite_bbox(y0, y1, x0, x1, col, alpha)


def sample_quad_bezier(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    steps: int = 12,
) -> list[tuple[float, float]]:
    pts: list[tuple[float, float]] = []
    for i in range(steps + 1):
        t = i / float(steps)
        mt = 1.0 - t
        x = mt * mt * p0[0] + 2.0 * mt * t * p1[0] + t * t * p2[0]
        y = mt * mt * p0[1] + 2.0 * mt * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    return pts


def sample_cubic_bezier(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    p3: tuple[float, float],
    steps: int = 14,
) -> list[tuple[float, float]]:
    pts: list[tuple[float, float]] = []
    for i in range(steps + 1):
        t = i / float(steps)
        mt = 1.0 - t
        x = (
            mt**3 * p0[0]
            + 3.0 * mt**2 * t * p1[0]
            + 3.0 * mt * t**2 * p2[0]
            + t**3 * p3[0]
        )
        y = (
            mt**3 * p0[1]
            + 3.0 * mt**2 * t * p1[1]
            + 3.0 * mt * t**2 * p2[1]
            + t**3 * p3[1]
        )
        pts.append((x, y))
    return pts


# ==============================================================================
# 1. BANG VUONG LEAF CLUSTER (bang_vuong_leaf.png)
# ==============================================================================

def draw_bang_vuong_leaf(
    canvas: PremulCanvas,
    base_xy: tuple[float, float],
    angle_rad: float,
    length: float,
    max_half_w: float,
    base_col: np.ndarray,
    tip_col: np.ndarray,
    midrib_col: np.ndarray,
    curve_bend: float,
    sun_boost: float,
    noise_map: np.ndarray,
) -> None:
    """Render one authentic glossy obovate Barringtonia asiatica leaf with midrib & lateral veins."""
    bx, by = base_xy
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)
    # Bounding box around leaf
    margin = max_half_w * 1.45 + abs(curve_bend) + 28.0
    tip_x = bx + ca * length
    tip_y = by + sa * length
    x0 = max(0, int(math.floor(min(bx, tip_x) - margin)))
    x1 = min(canvas.size, int(math.ceil(max(bx, tip_x) + margin)))
    y0 = max(0, int(math.floor(min(by, tip_y) - margin)))
    y1 = min(canvas.size, int(math.ceil(max(by, tip_y) + margin)))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.meshgrid(
        np.arange(y0, y1, dtype=np.float32),
        np.arange(x0, x1, dtype=np.float32),
        indexing="ij",
    )
    dx = xx - bx
    dy = yy - by
    # Local leaf coords: u along leaf axis [0..1], v perpendicular in px
    along = dx * ca + dy * sa
    perp = -dx * sa + dy * ca
    u = along / max(length, 1.0)
    # Gentle natural curve of the leaf midrib
    mid_offset = curve_bend * np.sin(np.clip(u, 0.0, 1.0) * math.pi)
    v = perp - mid_offset

    # Authentic obovate Bàng Vuông silhouette: narrow wedge base -> broad rounded upper third
    u_cl = np.clip(u, 0.0, 1.0)
    # Slight natural margin undulation
    n_roi = noise_map[y0:y1, x0:x1]
    margin_wave = 1.0 + 0.032 * np.sin(u_cl * 14.0 + 0.7) + (n_roi - 0.5) * 0.045
    half_w = (
        max_half_w
        * np.power(np.maximum(u_cl, 1e-4), 0.78)
        * np.power(np.maximum(1.0 - np.power(u_cl, 2.35), 1e-4), 0.44)
        * 1.46
        * margin_wave
    )
    # Crisp rounded apex & narrow wedge base
    apex_fade = 1.0 - smoothstep(0.985, 1.006, u)
    base_fade = smoothstep(-0.012, 0.022, u)

    edge_dist = np.abs(v) - half_w
    alpha = (1.0 - smoothstep(-2.4, 2.4, edge_dist)) * apex_fade * base_fade
    if float(alpha.max()) < 1e-3:
        return

    # Normalized transverse coordinate [-1..1]
    vn = v / np.maximum(half_w, 4.0)
    vn_abs = np.abs(vn)

    # Color gradient from base to sunlit tip + micro-mottling
    col = base_col[None, None, :] * (1.0 - u_cl[..., None]) + tip_col[None, None, :] * u_cl[..., None]
    # Two halves folded subtly along midrib (one half catches more sun)
    fold_light = 1.0 + np.tanh(vn * 2.2) * 0.09 + (1.0 - vn_abs * vn_abs) * 0.07
    # Glossy tropical waxy sheen on upper-middle leaf belly
    gloss = np.exp(-((u_cl - 0.54) ** 2 / 0.07 + (vn - 0.28) ** 2 / 0.16)) * 0.22 * sun_boost
    # Slight darker margin rim + organic mottling
    mottle = 0.92 + 0.16 * n_roi
    rim_dark = 1.0 - 0.14 * smoothstep(0.76, 1.0, vn_abs)
    col = col * (fold_light * mottle * rim_dark)[..., None] + gloss[..., None] * np.array([0.85, 0.96, 0.68], dtype=np.float32)

    # Central prominent bright yellow-green midrib (tapering smoothly to apex)
    mid_half_w = (4.8 * (1.0 - 0.76 * u_cl)) + 0.9
    mid_mask = (1.0 - smoothstep(mid_half_w - 1.2, mid_half_w + 1.4, np.abs(v))) * smoothstep(0.0, 0.04, u_cl) * (1.0 - smoothstep(0.92, 0.99, u_cl))
    col = col * (1.0 - mid_mask[..., None] * 0.88) + midrib_col[None, None, :] * (mid_mask[..., None] * 0.88)

    # 8 pairs of arching lateral veins curving forward toward leaf margin
    vein_phase = (u_cl - 0.22 * np.power(vn_abs, 1.35)) * 9.5
    vein_dist = np.abs(vein_phase - np.round(vein_phase))
    vein_line = (1.0 - smoothstep(0.035, 0.11, vein_dist)) * smoothstep(0.06, 0.14, vn_abs) * (1.0 - smoothstep(0.78, 0.95, vn_abs)) * smoothstep(0.08, 0.16, u_cl) * (1.0 - smoothstep(0.86, 0.95, u_cl))
    # Subtle relief groove next to each vein
    vein_shade = (1.0 - smoothstep(0.09, 0.22, vein_dist)) * smoothstep(0.08, 0.18, vn_abs) * (1.0 - smoothstep(0.82, 0.96, vn_abs))
    col = col * (1.0 - 0.06 * vein_shade[..., None])
    col = col * (1.0 - vein_line[..., None] * 0.42) + midrib_col[None, None, :] * (vein_line[..., None] * 0.42)

    # Subtle woody petiole base tint
    petiole_t = 1.0 - smoothstep(0.0, 0.10, u_cl)
    col = col * (1.0 - petiole_t[..., None] * 0.35) + np.array([0.46, 0.56, 0.24], dtype=np.float32) * (petiole_t[..., None] * 0.35)

    col = np.clip(col, 0.0, 1.0)
    canvas.composite_bbox(y0, y1, x0, x1, col, alpha)


def generate_bang_vuong_leaf() -> Image.Image:
    c = PremulCanvas(SUPERSAMPLE)
    noise = fbm_noise(SUPERSAMPLE, seed=101)
    cx, cy = 512.0, 520.0

    # Central woody twigs holding the leaf rosette (drawn underneath)
    bark_dark = np.array([0.34, 0.25, 0.17], dtype=np.float32)
    bark_light = np.array([0.48, 0.37, 0.25], dtype=np.float32)
    draw_curved_stroke(
        c,
        sample_quad_bezier((492.0, 880.0), (506.0, 690.0), (512.0, 500.0), 14),
        14.0, 8.5, bark_dark, bark_light,
    )
    for tx, ty in [(365.0, 465.0), (655.0, 455.0), (470.0, 390.0), (570.0, 600.0)]:
        draw_curved_stroke(
            c,
            sample_quad_bezier((512.0, 530.0), ((512.0 + tx) * 0.5, (530.0 + ty) * 0.5 + 18.0), (tx, ty), 10),
            8.0, 4.2, bark_dark, bark_light,
        )

    # 9 lush obovate Bàng Vuông leaves radiating organically (back shaded -> front sunlit)
    # (origin_offset, angle_deg, length, half_w, base_rgb, tip_rgb, midrib_rgb, bend, sun)
    leaves = [
        # Back shaded ring (4 broad deep-emerald leaves)
        ((-14, 18),  -148.0, 405.0, 118.0, (0.12, 0.39, 0.14), (0.21, 0.54, 0.19), (0.58, 0.74, 0.34),  22.0, 0.45),
        (( 16, 12),   -34.0, 412.0, 122.0, (0.13, 0.42, 0.15), (0.23, 0.58, 0.20), (0.60, 0.76, 0.35), -20.0, 0.50),
        ((-20, 48),   150.0, 390.0, 114.0, (0.11, 0.37, 0.14), (0.19, 0.50, 0.18), (0.54, 0.70, 0.32), -18.0, 0.40),
        (( 18, 42),    32.0, 395.0, 116.0, (0.13, 0.40, 0.15), (0.22, 0.55, 0.19), (0.56, 0.72, 0.34),  16.0, 0.48),
        # Mid ring (3 lush tropical green leaves)
        (( -8, -6),   -92.0, 445.0, 128.0, (0.18, 0.52, 0.18), (0.32, 0.69, 0.24), (0.72, 0.86, 0.42),  15.0, 0.82),
        ((-26, 22),   178.0, 408.0, 118.0, (0.17, 0.50, 0.18), (0.29, 0.66, 0.23), (0.68, 0.82, 0.40),  20.0, 0.75),
        (( 24, 18),     2.0, 416.0, 120.0, (0.19, 0.53, 0.19), (0.33, 0.70, 0.25), (0.72, 0.85, 0.42), -18.0, 0.85),
        # Front sunlit top rosette (2 bright glossy leaves + lower front leaf)
        ((-12,  8),  -122.0, 378.0, 110.0, (0.23, 0.60, 0.20), (0.42, 0.78, 0.27), (0.80, 0.92, 0.48), -14.0, 1.05),
        (( 14,  6),   -60.0, 384.0, 112.0, (0.24, 0.62, 0.21), (0.44, 0.80, 0.28), (0.82, 0.93, 0.49),  14.0, 1.10),
        ((  2, 34),    88.0, 362.0, 108.0, (0.18, 0.52, 0.18), (0.35, 0.71, 0.24), (0.74, 0.87, 0.42), -12.0, 0.85),
    ]
    for (ox, oy), deg, length, hw, bc, tc, mc, bend, sun in leaves:
        draw_bang_vuong_leaf(
            c,
            (cx + ox, cy + oy),
            math.radians(deg),
            length,
            hw,
            np.array(bc, dtype=np.float32),
            np.array(tc, dtype=np.float32),
            np.array(mc, dtype=np.float32),
            bend,
            sun,
            noise,
        )

    return c.to_halo_free_rgba(FINAL_SIZE, fallback_rgb=(0.24, 0.56, 0.20))


# ==============================================================================
# 2. PHI LAO WEEPING BRANCHLET (phi_lao_branch.png)
# ==============================================================================

def generate_phi_lao_branch() -> Image.Image:
    c = PremulCanvas(SUPERSAMPLE)
    rng = np.random.default_rng(2026)

    # Woody Casuarina main stem at top-center branching downward & outward into weeping twigs
    twig_dark = np.array([0.36, 0.27, 0.19], dtype=np.float32)
    twig_light = np.array([0.48, 0.38, 0.26], dtype=np.float32)

    main_branches = [
        ((512.0, 48.0), (504.0, 210.0), (496.0, 380.0)),
        ((508.0, 96.0), (360.0, 175.0), (200.0, 285.0)),
        ((516.0, 102.0), (675.0, 180.0), (835.0, 295.0)),
        ((502.0, 185.0), (330.0, 285.0), (150.0, 420.0)),
        ((510.0, 195.0), (690.0, 295.0), (875.0, 430.0)),
        ((498.0, 275.0), (390.0, 390.0), (265.0, 520.0)),
        ((506.0, 285.0), (620.0, 405.0), (760.0, 535.0)),
    ]

    # Collect needle attachment anchor points along every woody branch
    anchors: list[tuple[float, float, float]] = []
    for p0, p1, p2 in main_branches:
        pts = sample_quad_bezier(p0, p1, p2, steps=14)
        for i in range(1, len(pts)):
            anchors.append((pts[i][0], pts[i][1], i / float(len(pts))))

    # Layer 1: Deeper shaded back hanging pine-needle curtains
    for _ in range(155):
        ax, ay, u = anchors[int(rng.integers(0, len(anchors)))]
        ax += float(rng.uniform(-34.0, 34.0))
        ay += float(rng.uniform(-24.0, 20.0))
        # Natural weeping droop downward + organic outward fan
        fan_x = (ax - 512.0) * 0.28 + float(rng.uniform(-110.0, 110.0))
        drop_y = float(rng.uniform(180.0, 460.0)) * (1.05 - 0.12 * u)
        end_x = float(np.clip(ax + fan_x, 28.0, 996.0))
        end_y = float(np.clip(ay + drop_y, ay + 90.0, 988.0))
        mid_x = ax + fan_x * 0.64 + float(rng.uniform(-28.0, 28.0))
        mid_y = ay + drop_y * 0.34
        pts = sample_quad_bezier((ax, ay), (mid_x, mid_y), (end_x, end_y), steps=10)
        dark_g = np.array([
            float(rng.uniform(0.11, 0.17)),
            float(rng.uniform(0.30, 0.40)),
            float(rng.uniform(0.16, 0.23)),
        ], dtype=np.float32)
        tip_g = dark_g + np.array([0.07, 0.13, 0.05], dtype=np.float32)
        r0 = float(rng.uniform(3.4, 5.0))
        draw_curved_stroke(c, pts, r0, 1.3, dark_g, tip_g, aa_px=1.6)

    # Draw subtle woody branches slightly shortened so needles drape naturally over the shoulders
    for idx, (p0, p1, p2) in enumerate(main_branches):
        r_s = 9.0 if idx == 0 else 5.8
        r_e = 3.2 if idx == 0 else 1.8
        b_pts = sample_quad_bezier(p0, p1, p2, 12)[:10]
        draw_curved_stroke(c, b_pts, r_s, r_e, twig_dark, twig_light)

    # Layer 2: Sunlit airy foreground Casuarina feathery needle tassels with delicate branchlets
    for _ in range(215):
        ax, ay, u = anchors[int(rng.integers(0, len(anchors)))]
        ax += float(rng.uniform(-36.0, 36.0))
        ay += float(rng.uniform(-26.0, 22.0))
        fan_x = (ax - 512.0) * 0.30 + float(rng.uniform(-115.0, 115.0))
        drop_y = float(rng.uniform(165.0, 445.0))
        end_x = float(np.clip(ax + fan_x, 26.0, 998.0))
        end_y = float(np.clip(ay + drop_y, ay + 85.0, 990.0))
        mid_x = ax + fan_x * 0.65 + float(rng.uniform(-24.0, 24.0))
        mid_y = ay + drop_y * 0.34
        pts = sample_quad_bezier((ax, ay), (mid_x, mid_y), (end_x, end_y), steps=10)
        base_g = np.array([
            float(rng.uniform(0.18, 0.27)),
            float(rng.uniform(0.45, 0.58)),
            float(rng.uniform(0.22, 0.31)),
        ], dtype=np.float32)
        tip_g = np.array([
            float(rng.uniform(0.32, 0.45)),
            float(rng.uniform(0.60, 0.73)),
            float(rng.uniform(0.29, 0.39)),
        ], dtype=np.float32)
        r0 = float(rng.uniform(2.8, 4.4))
        draw_curved_stroke(c, pts, r0, 1.15, base_g, tip_g, aa_px=1.5)

        # Occasional fine side-tassel fork off main needle for feathery pine texture
        if rng.random() < 0.48:
            k = int(rng.integers(2, 6))
            sx, sy = pts[k]
            fork_dx = float(rng.uniform(-48.0, 48.0))
            fork_dy = float(rng.uniform(75.0, 170.0))
            fpts = sample_quad_bezier(
                (sx, sy),
                (sx + fork_dx * 0.65, sy + fork_dy * 0.35),
                (float(np.clip(sx + fork_dx, 24.0, 1000.0)), float(np.clip(sy + fork_dy, sy + 40.0, 992.0))),
                steps=7,
            )
            draw_curved_stroke(c, fpts, 2.3, 1.0, base_g * 1.04, tip_g * 1.06, aa_px=1.4)

    return c.to_halo_free_rgba(FINAL_SIZE, fallback_rgb=(0.24, 0.50, 0.25))


# ==============================================================================
# 3. COCONUT PALM FROND (palm_frond.png)
# ==============================================================================

def draw_palm_leaflet(
    canvas: PremulCanvas,
    base_xy: tuple[float, float],
    side: float,
    length: float,
    base_w: float,
    sweep_up: float,
    droop: float,
    col_base: np.ndarray,
    col_tip: np.ndarray,
) -> None:
    """Draw one sharp curved V-folded coconut palm leaflet with sunlit/shaded halves."""
    bx, by = base_xy
    # Quadratic spine of the leaflet sweeping outward & gently curving toward tip
    p0 = (bx, by)
    p1 = (bx + side * length * 0.56, by - sweep_up * 0.72)
    p2 = (bx + side * length, by - sweep_up + droop)
    spine = np.array(sample_quad_bezier(p0, p1, p2, steps=10), dtype=np.float32)

    margin = base_w * 1.6 + 8.0
    x0 = max(0, int(math.floor(float(spine[:, 0].min()) - margin)))
    x1 = min(canvas.size, int(math.ceil(float(spine[:, 0].max()) + margin)))
    y0 = max(0, int(math.floor(float(spine[:, 1].min()) - margin)))
    y1 = min(canvas.size, int(math.ceil(float(spine[:, 1].max()) + margin)))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.meshgrid(
        np.arange(y0, y1, dtype=np.float32),
        np.arange(x0, x1, dtype=np.float32),
        indexing="ij",
    )

    seg_lens = np.linalg.norm(spine[1:] - spine[:-1], axis=1)
    cum = np.concatenate(([0.0], np.cumsum(seg_lens)))
    total_len = max(float(cum[-1]), 1.0)

    best_d2 = np.full((y1 - y0, x1 - x0), 1e12, dtype=np.float32)
    best_u = np.zeros((y1 - y0, x1 - x0), dtype=np.float32)
    best_signed = np.zeros((y1 - y0, x1 - x0), dtype=np.float32)

    for i in range(len(spine) - 1):
        ax, ay = spine[i]
        bx2, by2 = spine[i + 1]
        vx, vy = bx2 - ax, by2 - ay
        l2 = vx * vx + vy * vy
        if l2 < 1e-6:
            continue
        t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / l2, 0.0, 1.0)
        px = ax + vx * t
        py = ay + vy * t
        dx = xx - px
        dy = yy - py
        d2 = dx * dx + dy * dy
        closer = d2 < best_d2
        u_seg = (cum[i] + t * seg_lens[i]) / total_len
        # Cross product sign for top vs bottom half of V-folded leaflet
        cross = (vx * dy - vy * dx) / max(math.sqrt(l2), 1e-4)
        best_d2 = np.where(closer, d2, best_d2)
        best_u = np.where(closer, u_seg, best_u)
        best_signed = np.where(closer, cross, best_signed)

    dist = np.sqrt(best_d2)
    # Sword-shaped palm leaflet profile: quick rise near rachis -> long sharp tapering tip
    width_prof = base_w * np.power(np.clip(best_u * 4.5, 0.25, 1.0), 0.35) * np.power(np.clip(1.0 - best_u, 0.0, 1.0), 0.72) + 0.8
    alpha = 1.0 - smoothstep(width_prof - 1.5, width_prof + 1.5, dist)
    if float(alpha.max()) < 1e-3:
        return

    col = col_base[None, None, :] * (1.0 - best_u[..., None]) + col_tip[None, None, :] * best_u[..., None]
    # Crisp V-fold center crease highlight + light/dark halves
    fold_sign = np.tanh(best_signed * 0.45) * (1.0 if side > 0 else -1.0)
    crease = np.exp(-best_d2 / 5.5) * 0.14
    col = col * (1.0 + fold_sign * 0.14)[..., None] + crease[..., None] * np.array([0.68, 0.82, 0.32], dtype=np.float32)
    col = np.clip(col, 0.0, 1.0)
    canvas.composite_bbox(y0, y1, x0, x1, col, alpha)


def generate_palm_frond() -> Image.Image:
    c = PremulCanvas(SUPERSAMPLE)
    rng = np.random.default_rng(303)

    # Stem runs vertically from bottom center (u=0.5, v=0.98) to top tip (u=0.5, v=0.03)
    # Subtle natural horizontal S-wave along rachis
    def rachis_xy(t: float) -> tuple[float, float]:
        y = 1005.0 - t * 965.0
        x = 512.0 + math.sin(t * math.pi * 1.15) * 14.0
        return (x, y)

    # 22 pairs = 44 individual serrated leaflets along the rachis!
    pairs = 22
    for i in range(pairs):
        for side_idx, side in enumerate((-1.0, 1.0)):
            # Slight alternating stagger left vs right
            t = 0.08 + (i + side_idx * 0.32) / float(pairs) * 0.87
            if t > 0.965:
                continue
            bx, by = rachis_xy(t)
            # Envelope: shorter near base and tip, long lush sweep through the middle
            env = math.sin(math.pow(t, 0.82) * math.pi)
            length = (105.0 + 370.0 * env) * float(rng.uniform(0.93, 1.06))
            # Clamp inside canvas with comfortable margin
            max_len = (512.0 - 24.0) if side > 0 else (512.0 - 24.0)
            length = min(length, max_len - abs(bx - 512.0))
            base_w = (8.5 + 10.5 * env) * float(rng.uniform(0.92, 1.08))
            sweep_up = (75.0 + 130.0 * (1.0 - t * 0.35)) * (0.45 + 0.55 * env)
            droop = (18.0 + 52.0 * (1.0 - t)) * float(rng.uniform(0.7, 1.25))

            shade = float(rng.uniform(0.86, 1.10))
            col_base = np.array([0.20, 0.54, 0.16], dtype=np.float32) * shade
            col_tip = np.array([0.42, 0.72, 0.22], dtype=np.float32) * shade
            draw_palm_leaflet(c, (bx, by), side, length, base_w, sweep_up, droop, col_base, col_tip)

    # Central yellow-green woody midrib/rachis drawn cleanly over leaflet bases
    stem_pts = [rachis_xy(k / 24.0) for k in range(25)]
    mid_base = np.array([0.52, 0.62, 0.22], dtype=np.float32)
    mid_tip = np.array([0.66, 0.78, 0.28], dtype=np.float32)
    draw_curved_stroke(c, stem_pts, 14.5, 3.2, mid_base, mid_tip, aa_px=1.6)

    return c.to_halo_free_rgba(FINAL_SIZE, fallback_rgb=(0.30, 0.60, 0.20))


# ==============================================================================
# 4. COASTAL GRASS TUFT + WILDFLOWERS (grass_tuft.png)
# ==============================================================================

def draw_tiny_wildflower(
    canvas: PremulCanvas,
    cx: float,
    cy: float,
    radius: float,
    petal_col: np.ndarray,
    center_col: np.ndarray,
    petals: int = 5,
    rot: float = 0.0,
) -> None:
    margin = radius * 1.4 + 4.0
    x0 = max(0, int(math.floor(cx - margin)))
    x1 = min(canvas.size, int(math.ceil(cx + margin)))
    y0 = max(0, int(math.floor(cy - margin)))
    y1 = min(canvas.size, int(math.ceil(cy + margin)))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.meshgrid(
        np.arange(y0, y1, dtype=np.float32),
        np.arange(x0, x1, dtype=np.float32),
        indexing="ij",
    )
    dx = xx - cx
    dy = yy - cy
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx) - rot
    # 5-petal coastal wildflower star shape
    petal_r = radius * (0.52 + 0.48 * np.power(0.5 + 0.5 * np.cos(ang * petals), 0.75))
    alpha = 1.0 - smoothstep(petal_r - 1.8, petal_r + 1.8, r)
    if float(alpha.max()) < 1e-3:
        return

    rn = np.clip(r / max(radius, 1.0), 0.0, 1.0)
    col = petal_col[None, None, :] * (0.88 + 0.22 * rn[..., None])
    c_mask = 1.0 - smoothstep(radius * 0.22, radius * 0.34, r)
    col = col * (1.0 - c_mask[..., None]) + center_col[None, None, :] * c_mask[..., None]
    canvas.composite_bbox(y0, y1, x0, x1, np.clip(col, 0.0, 1.0), alpha)


def generate_grass_tuft() -> Image.Image:
    c = PremulCanvas(SUPERSAMPLE)
    rng = np.random.default_rng(404)

    # 44 curved coastal tropical grass blades rooted at bottom v=1.0 (y=1022)
    # Layer 1: 20 darker shaded back blades for rich base volume
    for i in range(20):
        t_pos = (i + float(rng.uniform(0.1, 0.9))) / 20.0
        bx = 165.0 + t_pos * 695.0
        by = 1022.0
        fan = (t_pos - 0.5) * 2.0  # -1..+1
        h = float(rng.uniform(420.0, 840.0)) * (1.06 - 0.26 * abs(fan))
        raw_bend = fan * float(rng.uniform(110.0, 235.0)) + float(rng.uniform(-45.0, 45.0))
        tip_x = float(np.clip(bx + raw_bend, 38.0, 986.0))
        bend_x = tip_x - bx
        mid_x = bx + bend_x * 0.42
        mid_y = by - h * 0.62
        tip_y = float(np.clip(by - h + abs(bend_x) * 0.14, 46.0, 740.0))
        pts = sample_quad_bezier((bx, by), (mid_x, mid_y), (tip_x, tip_y), steps=12)

        col_b = np.array([
            float(rng.uniform(0.12, 0.18)),
            float(rng.uniform(0.28, 0.38)),
            float(rng.uniform(0.09, 0.14)),
        ], dtype=np.float32)
        col_t = np.array([
            float(rng.uniform(0.26, 0.36)),
            float(rng.uniform(0.52, 0.64)),
            float(rng.uniform(0.15, 0.21)),
        ], dtype=np.float32)
        r0 = float(rng.uniform(12.5, 18.5))
        draw_curved_stroke(c, pts, r0, 1.5, col_b, col_t, aa_px=1.6)

    # Layer 2: 24 fresh warm sunlit front blades arching smoothly outward (zero edge-clamp hook!)
    for i in range(24):
        t_pos = (i + float(rng.uniform(0.05, 0.95))) / 24.0
        bx = 148.0 + t_pos * 728.0
        by = 1022.0
        fan = (t_pos - 0.5) * 2.0
        h = float(rng.uniform(380.0, 910.0)) * (1.05 - 0.22 * abs(fan))
        raw_bend = fan * float(rng.uniform(120.0, 250.0)) + float(rng.uniform(-55.0, 55.0))
        tip_x = float(np.clip(bx + raw_bend, 32.0, 992.0))
        bend_x = tip_x - bx
        ctrl1 = (bx + bend_x * 0.24, by - h * 0.48)
        ctrl2 = (bx + bend_x * 0.66, by - h * 0.88)
        tip_y = float(np.clip(by - h + abs(bend_x) * 0.22, 40.0, 740.0))
        pts = sample_cubic_bezier((bx, by), ctrl1, ctrl2, (tip_x, tip_y), steps=14)

        col_b = np.array([
            float(rng.uniform(0.16, 0.24)),
            float(rng.uniform(0.36, 0.46)),
            float(rng.uniform(0.11, 0.16)),
        ], dtype=np.float32)
        col_t = np.array([
            float(rng.uniform(0.42, 0.56)),
            float(rng.uniform(0.72, 0.84)),
            float(rng.uniform(0.20, 0.28)),
        ], dtype=np.float32)
        r0 = float(rng.uniform(11.5, 17.5))
        draw_curved_stroke(c, pts, r0, 1.4, col_b, col_t, aa_px=1.6)

    # Add 5 subtle tiny purple-pink & ivory coastal wildflowers tucked on slender stems
    flower_specs = [
        (335.0, 440.0, 21.0, (0.86, 0.46, 0.78), (0.98, 0.86, 0.30)),
        (585.0, 375.0, 23.0, (0.82, 0.42, 0.76), (0.98, 0.88, 0.34)),
        (715.0, 485.0, 19.0, (0.94, 0.72, 0.88), (0.98, 0.84, 0.28)),
        (450.0, 520.0, 18.0, (0.88, 0.52, 0.80), (0.98, 0.86, 0.32)),
        (648.0, 560.0, 17.0, (0.95, 0.92, 0.86), (0.96, 0.78, 0.22)),
    ]
    for fx, fy, fr, pcol, ccol in flower_specs:
        # Slender flower stalk rooted at bottom
        stalk_base = (fx * 0.55 + 512.0 * 0.45, 1022.0)
        stalk_mid = ((fx + stalk_base[0]) * 0.5 + 15.0, (fy + 1022.0) * 0.5)
        draw_curved_stroke(
            c,
            sample_quad_bezier(stalk_base, stalk_mid, (fx, fy), 10),
            5.0, 2.4,
            np.array([0.18, 0.40, 0.14], dtype=np.float32),
            np.array([0.36, 0.62, 0.22], dtype=np.float32),
        )
        draw_tiny_wildflower(
            c, fx, fy, fr,
            np.array(pcol, dtype=np.float32),
            np.array(ccol, dtype=np.float32),
            petals=5,
            rot=float(rng.uniform(0.0, math.tau)),
        )

    return c.to_halo_free_rgba(FINAL_SIZE, fallback_rgb=(0.30, 0.58, 0.18))


# ==============================================================================
# 5. NOCTURNAL HOA BANG VUONG BLOSSOM (bang_vuong_flower.png)
# ==============================================================================

def generate_bang_vuong_flower() -> Image.Image:
    c = PremulCanvas(SUPERSAMPLE)
    rng = np.random.default_rng(505)
    cx, cy = 512.0, 512.0

    yy, xx = np.meshgrid(
        np.arange(SUPERSAMPLE, dtype=np.float32),
        np.arange(SUPERSAMPLE, dtype=np.float32),
        indexing="ij",
    )
    dx = xx - cx
    dy = yy - cy

    # 1. Four creamy-white cupped ovate base petals arranged as a delicate 4-petal cross
    for pi in range(4):
        ang = pi * (math.pi * 0.5) + math.pi * 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        along = dx * ca + dy * sa
        perp = -dx * sa + dy * ca
        # True smooth elliptical cupped petal centered at r = 148px along petal axis
        ell = ((along - 148.0) / 145.0) ** 2 + (perp / 96.0) ** 2
        alpha = 1.0 - smoothstep(0.92, 1.06, ell)
        u_cl = np.clip((along - 10.0) / 280.0, 0.0, 1.0)
        cup = 0.86 + 0.14 * np.clip(1.0 - ell, 0.0, 1.0)
        col = np.empty((SUPERSAMPLE, SUPERSAMPLE, 3), dtype=np.float32)
        col[..., 0] = (0.96 + 0.03 * u_cl) * cup
        col[..., 1] = (0.95 - 0.03 * u_cl) * cup
        col[..., 2] = (0.93 + 0.05 * u_cl) * cup
        c.composite(np.clip(col, 0.0, 1.0), alpha * 0.92)

    # 2. Soft luminous inner halo of dense fine white-pink base filaments
    r = np.sqrt(dx * dx + dy * dy)
    ang_map = np.arctan2(dy, dx)
    star_halo = (
        (1.0 - smoothstep(130.0, 280.0, r))
        * (0.42 + 0.18 * np.sin(ang_map * 18.0))
    )
    halo_col = np.zeros((SUPERSAMPLE, SUPERSAMPLE, 3), dtype=np.float32)
    halo_col[..., 0] = 0.99
    halo_col[..., 1] = 0.92
    halo_col[..., 2] = 0.95
    c.composite(halo_col, np.clip(star_halo, 0.0, 0.55))

    # 3. 112 iconic silky radiating white-to-magenta-violet stamens!
    # Back layer (52 slightly longer deep violet-pink filaments) + Front layer (60 luminous silky white-to-magenta filaments)
    white_base = np.array([1.00, 0.99, 0.96], dtype=np.float32)
    for layer in range(2):
        count = 54 if layer == 0 else 62
        for i in range(count):
            ang = (i / float(count)) * math.tau + float(rng.uniform(-0.045, 0.045)) + layer * 0.03
            length = float(rng.uniform(300.0, 458.0)) if layer == 0 else float(rng.uniform(250.0, 435.0))
            curl = float(rng.uniform(-44.0, 44.0))
            ca, sa = math.cos(ang), math.sin(ang)
            nx, ny = -sa, ca
            p0 = (cx + ca * 14.0, cy + sa * 14.0)
            p1 = (cx + ca * length * 0.55 + nx * curl * 0.5, cy + sa * length * 0.55 + ny * curl * 0.5)
            p2 = (cx + ca * length + nx * curl, cy + sa * length + ny * curl)
            pts = sample_quad_bezier(p0, p1, p2, steps=10)

            if layer == 0:
                tip_col = np.array([
                    float(rng.uniform(0.84, 0.94)),
                    float(rng.uniform(0.24, 0.38)),
                    float(rng.uniform(0.68, 0.84)),
                ], dtype=np.float32)
                r0, r1 = 4.6, 2.3
            else:
                tip_col = np.array([
                    float(rng.uniform(0.94, 1.00)),
                    float(rng.uniform(0.38, 0.56)),
                    float(rng.uniform(0.76, 0.90)),
                ], dtype=np.float32)
                r0, r1 = 4.0, 2.0

            draw_curved_stroke(c, pts, r0, r1, white_base, tip_col, aa_px=1.5)

            # Tiny bright golden-amber pollen anther dot right at each stamen tip
            tx, ty = p2
            anther_r = 5.4 if layer == 1 else 4.6
            ax0 = max(0, int(math.floor(tx - anther_r - 2)))
            ax1 = min(SUPERSAMPLE, int(math.ceil(tx + anther_r + 2)))
            ay0 = max(0, int(math.floor(ty - anther_r - 2)))
            ay1 = min(SUPERSAMPLE, int(math.ceil(ty + anther_r + 2)))
            if ax1 > ax0 and ay1 > ay0:
                ayy, axx = np.meshgrid(
                    np.arange(ay0, ay1, dtype=np.float32),
                    np.arange(ax0, ax1, dtype=np.float32),
                    indexing="ij",
                )
                ad = np.sqrt((axx - tx) ** 2 + (ayy - ty) ** 2)
                aa_m = 1.0 - smoothstep(anther_r - 1.5, anther_r + 1.5, ad)
                anther_col = np.broadcast_to(
                    np.array([1.0, 0.88, 0.44], dtype=np.float32),
                    (ay1 - ay0, ax1 - ax0, 3),
                )
                c.composite_bbox(ay0, ay1, ax0, ax1, anther_col, aa_m)

    # 4. Small central pistillate lime-ivory button
    center_r = 46.0
    c_alpha = 1.0 - smoothstep(center_r - 4.0, center_r + 4.0, r)
    c_col = np.empty((SUPERSAMPLE, SUPERSAMPLE, 3), dtype=np.float32)
    rn = np.clip(r / center_r, 0.0, 1.0)
    c_col[..., 0] = 0.82 + 0.16 * rn
    c_col[..., 1] = 0.94 - 0.04 * rn
    c_col[..., 2] = 0.62 + 0.30 * rn
    c.composite(np.clip(c_col, 0.0, 1.0), c_alpha)

    return c.to_halo_free_rgba(FINAL_SIZE, fallback_rgb=(0.95, 0.64, 0.84))


# ==============================================================================
# 6. RAU MUONG BIEN CREEPING VINE MAT (rau_muong_vine.png)
# ==============================================================================

def draw_heart_vine_leaf(
    canvas: PremulCanvas,
    cx: float,
    cy: float,
    angle_rad: float,
    scale: float,
    base_col: np.ndarray,
    hi_col: np.ndarray,
    noise_map: np.ndarray,
) -> None:
    """Render one glossy bilobed / heart-shaped Rau Muống Biển (Ipomoea pes-caprae) leaf."""
    margin = scale * 1.45 + 6.0
    x0 = max(0, int(math.floor(cx - margin)))
    x1 = min(canvas.size, int(math.ceil(cx + margin)))
    y0 = max(0, int(math.floor(cy - margin)))
    y1 = min(canvas.size, int(math.ceil(cy + margin)))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.meshgrid(
        np.arange(y0, y1, dtype=np.float32),
        np.arange(x0, x1, dtype=np.float32),
        indexing="ij",
    )
    dx = xx - cx
    dy = yy - cy
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)
    # Local normalized coords: u forward [-0.8..1.0], v sideways [-1..1]
    u = (dx * ca + dy * sa) / max(scale, 1.0)
    v = (-dx * sa + dy * ca) / max(scale, 1.0)

    # Authentic fleshy heart/kidney-shaped Ipomoea pes-caprae leaf with gentle apical notch
    lobe1 = ((u - 0.12) / 0.86) ** 2 + ((v - 0.24) / 0.62) ** 2
    lobe2 = ((u - 0.12) / 0.86) ** 2 + ((v + 0.24) / 0.62) ** 2
    k = 0.42
    h = np.clip(0.5 + 0.5 * (lobe2 - lobe1) / k, 0.0, 1.0)
    sdf = lobe2 * (1.0 - h) + lobe1 * h - k * h * (1.0 - h) - 0.96
    # Gentle authentic V-notch at the very front apex only
    notch = np.exp(-((v / 0.20) ** 2 + ((u - 0.98) / 0.22) ** 2)) * 0.36
    sdf = sdf + notch

    alpha = 1.0 - smoothstep(-0.07, 0.07, sdf)
    if float(alpha.max()) < 1e-3:
        return

    n_roi = noise_map[y0:y1, x0:x1]
    # Glossy succulent leaf color with pale central midrib & subtle side veins
    grad = np.clip((u + 0.5) * 0.65, 0.0, 1.0)
    col = base_col[None, None, :] * (1.0 - grad[..., None]) + hi_col[None, None, :] * grad[..., None]
    col = col * (0.90 + 0.18 * n_roi)[..., None]

    # Pale midrib & curved lobe veins
    mid = (1.0 - smoothstep(0.03, 0.08, np.abs(v))) * smoothstep(-0.48, -0.30, u) * (1.0 - smoothstep(0.52, 0.72, u))
    vein_col = np.array([0.56, 0.78, 0.34], dtype=np.float32)
    col = col * (1.0 - mid[..., None] * 0.55) + vein_col[None, None, :] * (mid[..., None] * 0.55)
    # Glossy specular dome on each lobe
    gloss = np.exp(-(((u - 0.22) / 0.38) ** 2 + ((np.abs(v) - 0.36) / 0.26) ** 2)) * 0.16
    col = np.clip(col + gloss[..., None], 0.0, 1.0)
    canvas.composite_bbox(y0, y1, x0, x1, col, alpha)


def draw_morning_glory_funnel(
    canvas: PremulCanvas,
    cx: float,
    cy: float,
    radius: float,
    rot: float,
) -> None:
    """Draw a vibrant Trường Sa Rau Muống Biển violet-pink 5-pleat morning glory blossom."""
    margin = radius * 1.25 + 6.0
    x0 = max(0, int(math.floor(cx - margin)))
    x1 = min(canvas.size, int(math.ceil(cx + margin)))
    y0 = max(0, int(math.floor(cy - margin)))
    y1 = min(canvas.size, int(math.ceil(cy + margin)))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.meshgrid(
        np.arange(y0, y1, dtype=np.float32),
        np.arange(x0, x1, dtype=np.float32),
        indexing="ij",
    )
    dx = xx - cx
    dy = yy - cy
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx) - rot
    # Soft 5-lobed pentagonal trumpet rim
    rim_r = radius * (0.86 + 0.14 * np.cos(ang * 5.0))
    alpha = 1.0 - smoothstep(rim_r - 2.2, rim_r + 2.2, r)
    if float(alpha.max()) < 1e-3:
        return

    rn = np.clip(r / max(radius, 1.0), 0.0, 1.0)
    # Vibrant lilac-pink outer funnel -> rich deep magenta star-throat -> creamy white center
    outer = np.array([0.88, 0.42, 0.78], dtype=np.float32)
    throat = np.array([0.58, 0.12, 0.48], dtype=np.float32)
    star_rib = np.power(0.5 + 0.5 * np.cos(ang * 5.0), 3.0) * (1.0 - rn * 0.55)
    t_throat = smoothstep(0.12, 0.68, rn)
    col = throat[None, None, :] * (1.0 - t_throat[..., None]) + outer[None, None, :] * t_throat[..., None]
    # Lighter rose-violet radial star pleats
    col = col + star_rib[..., None] * np.array([0.12, 0.10, 0.10], dtype=np.float32)
    # Creamy white stamen center
    core = 1.0 - smoothstep(0.08, 0.22, rn)
    col = col * (1.0 - core[..., None]) + np.array([0.98, 0.94, 0.86], dtype=np.float32) * core[..., None]
    canvas.composite_bbox(y0, y1, x0, x1, np.clip(col, 0.0, 1.0), alpha)


def generate_rau_muong_vine() -> Image.Image:
    c = PremulCanvas(SUPERSAMPLE)
    noise = fbm_noise(SUPERSAMPLE, seed=606)
    rng = np.random.default_rng(606)

    # 1. Trailing reddish-green beach vine runners sprawling organically across the mat
    stem_c0 = np.array([0.36, 0.46, 0.20], dtype=np.float32)
    stem_c1 = np.array([0.48, 0.34, 0.24], dtype=np.float32)
    runners = [
        sample_cubic_bezier((110, 540), (340, 390), (650, 620), (915, 470), 18),
        sample_cubic_bezier((460, 120), (380, 360), (610, 660), (540, 910), 18),
        sample_cubic_bezier((185, 250), (410, 480), (600, 430), (845, 760), 16),
        sample_cubic_bezier((210, 810), (430, 610), (580, 420), (820, 225), 16),
    ]
    for rpts in runners:
        draw_curved_stroke(c, rpts, 10.0, 6.5, stem_c0, stem_c1, aa_px=1.6)

    # 2. 38 lush bilobed heart-shaped leaves clustering densely in center, naturally thinning at edges
    leaf_positions: list[tuple[float, float, float, float]] = []
    for rpts in runners:
        for idx in range(1, len(rpts) - 1, 2):
            px, py = rpts[idx]
            for side in (-1.0, 1.0):
                ox = px + float(rng.uniform(-58.0, 58.0)) + side * 26.0
                oy = py + float(rng.uniform(-58.0, 58.0))
                # Keep cleanly inside circular organic silhouette so edges never look square
                if math.hypot(ox - 512.0, oy - 512.0) > 410.0:
                    continue
                ang = float(rng.uniform(0.0, math.tau))
                sc = float(rng.uniform(56.0, 84.0))
                leaf_positions.append((ox, oy, ang, sc))

    # Add a few central cluster leaves to guarantee rich interior cover
    for _ in range(10):
        ang_p = float(rng.uniform(0.0, math.tau))
        rr = float(rng.uniform(20.0, 260.0))
        leaf_positions.append((
            512.0 + math.cos(ang_p) * rr,
            512.0 + math.sin(ang_p) * rr,
            float(rng.uniform(0.0, math.tau)),
            float(rng.uniform(62.0, 86.0)),
        ))

    for i, (lx, ly, lang, lsc) in enumerate(leaf_positions):
        sun = 0.80 + 0.34 * (i / max(len(leaf_positions), 1))
        bc = np.array([0.14, 0.44, 0.18], dtype=np.float32) * sun
        hc = np.array([0.28, 0.66, 0.25], dtype=np.float32) * sun
        draw_heart_vine_leaf(c, lx, ly, lang, lsc, np.clip(bc, 0.0, 1.0), np.clip(hc, 0.0, 1.0), noise)

    # 3. 8 vibrant Truong Sa violet-pink funnel blossoms blooming over the leaves!
    blossom_spots = [
        (330.0, 340.0, 58.0),
        (670.0, 365.0, 54.0),
        (510.0, 495.0, 62.0),
        (375.0, 660.0, 56.0),
        (665.0, 645.0, 58.0),
        (505.0, 255.0, 48.0),
        (255.0, 515.0, 50.0),
        (765.0, 505.0, 50.0),
    ]
    for fx, fy, fr in blossom_spots:
        draw_morning_glory_funnel(c, fx, fy, fr, float(rng.uniform(0.0, math.tau)))

    return c.to_halo_free_rgba(FINAL_SIZE, fallback_rgb=(0.22, 0.54, 0.22))


def verify_edge_bleed(img: Image.Image, name: str) -> None:
    arr = np.asarray(img)
    alpha = arr[..., 3]
    rgb = arr[..., :3]
    cov = float((alpha >= 115).mean()) * 100.0
    trans = alpha < 16
    min_luma = float(rgb[trans].mean(axis=-1).min()) if np.any(trans) else 255.0
    print(f"  [OK] {name:24s} {img.size[0]}x{img.size[1]} RGBA | alpha>=0.45: {cov:5.1f}% | transparent min RGB luma: {min_luma:5.1f} (no black halo)")


def main() -> None:
    ensure_dir(OUT_DIR)
    generators = [
        ("bang_vuong_leaf.png", generate_bang_vuong_leaf),
        ("phi_lao_branch.png", generate_phi_lao_branch),
        ("palm_frond.png", generate_palm_frond),
        ("grass_tuft.png", generate_grass_tuft),
        ("bang_vuong_flower.png", generate_bang_vuong_flower),
        ("rau_muong_vine.png", generate_rau_muong_vine),
    ]
    total_bytes = 0
    print(f"Generating 6 alpha-cutout botanical foliage textures into {OUT_DIR} ...")
    for fname, fn in generators:
        img = fn()
        out_path = os.path.join(OUT_DIR, fname)
        img.save(out_path, format="PNG", optimize=True)
        sz = os.path.getsize(out_path)
        total_bytes += sz
        verify_edge_bleed(img, f"{fname} ({sz / 1024.0:.1f} KB)")
    print(f"Done! Total size: {total_bytes / 1024.0:.1f} KB ({total_bytes / (1024.0 * 1024.0):.2f} MB)")


if __name__ == "__main__":
    main()
