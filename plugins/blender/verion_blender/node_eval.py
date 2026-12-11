"""Fast NumPy evaluation of common Blender shader subgraphs (ColorRamp, Mix, Bump, Volume, Mapping).

Handles image-driven node chains at full native resolution without spawning a background Cycles bake,
converts Bump / Displacement height maps (and procedural Noise bumps) into tangent-space normal maps,
extracts Texture Coordinate / Mapping transforms for UV-less or Generated-mapped meshes, and derives
surface approximations for Volume-only and Surface+Volume materials.
"""
import math

import numpy as np

from . import images


def _lum(rgb):
    return 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]


def _to_rgb(val):
    if np.ndim(val) == 0:
        return np.full((1, 1, 3), float(val), np.float32)
    if val.ndim == 1:
        return val[:3].astype(np.float32).reshape(1, 1, 3)
    if val.ndim == 2:
        return np.repeat(val[..., None].astype(np.float32), 3, axis=2)
    return val[..., :3].astype(np.float32)


def _to_scalar(val):
    if np.ndim(val) == 0:
        return float(val)
    if val.ndim == 1:
        return float(0.2126 * val[0] + 0.7152 * val[1] + 0.0722 * val[2])
    if val.ndim == 2:
        return val.astype(np.float32)
    return _lum(val).astype(np.float32)


