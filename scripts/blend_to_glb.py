"""Headless Blender script: converts a legacy Cycles or Principled `.blend` scene
into a self-contained PBR glTF 2.0 `.glb` with textures, cameras, lights, and
emissive-mesh equivalents for Blender AREA lights.

Usage:
  Blender --background input.blend --python scripts/blend_to_glb.py -- output.glb
"""
import math
import sys

import bpy
from mathutils import Vector


def find_image_upstream(socket, depth=0, visited=None):
    """Walks upstream from a Color socket to find the primary TEX_IMAGE node, if any."""
    if visited is None:
        visited = set()
    if depth > 12 or not socket.is_linked:
        return None
    link = socket.links[0]
    node = link.from_node
    if node in visited:
        return None
    visited.add(node)
    if node.type == "TEX_IMAGE" and node.image is not None:
        return node
    # For Mix/RGB nodes, search color inputs in priority order
    for inp in node.inputs:
        if inp.type in ("RGBA", "VECTOR") and inp.is_linked:
            found = find_image_upstream(inp, depth + 1, visited)
            if found is not None:
                return found
    return None


def eval_color_default(socket, depth=0, visited=None):
    """Extracts a representative RGB tuple from a Color socket when no image texture is found."""
    if visited is None:
        visited = set()
    if not socket.is_linked:
        val = socket.default_value
        return (float(val[0]), float(val[1]), float(val[2]))
    if depth > 12:
        return (0.5, 0.5, 0.5)
    node = socket.links[0].from_node
    if node in visited:
        return (0.5, 0.5, 0.5)
    visited.add(node)
    if node.type == "RGB":
        c = node.outputs[0].default_value
        return (float(c[0]), float(c[1]), float(c[2]))
    if node.type == "VALTORGB":
        elems = node.color_ramp.elements
        if elems:
            mid = elems[len(elems) // 2].color
            return (float(mid[0]), float(mid[1]), float(mid[2]))
    if node.type == "MIX" and getattr(node, "data_type", "") == "RGBA":
        # Blender 4+ Mix Color node: inputs 6 (A), 7 (B)
        for idx in (6, 7):
            if idx < len(node.inputs):
                return eval_color_default(node.inputs[idx], depth + 1, visited)
    for inp in node.inputs:
        if inp.type == "RGBA":
            return eval_color_default(inp, depth + 1, visited)
    return (0.5, 0.5, 0.5)


def collect_shaders(node, out_list, visited=None, depth=0):
    """Collects all BSDF / EMISSION nodes feeding `node`, descending into Node Groups."""
    if visited is None:
        visited = set()
    if node is None or node in visited or depth > 16:
        return
    visited.add(node)
    if node.type in (
        "BSDF_PRINCIPLED",
        "BSDF_DIFFUSE",
        "BSDF_GLOSSY",
        "BSDF_GLASS",
        "BSDF_REFRACTION",
        "BSDF_TRANSPARENT",
        "EMISSION",
    ):
        out_list.append(node)
        return
    if node.type == "GROUP" and node.node_tree is not None:
        for gn in node.node_tree.nodes:
            if gn.type == "GROUP_OUTPUT":
                for inp in gn.inputs:
                    if inp.is_linked:
                        collect_shaders(inp.links[0].from_node, out_list, visited, depth + 1)
                return
    for inp in node.inputs:
        if inp.is_linked:
            collect_shaders(inp.links[0].from_node, out_list, visited, depth + 1)


def convert_legacy_material(mat):
    """Converts a non-Principled Cycles material into a glTF-exportable Principled BSDF."""
    if not mat.use_nodes or mat.node_tree is None:
        return
    nt = mat.node_tree
    out_node = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None)
    if out_node is None:
        out_node = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
    if out_node is None or not out_node.inputs["Surface"].is_linked:
        return
    root = out_node.inputs["Surface"].links[0].from_node
    if root.type == "BSDF_PRINCIPLED":
        return

    shaders = []
    collect_shaders(root, shaders)
    if not shaders:
        return
    if any(n.type == "BSDF_PRINCIPLED" for n in shaders):
        return

    base_color = (0.65, 0.65, 0.65)
    base_img = None
    roughness = 0.72
    metallic = 0.0
    transmission = 0.0
    ior = 1.45
    alpha = 1.0
    emission = None
    emission_strength = 0.0

    diff_nodes = [n for n in shaders if n.type == "BSDF_DIFFUSE"]
    gloss_nodes = [n for n in shaders if n.type == "BSDF_GLOSSY"]
    glass_nodes = [n for n in shaders if n.type in ("BSDF_GLASS", "BSDF_REFRACTION")]
    transp_nodes = [n for n in shaders if n.type == "BSDF_TRANSPARENT"]
    em_nodes = [n for n in shaders if n.type == "EMISSION"]

    # Pure emissive lamps/panels
    if em_nodes and not diff_nodes and not gloss_nodes and not glass_nodes:
        en = em_nodes[0]
        emission = eval_color_default(en.inputs["Color"])
        emission_strength = float(en.inputs["Strength"].default_value)
        base_color = (0.0, 0.0, 0.0)
        roughness = 1.0
    else:
        if diff_nodes:
            dn = diff_nodes[0]
            base_img = find_image_upstream(dn.inputs["Color"])
            base_color = eval_color_default(dn.inputs["Color"])
            roughness = max(0.35, float(dn.inputs["Roughness"].default_value) if "Roughness" in dn.inputs else 0.7)
            if gloss_nodes:
                gn = gloss_nodes[0]
                g_rough = float(gn.inputs["Roughness"].default_value)
                roughness = max(0.18, min(0.85, 0.55 * roughness + 0.45 * g_rough))
        elif gloss_nodes:
            gn = gloss_nodes[0]
            base_img = find_image_upstream(gn.inputs["Color"])
            base_color = eval_color_default(gn.inputs["Color"])
            roughness = float(gn.inputs["Roughness"].default_value)
            metallic = 0.92
        elif glass_nodes:
            gn = glass_nodes[0]
            base_color = eval_color_default(gn.inputs["Color"])
            roughness = float(gn.inputs["Roughness"].default_value)
            ior = float(gn.inputs["IOR"].default_value)
            lname = mat.name.lower()
            if "lamp" in lname:
                # Frosted glass ceiling lamp shades: glowing milk-glass avoids trapping point
                # lights inside high-variance refractive shells while looking warm and clean.
                base_color = (0.95, 0.93, 0.88)
                roughness = 0.35
                transmission = 0.0
                emission = (1.0, 0.93, 0.80)
                emission_strength = 4.5
            else:
                transmission = 0.95
                if "frosted" in lname or "window" in lname:
                    # Architectural window glass: keep low IOR so sunlight streams cleanly indoors.
                    ior = 1.02
                    roughness = 0.02
        elif transp_nodes:
            base_color = eval_color_default(transp_nodes[0].inputs["Color"])
            alpha = 0.08
            roughness = 0.05

        if glass_nodes and transp_nodes:
            # Thin architectural window glass (Cycles often mixes Glass + Transparent so sunlight passes through)
            transmission = 0.96
            ior = 1.02
            roughness = 0.02
            mat["verion_transparent_shadows"] = True

        if em_nodes:
            en = em_nodes[0]
            emission = eval_color_default(en.inputs["Color"])
            emission_strength = float(en.inputs["Strength"].default_value)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (out_node.location.x - 320, out_node.location.y)
    bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
    bsdf.inputs["Roughness"].default_value = max(0.0, min(1.0, roughness))
    bsdf.inputs["Metallic"].default_value = metallic
    if "IOR" in bsdf.inputs:
        bsdf.inputs["IOR"].default_value = ior
    if "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    elif "Transmission" in bsdf.inputs:
        bsdf.inputs["Transmission"].default_value = transmission
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if emission is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
        elif "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = (*emission, 1.0)

    if base_img is not None and base_img.image is not None:
        # Create a fresh TEX_IMAGE in this material's own node tree (handles images inside Node Groups!)
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = base_img.image
        tex.location = (bsdf.location.x - 320, bsdf.location.y)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    # Reconnect surface output
    for l in list(out_node.inputs["Surface"].links):
        nt.links.remove(l)
    nt.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])


