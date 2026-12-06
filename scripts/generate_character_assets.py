"""
V8.1 Character Asset Generator for Truong Sa: Chi Huy Truong (Godot 4.7.2 Metal/Vulkan)

Generates:
1. 4 Smooth-Skinned glTF 2.0 binary (.glb) character rigs in assets/models/:
   - HumanoidRig.glb    (male_adult   -- ~1.76m, broad balanced shoulders, neat short hair)
   - HumanoidFemale.glb (female_adult -- ~1.65m, sleek fitted base hair cap, tailored waist)
   - HumanoidChild.glb  (child        -- ~1.24m, primary-school child proportions)
   - HumanoidMonk.glb   (monk_elder   -- ~1.71m, clean bald sculpted head + flowing robe & sash)
   All 4 rigs share the EXACT 17-bone skeleton hierarchy & rest poses:
   Hips, Spine, Chest, Neck, Head, UpperArmL, ForearmL, HandL, UpperArmR, ForearmR, HandR,
   ThighL, ShinL, FootL, ThighR, ShinR, FootR
   with COLOR_0 (uint8 normalized RGBA Vertex-AO) on every vertex, merged Mat_SkinFace,
   zero 1-triangle dummy surfaces, unified anatomical torso & outer-left-sleeve UVs,
   exact palm centers HandR=(+0.042, +0.058, +0.012) / HandL=(-0.042, +0.058, +0.012),
   and flat shoe soles resting strictly at Y = 0.000 facing -Z.

2. Crisp Character Face, Uniform & Cloth PBR Textures in assets/textures/characters/:
   - 12 semi-realistic Vietnamese face textures (256x256, pure skin corner in 0..0.08)
   - 13 uniform/clothing albedo sheets (12 at 512x512 + uniform_casual_polo at 256x256)
   - trousers_fabric (256x256 seamless), fabric_cloth_normal (256x256 fine twill),
     fabric_cloth_rough (128x128 seamless)
"""

import json
import math
import struct
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(r"c:\TruongSaCommander_Godot4")
MODELS_DIR = ROOT / "assets" / "models"
TEX_DIR = ROOT / "assets" / "textures" / "characters"
TEX_DIR.mkdir(parents=True, exist_ok=True)
MODELS_DIR.mkdir(parents=True, exist_ok=True)

# Exact 17-bone canonical order (index 0..16 for skin joint indexing)
BONE_NAMES = [
    "Hips",       # 0
    "Spine",      # 1
    "Chest",      # 2
    "Neck",       # 3
    "Head",       # 4
    "UpperArmL",  # 5
    "ForearmL",   # 6
    "HandL",      # 7
    "UpperArmR",  # 8
    "ForearmR",   # 9
    "HandR",      # 10
    "ThighL",     # 11
    "ShinL",      # 12
    "FootL",      # 13
    "ThighR",     # 14
    "ShinR",      # 15
    "FootR",      # 16
]
BONE_IDX = {name: i for i, name in enumerate(BONE_NAMES)}
BONE_PARENTS = {
    "Hips": None,
    "Spine": "Hips",
    "Chest": "Spine",
    "Neck": "Chest",
    "Head": "Neck",
    "UpperArmL": "Chest",
    "ForearmL": "UpperArmL",
    "HandL": "ForearmL",
    "UpperArmR": "Chest",
    "ForearmR": "UpperArmR",
    "HandR": "ForearmR",
    "ThighL": "Hips",
    "ShinL": "ThighL",
    "FootL": "ShinL",
    "ThighR": "Hips",
    "ShinR": "ThighR",
    "FootR": "ShinR",
}

# V8.1 Shared Surface Contract:
# - Male/Female/Child emit: Mat_SkinFace, Mat_Shirt, Mat_Forearm, Mat_Trousers,
#                           Mat_Shin, Mat_Shoes, Mat_Hair, Mat_Accent (8 surfaces)
# - Monk emits:             Mat_SkinFace, Mat_Shirt, Mat_Forearm, Mat_Trousers,
#                           Mat_Shin, Mat_Shoes, Mat_Extra (7 surfaces)
# Zero Mat_Skin, zero Mat_Face, zero 1-triangle dummy surfaces!
MAT_DEFS = [
    ("Mat_SkinFace", [0.84, 0.65, 0.50, 1.0]),  # 0: Head/face + neck/ears/hands (0..0.06 skin corner)
    ("Mat_Shirt",    [0.92, 0.93, 0.95, 1.0]),  # 1: Torso & upper sleeves
    ("Mat_Forearm",  [0.90, 0.91, 0.93, 1.0]),  # 2: Forearms (long sleeve or bare skin)
    ("Mat_Trousers", [0.16, 0.24, 0.36, 1.0]),  # 3: Pelvis & thighs / monk robe skirt
    ("Mat_Shin",     [0.16, 0.24, 0.36, 1.0]),  # 4: Lower legs / calves
    ("Mat_Shoes",    [0.12, 0.12, 0.13, 1.0]),  # 5: Sculpted boots / shoes / sandals
    ("Mat_Hair",     [0.10, 0.09, 0.08, 1.0]),  # 6: Fitted sculpted hair cap (non-monk)
    ("Mat_Accent",   [0.24, 0.16, 0.10, 1.0]),  # 7: Waist belt & buckle (non-monk)
    ("Mat_Extra",    [0.84, 0.56, 0.15, 1.0]),  # 8: Monk Kasaya saffron shoulder sash
]
MAT_IDX = {name: i for i, (name, _) in enumerate(MAT_DEFS)}


# ==============================================================================
# MATH HELPERS (Quaternions, Matrices, Smoothstep, Skinning)
# ==============================================================================
def quat_from_axis_angle(axis: Tuple[float, float, float], angle: float) -> Tuple[float, float, float, float]:
    ax, ay, az = axis
    ln = math.sqrt(ax * ax + ay * ay + az * az)
    if ln < 1e-8:
        return (0.0, 0.0, 0.0, 1.0)
    s = math.sin(angle * 0.5) / ln
    return (ax * s, ay * s, az * s, math.cos(angle * 0.5))


def mat4_from_trs(t: Tuple[float, float, float], q: Tuple[float, float, float, float]) -> np.ndarray:
    x, y, z, w = q
    xx, yy, zz = x * x, y * y, z * z
    xy, xz, yz = x * y, x * z, y * z
    wx, wy, wz = w * x, w * y, w * z
    return np.array([
        [1.0 - 2.0 * (yy + zz), 2.0 * (xy - wz),       2.0 * (xz + wy),       t[0]],
        [2.0 * (xy + wz),       1.0 - 2.0 * (xx + zz), 2.0 * (yz - wx),       t[1]],
        [2.0 * (xz - wy),       2.0 * (yz + wx),       1.0 - 2.0 * (xx + yy), t[2]],
        [0.0,                   0.0,                   0.0,                   1.0],
    ], dtype=np.float64)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if abs(edge1 - edge0) < 1e-6:
        return 1.0 if x >= edge1 else 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def clampf(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else (hi if x > hi else x)


def norm_weights(pairs: List[Tuple[int, float]]) -> Tuple[Tuple[int, int, int, int], Tuple[float, float, float, float]]:
    merged: Dict[int, float] = {}
    for j, w in pairs:
        if w > 1e-5:
            merged[j] = merged.get(j, 0.0) + w
    items = sorted(merged.items(), key=lambda kv: kv[1], reverse=True)[:4]
    if not items:
        return (0, 0, 0, 0), (1.0, 0.0, 0.0, 0.0)
    tot = sum(w for _, w in items)
    js = [0, 0, 0, 0]
    ws = [0.0, 0.0, 0.0, 0.0]
    for k, (j, w) in enumerate(items):
        js[k] = int(j)
        ws[k] = float(w / tot)
    return (js[0], js[1], js[2], js[3]), (ws[0], ws[1], ws[2], ws[3])


def ao_to_rgba_u8(ao: float) -> Tuple[int, int, int, int]:
    v = int(round(clampf(ao, 0.50, 1.0) * 255.0))
    return (v, v, v, 255)


# ==============================================================================
# MESH BUILDER WITH WELDED SMOOTH NORMALS, MULTI-BONE WEIGHTS & VERTEX-AO
# ==============================================================================
class SubMesh:
    def __init__(self, mat_name: str):
        self.mat_name = mat_name
        self.positions: List[Tuple[float, float, float]] = []
        self.uvs: List[Tuple[float, float]] = []
        self.colors: List[Tuple[int, int, int, int]] = []
        self.joints: List[Tuple[int, int, int, int]] = []
        self.weights: List[Tuple[float, float, float, float]] = []
        self.indices: List[int] = []
        self.hard_verts: set = set()

    def add_vertex(self, pos, uv, jw_pairs, ao: float = 1.0, hard: bool = False) -> int:
        j4, w4 = norm_weights(jw_pairs)
        idx = len(self.positions)
        self.positions.append((float(pos[0]), float(pos[1]), float(pos[2])))
        self.uvs.append((float(uv[0]), float(uv[1])))
        self.colors.append(ao_to_rgba_u8(ao))
        self.joints.append(j4)
        self.weights.append(w4)
        if hard:
            self.hard_verts.add(idx)
        return idx

    def add_tri(self, a: int, b: int, c: int) -> None:
        self.indices.extend([a, b, c])

    def add_quad(self, a: int, b: int, c: int, d: int) -> None:
        self.indices.extend([a, b, c, a, c, d])

    def add_loft(
        self,
        rings: List[List[Tuple[Tuple[float, float, float], Tuple[float, float], List[Tuple[int, float]], float]]],
        closed_u: bool = True,
        seam_duplicated: bool = False,
        cap_start: bool = False,
        cap_end: bool = False,
        ref_center_override: Optional[Tuple[float, float, float]] = None,
    ) -> None:
        """
        Loft a sequence of rings where each sample is (pos, uv, jw_pairs, ao).
        When seam_duplicated=True, ring[-1] shares 3D pos with ring[0] so UVs never stretch across the wrap seam,
        while compute_smooth_normals() welds normals across identical positions for silky lighting.
        """
        if len(rings) < 2:
            return
        n_ring = len(rings[0])
        ring_indices: List[List[int]] = []
        for r in rings:
            idxs = []
            for pos, uv, jw, ao in r:
                idxs.append(self.add_vertex(pos, uv, jw, ao))
            ring_indices.append(idxs)

        # Verify outward normal orientation on middle ring segment
        mid_r = len(rings) // 2
        r0 = rings[max(0, mid_r - 1)]
        r1 = rings[min(len(rings) - 1, mid_r)]
        uniq_r0 = r0[:-1] if seam_duplicated else r0
        if ref_center_override is not None:
            c0 = np.array(ref_center_override, dtype=np.float64)
        else:
            c0 = np.mean([p for p, _, _, _ in uniq_r0], axis=0)
        p00 = np.array(r0[0][0], dtype=np.float64)
        p01 = np.array(r0[1 % n_ring][0], dtype=np.float64)
        p10 = np.array(r1[0][0], dtype=np.float64)
        n_test = np.cross(p01 - p00, p10 - p00)
        out_dir = p00 - c0
        flip = float(np.dot(n_test, out_dir)) < 0.0

        seg_count = n_ring if closed_u else (n_ring - 1)
        for ri in range(len(rings) - 1):
            a_ring = ring_indices[ri]
            b_ring = ring_indices[ri + 1]
            for s in range(seg_count):
                s_next = (s + 1) % n_ring
                v00 = a_ring[s]
                v01 = a_ring[s_next]
                v10 = b_ring[s]
                v11 = b_ring[s_next]
                if not flip:
                    self.add_quad(v00, v01, v11, v10)
                else:
                    self.add_quad(v00, v10, v11, v01)

        is_loop = closed_u or seam_duplicated
        if cap_start and is_loop:
            first = rings[0][:-1] if seam_duplicated else rings[0]
            c_pos = tuple(np.mean([p for p, _, _, _ in first], axis=0))
            c_uv = tuple(np.mean([u for _, u, _, _ in first], axis=0))
            c_ao = float(np.mean([a for _, _, _, a in first]))
            c_idx = self.add_vertex(c_pos, c_uv, first[0][2], c_ao)
            a_ring = ring_indices[0]
            cap_segs = (n_ring - 1) if seam_duplicated else n_ring
            for s in range(cap_segs):
                s_next = (s + 1) % n_ring
                if not flip:
                    self.add_tri(c_idx, a_ring[s_next], a_ring[s])
                else:
                    self.add_tri(c_idx, a_ring[s], a_ring[s_next])

        if cap_end and is_loop:
            last = rings[-1][:-1] if seam_duplicated else rings[-1]
            c_pos = tuple(np.mean([p for p, _, _, _ in last], axis=0))
            c_uv = tuple(np.mean([u for _, u, _, _ in last], axis=0))
            c_ao = float(np.mean([a for _, _, _, a in last]))
            c_idx = self.add_vertex(c_pos, c_uv, last[0][2], c_ao)
            b_ring = ring_indices[-1]
            cap_segs = (n_ring - 1) if seam_duplicated else n_ring
            for s in range(cap_segs):
                s_next = (s + 1) % n_ring
                if not flip:
                    self.add_tri(c_idx, b_ring[s], b_ring[s_next])
                else:
                    self.add_tri(c_idx, b_ring[s_next], b_ring[s])

    def add_box(
        self,
        center: Tuple[float, float, float],
        size: Tuple[float, float, float],
        jw_pairs: List[Tuple[int, float]],
        uv_rect=(0.05, 0.05, 0.95, 0.95),
        rot_x: float = 0.0,
        rot_z: float = 0.0,
        ao: float = 0.96,
    ) -> None:
        cx, cy, cz = center
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        u0, v0, u1, v1 = uv_rect
        ca, sa = math.cos(rot_x), math.sin(rot_x)
        cb, sb = math.cos(rot_z), math.sin(rot_z)

        def xform(x, y, z):
            x1 = x * cb - y * sb
            y1 = x * sb + y * cb
            y2 = y1 * ca - z * sa
            z2 = y1 * sa + z * ca
            return (cx + x1, cy + y2, cz + z2)

        faces = [
            [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)],
            [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)],
            [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)],
            [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)],
            [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)],
            [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)],
        ]
        uvs_f = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        for f in faces:
            vs = [self.add_vertex(xform(*p), uvs_f[i], jw_pairs, ao=ao, hard=True) for i, p in enumerate(f)]
            self.add_quad(vs[0], vs[1], vs[2], vs[3])

    def compute_smooth_normals(self) -> np.ndarray:
        pos = np.array(self.positions, dtype=np.float64)
        nrm = np.zeros_like(pos)
        tris = np.array(self.indices, dtype=np.int32).reshape(-1, 3)
        v0 = pos[tris[:, 0]]
        v1 = pos[tris[:, 1]]
        v2 = pos[tris[:, 2]]
        fn = np.cross(v1 - v0, v2 - v0)
        np.add.at(nrm, tris[:, 0], fn)
        np.add.at(nrm, tris[:, 1], fn)
        np.add.at(nrm, tris[:, 2], fn)

        # Weld normals across UV seam duplicate vertices (skipping hard-edged boxes)
        weld_buckets: Dict[Tuple[int, int, int], List[int]] = {}
        for vi in range(len(self.positions)):
            if vi in self.hard_verts:
                continue
            px, py, pz = self.positions[vi]
            key = (int(round(px * 10000.0)), int(round(py * 10000.0)), int(round(pz * 10000.0)))
            weld_buckets.setdefault(key, []).append(vi)
        for idxs in weld_buckets.values():
            if len(idxs) > 1:
                avg_n = np.sum(nrm[idxs], axis=0)
                nrm[idxs] = avg_n

        lens = np.linalg.norm(nrm, axis=1, keepdims=True)
        lens = np.where(lens < 1e-8, 1.0, lens)
        return (nrm / lens).astype(np.float32)


# ==============================================================================
# BODY VARIANT SPECS (100% IDENTICAL 17-BONE REST POSES!)
# ==============================================================================
def get_variant_spec(variant: str) -> dict:
    if variant == "male_adult":
        return {
            "filename": "HumanoidRig.glb",
            "hips_y": 0.93,
            "spine_dy": 0.12,
            "chest_dy": 0.19,
            "neck_dy": 0.19,
            "head_dy": 0.055,
            "shoulder_x": 0.195,
            "shoulder_dy": 0.155,
            "upper_arm_len": 0.27,
            "forearm_len": 0.24,
            "hand_len": 0.13,
            "thigh_x": 0.096,
            "thigh_dy": -0.01,
            "thigh_len": 0.43,
            "shin_len": 0.40,
            "foot_y": 0.09,
            "chest_rx": 0.184, "chest_rz": 0.120,
            "waist_rx": 0.150, "waist_rz": 0.106,
            "hip_rx":   0.162, "hip_rz":   0.114,
            "neck_r":   0.055,
            "head_rx":  0.094, "head_ry": 0.116, "head_rz": 0.105,
            "nose_proj": 0.014,
            "arm_r":    0.050, "wrist_r": 0.034,
            "thigh_r":  0.078, "knee_r":  0.056, "ankle_r": 0.042,
            "shoe_len": 0.24,  "shoe_w":  0.095,
            "belt_h":   0.040,
            "hair_style": "short_neat",
            "has_monk_robe": False,
        }
    elif variant == "female_adult":
        return {
            "filename": "HumanoidFemale.glb",
            "hips_y": 0.88,
            "spine_dy": 0.11,
            "chest_dy": 0.175,
            "neck_dy": 0.175,
            "head_dy": 0.052,
            "shoulder_x": 0.160,
            "shoulder_dy": 0.142,
            "upper_arm_len": 0.25,
            "forearm_len": 0.225,
            "hand_len": 0.115,
            "thigh_x": 0.090,
            "thigh_dy": -0.01,
            "thigh_len": 0.405,
            "shin_len": 0.385,
            "foot_y": 0.08,
            "chest_rx": 0.150, "chest_rz": 0.112,
            "waist_rx": 0.120, "waist_rz": 0.090,
            "hip_rx":   0.156, "hip_rz":   0.110,
            "neck_r":   0.045,
            "head_rx":  0.088, "head_ry": 0.110, "head_rz": 0.098,
            "nose_proj": 0.012,
            "arm_r":    0.040, "wrist_r": 0.028,
            "thigh_r":  0.072, "knee_r":  0.049, "ankle_r": 0.036,
            "shoe_len": 0.215, "shoe_w":  0.084,
            "belt_h":   0.032,
            "hair_style": "female_cap",  # Sleek fitted base cap (NO fixed ponytail -> zero HatHolder clipping!)
            "has_monk_robe": False,
        }
    elif variant == "child":
        return {
            "filename": "HumanoidChild.glb",
            "hips_y": 0.62,
            "spine_dy": 0.085,
            "chest_dy": 0.125,
            "neck_dy": 0.128,
            "head_dy": 0.048,
            "shoulder_x": 0.136,
            "shoulder_dy": 0.106,
            "upper_arm_len": 0.185,
            "forearm_len": 0.165,
            "hand_len": 0.090,
            "thigh_x": 0.070,
            "thigh_dy": -0.01,
            "thigh_len": 0.285,
            "shin_len": 0.265,
            "foot_y": 0.06,
            "chest_rx": 0.124, "chest_rz": 0.090,
            "waist_rx": 0.114, "waist_rz": 0.085,
            "hip_rx":   0.118, "hip_rz":   0.088,
            "neck_r":   0.040,
            "head_rx":  0.088, "head_ry": 0.104, "head_rz": 0.096,
            "nose_proj": 0.010,
            "arm_r":    0.035, "wrist_r": 0.025,
            "thigh_r":  0.056, "knee_r":  0.042, "ankle_r": 0.032,
            "shoe_len": 0.175, "shoe_w":  0.074,
            "belt_h":   0.030,
            "hair_style": "child_bob",
            "has_monk_robe": False,
        }
    elif variant == "monk_elder":
        return {
            "filename": "HumanoidMonk.glb",
            "hips_y": 0.90,
            "spine_dy": 0.115,
            "chest_dy": 0.185,
            "neck_dy": 0.185,
            "head_dy": 0.055,
            "shoulder_x": 0.186,
            "shoulder_dy": 0.150,
            "upper_arm_len": 0.26,
            "forearm_len": 0.235,
            "hand_len": 0.125,
            "thigh_x": 0.092,
            "thigh_dy": -0.01,
            "thigh_len": 0.415,
            "shin_len": 0.390,
            "foot_y": 0.085,
            "chest_rx": 0.174, "chest_rz": 0.120,
            "waist_rx": 0.158, "waist_rz": 0.114,
            "hip_rx":   0.170, "hip_rz":   0.122,
            "neck_r":   0.053,
            "head_rx":  0.092, "head_ry": 0.115, "head_rz": 0.103,
            "nose_proj": 0.0135,
            "arm_r":    0.050, "wrist_r": 0.034,
            "thigh_r":  0.074, "knee_r":  0.054, "ankle_r": 0.040,
            "shoe_len": 0.23,  "shoe_w":  0.092,
            "belt_h":   0.0,
            "hair_style": "bald",
            "has_monk_robe": True,
        }
    raise ValueError(f"Unknown variant: {variant}")


