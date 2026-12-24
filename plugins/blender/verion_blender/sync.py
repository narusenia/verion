"""Blender depsgraph to a Verion scene (REQ-DCC-001).

`Sync.build` converts the whole depsgraph. `Sync.update` follows the edits of a viewport session:
it changes what can change in place (transforms, materials, lights, the camera, the world) and
reports `False` when the scene's structure changed, so the caller rebuilds.
"""
import numpy as np

from . import camera as camera_mod
from . import convert, lights, materials, node_eval, stylization, units, world as world_mod

GEOMETRY = {"MESH", "CURVE", "SURFACE", "FONT", "META"}


class Sync:
    def __init__(self, native, report=None):
        self.native = native
        self.report = report or (lambda level, msg: print(f"{level}: {msg}"))
        self.scene = native.Scene("rec709")
        self.materials = materials.Converter(self.scene, self.warn)
        self._warned = set()
        self.mesh_cache = {}     # mesh key -> [(IR mesh index, material slot)]
        self.instances = {}      # instance key -> [(IR instance index, IR mesh index, slot, object)]
        self.light_obs = {}      # light key -> Blender object
        self.lights = {}         # instance key -> IR light index
        self.world_light = None
        self.world_desc = None
        self.camera = None       # (object, width, height) when the scene's camera drives the view

    def warn(self, msg):
        if msg not in self._warned:
            self._warned.add(msg)
            self.report("WARNING", msg)

    # -- keys -----------------------------------------------------------------------------------

    @staticmethod
    def instance_key(inst):
        ob = inst.object
        base = ob.original.name_full
        return (base, tuple(inst.persistent_id)) if inst.is_instance else (base,)

    def mesh_key(self, ob):
        orig = ob.original
        data = orig.data.name_full if orig.data is not None else orig.name_full
        # Modifiers make the evaluated mesh per object even when the data is shared; UDIM or
        # Generated/Mapping materials transform the UVs, so objects with distinct mappings stay separate.
        extras = []
        for s in ob.material_slots:
            m = s.material
            if m is None:
                continue
            lay = self.materials.udim_layout(m)
            if lay is not None:
                extras.append(("udim", m.name_full, lay[1:]))
            mp = node_eval.find_uv_mapping(m)
            if mp is not None:
                extras.append(("map", m.name_full, mp[0], tuple(mp[1].tolist()), tuple(mp[2].tolist()), tuple(mp[3].tolist()), mp[4]))
        return ((data, orig.name_full) if len(orig.modifiers) else (data,)) + tuple(extras)

    # -- geometry -------------------------------------------------------------------------------

    def mesh_parts(self, depsgraph, ob):
        """[(material slot, positions, tri_vertices, normals, uvs)] of an evaluated object."""
        me = ob.to_mesh(preserve_all_data_layers=False, depsgraph=depsgraph)
        if me is None:
            return []
        try:
            me.calc_loop_triangles()
            nt = len(me.loop_triangles)
            if nt == 0:
                return []
            co = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get("co", co)
            co = co.reshape(-1, 3)
            tv = np.empty(nt * 3, np.uint32)
            me.loop_triangles.foreach_get("vertices", tv)
            tl = np.empty(nt * 3, np.uint32)
            me.loop_triangles.foreach_get("loops", tl)
            slot = np.empty(nt, np.int32)
            me.loop_triangles.foreach_get("material_index", slot)
            cn = np.empty(len(me.loops) * 3, np.float32)
            me.corner_normals.foreach_get("vector", cn)
            normals = cn.reshape(-1, 3)[tl]
            uvs = None
            uvs1 = None
            if me.uv_layers.active is not None:
                uv = np.empty(len(me.loops) * 2, np.float32)
                me.uv_layers.active.data.foreach_get("uv", uv)
                uvs = uv.reshape(-1, 2)[tl]
            other_uvs = [l for l in me.uv_layers if l != me.uv_layers.active]
            if other_uvs:
                uv2 = np.empty(len(me.loops) * 2, np.float32)
                other_uvs[0].data.foreach_get("uv", uv2)
                uvs1 = uv2.reshape(-1, 2)[tl]
            vcolors = None
            col_attr = getattr(getattr(me, "color_attributes", None), "active_color", None)
            if col_attr is not None and col_attr.domain in {"POINT", "CORNER"}:
                cidx = tv if col_attr.domain == "POINT" else tl
                n_col = len(me.vertices) if col_attr.domain == "POINT" else len(me.loops)
                if col_attr.data_type in {"FLOAT_COLOR", "BYTE_COLOR"}:
                    cvals = np.empty(n_col * 4, np.float32)
                    col_attr.data.foreach_get("color", cvals)
                    vcolors = cvals.reshape(-1, 4)[cidx]
            face_sdf = None
            sdf_attr = me.attributes.get("verion_face_sdf")
            if sdf_attr is not None and sdf_attr.domain in {"POINT", "CORNER"}:
                idx = tv if sdf_attr.domain == "POINT" else tl
                n_attr = len(me.vertices) if sdf_attr.domain == "POINT" else len(me.loops)
                if sdf_attr.data_type == "FLOAT":
                    vals = np.empty(n_attr, np.float32)
                    sdf_attr.data.foreach_get("value", vals)
                    face_sdf = vals[idx]
                elif sdf_attr.data_type in {"FLOAT_COLOR", "BYTE_COLOR"}:
                    vals = np.empty(n_attr * 4, np.float32)
                    sdf_attr.data.foreach_get("color", vals)
                    face_sdf = vals.reshape(-1, 4)[idx, 0]
            parts = []
            # Bounding box in local space for Blender's `Generated` texture coordinates (`[0, 1]^3`).
            bb_min = co.min(axis=0) if len(co) else np.zeros(3, np.float32)
            bb_span = np.maximum(co.max(axis=0) - bb_min, 1e-6) if len(co) else np.ones(3, np.float32)
            # Build per-slot UVs first, then apply true 3D vertex displacement across the whole mesh
            # so vertices shared between material slots (e.g. cliff snow_01 & plateau snow_02) move
            # together seamlessly with zero cracks along slot boundaries.
            slot_entries = []
            slot_disps = []
            # Group material slots that reference the exact same Blender material into one mesh part
            # so Random-Walk SSS never hits artificial instance seams inside a single surface.
            mat_groups = {}
            for s in np.unique(slot):
                bmat = self.slot_blender_material(ob, int(s))
                gkey = None if bmat is None else bmat.as_pointer()
                if gkey not in mat_groups:
                    mat_groups[gkey] = (int(s), bmat, [int(s)])
                else:
                    mat_groups[gkey][2].append(int(s))
            for rep_slot, bmat, grouped_slots in mat_groups.values():
                if len(grouped_slots) == 1:
                    sel = np.repeat(slot == rep_slot, 3)
                else:
                    sel = np.repeat(np.isin(slot, grouped_slots), 3)
                mp = node_eval.find_uv_mapping(bmat)
                part_uvs = None if uvs is None else np.ascontiguousarray(uvs[sel])
                if mp is not None:
                    kind, loc, rot, scale, proj = mp
                    if kind == "GENERATED":
                        gen = (co[tv[sel]] - bb_min[None, :]) / bb_span[None, :]
                        mapped = node_eval.apply_mapping_3d(gen, loc, rot, scale)
                        part_uvs = node_eval.project_uvs(mapped, normals[sel], proj)
                    elif kind == "OBJECT":
                        mapped = node_eval.apply_mapping_3d(co[tv[sel]], loc, rot, scale)
                        part_uvs = node_eval.project_uvs(mapped, normals[sel], proj)
                    elif kind == "UV" and part_uvs is not None:
                        uv3 = np.concatenate([part_uvs, np.zeros((len(part_uvs), 1), np.float32)], axis=1)
                        part_uvs = node_eval.apply_mapping_3d(uv3, loc, rot, scale)[:, :2]
                elif part_uvs is None and len(co):
                    # Mesh has no UV map: synthesize Generated [0, 1] planar UVs so image/normal maps work.
                    gen = (co[tv[sel]] - bb_min[None, :]) / bb_span[None, :]
                    part_uvs = np.ascontiguousarray(gen[:, :2], np.float32)
                part_sdf = None if face_sdf is None else np.ascontiguousarray(face_sdf[sel])
                part_uvs1 = None if uvs1 is None else np.ascontiguousarray(uvs1[sel])
                if part_uvs1 is not None:
                    part_uvs1 = np.stack([part_uvs1[:, 0], 1.0 - part_uvs1[:, 1]], axis=1)
                part_colors = None if vcolors is None else np.ascontiguousarray(vcolors[sel])
                layout = self.materials.udim_layout(bmat)
                if layout is not None and part_uvs is not None:
                    part_uvs = materials.atlas_uvs(part_uvs, layout[1], layout[2])
                if part_uvs is not None:
                    part_uvs = np.stack([part_uvs[:, 0], 1.0 - part_uvs[:, 1]], axis=1)  # images are stored top row first
                part_tv = tv[sel]
                dspec = node_eval.displacement_spec(bmat, self.materials._img_px)
                if dspec is not None and part_uvs is not None and len(part_tv):
                    slot_disps.append((part_tv, part_uvs, *dspec))
                slot_entries.append((rep_slot, sel, part_tv, part_uvs, part_sdf, part_uvs1, part_colors))

            co_final, n_final = node_eval.displace_mesh_multi(co, tv, normals, slot_disps)
            for s_idx, sel, part_tv, part_uvs, part_sdf, part_uvs1, part_colors in slot_entries:
                parts.append((s_idx, co_final, part_tv, np.ascontiguousarray(n_final[sel]), part_uvs, part_sdf, part_uvs1, part_colors))
            return parts
        finally:
            ob.to_mesh_clear()

    @staticmethod
    def slot_blender_material(ob, slot):
        slots = ob.material_slots
        return slots[min(slot, len(slots) - 1)].material if len(slots) else None

    def slot_material(self, ob, slot):
        self.materials.bake_ob = ob  # procedural inputs bake over the UVs of the first object that uses the material
        return self.materials.material(self.slot_blender_material(ob, slot))

    @staticmethod
    def _instance_flags(ob):
        orig = ob.original
        flags = 0
        if getattr(orig, "visible_camera", True):
            flags |= 1 << 0
        if getattr(orig, "visible_diffuse", True):
            flags |= 1 << 1
        if getattr(orig, "visible_glossy", True):
            flags |= 1 << 2
        if getattr(orig, "visible_transmission", True):
            flags |= 1 << 3
        if getattr(orig, "visible_shadow", True):
            flags |= 1 << 4
        if getattr(orig, "is_holdout", False):
            flags |= 1 << 5
        if getattr(orig, "is_shadow_catcher", False):
            flags |= 1 << 6
        return flags

    def add_geometry(self, depsgraph, inst):
        ob, key = inst.object, self.instance_key(inst)
        mk = self.mesh_key(ob)
        if mk not in self.mesh_cache:
            self.mesh_cache[mk] = [
                (self.scene.add_mesh_corners(co, tv, n, uv, sdf, uvs1=uv1, colors=vc), s)
                for s, co, tv, n, uv, sdf, uv1, vc in self.mesh_parts(depsgraph, ob)
            ]
        mat = convert.matrix(inst.matrix_world)
        flags = self._instance_flags(ob)
        recs = []
        orig_ob = ob.original
        for mesh, slot in self.mesh_cache[mk]:
            idx = self.scene.add_instance(mesh, self.slot_material(ob, slot), mat)
            if flags != 0x1F:
                self.scene.set_instance_flags(idx, flags)
            recs.append((idx, mesh, slot, orig_ob))
        self.instances[key] = recs

    # -- the whole scene ------------------------------------------------------------------------

    def build(self, depsgraph, width, height, cam_ob=None, with_camera=True):
        scene = depsgraph.scene
        self.materials.bake_size = int(scene.verion.bake_size)
        for inst in depsgraph.object_instances:
            ob = inst.object
            if ob.type in GEOMETRY:
                self.add_geometry(depsgraph, inst)
            elif ob.type == "LIGHT":
                key = self.instance_key(inst)
                self.light_obs[key] = ob.original
                if ob.data.type == "AREA":
                    self.lights[key] = ("area", lights.area_signature(ob.data), lights.add_area(self.scene, ob, self.warn))
                else:
                    self.lights[key] = ("punctual", lights.add(self.scene, ob, self.warn))
        self.world_desc = world_mod.describe(scene.world, self.warn)
        self.world_light = world_mod.apply(self.scene, self.world_desc, self.warn, {})
        stylization.apply_world(self.scene, scene.world)
        self.apply_light_extras(depsgraph)
        cam_ob = cam_ob or scene.camera
        if not with_camera:
            pass  # the viewport sets the camera from the 3D view
        elif cam_ob is None:
            self.warn("The scene has no camera")
            self.scene.frame_camera()
        else:
            self.set_camera(depsgraph, cam_ob, width, height)
        for w in self.scene.take_warnings():
            self.warn(w)
        return self.scene

    def set_camera(self, depsgraph, cam_ob, width, height):
        c = camera_mod.settings(depsgraph, cam_ob, width, height, self.warn)
        self.scene.set_camera(
            c["transform"],
            c["vertical_fov"],
            c["focus_distance"],
            c["aperture_radius"],
            c["shift"],
            orthographic=c["orthographic"],
            ortho_scale=c["ortho_scale"],
            clip_near=c["clip_near"],
            clip_far=c["clip_far"],
            aperture_blades=c["aperture_blades"],
            aperture_rotation=c["aperture_rotation"],
            pixel_aspect=c["pixel_aspect"],
        )
        self.camera = (cam_ob, width, height)

    # -- light linking and IES ---------------------------------------------------------------------

    @staticmethod
    def receivers(collection):
        """(included, excluded): object names a light's receiver collection names, children included."""
        inc, exc = set(), set()

        def walk(col, state):
            for ob, co in zip(col.objects, col.collection_objects):  # the two lists run in step
                st = co.light_linking.link_state if state is None else state
                (inc if st == "INCLUDE" else exc).add(ob.name_full)
            for child, ch in zip(col.children, col.collection_children):
                walk(child, ch.light_linking.link_state)

        walk(collection, None)
        return inc, exc

    def apply_light_extras(self, depsgraph=None):
        """Light linking (receivers, up to 31 linked lights), light groups (up to 8), and IES profiles.

        A linked light gets one group bit; an instance carries the bits of the lights that shine on
        it. Unlinked lights use bit 31, which every instance has. An area light emits as its own bit.
        Blocker collections are not supported."""
        UNLINKED = 0x80000000
        group_map = {}
        if depsgraph is not None:
            lgs = getattr(depsgraph.view_layer, "lightgroups", ())
            for i, lg in enumerate(lgs):
                if i < 8:
                    group_map[lg.name] = i
                elif i == 8:
                    self.warn("Light groups support up to 8 groups; additional groups map to group 0")
            world = getattr(depsgraph.scene, "world", None)
            wlg = getattr(world, "lightgroup", "") if world is not None else ""
            self.scene.set_env_light_group(group_map.get(wlg, 0))
        masks = {}
        bit = 0
        for key, rec in self.lights.items():
            ob = self.light_obs[key]
            ll = ob.light_linking
            if ll.blocker_collection is not None:
                self.warn(f"Light '{ob.name}': blocker linking is not supported")
            if ll.receiver_collection is None:
                continue
            if bit >= 31:
                self.warn("Light linking supports 31 linked lights; the rest shine on everything")
                continue
            masks[key] = (1 << bit, self.receivers(ll.receiver_collection))
            bit += 1
        inst_mask = {}
        for recs in self.instances.values():
            for idx, _mesh, _slot, ob in recs:
                m = UNLINKED
                name = ob.original.name_full
                for lbit, (inc, exc) in masks.values():
                    if (name in inc) if inc else (name not in exc):
                        m |= lbit
                inst_mask[idx] = m
                olg = getattr(ob.original, "lightgroup", "")
                if olg:
                    self.scene.set_instance_light_group(idx, group_map.get(olg, 0))
        for idx, m in inst_mask.items():
            self.scene.set_instance_light_mask(idx, m)
        for key, rec in self.lights.items():
            if rec[0] == "area":
                if key in masks:
                    self.scene.set_instance_emit_mask(rec[2][2], masks[key][0])
                ob = self.light_obs[key]
                olg = getattr(ob.original, "lightgroup", "")
                self.scene.set_instance_light_group(rec[2][2], group_map.get(olg, 0))
        for key, rec in self.lights.items():
            if rec[0] != "punctual":
                continue
            ob = self.light_obs[key]
            extra = lights.ies(ob, self.warn)
            olg = getattr(ob.original, "lightgroup", "")
            kw = dict(
                link_mask=masks[key][0] if key in masks else UNLINKED,
                radius=lights.light_radius(ob),
                light_group=group_map.get(olg, 0),
            )
            if extra is not None:
                kw["ies"], kw["frame"] = extra
                kw["ies_scale"] = units.IES_PER_CANDELA
            try:
                self.scene.set_light_extra(rec[1], **kw)
            except ValueError as e:
                self.warn(f"Light '{ob.name}': {e}")
                kw.pop("ies", None)
                kw.pop("frame", None)
                self.scene.set_light_extra(rec[1], **kw)

    # -- viewport edits ---------------------------------------------------------------------------

    def id_names(self):
        """Names for the id AOVs: (objects, materials, assets), indexed by `id - 1`."""
        n = max([i for recs in self.instances.values() for i, *_ in recs] + [r[2][2] for r in self.lights.values() if r[0] == "area"] + [-1]) + 1
        objects, assets = [""] * n, [""] * n
        for recs in self.instances.values():
            for idx, _mesh, _slot, ob in recs:
                objects[idx] = ob.original.name
                top = ob.original
                while top.parent is not None:
                    top = top.parent
                assets[idx] = top.name
        for key, rec in self.lights.items():
            if rec[0] == "area":
                objects[rec[2][2]] = assets[rec[2][2]] = key[0].split(":")[-1]
        mats = [""] * (max(self.materials.index.values(), default=-1) + 1)  # area lights add materials too
        for k, i in self.materials.index.items():
            mats[i] = k or "None"
        return objects, mats, assets

    def catcher_ids(self):
        """IR instance indices of the objects marked Shadow Catcher."""
        return [i for recs in self.instances.values() for i, _m, _s, ob in recs if ob.original.is_shadow_catcher]

    def keys(self, depsgraph):
        return {self.instance_key(i) for i in depsgraph.object_instances if i.object.type in GEOMETRY | {"LIGHT"}}

    def update(self, depsgraph):
        """Applies the depsgraph's updates in place. False: the structure changed, rebuild."""
        if self.keys(depsgraph) != set(self.instances) | set(self.lights):
            return False
        changed_obj = set()
        self.materials.refresh_trees()
        for u in depsgraph.updates:
            idb = u.id
            tn = type(idb).__name__
            if tn == "Object":
                if u.is_updated_geometry:
                    return False  # mesh edits rebuild (deform-only edits could use set_mesh_corners)
                changed_obj.add(idb.original.name_full)
            elif tn in {"Mesh", "Curve", "Collection"}:
                return False
            elif tn == "Material":
                self.materials.update(idb.original)
            elif tn == "World":
                return False
            elif tn in {"Light", "Camera", "Scene"}:
                pass
        for inst in depsgraph.object_instances:
            ob = inst.object
            key = self.instance_key(inst)
            if ob.type == "LIGHT" and key in self.lights:
                self.light_obs[key] = ob
                rec = self.lights[key]
                if rec[0] == "area":
                    if rec[1] != lights.area_signature(ob.data):
                        return False  # the shape changed: rebuild
                    lights.update_area(self.scene, rec[2], ob)
                else:
                    lights.update(self.scene, rec[1], ob)
            elif ob.type in GEOMETRY and key in self.instances:
                mat = convert.matrix(inst.matrix_world)
                flags = self._instance_flags(ob)
                for idx, mesh, slot, _ in self.instances[key]:
                    self.scene.set_instance(idx, mesh, self.slot_material(ob, slot), mat)
                    self.scene.set_instance_flags(idx, flags)
        self.apply_light_extras(depsgraph)
        if self.camera is not None:
            cam_ob, w, h = self.camera
            self.set_camera(depsgraph, cam_ob, w, h)
        return True
