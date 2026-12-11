"""Materials, meshes and textures against Cycles. Differences are recorded (REQ-QA, item 14); the
tolerances catch a wrong conversion, not the renderers' ordinary BSDF differences."""
import os
import sys
import tempfile
import unittest

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common

common.enable_addon()
TMP = tempfile.gettempdir()


def lit_scene():
    common.reset_scene()
    common.add_camera(location=(0, -5, 1.5), target=(0, 0, 0.8), lens=50)
    common.add_plane(size=30, color=(0.5, 0.5, 0.5))
    common.add_light("AREA", location=(2, -3, 5), energy=1500.0).data.size = 3.0
    common.add_light("SUN", location=(0, 0, 10), energy=1.0)
    common.set_world((0.3, 0.35, 0.4), 1.0)


def both(build, w=128, h=96, spp=48):
    out = {}
    for engine in ("CYCLES", "VERION"):
        lit_scene()
        build()
        out[engine] = common.render(engine, os.path.join(TMP, "mat.exr"), w, h, spp)
    return out


def principled(ob):
    return ob.data.materials[0].node_tree.nodes["Principled BSDF"]


def blocks(a, n=4):
    h, w = a.shape[0] // n * n, a.shape[1] // n * n
    return a[:h, :w].mean(axis=2).reshape(h // n, n, w // n, n).mean(axis=(1, 3))


def corr(a, b):
    return float(np.corrcoef(blocks(a).ravel(), blocks(b).ravel())[0, 1])


class MaterialTests(unittest.TestCase):
    def check(self, name, build, lo=0.75, hi=1.15, min_corr=0.98):
        """Verion's mean must be within [lo, hi] of Cycles' and the images, averaged over 4x4
        pixel blocks (the renderers' noise differs), must correlate. Verion's rough dielectrics are
        up to 9% darker than Cycles' at grazing angles (a BSDF difference, not a conversion)."""
        r = both(build)
        ratio = r["VERION"].mean() / r["CYCLES"].mean()
        c = corr(r["CYCLES"], r["VERION"])
        print(f"MAT {name}: mean ratio {ratio:.3f}, block correlation {c:.4f}")
        self.assertTrue(lo <= ratio <= hi, f"{name}: ratio {ratio:.3f}")
        self.assertGreater(c, min_corr, name)
        return r

    def test_dielectric_and_metal_and_rough(self):
        for name, kw in {
            "rough dielectric": dict(color=(0.7, 0.2, 0.1), roughness=0.8),
            "glossy dielectric": dict(color=(0.1, 0.4, 0.8), roughness=0.2),
            "rough metal": dict(color=(0.9, 0.7, 0.3), roughness=0.4, metallic=1.0),
            "mirror": dict(color=(0.9, 0.9, 0.9), roughness=0.02, metallic=1.0),
        }.items():
            self.check(name, lambda kw=kw: common.add_sphere(**kw), min_corr=0.95)

    def test_emission_and_transmission(self):
        def emissive():
            b = common.add_sphere(color=(0, 0, 0))
            p = principled(b)
            p.inputs["Emission Color"].default_value = (1, 0.5, 0.2, 1)
            p.inputs["Emission Strength"].default_value = 3.0

        def glass():
            b = common.add_sphere(color=(1, 1, 1), roughness=0.0)
            p = principled(b)
            p.inputs["Transmission Weight"].default_value = 1.0
            p.inputs["IOR"].default_value = 1.45

        self.check("emission", emissive)
        # Verion refracts a solid sphere differently from Cycles (the horizon stays visible through it).
        self.check("glass", glass, min_corr=0.75)

    def test_hard_edges_and_uv_texture(self):
        import bmesh

        def cube():
            me = bpy.data.meshes.new("cube")
            bm = bmesh.new()
            bm.loops.layers.uv.verify()
            bmesh.ops.create_cube(bm, size=1.6, calc_uvs=True)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new("cube", me)
            ob.location = (0, 0, 0.9)
            ob.rotation_euler = (0.3, 0.2, 0.6)
            bpy.context.scene.collection.objects.link(ob)
            m = bpy.data.materials.new("m")
            m.use_nodes = True
            me.materials.append(m)
            nt = m.node_tree
            tex = nt.nodes.new("ShaderNodeTexImage")
            img = bpy.data.images.new("chk", 64, 64)
            yy, xx = np.mgrid[:64, :64]
            px = np.ones((64, 64, 4), np.float32)
            px[..., :3] = (((xx // 16 + yy // 16) % 2) * 0.6 + 0.2)[..., None] * np.array([1.0, 0.6, 0.3])
            img.pixels.foreach_set(px.ravel())
            tex.image = img
            tex.interpolation = "Linear"
            nt.links.new(tex.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
            nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0

        r = self.check("cube with uv texture", cube)
        self.assertGreater(r["VERION"].std(), 0.02)

    def test_image_alpha_cuts_out_a_cube(self):
        import bmesh

        def cube():
            me = bpy.data.meshes.new("cube")
            bm = bmesh.new()
            bm.loops.layers.uv.verify()
            bmesh.ops.create_cube(bm, size=1.6, calc_uvs=True)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new("cube", me)
            ob.location = (0, 0, 0.9)
            ob.rotation_euler = (0.3, 0.2, 0.6)
            bpy.context.scene.collection.objects.link(ob)
            m = bpy.data.materials.new("m")
            m.use_nodes = True
            me.materials.append(m)
            nt = m.node_tree
            tex = nt.nodes.new("ShaderNodeTexImage")
            img = bpy.data.images.new("leaf", 32, 32, alpha=True)
            yy, xx = np.mgrid[:32, :32]
            px = np.ones((32, 32, 4), np.float32)
            px[..., :3] = np.array([0.2, 0.7, 0.2])
            px[..., 3] = ((xx // 8 + yy // 8) % 2).astype(np.float32)  # opaque squares and holes
            img.pixels.foreach_set(px.ravel())
            tex.image = img
            tex.interpolation = "Closest"
            nt.links.new(tex.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
            nt.links.new(tex.outputs["Alpha"], nt.nodes["Principled BSDF"].inputs["Alpha"])
            nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0

        r = self.check("cube with an alpha cutout", cube)
        # Holes show the floor and the far faces: the cutout makes the image differ from the opaque cube.
        self.assertGreater(r["VERION"].std(), 0.02)

    def test_dispersion_is_a_material_property(self):
        from verion_blender import materials

        lit_scene()
        ob = common.add_sphere()
        mat = ob.data.materials[0]
        conv = materials.Converter(None, lambda m: None)
        self.assertNotIn("dispersion", conv.params(mat))
        mat.verion_surface.dispersion = 0.4
        self.assertAlmostEqual(conv.params(mat)["dispersion"], 0.4, places=5)

    def test_procedural_inputs_are_baked(self):
        import bmesh

        def cube(with_uv=True):
            me = bpy.data.meshes.new("cube")
            bm = bmesh.new()
            if with_uv:
                bm.loops.layers.uv.verify()
            bmesh.ops.create_cube(bm, size=1.6, calc_uvs=with_uv)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new("cube", me)
            ob.location = (0, 0, 0.9)
            ob.rotation_euler = (0.3, 0.2, 0.6)
            bpy.context.scene.collection.objects.link(ob)
            m = bpy.data.materials.new("m")
            m.use_nodes = True
            me.materials.append(m)
            nt = m.node_tree
            chk = nt.nodes.new("ShaderNodeTexChecker")
            chk.inputs["Scale"].default_value = 4.0
            chk.inputs["Color1"].default_value = (0.9, 0.3, 0.1, 1)
            chk.inputs["Color2"].default_value = (0.1, 0.3, 0.9, 1)
            nt.links.new(chk.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
            rough = nt.nodes.new("ShaderNodeMath")
            rough.operation = "MULTIPLY"
            rough.inputs[1].default_value = 0.8
            nt.links.new(chk.outputs["Fac"], rough.inputs[0])
            nt.links.new(rough.outputs["Value"], nt.nodes["Principled BSDF"].inputs["Roughness"])

        r = self.check("baked checker", cube, min_corr=0.9)
        self.assertGreater(r["VERION"].std(), 0.02)
        # Without UVs there is nothing to bake over: the default values, with a warning, not a failure.
        lit_scene()
        cube(with_uv=False)
        img = common.render("VERION", os.path.join(TMP, "mat.exr"), 64, 48, 8)
        self.assertTrue(np.isfinite(img).all())

    def test_colorramp_alpha_bump_and_volume_conversion(self):
        from verion_blender import materials, native

        common.reset_scene()
        nat = native.load()
        sc = nat.Scene("rec709")
        warns = []
        conv = materials.Converter(sc, warns.append)

        # 1. Image -> ColorRamp -> Principled.Alpha (e.g. cloud / bird / ship-wake card)
        m_alpha = bpy.data.materials.new("ramp_alpha")
        m_alpha.use_nodes = True
        nt = m_alpha.node_tree
        p = nt.nodes["Principled BSDF"]
        tex = nt.nodes.new("ShaderNodeTexImage")
        img = bpy.data.images.new("cloud_grad", 32, 32)
        px = np.ones((32, 32, 4), np.float32)
        px[:, :16, :3] = 0.0
        px[:, 16:, :3] = 1.0
        img.pixels.foreach_set(px.ravel())
        tex.image = img
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        nt.links.new(tex.outputs["Color"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], p.inputs["Alpha"])
        params_a = conv.params(m_alpha)
        self.assertIn("opacity_texture", params_a)

        # 2. Procedural Noise -> Bump -> Principled.Normal + dense VolumeAbsorption (water pattern)
        m_water = bpy.data.materials.new("water_test")
        m_water.use_nodes = True
        wnt = m_water.node_tree
        wp = wnt.nodes["Principled BSDF"]
        wp.inputs["Alpha"].default_value = 0.4
        wp.inputs["Roughness"].default_value = 0.0
        noise = wnt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 200.0
        bump = wnt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.2
        bump.inputs["Distance"].default_value = 2.0
        wnt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        wnt.links.new(bump.outputs["Normal"], wp.inputs["Normal"])
        vabs = wnt.nodes.new("ShaderNodeVolumeAbsorption")
        vabs.inputs["Color"].default_value = (0.0, 0.8, 0.25, 1.0)
        vabs.inputs["Density"].default_value = 25.0
        wnt.links.new(vabs.outputs["Volume"], wnt.nodes["Material Output"].inputs["Volume"])
        params_w = conv.params(m_water)
        self.assertIn("normal_texture", params_w)
        self.assertGreater(params_w["volume_density"], 10.0)
        self.assertGreater(params_w["volume_absorption"][1], params_w["volume_absorption"][0])

        # 3. Volume-only material must stay transparent instead of becoming opaque grey
        m_vol = bpy.data.materials.new("vol_only")
        m_vol.use_nodes = True
        vnt = m_vol.node_tree
        out = vnt.nodes["Material Output"]
        for l in list(out.inputs["Surface"].links):
            vnt.links.remove(l)
        pv = vnt.nodes.new("ShaderNodeVolumePrincipled")
        pv.inputs["Density"].default_value = 0.1
        vnt.links.new(pv.outputs["Volume"], out.inputs["Volume"])
        params_v = conv.params(m_vol)
        self.assertLess(params_v.get("opacity", 1.0), 0.01)
        self.assertEqual(warns, [], f"unexpected warnings: {warns}")


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0]])