def build_skeleton_transforms(spec: dict):
    """Return local (translation, quaternion), world positions & inverse bind matrices for all 17 bones."""
    rot_down = quat_from_axis_angle((1.0, 0.0, 0.0), math.pi)
    rot_foot = quat_from_axis_angle((1.0, 0.0, 0.0), 1.225)
    ident = (0.0, 0.0, 0.0, 1.0)

    local_trs = {
        "Hips":      ((0.0, spec["hips_y"], 0.0), ident),
        "Spine":     ((0.0, spec["spine_dy"], 0.0), ident),
        "Chest":     ((0.0, spec["chest_dy"], 0.0), ident),
        "Neck":      ((0.0, spec["neck_dy"], 0.0), ident),
        "Head":      ((0.0, spec["head_dy"], 0.0), ident),
        "UpperArmL": ((-spec["shoulder_x"], spec["shoulder_dy"], 0.0), rot_down),
        "ForearmL":  ((0.0, spec["upper_arm_len"], 0.0), ident),
        "HandL":     ((0.0, spec["forearm_len"], 0.0), ident),
        "UpperArmR": ((spec["shoulder_x"], spec["shoulder_dy"], 0.0), rot_down),
        "ForearmR":  ((0.0, spec["upper_arm_len"], 0.0), ident),
        "HandR":     ((0.0, spec["forearm_len"], 0.0), ident),
        "ThighL":    ((-spec["thigh_x"], spec["thigh_dy"], 0.0), rot_down),
        "ShinL":     ((0.0, spec["thigh_len"], 0.0), ident),
        "FootL":     ((0.0, spec["shin_len"], 0.0), rot_foot),
        "ThighR":    ((spec["thigh_x"], spec["thigh_dy"], 0.0), rot_down),
        "ShinR":     ((0.0, spec["thigh_len"], 0.0), ident),
        "FootR":     ((0.0, spec["shin_len"], 0.0), rot_foot),
    }

    world_mats: Dict[str, np.ndarray] = {}
    world_pos: Dict[str, Tuple[float, float, float]] = {}
    for b in BONE_NAMES:
        t, q = local_trs[b]
        lm = mat4_from_trs(t, q)
        p = BONE_PARENTS[b]
        wm = lm if p is None else (world_mats[p] @ lm)
        world_mats[b] = wm
        world_pos[b] = (float(wm[0, 3]), float(wm[1, 3]), float(wm[2, 3]))

    inv_bind = [np.linalg.inv(world_mats[b]) for b in BONE_NAMES]
    return local_trs, world_pos, inv_bind