def _resize_nn(arr, h, w):
    if arr.shape[0] == h and arr.shape[1] == w:
        return arr
    if arr.shape[0] == 1 and arr.shape[1] == 1:
        return np.broadcast_to(arr, (h, w) + arr.shape[2:])
    yy = (np.arange(h) * arr.shape[0] // h)[:, None]
    xx = (np.arange(w) * arr.shape[1] // w)[None, :]
    return arr[yy, xx]


def _match_shapes(*arrays):
    h = max((a.shape[0] for a in arrays if np.ndim(a) >= 2), default=1)
    w = max((a.shape[1] for a in arrays if np.ndim(a) >= 2), default=1)
    out = []
    for a in arrays:
        if np.ndim(a) < 2:
            out.append(a)
        else:
            out.append(_resize_nn(a, h, w))
    return out


# -- ColorRamp (ShaderNodeValToRGB) ---------------------------------------------------------------

def eval_color_ramp(node, fac):
    """Evaluates Blender's ColorRamp (`VALTORGB`) on a float32 array `fac` -> (H, W, 4) float32."""
    cr = node.color_ramp
    elems = sorted(cr.elements, key=lambda e: e.position)
    if not elems:
        return np.ones(fac.shape + (4,), np.float32)
    pos = np.array([e.position for e in elems], np.float32)
    cols = np.array([tuple(e.color) for e in elems], np.float32)  # (N, 4), linear RGBA in Blender
    f = np.clip(fac, 0.0, 1.0)
    if len(elems) == 1:
        return np.broadcast_to(cols[0], f.shape + (4,)).copy()
    interp = cr.interpolation
    if interp == "CONSTANT":
        idx = np.clip(np.searchsorted(pos, f, side="right") - 1, 0, len(elems) - 1)
        return cols[idx]
    # Segment lookup: pos[i0] <= f <= pos[i1]
    i1 = np.clip(np.searchsorted(pos, f, side="right"), 1, len(elems) - 1)
    i0 = i1 - 1
    p0, p1 = pos[i0], pos[i1]
    span = np.maximum(p1 - p0, 1e-6)
    t = np.clip((f - p0) / span, 0.0, 1.0)
    if interp == "EASE":
        t = t * t * (3.0 - 2.0 * t)
    elif interp in {"B_SPLINE", "CARDINAL"}:
        # Smooth cubic interpolation close to Blender's B-spline / cardinal curves.
        t = t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
    c0 = cols[i0]
    c1 = cols[i1]
    out = c0 + (c1 - c0) * t[..., None]
    out = np.where((f <= pos[0])[..., None], cols[0], out)
    out = np.where((f >= pos[-1])[..., None], cols[-1], out)
    return out.astype(np.float32)


# -- General 2D image-graph evaluator -------------------------------------------------------------

def _active_socket(node, name, data_type=None):
    """Blender 4.x `ShaderNodeMix` exposes several sockets with the same name; pick the enabled one."""
    cands = [s for s in node.inputs if s.name == name and getattr(s, "enabled", True)]
    if data_type is not None:
        typed = [s for s in cands if s.type == data_type]
        if typed:
            return typed[0]
    return cands[0] if cands else None


def eval_socket(socket, image_cache, depth=0):
    """Evaluates a shader input socket into a float32 array `(H, W, 3)` (or `(H, W)` scalar) when the
    upstream subgraph is image-driven and supported. Returns `None` if an unsupported/procedural node
    is encountered (the caller can fall back to Cycles baking)."""
    if depth > 16 or socket is None:
        return None
    if not socket.is_linked:
        dv = getattr(socket, "default_value", None)
        if dv is None:
            return None
        if isinstance(dv, (int, float)):
            return float(dv)
        if hasattr(dv, "__len__"):
            return np.array([float(x) for x in dv[:3]], np.float32)
        return None

    link = socket.links[0]
    node = link.from_node
    out_sock = link.from_socket
    t = node.bl_idname

    if t == "ShaderNodeTexImage":
        if node.image is None or node.image.source == "TILED":
            return None
        key = node.image.name_full
        px = image_cache.get(key)
        if px is None:
            px = images.pixels(node.image)
            if px is None:
                return None
            image_cache[key] = px
        if out_sock.name == "Alpha":
            return px[..., 3].copy()
        return px[..., :3].copy()

    if t == "ShaderNodeValToRGB":
        fac = eval_socket(node.inputs["Fac"], image_cache, depth + 1)
        if fac is None:
            return None
        fac_s = _to_scalar(fac)
        if np.ndim(fac_s) < 2:
            fac_s = np.array([[fac_s]], np.float32)
        rgba = eval_color_ramp(node, fac_s)
        return rgba[..., 3] if out_sock.name == "Alpha" else rgba[..., :3]

    if t == "ShaderNodeRGBToBW":
        col = eval_socket(node.inputs["Color"], image_cache, depth + 1)
        return None if col is None else _to_scalar(col)

    if t == "ShaderNodeInvert":
        fac = eval_socket(node.inputs["Fac"], image_cache, depth + 1)
        col = eval_socket(node.inputs["Color"], image_cache, depth + 1)
        if fac is None or col is None:
            return None
        f = _to_scalar(fac)
        c = _to_rgb(col)
        c, f = _match_shapes(c, f)
        inv = 1.0 - c
        return c + (inv - c) * (f[..., None] if np.ndim(f) >= 2 else f)

    if t == "ShaderNodeGamma":
        col = eval_socket(node.inputs["Color"], image_cache, depth + 1)
        gam = eval_socket(node.inputs["Gamma"], image_cache, depth + 1)
        if col is None or gam is None:
            return None
        c, g = _match_shapes(_to_rgb(col), _to_scalar(gam))
        g_arr = g[..., None] if np.ndim(g) >= 2 else g
        return np.power(np.maximum(c, 0.0), g_arr).astype(np.float32)

    if t == "ShaderNodeBrightContrast":
        col = eval_socket(node.inputs["Color"], image_cache, depth + 1)
        br = eval_socket(node.inputs["Bright"], image_cache, depth + 1)
        ct = eval_socket(node.inputs["Contrast"], image_cache, depth + 1)
        if col is None or br is None or ct is None:
            return None
        c, b, k = _match_shapes(_to_rgb(col), _to_scalar(br), _to_scalar(ct))
        b_arr = b[..., None] if np.ndim(b) >= 2 else b
        k_arr = k[..., None] if np.ndim(k) >= 2 else k
        a = 1.0 + k_arr
        return np.maximum(b_arr + a * c - 0.5 * k_arr, 0.0).astype(np.float32)

    if t in {"ShaderNodeSeparateColor", "ShaderNodeSeparateRGB"}:
        src_name = "Color" if "Color" in node.inputs else "Image"
        col = eval_socket(node.inputs[src_name], image_cache, depth + 1)
        if col is None:
            return None
        c = _to_rgb(col)
        ch_map = {"Red": 0, "Green": 1, "Blue": 2, "R": 0, "G": 1, "B": 2}
        if out_sock.name in ch_map:
            return c[..., ch_map[out_sock.name]].copy()
        return None

    if t == "ShaderNodeMath":
        a = eval_socket(node.inputs[0], image_cache, depth + 1)
        b = eval_socket(node.inputs[1], image_cache, depth + 1) if len(node.inputs) > 1 else 0.0
        if a is None or b is None:
            return None
        sa, sb = _match_shapes(_to_scalar(a), _to_scalar(b))
        op = node.operation
        if op == "ADD":
            res = sa + sb
        elif op == "SUBTRACT":
            res = sa - sb
        elif op == "MULTIPLY":
            res = sa * sb
        elif op == "DIVIDE":
            res = np.where(np.abs(sb) > 1e-6, sa / np.where(np.abs(sb) > 1e-6, sb, 1.0), 0.0)
        elif op == "POWER":
            res = np.power(np.maximum(sa, 0.0), sb)
        elif op == "MINIMUM":
            res = np.minimum(sa, sb)
        elif op == "MAXIMUM":
            res = np.maximum(sa, sb)
        elif op == "LESS_THAN":
            res = (sa < sb).astype(np.float32)
        elif op == "GREATER_THAN":
            res = (sa > sb).astype(np.float32)
        else:
            return None
        if getattr(node, "use_clamp", False):
            res = np.clip(res, 0.0, 1.0)
        return res.astype(np.float32) if np.ndim(res) >= 2 else float(res)

    if t == "ShaderNodeMapRange":
        if getattr(node, "data_type", "FLOAT") != "FLOAT":
            return None
        v = eval_socket(node.inputs["Value"], image_cache, depth + 1)
        fmin = eval_socket(node.inputs["From Min"], image_cache, depth + 1)
        fmax = eval_socket(node.inputs["From Max"], image_cache, depth + 1)
        tmin = eval_socket(node.inputs["To Min"], image_cache, depth + 1)
        tmax = eval_socket(node.inputs["To Max"], image_cache, depth + 1)
        if any(x is None for x in (v, fmin, fmax, tmin, tmax)):
            return None
        sv, s0, s1, d0, d1 = _match_shapes(*(_to_scalar(x) for x in (v, fmin, fmax, tmin, tmax)))
        u = (sv - s0) / np.maximum(np.abs(s1 - s0), 1e-6) * np.where(s1 >= s0, 1.0, -1.0)
        if getattr(node, "clamp", True):
            u = np.clip(u, 0.0, 1.0)
        if getattr(node, "interpolation_type", "LINEAR") == "SMOOTHSTEP":
            u = u * u * (3.0 - 2.0 * u)
        res = d0 + (d1 - d0) * u
        return res.astype(np.float32) if np.ndim(res) >= 2 else float(res)

    if t in {"ShaderNodeMix", "ShaderNodeMixRGB"}:
        if t == "ShaderNodeMixRGB":
            fac = eval_socket(node.inputs["Fac"], image_cache, depth + 1)
            a = eval_socket(node.inputs["Color1"], image_cache, depth + 1)
            b = eval_socket(node.inputs["Color2"], image_cache, depth + 1)
            blend = node.blend_type
            dtype = "RGBA"
            clamp_f = True
            clamp_r = getattr(node, "use_clamp", False)
        else:
            dtype = node.data_type
            if dtype not in {"RGBA", "FLOAT"}:
                return None
            fac_sock = _active_socket(node, "Factor", "VALUE")
            a_sock = _active_socket(node, "A", dtype if dtype == "RGBA" else "VALUE")
            b_sock = _active_socket(node, "B", dtype if dtype == "RGBA" else "VALUE")
            fac = eval_socket(fac_sock, image_cache, depth + 1)
            a = eval_socket(a_sock, image_cache, depth + 1)
            b = eval_socket(b_sock, image_cache, depth + 1)
            blend = node.blend_type if dtype == "RGBA" else "MIX"
            clamp_f = getattr(node, "clamp_factor", True)
            clamp_r = getattr(node, "clamp_result", False)
        if fac is None or a is None or b is None:
            return None
        sf = _to_scalar(fac)
        if clamp_f:
            sf = np.clip(sf, 0.0, 1.0)
        if dtype == "FLOAT":
            sa, sb, sf = _match_shapes(_to_scalar(a), _to_scalar(b), sf)
            res = sa + (sb - sa) * sf
            if clamp_r:
                res = np.clip(res, 0.0, 1.0)
            return res.astype(np.float32) if np.ndim(res) >= 2 else float(res)
        ca, cb, sf = _match_shapes(_to_rgb(a), _to_rgb(b), sf)
        f = sf[..., None] if np.ndim(sf) >= 2 else sf
        if blend == "MIX":
            blended = cb
        elif blend == "MULTIPLY":
            blended = ca * cb
        elif blend == "ADD":
            blended = ca + cb
        elif blend == "SUBTRACT":
            blended = ca - cb
        elif blend == "SCREEN":
            blended = 1.0 - (1.0 - ca) * (1.0 - cb)
        elif blend == "DARKEN":
            blended = np.minimum(ca, cb)
        elif blend == "LIGHTEN":
            blended = np.maximum(ca, cb)
        elif blend == "OVERLAY":
            blended = np.where(ca < 0.5, 2.0 * ca * cb, 1.0 - 2.0 * (1.0 - ca) * (1.0 - cb))
        else:
            return None
        res = ca + (blended - ca) * f
        if clamp_r:
            res = np.clip(res, 0.0, 1.0)
        return res.astype(np.float32)

    if t == "ShaderNodeValue":
        return float(node.outputs[0].default_value)

    if t == "ShaderNodeRGB":
        return np.array([float(x) for x in node.outputs[0].default_value[:3]], np.float32)

    return None


def eval_color_image(socket, image_cache):
    """Evaluates `socket` into a linear RGBA float32 `(H, W, 4)` image, or `None` if scalar/unsupported."""
    val = eval_socket(socket, image_cache)
    if val is None or np.ndim(val) < 2:
        return None
    rgb = _to_rgb(val)
    if rgb.shape[0] <= 1 and rgb.shape[1] <= 1:
        return None
    a = np.ones(rgb.shape[:2] + (1,), np.float32)
    return np.ascontiguousarray(np.concatenate([rgb, a], axis=2))


def eval_scalar_image(socket, image_cache):
    """Evaluates `socket` into a grayscale RGBA float32 `(H, W, 4)` image (value in R,G,B), or `None`."""
    val = eval_socket(socket, image_cache)
    if val is None or np.ndim(val) < 2:
        return None
    s = np.clip(_to_scalar(val), 0.0, 1.0)
    if s.shape[0] <= 1 and s.shape[1] <= 1:
        return None
    rgb = np.repeat(s[..., None], 3, axis=2)
    a = np.ones(s.shape + (1,), np.float32)
    return np.ascontiguousarray(np.concatenate([rgb, a], axis=2))


# -- Bump & Displacement -> Tangent-Space Normal Map ----------------------------------------------

def height_to_normal(height, strength=1.0, distance=0.1, invert=False):
    """Converts a 2D height map `(H, W)` into a tangent-space normal map `(H, W, 4)` (+Y up, glTF),
    matching Blender's `ShaderNodeBump`: perturb by `distance`, normalize, then lerp by `strength`."""
    h = np.asarray(height, np.float32)
    if h.ndim == 3:
        h = _lum(h)
    strength = float(np.clip(strength, 0.0, 1.0))
    # Periodic central differences keep tileable maps seamless across edges.
    dx = 0.5 * (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1))
    dy = 0.5 * (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0))
    # Scale gradient by `distance` and resolution, then normalize the perturbed normal first so
    # large `distance` values saturate smoothly instead of blowing past `strength` (Blender Bump law).
    slope = float(distance) * max(h.shape) * 0.08
    if invert:
        slope = -slope
    # Image row 0 is top (+Y in glTF tangent space points up = -row).
    px = -dx * slope
    py = dy * slope
    pz = np.ones_like(px)
    inv_p = 1.0 / np.sqrt(px * px + py * py + pz * pz)
    px *= inv_p
    py *= inv_p
    pz *= inv_p
    # Blend geometric normal (0, 0, 1) toward perturbed normal by `strength`.
    nx = px * strength
    ny = py * strength
    nz = (1.0 - strength) + pz * strength
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len
    out = np.empty(h.shape + (4,), np.float32)
    out[..., 0] = nx * 0.5 + 0.5
    out[..., 1] = ny * 0.5 + 0.5
    out[..., 2] = nz * 0.5 + 0.5
    out[..., 3] = 1.0
    return out


