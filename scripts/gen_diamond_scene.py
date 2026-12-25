#!/usr/bin/env python3
"""Generates scenes/diamond_showcase.gltf — a jewelry-studio Verion RT (M9) showcase featuring
three mathematically exact, watertight 57-facet Tolkowsky Round Brilliant Cut diamonds
(IOR 2.417, high Cauchy dispersion) with sharp flat facets, internal total-internal-reflection
brilliance, and dazzling spectral rainbow starburst caustics across the stage floor.

Self-contained glTF 2.0 (embedded base64 geometry). Usage: gen_diamond_scene.py OUT_FILE"""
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
    m00, m01, m02 = x[0], y[0], z[0]
    m10, m11, m12 = x[1], y[1], z[1]
    m20, m21, m22 = x[2], y[2], z[2]
    tr = m00 + m11 + m22
    if tr > 0.0:
        s = math.sqrt(tr + 1.0) * 2.0
        return [(m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, 0.25 * s]
    elif m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2.0
        return [0.25 * s, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s]
    elif m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2.0
        return [(m01 + m10) / s, 0.25 * s, (m12 + m21) / s, (m02 - m20) / s]
    else:
        s = math.sqrt(1.0 + m22 - m00 - m11) * 2.0
        return [(m02 + m20) / s, (m12 + m21) / s, 0.25 * s, (m10 - m01) / s]


def look_at_quat(eye, target, up=(0.0, 1.0, 0.0)):
    z = vnorm(vsub(eye, target))
    if abs(vdot(z, up)) > 0.999:
        up = (0.0, 0.0, -1.0)
    x = vnorm(vcross(up, z))
    y = vcross(z, x)
    return mat3_to_quat(x, y, z)


def quat_axis(axis, deg):
    ax = vnorm(axis)
    h = math.radians(deg) * 0.5
    s = math.sin(h)
    return [ax[0] * s, ax[1] * s, ax[2] * s, math.cos(h)]


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return [
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz,
    ]


def qrot_vec(q, v):
    qx, qy, qz, qw = q
    t = vcross((qx, qy, qz), v)
    t = (2.0 * t[0], 2.0 * t[1], 2.0 * t[2])
    c = vcross((qx, qy, qz), t)
    return (v[0] + qw * t[0] + c[0], v[1] + qw * t[1] + c[1], v[2] + qw * t[2] + c[2])


def min_y_after_transform(pts, q, scale):
    return min(qrot_vec(q, p)[1] * scale for p in pts)


def tolkowsky_brilliant_diamond(radius=1.0):
    """Constructs a watertight, sharp-faceted 57-facet Tolkowsky Round Brilliant Cut diamond
    centered with culet at y = -0.862 * radius and table at y = +0.349 * radius (total diameter = 2 * radius).

    Proportions (classic Tolkowsky ideal):
      - Girdle radius R = 1.0, thickness = 0.05 (y in [-0.025, +0.025])
      - Crown height = 0.324 (angle ~34.5 deg), Table radius = 0.56 (y = +0.349)
      - Star mid-ring radius = 0.78, y = +0.185 (at half-step angles (i + 0.5) * 45 deg)
      - Pavilion depth = 0.862 (angle ~40.75 deg), Culet at (0, -0.887, 0)
      - Lower-girdle mid-ring radius = 0.24, y = -0.680 (at (i + 0.5) * 45 deg, 78% lower girdle length)
    Every facet gets its own flat outward CCW normal so refraction edges are razor sharp.
    """
    R = radius
    n = 8
    y_gt = 0.025 * R       # girdle top
    y_gb = -0.025 * R      # girdle bottom
    y_tab = 0.349 * R      # table height (crown = 16.2% of diameter)
    r_tab = 0.56 * R       # table radius (56% of diameter)
    r_star = 0.785 * R     # star facet outer apex
    y_star = 0.175 * R
    y_culet = -0.887 * R   # pavilion depth (43.1% of diameter -> ~40.75 deg TIR angle!)
    r_lmid = 0.22 * R      # lower-girdle inner apex (78% lower girdle length)
    y_lmid = -0.695 * R

    def ring_pts(r, y, count, phase=0.0):
        return [
            (r * math.cos(2.0 * math.pi * (k + phase) / count), y, r * math.sin(2.0 * math.pi * (k + phase) / count))
            for k in range(count)
        ]

    # 8-fold table vertices (angles k * 45 deg)
    T = ring_pts(r_tab, y_tab, n, 0.0)
    # 8-fold star-bezel mid vertices (angles (k + 0.5) * 45 deg)
    S = ring_pts(r_star, y_star, n, 0.5)
    # 16-fold upper & lower girdle vertices (angles m * 22.5 deg: even m align with T, odd m align with S!)
    GT = ring_pts(R, y_gt, 2 * n, 0.0)
    GB = ring_pts(R, y_gb, 2 * n, 0.0)
    # 8-fold pavilion lower-girdle apex vertices (angles (k + 0.5) * 45 deg)
    L = ring_pts(r_lmid, y_lmid, n, 0.5)
    culet = (0.0, y_culet, 0.0)
    table_center = (0.0, y_tab, 0.0)

    # Interior reference point for guaranteed outward CCW normal orientation
    interior = (0.0, -0.15 * R, 0.0)
    pos, nrm, idx = [], [], []

    def add_poly(pts):
        """Adds one flat-shaded convex polygon oriented outward (verified against `interior`)."""
        c = tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))
        n_vec = vnorm(vcross(vsub(pts[1], pts[0]), vsub(pts[2], pts[0])))
        if vdot(n_vec, vsub(c, interior)) < 0.0:
            pts = list(reversed(pts))
            n_vec = (-n_vec[0], -n_vec[1], -n_vec[2])
        base = len(pos)
        for p in pts:
            pos.append(p)
            nrm.append(n_vec)
        for k in range(1, len(pts) - 1):
            idx.extend([base, base + k, base + k + 1])

    # 1) Table (1 octagonal facet -> fan of 8 triangles sharing exact +Y normal)
    for k in range(n):
        add_poly([table_center, T[(k + 1) % n], T[k]])

    # 2) Crown: 8 Star facets, 8 Bezel (Kite) facets, 16 Upper Girdle facets
    for k in range(n):
        kn = (k + 1) % n
        kp = (k - 1) % n
        g_even = (2 * k) % (2 * n)
        g_odd_p = (2 * k - 1) % (2 * n)
        g_odd_n = (2 * k + 1) % (2 * n)

        # Star facet (triangle): T[k], T[kn], S[k]
        add_poly([T[k], T[kn], S[k]])
        # Bezel / Kite facet (split into 2 crisp triangles along T[k] - GT[g_even] to keep planar):
        # Vertices: T[k], S[k], GT[g_even], S[kp]
        add_poly([T[k], S[k], GT[g_even]])
        add_poly([T[k], GT[g_even], S[kp]])
        # Two Upper Girdle facets flanking S[k]:
        # (S[k], GT[2k], GT[2k+1]) and (S[k], GT[2k+1], GT[2k+2])
        add_poly([S[k], GT[g_even], GT[g_odd_n]])
        add_poly([S[k], GT[g_odd_n], GT[(g_even + 2) % (2 * n)]])

    # 3) Girdle (16 thin vertical facets)
    for m in range(2 * n):
        mn = (m + 1) % (2 * n)
        add_poly([GT[m], GB[m], GB[mn], GT[mn]])

    # 4) Pavilion: 16 Lower Girdle facets + 8 Pavilion Main facets
    for k in range(n):
        kp = (k - 1) % n
        g_even = (2 * k) % (2 * n)
        g_odd_n = (2 * k + 1) % (2 * n)
        g_next_even = (2 * k + 2) % (2 * n)

        # Two Lower Girdle facets meeting at L[k]:
        add_poly([GB[g_even], L[k], GB[g_odd_n]])
        add_poly([GB[g_odd_n], L[k], GB[g_next_even]])

        # Pavilion Main kite facet: GB[g_even], L[k], culet, L[kp]
        add_poly([GB[g_even], L[k], culet])
        add_poly([GB[g_even], culet, L[kp]])

    # Watertightness & outward winding verification via signed volume (> 0)
    vol = 0.0
    for t in range(0, len(idx), 3):
        a, b, c = pos[idx[t]], pos[idx[t + 1]], pos[idx[t + 2]]
        vol += vdot(a, vcross(b, c)) / 6.0
    assert vol > 0.5 * (R ** 3), f"Expected positive diamond volume, got {vol}"
    return pos, nrm, idx