# ==============================================================================
# SCULPTED HUMANOID GEOMETRY BUILDER (V8.1 ANATOMY + UNIFIED UVS + VERTEX-AO)
# ==============================================================================
def build_character_meshes(
    variant: str,
    spec: dict,
    wp: Dict[str, Tuple[float, float, float]],
) -> Tuple[List[SubMesh], dict]:
    subs = [SubMesh(name) for name, _ in MAT_DEFS]
    s_skinface = subs[MAT_IDX["Mat_SkinFace"]]
    s_shirt    = subs[MAT_IDX["Mat_Shirt"]]
    s_forearm  = subs[MAT_IDX["Mat_Forearm"]]
    s_trousers = subs[MAT_IDX["Mat_Trousers"]]
    s_shin     = subs[MAT_IDX["Mat_Shin"]]
    s_shoes    = subs[MAT_IDX["Mat_Shoes"]]
    s_hair     = subs[MAT_IDX["Mat_Hair"]]
    s_accent   = subs[MAT_IDX["Mat_Accent"]]
    s_extra    = subs[MAT_IDX["Mat_Extra"]]

    y_hips  = wp["Hips"][1]
    y_spine = wp["Spine"][1]
    y_chest = wp["Chest"][1]
    y_neck  = wp["Neck"][1]
    y_head  = wp["Head"][1]
    y_shld  = wp["UpperArmR"][1]
    y_elbow = wp["ForearmR"][1]
    y_wrist = wp["HandR"][1]
    y_thigh = wp["ThighR"][1]
    y_knee  = wp["ShinR"][1]
    y_ankle = wp["FootR"][1]

    d_sn = y_neck - y_shld
    d_hc = y_head - y_neck
    h_torso = y_neck - y_hips

    def torso_weights(y: float) -> List[Tuple[int, float]]:
        if y <= y_hips:
            return [(BONE_IDX["Hips"], 1.0)]
        if y <= y_spine:
            t = smoothstep(y_hips, y_spine, y)
            return [(BONE_IDX["Hips"], 1.0 - t), (BONE_IDX["Spine"], t)]
        if y <= y_chest:
            t = smoothstep(y_spine, y_chest, y)
            return [(BONE_IDX["Spine"], 1.0 - t), (BONE_IDX["Chest"], t)]
        if y <= y_neck:
            t = smoothstep(y_chest, y_neck, y)
            return [(BONE_IDX["Chest"], 1.0 - t * 0.35), (BONE_IDX["Neck"], t * 0.35)]
        t = smoothstep(y_neck, y_head, y)
        return [(BONE_IDX["Neck"], 1.0 - t), (BONE_IDX["Head"], t)]

    SKIN_UV = (0.02, 0.02)  # Pure skin corner strictly inside [0.00..0.06] of 256x256 face texture!
    is_fem = (variant == "female_adult")
    is_child = (variant == "child")

    # ------------------------------------------------------------------
    # 1. SCULPTED HEAD (Mat_SkinFace) -- Brow, Eye Sockets, 14mm Nose, Cheek/Jaw/Chin, Lips!
    # ------------------------------------------------------------------
    h_cy = y_head + spec["head_ry"] * 0.86
    hrx, hry, hrz = spec["head_rx"], spec["head_ry"], spec["head_rz"]
    nose_proj = spec["nose_proj"]
    n_lon = 28
    n_lat = 22
    head_rings = []
    for li in range(n_lat + 1):
        v_frac = li / n_lat
        phi = -math.pi * 0.465 + v_frac * (math.pi * 0.935)
        cp = math.cos(phi)
        sp = math.sin(phi)
        ring = []
        for si in range(n_lon + 1):
            # Seam at back center (th = -PI .. +PI) with duplicated last vertex -> zero UV wrap stretch!
            th = -math.pi + (si / n_lon) * math.tau
            st = math.sin(th)
            ct = math.cos(th)  # +1 front (-Z), -1 back (+Z)

            # Refined oval jawline -> chin taper (gentler on female/child, firmer jaw angle on male)
            jaw_taper_amt = 0.21 if is_fem else (0.17 if is_child else 0.19)
            jaw_taper = 1.0 - smoothstep(-0.14, -0.92, sp) * jaw_taper_amt
            # Subtle gonial jaw corner width near sp=-0.42 on adult male
            jaw_corner = 0.0
            if variant in ("male_adult", "monk_elder"):
                jaw_corner = 0.032 * math.exp(-((sp + 0.44) / 0.16) ** 2) * math.exp(-((abs(st) - 0.78) / 0.24) ** 2)
            top_full = 1.0 + math.sin(smoothstep(0.15, 0.88, sp) * math.pi) * 0.045
            # Slight cranium fullness toward occiput (+Z upper back)
            occiput = 1.0 + 0.045 * max(0.0, -ct) * math.exp(-((sp - 0.15) / 0.45) ** 2)

            x = st * cp * hrx * (jaw_taper + jaw_corner) * top_full
            y = h_cy + sp * hry
            z = -ct * cp * hrz * (0.975 if sp < -0.18 else 1.01) * occiput

            ao = 0.99
            # Under-chin and nape AO
            if sp < -0.52:
                ao = min(ao, 1.0 - smoothstep(-0.52, -0.96, sp) * 0.22)  # down to 0.78 under chin
            if ct < -0.35 and sp < -0.20:
                ao = min(ao, 0.92 - smoothstep(-0.20, -0.75, sp) * 0.08)

            if ct > 0.0:
                ang_f = math.atan2(st, ct)  # -PI/2 .. +PI/2 on front hemisphere

                # Subtle brow ridge (sp ~ +0.25)
                brow_amp = 0.025 if variant in ("male_adult", "monk_elder") else 0.015
                brow = math.exp(-((sp - 0.24) / 0.085) ** 2) * math.exp(-(ang_f / 0.56) ** 2)
                z -= brow * hrz * brow_amp

                # Subtle recessed eye sockets (sp ~ +0.11, ang ~ +-0.36)
                eye_l = math.exp(-((ang_f + 0.36) / 0.17) ** 2)
                eye_r = math.exp(-((ang_f - 0.36) / 0.17) ** 2)
                eye_v = math.exp(-((sp - 0.11) / 0.095) ** 2)
                socket = (eye_l + eye_r) * eye_v
                z += socket * hrz * 0.028
                ao = min(ao, 1.0 - socket * 0.085)

                # Refined 14mm 3D nose bridge + sculpted tip + subtle nostril wings
                # Bridge rises smoothly from glabella (sp=+0.18) to tip (sp=-0.09), then tucks cleanly to philtrum (-0.16)
                nose_w_bridge = math.exp(-(ang_f / (0.105 + 0.045 * smoothstep(0.14, -0.10, sp))) ** 2)
                if sp >= -0.09:
                    nose_h = smoothstep(0.22, -0.09, sp) ** 1.15
                else:
                    nose_h = math.exp(-((sp + 0.09) / 0.055) ** 2)
                z -= nose_w_bridge * nose_h * nose_proj
                # Subtle nostril flare at sp = -0.10
                nostril_flare = (
                    math.exp(-((ang_f + 0.13) / 0.065) ** 2) + math.exp(-((ang_f - 0.13) / 0.065) ** 2)
                ) * math.exp(-((sp + 0.105) / 0.048) ** 2)
                z -= nostril_flare * (nose_proj * 0.28)
                # Subtle under-nose AO shadow
                under_nose = math.exp(-(ang_f / 0.15) ** 2) * math.exp(-((sp + 0.165) / 0.042) ** 2)
                ao = min(ao, 1.0 - under_nose * 0.10)

                # Cheekbones (sp ~ -0.03, ang ~ +-0.52) -> smooth taper into jawline
                cheek = math.exp(-((sp + 0.03) / 0.18) ** 2) * (
                    math.exp(-((ang_f - 0.52) / 0.24) ** 2) + math.exp(-((ang_f + 0.52) / 0.24) ** 2)
                )
                z -= cheek * hrz * 0.034
                x += math.copysign(cheek * hrx * 0.020, st)

                # Gentle lip contour (upper lip sp=-0.27, crease sp=-0.32, lower lip sp=-0.37, mentolabial dip sp=-0.49)
                mouth_w = math.exp(-(ang_f / 0.22) ** 2)
                up_lip = mouth_w * math.exp(-((sp + 0.27) / 0.045) ** 2)
                lip_mid = mouth_w * math.exp(-((sp + 0.32) / 0.026) ** 2)
                lo_lip = math.exp(-(ang_f / 0.19) ** 2) * math.exp(-((sp + 0.375) / 0.048) ** 2)
                mento = math.exp(-(ang_f / 0.22) ** 2) * math.exp(-((sp + 0.49) / 0.065) ** 2)
                chin_bump = math.exp(-(ang_f / 0.26) ** 2) * math.exp(-((sp + 0.68) / 0.13) ** 2)

                z -= up_lip * hrz * 0.026
                z += lip_mid * hrz * 0.011
                z -= lo_lip * hrz * 0.025
                z += mento * hrz * 0.013
                z -= chin_bump * hrz * (0.028 if not is_child else 0.016)
                ao = min(ao, 1.0 - lip_mid * 0.05 - mento * 0.06)

            # Expanded front Face UV: u,v in [0.08..0.92] across front face (|ang| <= 0.46*PI)!
            # Back of head maps smoothly into pure skin margin [0.04..0.08] / [0.92..0.96] with ZERO wrap stretch.
            ang_signed = th  # already in [-PI .. +PI], 0 at front (-Z)
            front_lim = 0.46 * math.pi
            if abs(ang_signed) <= front_lim:
                u = 0.50 + (ang_signed / front_lim) * 0.42
            elif ang_signed < -front_lim:
                back_t = (ang_signed + front_lim) / (-(math.pi - front_lim))  # 0 at -front_lim -> 1 at -PI
                u = 0.08 - back_t * 0.04
            else:
                back_t = (ang_signed - front_lim) / (math.pi - front_lim)  # 0 at +front_lim -> 1 at +PI
                u = 0.92 + back_t * 0.04
            v = clampf(0.50 - (sp / 0.88) * 0.42, 0.08, 0.92)

            w_head = smoothstep(y_head - 0.02, y_head + 0.04, y)
            jw = [(BONE_IDX["Head"], max(0.82, w_head)), (BONE_IDX["Neck"], max(0.0, 1.0 - max(0.82, w_head)))]
            ring.append(((x, y, z), (u, v), jw, ao))
        head_rings.append(ring)
    s_skinface.add_loft(head_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=True)

    # Flatter Natural 3D Ears (Mat_SkinFace, pure skin corner UV = (0.02, 0.02))
    for side in (-1.0, 1.0):
        ear_rings = []
        ear_jw = [(BONE_IDX["Head"], 1.0)]
        for ex_off, ry_e, rz_e, z_tilt, ao_e in [
            (0.000, 0.021, 0.012, 0.000, 0.82),
            (0.006, 0.024, 0.014, 0.003, 0.90),
            (0.011, 0.020, 0.012, 0.006, 0.96),
            (0.013, 0.009, 0.006, 0.008, 0.95),
        ]:
            ring = []
            for k in range(10):
                ang = (k / 10.0) * math.tau
                ex = side * (hrx * 0.95 + ex_off)
                ey = h_cy - hry * 0.03 + math.sin(ang) * ry_e
                ez = 0.009 + z_tilt + math.cos(ang) * rz_e
                ring.append(((ex, ey, ez), SKIN_UV, ear_jw, ao_e))
            ear_rings.append(ring)
        s_skinface.add_loft(ear_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 2. SCULPTED NECK (Mat_SkinFace, UV = (0.02, 0.02)) bridging Chest -> Neck -> Head
    # ------------------------------------------------------------------
    neck_rings = []
    nr = spec["neck_r"]
    for i in range(6):
        t = i / 5.0
        ny = (y_neck - 0.040) + t * ((y_head + 0.045) - (y_neck - 0.040))
        r_scale = 1.16 if i == 0 else (0.97 if i in (2, 3) else 1.02)
        jw = torso_weights(ny)
        ring = []
        for si in range(16):
            th = (si / 16.0) * math.tau
            st = math.sin(th)
            ct = math.cos(th)
            nx = st * nr * r_scale
            nz = -ct * nr * r_scale * 0.95
            # Under-chin AO (0.78) at upper front neck & collar crease AO (0.80) at base
            ao_n = 0.94
            if i >= 3:
                chin_ao = smoothstep(0.45, 1.0, t) * (0.10 + 0.08 * max(0.0, ct))
                ao_n = min(ao_n, 0.96 - chin_ao)
            if i <= 1:
                ao_n = min(ao_n, 0.80 + i * 0.06)
            ring.append(((nx, ny, nz), SKIN_UV, jw, ao_n))
        neck_rings.append(ring)
    s_skinface.add_loft(neck_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 3. SCULPTED FITTED BASE HAIR CAP (Mat_Hair, omitted on bald Monk!)
    #    Female has sleek fitted base cap (NO fixed ponytail -> zero HatHolder clipping!)
    # ------------------------------------------------------------------
    hair_jw = [(BONE_IDX["Head"], 1.0)]
    if spec["hair_style"] != "bald":
        is_fem_hair = (spec["hair_style"] == "female_cap")
        is_child_hair = (spec["hair_style"] == "child_bob")
        h_lat = 12
        h_lon = 24
        hair_rings = []
        for li in range(h_lat + 1):
            frac = li / h_lat  # 0 = bottom hairline/nape, 1 = top crown
            ring = []
            for si in range(h_lon):
                theta = (si / h_lon) * math.tau
                st = math.sin(theta)
                ct = math.cos(theta)  # +1 front (-Z), -1 back (+Z)
                if is_fem_hair:
                    # Sleek fitted female cap with soft side-parted bangs & clean nape contour
                    min_phi = 0.43 * max(0.0, ct) ** 1.35 - 0.36 * max(0.0, -ct) + 0.06 * (1.0 - abs(ct))
                    if ct > 0.15:
                        # Soft asymmetrical bangs framing forehead cleanly above eyebrows
                        min_phi -= 0.13 * math.exp(-((st - 0.32) / 0.42) ** 2)
                        min_phi -= 0.05 * math.exp(-((st + 0.45) / 0.35) ** 2)
                elif is_child_hair:
                    min_phi = 0.37 * max(0.0, ct) ** 1.2 - 0.28 * max(0.0, -ct) + 0.05
                else:
                    # Neat military/civilian short fade (clean above ears & high nape for caps/helmets!)
                    min_phi = 0.47 * max(0.0, ct) ** 1.3 - 0.18 * max(0.0, -ct) + 0.16 * (1.0 - abs(ct))

                phi = min_phi + frac * (math.pi * 0.495 - min_phi)
                cp = math.cos(phi)
                sp = math.sin(phi)
                # Keep cap sleek & close to skull so HatHolder hats/hairstyles sit cleanly with zero clipping
                puff = 1.058 if is_fem_hair else (1.062 if is_child_hair else 1.064)
                top_vol = 1.0 + 0.028 * max(0.0, sp)
                back_contour = 1.0 + (0.022 if ct < -0.3 else 0.0)
                x = st * cp * hrx * puff
                y = h_cy + sp * hry * puff * top_vol
                z = -ct * cp * hrz * puff * back_contour
                ao_h = 0.80 + 0.20 * smoothstep(0.0, 0.38, frac)
                ring.append(((x, y, z), (si / h_lon, 1.0 - frac), hair_jw, ao_h))
            hair_rings.append(ring)
        s_hair.add_loft(hair_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 4. CONTINUOUS SCULPTED TORSO (Mat_Shirt) -- STRICTLY MONOTONIC RINGS & UNIFIED ANATOMICAL UV!
    #    - Ring 6 (outer shoulder) < Ring 7 (top of shoulder) < Ring 8 (collar base) on ALL 4 rigs!
    #    - Front center: u = 0.38; Left shoulder: u = 0.19; Right shoulder: u = 0.57; Back seam: u = 0.00/0.76
    #    - Collar: v in [0.00..0.06]; Shoulder epaulettes: v in [0.06..0.13]; Chest: v in [0.28..0.44]
    # ------------------------------------------------------------------
    y_waist = y_hips + (y_spine - y_hips) * 0.72
    y_shirt_bot = (y_hips - 0.025) if spec["has_monk_robe"] else (y_hips + 0.012)
    y_r1 = y_hips + (y_waist - y_hips) * 0.45
    y_r3 = y_waist + (y_chest - y_waist) * 0.56
    y_r4 = y_chest + h_torso * 0.055  # Exact anatomical chest peak on ALL 4 rigs!
    y_r5 = y_shld - d_sn * 0.42       # Underarm / upper chest
    y_r6 = y_shld + d_sn * 0.28       # Outer shoulder cap (slope stays strictly > y_r5!)
    y_r7 = y_shld + d_sn * 0.72       # Trapezius / top of shoulder (strictly > y_r6 everywhere!)
    y_r8 = y_neck + d_hc * 0.06       # Collar base / neck seam (strictly > y_r7!)
    y_r9 = y_neck + d_hc * 0.34       # Raised 3D collar rim lip (strictly > y_r8!)
    y_r10 = y_neck + d_hc * 0.39      # Inner collar edge hugging neck (strictly > y_r9!)

    # (y_base, rx, rz_front, rz_back, z_shift, v_uv, shld_slope_drop, collar_wave)
    chest_rz_f = spec["chest_rz"] * (1.10 if is_fem else 1.03)
    chest_rz_b = spec["chest_rz"] * (0.96 if is_fem else 1.00)
    waist_rz_f = spec["waist_rz"] * 0.98
    waist_rz_b = spec["waist_rz"] * 0.90  # Natural lumbar S-curve hollow in lower back!
    hip_rz_f   = spec["hip_rz"] * 0.98
    hip_rz_b   = spec["hip_rz"] * (1.06 if is_fem else 1.02)

    torso_profile = [
        # 0: Shirt hem / belt base
        (y_shirt_bot, spec["hip_rx"] * 0.99, hip_rz_f, hip_rz_b, 0.002, 0.980, 0.0, 0.0),
        # 1: Lower abdomen / upper hip
        (y_r1, spec["hip_rx"] * 0.97, (hip_rz_f + waist_rz_f) * 0.50, (hip_rz_b + waist_rz_b) * 0.50, 0.000, 0.855, 0.0, 0.0),
        # 2: Waist (lumbar inward S-curve)
        (y_waist, spec["waist_rx"], waist_rz_f, waist_rz_b, -0.005, 0.680, 0.0, 0.0),
        # 3: Lower ribcage
        (y_r3, (spec["waist_rx"] + spec["chest_rx"]) * 0.52, (waist_rz_f + chest_rz_f) * 0.50, (waist_rz_b + chest_rz_b) * 0.50, -0.004, 0.500, 0.0, 0.0),
        # 4: Anatomical Chest (pockets, nametag, red cross, scarf locked to v=0.345!)
        (y_r4, spec["chest_rx"], chest_rz_f, chest_rz_b, -0.005, 0.345, 0.0, 0.0),
        # 5: Underarm / upper chest
        (y_r5, spec["shoulder_x"] * 0.98, spec["chest_rz"] * 0.92, spec["chest_rz"] * 0.94, 0.002, 0.220, 0.0, 0.0),
        # 6: Outer shoulder cap (epaulette outer edge v=0.130)
        (y_r6, spec["shoulder_x"] * 0.88, spec["chest_rz"] * 0.72, spec["chest_rz"] * 0.76, 0.004, 0.130, d_sn * 0.30, 0.0),
        # 7: Trapezius / top of shoulders (epaulette inner-mid v=0.088)
        (y_r7, max(spec["neck_r"] * 1.65, spec["shoulder_x"] * 0.56), spec["neck_r"] * 1.48, spec["neck_r"] * 1.54, 0.004, 0.088, d_sn * 0.12, 0.0),
        # 8: Collar base / neck seam (v=0.060)
        (y_r8, spec["neck_r"] * 1.32, spec["neck_r"] * 1.24, spec["neck_r"] * 1.26, 0.002, 0.060, 0.0, 0.0),
        # 9: Raised 3D collar outer rim (v=0.024)
        (y_r9, spec["neck_r"] * 1.25, spec["neck_r"] * 1.18, spec["neck_r"] * 1.20, 0.001, 0.024, 0.0, d_hc * 0.09),
        # 10: Collar inner lip hugging neck (v=0.005)
        (y_r10, spec["neck_r"] * 1.02, spec["neck_r"] * 0.98, spec["neck_r"] * 1.00, 0.000, 0.005, 0.0, d_hc * 0.09),
    ]

    n_tseg = 24
    torso_rings = []
    ring_y_stats = []
    for yi, (ty, rx, rzf, rzb, zoff, v_uv, slope_drop, collar_wave) in enumerate(torso_profile):
        ring = []
        ys_this = []
        for si in range(n_tseg + 1):
            f = si / n_tseg
            # th = -PI (back center) -> -PI/2 (left -X) -> 0 (front -Z) -> +PI/2 (right +X) -> +PI (back center)
            th = -math.pi + f * math.tau
            st = math.sin(th)
            ct = math.cos(th)
            sx = math.copysign(abs(st) ** 0.88, st)
            cz = math.copysign(abs(ct) ** 0.88, ct)
            rz_here = rzf if ct >= 0.0 else rzb
            px = sx * rx
            pz = -cz * rz_here + zoff
            # Subtle front chest bust/pectoral shaping on R4
            if yi == 4 and ct > 0.25:
                pec = math.exp(-((abs(st) - 0.42) / 0.34) ** 2) * (ct ** 1.4)
                pz -= pec * (0.011 if is_fem else 0.005)

            py = ty
            if slope_drop > 0.0:
                py -= (abs(st) ** 1.8) * slope_drop
            if collar_wave > 0.0:
                # Tailored collar sits slightly higher at nape (+Z) and slightly dipped at front throat (-Z)
                py += (-ct) * collar_wave
            ys_this.append(py)

            # Continuous torso UV in u in [0.00 .. 0.76]:
            # Front center (th=0) -> u=0.38; Left shoulder -> u=0.19; Right shoulder -> u=0.57; Back seam -> 0.00 / 0.76
            u_uv = f * 0.76

            # Anatomical Vertex-AO on torso
            ao_t = 0.99
            if yi in (0, 1):
                ao_t = 0.80 if yi == 0 else 0.88  # Under belt / waist hem AO
            elif yi == 5:
                # Armpit hollow darkening (0.72) on outer flanks near shoulder socket
                pit = smoothstep(0.62, 0.96, abs(st))
                ao_t = 1.0 - pit * 0.28
            elif yi == 6:
                pit = smoothstep(0.78, 1.0, abs(st))
                ao_t = 1.0 - pit * 0.14
            elif yi == 8:
                ao_t = 0.84  # Collar base crease
            elif yi == 10:
                ao_t = 0.78  # Inner collar lip against neck

            jw = torso_weights(py)
            ring.append(((px, py, pz), (u_uv, v_uv), jw, ao_t))
        torso_rings.append(ring)
        ring_y_stats.append((min(ys_this), max(ys_this)))
    s_shirt.add_loft(torso_rings, closed_u=False, seam_duplicated=True, cap_start=(not spec["has_monk_robe"]), cap_end=False)

    # Sculpted Waist Belt + Buckle (Mat_Accent, Male/Female/Child -- omitted on Monk!)
    if not spec["has_monk_robe"]:
        bh = spec["belt_h"]
        belt_y0 = y_hips + (0.012 if is_child else 0.015)
        belt_y1 = belt_y0 + bh
        belt_rx = (spec["hip_rx"] * 0.62 + spec["waist_rx"] * 0.38) * 1.02
        belt_rz = (spec["hip_rz"] * 0.62 + spec["waist_rz"] * 0.38) * 1.025
        belt_jw = torso_weights((belt_y0 + belt_y1) * 0.5)
        belt_rings = []
        for by, ao_b in ((belt_y0, 0.82), (belt_y0 + bh * 0.5, 0.96), (belt_y1, 0.92)):
            ring = []
            for si in range(20):
                th = (si / 20.0) * math.tau
                st, ct = math.sin(th), math.cos(th)
                sx_b = math.copysign(abs(st) ** 0.88, st)
                cz_b = math.copysign(abs(ct) ** 0.88, ct)
                ring.append(((sx_b * belt_rx, by, -cz_b * belt_rz), (0.5, 0.5), belt_jw, ao_b))
            belt_rings.append(ring)
        s_accent.add_loft(belt_rings, closed_u=True, cap_start=True, cap_end=True)
        # Front buckle plate
        bw = 0.042 if is_fem else (0.038 if is_child else 0.054)
        s_accent.add_box(
            (0.0, (belt_y0 + belt_y1) * 0.5, -belt_rz - 0.005),
            (bw, bh * 1.08, 0.012),
            belt_jw,
            ao=1.0,
        )

    # ------------------------------------------------------------------
    # 5. PELVIS / HIPS OR FLOWING MONK ROBE + 3D KASAYA SASH
    # ------------------------------------------------------------------
    if spec["has_monk_robe"]:
        robe_levels = [
            (0.14,          spec["hip_rx"] * 1.44, spec["hip_rz"] * 1.40),
            (y_knee - 0.14, spec["hip_rx"] * 1.32, spec["hip_rz"] * 1.28),
            (y_knee,        spec["hip_rx"] * 1.22, spec["hip_rz"] * 1.20),
            (y_knee + 0.18, spec["hip_rx"] * 1.12, spec["hip_rz"] * 1.12),
            (y_hips - 0.10, spec["hip_rx"] * 1.05, spec["hip_rz"] * 1.06),
            (y_hips + 0.04, spec["hip_rx"] * 1.02, spec["hip_rz"] * 1.03),
        ]
        robe_rings = []
        for ry, rrx, rrz in robe_levels:
            v_uv = 0.54 + (1.0 - (ry - 0.14) / max(0.01, (y_hips + 0.04) - 0.14)) * 0.42
            hem_f = smoothstep(y_hips, 0.14, ry)
            ring = []
            for si in range(25):
                f = si / 24.0
                th = f * math.tau
                st, ct = math.sin(th), math.cos(th)
                pleat_wave = math.sin(th * 6.0)
                pleat = 1.0 + 0.036 * pleat_wave * hem_f
                px = st * rrx * pleat
                pz = -ct * rrz * pleat
                if ry >= y_hips - 0.04:
                    jw = [(BONE_IDX["Hips"], 1.0)]
                else:
                    side_l = smoothstep(0.05, -0.05, px)
                    side_r = 1.0 - side_l
                    hip_w = smoothstep(y_hips - 0.24, y_hips, ry) * 0.65
                    shin_t = smoothstep(y_knee + 0.10, y_knee - 0.16, ry)
                    leg_w = 1.0 - hip_w
                    jw = [
                        (BONE_IDX["Hips"], hip_w),
                        (BONE_IDX["ThighL"], leg_w * side_l * (1.0 - shin_t)),
                        (BONE_IDX["ShinL"],  leg_w * side_l * shin_t),
                        (BONE_IDX["ThighR"], leg_w * side_r * (1.0 - shin_t)),
                        (BONE_IDX["ShinR"],  leg_w * side_r * shin_t),
                    ]
                # Soft pleat valley & bottom hem AO
                ao_r = 0.96 - max(0.0, -pleat_wave) * 0.12 * hem_f
                if ry < 0.20:
                    ao_r = min(ao_r, 0.84)
                ring.append(((px, ry, pz), (0.56 + f * 0.42, v_uv), jw, ao_r))
            robe_rings.append(ring)
        s_trousers.add_loft(robe_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

        # Draped 3D Solid Saffron Kasaya Sash ("Ca Sa", Mat_Extra) with real 8mm thickness (zero backface culling!)
        sash_rings = []
        n_path = 18
        for si_s in range(n_path + 1):
            t = si_s / n_path  # 0 = back right waist -> 0.5 = left shoulder top -> 1.0 = front right waist
            if t <= 0.5:
                f = t / 0.5
                cy_s = (y_hips + 0.03) + f * ((y_shld + 0.042) - (y_hips + 0.03))
                cx_s = spec["hip_rx"] * 1.00 * (1.0 - f) + (-spec["shoulder_x"] * 0.62) * f
                cz_s = (spec["chest_rz"] * 1.12 + 0.012) * math.sin(f * math.pi) + (spec["hip_rz"] * 0.92 + 0.012) * (1.0 - f)
                n_out = np.array([cx_s, 0.22 * math.sin(f * math.pi), cz_s], dtype=np.float64)
            else:
                f = (t - 0.5) / 0.5
                cy_s = (y_shld + 0.042) * (1.0 - f) + (y_hips + 0.03) * f
                cx_s = (-spec["shoulder_x"] * 0.62) * (1.0 - f) + spec["hip_rx"] * 1.00 * f
                cz_s = -(spec["chest_rz"] * 1.16 + 0.016) * math.sin(f * math.pi) - (spec["hip_rz"] * 1.04 + 0.012) * (1.0 - math.sin(f * math.pi))
                n_out = np.array([cx_s, 0.22 * math.cos(f * math.pi * 0.5), cz_s], dtype=np.float64)
            n_out /= max(1e-6, float(np.linalg.norm(n_out)))
            # Width tangent approximately perpendicular to sash path
            w_dir = np.array([0.040, -0.022, 0.0], dtype=np.float64)
            ring = []
            for wi in range(10):
                ang = (wi / 10.0) * math.tau
                ca = math.cos(ang)  # across width
                sa = math.sin(ang)  # thickness normal
                p_vec = np.array([cx_s, cy_s, cz_s]) + w_dir * ca + n_out * (sa * 0.0055)
                px, py, pz = float(p_vec[0]), float(p_vec[1]), float(p_vec[2])
                jw = torso_weights(py)
                ao_s = 0.86 if sa < -0.2 else 0.98
                ring.append(((px, py, pz), (0.5 + ca * 0.4, t), jw, ao_s))
            sash_rings.append(ring)
        s_extra.add_loft(sash_rings, closed_u=True, cap_start=True, cap_end=True)
    else:
        # Clean Pelvis / Trouser Top (Mat_Trousers) tucked cleanly below waist belt!
        pelv_rings = []
        for py, rx, rz, ao_p, v_p in [
            (y_hips - 0.095, spec["hip_rx"] * 0.84, spec["hip_rz"] * 0.84, 0.84, 0.50),
            (y_hips - 0.042, spec["hip_rx"] * 0.98, spec["hip_rz"] * 0.97, 0.92, 0.56),
            (y_hips + 0.020, spec["hip_rx"] * 0.98, spec["hip_rz"] * 0.97, 0.80, 0.62),  # Under belt AO!
        ]:
            ring = []
            for si in range(19):
                f = si / 18.0
                th = f * math.tau
                st, ct = math.sin(th), math.cos(th)
                sx_p = math.copysign(abs(st) ** 0.88, st)
                cz_p = math.copysign(abs(ct) ** 0.88, ct)
                px = sx_p * rx
                pz = -cz_p * rz
                if py < y_hips - 0.05:
                    sl = smoothstep(0.03, -0.05, px)
                    sr = smoothstep(-0.03, 0.05, px)
                    jw = [(BONE_IDX["Hips"], 0.65), (BONE_IDX["ThighL"], 0.35 * sl), (BONE_IDX["ThighR"], 0.35 * sr)]
                else:
                    jw = [(BONE_IDX["Hips"], 1.0)]
                # Map trousers cleanly into u in [0.56..0.98], v in [0.50..0.62] (pure camo + non-degenerate normal-map tangent!)
                ring.append(((px, py, pz), (0.56 + f * 0.42, v_p), jw, ao_p))
            pelv_rings.append(ring)
        s_trousers.add_loft(pelv_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

    # ------------------------------------------------------------------
    # 6. CONTINUOUS SMOOTH-SKINNED ARMS (Shoulder -> Elbow -> Wrist -> Sculpted Hand + Thumb)
    #    - Keeps arm_dx_wrist = +-0.042 EXACT so palm centers stay at (+-0.042, +0.058, +0.012)!
    #    - UpperArmL maps outer -X deltoid to u=0.89, v=0.22 (insignia patch zone!)
    #    - UpperArmR & Forearms map to u in [0.79..0.99], v in [0.54..0.96] (plain sleeve fabric!)
    # ------------------------------------------------------------------
    arm_r = spec["arm_r"]
    wr_r = spec["wrist_r"]
    for side, s_tag in ((-1.0, "L"), (1.0, "R")):
        b_ua = BONE_IDX["UpperArm" + s_tag]
        b_fa = BONE_IDX["Forearm" + s_tag]
        b_hd = BONE_IDX["Hand" + s_tag]
        b_ch = BONE_IDX["Chest"]
        sx = side * spec["shoulder_x"]
        # Exact wrist offset +-0.042 preserved!
        def arm_pt(y_val: float, _sx=sx, _side=side) -> float:
            t_all = clampf((y_shld - y_val) / max(0.01, y_shld - y_wrist), 0.0, 1.0)
            return _sx + _side * (0.042 * t_all)

        # (a) Upper Arm Sleeve (Mat_Shirt) with crisp 3D short-sleeve cuff rim!
        r_mult = 1.22 if spec["has_monk_robe"] else 1.0
        ua_levels = [
            (y_shld + 0.016,  arm_r * 0.78 * r_mult, [(b_ch, 0.68), (b_ua, 0.32)], 0.04),
            (y_shld - 0.006,  arm_r * 1.05 * r_mult, [(b_ch, 0.40), (b_ua, 0.60)], 0.11),
            (y_shld - 0.048,  arm_r * 1.02 * r_mult, [(b_ch, 0.14), (b_ua, 0.86)], 0.18),
            (y_shld - 0.115,  arm_r * 0.96 * r_mult, [(b_ua, 1.0)],                0.29),
            (y_elbow + 0.055, arm_r * 0.90 * r_mult, [(b_ua, 0.90), (b_fa, 0.10)], 0.38),
            (y_elbow + 0.022, arm_r * 0.94 * r_mult, [(b_ua, 0.72), (b_fa, 0.28)], 0.44),  # Subtle 3D sleeve hem lip!
            (y_elbow + 0.012, arm_r * 0.85 * r_mult, [(b_ua, 0.64), (b_fa, 0.36)], 0.48),  # Tucked hem underside
        ]

        ua_rings = []
        n_arm = 14
        for ui, (ay, rad, jw, v_rel) in enumerate(ua_levels):
            ax_c = arm_pt(ay) - side * (0.042 if ui == 0 else (0.015 if ui == 1 else 0.0))
            v_u = v_rel if s_tag == "L" else (0.54 + ((v_rel - 0.04) / 0.44) * 0.42)
            ring = []
            for k in range(n_arm + 1):
                f = k / n_arm
                if s_tag == "L":
                    # Start seam at inner armpit (+X, th=+PI/2), go through back (+Z, f=0.25) -> outer (-X, f=0.50 -> u=0.89!) -> front (-Z, f=0.75) -> inner (+X, f=1.0)
                    # Viewer looking at outer left sleeve sees +Z on left, -Z on right -> upright, non-mirrored patch!
                    th = math.pi * 0.5 + f * math.tau
                else:
                    # Start seam at inner armpit (-X, th=-PI/2)
                    th = -math.pi * 0.5 + f * math.tau
                u_u = 0.79 + f * 0.20
                px = ax_c + math.sin(th) * rad
                pz = -math.cos(th) * rad * 0.96

                # Vertex-AO: armpit inner side (0.72) & short-sleeve hem underside (0.82)
                inward = -side * math.sin(th)  # +1 facing torso armpit, -1 facing outward
                ao_a = 0.99
                if ui <= 2:
                    pit_w = smoothstep(-0.1, 0.85, inward) * (1.0 - ui * 0.26)
                    ao_a = min(ao_a, 1.0 - pit_w * 0.28)  # 0.72 right in armpit!
                elif ui == 6:
                    ao_a = min(ao_a, 0.82)
                elif inward > 0.3:
                    ao_a = min(ao_a, 0.92)
                ring.append(((px, ay, pz), (u_u, v_u), jw, ao_a))
            ua_rings.append(ring)
        s_shirt.add_loft(ua_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

        # (b) Forearm (Mat_Forearm): Seamless Elbow -> Wrist!
        fa_levels = [
            (y_elbow + 0.012, arm_r * (1.06 if spec["has_monk_robe"] else 0.85), [(b_ua, 0.64), (b_fa, 0.36)], 0.82),
            (y_elbow - 0.028, arm_r * (1.12 if spec["has_monk_robe"] else 0.84), [(b_ua, 0.28), (b_fa, 0.72)], 0.93),
            (y_elbow - 0.095, arm_r * (1.10 if spec["has_monk_robe"] else 0.78), [(b_fa, 1.0)],                0.98),
            (y_wrist + 0.045, wr_r * (1.42 if spec["has_monk_robe"] else 1.12),  [(b_fa, 0.88), (b_hd, 0.12)], 0.96),
            (y_wrist + 0.005, wr_r * (1.05 if spec["has_monk_robe"] else 0.98),  [(b_fa, 0.45), (b_hd, 0.55)], 0.88),
        ]
        fa_rings = []
        for fi, (ay, rad, jw, ao_f) in enumerate(fa_levels):
            ax_c = arm_pt(ay)
            v_f = 0.56 + (fi / (len(fa_levels) - 1)) * 0.40
            ring = []
            for k in range(n_arm + 1):
                f = k / n_arm
                th = (-side * math.pi * 0.5) + f * math.tau
                u_f = 0.79 + f * 0.20
                ring.append(((ax_c + math.sin(th) * rad, ay, -math.cos(th) * rad * 0.94), (u_f, v_f), jw, ao_f))
            fa_rings.append(ring)
        s_forearm.add_loft(fa_rings, closed_u=False, seam_duplicated=True, cap_start=False, cap_end=True)

        # (c) Sculpted Human Hand (Mat_SkinFace, UV = (0.02, 0.02)):
        #     Palm centered around (sx + side*0.042, y_wrist - 0.058, -0.012) + smooth lofted thumb!
        hx_c = arm_pt(y_wrist)  # exact sx + side * 0.042!
        hlen = spec["hand_len"]
        palm_rings = []
        for dy, rx_h, rz_h, x_off, z_off, jw, ao_h in [
            (0.008,        wr_r * 0.86, wr_r * 0.72, 0.0,               0.000, [(b_fa, 0.45), (b_hd, 0.55)], 0.88),
            (-hlen * 0.16, wr_r * 0.82, wr_r * 1.12, 0.0,              -0.004, [(b_hd, 1.0)],                0.96),
            (-hlen * 0.40, wr_r * 0.76, wr_r * 1.24, -side * 0.002,    -0.009, [(b_hd, 1.0)],                0.97),  # Palm center!
            (-hlen * 0.60, wr_r * 0.70, wr_r * 1.16, -side * 0.003,    -0.011, [(b_hd, 1.0)],                0.98),  # Knuckle ridge
            (-hlen * 0.78, wr_r * 0.56, wr_r * 1.00, -side * 0.007,    -0.010, [(b_hd, 1.0)],                0.97),  # Gently curled fingers
            (-hlen * 0.93, wr_r * 0.42, wr_r * 0.80, -side * 0.011,    -0.006, [(b_hd, 1.0)],                0.95),
            (-hlen * 1.02, wr_r * 0.24, wr_r * 0.52, -side * 0.013,    -0.002, [(b_hd, 1.0)],                0.94),
        ]:
            ring = []
            for k in range(12):
                th = (k / 12.0) * math.tau
                in_palm = -side * math.sin(th)
                ao_v = ao_h - max(0.0, in_palm) * 0.08
                ring.append(((hx_c + x_off + math.sin(th) * rx_h, y_wrist + dy, z_off - math.cos(th) * rz_h), SKIN_UV, jw, ao_v))
            palm_rings.append(ring)
        s_skinface.add_loft(palm_rings, closed_u=True, cap_start=True, cap_end=True)

        # Smooth Lofted 3D Thumb (separated soft silhouette curving naturally forward-inward!)
        thumb_jw = [(b_hd, 1.0)]
        thumb_rings = []
        for ti, (tx_o, ty_o, tz_o, tr_x, tr_z, ao_th) in enumerate([
            (-side * wr_r * 0.22, -hlen * 0.14, -wr_r * 0.78, wr_r * 0.34, wr_r * 0.38, 0.86),
            (-side * wr_r * 0.42, -hlen * 0.28, -wr_r * 1.10, wr_r * 0.30, wr_r * 0.33, 0.94),
            (-side * wr_r * 0.56, -hlen * 0.43, -wr_r * 1.28, wr_r * 0.26, wr_r * 0.29, 0.97),
            (-side * wr_r * 0.62, -hlen * 0.55, -wr_r * 1.34, wr_r * 0.20, wr_r * 0.22, 0.98),
            (-side * wr_r * 0.60, -hlen * 0.61, -wr_r * 1.30, wr_r * 0.11, wr_r * 0.12, 0.96),
        ]):
            ring = []
            for k in range(8):
                a = (k / 8.0) * math.tau
                ring.append((
                    (hx_c + tx_o + math.cos(a) * tr_x, y_wrist + ty_o + math.sin(a) * tr_x * 0.35, tz_o + math.sin(a) * tr_z),
                    SKIN_UV,
                    thumb_jw,
                    ao_th,
                ))
            thumb_rings.append(ring)
        s_skinface.add_loft(thumb_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 7. CONTINUOUS SMOOTH-SKINNED LEGS, TROUSER CUFFS & SCULPTED BOOTS (Sole Y = 0.000!)
    # ------------------------------------------------------------------
    tr = spec["thigh_r"]
    kr = spec["knee_r"]
    ar = spec["ankle_r"]
    for side, s_tag in ((-1.0, "L"), (1.0, "R")):
        b_th = BONE_IDX["Thigh" + s_tag]
        b_sh = BONE_IDX["Shin" + s_tag]
        b_ft = BONE_IDX["Foot" + s_tag]
        b_hp = BONE_IDX["Hips"]
        lx = side * spec["thigh_x"]
        n_leg = 14

        # (a) Thigh (Mat_Trousers) -- skip on Monk (robe covers down to Y=0.14)
        if not spec["has_monk_robe"]:
            th_levels = [
                (y_thigh + 0.025, tr * 1.04, [(b_hp, 0.48), (b_th, 0.52)], 0.55),
                (y_thigh - 0.065, tr * 1.02, [(b_hp, 0.16), (b_th, 0.84)], 0.64),
                (y_thigh - 0.190, tr * 0.90, [(b_th, 1.0)],                0.76),
                (y_knee + 0.065,  kr * 1.10, [(b_th, 0.86), (b_sh, 0.14)], 0.88),
                (y_knee + 0.008,  kr * 1.02, [(b_th, 0.54), (b_sh, 0.46)], 0.94),
            ]
            th_rings = []
            for ti, (ly, rad, jw, v_l) in enumerate(th_levels):
                ring = []
                for k in range(n_leg + 1):
                    f = k / n_leg
                    th = f * math.tau
                    inward = -side * math.sin(th)  # +1 facing inner thigh
                    ao_l = 0.99 - smoothstep(0.15, 0.95, inward) * 0.15  # 0.84 inner thigh AO!
                    if ti == 0:
                        ao_l = min(ao_l, 0.85)
                    elif ti == 4:
                        ao_l = min(ao_l, 0.88 if math.cos(th) < -0.2 else 0.95)
                    ring.append(((lx + math.sin(th) * rad, ly, -math.cos(th) * rad * 1.02), (0.56 + f * 0.42, v_l), jw, ao_l))
                th_rings.append(ring)
            s_trousers.add_loft(th_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

        # (b) Shin / Calf (Mat_Shin) with crisp 3D trouser hem cuff above boot!
        if spec["has_monk_robe"]:
            sh_levels = [
                (y_ankle + 0.16,  ar * 1.15, [(b_sh, 1.0)],                0.60, 0.84),
                (y_ankle + 0.10,  ar * 1.08, [(b_sh, 1.0)],                0.72, 0.92),
                (y_ankle + 0.045, ar * 1.00, [(b_sh, 0.82), (b_ft, 0.18)], 0.86, 0.95),
                (y_ankle - 0.008, ar * 0.95, [(b_sh, 0.35), (b_ft, 0.65)], 0.96, 0.82),
            ]
        else:
            sh_levels = [
                (y_knee + 0.008,  kr * 1.02, [(b_th, 0.54), (b_sh, 0.46)], 0.56, 0.92),
                (y_knee - 0.060,  kr * 1.06, [(b_th, 0.16), (b_sh, 0.84)], 0.66, 0.96),
                (y_ankle + 0.140, ar * 1.18, [(b_sh, 1.0)],                0.78, 0.98),
                (y_ankle + 0.045, ar * 1.05, [(b_sh, 0.85), (b_ft, 0.15)], 0.88, 0.96),
                (y_ankle + 0.022, ar * 1.11, [(b_sh, 0.68), (b_ft, 0.32)], 0.92, 0.95),  # Crisp trouser cuff lip!
                (y_ankle + 0.010, ar * 0.96, [(b_sh, 0.45), (b_ft, 0.55)], 0.96, 0.82),  # Cuff underside AO!
                (y_ankle - 0.006, ar * 0.94, [(b_sh, 0.32), (b_ft, 0.68)], 0.98, 0.82),
            ]
        sh_rings = []
        for ly, rad, jw, v_s, ao_base in sh_levels:
            ring = []
            for k in range(n_leg + 1):
                f = k / n_leg
                th = f * math.tau
                inward = -side * math.sin(th)
                ao_s = min(ao_base, 0.99 - smoothstep(0.2, 0.95, inward) * 0.10)
                if ly > y_knee - 0.04 and math.cos(th) < -0.25:
                    ao_s = min(ao_s, 0.84)  # Back of knee AO!
                ring.append(((lx + math.sin(th) * rad, ly, -math.cos(th) * rad * 1.03), (0.56 + f * 0.42, v_s), jw, ao_s))
            sh_rings.append(ring)
        s_shin.add_loft(sh_rings, closed_u=False, seam_duplicated=True, cap_start=spec["has_monk_robe"], cap_end=False)

        # (c) Sculpted Boot / Shoe (Mat_Shoes): Collar rim, sole welt ridge, FLAT SOLE strictly at Y = 0.000!
        slen = spec["shoe_len"]
        sw = spec["shoe_w"]
        sh_h = max(0.065, y_ankle)
        ft_jw = [(b_ft, 1.0)]
        z_heel = 0.056
        z_toe = z_heel - slen
        # (z, half_w, y_bot, y_top, welt_lip, collar_ao, jw)
        shoe_slices = [
            (z_heel,                sw * 0.38, 0.010, sh_h * 0.96, 0.002, 0.82, [(b_sh, 0.25), (b_ft, 0.75)]),
            (z_heel - slen * 0.10,  sw * 0.48, 0.000, sh_h * 1.04, 0.004, 0.82, [(b_sh, 0.22), (b_ft, 0.78)]),  # Boot collar rim!
            (z_heel - slen * 0.26,  sw * 0.49, 0.000, sh_h * 0.92, 0.004, 0.88, [(b_sh, 0.12), (b_ft, 0.88)]),
            (z_heel - slen * 0.44,  sw * 0.47, 0.003, sh_h * 0.76, 0.003, 0.94, ft_jw),  # Subtle arch waist
            (z_heel - slen * 0.66,  sw * 0.51, 0.000, sh_h * 0.58, 0.004, 0.98, ft_jw),  # Forefoot sole flat Y=0.000
            (z_heel - slen * 0.84,  sw * 0.48, 0.000, sh_h * 0.45, 0.004, 0.99, ft_jw),
            (z_heel - slen * 0.94,  sw * 0.39, 0.003, sh_h * 0.35, 0.003, 0.98, ft_jw),
            (z_toe,                 sw * 0.22, 0.009, sh_h * 0.24, 0.001, 0.95, ft_jw),
        ]
        shoe_rings = []
        for sz, rx_s, y_bot, y_top, welt_lip, top_ao, jw in shoe_slices:
            ymid = (y_bot + y_top) * 0.5
            ry_s = max(0.006, (y_top - y_bot) * 0.5)
            ring = []
            for k in range(14):
                a = (k / 14.0) * math.tau
                ca = math.cos(a)
                sa = math.sin(a)
                # Flatten sole cleanly & add subtle 3-4mm sole welt ridge near bottom edge!
                if sa < -0.45:
                    py = y_bot
                    rx_here = rx_s + welt_lip
                    ao_sh = 0.82
                elif sa < -0.15:
                    # Outsole side wall + welt crease
                    t_wall = (sa + 0.45) / 0.30
                    py = y_bot + t_wall * min(0.017, ry_s * 0.48)
                    rx_here = rx_s + welt_lip * (1.0 - t_wall * 0.35)
                    ao_sh = 0.82 + t_wall * 0.06
                else:
                    py = ymid + sa * ry_s
                    rx_here = rx_s
                    ao_sh = top_ao if sa > 0.65 else 0.95
                px = lx + ca * rx_here
                ring.append(((px, py, sz), (0.5, 0.5), jw, ao_sh))
            shoe_rings.append(ring)
        s_shoes.add_loft(shoe_rings, closed_u=True, cap_start=True, cap_end=True)

    meta = {
        "ring_y_stats": ring_y_stats,
        "y_ring6_max": ring_y_stats[6][1],
        "y_ring7_min": ring_y_stats[7][0],
        "y_ring6_min": ring_y_stats[6][0],
        "y_ring7_max": ring_y_stats[7][1],
    }
    return subs, meta


# ==============================================================================
# BINARY GLTF 2.0 (.glb) WRITER -- COLOR_0 (UINT8 NORM VEC4) & ZERO DUMMY SURFACES
# ==============================================================================
def write_glb(out_path: Path, variant: str) -> dict:
    spec = get_variant_spec(variant)
    local_trs, wp, inv_bind = build_skeleton_transforms(spec)
    subs, meta = build_character_meshes(variant, spec, wp)

    # Strictly emit ONLY SubMeshes with real geometry (ZERO 1-triangle dummy surfaces!)
    active_subs = [sm for sm in subs if len(sm.indices) > 0]
    mat_color_lookup = dict(MAT_DEFS)

    bin_chunks = bytearray()
    buffer_views = []
    accessors = []

    def append_bytes(raw: bytes, target: Optional[int] = None) -> int:
        while len(bin_chunks) % 4 != 0:
            bin_chunks.append(0)
        offset = len(bin_chunks)
        bin_chunks.extend(raw)
        bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw)}
        if target is not None:
            bv["target"] = target
        idx = len(buffer_views)
        buffer_views.append(bv)
        return idx

    # 1. Inverse Bind Matrices (17 x mat4 column-major float32)
    ibm_arr = np.zeros((len(BONE_NAMES), 16), dtype=np.float32)
    for i, m in enumerate(inv_bind):
        ibm_arr[i] = m.T.astype(np.float32).reshape(16)
    ibm_bv = append_bytes(ibm_arr.tobytes())
    ibm_acc = len(accessors)
    accessors.append({
        "bufferView": ibm_bv,
        "componentType": 5126,
        "count": len(BONE_NAMES),
        "type": "MAT4",
    })

    # 2. Primitives & Materials for active SubMeshes ONLY
    primitives = []
    materials = []
    surface_names = []
    total_verts = 0
    total_tris = 0

    for mat_slot, sm in enumerate(active_subs):
        pos = np.array(sm.positions, dtype=np.float32)
        nrm = sm.compute_smooth_normals()
        uv  = np.array(sm.uvs, dtype=np.float32)
        col = np.array(sm.colors, dtype=np.uint8)
        jnt = np.array(sm.joints, dtype=np.uint8)
        wgt = np.array(sm.weights, dtype=np.float32)
        idx = np.array(sm.indices, dtype=np.uint16)

        total_verts += len(pos)
        total_tris += len(idx) // 3
        surface_names.append(sm.mat_name)

        bv_pos = append_bytes(pos.tobytes(), 34962)
        bv_nrm = append_bytes(nrm.tobytes(), 34962)
        bv_uv  = append_bytes(uv.tobytes(),  34962)
        bv_col = append_bytes(col.tobytes(), 34962)
        bv_jnt = append_bytes(jnt.tobytes(), 34962)
        bv_wgt = append_bytes(wgt.tobytes(), 34962)
        bv_idx = append_bytes(idx.tobytes(), 34963)

        acc_pos = len(accessors)
        accessors.append({
            "bufferView": bv_pos, "componentType": 5126, "count": len(pos), "type": "VEC3",
            "min": [float(v) for v in pos.min(axis=0)],
            "max": [float(v) for v in pos.max(axis=0)],
        })
        acc_nrm = len(accessors)
        accessors.append({"bufferView": bv_nrm, "componentType": 5126, "count": len(nrm), "type": "VEC3"})
        acc_uv = len(accessors)
        accessors.append({"bufferView": bv_uv, "componentType": 5126, "count": len(uv), "type": "VEC2"})
        acc_col = len(accessors)
        accessors.append({
            "bufferView": bv_col, "componentType": 5121, "normalized": True,
            "count": len(col), "type": "VEC4",
        })
        acc_jnt = len(accessors)
        accessors.append({"bufferView": bv_jnt, "componentType": 5121, "count": len(jnt), "type": "VEC4"})
        acc_wgt = len(accessors)
        accessors.append({"bufferView": bv_wgt, "componentType": 5126, "count": len(wgt), "type": "VEC4"})
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx, "componentType": 5123, "count": len(idx), "type": "SCALAR",
            "min": [int(idx.min())], "max": [int(idx.max())],
        })

        primitives.append({
            "attributes": {
                "POSITION": acc_pos,
                "NORMAL": acc_nrm,
                "TEXCOORD_0": acc_uv,
                "COLOR_0": acc_col,
                "JOINTS_0": acc_jnt,
                "WEIGHTS_0": acc_wgt,
            },
            "indices": acc_idx,
            "material": mat_slot,
        })
        materials.append({
            "name": sm.mat_name,
            "pbrMetallicRoughness": {
                "baseColorFactor": mat_color_lookup[sm.mat_name],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.72,
            },
        })

    # 3. Build Scene Nodes: 0..16 = Bones, 17 = HumanoidBody, 18 = HumanoidArmature
    children_map: Dict[int, List[int]] = {i: [] for i in range(len(BONE_NAMES))}
    for i, b in enumerate(BONE_NAMES):
        p = BONE_PARENTS[b]
        if p is not None:
            children_map[BONE_IDX[p]].append(i)

    nodes = []
    for i, b in enumerate(BONE_NAMES):
        t, q = local_trs[b]
        nd = {
            "name": b,
            "translation": [float(t[0]), float(t[1]), float(t[2])],
            "rotation": [float(q[0]), float(q[1]), float(q[2]), float(q[3])],
        }
        if children_map[i]:
            nd["children"] = children_map[i]
        nodes.append(nd)

    mesh_node_idx = len(nodes)
    nodes.append({"name": "HumanoidBody", "mesh": 0, "skin": 0})
    arm_node_idx = len(nodes)
    nodes.append({"name": "HumanoidArmature", "children": [mesh_node_idx, BONE_IDX["Hips"]]})

    while len(bin_chunks) % 4 != 0:
        bin_chunks.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "TruongSaCommander_V81_RigGen"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [arm_node_idx]}],
        "nodes": nodes,
        "meshes": [{"name": f"HumanoidMesh_{variant}", "primitives": primitives}],
        "skins": [{
            "name": "HumanoidSkeleton",
            "inverseBindMatrices": ibm_acc,
            "joints": list(range(len(BONE_NAMES))),
            "skeleton": BONE_IDX["Hips"],
        }],
        "materials": materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(bin_chunks)}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
    with open(out_path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(bin_chunks), 0x004E4942))
        f.write(bin_chunks)

    print(
        f"[RigGen] {out_path.name:20s} | {total_len/1024:6.1f} KB | "
        f"{total_verts:4d} verts | {total_tris:4d} tris | {len(surface_names)} surfs "
        f"| R6_max={meta['y_ring6_max']:.4f} < R7_min={meta['y_ring7_min']:.4f}"
    )
    return {
        "file": out_path.name,
        "bytes": total_len,
        "verts": total_verts,
        "tris": total_tris,
        "surfaces": surface_names,
        "meta": meta,
    }