def tag_ray_visibility_and_hide_portals():
    """Exports Cycles per-object ray visibility (camera/diffuse/glossy/transmission/shadow,
    holdout, shadow catcher) into glTF node extras, while hiding pure Cycles light portals."""
    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            continue
        lname = obj.name.lower()
        mat_portal = any(
            slot.material is not None and "portal" in slot.material.name.lower()
            for slot in obj.material_slots
        )
        if "portal" in lname or mat_portal:
            obj.hide_render = True
            obj.hide_viewport = True
            continue
        vis_cam = bool(getattr(obj, "visible_camera", True))
        vis_diff = bool(getattr(obj, "visible_diffuse", True))
        vis_gloss = bool(getattr(obj, "visible_glossy", True))
        vis_trans = bool(getattr(obj, "visible_transmission", True))
        vis_shad = bool(getattr(obj, "visible_shadow", True))
        is_holdout = bool(getattr(obj, "is_holdout", False))
        is_catcher = bool(getattr(obj, "is_shadow_catcher", False))
        if not (vis_cam and vis_diff and vis_gloss and vis_trans and vis_shad) or is_holdout or is_catcher:
            obj["verion_visible_camera"] = vis_cam
            obj["verion_visible_diffuse"] = vis_diff
            obj["verion_visible_glossy"] = vis_gloss
            obj["verion_visible_transmission"] = vis_trans
            obj["verion_visible_shadow"] = vis_shad
            obj["verion_holdout"] = is_holdout
            obj["verion_shadow_catcher"] = is_catcher


