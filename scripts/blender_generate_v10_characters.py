"""
Truong Sa: Chi Huy Truong — V10.0 Character & Accessory Generator (Blender 5.3.0)

Standalone, reproducible Blender 5.3.0 Python script executed via:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python scripts/blender_generate_v10_characters.py

Optional CLI arguments (after `--`):
  --rigs-only          Build & export the 5 25-bone GLB character rigs + manifest
  --accessories-only   Build & export the 9 detached 1-DC 3D accessories + manifest
  --render-only        Render the 5 Cycles studio preview PNGs using existing GLBs & textures
  --samples N          Cycles samples per preview (default: 40)

Produces:
  1. 5 smooth-skinned 25-bone glTF 2.0 (.glb) character rigs in assets/models/:
     - HumanoidRig.glb        (~6,500 tris, 8 surfaces; belt+buckle+watch isolated in Mat_Accent, soft collar)
     - HumanoidFemale.glb     (~6,600 tris, 7 surfaces; sleek waist without thick leather belt)
     - HumanoidPhuongAnh.glb  (~7,100 tris, 8 surfaces; pearl earrings only, necklace detached)
     - HumanoidChild.glb      (~6,000 tris, 8 surfaces)
     - HumanoidMonk.glb       (~6,000 tris, 7 surfaces; continuous closed saffron Kasaya sash)
  2. 12 detached 1-DC 3D accessories in assets/models/characters/:
     - Hair_PhuongAnh_Flowing.glb
     - Hair_PhuongAnh_FlowTail.glb
     - Hair_PhuongAnh_UpdoBun.glb
     - Gear_AoDai_PhuongAnh.glb       (front panel on SkirtFlow, doubleSided)
     - Gear_AoDai_PhuongAnh_Back.glb  (back panel on Hips, doubleSided)
     - Gear_MidiDress_PhuongAnh.glb   (doubleSided)
     - Gear_KitchenApron_PhuongAnh.glb
     - Accessory_PearlNecklace.glb    (on Chest, COLOR_0)
     - Accessory_NonLa.glb
     - Accessory_SunHat_Wide.glb      (doubleSided)
     - Accessory_StrawBag.glb
     - Accessory_PressCamera.glb
  3. assets/models/v10_character_manifest.json
  4. 5 high-clarity Cycles studio renders in docs/v10_previews/blender_*.png

Coordinate Contract (Godot 4.7.2 glTF 2.0):
  - Godot (xg, yg, zg) maps to Blender (xb = xg, yb = -zg, zb = yg)
  - Blender glTF export with export_yup=True maps (xb, yb, zb) -> (xb, zb, -yb) = (xg, yg, zg)
  - Characters stand upright (+Y up), face -Z forward, flat soles touch Y = 0.000
  - Canonical 25-bone joint array 0..24 enforced in glTF skin & JOINTS_0
  - Palm centers match HandR=(+0.042, +0.058, +0.012), HandL=(-0.042, +0.058, +0.012)
"""

import json
import math
import os
import struct
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import bpy
import bmesh
from mathutils import Euler, Matrix, Quaternion, Vector

# ==============================================================================
# PATHS & CANONICAL CONTRACT CONSTANTS
# ==============================================================================
ROOT = Path(r"C:\TruongSaCommander_Godot4")
MODELS_DIR = ROOT / "assets" / "models"
CHAR_ACC_DIR = MODELS_DIR / "characters"
TEX_DIR = ROOT / "assets" / "textures" / "characters"
PREVIEWS_DIR = ROOT / "docs" / "v10_previews"
MANIFEST_PATH = MODELS_DIR / "v10_character_manifest.json"

MODELS_DIR.mkdir(parents=True, exist_ok=True)
CHAR_ACC_DIR.mkdir(parents=True, exist_ok=True)
PREVIEWS_DIR.mkdir(parents=True, exist_ok=True)

# Exact 25-bone canonical order (0..16 unchanged from v8.1, 17..24 new v10 bones)
BONE_NAMES_25 = [
    "Hips",         # 0
    "Spine",        # 1
    "Chest",        # 2
    "Neck",         # 3
    "Head",         # 4
    "UpperArmL",    # 5
    "ForearmL",     # 6
    "HandL",        # 7
    "UpperArmR",    # 8
    "ForearmR",     # 9
    "HandR",        # 10
    "ThighL",       # 11
    "ShinL",        # 12
    "FootL",        # 13
    "ThighR",       # 14
    "ShinR",        # 15
    "FootR",        # 16
    "ShoulderL",    # 17 (parent Chest, child UpperArmL)
    "ShoulderR",    # 18 (parent Chest, child UpperArmR)
    "FingerGripL",  # 19 (parent HandL)
    "FingerGripR",  # 20 (parent HandR)
    "ToeL",         # 21 (parent FootL)
    "ToeR",         # 22 (parent FootR)
    "HairFlow",     # 23 (parent Head)
    "SkirtFlow",    # 24 (parent Hips)
]
BONE_IDX = {name: i for i, name in enumerate(BONE_NAMES_25)}

BONE_PARENTS_25 = {
    "Hips": None,
    "Spine": "Hips",
    "Chest": "Spine",
    "Neck": "Chest",
    "Head": "Neck",
    "ShoulderL": "Chest",
    "UpperArmL": "ShoulderL",
    "ForearmL": "UpperArmL",
    "HandL": "ForearmL",
    "FingerGripL": "HandL",
    "ShoulderR": "Chest",
    "UpperArmR": "ShoulderR",
    "ForearmR": "UpperArmR",
    "HandR": "ForearmR",
    "FingerGripR": "HandR",
    "ThighL": "Hips",
    "ShinL": "ThighL",
    "FootL": "ShinL",
    "ToeL": "FootL",
    "ThighR": "Hips",
    "ShinR": "ThighR",
    "FootR": "ShinR",
    "ToeR": "FootR",
    "HairFlow": "Head",
    "SkirtFlow": "Hips",
}

PALM_CENTER_R = [0.042, 0.058, 0.012]
PALM_CENTER_L = [-0.042, 0.058, 0.012]

MAT_DEFS = [
    ("Mat_SkinFace", (0.86, 0.68, 0.54, 1.0), 0.64, 0.00),
    ("Mat_Shirt",    (0.92, 0.93, 0.95, 1.0), 0.78, 0.00),
    ("Mat_Forearm",  (0.90, 0.91, 0.93, 1.0), 0.76, 0.00),
    ("Mat_Trousers", (0.16, 0.24, 0.36, 1.0), 0.82, 0.00),
    ("Mat_Shin",     (0.16, 0.24, 0.36, 1.0), 0.82, 0.00),
    ("Mat_Shoes",    (0.12, 0.12, 0.13, 1.0), 0.36, 0.10),
    ("Mat_Hair",     (0.08, 0.07, 0.06, 1.0), 0.72, 0.02),
    ("Mat_Accent",   (0.24, 0.17, 0.11, 1.0), 0.38, 0.28),
    ("Mat_Extra",    (0.84, 0.56, 0.15, 1.0), 0.80, 0.00),
]
MAT_INFO = {name: (col, rough, metal) for name, col, rough, metal in MAT_DEFS}

SKIN_UV = (0.02, 0.02)  # Strictly inside [0.00..0.06] pure skin corner


# ==============================================================================
# COORDINATE & MATH HELPERS
# ==============================================================================
def g2b(xg: float, yg: float, zg: float) -> Vector:
    """Convert Godot (x, y_up, z_back) -> Blender (x, -z, y_up)."""
    return Vector((float(xg), float(-zg), float(yg)))


def g2b_dir(xg: float, yg: float, zg: float) -> Vector:
    return Vector((float(xg), float(-zg), float(yg)))


def smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-7:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def clampf(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else (hi if x > hi else x)


def lerpf(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def set_bsdf_input(mat: bpy.types.Material, name: str, value) -> None:
    if not mat.node_tree:
        return
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf and name in bsdf.inputs:
        bsdf.inputs[name].default_value = value


def make_material(name: str, rgba=(0.8, 0.8, 0.8, 1.0), rough=0.72, metal=0.0, double_sided=False) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    mat.use_backface_culling = not double_sided
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.35
    return mat


def load_face_uv_contract() -> dict:
    """Read W1-TEX's face UV contract if available, else return canonical v10 targets."""
    p = TEX_DIR / "v10_face_uv_contract.json"
    default = {
        "eye_left_center": [0.365, 0.435],
        "eye_right_center": [0.635, 0.435],
        "brow_v": 0.380,
        "nose_center": [0.500, 0.548],
        "mouth_center": [0.500, 0.653],
    }
    if not p.exists():
        return default
    try:
        data = json.loads(p.read_text(encoding="utf-8"))
        out = dict(default)
        if "eye_left_rect" in data and len(data["eye_left_rect"]) == 4:
            r = data["eye_left_rect"]
            out["eye_left_center"] = [0.5 * (r[0] + r[2]), 0.5 * (r[1] + r[3])]
        if "eye_right_rect" in data and len(data["eye_right_rect"]) == 4:
            r = data["eye_right_rect"]
            out["eye_right_center"] = [0.5 * (r[0] + r[2]), 0.5 * (r[1] + r[3])]
        if "brow_band_v" in data and len(data["brow_band_v"]) == 2:
            out["brow_v"] = 0.5 * (data["brow_band_v"][0] + data["brow_band_v"][1])
        if "mouth_rect" in data and len(data["mouth_rect"]) == 4:
            r = data["mouth_rect"]
            out["mouth_center"] = [0.5 * (r[0] + r[2]), 0.5 * (r[1] + r[3])]
        if "nose_center" in data and len(data["nose_center"]) == 2:
            out["nose_center"] = list(data["nose_center"])
        return out
    except Exception:
        return default


# ==============================================================================
# BMESH MULTI-SURFACE CHARACTER / ACCESSORY BUILDER (NATIVE BLENDER 5.3.0)
# ==============================================================================
class BlenderMeshBuilder:
    """
    Constructs clean quad/tri topology in Blender bmesh using Godot-space coordinates,
    per-vertex bone weights, exact glTF UVs (auto-flipped to Blender V=1-v), and
    linear Vertex-AO / RGB vertex colors stored in FLOAT_COLOR 'Color' (exports 1:1 to COLOR_0).
    """

    def __init__(self, name: str, material_names: List[str], double_sided: bool = False):
        self.name = name
        self.material_names = list(material_names)
        self.mat_slot = {m: i for i, m in enumerate(self.material_names)}
        self.double_sided = double_sided

        self.bm = bmesh.new()
        self.uv_layer = self.bm.loops.layers.uv.new("UVMap")
        self.col_layer = self.bm.loops.layers.float_color.new("Color")
        self.deform_layer = self.bm.verts.layers.deform.new()
        self.group_names: List[str] = []
        self.group_idx: Dict[str, int] = {}

    def _get_group_index(self, bone_name: str) -> int:
        idx = self.group_idx.get(bone_name)
        if idx is None:
            idx = len(self.group_names)
            self.group_names.append(bone_name)
            self.group_idx[bone_name] = idx
        return idx

    def _assign_weights(self, bm_vert, jw_pairs: List[Tuple[str, float]]) -> None:
        if not jw_pairs:
            return
        merged: Dict[str, float] = {}
        for bname, w in jw_pairs:
            if w > 1e-5:
                merged[bname] = merged.get(bname, 0.0) + float(w)
        items = sorted(merged.items(), key=lambda kv: kv[1], reverse=True)[:4]
        tot = sum(w for _, w in items)
        if tot < 1e-6:
            return
        dvert = bm_vert[self.deform_layer]
        for bname, w in items:
            dvert[self._get_group_index(bname)] = w / tot

    @staticmethod
    def _col_rgba(col_or_ao) -> Tuple[float, float, float, float]:
        if isinstance(col_or_ao, (int, float)):
            v = clampf(float(col_or_ao), 0.45, 1.0)
            return (v, v, v, 1.0)
        if len(col_or_ao) == 3:
            return (clampf(col_or_ao[0], 0.0, 1.0), clampf(col_or_ao[1], 0.0, 1.0), clampf(col_or_ao[2], 0.0, 1.0), 1.0)
        return (
            clampf(col_or_ao[0], 0.0, 1.0),
            clampf(col_or_ao[1], 0.0, 1.0),
            clampf(col_or_ao[2], 0.0, 1.0),
            clampf(col_or_ao[3], 0.0, 1.0),
        )

    def add_face_data(
        self,
        mat_name: str,
        verts: list,
        uvs: List[Tuple[float, float]],
        cols: list,
        smooth: bool = True,
    ):
        # Deduplicate degenerate faces
        if len(set(verts)) < 3:
            return None
        try:
            f = self.bm.faces.new(verts)
        except ValueError:
            return None
        f.material_index = self.mat_slot[mat_name]
        f.smooth = smooth
        for loop, uv, c in zip(f.loops, uvs, cols):
            # Blender V=0 bottom -> V=1 top; glTF V=0 top -> V=1 bottom
            loop[self.uv_layer].uv = (float(uv[0]), 1.0 - float(uv[1]))
            loop[self.col_layer] = self._col_rgba(c)
        return f

    def add_loft(
        self,
        mat_name: str,
        rings: list,
        closed_u: bool = True,
        seam_duplicated: bool = False,
        cap_start: bool = False,
        cap_end: bool = False,
        smooth: bool = True,
        flip_override: Optional[bool] = None,
        uv_func_quad=None,
    ) -> None:
        """
        Loft a sequence of rings where each entry is:
          (pos_godot_xyz, uv_gltf, jw_pairs, ao_or_rgba)
        If seam_duplicated=True, ring[-1] has same 3D pos as ring[0]; we share the exact
        bmesh vertex at ring[0] and ring[-1] while giving each face loop its own UV!
        That produces 100% welded silky-smooth normals with zero UV wrap stretch!
        """
        if len(rings) < 2:
            return
        n_ring = len(rings[0])
        seg_count = (n_ring - 1) if seam_duplicated else (n_ring if closed_u else n_ring - 1)
        unique_count = (n_ring - 1) if seam_duplicated else n_ring

        bm_rings: List[list] = []
        for r in rings:
            vr = []
            for idx in range(unique_count):
                pos, _uv, jw, _col = r[idx]
                v = self.bm.verts.new(g2b(*pos))
                self._assign_weights(v, jw)
                vr.append(v)
            bm_rings.append(vr)

        # Outward normal orientation test in Godot space (same handedness as Blender!)
        if flip_override is not None:
            flip = flip_override
        else:
            mid_r = len(rings) // 2
            r0 = rings[max(0, mid_r - 1)]
            r1 = rings[min(len(rings) - 1, mid_r)]
            pts_c = [Vector(r0[k][0]) for k in range(unique_count)]
            c0 = sum(pts_c, Vector((0.0, 0.0, 0.0))) / max(1, len(pts_c))
            # Average outward check across several segments to avoid local concavities
            dot_sum = 0.0
            for s in range(0, seg_count, max(1, seg_count // 6)):
                s_next = (s + 1) % n_ring
                p00 = Vector(r0[s][0])
                p01 = Vector(r0[s_next][0])
                p10 = Vector(r1[s][0])
                # Winding (v00, v01, v11, v10): edge1 = p01-p00, edge2 = p10-p00
                n_test = (p01 - p00).cross(p10 - p00)
                if n_test.length > 1e-8:
                    dot_sum += n_test.dot(p00 - c0)
            flip = dot_sum < 0.0

        for ri in range(len(rings) - 1):
            rA = rings[ri]
            rB = rings[ri + 1]
            vA = bm_rings[ri]
            vB = bm_rings[ri + 1]
            for s in range(seg_count):
                s_next_data = (s + 1) % n_ring
                s_next_vert = (s + 1) % unique_count
                v00, v01 = vA[s], vA[s_next_vert]
                v10, v11 = vB[s], vB[s_next_vert]
                if uv_func_quad is not None:
                    uv00, uv01, uv11, uv10 = uv_func_quad(ri, s, rA[s], rA[s_next_data], rB[s_next_data], rB[s])
                else:
                    uv00, uv01 = rA[s][1], rA[s_next_data][1]
                    uv10, uv11 = rB[s][1], rB[s_next_data][1]
                c00, c01 = rA[s][3], rA[s_next_data][3]
                c10, c11 = rB[s][3], rB[s_next_data][3]
                if not flip:
                    self.add_face_data(mat_name, [v00, v01, v11, v10], [uv00, uv01, uv11, uv10], [c00, c01, c11, c10], smooth=smooth)
                else:
                    self.add_face_data(mat_name, [v00, v10, v11, v01], [uv00, uv10, uv11, uv01], [c00, c10, c11, c01], smooth=smooth)

        is_loop = closed_u or seam_duplicated
        if cap_start and is_loop and unique_count >= 3:
            r0 = rings[0]
            vA = bm_rings[0]
            c_pos = sum((Vector(r0[k][0]) for k in range(unique_count)), Vector()) / unique_count
            c_uv = (
                sum(r0[k][1][0] for k in range(unique_count)) / unique_count,
                sum(r0[k][1][1] for k in range(unique_count)) / unique_count,
            )
            c_col = r0[0][3]
            vc = self.bm.verts.new(g2b(c_pos.x, c_pos.y, c_pos.z))
            self._assign_weights(vc, r0[0][2])
            for s in range(seg_count):
                s_next_d = (s + 1) % n_ring
                s_next_v = (s + 1) % unique_count
                if not flip:
                    self.add_face_data(mat_name, [vc, vA[s_next_v], vA[s]], [c_uv, r0[s_next_d][1], r0[s][1]], [c_col, r0[s_next_d][3], r0[s][3]], smooth=smooth)
                else:
                    self.add_face_data(mat_name, [vc, vA[s], vA[s_next_v]], [c_uv, r0[s][1], r0[s_next_d][1]], [c_col, r0[s][3], r0[s_next_d][3]], smooth=smooth)

        if cap_end and is_loop and unique_count >= 3:
            rL = rings[-1]
            vB = bm_rings[-1]
            c_pos = sum((Vector(rL[k][0]) for k in range(unique_count)), Vector()) / unique_count
            c_uv = (
                sum(rL[k][1][0] for k in range(unique_count)) / unique_count,
                sum(rL[k][1][1] for k in range(unique_count)) / unique_count,
            )
            c_col = rL[0][3]
            vc = self.bm.verts.new(g2b(c_pos.x, c_pos.y, c_pos.z))
            self._assign_weights(vc, rL[0][2])
            for s in range(seg_count):
                s_next_d = (s + 1) % n_ring
                s_next_v = (s + 1) % unique_count
                if not flip:
                    self.add_face_data(mat_name, [vc, vB[s], vB[s_next_v]], [c_uv, rL[s][1], rL[s_next_d][1]], [c_col, rL[s][3], rL[s_next_d][3]], smooth=smooth)
                else:
                    self.add_face_data(mat_name, [vc, vB[s_next_v], vB[s]], [c_uv, rL[s_next_d][1], rL[s][1]], [c_col, rL[s_next_d][3], rL[s][3]], smooth=smooth)

    def add_solid_sheet(
        self,
        mat_name: str,
        grid_outer: list,
        grid_inner: list,
        smooth: bool = True,
    ) -> None:
        """
        Builds a closed, watertight solid 3D cloth/hair sheet from two matching (rows x cols) grids:
        outer surface, inner surface, and 4 sealed perimeter edges (zero paper-thin backface artifacts!).
        Each grid cell is (pos_godot_xyz, uv_gltf, jw_pairs, ao_or_rgba).
        """
        rows = len(grid_outer)
        cols = len(grid_outer[0])
        vo = [[None] * cols for _ in range(rows)]
        vi = [[None] * cols for _ in range(rows)]
        for r in range(rows):
            for c in range(cols):
                po, _, jwo, _ = grid_outer[r][c]
                pi, _, jwi, _ = grid_inner[r][c]
                v_o = self.bm.verts.new(g2b(*po))
                self._assign_weights(v_o, jwo)
                vo[r][c] = v_o
                v_i = self.bm.verts.new(g2b(*pi))
                self._assign_weights(v_i, jwi)
                vi[r][c] = v_i

        # Auto-orient outer surface so normal points from inner -> outer
        rm, cm = rows // 2, cols // 2
        p00 = Vector(grid_outer[rm][cm][0])
        p01 = Vector(grid_outer[rm][min(cols - 1, cm + 1)][0])
        p10 = Vector(grid_outer[min(rows - 1, rm + 1)][cm][0])
        p_in = Vector(grid_inner[rm][cm][0])
        n_test = (p01 - p00).cross(p10 - p00)
        flip = n_test.dot(p00 - p_in) < 0.0

        def emit_quad(vs, cells, flp):
            uvs = [x[1] for x in cells]
            cs = [x[3] for x in cells]
            if not flp:
                self.add_face_data(mat_name, vs, uvs, cs, smooth=smooth)
            else:
                self.add_face_data(mat_name, [vs[0], vs[3], vs[2], vs[1]], [uvs[0], uvs[3], uvs[2], uvs[1]], [cs[0], cs[3], cs[2], cs[1]], smooth=smooth)

        for r in range(rows - 1):
            for c in range(cols - 1):
                emit_quad(
                    [vo[r][c], vo[r][c + 1], vo[r + 1][c + 1], vo[r + 1][c]],
                    [grid_outer[r][c], grid_outer[r][c + 1], grid_outer[r + 1][c + 1], grid_outer[r + 1][c]],
                    flip,
                )
                emit_quad(
                    [vi[r][c], vi[r][c + 1], vi[r + 1][c + 1], vi[r + 1][c]],
                    [grid_inner[r][c], grid_inner[r][c + 1], grid_inner[r + 1][c + 1], grid_inner[r + 1][c]],
                    not flip,
                )

        # Seal top (r=0), bottom (r=rows-1), left (c=0), right (c=cols-1) rims
        for c in range(cols - 1):
            emit_quad(
                [vi[0][c], vi[0][c + 1], vo[0][c + 1], vo[0][c]],
                [grid_inner[0][c], grid_inner[0][c + 1], grid_outer[0][c + 1], grid_outer[0][c]],
                flip,
            )
            emit_quad(
                [vo[rows - 1][c], vo[rows - 1][c + 1], vi[rows - 1][c + 1], vi[rows - 1][c]],
                [grid_outer[rows - 1][c], grid_outer[rows - 1][c + 1], grid_inner[rows - 1][c + 1], grid_inner[rows - 1][c]],
                flip,
            )
        for r in range(rows - 1):
            emit_quad(
                [vo[r][0], vo[r + 1][0], vi[r + 1][0], vi[r][0]],
                [grid_outer[r][0], grid_outer[r + 1][0], grid_inner[r + 1][0], grid_inner[r][0]],
                flip,
            )
            emit_quad(
                [vi[r][cols - 1], vi[r + 1][cols - 1], vo[r + 1][cols - 1], vo[r][cols - 1]],
                [grid_inner[r][cols - 1], grid_inner[r + 1][cols - 1], grid_outer[r + 1][cols - 1], grid_outer[r][cols - 1]],
                flip,
            )

    def add_box(
        self,
        mat_name: str,
        center: Tuple[float, float, float],
        size: Tuple[float, float, float],
        jw_pairs: List[Tuple[str, float]],
        col_or_ao=0.96,
        uv_rect=(0.05, 0.05, 0.95, 0.95),
        rot_xyz: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> None:
        cx, cy, cz = center
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        rot = Euler(rot_xyz, 'XYZ').to_matrix()
        u0, v0, u1, v1 = uv_rect
        uvs_f = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        faces = [
            [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)],
            [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)],
            [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)],
            [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)],
            [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)],
            [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)],
        ]
        for fpts in faces:
            vs = []
            for p in fpts:
                v_rot = rot @ Vector(p)
                v = self.bm.verts.new(g2b(cx + v_rot.x, cy + v_rot.y, cz + v_rot.z))
                self._assign_weights(v, jw_pairs)
                vs.append(v)
            self.add_face_data(mat_name, vs, uvs_f, [col_or_ao] * 4, smooth=False)

    def add_sphere(
        self,
        mat_name: str,
        center: Tuple[float, float, float],
        radii: Tuple[float, float, float],
        jw_pairs: List[Tuple[str, float]],
        col_or_ao=0.96,
        uv: Tuple[float, float] = (0.5, 0.5),
        n_lon: int = 12,
        n_lat: int = 8,
    ) -> None:
        cx, cy, cz = center
        rx, ry, rz = radii
        rings = []
        for li in range(n_lat + 1):
            phi = -math.pi * 0.48 + (li / n_lat) * (math.pi * 0.96)
            cp, sp = math.cos(phi), math.sin(phi)
            ring = []
            for si in range(n_lon):
                th = (si / n_lon) * math.tau
                p = (cx + math.sin(th) * cp * rx, cy + sp * ry, cz - math.cos(th) * cp * rz)
                ring.append((p, uv, jw_pairs, col_or_ao))
            rings.append(ring)
        self.add_loft(mat_name, rings, closed_u=True, cap_start=True, cap_end=True, smooth=True)

    def add_tube(
        self,
        mat_name: str,
        pts_and_r: List[Tuple[Tuple[float, float, float], float, object]],
        jw_pairs: List[Tuple[str, float]],
        n_seg: int = 10,
        uv_base: Tuple[float, float] = (0.5, 0.5),
        cap_start: bool = True,
        cap_end: bool = True,
        closed_path: bool = False,
        scale_xy: Tuple[float, float] = (1.0, 1.0),
    ) -> None:
        """Sweeps a smooth circular/elliptical tube along a 3D polyline in Godot space."""
        if len(pts_and_r) < 2:
            return
        pts = [Vector(p) for p, _, _ in pts_and_r]
        n_pts = len(pts)
        # Parallel transport frame along path for twist-free sweep
        tangents = []
        for i in range(n_pts):
            if closed_path:
                t = pts[(i + 1) % n_pts] - pts[(i - 1) % n_pts]
            elif i == 0:
                t = pts[1] - pts[0]
            elif i == n_pts - 1:
                t = pts[-1] - pts[-2]
            else:
                t = pts[i + 1] - pts[i - 1]
            if t.length < 1e-7:
                t = Vector((0.0, 1.0, 0.0))
            else:
                t.normalize()
            tangents.append(t)

        ref = Vector((0.0, 0.0, 1.0)) if abs(tangents[0].dot(Vector((0.0, 0.0, 1.0)))) < 0.9 else Vector((1.0, 0.0, 0.0))
        u_ax = tangents[0].cross(ref).normalized()
        v_ax = tangents[0].cross(u_ax).normalized()
        rings = []
        for i in range(n_pts):
            if i > 0:
                t_prev, t_cur = tangents[i - 1], tangents[i]
                rot_axis = t_prev.cross(t_cur)
                if rot_axis.length > 1e-6:
                    ang = math.acos(clampf(t_prev.dot(t_cur), -1.0, 1.0))
                    q = Quaternion(rot_axis.normalized(), ang)
                    u_ax = (q @ u_ax).normalized()
                    v_ax = tangents[i].cross(u_ax).normalized()
            p, rad, col = pts_and_r[i]
            ring = []
            for k in range(n_seg):
                a = (k / n_seg) * math.tau
                offs = u_ax * (math.cos(a) * rad * scale_xy[0]) + v_ax * (math.sin(a) * rad * scale_xy[1])
                pos = pts[i] + offs
                ring.append(((pos.x, pos.y, pos.z), uv_base, jw_pairs, col))
            rings.append(ring)
        if closed_path:
            rings.append(rings[0])
            self.add_loft(mat_name, rings, closed_u=True, cap_start=False, cap_end=False, smooth=True)
        else:
            self.add_loft(mat_name, rings, closed_u=True, cap_start=cap_start, cap_end=cap_end, smooth=True)

    def build_object(self, armature_obj=None) -> bpy.types.Object:
        # Recalculate face normals consistently outward for closed parts? No — our lofts & solid sheets
        # already orient outward explicitly, and recalculating across open cuffs can flip thin sleeves!
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()

        # Assign materials in EXACT canonical order
        for mname in self.material_names:
            rgba, rough, metal = MAT_INFO.get(mname, ((0.85, 0.85, 0.85, 1.0), 0.72, 0.0))
            mat = bpy.data.materials.get(mname) or make_material(mname, rgba, rough, metal, self.double_sided)
            mesh.materials.append(mat)

        # Ensure Color attribute is active so glTF exports COLOR_0
        if "Color" in mesh.color_attributes:
            mesh.color_attributes.active_color = mesh.color_attributes["Color"]
            mesh.color_attributes.render_color_index = mesh.color_attributes.find("Color")

        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)

        for gname in self.group_names:
            obj.vertex_groups.new(name=gname)

        if armature_obj is not None:
            obj.parent = armature_obj
            mod = obj.modifiers.new("Armature", "ARMATURE")
            mod.object = armature_obj

        return obj