# ==============================================================================
# CRISP 256x256 SEMI-REALISTIC VIETNAMESE FACE TEXTURE GENERATOR (12 VARIANTS)
# ==============================================================================
def _clamp_rgb(r: float, g: float, b: float) -> Tuple[int, int, int]:
    return (int(clampf(r, 0, 255)), int(clampf(g, 0, 255)), int(clampf(b, 0, 255)))


def _almond_eye_points(cx: float, cy: float, rx: float, ry: float, sign: int) -> List[Tuple[float, float]]:
    """
    Smooth semi-realistic Vietnamese almond eye outline.
    sign = -1 for viewer-left eye (character's left), +1 for viewer-right eye.
    Inner canthus points toward center (cx - sign*rx), outer canthus lifts slightly (cx + sign*rx).
    """
    pts = []
    # Upper lid from inner canthus -> outer canthus (16 points)
    for i in range(17):
        t = i / 16.0  # 0 = inner, 1 = outer
        x = cx + sign * (-rx + 2.0 * rx * t)
        # Arch peaks slightly medial-center (t ~ 0.44), outer corner lifted slightly (-0.12*ry)
        arch = math.sin(t * math.pi) ** 0.88
        lift = -0.14 * ry * (t ** 1.6)
        y = cy - ry * 1.02 * arch + lift
        pts.append((x, y))
    # Lower lid from outer canthus -> inner canthus (16 points)
    for i in range(1, 16):
        t = 1.0 - (i / 16.0)
        x = cx + sign * (-rx + 2.0 * rx * t)
        # Flatter graceful lower lid curve
        drop = (math.sin(t * math.pi) ** 1.15) * 0.78
        lift = -0.14 * ry * (t ** 1.6)
        y = cy + ry * drop + lift
        pts.append((x, y))
    return pts


