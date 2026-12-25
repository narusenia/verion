#!/usr/bin/env python3
"""Generate scenes/hair_subdiv_showcase.gltf showcasing Phase 5:
- Three 1,800-strand Catmull-Rom hair balls with Chiang (2016) physically based Hair BSDF
  (Blonde, Auburn/Ginger, Espresso Black) demonstrating R/TT/TRT highlights & backlit rim glow
- Loop-subdivided + true micro-displaced sculpted sphere with real geometric silhouette displacement
"""

import base64
import json
import math
import struct
from pathlib import Path


def make_plane(cx, cy, cz, sx, sz):
    hx, hz = sx * 0.5, sz * 0.5
    pos = [
        (cx - hx, cy, cz + hz),
        (cx + hx, cy, cz + hz),
        (cx + hx, cy, cz - hz),
        (cx - hx, cy, cz - hz),
    ]
    nrm = [(0.0, 1.0, 0.0)] * 4
    idx = [0, 1, 2, 0, 2, 3]
    return pos, nrm, idx


def make_icosahedron(cx, cy, cz, r):
    phi = (1.0 + math.sqrt(5.0)) * 0.5
    raw = [
        (-1, phi, 0), (1, phi, 0), (-1, -phi, 0), (1, -phi, 0),
        (0, -1, phi), (0, 1, phi), (0, -1, -phi), (0, 1, -phi),
        (phi, 0, -1), (phi, 0, 1), (-phi, 0, -1), (-phi, 0, 1),
    ]
    pos, nrm = [], []
    for x, y, z in raw:
        l = math.sqrt(x * x + y * y + z * z)
        nx, ny, nz = x / l, y / l, z / l
        pos.append((cx + r * nx, cy + r * ny, cz + r * nz))
        nrm.append((nx, ny, nz))
    idx = [
        0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
        1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
        3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
        4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1,
    ]
    return pos, nrm, idx


def make_uv_sphere(cx, cy, cz, r, rings=24, segs=36):
    pos, nrm, idx = [], [], []
    for j in range(rings + 1):
        theta = math.pi * j / rings
        st, ct = math.sin(theta), math.cos(theta)
        for i in range(segs + 1):
            phi = 2.0 * math.pi * i / segs
            nx, ny, nz = st * math.cos(phi), ct, st * math.sin(phi)
            pos.append((cx + r * nx, cy + r * ny, cz + r * nz))
            nrm.append((nx, ny, nz))
    stride = segs + 1
    for j in range(rings):
        for i in range(segs):
            a = j * stride + i
            b = a + 1
            c = a + stride
            d = c + 1
            idx.extend([a, b, c, b, d, c])
    return pos, nrm, idx


def look_at_matrix(eye, target, up=(0.0, 1.0, 0.0)):
    def sub(a, b):
        return (a[0] - b[0], a[1] - b[1], a[2] - b[2])

    def cross(a, b):
        return (
            a[1] * b[2] - a[2] * b[1],
            a[2] * b[0] - a[0] * b[2],
            a[0] * b[1] - a[1] * b[0],
        )

    def norm(v):
        l = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
        return (v[0] / l, v[1] / l, v[2] / l)

    z = norm(sub(eye, target))
    x = norm(cross(up, z))
    y = cross(z, x)
    return [
        x[0], x[1], x[2], 0.0,
        y[0], y[1], y[2], 0.0,
        z[0], z[1], z[2], 0.0,
        eye[0], eye[1], eye[2], 1.0,
    ]