# ==============================================================================
# 5 CHARACTER BODY VARIANT SPECIFICATIONS (V10.0)
# ==============================================================================
def get_variant_spec(variant: str) -> dict:
    if variant == "male_adult":
        return {
            "filename": "HumanoidRig.glb",
            "mesh_name": "HumanoidMesh_male_adult",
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
            "neck_r":   0.050,
            "head_rx":  0.091, "head_ry": 0.114, "head_rz": 0.102,
            "nose_proj": 0.0155,
            "arm_r":    0.050, "wrist_r": 0.034,
            "thigh_r":  0.078, "knee_r":  0.056, "ankle_r": 0.042,
            "shoe_len": 0.24,  "shoe_w":  0.095,
            "belt_h":   0.040,
            "hair_style": "short_neat",
            "shoe_style": "boot",
            "has_monk_robe": False,
            "has_watch": True,
            "has_jewelry": False,
            # Mesh density tuning (~6,500 tris)
            "head_lon": 30, "head_lat": 22, "torso_seg": 26, "limb_seg": 16, "shoe_seg": 14,
        }
    elif variant == "female_adult":
        return {
            "filename": "HumanoidFemale.glb",
            "mesh_name": "HumanoidMesh_female_adult",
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
            "neck_r":   0.039,
            "head_rx":  0.081, "head_ry": 0.107, "head_rz": 0.093,
            "nose_proj": 0.0138,
            "arm_r":    0.040, "wrist_r": 0.028,
            "thigh_r":  0.072, "knee_r":  0.049, "ankle_r": 0.035,
            "shoe_len": 0.215, "shoe_w":  0.082,
            "belt_h":   0.0,
            "hair_style": "female_cap",
            "shoe_style": "ballet_flat",
            "has_monk_robe": False,
            "has_watch": False,
            "has_jewelry": False,
            # Mesh density tuning (~6,800 tris)
            "head_lon": 34, "head_lat": 26, "torso_seg": 28, "limb_seg": 16, "shoe_seg": 16,
        }
    elif variant == "phuong_anh":
        return {
            "filename": "HumanoidPhuongAnh.glb",
            "mesh_name": "HumanoidMesh_phuong_anh",
            "hips_y": 0.875,
            "spine_dy": 0.108,
            "chest_dy": 0.172,
            "neck_dy": 0.172,
            "head_dy": 0.052,
            "shoulder_x": 0.156,
            "shoulder_dy": 0.140,
            "upper_arm_len": 0.246,
            "forearm_len": 0.222,
            "hand_len": 0.114,
            "thigh_x": 0.087,
            "thigh_dy": -0.01,
            "thigh_len": 0.402,
            "shin_len": 0.383,
            "foot_y": 0.078,
            "chest_rx": 0.148, "chest_rz": 0.113,
            "waist_rx": 0.114, "waist_rz": 0.086,
            "hip_rx":   0.155, "hip_rz":   0.111,
            "neck_r":   0.037,
            "head_rx":  0.079, "head_ry": 0.106, "head_rz": 0.091,
            "nose_proj": 0.0138,
            "arm_r":    0.038, "wrist_r": 0.0265,
            "thigh_r":  0.070, "knee_r":  0.047, "ankle_r": 0.033,
            "shoe_len": 0.210, "shoe_w":  0.079,
            "belt_h":   0.0,
            "hair_style": "phuong_anh_cap",
            "shoe_style": "ballet_flat",
            "has_monk_robe": False,
            "has_watch": False,
            "has_jewelry": True,  # Pearl drop earrings in Mat_Accent (necklace detached as Accessory_PearlNecklace.glb!)
            # Hero mesh density (~7,400 tris)
            "head_lon": 34, "head_lat": 24, "torso_seg": 28, "limb_seg": 16, "shoe_seg": 16,
        }
    elif variant == "child":
        return {
            "filename": "HumanoidChild.glb",
            "mesh_name": "HumanoidMesh_child",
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
            "neck_r":   0.037,
            "head_rx":  0.086, "head_ry": 0.103, "head_rz": 0.094,
            "nose_proj": 0.0132,
            "arm_r":    0.035, "wrist_r": 0.025,
            "thigh_r":  0.056, "knee_r":  0.042, "ankle_r": 0.032,
            "shoe_len": 0.175, "shoe_w":  0.074,
            "belt_h":   0.028,
            "hair_style": "child_bob",
            "shoe_style": "sneaker",
            "has_monk_robe": False,
            "has_watch": False,
            "has_jewelry": False,
            # Mesh density (~6,000 tris)
            "head_lon": 28, "head_lat": 22, "torso_seg": 24, "limb_seg": 14, "shoe_seg": 14,
        }
    elif variant == "monk_elder":
        return {
            "filename": "HumanoidMonk.glb",
            "mesh_name": "HumanoidMesh_monk_elder",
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
            "neck_r":   0.049,
            "head_rx":  0.090, "head_ry": 0.113, "head_rz": 0.101,
            "nose_proj": 0.0148,
            "arm_r":    0.050, "wrist_r": 0.034,
            "thigh_r":  0.074, "knee_r":  0.054, "ankle_r": 0.040,
            "shoe_len": 0.23,  "shoe_w":  0.092,
            "belt_h":   0.0,
            "hair_style": "bald",
            "shoe_style": "monk_shoe",
            "has_monk_robe": True,
            "has_watch": False,
            "has_jewelry": False,
            # Mesh density (~5,800 tris)
            "head_lon": 34, "head_lat": 24, "torso_seg": 28, "limb_seg": 16, "shoe_seg": 16,
        }
    raise ValueError(f"Unknown variant: {variant}")


# ==============================================================================
# 25-BONE BLENDER ARMATURE BUILDER (EXACT V8.1 COMPATIBILITY + 8 NEW V10 BONES)
# ==============================================================================
def compute_world_bone_positions(spec: dict) -> Dict[str, Tuple[float, float, float]]:
    y_hips  = spec["hips_y"]
    y_spine = y_hips + spec["spine_dy"]
    y_chest = y_spine + spec["chest_dy"]
    y_neck  = y_chest + spec["neck_dy"]
    y_head  = y_neck + spec["head_dy"]

    y_shld  = y_chest + spec["shoulder_dy"]
    y_elbow = y_shld - spec["upper_arm_len"]
    y_wrist = y_elbow - spec["forearm_len"]

    y_thigh = y_hips + spec["thigh_dy"]
    y_knee  = y_thigh - spec["thigh_len"]
    y_ankle = y_knee - spec["shin_len"]

    sx = spec["shoulder_x"]
    cl_x = sx * 0.38
    tx = spec["thigh_x"]
    hlen = spec["hand_len"]
    slen = spec["shoe_len"]
    z_heel = 0.056
    z_ball = z_heel - slen * 0.66

    return {
        "Hips":        (0.0, y_hips, 0.0),
        "Spine":       (0.0, y_spine, 0.0),
        "Chest":       (0.0, y_chest, 0.0),
        "Neck":        (0.0, y_neck, 0.0),
        "Head":        (0.0, y_head, 0.0),
        "ShoulderL":   (-cl_x, y_shld, 0.0),
        "UpperArmL":   (-sx, y_shld, 0.0),
        "ForearmL":    (-sx, y_elbow, 0.0),
        "HandL":       (-sx, y_wrist, 0.0),
        "FingerGripL": (-sx - 0.044, y_wrist - hlen * 0.56, -0.011),
        "ShoulderR":   (cl_x, y_shld, 0.0),
        "UpperArmR":   (sx, y_shld, 0.0),
        "ForearmR":    (sx, y_elbow, 0.0),
        "HandR":       (sx, y_wrist, 0.0),
        "FingerGripR": (sx + 0.044, y_wrist - hlen * 0.56, -0.011),
        "ThighL":      (-tx, y_thigh, 0.0),
        "ShinL":       (-tx, y_knee, 0.0),
        "FootL":       (-tx, y_ankle, 0.0),
        "ToeL":        (-tx, 0.022, z_ball),
        "ThighR":      (tx, y_thigh, 0.0),
        "ShinR":       (tx, y_knee, 0.0),
        "FootR":       (tx, y_ankle, 0.0),
        "ToeR":        (tx, 0.022, z_ball),
        "HairFlow":    (0.0, y_head + spec["head_ry"] * 0.96, 0.015),
        "SkirtFlow":   (0.0, y_hips + 0.045, 0.0),
    }


