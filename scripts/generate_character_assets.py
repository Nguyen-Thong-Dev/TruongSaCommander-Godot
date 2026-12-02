"""
V2.0 Phase 5 Character Asset Generator for Truong Sa: Chi Huy Truong (Godot 4.7.2 Metal/Vulkan)

Generates:
1. 4 Smooth-Skinned glTF 2.0 binary (.glb) character rigs in assets/models/:
   - HumanoidRig.glb    (male_adult   — ~1.76m, broad balanced shoulders, neat short hair)
   - HumanoidFemale.glb (female_adult — ~1.65m, slimmer silhouette, sculpted long ponytail + blouse hem)
   - HumanoidChild.glb  (child        — ~1.24m, primary-school child proportions, twin hair/cap + 3D backpack)
   - HumanoidMonk.glb   (monk_elder   — ~1.71m, clean bald sculpted head + flowing Buddhist monk robe & sash)
   All 4 rigs share the EXACT 17-bone skeleton hierarchy & rest orientation:
   Hips, Spine, Chest, Neck, Head, UpperArmL, ForearmL, HandL, UpperArmR, ForearmR, HandR,
   ThighL, ShinL, FootL, ThighR, ShinR, FootR
   with smooth multi-bone linear blend skinning (JOINTS_0 / WEIGHTS_0) across every joint
   (shoulders, elbows, wrists, spine, neck, hips, knees, ankles), sculpted 3D face features
   (nose, brow, cheeks, jaw, ears), and soles resting strictly at Y = 0.000 facing -Z!

2. Crisp 512x512 Character Face & Uniform PBR Textures in assets/textures/characters/:
   - 8 expressive Vietnamese faces across 4 skin tones + gender/age variants
   - 9 uniform/clothing albedo sheets + shared cloth weave normal & roughness maps
"""

import json
import math
import os
import struct
from pathlib import Path
from typing import Dict, List, Tuple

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

# Material slot contract (0..7 100% compatible with old HumanoidRig + 8=Face + 9=Extra)
MAT_NAMES = [
    "Mat_Skin",      # 0: Neck, hands, ears, bare limbs
    "Mat_Shirt",     # 1: Torso & upper sleeves (UV-mapped for uniform textures!)
    "Mat_Forearm",   # 2: Forearms (can be sleeve fabric or bare skin!)
    "Mat_Trousers",  # 3: Pelvis & upper legs / robe skirt
    "Mat_Shin",      # 4: Lower legs (trouser leg or bare calf for shorts)
    "Mat_Shoes",     # 5: Sculpted boots / shoes / sandals
    "Mat_Hair",      # 6: Sculpted hair cap + ponytail/bun
    "Mat_Accent",    # 7: Belt, buckle, backpack straps, collar accent
    "Mat_Face",      # 8: Dedicated sculpted head mesh with high-res Face UV!
    "Mat_Extra",     # 9: Child backpack body / Monk saffron shoulder sash
]

MAT_BASE_COLORS = [
    [0.84, 0.65, 0.50, 1.0],  # 0 Skin
    [0.92, 0.93, 0.95, 1.0],  # 1 Shirt
    [0.90, 0.91, 0.93, 1.0],  # 2 Forearm
    [0.16, 0.24, 0.36, 1.0],  # 3 Trousers
    [0.16, 0.24, 0.36, 1.0],  # 4 Shin
    [0.12, 0.12, 0.13, 1.0],  # 5 Shoes
    [0.10, 0.09, 0.08, 1.0],  # 6 Hair
    [0.24, 0.16, 0.10, 1.0],  # 7 Accent
    [0.84, 0.65, 0.50, 1.0],  # 8 Face
    [0.22, 0.44, 0.72, 1.0],  # 9 Extra
]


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
    m = np.array([
        [1.0 - 2.0 * (yy + zz), 2.0 * (xy - wz),       2.0 * (xz + wy),       t[0]],
        [2.0 * (xy + wz),       1.0 - 2.0 * (xx + zz), 2.0 * (yz - wx),       t[1]],
        [2.0 * (xz - wy),       2.0 * (yz + wx),       1.0 - 2.0 * (xx + yy), t[2]],
        [0.0,                   0.0,                   0.0,                   1.0],
    ], dtype=np.float64)
    return m


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if abs(edge1 - edge0) < 1e-6:
        return 1.0 if x >= edge1 else 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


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


# ==============================================================================
# MESH BUILDER WITH SMOOTH NORMALS & MULTI-BONE WEIGHTING
# ==============================================================================
class SubMesh:
    def __init__(self, mat_idx: int):
        self.mat_idx = mat_idx
        self.positions: List[Tuple[float, float, float]] = []
        self.uvs: List[Tuple[float, float]] = []
        self.joints: List[Tuple[int, int, int, int]] = []
        self.weights: List[Tuple[float, float, float, float]] = []
        self.indices: List[int] = []

    def add_vertex(self, pos, uv, jw_pairs) -> int:
        j4, w4 = norm_weights(jw_pairs)
        idx = len(self.positions)
        self.positions.append((float(pos[0]), float(pos[1]), float(pos[2])))
        self.uvs.append((float(uv[0]), float(uv[1])))
        self.joints.append(j4)
        self.weights.append(w4)
        return idx

    def add_tri(self, a: int, b: int, c: int) -> None:
        self.indices.extend([a, b, c])

    def add_quad(self, a: int, b: int, c: int, d: int) -> None:
        self.indices.extend([a, b, c, a, c, d])

    def add_loft(self, rings: List[List[Tuple[Tuple[float, float, float], Tuple[float, float], List[Tuple[int, float]]]]],
                 closed_u: bool = True, cap_start: bool = False, cap_end: bool = False) -> None:
        """
        Loft a sequence of rings where each ring has N samples: (pos, uv, jw_pairs).
        Winding order assumes rings progress upward (+Y) or along limb and theta runs CCW from +X toward -Z
        so outward normals point outward! We automatically verify & orient winding outward from ring centroid.
        """
        if len(rings) < 2:
            return
        n_ring = len(rings[0])
        ring_indices: List[List[int]] = []
        for r in rings:
            idxs = []
            for pos, uv, jw in r:
                idxs.append(self.add_vertex(pos, uv, jw))
            ring_indices.append(idxs)

        # Verify outward normal orientation on middle ring segment
        mid_r = len(rings) // 2
        r0 = rings[max(0, mid_r - 1)]
        r1 = rings[min(len(rings) - 1, mid_r)]
        c0 = np.mean([p for p, _, _ in r0], axis=0)
        p00 = np.array(r0[0][0])
        p01 = np.array(r0[1 % n_ring][0])
        p10 = np.array(r1[0][0])
        # Normal of tri (p00, p01, p10)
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

        if cap_start and closed_u:
            first = rings[0]
            c_pos = tuple(np.mean([p for p, _, _ in first], axis=0))
            c_uv = tuple(np.mean([u for _, u, _ in first], axis=0))
            c_idx = self.add_vertex(c_pos, c_uv, first[0][2])
            a_ring = ring_indices[0]
            for s in range(n_ring):
                s_next = (s + 1) % n_ring
                if not flip:
                    self.add_tri(c_idx, a_ring[s_next], a_ring[s])
                else:
                    self.add_tri(c_idx, a_ring[s], a_ring[s_next])

        if cap_end and closed_u:
            last = rings[-1]
            c_pos = tuple(np.mean([p for p, _, _ in last], axis=0))
            c_uv = tuple(np.mean([u for _, u, _ in last], axis=0))
            c_idx = self.add_vertex(c_pos, c_uv, last[0][2])
            b_ring = ring_indices[-1]
            for s in range(n_ring):
                s_next = (s + 1) % n_ring
                if not flip:
                    self.add_tri(c_idx, b_ring[s], b_ring[s_next])
                else:
                    self.add_tri(c_idx, b_ring[s_next], b_ring[s])

    def add_box(self, center: Tuple[float, float, float], size: Tuple[float, float, float],
                jw_pairs: List[Tuple[int, float]], uv_rect=(0.05, 0.05, 0.95, 0.95),
                rot_x: float = 0.0, rot_z: float = 0.0) -> None:
        cx, cy, cz = center
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        u0, v0, u1, v1 = uv_rect
        ca, sa = math.cos(rot_x), math.sin(rot_x)
        cb, sb = math.cos(rot_z), math.sin(rot_z)

        def xform(x, y, z):
            # rot Z then rot X
            x1 = x * cb - y * sb
            y1 = x * sb + y * cb
            y2 = y1 * ca - z * sa
            z2 = y1 * sa + z * ca
            return (cx + x1, cy + y2, cz + z2)

        faces = [
            # +Z, -Z, +X, -X, +Y, -Y
            [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)],
            [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)],
            [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)],
            [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)],
            [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)],
            [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)],
        ]
        uvs_f = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        for f in faces:
            vs = [self.add_vertex(xform(*p), uvs_f[i], jw_pairs) for i, p in enumerate(f)]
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
        lens = np.linalg.norm(nrm, axis=1, keepdims=True)
        lens = np.where(lens < 1e-8, 1.0, lens)
        return (nrm / lens).astype(np.float32)