def main():
    buf = bytearray()
    views = []
    accessors = []
    meshes = []

    def add_mesh(name, pos, nrm, idx, mat_idx):
        def pad4():
            while len(buf) % 4:
                buf.append(0)

        pad4()
        p_off = len(buf)
        for p in pos:
            buf.extend(struct.pack("<3f", *p))
        p_view = len(views)
        views.append({"buffer": 0, "byteOffset": p_off, "byteLength": len(buf) - p_off, "target": 34962})
        p_acc = len(accessors)
        accessors.append({
            "bufferView": p_view,
            "componentType": 5126,
            "count": len(pos),
            "type": "VEC3",
            "min": [min(p[a] for p in pos) for a in range(3)],
            "max": [max(p[a] for p in pos) for a in range(3)],
        })

        pad4()
        n_off = len(buf)
        for n in nrm:
            buf.extend(struct.pack("<3f", *n))
        n_view = len(views)
        views.append({"buffer": 0, "byteOffset": n_off, "byteLength": len(buf) - n_off, "target": 34962})
        n_acc = len(accessors)
        accessors.append({"bufferView": n_view, "componentType": 5126, "count": len(nrm), "type": "VEC3"})

        pad4()
        i_off = len(buf)
        for ii in idx:
            buf.extend(struct.pack("<I", ii))
        i_view = len(views)
        views.append({"buffer": 0, "byteOffset": i_off, "byteLength": len(buf) - i_off, "target": 34963})
        i_acc = len(accessors)
        accessors.append({"bufferView": i_view, "componentType": 5125, "count": len(idx), "type": "SCALAR"})

        mi = len(meshes)
        meshes.append({
            "name": name,
            "primitives": [{"attributes": {"POSITION": p_acc, "NORMAL": n_acc}, "indices": i_acc, "material": mat_idx}],
        })
        return mi

    materials = [
        {"name": "StudioFloor", "pbrMetallicRoughness": {"baseColorFactor": [0.18, 0.19, 0.21, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.65}},
        {"name": "ScalpDark", "pbrMetallicRoughness": {"baseColorFactor": [0.06, 0.05, 0.05, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.85}},
        {"name": "DisplacedGold", "pbrMetallicRoughness": {"baseColorFactor": [0.88, 0.68, 0.34, 1.0], "metallicFactor": 0.88, "roughnessFactor": 0.22}},
    ]

    m_floor = add_mesh("Floor", *make_plane(0.0, 0.0, 0.0, 20.0, 20.0), 0)
    m_scalp_l = add_mesh("ScalpLeft", *make_uv_sphere(-1.65, 0.56, 0.0, 0.30), 1)
    m_scalp_c = add_mesh("ScalpCenter", *make_uv_sphere(-0.55, 0.56, 0.0, 0.30), 1)
    m_scalp_r = add_mesh("ScalpRight", *make_uv_sphere(0.55, 0.56, 0.0, 0.30), 1)
    m_disp = add_mesh("SubdivDisplacedSculpt", *make_icosahedron(1.72, 0.52, 0.0, 0.42), 2)

    # Strong rim backlight + warm key light to show off Chiang R/TT/TRT highlights!
    key_mat = look_at_matrix((0.0, 0.0, 0.0), (-0.55, -0.70, -0.45))
    rim_mat = look_at_matrix((0.0, 0.0, 0.0), (0.25, -0.35, 0.90))
    cam_mat = look_at_matrix((0.05, 1.32, 4.45), (0.05, 0.52, 0.0))

    gltf = {
        "asset": {"version": "2.0", "generator": "verion-hair-subdiv-showcase"},
        "extensionsUsed": ["KHR_lights_punctual"],
        "extensions": {
            "KHR_lights_punctual": {
                "lights": [
                    {"name": "KeyLight", "type": "directional", "color": [1.0, 0.96, 0.90], "intensity": 3.4},
                    {"name": "RimBacklight", "type": "directional", "color": [1.0, 0.85, 0.68], "intensity": 4.8},
                ]
            }
        },
        "scene": 0,
        "scenes": [{
            "name": "HairSubdivShowcase",
            "nodes": [0, 1, 2, 3, 4, 5, 6, 7],
            "extras": {
                "verion_curves": [
                    {
                        "center": [-1.65, 0.56, 0.0],
                        "base_radius": 0.31,
                        "strand_count": 1800,
                        "strand_length": 0.56,
                        "root_radius": 0.0048,
                        "radial_segments": 4,
                        "subdivisions": 2,
                        "melanin": 0.14,
                        "melanin_redness": 0.35,
                        "roughness": 0.26,
                        "radial_roughness": 0.30,
                        "coat": 0.15,
                        "seed": 11,
                    },
                    {
                        "center": [-0.55, 0.56, 0.0],
                        "base_radius": 0.31,
                        "strand_count": 1800,
                        "strand_length": 0.56,
                        "root_radius": 0.0048,
                        "radial_segments": 4,
                        "subdivisions": 2,
                        "melanin": 0.45,
                        "melanin_redness": 0.85,
                        "roughness": 0.28,
                        "radial_roughness": 0.32,
                        "coat": 0.12,
                        "seed": 23,
                    },
                    {
                        "center": [0.55, 0.56, 0.0],
                        "base_radius": 0.31,
                        "strand_count": 1800,
                        "strand_length": 0.56,
                        "root_radius": 0.0048,
                        "radial_segments": 4,
                        "subdivisions": 2,
                        "melanin": 0.84,
                        "melanin_redness": 0.20,
                        "roughness": 0.22,
                        "radial_roughness": 0.28,
                        "coat": 0.25,
                        "seed": 37,
                    },
                ]
            },
        }],
        "nodes": [
            {"name": "Floor", "mesh": m_floor},
            {"name": "ScalpLeft", "mesh": m_scalp_l},
            {"name": "ScalpCenter", "mesh": m_scalp_c},
            {"name": "ScalpRight", "mesh": m_scalp_r},
            {
                "name": "SubdivDisplacedSculpt",
                "mesh": m_disp,
                "extras": {"verion_subdiv": {"levels": 4, "displace_scale": 0.14, "displace_freq": 8.0}},
            },
            {"name": "Camera", "camera": 0, "matrix": cam_mat},
            {"name": "KeyLight", "extensions": {"KHR_lights_punctual": {"light": 0}}, "matrix": key_mat},
            {"name": "RimBacklight", "extensions": {"KHR_lights_punctual": {"light": 1}}, "matrix": rim_mat},
        ],
        "cameras": [{"name": "MainCam", "type": "perspective", "perspective": {"yfov": math.radians(36.0), "znear": 0.05}}],
        "meshes": meshes,
        "materials": materials,
        "buffers": [{"uri": "data:application/octet-stream;base64," + base64.b64encode(bytes(buf)).decode("ascii"), "byteLength": len(buf)}],
        "bufferViews": views,
        "accessors": accessors,
    }

    out = Path("scenes/hair_subdiv_showcase.gltf")
    out.write_text(json.dumps(gltf, indent=2))
    print(f"Wrote {out} ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
