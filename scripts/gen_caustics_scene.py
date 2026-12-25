#!/usr/bin/env python3
"""Generates scenes/caustics_showcase.gltf — an all-in-one Verion RT (M9) optical showcase:
  1. Gold metal ring casting a classic cardioid reflective caustic
  2. Dispersive crystal glass sphere casting a focused refractive caustic with rainbow fringe
  3. Shallow stone pool with rippled water (IOR 1.333) showing SDS underwater caustics
  4. 45-degree flint-glass Newton prism fanning a continuous CIE 1931 spectrum onto the floor
  5. Thin-film iridescent sphere (KHR_materials_iridescence) with angle-dependent Airy color shift

Self-contained glTF 2.0 (embedded base64 geometry). Usage: gen_caustics_scene.py OUT_FILE"""
import base64
import json
import math
import struct
import sys


def vsub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vcross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def vdot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def vnorm(a):
    l = math.sqrt(vdot(a, a))
    return (a[0] / l, a[1] / l, a[2] / l) if l > 1e-12 else (0.0, 1.0, 0.0)


def mat3_to_quat(x, y, z):
    """Converts orthonormal right-handed columns (x, y, z) to glTF quaternion [qx, qy, qz, qw]."""
    m00, m01, m02 = x[0], y[0], z[0]
    m10, m11, m12 = x[1], y[1], z[1]
    m20, m21, m22 = x[2], y[2], z[2]
    tr = m00 + m11 + m22
    if tr > 0.0:
        s = math.sqrt(tr + 1.0) * 2.0
        qw = 0.25 * s
        qx = (m21 - m12) / s
        qy = (m02 - m20) / s
        qz = (m10 - m01) / s
    elif m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2.0
        qw = (m21 - m12) / s
        qx = 0.25 * s
        qy = (m01 + m10) / s
        qz = (m02 + m20) / s
    elif m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2.0
        qw = (m02 - m20) / s
        qx = (m01 + m10) / s
        qy = 0.25 * s
        qz = (m12 + m21) / s
    else:
        s = math.sqrt(1.0 + m22 - m00 - m11) * 2.0
        qw = (m10 - m01) / s
        qx = (m02 + m20) / s
        qy = (m12 + m21) / s
        qz = 0.25 * s
    return [qx, qy, qz, qw]


def look_at_quat(eye, target, up=(0.0, 1.0, 0.0)):
    """glTF node rotation so local -Z points from `eye` toward `target`."""
    z = vnorm(vsub(eye, target))
    if abs(vdot(z, up)) > 0.999:
        up = (0.0, 0.0, -1.0)
    x = vnorm(vcross(up, z))
    y = vcross(z, x)
    return mat3_to_quat(x, y, z)


def sphere_mesh(radius=1.0, stacks=40, slices=64):
    pos, nrm, idx = [], [], []
    for i in range(stacks + 1):
        th = math.pi * i / stacks
        st, ct = math.sin(th), math.cos(th)
        for j in range(slices + 1):
            ph = 2.0 * math.pi * j / slices
            n = (st * math.cos(ph), ct, st * math.sin(ph))
            nrm.append(n)
            pos.append((n[0] * radius, n[1] * radius, n[2] * radius))
    stride = slices + 1
    for i in range(stacks):
        for j in range(slices):
            a = i * stride + j
            b = a + stride
            idx += [a, a + 1, b, a + 1, b + 1, b]
    return pos, nrm, idx