def apply_normal_strength(rgba, strength):
    """Applies tangent-space Normal Map strength matching Cycles's positive-hemisphere shading normal:
    scales tangent XY by `strength` while keeping Z positive and enforcing Cycles's reflection
    validity horizon floor (`z >= 0.35`) so high strengths (`> 1`) create steep dark crevices
    without flipping normals behind the triangle."""
    m = rgba[..., :3] * 2.0 - 1.0
    m = m / np.maximum(np.linalg.norm(m, axis=2, keepdims=True), 1e-6)
    s = max(float(strength), 0.0)
    if abs(s - 1.0) > 1e-5:
        mx = m[..., 0] * s
        my = m[..., 1] * s
        mz = np.maximum(m[..., 2], 0.1)
        m = np.stack([mx, my, mz], axis=2)
        m = m / np.maximum(np.linalg.norm(m, axis=2, keepdims=True), 1e-6)
        if s > 1.0:
            # Mirror Cycles `ensure_valid_reflection` horizon bound so extreme strengths (e.g. 10.0)
            # never collapse into black back-facing speckles while retaining deep shadow contrast.
            xy_len = np.sqrt(m[..., 0] * m[..., 0] + m[..., 1] * m[..., 1])
            min_z = 0.44
            max_xy = math.sqrt(1.0 - min_z * min_z)
            scale_xy = np.where(xy_len > max_xy, max_xy / np.maximum(xy_len, 1e-6), 1.0)
            m = np.stack([m[..., 0] * scale_xy, m[..., 1] * scale_xy, np.maximum(m[..., 2], min_z)], axis=2)
            m = m / np.maximum(np.linalg.norm(m, axis=2, keepdims=True), 1e-6)
    return m