def build_armature_25(spec: dict) -> Tuple[bpy.types.Object, Dict[str, Tuple[float, float, float]]]:
    """
    Creates the 25-bone Blender Armature whose exported glTF transforms match v8.1 1:1
    for bones 0..16, while inserting ShoulderL/R cleanly above UpperArmL/R and adding
    FingerGripL/R, ToeL/R, HairFlow, SkirtFlow.
    """
    wp = compute_world_bone_positions(spec)
    arm_data = bpy.data.armatures.new("HumanoidSkeleton")
    arm_obj = bpy.data.objects.new("HumanoidArmature", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    # Bone tails & roll alignments in Godot space (then converted via g2b)
    # Upright bones (identity world rotation in glTF): tail = head + (0, +L, 0), local +Z = Godot +Z -> Blender -Y
    # Downward limb bones (rotX(pi) world rotation in glTF): tail = head + (0, -L, 0), local +Z = Godot -Z -> Blender +Y
    # Foot bones (rotX(pi + 1.225) world rotation in glTF):
    #   local +Y = (0, -cos(1.225), -sin(1.225)), local +Z = (0, +sin(1.225), -cos(1.225))
    foot_y_dir = (0.0, -math.cos(1.225), -math.sin(1.225))
    foot_z_dir = (0.0, math.sin(1.225), -math.cos(1.225))

    def add_bone(bname: str, head_g, dir_y_g, length: float, dir_z_g, parent_name: Optional[str]):
        eb = arm_data.edit_bones.new(bname)
        eb.head = g2b(*head_g)
        tail_g = (head_g[0] + dir_y_g[0] * length, head_g[1] + dir_y_g[1] * length, head_g[2] + dir_y_g[2] * length)
        eb.tail = g2b(*tail_g)
        eb.align_roll(g2b_dir(*dir_z_g))
        eb.use_connect = False
        if parent_name is not None:
            eb.parent = arm_data.edit_bones[parent_name]
        return eb

    UP_Y = (0.0, 1.0, 0.0)
    UP_Z = (0.0, 0.0, 1.0)
    DN_Y = (0.0, -1.0, 0.0)
    DN_Z = (0.0, 0.0, -1.0)
    FWD_Y = (0.0, 0.0, -1.0)
    FWD_Z = (0.0, 1.0, 0.0)

    # Create in parent-first order so parents always exist
    add_bone("Hips",        wp["Hips"],        UP_Y, max(0.06, spec["spine_dy"]),      UP_Z, None)
    add_bone("Spine",       wp["Spine"],       UP_Y, max(0.08, spec["chest_dy"]),      UP_Z, "Hips")
    add_bone("Chest",       wp["Chest"],       UP_Y, max(0.08, spec["neck_dy"]),       UP_Z, "Spine")
    add_bone("Neck",        wp["Neck"],        UP_Y, max(0.04, spec["head_dy"]),       UP_Z, "Chest")
    add_bone("Head",        wp["Head"],        UP_Y, spec["head_ry"] * 1.6,            UP_Z, "Neck")
    add_bone("HairFlow",    wp["HairFlow"],    UP_Y, 0.12,                             UP_Z, "Head")
    add_bone("SkirtFlow",   wp["SkirtFlow"],   UP_Y, 0.14,                             UP_Z, "Hips")

    for side_tag in ("L", "R"):
        add_bone("Shoulder" + side_tag,   wp["Shoulder" + side_tag],   UP_Y, 0.075,                       UP_Z, "Chest")
        add_bone("UpperArm" + side_tag,   wp["UpperArm" + side_tag],   DN_Y, spec["upper_arm_len"],       DN_Z, "Shoulder" + side_tag)
        add_bone("Forearm" + side_tag,    wp["Forearm" + side_tag],    DN_Y, spec["forearm_len"],         DN_Z, "UpperArm" + side_tag)
        add_bone("Hand" + side_tag,       wp["Hand" + side_tag],       DN_Y, spec["hand_len"] * 0.65,     DN_Z, "Forearm" + side_tag)
        add_bone("FingerGrip" + side_tag, wp["FingerGrip" + side_tag], DN_Y, spec["hand_len"] * 0.48,     DN_Z, "Hand" + side_tag)

        add_bone("Thigh" + side_tag, wp["Thigh" + side_tag], DN_Y, spec["thigh_len"], DN_Z, "Hips")
        add_bone("Shin" + side_tag,  wp["Shin" + side_tag],  DN_Y, spec["shin_len"],  DN_Z, "Thigh" + side_tag)
        add_bone("Foot" + side_tag,  wp["Foot" + side_tag],  foot_y_dir, spec["shoe_len"] * 0.56, foot_z_dir, "Shin" + side_tag)
        add_bone("Toe" + side_tag,   wp["Toe" + side_tag],   FWD_Y, spec["shoe_len"] * 0.34, FWD_Z, "Foot" + side_tag)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj, wp


# ==============================================================================
# ANATOMICAL HEAD-TO-TOE SCULPT BUILDER (5 VARIANTS, 25-BONE SKINNING)
# ==============================================================================
def build_character_rig(variant: str, face_contract: dict) -> Tuple[bpy.types.Object, bpy.types.Object, dict]:
    spec = get_variant_spec(variant)
    arm_obj, wp = build_armature_25(spec)

    if spec["has_monk_robe"]:
        mat_list = ["Mat_SkinFace", "Mat_Shirt", "Mat_Forearm", "Mat_Trousers", "Mat_Shin", "Mat_Shoes", "Mat_Extra"]
    elif spec["has_jewelry"] or spec["belt_h"] > 1e-4 or spec["has_watch"]:
        mat_list = ["Mat_SkinFace", "Mat_Shirt", "Mat_Forearm", "Mat_Trousers", "Mat_Shin", "Mat_Shoes", "Mat_Hair", "Mat_Accent"]
    else:
        mat_list = ["Mat_SkinFace", "Mat_Shirt", "Mat_Forearm", "Mat_Trousers", "Mat_Shin", "Mat_Shoes", "Mat_Hair"]

    mb = BlenderMeshBuilder("HumanoidBody", mat_list, double_sided=False)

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

    is_fem = variant in ("female_adult", "phuong_anh")
    is_pa = (variant == "phuong_anh")
    is_child = (variant == "child")
    is_monk = (variant == "monk_elder")

    def torso_weights(y: float, x: float = 0.0) -> List[Tuple[str, float]]:
        if y <= y_hips:
            return [("Hips", 1.0)]
        if y <= y_spine:
            t = smoothstep(y_hips, y_spine, y)
            return [("Hips", 1.0 - t), ("Spine", t)]
        if y <= y_chest:
            t = smoothstep(y_spine, y_chest, y)
            return [("Spine", 1.0 - t), ("Chest", t)]
        if y <= y_neck:
            t_nk = smoothstep(y_chest + h_torso * 0.14, y_neck, y) * 0.34
            # Blend outer shoulder ridge gently onto ShoulderL / ShoulderR for realistic shrugging & arm raises!
            sh_zone = smoothstep(y_shld - d_sn * 0.45, y_shld + d_sn * 0.55, y) * smoothstep(y_neck + 0.01, y_shld + d_sn * 0.45, y)
            sh_x = smoothstep(spec["shoulder_x"] * 0.42, spec["shoulder_x"] * 0.92, abs(x))
            w_sh = sh_zone * sh_x * 0.52
            if w_sh > 0.02:
                sb = "ShoulderL" if x < 0.0 else "ShoulderR"
                rem = max(0.05, 1.0 - w_sh)
                return [("Chest", rem * (1.0 - t_nk)), (sb, w_sh), ("Neck", rem * t_nk)]
            return [("Chest", 1.0 - t_nk), ("Neck", t_nk)]
        t = smoothstep(y_neck, y_head, y)
        return [("Neck", 1.0 - t), ("Head", t)]

    # ------------------------------------------------------------------
    # 1. HIGH-DETAIL SCULPTED HEAD (Mat_SkinFace)
    #    - Exact UV contract alignment:
    #        Front face (|th| <= 0.46*PI) -> u,v in [0.08..0.92]
    #        Back/sides of head (|th| > 0.46*PI) -> pinned tightly to (0.02, 0.02)
    #    - Rational front horizontal mapping places sculpted eye sockets at exact
    #      u_left ≈ 0.365, u_right ≈ 0.635 while keeping natural anatomical IPD (~62mm)!
    # ------------------------------------------------------------------
    eye_l_u, eye_v_target = face_contract["eye_left_center"]
    eye_r_u, _ = face_contract["eye_right_center"]
    brow_v_target = face_contract["brow_v"]
    _, nose_v_target = face_contract["nose_center"]
    _, mouth_v_target = face_contract["mouth_center"]

    # G1-3: Shift front-face V-center DOWN by -0.034 (0.500 -> 0.466) so eyes sit physically LOWER
    # at mid-skull height (sp_eye ~ +0.065) and mouth-to-chin ratio is balanced!
    # All 3D facial sculpts (brow, eye sockets, nose tip, lips) move in 1:1 lockstep with v_to_sp().
    FACE_V_CENTER = 0.466

    def v_to_sp(v_val: float) -> float:
        return (FACE_V_CENTER - v_val) / 0.42 * 0.88

    sp_brow  = v_to_sp(brow_v_target)   # ~ +0.193
    sp_eye   = v_to_sp(eye_v_target)    # ~ +0.065 (natural mid-skull eye line!)
    sp_nose  = v_to_sp(nose_v_target)   # ~ -0.172
    sp_mouth = v_to_sp(mouth_v_target)  # ~ -0.392

    # Compute rational horizontal curve parameter `a_uv` so anatomical eye angle th_eye = 0.365 rad
    # maps directly to eye_r_u (e.g. 0.635), keeping nose at 0.500 and |th|=0.46*PI at 0.08/0.92!
    front_lim = 0.46 * math.pi
    th_eye_anat = 0.355 if is_fem else (0.370 if is_child else 0.365)
    s_eye = th_eye_anat / front_lim
    target_f_eye = clampf((eye_r_u - 0.50) / 0.42, 0.22, 0.45)
    a_uv = clampf(target_f_eye * (1.0 - s_eye) / max(1e-4, s_eye * (1.0 - target_f_eye)), 1.0, 2.2)

    def front_face_uv(th: float, sp: float) -> Tuple[float, float]:
        s = clampf(th / front_lim, -1.0, 1.0)
        mag = abs(s)
        f_s = (a_uv * mag) / (1.0 + (a_uv - 1.0) * mag)
        u = 0.50 + math.copysign(0.42 * f_s, s)
        v = clampf(FACE_V_CENTER - (sp / 0.88) * 0.42, 0.08, 0.92)
        return (clampf(u, 0.08, 0.92), v)

    h_cy = y_head + spec["head_ry"] * 0.86
    hrx, hry, hrz = spec["head_rx"], spec["head_ry"], spec["head_rz"]
    nose_proj = spec["nose_proj"]
    n_lon = spec["head_lon"]
    n_lat = spec["head_lat"]

    # Build theta samples so exact +-front_lim sits directly on ring vertices -> crisp front/back UV boundary!
    n_front_half = n_lon // 4
    n_back_half = (n_lon // 2) - n_front_half
    thetas = []
    # Back-left: -PI -> -front_lim
    for i in range(n_back_half):
        thetas.append(lerpf(-math.pi, -front_lim, i / n_back_half))
    # Front: -front_lim -> +front_lim
    for i in range(n_front_half * 2):
        thetas.append(lerpf(-front_lim, front_lim, i / (n_front_half * 2)))
    # Back-right: +front_lim -> +PI
    for i in range(n_back_half + 1):
        thetas.append(lerpf(front_lim, math.pi, i / n_back_half))
    n_thetas = len(thetas) - 1  # last duplicates -PI

    head_rings = []
    for li in range(n_lat + 1):
        v_frac = li / n_lat
        # Concentrate latitude rings gently across the front facial landmarks (brows, eyes, nose tip, lips)
        # while staying strictly monotonic & smooth from chin pole to crown pole (+30% face fidelity, 0 extra tris!)
        u_lat = v_frac * 2.0 - 1.0
        u_w = 0.70 * u_lat + 0.30 * (u_lat ** 3)
        phi = -0.002 + u_w * (math.pi * 0.468)
        cp = math.cos(phi)
        sp = math.sin(phi)
        ring = []
        for si in range(n_thetas + 1):
            th = thetas[si]
            st = math.sin(th)
            ct = math.cos(th)  # +1 front (-Z), -1 back (+Z)

            # G1-3: Sleeker V-line East Asian oval on Female/PhuongAnh; crisper masculine jaw on Male!
            jaw_taper_amt = 0.31 if is_pa else (0.29 if is_fem else (0.20 if is_child else 0.24))
            jaw_taper = 1.0 - smoothstep(-0.08, -0.88, sp) * jaw_taper_amt
            jaw_corner = 0.0
            if variant in ("male_adult", "monk_elder"):
                # Crisp masculine gonial jaw definition at sp ~ -0.50, slight cheek hollow above
                jaw_corner = (
                    0.044 * math.exp(-((sp + 0.52) / 0.14) ** 2) * math.exp(-((abs(st) - 0.76) / 0.20) ** 2)
                    - 0.022 * math.exp(-((sp + 0.24) / 0.16) ** 2) * math.exp(-((abs(st) - 0.72) / 0.24) ** 2)
                )
            elif is_fem:
                # Refined sleek lower-cheek & V-line taper on Phương Anh & Female
                jaw_corner = -0.036 * math.exp(-((sp + 0.38) / 0.22) ** 2) * math.exp(-((abs(st) - 0.68) / 0.26) ** 2)
            elif is_child:
                jaw_corner = 0.020 * math.exp(-((sp + 0.28) / 0.22) ** 2) * math.exp(-((abs(st) - 0.62) / 0.30) ** 2)

            # Cranium crown fullness & occiput back contour
            top_full = 1.0 + math.sin(smoothstep(0.15, 0.88, sp) * math.pi) * 0.055
            occiput = 1.0 + 0.055 * max(0.0, -ct) * math.exp(-((sp - 0.16) / 0.44) ** 2)
            temple_dip = 0.030 * math.exp(-((sp - 0.20) / 0.16) ** 2) * math.exp(-((abs(th) - 0.96) / 0.24) ** 2)

            x = st * cp * hrx * (jaw_taper + jaw_corner - temple_dip) * top_full
            # Balanced chin height (shorter chin gap below lowered mouth!)
            chin_y_lift = (0.085 if is_fem else 0.045) * smoothstep(-0.52, -0.96, sp) * hry
            y = h_cy + sp * hry + chin_y_lift
            z_lower = (0.930 if is_fem else 0.960) if sp < -0.24 else 1.012
            z = -ct * cp * hrz * lerpf(1.012, z_lower, smoothstep(-0.24, -0.78, sp)) * occiput

            ao = 0.995
            if sp < -0.50:
                ao = min(ao, 1.0 - smoothstep(-0.50, -0.96, sp) * 0.20)
            if ct < -0.35 and sp < -0.18:
                ao = min(ao, 0.93 - smoothstep(-0.18, -0.76, sp) * 0.08)

            if ct > 0.0:
                ang_f = math.atan2(st, ct)

                # 1. Sculpted brow ridge & glabella
                brow_amp = 0.030 if variant in ("male_adult", "monk_elder") else (0.017 if is_fem else 0.014)
                brow = math.exp(-((sp - sp_brow) / 0.082) ** 2) * math.exp(-(ang_f / 0.56) ** 2)
                z -= brow * hrz * brow_amp

                # 2. Soft recessed eye sockets + subtle upper eyelid fullness & lower lid curve
                eye_l = math.exp(-((ang_f + th_eye_anat) / 0.165) ** 2)
                eye_r = math.exp(-((ang_f - th_eye_anat) / 0.165) ** 2)
                eye_v = math.exp(-((sp - sp_eye) / 0.095) ** 2)
                socket = (eye_l + eye_r) * eye_v
                z += socket * hrz * (0.036 if not is_child else 0.026)
                # Subtle eyeball dome tucked inside socket so eyes read alive from 3/4 view!
                globe = (
                    math.exp(-((ang_f + th_eye_anat) / 0.095) ** 2) + math.exp(-((ang_f - th_eye_anat) / 0.095) ** 2)
                ) * math.exp(-((sp - sp_eye) / 0.052) ** 2)
                z -= globe * hrz * 0.016
                ao = min(ao, 1.0 - socket * 0.095)

                # 3. Sculpted 3D nose bridge + distinct nose-tip lobe directly at sp_nose (v=0.548!)
                bridge_w = 0.088 if is_pa else (0.094 if is_fem else 0.105)
                nose_w = math.exp(-(ang_f / (bridge_w + 0.042 * smoothstep(sp_eye + 0.04, sp_nose, sp))) ** 2)
                if sp >= sp_nose:
                    nose_h = smoothstep(sp_brow - 0.01, sp_nose, sp) ** 1.75
                else:
                    nose_h = math.exp(-((sp - sp_nose) / 0.046) ** 2)
                tip_lobe = math.exp(-(ang_f / (0.092 if is_fem else 0.102)) ** 2) * math.exp(-((sp - sp_nose) / 0.044) ** 2)
                z -= (nose_w * nose_h + tip_lobe * 0.58) * nose_proj

                wing_ang = 0.118 if is_fem else 0.132
                nostril = (
                    math.exp(-((ang_f + wing_ang) / 0.058) ** 2) + math.exp(-((ang_f - wing_ang) / 0.058) ** 2)
                ) * math.exp(-((sp - (sp_nose - 0.014)) / 0.044) ** 2)
                z -= nostril * (nose_proj * 0.30)
                under_nose = math.exp(-(ang_f / 0.145) ** 2) * math.exp(-((sp - (sp_nose - 0.068)) / 0.040) ** 2)
                ao = min(ao, 1.0 - under_nose * 0.11)

                # 4. Refined cheekbones (especially graceful on Phương Anh & female)
                cheek_ang = 0.50 if is_fem else 0.54
                cheek = math.exp(-((sp - (sp_nose + 0.07)) / 0.165) ** 2) * (
                    math.exp(-((ang_f - cheek_ang) / 0.22) ** 2) + math.exp(-((ang_f + cheek_ang) / 0.22) ** 2)
                )
                cheek_amp = 0.042 if is_pa else (0.038 if is_fem else 0.034)
                z -= cheek * hrz * cheek_amp
                x += math.copysign(cheek * hrx * 0.022, st)

                # 5. Sculpted upper lip (cupid's bow), lip crease, fuller lower lip, mentolabial fold & chin
                mw = 0.205 if is_pa else (0.215 if is_fem else 0.225)
                cupid = 1.0 + (0.14 * (1.0 - math.exp(-(ang_f / 0.045) ** 2)) if is_fem else 0.0)
                up_lip = math.exp(-(ang_f / mw) ** 2) * math.exp(-((sp - (sp_mouth + 0.048)) / 0.042) ** 2) * cupid
                lip_mid = math.exp(-(ang_f / (mw * 1.02)) ** 2) * math.exp(-((sp - sp_mouth) / 0.024) ** 2)
                lo_lip = math.exp(-(ang_f / (mw * 0.88)) ** 2) * math.exp(-((sp - (sp_mouth - 0.052)) / 0.046) ** 2)
                mento = math.exp(-(ang_f / 0.21) ** 2) * math.exp(-((sp - (sp_mouth - 0.165)) / 0.062) ** 2)
                chin_b = math.exp(-(ang_f / (0.22 if is_pa else 0.26)) ** 2) * math.exp(-((sp + 0.69) / 0.13) ** 2)

                lip_scale = 1.15 if is_pa else (1.06 if is_fem else 1.0)
                z -= up_lip * hrz * 0.029 * lip_scale
                z += lip_mid * hrz * 0.013
                z -= lo_lip * hrz * 0.028 * lip_scale
                z += mento * hrz * 0.015
                z -= chin_b * hrz * (0.024 if is_fem else (0.016 if is_child else 0.030))
                ao = min(ao, 1.0 - lip_mid * 0.055 - mento * 0.070)

            uv_f = front_face_uv(th, sp)
            w_head = smoothstep(y_head - 0.02, y_head + 0.04, y)
            jw = [("Head", max(0.84, w_head)), ("Neck", max(0.0, 1.0 - max(0.84, w_head)))]
            ring.append(((x, y, z), uv_f, jw, ao))
        head_rings.append(ring)

    # Quad UV override: quads strictly on front face use front_face_uv; quads on back/sides pin to SKIN_UV=(0.02, 0.02)!
    def head_quad_uv(ri, s, d00, d01, d11, d10):
        th_mid = 0.5 * (thetas[s] + thetas[s + 1])
        if abs(th_mid) <= front_lim + 1e-4:
            return (d00[1], d01[1], d11[1], d10[1])
        return (SKIN_UV, SKIN_UV, SKIN_UV, SKIN_UV)

    mb.add_loft("Mat_SkinFace", head_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=True, uv_func_quad=head_quad_uv)
    # Note: top/bottom polar caps of head should use SKIN_UV too (patch cap loop UVs near poles cleanly)
    for f in mb.bm.faces:
        if len(f.verts) == 3:
            for lp in f.loops:
                lp[mb.uv_layer].uv = (SKIN_UV[0], 1.0 - SKIN_UV[1])

    # Sculpted Natural 3D Ears close to head (Mat_SkinFace, UV = (0.02, 0.02))
    ear_scale = 0.88 if is_fem else (0.82 if is_child else 1.0)
    for side in (-1.0, 1.0):
        ear_rings = []
        ear_jw = [("Head", 1.0)]
        for ex_off, ry_e, rz_e, z_tilt, ao_e in [
            (0.000, 0.021 * ear_scale, 0.011 * ear_scale, 0.000, 0.80),
            (0.005, 0.025 * ear_scale, 0.014 * ear_scale, 0.003, 0.89),
            (0.010, 0.023 * ear_scale, 0.013 * ear_scale, 0.006, 0.96),
            (0.012, 0.016 * ear_scale, 0.010 * ear_scale, 0.008, 0.94),
            (0.013, 0.008 * ear_scale, 0.005 * ear_scale, 0.009, 0.92),
        ]:
            ring = []
            for k in range(12):
                ang = (k / 12.0) * math.tau
                ex = side * (hrx * 0.955 + ex_off)
                ey = h_cy - hry * 0.04 + math.sin(ang) * ry_e
                ez = 0.010 + z_tilt + math.cos(ang) * rz_e
                ring.append(((ex, ey, ez), SKIN_UV, ear_jw, ao_e))
            ear_rings.append(ring)
        mb.add_loft("Mat_SkinFace", ear_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 2. SCULPTED NECK & TRAPEZIUS BRIDGE (Mat_SkinFace, UV = (0.02, 0.02))
    # ------------------------------------------------------------------
    neck_rings = []
    nr = spec["neck_r"]
    for i in range(8):
        t = i / 7.0
        ny = (y_neck - 0.044) + t * ((y_head + 0.048) - (y_neck - 0.044))
        r_scale = 1.24 if i == 0 else (1.08 if i == 1 else (0.96 if i in (3, 4) else 1.02))
        jw = torso_weights(ny)
        ring = []
        for si in range(20):
            th = (si / 20.0) * math.tau
            st, ct = math.sin(th), math.cos(th)
            # Subtle sternocleidomastoid / collarbone base flair
            flr = 1.0 + (0.08 * (1.0 - t) * abs(st))
            nx = st * nr * r_scale * flr
            nz = -ct * nr * r_scale * 0.94
            ao_n = 0.95
            if i >= 4:
                chin_ao = smoothstep(0.45, 1.0, t) * (0.10 + 0.09 * max(0.0, ct))
                ao_n = min(ao_n, 0.97 - chin_ao)
            if i <= 1:
                ao_n = min(ao_n, 0.80 + i * 0.07)
            ring.append(((nx, ny, nz), SKIN_UV, jw, ao_n))
        neck_rings.append(ring)
    mb.add_loft("Mat_SkinFace", neck_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 3. VOLUMETRIC MATTE BASE HAIR (Mat_Hair, omitted on bald Monk!)
    #    G1-3: Volumetric parted crown, bangs, and sideburn/temple silhouettes (NO slick swim-cap!)
    # ------------------------------------------------------------------
    hair_jw = [("Head", 1.0)]
    if spec["hair_style"] != "bald":
        is_pa_hair = (spec["hair_style"] == "phuong_anh_cap")
        is_fem_hair = (spec["hair_style"] == "female_cap")
        is_child_hair = (spec["hair_style"] == "child_bob")
        h_lat = 11 if is_pa_hair else 14
        h_lon = 24 if is_pa_hair else 28
        hair_rings = []
        for li in range(h_lat + 1):
            frac = li / h_lat
            ring = []
            for si in range(h_lon):
                theta = (si / h_lon) * math.tau
                st, ct = math.sin(theta), math.cos(theta)  # +1 front (-Z), -1 back (+Z)
                # Signed angle in [-PI, PI] for asymmetric side-part & sideburn shaping
                th_s = theta if theta <= math.pi else (theta - math.tau)
                if is_pa_hair:
                    # Sleek tucked inner scalp cap strictly ABOVE & INSIDE detached Hair_PhuongAnh_* GLBs!
                    min_phi = 0.57 * max(0.0, ct) ** 1.25 - 0.34 * max(0.0, -ct) + 0.15 * (1.0 - abs(ct))
                elif is_fem_hair:
                    # Graceful volumetric side-parted female bangs + soft temple framing + sleek nape (HatHolder-safe!)
                    min_phi = 0.36 * max(0.0, ct) ** 1.25 - 0.44 * max(0.0, -ct) + 0.02 * (1.0 - abs(ct))
                    if ct > 0.05:
                        # Asymmetrical side-part lift at th_s=-0.32 & soft sweeping bangs over forehead
                        min_phi += 0.09 * math.exp(-((th_s + 0.32) / 0.22) ** 2)
                        min_phi -= 0.12 * math.exp(-((th_s - 0.38) / 0.44) ** 2)
                        min_phi -= 0.08 * math.exp(-((th_s + 0.76) / 0.34) ** 2)
                    # Gentle temple locks dipping smoothly in front of ears (|th_s| ~ 1.22)
                    min_phi -= 0.18 * math.exp(-((abs(th_s) - 1.24) / 0.18) ** 2)
                    # Clear arc right over ears (|th_s| ~ 1.62)
                    min_phi += 0.10 * math.exp(-((abs(th_s) - 1.64) / 0.18) ** 2)
                elif is_child_hair:
                    # Lively layered child fringe bangs + soft temple tufts + rounded bob nape!
                    min_phi = 0.29 * max(0.0, ct) ** 1.15 - 0.36 * max(0.0, -ct) + 0.02
                    if ct > 0.15:
                        # Soft feathered fringe scallops across forehead above brows
                        min_phi -= 0.04 * (0.5 + 0.5 * math.cos(th_s * 7.0)) * ct
                    min_phi -= 0.16 * math.exp(-((abs(th_s) - 1.24) / 0.18) ** 2)
                    min_phi += 0.11 * math.exp(-((abs(th_s) - 1.64) / 0.18) ** 2)
                else:
                    # Crisp Vietnamese officer/civilian side-parted short cut with volumetric top + tapered sideburns!
                    min_phi = 0.38 * max(0.0, ct) ** 1.25 - 0.24 * max(0.0, -ct) + 0.12 * (1.0 - abs(ct))
                    if ct > 0.05:
                        # Subtle left side-part & neat brushed-side forehead fringe
                        min_phi += 0.08 * math.exp(-((th_s + 0.40) / 0.20) ** 2)
                        min_phi -= 0.10 * math.exp(-((th_s - 0.26) / 0.42) ** 2)
                    # Distinct tapered sideburn tabs descending neatly in front of ears (|th_s| ~ 1.26)
                    min_phi -= 0.22 * math.exp(-((abs(th_s) - 1.26) / 0.14) ** 2)
                    # Clean fade arch clearing ears (|th_s| ~ 1.62)
                    min_phi += 0.14 * math.exp(-((abs(th_s) - 1.62) / 0.18) ** 2)

                phi = min_phi + frac * (math.pi * 0.495 - min_phi)
                cp, sp = math.cos(phi), math.sin(phi)
                # Real layered haircut volume (fuller at crown/bangs, sleeker at temples/fade — NOT flat swim-cap!)
                if is_pa_hair:
                    puff = 1.032
                    part_groove = 0.0
                    strand_var = 1.0 + 0.003 * math.sin(theta * 14.0 + frac * 2.5) * math.sin(frac * math.pi)
                    top_vol = 1.0 + 0.016 * max(0.0, sp)
                    bang_loft = 1.0
                else:
                    base_puff = 1.088 if is_fem_hair else (1.092 if is_child_hair else 1.086)
                    # Fuller top/bang volume, sleeker tapered fade along lower sides
                    fade_taper = smoothstep(0.0, 0.35, frac)
                    puff = lerpf(base_puff - 0.024, base_puff + 0.016, fade_taper)
                    # Natural subtle hair-part valley along top-front left
                    part_ang = -0.32 if is_fem_hair else (-0.40 if not is_child_hair else -0.25)
                    part_groove = 0.022 * math.exp(-((th_s - part_ang) / 0.12) ** 2) * smoothstep(0.15, 0.70, frac) * max(0.0, ct + 0.35)
                    # Organic multi-strand sculpted hair texture
                    strand_var = 1.0 + 0.014 * math.sin(theta * 16.0 + frac * 3.2) * math.sin(frac * math.pi)
                    top_vol = 1.0 + (0.058 if not is_fem_hair else 0.052) * (max(0.0, sp) ** 1.15)
                    # Slight forward forehead bang fullness so hair reads as real 3D mass above brow!
                    bang_loft = 1.0 + 0.032 * max(0.0, ct) * math.sin(frac * math.pi * 0.85)

                back_contour = 1.0 + ((0.012 if is_pa_hair else 0.032) if ct < -0.25 else 0.0)
                r_eff = (puff - part_groove) * strand_var
                x = st * cp * hrx * r_eff
                y = h_cy + sp * hry * r_eff * top_vol
                z = -ct * cp * hrz * r_eff * back_contour * bang_loft
                # Hairline & part-groove Vertex-AO for rich matte depth!
                ao_h = (0.76 + 0.24 * smoothstep(0.0, 0.40, frac)) - part_groove * 3.2
                ring.append(((x, y, z), (si / h_lon, 1.0 - frac), hair_jw, ao_h))
            hair_rings.append(ring)
        mb.add_loft("Mat_Hair", hair_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 4. CONTINUOUS SCULPTED TORSO & FOLDED 3D COLLAR (Mat_Shirt)
    #    - 100% matched to V8.1/V10 unified garment UV atlas (u in [0..0.76])!
    #    - Strictly monotonic rings + subtle waist/hip drapery + sculpted folded collar!
    # ------------------------------------------------------------------
    # ------------------------------------------------------------------
    # 4. CONTINUOUS SCULPTED TORSO & NATURAL SLOPED SHOULDERS (Mat_Shirt)
    #    G1-2: Smooth 18-22 deg downward shoulder slope (ZERO blocky shoulder pads!)
    #    G1-4: Tailored continuous waist-to-hip hem (ZERO doll hip notch/bulge!)
    # ------------------------------------------------------------------
    is_male = (variant == "male_adult")
    y_waist = y_hips + (y_spine - y_hips) * 0.72
    y_shirt_bot = (y_hips - 0.025) if is_monk else (y_hips + 0.002)
    y_r1 = y_hips + (y_waist - y_hips) * 0.48
    y_r3 = y_waist + (y_chest - y_waist) * 0.56
    y_r4 = y_chest + h_torso * 0.055  # Anatomical chest peak (v=0.345)
    y_r5 = y_shld - d_sn * 0.52       # Underarm / upper chest taper
    y_r6 = y_shld + d_sn * 0.30       # Outer shoulder slope (drops smoothly ~18-22 deg into lowered deltoid!)
    y_r7 = y_shld + d_sn * 0.78       # Trapezius / inner shoulder ridge (strictly > y_r6 everywhere!)
    y_r8 = y_neck + d_hc * 0.05       # Collar base seam (v=0.060)
    # HF10 P1-5: Soften & lower folded collar ~50% on HumanoidRig so volleyball/casual shirts never show a rigid white collar ring!
    if is_male:
        y_r9  = y_neck + d_hc * 0.165
        y_r10 = y_neck + d_hc * 0.235
        y_r11 = y_neck + d_hc * 0.205
    else:
        y_r9  = y_neck + d_hc * 0.28  # Raised outer folded collar (v=0.035)
        y_r10 = y_neck + d_hc * 0.42  # Crisp top collar crest (v=0.018)
        y_r11 = y_neck + d_hc * 0.36  # Inner collar lip tucked neatly against neck (v=0.004)

    chest_rz_f = spec["chest_rz"] * (1.13 if is_pa else (1.11 if is_fem else 1.04))
    chest_rz_b = spec["chest_rz"] * (0.95 if is_fem else 1.00)
    waist_rz_f = spec["waist_rz"] * 0.98
    waist_rz_b = spec["waist_rz"] * (0.89 if is_fem else 0.91)
    hip_rz_f   = spec["hip_rz"] * 0.98
    hip_rz_b   = spec["hip_rz"] * (1.05 if is_fem else 1.02)

    shirt_bot_rx = spec["hip_rx"] * (0.93 if is_monk else 0.992)
    shirt_bot_rzf = hip_rz_f * (0.93 if is_monk else 0.992)
    shirt_bot_rzb = hip_rz_b * (0.93 if is_monk else 0.995)
    shld_drop_6 = d_sn * (0.64 if is_fem else (0.58 if is_monk else 0.56))
    shld_drop_7 = d_sn * (0.20 if is_fem else 0.16)
    col_r8_x, col_r8_zf, col_r8_zb = (1.22, 1.16, 1.18) if is_male else (1.38, 1.30, 1.32)
    col_r9_x, col_r9_zf, col_r9_zb = (1.18, 1.14, 1.15) if is_male else (1.36, 1.29, 1.30)
    col_r10_x, col_r10_zf, col_r10_zb = (1.11, 1.08, 1.09) if is_male else (1.22, 1.15, 1.18)
    col_wave_scale = 0.50 if is_male else 1.00
    torso_profile = [
        (y_shirt_bot, shirt_bot_rx, shirt_bot_rzf, shirt_bot_rzb, 0.000, 0.980, 0.0, 0.0),
        (y_r1, lerpf(shirt_bot_rx, spec["waist_rx"], 0.42), lerpf(shirt_bot_rzf, waist_rz_f, 0.42), lerpf(shirt_bot_rzb, waist_rz_b, 0.42), -0.002, 0.855, 0.0, 0.0),
        (y_waist, spec["waist_rx"], waist_rz_f, waist_rz_b, -0.005, 0.680, 0.0, 0.0),
        (y_r3, (spec["waist_rx"] + spec["chest_rx"]) * 0.52, (waist_rz_f + chest_rz_f) * 0.50, (waist_rz_b + chest_rz_b) * 0.50, -0.004, 0.500, 0.0, 0.0),
        (y_r4, spec["chest_rx"], chest_rz_f, chest_rz_b, -0.005, 0.345, 0.0, 0.0),
        (y_r5, spec["shoulder_x"] * (0.87 if is_fem else 0.91), spec["chest_rz"] * 0.90, spec["chest_rz"] * 0.92, 0.002, 0.220, 0.0, 0.0),
        (y_r6, spec["shoulder_x"] * (0.81 if is_fem else 0.85), spec["chest_rz"] * 0.68, spec["chest_rz"] * 0.72, 0.003, 0.130, shld_drop_6, 0.0),
        (y_r7, max(spec["neck_r"] * 1.65, spec["shoulder_x"] * 0.52), spec["neck_r"] * 1.48, spec["neck_r"] * 1.54, 0.003, 0.088, shld_drop_7, 0.0),
        (y_r8,  spec["neck_r"] * col_r8_x,  spec["neck_r"] * col_r8_zf,  spec["neck_r"] * col_r8_zb,  0.002, 0.060, 0.0, 0.0),
        (y_r9,  spec["neck_r"] * col_r9_x,  spec["neck_r"] * col_r9_zf,  spec["neck_r"] * col_r9_zb,  0.001, 0.035, 0.0, d_hc * 0.08 * col_wave_scale),
        (y_r10, spec["neck_r"] * col_r10_x, spec["neck_r"] * col_r10_zf, spec["neck_r"] * col_r10_zb, 0.001, 0.018, 0.0, d_hc * 0.10 * col_wave_scale),
        (y_r11, spec["neck_r"] * 1.01,      spec["neck_r"] * 0.97,       spec["neck_r"] * 0.99,       0.000, 0.004, 0.0, d_hc * 0.08 * col_wave_scale),
    ]

    n_tseg = spec["torso_seg"]
    torso_rings = []
    for yi, (ty, rx, rzf, rzb, zoff, v_uv, slope_drop, collar_wave) in enumerate(torso_profile):
        ring = []
        for si in range(n_tseg + 1):
            f = si / n_tseg
            th = -math.pi + f * math.tau
            st, ct = math.sin(th), math.cos(th)
            sx = math.copysign(abs(st) ** 0.87, st)
            cz = math.copysign(abs(ct) ** 0.87, ct)
            rz_here = rzf if ct >= 0.0 else rzb
            px = sx * rx
            pz = -cz * rz_here + zoff

            # Refined bust / pectoral anatomy & gentle natural cloth folds near waist
            if yi == 4 and ct > 0.22:
                pec = math.exp(-((abs(st) - 0.42) / 0.34) ** 2) * (ct ** 1.35)
                pz -= pec * (0.014 if is_pa else (0.012 if is_fem else 0.006))
            elif yi == 3 and ct > 0.22 and is_fem:
                under_bust = math.exp(-((abs(st) - 0.42) / 0.36) ** 2) * (ct ** 1.4)
                pz += under_bust * 0.005
            elif yi in (1, 2):
                # Subtle organic waist cloth drape wave (zero spiky creases)
                drape = 1.0 + 0.012 * math.sin(th * 6.0 + yi * 0.8)
                px *= drape
                pz *= drape

            py = ty
            if slope_drop > 0.0:
                py -= (abs(st) ** 1.8) * slope_drop
            if collar_wave > 0.0:
                # Open subtle V-notch dip at front throat (-Z) & raised tailored nape (+Z)
                front_v = max(0.0, ct) ** 2.2
                py += (-ct) * collar_wave - front_v * (d_hc * (0.14 if is_fem else (0.05 if is_male else 0.09)))

            u_uv = f * 0.76

            ao_t = 0.99
            if yi in (0, 1):
                ao_t = 0.80 if yi == 0 else 0.89
            elif yi == 2:
                # Soft waist fold AO
                ao_t = 0.95 - 0.03 * max(0.0, -math.sin(th * 6.0 + yi * 0.8))
            elif yi == 5:
                pit = smoothstep(0.60, 0.96, abs(st))
                ao_t = 1.0 - pit * 0.28
            elif yi == 6:
                pit = smoothstep(0.76, 1.0, abs(st))
                ao_t = 1.0 - pit * 0.14
            elif yi == 8:
                ao_t = 0.83
            elif yi == 11:
                ao_t = 0.78

            jw = torso_weights(py, px)
            ring.append(((px, py, pz), (u_uv, v_uv), jw, ao_t))
        torso_rings.append(ring)
    mb.add_loft("Mat_Shirt", torso_rings, closed_u=False, seam_duplicated=True, cap_start=(not is_monk), cap_end=False)

    def torso_radii_at(yq: float) -> Tuple[float, float, float, float]:
        # Exact linear interpolation across torso_profile rings (clamped cleanly at bottom/top)
        if yq <= torso_profile[0][0]:
            p0 = torso_profile[0]
            return (p0[1], p0[2], p0[3], p0[4])
        if yq >= torso_profile[-1][0]:
            pL = torso_profile[-1]
            return (pL[1], pL[2], pL[3], pL[4])
        for idx_p in range(len(torso_profile) - 1):
            p0, p1 = torso_profile[idx_p], torso_profile[idx_p + 1]
            if p0[0] <= yq <= p1[0]:
                t_p = (yq - p0[0]) / max(1e-6, p1[0] - p0[0])
                return (
                    lerpf(p0[1], p1[1], t_p),
                    lerpf(p0[2], p1[2], t_p),
                    lerpf(p0[3], p1[3], t_p),
                    lerpf(p0[4], p1[4], t_p),
                )
        p0 = torso_profile[0]
        return (p0[1], p0[2], p0[3], p0[4])

    # ------------------------------------------------------------------
    # 4b. MAT_ACCENT DETAILS:
    #     - Male / Child: Sculpted 3D Waist Belt + Metallic Buckle (+ Left Wristwatch on Male)
    #     - Female: Sleek natural waist (HF10 P1-5: thick leather belt & buckle removed!)
    #     - Phương Anh: Delicate Pearl Drop Earrings ONLY (HF10 P1-4: necklace detached to Accessory_PearlNecklace.glb!)
    # ------------------------------------------------------------------
    if is_pa:
        # 1. Twin Pearl Drop Earrings (Mat_Accent, weighted to Head) right beneath earlobes!
        for side in (-1.0, 1.0):
            ex = side * (hrx * 0.985 + 0.008)
            ey_lobe = h_cy - hry * 0.21
            ez_lobe = 0.013
            # Tiny gold stud + lustrous pearl drop
            mb.add_sphere("Mat_Accent", (ex, ey_lobe, ez_lobe), (0.0032, 0.0032, 0.0032), [("Head", 1.0)], col_or_ao=0.95, n_lon=8, n_lat=6)
            mb.add_sphere("Mat_Accent", (ex + side * 0.001, ey_lobe - 0.0095, ez_lobe), (0.0048, 0.0058, 0.0048), [("Head", 1.0)], col_or_ao=1.0, n_lon=10, n_lat=8)
    elif (not is_monk) and spec["belt_h"] > 1e-4:
        # Sculpted 3D Waist Belt + Beveled Metallic Buckle (Mat_Accent)
        # Interpolates exact torso_profile superellipse radii at each belt ring Y + 6.5mm 360-deg clearance!
        bh = spec["belt_h"]
        belt_y0 = y_hips + (0.012 if is_child else 0.015)
        belt_y1 = belt_y0 + bh
        belt_jw = torso_weights((belt_y0 + belt_y1) * 0.5)

        belt_rings = []
        for by, clr, ao_b in (
            (belt_y0, 0.0055, 0.80),
            (belt_y0 + bh * 0.25, 0.0070, 0.94),
            (belt_y0 + bh * 0.75, 0.0070, 0.96),
            (belt_y1, 0.0055, 0.88),
        ):
            tr_x, tr_zf, tr_zb, tr_zo = torso_radii_at(by)
            # Account for torso ring 1..2 subtle drape wave (+1.5%)
            bx_r = tr_x * 1.016 + clr
            bzf_r = tr_zf * 1.016 + clr
            bzb_r = tr_zb * 1.016 + clr
            ring = []
            for si in range(24):
                th = (si / 24.0) * math.tau
                st, ct = math.sin(th), math.cos(th)
                sx_b = math.copysign(abs(st) ** 0.87, st)
                cz_b = math.copysign(abs(ct) ** 0.87, ct)
                bz_here = bzf_r if ct >= 0.0 else bzb_r
                ring.append(((sx_b * bx_r, by, -cz_b * bz_here + tr_zo), (0.5, 0.5), belt_jw, ao_b))
            belt_rings.append(ring)
        mb.add_loft("Mat_Accent", belt_rings, closed_u=True, cap_start=True, cap_end=True)
        # Beveled front buckle frame seated flush on front of belt!
        by_mid = (belt_y0 + belt_y1) * 0.5
        _, bm_zf, _, bm_zo = torso_radii_at(by_mid)
        front_z = -(bm_zf * 1.016 + 0.0070) + bm_zo
        bw = 0.044 if is_fem else (0.038 if is_child else 0.056)
        mb.add_box("Mat_Accent", (0.0, by_mid, front_z - 0.005), (bw, bh * 1.12, 0.010), belt_jw, col_or_ao=1.0)
        mb.add_box("Mat_Accent", (0.0, by_mid, front_z - 0.010), (bw * 0.68, bh * 0.72, 0.005), belt_jw, col_or_ao=0.84)

    # ------------------------------------------------------------------
    # 5. PELVIS / TROUSER TOP OR FLOWING MONK ROBE + 3D KASAYA SASH
    # ------------------------------------------------------------------
    if is_monk:
        robe_levels = [
            (0.14,          spec["hip_rx"] * 1.46, spec["hip_rz"] * 1.42),
            (y_knee - 0.14, spec["hip_rx"] * 1.34, spec["hip_rz"] * 1.30),
            (y_knee,        spec["hip_rx"] * 1.24, spec["hip_rz"] * 1.21),
            (y_knee + 0.18, spec["hip_rx"] * 1.14, spec["hip_rz"] * 1.13),
            (y_hips - 0.10, spec["hip_rx"] * 1.07, spec["hip_rz"] * 1.08),
            (y_hips + 0.04, spec["hip_rx"] * 1.06, spec["hip_rz"] * 1.07),
        ]
        robe_rings = []
        n_rseg = 28
        for ry, rrx, rrz in robe_levels:
            v_uv = 0.54 + (1.0 - (ry - 0.14) / max(0.01, (y_hips + 0.04) - 0.14)) * 0.42
            hem_f = smoothstep(y_hips, 0.14, ry)
            # Match torso superellipse (0.87) near waist so 45-deg shirt corners NEVER poke through robe!
            se_exp = lerpf(0.87, 1.0, hem_f)
            ring = []
            for si in range(n_rseg + 1):
                f = si / n_rseg
                th = f * math.tau
                st, ct = math.sin(th), math.cos(th)
                sx_r = math.copysign(abs(st) ** se_exp, st)
                cz_r = math.copysign(abs(ct) ** se_exp, ct)
                pleat_wave = math.sin(th * 7.0)
                pleat = 1.0 + 0.038 * pleat_wave * hem_f
                px = sx_r * rrx * pleat
                pz = -cz_r * rrz * pleat
                if ry >= y_hips - 0.04:
                    jw = [("Hips", 0.75), ("SkirtFlow", 0.25)]
                else:
                    side_l = smoothstep(0.05, -0.05, px)
                    side_r = 1.0 - side_l
                    skirt_w = 0.28 + 0.22 * hem_f
                    hip_w = smoothstep(y_hips - 0.24, y_hips, ry) * 0.45
                    shin_t = smoothstep(y_knee + 0.10, y_knee - 0.16, ry)
                    leg_w = max(0.10, 1.0 - hip_w - skirt_w)
                    jw = [
                        ("SkirtFlow", skirt_w),
                        ("Hips", hip_w),
                        ("ThighL", leg_w * side_l * (1.0 - shin_t)),
                        ("ShinL",  leg_w * side_l * shin_t),
                        ("ThighR", leg_w * side_r * (1.0 - shin_t)),
                        ("ShinR",  leg_w * side_r * shin_t),
                    ]
                ao_r = 0.96 - max(0.0, -pleat_wave) * 0.13 * hem_f
                if ry < 0.20:
                    ao_r = min(ao_r, 0.84)
                ring.append(((px, ry, pz), (0.56 + f * 0.42, v_uv), jw, ao_r))
            robe_rings.append(ring)
        mb.add_loft("Mat_Trousers", robe_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

        # HF10 P1-2: Continuous closed-loop 3D Saffron Kasaya Sash ("Cà Sa", Mat_Extra) parameterized by theta = t * tau
        # Wraps smoothly from right waist -> front chest -> left shoulder crest -> back -> right waist (t=0 == t=1, ZERO gap/spike!)
        n_path = 36
        y_lo = y_hips + 0.045
        y_hi = y_shld + 0.036
        x_r = spec["hip_rx"] * 1.09
        x_l = -spec["shoulder_x"] * 0.56
        sash_centers: List[Vector] = []
        sash_u_up: List[float] = []
        for si_s in range(n_path):
            t = si_s / n_path
            theta = t * math.tau
            ct_s, st_s = math.cos(theta), math.sin(theta)  # ct=+1 right waist, -1 left shoulder; st=+1 front (-Z), -1 back (+Z)
            u_up = 0.5 * (1.0 - ct_s)
            cy_s = lerpf(y_lo, y_hi, u_up ** 0.94)
            cx_s = lerpf(x_r, x_l, u_up)
            tr_x, tr_zf, tr_zb, tr_zo = torso_radii_at(cy_s)
            robe_blend = smoothstep(y_hips + 0.08, y_hips + 0.035, cy_s)
            env_x = max(tr_x, spec["hip_rx"] * 1.07 * robe_blend)
            env_zf = max(tr_zf, spec["hip_rz"] * 1.08 * robe_blend)
            env_zb = max(tr_zb, spec["hip_rz"] * 1.08 * robe_blend)
            ux = clampf(abs(cx_s) / max(0.05, env_x), 0.0, 0.99)
            ct_t = math.sqrt(max(0.0, 1.0 - (ux ** (1.0 / 0.87)) ** 2))
            z_surf = (ct_t ** 0.87) * (env_zf if st_s >= 0.0 else env_zb)
            z_mag = (z_surf + 0.013) * math.tanh(abs(st_s) * 5.0)
            cz_s = -math.copysign(z_mag, st_s) + tr_zo * (1.0 - smoothstep(0.85, 1.0, u_up))
            sash_centers.append(Vector((cx_s, cy_s, cz_s)))
            sash_u_up.append(u_up)

        sash_rings = []
        for si_s in range(n_path + 1):
            idx = si_s % n_path
            t_uv = si_s / n_path
            c_pt = sash_centers[idx]
            u_up = sash_u_up[idx]
            tang = (sash_centers[(idx + 1) % n_path] - sash_centers[(idx - 1) % n_path]).normalized()
            # Outward normal points radially away from torso spine, tilting cleanly to +Y over the left shoulder crest
            sh_top = smoothstep(0.76, 1.0, u_up)
            rad_out = Vector((c_pt.x, 0.0, c_pt.z))
            if rad_out.length > 1e-5:
                rad_out.normalize()
            n_raw = rad_out * (1.0 - sh_top) + Vector((0.0, 1.0, 0.0)) * sh_top
            n_out = n_raw - tang * n_raw.dot(tang)
            if n_out.length < 1e-5:
                n_out = Vector((0.0, 1.0, 0.0))
            else:
                n_out.normalize()
            w_axis = tang.cross(n_out).normalized()
            half_w = lerpf(0.044, 0.036, sh_top)
            half_th = 0.0062
            ring = []
            for wi in range(10):
                ang = (wi / 10.0) * math.tau
                ca, sa = math.cos(ang), math.sin(ang)
                p_vec = c_pt + w_axis * (ca * half_w) + n_out * (sa * half_th)
                jw = torso_weights(p_vec.y, p_vec.x)
                ao_s = 0.85 if sa < -0.2 else 0.98
                ring.append(((p_vec.x, p_vec.y, p_vec.z), (0.5 + ca * 0.4, t_uv), jw, ao_s))
            sash_rings.append(ring)
        mb.add_loft("Mat_Extra", sash_rings, closed_u=True, cap_start=False, cap_end=False)
    else:
        pelv_rings = []
        n_pseg = 22
        # G1-4: Sleek continuous hip silhouette tucked cleanly ~4mm inside shirt hem -> ZERO doll hip notch/bulge!
        for py, rx, rz, ao_p, v_p in [
            (y_hips - 0.104, spec["hip_rx"] * 0.66, spec["hip_rz"] * 0.68, 0.80, 0.50),
            (y_hips - 0.068, spec["hip_rx"] * 0.89, spec["hip_rz"] * 0.88, 0.90, 0.54),
            (y_hips - 0.028, spec["hip_rx"] * 0.955, spec["hip_rz"] * 0.950, 0.96, 0.58),
            (y_hips + 0.002, spec["hip_rx"] * 0.952, spec["hip_rz"] * 0.942, 0.91, 0.61),
            (y_hips + 0.020, spec["hip_rx"] * 0.89, spec["hip_rz"] * 0.88, 0.80, 0.63),
        ]:
            ring = []
            for si in range(n_pseg + 1):
                f = si / n_pseg
                th = f * math.tau
                st, ct = math.sin(th), math.cos(th)
                sx_p = math.copysign(abs(st) ** 0.87, st)
                cz_p = math.copysign(abs(ct) ** 0.87, ct)
                px = sx_p * rx
                pz = -cz_p * rz
                # Gentle natural crotch/hip arch at bottom ring so thighs emerge smoothly without horizontal crease!
                py_h = py + (0.018 * (abs(st) ** 1.5) if py < y_hips - 0.08 else 0.0)
                if py < y_hips - 0.045:
                    sl = smoothstep(0.03, -0.05, px)
                    sr = smoothstep(-0.03, 0.05, px)
                    jw = [("Hips", 0.62), ("ThighL", 0.38 * sl), ("ThighR", 0.38 * sr)]
                else:
                    jw = [("Hips", 1.0)]
                ring.append(((px, py_h, pz), (0.56 + f * 0.42, v_p), jw, ao_p))
            pelv_rings.append(ring)
        mb.add_loft("Mat_Trousers", pelv_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

    # ------------------------------------------------------------------
    # 6. CONTINUOUS SMOOTH-SKINNED ARMS + WRISTWATCH (Male) + 5-PART HANDS
    #    - Preserves EXACT palm center (+-0.042, +0.058, +0.012) in HandR/L local space!
    #    - UpperArm blends smoothly across Chest -> ShoulderL/R -> UpperArmL/R!
    #    - Sculpted thumb + 4-finger grip cluster weighted to FingerGripL/R!
    # ------------------------------------------------------------------
    arm_r = spec["arm_r"]
    wr_r = spec["wrist_r"]
    n_arm = spec["limb_seg"]
    for side, s_tag in ((-1.0, "L"), (1.0, "R")):
        b_sh = "Shoulder" + s_tag
        b_ua = "UpperArm" + s_tag
        b_fa = "Forearm" + s_tag
        b_hd = "Hand" + s_tag
        b_fg = "FingerGrip" + s_tag
        b_ch = "Chest"
        sx = side * spec["shoulder_x"]

        def arm_pt(y_val: float, _sx=sx, _side=side) -> float:
            t_all = clampf((y_shld - y_val) / max(0.01, y_shld - y_wrist), 0.0, 1.0)
            return _sx + _side * (0.042 * t_all)

        # (a) Upper Arm Sleeve (Mat_Shirt) — V10.0.0 QA P0-2 Anatomical Deltoid Cap + Socket Cushion:
        #     1. Upper arm starts flush with y_shld (ZERO boxy shoulder-pad bump at rest!) and weights 86..96% UpperArm
        #        -> rotates cleanly at 0..180 deg with ZERO LBS collapse/pinch!
        #     2. Ellipsoid Shoulder Socket Cushion (add_sphere -> guaranteed outward normals) spans Chest -> Shoulder -> UpperArm
        #        centered inside the joint (sx - side*0.014, y_shld - arm_r*0.52) -> 0.00mm air gap & 0.00mm notch at ANY angle!
        r_mult = 1.08 if is_monk else 1.0
        r_cap = arm_r * r_mult
        ua_levels = [
            (y_shld - 0.002,       r_cap * 0.72, [(b_sh, 0.14), (b_ua, 0.86)], 0.04, 0.006),
            (y_shld - 0.018,       r_cap * 0.96, [(b_sh, 0.08), (b_ua, 0.92)], 0.09, 0.003),
            (y_shld - 0.052,       r_cap * (0.95 if is_fem else 0.99), [(b_sh, 0.03), (b_ua, 0.97)], 0.18, 0.0),
            (y_shld - 0.116,       r_cap * (0.91 if is_fem else 0.95), [(b_ua, 1.0)],                0.28, 0.0),
            (y_elbow + 0.060,      r_cap * 0.89, [(b_ua, 0.90), (b_fa, 0.10)], 0.37, 0.0),
            (y_elbow + 0.024,      r_cap * 0.90, [(b_ua, 0.72), (b_fa, 0.28)], 0.44, 0.0),
            (y_elbow + 0.012,      r_cap * 0.85, [(b_ua, 0.64), (b_fa, 0.36)], 0.48, 0.0),
        ]
        ua_rings = []
        for ui, (ay, rad, jw, v_rel, x_inset) in enumerate(ua_levels):
            ax_c = (sx - side * x_inset) if ui <= 1 else arm_pt(ay)
            v_u = v_rel if s_tag == "L" else (0.54 + ((v_rel - 0.04) / 0.44) * 0.42)
            ring = []
            for k in range(n_arm + 1):
                f = k / n_arm
                th = (math.pi * 0.5 if s_tag == "L" else -math.pi * 0.5) + f * math.tau
                u_u = 0.79 + f * 0.20
                px = ax_c + math.sin(th) * rad
                pz = -math.cos(th) * rad * 0.96
                inward = -side * math.sin(th)
                ao_a = 0.99
                if ui <= 2:
                    pit_w = smoothstep(-0.1, 0.85, inward) * max(0.0, 1.0 - ui * 0.28)
                    ao_a = min(ao_a, 1.0 - pit_w * 0.20)
                elif ui == len(ua_levels) - 1:
                    ao_a = min(ao_a, 0.82)
                elif inward > 0.3:
                    ao_a = min(ao_a, 0.92)
                ring.append(((px, ay, pz), (u_u, v_u), jw, ao_a))
            ua_rings.append(ring)
        mb.add_loft("Mat_Shirt", ua_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

        # Anatomical Shoulder Socket Cushion (outward-normal ellipsoid bridging torso clavicle cleanly into deltoid!)
        sh_uv = (0.88, 0.09 if s_tag == "L" else 0.59)
        mb.add_sphere(
            "Mat_Shirt",
            (sx - side * 0.014, y_shld - r_cap * 0.46, 0.0),
            (r_cap * 1.24, r_cap * 0.86, r_cap * 0.94),
            [(b_ch, 0.14), (b_sh, 0.60), (b_ua, 0.26)],
            col_or_ao=0.97,
            uv=sh_uv,
            n_lon=12,
            n_lat=8,
        )

        # (b) Forearm (Mat_Forearm) with natural forearm muscle taper to slim wrist
        fa_levels = [
            (y_elbow + 0.012, arm_r * (1.06 if is_monk else 0.85), [(b_ua, 0.64), (b_fa, 0.36)], 0.82),
            (y_elbow - 0.025, arm_r * (1.12 if is_monk else 0.86), [(b_ua, 0.28), (b_fa, 0.72)], 0.93),
            (y_elbow - 0.085, arm_r * (1.10 if is_monk else 0.80), [(b_fa, 1.0)],                0.98),
            (y_wrist + 0.055, wr_r * (1.42 if is_monk else 1.16),  [(b_fa, 0.90), (b_hd, 0.10)], 0.97),
            (y_wrist + 0.018, wr_r * (1.14 if is_monk else 1.02),  [(b_fa, 0.65), (b_hd, 0.35)], 0.94),
            (y_wrist + 0.002, wr_r * (1.02 if is_monk else 0.96),  [(b_fa, 0.42), (b_hd, 0.58)], 0.88),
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
                ring.append(((ax_c + math.sin(th) * rad, ay, -math.cos(th) * rad * 0.92), (u_f, v_f), jw, ao_f))
            fa_rings.append(ring)
        mb.add_loft("Mat_Forearm", fa_rings, closed_u=False, seam_duplicated=True, cap_start=False, cap_end=True)

        # G1-5: Sleeker, lower-profile Left Wristwatch on HumanoidRig (Mat_Accent) with crisp +2.4..3.2mm zero-clip clearance!
        if spec["has_watch"] and s_tag == "L":
            wy = y_wrist + 0.024
            w_jw = [(b_fa, 0.78), (b_hd, 0.22)]
            def fa_rad_at(y_q: float) -> float:
                t_r = clampf((y_q - (y_wrist + 0.018)) / 0.037, 0.0, 1.0)
                return lerpf(wr_r * 1.02, wr_r * 1.16, t_r)
            strap_rings = []
            for dy_w, extra_r, ao_w in (
                (-0.0062, 0.0022, 0.84),
                (-0.0032, 0.0032, 0.95),
                ( 0.0032, 0.0032, 0.96),
                ( 0.0062, 0.0022, 0.86),
            ):
                y_r = wy + dy_w
                wx_r = arm_pt(y_r)
                r_x = fa_rad_at(y_r) + extra_r
                r_z = fa_rad_at(y_r) * 0.93 + extra_r
                ring = []
                for k in range(16):
                    a = (k / 16.0) * math.tau
                    ring.append(((wx_r + math.sin(a) * r_x, y_r, -math.cos(a) * r_z), (0.5, 0.5), w_jw, ao_w))
                strap_rings.append(ring)
            mb.add_loft("Mat_Accent", strap_rings, closed_u=True, cap_start=True, cap_end=True)
            # Sleek low-profile metallic watch case seated snugly on outer -X wrist
            wx_mid = arm_pt(wy)
            r_mid = fa_rad_at(wy) + 0.0034
            mb.add_sphere("Mat_Accent", (wx_mid - r_mid - 0.0018, wy, -0.001), (0.0038, 0.0122, 0.0122), w_jw, col_or_ao=1.0, n_lon=10, n_lat=6)

        # (c) Sculpted Human Hand (Mat_SkinFace, UV = (0.02, 0.02))
        #     G1-5: Widened 4-finger cluster with 3 clear inter-finger grooves & natural finger-length cascade
        #     (replacing pointed paddle look while preserving EXACT PALM_CENTER_R/L!)
        hx_c = arm_pt(y_wrist)  # exact sx + side * 0.042
        hlen = spec["hand_len"]
        palm_rings = []
        for dy, rx_h, rz_h, x_off, z_off, jw, ao_h, groove, f_cascade in [
            (0.008,        wr_r * 0.86, wr_r * 0.72, 0.0,            0.000, [(b_fa, 0.42), (b_hd, 0.58)], 0.88, 0.00, 0.00),
            (-hlen * 0.16, wr_r * 0.82, wr_r * 1.12, 0.0,           -0.004, [(b_hd, 1.0)],                0.96, 0.00, 0.00),
            (-hlen * 0.40, wr_r * 0.76, wr_r * 1.24, -side * 0.002, -0.009, [(b_hd, 1.0)],                0.97, 0.00, 0.00),
            (-hlen * 0.56, wr_r * 0.72, wr_r * 1.20, -side * 0.003, -0.011, [(b_hd, 0.65), (b_fg, 0.35)], 0.98, 0.10, 0.02),
            (-hlen * 0.75, wr_r * 0.62, wr_r * 1.14, -side * 0.007, -0.010, [(b_hd, 0.18), (b_fg, 0.82)], 0.97, 0.28, 0.06),
            (-hlen * 0.92, wr_r * 0.50, wr_r * 1.02, -side * 0.010, -0.008, [(b_fg, 1.0)],                0.95, 0.34, 0.10),
            (-hlen * 1.01, wr_r * 0.32, wr_r * 0.78, -side * 0.012, -0.006, [(b_fg, 1.0)],                0.93, 0.26, 0.12),
        ]:
            ring = []
            n_hand = 18
            for k in range(n_hand):
                th = (k / n_hand) * math.tau
                st, ct = math.sin(th), math.cos(th)
                in_palm = -side * st
                # 3 crisp inter-finger grooves dividing Index / Middle / Ring / Pinky along Z (ct in [-1..+1])!
                # Groove positions at ct = -0.50, 0.00, +0.50 (3 clear valleys -> 4 rounded finger ridges!)
                g_val = (
                    math.exp(-((ct + 0.50) / 0.13) ** 2)
                    + math.exp(-((ct - 0.00) / 0.13) ** 2)
                    + math.exp(-((ct - 0.50) / 0.13) ** 2)
                )
                f_groove = 1.0 - groove * g_val * (0.45 + 0.55 * abs(st))
                # Natural finger-length arc: middle/index longest (ct~+0.25), pinky shorter (ct~-0.85)
                y_casc = -hlen * f_cascade * (0.30 * math.exp(-((ct - 0.20) / 0.55) ** 2) - 0.65 * max(0.0, -ct - 0.35))
                ao_v = ao_h - max(0.0, in_palm) * 0.08 - groove * g_val * 0.38
                ring.append((
                    (hx_c + x_off + st * rx_h * f_groove, y_wrist + dy + y_casc, z_off - ct * rz_h),
                    SKIN_UV,
                    jw,
                    ao_v,
                ))
            palm_rings.append(ring)
        mb.add_loft("Mat_SkinFace", palm_rings, closed_u=True, cap_start=True, cap_end=True)

        # Distinct sculpted index finger tip silhouette + smooth 3D articulated thumb!
        thumb_rings = []
        for tx_o, ty_o, tz_o, tr_x, tr_z, jw_th, ao_th in [
            (-side * wr_r * 0.22, -hlen * 0.14, -wr_r * 0.78, wr_r * 0.35, wr_r * 0.38, [(b_hd, 1.0)],                0.85),
            (-side * wr_r * 0.42, -hlen * 0.28, -wr_r * 1.10, wr_r * 0.31, wr_r * 0.34, [(b_hd, 0.85), (b_fg, 0.15)], 0.94),
            (-side * wr_r * 0.56, -hlen * 0.43, -wr_r * 1.28, wr_r * 0.27, wr_r * 0.29, [(b_hd, 0.65), (b_fg, 0.35)], 0.97),
            (-side * wr_r * 0.63, -hlen * 0.55, -wr_r * 1.35, wr_r * 0.21, wr_r * 0.23, [(b_hd, 0.50), (b_fg, 0.50)], 0.98),
            (-side * wr_r * 0.60, -hlen * 0.63, -wr_r * 1.30, wr_r * 0.12, wr_r * 0.13, [(b_hd, 0.45), (b_fg, 0.55)], 0.96),
        ]:
            ring = []
            for k in range(10):
                a = (k / 10.0) * math.tau
                ring.append((
                    (hx_c + tx_o + math.cos(a) * tr_x, y_wrist + ty_o + math.sin(a) * tr_x * 0.35, tz_o + math.sin(a) * tr_z),
                    SKIN_UV,
                    jw_th,
                    ao_th,
                ))
            thumb_rings.append(ring)
        mb.add_loft("Mat_SkinFace", thumb_rings, closed_u=True, cap_start=True, cap_end=True)

    # ------------------------------------------------------------------
    # 7. CONTINUOUS SMOOTH-SKINNED LEGS, CALVES & SCULPTED FOOTWEAR (Sole Y = 0.000!)
    #    - Distinct shoe toe box weighted smoothly to ToeL / ToeR!
    #    - Combat boot on Male, graceful ballet flats on Female & Phương Anh,
    #      sneakers on Child, monk cloth shoes on Monk!
    # ------------------------------------------------------------------
    tr, kr, ar = spec["thigh_r"], spec["knee_r"], spec["ankle_r"]
    n_leg = spec["limb_seg"]
    for side, s_tag in ((-1.0, "L"), (1.0, "R")):
        b_th = "Thigh" + s_tag
        b_sh = "Shin" + s_tag
        b_ft = "Foot" + s_tag
        b_to = "Toe" + s_tag
        b_hp = "Hips"
        lx = side * spec["thigh_x"]

        if not is_monk:
            # Top thigh ring sits strictly BELOW y_shirt_bot & tapers cleanly inside pelvis saddle -> ZERO hip protrusion!
            th_levels = [
                (y_thigh + 0.008, tr * 0.88, [(b_hp, 0.58), (b_th, 0.42)], 0.52),
                (y_thigh - 0.045, tr * 0.98, [(b_hp, 0.20), (b_th, 0.80)], 0.64),
                (y_thigh - 0.180, tr * 0.89, [(b_th, 1.0)],                0.76),
                (y_knee + 0.068,  kr * 1.10, [(b_th, 0.86), (b_sh, 0.14)], 0.88),
                (y_knee + 0.008,  kr * 1.02, [(b_th, 0.54), (b_sh, 0.46)], 0.94),
            ]
            th_rings = []
            for ti, (ly, rad, jw, v_l) in enumerate(th_levels):
                lx_r = lx * (0.86 if ti == 0 else (0.96 if ti == 1 else 1.0))
                ring = []
                for k in range(n_leg + 1):
                    f = k / n_leg
                    th = f * math.tau
                    inward = -side * math.sin(th)
                    ao_l = 0.99 - smoothstep(0.15, 0.95, inward) * 0.16
                    if ti == 0:
                        ao_l = min(ao_l, 0.84)
                    elif ti == 4:
                        ao_l = min(ao_l, 0.88 if math.cos(th) < -0.2 else 0.95)
                    ring.append(((lx_r + math.sin(th) * rad, ly, -math.cos(th) * rad * 1.02), (0.56 + f * 0.42, v_l), jw, ao_l))
                th_rings.append(ring)
            mb.add_loft("Mat_Trousers", th_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=False)

        # (b) Shin / Calf (Mat_Shin) — graceful slender ankle on Female & Phương Anh!
        if is_monk:
            sh_levels = [
                (y_ankle + 0.16,  ar * 1.15, [(b_sh, 1.0)],                0.60, 0.84),
                (y_ankle + 0.10,  ar * 1.08, [(b_sh, 1.0)],                0.72, 0.92),
                (y_ankle + 0.045, ar * 1.00, [(b_sh, 0.82), (b_ft, 0.18)], 0.86, 0.95),
                (y_ankle - 0.008, ar * 0.95, [(b_sh, 0.35), (b_ft, 0.65)], 0.96, 0.82),
            ]
        elif is_fem:
            # Extends gracefully down into the ballet flat (y = 0.036m, well inside shoe collar -> ZERO ankle gap!)
            sh_levels = [
                (y_knee + 0.008,  kr * 1.02, [(b_th, 0.54), (b_sh, 0.46)], 0.56, 0.92),
                (y_knee - 0.068,  kr * 1.06, [(b_th, 0.16), (b_sh, 0.84)], 0.66, 0.97),
                (y_ankle + 0.145, ar * 1.24, [(b_sh, 1.0)],                0.78, 0.98),
                (y_ankle + 0.050, ar * 1.02, [(b_sh, 0.85), (b_ft, 0.15)], 0.86, 0.96),
                (y_ankle + 0.002, ar * 0.94, [(b_sh, 0.48), (b_ft, 0.52)], 0.93, 0.93),
                (0.036,           ar * 0.96, [(b_sh, 0.12), (b_ft, 0.88)], 0.99, 0.82),
            ]
        else:
            sh_levels = [
                (y_knee + 0.008,  kr * 1.02, [(b_th, 0.54), (b_sh, 0.46)], 0.56, 0.92),
                (y_knee - 0.060,  kr * 1.06, [(b_th, 0.16), (b_sh, 0.84)], 0.66, 0.96),
                (y_ankle + 0.140, ar * 1.18, [(b_sh, 1.0)],                0.78, 0.98),
                (y_ankle + 0.045, ar * 1.05, [(b_sh, 0.85), (b_ft, 0.15)], 0.88, 0.96),
                (y_ankle + 0.022, ar * 1.12, [(b_sh, 0.68), (b_ft, 0.32)], 0.92, 0.95),
                (y_ankle + 0.010, ar * 0.96, [(b_sh, 0.45), (b_ft, 0.55)], 0.96, 0.82),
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
                    ao_s = min(ao_s, 0.84)
                # Subtle calf muscle contour at back (+Z)
                calf_b = 0.006 * max(0.0, -math.cos(th)) if (y_ankle + 0.10 < ly < y_knee - 0.03) else 0.0
                ring.append(((lx + math.sin(th) * rad, ly, -math.cos(th) * rad * 1.02 + calf_b), (0.56 + f * 0.42, v_s), jw, ao_s))
            sh_rings.append(ring)
        mb.add_loft("Mat_Shin", sh_rings, closed_u=False, seam_duplicated=True, cap_start=is_monk, cap_end=False)

        # (c) Sculpted Footwear (Mat_Shoes) — STRICT flat sole Y = 0.000, distinct sole welt & ToeL/R skinning!
        slen = spec["shoe_len"]
        sw = spec["shoe_w"]
        sh_h = max(0.052, y_ankle)
        z_heel = 0.056
        z_toe = z_heel - slen
        is_flat = (spec["shoe_style"] == "ballet_flat")
        heel_m = 0.86 if is_flat else 1.0
        vamp_m = 0.68 if is_flat else 1.0

        shoe_slices = [
            (z_heel,                sw * 0.38, 0.008, sh_h * 0.88 * heel_m, 0.002, 0.80, [(b_sh, 0.22), (b_ft, 0.78)]),
            (z_heel - slen * 0.10,  sw * 0.48, 0.000, sh_h * 0.98 * heel_m, 0.004, 0.82, [(b_sh, 0.18), (b_ft, 0.82)]),
            (z_heel - slen * 0.26,  sw * 0.48, 0.000, sh_h * 0.84 * heel_m, 0.004, 0.88, [(b_sh, 0.08), (b_ft, 0.92)]),
            (z_heel - slen * 0.45,  sw * 0.45, 0.003, sh_h * 0.66 * vamp_m, 0.003, 0.94, [(b_ft, 1.0)]),
            (z_heel - slen * 0.64,  sw * 0.50, 0.000, sh_h * 0.56 * vamp_m, 0.004, 0.98, [(b_ft, 0.75), (b_to, 0.25)]),
            (z_heel - slen * 0.78,  sw * 0.48, 0.000, sh_h * 0.46 * vamp_m, 0.004, 0.99, [(b_ft, 0.28), (b_to, 0.72)]),
            (z_heel - slen * 0.90,  sw * 0.40, 0.001, sh_h * 0.36 * vamp_m, 0.003, 0.98, [(b_to, 1.0)]),
            (z_heel - slen * 0.96,  sw * 0.30, 0.004, sh_h * 0.28 * vamp_m, 0.002, 0.96, [(b_to, 1.0)]),
            (z_toe,                 sw * 0.18, 0.009, sh_h * 0.20 * vamp_m, 0.001, 0.94, [(b_to, 1.0)]),
        ]
        shoe_rings = []
        n_shseg = spec["shoe_seg"]
        for sz, rx_s, y_bot, y_top, welt_lip, top_ao, jw in shoe_slices:
            ymid = (y_bot + y_top) * 0.5
            ry_s = max(0.006, (y_top - y_bot) * 0.5)
            ring = []
            for k in range(n_shseg):
                a = (k / n_shseg) * math.tau
                ca, sa = math.cos(a), math.sin(a)
                if sa < -0.45:
                    py = y_bot
                    rx_here = rx_s + welt_lip
                    ao_sh = 0.80
                elif sa < -0.15:
                    t_wall = (sa + 0.45) / 0.30
                    py = y_bot + t_wall * min(0.016 if not is_flat else 0.010, ry_s * 0.48)
                    rx_here = rx_s + welt_lip * (1.0 - t_wall * 0.35)
                    ao_sh = 0.80 + t_wall * 0.08
                else:
                    py = ymid + sa * ry_s
                    rx_here = rx_s
                    ao_sh = top_ao if sa > 0.65 else 0.95
                px = lx + ca * rx_here
                ring.append(((px, py, sz), (0.5, 0.5), jw, ao_sh))
            shoe_rings.append(ring)
        mb.add_loft("Mat_Shoes", shoe_rings, closed_u=True, cap_start=True, cap_end=True)

    mesh_obj = mb.build_object(arm_obj)
    mesh_obj.data.name = spec["mesh_name"]

    meta = {
        "filename": spec["filename"],
        "variant": variant,
        "head_pivot_offset": [
            round(wp["HairFlow"][0] - wp["Head"][0], 4),
            round(wp["HairFlow"][1] - wp["Head"][1], 4),
            round(wp["HairFlow"][2] - wp["Head"][2], 4),
        ],
        "hips_pivot_offset": [
            round(wp["SkirtFlow"][0] - wp["Hips"][0], 4),
            round(wp["SkirtFlow"][1] - wp["Hips"][1], 4),
            round(wp["SkirtFlow"][2] - wp["Hips"][2], 4),
        ],
        "wp": wp,
    }
    return arm_obj, mesh_obj, meta


# ==============================================================================
# CANONICAL 25-BONE GLB EXPORTER (BLENDER 5.3.0 EXPORT + EXACT JOINT ORDER 0..24)
# ==============================================================================
def canonicalize_glb_skin_order(glb_path: Path) -> dict:
    """
    Blender 5.3.0 exports glTF skin joints in DFS hierarchy order, which places
    ShoulderL/R before UpperArmL/R. This exact post-pass preserves 100% of Blender's
    exported geometry/normals/UVs/colors/transforms while canonicalizing skins[0].joints,
    inverseBindMatrices, and JOINTS_0 indices to exact 0..24 BONE_NAMES_25 order.
    """
    raw = glb_path.read_bytes()
    magic, ver, _tot = struct.unpack_from("<4sII", raw, 0)
    assert magic == b"glTF" and ver == 2, f"Invalid GLB: {glb_path}"
    jlen, jtype = struct.unpack_from("<II", raw, 12)
    gltf = json.loads(raw[20:20 + jlen].decode("utf-8"))
    blen, btype = struct.unpack_from("<II", raw, 20 + jlen)
    bin_buf = bytearray(raw[28 + jlen:28 + jlen + blen])

    nodes = gltf["nodes"]
    skin = gltf["skins"][0]
    old_joints = list(skin["joints"])
    old_names = [nodes[ni]["name"] for ni in old_joints]

    name_to_old_ji = {name: i for i, name in enumerate(old_names)}
    name_to_node = {nodes[ni]["name"]: ni for ni in old_joints}
    for b in BONE_NAMES_25:
        if b not in name_to_node:
            raise RuntimeError(f"Missing bone '{b}' in exported GLB {glb_path.name}! Found: {old_names}")

    # Build new joint list & mapping old_ji -> new_ji
    new_joints = [name_to_node[b] for b in BONE_NAMES_25]
    old_to_new = {name_to_old_ji[b]: new_i for new_i, b in enumerate(BONE_NAMES_25)}
    skin["joints"] = new_joints
    skin["skeleton"] = name_to_node["Hips"]

    # Permute inverseBindMatrices (25 x 16 float32 = 64 bytes each)
    ibm_acc = gltf["accessors"][skin["inverseBindMatrices"]]
    ibm_bv = gltf["bufferViews"][ibm_acc["bufferView"]]
    ibm_off = ibm_bv.get("byteOffset", 0) + ibm_acc.get("byteOffset", 0)
    old_ibm = [bin_buf[ibm_off + i * 64:ibm_off + (i + 1) * 64] for i in range(len(old_joints))]
    for new_i, b in enumerate(BONE_NAMES_25):
        src = old_ibm[name_to_old_ji[b]]
        bin_buf[ibm_off + new_i * 64:ibm_off + (new_i + 1) * 64] = src

    # Remap JOINTS_0 in every primitive
    for mesh in gltf.get("meshes", []):
        for prim in mesh.get("primitives", []):
            j_acc_idx = prim["attributes"].get("JOINTS_0")
            if j_acc_idx is None:
                continue
            acc = gltf["accessors"][j_acc_idx]
            bv = gltf["bufferViews"][acc["bufferView"]]
            off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
            stride = bv.get("byteStride", 0)
            ct = acc["componentType"]
            count = acc["count"]
            if ct == 5121:  # UNSIGNED_BYTE
                elem_sz = 4
                step = stride if stride else elem_sz
                for vi in range(count):
                    p = off + vi * step
                    for c in range(4):
                        bin_buf[p + c] = old_to_new[bin_buf[p + c]]
            elif ct == 5123:  # UNSIGNED_SHORT
                elem_sz = 8
                step = stride if stride else elem_sz
                for vi in range(count):
                    p = off + vi * step
                    vals = struct.unpack_from("<4H", bin_buf, p)
                    mapped = tuple(old_to_new[v] for v in vals)
                    struct.pack_into("<4H", bin_buf, p, *mapped)
            else:
                raise RuntimeError(f"Unsupported JOINTS_0 componentType {ct}")

    # Re-pack GLB cleanly
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    out = bytearray()
    out.extend(struct.pack("<4sII", b"glTF", 2, total_len))
    out.extend(struct.pack("<II", len(json_bytes), 0x4E4F534A))
    out.extend(json_bytes)
    out.extend(struct.pack("<II", len(bin_buf), 0x004E4942))
    out.extend(bin_buf)
    glb_path.write_bytes(bytes(out))

    # Extract verified metrics from final GLB
    return inspect_glb_metrics(glb_path)


def inspect_glb_metrics(glb_path: Path) -> dict:
    raw = glb_path.read_bytes()
    jlen, _ = struct.unpack_from("<II", raw, 12)
    gltf = json.loads(raw[20:20 + jlen].decode("utf-8"))
    nodes = gltf.get("nodes", [])
    mesh = gltf["meshes"][0]
    surfaces = [gltf["materials"][p["material"]]["name"] for p in mesh["primitives"]]
    double_sided_flags = [bool(gltf["materials"][p["material"]].get("doubleSided", False)) for p in mesh["primitives"]]
    verts = 0
    tris = 0
    mins = [1e9, 1e9, 1e9]
    maxs = [-1e9, -1e9, -1e9]
    has_color = True
    for p in mesh["primitives"]:
        ap = gltf["accessors"][p["attributes"]["POSITION"]]
        verts += ap["count"]
        tris += gltf["accessors"][p["indices"]]["count"] // 3
        for k in range(3):
            mins[k] = min(mins[k], ap["min"][k])
            maxs[k] = max(maxs[k], ap["max"][k])
        if "COLOR_0" not in p["attributes"]:
            has_color = False
    bones = []
    if gltf.get("skins"):
        bones = [nodes[j]["name"] for j in gltf["skins"][0]["joints"]]
    return {
        "file": glb_path.name,
        "bytes": len(raw),
        "verts": verts,
        "tris": tris,
        "min": [round(v, 4) for v in mins],
        "max": [round(v, 4) for v in maxs],
        "height_m": round(maxs[1] - mins[1], 4),
        "surfaces": surfaces,
        "double_sided": double_sided_flags,
        "bone_names": bones,
        "has_color_0": has_color,
    }


def export_active_glb(out_path: Path, is_rig: bool) -> dict:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        export_yup=True,
        export_normals=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_skins=is_rig,
        export_all_influences=False,
        export_influence_nb=4,
        export_def_bones=False,
        export_animations=False,
    )
    if is_rig:
        return canonicalize_glb_skin_order(out_path)
    return inspect_glb_metrics(out_path)


# ==============================================================================
# 9 DETACHED 1-DC 3D ACCESSORIES (assets/models/characters/*.glb)
# Calibrated directly against HumanoidPhuongAnh.glb & HumanoidRig.glb
# ==============================================================================
def build_accessory_mesh(acc_key: str) -> Tuple[bpy.types.Object, dict]:
    pa = get_variant_spec("phuong_anh")
    pa_wp = compute_world_bone_positions(pa)
    male = get_variant_spec("male_adult")
    male_wp = compute_world_bone_positions(male)

    # Offsets for Phương Anh bone spaces
    pa_head_y = pa_wp["Head"][1]
    pa_hcy_rel_head = pa["head_ry"] * 0.86  # ~0.0937m above Head bone origin
    pa_hf_rel_head = (
        pa_wp["HairFlow"][0] - pa_wp["Head"][0],
        pa_wp["HairFlow"][1] - pa_wp["Head"][1],
        pa_wp["HairFlow"][2] - pa_wp["Head"][2],
    )  # (0, +0.1046, +0.015)
    pa_sf_rel_hips = (
        pa_wp["SkirtFlow"][0] - pa_wp["Hips"][0],
        pa_wp["SkirtFlow"][1] - pa_wp["Hips"][1],
        pa_wp["SkirtFlow"][2] - pa_wp["Hips"][2],
    )  # (0, +0.045, 0)

    if acc_key == "Hair_PhuongAnh_Flowing":
        # G1-1: Pivot = Head bone origin (crown cap + parted bangs + 2 cheek/temple locks + pearl hairpin ONLY!)
        # Separating crown from Hair_PhuongAnh_FlowTail (on HairFlow) ensures crown NEVER detaches during wind sway!
        mb = BlenderMeshBuilder("Hair_PhuongAnh_Flowing", ["Mat_Hair_PhuongAnh"], double_sided=False)
        MAT_INFO["Mat_Hair_PhuongAnh"] = ((1.0, 1.0, 1.0, 1.0), 0.72, 0.02)

        hcy = pa_hcy_rel_head
        hcz = 0.0
        hrx, hry, hrz = pa["head_rx"], pa["head_ry"], pa["head_rz"]

        c_root = (0.058, 0.042, 0.036, 1.0)
        c_mid  = (0.095, 0.068, 0.056, 1.0)
        c_hi   = (0.135, 0.098, 0.080, 1.0)
        c_tip  = (0.068, 0.050, 0.042, 1.0)
        c_gold = (0.94, 0.78, 0.34, 1.0)
        c_pearl = (0.98, 0.96, 0.92, 1.0)

        # 1. Lush matte parted crown cap (>=5mm outside base Mat_Hair cap, textured strand relief & soft part!)
        cap_rings = []
        for li in range(10):
            frac = li / 9.0
            ring = []
            for si in range(28):
                theta = (si / 28.0) * math.tau
                st, ct = math.sin(theta), math.cos(theta)
                th_s = theta if theta <= math.pi else (theta - math.tau)
                # Graceful asymmetric parted bangs hairline LOWER & FURTHER FORWARD than base cap (zero dark stripe!)
                min_phi = 0.34 * max(0.0, ct) ** 1.28 - 0.44 * max(0.0, -ct) + 0.02 * (1.0 - abs(ct))
                if ct > 0.08:
                    min_phi += 0.085 * math.exp(-((th_s + 0.24) / 0.22) ** 2)
                    min_phi -= 0.095 * math.exp(-((th_s - 0.46) / 0.38) ** 2)
                    min_phi -= 0.075 * math.exp(-((th_s + 0.64) / 0.34) ** 2)
                phi = min_phi + frac * (math.pi * 0.495 - min_phi)
                cp, sp = math.cos(phi), math.sin(phi)
                part_groove = 0.018 * math.exp(-((th_s + 0.24) / 0.11) ** 2) * smoothstep(0.12, 0.75, frac) * max(0.0, ct + 0.4)
                strand_var = 1.0 + 0.010 * math.sin(theta * 18.0 + frac * 3.0) * math.sin(frac * math.pi)
                puff = (1.102 - part_groove) * strand_var
                px = st * cp * hrx * puff
                py = hcy + sp * hry * (puff + 0.036 * max(0.0, sp))
                pz = hcz - ct * cp * hrz * (puff + (0.036 if ct < -0.2 else 0.022))
                shn = math.exp(-((frac - 0.62) / 0.24) ** 2) * (1.0 - part_groove * 18.0)
                col = tuple(lerpf(c_mid[k], c_hi[k], clampf(shn * 0.45, 0.0, 0.5)) for k in range(3)) + (1.0,)
                ring.append(((px, py, pz), (si / 28.0, 1.0 - frac), [], col))
            cap_rings.append(ring)
        mb.add_loft("Mat_Hair_PhuongAnh", cap_rings, closed_u=True, cap_start=True, cap_end=True)

        # 2. Soft Cheek-Framing Temple Locks (roots tucked invisibly inside crown dome, gentle S-wave & tapered tips!)
        for side_s in (-1.0, 1.0):
            b_rows, b_cols = 12, 5
            bg_o, bg_i = [], []
            for ri in range(b_rows):
                f = ri / (b_rows - 1)
                t_emerge = smoothstep(0.0, 0.28, f)
                wave_x = side_s * (0.0055 * math.sin(f * math.pi * 1.4) * smoothstep(0.18, 0.55, f))
                wave_z = 0.0075 * math.sin(f * math.pi * 2.1) * smoothstep(0.22, 0.60, f)
                cy = lerpf(hcy + hry * 0.46, hcy - hry * 1.44, f ** 1.08)
                sp_dome = clampf((cy - hcy) / max(1e-4, hry), -0.95, 0.95)
                cp_dome = math.sqrt(max(0.05, 1.0 - sp_dome * sp_dome))
                dome_r_x = hrx * cp_dome * 1.06
                cx_tucked = side_s * (dome_r_x * 0.85)
                cx_draped = side_s * lerpf(hrx * 1.045, hrx * 0.98, smoothstep(0.28, 1.0, f)) + wave_x
                cx = lerpf(cx_tucked, cx_draped, t_emerge)
                cz_tucked = hcz - hrz * cp_dome * 0.44
                cz_draped = hcz + lerpf(-hrz * 0.36, -hrz * 0.02, smoothstep(0.22, 0.92, f)) + wave_z
                cz = lerpf(cz_tucked, cz_draped, t_emerge)

                w_rib = (0.006 + 0.014 * math.sin(f * math.pi * 0.85)) * (1.0 - 0.78 * (f ** 2.3))
                thk_r = lerpf(0.0032, 0.0052, math.sin(f * math.pi * 0.65)) * (1.0 - 0.55 * (f ** 2.0))

                row_o, row_i = [], []
                for ci in range(b_cols):
                    u = ci / (b_cols - 1)
                    du = (u - 0.5) * 2.0
                    bulge = (1.0 - du * du) * lerpf(0.0018, 0.0042, t_emerge)
                    ox = cx + side_s * bulge
                    oy = cy
                    oz = cz + du * w_rib
                    pi_x = ox - side_s * thk_r
                    pi_z = oz + thk_r * 0.20
                    col_b = c_hi if (0.18 < f < 0.48) else (c_mid if f < 0.78 else c_tip)
                    row_o.append(((ox, oy, oz), (u, f), [], col_b))
                    row_i.append(((pi_x, oy, pi_z), (u, f), [], c_root))
                bg_o.append(row_o)
                bg_i.append(row_i)
            mb.add_solid_sheet("Mat_Hair_PhuongAnh", bg_o, bg_i, smooth=True)

        # 3. Delicate Gold-and-Pearl Hairpin nestled TANGENT & FLUSH against right temple crown!
        th_p, phi_p = 1.08, 0.28
        cp_p, sp_p = math.cos(phi_p), math.sin(phi_p)
        pin_x = math.sin(th_p) * cp_p * hrx * 1.108
        pin_y = hcy + sp_p * hry * 1.108
        pin_z = hcz - math.cos(th_p) * cp_p * hrz * 1.108
        mb.add_box("Mat_Hair_PhuongAnh", (pin_x, pin_y, pin_z), (0.004, 0.0055, 0.030), [], col_or_ao=c_gold, rot_xyz=(0.12, -0.48, -0.24))
        for pi_off in (-0.0085, 0.0, 0.0085):
            mb.add_sphere("Mat_Hair_PhuongAnh", (pin_x + 0.0022, pin_y + pi_off * 0.10, pin_z + pi_off), (0.0036, 0.0036, 0.0036), [], col_or_ao=c_pearl, n_lon=8, n_lat=6)

        obj = mb.build_object()
        return obj, {"attach_bone": "Head", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Hair_PhuongAnh_FlowTail":
        # G1-1 NEW: Detached flowing wavy back hair tail ONLY! Attached to HairFlow bone for silky v9.0.0 wind sway!
        mb = BlenderMeshBuilder("Hair_PhuongAnh_FlowTail", ["Mat_Hair_FlowTail"], double_sided=False)
        MAT_INFO["Mat_Hair_FlowTail"] = ((1.0, 1.0, 1.0, 1.0), 0.72, 0.02)

        hcy = pa_hcy_rel_head - pa_hf_rel_head[1]
        hcz = -pa_hf_rel_head[2]
        hrx, hry, hrz = pa["head_rx"], pa["head_ry"], pa["head_rz"]

        c_root = (0.058, 0.042, 0.036, 1.0)
        c_mid  = (0.095, 0.068, 0.056, 1.0)
        c_hi   = (0.135, 0.098, 0.080, 1.0)
        c_tip  = (0.068, 0.050, 0.042, 1.0)

        # Softer, fuller, romantic layered wavy back curtain tucked smoothly inside crown dome at top,
        # flattening gently into a natural draped curtain behind upper back with ZERO shoulder/torso clipping!
        rows, cols = 15, 20
        grid_o, grid_i = [], []
        ang_span = 1.14
        for ri in range(rows):
            f = ri / (rows - 1)
            y_base = (hcy + hry * 0.56) * (1.0 - f) + (hcy - 0.370) * f
            # Top root smoothly tucks inside Hair_PhuongAnh_Flowing crown dome so wind tilt up to +-12 deg never exposes a gap!
            crown_tuck = 1.0 - 0.16 * ((1.0 - smoothstep(0.0, 0.22, f)) ** 1.5)
            t_drape = smoothstep(0.14, 0.48, f)
            # Uniform backward drape so even outer curtain edges clear shoulder blades (+12mm+) while hugging the back naturally!
            back_shift = 0.056 * t_drape + 0.012 * (f ** 1.35)
            # Soft romantic cascading S-waves!
            wave_z = 0.013 * math.sin(f * math.pi * 2.8) * smoothstep(0.20, 0.68, f)
            wave_x_soft = 0.0075 * math.sin(f * math.pi * 2.2) * smoothstep(0.25, 0.75, f)
            flare_x = (1.10 + 0.34 * math.sin(f * math.pi * 0.74) - 0.16 * (f ** 2.1)) * crown_tuck
            rz_base = (hrz * 1.10) * crown_tuck + 0.020 * t_drape + wave_z
            thk = lerpf(0.014, 0.0085, f) + 0.007 * math.sin(f * math.pi)
            row_o, row_i = [], []
            for ci in range(cols):
                u = ci / (cols - 1)
                ang = lerpf(-ang_span, ang_span, u)  # 0 = center back (+Z)
                sa, ca = math.sin(ang), math.cos(ang)
                side_t = abs(ang) / ang_span
                # Flatten cylindrical head wrap into a gentle convex curtain as hair clears the nape onto the back!
                ca_eff = lerpf(ca, 0.72 + 0.28 * ca, t_drape)
                # Soft feathered U-layered bottom hem
                y_here = y_base + 0.105 * (side_t ** 1.65) * (f ** 1.05) + 0.008 * math.cos(u * math.pi * 8.0) * (f ** 1.5)
                lock_wave = 0.007 * math.cos(u * math.pi * 10.0 + f * 1.8) * math.sin(f * math.pi)
                rx_o = hrx * flare_x + lock_wave
                z_o = hcz + ca_eff * rz_base + back_shift + lock_wave
                z_i = z_o - thk * 0.88
                x_o = sa * rx_o + wave_x_soft * (1.0 - side_t * 0.4)
                x_i = sa * max(0.048, rx_o - thk * (1.0 - 0.55 * ca_eff)) + wave_x_soft * (1.0 - side_t * 0.4)
                sheen = math.exp(-((f - 0.36) / 0.22) ** 2) * (0.55 + 0.45 * math.cos(u * math.pi * 10.0 + f * 1.8))
                col_o = tuple(lerpf(lerpf(c_root[k], c_mid[k], smoothstep(0.0, 0.40, f)), c_hi[k], sheen * 0.45) for k in range(3)) + (1.0,)
                if f > 0.78:
                    t_tip = smoothstep(0.78, 1.0, f)
                    col_o = tuple(lerpf(col_o[k], c_tip[k], t_tip * 0.50) for k in range(3)) + (1.0,)
                row_o.append(((x_o, y_here, z_o), (u, f), [], col_o))
                row_i.append(((x_i, y_here, z_i), (u, f), [], c_root))
            grid_o.append(row_o)
            grid_i.append(row_i)
        mb.add_solid_sheet("Mat_Hair_FlowTail", grid_o, grid_i, smooth=True)

        obj = mb.build_object()
        return obj, {"attach_bone": "HairFlow", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Hair_PhuongAnh_UpdoBun":
        # Pivot = Head bone origin — matte natural updo crown (>=5mm outside base cap!) + coiled high bun + pearl clip!
        mb = BlenderMeshBuilder("Hair_PhuongAnh_UpdoBun", ["Mat_Hair_Updo"], double_sided=False)
        MAT_INFO["Mat_Hair_Updo"] = ((1.0, 1.0, 1.0, 1.0), 0.72, 0.02)

        hcy = pa_hcy_rel_head
        hrx, hry, hrz = pa["head_rx"], pa["head_ry"], pa["head_rz"]
        c_root = (0.058, 0.042, 0.036, 1.0)
        c_mid  = (0.095, 0.068, 0.056, 1.0)
        c_hi   = (0.135, 0.098, 0.080, 1.0)
        c_clip = (0.90, 0.72, 0.26, 1.0)
        c_pearl = (0.98, 0.96, 0.92, 1.0)

        # 1. Cohesive matte swept-back updo scalp shell strictly outside base Mat_Hair cap across forehead & crown!
        cap_rings = []
        for li in range(9):
            frac = li / 8.0
            ring = []
            for si in range(28):
                theta = (si / 28.0) * math.tau
                st, ct = math.sin(theta), math.cos(theta)
                th_s = theta if theta <= math.pi else (theta - math.tau)
                min_phi = 0.35 * max(0.0, ct) ** 1.28 - 0.42 * max(0.0, -ct) + 0.04 * (1.0 - abs(ct))
                if ct > 0.08:
                    min_phi += 0.065 * math.exp(-((th_s + 0.22) / 0.24) ** 2)
                    min_phi -= 0.070 * math.exp(-((th_s - 0.48) / 0.36) ** 2)
                phi = min_phi + frac * (math.pi * 0.495 - min_phi)
                cp, sp = math.cos(phi), math.sin(phi)
                strand_var = 1.0 + 0.009 * math.sin(theta * 18.0 + frac * 2.5) * math.sin(frac * math.pi)
                puff = 1.100 * strand_var
                sweep = 1.0 + 0.042 * max(0.0, -ct) * math.sin(frac * math.pi)
                px = st * cp * hrx * puff
                py = hcy + sp * hry * (puff + 0.030 * max(0.0, sp))
                pz = -ct * cp * hrz * (puff + (0.018 if ct > 0.0 else 0.0)) * sweep
                shn = math.exp(-((frac - 0.62) / 0.24) ** 2)
                col = tuple(lerpf(c_mid[k], c_hi[k], shn * 0.42) for k in range(3)) + (1.0,)
                ring.append(((px, py, pz), (si / 28.0, 1.0 - frac), [], col))
            cap_rings.append(ring)
        mb.add_loft("Mat_Hair_Updo", cap_rings, closed_u=True, cap_start=True, cap_end=True)

        # 2. Sculpted coiled high Vietnamese chignon bun seated cleanly at upper-back crown!
        bun_cy, bun_cz = hcy + hry * 0.68, hrz * 0.88
        mb.add_sphere("Mat_Hair_Updo", (0.0, bun_cy + 0.008, bun_cz + 0.012), (0.046, 0.040, 0.038), [], col_or_ao=c_mid, n_lon=16, n_lat=10)
        coil_pts = []
        n_coil = 24
        for i in range(n_coil):
            t = i / n_coil
            ang = t * math.tau * 2.0
            r_c = lerpf(0.044, 0.016, t)
            px = math.cos(ang) * r_c
            py = bun_cy + math.sin(ang) * r_c * 0.72 + t * 0.018
            pz = bun_cz + t * 0.028 + math.sin(ang) * 0.006
            col = c_hi if (i % 4 == 1) else c_mid
            coil_pts.append(((px, py, pz), lerpf(0.017, 0.011, t), col))
        mb.add_tube("Mat_Hair_Updo", coil_pts, [], n_seg=8)

        # 3. Elegant arched gold-and-pearl hair clip cradling base of bun!
        clip_pts = []
        for i in range(9):
            a = lerpf(-0.92, 0.92, i / 8.0)
            clip_pts.append(((math.sin(a) * 0.048, bun_cy - 0.026 + math.cos(a) * 0.010, bun_cz + 0.018 + math.cos(a) * 0.022), 0.0052, c_clip))
        mb.add_tube("Mat_Hair_Updo", clip_pts, [], n_seg=6)
        for px_p in (-0.018, 0.0, 0.018):
            mb.add_sphere("Mat_Hair_Updo", (px_p, bun_cy - 0.018, bun_cz + 0.042), (0.0052, 0.0052, 0.0052), [], col_or_ao=c_pearl, n_lon=8, n_lat=6)

        obj = mb.build_object()
        return obj, {"attach_bone": "Head", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key in ("Gear_AoDai_PhuongAnh", "Gear_AoDai_PhuongAnh_Back"):
        # HF10 P0-3: Split Áo Dài into Front Panel (SkirtFlow, drapes over lap when seated)
        # & Back Panel (Hips, hangs softly behind chair backrest without clipping calves!), BOTH doubleSided!
        is_back = (acc_key == "Gear_AoDai_PhuongAnh_Back")
        mat_name = "Mat_AoDai_Back" if is_back else "Mat_AoDai_Panels"
        mb = BlenderMeshBuilder(acc_key, [mat_name], double_sided=True)
        MAT_INFO[mat_name] = ((1.0, 1.0, 1.0, 1.0), 0.62, 0.02)

        hip_rx, hip_rz = pa["hip_rx"], pa["hip_rz"]
        waist_rx, waist_rz = pa["waist_rx"], pa["waist_rz"]
        rows, cols = 12, 12
        # Back panel attaches to Hips (0.045m below SkirtFlow), so shift Y by +pa_sf_rel_hips[1] for exact waist/hem alignment!
        y_off = pa_sf_rel_hips[1] if is_back else 0.0
        top_y = 0.028 + y_off
        bot_y = -0.575 + y_off
        z_sign = 1.0 if is_back else -1.0  # -1 = front floral silk (-Z), +1 = back blush silk (+Z)

        grid_o, grid_i = [], []
        for ri in range(rows):
            f = ri / (rows - 1)
            t_waist = smoothstep(0.0, 0.20, f)
            hip_bulge = math.exp(-((f - 0.20) / 0.16) ** 2)
            w_half = lerpf(waist_rx * 0.82, hip_rx * 1.15, smoothstep(0.0, 0.95, f)) + hip_bulge * 0.015
            # Row 0 tucks strictly INSIDE the torso waist silhouette so there is ZERO flat horizontal pasted-on ledge!
            z_waist_tuck = waist_rz * 0.90
            z_hip_drape = lerpf(waist_rz + 0.008, hip_rz + 0.026, smoothstep(0.08, 1.0, f)) + hip_bulge * 0.012
            z_base = lerpf(z_waist_tuck, z_hip_drape, t_waist)
            thk = lerpf(0.0028, 0.0040, t_waist)
            row_o, row_i = [], []
            for ci in range(cols):
                u = ci / (cols - 1)
                a = (u - 0.5) * 2.0  # -1..+1
                # Curved organic upper waist arch (rises gently at center, curves down cleanly into side slits!)
                top_curve = (0.018 * (1.0 - a * a) - 0.022 * (a * a)) * (1.0 - smoothstep(0.0, 0.35, f))
                # Subtle graceful curved silk hem at bottom
                bot_curve = 0.006 * (a * a) * smoothstep(0.65, 1.0, f)
                y_h = lerpf(top_y, bot_y, f) + top_curve + bot_curve
                # Smooth wrap curving organically around hips & legs + soft vertical silk drapery ripples!
                arch = (1.0 - a * a) * lerpf(0.022, 0.018, f)
                ripple = 0.0055 * math.cos(a * math.pi * 2.5) * (f ** 1.35)
                px = a * w_half
                pz_o = z_sign * (z_base + arch + ripple)
                pz_i = z_sign * (z_base + arch + ripple - thk)
                ao = lerpf(0.94, 0.99, smoothstep(0.0, 0.20, f)) - max(0.0, -math.cos(a * math.pi * 2.5)) * 0.04 * f
                if not is_back:
                    u_uv = 0.22 + u * 0.34
                    v_uv = 0.54 + f * 0.44
                else:
                    u_uv = 0.58 + u * 0.16
                    v_uv = 0.25 + f * 0.68
                row_o.append(((px, y_h, pz_o), (u_uv, v_uv), [], ao))
                row_i.append(((px, y_h, pz_i), (u_uv, v_uv), [], ao * 0.90))
            grid_o.append(row_o)
            grid_i.append(row_i)
        mb.add_solid_sheet(mat_name, grid_o, grid_i, smooth=True)

        obj = mb.build_object()
        attach_b = "Hips" if is_back else "SkirtFlow"
        return obj, {"attach_bone": attach_b, "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Gear_MidiDress_PhuongAnh":
        # Pivot = SkirtFlow bone origin (waist!) — tucked cleanly into midi dress waist sash, mapped to outfit_pa_island_midi.png!
        # HF10 P0-3: double_sided=True so low-angle views never expose hollow culled hem!
        mb = BlenderMeshBuilder("Gear_MidiDress_PhuongAnh", ["Mat_Midi_Skirt"], double_sided=True)
        MAT_INFO["Mat_Midi_Skirt"] = ((1.0, 1.0, 1.0, 1.0), 0.72, 0.00)

        hip_rx, hip_rz = pa["hip_rx"], pa["hip_rz"]
        waist_rx, waist_rz = pa["waist_rx"], pa["waist_rz"]
        c_hi = (0.99, 0.99, 1.00, 1.0)
        c_sh = (0.84, 0.86, 0.89, 1.0)

        top_y = 0.044
        bot_y = -0.445
        n_seg = 28
        # Maps v in [0.71..0.985] onto pleated sky-blue skirt + cream hem trim of outfit_pa_island_midi.png!
        levels = [
            (top_y,          waist_rx * 1.03, waist_rz * 1.04, 0.000, c_hi, 0.720),
            (top_y - 0.045,  hip_rx * 1.04,   hip_rz * 1.06,   0.004, c_hi, 0.760),
            (top_y - 0.120,  hip_rx * 1.15,   hip_rz * 1.18,   0.008, c_hi, 0.810),
            (top_y - 0.220,  hip_rx * 1.28,   hip_rz * 1.32,   0.011, c_hi, 0.865),
            (top_y - 0.335,  hip_rx * 1.40,   hip_rz * 1.46,   0.014, c_hi, 0.920),
            (bot_y + 0.022,  hip_rx * 1.47,   hip_rz * 1.53,   0.015, c_hi, 0.955),
            (bot_y,          hip_rx * 1.49,   hip_rz * 1.55,   0.015, c_hi, 0.982),
            # Inner tucked return hem (watertight from low angles)
            (bot_y + 0.012,  hip_rx * 1.43,   hip_rz * 1.49,   0.010, c_sh, 0.950),
            (top_y - 0.140,  hip_rx * 1.08,   hip_rz * 1.10,   0.002, c_sh, 0.800),
        ]
        rings = []
        for ly, rx, rz, pamp, col_b, v_uv in levels:
            ring = []
            for si in range(n_seg + 1):
                f = si / n_seg
                th = f * math.tau
                pleat = math.sin(th * 10.0)
                r_mod = 1.0 + (pamp / max(0.08, rx)) * pleat
                px = math.sin(th) * rx * r_mod
                pz = -math.cos(th) * rz * r_mod
                ao = 0.97 - max(0.0, -pleat) * 0.09
                col = tuple(col_b[k] * ao for k in range(3)) + (1.0,)
                ring.append(((px, ly, pz), (0.02 + f * 0.72, v_uv), [], col))
            rings.append(ring)
        mb.add_loft("Mat_Midi_Skirt", rings, closed_u=False, seam_duplicated=True, cap_start=False, cap_end=False)

        obj = mb.build_object()
        return obj, {"attach_bone": "SkirtFlow", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Gear_KitchenApron_PhuongAnh":
        # Pivot = Chest bone origin on Phương Anh!
        # UVs aligned 1:1 with prop_pa_apron_tex.png (cream trim top/bottom, bib flower, waist band, floral pocket!)
        mb = BlenderMeshBuilder("Gear_KitchenApron_PhuongAnh", ["Mat_Kitchen_Apron"], double_sided=False)
        MAT_INFO["Mat_Kitchen_Apron"] = ((1.0, 1.0, 1.0, 1.0), 0.78, 0.00)

        chest_rx, chest_rz = pa["chest_rx"], pa["chest_rz"] * 1.14
        waist_rx, waist_rz = pa["waist_rx"], pa["waist_rz"]
        hip_rx, hip_rz = pa["hip_rx"], pa["hip_rz"]
        neck_dy = pa["neck_dy"]
        neck_r = pa["neck_r"]
        y_waist_rel = -(pa["chest_dy"] + pa["spine_dy"] * 0.28)
        y_hips_rel = -(pa["chest_dy"] + pa["spine_dy"])

        c_sage = (0.99, 0.99, 0.99, 1.0)
        c_shade = (0.87, 0.89, 0.88, 1.0)
        SAGE_UV = (0.14, 0.22)  # Pure woven sage linen corner of prop_pa_apron_tex.png!

        # 1. Contoured front bib + skirt (solid cloth sheet) with waist mapped right to v = 0.465!
        rows, cols = 13, 10
        grid_o, grid_i = [], []
        y_top_bib = 0.118
        y_bot_apr = y_hips_rel - 0.365
        for ri in range(rows):
            f = ri / (rows - 1)
            y_h = lerpf(y_top_bib, y_bot_apr, f)
            if y_h >= y_waist_rel:
                tw = smoothstep(y_top_bib, y_waist_rel, y_h)
                t_lin = (y_top_bib - y_h) / max(1e-4, y_top_bib - y_waist_rel)
                v_tex = lerpf(0.008, 0.465, t_lin)
                w_half = lerpf(0.084, waist_rx * 1.08, tw)
                bust_b = math.exp(-((y_h - 0.030) / 0.075) ** 2) * 0.018
                z_front = lerpf(chest_rz + 0.006, waist_rz + 0.015, tw) + bust_b
            else:
                ts = smoothstep(y_waist_rel, y_bot_apr, y_h)
                t_lin = (y_waist_rel - y_h) / max(1e-4, y_waist_rel - y_bot_apr)
                v_tex = lerpf(0.465, 0.992, t_lin)
                w_half = lerpf(waist_rx * 1.12, hip_rx * 1.24, ts)
                z_front = lerpf(waist_rz + 0.016, hip_rz + 0.038, ts)
            thk = 0.0045
            row_o, row_i = [], []
            for ci in range(cols):
                u = ci / (cols - 1)
                a = (u - 0.5) * 2.0
                arch = (1.0 - a * a) * lerpf(0.018, 0.028, f)
                pleat = 0.0045 * math.cos(a * math.pi * 3.0) * smoothstep(0.38, 0.95, f)
                px = a * w_half
                pz_o = -(z_front + arch + pleat)
                pz_i = -(z_front + arch + pleat - thk)
                ao = 0.97 - (0.06 if abs(y_h - y_waist_rel) < 0.028 else 0.0) - max(0.0, -math.cos(a * math.pi * 3.0)) * 0.045 * f
                co = tuple(c_sage[k] * ao for k in range(3)) + (1.0,)
                ci_c = tuple(c_shade[k] * ao for k in range(3)) + (1.0,)
                u_tex = lerpf(0.015, 0.985, u)
                row_o.append(((px, y_h, pz_o), (u_tex, v_tex), [], co))
                row_i.append(((px, y_h, pz_i), (u_tex, v_tex), [], ci_c))
            grid_o.append(row_o)
            grid_i.append(row_i)
        mb.add_solid_sheet("Mat_Kitchen_Apron", grid_o, grid_i, smooth=True)

        # 2. Raised 3D Front Center Pocket aligned 1:1 OVER v=[0.545..0.805] of apron skirt (ZERO double-pocket peek!)
        p_rows, p_cols = 4, 6
        po_g, pi_g = [], []
        skirt_len = y_waist_rel - y_bot_apr
        # Map exact Y range matching v=0.540..0.808 on the underlying skirt sheet so 3D pocket covers painted pocket 100%!
        py0 = y_waist_rel - ((0.538 - 0.465) / (0.992 - 0.465)) * skirt_len
        py1 = y_waist_rel - ((0.812 - 0.465) / (0.992 - 0.465)) * skirt_len
        for ri in range(p_rows):
            fp = ri / (p_rows - 1)
            py = lerpf(py0, py1, fp)
            ts_p = smoothstep(y_waist_rel, y_bot_apr, py)
            w_skirt_here = lerpf(waist_rx * 1.12, hip_rx * 1.24, ts_p)
            z_skirt_here = lerpf(waist_rz + 0.016, hip_rz + 0.038, ts_p)
            row_o, row_i = [], []
            for ci in range(p_cols):
                up = ci / (p_cols - 1)
                a = (up - 0.5) * 2.0
                px = a * (w_skirt_here * 0.44)
                arch = (1.0 - (px / max(0.08, w_skirt_here)) ** 2) * 0.024
                pz_o = -(z_skirt_here + arch + 0.009)
                pz_i = pz_o + 0.006
                ao = 0.99 if ri == 0 else 0.95
                u_p = lerpf(0.302, 0.698, up)
                v_p = lerpf(0.542, 0.800, fp)
                row_o.append(((px, py, pz_o), (u_p, v_p), [], tuple(c_sage[k] * ao for k in range(3)) + (1.0,)))
                row_i.append(((px, py, pz_i), SAGE_UV, [], c_shade))
            po_g.append(row_o)
            pi_g.append(row_i)
        mb.add_solid_sheet("Mat_Kitchen_Apron", po_g, pi_g, smooth=True)

        # 3. G1-4: Snug woven fabric neck strap resting cleanly against collar & shoulders (ZERO floating wire gap!)
        nk_pts = []
        n_nk = 18
        for i in range(n_nk + 1):
            t = i / n_nk  # 0 = left bib top -> 0.5 = back nape -> 1.0 = right bib top
            ang = lerpf(-0.94 * math.pi, 0.94 * math.pi, t)  # 0 = back (+Z), +-PI = front (-Z)
            lift = math.sin(t * math.pi)
            # Rests smoothly over collarbone right along collar base (neck_r + 0.011 -> snug, zero floating gap!)
            px = math.sin(ang) * lerpf(0.072, neck_r + 0.011, lift ** 0.72)
            py = lerpf(y_top_bib - 0.004, neck_dy - 0.008, smoothstep(0.0, 0.45, lift))
            pz = lerpf(-(chest_rz + 0.004), neck_r + 0.011, (0.5 + 0.5 * math.cos(ang)) ** 0.88)
            nk_pts.append(((px, py, pz), 0.0054, c_sage if lift < 0.7 else c_shade))
        mb.add_tube("Mat_Kitchen_Apron", nk_pts, [], n_seg=6, uv_base=SAGE_UV, scale_xy=(0.36, 1.45))

        # 4. Waist tie strap wrapping smoothly around waist + sculpted back bow & twin tails!
        w_pts = []
        for i in range(24):
            ang = (i / 24.0) * math.tau
            px = math.sin(ang) * (waist_rx * 1.12)
            pz = -math.cos(ang) * (waist_rz * 1.16 + 0.010)
            w_pts.append(((px, y_waist_rel, pz), 0.0105, c_sage))
        mb.add_tube("Mat_Kitchen_Apron", w_pts, [], n_seg=6, uv_base=SAGE_UV, closed_path=True, scale_xy=(0.45, 1.45))
        kz = waist_rz * 1.16 + 0.020
        mb.add_sphere("Mat_Kitchen_Apron", (0.0, y_waist_rel, kz), (0.014, 0.014, 0.012), [], col_or_ao=c_sage, uv=SAGE_UV, n_lon=8, n_lat=6)
        for s_t in (-1.0, 1.0):
            mb.add_box("Mat_Kitchen_Apron", (s_t * 0.028, y_waist_rel + 0.004, kz + 0.006), (0.036, 0.020, 0.010), [], col_or_ao=c_sage, uv_rect=(0.10, 0.18, 0.18, 0.26), rot_xyz=(0.0, s_t * 0.25, -s_t * 0.22))
            tail_pts = [
                ((s_t * 0.012, y_waist_rel - 0.006, kz + 0.002), 0.008, c_sage),
                ((s_t * 0.030, y_waist_rel - 0.075, kz + 0.014), 0.009, c_sage),
                ((s_t * 0.044, y_waist_rel - 0.145, kz + 0.018), 0.008, c_shade),
            ]
            mb.add_tube("Mat_Kitchen_Apron", tail_pts, [], n_seg=6, uv_base=SAGE_UV, scale_xy=(0.42, 1.45))

        obj = mb.build_object()
        return obj, {"attach_bone": "Chest", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Accessory_NonLa":
        # Pivot = Head bone origin (authentic Vietnamese conical palm-leaf hat!)
        mb = BlenderMeshBuilder("Accessory_NonLa", ["Mat_NonLa"], double_sided=False)
        MAT_INFO["Mat_NonLa"] = ((1.0, 1.0, 1.0, 1.0), 0.84, 0.00)

        hcy = pa_hcy_rel_head
        c_leaf_hi = (0.92, 0.85, 0.64, 1.0)
        c_leaf    = (0.86, 0.77, 0.54, 1.0)
        c_leaf_in = (0.76, 0.67, 0.45, 1.0)
        c_rim     = (0.68, 0.55, 0.32, 1.0)
        c_silk    = (0.82, 0.20, 0.24, 1.0)  # traditional crimson-rose silk chin strap!

        # Closed solid double-walled cone (outer + woven rim + inner underside with concentric bamboo ribs!)
        # HF10 P2-1: Lower rim by ~12mm so Non La seats snugly on male & female heads!
        y_rim = hcy + 0.042
        y_tip = hcy + 0.246
        r_rim = 0.218
        n_seg = 28
        # Slight authentic convex-to-straight palm-leaf cone profile (outer up -> tip -> inner down)
        prof = [
            (r_rim,         y_rim,                c_rim,     0.0),
            (r_rim * 0.96,  y_rim + 0.008,        c_leaf,    0.05),
            (r_rim * 0.76,  lerpf(y_rim, y_tip, 0.26), c_leaf_hi, 0.25),
            (r_rim * 0.52,  lerpf(y_rim, y_tip, 0.52), c_leaf_hi, 0.50),
            (r_rim * 0.28,  lerpf(y_rim, y_tip, 0.76), c_leaf,    0.75),
            (0.012,         y_tip - 0.005,        c_rim,     0.96),
            (0.003,         y_tip,                c_rim,     1.00),
            # Inner underside wall (5mm thickness -> watertight & shaded underneath!)
            (0.014,         y_tip - 0.012,        c_leaf_in, 0.92),
            (r_rim * 0.45,  lerpf(y_rim, y_tip, 0.55) - 0.006, c_leaf_in, 0.55),
            (r_rim * 0.75,  lerpf(y_rim, y_tip, 0.25) - 0.006, c_leaf_in, 0.25),
            (r_rim * 0.98,  y_rim - 0.004,        c_rim,     0.04),
            (r_rim,         y_rim,                c_rim,     0.0),
        ]
        rings = []
        for idx_p, (rad, py, col, v_uv) in enumerate(prof):
            ring = []
            for si in range(n_seg + 1):
                f = si / n_seg
                th = f * math.tau
                # Subtle stitched leaf rib texture
                rib = 1.0 + (0.008 * math.cos(th * 14.0) if (1 <= idx_p <= 4) else 0.0)
                ao = 1.0 - (0.04 * max(0.0, -math.cos(th * 14.0)) if (1 <= idx_p <= 4) else 0.0)
                c_v = tuple(col[k] * ao for k in range(3)) + (1.0,)
                ring.append(((math.sin(th) * rad * rib, py, -math.cos(th) * rad * rib), (f, v_uv), [], c_v))
            rings.append(ring)
        mb.add_loft("Mat_NonLa", rings, closed_u=False, seam_duplicated=True, cap_start=False, cap_end=False)

        # HF10 P2-1: Widened silk chin strap (x=+-0.108, z shifted +0.008m back) clearing both male & female cheeks!
        strap_pts = [
            ((-0.108, y_rim + 0.054,  0.002), 0.0042, c_silk),
            ((-0.108, hcy - 0.025,   -0.004), 0.0042, c_silk),
            ((-0.080, hcy - 0.092,   -0.020), 0.0042, c_silk),
            (( 0.000, hcy - 0.124,   -0.032), 0.0045, c_silk),
            (( 0.080, hcy - 0.092,   -0.020), 0.0042, c_silk),
            (( 0.108, hcy - 0.025,   -0.004), 0.0042, c_silk),
            (( 0.108, y_rim + 0.054,  0.002), 0.0042, c_silk),
        ]
        mb.add_tube("Mat_NonLa", strap_pts, [], n_seg=6, scale_xy=(0.45, 1.25))

        obj = mb.build_object()
        return obj, {"attach_bone": "Head", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Accessory_SunHat_Wide":
        # Pivot = Head bone origin (wide-brim women's straw sunhat with pastel ribbon!)
        # HF10 P0-3: double_sided=True so low camera angles never expose culled brim underside!
        mb = BlenderMeshBuilder("Accessory_SunHat_Wide", ["Mat_SunHat"], double_sided=True)
        MAT_INFO["Mat_SunHat"] = ((1.0, 1.0, 1.0, 1.0), 0.80, 0.00)

        hcy = pa_hcy_rel_head
        y_brim = hcy + 0.048
        c_straw_hi = (0.94, 0.86, 0.67, 1.0)
        c_straw    = (0.87, 0.77, 0.56, 1.0)
        c_straw_in = (0.76, 0.66, 0.46, 1.0)
        c_ribbon   = (0.34, 0.62, 0.82, 1.0)  # soft sky-blue coastal ribbon matching Phương Anh's midi dress!
        c_ribbon_d = (0.24, 0.48, 0.68, 1.0)

        n_seg = 30
        # Full closed profile: inner crown -> outer wide undulating brim -> crown sides -> top dome
        prof = [
            # (r_x, r_z, dy_base, wave_amp, col, v_uv)
            (0.094, 0.102, 0.004, 0.000, c_straw_in, 0.05),
            (0.104, 0.112, 0.000, 0.000, c_straw_in, 0.10),
            (0.175, 0.185, -0.010, 0.008, c_straw_in, 0.22),
            (0.245, 0.258, -0.024, 0.016, c_straw,    0.34),
            (0.248, 0.261, -0.020, 0.016, c_straw_hi, 0.36),
            (0.178, 0.188, -0.004, 0.008, c_straw_hi, 0.48),
            (0.108, 0.116,  0.006, 0.000, c_ribbon,   0.60),
            (0.107, 0.115,  0.028, 0.000, c_ribbon,   0.66),
            (0.104, 0.112,  0.032, 0.000, c_straw,    0.68),
            (0.098, 0.106,  0.072, 0.000, c_straw_hi, 0.82),
            (0.072, 0.078,  0.096, 0.000, c_straw_hi, 0.92),
            (0.028, 0.032,  0.102, 0.000, c_straw,    0.98),
        ]
        rings = []
        for rx, rz, dy_b, w_amp, col, v_uv in prof:
            ring = []
            for si in range(n_seg + 1):
                f = si / n_seg
                th = f * math.tau
                st, ct = math.sin(th), math.cos(th)
                # Graceful sunhat wave: gently dips at front/back & softly lifts at sides
                wave = -math.cos(th * 2.0) * w_amp
                weave = 1.0 - 0.035 * (0.5 - 0.5 * math.cos(th * 16.0))
                cv = tuple(col[k] * weave for k in range(3)) + (1.0,)
                ring.append(((st * rx, y_brim + dy_b + wave, 0.006 - ct * rz), (f, v_uv), [], cv))
            rings.append(ring)
        mb.add_loft("Mat_SunHat", rings, closed_u=False, seam_duplicated=True, cap_start=False, cap_end=True)

        # Back ribbon bow + two graceful trailing tails resting over rear brim!
        bz = 0.122
        by = y_brim + 0.017
        mb.add_sphere("Mat_SunHat", (0.0, by, bz), (0.012, 0.012, 0.010), [], col_or_ao=c_ribbon, n_lon=8, n_lat=6)
        for s_r in (-1.0, 1.0):
            mb.add_box("Mat_SunHat", (s_r * 0.026, by + 0.003, bz + 0.005), (0.032, 0.018, 0.009), [], col_or_ao=c_ribbon, rot_xyz=(0.0, s_r * 0.22, -s_r * 0.18))
            t_pts = [
                ((s_r * 0.010, by - 0.006, bz + 0.008), 0.008, c_ribbon),
                ((s_r * 0.028, by - 0.020, bz + 0.075), 0.009, c_ribbon),
                ((s_r * 0.044, by - 0.042, bz + 0.135), 0.008, c_ribbon_d),
            ]
            mb.add_tube("Mat_SunHat", t_pts, [], n_seg=6, scale_xy=(0.35, 1.35))

        obj = mb.build_object()
        return obj, {"attach_bone": "Head", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Accessory_StrawBag":
        # Pivot = Chest bone origin on Phương Anh!
        # Shoulder strap drapes cleanly over right shoulder (+X); woven basket rests beside right hip!
        mb = BlenderMeshBuilder("Accessory_StrawBag", ["Mat_StrawBag"], double_sided=False)
        MAT_INFO["Mat_StrawBag"] = ((1.0, 1.0, 1.0, 1.0), 0.80, 0.00)

        c_straw_hi = (0.90, 0.78, 0.56, 1.0)
        c_straw    = (0.81, 0.68, 0.46, 1.0)
        c_straw_d  = (0.68, 0.54, 0.34, 1.0)
        c_leather  = (0.48, 0.28, 0.15, 1.0)
        c_scarf    = (0.92, 0.48, 0.54, 1.0)  # delicate coral-pink decorative ribbon tie!

        # Bag center beside right hip (clear of right thigh & right arm!)
        bx = pa["hip_rx"] + 0.076  # ~ +0.231m
        by = -(pa["chest_dy"] + pa["spine_dy"]) - 0.035  # ~ -0.315m relative to Chest
        bz = 0.022

        # 1. Sculpted rounded trapezoidal woven straw tote basket
        bag_levels = [
            (by - 0.115, 0.036, 0.072, c_straw_d,  0.00),
            (by - 0.095, 0.044, 0.090, c_straw,    0.18),
            (by - 0.020, 0.050, 0.112, c_straw_hi, 0.52),
            (by + 0.058, 0.054, 0.128, c_straw_hi, 0.84),
            (by + 0.088, 0.052, 0.132, c_leather,  0.96),  # leather trim top rim
            (by + 0.082, 0.044, 0.120, c_straw_d,  1.00),  # recessed interior lip
        ]
        n_bseg = 22
        bag_rings = []
        for ly, rx_b, rz_b, col, v_uv in bag_levels:
            ring = []
            for si in range(n_bseg + 1):
                f = si / n_bseg
                th = f * math.tau
                sx = math.copysign(abs(math.sin(th)) ** 0.78, math.sin(th))
                cz = math.copysign(abs(math.cos(th)) ** 0.78, math.cos(th))
                weave = 1.0 - 0.05 * (0.5 - 0.5 * math.cos(th * 12.0))
                cv = tuple(col[k] * weave for k in range(3)) + (1.0,)
                ring.append(((bx + sx * rx_b, ly, bz - cz * rz_b), (f, v_uv), [], cv))
            bag_rings.append(ring)
        mb.add_loft("Mat_StrawBag", bag_rings, closed_u=False, seam_duplicated=True, cap_start=True, cap_end=True)

        # 2. Smooth 19-point curved leather shoulder strap arching gracefully over right shoulder!
        sh_x = pa["shoulder_x"] * 0.74
        sh_y = pa["shoulder_dy"] + 0.032
        strap_pts = []
        n_st = 18
        for i in range(n_st + 1):
            t = i / n_st  # 0 = front bag rim -> 0.5 = shoulder peak -> 1.0 = rear bag rim
            arc = math.sin(t * math.pi)
            sx_s = lerpf(bx, sh_x, arc ** 0.75)
            sy_s = lerpf(by + 0.082, sh_y, arc ** 0.85)
            sz_s = lerpf(bz - 0.088, bz + 0.088, t) + math.sin(t * math.tau) * (-0.020)
            strap_pts.append(((sx_s, sy_s, sz_s), 0.0082, c_leather))
        mb.add_tube("Mat_StrawBag", strap_pts, [], n_seg=7, scale_xy=(0.45, 1.35))

        # 3. Small decorative coral-pink silk scarf knot tied at front handle anchor!
        mb.add_sphere("Mat_StrawBag", (bx + 0.008, by + 0.094, bz - 0.088), (0.016, 0.014, 0.014), [], col_or_ao=c_scarf, n_lon=8, n_lat=6)
        mb.add_tube("Mat_StrawBag", [
            ((bx + 0.014, by + 0.088, bz - 0.088), 0.009, c_scarf),
            ((bx + 0.026, by + 0.042, bz - 0.096), 0.011, c_scarf),
            ((bx + 0.030, by - 0.004, bz - 0.092), 0.007, c_scarf),
        ], [], n_seg=6, scale_xy=(0.42, 1.35))

        obj = mb.build_object()
        return obj, {"attach_bone": "Chest", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Accessory_PressCamera":
        # Pivot = Chest bone origin on Male Journalist (HumanoidRig)!
        # DSLR camera body + stepped telephoto lens + petal hood + chest/neck press strap!
        mb = BlenderMeshBuilder("Accessory_PressCamera", ["Mat_PressCamera"], double_sided=False)
        MAT_INFO["Mat_PressCamera"] = ((1.0, 1.0, 1.0, 1.0), 0.36, 0.32)

        chest_rz = male["chest_rz"]
        neck_dy = male["neck_dy"]
        neck_r = male["neck_r"]

        c_body  = (0.12, 0.13, 0.15, 1.0)
        c_grip  = (0.08, 0.09, 0.10, 1.0)
        c_metal = (0.62, 0.66, 0.70, 1.0)
        c_glass = (0.14, 0.28, 0.46, 1.0)
        c_red   = (0.86, 0.16, 0.16, 1.0)  # pro L-lens red ring!
        c_strap = (0.16, 0.18, 0.22, 1.0)
        c_gold  = (0.94, 0.76, 0.22, 1.0)

        cy = -0.025
        cz = -(chest_rz + 0.044)

        # 1. DSLR Camera body + ergonomic right grip + pentaprism viewfinder hump + hotshoe + dials
        mb.add_box("Mat_PressCamera", (0.0, cy, cz), (0.136, 0.088, 0.056), [], col_or_ao=c_body)
        mb.add_box("Mat_PressCamera", (0.056, cy - 0.002, cz - 0.014), (0.032, 0.086, 0.044), [], col_or_ao=c_grip)
        # Pentaprism viewfinder top housing + flash hotshoe
        mb.add_box("Mat_PressCamera", (-0.004, cy + 0.056, cz - 0.002), (0.054, 0.030, 0.048), [], col_or_ao=c_body)
        mb.add_box("Mat_PressCamera", (-0.004, cy + 0.072, cz), (0.024, 0.006, 0.024), [], col_or_ao=c_metal)
        # Mode dial + shutter release button
        mb.add_sphere("Mat_PressCamera", (-0.044, cy + 0.048, cz), (0.012, 0.008, 0.012), [], col_or_ao=c_metal, n_lon=10, n_lat=5)
        mb.add_sphere("Mat_PressCamera", (0.054, cy + 0.046, cz - 0.020), (0.007, 0.005, 0.007), [], col_or_ao=c_metal, n_lon=8, n_lat=5)

        # 2. Stepped Telephoto Lens Barrel + Red Pro Ring + Front Glass Element + Lens Hood (pointing -Z forward!)
        lens_x, lens_y = -0.004, cy - 0.002
        lens_slices = [
            (cz - 0.024, 0.036, c_metal),
            (cz - 0.032, 0.038, c_body),
            (cz - 0.052, 0.039, c_grip),
            (cz - 0.086, 0.039, c_grip),
            (cz - 0.092, 0.040, c_red),
            (cz - 0.097, 0.040, c_body),
            (cz - 0.116, 0.043, c_body),  # lens hood rim
            (cz - 0.116, 0.037, c_grip),  # hood interior
            (cz - 0.096, 0.033, c_glass), # front optical glass element!
        ]
        lens_rings = []
        for lz, lrad, lcol in lens_slices:
            ring = []
            for k in range(20):
                a = (k / 20.0) * math.tau
                ring.append(((lens_x + math.cos(a) * lrad, lens_y + math.sin(a) * lrad, lz), (k / 20.0, 0.5), [], lcol))
            lens_rings.append(ring)
        mb.add_loft("Mat_PressCamera", lens_rings, closed_u=True, cap_start=False, cap_end=True)

        # 3. Woven Nylon Press Neck/Chest Strap looping cleanly over collarbones & behind neck!
        strap_pts = [
            ((-0.068, cy + 0.036, cz + 0.008),          0.0075, c_strap),
            ((-0.088, cy + 0.132, -(chest_rz + 0.014)), 0.0080, c_strap),
            ((-0.080, neck_dy - 0.005, -0.028),         0.0080, c_gold),  # gold PRESS accent patch on strap!
            ((-0.056, neck_dy + 0.004,  neck_r + 0.016), 0.0075, c_strap),
            (( 0.000, neck_dy + 0.006,  neck_r + 0.022), 0.0075, c_strap),
            (( 0.056, neck_dy + 0.004,  neck_r + 0.016), 0.0075, c_strap),
            (( 0.080, neck_dy - 0.005, -0.028),         0.0080, c_gold),
            (( 0.088, cy + 0.132, -(chest_rz + 0.014)), 0.0080, c_strap),
            (( 0.068, cy + 0.036, cz + 0.008),          0.0075, c_strap),
        ]
        mb.add_tube("Mat_PressCamera", strap_pts, [], n_seg=6, scale_xy=(0.45, 1.40))

        obj = mb.build_object()
        return obj, {"attach_bone": "Chest", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    elif acc_key == "Accessory_PearlNecklace":
        # HF10 P1-4 NEW: Detached delicate gold-chain + pearl pendant necklace (Chest bone origin on Phương Anh!)
        # Enabled exclusively on pa_island_midi & pa_evening_silk (hidden cleanly on pa_ao_dai & pa_home_chef!)
        mb = BlenderMeshBuilder("Accessory_PearlNecklace", ["Mat_PearlNecklace"], double_sided=False)
        MAT_INFO["Mat_PearlNecklace"] = ((1.0, 1.0, 1.0, 1.0), 0.18, 0.22)

        y_neck_rel = pa["neck_dy"]
        neck_r = pa["neck_r"]
        c_gold = (0.94, 0.80, 0.42, 1.0)
        c_gold_sh = (0.82, 0.66, 0.30, 1.0)
        c_pearl = (0.99, 0.97, 0.93, 1.0)

        # Graceful continuous collarbone chain curving cleanly proud of upper chest (-Z) & nape (+Z)
        nk_pts = []
        n_chain = 28
        for i in range(n_chain):
            ang = (i / n_chain) * math.tau
            st, ct = math.sin(ang), math.cos(ang)  # ct=+1 front (-Z), -1 back (+Z)
            rx_c = neck_r * 1.50
            rz_c = neck_r * 1.40
            front_w = max(0.0, ct)
            dip = (front_w ** 1.45) * 0.030
            cy_n = y_neck_rel + 0.008 - dip + max(0.0, -ct) * 0.004
            px_n = st * rx_c
            # Follow upper-chest collarbone slope forward so pendant & chain clear chest cleanly (+8mm)!
            pz_n = -ct * rz_c - (front_w ** 1.35) * 0.030
            col_c = c_gold if ct >= -0.2 else c_gold_sh
            nk_pts.append(((px_n, cy_n, pz_n), 0.0022, col_c))
        mb.add_tube("Mat_PearlNecklace", nk_pts, [], n_seg=6, closed_path=True)

        # Delicate gold bail + lustrous central teardrop pearl pendant + twin flanking seed pearls!
        p_y = y_neck_rel + 0.008 - 0.030
        p_z = -(neck_r * 1.40 + 0.030)
        mb.add_sphere("Mat_PearlNecklace", (0.0, p_y - 0.001, p_z - 0.001), (0.0026, 0.0032, 0.0026), [], col_or_ao=c_gold, n_lon=8, n_lat=6)
        mb.add_sphere("Mat_PearlNecklace", (0.0, p_y - 0.0085, p_z - 0.0035), (0.0056, 0.0070, 0.0054), [], col_or_ao=c_pearl, n_lon=12, n_lat=8)
        for s_p in (-1.0, 1.0):
            mb.add_sphere("Mat_PearlNecklace", (s_p * 0.0145, p_y + 0.0030, p_z + 0.0040), (0.0034, 0.0034, 0.0034), [], col_or_ao=c_pearl, n_lon=8, n_lat=6)

        obj = mb.build_object()
        return obj, {"attach_bone": "Chest", "local_offset": [0.0, 0.0, 0.0], "local_rot_deg": [0.0, 0.0, 0.0]}

    raise ValueError(f"Unknown accessory: {acc_key}")


ACCESSORY_LIST = [
    "Hair_PhuongAnh_Flowing",
    "Hair_PhuongAnh_FlowTail",
    "Hair_PhuongAnh_UpdoBun",
    "Gear_AoDai_PhuongAnh",
    "Gear_AoDai_PhuongAnh_Back",
    "Gear_MidiDress_PhuongAnh",
    "Gear_KitchenApron_PhuongAnh",
    "Accessory_PearlNecklace",
    "Accessory_NonLa",
    "Accessory_SunHat_Wide",
    "Accessory_StrawBag",
    "Accessory_PressCamera",
]

RIG_VARIANTS = [
    "male_adult",
    "female_adult",
    "phuong_anh",
    "child",
    "monk_elder",
]


# ==============================================================================
# CYCLES STUDIO PREVIEW RENDERER (5 HIGH-CLARITY PREVIEWS, READ-ONLY TEXTURES!)
# ==============================================================================
def _load_image_readonly(tex_name: str) -> Optional[bpy.types.Image]:
    p = TEX_DIR / tex_name
    if not p.exists():
        return None
    return bpy.data.images.load(str(p), check_existing=True)


def _bind_preview_mat(
    mat: bpy.types.Material,
    base_rgba=(1.0, 1.0, 1.0, 1.0),
    tex_name: str = "",
    use_vertex_col: bool = True,
    rough: float = 0.68,
    metal: float = 0.0,
    use_cloth_normal: bool = False,
    uv_scale: float = 1.0,
    specular: float = 0.30,
) -> None:
    if mat.node_tree is None:
        mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular

    # Build base color pipeline: optional ImageTexture * base_rgba * optional VertexColor
    cur_socket = None
    tex_img = _load_image_readonly(tex_name) if tex_name else None
    if tex_img is not None:
        tex_n = nt.nodes.new("ShaderNodeTexImage")
        tex_n.image = tex_img
        if abs(uv_scale - 1.0) > 1e-4:
            tc = nt.nodes.new("ShaderNodeTexCoord")
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = (uv_scale, uv_scale, 1.0)
            nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
            nt.links.new(mp.outputs["Vector"], tex_n.inputs["Vector"])
        cur_socket = tex_n.outputs["Color"]

        if any(abs(base_rgba[k] - 1.0) > 0.01 for k in range(3)):
            mix_t = nt.nodes.new("ShaderNodeMix")
            mix_t.data_type = "RGBA"
            mix_t.blend_type = "MULTIPLY"
            mix_t.inputs["Factor"].default_value = 1.0
            mix_t.inputs["B"].default_value = base_rgba
            nt.links.new(cur_socket, mix_t.inputs["A"])
            cur_socket = mix_t.outputs["Result"]
    else:
        rgb_n = nt.nodes.new("ShaderNodeRGB")
        rgb_n.outputs["Color"].default_value = base_rgba
        cur_socket = rgb_n.outputs["Color"]

    if use_vertex_col:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Color"
        mix_ao = nt.nodes.new("ShaderNodeMix")
        mix_ao.data_type = "RGBA"
        mix_ao.blend_type = "MULTIPLY"
        mix_ao.inputs["Factor"].default_value = 1.0
        nt.links.new(cur_socket, mix_ao.inputs["A"])
        nt.links.new(vc.outputs["Color"], mix_ao.inputs["B"])
        cur_socket = mix_ao.outputs["Result"]

    nt.links.new(cur_socket, bsdf.inputs["Base Color"])

    if use_cloth_normal:
        nimg = _load_image_readonly("fabric_cloth_normal.png")
        if nimg is not None:
            nimg.colorspace_settings.name = "Non-Color"
            tc = nt.nodes.new("ShaderNodeTexCoord")
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = (3.0, 3.0, 1.0)
            nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
            ntex = nt.nodes.new("ShaderNodeTexImage")
            ntex.image = nimg
            nt.links.new(mp.outputs["Vector"], ntex.inputs["Vector"])
            nmap = nt.nodes.new("ShaderNodeNormalMap")
            nmap.inputs["Strength"].default_value = 0.18
            nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
            nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])


def import_glb_instance(glb_path: Path, loc_g=(0.0, 0.0, 0.0), rot_y_deg: float = 0.0, scale: float = 1.0) -> bpy.types.Object:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    after = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in after if o.parent is None]
    parent_empty = bpy.data.objects.new(f"Inst_{glb_path.stem}", None)
    bpy.context.scene.collection.objects.link(parent_empty)
    for r in roots:
        r.parent = parent_empty
    parent_empty.location = g2b(*loc_g)
    # In Blender Z-up, Godot yaw (+Y) is rotation around Blender Z!
    parent_empty.rotation_euler = (0.0, 0.0, math.radians(rot_y_deg))
    parent_empty.scale = (scale, scale, scale)
    return parent_empty


def find_mesh_objects(root_obj: bpy.types.Object) -> List[bpy.types.Object]:
    res = []
    if root_obj.type == "MESH":
        res.append(root_obj)
    for c in root_obj.children:
        res.extend(find_mesh_objects(c))
    return res


def style_imported_character(root_obj: bpy.types.Object, cfg: dict) -> None:
    """Clones materials on an imported GLB instance and binds real read-only game textures for studio preview."""
    meshes = find_mesh_objects(root_obj)
    skin_col = cfg.get("skin_rgba", (0.89, 0.72, 0.60, 1.0))
    for mobj in meshes:
        for slot in mobj.material_slots:
            if not slot.material:
                continue
            orig_name = slot.material.name.split(".")[0]
            mat = slot.material.copy()
            slot.material = mat
            if orig_name == "Mat_SkinFace":
                _bind_preview_mat(mat, (1.0, 1.0, 1.0, 1.0), cfg.get("face_tex", ""), True, 0.58, 0.0)
            elif orig_name == "Mat_Shirt":
                _bind_preview_mat(mat, cfg.get("shirt_tint", (1.0, 1.0, 1.0, 1.0)), cfg.get("shirt_tex", ""), True, 0.74, 0.0, True, 1.0)
            elif orig_name == "Mat_Forearm":
                if cfg.get("short_sleeves", False):
                    _bind_preview_mat(mat, skin_col, "", True, 0.58, 0.0)
                else:
                    _bind_preview_mat(mat, cfg.get("shirt_tint", (1.0, 1.0, 1.0, 1.0)), cfg.get("shirt_tex", ""), True, 0.74, 0.0, True, 1.0)
            elif orig_name == "Mat_Trousers":
                _bind_preview_mat(mat, cfg.get("trousers_rgba", (0.16, 0.24, 0.36, 1.0)), cfg.get("trousers_tex", "trousers_fabric.png"), True, 0.80, 0.0, True, cfg.get("trousers_uv_scale", 3.0))
            elif orig_name == "Mat_Shin":
                if cfg.get("bare_shin", False):
                    _bind_preview_mat(mat, skin_col, "", True, 0.58, 0.0)
                else:
                    _bind_preview_mat(mat, cfg.get("trousers_rgba", (0.16, 0.24, 0.36, 1.0)), cfg.get("trousers_tex", "trousers_fabric.png"), True, 0.80, 0.0, True, cfg.get("trousers_uv_scale", 3.0))
            elif orig_name == "Mat_Shoes":
                _bind_preview_mat(mat, cfg.get("shoes_rgba", (0.10, 0.10, 0.11, 1.0)), "", True, 0.34, 0.12)
            elif orig_name == "Mat_Hair":
                _bind_preview_mat(mat, cfg.get("hair_rgba", (0.06, 0.05, 0.05, 1.0)), "", True, 0.72, 0.02, specular=0.16)
            elif orig_name == "Mat_Accent":
                _bind_preview_mat(mat, cfg.get("accent_rgba", (0.24, 0.16, 0.10, 1.0)), "", True, cfg.get("accent_rough", 0.32), cfg.get("accent_metal", 0.35))
            elif orig_name == "Mat_Extra":
                _bind_preview_mat(mat, cfg.get("extra_rgba", (0.86, 0.56, 0.14, 1.0)), "trousers_fabric.png", True, 0.78, 0.0, True, 3.0)


def attach_accessory_preview(
    char_root: bpy.types.Object,
    acc_name: str,
    bone_wp: Dict[str, Tuple[float, float, float]],
    attach_bone: str,
    tint_rgba=None,
    tex_name: str = "",
    rough: float = 0.65,
    metal: float = 0.0,
    specular: float = 0.28,
) -> bpy.types.Object:
    acc_path = CHAR_ACC_DIR / f"{acc_name}.glb"
    bpos = bone_wp[attach_bone]
    inst = import_glb_instance(acc_path, loc_g=bpos, rot_y_deg=0.0)
    inst.parent = char_root
    # Apply vertex-color + optional texture preview shading
    for mobj in find_mesh_objects(inst):
        for slot in mobj.material_slots:
            if not slot.material:
                continue
            mat = slot.material.copy()
            slot.material = mat
            base_c = tint_rgba if tint_rgba is not None else (1.0, 1.0, 1.0, 1.0)
            _bind_preview_mat(mat, base_c, tex_name, True, rough, metal, use_cloth_normal=bool(tex_name), specular=specular)
    return inst


def setup_studio_scene(width: int = 1600, height: int = 900, samples: int = 36) -> bpy.types.Scene:
    clear_scene()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    scene.view_settings.exposure = 0.15

    # Clean neutral coastal-studio soft gradient world
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    if world.node_tree is None:
        world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.34, 0.37, 0.42, 1.0)
    bg.inputs["Strength"].default_value = 0.55

    # Seamless curved studio cyclorama floor (Y=0.000 plane!)
    bpy.ops.mesh.primitive_plane_add(size=18.0, location=(0.0, 0.0, 0.0))
    floor = bpy.context.active_object
    floor.name = "StudioFloor"
    fmat = make_material("StudioFloorMat", (0.58, 0.60, 0.64, 1.0), rough=0.72, metal=0.0)
    floor.data.materials.append(fmat)

    # Backdrop wall cleanly behind characters (Blender -Y = Godot +Z back!)
    bpy.ops.mesh.primitive_plane_add(size=18.0, location=(0.0, -3.5, 4.0), rotation=(math.radians(90.0), 0.0, 0.0))
    wall = bpy.context.active_object
    wall.name = "StudioWall"
    wmat = make_material("StudioWallMat", (0.44, 0.48, 0.54, 1.0), rough=0.88, metal=0.0)
    wall.data.materials.append(wmat)

    # 3-Point Studio Area Lighting (Key front-right warm, Fill front-left cool, Rim back crisp!)
    def add_area(name, loc_g, target_g, energy, size_x, size_y, color):
        ldata = bpy.data.lights.new(name=name, type="AREA")
        ldata.energy = energy
        ldata.shape = "RECTANGLE"
        ldata.size = size_x
        ldata.size_y = size_y
        ldata.color = color
        lobj = bpy.data.objects.new(name, ldata)
        scene.collection.objects.link(lobj)
        lobj.location = g2b(*loc_g)
        direction = g2b(*target_g) - lobj.location
        lobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        return lobj

    # Characters face Godot -Z (Blender +Y), so front cameras & key lights sit at negative Godot Z!
    add_area("KeyLight",  (2.4, 2.7, -3.2), (0.0, 0.95, 0.0), 260.0, 2.2, 2.2, (1.00, 0.96, 0.90))
    add_area("FillLight", (-2.6, 2.0, -2.8), (0.0, 0.90, 0.0), 115.0, 2.8, 2.4, (0.86, 0.93, 1.00))
    add_area("RimLight",  (0.0, 2.8,  2.6), (0.0, 1.05, 0.0), 190.0, 3.6, 1.4, (0.95, 0.98, 1.00))
    return scene


def add_camera(scene: bpy.types.Scene, loc_g, target_g, lens_mm: float = 55.0) -> bpy.types.Object:
    cdata = bpy.data.cameras.new("StudioCam")
    cdata.lens = lens_mm
    cdata.clip_start = 0.05
    cdata.clip_end = 100.0
    cobj = bpy.data.objects.new("StudioCam", cdata)
    scene.collection.objects.link(cobj)
    cobj.location = g2b(*loc_g)
    direction = g2b(*target_g) - cobj.location
    cobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cobj
    return cobj


def render_5_previews(samples: int = 36, lineup_only: bool = False) -> List[Path]:
    rendered: List[Path] = []
    pa_wp = compute_world_bone_positions(get_variant_spec("phuong_anh"))
    male_wp = compute_world_bone_positions(get_variant_spec("male_adult"))
    pa_face_tex = "face_phuong_anh.png" if (TEX_DIR / "face_phuong_anh.png").exists() else "face_female_fair.png"
    pa_aodai_tex = "outfit_pa_ao_dai.png" if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else "uniform_ao_dai.png"
    pa_midi_tex = "outfit_pa_island_midi.png" if (TEX_DIR / "outfit_pa_island_midi.png").exists() else "uniform_ao_dai.png"
    pa_chef_tex = "outfit_pa_home_chef.png" if (TEX_DIR / "outfit_pa_home_chef.png").exists() else "uniform_civilian_shirt.png"
    pa_silk_tex = "outfit_pa_evening_silk.png" if (TEX_DIR / "outfit_pa_evening_silk.png").exists() else "uniform_civilian_shirt.png"
    pa_apron_tex = "prop_pa_apron_tex.png" if (TEX_DIR / "prop_pa_apron_tex.png").exists() else ""

    # ------------------------------------------------------------------
    # PREVIEW 1: blender_5rigs_lineup.png (All 5 rigs side-by-side)
    # ------------------------------------------------------------------
    scene = setup_studio_scene(1600, 900, samples)
    lineup = [
        ("HumanoidRig.glb", (-1.50, 0.0, 0.0), {
            "face_tex": "face_male_medium.png", "shirt_tex": "uniform_ceremonial_white.png",
            "trousers_rgba": (0.94, 0.95, 0.98, 1.0), "shoes_rgba": (0.10, 0.10, 0.11, 1.0),
            "hair_rgba": (0.06, 0.05, 0.05, 1.0), "accent_rgba": (0.20, 0.14, 0.09, 1.0),
        }),
        ("HumanoidFemale.glb", (-0.75, 0.0, 0.0), {
            "face_tex": "face_female_fair.png", "shirt_tex": "uniform_medical_blouse.png",
            "trousers_rgba": (0.14, 0.22, 0.34, 1.0), "shoes_rgba": (0.14, 0.13, 0.14, 1.0),
            "hair_rgba": (0.07, 0.05, 0.05, 1.0), "accent_rgba": (0.28, 0.18, 0.12, 1.0),
            "short_sleeves": True, "skin_rgba": (0.918, 0.753, 0.635, 1.0),
        }),
        ("HumanoidPhuongAnh.glb", (0.0, 0.0, 0.0), {
            "face_tex": pa_face_tex, "shirt_tex": pa_aodai_tex,
            "shirt_tint": (1.0, 1.0, 1.0, 1.0) if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else (0.98, 0.84, 0.88, 1.0),
            "trousers_rgba": (0.96, 0.94, 0.92, 1.0), "shoes_rgba": (0.90, 0.80, 0.74, 1.0),
            "hair_rgba": (0.07, 0.05, 0.045, 1.0), "accent_rgba": (0.98, 0.95, 0.88, 1.0),
            "accent_rough": 0.18, "accent_metal": 0.15, "skin_rgba": (0.925, 0.768, 0.655, 1.0),
        }),
        ("HumanoidChild.glb", (0.72, 0.0, 0.0), {
            "face_tex": "face_child.png", "shirt_tex": "uniform_school_student.png",
            "trousers_rgba": (0.12, 0.20, 0.36, 1.0), "shoes_rgba": (0.18, 0.22, 0.30, 1.0),
            "hair_rgba": (0.06, 0.05, 0.05, 1.0), "accent_rgba": (0.20, 0.14, 0.10, 1.0),
            "short_sleeves": True, "bare_shin": True, "skin_rgba": (0.886, 0.698, 0.565, 1.0),
        }),
        ("HumanoidMonk.glb", (1.42, 0.0, 0.0), {
            "face_tex": "face_monk.png", "shirt_tex": "uniform_monk_robe.png",
            "trousers_rgba": (0.52, 0.36, 0.22, 1.0), "shoes_rgba": (0.22, 0.16, 0.11, 1.0),
            "extra_rgba": (0.88, 0.58, 0.14, 1.0), "bare_shin": True, "skin_rgba": (0.800, 0.604, 0.463, 1.0),
        }),
    ]
    for fname, loc_g, cfg in lineup:
        r = import_glb_instance(MODELS_DIR / fname, loc_g=loc_g)
        style_imported_character(r, cfg)
        if fname == "HumanoidPhuongAnh.glb":
            attach_accessory_preview(r, "Hair_PhuongAnh_Flowing", pa_wp, "Head", rough=0.72, metal=0.02, specular=0.16)
            attach_accessory_preview(r, "Hair_PhuongAnh_FlowTail", pa_wp, "HairFlow", rough=0.72, metal=0.02, specular=0.16)
            attach_accessory_preview(
                r, "Gear_AoDai_PhuongAnh", pa_wp, "SkirtFlow",
                tint_rgba=(1.0, 1.0, 1.0, 1.0) if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else (0.98, 0.84, 0.88, 1.0),
                tex_name=pa_aodai_tex, rough=0.62,
            )
            attach_accessory_preview(
                r, "Gear_AoDai_PhuongAnh_Back", pa_wp, "Hips",
                tint_rgba=(1.0, 1.0, 1.0, 1.0) if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else (0.98, 0.84, 0.88, 1.0),
                tex_name=pa_aodai_tex, rough=0.62,
            )

    add_camera(scene, (0.0, 0.96, -5.85), (0.0, 0.86, 0.0), lens_mm=50.0)
    out1 = PREVIEWS_DIR / "blender_5rigs_lineup.png"
    scene.render.filepath = str(out1)
    bpy.ops.render.render(write_still=True)
    rendered.append(out1)
    if lineup_only:
        return rendered

    # ------------------------------------------------------------------
    # PREVIEW 2: blender_phuong_anh_front_34_back.png (Full head-to-toe Front / 3/4 / Back!)
    # ------------------------------------------------------------------
    scene = setup_studio_scene(1600, 900, samples)
    pa_cfg = {
        "face_tex": pa_face_tex, "shirt_tex": pa_aodai_tex,
        "shirt_tint": (1.0, 1.0, 1.0, 1.0) if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else (0.98, 0.84, 0.88, 1.0),
        "trousers_rgba": (0.96, 0.94, 0.92, 1.0), "shoes_rgba": (0.90, 0.80, 0.74, 1.0),
        "hair_rgba": (0.07, 0.05, 0.045, 1.0), "accent_rgba": (0.98, 0.95, 0.88, 1.0),
        "accent_rough": 0.18, "accent_metal": 0.15, "skin_rgba": (0.925, 0.768, 0.655, 1.0),
    }
    for loc_x, yaw in ((-0.74, 0.0), (0.0, 38.0), (0.74, 180.0)):
        r = import_glb_instance(MODELS_DIR / "HumanoidPhuongAnh.glb", loc_g=(loc_x, 0.0, 0.0), rot_y_deg=yaw)
        style_imported_character(r, pa_cfg)
        attach_accessory_preview(r, "Hair_PhuongAnh_Flowing", pa_wp, "Head", rough=0.72, metal=0.02, specular=0.16)
        attach_accessory_preview(r, "Hair_PhuongAnh_FlowTail", pa_wp, "HairFlow", rough=0.72, metal=0.02, specular=0.16)
        attach_accessory_preview(
            r, "Gear_AoDai_PhuongAnh", pa_wp, "SkirtFlow",
            tint_rgba=(1.0, 1.0, 1.0, 1.0) if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else (0.98, 0.84, 0.88, 1.0),
            tex_name=pa_aodai_tex, rough=0.62,
        )
        attach_accessory_preview(
            r, "Gear_AoDai_PhuongAnh_Back", pa_wp, "Hips",
            tint_rgba=(1.0, 1.0, 1.0, 1.0) if (TEX_DIR / "outfit_pa_ao_dai.png").exists() else (0.98, 0.84, 0.88, 1.0),
            tex_name=pa_aodai_tex, rough=0.62,
        )
    add_camera(scene, (0.0, 0.92, -4.55), (0.0, 0.83, 0.0), lens_mm=50.0)
    out2 = PREVIEWS_DIR / "blender_phuong_anh_front_34_back.png"
    scene.render.filepath = str(out2)
    bpy.ops.render.render(write_still=True)
    rendered.append(out2)

    # ------------------------------------------------------------------
    # PREVIEW 3: blender_phuong_anh_4outfits_preview.png (All 4 Full-Body Outfits + Accessories!)
    # ------------------------------------------------------------------
    scene = setup_studio_scene(1600, 900, samples)
    outfits = [
        # 1. Áo Dài
        (-1.12, {
            "face_tex": pa_face_tex, "shirt_tex": pa_aodai_tex,
            "shirt_tint": (1.0, 1.0, 1.0, 1.0),
            "trousers_rgba": (0.96, 0.94, 0.92, 1.0), "shoes_rgba": (0.90, 0.80, 0.74, 1.0),
            "hair_rgba": (0.07, 0.05, 0.045, 1.0), "accent_rgba": (0.98, 0.95, 0.88, 1.0),
            "accent_rough": 0.18, "accent_metal": 0.15, "skin_rgba": (0.925, 0.768, 0.655, 1.0),
        }, [
            ("Hair_PhuongAnh_Flowing", "Head", None, "", 0.72),
            ("Hair_PhuongAnh_FlowTail", "HairFlow", None, "", 0.72),
            ("Gear_AoDai_PhuongAnh", "SkirtFlow", (1.0, 1.0, 1.0, 1.0), pa_aodai_tex, 0.62),
            ("Gear_AoDai_PhuongAnh_Back", "Hips", (1.0, 1.0, 1.0, 1.0), pa_aodai_tex, 0.62),
        ]),
        # 2. Island Midi + SunHat + StrawBag + PearlNecklace
        (-0.37, {
            "face_tex": pa_face_tex, "shirt_tex": pa_midi_tex,
            "shirt_tint": (1.0, 1.0, 1.0, 1.0),
            "trousers_rgba": (0.64, 0.82, 0.94, 1.0), "shoes_rgba": (0.86, 0.72, 0.56, 1.0),
            "hair_rgba": (0.07, 0.05, 0.045, 1.0), "accent_rgba": (0.98, 0.95, 0.88, 1.0),
            "accent_rough": 0.18, "accent_metal": 0.15, "short_sleeves": True, "bare_shin": True,
            "skin_rgba": (0.925, 0.768, 0.655, 1.0),
        }, [
            ("Hair_PhuongAnh_Flowing", "Head", None, "", 0.72),
            ("Hair_PhuongAnh_FlowTail", "HairFlow", None, "", 0.72),
            ("Gear_MidiDress_PhuongAnh", "SkirtFlow", (1.0, 1.0, 1.0, 1.0), pa_midi_tex, 0.70),
            ("Accessory_PearlNecklace", "Chest", None, "", 0.18),
            ("Accessory_SunHat_Wide", "Head", None, "", 0.80),
            ("Accessory_StrawBag", "Chest", None, "", 0.80),
        ]),
        # 3. Home Chef + UpdoBun + KitchenApron (with prop_pa_apron_tex.png!)
        (0.37, {
            "face_tex": pa_face_tex, "shirt_tex": pa_chef_tex,
            "shirt_tint": (1.0, 1.0, 1.0, 1.0),
            "trousers_rgba": (0.28, 0.34, 0.42, 1.0), "shoes_rgba": (0.68, 0.56, 0.46, 1.0),
            "hair_rgba": (0.07, 0.05, 0.045, 1.0), "accent_rgba": (0.98, 0.95, 0.88, 1.0),
            "accent_rough": 0.18, "accent_metal": 0.15, "short_sleeves": True,
            "skin_rgba": (0.925, 0.768, 0.655, 1.0),
        }, [
            ("Hair_PhuongAnh_UpdoBun", "Head", None, "", 0.72),
            ("Gear_KitchenApron_PhuongAnh", "Chest", (1.0, 1.0, 1.0, 1.0), pa_apron_tex, 0.78),
        ]),
        # 4. Evening Silk
        (1.12, {
            "face_tex": pa_face_tex, "shirt_tex": pa_silk_tex,
            "shirt_tint": (1.0, 1.0, 1.0, 1.0),
            "trousers_rgba": (0.82, 0.76, 0.91, 1.0), "shoes_rgba": (0.92, 0.88, 0.94, 1.0),
            "hair_rgba": (0.07, 0.05, 0.045, 1.0), "accent_rgba": (0.98, 0.95, 0.88, 1.0),
            "accent_rough": 0.18, "accent_metal": 0.15, "short_sleeves": False,
            "skin_rgba": (0.925, 0.768, 0.655, 1.0),
        }, [
            ("Hair_PhuongAnh_Flowing", "Head", None, "", 0.72),
            ("Hair_PhuongAnh_FlowTail", "HairFlow", None, "", 0.72),
            ("Accessory_PearlNecklace", "Chest", None, "", 0.18),
        ]),
    ]
    for lx, cfg, accs in outfits:
        r = import_glb_instance(MODELS_DIR / "HumanoidPhuongAnh.glb", loc_g=(lx, 0.0, 0.0), rot_y_deg=-8.0 if lx > 0 else 8.0)
        style_imported_character(r, cfg)
        for acc_n, ab, tr, tn, rg in accs:
            is_h = acc_n.startswith("Hair_")
            attach_accessory_preview(r, acc_n, pa_wp, ab, tr, tn, rg, metal=0.02 if is_h else 0.0, specular=0.16 if is_h else 0.28)

    add_camera(scene, (0.0, 0.94, -5.05), (0.0, 0.85, 0.0), lens_mm=50.0)
    out3 = PREVIEWS_DIR / "blender_phuong_anh_4outfits_preview.png"
    scene.render.filepath = str(out3)
    bpy.ops.render.render(write_still=True)
    rendered.append(out3)

    # ------------------------------------------------------------------
    # PREVIEW 4: blender_face_hands_boots_closeup.png (Crisp 2x2 close-up inspection sheet!)
    # ------------------------------------------------------------------
    quad_paths = []
    # (a) Dual Portrait: Phương Anh + Male Commander faces, collars, earrings & necklace
    scene = setup_studio_scene(800, 450, samples)
    r_pa = import_glb_instance(MODELS_DIR / "HumanoidPhuongAnh.glb", loc_g=(-0.19, 0.0, 0.0), rot_y_deg=14.0)
    style_imported_character(r_pa, pa_cfg)
    attach_accessory_preview(r_pa, "Hair_PhuongAnh_Flowing", pa_wp, "Head", rough=0.72, metal=0.02, specular=0.16)
    attach_accessory_preview(r_pa, "Hair_PhuongAnh_FlowTail", pa_wp, "HairFlow", rough=0.72, metal=0.02, specular=0.16)
    r_ma = import_glb_instance(MODELS_DIR / "HumanoidRig.glb", loc_g=(0.19, -0.09, 0.0), rot_y_deg=-16.0)
    style_imported_character(r_ma, {
        "face_tex": "face_male_medium.png", "shirt_tex": "uniform_ceremonial_white.png",
        "trousers_rgba": (0.94, 0.95, 0.98, 1.0), "shoes_rgba": (0.10, 0.10, 0.11, 1.0),
        "hair_rgba": (0.06, 0.05, 0.05, 1.0), "accent_rgba": (0.20, 0.14, 0.09, 1.0),
    })
    add_camera(scene, (0.0, 1.46, -1.22), (0.0, 1.43, 0.0), lens_mm=65.0)
    p4a = PREVIEWS_DIR / "_tmp_closeup_faces.png"
    scene.render.filepath = str(p4a)
    bpy.ops.render.render(write_still=True)
    quad_paths.append(p4a)

    # (b) Phương Anh 3/4 portrait close-up showing sculpted nose, lips, cheekbones, pearl earrings, necklace & updo bun!
    scene = setup_studio_scene(800, 450, samples)
    r_pa2 = import_glb_instance(MODELS_DIR / "HumanoidPhuongAnh.glb", loc_g=(0.0, 0.0, 0.0), rot_y_deg=34.0)
    style_imported_character(r_pa2, pa_cfg)
    attach_accessory_preview(r_pa2, "Hair_PhuongAnh_UpdoBun", pa_wp, "Head", rough=0.72, metal=0.02, specular=0.16)
    add_camera(scene, (0.0, 1.47, -0.78), (0.0, 1.45, 0.0), lens_mm=76.0)
    p4b = PREVIEWS_DIR / "_tmp_closeup_pa_34.png"
    scene.render.filepath = str(p4b)
    bpy.ops.render.render(write_still=True)
    quad_paths.append(p4b)

    # (c) Hands close-up: Male Left Hand + Wristwatch (center-right) & Phương Anh Right Hand (center-left) framed side-by-side!
    scene = setup_studio_scene(800, 450, samples)
    # Place Male so his LEFT hand (at local x = -0.237) sits at x = +0.065; Phương Anh's RIGHT hand (+0.198) sits at x = -0.075!
    r_hm = import_glb_instance(MODELS_DIR / "HumanoidRig.glb", loc_g=(0.31, 0.0, 0.0), rot_y_deg=18.0)
    style_imported_character(r_hm, {
        "face_tex": "face_male_medium.png", "shirt_tex": "uniform_khaki.png",
        "short_sleeves": True, "skin_rgba": (0.831, 0.635, 0.494, 1.0),
        "trousers_rgba": (0.28, 0.34, 0.22, 1.0), "accent_rgba": (0.14, 0.14, 0.16, 1.0),
        "accent_rough": 0.24, "accent_metal": 0.65,
    })
    r_hf = import_glb_instance(MODELS_DIR / "HumanoidPhuongAnh.glb", loc_g=(-0.27, 0.04, 0.0), rot_y_deg=-18.0)
    style_imported_character(r_hf, dict(pa_cfg, short_sleeves=True))
    add_camera(scene, (0.0, 0.85, -0.68), (0.0, 0.83, -0.01), lens_mm=75.0)
    p4c = PREVIEWS_DIR / "_tmp_closeup_hands.png"
    scene.render.filepath = str(p4c)
    bpy.ops.render.render(write_still=True)
    quad_paths.append(p4c)

    # (d) Footwear close-up: Male combat boots + Phương Anh seamless ankle & ballet flats resting flat on Y = 0.000!
    scene = setup_studio_scene(800, 450, samples)
    r_bm = import_glb_instance(MODELS_DIR / "HumanoidRig.glb", loc_g=(-0.22, 0.0, 0.0), rot_y_deg=26.0)
    style_imported_character(r_bm, {
        "face_tex": "face_male_medium.png", "shirt_tex": "uniform_navy_k82.png",
        "trousers_rgba": (0.14, 0.20, 0.32, 1.0), "shoes_rgba": (0.09, 0.09, 0.10, 1.0),
    })
    r_bf = import_glb_instance(MODELS_DIR / "HumanoidPhuongAnh.glb", loc_g=(0.22, 0.0, 0.0), rot_y_deg=-26.0)
    style_imported_character(r_bf, dict(pa_cfg, bare_shin=True, shoes_rgba=(0.82, 0.66, 0.58, 1.0)))
    add_camera(scene, (0.0, 0.16, -0.96), (0.0, 0.10, -0.02), lens_mm=62.0)
    p4d = PREVIEWS_DIR / "_tmp_closeup_boots.png"
    scene.render.filepath = str(p4d)
    bpy.ops.render.render(write_still=True)
    quad_paths.append(p4d)

    out4 = PREVIEWS_DIR / "blender_face_hands_boots_closeup.png"
    stitch_2x2_png(quad_paths, out4)
    for qp in quad_paths:
        if qp.exists():
            qp.unlink()
    rendered.append(out4)

    # ------------------------------------------------------------------
    # PREVIEW 5: blender_accessories_pack.png (ALL 10 detached 1-DC accessories in a clean 2x5 studio grid!)
    # ------------------------------------------------------------------
    scene = setup_studio_scene(1600, 900, samples)
    acc_layout = [
        # Top row (5 items): Flowing Crown, Updo Bun, Non La, Wide SunHat, Press Camera
        ("Hair_PhuongAnh_Flowing",       (-1.12, 0.90,  0.00),  32.0, 1.25, "", None),
        ("Hair_PhuongAnh_UpdoBun",       (-0.56, 0.90,  0.00), 148.0, 1.38, "", None),
        ("Accessory_NonLa",              ( 0.00, 0.88,  0.00),  15.0, 1.08, "", None),
        ("Accessory_SunHat_Wide",        ( 0.56, 0.90,  0.00), 152.0, 1.04, "", None),
        ("Accessory_PressCamera",        ( 1.12, 0.98,  0.00),  24.0, 1.40, "", None),
        # Bottom row (5 items): Flowing Tail, Ao Dai Panels, Midi Skirt, Kitchen Apron, Straw Bag
        ("Hair_PhuongAnh_FlowTail",      (-1.12, 0.48, -0.18), 155.0, 1.05, "", None),
        ("Gear_AoDai_PhuongAnh",         (-0.58, 0.58, -0.18),  22.0, 0.78, pa_aodai_tex, (1.0, 1.0, 1.0, 1.0)),
        ("Gear_MidiDress_PhuongAnh",     ( 0.00, 0.50, -0.18),  18.0, 0.84, pa_midi_tex, (1.0, 1.0, 1.0, 1.0)),
        ("Gear_KitchenApron_PhuongAnh",  ( 0.54, 0.62, -0.18), -18.0, 0.76, pa_apron_tex, (1.0, 1.0, 1.0, 1.0)),
        ("Accessory_StrawBag",           ( 0.90, 0.52, -0.18), -26.0, 0.96, "", None),
    ]
    for acc_n, loc_g, ry, sc, tname, tint in acc_layout:
        inst = import_glb_instance(CHAR_ACC_DIR / f"{acc_n}.glb", loc_g=loc_g, rot_y_deg=ry, scale=sc)
        is_h = acc_n.startswith("Hair_")
        for mobj in find_mesh_objects(inst):
            for slot in mobj.material_slots:
                if not slot.material:
                    continue
                mat = slot.material.copy()
                slot.material = mat
                _bind_preview_mat(
                    mat,
                    tint if tint else (1.0, 1.0, 1.0, 1.0),
                    tname,
                    True,
                    0.72 if is_h else 0.62,
                    0.02 if is_h else (0.08 if "Camera" in acc_n else 0.0),
                    use_cloth_normal=bool(tname),
                    specular=0.16 if is_h else 0.28,
                )

    add_camera(scene, (0.0, 0.72, -4.35), (0.0, 0.62, -0.08), lens_mm=48.0)
    out5 = PREVIEWS_DIR / "blender_accessories_pack.png"
    scene.render.filepath = str(out5)
    bpy.ops.render.render(write_still=True)
    rendered.append(out5)

    return rendered


def stitch_2x2_png(paths: List[Path], out_path: Path) -> None:
    """Composites 4 equal-size PNG images into a 2x2 grid using pure bpy.data.images (no external packages)."""
    imgs = [bpy.data.images.load(str(p)) for p in paths]
    w, h = imgs[0].size[0], imgs[0].size[1]
    W, H = w * 2, h * 2
    dst = bpy.data.images.new("Stitched2x2", width=W, height=H, alpha=True)
    buf = [0.0] * (W * H * 4)

    # Blender images are stored bottom-to-top!
    # placements: (img_idx, x_off, y_off) -> 0=top-left, 1=top-right, 2=bot-left, 3=bot-right
    placements = [(0, 0, h), (1, w, h), (2, 0, 0), (3, w, 0)]
    for idx, xo, yo in placements:
        px = list(imgs[idx].pixels)
        for row in range(h):
            src_start = row * w * 4
            dst_start = ((yo + row) * W + xo) * 4
            buf[dst_start:dst_start + w * 4] = px[src_start:src_start + w * 4]

    # Subtle 4px neutral divider cross
    for x in range(W):
        for y in (h - 2, h - 1, h, h + 1):
            p = (y * W + x) * 4
            buf[p:p + 4] = [0.18, 0.20, 0.24, 1.0]
    for y in range(H):
        for x in (w - 2, w - 1, w, w + 1):
            p = (y * W + x) * 4
            buf[p:p + 4] = [0.18, 0.20, 0.24, 1.0]

    dst.pixels.foreach_set(buf)
    dst.filepath_raw = str(out_path)
    dst.file_format = "PNG"
    dst.save()


# ==============================================================================
# MAIN PIPELINE
# ==============================================================================
def main() -> None:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    rigs_only = "--rigs-only" in argv
    acc_only = "--accessories-only" in argv
    render_only = "--render-only" in argv
    lineup_only = "--lineup-only" in argv
    run_all = not (rigs_only or acc_only or render_only or lineup_only)

    samples = 36
    if "--samples" in argv:
        si = argv.index("--samples")
        if si + 1 < len(argv):
            samples = max(8, int(argv[si + 1]))

    face_contract = load_face_uv_contract()
    print(f"[V10-Blender] Blender {bpy.app.version_string} | Face UV contract: {face_contract}")

    manifest = {}
    if MANIFEST_PATH.exists():
        try:
            manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        except Exception:
            manifest = {}
    manifest.setdefault("version", "10.0.0")
    manifest.setdefault("generator", f"Blender {bpy.app.version_string} (scripts/blender_generate_v10_characters.py)")
    manifest.setdefault("coordinate_system", "Godot 4.7.2 glTF 2.0 (+Y up, -Z forward, flat soles Y=0.000)")
    manifest.setdefault("rigs", {})
    manifest.setdefault("accessories", {})

    if run_all or rigs_only:
        print("\n=== STEP 1: BUILDING & EXPORTING 5 25-BONE CHARACTER RIGS ===")
        for variant in RIG_VARIANTS:
            clear_scene()
            arm_obj, mesh_obj, meta = build_character_rig(variant, face_contract)
            out_path = MODELS_DIR / meta["filename"]
            stats = export_active_glb(out_path, is_rig=True)

            # Strict self-assertions on exported GLB
            assert stats["bone_names"] == BONE_NAMES_25, f"Bone mismatch in {out_path.name}: {stats['bone_names']}"
            assert stats["has_color_0"], f"Missing COLOR_0 in {out_path.name}"
            assert abs(stats["min"][1]) < 0.003, f"Shoe sole Y != 0 in {out_path.name}: min_y={stats['min'][1]}"
            assert abs(stats["min"][2]) > abs(stats["max"][2]) * 0.9 or variant == "monk_elder", f"Orientation check: {stats}"

            manifest["rigs"][variant] = {
                "path": f"res://assets/models/{meta['filename']}",
                "filename": meta["filename"],
                "verts": stats["verts"],
                "tris": stats["tris"],
                "height_m": stats["height_m"],
                "bounds_min": stats["min"],
                "bounds_max": stats["max"],
                "bone_names": stats["bone_names"],
                "surfaces": stats["surfaces"],
                "palm_r": PALM_CENTER_R,
                "palm_l": PALM_CENTER_L,
                "head_pivot_offset": meta["head_pivot_offset"],
                "hips_pivot_offset": meta["hips_pivot_offset"],
            }
            print(
                f"  [RIG] {meta['filename']:22s} | {stats['bytes']/1024:6.1f} KB | "
                f"{stats['verts']:4d} verts | {stats['tris']:4d} tris | "
                f"H={stats['height_m']:.3f}m | minY={stats['min'][1]:.4f} | "
                f"bones={len(stats['bone_names'])} | surfs={len(stats['surfaces'])}"
            )

    if run_all or acc_only:
        only_acc = None
        if "--only-accessory" in argv:
            ai = argv.index("--only-accessory")
            if ai + 1 < len(argv):
                only_acc = argv[ai + 1]
        acc_targets = [a.strip() for a in only_acc.split(",") if a.strip()] if only_acc else ACCESSORY_LIST
        DOUBLE_SIDED_REQUIRED = {
            "Gear_AoDai_PhuongAnh",
            "Gear_AoDai_PhuongAnh_Back",
            "Gear_MidiDress_PhuongAnh",
            "Accessory_SunHat_Wide",
        }
        print(f"\n=== STEP 2: BUILDING & EXPORTING {len(acc_targets)} DETACHED 1-DC ACCESSORIES ===")
        for acc_key in acc_targets:
            clear_scene()
            obj, acc_meta = build_accessory_mesh(acc_key)
            out_path = CHAR_ACC_DIR / f"{acc_key}.glb"
            stats = export_active_glb(out_path, is_rig=False)
            assert len(stats["surfaces"]) == 1, f"Accessory {acc_key} must be strictly 1 DC! Got {stats['surfaces']}"
            assert stats["has_color_0"], f"Missing COLOR_0 in {acc_key}"
            is_ds = bool(stats["double_sided"][0]) if stats["double_sided"] else False
            if acc_key in DOUBLE_SIDED_REQUIRED:
                assert is_ds, f"Accessory {acc_key} MUST have doubleSided=true in glTF material!"
            manifest["accessories"][acc_key] = {
                "path": f"res://assets/models/characters/{acc_key}.glb",
                "filename": f"{acc_key}.glb",
                "attach_bone": acc_meta["attach_bone"],
                "local_offset": acc_meta["local_offset"],
                "local_rot_deg": acc_meta["local_rot_deg"],
                "verts": stats["verts"],
                "tris": stats["tris"],
                "bounds_min": stats["min"],
                "bounds_max": stats["max"],
                "surface": stats["surfaces"][0],
                "double_sided": is_ds,
            }
            print(
                f"  [ACC] {acc_key + '.glb':34s} | {stats['bytes']/1024:5.1f} KB | "
                f"{stats['verts']:4d} verts | {stats['tris']:4d} tris | "
                f"bone={acc_meta['attach_bone']:10s} | ds={str(is_ds):5s} | 1-DC={stats['surfaces'][0]}"
            )

    # Keep manifest accessories ordered cleanly per ACCESSORY_LIST
    ordered_acc = {}
    for k in ACCESSORY_LIST:
        if k in manifest["accessories"]:
            ordered_acc[k] = manifest["accessories"][k]
    for k, v in manifest["accessories"].items():
        if k not in ordered_acc:
            ordered_acc[k] = v
    manifest["accessories"] = ordered_acc
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"\n[MANIFEST] Written: {MANIFEST_PATH}")

    if run_all or render_only or lineup_only:
        print(f"\n=== STEP 3: RENDERING {'LINEUP ONLY' if lineup_only else '5 CYCLES STUDIO PREVIEWS'} (samples={samples}) ===")
        paths = render_5_previews(samples=samples, lineup_only=lineup_only)
        for p in paths:
            print(f"  [RENDER] {p} ({p.stat().st_size / 1024:.1f} KB)")

    print("\n[V10-Blender] ALL TASKS COMPLETE.")


if __name__ == "__main__":
    main()