def generate_face_texture(
    filename: str,
    skin_rgb: Tuple[int, int, int],
    style: str = "male",
    seed: int = 10,
) -> None:
    """
    256x256 semi-realistic Vietnamese face texture (rendered at 2x 512x512 -> LANCZOS downsampled).
    Exact UV alignment with build_character_meshes():
      - Pure skin corner: u,v in [0.00..0.08] strictly uniform skin_rgb (for neck, ears, hands!)
      - Eyebrows:  v = 0.381, u = 0.395 / 0.605
      - Eyes:      v = 0.448, u = 0.395 / 0.605
      - Nose tip:  v = 0.548, u = 0.500
      - Mouth:     v = 0.653, u = 0.500
      - Chin:      v = 0.844, u = 0.500
    """
    S = 256
    W = S * 2  # 512x512 supersampling workspace
    sr, sg, sb = skin_rgb
    img = Image.new("RGBA", (W, W), (sr, sg, sb, 255))

    is_fem = style in ("female", "teen_female", "elder_female")
    is_child = (style == "child")
    is_teen = style in ("teen_male", "teen_female")
    is_elder = style in ("elder_male", "elder_female", "monk")

    # 1. Silky analytic NumPy float32 airbrush facial shading (ZERO dark alpha-blur halo rings!)
    # Strictly confined inside u,v in [0.12..0.88] so outer border & top-left corner stay 100% pure skin_rgb!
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

    # Smooth sunlit forehead, nose bridge & chin warmth
    add_gauss(0.50, 0.285, 0.135, 0.068, 10.0, 8.5, 7.0)
    add_gauss(0.50, 0.495, 0.022, 0.058, 14.0, 11.5, 9.0)
    add_gauss(0.50, 0.795, 0.048, 0.036, 7.0, 5.5, 4.5)

    # Subtle cheekbone & temple contour (no dark spots!)
    add_gauss(0.22, 0.44, 0.065, 0.125, -10.0, -9.0, -7.5)
    add_gauss(0.78, 0.44, 0.065, 0.125, -10.0, -9.0, -7.5)
    add_gauss(0.30, 0.73, 0.075, 0.075, -8.0, -7.5, -6.5)
    add_gauss(0.70, 0.73, 0.075, 0.075, -8.0, -7.5, -6.5)

    # Warm healthy coastal Vietnamese cheek blush
    blush_k = 1.0 if is_child else (0.90 if style in ("female", "teen_female") else (0.62 if style == "elder_female" else 0.36))
    add_gauss(0.335, 0.555, 0.072, 0.052, 16.0 * blush_k, -8.5 * blush_k, -7.5 * blush_k)
    add_gauss(0.665, 0.555, 0.072, 0.052, 16.0 * blush_k, -8.5 * blush_k, -7.5 * blush_k)

    # Soft eye-socket upper-lid contour, nose-side shading, under-nose & philtrum, under-lip shadow
    add_gauss(0.395, 0.432, 0.055, 0.028, -14.0, -12.5, -11.0)
    add_gauss(0.605, 0.432, 0.055, 0.028, -14.0, -12.5, -11.0)
    add_gauss(0.470, 0.505, 0.015, 0.046, -13.0, -11.5, -10.0)
    add_gauss(0.530, 0.505, 0.015, 0.046, -13.0, -11.5, -10.0)
    add_gauss(0.500, 0.562, 0.026, 0.014, -17.0, -15.0, -13.0)
    add_gauss(0.500, 0.602, 0.010, 0.026, -9.0, -8.0, -7.0)
    add_gauss(0.500, 0.684, 0.036, 0.013, -15.0, -13.5, -12.0)

    # Smooth edge fade mask so outer 12% margin & top-left corner remain 100.0% pure skin_rgb!
    mx = np.clip((np.minimum(xx, 1.0 - xx) - 0.10) / 0.08, 0.0, 1.0)
    my_m = np.clip((np.minimum(yy, 1.0 - yy) - 0.10) / 0.08, 0.0, 1.0)
    mask = (mx * my_m)[:, :, None]
    pure = np.array([float(sr), float(sg), float(sb)], dtype=np.float32)[None, None, :]
    blended = pure * (1.0 - mask) + np.clip(base_arr, 0.0, 255.0) * mask
    img = Image.fromarray(np.clip(blended, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")
    draw = ImageDraw.Draw(img, "RGBA")

    # 2. Semi-Realistic Almond Eyes (clipped sclera + dark espresso iris + eyelid crease + catchlight)
    eye_y = W * 0.448
    eye_dx = W * 0.105
    eye_rx = W * (0.049 if is_child else (0.047 if is_fem else 0.046))
    eye_ry = W * (
        0.025 if is_child else (
            0.0215 if style in ("female", "teen_female") else (
                0.0175 if style in ("monk", "elder_male") else (
                    0.0190 if style == "elder_female" else 0.0200
                )
            )
        )
    )

    for sign in (-1, 1):
        cx = W * 0.5 + sign * eye_dx
        almond_pts = _almond_eye_points(cx, eye_y, eye_rx, eye_ry, sign)

        # Build crisp per-eye alpha mask so iris & upper-lid shadow stay strictly inside almond eye!
        eye_mask = Image.new("L", (W, W), 0)
        em_d = ImageDraw.Draw(eye_mask)
        em_d.polygon(almond_pts, fill=255)

        eye_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        el_d = ImageDraw.Draw(eye_layer, "RGBA")
        # Natural warm off-white sclera (slightly shaded at corners)
        el_d.polygon(almond_pts, fill=(242, 238, 234, 255))
        # Subtle inner pink caruncle hint
        car_x = cx - sign * (eye_rx * 0.86)
        el_d.ellipse([car_x - 3, eye_y - 2, car_x + 3, eye_y + 3], fill=(208, 138, 128, 190))

        # Deep Vietnamese espresso-brown iris (tucked naturally beneath upper eyelid!)
        iris_r = eye_ry * (1.06 if is_child else 1.00)
        iy_c = eye_y - eye_ry * 0.06
        el_d.ellipse([cx - iris_r, iy_c - iris_r, cx + iris_r, iy_c + iris_r], fill=(38, 24, 18, 255))  # Limbal ring
        ir2 = iris_r * 0.84
        el_d.ellipse([cx - ir2, iy_c - ir2 + 0.5, cx + ir2, iy_c + ir2 + 0.5], fill=(68, 42, 28, 255))  # Warm brown iris
        pup_r = iris_r * 0.46
        el_d.ellipse([cx - pup_r, iy_c - pup_r, cx + pup_r, iy_c + pup_r], fill=(14, 10, 10, 255))  # Pupil

        # Soft shadow cast by upper lashes onto top 25% of sclera/iris
        el_d.rectangle([cx - eye_rx - 2, eye_y - eye_ry - 4, cx + eye_rx + 2, eye_y - eye_ry * 0.36], fill=(26, 18, 16, 62))

        # Crisp subtle catchlights (upper-left key + tiny lower-right rim)
        cl_r = max(1.6, iris_r * 0.21)
        clx = cx - iris_r * 0.36
        cly = iy_c - iris_r * 0.28
        el_d.ellipse([clx - cl_r, cly - cl_r, clx + cl_r, cly + cl_r], fill=(255, 254, 250, 238))
        cl2_r = max(1.0, iris_r * 0.11)
        el_d.ellipse([cx + iris_r * 0.28 - cl2_r, iy_c + iris_r * 0.22 - cl2_r,
                      cx + iris_r * 0.28 + cl2_r, iy_c + iris_r * 0.22 + cl2_r], fill=(255, 250, 242, 165))

        img.paste(eye_layer, (0, 0), eye_mask)
        draw = ImageDraw.Draw(img, "RGBA")

        # Upper lash line (follows top 17 almond points cleanly!)
        upper_pts = almond_pts[:17]
        lash_w = 5 if style in ("female", "teen_female") else (4 if is_child else 3)
        draw.line(upper_pts, fill=(22, 16, 14, 250), width=lash_w, joint="curve")
        if style in ("female", "teen_female"):
            # Subtle natural outer lash taper
            ox, oy = upper_pts[-1]
            draw.line([(ox - sign * 2, oy), (ox + sign * 5, oy - 3)], fill=(26, 18, 16, 220), width=3)

        # Delicate lower lash margin
        lower_pts = [almond_pts[0]] + list(reversed(almond_pts[17:])) + [almond_pts[16]]
        draw.line(lower_pts, fill=(*_clamp_rgb(sr - 62, sg - 56, sb - 50), 135), width=2, joint="curve")

        # Upper eyelid crease (natural Vietnamese eyelid fold!)
        crease_pts = [(x, y - (4.5 if is_fem else 3.8) - 1.5 * math.sin((i / 16.0) * math.pi)) for i, (x, y) in enumerate(upper_pts[1:-1])]
        draw.line(crease_pts, fill=(*_clamp_rgb(sr - 56, sg - 50, sb - 44), 155), width=2, joint="curve")

        # 3. Tapered Natural Eyebrows (filled tapered polygon, NO stick lines!)
        brow_y = W * (0.377 if is_child else 0.381)
        if style in ("elder_male", "elder_female"):
            brow_col = (108, 104, 102, 225)
        elif style == "monk":
            brow_col = (94, 88, 84, 225)
        elif is_fem:
            brow_col = (44, 30, 24, 225)
        elif is_child:
            brow_col = (54, 40, 32, 200)
        else:
            brow_col = (30, 22, 18, 240)

        h_head = 6.2 if style in ("male", "elder_male") else (4.0 if is_fem else (3.8 if is_child else 4.8))
        h_arch = h_head * 0.78
        h_tail = 1.4
        arch_lift = 4.6 if is_fem else (2.8 if is_teen else 2.2)

        bx0 = cx - sign * (eye_rx * 1.04)  # medial brow head
        bx1 = cx + sign * (eye_rx * 0.22)  # arch peak (2/3 outward)
        bx2 = cx + sign * (eye_rx * 1.16)  # finely tapered lateral tail
        by0 = brow_y + 2.0
        by1 = brow_y - arch_lift
        by2 = brow_y + (0.5 if is_fem else 2.5)

        brow_poly = [
            (bx0, by0 - h_head * 0.55),
            (bx1, by1 - h_arch * 0.55),
            (bx2, by2 - h_tail * 0.5),
            (bx2, by2 + h_tail * 0.5),
            (bx1, by1 + h_arch * 0.55),
            (bx0, by0 + h_head * 0.55),
        ]
        draw.polygon(brow_poly, fill=brow_col)

        # Warm subtle crow's-feet laugh lines for elder_male, elder_female, monk!
        if is_elder:
            cf_col = (*_clamp_rgb(sr - 42, sg - 38, sb - 34), 105)
            ox, oy = upper_pts[-1]
            draw.line([(ox + sign * 3, oy - 1), (ox + sign * 12, oy - 5)], fill=cf_col, width=2)
            draw.line([(ox + sign * 4, oy + 2), (ox + sign * 13, oy + 2)], fill=cf_col, width=2)
            draw.line([(ox + sign * 3, oy + 5), (ox + sign * 11, oy + 8)], fill=cf_col, width=2)

    # 4. Refined Nose Nostrils & Alar Wing Shading (v = 0.548)
    ny = W * 0.548
    nostril_col = (*_clamp_rgb(sr - 68, sg - 60, sb - 52), 165)
    draw.ellipse([W * 0.5 - 11, ny - 2, W * 0.5 - 4, ny + 3.5], fill=nostril_col)
    draw.ellipse([W * 0.5 + 4,  ny - 2, W * 0.5 + 11, ny + 3.5], fill=nostril_col)
    wing_col = (*_clamp_rgb(sr - 42, sg - 38, sb - 34), 115)
    draw.arc([W * 0.5 - 17, ny - 8, W * 0.5 - 5, ny + 5], start=105, end=235, fill=wing_col, width=2)
    draw.arc([W * 0.5 + 5,  ny - 8, W * 0.5 + 17, ny + 5], start=305, end=75,  fill=wing_col, width=2)
    # Soft nostril bridge bottom arc
    draw.arc([W * 0.5 - 9, ny - 4, W * 0.5 + 9, ny + 6], start=20, end=160, fill=(*_clamp_rgb(sr - 48, sg - 42, sb - 38), 110), width=2)

    # 5. Warm Rosy / Natural Brown Lips with Cupid's Bow & Lower-Lip Shadow (v = 0.653)
    my = W * 0.653
    mw = W * (0.064 if is_child else (0.060 if is_fem else 0.065))
    if style in ("female", "teen_female"):
        up_lip_col = (182, 86, 86, 232)
        lo_lip_col = (206, 108, 106, 228)
        lip_hi = (228, 146, 142, 165)
    elif style == "elder_female":
        up_lip_col = (168, 92, 90, 220)
        lo_lip_col = (188, 112, 108, 215)
        lip_hi = (210, 140, 136, 130)
    elif is_child:
        up_lip_col = (186, 98, 94, 225)
        lo_lip_col = (210, 124, 118, 220)
        lip_hi = (230, 158, 150, 150)
    else:
        # Natural muted terracotta / warm brown-rose male & elder lips
        up_lip_col = (*_clamp_rgb(sr - 42, sg - 56, sb - 50), 220)
        lo_lip_col = (*_clamp_rgb(sr - 24, sg - 42, sb - 38), 210)
        lip_hi = (*_clamp_rgb(sr - 4, sg - 22, sb - 20), 120)

    # Upper lip polygon with Cupid's bow!
    up_poly = [
        (W * 0.5 - mw, my + 1.5),
        (W * 0.5 - mw * 0.42, my - 5.5),
        (W * 0.5 - mw * 0.16, my - 7.5),
        (W * 0.5, my - 5.2),  # Cupid's bow center dip
        (W * 0.5 + mw * 0.16, my - 7.5),
        (W * 0.5 + mw * 0.42, my - 5.5),
        (W * 0.5 + mw, my + 1.5),
        (W * 0.5 + mw * 0.45, my + 3.0),
        (W * 0.5, my + 3.5),
        (W * 0.5 - mw * 0.45, my + 3.0),
    ]
    draw.polygon(up_poly, fill=up_lip_col)

    # Lower lip polygon (fuller, softly lit)
    lo_poly = [
        (W * 0.5 - mw * 0.88, my + 2.0),
        (W * 0.5 - mw * 0.45, my + 3.2),
        (W * 0.5, my + 3.6),
        (W * 0.5 + mw * 0.45, my + 3.2),
        (W * 0.5 + mw * 0.88, my + 2.0),
        (W * 0.5 + mw * 0.50, my + 10.2),
        (W * 0.5, my + 11.8),
        (W * 0.5 - mw * 0.50, my + 10.2),
    ]
    draw.polygon(lo_poly, fill=lo_lip_col)
    # Soft sunlit lower-lip center sheen
    draw.ellipse([W * 0.5 - mw * 0.34, my + 4.8, W * 0.5 + mw * 0.34, my + 9.4], fill=lip_hi)

    # Gentle smile line & mouth corner dimples
    crease_col = (*_clamp_rgb(sr - 88, sg - 84, sb - 76), 220)
    smile_pts = [
        (W * 0.5 - mw - 2.0, my + 0.5),
        (W * 0.5 - mw * 0.50, my + 3.2),
        (W * 0.5, my + 3.6),
        (W * 0.5 + mw * 0.50, my + 3.2),
        (W * 0.5 + mw + 2.0, my + 0.5),
    ]
    draw.line(smile_pts, fill=crease_col, width=2, joint="curve")
    # Crisp soft lower-lip cast shadow directly under lower lip
    draw.arc([W * 0.5 - mw * 0.58, my + 7.5, W * 0.5 + mw * 0.58, my + 16.5],
             start=22, end=158, fill=(*_clamp_rgb(sr - 52, sg - 48, sb - 44), 145), width=3)

    # Gentle outward-curving nasolabial laugh lines for elders & monk (nose wing -> outside mouth corner!)
    if is_elder:
        nl_col = (*_clamp_rgb(sr - 38, sg - 34, sb - 30), 95)
        for sign in (-1, 1):
            nl_pts = [
                (W * 0.5 + sign * 19.0, ny + 4.0),
                (W * 0.5 + sign * 32.0, (ny + my) * 0.5 + 3.0),
                (W * 0.5 + sign * 41.0, my + 2.0),
                (W * 0.5 + sign * 43.0, my + 12.0),
            ]
            draw.line(nl_pts, fill=nl_col, width=2, joint="curve")

    # Enforce 100% pure uniform skin_rgb in top-left corner [0..0.09]x[0..0.09] (and clean edge margin)
    # so neck, ears, hands at UV=(0.02, 0.02) match seamlessly with ZERO mipmap bleed!
    pad = int(W * 0.095)
    draw.rectangle([0, 0, pad, pad], fill=(sr, sg, sb, 255))

    out = img.convert("RGB").resize((S, S), Image.Resampling.LANCZOS)
    # Re-stamp exact pure corner after LANCZOS so top-left 22x22 px is 100.0% exact skin_rgb
    arr = np.array(out, dtype=np.uint8)
    arr[0:22, 0:22, 0] = sr
    arr[0:22, 0:22, 1] = sg
    arr[0:22, 0:22, 2] = sb
    Image.fromarray(arr, mode="RGB").save(TEX_DIR / filename, optimize=True)


# ==============================================================================
# CLOTH PBR MAPS (256x256 FINE DIAGONAL COTTON TWILL NORMAL + 128x128 ROUGHNESS)
# ==============================================================================
def generate_cloth_pbr_maps() -> None:
    """
    Fine seamless diagonal cotton twill micro-weave normal (256x256, designed for uv1_scale=3)
    and matte cotton roughness map (128x128). Zero 45-degree cardboard stripes!
    """
    S = 256
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)

    # Authentic fine interlocking cotton twill micro-weave (period 4-8 px, strictly periodic modulo 256!)
    # True crossed warp & weft cotton yarns + subtle diagonal twill rib -- ZERO 45-deg cardboard stripes!
    kx = xx * (2.0 * math.pi / 4.0)
    ky = yy * (2.0 * math.pi / 4.0)
    # Interlocking over/under cotton weave (checkerboard + horizontal weft + vertical warp + subtle twill)
    height = (
        0.38 * np.sin(kx) * np.sin(ky)
        + 0.24 * np.cos(kx)
        + 0.24 * np.cos(ky)
        + 0.14 * np.sin((xx + yy) * (2.0 * math.pi / 8.0))
        + 0.08 * np.sin(xx * (2.0 * math.pi / 32.0)) * np.cos(yy * (2.0 * math.pi / 32.0))
    )

    # Seamless periodic finite-difference gradients
    gx = 0.5 * (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1))
    gy = 0.5 * (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0))
    strength = 0.26
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([(nx / ln) * 0.5 + 0.5, (ny / ln) * 0.5 + 0.5, (nz / ln) * 0.5 + 0.5], axis=-1)
    Image.fromarray(np.clip(nrm * 255.0, 0, 255).astype(np.uint8), mode="RGB").save(
        TEX_DIR / "fabric_cloth_normal.png", optimize=True
    )

    # 128x128 Seamless Matte Cotton Roughness Map (0.74..0.88)
    R = 128
    ry, rx = np.mgrid[0:R, 0:R].astype(np.float32)
    r_weave = (
        0.45 * np.sin((rx + ry) * (2.0 * math.pi / 4.0))
        + 0.30 * np.sin(rx * (2.0 * math.pi / 4.0)) * np.cos(ry * (2.0 * math.pi / 4.0))
        + 0.25 * np.sin(rx * (2.0 * math.pi / 32.0)) * np.cos(ry * (2.0 * math.pi / 32.0))
    )
    rough = np.clip(0.81 + r_weave * 0.055, 0.73, 0.90)
    Image.fromarray((rough * 255.0).astype(np.uint8), mode="L").save(
        TEX_DIR / "fabric_cloth_rough.png", optimize=True
    )


