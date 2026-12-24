"""Blender shader nodes to Verion's Base BSDF (REQ-DCC-003).

Supported: Principled BSDF (color, metallic, roughness, transmission, IOR, emission, coat, sheen,
normal map, image textures), plus Diffuse, Glossy, Glass, Emission and a constant-factor Mix Shader
of those. Anything else is reported through `warn` and replaced by its default value.
"""
import math
import os

import bpy
import numpy as np

from . import bake_material, images, node_eval, nodes, stylization, surface

IMAGE_NODES = {"ShaderNodeTexImage", nodes.IMAGE}

DEFAULT = dict(base_color=[0.8, 0.8, 0.8], metallic=0.0, roughness=0.5)
# Transparent BSDF: a surface that stops no ray. `_clear` marks it for `blend_clear`.
CLEAR = dict(base_color=[1.0, 1.0, 1.0], metallic=0.0, roughness=1.0, opacity=0.0, _clear=True)


def blend_clear(solid, weight):
    """`solid` with `weight` of its rays passing straight through, as a Mix with a Transparent BSDF.

    An opacity texture in `solid` stays: its alpha multiplies the passing weight too."""
    out = dict(solid)
    out["opacity"] = out.get("opacity", 1.0) * (1.0 - weight)
    return out


def _active_output(tree):
    outs = [n for n in tree.nodes if n.bl_idname == "ShaderNodeOutputMaterial" and n.target in {"ALL", "CYCLES"}]
    return next((n for n in outs if n.is_active_output), outs[0] if outs else None)


