#!/usr/bin/env python3
"""Writes a self-contained glTF 2.0 animation scene for M8 temporal evaluation (REQ-QA-003).

Contains:
  - Camera motion (pan + slight dolly)
  - Rigid moving & rotating PBR metal sphere
  - Rigid moving & rotating Toon + Outline sphere
  - Character-like deforming capsule/pillar driven by glTF morph target weights (Toon + Outline)
  - Moving point light casting moving shadows and shifting Toon bands

Usage: gen_video_scene.py OUT_FILE
"""
import base64
import json
import math
import struct
import sys


def uv_sphere(rings=28, segs=48, radius=0.75):
    pos, nrm, idx = [], [], []
    for i in range(rings + 1):
        t = math.pi * i / rings
        for j in range(segs + 1):
            p = 2 * math.pi * j / segs
            nx = math.sin(t) * math.cos(p)
            ny = math.cos(t)
            nz = math.sin(t) * math.sin(p)
            pos.append((nx * radius, ny * radius, nz * radius))
            nrm.append((nx, ny, nz))
    for i in range(rings):
        for j in range(segs):
            a = i * (segs + 1) + j
            b = (i + 1) * (segs + 1) + j
            idx += [a, a + 1, b, a + 1, b + 1, b]
    return pos, nrm, idx


def deforming_pillar(rings=24, segs=32, radius=0.45, height=1.8):
    """Vertical cylinder with a bend + squash-stretch morph target delta."""
    pos, nrm, idx = [], [], []
    dpos, dnrm = [], []
    for i in range(rings + 1):
        v = i / rings
        y = v * height
        bend = 0.45 * (v * v)
        swell = 1.0 + 0.18 * math.sin(math.pi * v)
        for j in range(segs + 1):
            a = 2 * math.pi * j / segs
            cx, cz = math.cos(a), math.sin(a)
            px, py, pz = cx * radius, y, cz * radius
            pos.append((px, py, pz))
            nrm.append((cx, 0.0, cz))
            # Morph target: bend along +X and squash slightly in Y while swelling radially.
            tx = cx * radius * swell + bend
            ty = y * 0.92
            tz = cz * radius * swell
            dpos.append((tx - px, ty - py, tz - pz))
            dnrm.append((0.0, 0.0, 0.0))
    for i in range(rings):
        for j in range(segs):
            a = i * (segs + 1) + j
            b = (i + 1) * (segs + 1) + j
            idx += [a, b, a + 1, a + 1, b, b + 1]
    return pos, nrm, idx, dpos, dnrm


def quat_y(deg):
    h = math.radians(deg) / 2.0
    return [0.0, math.sin(h), 0.0, math.cos(h)]