def encode_normal_rgba(n):
    """Encodes a `(H, W, 3)` tangent-space unit normal array into `(H, W, 4)` float32 in `[0, 1]`."""
    out = np.empty(n.shape[:2] + (4,), np.float32)
    out[..., :3] = np.clip(n * 0.5 + 0.5, 0.0, 1.0)
    out[..., 3] = 1.0
    return out


def blend_normals_rnm(base_rgba, detail_rgba, base_strength=1.0, detail_strength=1.0):
    """Reoriented Normal Mapping blend of two tangent-space normal maps `(H, W, 4)`."""
    a, b = _match_shapes(base_rgba, detail_rgba)
    t = apply_normal_strength(a, base_strength)
    u = apply_normal_strength(b, detail_strength)

    # RNM: rotate detail normal `u` into base normal `t`'s frame where `t.z >= 0`.
    # For extreme Cycles normal strengths (> 1) that tilt micro-facets past the horizon (`t.z < 0`),
    # add the detail XY perturbation directly so steep dark crevices stay faithful without RNM singularity.
    t_z1 = t.copy()
    t_z1[..., 2] += 1.0
    u_neg = u.copy()
    u_neg[..., :2] = -u_neg[..., :2]
    dot_tu = np.sum(t_z1 * u_neg, axis=2, keepdims=True)
    r_rnm = t_z1 * (dot_tu / np.maximum(t_z1[..., 2:3], 0.15)) - u_neg
    r_steep = t.copy()
    r_steep[..., :2] += u[..., :2] * 0.5
    r = np.where(t[..., 2:3] >= 0.0, r_rnm, r_steep)
    r = r / np.maximum(np.linalg.norm(r, axis=2, keepdims=True), 1e-6)
    return encode_normal_rgba(r)