# ==============================================================================
# BODY VARIANT SPECS (Exact Bone Layout + Sculpted Proportions)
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
            "arm_r":    0.050, "wrist_r": 0.034,
            "thigh_r":  0.078, "knee_r":  0.056, "ankle_r": 0.042,
            "shoe_len": 0.24,  "shoe_w":  0.095,
            "hair_style": "short_neat",
            "has_ponytail": False,
            "has_tunic_hem": False,
            "has_backpack": False,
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
            "arm_r":    0.040, "wrist_r": 0.028,
            "thigh_r":  0.072, "knee_r":  0.049, "ankle_r": 0.036,
            "shoe_len": 0.215, "shoe_w":  0.084,
            "hair_style": "female_ponytail",
            "has_ponytail": True,
            "has_tunic_hem": True,
            "has_backpack": False,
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
            "arm_r":    0.035, "wrist_r": 0.025,
            "thigh_r":  0.056, "knee_r":  0.042, "ankle_r": 0.032,
            "shoe_len": 0.175, "shoe_w":  0.074,
            "hair_style": "child_bob",
            "has_ponytail": False,
            "has_tunic_hem": False,
            "has_backpack": False,  # V2.1: Mounted dynamically via ChestAttach so eating/sleeping hides backpack cleanly!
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
            "arm_r":    0.050, "wrist_r": 0.034,
            "thigh_r":  0.074, "knee_r":  0.054, "ankle_r": 0.040,
            "shoe_len": 0.23,  "shoe_w":  0.092,
            "hair_style": "bald",
            "has_ponytail": False,
            "has_tunic_hem": False,
            "has_backpack": False,
            "has_monk_robe": True,
        }
    raise ValueError(f"Unknown variant: {variant}")