def main(path):
    sp_p, sp_n, sp_i = uv_sphere()
    pil_p, pil_n, pil_i, pil_dp, pil_dn = deforming_pillar()
    floor_p = [(-8, 0, -6), (8, 0, -6), (8, 0, 6), (-8, 0, 6)]
    floor_n = [(0, 1, 0)] * 4
    floor_i = [0, 3, 2, 0, 2, 1]
    wall_p = [(-8, 0, -4), (8, 0, -4), (8, 6, -4), (-8, 6, -4)]
    wall_n = [(0, 0, 1)] * 4
    wall_i = [0, 1, 2, 0, 2, 3]

    blob = bytearray()
    views, accs = [], []

    def add(fmt, values, comp_type, typ, target=None, bounds=False):
        off = len(blob)
        flat = [x for v in values for x in (v if isinstance(v, (tuple, list)) else [v])]
        blob.extend(struct.pack("<" + fmt * len(flat), *flat))
        while len(blob) % 4:
            blob.append(0)
        view = {"buffer": 0, "byteOffset": off, "byteLength": len(blob) - off}
        if target is not None:
            view["target"] = target
        views.append(view)
        acc = {
            "bufferView": len(views) - 1,
            "componentType": comp_type,
            "count": len(values),
            "type": typ,
        }
        if bounds:
            if isinstance(values[0], (tuple, list)):
                dim = len(values[0])
                acc["min"] = [min(v[k] for v in values) for k in range(dim)]
                acc["max"] = [max(v[k] for v in values) for k in range(dim)]
            else:
                acc["min"] = [min(values)]
                acc["max"] = [max(values)]
        accs.append(acc)
        return len(accs) - 1

    # Meshes: 0 = floor, 1 = wall, 2 = metal sphere, 3 = toon sphere, 4 = deforming toon pillar
    meshes = []
    for pos, nrm, idx, mat in [
        (floor_p, floor_n, floor_i, 0),
        (wall_p, wall_n, wall_i, 0),
        (sp_p, sp_n, sp_i, 1),
        (sp_p, sp_n, sp_i, 2),
    ]:
        p = add("f", pos, 5126, "VEC3", 34962, True)
        n = add("f", nrm, 5126, "VEC3", 34962)
        i = add("I", idx, 5125, "SCALAR", 34963)
        meshes.append(
            {"primitives": [{"attributes": {"POSITION": p, "NORMAL": n}, "indices": i, "material": mat}]}
        )

    pp = add("f", pil_p, 5126, "VEC3", 34962, True)
    pn = add("f", pil_n, 5126, "VEC3", 34962)
    pi = add("I", pil_i, 5125, "SCALAR", 34963)
    pdp = add("f", pil_dp, 5126, "VEC3", 34962, True)
    pdn = add("f", pil_dn, 5126, "VEC3", 34962)
    meshes.append(
        {
            "weights": [0.0],
            "primitives": [
                {
                    "attributes": {"POSITION": pp, "NORMAL": pn},
                    "indices": pi,
                    "material": 3,
                    "targets": [{"POSITION": pdp, "NORMAL": pdn}],
                }
            ],
        }
    )

    toon_sphere = {
        "hybridSurface": {"diffuse": 1.0, "specular": 1.0, "shadow": 1.0, "outline": 1.0},
        "toonRamp": {
            "thresholds": [0.25, 0.65],
            "feather": 0.03,
            "palette": [[0.22, 0.28, 0.55], [0.58, 0.68, 0.92], [1.0, 1.0, 1.0]],
        },
        "stylizedSpecular": {"size": 0.09, "feather": 0.02, "strength": 1.0},
        "outlineStyle": {"width": 1.5, "color": [0.05, 0.05, 0.08]},
    }
    toon_pillar = {
        "hybridSurface": {"diffuse": 1.0, "specular": 0.5, "shadow": 1.0, "outline": 1.0},
        "toonRamp": {
            "thresholds": [0.3, 0.7],
            "feather": 0.03,
            "palette": [[0.45, 0.22, 0.25], [0.85, 0.45, 0.42], [1.0, 0.88, 0.82]],
        },
        "outlineStyle": {"width": 1.5, "color": [0.06, 0.03, 0.05]},
    }

    materials = [
        {"pbrMetallicRoughness": {"baseColorFactor": [0.72, 0.72, 0.74, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.85}},
        {"pbrMetallicRoughness": {"baseColorFactor": [0.85, 0.78, 0.65, 1.0], "metallicFactor": 0.95, "roughnessFactor": 0.22}},
        {
            "pbrMetallicRoughness": {"baseColorFactor": [0.32, 0.55, 0.88, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.4},
            "extensions": {"VERION_materials_stylization": toon_sphere},
        },
        {
            "pbrMetallicRoughness": {"baseColorFactor": [0.88, 0.42, 0.38, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.45},
            "extensions": {"VERION_materials_stylization": toon_pillar},
        },
    ]

    # Keyframes across [0.0, 1.0] seconds (5 keys so motion is smooth over 8..24 frames)
    times = [0.0, 0.25, 0.5, 0.75, 1.0]
    t_acc = add("f", times, 5126, "SCALAR", bounds=True)

    # Node 2: metal sphere translates & rotates
    metal_t = add("f", [(-1.8 + 0.6 * t, 0.75, -0.4 + 0.3 * math.sin(math.pi * t)) for t in times], 5126, "VEC3")
    metal_r = add("f", [quat_y(90.0 * t) for t in times], 5126, "VEC4")

    # Node 3: toon sphere translates & rotates
    toon_t = add("f", [(1.6 - 0.5 * t, 0.75 + 0.25 * math.sin(math.pi * t), 0.2) for t in times], 5126, "VEC3")
    toon_r = add("f", [quat_y(-120.0 * t) for t in times], 5126, "VEC4")

    # Node 4: deforming pillar morph weight oscillates smoothly 0 -> 1 -> 0
    pillar_w = add("f", [math.sin(math.pi * t) for t in times], 5126, "SCALAR")

    # Node 5: camera pans gently in X and dollies slightly in Z
    cam_t = add("f", [(-0.4 + 0.8 * t, 1.55, 5.2 - 0.3 * t) for t in times], 5126, "VEC3")
    cam_r = add("f", [quat_y(-4.0 + 8.0 * t) for t in times], 5126, "VEC4")

    # Node 6: moving key point light
    light_t = add("f", [(-2.5 + 5.0 * t, 3.6, 2.2 - 0.8 * math.sin(math.pi * t)) for t in times], 5126, "VEC3")

    doc = {
        "asset": {"version": "2.0"},
        "extensionsUsed": ["KHR_lights_punctual", "VERION_materials_stylization"],
        "scene": 0,
        "scenes": [{"nodes": [0, 1, 2, 3, 4, 5, 6, 7]}],
        "nodes": [
            {"mesh": 0},
            {"mesh": 1},
            {"mesh": 2, "translation": [-1.8, 0.75, -0.4]},
            {"mesh": 3, "translation": [1.6, 0.75, 0.2]},
            {"mesh": 4, "translation": [0.0, 0.0, -0.2]},
            {"camera": 0, "translation": [-0.4, 1.55, 5.2], "rotation": quat_y(-4.0)},
            {"extensions": {"KHR_lights_punctual": {"light": 0}}, "translation": [-2.5, 3.6, 2.2]},
            {"extensions": {"KHR_lights_punctual": {"light": 1}}, "translation": [3.0, 2.5, 3.5]},
        ],
        "cameras": [{"type": "perspective", "perspective": {"yfov": 0.65, "znear": 0.1}}],
        "extensions": {
            "KHR_lights_punctual": {
                "lights": [
                    {"type": "point", "color": [1.0, 0.96, 0.9], "intensity": 42.0},
                    {"type": "point", "color": [0.65, 0.78, 1.0], "intensity": 14.0},
                ]
            }
        },
        "meshes": meshes,
        "materials": materials,
        "animations": [
            {
                "name": "eval_clip",
                "samplers": [
                    {"input": t_acc, "output": metal_t, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": metal_r, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": toon_t, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": toon_r, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": pillar_w, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": cam_t, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": cam_r, "interpolation": "LINEAR"},
                    {"input": t_acc, "output": light_t, "interpolation": "LINEAR"},
                ],
                "channels": [
                    {"sampler": 0, "target": {"node": 2, "path": "translation"}},
                    {"sampler": 1, "target": {"node": 2, "path": "rotation"}},
                    {"sampler": 2, "target": {"node": 3, "path": "translation"}},
                    {"sampler": 3, "target": {"node": 3, "path": "rotation"}},
                    {"sampler": 4, "target": {"node": 4, "path": "weights"}},
                    {"sampler": 5, "target": {"node": 5, "path": "translation"}},
                    {"sampler": 6, "target": {"node": 5, "path": "rotation"}},
                    {"sampler": 7, "target": {"node": 6, "path": "translation"}},
                ],
            }
        ],
        "bufferViews": views,
        "accessors": accs,
        "buffers": [
            {
                "byteLength": len(blob),
                "uri": "data:application/octet-stream;base64," + base64.b64encode(blob).decode("ascii"),
            }
        ],
    }

    with open(path, "w") as f:
        json.dump(doc, f)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: gen_video_scene.py OUT_FILE")
    main(sys.argv[1])