# ==============================================================================
# 13 UNIFORM TEXTURES + SEAMLESS TROUSERS FABRIC (UNIFIED V8.1 UV ATLAS!)
# ==============================================================================
def _star_points(cx: float, cy: float, r_outer: float, r_inner: float) -> List[Tuple[float, float]]:
    pts = []
    for i in range(10):
        ang = -math.pi * 0.5 + i * (math.pi / 5.0)
        r = r_outer if (i % 2 == 0) else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts


def generate_uniform_textures() -> None:
    """
    Matches EXACT unified V8.1 UV layout from build_character_meshes():
      Torso continuous strip: u in [0.00 .. 0.76]
        - Back center seam: u = 0.00 (left-back) & u = 0.76 (right-back)
        - Left shoulder:    u = 0.19 (epaulettes strictly on top: v in [0.066..0.128]!)
        - Left chest:       u = 0.295 (pockets / ribbons / red cross / CSB shield: v in [0.27..0.44]!)
        - Front center:     u = 0.380 (placket, lapels, tie, pioneer scarf knot, buckle)
        - Right chest:      u = 0.465 (pocket, red-gold nametag, wings: v in [0.27..0.44]!)
        - Right shoulder:   u = 0.570 (epaulettes strictly on top: v in [0.066..0.128]!)
      UpperArmL insignia strip: u in [0.79 .. 0.99], v in [0.04 .. 0.48]
        - Outer left deltoid center: u = 0.89, v = 0.22 (Vietnam flag / CSB shield / School crest!)
      UpperArmR & Forearm plain strip: u in [0.79 .. 0.99], v in [0.54 .. 0.98]
      Lower-right pure fabric/camo area for Marine trousers: u in [0.56 .. 0.99], v in [0.54 .. 0.98]
    """

    def make_fabric(S: int, base_rgb: Tuple[int, int, int], weave_amp: float = 3.2, fold_amp: float = 3.5) -> Image.Image:
        # Clean, low-entropy subtle cotton twill + soft drape shading (crisp visuals & compact PNG size!)
        yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
        twill = np.sin((xx + yy) * (2.0 * math.pi / 4.0)) * (weave_amp * 0.55)
        cross = np.sin(xx * (2.0 * math.pi / 4.0)) * np.cos(yy * (2.0 * math.pi / 4.0)) * (weave_amp * 0.35)
        folds = (
            np.sin(xx * (2.0 * math.pi / (S * 0.19))) * (fold_amp * 0.55)
            + np.cos(yy * (2.0 * math.pi / (S * 0.45))) * (fold_amp * 0.45)
        )
        delta = twill + cross + folds
        arr = np.empty((S, S, 3), dtype=np.float32)
        for c in range(3):
            arr[:, :, c] = base_rgb[c] + delta
        return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    def draw_shadow_rect(im: Image.Image, box: List[int], offset: Tuple[int, int] = (2, 3), alpha: int = 58, blur: float = 2.0) -> Image.Image:
        sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        x0, y0, x1, y1 = box
        sd.rectangle([x0 + offset[0], y0 + offset[1], x1 + offset[0], y1 + offset[1]], fill=(16, 20, 28, alpha))
        sh = sh.filter(ImageFilter.GaussianBlur(radius=blur))
        return Image.alpha_composite(im.convert("RGBA"), sh).convert("RGB")

    def draw_shadow_poly(im: Image.Image, pts: List[Tuple[float, float]], offset: Tuple[int, int] = (2, 3), alpha: int = 62, blur: float = 2.2) -> Image.Image:
        sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        shifted = [(x + offset[0], y + offset[1]) for x, y in pts]
        sd.polygon(shifted, fill=(14, 18, 26, alpha))
        sh = sh.filter(ImageFilter.GaussianBlur(radius=blur))
        return Image.alpha_composite(im.convert("RGBA"), sh).convert("RGB")

    def draw_pocket(im: Image.Image, cx: int, cy: int, pw: int, ph: int,
                    line_col, fill_col, btn_col=None, flap_col=None) -> Image.Image:
        x0, y0, x1, y1 = cx - pw // 2, cy - ph // 2, cx + pw // 2, cy + ph // 2
        im = draw_shadow_rect(im, [x0, y0, x1, y1], (2, 3), 52, 2.0)
        d = ImageDraw.Draw(im)
        d.rectangle([x0, y0, x1, y1], fill=fill_col, outline=line_col, width=2)
        # Subtle pleat center stitch
        d.line([(cx, y0 + 16), (cx, y1 - 2)], fill=line_col, width=1)
        # Flap drop shadow & pointed flap
        flap_pts = [(x0 - 1, y0), (x1 + 1, y0), (x1 + 1, y0 + int(ph * 0.28)), (cx, y0 + int(ph * 0.44)), (x0 - 1, y0 + int(ph * 0.28))]
        im = draw_shadow_poly(im, flap_pts, (0, 3), 58, 1.5)
        d = ImageDraw.Draw(im)
        d.polygon(flap_pts, fill=(flap_col if flap_col else fill_col), outline=line_col)
        if btn_col:
            by = y0 + int(ph * 0.28)
            d.ellipse([cx - 3, by - 3, cx + 3, by + 3], fill=btn_col, outline=line_col)
        return im

    def draw_epaulettes(im: Image.Image, S: int, board_col, border_col, stripe_col,
                        btn_col=(236, 200, 68), stars: int = 2, piping_col=None) -> Image.Image:
        """
        Draws epaulettes STRICTLY ON TOP OF SHOULDERS:
        Left shoulder u = 0.19, Right shoulder u = 0.57, v in [0.066 .. 0.128]!
        Never drops below v = 0.130 -> zero armpit bleed!
        """
        y_in = int(S * 0.066)   # Inner neck tip (pointed with button)
        y_out = int(S * 0.126)  # Outer deltoid edge (rank bars)
        hw = int(S * 0.036)     # ~5.4 cm physical width across shoulder ridge
        for u_c in (0.19, 0.57):
            cx = int(S * u_c)
            pts = [
                (cx - hw, y_out),
                (cx + hw, y_out),
                (cx + hw, y_in + 7),
                (cx, y_in),
                (cx - hw, y_in + 7),
            ]
            im = draw_shadow_poly(im, pts, (0, 2), 54, 1.4)
            d = ImageDraw.Draw(im)
            d.polygon(pts, fill=board_col, outline=border_col)
            if piping_col:
                d.line([(cx - hw + 2, y_out - 2), (cx - hw + 2, y_in + 8), (cx, y_in + 2),
                        (cx + hw - 2, y_in + 8), (cx + hw - 2, y_out - 2)], fill=piping_col, width=2)
            # Crisp rank bars near outer shoulder edge
            d.line([(cx - hw + 3, y_out - 5), (cx + hw - 3, y_out - 5)], fill=stripe_col, width=3)
            d.line([(cx - hw + 3, y_out - 11), (cx + hw - 3, y_out - 11)], fill=stripe_col, width=2)
            if stars >= 1:
                sy = (y_in + y_out) // 2 - 2
                if stars == 2:
                    d.polygon(_star_points(cx - 6, sy, 4.0, 1.8), fill=btn_col)
                    d.polygon(_star_points(cx + 6, sy, 4.0, 1.8), fill=btn_col)
                else:
                    d.polygon(_star_points(cx, sy, 4.2, 1.9), fill=btn_col)
            # Inner collar button
            d.ellipse([cx - 2, y_in + 4, cx + 2, y_in + 8], fill=btn_col)
        return im

    def draw_nametag(d: ImageDraw.ImageDraw, S: int, bg_col=(188, 28, 30), border_col=(236, 198, 66), text_col=(248, 224, 118)) -> None:
        # Right chest above right pocket: u = 0.465, v = 0.285
        cx, cy = int(S * 0.465), int(S * 0.286)
        hw, hh = int(S * 0.032), int(S * 0.011)
        d.rectangle([cx - hw, cy - hh, cx + hw, cy + hh], fill=bg_col, outline=border_col, width=2)
        d.line([(cx - hw + 5, cy - 1), (cx + hw - 5, cy - 1)], fill=text_col, width=2)
        d.line([(cx - hw + 8, cy + 3), (cx + hw - 8, cy + 3)], fill=text_col, width=1)

    def draw_ribbon_bar(d: ImageDraw.ImageDraw, S: int) -> None:
        # Left chest above left pocket: u = 0.295, v = 0.286
        cx, cy = int(S * 0.295), int(S * 0.286)
        cols = [(204, 34, 34), (236, 194, 46), (34, 112, 184), (42, 148, 72)]
        rw = 8
        rx0 = cx - (len(cols) * rw) // 2
        for i, rc in enumerate(cols):
            d.rectangle([rx0 + i * rw, cy - 5, rx0 + (i + 1) * rw, cy + 5], fill=rc, outline=(36, 38, 44))

    def draw_csb_shield(d: ImageDraw.ImageDraw, cx: int, cy: int, rx: int, ry: int) -> None:
        # Gold-bordered Vietnam Coast Guard (CSB) cobalt/navy shield with gold star & anchor bar
        pts = [
            (cx - rx, cy - ry),
            (cx + rx, cy - ry),
            (cx + rx, cy + int(ry * 0.2)),
            (cx, cy + ry),
            (cx - rx, cy + int(ry * 0.2)),
        ]
        d.polygon(pts, fill=(18, 46, 98), outline=(238, 198, 58))
        d.line(pts + [pts[0]], fill=(238, 198, 58), width=2)
        # Inner red-gold upper band & star
        d.rectangle([cx - rx + 3, cy - ry + 3, cx + rx - 3, cy - int(ry * 0.35)], fill=(196, 32, 32))
        d.polygon(_star_points(cx, cy - int(ry * 0.65), max(3.0, rx * 0.36), max(1.4, rx * 0.16)), fill=(248, 214, 62))
        # Stylized anchor cross below
        d.line([(cx, cy - int(ry * 0.15)), (cx, cy + int(ry * 0.60))], fill=(238, 198, 58), width=2)
        d.line([(cx - int(rx * 0.45), cy + int(ry * 0.10)), (cx + int(rx * 0.45), cy + int(ry * 0.10))], fill=(238, 198, 58), width=2)
        d.arc([cx - int(rx * 0.50), cy + int(ry * 0.18), cx + int(rx * 0.50), cy + int(ry * 0.68)],
              start=15, end=165, fill=(238, 198, 58), width=2)

    def draw_vietnam_flag_patch(d: ImageDraw.ImageDraw, S: int) -> None:
        # STRICTLY on Upper Outer Left Sleeve (u = 0.89, v = 0.22)!
        cx, cy = int(S * 0.89), int(S * 0.22)
        hw, hh = int(S * 0.032), int(S * 0.022)
        d.rectangle([cx - hw, cy - hh, cx + hw, cy + hh], fill=(208, 28, 28), outline=(238, 198, 58), width=2)
        d.polygon(_star_points(cx, cy, hh * 0.66, hh * 0.28), fill=(250, 218, 52))

    def draw_base_shirt_structure(
        im: Image.Image, S: int, seam_col, btn_col, collar_col, pocket_fill,
        tie_col=None, lapel_mode: str = "collar", open_v_col=None,
        buttons_start_v: float = 0.20, show_pockets: bool = True,
    ) -> Image.Image:
        cf = int(S * 0.38)
        d = ImageDraw.Draw(im)

        # Clean Collar Band (v in [0.00..0.062], strictly torso strip u in [0..0.76])
        col_y = int(S * 0.064)
        d.rectangle([0, 0, int(S * 0.765), col_y], fill=collar_col)
        d.line([(0, col_y), (int(S * 0.765), col_y)], fill=seam_col, width=2)

        # Center Placket (below lapel/tie opening so buttons NEVER collide with tie!)
        plack_top = int(S * (0.40 if lapel_mode == "tunic_lapel" else 0.13))
        d.rectangle([cf - 7, plack_top, cf + 7, int(S * 0.96)], outline=seam_col, width=2)
        btn_y0 = int(S * buttons_start_v)
        step = max(24, int(S * 0.115))
        for by in range(btn_y0, int(S * 0.90), step):
            d.ellipse([cf - 4, by - 4, cf + 4, by + 4], fill=btn_col, outline=seam_col)

        if lapel_mode == "tunic_lapel":
            # Crisp inner shirt V + tucked navy tie + sleek folded jacket lapels WITH drop shadow (zero pocket overlap!)
            v_bot = int(S * 0.37)
            v_w = int(S * 0.036)
            d.polygon([(cf - v_w, col_y), (cf + v_w, col_y), (cf, v_bot)], fill=(246, 248, 252))
            if tie_col:
                tie_pts = [
                    (cf - 6, col_y + 2), (cf + 6, col_y + 2),
                    (cf + 4, col_y + 16), (cf + 7, v_bot - 14),
                    (cf, v_bot - 2), (cf - 7, v_bot - 14),
                    (cf - 4, col_y + 16),
                ]
                im = draw_shadow_poly(im, tie_pts, (1, 2), 48, 1.2)
                d = ImageDraw.Draw(im)
                d.polygon(tie_pts, fill=tie_col)
                d.polygon([(cf - 6, col_y + 2), (cf + 6, col_y + 2), (cf + 4, col_y + 14), (cf - 4, col_y + 14)],
                          fill=_clamp_rgb(tie_col[0] + 10, tie_col[1] + 12, tie_col[2] + 16))
            # Sleek notched lapels cleanly framed between chest pockets!
            l_lapel = [(cf - v_w, col_y), (cf - v_w - 13, int(S * 0.16)), (cf - v_w - 7, int(S * 0.21)),
                       (cf - v_w - 14, int(S * 0.24)), (cf - 3, v_bot + 4), (cf - 1, v_bot)]
            r_lapel = [(cf + v_w, col_y), (cf + v_w + 13, int(S * 0.16)), (cf + v_w + 7, int(S * 0.21)),
                       (cf + v_w + 14, int(S * 0.24)), (cf + 3, v_bot + 4), (cf + 1, v_bot)]
            im = draw_shadow_poly(im, l_lapel, (-2, 3), 56, 1.8)
            im = draw_shadow_poly(im, r_lapel, (2, 3), 56, 1.8)
            d = ImageDraw.Draw(im)
            d.polygon(l_lapel, fill=collar_col, outline=seam_col)
            d.polygon(r_lapel, fill=collar_col, outline=seam_col)
        else:
            # Classic folded shirt collar points with subtle drop shadow
            if open_v_col:
                d.polygon([(cf - 18, col_y), (cf + 18, col_y), (cf, int(S * 0.16))], fill=open_v_col)
            l_col = [(cf - 34, col_y), (cf - 4, col_y), (cf - 8, int(S * 0.135)), (cf - 30, int(S * 0.115))]
            r_col = [(cf + 4, col_y), (cf + 34, col_y), (cf + 30, int(S * 0.115)), (cf + 8, int(S * 0.135))]
            im = draw_shadow_poly(im, l_col, (-1, 3), 52, 1.6)
            im = draw_shadow_poly(im, r_col, (1, 3), 52, 1.6)
            d = ImageDraw.Draw(im)
            d.polygon(l_col, fill=collar_col, outline=seam_col)
            d.polygon(r_col, fill=collar_col, outline=seam_col)

        if show_pockets:
            # Twin chest pockets locked strictly to anatomical chest height v in [0.32..0.44]!
            pw, ph = int(S * 0.082), int(S * 0.105)
            cy_p = int(S * 0.375)
            im = draw_pocket(im, int(S * 0.295), cy_p, pw, ph, seam_col, pocket_fill, btn_col)
            im = draw_pocket(im, int(S * 0.465), cy_p, pw, ph, seam_col, pocket_fill, btn_col)
        return im

    # ------------------------------------------------------------------
    # 1. uniform_ceremonial_white.png (512x512 -- Navy K08 Ceremonial White)
    # ------------------------------------------------------------------
    S = 512
    im = make_fabric(S, (238, 241, 246), 2.4, 2.8)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(182, 190, 204), btn_col=(232, 192, 62), collar_col=(244, 246, 250),
        pocket_fill=(233, 236, 243), tie_col=(20, 40, 82),
        lapel_mode="tunic_lapel", buttons_start_v=0.45, show_pockets=True,
    )
    im = draw_epaulettes(im, S, (18, 34, 68), (234, 196, 66), (244, 208, 78), stars=2)
    d = ImageDraw.Draw(im)
    draw_ribbon_bar(d, S)
    draw_nametag(d, S)
    # Gold anchor belt buckle motif at waist bottom center (u=0.38, v=0.90..0.97)
    cf = int(S * 0.38)
    d.rectangle([cf - 22, int(S * 0.905), cf + 22, int(S * 0.972)], fill=(224, 184, 58), outline=(148, 114, 28), width=2)
    d.line([(cf, int(S * 0.916)), (cf, int(S * 0.960))], fill=(122, 92, 22), width=3)
    d.line([(cf - 9, int(S * 0.930)), (cf + 9, int(S * 0.930))], fill=(122, 92, 22), width=2)
    d.arc([cf - 11, int(S * 0.934), cf + 11, int(S * 0.964)], start=15, end=165, fill=(122, 92, 22), width=2)
    im.save(TEX_DIR / "uniform_ceremonial_white.png", optimize=True)

    # ------------------------------------------------------------------
    # 2. uniform_navy_k82.png (NEW 512x512 -- Dark Navy K82 Working Uniform)
    # ------------------------------------------------------------------
    im = make_fabric(S, (36, 52, 82), 3.0, 3.2)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(22, 34, 56), btn_col=(28, 42, 66), collar_col=(32, 46, 74),
        pocket_fill=(33, 48, 76), lapel_mode="collar", open_v_col=(232, 238, 246),
        buttons_start_v=0.22, show_pockets=True,
    )
    # Tiny naval stripe peek clipped strictly inside the open K82 collar V gap (width +-4..6 px)
    d = ImageDraw.Draw(im)
    cf = int(S * 0.38)
    col_y_k = int(S * 0.064)
    v_end_k = int(S * 0.155)
    for sy in range(col_y_k + 8, v_end_k - 4, 8):
        frac_v = clampf((sy - col_y_k) / max(1.0, float(v_end_k - col_y_k)), 0.0, 1.0)
        # Widens slightly mid-collar (between l_col/r_col flaps) then tapers to V tip
        hw_v = max(1, int(min(4.0 + frac_v * 4.0, (1.0 - frac_v) * 14.0)))
        d.line([(cf - hw_v, sy), (cf + hw_v, sy)], fill=(24, 58, 118), width=3)
    im = draw_epaulettes(im, S, (24, 38, 66), (72, 96, 134), (222, 188, 68), stars=1)
    d = ImageDraw.Draw(im)
    draw_nametag(d, S, bg_col=(24, 42, 74), border_col=(214, 184, 72), text_col=(242, 244, 248))
    # Small gold anchor badge above left pocket
    lx, ly = int(S * 0.295), int(S * 0.286)
    d.ellipse([lx - 10, ly - 10, lx + 10, ly + 10], fill=(22, 38, 68), outline=(228, 192, 66), width=2)
    d.line([(lx, ly - 6), (lx, ly + 6)], fill=(236, 200, 72), width=2)
    d.line([(lx - 5, ly - 2), (lx + 5, ly - 2)], fill=(236, 200, 72), width=2)
    d.arc([lx - 6, ly - 1, lx + 6, ly + 7], start=20, end=160, fill=(236, 200, 72), width=2)
    # Left upper sleeve Vietnamese Naval roundel patch (u=0.89, v=0.22)
    sx_p, sy_p = int(S * 0.89), int(S * 0.22)
    d.ellipse([sx_p - 15, sy_p - 15, sx_p + 15, sy_p + 15], fill=(20, 44, 86), outline=(234, 196, 62), width=2)
    d.polygon(_star_points(sx_p, sy_p - 3, 7.0, 3.0), fill=(244, 208, 62))
    d.arc([sx_p - 9, sy_p + 1, sx_p + 9, sy_p + 11], start=15, end=165, fill=(234, 196, 62), width=2)
    im.save(TEX_DIR / "uniform_navy_k82.png", optimize=True)

    # ------------------------------------------------------------------
    # 3. uniform_sailor_stripe.png (512x512 -- Stripes + Square Sailor Collar with 3 White Stripes!)
    # ------------------------------------------------------------------
    im = make_fabric(S, (238, 242, 248), 2.4, 2.5)
    d = ImageDraw.Draw(im)
    # Crisp horizontal navy stripes across torso & sleeves
    for y in range(0, S, 22):
        d.rectangle([0, y, S, y + 10], fill=(24, 58, 118))

    # Square Dark Navy Sailor Collar ("Yem Co Hai Quan") with 3 crisp white stripes on FRONT & BACK!
    navy_col = (18, 42, 88)
    w_stripe = (242, 246, 252)
    cf = int(S * 0.38)
    torso_end = int(S * 0.765)

    # Top shoulder collar ring (v in [0.00..0.115] strictly on torso strip, NOT sleeves!)
    d.rectangle([0, 0, torso_end, int(S * 0.112)], fill=navy_col)

    # Front V-flap sailor lapels (centered at u = 0.38) with 3 crisp parallel white trim stripes
    fl_pts = [(cf - 62, int(S * 0.085)), (cf - 34, int(S * 0.085)), (cf, int(S * 0.28)), (cf - 22, int(S * 0.28))]
    fr_pts = [(cf + 34, int(S * 0.085)), (cf + 62, int(S * 0.085)), (cf + 22, int(S * 0.28)), (cf, int(S * 0.28))]
    im = draw_shadow_poly(im, fl_pts, (-1, 3), 60, 2.0)
    im = draw_shadow_poly(im, fr_pts, (1, 3), 60, 2.0)
    d = ImageDraw.Draw(im)
    d.polygon(fl_pts, fill=navy_col)
    d.polygon(fr_pts, fill=navy_col)
    for k in range(3):
        off = 5 + k * 5
        d.line([(cf - 62 + off, int(S * 0.095)), (cf - 22 + off * 0.7, int(S * 0.272))], fill=w_stripe, width=2)
        d.line([(cf + 62 - off, int(S * 0.095)), (cf + 22 - off * 0.7, int(S * 0.272))], fill=w_stripe, width=2)

    # Back Square Sailor Flap centered across back-center seam (u in [0.00..0.115] & [0.645..0.76])!
    bw = int(S * 0.115)
    by0 = int(S * 0.085)
    by1 = int(S * 0.345)
    im = draw_shadow_rect(im, [0, by0, bw, by1], (2, 4), 68, 2.2)
    im = draw_shadow_rect(im, [torso_end - bw, by0, torso_end, by1], (-2, 4), 68, 2.2)
    d = ImageDraw.Draw(im)
    d.rectangle([0, by0, bw, by1], fill=navy_col)
    d.rectangle([torso_end - bw, by0, torso_end, by1], fill=navy_col)
    # 3 crisp parallel white stripes bordering the outer side & bottom of the square sailor flap!
    for k in range(3):
        ins = 6 + k * 6
        # Left-half of back flap (seam at x=0, outer edge at x=bw)
        d.line([(0, by1 - ins), (bw - ins, by1 - ins), (bw - ins, by0 + 4)], fill=w_stripe, width=2)
        # Right-half of back flap (seam at x=torso_end, outer edge at x=torso_end-bw)
        d.line([(torso_end, by1 - ins), (torso_end - bw + ins, by1 - ins), (torso_end - bw + ins, by0 + 4)], fill=w_stripe, width=2)
    im.save(TEX_DIR / "uniform_sailor_stripe.png", optimize=True)

    # ------------------------------------------------------------------
    # 4. uniform_marine_camo.png (512x512 -- Sharp Angular K20 Camo + Left-Sleeve Vietnam Flag!)
    # ------------------------------------------------------------------
    rng = np.random.default_rng(2025)
    im = make_fabric(S, (74, 96, 62), 2.8, 2.2)
    d = ImageDraw.Draw(im)
    # Multi-scale sharp angular K20 camouflage polygons (ZERO oval polka dots!)
    k20_layers = [
        ((52, 74, 44), 52, 34, 62),   # Large deep jungle blotches
        ((122, 120, 82), 48, 26, 52), # Medium coastal olive-tan shards
        ((38, 52, 36), 54, 18, 38),   # Angular shadow pine fragments
        ((88, 108, 68), 44, 16, 34),  # Mid-moss angular patches
        ((142, 134, 94), 38, 11, 24), # Small crisp khaki-sand angular chips
    ]
    for col, count, r_min, r_max in k20_layers:
        for _ in range(count):
            cx_c = float(rng.integers(0, S))
            cy_c = float(rng.integers(0, S))
            n_v = int(rng.integers(5, 9))
            ang_base = float(rng.uniform(0.0, math.tau))
            pts = []
            for vi in range(n_v):
                a = ang_base + (vi / n_v) * math.tau + float(rng.uniform(-0.22, 0.22))
                rad = float(rng.uniform(r_min, r_max)) * (1.28 if vi % 2 == 0 else 0.72)
                pts.append((cx_c + math.cos(a) * rad, cy_c + math.sin(a) * rad * 0.78))
            d.polygon(pts, fill=col)
            # Wrap across horizontal/vertical edges for tile-friendly camo continuity
            for dx in (-S, 0, S):
                for dy in (-S, 0, S):
                    if dx == 0 and dy == 0:
                        continue
                    if (dx != 0 and (cx_c < r_max or cx_c > S - r_max)) or (dy != 0 and (cy_c < r_max or cy_c > S - r_max)):
                        d.polygon([(px + dx, py + dy) for px, py in pts], fill=col)

    im = draw_base_shirt_structure(
        im, S,
        seam_col=(32, 42, 28), btn_col=(44, 54, 38), collar_col=(60, 78, 48),
        pocket_fill=(68, 88, 56), lapel_mode="collar", buttons_start_v=0.22, show_pockets=True,
    )
    im = draw_epaulettes(im, S, (54, 72, 44), (34, 46, 30), (138, 132, 88), btn_col=(42, 52, 36), stars=0)
    d = ImageDraw.Draw(im)
    # Subdued tactical nametag above right chest pocket
    draw_nametag(d, S, bg_col=(44, 58, 38), border_col=(28, 38, 24), text_col=(188, 184, 146))
    # Vietnam flag patch STRICTLY on Upper Outer Left Sleeve (u=0.89, v=0.22 -- NEVER on back!)
    draw_vietnam_flag_patch(d, S)
    im.save(TEX_DIR / "uniform_marine_camo.png", optimize=True)

    # ------------------------------------------------------------------
    # 5. uniform_air_force.png (NEW 512x512 -- Steel-Blue Air Defense/Air Force Uniform!)
    # ------------------------------------------------------------------
    im = make_fabric(S, (74, 104, 136), 2.8, 3.0)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(46, 68, 94), btn_col=(228, 192, 66), collar_col=(68, 98, 130),
        pocket_fill=(68, 98, 130), lapel_mode="collar", open_v_col=(236, 242, 248),
        buttons_start_v=0.22, show_pockets=True,
    )
    # Sky-blue piped shoulder epaulettes strictly on TOP OF SHOULDERS (v in [0.066..0.126])
    im = draw_epaulettes(
        im, S,
        board_col=(46, 72, 104), border_col=(128, 194, 244), stripe_col=(236, 200, 68),
        piping_col=(136, 202, 248), stars=2,
    )
    d = ImageDraw.Draw(im)
    # Red-gold Air Force collar insignia tabs right on collar points
    cf = int(S * 0.38)
    for sign in (-1, 1):
        tx = cf + sign * 20
        ty = int(S * 0.088)
        d.rectangle([tx - 8, ty - 5, tx + 8, ty + 5], fill=(196, 30, 32), outline=(238, 198, 60), width=2)
        d.ellipse([tx - 2, ty - 2, tx + 2, ty + 2], fill=(246, 212, 64))
    # Gold Flight Wings insignia above left chest pocket (u=0.295, v=0.278)
    wx, wy = int(S * 0.295), int(S * 0.280)
    d.polygon([(wx - 22, wy - 4), (wx - 5, wy - 1), (wx - 7, wy + 5), (wx - 18, wy + 2)], fill=(240, 202, 66), outline=(146, 114, 28))
    d.polygon([(wx + 22, wy - 4), (wx + 5, wy - 1), (wx + 7, wy + 5), (wx + 18, wy + 2)], fill=(240, 202, 66), outline=(146, 114, 28))
    d.polygon(_star_points(wx, wy, 6.5, 2.8), fill=(250, 218, 72))
    # Red-gold nametag above right chest pocket
    draw_nametag(d, S)
    # Air Defense - Air Force sleeve roundel on Upper Outer Left Sleeve (u=0.89, v=0.22)
    sx_a, sy_a = int(S * 0.89), int(S * 0.22)
    d.ellipse([sx_a - 15, sy_a - 15, sx_a + 15, sy_a + 15], fill=(42, 76, 118), outline=(136, 202, 248), width=2)
    d.ellipse([sx_a - 10, sy_a - 10, sx_a + 10, sy_a + 10], fill=(198, 32, 32))
    d.polygon(_star_points(sx_a, sy_a, 7.5, 3.2), fill=(250, 218, 62))
    im.save(TEX_DIR / "uniform_air_force.png", optimize=True)

    # ------------------------------------------------------------------
    # 6. uniform_coast_guard.png (NEW 512x512 -- CSB 8002 Cobalt-Blue Uniform!)
    # ------------------------------------------------------------------
    im = make_fabric(S, (44, 90, 154), 2.8, 3.0)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(26, 56, 104), btn_col=(232, 194, 62), collar_col=(38, 82, 144),
        pocket_fill=(40, 84, 146), lapel_mode="collar", open_v_col=(238, 242, 248),
        buttons_start_v=0.22, show_pockets=True,
    )
    # Dark navy epaulettes with gold border & rank stripes strictly on TOP OF SHOULDERS
    im = draw_epaulettes(im, S, (18, 36, 74), (236, 198, 62), (244, 208, 76), stars=2)
    d = ImageDraw.Draw(im)
    # Gold-bordered CSB shield on left chest (u=0.295, v=0.278)
    draw_csb_shield(d, int(S * 0.295), int(S * 0.278), 11, 13)
    # Nametag above right chest pocket
    draw_nametag(d, S, bg_col=(18, 36, 74), border_col=(236, 198, 62), text_col=(248, 244, 224))
    # Larger gold-bordered CSB shield strictly on Upper Outer Left Sleeve (u=0.89, v=0.22)!
    draw_csb_shield(d, int(S * 0.89), int(S * 0.22), 15, 18)
    im.save(TEX_DIR / "uniform_coast_guard.png", optimize=True)

    # ------------------------------------------------------------------
    # 7. uniform_medical_blouse.png (512x512 -- Deep V-Neck Teal Scrub + Red Cross, NO Painted Stethoscope!)
    # ------------------------------------------------------------------
    im = make_fabric(S, (242, 246, 250), 2.4, 2.6)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(188, 200, 212), btn_col=(228, 234, 242), collar_col=(246, 249, 252),
        pocket_fill=(235, 240, 246), tie_col=None,
        lapel_mode="tunic_lapel", buttons_start_v=0.45, show_pockets=True,
    )
    # Replace inner shirt V with crisp medical teal scrub underneath the sleek deep V-neck coat lapels!
    d = ImageDraw.Draw(im)
    cf = int(S * 0.38)
    col_y = int(S * 0.064)
    v_bot = int(S * 0.37)
    v_w = int(S * 0.036)
    d.polygon([(cf - v_w, col_y), (cf + v_w, col_y), (cf, v_bot)], fill=(44, 140, 148))
    d.line([(cf - v_w + 4, col_y), (cf, int(S * 0.22)), (cf + v_w - 4, col_y)], fill=(28, 102, 110), width=3)
    l_lapel = [(cf - v_w, col_y), (cf - v_w - 13, int(S * 0.16)), (cf - v_w - 7, int(S * 0.21)),
               (cf - v_w - 14, int(S * 0.24)), (cf - 3, v_bot + 4), (cf - 1, v_bot)]
    r_lapel = [(cf + v_w, col_y), (cf + v_w + 13, int(S * 0.16)), (cf + v_w + 7, int(S * 0.21)),
               (cf + v_w + 14, int(S * 0.24)), (cf + 3, v_bot + 4), (cf + 1, v_bot)]
    im = draw_shadow_poly(im, l_lapel, (-2, 3), 48, 1.6)
    im = draw_shadow_poly(im, r_lapel, (2, 3), 48, 1.6)
    d = ImageDraw.Draw(im)
    d.polygon(l_lapel, fill=(246, 249, 252), outline=(188, 200, 212))
    d.polygon(r_lapel, fill=(246, 249, 252), outline=(188, 200, 212))
    # Crisp Red Cross on left chest pocket (u=0.295, v=0.390)
    rx_c, ry_c = int(S * 0.295), int(S * 0.390)
    d.rectangle([rx_c - 4, ry_c - 12, rx_c + 4, ry_c + 12], fill=(214, 32, 34))
    d.rectangle([rx_c - 12, ry_c - 4, rx_c + 12, ry_c + 4], fill=(214, 32, 34))
    # Hospital ID nametag badge above right chest pocket
    draw_nametag(d, S, bg_col=(42, 134, 146), border_col=(188, 204, 216), text_col=(246, 250, 252))
    im.save(TEX_DIR / "uniform_medical_blouse.png", optimize=True)

    # ------------------------------------------------------------------
    # 8. uniform_school_student.png (512x512 -- White Shirt + Red Pioneer Scarf + Left-Sleeve School Crest!)
    # ------------------------------------------------------------------
    im = make_fabric(S, (244, 246, 250), 2.4, 2.6)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(194, 200, 212), btn_col=(226, 230, 238), collar_col=(246, 248, 252),
        pocket_fill=(238, 241, 248), lapel_mode="collar", buttons_start_v=0.45, show_pockets=True,
    )
    cf = int(S * 0.38)
    torso_end = int(S * 0.765)
    scarf_hi = (224, 30, 32)
    scarf_mid = (204, 22, 26)
    scarf_dk = (154, 14, 18)

    # Crimson scarf wrap under collar (strictly torso strip u in [0..0.765], v in [0.058..0.112])
    d = ImageDraw.Draw(im)
    d.rectangle([0, int(S * 0.062), torso_end, int(S * 0.114)], fill=scarf_mid)
    d.line([(0, int(S * 0.088)), (torso_end, int(S * 0.088))], fill=scarf_dk, width=2)

    # Front scarf draped collar-V, knot & fluttering tails locked to chest height (v in [0.11..0.44])!
    front_v = [(cf - 38, int(S * 0.095)), (cf + 38, int(S * 0.095)), (cf + 12, int(S * 0.22)), (cf - 12, int(S * 0.22))]
    tail_l = [(cf - 10, int(S * 0.21)), (cf - 1, int(S * 0.21)), (cf - 18, int(S * 0.43)), (cf - 31, int(S * 0.40))]
    tail_r = [(cf + 1, int(S * 0.21)), (cf + 11, int(S * 0.21)), (cf + 30, int(S * 0.41)), (cf + 17, int(S * 0.44))]
    im = draw_shadow_poly(im, front_v, (0, 3), 62, 2.0)
    im = draw_shadow_poly(im, tail_l, (-1, 3), 64, 2.0)
    im = draw_shadow_poly(im, tail_r, (2, 3), 64, 2.0)
    d = ImageDraw.Draw(im)
    d.polygon(front_v, fill=scarf_hi, outline=scarf_dk)
    d.polygon(tail_l, fill=scarf_hi, outline=scarf_dk)
    d.polygon(tail_r, fill=scarf_mid, outline=scarf_dk)
    # Soft fold highlight & crease lines on scarf tails
    d.line([(cf - 7, int(S * 0.23)), (cf - 23, int(S * 0.40))], fill=(242, 68, 66), width=2)
    d.line([(cf + 6, int(S * 0.23)), (cf + 22, int(S * 0.41))], fill=scarf_dk, width=2)
    # Soft trapezoidal knot center with diagonal fold crease
    knot_pts = [(cf - 11, int(S * 0.185)), (cf + 11, int(S * 0.185)), (cf + 8, int(S * 0.236)), (cf - 8, int(S * 0.236))]
    d.polygon(knot_pts, fill=(192, 18, 22), outline=scarf_dk)
    d.line([(cf - 9, int(S * 0.205)), (cf + 7, int(S * 0.222))], fill=scarf_dk, width=2)

    # Back triangle of the Red Pioneer Scarf seamlessly meeting across back-center seam (u=0.00 / u=0.76)
    bt_w = int(S * 0.105)
    bt_l = [(0, int(S * 0.095)), (bt_w, int(S * 0.095)), (0, int(S * 0.34))]
    bt_r = [(torso_end - bt_w, int(S * 0.095)), (torso_end, int(S * 0.095)), (torso_end, int(S * 0.34))]
    im = draw_shadow_poly(im, bt_l, (1, 4), 56, 2.2)
    im = draw_shadow_poly(im, bt_r, (-1, 4), 56, 2.2)
    d = ImageDraw.Draw(im)
    d.polygon(bt_l, fill=scarf_hi)
    d.polygon(bt_r, fill=scarf_hi)
    # Soft diagonal hem edge stitch on back triangle (NO vertical seam line at x=0 or torso_end!)
    d.line([(bt_w, int(S * 0.095)), (0, int(S * 0.34))], fill=scarf_dk, width=2)
    d.line([(torso_end - bt_w, int(S * 0.095)), (torso_end, int(S * 0.34))], fill=scarf_dk, width=2)

    # Truong Sa Primary-Secondary School Emblem strictly on Upper Outer Left Sleeve (u=0.89, v=0.22)!
    sx_s, sy_s = int(S * 0.89), int(S * 0.22)
    d.ellipse([sx_s - 15, sy_s - 15, sx_s + 15, sy_s + 15], fill=(32, 92, 174), outline=(238, 198, 56), width=2)
    # Open book + tiny red star school crest
    d.polygon([(sx_s - 9, sy_s + 6), (sx_s, sy_s + 3), (sx_s + 9, sy_s + 6), (sx_s + 9, sy_s - 1), (sx_s, sy_s - 3), (sx_s - 9, sy_s - 1)],
              fill=(244, 248, 252))
    d.polygon(_star_points(sx_s, sy_s - 7, 5.0, 2.2), fill=(246, 210, 56))
    im.save(TEX_DIR / "uniform_school_student.png", optimize=True)

    # ------------------------------------------------------------------
    # 9. uniform_ao_dai.png (512x512 -- Mandarin Collar, Graceful Lotus Motif, Soft Waist Darts!)
    # ------------------------------------------------------------------
    im = make_fabric(S, (236, 236, 238), 2.0, 2.4)
    # Silky analytic NumPy waist dart shading (zero halo rings!)
    yy_a, xx_a = np.mgrid[0:S, 0:S].astype(np.float32) / float(S)
    ao_arr = np.array(im, dtype=np.float32)
    for u_d in (0.30, 0.46, 0.075, 0.685):
        g_dart = np.exp(-(((xx_a - u_d) / 0.014) ** 2 + ((yy_a - 0.66) / 0.125) ** 2))
        ao_arr -= g_dart[:, :, None] * 14.0
    im = Image.fromarray(np.clip(ao_arr, 0, 255).astype(np.uint8), mode="RGB")
    d = ImageDraw.Draw(im)
    cf = int(S * 0.38)

    # Standing Mandarin Collar ("Co Tru") with fine pearl piping & subtle shadow
    col_y = int(S * 0.066)
    d.rectangle([0, 0, int(S * 0.765), col_y], fill=(246, 246, 248))
    d.line([(0, col_y), (int(S * 0.765), col_y)], fill=(192, 192, 200), width=3)
    d.line([(0, col_y + 3), (int(S * 0.765), col_y + 3)], fill=(214, 214, 220), width=2)
    # Traditional curved diagonal raglan closure & delicate pearl frog buttons
    d.line([(cf, col_y), (cf + 48, int(S * 0.24)), (cf + 52, int(S * 0.94))], fill=(196, 196, 204), width=2)
    for bi in range(4):
        bx = cf + 10 + bi * 12
        by = col_y + 12 + bi * 19
        d.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=(252, 248, 236), outline=(182, 176, 166))

    # Delicate Vietnamese Lotus Blossom & Stem Motif on left chest / waist (true fanned petals!)
    lx, ly = float(S * 0.305), float(S * 0.43)
    d.arc([lx - 26, ly + 6, lx + 16, ly + 108], start=265, end=75, fill=(208, 218, 210), width=3)
    # Stylized curving lotus leaf
    leaf_pts = [(lx + 4, ly + 52), (lx + 18, ly + 42), (lx + 30, ly + 48), (lx + 24, ly + 60), (lx + 8, ly + 58)]
    d.polygon(leaf_pts, fill=(216, 226, 218), outline=(192, 204, 196))

    def draw_petal(cx_p: float, cy_p: float, ang_deg: float, length: float, width: float, fill_c, out_c) -> None:
        ar = math.radians(ang_deg)
        dx_p, dy_p = math.sin(ar), -math.cos(ar)
        px_p, py_p = math.cos(ar), math.sin(ar)
        pts_p = [
            (cx_p, cy_p),
            (cx_p + dx_p * length * 0.38 - px_p * width, cy_p + dy_p * length * 0.38 - py_p * width),
            (cx_p + dx_p * length * 0.78 - px_p * width * 0.65, cy_p + dy_p * length * 0.78 - py_p * width * 0.65),
            (cx_p + dx_p * length, cy_p + dy_p * length),
            (cx_p + dx_p * length * 0.78 + px_p * width * 0.65, cy_p + dy_p * length * 0.78 + py_p * width * 0.65),
            (cx_p + dx_p * length * 0.38 + px_p * width, cy_p + dy_p * length * 0.38 + py_p * width),
        ]
        d.polygon(pts_p, fill=fill_c, outline=out_c)

    for ang_d, plen, pwid in [(-58, 24, 7.5), (58, 24, 7.5), (-30, 29, 8.5), (30, 29, 8.5), (0, 32, 9.0)]:
        draw_petal(lx, ly + 10, ang_d, plen, pwid, (250, 250, 253), (208, 208, 218))
    d.ellipse([lx - 5, ly + 4, lx + 5, ly + 11], fill=(246, 236, 198), outline=(216, 204, 162))
    im.save(TEX_DIR / "uniform_ao_dai.png", optimize=True)

    # ------------------------------------------------------------------
    # 10. uniform_casual_polo.png (NEW 256x256 -- Clean Collared Polo / Casual Shirt!)
    # ------------------------------------------------------------------
    SP = 256
    im = make_fabric(SP, (232, 234, 236), 2.5, 2.8)
    cf_p = int(SP * 0.38)
    col_yp = int(SP * 0.068)
    d = ImageDraw.Draw(im)
    # Ribbed polo collar band
    d.rectangle([0, 0, int(SP * 0.765), col_yp], fill=(240, 242, 245))
    d.line([(0, col_yp), (int(SP * 0.765), col_yp)], fill=(182, 186, 194), width=2)
    # Short 3-button polo placket (v in [0.07..0.33])
    d.rectangle([cf_p - 5, col_yp, cf_p + 5, int(SP * 0.33)], fill=(238, 240, 243), outline=(186, 190, 198), width=1)
    for by_f in (0.14, 0.215, 0.29):
        by = int(SP * by_f)
        d.ellipse([cf_p - 2, by - 2, cf_p + 2, by + 2], fill=(216, 218, 224), outline=(168, 172, 180))
    # Folded knit polo collar tips with subtle drop shadow
    l_pc = [(cf_p - 20, col_yp), (cf_p - 2, col_yp), (cf_p - 5, int(SP * 0.14)), (cf_p - 18, int(SP * 0.12))]
    r_pc = [(cf_p + 2, col_yp), (cf_p + 20, col_yp), (cf_p + 18, int(SP * 0.12)), (cf_p + 5, int(SP * 0.14))]
    im = draw_shadow_poly(im, l_pc, (-1, 2), 46, 1.2)
    im = draw_shadow_poly(im, r_pc, (1, 2), 46, 1.2)
    d = ImageDraw.Draw(im)
    d.polygon(l_pc, fill=(242, 244, 247), outline=(182, 186, 194))
    d.polygon(r_pc, fill=(242, 244, 247), outline=(182, 186, 194))
    # Subtle left chest pocket (u=0.295, v=0.33..0.43)
    px_c, py_c = int(SP * 0.295), int(SP * 0.38)
    d.rectangle([px_c - 10, py_c - 11, px_c + 10, py_c + 11], fill=(226, 228, 232), outline=(184, 188, 196), width=1)
    d.line([(px_c - 10, py_c - 7), (px_c + 10, py_c - 7)], fill=(184, 188, 196), width=1)
    # Ribbed short-sleeve cuff lines on sleeve strips
    d.rectangle([int(SP * 0.785), int(SP * 0.42), SP, int(SP * 0.46)], fill=(218, 220, 226))
    d.rectangle([int(SP * 0.785), int(SP * 0.90), SP, int(SP * 0.94)], fill=(218, 220, 226))
    im.save(TEX_DIR / "uniform_casual_polo.png", optimize=True)

    # ------------------------------------------------------------------
    # 11. uniform_khaki.png (512x512 -- Tactical Olive-Khaki Uniform)
    # ------------------------------------------------------------------
    im = make_fabric(S, (170, 152, 110), 3.0, 3.0)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(114, 98, 68), btn_col=(92, 80, 54), collar_col=(158, 140, 100),
        pocket_fill=(162, 144, 102), lapel_mode="collar", buttons_start_v=0.22, show_pockets=True,
    )
    im = draw_epaulettes(im, S, (124, 108, 72), (228, 190, 58), (236, 200, 68), stars=2)
    d = ImageDraw.Draw(im)
    cf = int(S * 0.38)
    for sign in (-1, 1):
        tx = cf + sign * 20
        ty = int(S * 0.088)
        d.rectangle([tx - 8, ty - 5, tx + 8, ty + 5], fill=(198, 32, 32), outline=(235, 196, 56), width=2)
    draw_ribbon_bar(d, S)
    draw_nametag(d, S)
    im.save(TEX_DIR / "uniform_khaki.png", optimize=True)

    # ------------------------------------------------------------------
    # 12. uniform_civilian_shirt.png (512x512 -- Neutral Crisp Button-Up Shirt)
    # ------------------------------------------------------------------
    im = make_fabric(S, (230, 232, 234), 2.8, 3.0)
    im = draw_base_shirt_structure(
        im, S,
        seam_col=(180, 184, 192), btn_col=(210, 212, 218), collar_col=(238, 240, 244),
        pocket_fill=(224, 226, 230), lapel_mode="collar", buttons_start_v=0.20, show_pockets=True,
    )
    im.save(TEX_DIR / "uniform_civilian_shirt.png", optimize=True)

    # ------------------------------------------------------------------
    # 13. uniform_monk_robe.png (512x512 -- Buddhist Monk Robe "Ao Trang Nau Vang")
    # ------------------------------------------------------------------
    im = make_fabric(S, (138, 96, 56), 3.4, 4.2)
    d = ImageDraw.Draw(im)
    cf = int(S * 0.38)
    # Inner cream collar peek at front throat
    d.polygon([(cf - 22, int(S * 0.062)), (cf + 22, int(S * 0.062)), (cf, int(S * 0.19))], fill=(214, 192, 152))
    # Crossed diagonal Buddhist monastic lapel with soft shadow
    lapel_r = [(cf + 34, int(S * 0.062)), (cf + 46, int(S * 0.062)), (cf - 4, int(S * 0.28)), (cf - 14, int(S * 0.25))]
    lapel_l = [(cf - 46, int(S * 0.062)), (cf - 32, int(S * 0.062)), (cf + 34, int(S * 0.44)), (cf + 22, int(S * 0.47))]
    im = draw_shadow_poly(im, lapel_r, (0, 3), 58, 2.0)
    im = draw_shadow_poly(im, lapel_l, (1, 3), 68, 2.0)
    d = ImageDraw.Draw(im)
    d.polygon(lapel_r, fill=(96, 64, 34))
    d.polygon(lapel_l, fill=(92, 60, 32))
    d.line([(cf + 28, int(S * 0.45)), (cf + 28, int(S * 0.96))], fill=(94, 62, 34), width=5)
    im.save(TEX_DIR / "uniform_monk_robe.png", optimize=True)

    # ------------------------------------------------------------------
    # 14. trousers_fabric.png (256x256 -- 100% Seamless Woven Gabardine Trousers for uv1_scale=3!)
    # ------------------------------------------------------------------
    ST = 256
    yy, xx = np.mgrid[0:ST, 0:ST].astype(np.float32)
    tw = np.sin((xx + yy) * (2.0 * math.pi / 4.0)) * 2.4
    cr = np.sin(xx * (2.0 * math.pi / 4.0)) * np.cos(yy * (2.0 * math.pi / 4.0)) * 1.6
    # Strictly periodic soft woven modulation (zero visible seam lines when tiled 3x3!)
    soft = (
        np.sin(xx * (2.0 * math.pi / 64.0)) * 1.8
        + np.cos(yy * (2.0 * math.pi / 64.0)) * 1.4
        + np.sin((xx - yy) * (2.0 * math.pi / 128.0)) * 1.2
    )
    arr = np.empty((ST, ST, 3), dtype=np.float32)
    for c, base_c in enumerate((222, 224, 228)):
        arr[:, :, c] = base_c + tw + cr + soft
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").save(
        TEX_DIR / "trousers_fabric.png", optimize=True
    )

    print(f"[TexGen] Generated 13 uniform sheets + trousers_fabric + cloth normal/roughness in {TEX_DIR}")