def build_skeleton_transforms(spec: dict):
    """Return local (translation, quaternion) and world matrices + inverse bind matrices for all 17 bones."""
    rot_down = quat_from_axis_angle((1.0, 0.0, 0.0), math.pi)
    rot_foot = quat_from_axis_angle((1.0, 0.0, 0.0), 1.225) # ~70.2 deg forward like original HumanoidRig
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
# SCULPTED HUMANOID GEOMETRY BUILDER
# ==============================================================================
def build_character_meshes(variant: str, spec: dict, wp: Dict[str, Tuple[float, float, float]]) -> List[SubMesh]:
    subs = [SubMesh(i) for i in range(len(MAT_NAMES))]
    s_skin     = subs[0]
    s_shirt    = subs[1]
    s_forearm  = subs[2]
    s_trousers = subs[3]
    s_shin     = subs[4]
    s_shoes    = subs[5]
    s_hair     = subs[6]
    s_accent   = subs[7]
    s_face     = subs[8]
    s_extra    = subs[9]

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

    # Helper: smooth torso bone weights for height y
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

    # ------------------------------------------------------------------
    # 1. SCULPTED HEAD (Mat_Face = 8) — Smooth Pixar-Style Contours (ZERO pole pinch or chin shadow!)
    # ------------------------------------------------------------------
    h_cy = y_head + spec["head_ry"] * 0.86
    hrx, hry, hrz = spec["head_rx"], spec["head_ry"], spec["head_rz"]
    n_lon = 24
    n_lat = 18
    head_rings = []
    for li in range(n_lat + 1):
        # Avoid degenerate pole collapse at +/-PI/2 so normals at chin & crown stay silky smooth!
        v_frac = li / n_lat
        phi = -math.pi * 0.455 + v_frac * (math.pi * 0.925)
        cp = math.cos(phi)
        sp = math.sin(phi)
        ring = []
        for si in range(n_lon):
            theta = (si / n_lon) * math.tau
            st = math.sin(theta)
            ct = math.cos(theta) # +1 front (-Z), -1 back (+Z)

            # Warm organic oval human face contour (gentle jaw taper, smooth full front face!)
            jaw_taper = 1.0 - smoothstep(-0.18, -0.90, sp) * 0.18
            top_full = 1.0 + math.sin(smoothstep(0.15, 0.85, sp) * math.pi) * 0.04
            x = st * cp * hrx * jaw_taper * top_full
            y = h_cy + sp * hry
            # Keep front face gently rounded & slightly vertical so eyes, nose & smile catch warm sunlit key light!
            z = -ct * cp * hrz * (0.98 if sp < -0.15 else 1.01)

            if ct > 0.0:
                ang_front = math.atan2(st, ct)
                # Gentle refined 3D nose bridge & soft tip (0.085*hrz -> clean shading without harsh dark dimple!)
                nose_w = math.exp(-(ang_front / 0.17) ** 2)
                nose_profile = math.exp(-((sp + 0.06) / 0.14) ** 2)
                z -= nose_w * nose_profile * hrz * 0.085
                # Subtle friendly cheek fullness
                cheek = math.exp(-((sp + 0.12) / 0.22) ** 2) * (
                    math.exp(-((ang_front - 0.46) / 0.28) ** 2) + math.exp(-((ang_front + 0.46) / 0.28) ** 2)
                )
                z -= cheek * hrz * 0.032

            # Clean front-centered Face UV (aligned vertically on the well-lit front face!):
            ang_signed = math.atan2(st, ct)
            if abs(ang_signed) <= math.pi * 0.56:
                u = 0.5 + (ang_signed / (math.pi * 0.56)) * 0.42
            else:
                u = 0.96 if ang_signed > 0.0 else 0.04
            # Map sp in [-0.95..+0.95] cleanly so eyes (v=0.45) land at sp=+0.11, nose (v=0.53) at sp=-0.07, smile (v=0.61) at sp=-0.25!
            v = 0.50 - sp * 0.44

            w_head = smoothstep(y_head - 0.02, y_head + 0.04, y)
            jw = [(BONE_IDX["Head"], max(0.82, w_head)), (BONE_IDX["Neck"], max(0.0, 1.0 - max(0.82, w_head)))]
            ring.append(((x, y, z), (u, v), jw))
        head_rings.append(ring)
    s_face.add_loft(head_rings, closed_u=True, cap_start=True, cap_end=True)

    # Twin 3D Sculpted Ears (Mat_Skin = 0, attached to Head bone!)
    for side in (-1.0, 1.0):
        ear_rings = []
        ear_jw = [(BONE_IDX["Head"], 1.0)]
        for ei, (ex_off, ry_e, rz_e) in enumerate([
            (0.00, 0.024, 0.015),
            (0.012, 0.027, 0.017),
            (0.020, 0.022, 0.014),
            (0.022, 0.010, 0.007),
        ]):
            ring = []
            for k in range(10):
                ang = (k / 10.0) * math.tau
                ex = side * (hrx * 0.96 + ex_off)
                ey = h_cy - hry * 0.02 + math.sin(ang) * ry_e
                ez = 0.006 + math.cos(ang) * rz_e
                ring.append(((ex, ey, ez), (0.05, 0.05), ear_jw))
            ear_rings.append(ring)
        s_skin.add_loft(ear_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 2. SCULPTED NECK (Mat_Skin = 0) bridging Chest -> Neck -> Head
    # ------------------------------------------------------------------
    neck_rings = []
    nr = spec["neck_r"]
    for i in range(6):
        t = i / 5.0
        ny = (y_neck - 0.045) + t * ((y_head + 0.045) - (y_neck - 0.045))
        r_scale = 1.18 if i == 0 else (0.96 if i in (2, 3) else 1.02)
        jw = torso_weights(ny)
        ring = []
        for si in range(14):
            th = (si / 14.0) * math.tau
            nx = math.sin(th) * nr * r_scale
            nz = -math.cos(th) * nr * r_scale * 0.96
            ring.append(((nx, ny, nz), (0.05, 0.05), jw))
        neck_rings.append(ring)
    s_skin.add_loft(neck_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 3. SCULPTED HAIR (Mat_Hair = 6) — Variant Specific!
    #    (male short neat / female full hair + ponytail / child bob / monk BALD!)
    # ------------------------------------------------------------------
    hair_jw = [(BONE_IDX["Head"], 1.0)]
    if spec["hair_style"] != "bald":
        is_fem = (spec["hair_style"] == "female_ponytail")
        is_child = (spec["hair_style"] == "child_bob")
        h_lat = 12
        h_lon = 22
        hair_rings = []
        for li in range(h_lat + 1):
            frac = li / h_lat # 0 = bottom hair edge, 1 = top crown
            ring = []
            for si in range(h_lon):
                theta = (si / h_lon) * math.tau
                st = math.sin(theta)
                ct = math.cos(theta) # +1 front (-Z), -1 back (+Z)
                # Hairline dips lower in back & sides, stays cleanly above forehead in front!
                if is_fem:
                    min_phi = 0.44 if ct > 0.35 else (-0.28 if ct < -0.2 else 0.05)
                    # Smooth transition across temples
                    min_phi = 0.42 * max(0.0, ct) ** 1.4 - 0.34 * max(0.0, -ct) + 0.04 * (1.0 - abs(ct))
                    if ct > 0.15:
                        # Soft parted bangs swooping gently to the side
                        min_phi -= 0.14 * math.exp(-((st - 0.35) / 0.45) ** 2)
                elif is_child:
                    min_phi = 0.36 * max(0.0, ct) ** 1.2 - 0.30 * max(0.0, -ct) + 0.04
                else:
                    # Neat military/civilian short hair
                    min_phi = 0.46 * max(0.0, ct) ** 1.3 - 0.18 * max(0.0, -ct) + 0.14 * (1.0 - abs(ct))

                phi = min_phi + frac * (math.pi * 0.5 - min_phi)
                cp = math.cos(phi)
                sp = math.sin(phi)
                puff = 1.095 if is_fem else (1.085 if is_child else 1.068)
                # Extra natural top volume
                top_vol = 1.0 + 0.04 * max(0.0, sp)
                x = st * cp * hrx * puff
                y = h_cy + sp * hry * puff * top_vol
                z = -ct * cp * hrz * (puff + (0.04 if ct < -0.3 else 0.0))
                ring.append(((x, y, z), (si / h_lon, 1.0 - frac), hair_jw))
            hair_rings.append(ring)
        s_hair.add_loft(hair_rings, closed_u=True, cap_start=True, cap_end=False)

        # Female Sculpted Ponytail cascading smoothly behind head & upper back!
        if spec["has_ponytail"]:
            # Hair tie band (Mat_Accent = 7) at back of head
            tie_z = hrz * 1.08
            tie_y = h_cy + hry * 0.04
            tie_rings = []
            for ti in range(5):
                tt = ti / 4.0
                ring = []
                for k in range(12):
                    a = (k / 12.0) * math.tau
                    r_t = 0.029 if ti in (1, 2, 3) else 0.023
                    ring.append(((math.cos(a) * r_t, tie_y + math.sin(a) * r_t, tie_z + tt * 0.026), (0.5, 0.5), hair_jw))
                tie_rings.append(ring)
            s_accent.add_loft(tie_rings, closed_u=True, cap_start=True, cap_end=True)

            # Long curved tapered ponytail loft (blends smoothly Head -> Chest near tips!)
            pt_rings = []
            pt_steps = 11
            for pi in range(pt_steps):
                t = pi / (pt_steps - 1)
                py = tie_y - (t ** 1.15) * 0.31
                pz = tie_z + 0.02 + math.sin(t * math.pi * 0.72) * 0.095 + t * 0.035
                rx_p = (0.026 + math.sin(t * math.pi * 0.85) * 0.026) * (1.0 - 0.65 * (t ** 2))
                rz_p = rx_p * 0.82
                w_chest = smoothstep(0.45, 1.0, t) * 0.35
                p_jw = [(BONE_IDX["Head"], 1.0 - w_chest), (BONE_IDX["Chest"], w_chest)]
                ring = []
                for k in range(12):
                    a = (k / 12.0) * math.tau
                    ring.append(((math.cos(a) * rx_p, py, pz + math.sin(a) * rz_p), (k / 12.0, t), p_jw))
                pt_rings.append(ring)
            s_hair.add_loft(pt_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 4. CONTINUOUS SCULPTED TORSO (Mat_Shirt = 1) WITH ZERO HIP Z-FIGHTING!
    # ------------------------------------------------------------------
    y_waist = y_hips + (y_spine - y_hips) * 0.72
    y_collar = y_neck - 0.005
    # Stop shirt cleanly AT belt line (y_hips + 0.015) for tucked uniforms; flare clearly OUTSIDE hips for female tunic!
    y_shirt_bot = (y_hips - 0.16) if spec["has_tunic_hem"] else (y_hips + 0.015)
    if spec["has_monk_robe"]:
        y_shirt_bot = y_hips - 0.025

    hem_rx = spec["hip_rx"] * (1.16 if spec["has_tunic_hem"] else 1.00)
    hem_rz = spec["hip_rz"] * (1.16 if spec["has_tunic_hem"] else 1.00)
    torso_profile = [
        (y_shirt_bot,         hem_rx, hem_rz, 0.00),
        (y_hips + 0.035,      spec["hip_rx"] * (1.10 if spec["has_tunic_hem"] else 0.99), spec["hip_rz"] * (1.10 if spec["has_tunic_hem"] else 0.99), 0.00),
        (y_waist,             spec["waist_rx"],       spec["waist_rz"],      0.004),
        (y_chest - 0.04,      (spec["waist_rx"] + spec["chest_rx"]) * 0.50, (spec["waist_rz"] + spec["chest_rz"]) * 0.52, -0.004),
        (y_chest + 0.04,      spec["chest_rx"],       spec["chest_rz"] * (1.06 if variant == "female_adult" else 1.00), -0.010 if variant == "female_adult" else -0.004),
        (y_shld - 0.015,      spec["shoulder_x"] * 1.01, spec["chest_rz"] * 0.96, 0.00),
        (y_shld + 0.030,      spec["shoulder_x"] * 0.88, spec["chest_rz"] * 0.76, 0.006),
        (y_collar - 0.010,    spec["neck_r"] * 1.54,  spec["neck_r"] * 1.38, 0.005),
        (y_collar + 0.018,    spec["neck_r"] * 1.24,  spec["neck_r"] * 1.20, 0.002),
    ]
    n_tseg = 22
    torso_rings = []
    for yi, (ty, rx, rz, zoff) in enumerate(torso_profile):
        v_uv = 1.0 - (ty - y_shirt_bot) / max(0.01, (y_collar + 0.020) - y_shirt_bot)
        # Keep v in [0.04, 0.96] for crisp collar-to-hem texture alignment
        v_uv = 0.04 + max(0.0, min(1.0, v_uv)) * 0.92
        ring = []
        for si in range(n_tseg):
            # theta = 0 at FRONT (-Z), +PI/2 at RIGHT (+X), PI at BACK (+Z), -PI/2 at LEFT (-X)
            th = (si / n_tseg) * math.tau
            st = math.sin(th)
            ct = math.cos(th)
            # Squared-off rounded shoulders & chest (superellipse exponent 0.82 gives natural athletic chest!)
            sx = math.copysign(abs(st) ** 0.88, st)
            cz = math.copysign(abs(ct) ** 0.88, ct)
            px = sx * rx
            pz = -cz * rz + zoff
            # Subtle shoulder-cap drop on outer X near top of torso
            py = ty
            if yi == 6:
                py -= (abs(st) ** 2) * 0.015

            # Map front (-Z) cleanly to u in [0.05..0.50] and back (+Z) to u in [0.50..0.95]!
            # Specifically: front-left (-X,-Z) -> u=0.05, front-center (0,-Z) -> u=0.28, front-right (+X,-Z) -> u=0.50
            ang = math.atan2(st, ct) # -PI..+PI, 0 at front center
            if abs(ang) <= math.pi * 0.5:
                # Front half -> u in [0.05, 0.55] centered at u = 0.30!
                u_uv = 0.30 + (ang / (math.pi * 0.5)) * 0.25
            else:
                # Back half -> u in [0.58, 0.96] centered at u = 0.77!
                back_ang = (ang - math.pi) if ang > 0 else (ang + math.pi)
                u_uv = 0.77 - (back_ang / (math.pi * 0.5)) * 0.19

            jw = torso_weights(py)
            # If tunic hem extends below Hips, blend subtly with ThighL/R so walking moves the hem gracefully!
            if py < y_hips - 0.01:
                leg_blend = smoothstep(y_hips, y_hips - 0.16, py) * 0.45
                side_l = smoothstep(0.02, -0.06, px)
                side_r = smoothstep(-0.02, 0.06, px)
                jw = [
                    (BONE_IDX["Hips"], 1.0 - leg_blend),
                    (BONE_IDX["ThighL"], leg_blend * side_l),
                    (BONE_IDX["ThighR"], leg_blend * side_r),
                ]
            ring.append(((px, py, pz), (u_uv, v_uv), jw))
        torso_rings.append(ring)
    s_shirt.add_loft(torso_rings, closed_u=True, cap_start=(not spec["has_monk_robe"]), cap_end=False)

    # Sculpted Waist Belt + Brass Buckle (Mat_Accent = 7, skip on monk robe!)
    if not spec["has_monk_robe"] and not spec["has_tunic_hem"]:
        belt_y0 = y_hips + 0.015
        belt_y1 = belt_y0 + 0.044
        belt_rx = (spec["hip_rx"] + spec["waist_rx"]) * 0.515
        belt_rz = (spec["hip_rz"] + spec["waist_rz"]) * 0.525
        belt_jw = torso_weights((belt_y0 + belt_y1) * 0.5)
        belt_rings = []
        for by in (belt_y0, belt_y1):
            ring = []
            for si in range(20):
                th = (si / 20.0) * math.tau
                st, ct = math.sin(th), math.cos(th)
                sx = math.copysign(abs(st) ** 0.88, st)
                cz = math.copysign(abs(ct) ** 0.88, ct)
                ring.append(((sx * belt_rx, by, -cz * belt_rz), (0.5, 0.5), belt_jw))
            belt_rings.append(ring)
        s_accent.add_loft(belt_rings, closed_u=True, cap_start=True, cap_end=True)
        # Belt buckle front plate
        s_accent.add_box((0.0, (belt_y0 + belt_y1) * 0.5, -belt_rz - 0.005), (0.056, 0.048, 0.014), belt_jw)

    # ------------------------------------------------------------------
    # 5. PELVIS / HIPS & TROUSERS OR FLOWING MONK ROBE
    # ------------------------------------------------------------------
    if spec["has_monk_robe"]:
        # Flowing Buddhist Monk Robe (Mat_Trousers = 3) descending from waist to ankles Y = 0.14!
        robe_levels = [
            (0.14,               spec["hip_rx"] * 1.44, spec["hip_rz"] * 1.40),
            (y_knee - 0.14,      spec["hip_rx"] * 1.32, spec["hip_rz"] * 1.28),
            (y_knee,             spec["hip_rx"] * 1.22, spec["hip_rz"] * 1.20),
            (y_knee + 0.18,      spec["hip_rx"] * 1.12, spec["hip_rz"] * 1.12),
            (y_hips - 0.10,      spec["hip_rx"] * 1.05, spec["hip_rz"] * 1.06),
            (y_hips + 0.04,      spec["hip_rx"] * 1.02, spec["hip_rz"] * 1.03),
        ]
        robe_rings = []
        for ry, rrx, rrz in robe_levels:
            v_uv = 1.0 - (ry - 0.14) / max(0.01, (y_hips + 0.04) - 0.14)
            ring = []
            for si in range(24):
                th = (si / 24.0) * math.tau
                st, ct = math.sin(th), math.cos(th)
                # Subtle organic vertical fabric drape pleat waves!
                pleat = 1.0 + 0.035 * math.sin(th * 6.0) * smoothstep(y_hips, 0.14, ry)
                px = st * rrx * pleat
                pz = -ct * rrz * pleat
                # Smooth multi-bone robe skinning across Hips, ThighL/R, ShinL/R!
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
                ring.append(((px, ry, pz), (si / 24.0, v_uv), jw))
            robe_rings.append(ring)
        s_trousers.add_loft(robe_rings, closed_u=True, cap_start=True, cap_end=False)

        # Draped Saffron Kasaya Sash ("Cà Sa", Mat_Extra = 9) diagonally across Left Shoulder -> Right Waist!
        sash_rings = []
        for si_s in range(13):
            t = si_s / 12.0 # 0 = front right waist -> 0.5 = over left shoulder -> 1.0 = back right waist
            ang_loop = t * math.tau
            # Wrap smoothly around chest/shoulder diagonally
            ring = []
            for wi in range(7):
                wf = (wi / 6.0) - 0.5 # ribbon width -0.5..+0.5
                # Parametric diagonal band over left shoulder (-X, high) to right hip (+X, low)
                # Param u_s from 0 (back right waist) -> 0.5 (left shoulder top) -> 1.0 (front right waist)
                u_s = t
                if u_s <= 0.5:
                    f = u_s / 0.5
                    cy_s = (y_hips + 0.03) + f * ((y_shld + 0.048) - (y_hips + 0.03))
                    cx_s = spec["hip_rx"] * 0.98 * (1.0 - f) + (-spec["shoulder_x"] * 0.68) * f
                    cz_s = spec["chest_rz"] * 1.12 * math.sin(f * math.pi) + spec["hip_rz"] * 0.85 * (1.0 - f)
                else:
                    f = (u_s - 0.5) / 0.5
                    cy_s = (y_shld + 0.048) * (1.0 - f) + (y_hips + 0.03) * f
                    cx_s = (-spec["shoulder_x"] * 0.68) * (1.0 - f) + spec["hip_rx"] * 0.98 * f
                    cz_s = -(spec["chest_rz"] * 1.18 + 0.016) * math.sin(f * math.pi) - (spec["hip_rz"] * 1.05 + 0.012) * (1.0 - math.sin(f * math.pi))
                px = cx_s + wf * 0.072
                py = cy_s - wf * 0.038
                pz = cz_s * 1.02
                jw = torso_weights(py)
                ring.append(((px, py, pz), (0.5 + wf * 0.6, t), jw))
            sash_rings.append(ring)
        s_extra.add_loft(sash_rings, closed_u=False, cap_start=False, cap_end=False)
    else:
        # Clean Non-Overlapping Pelvis / Trouser Top (Mat_Trousers = 3) tucked cleanly below waist & tunic hem!
        pelv_scale = 0.94 if spec["has_tunic_hem"] else 0.99
        pelv_rings = []
        for py, rx, rz in [
            (y_hips - 0.095, spec["hip_rx"] * 0.84 * pelv_scale, spec["hip_rz"] * 0.84 * pelv_scale),
            (y_hips - 0.042, spec["hip_rx"] * 0.98 * pelv_scale, spec["hip_rz"] * 0.97 * pelv_scale),
            (y_hips + 0.022, spec["hip_rx"] * 0.98 * pelv_scale, spec["hip_rz"] * 0.97 * pelv_scale),
        ]:
            ring = []
            for si in range(18):
                th = (si / 18.0) * math.tau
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
                ring.append(((px, py, pz), (si / 18.0, 0.14), jw))
            pelv_rings.append(ring)
        s_trousers.add_loft(pelv_rings, closed_u=True, cap_start=True, cap_end=False)

    # ------------------------------------------------------------------
    # 6. CONTINUOUS SMOOTH-SKINNED ARMS (Shoulder -> Elbow -> Wrist -> Hand)
    # ------------------------------------------------------------------
    arm_r = spec["arm_r"]
    wr_r = spec["wrist_r"]
    for side, s_tag in ((-1.0, "L"), (1.0, "R")):
        b_ua = BONE_IDX["UpperArm" + s_tag]
        b_fa = BONE_IDX["Forearm" + s_tag]
        b_hd = BONE_IDX["Hand" + s_tag]
        b_ch = BONE_IDX["Chest"]
        sx = side * spec["shoulder_x"]
        # Slight natural A-pose outward angle (~5 deg) so arms hang cleanly beside hips without clipping!
        arm_dx_elbow = side * 0.025
        arm_dx_wrist = side * 0.042

        def arm_pt(y_val: float) -> float:
            t_all = max(0.0, min(1.0, (y_shld - y_val) / max(0.01, y_shld - y_wrist)))
            return sx + side * (0.042 * t_all)

        # (a) Upper Arm Sleeve (Mat_Shirt = 1): Smoothly tucked inside shoulder socket -> Mid-Elbow!
        ua_levels = [
            (y_shld + 0.018, arm_r * 0.78, [(b_ch, 0.68), (b_ua, 0.32)]),
            (y_shld - 0.005, arm_r * 1.06, [(b_ch, 0.40), (b_ua, 0.60)]),
            (y_shld - 0.050, arm_r * 1.02, [(b_ch, 0.14), (b_ua, 0.86)]),
            (y_shld - 0.125, arm_r * 0.95, [(b_ua, 1.0)]),
            (y_elbow + 0.055, arm_r * 0.88, [(b_ua, 0.90), (b_fa, 0.10)]),
            (y_elbow + 0.012, arm_r * 0.84, [(b_ua, 0.64), (b_fa, 0.36)]),
        ]
        if spec["has_monk_robe"]:
            ua_levels = [(y, r * 1.22, jw) for y, r, jw in ua_levels]

        ua_rings = []
        for ui, (ay, rad, jw) in enumerate(ua_levels):
            ax_c = arm_pt(ay) - side * (0.044 if ui == 0 else (0.016 if ui == 1 else 0.0))
            v_u = 0.54 + (ui / (len(ua_levels) - 1)) * 0.38
            ring = []
            for k in range(14):
                th = (k / 14.0) * math.tau
                # Put sleeve UVs safely in lower back/side plain cloth region (u in [0.64..0.94], v in [0.54..0.92])
                u_u = 0.64 + (k / 14.0) * 0.30
                ring.append(((ax_c + math.sin(th) * rad, ay, -math.cos(th) * rad * 0.96), (u_u, v_u), jw))
            ua_rings.append(ring)
        s_shirt.add_loft(ua_rings, closed_u=True, cap_start=True, cap_end=False)

        # (b) Forearm (Mat_Forearm = 2): Seamless overlap at Elbow -> Wrist!
        fa_levels = [
            (y_elbow + 0.012, arm_r * (1.06 if spec["has_monk_robe"] else 0.86), [(b_ua, 0.64), (b_fa, 0.36)]),
            (y_elbow - 0.028, arm_r * (1.12 if spec["has_monk_robe"] else 0.84), [(b_ua, 0.28), (b_fa, 0.72)]),
            (y_elbow - 0.095, arm_r * (1.10 if spec["has_monk_robe"] else 0.78), [(b_fa, 1.0)]),
            (y_wrist + 0.045, wr_r * (1.42 if spec["has_monk_robe"] else 1.12),  [(b_fa, 0.88), (b_hd, 0.12)]),
            (y_wrist + 0.005, wr_r * (1.05 if spec["has_monk_robe"] else 0.98),  [(b_fa, 0.45), (b_hd, 0.55)]),
        ]
        fa_rings = []
        for fi, (ay, rad, jw) in enumerate(fa_levels):
            ax_c = arm_pt(ay)
            ring = []
            for k in range(14):
                th = (k / 14.0) * math.tau
                ring.append(((ax_c + math.sin(th) * rad, ay, -math.cos(th) * rad * 0.94), (0.72 + (k / 14.0) * 0.20, 0.45 + fi * 0.10), jw))
            fa_rings.append(ring)
        s_forearm.add_loft(fa_rings, closed_u=True, cap_start=False, cap_end=True)

        # (c) Sculpted Human Hand (Mat_Skin = 0): Wrist -> Palm -> Tapered Fingers + Angled Thumb!
        hx_c = arm_pt(y_wrist)
        hlen = spec["hand_len"]
        palm_rings = []
        for hi, (dy, rx_h, rz_h, z_off, jw) in enumerate([
            (0.008,         wr_r * 0.88, wr_r * 0.74, 0.0,   [(b_fa, 0.45), (b_hd, 0.55)]),
            (-hlen * 0.25,  wr_r * 0.78, wr_r * 1.24, -0.004, [(b_hd, 1.0)]),
            (-hlen * 0.58,  wr_r * 0.68, wr_r * 1.18, -0.006, [(b_hd, 1.0)]),
            (-hlen * 0.86,  wr_r * 0.52, wr_r * 0.96, -0.004, [(b_hd, 1.0)]),
            (-hlen * 1.00,  wr_r * 0.34, wr_r * 0.66, 0.0,   [(b_hd, 1.0)]),
        ]):
            ring = []
            for k in range(10):
                th = (k / 10.0) * math.tau
                ring.append(((hx_c + math.sin(th) * rx_h, y_wrist + dy, z_off - math.cos(th) * rz_h), (0.05, 0.05), jw))
            palm_rings.append(ring)
        s_skin.add_loft(palm_rings, closed_u=True, cap_start=True, cap_end=True)

        # Sculpted Thumb pointing slightly forward (-Z) and inward
        thumb_jw = [(b_hd, 1.0)]
        s_skin.add_box(
            (hx_c - side * wr_r * 0.42, y_wrist - hlen * 0.36, -wr_r * 1.15),
            (wr_r * 0.52, hlen * 0.42, wr_r * 0.60),
            thumb_jw,
            rot_x=-0.38,
            rot_z=side * 0.28,
        )

    # ------------------------------------------------------------------
    # 7. CONTINUOUS SMOOTH-SKINNED LEGS & SCULPTED SHOES (Sole strictly Y = 0.000!)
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

        # (a) Thigh (Mat_Trousers = 3) — skip outer thighs on Monk since robe covers down to Y=0.14
        if not spec["has_monk_robe"]:
            th_levels = [
                (y_thigh + 0.025, tr * 1.04, [(b_hp, 0.48), (b_th, 0.52)]),
                (y_thigh - 0.065, tr * 1.02, [(b_hp, 0.16), (b_th, 0.84)]),
                (y_thigh - 0.190, tr * 0.90, [(b_th, 1.0)]),
                (y_knee + 0.065,  kr * 1.10, [(b_th, 0.86), (b_sh, 0.14)]),
                (y_knee + 0.008,  kr * 1.02, [(b_th, 0.54), (b_sh, 0.46)]),
            ]
            th_rings = []
            for ti, (ly, rad, jw) in enumerate(th_levels):
                ring = []
                for k in range(14):
                    th = (k / 14.0) * math.tau
                    ring.append(((lx + math.sin(th) * rad, ly, -math.cos(th) * rad * 1.02), (k / 14.0, 0.15 + ti * 0.10), jw))
                th_rings.append(ring)
            s_trousers.add_loft(th_rings, closed_u=True, cap_start=True, cap_end=False)

        # (b) Shin / Calf (Mat_Shin = 4): Seamless knee -> ankle!
        sh_top = y_knee + 0.008 if not spec["has_monk_robe"] else (y_ankle + 0.16)
        sh_levels = [
            (sh_top,          kr * 1.02 if not spec["has_monk_robe"] else ar * 1.15, [(b_th, 0.54), (b_sh, 0.46)] if not spec["has_monk_robe"] else [(b_sh, 1.0)]),
            (y_knee - 0.060 if not spec["has_monk_robe"] else y_ankle + 0.10, kr * 1.06 if not spec["has_monk_robe"] else ar * 1.08, [(b_th, 0.16), (b_sh, 0.84)] if not spec["has_monk_robe"] else [(b_sh, 1.0)]),
            (y_ankle + 0.14,  ar * 1.18, [(b_sh, 1.0)]),
            (y_ankle + 0.045, ar * 1.00, [(b_sh, 0.82), (b_ft, 0.18)]),
            (y_ankle - 0.008, ar * 0.96, [(b_sh, 0.35), (b_ft, 0.65)]),
        ]
        sh_rings = []
        for si_l, (ly, rad, jw) in enumerate(sh_levels):
            ring = []
            for k in range(14):
                th = (k / 14.0) * math.tau
                ring.append(((lx + math.sin(th) * rad, ly, -math.cos(th) * rad * 1.03), (k / 14.0, 0.55 + si_l * 0.10), jw))
            sh_rings.append(ring)
        s_shin.add_loft(sh_rings, closed_u=True, cap_start=spec["has_monk_robe"], cap_end=False)

        # (c) Sculpted Shoe / Boot (Mat_Shoes = 5): Rounded toe, collar cuff, FLAT SOLE strictly at Y = 0.000!
        slen = spec["shoe_len"]
        sw = spec["shoe_w"]
        sh_h = max(0.065, y_ankle)
        ft_jw = [(b_ft, 1.0)]
        shoe_rings = []
        # Loft along Z from heel (+0.055) forward to rounded toe (-slen + 0.055)!
        z_heel = 0.055
        z_toe = z_heel - slen
        shoe_slices = [
            (z_heel,                  sw * 0.40, 0.014, sh_h * 0.92, [(b_sh, 0.25), (b_ft, 0.75)]),
            (z_heel - slen * 0.14,    sw * 0.48, 0.000, sh_h * 0.98, [(b_sh, 0.20), (b_ft, 0.80)]),
            (z_heel - slen * 0.42,    sw * 0.49, 0.000, sh_h * 0.82, ft_jw),
            (z_heel - slen * 0.72,    sw * 0.51, 0.000, sh_h * 0.56, ft_jw),
            (z_heel - slen * 0.92,    sw * 0.42, 0.002, sh_h * 0.38, ft_jw),
            (z_toe,                   sw * 0.24, 0.008, sh_h * 0.26, ft_jw),
        ]
        for sz, rx_s, y_bot, y_top, jw in shoe_slices:
            ymid = (y_bot + y_top) * 0.5
            ry_s = max(0.006, (y_top - y_bot) * 0.5)
            ring = []
            for k in range(12):
                a = (k / 12.0) * math.tau
                px = lx + math.cos(a) * rx_s
                # Flatten sole bottom cleanly!
                sa = math.sin(a)
                py = y_bot if sa < -0.35 else (ymid + sa * ry_s)
                ring.append(((px, py, sz), (0.5, 0.5), jw))
            shoe_rings.append(ring)
        s_shoes.add_loft(shoe_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 8. CHILD PRIMARY-SCHOOL BACKPACK ("Ba Lô Cặp Sách Tiểu Học", Mat_Extra = 9 + Mat_Accent = 7)
    # ------------------------------------------------------------------
    if spec["has_backpack"]:
        bp_jw = [(BONE_IDX["Chest"], 0.82), (BONE_IDX["Spine"], 0.18)]
        bp_z = spec["chest_rz"] + 0.068
        bp_y = (y_spine + y_chest) * 0.52 + 0.03
        # Main school backpack body (rounded-feeling layered pack!)
        s_extra.add_box((0.0, bp_y, bp_z), (0.21, 0.25, 0.105), bp_jw)
        # Top curved dome flap + front zippered pocket
        s_extra.add_box((0.0, bp_y + 0.125, bp_z - 0.006), (0.185, 0.038, 0.092), bp_jw)
        s_accent.add_box((0.0, bp_y - 0.045, bp_z + 0.056), (0.165, 0.12, 0.028), bp_jw)
        # Top carry handle loop
        s_accent.add_box((0.0, bp_y + 0.155, bp_z - 0.015), (0.068, 0.026, 0.020), bp_jw)
        # Dual padded shoulder straps wrapping cleanly over shoulders onto front chest!
        for sx_s in (-0.088, 0.088):
            s_accent.add_box((sx_s, y_shld + 0.022, 0.008), (0.032, 0.020, spec["chest_rz"] * 2.10), bp_jw)
            s_accent.add_box((sx_s, bp_y + 0.015, -spec["chest_rz"] - 0.008), (0.030, 0.21, 0.018), bp_jw)

    return subs


# ==============================================================================
# BINARY GLTF 2.0 (.glb) WRITER
# ==============================================================================
def write_glb(out_path: Path, variant: str) -> None:
    spec = get_variant_spec(variant)
    local_trs, wp, inv_bind = build_skeleton_transforms(spec)
    subs = build_character_meshes(variant, spec, wp)

    bin_chunks = bytearray()
    buffer_views = []
    accessors = []

    def append_bytes(raw: bytes, target: int = None) -> int:
        # 4-byte align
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
        # glTF expects column-major order (transpose of row-major numpy matrix!)
        ibm_arr[i] = m.T.astype(np.float32).reshape(16)
    ibm_bv = append_bytes(ibm_arr.tobytes())
    ibm_acc = len(accessors)
    accessors.append({
        "bufferView": ibm_bv,
        "componentType": 5126, # FLOAT
        "count": len(BONE_NAMES),
        "type": "MAT4",
    })

    # 2. Primitives for every non-empty SubMesh
    #    Keep exact surface index alignment: if Mat_Hair is empty (Monk bald), put a tiny degenerate hidden triangle
    #    at origin? NO — even cleaner: emit primitives in order of MAT_NAMES so surface index in Godot matches MAT_IDX 1:1!
    primitives = []
    for sm in subs:
        if len(sm.indices) == 0:
            # Tiny zero-area placeholder at Hips so surface slot index ALWAYS matches 0..9 cleanly!
            sm.add_vertex((0.0, spec["hips_y"], 0.0), (0.0, 0.0), [(0, 1.0)])
            sm.add_vertex((0.0, spec["hips_y"], 0.0), (0.0, 0.0), [(0, 1.0)])
            sm.add_vertex((0.0, spec["hips_y"], 0.0), (0.0, 0.0), [(0, 1.0)])
            sm.add_tri(0, 1, 2)

        pos = np.array(sm.positions, dtype=np.float32)
        nrm = sm.compute_smooth_normals()
        uv  = np.array(sm.uvs, dtype=np.float32)
        jnt = np.array(sm.joints, dtype=np.uint8)
        wgt = np.array(sm.weights, dtype=np.float32)
        idx = np.array(sm.indices, dtype=np.uint16)

        bv_pos = append_bytes(pos.tobytes(), 34962)
        bv_nrm = append_bytes(nrm.tobytes(), 34962)
        bv_uv  = append_bytes(uv.tobytes(),  34962)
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
                "JOINTS_0": acc_jnt,
                "WEIGHTS_0": acc_wgt,
            },
            "indices": acc_idx,
            "material": sm.mat_idx,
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

    materials = []
    for name, col in zip(MAT_NAMES, MAT_BASE_COLORS):
        materials.append({
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": col,
                "metallicFactor": 0.0,
                "roughnessFactor": 0.72,
            },
        })

    while len(bin_chunks) % 4 != 0:
        bin_chunks.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "TruongSaCommander_Phase5_RigGen"},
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

    total_tris = sum(len(s.indices) // 3 for s in subs)
    print(f"[RigGen] Wrote {out_path.name:20s} ({total_len/1024:.1f} KB, {total_tris} tris, 17 bones smooth-skinned)")


# ==============================================================================
# CRISP 512x512 VIETNAMESE CHARACTER FACE & UNIFORM TEXTURE GENERATOR
# ==============================================================================
def _add_subtle_grain(img: Image.Image, amp: float = 4.0, seed: int = 42) -> Image.Image:
    rng = np.random.default_rng(seed)
    arr = np.array(img, dtype=np.float32)
    noise = rng.normal(0.0, amp, size=(arr.shape[0], arr.shape[1], 1))
    arr = np.clip(arr + noise, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, mode=img.mode)


def generate_face_texture(
    filename: str,
    skin_rgb: Tuple[int, int, int],
    style: str = "male", # "male" | "female" | "child" | "monk"
    seed: int = 10,
) -> None:
    """
    Matches exact head UV mapping from build_character_meshes:
      u = 0.50 -> front center (-Z)
      u = 0.37 / 0.63 -> left / right eye centers (ang_signed ~ +/-0.35 rad -> +/-0.13 in u!)
      v = 0.46 -> eye vertical line (sp ~ +0.08 -> v = 0.5 - 0.08*0.44 = 0.465!)
      v = 0.55 -> nose tip (sp ~ -0.11 -> v = 0.5 + 0.11*0.44 = 0.548!)
      v = 0.66 -> warm smiling mouth (sp ~ -0.36 -> v = 0.5 + 0.36*0.44 = 0.658!)
    """
    S = 512
    # Work at 2x supersampling (1024x1024) for razor-sharp anti-aliased eyes, lashes & smile!
    W = S * 2
    sr, sg, sb = skin_rgb
    img = Image.new("RGB", (W, W), (sr, sg, sb))
    draw = ImageDraw.Draw(img, "RGBA")

    # 1. Soft organic skin shading (warm cheek blush, subtle forehead/nose highlight, gentle jaw/eye-socket AO)
    shade = Image.new("RGBA", (W, W), (sr, sg, sb, 0))
    sd = ImageDraw.Draw(shade, "RGBA")

    # Forehead & nose bridge subtle sunlit warmth
    sd.ellipse([int(W * 0.34), int(W * 0.24), int(W * 0.66), int(W * 0.41)], fill=(min(255, sr + 16), min(255, sg + 13), min(255, sb + 10), 46))
    sd.ellipse([int(W * 0.465), int(W * 0.45), int(W * 0.535), int(W * 0.585)], fill=(min(255, sr + 20), min(255, sg + 15), min(255, sb + 12), 62))

    # Warm healthy coastal Vietnamese cheek blush (stronger on child & female)
    blush_a = 68 if style == "child" else (58 if style == "female" else 28)
    blush_col = (min(255, sr + 28), max(0, sg - 28), max(0, sb - 26), blush_a)
    sd.ellipse([int(W * 0.25), int(W * 0.51), int(W * 0.41), int(W * 0.63)], fill=blush_col)
    sd.ellipse([int(W * 0.59), int(W * 0.51), int(W * 0.75), int(W * 0.63)], fill=blush_col)

    # Subtle eye-socket upper lid & soft under-nose shading (NO dark chin band!)
    dark_skin = (max(0, sr - 28), max(0, sg - 26), max(0, sb - 24), 34)
    sd.ellipse([int(W * 0.31), int(W * 0.40), int(W * 0.45), int(W * 0.46)], fill=dark_skin)
    sd.ellipse([int(W * 0.55), int(W * 0.40), int(W * 0.69), int(W * 0.46)], fill=dark_skin)
    sd.ellipse([int(W * 0.45), int(W * 0.535), int(W * 0.55), int(W * 0.568)], fill=(max(0, sr - 30), max(0, sg - 26), max(0, sb - 24), 40))

    shade = shade.filter(ImageFilter.GaussianBlur(radius=22))
    img = Image.alpha_composite(img.convert("RGBA"), shade).convert("RGB")
    draw = ImageDraw.Draw(img, "RGBA")

    # 2. Expressive Eyes (slightly higher on sunlit front face: v=0.445, nose v=0.525, mouth v=0.605!)
    eye_y = int(W * 0.446)
    eye_dx = int(W * 0.118)
    eye_rx = int(W * (0.050 if style == "child" else (0.047 if style == "female" else 0.045)))
    eye_ry = int(W * (0.034 if style == "child" else (0.028 if style == "female" else (0.022 if style == "monk" else 0.025))))

    for sign in (-1, 1):
        cx = W // 2 + sign * eye_dx
        # Soft outer eyelid shadow crease
        draw.arc([cx - eye_rx - 8, eye_y - eye_ry - 16, cx + eye_rx + 8, eye_y + eye_ry + 4],
                 start=195, end=345, fill=(max(0, sr - 58), max(0, sg - 52), max(0, sb - 46), 165), width=4)

        # Clean off-white sclera almond
        draw.ellipse([cx - eye_rx, eye_y - eye_ry, cx + eye_rx, eye_y + eye_ry], fill=(246, 244, 240, 255))

        # Deep warm espresso-brown iris + dark pupil
        iris_r = int(eye_ry * (0.94 if style == "child" else 0.88))
        draw.ellipse([cx - iris_r, eye_y - iris_r + 1, cx + iris_r, eye_y + iris_r + 1], fill=(54, 34, 24, 255))
        draw.ellipse([cx - int(iris_r * 0.78), eye_y - int(iris_r * 0.72), cx + int(iris_r * 0.78), eye_y + int(iris_r * 0.84)], fill=(78, 48, 32, 255))
        pup_r = int(iris_r * 0.48)
        draw.ellipse([cx - pup_r, eye_y - pup_r + 1, cx + pup_r, eye_y + pup_r + 1], fill=(16, 12, 12, 255))

        # Dual crisp white catchlights (brings instant soul/life to characters!)
        cl_r = max(3, int(iris_r * 0.24))
        draw.ellipse([cx - int(iris_r * 0.44), eye_y - int(iris_r * 0.46),
                      cx - int(iris_r * 0.44) + cl_r * 2, eye_y - int(iris_r * 0.46) + cl_r * 2], fill=(255, 255, 255, 245))
        cl2_r = max(2, int(iris_r * 0.12))
        draw.ellipse([cx + int(iris_r * 0.24), eye_y + int(iris_r * 0.16),
                      cx + int(iris_r * 0.24) + cl2_r * 2, eye_y + int(iris_r * 0.16) + cl2_r * 2], fill=(255, 252, 245, 210))

        # Upper lash line (crisp dark framing; graceful slight wing for female)
        lash_w = 9 if style == "female" else (7 if style == "child" else 6)
        draw.arc([cx - eye_rx - 3, eye_y - eye_ry - 2, cx + eye_rx + 3, eye_y + eye_ry + 4],
                 start=188, end=352, fill=(24, 18, 16, 255), width=lash_w)
        # Subtle lower lash rim
        draw.arc([cx - eye_rx + 2, eye_y - eye_ry + 2, cx + eye_rx - 2, eye_y + eye_ry + 1],
                 start=15, end=165, fill=(max(0, sr - 70), max(0, sg - 65), max(0, sb - 60), 140), width=3)

        if style == "female":
            # Subtle graceful outer eyelash flick
            wx0 = cx + sign * (eye_rx - 2)
            draw.line([(wx0, eye_y - 3), (wx0 + sign * 11, eye_y - 10)], fill=(24, 18, 16, 235), width=5)

        # 3. Natural Dark Eyebrows
        brow_y = eye_y - int(W * (0.056 if style == "child" else 0.052))
        brow_col = (68, 62, 58, 225) if style == "monk" else ((34, 24, 20, 240) if style == "male" else (46, 32, 26, 220))
        brow_thick = 11 if style == "male" else (8 if style == "monk" else 7)
        pts_brow = [
            (cx - sign * int(eye_rx * 1.05), brow_y + 4),
            (cx - sign * int(eye_rx * 0.15), brow_y - 6),
            (cx + sign * int(eye_rx * 0.95), brow_y + 2),
        ]
        draw.line(pts_brow, fill=brow_col, width=brow_thick, joint="curve")

    # 4. Sculpted Nose Nostrils & Soft Wing Shading (v = 0.530!)
    ny = int(W * 0.532)
    nostril_col = (max(0, sr - 62), max(0, sg - 56), max(0, sb - 50), 145)
    draw.ellipse([W // 2 - 20, ny - 4, W // 2 - 7, ny + 6], fill=nostril_col)
    draw.ellipse([W // 2 + 7,  ny - 4, W // 2 + 20, ny + 6], fill=nostril_col)
    draw.arc([W // 2 - 28, ny - 12, W // 2 + 28, ny + 12], start=25, end=155,
             fill=(max(0, sr - 42), max(0, sg - 38), max(0, sb - 34), 100), width=3)

    # 5. Friendly Warm Vietnamese Smile (v = 0.606 on vertical sunlit face!)
    my = int(W * 0.606)
    mw = int(W * (0.068 if style == "child" else (0.060 if style == "female" else 0.064)))
    if style == "female":
        lip_col = (196, 94, 96, 235)
        lip_hi  = (224, 128, 126, 225)
    elif style == "child":
        lip_col = (192, 102, 98, 220)
        lip_hi  = (216, 134, 126, 210)
    else:
        lip_col = (max(0, sr - 46), max(0, sg - 66), max(0, sb - 58), 215)
        lip_hi  = (max(0, sr - 24), max(0, sg - 44), max(0, sb - 40), 195)

    # Upper lip bow & lower lip fullness
    draw.arc([W // 2 - mw, my - 18, W // 2 + mw, my + 24], start=12, end=168, fill=lip_col, width=10)
    draw.ellipse([W // 2 - int(mw * 0.64), my + 12, W // 2 + int(mw * 0.64), my + 28], fill=lip_hi)
    # Smile crease line (warm cheerful curve, slightly open toothy grin on child!)
    if style == "child":
        draw.chord([W // 2 - int(mw * 0.85), my - 4, W // 2 + int(mw * 0.85), my + 24],
                   start=8, end=172, fill=(248, 246, 242, 240), outline=(128, 62, 58, 230), width=4)
    else:
        draw.arc([W // 2 - mw - 4, my - 16, W // 2 + mw + 4, my + 24], start=10, end=170,
                 fill=(max(0, sr - 86), max(0, sg - 84), max(0, sb - 74), 225), width=5)

    # Gentle smile lines for Elder Monk
    if style == "monk":
        line_c = (max(0, sr - 45), max(0, sg - 42), max(0, sb - 38), 115)
        draw.arc([W // 2 - 145, my - 60, W // 2 - 65, my + 35], start=310, end=55, fill=line_c, width=3)
        draw.arc([W // 2 + 65,  my - 60, W // 2 + 145, my + 35], start=125, end=230, fill=line_c, width=3)

    img = img.resize((S, S), Image.Resampling.LANCZOS)
    img = _add_subtle_grain(img, amp=2.8, seed=seed)
    img.save(TEX_DIR / filename, optimize=True)


def generate_cloth_pbr_maps() -> None:
    """Shared 512x512 subtle fine cotton weave normal & roughness maps (smooth tailored cloth, zero corduroy stripes!)."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    weave = (
        0.22 * np.sin((xx + yy) * (2.0 * math.pi / 6.0))
        + 0.16 * np.sin(xx * (2.0 * math.pi / 4.0)) * np.cos(yy * (2.0 * math.pi / 4.0))
        + 0.20 * np.sin(xx * (2.0 * math.pi / 96.0) + np.sin(yy * (2.0 * math.pi / 128.0)) * 0.8)
    )
    gx = np.roll(weave, -1, axis=1) - np.roll(weave, 1, axis=1)
    gy = np.roll(weave, -1, axis=0) - np.roll(weave, 1, axis=0)
    strength = 0.65
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([(nx / ln) * 0.5 + 0.5, (ny / ln) * 0.5 + 0.5, (nz / ln) * 0.5 + 0.5], axis=-1)
    Image.fromarray(np.clip(nrm * 255.0, 0, 255).astype(np.uint8), mode="RGB").save(TEX_DIR / "fabric_cloth_normal.png", optimize=True)

    # Roughness map (matte cotton/gabardine ~ 0.72..0.90)
    rough = np.clip(0.80 + weave * 0.055, 0.66, 0.94)
    Image.fromarray((rough * 255.0).astype(np.uint8), mode="L").save(TEX_DIR / "fabric_cloth_rough.png", optimize=True)


def generate_uniform_textures() -> None:
    """
    Torso UV layout matches build_character_meshes:
      Front torso: u in [0.05..0.55], center front = u 0.30!
        - Left chest (character's left = -X = u ~ 0.19)
        - Right chest (character's right = +X = u ~ 0.41)
      Back torso & Sleeves: u in [0.58..0.96] (keep clean fabric/camo/stripes here!)
      Vertical: v = 0.04 (collar top) .. v = 0.96 (shirt hem / belt)
        - Collar/shoulders: v in [0.04..0.22]
        - Chest pockets:    v in [0.30..0.48]
        - Waist/hem:        v in [0.78..0.96]
    """
    S = 512

    def new_fabric(base_rgb: Tuple[int, int, int], weave_amp: float = 5.5, seed: int = 1) -> Image.Image:
        yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
        twill = np.sin((xx + yy) * (math.pi / 2.2)) * weave_amp
        folds = np.sin(xx * (math.pi / 38.0)) * (weave_amp * 0.85) + np.cos(yy * (math.pi / 92.0)) * (weave_amp * 0.6)
        arr = np.zeros((S, S, 3), dtype=np.float32)
        for c in range(3):
            arr[:, :, c] = base_rgb[c] + twill + folds
        rng = np.random.default_rng(seed)
        arr += rng.normal(0.0, 2.2, size=(S, S, 1))
        return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    def draw_pocket(d: ImageDraw.ImageDraw, cx: int, cy: int, pw: int, ph: int,
                    line_col, fill_col, btn_col=None):
        x0, y0, x1, y1 = cx - pw // 2, cy - ph // 2, cx + pw // 2, cy + ph // 2
        d.rectangle([x0, y0, x1, y1], fill=fill_col, outline=line_col, width=2)
        # Flap triangle
        d.polygon([(x0, y0), (x1, y0), (x1, y0 + 14), (cx, y0 + 22), (x0, y0 + 14)], fill=fill_col, outline=line_col)
        if btn_col:
            d.ellipse([cx - 4, y0 + 11, cx + 4, y0 + 19], fill=btn_col, outline=line_col)

    def draw_shirt_seams(d: ImageDraw.ImageDraw, seam_col, btn_col, collar_col, pocket_fill,
                         gold_epaulettes=False, ribbon_bar=False, red_cross=False, necktie_col=None):
        cf = int(S * 0.30) # Center front u = 0.30
        # Front center placket & buttons
        d.rectangle([cf - 9, int(S * 0.14), cf + 9, int(S * 0.96)], outline=seam_col, width=2)
        for by in range(int(S * 0.24), int(S * 0.90), 54):
            d.ellipse([cf - 5, by - 5, cf + 5, by + 5], fill=btn_col, outline=seam_col)

        # Tailored Collar band at top
        d.rectangle([0, 0, S, int(S * 0.115)], fill=collar_col)
        d.line([(0, int(S * 0.115)), (S, int(S * 0.115))], fill=seam_col, width=3)
        # V-collar lapel lines on front
        d.polygon([(cf - 34, int(S * 0.11)), (cf, int(S * 0.24)), (cf + 34, int(S * 0.11))], fill=collar_col, outline=seam_col)
        if necktie_col:
            d.polygon([(cf - 10, int(S * 0.13)), (cf + 10, int(S * 0.13)), (cf + 7, int(S * 0.56)), (cf, int(S * 0.62)), (cf - 7, int(S * 0.56))], fill=necktie_col)

        # Twin buttoned chest pockets (left u=0.185, right u=0.415)
        draw_pocket(d, int(S * 0.185), int(S * 0.40), 56, 62, seam_col, pocket_fill, btn_col)
        draw_pocket(d, int(S * 0.415), int(S * 0.40), 56, 62, seam_col, pocket_fill, btn_col)

        if gold_epaulettes:
            # Naval gold-bordered shoulder boards across shoulder band!
            for ex in (int(S * 0.08), int(S * 0.50)):
                d.rectangle([ex - 26, int(S * 0.12), ex + 26, int(S * 0.21)], fill=(20, 34, 68), outline=(232, 194, 66), width=3)
                d.line([(ex - 20, int(S * 0.15)), (ex + 20, int(S * 0.15))], fill=(242, 206, 78), width=3)
                d.line([(ex - 20, int(S * 0.18)), (ex + 20, int(S * 0.18))], fill=(242, 206, 78), width=3)

        if ribbon_bar:
            # Colorful Vietnamese naval medal ribbon bar above left pocket
            rx0, ry0 = int(S * 0.185) - 24, int(S * 0.305)
            cols = [(210, 36, 36), (235, 192, 42), (34, 118, 188), (42, 154, 72)]
            for i, rc in enumerate(cols):
                d.rectangle([rx0 + i * 12, ry0, rx0 + (i + 1) * 12, ry0 + 14], fill=rc, outline=(40, 40, 44))

        if red_cross:
            # Crisp red medical cross emblem on left pocket
            cx, cy = int(S * 0.185), int(S * 0.425)
            d.rectangle([cx - 5, cy - 15, cx + 5, cy + 15], fill=(214, 34, 34))
            d.rectangle([cx - 15, cy - 5, cx + 15, cy + 5], fill=(214, 34, 34))

    # 1. Naval Ceremonial White Officer Tunic
    im = new_fabric((236, 239, 244), 4.0, 11)
    d = ImageDraw.Draw(im)
    draw_shirt_seams(d, (176, 184, 198), (228, 188, 62), (242, 245, 250), (228, 232, 240),
                     gold_epaulettes=True, ribbon_bar=True, necktie_col=(22, 42, 82))
    im.save(TEX_DIR / "uniform_ceremonial_white.png", optimize=True)

    # 2. Officer Tactical Khaki Uniform
    im = new_fabric((172, 152, 110), 5.5, 12)
    d = ImageDraw.Draw(im)
    draw_shirt_seams(d, (118, 102, 72), (96, 84, 58), (160, 140, 100), (164, 144, 102),
                     gold_epaulettes=True, ribbon_bar=True)
    # Red collar insignia tabs
    d.rectangle([int(S * 0.23), int(S * 0.115), int(S * 0.27), int(S * 0.15)], fill=(198, 34, 34), outline=(235, 196, 56), width=2)
    d.rectangle([int(S * 0.33), int(S * 0.115), int(S * 0.37), int(S * 0.15)], fill=(198, 34, 34), outline=(235, 196, 56), width=2)
    im.save(TEX_DIR / "uniform_khaki.png", optimize=True)

    # 3. Brigade 147 HQDB Marine Camo Uniform
    rng = np.random.default_rng(13)
    im = new_fabric((82, 106, 72), 4.0, 13)
    d = ImageDraw.Draw(im)
    camo_cols = [(52, 74, 46), (118, 122, 82), (44, 56, 42), (76, 98, 62), (138, 132, 92)]
    for _ in range(180):
        cx = int(rng.integers(0, S))
        cy = int(rng.integers(0, S))
        rx = int(rng.integers(14, 54))
        ry = int(rng.integers(10, 36))
        col = camo_cols[int(rng.integers(0, len(camo_cols)))]
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=col)
    im = im.filter(ImageFilter.GaussianBlur(radius=1.0))
    d = ImageDraw.Draw(im)
    draw_shirt_seams(d, (38, 48, 34), (44, 52, 38), (64, 84, 54), (72, 94, 62))
    # Vietnam flag shoulder patch
    d.rectangle([int(S * 0.72), int(S * 0.20), int(S * 0.80), int(S * 0.26)], fill=(208, 32, 32), outline=(236, 198, 56), width=2)
    d.ellipse([int(S * 0.75), int(S * 0.22), int(S * 0.77), int(S * 0.24)], fill=(248, 214, 52))
    im.save(TEX_DIR / "uniform_marine_camo.png", optimize=True)

    # 4. Vietnamese Navy Striped Sailor Shirt ("Áo Kẻ Sọc Hải Quân")
    im = new_fabric((236, 240, 246), 4.0, 14)
    d = ImageDraw.Draw(im)
    for y in range(0, S, 26):
        d.rectangle([0, y, S, y + 11], fill=(24, 62, 122))
    # Clean navy sailor collar trim at top
    d.rectangle([0, 0, S, int(S * 0.11)], fill=(22, 54, 112))
    d.line([(0, int(S * 0.08)), (S, int(S * 0.08))], fill=(238, 242, 248), width=3)
    im.save(TEX_DIR / "uniform_sailor_stripe.png", optimize=True)

    # 5. Medical Doctor/Nurse Crisp White Blouse
    im = new_fabric((240, 244, 248), 3.8, 15)
    d = ImageDraw.Draw(im)
    draw_shirt_seams(d, (186, 198, 210), (226, 232, 240), (242, 246, 250), (232, 238, 244), red_cross=True)
    # Soft surgical-blue inner scrub V-neck & dark stethoscope tubing draped around neck!
    cf = int(S * 0.30)
    d.polygon([(cf - 26, int(S * 0.11)), (cf, int(S * 0.25)), (cf + 26, int(S * 0.11))], fill=(92, 164, 198))
    d.arc([cf - 44, int(S * 0.06), cf + 44, int(S * 0.36)], start=10, end=170, fill=(38, 46, 56), width=5)
    im.save(TEX_DIR / "uniform_medical_blouse.png", optimize=True)

    # 6. Primary School Student Shirt + Bright Crimson Young Pioneer Scarf ("Khăn Quàng Đỏ")!
    im = new_fabric((242, 244, 248), 3.6, 16)
    d = ImageDraw.Draw(im)
    draw_shirt_seams(d, (192, 198, 208), (222, 226, 232), (244, 246, 250), (236, 238, 244))
    cf = int(S * 0.30)
    # Iconic Vietnamese Red Young Pioneer Scarf draped around collar & knotted in front!
    d.rectangle([0, int(S * 0.075), S, int(S * 0.135)], fill=(216, 28, 30))
    d.polygon([
        (cf - 36, int(S * 0.11)), (cf + 36, int(S * 0.11)),
        (cf + 12, int(S * 0.24)), (cf - 12, int(S * 0.24)),
    ], fill=(218, 26, 28), outline=(162, 18, 20))
    # Scarf tails fluttering slightly downward on front chest
    d.polygon([(cf - 11, int(S * 0.22)), (cf - 2, int(S * 0.22)), (cf - 22, int(S * 0.44)), (cf - 34, int(S * 0.41))], fill=(214, 28, 30))
    d.polygon([(cf + 2, int(S * 0.22)), (cf + 12, int(S * 0.22)), (cf + 32, int(S * 0.42)), (cf + 20, int(S * 0.45))], fill=(202, 24, 26))
    # Knot center
    d.ellipse([cf - 11, int(S * 0.19), cf + 11, int(S * 0.26)], fill=(192, 20, 22), outline=(146, 14, 16))
    # Back triangle of the red scarf
    cb = int(S * 0.77)
    d.polygon([(cb - 56, int(S * 0.12)), (cb + 56, int(S * 0.12)), (cb, int(S * 0.36))], fill=(214, 28, 30))
    im.save(TEX_DIR / "uniform_school_student.png", optimize=True)

    # 7. Buddhist Monk Robe ("Áo Tràng Nâu Vàng")
    im = new_fabric((136, 94, 54), 6.2, 17)
    d = ImageDraw.Draw(im)
    cf = int(S * 0.30)
    # Traditional crossed diagonal Buddhist monastic collar lapel
    d.line([(cf - 44, int(S * 0.08)), (cf + 24, int(S * 0.46))], fill=(94, 62, 34), width=10)
    d.line([(cf + 44, int(S * 0.08)), (cf - 6, int(S * 0.28))], fill=(94, 62, 34), width=8)
    d.line([(cf + 24, int(S * 0.46)), (cf + 24, int(S * 0.96))], fill=(96, 64, 36), width=5)
    # Subtle inner cream collar peek
    d.polygon([(cf - 22, int(S * 0.08)), (cf + 22, int(S * 0.08)), (cf, int(S * 0.20))], fill=(212, 188, 148))
    im.save(TEX_DIR / "uniform_monk_robe.png", optimize=True)

    # 8. Female Áo Dài Cách Tân / Coastal Women's Blouse (neutral bright base -> tinted nicely by albedo_color!)
    im = new_fabric((232, 232, 234), 4.2, 18)
    d = ImageDraw.Draw(im)
    cf = int(S * 0.30)
    # Mandarin collar & delicate diagonal traditional button trim
    d.rectangle([0, 0, S, int(S * 0.105)], fill=(244, 244, 246))
    d.line([(0, int(S * 0.105)), (S, int(S * 0.105))], fill=(184, 184, 190), width=3)
    d.line([(cf, int(S * 0.11)), (cf + 58, int(S * 0.28)), (cf + 62, int(S * 0.92))], fill=(188, 188, 196), width=3)
    for bi in range(4):
        bx = cf + 12 + bi * 14
        by = int(S * 0.14) + bi * 18
        d.ellipse([bx - 4, by - 4, bx + 4, by + 4], fill=(248, 242, 224), outline=(168, 160, 148))
    # Subtle stylized lotus/floral tonal border near lower chest
    for fi in range(3):
        fx = cf - 30 + fi * 30
        fy = int(S * 0.62) + (fi % 2) * 14
        d.ellipse([fx - 9, fy - 5, fx + 9, fy + 5], fill=(246, 246, 248))
        d.ellipse([fx - 5, fy - 9, fx + 5, fy + 9], fill=(246, 246, 248))
    im.save(TEX_DIR / "uniform_ao_dai.png", optimize=True)

    # 9. Neutral Civilian Button-Up Shirt (tinted by albedo_color for civilians/engineers/fishermen!)
    im = new_fabric((228, 228, 230), 5.0, 19)
    d = ImageDraw.Draw(im)
    draw_shirt_seams(d, (176, 178, 184), (206, 206, 210), (236, 236, 238), (218, 220, 224))
    im.save(TEX_DIR / "uniform_civilian_shirt.png", optimize=True)

    # 10. Neutral Woven Trousers Fabric (tinted cleanly by albedo_color!)
    im = new_fabric((218, 220, 224), 5.2, 20)
    d = ImageDraw.Draw(im)
    # Subtle side seam & pocket stitch lines
    d.line([(int(S * 0.25), 0), (int(S * 0.25), S)], fill=(184, 186, 192), width=3)
    d.line([(int(S * 0.75), 0), (int(S * 0.75), S)], fill=(184, 186, 192), width=3)
    d.line([(0, int(S * 0.92)), (S, int(S * 0.92))], fill=(176, 178, 184), width=3)
    im.save(TEX_DIR / "trousers_fabric.png", optimize=True)

    print(f"[TexGen] Generated 10 uniform/clothing textures + fabric normal/roughness in {TEX_DIR}")


def main() -> None:
    # 1. Generate all 4 smooth-skinned glTF 2.0 character rigs!
    for variant in ("male_adult", "female_adult", "child", "monk_elder"):
        spec = get_variant_spec(variant)
        write_glb(MODELS_DIR / spec["filename"], variant)

    # 2. Generate 8 expressive Vietnamese face textures across 4 skin tones!
    generate_face_texture("face_male_fair.png",     (228, 184, 152), "male",   101)
    generate_face_texture("face_male_medium.png",   (212, 162, 126), "male",   102)
    generate_face_texture("face_male_tanned.png",   (192, 138, 102), "male",   103)
    generate_face_texture("face_male_deep.png",     (168, 114,  82), "male",   104)
    generate_face_texture("face_female_fair.png",   (234, 192, 162), "female", 105)
    generate_face_texture("face_female_medium.png", (216, 168, 134), "female", 106)
    generate_face_texture("face_child.png",         (226, 178, 144), "child",  107)
    generate_face_texture("face_monk.png",          (204, 154, 118), "monk",   108)
    print(f"[TexGen] Generated 8 expressive Vietnamese face textures in {TEX_DIR}")

    # 3. Generate cloth weave normal/roughness + 10 uniform/clothing albedo sheets!
    generate_cloth_pbr_maps()
    generate_uniform_textures()


if __name__ == "__main__":
    main()