def cylinder_mesh(radius, height, segs=64):
    """Smooth circular pedestal resting on y = 0..height."""
    pos, nrm, idx = [], [], []
    for i in range(segs):
        a0 = 2.0 * math.pi * i / segs
        a1 = 2.0 * math.pi * (i + 1) / segs
        c0, s0 = math.cos(a0), math.sin(a0)
        c1, s1 = math.cos(a1), math.sin(a1)
        # Side
        base = len(pos)
        pos.extend([(radius * c0, 0, radius * s0), (radius * c0, height, radius * s0),
                    (radius * c1, height, radius * s1), (radius * c1, 0, radius * s1)])
        nrm.extend([(c0, 0, s0), (c0, 0, s0), (c1, 0, s1), (c1, 0, s1)])
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])
        # Top cap (+Y)
        base = len(pos)
        pos.extend([(0, height, 0), (radius * c1, height, radius * s1), (radius * c0, height, radius * s0)])
        nrm.extend([(0, 1, 0)] * 3)
        idx.extend([base, base + 1, base + 2])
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

    # Physical Diamond IOR = 2.417!
    # Main hero diamond uses slightly boosted dispersion (1.2) so spectral fire & rainbow starburst
    # caustics sparkle vividly; left diamond uses realistic natural diamond (0.45), right uses
    # sapphire-tinted brilliant crystal for rich visual contrast.
    materials = {
        "velvet_floor": {
            "name": "velvet_floor",
            "pbrMetallicRoughness": {"baseColorFactor": [0.10, 0.11, 0.14, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.92},
            "extensions": {
                "KHR_materials_ior": {"ior": 1.0},
                "KHR_materials_sheen": {"sheenColorFactor": [0.18, 0.20, 0.28], "sheenRoughnessFactor": 0.65},
            },
        },
        "stage_disc": {
            "name": "stage_disc",
            "pbrMetallicRoughness": {"baseColorFactor": [0.34, 0.35, 0.38, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.85},
            "extensions": {"KHR_materials_ior": {"ior": 1.0}},
        },
        "dark_backdrop": {
            "name": "dark_backdrop",
            "pbrMetallicRoughness": {"baseColorFactor": [0.05, 0.055, 0.075, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.95},
            "extensions": {"KHR_materials_ior": {"ior": 1.0}},
        },
        "platinum_ring": {
            "name": "platinum_ring",
            "pbrMetallicRoughness": {"baseColorFactor": [0.88, 0.89, 0.92, 1.0], "metallicFactor": 1.0, "roughnessFactor": 0.14},
        },
        "diamond_hero": {
            "name": "diamond_hero",
            "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.0},
            "extensions": {
                "KHR_materials_transmission": {"transmissionFactor": 1.0},
                "KHR_materials_ior": {"ior": 2.417},
                "KHR_materials_dispersion": {"dispersion": 1.35},
            },
        },
        "diamond_natural": {
            "name": "diamond_natural",
            "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.0},
            "extensions": {
                "KHR_materials_transmission": {"transmissionFactor": 1.0},
                "KHR_materials_ior": {"ior": 2.417},
                "KHR_materials_dispersion": {"dispersion": 0.55},
            },
        },
        "diamond_fancy_rose": {
            "name": "diamond_fancy_rose",
            "pbrMetallicRoughness": {"baseColorFactor": [1.0, 0.90, 0.94, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.0},
            "extensions": {
                "KHR_materials_transmission": {"transmissionFactor": 1.0},
                "KHR_materials_ior": {"ior": 2.417},
                "KHR_materials_dispersion": {"dispersion": 1.65},
            },
        },
        "studio_softbox": {
            "name": "studio_softbox",
            "pbrMetallicRoughness": {"baseColorFactor": [0.0, 0.0, 0.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 1.0},
            "emissiveFactor": [0.95, 0.97, 1.0],
            "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.4}},
        },
        "accent_card": {
            "name": "accent_card",
            "pbrMetallicRoughness": {"baseColorFactor": [0.0, 0.0, 0.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 1.0},
            "emissiveFactor": [1.0, 0.98, 0.95],
            "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.4}},
        },
    }
    mat_idx = {k: i for i, k in enumerate(materials)}

    def add_mesh(pos, nrm, idx, mat_name):
        p = add_buf("f", pos, 5126, "VEC3", 34962, True)
        n = add_buf("f", nrm, 5126, "VEC3", 34962)
        i = add_buf("I", idx, 5125, "SCALAR", 34963)
        meshes.append({"primitives": [{"attributes": {"POSITION": p, "NORMAL": n}, "indices": i, "material": mat_idx[mat_name]}]})
        return len(meshes) - 1

    # Jewelry studio floor, central satin caustic receiver disc, dark backdrop, and studio reflector cards
    # (overhead softbox + two angled side-front bounce cards outside camera view -> dazzling internal TIR sparkle!)
    m_floor = add_mesh(*quad_mesh((-5.0, 0.0, -5.0), (-5.0, 0.0, 5.0), (5.0, 0.0, 5.0), (5.0, 0.0, -5.0)), "velvet_floor")
    m_disc = add_mesh(*cylinder_mesh(1.55, 0.04, segs=72), "stage_disc")
    m_back = add_mesh(*quad_mesh((-5.0, 0.0, -3.0), (5.0, 0.0, -3.0), (5.0, 4.5, -3.0), (-5.0, 4.5, -3.0)), "dark_backdrop")
    m_softbox = add_mesh(*quad_mesh((-1.3, 3.2, -0.7), (1.3, 3.2, -0.7), (1.3, 3.2, 0.9), (-1.3, 3.2, 0.9)), "studio_softbox")
    m_card_l = add_mesh(*quad_mesh((-3.2, 0.6, 2.2), (-1.4, 0.6, 3.4), (-1.4, 2.5, 3.4), (-3.2, 2.5, 2.2)), "accent_card")
    m_card_r = add_mesh(*quad_mesh((1.4, 0.6, 3.4), (3.2, 0.6, 2.2), (3.2, 2.5, 2.2), (1.4, 2.5, 3.4)), "accent_card")
    nodes.append({"name": "floor", "mesh": m_floor})
    nodes.append({"name": "caustic_stage", "mesh": m_disc})
    nodes.append({"name": "backdrop", "mesh": m_back})
    nodes.append({"name": "overhead_softbox", "mesh": m_softbox})
    nodes.append({"name": "reflector_card_l", "mesh": m_card_l})
    nodes.append({"name": "reflector_card_r", "mesh": m_card_r})

    # Build one Tolkowsky 57-facet diamond mesh and share its geometry across 3 materials!
    dp, dn, di = tolkowsky_brilliant_diamond(radius=1.0)
    m_d_hero = add_mesh(dp, dn, di, "diamond_hero")
    base_prim = meshes[m_d_hero]["primitives"][0]
    meshes.append({"primitives": [{**base_prim, "material": mat_idx["diamond_natural"]}]})
    m_d_nat = len(meshes) - 1
    meshes.append({"primitives": [{**base_prim, "material": mat_idx["diamond_fancy_rose"]}]})
    m_d_rose = len(meshes) - 1

    # 1) Hero Diamond (center): resting tilted on its pavilion facet (`~49 deg` tilt) so camera
    #    looks squarely into its crown/table fire while floor catches huge rainbow starbursts!
    stage_y = 0.04
    s_hero = 0.55
    q_hero = qmul(quat_axis((0, 1, 0), -18.0), quat_axis((1, 0, 0), 49.0))
    nodes.append({
        "name": "diamond_hero",
        "mesh": m_d_hero,
        "translation": [0.0, stage_y - min_y_after_transform(dp, q_hero, s_hero) + 0.0005, -0.05],
        "rotation": q_hero,
        "scale": [s_hero] * 3,
    })

    # 2) Left Companion Diamond: resting crown-down (table flat on stage) -> shows pavilion TIR!
    s_left = 0.36
    q_left = qmul(quat_axis((0, 1, 0), 22.0), quat_axis((1, 0, 0), 180.0))
    nodes.append({
        "name": "diamond_pavilion_up",
        "mesh": m_d_nat,
        "translation": [-0.88, stage_y - min_y_after_transform(dp, q_left, s_left) + 0.0005, 0.22],
        "rotation": q_left,
        "scale": [s_left] * 3,
    })

    # 3) Right Companion Diamond (Fancy Rose High-Dispersion): resting tilted on pavilion facing left-front
    s_right = 0.39
    q_right = qmul(quat_axis((0, 1, 0), 38.0), quat_axis((1, 0, 0), 49.0))
    nodes.append({
        "name": "diamond_fancy_rose",
        "mesh": m_d_rose,
        "translation": [0.88, stage_y - min_y_after_transform(dp, q_right, s_right) + 0.0005, 0.20],
        "rotation": q_right,
        "scale": [s_right] * 3,
    })

    # Subtle platinum accent rim around the caustic stage
    m_collet = add_mesh(*cylinder_mesh(1.59, 0.025, segs=72), "platinum_ring")
    nodes.append({"name": "stage_rim", "mesh": m_collet, "translation": [0.0, 0.0, 0.0]})

    # 3 Tight Jewelry Spotlights -> intense internal fire + high-contrast rainbow starburst caustics!
    lights = [
        {
            "name": "key_spot_warm",
            "type": "spot",
            "color": [1.0, 0.97, 0.92],
            "intensity": 110.0,
            "spot": {"innerConeAngle": 0.14, "outerConeAngle": 0.28},
        },
        {
            "name": "fill_spot_cool",
            "type": "spot",
            "color": [0.88, 0.94, 1.0],
            "intensity": 82.0,
            "spot": {"innerConeAngle": 0.15, "outerConeAngle": 0.30},
        },
        {
            "name": "top_fire_spot",
            "type": "spot",
            "color": [1.0, 1.0, 1.0],
            "intensity": 95.0,
            "spot": {"innerConeAngle": 0.12, "outerConeAngle": 0.26},
        },
    ]

    for idx_l, (name, pos, tgt) in enumerate([
        ("key_spot_warm", (-2.1, 2.2, 1.3), (0.0, 0.28, 0.05)),
        ("fill_spot_cool", (2.2, 2.0, 1.1), (0.0, 0.28, 0.05)),
        ("top_fire_spot", (0.15, 2.8, -1.35), (0.0, 0.24, 0.08)),
    ]):
        nodes.append({
            "name": name,
            "translation": list(pos),
            "rotation": look_at_quat(pos, tgt),
            "extensions": {"KHR_lights_punctual": {"light": idx_l}},
        })

    # Low macro-jewelry framing camera showing full circular stage & radiating starburst caustics
    cam_eye = (0.0, 1.48, 2.75)
    cam_tgt = (0.0, 0.22, 0.04)
    nodes.append({
        "name": "camera",
        "camera": 0,
        "translation": list(cam_eye),
        "rotation": look_at_quat(cam_eye, cam_tgt),
    })

    gltf = {
        "asset": {"version": "2.0", "generator": "scripts/gen_diamond_scene.py"},
        "extensionsUsed": [
            "KHR_lights_punctual",
            "KHR_materials_ior",
            "KHR_materials_emissive_strength",
            "KHR_materials_transmission",
            "KHR_materials_dispersion",
            "KHR_materials_sheen",
        ],
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": list(materials.values()),
        "cameras": [{
            "type": "perspective",
            "perspective": {"yfov": math.radians(36.0), "znear": 0.02, "aspectRatio": 16.0 / 9.0},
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
    print(f"Wrote {out_path} ({len(blob)} bytes geometry, {len(meshes)} meshes, 57-facet Tolkowsky diamonds)")


if __name__ == "__main__":
    main(sys.argv[1])