def ring_mesh(r_inner, r_outer, height, segs=96):
    """Flat-faceted / smooth curved metallic ring resting on y = 0..height for cardioid caustics."""
    pos, nrm, idx = [], [], []

    def add_quad(p0, p1, p2, p3, n0, n1, n2, n3):
        base = len(pos)
        pos.extend([p0, p1, p2, p3])
        nrm.extend([n0, n1, n2, n3])
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])

    for i in range(segs):
        a0 = 2.0 * math.pi * i / segs
        a1 = 2.0 * math.pi * (i + 1) / segs
        c0, s0 = math.cos(a0), math.sin(a0)
        c1, s1 = math.cos(a1), math.sin(a1)
        # Outer cylindrical wall (outward normal)
        add_quad(
            (r_outer * c0, 0.0, r_outer * s0),
            (r_outer * c0, height, r_outer * s0),
            (r_outer * c1, height, r_outer * s1),
            (r_outer * c1, 0.0, r_outer * s1),
            (c0, 0.0, s0), (c0, 0.0, s0), (c1, 0.0, s1), (c1, 0.0, s1),
        )
        # Inner cylindrical wall (inward normal -> focuses cardioid caustic!)
        add_quad(
            (r_inner * c0, 0.0, r_inner * s0),
            (r_inner * c1, 0.0, r_inner * s1),
            (r_inner * c1, height, r_inner * s1),
            (r_inner * c0, height, r_inner * s0),
            (-c0, 0.0, -s0), (-c1, 0.0, -s1), (-c1, 0.0, -s1), (-c0, 0.0, -s0),
        )
        # Top rim (+Y)
        add_quad(
            (r_inner * c0, height, r_inner * s0),
            (r_inner * c1, height, r_inner * s1),
            (r_outer * c1, height, r_outer * s1),
            (r_outer * c0, height, r_outer * s0),
            (0, 1, 0), (0, 1, 0), (0, 1, 0), (0, 1, 0),
        )
        # Bottom rim (-Y)
        add_quad(
            (r_inner * c0, 0.0, r_inner * s0),
            (r_outer * c0, 0.0, r_outer * s0),
            (r_outer * c1, 0.0, r_outer * s1),
            (r_inner * c1, 0.0, r_inner * s1),
            (0, -1, 0), (0, -1, 0), (0, -1, 0), (0, -1, 0),
        )
    return pos, nrm, idx


def flat_prism_mesh(half_base, height, half_z):
    """45-degree-apex triangular glass prism with sharp flat outward CCW normals."""
    v = [
        (-half_base, 0.0, -half_z),
        (half_base, 0.0, -half_z),
        (0.0, height, -half_z),
        (-half_base, 0.0, half_z),
        (half_base, 0.0, half_z),
        (0.0, height, half_z),
    ]
    faces = [
        (0, 2, 1),          # -Z
        (3, 4, 5),          # +Z
        (0, 1, 4, 3),       # -Y bottom
        (0, 3, 5, 2),       # left slope
        (1, 2, 5, 4),       # right slope
    ]
    pos, nrm, idx = [], [], []
    for f in faces:
        pts = [v[k] for k in f]
        n = vnorm(vcross(vsub(pts[1], pts[0]), vsub(pts[2], pts[0])))
        base = len(pos)
        for p in pts:
            pos.append(p)
            nrm.append(n)
        for k in range(1, len(pts) - 1):
            idx.extend([base, base + k, base + k + 1])
    return pos, nrm, idx


def box_mesh(sx, sy, sz):
    hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    v = [
        (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
        (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz),
    ]
    faces = [
        (0, 3, 2, 1),  # -Z
        (4, 5, 6, 7),  # +Z
        (0, 1, 5, 4),  # -Y
        (3, 7, 6, 2),  # +Y
        (1, 2, 6, 5),  # +X
        (0, 4, 7, 3),  # -X
    ]
    pos, nrm, idx = [], [], []
    for f in faces:
        pts = [v[k] for k in f]
        n = vnorm(vcross(vsub(pts[1], pts[0]), vsub(pts[2], pts[0])))
        base = len(pos)
        for p in pts:
            pos.append(p)
            nrm.append(n)
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])
    return pos, nrm, idx