def tileable_noise_height(size=512, freq=16, detail=2.0, roughness=0.5, distortion=0.0):
    """Fast tileable 2D FBM value noise `(size, size)` float32 in `[0, 1]` for procedural Noise bumps."""
    rng = np.random.default_rng(1337)
    y = np.linspace(0.0, 1.0, size, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, size, endpoint=False, dtype=np.float32)[None, :]

    def octave(f, ox, oy):
        g = rng.random((f, f), dtype=np.float32)
        ux = (ox * f) % f
        uy = (oy * f) % f
        x0 = np.floor(ux).astype(np.int32) % f
        y0 = np.floor(uy).astype(np.int32) % f
        x1 = (x0 + 1) % f
        y1 = (y0 + 1) % f
        fx = ux - np.floor(ux)
        fy = uy - np.floor(uy)
        fx = fx * fx * (3.0 - 2.0 * fx)
        fy = fy * fy * (3.0 - 2.0 * fy)
        v00 = g[y0, x0]
        v10 = g[y0, x1]
        v01 = g[y1, x0]
        v11 = g[y1, x1]
        return (v00 * (1.0 - fx) + v10 * fx) * (1.0 - fy) + (v01 * (1.0 - fx) + v11 * fx) * fy

    ox, oy = x, y
    if distortion > 1e-4:
        amp_d = min(float(distortion), 2.0) * 0.018
        dx = octave(max(8, freq // 2), x, y) - 0.5
        dy = octave(max(8, freq // 2), y, x) - 0.5
        ox = (x + dx * amp_d) % 1.0
        oy = (y + dy * amp_d) % 1.0

    octaves = max(1, min(6, int(math.ceil(float(detail))) + 1))
    amp = 1.0
    norm = 0.0
    acc = np.zeros((size, size), np.float32)
    f = max(2, int(freq))
    r = max(0.05, min(0.95, float(roughness)))
    for i in range(octaves):
        if f >= size // 2:
            break
        w = amp * (1.0 if i < octaves - 1 or float(detail) <= 0 else max(0.25, float(detail) - int(detail)))
        acc += w * octave(f, ox, oy)
        norm += w
        f *= 2
        amp *= r
    return acc / max(norm, 1e-6)


# -- UV / Texture Coordinate / Mapping extraction -------------------------------------------------

def find_uv_mapping(material):
    """Inspects `material.node_tree` for Texture Coordinate + Mapping feeding Image or Noise nodes.

    Returns `(coord_kind, loc, rot, scale, projection)` where `coord_kind` is `'GENERATED'`, `'OBJECT'`,
    `'UV'`, or `None` if no explicit non-default mapping is found.
    """
    if material is None or not material.use_nodes or material.node_tree is None:
        return None
    tree = material.node_tree

    def inspect_vec(sock, projection="FLAT", extra_scale=1.0):
        loc = np.zeros(3, np.float32)
        rot = np.zeros(3, np.float32)
        scale = np.full(3, float(extra_scale), np.float32)
        cur = sock
        for _ in range(8):
            if cur is None or not cur.is_linked:
                return None
            link = cur.links[0]
            n = link.from_node
            if n.bl_idname == "ShaderNodeMapping":
                if "Location" in n.inputs:
                    loc = np.array(n.inputs["Location"].default_value[:3], np.float32)
                if "Rotation" in n.inputs:
                    rot = np.array(n.inputs["Rotation"].default_value[:3], np.float32)
                if "Scale" in n.inputs:
                    scale = scale * np.array(n.inputs["Scale"].default_value[:3], np.float32)
                cur = n.inputs["Vector"]
            elif n.bl_idname == "ShaderNodeTexCoord":
                out_name = link.from_socket.name
                if out_name in {"Generated", "Object", "UV"}:
                    return (out_name.upper(), loc, rot, scale, projection)
                return None
            else:
                return None
        return None

    # Prefer Image Texture coordinates first (diffuse/normal maps drive the primary UVs).
    for n in tree.nodes:
        if n.bl_idname == "ShaderNodeTexImage" and n.image is not None:
            vec = n.inputs.get("Vector")
            if vec is not None and vec.is_linked:
                res = inspect_vec(vec, getattr(n, "projection", "FLAT"))
                if res is not None:
                    return res
    # Procedural Noise -> Bump (like water waves): scale UVs so a 16-cycle tileable normal map
    # matches `Noise.Scale` cleanly across the surface.
    for n in tree.nodes:
        if n.bl_idname == "ShaderNodeBump" and n.inputs["Height"].is_linked:
            src = n.inputs["Height"].links[0].from_node
            if src.bl_idname == "ShaderNodeTexNoise":
                ns = float(src.inputs["Scale"].default_value) if "Scale" in src.inputs else 5.0
                tile_repeat = max(1.0, ns / 64.0)
                vec = src.inputs.get("Vector")
                if vec is not None and vec.is_linked:
                    res = inspect_vec(vec, "FLAT", extra_scale=tile_repeat)
                    if res is not None:
                        return res
                return ("GENERATED", np.zeros(3, np.float32), np.zeros(3, np.float32), np.full(3, tile_repeat, np.float32), "FLAT")
    return None


def apply_mapping_3d(coords, loc, rot, scale):
    """Applies Blender's `Mapping` (POINT mode: scale -> XYZ Euler rotation -> translation)."""
    p = coords * scale[None, :]
    rx, ry, rz = float(rot[0]), float(rot[1]), float(rot[2])
    if abs(rx) > 1e-6 or abs(ry) > 1e-6 or abs(rz) > 1e-6:
        cx, sx = math.cos(rx), math.sin(rx)
        cy, sy = math.cos(ry), math.sin(ry)
        cz, sz = math.cos(rz), math.sin(rz)
        mx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]], np.float32)
        my = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]], np.float32)
        mz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]], np.float32)
        r = mz @ my @ mx
        p = p @ r.T
    return p + loc[None, :]


