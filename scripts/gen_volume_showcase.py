#!/usr/bin/env python3
"""Generate scenes/volume_showcase.gltf showcasing Phase 4 Heterogeneous Volumes:
- Sunlit multi-scattering cumulus cloud (forward-scattering HG phase + Ratio Tracking shadows)
- Rising fire-and-smoke combustion plume (Planck blackbody volumetric emission + dark smoke)
- Metallic & dielectric reference spheres on a matte studio floor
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


def make_uv_sphere(cx, cy, cz, r, rings=32, segs=48):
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


def make_cylinder(cx, cy, cz, r, h, segs=48):
    pos, nrm, idx = [], [], []
    # Top cap
    top_c = 0
    pos.append((cx, cy + h, cz))
    nrm.append((0.0, 1.0, 0.0))
    for i in range(segs):
        phi = 2.0 * math.pi * i / segs
        pos.append((cx + r * math.cos(phi), cy + h, cz + r * math.sin(phi)))
        nrm.append((0.0, 1.0, 0.0))
    for i in range(segs):
        a = 1 + i
        b = 1 + (i + 1) % segs
        idx.extend([top_c, b, a])
    # Side wall
    base = len(pos)
    for i in range(segs + 1):
        phi = 2.0 * math.pi * i / segs
        nx, nz = math.cos(phi), math.sin(phi)
        pos.append((cx + r * nx, cy, cz + r * nz))
        nrm.append((nx, 0.0, nz))
        pos.append((cx + r * nx, cy + h, cz + r * nz))
        nrm.append((nx, 0.0, nz))
    for i in range(segs):
        a = base + 2 * i
        b = a + 1
        c = a + 2
        d = a + 3
        idx.extend([a, c, b, b, c, d])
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
    # glTF column-major 4x4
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
        p_len = len(buf) - p_off
        p_view = len(views)
        views.append({"buffer": 0, "byteOffset": p_off, "byteLength": p_len, "target": 34962})
        pmin = [min(p[a] for p in pos) for a in range(3)]
        pmax = [max(p[a] for p in pos) for a in range(3)]
        p_acc = len(accessors)
        accessors.append({
            "bufferView": p_view,
            "componentType": 5126,
            "count": len(pos),
            "type": "VEC3",
            "min": pmin,
            "max": pmax,
        })

        pad4()
        n_off = len(buf)
        for n in nrm:
            buf.extend(struct.pack("<3f", *n))
        n_len = len(buf) - n_off
        n_view = len(views)
        views.append({"buffer": 0, "byteOffset": n_off, "byteLength": n_len, "target": 34962})
        n_acc = len(accessors)
        accessors.append({
            "bufferView": n_view,
            "componentType": 5126,
            "count": len(nrm),
            "type": "VEC3",
        })

        pad4()
        i_off = len(buf)
        for ii in idx:
            buf.extend(struct.pack("<I", ii))
        i_len = len(buf) - i_off
        i_view = len(views)
        views.append({"buffer": 0, "byteOffset": i_off, "byteLength": i_len, "target": 34963})
        i_acc = len(accessors)
        accessors.append({
            "bufferView": i_view,
            "componentType": 5125,
            "count": len(idx),
            "type": "SCALAR",
        })

        mi = len(meshes)
        meshes.append({
            "name": name,
            "primitives": [{
                "attributes": {"POSITION": p_acc, "NORMAL": n_acc},
                "indices": i_acc,
                "material": mat_idx,
            }],
        })
        return mi

    materials = [
        {
            "name": "FloorMatte",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.28, 0.30, 0.34, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.72,
            },
        },
        {
            "name": "PedestalStone",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.16, 0.17, 0.19, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.55,
            },
        },
        {
            "name": "ChromeSphere",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.92, 0.93, 0.96, 1.0],
                "metallicFactor": 1.0,
                "roughnessFactor": 0.06,
            },
        },
    ]

    m_floor = add_mesh("Floor", *make_plane(0.0, 0.0, 0.0, 30.0, 30.0), 0)
    m_ped_fire = add_mesh("FirePedestal", *make_cylinder(1.55, 0.0, -0.1, 0.85, 0.18), 1)
    m_sphere = add_mesh("ChromeBall", *make_uv_sphere(0.0, 0.48, 0.65, 0.48), 2)

    # Low warm golden sun backlighting the cumulus cloud for dramatic silver lining + long floor shadow
    sun_dir_node = look_at_matrix((0.0, 0.0, 0.0), (-0.75, -0.52, 0.42))
    # Subtle cool sky fill light from the front-right
    fill_dir_node = look_at_matrix((0.0, 0.0, 0.0), (0.45, -0.65, -0.60))

    cam_mat = look_at_matrix((0.15, 1.95, 6.2), (0.05, 1.35, -0.15))

    gltf = {
        "asset": {"version": "2.0", "generator": "verion-volume-showcase"},
        "extensionsUsed": ["KHR_lights_punctual"],
        "extensions": {
            "KHR_lights_punctual": {
                "lights": [
                    {
                        "name": "GoldenSun",
                        "type": "directional",
                        "color": [1.0, 0.88, 0.72],
                        "intensity": 5.5,
                    },
                    {
                        "name": "SkyFill",
                        "type": "directional",
                        "color": [0.42, 0.58, 0.85],
                        "intensity": 0.65,
                    },
                ]
            }
        },
        "scene": 0,
        "scenes": [{
            "name": "VolumeShowcase",
            "nodes": [0, 1, 2, 3, 4, 5],
            "extras": {
                "verion_volumes": [
                    {
                        "kind": "cloud",
                        "dims": [64, 48, 64],
                        "bounds_min": [-3.0, 0.55, -1.6],
                        "bounds_max": [-0.05, 2.85, 1.1],
                        "albedo": [0.97, 0.97, 0.99],
                        "anisotropy": 0.62,
                        "density_scale": 14.0,
                        "seed": 19,
                    },
                    {
                        "kind": "plume",
                        "dims": [64, 80, 64],
                        "bounds_min": [0.55, 0.16, -1.1],
                        "bounds_max": [2.55, 3.25, 0.9],
                        "albedo": [0.36, 0.35, 0.37],
                        "anisotropy": 0.35,
                        "density_scale": 12.0,
                        "emission_scale": 28.0,
                        "seed": 37,
                    },
                ]
            },
        }],
        "nodes": [
            {"name": "Floor", "mesh": m_floor},
            {"name": "FirePedestal", "mesh": m_ped_fire},
            {"name": "ChromeBall", "mesh": m_sphere},
            {"name": "Camera", "camera": 0, "matrix": cam_mat},
            {"name": "GoldenSun", "extensions": {"KHR_lights_punctual": {"light": 0}}, "matrix": sun_dir_node},
            {"name": "SkyFill", "extensions": {"KHR_lights_punctual": {"light": 1}}, "matrix": fill_dir_node},
        ],
        "cameras": [{
            "name": "MainCam",
            "type": "perspective",
            "perspective": {"yfov": math.radians(38.0), "znear": 0.05},
        }],
        "meshes": meshes,
        "materials": materials,
        "buffers": [{
            "uri": "data:application/octet-stream;base64," + base64.b64encode(bytes(buf)).decode("ascii"),
            "byteLength": len(buf),
        }],
        "bufferViews": views,
        "accessors": accessors,
    }

    out = Path("scenes/volume_showcase.gltf")
    out.write_text(json.dumps(gltf, indent=2))
    print(f"Wrote {out} ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
