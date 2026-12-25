#!/usr/bin/env python3
"""Generate scenes/shader_graph_showcase.gltf showcasing Phase 6 GPU Procedural Shader Graph VM:
- Carrara Marble sphere (Wave + fBm distortion + ColorRamp + Roughness ramp + BumpNoise)
- Walnut Wood sphere (Mapping + Ring Wave + ColorRamp + BumpNoise)
- Voronoi Fractured Stone sphere (Voronoi3D DistanceToEdge + ColorRamp + BumpNoise)
- 3D Procedural Checkerboard studio floor — 100% procedural GPU bytecode with ZERO image textures!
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


def make_uv_sphere(cx, cy, cz, r, rings=40, segs=64):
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
        {
            "name": "ProceduralCheckerFloor",
            "pbrMetallicRoughness": {"baseColorFactor": [0.5, 0.5, 0.5, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.35},
            "extras": {
                "verion_shader_graph": {
                    "preset": "checker",
                    "scale": 1.25,
                    "color_a": [0.62, 0.63, 0.65],
                    "color_b": [0.16, 0.17, 0.20],
                }
            },
        },
        {
            "name": "ProceduralCarraraMarble",
            "pbrMetallicRoughness": {"baseColorFactor": [0.9, 0.9, 0.9, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.12},
            "extras": {
                "verion_shader_graph": {
                    "preset": "marble",
                    "scale": 2.4,
                    "base_color": [0.92, 0.90, 0.86],
                    "vein_color": [0.14, 0.15, 0.19],
                }
            },
        },
        {
            "name": "ProceduralWalnutWood",
            "pbrMetallicRoughness": {"baseColorFactor": [0.5, 0.3, 0.1, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.30},
            "extras": {
                "verion_shader_graph": {
                    "preset": "wood",
                    "scale": 3.2,
                    "light_color": [0.56, 0.34, 0.16],
                    "dark_color": [0.14, 0.07, 0.03],
                }
            },
        },
        {
            "name": "ProceduralVoronoiStone",
            "pbrMetallicRoughness": {"baseColorFactor": [0.5, 0.5, 0.5, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.40},
            "extras": {
                "verion_shader_graph": {
                    "preset": "voronoi_stone",
                    "scale": 3.8,
                    "stone_color": [0.46, 0.44, 0.41],
                    "crevice_color": [0.06, 0.07, 0.08],
                }
            },
        },
    ]

    m_floor = add_mesh("Floor", *make_plane(0.0, 0.0, 0.0, 24.0, 24.0), 0)
    m_s1 = add_mesh("MarbleSphere", *make_uv_sphere(-1.35, 0.58, 0.0, 0.58), 1)
    m_s2 = add_mesh("WoodSphere", *make_uv_sphere(0.0, 0.58, 0.0, 0.58), 2)
    m_s3 = add_mesh("StoneSphere", *make_uv_sphere(1.35, 0.58, 0.0, 0.58), 3)

    key_mat = look_at_matrix((0.0, 0.0, 0.0), (-0.55, -0.75, -0.35))
    cam_mat = look_at_matrix((0.0, 1.35, 3.85), (0.0, 0.55, 0.0))

    gltf = {
        "asset": {"version": "2.0", "generator": "verion-shader-graph-showcase"},
        "extensionsUsed": ["KHR_lights_punctual"],
        "extensions": {
            "KHR_lights_punctual": {
                "lights": [
                    {"name": "KeySun", "type": "directional", "color": [1.0, 0.96, 0.90], "intensity": 3.2},
                ]
            }
        },
        "scene": 0,
        "scenes": [{"name": "ShaderGraphShowcase", "nodes": [0, 1, 2, 3, 4, 5]}],
        "nodes": [
            {"name": "Floor", "mesh": m_floor},
            {"name": "MarbleSphere", "mesh": m_s1},
            {"name": "WoodSphere", "mesh": m_s2},
            {"name": "StoneSphere", "mesh": m_s3},
            {"name": "Camera", "camera": 0, "matrix": cam_mat},
            {"name": "KeySun", "extensions": {"KHR_lights_punctual": {"light": 0}}, "matrix": key_mat},
        ],
        "cameras": [{"name": "MainCam", "type": "perspective", "perspective": {"yfov": math.radians(36.0), "znear": 0.05}}],
        "meshes": meshes,
        "materials": materials,
        "buffers": [{"uri": "data:application/octet-stream;base64," + base64.b64encode(bytes(buf)).decode("ascii"), "byteLength": len(buf)}],
        "bufferViews": views,
        "accessors": accessors,
    }

    out = Path("scenes/shader_graph_showcase.gltf")
    out.write_text(json.dumps(gltf, indent=2))
    print(f"Wrote {out} ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