def project_uvs(coords_3d, normals_3d, projection="FLAT"):
    """Projects 3D mapped coordinates `(N, 3)` into 2D UVs `(N, 2)`."""
    if projection == "BOX":
        an = np.abs(normals_3d)
        dom = np.argmax(an, axis=1)
        uv = np.empty((len(coords_3d), 2), np.float32)
        # X-facing -> (y, z), Y-facing -> (x, z), Z-facing -> (x, y)
        mx = dom == 0
        my = dom == 1
        mz = dom == 2
        uv[mx, 0], uv[mx, 1] = coords_3d[mx, 1], coords_3d[mx, 2]
        uv[my, 0], uv[my, 1] = coords_3d[my, 0], coords_3d[my, 2]
        uv[mz, 0], uv[mz, 1] = coords_3d[mz, 0], coords_3d[mz, 1]
        return uv
    # FLAT: Blender uses (x, y) of Generated/Object coordinates.
    return np.ascontiguousarray(coords_3d[:, :2], np.float32)


# -- True 3D Geometric Vertex Displacement --------------------------------------------------------

def displacement_spec(material, image_cache):
    """Returns `(height_2d, midlevel, scale)` when `material` uses true geometric displacement
    (`displacement_method in {'DISPLACEMENT', 'BOTH'}`) fed by a height image, else `None`."""
    if material is None or not material.use_nodes or material.node_tree is None:
        return None
    if getattr(material, "displacement_method", "BUMP") not in {"DISPLACEMENT", "BOTH"}:
        return None
    outs = [n for n in material.node_tree.nodes if n.bl_idname == "ShaderNodeOutputMaterial" and n.target in {"ALL", "CYCLES"}]
    out = next((n for n in outs if n.is_active_output), outs[0] if outs else None)
    if out is None or "Displacement" not in out.inputs or not out.inputs["Displacement"].is_linked:
        return None
    dn = out.inputs["Displacement"].links[0].from_node
    if dn.bl_idname != "ShaderNodeDisplacement" or not dn.inputs["Height"].is_linked:
        return None
    scale = float(dn.inputs["Scale"].default_value) if "Scale" in dn.inputs else 0.0
    if abs(scale) <= 1e-6:
        return None
    mid = float(dn.inputs["Midlevel"].default_value) if "Midlevel" in dn.inputs else 0.5
    h = eval_socket(dn.inputs["Height"], image_cache)
    if h is None or np.ndim(h) < 2:
        return None
    h2d = _to_scalar(h)
    return h2d, mid, scale