def convert_area_lights_to_meshes():
    """glTF KHR_lights_punctual only supports Point/Spot/Directional; convert visible non-portal
    AREA lights into soft emissive quad meshes, skipping Cycles camera-invisible fill cards."""
    area_objs = [
        o
        for o in list(bpy.data.objects)
        if o.type == "LIGHT"
        and o.data.type == "AREA"
        and not o.hide_render
        and not o.hide_viewport
        and getattr(o, "visible_camera", True)
        and not getattr(o.data.cycles, "is_portal", False)
        and "portal" not in o.name.lower()
    ]
    for obj in area_objs:
        light = obj.data
        sx = float(getattr(light, "size", 1.0))
        sy = float(getattr(light, "size_y", sx)) if getattr(light, "shape", "SQUARE") == "RECTANGLE" else sx
        area = max(sx * sy, 1e-4)
        radiance = float(light.energy) / (area * math.pi)
        if radiance < 0.05 or float(light.energy) > 500.0:
            obj.hide_render = True
            continue
        radiance = min(radiance, 12.0)

        hx, hy = sx * 0.5, sy * 0.5
        mesh = bpy.data.meshes.new(f"{obj.name}_emissive_mesh")
        mesh.from_pydata([(-hx, -hy, 0.0), (hx, -hy, 0.0), (hx, hy, 0.0), (-hx, hy, 0.0)], [], [(0, 1, 2, 3)])
        mesh.update()

        mat = bpy.data.materials.new(f"{obj.name}_emissive_mat")
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (0.0, 0.0, 0.0, 1.0)
        bsdf.inputs["Roughness"].default_value = 1.0
        col = tuple(float(c) for c in light.color)
        bsdf.inputs["Emission Color"].default_value = (*col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = radiance
        mesh.materials.append(mat)

        new_obj = bpy.data.objects.new(f"{obj.name}_panel", mesh)
        new_obj.matrix_world = obj.matrix_world.copy()
        bpy.context.scene.collection.objects.link(new_obj)


def normalize_punctual_lights():
    """Calibrates punctual lights to radiometric units matching real-world HDRIs (when exported
    with `export_import_convert_lighting_mode='RAW'`, avoiding Blender's 683 lm/W explosion)."""
    for obj in list(bpy.data.objects):
        if obj.type != "LIGHT" or obj.hide_render:
            continue
        if obj.data.type == "SUN":
            obj.data.energy = max(4.0, min(float(obj.data.energy), 10.0))
            obj.data.color = (1.0, 0.93, 0.82)
        elif obj.data.type in ("POINT", "SPOT"):
            # Convert Blender radiant watts to candela-like radiometric intensity (~W / 4pi)
            obj.data.energy = min(float(obj.data.energy) / (4.0 * math.pi), 18.0)


def export_procedural_shader_graphs():
    """Compiles Cycles procedural texture chains (`TEX_NOISE`, `TEX_VORONOI`, `TEX_WAVE`,
    `TEX_CHECKER`, `VALTORGB`, `LIGHT_PATH`) feeding Principled BSDF into `verion_shader_graph`
    JSON bytecode extras for Verion's GPU procedural shader VM."""
    exported = 0
    for mat in list(bpy.data.materials):
        if not mat.use_nodes or mat.node_tree is None or "verion_shader_graph" in mat:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        bc_in = bsdf.inputs.get("Base Color")
        if bc_in is None or not bc_in.is_linked:
            continue
        src_node = bc_in.links[0].from_node
        # Skip plain image textures (glTF already exports them natively).
        if src_node.type == "TEX_IMAGE":
            continue
        ops = []
        reg = 0

        def emit_node(node, depth=0):
            nonlocal reg
            if depth > 8 or reg >= 14:
                return None
            if node.type == "TEX_NOISE":
                c_reg = reg
                reg += 1
                ops.append({"op": "tex_coord", "dst": c_reg, "space": "object"})
                out_reg = reg
                reg += 1
                ops.append({
                    "op": "noise3d",
                    "dst": out_reg,
                    "coord": c_reg,
                    "scale": float(node.inputs["Scale"].default_value),
                    "detail": float(node.inputs["Detail"].default_value),
                    "roughness": float(node.inputs["Roughness"].default_value) if "Roughness" in node.inputs else 0.5,
                    "distortion": float(node.inputs["Distortion"].default_value) if "Distortion" in node.inputs else 0.0,
                })
                return out_reg
            if node.type == "TEX_VORONOI":
                c_reg = reg
                reg += 1
                ops.append({"op": "tex_coord", "dst": c_reg, "space": "object"})
                out_reg = reg
                reg += 1
                feat = getattr(node, "feature", "F1")
                mode = "distance_to_edge" if feat == "DISTANCE_TO_EDGE" else ("smooth_f1" if feat == "SMOOTH_F1" else "f1")
                ops.append({
                    "op": "voronoi3d",
                    "dst": out_reg,
                    "coord": c_reg,
                    "scale": float(node.inputs["Scale"].default_value),
                    "randomness": float(node.inputs["Randomness"].default_value) if "Randomness" in node.inputs else 1.0,
                    "mode": mode,
                })
                return out_reg
            if node.type == "TEX_WAVE":
                c_reg = reg
                reg += 1
                ops.append({"op": "tex_coord", "dst": c_reg, "space": "object"})
                out_reg = reg
                reg += 1
                ops.append({
                    "op": "wave",
                    "dst": out_reg,
                    "coord": c_reg,
                    "scale": float(node.inputs["Scale"].default_value),
                    "distortion": float(node.inputs["Distortion"].default_value),
                    "detail": float(node.inputs["Detail"].default_value),
                    "rings": getattr(node, "wave_type", "BANDS") == "RINGS",
                })
                return out_reg
            if node.type == "TEX_CHECKER":
                c_reg = reg
                reg += 1
                ops.append({"op": "tex_coord", "dst": c_reg, "space": "object"})
                out_reg = reg
                reg += 1
                ops.append({
                    "op": "checker",
                    "dst": out_reg,
                    "coord": c_reg,
                    "scale": float(node.inputs["Scale"].default_value),
                    "color_a": list(node.inputs["Color1"].default_value[:3]),
                    "color_b": list(node.inputs["Color2"].default_value[:3]),
                })
                return out_reg
            if node.type == "VALTORGB" and node.inputs["Fac"].is_linked:
                in_r = emit_node(node.inputs["Fac"].links[0].from_node, depth + 1)
                if in_r is None:
                    return None
                elems = node.color_ramp.elements
                if len(elems) >= 2:
                    out_reg = reg
                    reg += 1
                    ops.append({
                        "op": "color_ramp",
                        "dst": out_reg,
                        "src": in_r,
                        "pos0": float(elems[0].position),
                        "color0": list(elems[0].color[:3]),
                        "pos1": float(elems[-1].position),
                        "color1": list(elems[-1].color[:3]),
                        "smooth": node.color_ramp.interpolation != "LINEAR",
                    })
                    return out_reg
            return None

        out_r = emit_node(src_node)
        if out_r is not None and ops:
            ops.append({"op": "output", "target": "base_color", "src": out_r, "strength": 1.0})
            mat["verion_shader_graph"] = {"ops": ops}
            exported += 1
    if exported:
        print(f"Exported {exported} procedural GPU shader graphs")


def main():
    argv = sys.argv
    if "--" not in argv or len(argv) <= argv.index("--") + 1:
        raise SystemExit("Usage: blender --background in.blend --python scripts/blend_to_glb.py -- out.glb")
    out_path = argv[argv.index("--") + 1]

    # Make all linked library datablocks local so material conversions apply cleanly.
    bpy.ops.object.make_local(type="ALL")
    for mat in list(bpy.data.materials):
        if mat.library is not None:
            mat.make_local()

    converted = 0
    for mat in list(bpy.data.materials):
        before = mat.use_nodes and mat.node_tree is not None and any(
            n.type == "BSDF_PRINCIPLED" for n in mat.node_tree.nodes
        )
        convert_legacy_material(mat)
        after = mat.use_nodes and mat.node_tree is not None and any(
            n.type == "BSDF_PRINCIPLED" for n in mat.node_tree.nodes
        )
        if after and not before:
            converted += 1

    tag_ray_visibility_and_hide_portals()
    export_procedural_shader_graphs()
    convert_area_lights_to_meshes()
    normalize_punctual_lights()
    print(f"Converted {converted} legacy Cycles materials to Principled BSDF")

    # Export self-contained GLB (RAW lighting mode avoids Blender's 683 lm/W photometric boost).
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_apply=True,
        export_cameras=True,
        export_lights=True,
        export_extras=True,
        export_import_convert_lighting_mode="RAW",
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_texcoords=True,
        export_normals=True,
        export_tangents=False,
        export_yup=True,
        use_renderable=True,
    )
    print(f"Exported {out_path}")


if __name__ == "__main__":
    main()