def main() -> None:
    # 1. Generate all 4 smooth-skinned glTF 2.0 character rigs!
    for variant in ("male_adult", "female_adult", "child", "monk_elder"):
        spec = get_variant_spec(variant)
        write_glb(MODELS_DIR / spec["filename"], variant)

    # 2. Generate 12 semi-realistic 256x256 Vietnamese face textures!
    faces = [
        ("face_male_fair.png",     (228, 184, 152), "male",         101),
        ("face_male_medium.png",   (212, 162, 126), "male",         102),
        ("face_male_tanned.png",   (192, 138, 102), "male",         103),
        ("face_male_deep.png",     (168, 114,  82), "male",         104),
        ("face_female_fair.png",   (234, 192, 162), "female",       105),
        ("face_female_medium.png", (216, 168, 134), "female",       106),
        ("face_teen_male.png",     (218, 170, 136), "teen_male",    107),
        ("face_teen_female.png",   (230, 186, 154), "teen_female",  108),
        ("face_child.png",         (226, 178, 144), "child",        109),
        ("face_monk.png",          (204, 154, 118), "monk",         110),
        ("face_elder_male.png",    (196, 146, 112), "elder_male",   111),
        ("face_elder_female.png",  (214, 168, 136), "elder_female", 112),
    ]
    for fname, rgb, style, seed in faces:
        generate_face_texture(fname, rgb, style, seed)
    print(f"[TexGen] Generated {len(faces)} semi-realistic Vietnamese face textures (256x256) in {TEX_DIR}")

    # 3. Generate cloth weave normal/roughness + 13 uniform sheets + trousers_fabric!
    generate_cloth_pbr_maps()
    generate_uniform_textures()


if __name__ == "__main__":
    main()