def sample_height_bilinear(height_2d, uvs):
    """Bilinear repeat-wrapped height lookup at top-row-first corner UVs `(N, 2)`."""
    hh, ww = height_2d.shape[:2]
    u = np.mod(uvs[:, 0], 1.0) * ww - 0.5
    v = np.mod(uvs[:, 1], 1.0) * hh - 0.5
    x0 = np.floor(u).astype(np.int32)
    y0 = np.floor(v).astype(np.int32)
    fx = (u - x0).astype(np.float32)
    fy = (v - y0).astype(np.float32)
    x0 %= ww
    y0 %= hh
    x1 = (x0 + 1) % ww
    y1 = (y0 + 1) % hh
    return (height_2d[y0, x0] * (1.0 - fx) + height_2d[y0, x1] * fx) * (1.0 - fy) + (
        height_2d[y1, x0] * (1.0 - fx) + height_2d[y1, x1] * fx
    ) * fy


def displace_mesh_multi(co, tv, normals, slot_disps):
    """Applies crack-free Cycles-style vertex displacement across all material slots of a mesh,
    averaging displacement at shared vertices between slots, and recomputes smooth corner normals.

    `slot_disps` is a list of `(part_tv, part_uvs, height_2d, midlevel, scale)` tuples."""
    n_verts = len(co)
    if not slot_disps or n_verts == 0 or len(tv) == 0:
        return co, normals
    disp_sum = np.zeros(n_verts, np.float32)
    disp_cnt = np.zeros(n_verts, np.float32)
    for part_tv, part_uvs, height_2d, midlevel, scale in slot_disps:
        if part_uvs is None or len(part_tv) == 0:
            continue
        hc = sample_height_bilinear(height_2d, part_uvs)
        np.add.at(disp_sum, part_tv, (hc - float(midlevel)) * float(scale))
        np.add.at(disp_cnt, part_tv, 1.0)
    if not np.any(disp_cnt > 0.0):
        return co, normals

    v_norm = np.zeros((n_verts, 3), np.float32)
    np.add.at(v_norm, tv, normals)
    v_len = np.maximum(np.linalg.norm(v_norm, axis=1, keepdims=True), 1e-8)
    v_norm = v_norm / v_len
    v_disp = np.where(disp_cnt > 0.0, disp_sum / np.maximum(disp_cnt, 1.0), 0.0)
    co_disp = (co + v_norm * v_disp[:, None]).astype(np.float32)

    tris = tv.reshape(-1, 3)
    fn = np.cross(co_disp[tris[:, 1]] - co_disp[tris[:, 0]], co_disp[tris[:, 2]] - co_disp[tris[:, 0]])
    new_vn = np.zeros((n_verts, 3), np.float32)
    np.add.at(new_vn, tris[:, 0], fn)
    np.add.at(new_vn, tris[:, 1], fn)
    np.add.at(new_vn, tris[:, 2], fn)
    nl = np.maximum(np.linalg.norm(new_vn, axis=1, keepdims=True), 1e-8)
    new_vn = (new_vn / nl).astype(np.float32)
    return co_disp, np.ascontiguousarray(new_vn[tv])