def rippled_water_mesh(half_x, half_z, nx=48, nz=48, amp=0.032):
    """Smooth undulating refractive water surface (outward +Y CCW winding) for SDS pool caustics."""
    pos, nrm, idx = [], [], []
    kx = 2.0 * math.pi / (half_x * 0.72)
    kz = 2.0 * math.pi / (half_z * 0.72)
    for j in range(nz + 1):
        z = -half_z + 2.0 * half_z * j / nz
        for i in range(nx + 1):
            x = -half_x + 2.0 * half_x * i / nx
            # Interference of two wave trains gives natural organic pool caustic webs.
            y = amp * (
                0.65 * math.cos(x * kx) * math.cos(z * kz)
                + 0.35 * math.sin((x + z) * kx * 0.85) * math.cos((x - z) * kz * 0.65)
            )
            dydx = amp * (
                -0.65 * kx * math.sin(x * kx) * math.cos(z * kz)
                + 0.35 * (
                    kx * 0.85 * math.cos((x + z) * kx * 0.85) * math.cos((x - z) * kz * 0.65)
                    - kz * 0.65 * math.sin((x + z) * kx * 0.85) * math.sin((x - z) * kz * 0.65)
                )
            )
            dydz = amp * (
                -0.65 * kz * math.cos(x * kx) * math.sin(z * kz)
                + 0.35 * (
                    kx * 0.85 * math.cos((x + z) * kx * 0.85) * math.cos((x - z) * kz * 0.65)
                    + kz * 0.65 * math.sin((x + z) * kx * 0.85) * math.sin((x - z) * kz * 0.65)
                )
            )
            n = vnorm((-dydx, 1.0, -dydz))
            pos.append((x, y, z))
            nrm.append(n)
    stride = nx + 1
    for j in range(nz):
        for i in range(nx):
            a = j * stride + i
            b = a + stride
            idx += [a, b, a + 1, a + 1, b, b + 1]
    return pos, nrm, idx


def quad_mesh(p0, p1, p2, p3):
    n = vnorm(vcross(vsub(p1, p0), vsub(p2, p0)))
    return [p0, p1, p2, p3], [n] * 4, [0, 1, 2, 0, 2, 3]