class Converter:
    def __init__(self, scene, warn):
        self.scene = scene
        self.warn = warn
        self.bake_ob = None     # the object whose UVs carry baked textures (set by the caller before `material`)
        self.bake_size = 1024
        self._quiet = set()     # socket names being baked: no "not supported" warning for them
        self.index = {}     # material key -> IR material index
        self.images = {}    # (image key, channels) -> IR image index
        self._img_px = {}   # image name -> cached float32 RGBA pixels for fast node_eval
        self._baked = {}
        self._eval = {}     # socket key -> fast NumPy-evaluated RGBA image
        self._normal_px = None  # last normal map pixel array for displacement RNM blending
        self.tree_sigs = {}  # material key -> signature of its Verion node tree (None: it has none)

    def key(self, material):
        return material.name_full if material else None

    def material(self, material):
        """The IR material index for a Blender material (None: the default grey)."""
        k = self.key(material)
        if k not in self.index:
            self.index[k] = self.scene.add_material(**self.params(material))
        return self.index[k]

    def update(self, material):
        """Re-converts a material that already has an IR index."""
        k = self.key(material)
        if k in self.index:
            self.scene.set_material(self.index[k], **self.params(material))

    # -- node walking -------------------------------------------------------------------------

    def refresh_trees(self):
        """Re-converts the materials whose Verion node tree changed (or was bound or unbound): a tree edit
        does not always arrive as a depsgraph update of the material."""
        for k, old in list(self.tree_sigs.items()):
            m = bpy.data.materials.get(k) if k is not None else None
            if m is not None and self.tree_signature(m) != old:
                self.update(m)

    @staticmethod
    def tree_signature(material):
        tree = material.verion_surface.node_tree
        return None if tree is None else (tree.name_full, nodes.signature(tree))

    def params(self, material):
        if material is not None:
            self.tree_sigs[self.key(material)] = self.tree_signature(material)
        p = self.surface_params(material)
        p.pop("_clear", None)
        if material is not None:
            surface.apply(material, p)
        tree = material.verion_surface.node_tree if material is not None else None
        if tree is not None:
            st = nodes.style_json(tree, self.image_index, self.warn)  # the nodes define the layers, not the panel
        else:
            st = stylization.material_style(material, self.image_index, self.warn) if material is not None else None
        if st is not None:
            p["stylization"], p["stylization_images"] = st
        return p

    def surface_params(self, material):
        if material is None:
            return dict(DEFAULT)
        tree = material.verion_surface.node_tree
        if tree is not None:
            return self.verion_tree(tree, material)
        if not material.use_nodes or material.node_tree is None:
            return dict(base_color=list(material.diffuse_color[:3]), metallic=material.metallic, roughness=material.roughness)
        out = _active_output(material.node_tree)
        if out is None:
            self.warn(f"Material '{material.name}': no shader connected to the output; using grey")
            return dict(DEFAULT)
        vol = None
        if "Volume" in out.inputs and out.inputs["Volume"].is_linked:
            vol = node_eval.extract_volume(out.inputs["Volume"].links[0].from_node)
        if not out.inputs["Surface"].is_linked:
            if vol is not None:
                return self._volume_only_params(vol)
            self.warn(f"Material '{material.name}': no shader connected to the output; using grey")
            return dict(DEFAULT)
        self._normal_px = None
        p = self.closure(out.inputs["Surface"].links[0].from_node, material)
        p = p if p is not None else dict(DEFAULT)
        self._apply_displacement_bump(out, p, material)
        if vol is not None:
            self._apply_surface_volume(p, vol)
        return p

    @staticmethod
    def _volume_only_params(vol):
        """Approximates a Volume-only material so it never collapses into an opaque grey box."""
        dens = float(vol["density"])
        if dens <= 0.5:
            # Thin atmospheric / underwater noise volume: keep clear so underlying surfaces remain visible.
            return dict(
                base_color=np.clip(vol["scatter"], 0.0, 1.0).tolist(),
                metallic=0.0,
                roughness=1.0,
                opacity=0.0,
                _clear=True,
            )
        op = float(np.clip(1.0 - math.exp(-dens * 0.15), 0.05, 0.92))
        col = np.clip(vol["scatter"] * 0.6 + vol["absorption"] * 0.4, 0.0, 1.0)
        return dict(
            base_color=col.tolist(),
            metallic=0.0,
            roughness=0.9,
            opacity=op,
            emission=(vol["emission"] * 0.35).tolist(),
        )

    @staticmethod
    def _apply_surface_volume(p, vol):
        """Wires a dense interior Volume (e.g. ocean water absorption/scatter) into Verion's
        Beer-Lambert volume absorption medium underneath the tinted glossy water reflection."""
        dens = float(vol["density"])
        op = float(p.get("opacity", 1.0))
        trans = float(p.get("transmission", 0.0))
        if dens <= 0.5 or (op >= 0.99 and trans <= 0.01):
            return
        body = np.clip(vol["absorption"] * 0.72 + vol["scatter"] * 0.28, 0.0, 1.0)
        surf_col = np.array(p.get("base_color", [0.8, 0.8, 0.8]), np.float32)
        # Keep the surface reflection tinted blue-teal (matching Cycles' metallic/tinted water surface)
        # instead of an overpowering white dielectric clearcoat mirror.
        p["base_color"] = np.clip(surf_col * 0.62 + body * 0.38, 0.0, 1.0).tolist()
        p["metallic"] = min(float(p.get("metallic", 0.0)), 0.82)
        p["roughness"] = max(min(float(p.get("roughness", 0.05)), 0.08), 0.035)
        p["clearcoat"] = max(float(p.get("clearcoat", 0.0)), 0.14)
        p["clearcoat_roughness"] = 0.03
        em = np.array(p.get("emission", [0.0, 0.0, 0.0]), np.float32) + vol["emission"] * 0.08
        p["emission"] = np.clip(em, 0.0, 10.0).tolist()
        p["opacity"] = float(np.clip(op, 0.22, 0.42))
        p["volume_absorption"] = np.clip(body, 0.0, 1.0).tolist()
        p["volume_density"] = float(dens)

    def _apply_displacement_bump(self, out_node, p, material):
        """Applies `Material Output.Displacement` bump micro-detail on top of any Normal Map."""
        if "Displacement" not in out_node.inputs or not out_node.inputs["Displacement"].is_linked:
            return
        dn = out_node.inputs["Displacement"].links[0].from_node
        if dn.bl_idname != "ShaderNodeDisplacement" or not dn.inputs["Height"].is_linked:
            return
        h = node_eval.eval_socket(dn.inputs["Height"], self._img_px)
        if h is None or np.ndim(h) < 2:
            return
        scale = float(dn.inputs["Scale"].default_value) if "Scale" in dn.inputs else 0.1
        if abs(scale) <= 1e-6:
            return
        # When `sync.py` already applied true 3D vertex displacement, keep sub-vertex micro-bump
        # detail so 2k/4k displacement maps retain crisp grooves finer than the vertex grid.
        geom_disp = getattr(material, "displacement_method", "BUMP") in {"DISPLACEMENT", "BOTH"}
        sss = float(p.get("subsurface", 0.0))
        detail_mult = 0.85 if geom_disp else 1.0
        strength = (0.85 * (1.0 - 0.35 * sss) if abs(scale) < 0.03 else 0.95) * detail_mult
        disp_nm = node_eval.height_to_normal(h, strength=strength, distance=abs(scale) * 2.5, invert=scale < 0.0)
        if self._normal_px is not None:
            base_str = float(p.get("normal_scale", 1.0))
            merged = node_eval.blend_normals_rnm(self._normal_px, disp_nm, base_strength=base_str, detail_strength=1.0)
            self._normal_px = merged
            p["normal_texture"] = self.scene.add_image(merged)
            p["normal_scale"] = 1.0
        else:
            self._normal_px = disp_nm
            p["normal_texture"] = self.scene.add_image(disp_nm)
            p["normal_scale"] = 1.0

    def closure(self, node, material, depth=0):
        if depth > 8:
            return dict(DEFAULT)
        t = node.bl_idname
        name = material.name
        if t == "ShaderNodeGroup" and node.node_tree is not None:
            gout = next((n for n in node.node_tree.nodes if n.bl_idname == "NodeGroupOutput" and n.is_active_output), None)
            if gout is None:
                gout = next((n for n in node.node_tree.nodes if n.bl_idname == "NodeGroupOutput"), None)
            if gout is not None:
                for inp in gout.inputs:
                    if inp.is_linked:
                        return self.closure(inp.links[0].from_node, material, depth + 1)
            return dict(DEFAULT)
        if t == "ShaderNodeBsdfPrincipled":
            return self.principled(node, material)
        if t == "ShaderNodeBsdfDiffuse":
            return dict(base_color=self.color(node.inputs["Color"], material, True), metallic=0.0, roughness=1.0,
                        **self.normal_params(node, material))
        if t == "ShaderNodeBsdfGlossy":
            return dict(base_color=self.color(node.inputs["Color"], material, True), metallic=1.0,
                        roughness=self.value(node.inputs["Roughness"], material), **self.normal_params(node, material))
        if t in {"ShaderNodeBsdfGlass", "ShaderNodeBsdfRefraction"}:
            return dict(base_color=self.color(node.inputs["Color"], material, True), metallic=0.0, transmission=1.0,
                        roughness=self.value(node.inputs["Roughness"], material), ior=self.value(node.inputs["IOR"], material),
                        **self.normal_params(node, material))
        if t == "ShaderNodeEmission":
            return dict(base_color=[0.0, 0.0, 0.0], metallic=0.0, roughness=1.0,
                        emission=self.emission(node.inputs["Color"], node.inputs["Strength"], material))
        if t == "ShaderNodeBsdfTransparent":
            return dict(CLEAR)
        if t == "ShaderNodeMixShader":
            return self.mix(node, material, depth + 1)
        self.warn(f"Material '{name}': shader node {node.bl_idname} is not supported; using grey")
        return dict(DEFAULT)

    def verion_tree(self, tree, material):
        """The parameters of a Verion node tree (the Surface node linked to the first Output)."""
        surface = nodes.chain(tree)[0]
        if surface is None:
            self.warn(f"Material '{material.name}': the Verion nodes have no Surface connected to the output; using grey")
            return dict(DEFAULT)
        i = surface.inputs
        self._baked, self._quiet = {}, set()
        v = lambda name: self.value(i[name], material)
        p = dict(metallic=v("Metallic"), roughness=v("Roughness"), transmission=v("Transmission"), ior=v("IOR"),
                 clearcoat=v("Clearcoat"), clearcoat_roughness=v("Clearcoat Roughness"))
        if v("Dispersion") > 0:
            p["dispersion"] = v("Dispersion")
        p["base_color"] = self.color(i["Base Color"], material, True)
        tex = self.texture_of(i["Base Color"], material)
        if tex is not None:
            p["base_color_texture"] = tex
        sheen = self.color(i["Sheen Color"], material, False)
        if any(sheen):
            p["sheen_color"], p["sheen_roughness"] = sheen, v("Sheen Roughness")
        strength = v("Emission Strength")
        p["emission"] = [c * strength for c in self.color(i["Emission"], material, False)]
        et = self.texture_of(i["Emission"], material)
        if et is not None:
            p["emission_texture"], p["emission"] = et, [strength] * 3
        p.update(self.metallic_roughness(i, p, material))
        if "Anisotropy" in i:
            aniso = v("Anisotropy")
            if aniso > 0.0:
                p["anisotropy"] = aniso
            if "Anisotropy Rotation" in i:
                rot = v("Anisotropy Rotation")
                if rot != 0.0:
                    p["anisotropy_rotation"] = rot * (2.0 * math.pi)
            if "Anisotropy Map" in i:
                at = self.texture_of(i["Anisotropy Map"], material)
                if at is not None:
                    p["anisotropy_texture"] = at
        nt = self.texture_of(i["Normal Map"], material)
        if nt is not None:
            p.update(normal_texture=nt, normal_scale=v("Normal Scale"))
        alpha_tex = self.alpha_of(i["Opacity"], material)
        if alpha_tex is not None:
            p["opacity_texture"] = alpha_tex
        elif v("Opacity") < 1.0:
            p = blend_clear(p, 1.0 - v("Opacity"))
        return p

    def mix(self, node, material, depth=0):
        fac = node.inputs["Fac"]
        if fac.is_linked:
            self.warn(f"Material '{material.name}': a Mix Shader with a linked factor is not supported; using the first shader")
            f = 0.0
        else:
            f = float(fac.default_value)
        ins = [node.inputs[1], node.inputs[2]]
        subs = []
        for s in ins:
            subs.append(self.closure(s.links[0].from_node, material, depth + 1) if s.is_linked else None)
        a, b = subs
        if a is None and b is None:
            return dict(DEFAULT)
        if a is None or b is None:  # a closure against nothing (an unsupported node)
            self.warn(f"Material '{material.name}': Mix Shader with an empty or unsupported side; using the other shader")
            return a or b
        if a.get("_clear") or b.get("_clear"):
            if a.get("_clear") and b.get("_clear"):
                return a
            solid, w = (b, 1.0 - f) if a.get("_clear") else (a, f)
            return blend_clear(solid, w)
        keys = {
            "metallic", "roughness", "transmission", "ior",
            "clearcoat", "clearcoat_roughness", "sheen_roughness", "subsurface",
            "anisotropy", "anisotropy_rotation",
        }
        vec_keys = {"base_color", "emission", "sheen_color", "subsurface_radius"}
        out = {}
        for k in set(a) | set(b):
            va, vb = a.get(k, DEFAULT.get(k)), b.get(k, DEFAULT.get(k))
            if k in keys or k in vec_keys:
                va = va if va is not None else (0.0 if k in keys else [0.0] * 3)
                vb = vb if vb is not None else (0.0 if k in keys else [0.0] * 3)
                out[k] = (np.array(va) * (1 - f) + np.array(vb) * f).tolist() if k not in keys else float(va * (1 - f) + vb * f)
            else:
                out[k] = (a if f < 0.5 else b).get(k, va)  # textures: the dominant side
        return out

    def principled(self, node, material):
        i = node.inputs
        self._eval = self.eval_fast_sockets(node, material)
        self._baked = self.bake_sockets(node, material)
        self._quiet = {self._socket_of(node, k).name for k in (set(self._baked) | set(self._eval))}
        for sname in ("Metallic", "Roughness"):
            if sname in i and self.texture_of(i[sname], material, quiet=True) is not None:
                self._quiet.add(sname)
        get = lambda *names: next((i[n] for n in names if n in i), None)
        v = lambda *names: self.value(get(*names), material) if get(*names) is not None else 0.0
        p = dict(
            metallic=v("Metallic"),
            roughness=v("Roughness"),
            ior=v("IOR"),
            transmission=v("Transmission Weight", "Transmission"),
            clearcoat=v("Coat Weight", "Clearcoat"),
            clearcoat_roughness=v("Coat Roughness", "Clearcoat Roughness"),
        )
        for sock_names, param_key in (
            (("Coat Weight", "Clearcoat"), "clearcoat_texture"),
            (("Coat Roughness", "Clearcoat Roughness"), "clearcoat_roughness_texture"),
            (("Sheen Tint",), "sheen_color_texture"),
            (("Sheen Roughness",), "sheen_roughness_texture"),
            (("Transmission Weight", "Transmission"), "transmission_texture"),
            (("Subsurface Weight", "Subsurface"), "subsurface_texture"),
        ):
            sock = get(*sock_names)
            if sock is not None:
                tidx = self.texture_of(sock, material, quiet=True)
                if tidx is not None:
                    p[param_key] = tidx
                    if param_key in {"clearcoat_texture", "transmission_texture", "subsurface_texture"}:
                        base_k = param_key[:-8]
                        p[base_k] = max(p.get(base_k, 0.0), 1.0)
                    elif param_key == "clearcoat_roughness_texture":
                        p["clearcoat_roughness"] = max(p.get("clearcoat_roughness", 0.0), 1.0)
        # Detect ShaderNodeVertexColor / ShaderNodeAttribute connected to Base Color
        bc_sock = i.get("Base Color")
        if bc_sock is not None and bc_sock.is_linked:
            src_node = bc_sock.links[0].from_node
            if src_node.bl_idname in {"ShaderNodeVertexColor", "ShaderNodeAttribute"}:
                p["use_vertex_color"] = True
        aniso = v("Anisotropic")
        if aniso > 0.0:
            p["anisotropy"] = float(np.clip(aniso, 0.0, 1.0))
            p["anisotropy_rotation"] = float(v("Anisotropic Rotation") * (2.0 * np.pi))
        sheen = v("Sheen Weight", "Sheen")
        if sheen > 0:
            tint = self.color(get("Sheen Tint"), material, False) if get("Sheen Tint") is not None else [1.0] * 3
            p["sheen_color"] = [sheen * c for c in tint] if isinstance(tint, list) else [sheen] * 3
            p["sheen_roughness"] = v("Sheen Roughness")
        sss = v("Subsurface Weight", "Subsurface")
        if sss > 0.0:
            p["subsurface"] = float(np.clip(sss, 0.0, 1.0))
            rad_sock = get("Subsurface Radius")
            rad = [float(x) for x in rad_sock.default_value[:3]] if rad_sock is not None else [0.05, 0.05, 0.05]
            scale_sock = get("Subsurface Scale")
            scale = 1.0
            if scale_sock is not None:
                if scale_sock.is_linked:
                    sc_val = node_eval.eval_socket(scale_sock, self._img_px)
                    scale = float(np.mean(sc_val)) if sc_val is not None else 0.5
                else:
                    scale = float(scale_sock.default_value)
            # Blender 4.x Principled BSDF multiplies Subsurface Radius by Subsurface Scale in world units.
            eff_scale = max(scale, 0.0)
            p["subsurface_radius"] = [max(0.0, r * eff_scale) for r in rad]
        alpha = get("Alpha")
        alpha_tex = self.alpha_of(alpha, material) if alpha is not None else None
        p["base_color"] = self.color(i["Base Color"], material, True)
        tex = self.texture_of(i["Base Color"], material)
        if tex is not None:
            p["base_color"] = [1.0, 1.0, 1.0]
            p["base_color_texture"] = tex
        emit_color = get("Emission Color", "Emission")
        if emit_color is not None:
            strength = get("Emission Strength")
            p["emission"] = self.emission(emit_color, strength, material)
            et = self.texture_of(emit_color, material)
            if et is not None:
                p["emission_texture"] = et
                p["emission"] = [float(strength.default_value if strength is not None else 1.0)] * 3
        p.update(self.metallic_roughness(i, p, material))
        p.update(self.baked_params(node, material, p))
        p.update(self.normal_params(node, material))
        if alpha_tex is not None:
            p["opacity_texture"] = alpha_tex
        elif "alpha" in self._eval:
            p["opacity_texture"] = self.scene.add_image(self._eval["alpha"])
        elif "alpha" in self._baked:
            a_rgb = self._baked["alpha"]
            lum = np.clip(0.2126 * a_rgb[..., 0] + 0.7152 * a_rgb[..., 1] + 0.0722 * a_rgb[..., 2], 0.0, 1.0)
            p["opacity_texture"] = self.scene.add_image(np.repeat(lum[..., None], 3, axis=2))
        elif alpha is not None and alpha.is_linked:
            self.warn(f"Material '{material.name}': only an image texture's Alpha can drive Alpha; rendering opaque")
        elif alpha is not None and alpha.default_value < 1.0:
            p = blend_clear(p, 1.0 - float(alpha.default_value))
        return p

    # -- fast NumPy & baked procedural inputs --------------------------------------------------

    BAKED = {"base_color": ("Base Color",), "roughness": ("Roughness",), "metallic": ("Metallic",),
             "emission": ("Emission Color", "Emission"), "alpha": ("Alpha",)}

    def _socket_of(self, node, key):
        return next(node.inputs[n] for n in self.BAKED[key] if n in node.inputs)

    def eval_fast_sockets(self, node, material):
        """Evaluates image-driven node chains (ColorRamp, Mix, Math, Invert, ...) directly in NumPy."""
        out = {}
        for key in self.BAKED:
            if not any(n in node.inputs for n in self.BAKED[key]):
                continue
            sock = self._socket_of(node, key)
            if not sock.is_linked:
                continue
            if key == "alpha":
                if self.alpha_of(sock, material) is not None:
                    continue
                img = node_eval.eval_scalar_image(sock, self._img_px)
                if img is not None:
                    out["alpha"] = img
                continue
            if self.texture_of(sock, material, quiet=True) is not None:
                continue
            if key in {"roughness", "metallic"}:
                img = node_eval.eval_scalar_image(sock, self._img_px)
            else:
                img = node_eval.eval_color_image(sock, self._img_px)
            if img is not None:
                out[key] = img
        return out

    def bake_sockets(self, node, material):
        """{key: the baked (H, W, 3) image} for the sockets of `node` fed by something other than an image
        texture. Empty (with a warning) when there is no object with UVs to bake over or the bake fails."""
        todo = []
        for key in self.BAKED:
            if key in self._eval or not any(n in node.inputs for n in self.BAKED[key]):
                continue
            sock = self._socket_of(node, key)
            if key == "alpha":
                if sock.is_linked and self.alpha_of(sock, material) is None:
                    todo.append((key, node.name, sock.identifier))
                continue
            if sock.is_linked and self.texture_of(sock, material, quiet=True) is None:
                todo.append((key, node.name, sock.identifier))
        if not todo:
            return {}
        ob = self.bake_ob
        if ob is None or ob.type != "MESH" or not ob.original.data.uv_layers:
            self.warn(f"Material '{material.name}': procedural inputs need an object with UVs to be baked; using the default values")
            return {}
        try:
            return bake_material.bake(material, ob, todo, self.bake_size)
        except RuntimeError as e:
            self.warn(f"Material '{material.name}': {e}")
            return {}

    def baked_params(self, node, material, p):
        """Textures for the fast-evaluated and Cycles-baked sockets (roughness & metallic share one image)."""
        out = {}
        combined = {k: v[..., :3] for k, v in self._eval.items()}
        combined.update(self._baked)
        rgba = lambda a: np.concatenate([a, np.ones(a.shape[:2] + (1,), np.float32)], axis=2)
        if "base_color" in combined:
            out["base_color"] = [1.0, 1.0, 1.0]
            out["base_color_texture"] = self.scene.add_image(rgba(combined["base_color"]))
        if "emission" in combined:
            strength = node.inputs["Emission Strength"].default_value if "Emission Strength" in node.inputs else 1.0
            out["emission"] = [float(strength)] * 3
            out["emission_texture"] = self.scene.add_image(rgba(combined["emission"]))
        if "roughness" in combined or "metallic" in combined:
            size = next(combined[k].shape[:2] for k in ("roughness", "metallic") if k in combined)
            packed = np.ones((size[0], size[1], 4), np.float32)
            for key, ch in (("roughness", 1), ("metallic", 2)):
                if key in combined:
                    arr = combined[key]
                    if arr.shape[:2] != size:
                        yy = (np.arange(size[0]) * arr.shape[0] // size[0])[:, None]
                        xx = (np.arange(size[1]) * arr.shape[1] // size[1])[None, :]
                        arr = arr[yy, xx]
                    packed[..., ch] = arr[..., 0]
                else:
                    packed[..., ch] = p[key]
            out.update(roughness=1.0, metallic=1.0, metallic_roughness_texture=self.scene.add_image(packed))
        return out

    # -- sockets --------------------------------------------------------------------------------

    def value(self, socket, material):
        if socket.is_linked and socket.name not in self._quiet:
            self.warn(f"Material '{material.name}': a node connected to '{socket.name}' is not supported; using its default value")
        return float(socket.default_value)

    def color(self, socket, material, with_texture):
        """The constant color of a socket (a linked image texture is handled by `texture_of`)."""
        if socket.is_linked:
            if self.texture_of(socket, material, quiet=True) is not None:
                return [1.0, 1.0, 1.0]
            if socket.name not in self._quiet:
                self.warn(f"Material '{material.name}': a node connected to '{socket.name}' is not supported; using its default color")
        return [float(c) for c in socket.default_value[:3]]

    def emission(self, color_socket, strength_socket, material):
        s = 1.0 if strength_socket is None else self.value(strength_socket, material)
        c = self.color(color_socket, material, False)
        return [x * s for x in c]

    def image_index(self, image, channels=None):
        key = (image.name_full, channels)
        if key not in self.images:
            px = images.pixels(image)
            if px is None:
                return None
            self.images[key] = self.scene.add_image(px)
        return self.images[key]

    def alpha_of(self, socket, material):
        """The Alpha output of an image texture linked to `socket` as a gray image (alpha in every channel), or
        None. Images without an alpha channel have nothing to cut out, so they give None too."""
        if not socket.is_linked:
            return None
        link = socket.links[0]
        n = link.from_node
        if n.bl_idname not in IMAGE_NODES or n.image is None or link.from_socket.name != "Alpha":
            return None
        if n.image.source == "TILED":
            self.warn(f"Material '{material.name}': the alpha of a UDIM image is not supported; rendering opaque")
            return None
        if n.image.alpha_mode == "NONE" or n.image.depth not in {32, 64, 128}:
            return None
        key = (n.image.name_full, "alpha")
        if key not in self.images:
            px = images.pixels(n.image)
            if px is None:
                return None
            self.images[key] = self.scene.add_image(np.repeat(px[..., 3:4], 3, axis=2))
        return self.images[key]

    def texture_of(self, socket, material, quiet=False):
        if not socket.is_linked:
            return None
        n = socket.links[0].from_node
        if n.bl_idname in IMAGE_NODES and n.image is not None:
            if n.image.source == "TILED":
                return self.udim_index(n.image, material, quiet)
            return self.image_index(n.image)
        return None

    # -- UDIM ---------------------------------------------------------------------------------------

    def udim_layout(self, material):
        """{tile number: (column, row)} and the grid size of the first UDIM image a material uses, or None.

        UDIM tiles become one atlas image (tile (col, row) at that cell) and the mesh UVs are moved
        into the atlas (`atlas_uvs`), so the renderer needs no tiled textures."""
        if material is None or not material.use_nodes or material.node_tree is None:
            return None
        for n in material.node_tree.nodes:
            if n.bl_idname == "ShaderNodeTexImage" and n.image is not None and n.image.source == "TILED":
                nums = sorted(t.number for t in n.image.tiles)
                cells = {num: ((num - 1001) % 10, (num - 1001) // 10) for num in nums}
                return cells, max(c for c, _ in cells.values()) + 1, max(r for _, r in cells.values()) + 1
        return None

    def udim_index(self, image, material, quiet):
        key = (image.name_full, "udim")
        if key in self.images:
            return self.images[key]
        layout = self.udim_layout_of(image)
        cells, cols, rows = layout
        tiles = {}
        for t in image.tiles:
            path = bpy.path.abspath(image.filepath).replace("<UDIM>", str(t.number))
            if not os.path.exists(path):
                if not quiet:
                    self.warn(f"Material '{material.name}': UDIM tile {t.number} is missing ({path})")
                continue
            im = bpy.data.images.load(path, check_existing=False)
            try:
                im.colorspace_settings.name = image.colorspace_settings.name
                tiles[t.number] = images.pixels(im)
            finally:
                bpy.data.images.remove(im)
        if not tiles:
            return None
        th = max(p.shape[0] for p in tiles.values())
        tw = max(p.shape[1] for p in tiles.values())
        atlas = np.zeros((rows * th, cols * tw, 4), np.float32)
        atlas[..., 3] = 1.0
        for num, px in tiles.items():
            c, r = cells[num]
            if px.shape[:2] != (th, tw):
                yy = (np.arange(th) * px.shape[0] // th)[:, None]
                xx = (np.arange(tw) * px.shape[1] // tw)[None, :]
                px = px[yy, xx]
            # `px` has its top row first; tile row r counts from the bottom of the atlas.
            y0 = (rows - 1 - r) * th
            atlas[y0 : y0 + th, c * tw : (c + 1) * tw] = px
        self.images[key] = self.scene.add_image(atlas)
        return self.images[key]

    @staticmethod
    def udim_layout_of(image):
        nums = sorted(t.number for t in image.tiles)
        cells = {num: ((num - 1001) % 10, (num - 1001) // 10) for num in nums}
        return cells, max(c for c, _ in cells.values()) + 1, max(r for _, r in cells.values()) + 1

    def metallic_roughness(self, inputs, params, material):
        """glTF packs roughness (G) and metallic (B) in one image; build it from the two textures."""
        m, r = inputs["Metallic"], inputs["Roughness"]
        tm, tr = self.texture_of(m, material, quiet=True), self.texture_of(r, material, quiet=True)
        if tm is None and tr is None:
            return {}
        w = h = 1
        sources = {}
        for name, sock in (("m", m), ("r", r)):
            n = sock.links[0].from_node if sock.is_linked and sock.links[0].from_node.bl_idname in IMAGE_NODES else None
            if n is not None and n.image is not None:
                px = images.pixels(n.image)
                if px is not None:
                    sources[name] = px
                    h, w = max(h, px.shape[0]), max(w, px.shape[1])
        packed = np.zeros((h, w, 4), np.float32)
        packed[..., 3] = 1.0
        for name, ch, sock in (("r", 1, r), ("m", 2, m)):
            if name in sources:
                px = sources[name]
                if px.shape[:2] != (h, w):  # nearest resize; the two textures are rarely different sizes
                    yy = (np.arange(h) * px.shape[0] // h)[:, None]
                    xx = (np.arange(w) * px.shape[1] // w)[None, :]
                    px = px[yy, xx]
                packed[..., ch] = px[..., 0]
            else:
                packed[..., ch] = float(sock.default_value)
        return dict(metallic=1.0, roughness=1.0, metallic_roughness_texture=self.scene.add_image(packed))

    def _eval_normal_node(self, n, material, depth=0):
        """Returns `(rgba_pixels_or_None, image_index_or_None, scale)` for NormalMap / Bump chains."""
        if depth > 6 or n is None:
            return None, None, 1.0
        if n.bl_idname == "ShaderNodeNormalMap" and n.space == "TANGENT":
            col = n.inputs["Color"]
            strength = float(n.inputs["Strength"].default_value)
            if col.is_linked and col.links[0].from_node.bl_idname == "ShaderNodeTexImage" and col.links[0].from_node.image is not None:
                im = col.links[0].from_node.image
                px = self._img_px.get(im.name_full)
                if px is None:
                    px = images.pixels(im)
                    if px is not None:
                        self._img_px[im.name_full] = px
                if px is not None and strength > 1.05:
                    # Bake Cycles's `normalize((1 - s)*N + s*N_map)` formula for high strengths (> 1).
                    baked = node_eval.encode_normal_rgba(node_eval.apply_normal_strength(px, strength))
                    return baked, self.scene.add_image(baked), 1.0
                idx = self.image_index(im)
                return px, idx, strength
            px = node_eval.eval_color_image(col, self._img_px)
            if px is not None:
                if strength > 1.05:
                    baked = node_eval.encode_normal_rgba(node_eval.apply_normal_strength(px, strength))
                    return baked, self.scene.add_image(baked), 1.0
                return px, self.scene.add_image(px), strength
            return None, None, 1.0

        if n.bl_idname == "ShaderNodeBump":
            strength = float(n.inputs["Strength"].default_value)
            distance = float(n.inputs["Distance"].default_value)
            invert = bool(getattr(n, "invert", False))
            base_px, base_idx, base_str = (None, None, 1.0)
            if "Normal" in n.inputs and n.inputs["Normal"].is_linked:
                base_px, base_idx, base_str = self._eval_normal_node(n.inputs["Normal"].links[0].from_node, material, depth + 1)
            bump_px = None
            h_sock = n.inputs["Height"]
            if h_sock.is_linked:
                src = h_sock.links[0].from_node
                if src.bl_idname == "ShaderNodeTexNoise":
                    detail = float(src.inputs["Detail"].default_value) if "Detail" in src.inputs else 2.0
                    rough = float(src.inputs["Roughness"].default_value) if "Roughness" in src.inputs else 0.5
                    distort = float(src.inputs["Distortion"].default_value) if "Distortion" in src.inputs else 0.0
                    h = node_eval.tileable_noise_height(1024, freq=88, detail=detail, roughness=rough, distortion=distort)
                    bump_px = node_eval.height_to_normal(h, strength=strength * 0.60, distance=min(distance, 1.8), invert=invert)
                else:
                    h = node_eval.eval_socket(h_sock, self._img_px)
                    if h is not None and np.ndim(h) >= 2:
                        bump_px = node_eval.height_to_normal(h, strength=strength, distance=distance, invert=invert)
            if bump_px is not None and base_px is not None:
                merged = node_eval.blend_normals_rnm(base_px, bump_px, base_strength=base_str, detail_strength=1.0)
                return merged, self.scene.add_image(merged), 1.0
            if bump_px is not None:
                return bump_px, self.scene.add_image(bump_px), 1.0
            if base_idx is not None:
                return base_px, base_idx, base_str
            return None, None, 1.0
        return None, None, 1.0

    def normal_params(self, node, material):
        if "Normal" not in node.inputs or not node.inputs["Normal"].is_linked:
            return {}
        px, idx, scale = self._eval_normal_node(node.inputs["Normal"].links[0].from_node, material)
        if idx is not None:
            self._normal_px = px
            return dict(normal_texture=idx, normal_scale=scale)
        self.warn(f"Material '{material.name}': only a tangent-space Normal Map or Bump node is supported")
        return {}


def atlas_uvs(uvs, cols, rows):
    """Blender's UV space puts tile (c, r) at [c, c+1] x [r, r+1]; the atlas has the same cells scaled
    to the unit square, so a UDIM material's UVs only need dividing by the grid size."""
    return uvs / np.array([cols, rows], np.float32)