def displace_mesh(co, tv, normals, uvs, height_2d, midlevel, scale):
    """Applies true Cycles-style vertex displacement to a single-slot mesh."""
    if uvs is None or len(tv) == 0 or len(co) == 0:
        return co, normals
    return displace_mesh_multi(co, tv, normals, [(tv, uvs, height_2d, midlevel, scale)])


# -- Volume node extraction -----------------------------------------------------------------------

def extract_volume(node, depth=0):
    """Extracts approximate `(scatter_color, absorption_color, density, emission_rgb)` from a Blender
    Volume shader subgraph (`PrincipledVolume`, `VolumeAbsorption`, `VolumeScatter`, `MixShader`).
    Returns `None` if unsupported."""
    if node is None or depth > 8:
        return None
    t = node.bl_idname
    if t == "ShaderNodeVolumePrincipled":
        col = np.array(node.inputs["Color"].default_value[:3], np.float32)
        abs_col = np.array(node.inputs["Absorption Color"].default_value[:3], np.float32) if "Absorption Color" in node.inputs else np.zeros(3, np.float32)
        dens = float(node.inputs["Density"].default_value) if not node.inputs["Density"].is_linked else 1.0
        es = float(node.inputs["Emission Strength"].default_value) if "Emission Strength" in node.inputs and not node.inputs["Emission Strength"].is_linked else 0.0
        ec = np.array(node.inputs["Emission Color"].default_value[:3], np.float32) if "Emission Color" in node.inputs else np.zeros(3, np.float32)
        return dict(scatter=col, absorption=np.maximum(col, abs_col), density=max(dens, 0.0), emission=ec * max(es, 0.0))
    if t == "ShaderNodeVolumeAbsorption":
        col = np.array(node.inputs["Color"].default_value[:3], np.float32)
        dens = float(node.inputs["Density"].default_value) if not node.inputs["Density"].is_linked else 1.0
        return dict(scatter=col * 0.25, absorption=col, density=max(dens, 0.0), emission=np.zeros(3, np.float32))
    if t == "ShaderNodeVolumeScatter":
        col = np.array(node.inputs["Color"].default_value[:3], np.float32)
        dens = float(node.inputs["Density"].default_value) if not node.inputs["Density"].is_linked else 1.0
        return dict(scatter=col, absorption=col, density=max(dens, 0.0), emission=np.zeros(3, np.float32))
    if t == "ShaderNodeMixShader":
        f = 0.5 if node.inputs["Fac"].is_linked else float(np.clip(node.inputs["Fac"].default_value, 0.0, 1.0))
        a = extract_volume(node.inputs[1].links[0].from_node, depth + 1) if node.inputs[1].is_linked else None
        b = extract_volume(node.inputs[2].links[0].from_node, depth + 1) if node.inputs[2].is_linked else None
        if a is None:
            return b
        if b is None:
            return a
        return {k: a[k] * (1.0 - f) + b[k] * f for k in a}
    if t == "ShaderNodeAddShader":
        a = extract_volume(node.inputs[0].links[0].from_node, depth + 1) if node.inputs[0].is_linked else None
        b = extract_volume(node.inputs[1].links[0].from_node, depth + 1) if node.inputs[1].is_linked else None
        if a is None:
            return b
        if b is None:
            return a
        return dict(
            scatter=0.5 * (a["scatter"] + b["scatter"]),
            absorption=0.5 * (a["absorption"] + b["absorption"]),
            density=a["density"] + b["density"],
            emission=a["emission"] + b["emission"],
        )
    return None