def main(out_path):
    blob, views, accs, meshes, nodes = bytearray(), [], [], [], []

    def add_buf(fmt, values, comp, typ, target, bounds=False):
        off = len(blob)
        flat = [x for v in values for x in (v if isinstance(v, (tuple, list)) else [v])]
        blob.extend(struct.pack("<" + fmt * len(flat), *flat))
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": off, "byteLength": len(blob) - off, "target": target})
        acc = {"bufferView": len(views) - 1, "componentType": comp, "count": len(values), "type": typ}
        if bounds:
            acc["min"] = [min(v[k] for v in values) for k in range(3)]
            acc["max"] = [max(v[k] for v in values) for k in range(3)]
        accs.append(acc)
        return len(accs) - 1

    materials = {
        "stage_floor": {
            "name": "stage_floor",
            "pbrMetallicRoughness": {"baseColorFactor": [0.46, 0.46, 0.48, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.90},
            "extensions": {"KHR_materials_ior": {"ior": 1.0}},
        },
        "backdrop": {
            "name": "backdrop",
            "pbrMetallicRoughness": {"baseColorFactor": [0.07, 0.08, 0.11, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.95},
            "extensions": {"KHR_materials_ior": {"ior": 1.0}},
        },
        "pool_floor": {
            "name": "pool_floor",
            "pbrMetallicRoughness": {"baseColorFactor": [0.58, 0.82, 0.90, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9},
            "extensions": {"KHR_materials_ior": {"ior": 1.0}},
        },
        "pool_rim": {
            "name": "pool_rim",
            "pbrMetallicRoughness": {"baseColorFactor": [0.22, 0.23, 0.26, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.65},
        },
        "water": {
            "name": "water",
            "pbrMetallicRoughness": {"baseColorFactor": [0.96, 0.99, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.0},
            "extensions": {
                "KHR_materials_transmission": {"transmissionFactor": 1.0},
                "KHR_materials_ior": {"ior": 1.333},
            },
        },
        "crystal_sphere": {
            "name": "crystal_sphere",
            "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.0},
            "extensions": {
                "KHR_materials_transmission": {"transmissionFactor": 1.0},
                "KHR_materials_ior": {"ior": 1.54},
                "KHR_materials_dispersion": {"dispersion": 1.2},
            },
        },
        "flint_prism": {
            "name": "flint_prism",
            "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.0},
            "extensions": {
                "KHR_materials_transmission": {"transmissionFactor": 1.0},
                "KHR_materials_ior": {"ior": 1.54},
                "KHR_materials_dispersion": {"dispersion": 2.6},
            },
        },
        "gold_ring": {
            "name": "gold_ring",
            "pbrMetallicRoughness": {"baseColorFactor": [1.0, 0.80, 0.32, 1.0], "metallicFactor": 1.0, "roughnessFactor": 0.0},
        },
        "iridescent_soap": {
            "name": "iridescent_soap",
            "pbrMetallicRoughness": {"baseColorFactor": [0.02, 0.02, 0.03, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.02},
            "extensions": {
                "KHR_materials_ior": {"ior": 1.45},
                "KHR_materials_iridescence": {
                    "iridescenceFactor": 1.0,
                    "iridescenceIor": 2.0,
                    "iridescenceThicknessMinimum": 440.0,
                    "iridescenceThicknessMaximum": 440.0,
                },
            },
        },
        "soft_panel": {
            "name": "soft_panel",
            "pbrMetallicRoughness": {"baseColorFactor": [0.0, 0.0, 0.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 1.0},
            "emissiveFactor": [0.92, 0.95, 1.0],
            "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 0.65}},
        },
        "irid_card": {
            "name": "irid_card",
            "pbrMetallicRoughness": {"baseColorFactor": [0.0, 0.0, 0.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 1.0},
            "emissiveFactor": [1.0, 1.0, 1.0],
            "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.6}},
        },
    }
    mat_idx = {k: i for i, k in enumerate(materials)}

    def add_mesh(pos, nrm, idx, mat_name):
        p = add_buf("f", pos, 5126, "VEC3", 34962, True)
        n = add_buf("f", nrm, 5126, "VEC3", 34962)
        i = add_buf("I", idx, 5125, "SCALAR", 34963)
        meshes.append({"primitives": [{"attributes": {"POSITION": p, "NORMAL": n}, "indices": i, "material": mat_idx[mat_name]}]})
        return len(meshes) - 1

    # 1) Studio stage floor & dark slate back wall + broad dim studio ceiling fill + reflection card behind camera
    m_floor = add_mesh(*quad_mesh((-6.0, 0.0, -4.5), (-6.0, 0.0, 5.0), (6.0, 0.0, 5.0), (6.0, 0.0, -4.5)), "stage_floor")
    m_back = add_mesh(*quad_mesh((-6.0, 0.0, -3.2), (6.0, 0.0, -3.2), (6.0, 5.5, -3.2), (-6.0, 5.5, -3.2)), "backdrop")
    m_fill = add_mesh(*quad_mesh((-4.5, 4.8, -2.5), (4.5, 4.8, -2.5), (4.5, 4.8, 3.5), (-4.5, 4.8, 3.5)), "soft_panel")
    # Studio reflector card behind/right of camera (out of view) so the thin-film iridescent sphere shows vivid full-hemisphere Airy color bands!
    m_card = add_mesh(*quad_mesh((0.8, 0.5, 4.6), (4.6, 0.5, 4.6), (4.6, 3.6, 4.6), (0.8, 3.6, 4.6)), "irid_card")
    nodes.append({"name": "floor", "mesh": m_floor})
    nodes.append({"name": "backdrop", "mesh": m_back})
    nodes.append({"name": "soft_fill", "mesh": m_fill})
    nodes.append({"name": "irid_reflector_card", "mesh": m_card})

    # 2) Gold Metal Ring (front-left) -> height/diameter tuned so near-wall shadow covers the entire ring
    #    interior while 93% of the far inner wall reflects a blazing heart-shaped cardioid inside the shadow!
    m_ring = add_mesh(*ring_mesh(0.42, 0.48, 0.36, segs=96), "gold_ring")
    nodes.append({"name": "gold_ring", "mesh": m_ring, "translation": [-1.35, 0.001, 0.78]})

    # 3) Crystal Glass Sphere (back-left) -> sharp refracted caustic with rainbow fringe on open floor!
    m_sphere = add_mesh(*sphere_mesh(0.42, stacks=40, slices=64), "crystal_sphere")
    nodes.append({"name": "crystal_sphere", "mesh": m_sphere, "translation": [-1.45, 0.42, -0.78]})

    # 4) Shallow Stone Water Pool (center-front) -> SDS underwater caustic web!
    pw, pd, ph = 1.24, 1.08, 0.28
    px, pz = -0.05, 0.62
    wall_t = 0.065
    m_pool_floor = add_mesh(*quad_mesh((-pw * 0.5, 0.005, -pd * 0.5), (-pw * 0.5, 0.005, pd * 0.5), (pw * 0.5, 0.005, pd * 0.5), (pw * 0.5, 0.005, -pd * 0.5)), "pool_floor")
    m_water = add_mesh(*rippled_water_mesh(pw * 0.5, pd * 0.5, nx=48, nz=44, amp=0.028), "water")
    m_wall_x = add_mesh(*box_mesh(pw + 2 * wall_t, ph, wall_t), "pool_rim")
    m_wall_z = add_mesh(*box_mesh(wall_t, ph, pd), "pool_rim")
    nodes.append({"name": "pool_floor", "mesh": m_pool_floor, "translation": [px, 0.0, pz]})
    nodes.append({"name": "pool_water", "mesh": m_water, "translation": [px, 0.22, pz]})
    nodes.append({"name": "pool_wall_n", "mesh": m_wall_x, "translation": [px, ph * 0.5, pz - pd * 0.5 - wall_t * 0.5]})
    nodes.append({"name": "pool_wall_s", "mesh": m_wall_x, "translation": [px, ph * 0.5, pz + pd * 0.5 + wall_t * 0.5]})
    nodes.append({"name": "pool_wall_w", "mesh": m_wall_z, "translation": [px - pw * 0.5 - wall_t * 0.5, ph * 0.5, pz]})
    nodes.append({"name": "pool_wall_e", "mesh": m_wall_z, "translation": [px + pw * 0.5 + wall_t * 0.5, ph * 0.5, pz]})

    # 5) 45-degree Flint-Glass Prism (center-back) -> blazing unobstructed rainbow spectrum across right-mid floor!
    m_prism = add_mesh(*flat_prism_mesh(0.24, 0.58, 0.36), "flint_prism")
    nodes.append({"name": "flint_prism", "mesh": m_prism, "translation": [0.42, 0.36, -0.68]})
    m_stand = add_mesh(*box_mesh(0.46, 0.36, 0.06), "pool_rim")
    nodes.append({"name": "prism_stand_b", "mesh": m_stand, "translation": [0.42, 0.18, -1.01]})
    nodes.append({"name": "prism_stand_f", "mesh": m_stand, "translation": [0.42, 0.18, -0.35]})

    # 6) Thin-Film Iridescent Sphere (front-right, clear of prism rainbow!) -> angle-dependent Airy rainbow!
    m_irid = add_mesh(*sphere_mesh(0.38, stacks=40, slices=64), "iridescent_soap")
    nodes.append({"name": "iridescent_sphere", "mesh": m_irid, "translation": [1.55, 0.38, 0.72]})

    # Lights:
    # 0: Low-angle oblique key spot illuminating the gold ring & crystal sphere -> crisp cardioid + rainbow lens focus!
    # 1: Dedicated tight spotlight aimed horizontally through the flint prism -> vivid unobstructed rainbow on floor!
    # 2: Overhead tight pool spotlight -> blazing turquoise SDS underwater caustics without washing out the stage!
    lights = [
        {
            "name": "key_caustic_spot",
            "type": "spot",
            "color": [1.0, 0.96, 0.88],
            "intensity": 72.0,
            "spot": {"innerConeAngle": 0.24, "outerConeAngle": 0.54},
        },
        {
            "name": "prism_beam_spot",
            "type": "spot",
            "color": [1.0, 1.0, 1.0],
            "intensity": 165.0,
            "spot": {"innerConeAngle": 0.035, "outerConeAngle": 0.085},
        },
        {
            "name": "pool_overhead_spot",
            "type": "spot",
            "color": [0.96, 0.99, 1.0],
            "intensity": 65.0,
            "spot": {"innerConeAngle": 0.18, "outerConeAngle": 0.36},
        },
    ]

    # Grazing ~21-deg elevation from left so gold ring's near-wall shadow covers its interior floor
    # while the sunlit far inner wall focuses a crisp golden heart-shaped cardioid inside the dark shadow!
    key_pos = (-4.05, 1.18, 0.32)
    key_tgt = (-1.35, 0.20, 0.05)
    nodes.append({
        "name": "key_caustic_spot",
        "translation": list(key_pos),
        "rotation": look_at_quat(key_pos, key_tgt),
        "extensions": {"KHR_lights_punctual": {"light": 0}},
    })

    prism_pos = (-0.95, 0.66, -0.68)
    prism_tgt = (0.42, 0.66, -0.68)
    nodes.append({
        "name": "prism_beam_spot",
        "translation": list(prism_pos),
        "rotation": look_at_quat(prism_pos, prism_tgt),
        "extensions": {"KHR_lights_punctual": {"light": 1}},
    })

    pool_spot_pos = (0.08, 3.15, 0.72)
    pool_spot_tgt = (-0.05, 0.0, 0.62)
    nodes.append({
        "name": "pool_overhead_spot",
        "translation": list(pool_spot_pos),
        "rotation": look_at_quat(pool_spot_pos, pool_spot_tgt),
        "extensions": {"KHR_lights_punctual": {"light": 2}},
    })

    # Hero framing camera
    cam_eye = (0.12, 2.38, 3.85)
    cam_tgt = (0.10, 0.18, 0.02)
    nodes.append({
        "name": "camera",
        "camera": 0,
        "translation": list(cam_eye),
        "rotation": look_at_quat(cam_eye, cam_tgt),
    })

    gltf = {
        "asset": {"version": "2.0", "generator": "scripts/gen_caustics_scene.py"},
        "extensionsUsed": [
            "KHR_lights_punctual",
            "KHR_materials_ior",
            "KHR_materials_emissive_strength",
            "KHR_materials_transmission",
            "KHR_materials_dispersion",
            "KHR_materials_iridescence",
        ],
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": list(materials.values()),
        "cameras": [{
            "type": "perspective",
            "perspective": {"yfov": math.radians(40.0), "znear": 0.05, "aspectRatio": 16.0 / 9.0},
        }],
        "extensions": {"KHR_lights_punctual": {"lights": lights}},
        "buffers": [{
            "byteLength": len(blob),
            "uri": "data:application/octet-stream;base64," + base64.b64encode(bytes(blob)).decode(),
        }],
        "bufferViews": views,
        "accessors": accs,
    }
    with open(out_path, "w") as f:
        json.dump(gltf, f, separators=(",", ":"))
    print(f"Wrote {out_path} ({len(blob)} bytes geometry, {len(meshes)} meshes)")


if __name__ == "__main__":
    main(sys.argv[1])
